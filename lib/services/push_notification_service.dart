import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../utils/platform_bridge.dart';
import 'cloud_firestore_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

/// Unified Push Notification & Live Service Tracking coordinator for Flutter iOS & Android.
/// Dispatches real system notifications via native UNUserNotificationCenter (iOS)
/// and NotificationCompat + Home Screen AppWidget (Android).
class PushNotificationService extends ChangeNotifier {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  static const _kLatestUpdates = 'push_pref_latest_updates';
  static const _kCustomerBookings = 'push_pref_customer_bookings';
  static const _kWorkshopReceived = 'push_pref_workshop_received';
  static const _kWorkshopStatus = 'push_pref_workshop_status';
  static const _kLiveTracking = 'push_pref_live_tracking';
  static const _kSubscribedWsTopic = 'push_subscribed_ws_topic';

  SharedPreferences? _prefs;
  bool _latestUpdatesEnabled = true;
  bool _customerBookingUpdatesEnabled = true;
  bool _workshopBookingAlertsEnabled = true;
  bool _workshopStatusAlertsEnabled = true;
  bool _liveTrackingWidgetEnabled = true;
  bool _permissionGranted = false;
  bool _firebaseReady = false;
  String? _fcmToken;
  String? _boundUid;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundMsgSub;

  bool get latestUpdatesEnabled => _latestUpdatesEnabled;
  bool get customerBookingUpdatesEnabled => _customerBookingUpdatesEnabled;
  bool get workshopBookingAlertsEnabled => _workshopBookingAlertsEnabled;
  bool get workshopStatusAlertsEnabled => _workshopStatusAlertsEnabled;
  bool get liveTrackingWidgetEnabled => _liveTrackingWidgetEnabled;
  bool get permissionGranted => _permissionGranted;
  String? get fcmToken => _fcmToken;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _latestUpdatesEnabled = _prefs?.getBool(_kLatestUpdates) ?? true;
    _customerBookingUpdatesEnabled = _prefs?.getBool(_kCustomerBookings) ?? true;
    _workshopBookingAlertsEnabled = _prefs?.getBool(_kWorkshopReceived) ?? true;
    _workshopStatusAlertsEnabled = _prefs?.getBool(_kWorkshopStatus) ?? true;
    _liveTrackingWidgetEnabled = _prefs?.getBool(_kLiveTracking) ?? true;
    await _initFirebaseMessaging();
    notifyListeners();
  }

  String _resolveLocalChannel(RemoteMessage msg) {
    final rawChannel = (msg.data['channelId'] ?? msg.notification?.android?.channelId ?? '').toString().trim();
    final type = (msg.data['type'] ?? '').toString().toUpperCase();
    if (rawChannel == 'workshop_status_channel' ||
        type.startsWith('WORKSHOP_STATUS') ||
        type == 'WORKSHOP_OPEN_STATUS' ||
        type == 'WORKSHOP_APPROVED' ||
        type == 'WORKSHOP_REJECTED' ||
        type == 'WORKSHOP_SUSPENDED' ||
        type == 'WORKSHOP_REGISTRATION_STATUS') {
      return 'workshop_status';
    }
    if (rawChannel == 'workshop_bookings_channel' ||
        type == 'WORKSHOP_BOOKING' ||
        type == 'BOOKING_RECEIVED' ||
        type == 'BOOKING_CANCELLED') {
      return 'workshop_received';
    }
    if (rawChannel == 'offers_channel' || type == 'BROADCAST' || type == 'LATEST_UPDATE') {
      return 'latest_updates';
    }
    return 'booking_status';
  }

  bool _shouldDeliverChannel(String channel) {
    switch (channel) {
      case 'workshop_status':
        return _workshopStatusAlertsEnabled;
      case 'workshop_received':
        return _workshopBookingAlertsEnabled;
      case 'latest_updates':
        return _latestUpdatesEnabled;
      case 'live_tracking':
        return _liveTrackingWidgetEnabled;
      default:
        return _customerBookingUpdatesEnabled;
    }
  }

  Future<void> _initFirebaseMessaging() async {
    if (kIsWeb) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseReady = true;
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      _tokenRefreshSub?.cancel();
      _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) {
        _fcmToken = newToken;
        if (_boundUid != null && _boundUid!.isNotEmpty) {
          unawaited(syncDeviceTokenToCloud(_boundUid!));
        }
      });
      _foregroundMsgSub?.cancel();
      _foregroundMsgSub = FirebaseMessaging.onMessage.listen((msg) {
        final title = msg.notification?.title ?? msg.data['title']?.toString() ?? 'NandhiApp Update';
        final body = msg.notification?.body ?? msg.data['body']?.toString() ?? '';
        final channel = _resolveLocalChannel(msg);
        if (body.isNotEmpty && _shouldDeliverChannel(channel)) {
          unawaited(PlatformBridge.showPushNotification(
            title: title,
            body: body,
            channel: channel,
          ));
        }
      });
      _fcmToken = await messaging.getToken();
    } catch (e) {
      debugPrint('PushNotificationService FCM init skipped: $e');
    }
  }

  Future<bool> requestPermission() async {
    bool granted = await PlatformBridge.requestNotificationPermission();
    if (_firebaseReady) {
      try {
        final settings = await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        granted = granted ||
            settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;
        _fcmToken ??= await FirebaseMessaging.instance.getToken();
      } catch (_) {}
    }
    _permissionGranted = granted;
    if (_boundUid != null && _boundUid!.isNotEmpty) {
      unawaited(syncDeviceTokenToCloud(_boundUid!));
    }
    notifyListeners();
    return granted;
  }

  Future<void> syncDeviceTokenToCloud(String uid) async {
    if (uid.trim().isEmpty) return;
    _boundUid = uid.trim();
    if (!_firebaseReady && !kIsWeb) {
      await _initFirebaseMessaging();
    }
    try {
      if (_firebaseReady && (_fcmToken == null || _fcmToken!.isEmpty)) {
        _fcmToken = await FirebaseMessaging.instance.getToken();
      }
    } catch (_) {}
    final token = (_fcmToken ?? '').trim();
    if (token.isEmpty) return;
    final cloud = CloudFirestoreService.instance;
    if (!cloud.hasAuthToken) return;
    final platform = kIsWeb
        ? 'web'
        : (defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android');
    try {
      await cloud.createDocumentStrict(
        collectionPath: 'users/${_boundUid!}/devices',
        docId: token,
        fields: <String, dynamic>{
          'token': token,
          'platform': platform,
          'uid': _boundUid!,
        },
        serverTimestampFields: const ['updatedAt'],
      );
      await cloud.patchDocumentStrict(
        collectionPath: 'users',
        docId: _boundUid!,
        fields: <String, dynamic>{
          'fcmToken': token,
          'pushPlatform': platform,
        },
        serverTimestampFields: const ['pushTokenUpdatedAt'],
        requireExists: false,
      );
    } catch (_) {}
  }

  Future<void> subscribeRoleTopics({required String role, String? workshopId}) async {
    if (kIsWeb || !_firebaseReady) return;
    try {
      final fm = FirebaseMessaging.instance;
      if (_latestUpdatesEnabled) {
        await fm.subscribeToTopic('nandhi_latest_updates');
      } else {
        await fm.unsubscribeFromTopic('nandhi_latest_updates');
      }
      if (_workshopStatusAlertsEnabled) {
        await fm.subscribeToTopic('nandhi_workshop_status');
      } else {
        await fm.unsubscribeFromTopic('nandhi_workshop_status');
      }

      final previousWsTopic = _prefs?.getString(_kSubscribedWsTopic);
      final normalizedRole = role.toUpperCase();
      if (normalizedRole.contains('CUSTOMER')) {
        await fm.subscribeToTopic('nandhi_role_customer');
        await fm.unsubscribeFromTopic('nandhi_role_workshop');
        if (previousWsTopic != null && previousWsTopic.isNotEmpty) {
          await fm.unsubscribeFromTopic(previousWsTopic);
          await _prefs?.remove(_kSubscribedWsTopic);
        }
      } else if (normalizedRole.contains('WORKSHOP') || normalizedRole.contains('PARTNER')) {
        await fm.subscribeToTopic('nandhi_role_workshop');
        await fm.unsubscribeFromTopic('nandhi_role_customer');
        if (workshopId != null && workshopId.trim().isNotEmpty) {
          final safe = workshopId.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
          final wsTopic = 'nandhi_ws_$safe';
          if (previousWsTopic != null && previousWsTopic.isNotEmpty && previousWsTopic != wsTopic) {
            await fm.unsubscribeFromTopic(previousWsTopic);
          }
          await fm.subscribeToTopic(wsTopic);
          await _prefs?.setString(_kSubscribedWsTopic, wsTopic);
        }
      }
    } catch (_) {}
  }

  void clearBoundUser() {
    _boundUid = null;
  }

  Future<void> setLatestUpdatesEnabled(bool value) async {
    _latestUpdatesEnabled = value;
    await _prefs?.setBool(_kLatestUpdates, value);
    if (!kIsWeb && _firebaseReady) {
      try {
        if (value) {
          await FirebaseMessaging.instance.subscribeToTopic('nandhi_latest_updates');
        } else {
          await FirebaseMessaging.instance.unsubscribeFromTopic('nandhi_latest_updates');
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> setCustomerBookingUpdatesEnabled(bool value) async {
    _customerBookingUpdatesEnabled = value;
    await _prefs?.setBool(_kCustomerBookings, value);
    notifyListeners();
  }

  Future<void> setWorkshopBookingAlertsEnabled(bool value) async {
    _workshopBookingAlertsEnabled = value;
    await _prefs?.setBool(_kWorkshopReceived, value);
    notifyListeners();
  }

  Future<void> setWorkshopStatusAlertsEnabled(bool value) async {
    _workshopStatusAlertsEnabled = value;
    await _prefs?.setBool(_kWorkshopStatus, value);
    if (!kIsWeb && _firebaseReady) {
      try {
        if (value) {
          await FirebaseMessaging.instance.subscribeToTopic('nandhi_workshop_status');
        } else {
          await FirebaseMessaging.instance.unsubscribeFromTopic('nandhi_workshop_status');
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> setLiveTrackingWidgetEnabled(bool value, {Booking? activeBooking}) async {
    _liveTrackingWidgetEnabled = value;
    await _prefs?.setBool(_kLiveTracking, value);
    if (!value) {
      await PlatformBridge.stopLiveTracking(bookingId: activeBooking?.id ?? 'active');
    } else if (activeBooking != null) {
      await syncLiveTracking(activeBooking);
    }
    notifyListeners();
  }

  static int stepIndexForStatus(BookingStatus status) {
    switch (status) {
      case BookingStatus.requested:
        return 1;
      case BookingStatus.accepted:
        return 2;
      case BookingStatus.vehicleReceived:
        return 3;
      case BookingStatus.serviceStarted:
        return 4;
      case BookingStatus.serviceCompleted:
        return 5;
      case BookingStatus.readyForPickup:
        return 6;
      case BookingStatus.delivered:
        return 7;
      case BookingStatus.cancelled:
        return 1;
    }
  }

  static String etaLabelForBooking(Booking booking) {
    switch (booking.status) {
      case BookingStatus.requested:
        return 'Confirming slot';
      case BookingStatus.accepted:
        return 'Slot ${booking.scheduledTimeSlot}';
      case BookingStatus.vehicleReceived:
        return '40-pt inspection';
      case BookingStatus.serviceStarted:
        return 'Bay work live';
      case BookingStatus.serviceCompleted:
        return 'Final QC passed';
      case BookingStatus.readyForPickup:
        return booking.isPaid ? 'Ready for handover' : 'Pay & pick up';
      case BookingStatus.delivered:
        return 'Delivered';
      case BookingStatus.cancelled:
        return 'Cancelled';
    }
  }

  Future<void> notifyWorkshopBookingReceived(Booking booking) async {
    if (!_workshopBookingAlertsEnabled) return;
    final services = booking.services.map((s) => s.name).join(', ');
    await PlatformBridge.showPushNotification(
      title: 'New Booking Received • #${booking.bookingNumber}',
      body: '${booking.customerName} booked ${services.isEmpty ? "vehicle service" : services} '
          'for ${booking.vehicle.make} ${booking.vehicle.model} (${booking.scheduledDate} ${booking.scheduledTimeSlot}).',
      channel: 'workshop_received',
      id: 'ws_recv_${booking.id}',
    );
  }

  Future<void> notifyCustomerBookingStatus(Booking booking) async {
    if (!_customerBookingUpdatesEnabled) return;
    final vehicle = '${booking.vehicle.make} ${booking.vehicle.model} (${booking.vehicle.regNumber})';
    final body = booking.status == BookingStatus.readyForPickup
        ? '$vehicle is ready for pickup at ${booking.workshopName}! Total: ₹${booking.totalAmount}.'
        : '$vehicle at ${booking.workshopName} is now ${booking.status.display}.'
            '${(booking.technicianName?.isNotEmpty == true) ? " Tech: ${booking.technicianName}." : ""}';
    await PlatformBridge.showPushNotification(
      title: 'Booking #${booking.bookingNumber} • ${booking.status.display}',
      body: body,
      channel: 'booking_status',
      id: 'cust_status_${booking.id}_${booking.status.name}',
    );
  }

  Future<void> notifyCustomerEstimateOrPayment({
    required String title,
    required String body,
    String channel = 'booking_status',
  }) async {
    if (channel == 'workshop_received' && !_workshopBookingAlertsEnabled) return;
    if (channel == 'booking_status' && !_customerBookingUpdatesEnabled) return;
    await PlatformBridge.showPushNotification(
      title: title,
      body: body,
      channel: channel,
    );
  }

  Future<void> notifyLatestUpdate({
    required String title,
    required String message,
  }) async {
    if (!_latestUpdatesEnabled) return;
    await PlatformBridge.showPushNotification(
      title: title,
      body: message,
      channel: 'latest_updates',
    );
  }

  Future<void> notifyWorkshopStatusAlert({
    required String workshopName,
    required String statusTitle,
    required String details,
    String? workshopId,
  }) async {
    if (!_workshopStatusAlertsEnabled) return;
    final cleanName = workshopName.trim();
    final title = (cleanName.isNotEmpty && !statusTitle.toLowerCase().contains(cleanName.toLowerCase()))
        ? '$statusTitle • $cleanName'
        : statusTitle;
    await PlatformBridge.showPushNotification(
      title: title,
      body: details,
      channel: 'workshop_status',
      id: workshopId != null && workshopId.isNotEmpty ? 'ws_status_$workshopId' : null,
    );
  }

  Future<void> syncLiveTracking(Booking booking) async {
    final isDone = booking.status == BookingStatus.delivered || booking.status == BookingStatus.cancelled;
    if (!_liveTrackingWidgetEnabled) {
      if (isDone) {
        await PlatformBridge.stopLiveTracking(bookingId: booking.id);
      }
      return;
    }
    await PlatformBridge.startOrUpdateLiveTracking(
      bookingId: booking.id,
      bookingNumber: booking.bookingNumber,
      workshopName: booking.workshopName,
      vehicle: '${booking.vehicle.make} ${booking.vehicle.model} (${booking.vehicle.regNumber})',
      statusLabel: booking.status.display,
      stepIndex: stepIndexForStatus(booking.status),
      totalSteps: 7,
      technician: booking.technicianName ?? '',
      eta: etaLabelForBooking(booking),
      isCompleted: isDone,
    );
  }

  Future<void> clearLiveTracking({String bookingId = 'active'}) async {
    await PlatformBridge.stopLiveTracking(bookingId: bookingId);
  }
}
