import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../models/permissions_models.dart';
import '../services/cloud_firestore_service.dart';
import '../services/firestore/nandhi_firestore_data_service.dart';
import '../services/push_notification_service.dart';
import '../utils/tamil_nadu_locations.dart';

class NandhiRepository extends ChangeNotifier {
  static final NandhiRepository instance = NandhiRepository._internal();
  NandhiRepository._internal();

  /// Kenvira's real business UPI ID for the parts store, read from assets/firebase_config.json (empty until set).
  static String get platformUpiId => CloudFirestoreService.instance.platformUpiId;

  SharedPreferences? _prefs;
  bool _initialized = false;

  // Core state

  String _currentLocation = 'Coimbatore (Avinashi Rd)';
  String get currentLocation => _currentLocation;
  double? _userGpsLat;
  double? _userGpsLon;
  double? get userGpsLat => _userGpsLat;
  double? get userGpsLon => _userGpsLon;
  bool get hasLiveGps => _userGpsLat != null && _userGpsLon != null;

  AuthSession _authSession = const AuthSession();
  AuthSession get authSession => _authSession;

  List<ServiceCategory> _categories = List.of(_initialCategories());
  List<ServiceCategory> get categories => List.unmodifiable(_categories);

  List<Workshop> _workshops = [];
  List<Workshop> get workshops => List.unmodifiable(_workshops);

  List<Booking> _bookings = [];
  List<Booking> get bookings => List.unmodifiable(_bookings);

  List<Vehicle> _vehicles = [];
  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);

  List<MaintenanceReminder> _reminders = [];
  List<MaintenanceReminder> get reminders => List.unmodifiable(_reminders);

  List<Review> _reviews = [];
  List<Review> get reviews => List.unmodifiable(_reviews);

  List<OfferCoupon> _coupons = [];
  List<OfferCoupon> get coupons => List.unmodifiable(_coupons);

  List<ScratchCard> _scratchCards = [];
  List<ScratchCard> get scratchCards => List.unmodifiable(_scratchCards);

  List<ApprovalRequest> _approvalRequests = [];
  List<ApprovalRequest> get approvalRequests => List.unmodifiable(_approvalRequests);

  List<WorkshopRegistrationRequest> _workshopRegistrations = [];
  List<WorkshopRegistrationRequest> get workshopRegistrations => List.unmodifiable(_workshopRegistrations);

  void recordLocalWorkshopRegistration(WorkshopRegistrationRequest request) {
    _workshopRegistrations = [
      request,
      ..._workshopRegistrations.where((r) => r.referenceNumber != request.referenceNumber),
    ];
    _saveJson('workshop_registrations_v2', _workshopRegistrations.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  List<AppNotification> _notifications = [];
  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  List<BroadcastNotification> _broadcasts = [];
  List<BroadcastNotification> get broadcasts => List.unmodifiable(_broadcasts);

  Set<String> _dismissedBroadcastIds = {};
  Set<String> get dismissedBroadcastIds => Set.unmodifiable(_dismissedBroadcastIds);

  final Set<String> _sessionShownBroadcastIds = {};
  Set<String> get sessionShownBroadcastIds => Set.unmodifiable(_sessionShownBroadcastIds);

  Set<String> _verifiedJobCardBookingIds = {};
  Set<String> get verifiedJobCardBookingIds => Set.unmodifiable(_verifiedJobCardBookingIds);

  List<AdminAuditLog> _auditLogs = [];
  List<AdminAuditLog> get auditLogs => List.unmodifiable(_auditLogs);

  List<SettlementWithdrawal> _settlementWithdrawals = [];
  List<SettlementWithdrawal> get settlementWithdrawals => List.unmodifiable(_settlementWithdrawals);

  Wallet _wallet = const Wallet();
  Wallet get wallet => _wallet;

  final Set<String> _redeemedWalletVouchers = <String>{};
  Set<String> get redeemedWalletVouchers => Set.unmodifiable(_redeemedWalletVouchers);

  RecentCancellationRecord? _recentCancellation;
  RecentCancellationRecord? get recentCancellation => _recentCancellation;

  // Workshop CRM, ERP & HRMS state

  List<WorkshopCustomer> _workshopCustomers = [];
  List<WorkshopCustomer> get workshopCustomers => List.unmodifiable(_workshopCustomers);

  List<ServiceReminderLead> _reminderLeads = [];
  List<ServiceReminderLead> get reminderLeads => List.unmodifiable(_reminderLeads);

  List<CustomerInquiryLead> _customerLeads = [];
  List<CustomerInquiryLead> get customerLeads => List.unmodifiable(_customerLeads);

  List<CustomerFeedbackRecord> _feedbackRecords = [];
  List<CustomerFeedbackRecord> get feedbackRecords => List.unmodifiable(_feedbackRecords);

  List<SparePartInventoryItem> _inventoryItems = [];
  List<SparePartInventoryItem> get inventoryItems => List.unmodifiable(_inventoryItems);

  List<StockMovement> _stockMovements = [];
  List<StockMovement> get stockMovements => List.unmodifiable(_stockMovements);

  List<Supplier> _suppliers = [];
  List<Supplier> get suppliers => List.unmodifiable(_suppliers);

  List<PurchaseOrder> _purchaseOrders = [];
  List<PurchaseOrder> get purchaseOrders => List.unmodifiable(_purchaseOrders);

  List<WorkshopBay> _workshopBays = [];
  List<WorkshopBay> get workshopBays => List.unmodifiable(_workshopBays);

  List<JobCard> _jobCards = [];
  List<JobCard> get jobCards => List.unmodifiable(_jobCards);

  List<WorkshopExpense> _workshopExpenses = [];
  List<WorkshopExpense> get workshopExpenses => List.unmodifiable(_workshopExpenses);

  List<WorkshopEmployee> _workshopEmployees = [];
  List<WorkshopEmployee> get workshopEmployees => List.unmodifiable(_workshopEmployees);

  List<LeaveApplication> _leaveApplications = [];
  List<LeaveApplication> get leaveApplications => List.unmodifiable(_leaveApplications);

  List<AttendanceRecord> _attendanceRecords = [];
  List<AttendanceRecord> get attendanceRecords => List.unmodifiable(_attendanceRecords);
  List<AttendanceRecord> get dailyAttendance => attendanceRecords;

  // Additional cross-platform collections synced with Kotlin native app
  List<Estimate> _estimates = [];
  List<Estimate> get estimates => List.unmodifiable(_estimates);

  List<GoodsReceipt> _goodsReceipts = [];
  List<GoodsReceipt> get goodsReceipts => List.unmodifiable(_goodsReceipts);

  List<OdometerReading> _odometerReadings = [];
  List<OdometerReading> get odometerReadings => List.unmodifiable(_odometerReadings);

  List<Payment> _payments = [];
  List<Payment> get payments => List.unmodifiable(_payments);

  List<SupplierPayment> _supplierPayments = [];
  List<SupplierPayment> get supplierPayments => List.unmodifiable(_supplierPayments);

  List<Invoice> _invoices = [];
  List<Invoice> get invoices => List.unmodifiable(_invoices);

  List<AuditEvent> _auditEvents = [];
  List<AuditEvent> get auditEvents => List.unmodifiable(_auditEvents);

  EmployeeRole _activeStaffRole = EmployeeRole.owner;
  EmployeeRole get activeStaffRole => _activeStaffRole;

  String? _activeEmployeeId;
  String? get activeEmployeeId => _activeEmployeeId;

  int _expenseApprovalLimit = 5000;
  int get expenseApprovalLimit => _expenseApprovalLimit;

  final Set<String> _notifiedLowStockPartIds = <String>{};

  List<Map<String, dynamic>> _shopInvoices = [];
  List<Map<String, dynamic>> get shopInvoices => List.unmodifiable(_shopInvoices);

  List<Map<String, dynamic>> _shopStockMovements = [];
  List<Map<String, dynamic>> get shopStockMovements => List.unmodifiable(_shopStockMovements);

  List<Map<String, dynamic>> _employeePerformances = [];
  List<Map<String, dynamic>> get employeePerformances => List.unmodifiable(_employeePerformances);

  // Online shop state (empty by default until synced)

  List<Product> _products = [];
  List<Product> get products => List.unmodifiable(_products);

  List<ProductReview> _productReviews = [];
  List<ProductReview> get productReviews => List.unmodifiable(_productReviews);

  List<ProductCategory> _productCategories = [];
  List<ProductCategory> get productCategories => List.unmodifiable(_productCategories);

  List<ShopBanner> _shopBanners = [];
  List<ShopBanner> get shopBanners => List.unmodifiable(_shopBanners);

  Cart _userCart = const Cart();
  Cart get userCart => _userCart;

  Set<String> _wishlistProductIds = {};
  Set<String> get wishlistProductIds => Set.unmodifiable(_wishlistProductIds);

  List<DeliveryAddress> _addresses = [];
  List<DeliveryAddress> get addresses => List.unmodifiable(_addresses);

  List<ShopOrder> _shopOrders = [];
  List<ShopOrder> get shopOrders => List.unmodifiable(_shopOrders);

  ShopConfig _shopConfig = const ShopConfig();
  ShopConfig get shopConfig => _shopConfig;

  /// Safe stand-in when a booking references a workshop that has not synced yet (lists start empty).
  Workshop get fallbackWorkshop => _fallbackWorkshop;
  Workshop get _fallbackWorkshop => _workshops.isNotEmpty ? _workshops.first : _initialWorkshops().first;

  // Initialization & local persistence

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      _prefs = await SharedPreferences.getInstance();
      final loc = _prefs?.getString('current_location');
      if (loc != null && loc.isNotEmpty) _currentLocation = loc;
      _userGpsLat = _prefs?.getDouble('gps_lat');
      _userGpsLon = _prefs?.getDouble('gps_lon');

      final authRaw = _prefs?.getString('auth_session');
      if (authRaw != null) {
        _authSession = AuthSession.fromJson(Map<String, dynamic>.from(jsonDecode(authRaw)));
      }

      _dismissedBroadcastIds = (_prefs?.getStringList('dismissed_broadcasts') ?? []).toSet();
      _verifiedJobCardBookingIds = (_prefs?.getStringList('verified_jc_bookings') ?? []).toSet();
      _wishlistProductIds = (_prefs?.getStringList('shop_wishlist_ids') ?? []).toSet();

      _loadList<Workshop>('workshops_v2', (j) => Workshop.fromJson(j), (list) => _workshops = list);
      _loadList<Booking>('bookings_v2', (j) => Booking.fromJson(j), (list) => _bookings = list);
      _loadList<Vehicle>('vehicles_v2', (j) => Vehicle.fromJson(j), (list) => _vehicles = list);
      _loadList<Review>('reviews_v2', (j) => Review.fromJson(j), (list) => _reviews = list);
      _loadList<OfferCoupon>('coupons_v2', (j) => OfferCoupon.fromJson(j), (list) => _coupons = list);
      _loadList<ApprovalRequest>('approvals_v2', (j) => ApprovalRequest.fromJson(j), (list) => _approvalRequests = list);
      _loadList<WorkshopRegistrationRequest>('workshop_registrations_v2', (j) => WorkshopRegistrationRequest.fromJson(j), (list) => _workshopRegistrations = list);
      _loadList<BroadcastNotification>('broadcasts_v2', (j) => BroadcastNotification.fromJson(j), (list) => _broadcasts = list);
      _loadList<SettlementWithdrawal>('settlements_v2', (j) => SettlementWithdrawal.fromJson(j), (list) => _settlementWithdrawals = list);
      _loadList<WorkshopCustomer>('crm_customers_v2', (j) => WorkshopCustomer.fromJson(j), (list) => _workshopCustomers = list);
      _loadList<ServiceReminderLead>('crm_reminders_v2', (j) => ServiceReminderLead.fromJson(j), (list) => _reminderLeads = list);
      _loadList<CustomerInquiryLead>('crm_leads_v2', (j) => CustomerInquiryLead.fromJson(j), (list) => _customerLeads = list);
      _loadList<CustomerFeedbackRecord>('crm_feedback_v2', (j) => CustomerFeedbackRecord.fromJson(j), (list) => _feedbackRecords = list);
      _loadList<JobCard>('jobcards_v2', (j) => JobCard.fromJson(j), (list) => _jobCards = list);
      _loadList<WorkshopBay>('bays_v2', (j) => WorkshopBay.fromJson(j), (list) => _workshopBays = list);
      _loadList<SparePartInventoryItem>('inventory_v2', (j) => SparePartInventoryItem.fromJson(j), (list) => _inventoryItems = list);
      _loadList<StockMovement>('stock_movements_v2', (j) => StockMovement.fromJson(j), (list) => _stockMovements = list);
      _loadList<Supplier>('suppliers_v2', (j) => Supplier.fromJson(j), (list) => _suppliers = list);
      _loadList<PurchaseOrder>('purchase_orders_v2', (j) => PurchaseOrder.fromJson(j), (list) => _purchaseOrders = list);
      _loadList<WorkshopExpense>('expenses_v2', (j) => WorkshopExpense.fromJson(j), (list) => _workshopExpenses = list);
      _loadList<WorkshopEmployee>('employees_v2', (j) => WorkshopEmployee.fromJson(j), (list) => _workshopEmployees = list);
      _loadList<LeaveApplication>('leaves_v2', (j) => LeaveApplication.fromJson(j), (list) => _leaveApplications = list);
      _loadList<AttendanceRecord>('attendance_v2', (j) => AttendanceRecord.fromJson(j), (list) => _attendanceRecords = list);
      _loadList<Estimate>('estimates_v2', (j) => Estimate.fromJson(j), (list) => _estimates = list);
      _loadList<GoodsReceipt>('goods_receipts_v2', (j) => GoodsReceipt.fromJson(j), (list) => _goodsReceipts = list);
      _loadList<OdometerReading>('odometer_readings_v2', (j) => OdometerReading.fromJson(j), (list) => _odometerReadings = list);
      _loadList<Payment>('payments_v2', (j) => Payment.fromJson(j), (list) => _payments = list);
      _loadList<SupplierPayment>('supplier_payments_v2', (j) => SupplierPayment.fromJson(j), (list) => _supplierPayments = list);
      _loadList<Invoice>('invoices_v2', (j) => Invoice.fromJson(j), (list) => _invoices = list);
      _loadList<AuditEvent>('audit_events_v2', (j) => AuditEvent.fromJson(j), (list) => _auditEvents = list);
      _expenseApprovalLimit = _prefs?.getInt('expense_approval_limit_v1') ?? 5000;
      _loadList<Map<String, dynamic>>('shop_invoices_v2', (j) => Map<String, dynamic>.from(j), (list) => _shopInvoices = list);
      _loadList<Map<String, dynamic>>('shop_stock_movements_v2', (j) => Map<String, dynamic>.from(j), (list) => _shopStockMovements = list);
      _loadList<Map<String, dynamic>>('employee_performance_v2', (j) => Map<String, dynamic>.from(j), (list) => _employeePerformances = list);
      _loadList<Product>('shop_products_v2', (j) => Product.fromJson(j), (list) => _products = list);
      _loadList<ProductReview>('shop_product_reviews_v2', (j) => ProductReview.fromJson(j), (list) => _productReviews = list);
      _loadList<ProductCategory>('shop_categories_v2', (j) => ProductCategory.fromJson(j), (list) => _productCategories = list);
      _loadList<ShopBanner>('shop_banners_v2', (j) => ShopBanner.fromJson(j), (list) => _shopBanners = list);
      _loadList<DeliveryAddress>('shop_addresses_v2', (j) => DeliveryAddress.fromJson(j), (list) => _addresses = list);
      _loadList<ShopOrder>('shop_orders_v2', (j) => ShopOrder.fromJson(j), (list) => _shopOrders = list);

      final cfgRaw = _prefs?.getString('shop_config_v2');
      if (cfgRaw != null) {
        _shopConfig = ShopConfig.fromJson(Map<String, dynamic>.from(jsonDecode(cfgRaw)));
      }
      final walletRaw = _prefs?.getString('wallet_v2');
      if (walletRaw != null) {
        _wallet = Wallet.fromJson(Map<String, dynamic>.from(jsonDecode(walletRaw)));
      }
      final cartRaw = _prefs?.getString('shop_cart_v2');
      if (cartRaw != null) {
        _userCart = Cart.fromJson(Map<String, dynamic>.from(jsonDecode(cartRaw)));
      }
      _loadList<AppNotification>('notifications_v2', (j) => AppNotification.fromJson(j), (list) => _notifications = list);
      _loadList<AdminAuditLog>('audit_logs_v2', (j) => AdminAuditLog.fromJson(j), (list) => _auditLogs = list);
      _loadList<MaintenanceReminder>('reminders_v2', (j) => MaintenanceReminder.fromJson(j), (list) => _reminders = list);

      _recomputeDistances();
      _seedCloudDiffSnapshots();
      notifyListeners();

      // Initialize Cloud Firestore engine & pull latest cross-device database state
      await CloudFirestoreService.instance.initialize();
      unawaited(syncAllFromCloud());
      if (_authSession.isAuthenticated) {
        _startCloudAutoSyncTimer();
        final curUid = _authSession.currentUser?.id ?? '';
        if (curUid.isNotEmpty) {
          unawaited(PushNotificationService.instance.syncDeviceTokenToCloud(curUid));
        }
      }
    } catch (_) {}
  }

  // Cloud Firestore bidirectional sync

  final CloudFirestoreService _cloud = CloudFirestoreService.instance;
  late final NandhiFirestoreDataService dataService =
      NandhiFirestoreDataService(cloud: _cloud);
  final Map<String, Map<String, String>> _lastSyncedDocSnapshots = {};
  final Set<String> _inFlightBookingIds = <String>{};
  final Map<String, Future<void>> _bookingWriteChains = <String, Future<void>>{};
  Timer? _cloudPollTimer;
  bool _isCloudSyncing = false;

  CloudSyncStatus get cloudSyncStatus => _isCloudSyncing ? CloudSyncStatus.syncing : _cloud.status;
  String get cloudProjectId =>
      _cloud.projectId.isNotEmpty ? _cloud.projectId : CloudFirestoreService.defaultProjectId;
  String get cloudDatabaseId => _cloud.databaseId;
  int get cloudPendingWrites => _cloud.pendingWriteCount;
  String get cloudLastSyncedLabel {
    final dt = _cloud.lastSyncedAt;
    if (dt == null) return _cloud.isConfigured ? 'Cloud Ready' : 'Local Cache';
    return 'Synced ${DateFormat('hh:mm a').format(dt)}';
  }

  static const Map<String, String> _keyToCloudCollection = {
    'workshops_v2': 'workshops',
    'bookings_v2': 'bookings',
    'vehicles_v2': 'vehicles',
    'reminders_v2': 'maintenanceReminders',
    'reviews_v2': 'reviews',
    'coupons_v2': 'coupons',
    'approvals_v2': 'approvalRequests',
    'notifications_v2': 'notifications',
    'broadcasts_v2': 'broadcasts',
    'settlements_v2': 'settlementWithdrawals',
    'audit_logs_v2': 'adminAuditLogs',
    'crm_customers_v2': 'workshopCustomers',
    'crm_reminders_v2': 'serviceReminderLeads',
    'crm_leads_v2': 'customerInquiries',
    'crm_feedback_v2': 'customerFeedbacks',
    'jobcards_v2': 'jobCards',
    'bays_v2': 'workshopBays',
    'inventory_v2': 'inventoryItems',
    'stock_movements_v2': 'stockMovements',
    'suppliers_v2': 'suppliers',
    'purchase_orders_v2': 'purchaseOrders',
    'expenses_v2': 'workshopExpenses',
    'employees_v2': 'workshopEmployees',
    'leaves_v2': 'leaveApplications',
    'attendance_v2': 'dailyAttendance',
    'shop_products_v2': 'products',
    'shop_product_reviews_v2': 'productReviews',
    'shop_categories_v2': 'productCategories',
    'shop_banners_v2': 'banners',
    'shop_orders_v2': 'shopOrders',
    'estimates_v2': 'estimates',
    'goods_receipts_v2': 'goodsReceipts',
    'odometer_readings_v2': 'odometerReadings',
    'payments_v2': 'payments',
    'supplier_payments_v2': 'supplierPayments',
    'invoices_v2': 'invoices',
    'audit_events_v2': 'auditEvents',
    'shop_invoices_v2': 'shopInvoices',
    'shop_stock_movements_v2': 'shopStockMovements',
    'employee_performance_v2': 'employeePerformance',
  };

  void _seedCloudDiffSnapshots() {
    void capture(String col, List<Map<String, dynamic>> docs) {
      final map = <String, String>{};
      for (final d in docs) {
        final id = (d['id'] ?? '').toString();
        if (id.isNotEmpty) map[id] = jsonEncode(d);
      }
      _lastSyncedDocSnapshots[col] = map;
    }

    capture('workshops', _workshops.map((e) => e.toJson()).toList());
    capture('bookings', _bookings.map((e) => e.toJson()).toList());
    capture('vehicles', _vehicles.map((e) => e.toJson()).toList());
    capture('maintenanceReminders', _reminders.map((e) => e.toJson()).toList());
    capture('reviews', _reviews.map((e) => e.toJson()).toList());
    capture('coupons', _coupons.map((e) => e.toJson()).toList());
    capture('approvalRequests', _approvalRequests.map((e) => e.toJson()).toList());
    capture('notifications', _notifications.map((e) => e.toJson()).toList());
    capture('broadcasts', _broadcasts.map((e) => e.toJson()).toList());
    capture('settlementWithdrawals', _settlementWithdrawals.map((e) => e.toJson()).toList());
    capture('adminAuditLogs', _auditLogs.map((e) => e.toJson()).toList());
    capture('workshopCustomers', _workshopCustomers.map((e) => e.toJson()).toList());
    capture('serviceReminderLeads', _reminderLeads.map((e) => e.toJson()).toList());
    capture('customerInquiries', _customerLeads.map((e) => e.toJson()).toList());
    capture('customerFeedbacks', _feedbackRecords.map((e) => e.toJson()).toList());
    capture('jobCards', _jobCards.map((e) => e.toJson()).toList());
    capture('workshopBays', _workshopBays.map((e) => e.toJson()).toList());
    capture('inventoryItems', _inventoryItems.map((e) => e.toJson()).toList());
    capture('stockMovements', _stockMovements.map((e) => e.toJson()).toList());
    capture('suppliers', _suppliers.map((e) => e.toJson()).toList());
    capture('purchaseOrders', _purchaseOrders.map((e) => e.toJson()).toList());
    capture('workshopExpenses', _workshopExpenses.map((e) => e.toJson()).toList());
    capture('workshopEmployees', _workshopEmployees.map((e) => e.toJson()).toList());
    capture('leaveApplications', _leaveApplications.map((e) => e.toJson()).toList());
    capture('dailyAttendance', _attendanceRecords.map((e) => e.toJson()).toList());
    capture('estimates', _estimates.map((e) => e.toJson()).toList());
    capture('goodsReceipts', _goodsReceipts.map((e) => e.toJson()).toList());
    capture('odometerReadings', _odometerReadings.map((e) => e.toJson()).toList());
    capture('payments', _payments.map((e) => e.toJson()).toList());
    capture('supplierPayments', _supplierPayments.map((e) => e.toJson()).toList());
    capture('invoices', _invoices.map((e) => e.toJson()).toList());
    capture('auditEvents', _auditEvents.map((e) => e.toJson()).toList());
    capture('employeePerformance', _employeePerformances);
    capture('products', _products.map((e) => e.toJson()).toList());
    capture('productReviews', _productReviews.map((e) => e.toJson()).toList());
    capture('productCategories', _productCategories.map((e) => e.toJson()).toList());
    capture('banners', _shopBanners.map((e) => e.toJson()).toList());
    capture('shopOrders', _shopOrders.map((e) => e.toJson()).toList());
  }

  bool _isTechnicianStaffRole() {
    if (_authSession.currentUser?.role != UserRole.workshopPartner) return false;
    return _activeStaffRole == EmployeeRole.technician ||
        _activeStaffRole == EmployeeRole.masterTechnician ||
        _activeStaffRole == EmployeeRole.acElectricalSpecialist ||
        _activeStaffRole == EmployeeRole.alignmentTechnician;
  }

  bool _hasUnsyncedLocalDiff(String collection, List<Map<String, dynamic>> currentDocs) {
    final prev = _lastSyncedDocSnapshots[collection];
    if (prev == null) return currentDocs.isNotEmpty;
    if (prev.isEmpty && currentDocs.isEmpty) return false;
    for (final d in currentDocs) {
      final id = (d['id'] ?? '').toString();
      if (id.isEmpty) continue;
      if (prev[id] != jsonEncode(d)) return true;
    }
    return false;
  }

  void _startCloudAutoSyncTimer() {
    _cloudPollTimer?.cancel();
    _cloudPollTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (_authSession.isAuthenticated) {
        unawaited(syncAllFromCloud(silent: true));
      }
    });
  }

  void _stopCloudAutoSyncTimer() {
    _cloudPollTimer?.cancel();
    _cloudPollTimer = null;
  }

  Future<bool> syncAllFromCloud({bool silent = false}) async {
    if (_isCloudSyncing) return false;
    _isCloudSyncing = true;
    if (!silent) notifyListeners();
    var anyRemoteSuccess = false;
    try {
      await _cloud.initialize();
      await _cloud.flushPendingWrites();

      Future<void> pullList<T>(
        String collection,
        String cacheKey,
        T Function(Map<String, dynamic>) fromJson,
        void Function(List<T>) setter,
        List<Map<String, dynamic>> Function() currentJson, {
        bool allowClearWhenEmpty = true,
      }) async {
        final remoteDocs = await _cloud.listCollection(collection);
        if (remoteDocs == null) return;
        anyRemoteSuccess = true;
        if (remoteDocs.isEmpty) {
          if (allowClearWhenEmpty &&
              _cloud.hasAuthToken &&
              _cloud.pendingWriteCount == 0 &&
              !_hasUnsyncedLocalDiff(collection, currentJson())) {
            setter(<T>[]);
            _lastSyncedDocSnapshots[collection] = <String, String>{};
            try {
              _prefs?.setString(cacheKey, jsonEncode(const []));
            } catch (_) {}
          }
          return;
        }
        final parsed = <T>[];
        final snap = <String, String>{};
        for (final doc in remoteDocs) {
          try {
            final item = fromJson(doc);
            parsed.add(item);
            final id = (doc['id'] ?? '').toString();
            if (id.isNotEmpty) snap[id] = jsonEncode(doc);
          } catch (_) {}
        }
        if (parsed.isNotEmpty) {
          setter(parsed);
          _lastSyncedDocSnapshots[collection] = snap;
          try {
            _prefs?.setString(cacheKey, jsonEncode(currentJson()));
          } catch (_) {}
        }
      }

      final isAdmin = _authSession.currentUser?.role == UserRole.admin;
      final isWorkshopPartner = _authSession.currentUser?.role == UserRole.workshopPartner;
      final partnerWorkshopId = (_authSession.currentUser?.workshopId ?? '').trim().isNotEmpty
          ? _authSession.currentUser!.workshopId!.trim()
          : 'ws_1';
      final firebaseUid = _cloud.firebaseUid ?? '';

      Future<void> pullActiveProductsForCustomer() async {
        final res = await dataService.shop.listActiveProducts();
        if (!res.isSuccess) return;
        anyRemoteSuccess = true;
        final items = res.data ?? const <Product>[];
        final byId = <String, Product>{for (final p in items) p.id: p};
        if (isWorkshopPartner && _cloud.hasAuthToken && partnerWorkshopId.isNotEmpty) {
          try {
            final wsProds = await _cloud.queryCollectionStrict(
              'products',
              filters: [FirestoreQueryFilter(field: 'workshopId', value: partnerWorkshopId)],
              limit: 200,
            );
            for (final doc in wsProds) {
              try {
                final p = Product.fromJson(doc);
                byId[p.id] = p;
              } catch (_) {}
            }
          } catch (_) {}
        }
        if (byId.isEmpty && items.isEmpty) return;
        _products = byId.values.toList();
        _lastSyncedDocSnapshots['products'] = {
          for (final p in _products) p.id: jsonEncode(p.toJson()),
        };
        try {
          _prefs?.setString('shop_products_v2', jsonEncode(_products.map((e) => e.toJson()).toList()));
        } catch (_) {}
      }

      // Public / Shared Catalog Collections
      await Future.wait([
        pullList<Workshop>('workshops', 'workshops_v2', Workshop.fromJson, (l) => _workshops = l,
            () => _workshops.map((e) => e.toJson()).toList()),
        if (isAdmin)
          pullList<Product>('products', 'shop_products_v2', Product.fromJson, (l) => _products = l,
              () => _products.map((e) => e.toJson()).toList())
        else
          pullActiveProductsForCustomer(),
        pullList<ProductCategory>('productCategories', 'shop_categories_v2', ProductCategory.fromJson,
            (l) => _productCategories = l, () => _productCategories.map((e) => e.toJson()).toList()),
        pullList<ShopBanner>('banners', 'shop_banners_v2', ShopBanner.fromJson, (l) => _shopBanners = l,
            () => _shopBanners.map((e) => e.toJson()).toList()),
        pullList<Review>('reviews', 'reviews_v2', Review.fromJson, (l) => _reviews = l,
            () => _reviews.map((e) => e.toJson()).toList()),
        pullList<ProductReview>('productReviews', 'shop_product_reviews_v2', ProductReview.fromJson,
            (l) => _productReviews = l, () => _productReviews.map((e) => e.toJson()).toList()),
      ]);

      final remoteShopCfg = await _cloud.getDocument('shopConfig', 'default');
      if (remoteShopCfg != null) {
        anyRemoteSuccess = true;
        try {
          _shopConfig = ShopConfig.fromJson(remoteShopCfg);
          _prefs?.setString('shop_config_v2', jsonEncode(_shopConfig.toJson()));
        } catch (_) {}
      }

      // Authenticated Role-Wide Cloud Collections (Customer + Workshop + CRM/ERP/HRMS + Admin)
      if (_authSession.isAuthenticated) {
        final uid = firebaseUid.isNotEmpty ? firebaseUid : (_authSession.currentUser?.id ?? '');

        Future<void> pullPartnerShopOrdersScoped() async {
          if (firebaseUid.isEmpty || partnerWorkshopId.isEmpty) return;
          try {
            final docs = await _cloud.queryCollectionStrict(
              FirestoreCollections.shopOrders,
              filters: [
                FirestoreQueryFilter(
                  field: 'sellerWorkshopIds',
                  op: 'ARRAY_CONTAINS',
                  value: partnerWorkshopId,
                ),
              ],
              limit: 200,
            );
            anyRemoteSuccess = true;
            final items = <ShopOrder>[];
            for (final doc in docs) {
              try {
                items.add(ShopOrder.fromJson(doc));
              } catch (_) {}
            }
            _shopOrders = items;
            _lastSyncedDocSnapshots['shopOrders'] = {
              for (final o in items) o.id: jsonEncode(o.toJson()),
            };
            try {
              _prefs?.setString('shop_orders_v2', jsonEncode(_shopOrders.map((e) => e.toJson()).toList()));
            } catch (_) {}
          } catch (_) {}
        }

        Future<void> pullCustomerOrdersScoped() async {
          if (firebaseUid.isEmpty) return;
          final res = await dataService.shop.listCustomerOrders(firebaseUid);
          if (!res.isSuccess) return;
          anyRemoteSuccess = true;
          final items = res.data ?? const <ShopOrder>[];
          _shopOrders = items;
          _lastSyncedDocSnapshots['shopOrders'] = {
            for (final o in items) o.id: jsonEncode(o.toJson()),
          };
          try {
            _prefs?.setString('shop_orders_v2', jsonEncode(_shopOrders.map((e) => e.toJson()).toList()));
          } catch (_) {}
        }

        void mergeSyncedBookings(List<Booking> items) {
          if (items.isEmpty) return;
          final byId = <String, Booking>{for (final b in _bookings) b.id: b};
          final remoteMap = <String, Booking>{for (final b in items) b.id: b};
          final merged = <Booking>[];
          final seen = <String>{};

          for (final remote in items) {
            seen.add(remote.id);
            if (_inFlightBookingIds.contains(remote.id) && byId.containsKey(remote.id)) {
              // Keep optimistic state until in-flight payment / status mutation completes.
              merged.add(byId[remote.id]!);
            } else {
              merged.add(remote);
            }
          }
          for (final local in _bookings) {
            if (!seen.contains(local.id) && _inFlightBookingIds.contains(local.id)) {
              merged.insert(0, local);
            }
          }

          _bookings = merged;
          _lastSyncedDocSnapshots['bookings'] = {
            for (final b in merged)
              b.id: jsonEncode((remoteMap[b.id] ?? b).toJson()),
          };
          try {
            _prefs?.setString('bookings_v2', jsonEncode(_bookings.map((e) => e.toJson()).toList()));
          } catch (_) {}
        }

        Future<void> pullCustomerBookingsScoped() async {
          if (firebaseUid.isEmpty) return;
          final res = await dataService.shop.listCustomerBookings(firebaseUid);
          if (!res.isSuccess) return;
          anyRemoteSuccess = true;
          mergeSyncedBookings(res.data ?? const <Booking>[]);
        }

        Future<void> pullWorkshopBookingsScoped() async {
          if (firebaseUid.isEmpty || partnerWorkshopId.isEmpty) return;
          final res = await dataService.shop.listWorkshopBookings(partnerWorkshopId);
          if (!res.isSuccess) return;
          anyRemoteSuccess = true;
          mergeSyncedBookings(res.data ?? const <Booking>[]);
        }

        Future<void> pullAllBookingsForAdmin() async {
          final remoteDocs = await _cloud.listCollection('bookings');
          if (remoteDocs == null) return;
          anyRemoteSuccess = true;
          final items = <Booking>[];
          for (final doc in remoteDocs) {
            try {
              items.add(Booking.fromJson(doc));
            } catch (_) {}
          }
          mergeSyncedBookings(items);
        }

        Future<void> pullScopedQuery<T>(
          String collection,
          String cacheKey,
          String filterField,
          String filterValue,
          T Function(Map<String, dynamic>) fromJson,
          void Function(List<T>) setter,
          List<Map<String, dynamic>> Function() currentJson,
        ) async {
          if (firebaseUid.isEmpty || filterValue.isEmpty) return;
          try {
            final docs = await _cloud.queryCollectionStrict(
              collection,
              filters: [FirestoreQueryFilter(field: filterField, value: filterValue)],
              limit: 200,
            );
            anyRemoteSuccess = true;
            if (docs.isEmpty) {
              if (_cloud.hasAuthToken &&
                  _cloud.pendingWriteCount == 0 &&
                  !_hasUnsyncedLocalDiff(collection, currentJson())) {
                setter(<T>[]);
                _lastSyncedDocSnapshots[collection] = <String, String>{};
                try {
                  _prefs?.setString(cacheKey, jsonEncode(const []));
                } catch (_) {}
              }
              return;
            }
            final parsed = <T>[];
            final snap = <String, String>{};
            for (final doc in docs) {
              try {
                final item = fromJson(doc);
                parsed.add(item);
                final id = (doc['id'] ?? '').toString();
                if (id.isNotEmpty) snap[id] = jsonEncode(doc);
              } catch (_) {}
            }
            if (parsed.isNotEmpty) {
              setter(parsed);
              _lastSyncedDocSnapshots[collection] = snap;
              try {
                _prefs?.setString(cacheKey, jsonEncode(currentJson()));
              } catch (_) {}
            }
          } catch (e) {
            handleFirestoreError(
              e,
              FirestoreOperationType.list,
              collection,
              cloudOverride: _cloud,
            );
          }
        }

        Future<void> pullJobCardsForWorkshopOrTech() async {
          if (firebaseUid.isEmpty || partnerWorkshopId.isEmpty) return;
          final res = await dataService.operations.listJobCardsForWorkshopOrTech(
            workshopId: partnerWorkshopId,
            firebaseUid: firebaseUid,
            forceTechnicianScope: _isTechnicianStaffRole(),
          );
          if (!res.isSuccess) return;
          anyRemoteSuccess = true;
          final docs = res.data ?? const <Map<String, dynamic>>[];
          if (docs.isEmpty) {
            if (_cloud.hasAuthToken &&
                _cloud.pendingWriteCount == 0 &&
                !_hasUnsyncedLocalDiff('jobCards', _jobCards.map((e) => e.toJson()).toList())) {
              _jobCards = <JobCard>[];
              _lastSyncedDocSnapshots['jobCards'] = <String, String>{};
              try {
                _prefs?.setString('jobcards_v2', jsonEncode(const []));
              } catch (_) {}
            }
            return;
          }
          final parsed = <JobCard>[];
          final snap = <String, String>{};
          for (final doc in docs) {
            try {
              final jc = JobCard.fromJson(doc);
              parsed.add(jc);
              final id = (doc['id'] ?? '').toString();
              if (id.isNotEmpty) snap[id] = jsonEncode(doc);
            } catch (_) {}
          }
          if (parsed.isNotEmpty) {
            _jobCards = parsed;
            _lastSyncedDocSnapshots['jobCards'] = snap;
            try {
              _prefs?.setString('jobcards_v2', jsonEncode(_jobCards.map((e) => e.toJson()).toList()));
            } catch (_) {}
          }
        }

        Future<void> pullCollectionForRole<T>(
          String collection,
          String cacheKey,
          T Function(Map<String, dynamic>) fromJson,
          void Function(List<T>) setter,
          List<Map<String, dynamic>> Function() currentJson, {
          String? workshopFilterField,
          String? customerFilterField,
        }) async {
          if (isAdmin) {
            await pullList<T>(collection, cacheKey, fromJson, setter, currentJson);
          } else if (isWorkshopPartner && workshopFilterField != null && partnerWorkshopId.isNotEmpty) {
            await pullScopedQuery<T>(
              collection,
              cacheKey,
              workshopFilterField,
              partnerWorkshopId,
              fromJson,
              setter,
              currentJson,
            );
          } else if (customerFilterField != null && firebaseUid.isNotEmpty) {
            await pullScopedQuery<T>(
              collection,
              cacheKey,
              customerFilterField,
              firebaseUid,
              fromJson,
              setter,
              currentJson,
            );
          }
        }

        await Future.wait([
          if (isAdmin)
            pullAllBookingsForAdmin()
          else if (isWorkshopPartner)
            pullWorkshopBookingsScoped()
          else
            pullCustomerBookingsScoped(),
          pullCollectionForRole<Vehicle>('vehicles', 'vehicles_v2', Vehicle.fromJson, (l) => _vehicles = l,
              () => _vehicles.map((e) => e.toJson()).toList(),
              customerFilterField: 'userId'),
          pullCollectionForRole<MaintenanceReminder>('maintenanceReminders', 'reminders_v2', MaintenanceReminder.fromJson,
              (l) => _reminders = l, () => _reminders.map((e) => e.toJson()).toList(),
              customerFilterField: 'userId'),
          pullList<OfferCoupon>('coupons', 'coupons_v2', OfferCoupon.fromJson, (l) => _coupons = l,
              () => _coupons.map((e) => e.toJson()).toList()),
          pullList<BroadcastNotification>('broadcasts', 'broadcasts_v2', BroadcastNotification.fromJson,
              (l) => _broadcasts = l, () => _broadcasts.map((e) => e.toJson()).toList()),
          pullCollectionForRole<AppNotification>('notifications', 'notifications_v2', AppNotification.fromJson,
              (l) => _notifications = l, () => _notifications.map((e) => e.toJson()).toList(),
              workshopFilterField: 'workshopId', customerFilterField: 'recipientUserId'),
          pullCollectionForRole<ApprovalRequest>('approvalRequests', 'approvals_v2', ApprovalRequest.fromJson,
              (l) => _approvalRequests = l, () => _approvalRequests.map((e) => e.toJson()).toList(),
              workshopFilterField: 'workshopId', customerFilterField: 'userId'),
          if (isAdmin)
            pullList<WorkshopRegistrationRequest>(
              'workshopRegistrations',
              'workshop_registrations_v2',
              WorkshopRegistrationRequest.fromJson,
              (l) {
                l.sort((a, b) {
                  if (a.status == ApprovalStatus.pending && b.status != ApprovalStatus.pending) return -1;
                  if (a.status != ApprovalStatus.pending && b.status == ApprovalStatus.pending) return 1;
                  return b.referenceNumber.compareTo(a.referenceNumber);
                });
                _workshopRegistrations = l;
              },
              () => _workshopRegistrations.map((e) => e.toJson()).toList(),
            ),
          pullCollectionForRole<Estimate>('estimates', 'estimates_v2', Estimate.fromJson,
              (l) => _estimates = l, () => _estimates.map((e) => e.toJson()).toList(),
              workshopFilterField: 'workshopId', customerFilterField: 'customerId'),
          pullCollectionForRole<OdometerReading>('odometerReadings', 'odometer_readings_v2', OdometerReading.fromJson,
              (l) => _odometerReadings = l, () => _odometerReadings.map((e) => e.toJson()).toList(),
              workshopFilterField: 'workshopId', customerFilterField: 'customerId'),
          pullCollectionForRole<Payment>('payments', 'payments_v2', Payment.fromJson,
              (l) => _payments = l, () => _payments.map((e) => e.toJson()).toList(),
              workshopFilterField: 'workshopId', customerFilterField: 'customerId'),
          pullCollectionForRole<Invoice>('invoices', 'invoices_v2', Invoice.fromJson,
              (l) => _invoices = l, () => _invoices.map((e) => e.toJson()).toList(),
              workshopFilterField: 'workshopId', customerFilterField: 'customerId'),
          pullCollectionForRole<Map<String, dynamic>>('shopInvoices', 'shop_invoices_v2', (j) => Map<String, dynamic>.from(j),
              (l) => _shopInvoices = l, () => _shopInvoices,
              customerFilterField: 'customerId'),
          if (isAdmin || isWorkshopPartner) ...[
            pullCollectionForRole<GoodsReceipt>('goodsReceipts', 'goods_receipts_v2', GoodsReceipt.fromJson,
                (l) => _goodsReceipts = l, () => _goodsReceipts.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<SupplierPayment>('supplierPayments', 'supplier_payments_v2', SupplierPayment.fromJson,
                (l) => _supplierPayments = l, () => _supplierPayments.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<AuditEvent>('auditEvents', 'audit_events_v2', AuditEvent.fromJson,
                (l) => _auditEvents = l, () => _auditEvents.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            if (isAdmin)
              pullList<Map<String, dynamic>>('shopStockMovements', 'shop_stock_movements_v2',
                  (j) => Map<String, dynamic>.from(j), (l) => _shopStockMovements = l, () => _shopStockMovements),
            pullCollectionForRole<Map<String, dynamic>>('employeePerformance', 'employee_performance_v2',
                (j) => Map<String, dynamic>.from(j), (l) => _employeePerformances = l, () => _employeePerformances,
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<SettlementWithdrawal>('settlementWithdrawals', 'settlements_v2', SettlementWithdrawal.fromJson,
                (l) => _settlementWithdrawals = l, () => _settlementWithdrawals.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<WorkshopCustomer>('workshopCustomers', 'crm_customers_v2', WorkshopCustomer.fromJson,
                (l) => _workshopCustomers = l, () => _workshopCustomers.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<ServiceReminderLead>('serviceReminderLeads', 'crm_reminders_v2', ServiceReminderLead.fromJson,
                (l) => _reminderLeads = l, () => _reminderLeads.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<CustomerInquiryLead>('customerInquiries', 'crm_leads_v2', CustomerInquiryLead.fromJson,
                (l) => _customerLeads = l, () => _customerLeads.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<CustomerFeedbackRecord>('customerFeedbacks', 'crm_feedback_v2', CustomerFeedbackRecord.fromJson,
                (l) => _feedbackRecords = l, () => _feedbackRecords.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<WorkshopBay>('workshopBays', 'bays_v2', WorkshopBay.fromJson, (l) => _workshopBays = l,
                () => _workshopBays.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            if (isAdmin)
              pullList<JobCard>('jobCards', 'jobcards_v2', JobCard.fromJson, (l) => _jobCards = l,
                  () => _jobCards.map((e) => e.toJson()).toList())
            else
              pullJobCardsForWorkshopOrTech(),
            pullCollectionForRole<SparePartInventoryItem>('inventoryItems', 'inventory_v2', SparePartInventoryItem.fromJson,
                (l) => _inventoryItems = l, () => _inventoryItems.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<StockMovement>('stockMovements', 'stock_movements_v2', StockMovement.fromJson,
                (l) => _stockMovements = l, () => _stockMovements.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<Supplier>('suppliers', 'suppliers_v2', Supplier.fromJson, (l) => _suppliers = l,
                () => _suppliers.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<PurchaseOrder>('purchaseOrders', 'purchase_orders_v2', PurchaseOrder.fromJson,
                (l) => _purchaseOrders = l, () => _purchaseOrders.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<WorkshopExpense>('workshopExpenses', 'expenses_v2', WorkshopExpense.fromJson,
                (l) => _workshopExpenses = l, () => _workshopExpenses.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<WorkshopEmployee>('workshopEmployees', 'employees_v2', WorkshopEmployee.fromJson,
                (l) => _workshopEmployees = l, () => _workshopEmployees.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<LeaveApplication>('leaveApplications', 'leaves_v2', LeaveApplication.fromJson,
                (l) => _leaveApplications = l, () => _leaveApplications.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
            pullCollectionForRole<AttendanceRecord>('dailyAttendance', 'attendance_v2', AttendanceRecord.fromJson,
                (l) => _attendanceRecords = l, () => _attendanceRecords.map((e) => e.toJson()).toList(),
                workshopFilterField: 'workshopId'),
          ],
          if (isAdmin)
            pullList<AdminAuditLog>('adminAuditLogs', 'audit_logs_v2', AdminAuditLog.fromJson, (l) => _auditLogs = l,
                () => _auditLogs.map((e) => e.toJson()).toList()),
          if (isAdmin)
            pullList<ShopOrder>('shopOrders', 'shop_orders_v2', ShopOrder.fromJson, (l) => _shopOrders = l,
                () => _shopOrders.map((e) => e.toJson()).toList())
          else if (isWorkshopPartner)
            pullPartnerShopOrdersScoped()
          else
            pullCustomerOrdersScoped(),
        ]);

        if (uid.isNotEmpty) {
          if (firebaseUid.isNotEmpty) {
            try {
              final remoteUser = await _cloud.getDocumentStrict('users', firebaseUid);
              if (remoteUser != null && _authSession.currentUser != null) {
                final curU = _authSession.currentUser!;
                final uName = (remoteUser['name'] ?? '').toString().trim();
                final uPhone = (remoteUser['phone'] ?? '').toString().trim();
                final uEmail = (remoteUser['email'] ?? '').toString().trim();
                final uWsId = (remoteUser['workshopId'] ?? '').toString().trim();
                final nextUser = curU.copyWith(
                  name: uName.isNotEmpty ? uName : curU.name,
                  phone: uPhone.isNotEmpty ? uPhone : curU.phone,
                  email: uEmail.isNotEmpty ? uEmail : curU.email,
                  workshopId: uWsId.isNotEmpty ? uWsId : curU.workshopId,
                );
                _authSession = AuthSession(
                  currentUser: nextUser,
                  isAuthenticated: true,
                  token: _authSession.token,
                );
                _prefs?.setString('auth_session', jsonEncode(_authSession.toJson()));
              }
            } catch (_) {}
          }

          if (firebaseUid.isNotEmpty && firebaseUid == uid) {
            final cartRes = await dataService.shop.getUserCart(uid);
            if (cartRes.isSuccess && cartRes.data != null) {
              _userCart = cartRes.data!;
              _prefs?.setString('shop_cart_v2', jsonEncode(_userCart.toJson()));
            }
          } else {
            final remoteCart = await _cloud.getDocument('carts', uid);
            if (remoteCart != null) {
              try {
                _userCart = Cart.fromJson(remoteCart);
                _prefs?.setString('shop_cart_v2', jsonEncode(_userCart.toJson()));
              } catch (_) {}
            }
          }
          try {
            final addrDocs = await _cloud.queryCollectionStrict('addresses/$uid/items', limit: 50);
            if (addrDocs.isNotEmpty) {
              final parsedAddrs = addrDocs.map((d) => DeliveryAddress.fromJson(d)).toList();
              _addresses = parsedAddrs;
              _lastSyncedDocSnapshots['addresses/$uid/items'] = {
                for (final a in parsedAddrs) a.id: jsonEncode(a.toJson()),
              };
              _prefs?.setString('shop_addresses_v2', jsonEncode(parsedAddrs.map((e) => e.toJson()).toList()));
            }
          } catch (_) {}
          final remoteWallet = await _cloud.getDocument('wallets', uid);
          if (remoteWallet != null) {
            try {
              _wallet = Wallet.fromJson(remoteWallet);
              _prefs?.setString('wallet_v2', jsonEncode(_wallet.toJson()));
            } catch (_) {}
          }
          final remoteWish = await _cloud.getDocument('wishlists', uid);
          if (remoteWish != null && remoteWish['productIds'] is List) {
            _wishlistProductIds = (remoteWish['productIds'] as List).map((e) => e.toString()).toSet();
            _prefs?.setStringList('shop_wishlist_ids', _wishlistProductIds.toList());
          }
          final remotePrefs = await _cloud.getDocument('userPreferences', uid);
          if (remotePrefs != null) {
            final loc = (remotePrefs['currentLocation'] ?? '').toString().trim();
            if (loc.isNotEmpty) {
              _currentLocation = loc;
              _prefs?.setString('current_location', loc);
            }
            if (remotePrefs['dismissedBroadcasts'] is List) {
              _dismissedBroadcastIds.addAll(
                (remotePrefs['dismissedBroadcasts'] as List).map((e) => e.toString()),
              );
            }
            if (remotePrefs['scratchCards'] is List) {
              try {
                final cards = (remotePrefs['scratchCards'] as List)
                    .whereType<Map>()
                    .map((m) => ScratchCard.fromJson(Map<String, dynamic>.from(m)))
                    .toList();
                if (cards.isNotEmpty) _scratchCards = cards;
              } catch (_) {}
            }
          }
        }
      }

      _recomputeDistances();
      return anyRemoteSuccess;
    } catch (_) {
      return false;
    } finally {
      _isCloudSyncing = false;
      notifyListeners();
    }
  }

  /// Pushes all local records for the current workspace/user up to Cloud Firestore.
  Future<void> pushAllLocalToCloud() async {
    if (!_cloud.isConfigured) await _cloud.initialize();
    await _cloud.ensureFreshToken();
    await _cloud.flushPendingWrites();

    final isAdmin = _authSession.currentUser?.role == UserRole.admin;
    final futures = <Future<void>>[];

    void pushDocs(String col, List<Map<String, dynamic>> docs) {
      for (final d in docs) {
        final id = (d['id'] ?? '').toString();
        if (id.isEmpty) continue;
        if (col == FirestoreCollections.bookings) {
          futures.add(_enqueueBookingCloudSave(id, d));
        } else if (col == FirestoreCollections.shopOrders) {
          final order = ShopOrder.fromJson(d);
          futures.add(
            _cloud
                .createDocumentStrict(
                  collectionPath: FirestoreCollections.shopOrders,
                  docId: id,
                  fields: order.toFirestoreMap(),
                  serverTimestampFields: const ['createdAt', 'updatedAt'],
                )
                .catchError((_) {}),
          );
        } else {
          futures.add(_cloud.upsertDocument(col, id, d).then((_) {}));
        }
      }
    }

    for (final ws in _workshops) {
      final raw = ws.toJson();
      final payload = isAdmin
          ? raw
          : (Map<String, dynamic>.from(raw)
            ..remove('rating')
            ..remove('reviewCount')
            ..remove('isVerified')
            ..remove('isGstVerified')
            ..remove('isGstUnregistered')
            ..remove('unsettledEarnings')
            ..remove('approvalStatus')
            ..remove('isProEnabled')
            ..remove('isShopEnabled')
            ..remove('ownerUserId'));
      futures.add(_cloud.upsertDocument('workshops', ws.id, payload).then((_) {}));
    }

    pushDocs('bookings', _bookings.map((e) => e.toJson()).toList());
    pushDocs('vehicles', _vehicles.map((e) => e.toJson()).toList());
    pushDocs('maintenanceReminders', _reminders.map((e) => e.toJson()).toList());
    pushDocs('workshopCustomers', _workshopCustomers.map((e) => e.toJson()).toList());
    pushDocs('serviceReminderLeads', _reminderLeads.map((e) => e.toJson()).toList());
    pushDocs('customerInquiries', _customerLeads.map((e) => e.toJson()).toList());
    pushDocs('customerFeedbacks', _feedbackRecords.map((e) => e.toJson()).toList());
    pushDocs('workshopBays', _workshopBays.map((e) => e.toJson()).toList());
    pushDocs('jobCards', _jobCards.map((e) => e.toJson()).toList());
    pushDocs('estimates', _estimates.map((e) => e.toJson()).toList());
    pushDocs('invoices', _invoices.map((e) => e.toJson()).toList());
    pushDocs('payments', _payments.map((e) => e.toJson()).toList());
    pushDocs('odometerReadings', _odometerReadings.map((e) => e.toJson()).toList());
    pushDocs('inventoryItems', _inventoryItems.map((e) => e.toJson()).toList());
    pushDocs('stockMovements', _stockMovements.map((e) => e.toJson()).toList());
    pushDocs('suppliers', _suppliers.map((e) => e.toJson()).toList());
    pushDocs('purchaseOrders', _purchaseOrders.map((e) => e.toJson()).toList());
    pushDocs('goodsReceipts', _goodsReceipts.map((e) => e.toJson()).toList());
    pushDocs('supplierPayments', _supplierPayments.map((e) => e.toJson()).toList());
    pushDocs('workshopExpenses', _workshopExpenses.map((e) => e.toJson()).toList());
    pushDocs('workshopEmployees', _workshopEmployees.map((e) => e.toJson()).toList());
    pushDocs('dailyAttendance', _attendanceRecords.map((e) => e.toJson()).toList());
    pushDocs('leaveApplications', _leaveApplications.map((e) => e.toJson()).toList());
    pushDocs('employeePerformance', _employeePerformances);
    pushDocs('auditEvents', _auditEvents.map((e) => e.toJson()).toList());
    pushDocs('settlementWithdrawals', _settlementWithdrawals.map((e) => e.toJson()).toList());
    pushDocs('approvalRequests', _approvalRequests.map((e) => e.toJson()).toList());
    pushDocs('products', _products.map((e) => e.toJson()).toList());
    pushDocs('shopOrders', _shopOrders.map((e) => e.toJson()).toList());

    await Future.wait(futures);
    notifyListeners();
  }

  void _syncKeyToCloud(String key, Object value) {
    if (!_cloud.isConfigured) return;

    final uid = _cloud.firebaseUid ?? _authSession.currentUser?.id ?? '';
    if (key == 'auth_session' && value is Map) {
      if (!_cloud.hasAuthToken) return;
      final userMap = value['currentUser'];
      if (userMap is Map) {
        final user = User.fromJson(Map<String, dynamic>.from(userMap));
        final docId = (_cloud.firebaseUid ?? '').trim();
        if (docId.isNotEmpty) {
          unawaited(
            _cloud
                .patchDocumentStrict(
                  collectionPath: 'users',
                  docId: docId,
                  fields: <String, dynamic>{
                    'uid': docId,
                    'name': user.name.trim(),
                    if (user.email.trim().isNotEmpty) 'email': user.email.trim(),
                    if (user.phone.trim().isNotEmpty) 'phone': user.phone.trim(),
                    if (user.role == UserRole.customer) 'role': 'CUSTOMER',
                    if ((user.workshopId ?? '').trim().isNotEmpty) 'workshopId': user.workshopId!.trim(),
                  },
                  serverTimestampFields: const ['updatedAt'],
                  requireExists: false,
                )
                .catchError((err) {
                  debugPrint('User profile cloud sync warning: $err');
                }),
          );
        }
      }
      return;
    }
    if (key == 'shop_config_v2' && value is Map) {
      unawaited(_cloud.upsertDocument('shopConfig', 'default', Map<String, dynamic>.from(value)));
      return;
    }
    if (key == 'shop_cart_v2' && value is Map && uid.isNotEmpty) {
      final cart = Cart.fromJson(Map<String, dynamic>.from(value)).copyWith(uid: uid);
      unawaited(
        _cloud.upsertDocument(
          FirestoreCollections.carts,
          uid,
          cart.toFirestoreMap(overrideUid: uid),
        ),
      );
      return;
    }
    if (key == 'wallet_v2' && value is Map && uid.isNotEmpty) {
      unawaited(_cloud.upsertDocument('wallets', uid, Map<String, dynamic>.from(value)));
      return;
    }
    if (key == 'shop_addresses_v2' && value is List && uid.isNotEmpty) {
      final col = 'addresses/$uid/items';
      _diffAndSyncCollection(col, value);
      return;
    }

    final col = _keyToCloudCollection[key];
    if (col != null && value is List) {
      _diffAndSyncCollection(col, value);
    }
  }

  /// Waits until a booking has been written to the cloud, so server-side payment
  /// validation (amount / ownership) can find it.
  Future<void> awaitBookingCloudSave(String bookingId) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final chain = _bookingWriteChains[bookingId];
    if (chain != null) {
      try {
        await chain;
      } catch (_) {}
    }
  }

  Future<void> _enqueueBookingCloudSave(String bookingId, Map<String, dynamic> rawMap) async {
    if (!_cloud.hasAuthToken) return;
    _inFlightBookingIds.add(bookingId);
    final prevChain = _bookingWriteChains[bookingId] ?? Future<void>.value();
    late final Future<void> nextChain;
    nextChain = prevChain.catchError((_) {}).then((_) async {
      try {
        final booking = Booking.fromJson(rawMap);
        final res = await dataService.shop.saveBookingState(booking);
        if (!res.isSuccess) {
          // Queue offline fallback if transient network issue, without mutating customerId
          final sanitized = Map<String, dynamic>.from(booking.toJson());
          final label = (sanitized.remove('createdAt') ?? '').toString().trim();
          if (label.isNotEmpty) sanitized['createdAtLabel'] = label;
          if ((sanitized['customerId'] ?? '').toString().trim().isEmpty) {
            sanitized.remove('customerId');
          }
          sanitized['paymentStatus'] = booking.isPaid ? 'PAID' : 'PENDING';
          sanitized['paidAmount'] = booking.isPaid ? booking.totalAmount : 0;
          await _cloud.upsertDocument(
            FirestoreCollections.bookings,
            bookingId,
            sanitized,
          );
        }
      } catch (_) {}
    }).whenComplete(() {
      if (identical(_bookingWriteChains[bookingId], nextChain)) {
        _bookingWriteChains.remove(bookingId);
        _inFlightBookingIds.remove(bookingId);
      }
    });
    _bookingWriteChains[bookingId] = nextChain;
    await nextChain;
  }

  void _diffAndSyncCollection(String collection, List rawList) {
    final prev = _lastSyncedDocSnapshots[collection] ?? const <String, String>{};
    final next = <String, String>{};
    final changed = <String, Map<String, dynamic>>{};

    for (final entry in rawList) {
      if (entry is! Map) continue;
      final map = Map<String, dynamic>.from(entry);
      final docId = (map['id'] ?? '').toString();
      if (docId.isEmpty) continue;
      final encoded = jsonEncode(map);
      next[docId] = encoded;
      if (prev[docId] != encoded) {
        changed[docId] = map;
      }
    }

    final deletedIds = CloudFirestoreService.isDeleteProhibitedCollection(collection)
        ? const <String>[]
        : prev.keys.where((id) => !next.containsKey(id)).toList();

    final isAdmin = _authSession.currentUser?.role == UserRole.admin;
    if (!_cloud.hasAuthToken) {
      for (final e in changed.entries) {
        var queuedPayload = e.value;
        if (collection == 'workshops' && !isAdmin) {
          queuedPayload = Map<String, dynamic>.from(e.value)
            ..remove('rating')
            ..remove('reviewCount')
            ..remove('isVerified')
            ..remove('isGstVerified')
            ..remove('isGstUnregistered')
            ..remove('unsettledEarnings')
            ..remove('approvalStatus')
            ..remove('isProEnabled')
            ..remove('isShopEnabled')
            ..remove('ownerUserId');
        }
        unawaited(_cloud.upsertDocument(collection, e.key, queuedPayload, queueOnFailure: true));
      }
      for (final id in deletedIds) {
        unawaited(_cloud.deleteDocument(collection, id, queueOnFailure: true));
      }
      _lastSyncedDocSnapshots[collection] = next;
      return;
    }

    _lastSyncedDocSnapshots[collection] = next;
    for (final e in changed.entries) {
      if (collection == 'workshops') {
        final ws = Workshop.fromJson(e.value);
        final sharedPartnerFields = <String, dynamic>{
          'id': ws.id,
          'name': ws.name,
          'ownerName': ws.ownerName,
          'phone': ws.phone,
          'email': ws.email,
          'address': ws.address,
          'locality': ws.locality,
          'city': ws.city,
          'state': ws.state,
          'pincode': ws.pincode,
          'latitude': ws.latitude,
          'longitude': ws.longitude,
          'distanceKm': ws.distanceKm,
          'geohash': ws.geohash,
          'startingPrice': ws.startingPrice,
          'about': ws.about,
          'gstNumber': ws.gstNumber,
          'amenities': ws.amenities,
          'categories': ws.categories,
          'services': ws.services.map((s) => s.toJson()).toList(),
          'offers': ws.offers.map((o) => o.toJson()).toList(),
          'activeOfferText': ws.activeOfferText,
          'isOpen': ws.isOpen,
          'isActive': ws.isActive,
          'isDoorstepAvailable': ws.isDoorstepAvailable,
          'openingHours': ws.openingHours,
          'weeklyHolidays': ws.weeklyHolidays,
          'workingDays': ws.workingDays,
          'availableTimeSlots': ws.availableTimeSlots,
          'disabledTimeSlots': ws.disabledTimeSlots,
          'holidayDates': ws.holidayDates,
          'logoBase64': ws.logoBase64,
          if (ws.bankingDetails != null) 'bankingDetails': ws.bankingDetails!.toJson(),
          if ((ws.upiId ?? '').trim().isNotEmpty) 'upiId': ws.upiId!.trim(),
        };
        if (isAdmin) {
          final ownerUid = ws.ownerUserId.isNotEmpty
              ? ws.ownerUserId
              : (_cloud.firebaseUid ?? _authSession.currentUser?.id ?? '');
          final adminFields = <String, dynamic>{
            ...sharedPartnerFields,
            if (ownerUid.isNotEmpty) 'ownerUserId': ownerUid,
            'rating': ws.rating,
            'reviewCount': ws.reviewCount,
            'isVerified': ws.isVerified,
            'isGstVerified': ws.isGstVerified,
            'isGstUnregistered': ws.isGstUnregistered,
            'unsettledEarnings': ws.unsettledEarnings,
            'approvalStatus': ws.approvalStatus.name.toUpperCase(),
            'isProEnabled': ws.isProEnabled,
            'isShopEnabled': ws.isShopEnabled,
          };
          unawaited(
            _cloud
                .patchDocumentStrict(
                  collectionPath: collection,
                  docId: e.key,
                  fields: adminFields,
                  serverTimestampFields: const ['updatedAt'],
                  requireExists: false,
                )
                .catchError((err) {
                  debugPrint('Admin workshop sync error ($e.key): $err');
                }),
          );
        } else {
          // Workshop partners update all editable profile, logo, facilities, timings, services & offers
          // while omitting admin-guarded keys (unsettledEarnings, approvalStatus, isVerified, isProEnabled, isShopEnabled, etc.).
          unawaited(
            _cloud
                .patchDocumentStrict(
                  collectionPath: collection,
                  docId: e.key,
                  fields: sharedPartnerFields,
                  serverTimestampFields: const ['updatedAt'],
                  requireExists: false,
                )
                .catchError((err) {
                  debugPrint('Partner workshop sync error (${e.key}): $err');
                }),
          );
        }
      } else if (collection == FirestoreCollections.shopOrders) {
        final order = ShopOrder.fromJson(e.value);
        unawaited(
          _cloud
              .createDocumentStrict(
                collectionPath: FirestoreCollections.shopOrders,
                docId: e.key,
                fields: order.toFirestoreMap(),
                serverTimestampFields: const ['createdAt', 'updatedAt'],
              )
              .catchError((_) {}),
        );
      } else if (collection == FirestoreCollections.bookings) {
        unawaited(_enqueueBookingCloudSave(e.key, e.value));
      } else {
        unawaited(_cloud.upsertDocument(collection, e.key, e.value));
      }
    }
    for (final id in deletedIds) {
      unawaited(_cloud.deleteDocument(collection, id));
    }
  }

  void _loadList<T>(String key, T Function(Map<String, dynamic>) fromJson, void Function(List<T>) setter) {
    final raw = _prefs?.getString(key);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as List;
      setter(decoded.map((e) => fromJson(Map<String, dynamic>.from(e))).toList());
    } catch (_) {}
  }

  void _saveJson(String key, Object value) {
    try {
      _prefs?.setString(key, jsonEncode(value));
    } catch (_) {}
    _syncKeyToCloud(key, value);
  }

  // Location & city directory

  (double, double) get referenceCoordinates {
    if (_userGpsLat != null && _userGpsLon != null) {
      return (_userGpsLat!, _userGpsLon!);
    }
    final city = LocationUtils.findTamilNaduCity(_currentLocation) ?? LocationUtils.tamilNaduCities[1];
    return (city.latitude, city.longitude);
  }

  void _persistUserPreferencesToCloud() {
    if (!_cloud.hasAuthToken) return;
    final uid = (_cloud.firebaseUid ?? _authSession.currentUser?.id ?? '').trim();
    if (uid.isEmpty) return;
    unawaited(
      _cloud
          .patchDocumentStrict(
            collectionPath: 'userPreferences',
            docId: uid,
            fields: <String, dynamic>{
              'uid': uid,
              'currentLocation': _currentLocation,
              if (_userGpsLat != null) 'userLatitude': _userGpsLat,
              if (_userGpsLon != null) 'userLongitude': _userGpsLon,
              'dismissedBroadcasts': _dismissedBroadcastIds.toList(),
              'scratchCards': _scratchCards.map((e) => e.toJson()).toList(),
            },
            serverTimestampFields: const ['updatedAt'],
            requireExists: false,
          )
          .catchError((_) {}),
    );
  }

  void setLocation(String newLoc, {bool clearGps = false}) {
    _currentLocation = newLoc.trim().isEmpty ? 'Coimbatore' : newLoc.trim();
    _prefs?.setString('current_location', _currentLocation);
    if (clearGps) {
      _userGpsLat = null;
      _userGpsLon = null;
      _prefs?.remove('gps_lat');
      _prefs?.remove('gps_lon');
    }
    _recomputeDistances();
    _persistUserPreferencesToCloud();
    notifyListeners();
  }

  void setUserGpsLocation(double lat, double lon) {
    _userGpsLat = lat;
    _userGpsLon = lon;
    _prefs?.setDouble('gps_lat', lat);
    _prefs?.setDouble('gps_lon', lon);
    final nearest = LocationUtils.findNearestTamilNaduCity(lat, lon);
    _currentLocation = '${nearest.name} (GPS)';
    _prefs?.setString('current_location', _currentLocation);
    _recomputeDistances();
    _persistUserPreferencesToCloud();
    notifyListeners();
  }

  void _recomputeDistances() {
    final (refLat, refLon) = referenceCoordinates;
    _workshops = _workshops.map((ws) {
      final dist = LocationUtils.calculateDistanceKm(refLat, refLon, ws.latitude, ws.longitude);
      return ws.copyWith(distanceKm: dist);
    }).toList();
  }

  // Auth actions

  void applyWorkshopFromCloudMap(Map<String, dynamic> map) {
    try {
      final parsed = Workshop.fromJson(map);
      if (parsed.id.trim().isEmpty) return;
      final idx = _workshops.indexWhere((w) => w.id == parsed.id);
      if (idx >= 0) {
        final copy = List<Workshop>.from(_workshops);
        copy[idx] = parsed;
        _workshops = copy;
      } else {
        _workshops = [parsed, ..._workshops];
      }
      _recomputeDistances();
      _lastSyncedDocSnapshots['workshops'] = {
        ...(_lastSyncedDocSnapshots['workshops'] ?? const <String, String>{}),
        parsed.id: jsonEncode(parsed.toJson()),
      };
      try {
        _prefs?.setString('workshops_v2', jsonEncode(_workshops.map((e) => e.toJson()).toList()));
      } catch (_) {}
      notifyListeners();
    } catch (_) {}
  }

  Future<void> hydratePartnerWorkshopFromCloud(
    String workshopId, {
    String? ownerName,
    String? ownerEmail,
    String? ownerPhone,
    String? workshopName,
  }) async {
    final cleanId = workshopId.trim();
    if (cleanId.isEmpty) return;
    try {
      final remote = await _cloud.getDocumentStrict('workshops', cleanId);
      if (remote != null) {
        applyWorkshopFromCloudMap(remote);
        return;
      }
    } catch (_) {}

    // If not yet present locally, ensure partner's workshop slot exists with their real details
    final idx = _workshops.indexWhere((w) => w.id == cleanId);
    if (idx < 0) {
      final template = _workshops.isNotEmpty ? _workshops.first : _initialWorkshops().first;
      final baseMap = Map<String, dynamic>.from(template.toJson());
      baseMap['id'] = cleanId;
      // Never inherit the sample workshop's bank, UPI, GST or address details.
      baseMap['bankingDetails'] = null;
      baseMap['gstNumber'] = '';
      baseMap['address'] = '';
      baseMap['locality'] = '';
      final created = Workshop.fromJson(baseMap).copyWith(
        name: (workshopName ?? '').trim().isNotEmpty ? workshopName!.trim() : template.name,
        ownerName: (ownerName ?? '').trim().isNotEmpty ? ownerName!.trim() : template.ownerName,
        phone: (ownerPhone ?? '').trim().isNotEmpty ? ownerPhone!.trim() : template.phone,
        email: (ownerEmail ?? '').trim().isNotEmpty ? ownerEmail!.trim() : template.email,
        rating: 0.0,
        reviewCount: 0,
      );
      _workshops = [created, ..._workshops];
    } else if ((ownerPhone ?? '').trim().isNotEmpty &&
        (_workshops[idx].phone.trim().isEmpty || _workshops[idx].phone.contains('77080'))) {
      final copy = List<Workshop>.from(_workshops);
      copy[idx] = copy[idx].copyWith(
        phone: ownerPhone!.trim(),
        ownerName: (ownerName ?? '').trim().isNotEmpty ? ownerName!.trim() : null,
        email: (ownerEmail ?? '').trim().isNotEmpty ? ownerEmail!.trim() : null,
        name: (workshopName ?? '').trim().isNotEmpty ? workshopName!.trim() : null,
      );
      _workshops = copy;
    }
    try {
      _prefs?.setString('workshops_v2', jsonEncode(_workshops.map((e) => e.toJson()).toList()));
    } catch (_) {}
    notifyListeners();
  }

  void signIn({
    required String name,
    required String email,
    required String phone,
    required UserRole role,
    AuthProvider provider = AuthProvider.emailPassword,
    String? workshopId,
    String? customUserId,
  }) {
    final resolvedWsId = role == UserRole.workshopPartner ? (workshopId ?? 'ws_1') : null;
    final resolvedUid = (customUserId != null && customUserId.trim().isNotEmpty)
        ? customUserId.trim()
        : (_cloud.firebaseUid ?? 'usr_${role.name}_${DateTime.now().millisecondsSinceEpoch}');
    final user = User(
      id: resolvedUid,
      name: name,
      email: email,
      phone: phone,
      role: role,
      workshopId: resolvedWsId,
      authProvider: provider,
    );
    _authSession = AuthSession(currentUser: user, isAuthenticated: true, token: 'nandhi_jwt_${user.id}');
    _userCart = _userCart.copyWith(uid: user.id);
    _saveJson('auth_session', _authSession.toJson());
    _startCloudAutoSyncTimer();
    unawaited(PushNotificationService.instance.syncDeviceTokenToCloud(user.id));
    unawaited(PushNotificationService.instance.subscribeRoleTopics(
      role: user.role.name,
      workshopId: user.workshopId,
    ));
    unawaited(syncAllFromCloud(silent: true).then((_) {
      if (_userCart.items.isNotEmpty) {
        _saveJson('shop_cart_v2', _userCart.toJson());
      }
    }));
    notifyListeners();
  }

  /// Permanently deletes the signed-in account (sign-in credentials and personal data) on the
  /// backend. Returns null on success, or a user-facing error message.
  Future<String?> deleteAccountPermanently() async {
    final res = await _cloud.callCloudFunctionDetailed('deleteMyAccount');
    if (!res.success) {
      return res.error ?? 'Could not delete your account. Please check your connection and try again.';
    }
    return null;
  }

  void signOut() {
    _stopCloudAutoSyncTimer();
    unawaited(_cloud.clearAuthSession());
    _authSession = const AuthSession();
    _sessionShownBroadcastIds.clear();
    _lastSyncedDocSnapshots.clear();
    _userCart = const Cart();
    _wishlistProductIds.clear();
    _addresses = [];
    _shopOrders = [];
    _vehicles = [];
    _bookings = [];
    _reminders = [];
    _notifications = [];
    _wallet = const Wallet();
    _redeemedWalletVouchers.clear();
    _scratchCards = [];
    _estimates = [];
    _goodsReceipts = [];
    _odometerReadings = [];
    _payments = [];
    _supplierPayments = [];
    _invoices = [];
    _auditEvents = [];
    _activeStaffRole = EmployeeRole.owner;
    _activeEmployeeId = null;
    _shopInvoices = [];
    _shopStockMovements = [];
    _employeePerformances = [];
    PushNotificationService.instance.clearBoundUser();
    _prefs?.remove('auth_session');
    _prefs?.remove('shop_cart_v2');
    _prefs?.remove('shop_wishlist_ids');
    _prefs?.remove('shop_addresses_v2');
    _prefs?.remove('shop_orders_v2');
    _prefs?.remove('wallet_v2');
    _prefs?.remove('redeemed_wallet_vouchers_v1');
    notifyListeners();
  }

  void toggleWorkshopOpen(String workshopId) {
    final idx = _workshops.indexWhere((w) => w.id == workshopId);
    if (idx < 0) return;
    final current = _workshops[idx];
    final updated = current.copyWith(isOpen: !current.isOpen);
    _workshops[idx] = updated;
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      unawaited(
        _cloud.patchDocumentStrict(
          collectionPath: 'workshops',
          docId: workshopId,
          fields: <String, dynamic>{'isOpen': updated.isOpen},
          serverTimestampFields: const ['updatedAt'],
          requireExists: false,
        ),
      );
    }
    unawaited(
      PushNotificationService.instance.notifyWorkshopStatusAlert(
        workshopName: updated.name,
        statusTitle: updated.isOpen ? 'Workshop Now Open' : 'Workshop Now Closed',
        details: updated.isOpen
            ? '${updated.name} is open and accepting service bookings.'
            : '${updated.name} is currently closed and new bookings are paused.',
        workshopId: updated.id,
      ),
    );
    notifyListeners();
  }

  void updateCustomerProfile({required String name, required String email, required String phone}) {
    final cur = _authSession.currentUser;
    if (cur == null) return;
    final cleanPhone = phone.trim();
    _authSession = AuthSession(
      currentUser: cur.copyWith(name: name, email: email, phone: cleanPhone),
      isAuthenticated: true,
      token: _authSession.token,
    );
    _saveJson('auth_session', _authSession.toJson());
    if (_cloud.hasAuthToken && cleanPhone.replaceAll(RegExp(r'[^0-9]'), '').length >= 10) {
      unawaited(
        _cloud.callCloudFunction(
          'syncPhoneWithEmailAccount',
          data: {
            'phone': cleanPhone,
            'name': name.trim(),
          },
        ),
      );
    }
    notifyListeners();
  }

  // Broadcast popup tracking (shown once on first open)

  BroadcastNotification? activeBroadcastForRole(UserRole role) {
    for (final b in _broadcasts) {
      if (_dismissedBroadcastIds.contains(b.id) || _sessionShownBroadcastIds.contains(b.id)) continue;
      if (b.targetAudience == BroadcastAudience.allUsers) return b;
      if (role == UserRole.customer && b.targetAudience == BroadcastAudience.customersOnly) return b;
      if (role == UserRole.workshopPartner && b.targetAudience == BroadcastAudience.workshopsOnly) return b;
    }
    return null;
  }

  void markBroadcastPopupShown(String id) {
    _sessionShownBroadcastIds.add(id);
    notifyListeners();
  }

  void dismissBroadcast(String id) {
    _dismissedBroadcastIds.add(id);
    _sessionShownBroadcastIds.add(id);
    _prefs?.setStringList('dismissed_broadcasts', _dismissedBroadcastIds.toList());
    _persistUserPreferencesToCloud();
    notifyListeners();
  }

  void sendBroadcast({
    required String title,
    required String message,
    required BroadcastAudience audience,
    required BroadcastCategory category,
    String? promoCode,
  }) {
    final nowStr = DateFormat('dd MMM, hh:mm a').format(DateTime.now());
    final b = BroadcastNotification(
      id: 'bc_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      message: message,
      targetAudience: audience,
      category: category,
      timestamp: nowStr,
      promoCode: promoCode?.trim().isEmpty == true ? null : promoCode?.trim(),
      recipientCount: audience == BroadcastAudience.allUsers ? 1450 : (audience == BroadcastAudience.customersOnly ? 1420 : 30),
    );
    _broadcasts = [b, ..._broadcasts];
    _saveJson('broadcasts_v2', _broadcasts.map((e) => e.toJson()).toList());
    if (audience == BroadcastAudience.allUsers || audience == BroadcastAudience.customersOnly) {
      _addNotification(role: UserRole.customer, title: title, message: message, type: 'BROADCAST');
    }
    if (audience == BroadcastAudience.allUsers || audience == BroadcastAudience.workshopsOnly) {
      _addNotification(role: UserRole.workshopPartner, title: title, message: message, type: 'BROADCAST');
    }
    PushNotificationService.instance.notifyLatestUpdate(title: title, message: message);
    _appendAuditLog(
      AuditActionType.broadcastSent,
      _authSession.currentUser?.name ?? 'Admin Master',
      UserRole.admin,
      title,
      'Broadcast sent to ${audience.display}: $message',
    );
    notifyListeners();
  }

  // Garage vehicles & reminders

  Map<String, dynamic> _vehicleCloudFields(Vehicle v) {
    final uid = (_cloud.firebaseUid ?? _authSession.currentUser?.id ?? '').trim();
    return <String, dynamic>{
      ...v.toJson(),
      if (uid.isNotEmpty) 'userId': uid,
      if (uid.isNotEmpty) 'customerId': uid,
      if (uid.isNotEmpty) 'ownerId': uid,
    };
  }

  void addVehicle(Vehicle v) {
    final normalized = v.isDefault ? _vehicles.map((e) => e.copyWith(isDefault: false)).toList() : List<Vehicle>.from(_vehicles);
    _vehicles = [v, ...normalized];
    _saveJson('vehicles_v2', _vehicles.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      unawaited(
        _cloud.createDocumentStrict(
          collectionPath: FirestoreCollections.vehicles,
          docId: v.id,
          fields: _vehicleCloudFields(v),
          serverTimestampFields: const ['updatedAt'],
        ).catchError((_) {}),
      );
    }
    notifyListeners();
  }

  void updateVehicle(Vehicle v) {
    final normalized = v.isDefault ? _vehicles.map((e) => e.id == v.id ? v : e.copyWith(isDefault: false)).toList() : _vehicles.map((e) => e.id == v.id ? v : e).toList();
    _vehicles = normalized;
    _saveJson('vehicles_v2', _vehicles.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      unawaited(
        _cloud.patchDocumentStrict(
          collectionPath: FirestoreCollections.vehicles,
          docId: v.id,
          fields: _vehicleCloudFields(v),
          serverTimestampFields: const ['updatedAt'],
          requireExists: false,
        ).catchError((_) {}),
      );
    }
    notifyListeners();
  }

  void setDefaultVehicle(String vehicleId) {
    _vehicles = _vehicles.map((v) => v.copyWith(isDefault: v.id == vehicleId)).toList();
    _saveJson('vehicles_v2', _vehicles.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      for (final v in _vehicles) {
        unawaited(
          _cloud.patchDocumentStrict(
            collectionPath: FirestoreCollections.vehicles,
            docId: v.id,
            fields: <String, dynamic>{'isDefault': v.isDefault},
            serverTimestampFields: const ['updatedAt'],
            requireExists: true,
          ).catchError((_) {}),
        );
      }
    }
    notifyListeners();
  }

  void deleteVehicle(String vehicleId) {
    _vehicles = _vehicles.where((v) => v.id != vehicleId).toList();
    if (_vehicles.isNotEmpty && !_vehicles.any((v) => v.isDefault)) {
      _vehicles[0] = _vehicles[0].copyWith(isDefault: true);
    }
    _saveJson('vehicles_v2', _vehicles.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      unawaited(_cloud.deleteDocument(FirestoreCollections.vehicles, vehicleId).catchError((_) => false));
    }
    notifyListeners();
  }

  void dismissReminder(String reminderId) {
    _reminders = _reminders.map((r) => r.id == reminderId ? r.copyWith(isDismissed: true) : r).toList();
    _saveJson('reminders_v2', _reminders.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  VahanVehicleDetails lookupVahanRegistration(String regRaw) {
    final cleaned = regRaw.trim().toUpperCase();
    final isTwoWheeler = cleaned.contains('BIKE') || cleaned.contains('SC') || cleaned.endsWith('2');
    final rto = cleaned.startsWith('TN38') || cleaned.startsWith('TN 38')
        ? 'RTO Coimbatore South (TN-38)'
        : cleaned.startsWith('TN01') || cleaned.startsWith('TN 01')
            ? 'RTO Chennai Central (TN-01)'
            : cleaned.startsWith('TN58') || cleaned.startsWith('TN 58')
                ? 'RTO Madurai South (TN-58)'
                : 'RTO Tamil Nadu Motor Vehicles';
    return VahanVehicleDetails(
      regNumber: cleaned.isEmpty ? 'TN 38 ND 2026' : cleaned,
      make: isTwoWheeler ? 'Royal Enfield' : 'Hyundai',
      model: isTwoWheeler ? 'Classic 350' : 'i20 Asta (O)',
      year: 2023,
      vehicleType: isTwoWheeler ? VehicleType.bike : VehicleType.car,
      fuelType: FuelType.petrol,
      tyreSize: isTwoWheeler ? '120/80-18' : '195/55 R16',
      registrationDate: '14 Mar 2023',
      insuranceExpiryDate: '13 Mar 2027',
      pollutionExpiryDate: '20 Nov 2026',
      fitnessExpiryDate: '13 Mar 2038',
      rtoOffice: rto,
    );
  }

  // Bookings, reviews & cancel undo

  Booking createBooking({
    required Workshop workshop,
    required Vehicle vehicle,
    required List<WorkshopService> services,
    required String scheduledDate,
    required String scheduledTimeSlot,
    required bool isPickupRequired,
    required String pickupAddress,
    required String customerNotes,
    required String paymentMethod,
    int discountAmount = 0,
    bool isPaidNow = false,
  }) {
    final user = _authSession.currentUser;
    final nowStr = DateFormat('dd MMM, hh:mm a').format(DateTime.now());
    final sub = services.fold<int>(0, (s, i) => s + i.effectivePrice);
    final total = max(0, sub - discountAmount);
    final id = 'book_${DateTime.now().millisecondsSinceEpoch}';
    final bookingNum = 'NAN-${10000 + Random().nextInt(89999)}';

    final timeline = [
      BookingTimelineItem(status: BookingStatus.requested, title: 'Booking Requested', time: nowStr, note: 'Awaiting workshop confirmation', isCompleted: true),
      const BookingTimelineItem(status: BookingStatus.accepted, title: 'Workshop Accepted', time: 'Pending', note: 'Advisor assignment', isCompleted: false),
      const BookingTimelineItem(status: BookingStatus.vehicleReceived, title: 'Vehicle Received', time: 'Pending', note: 'Job card & 40-pt inspection', isCompleted: false),
      const BookingTimelineItem(status: BookingStatus.serviceStarted, title: 'Service in Progress', time: 'Pending', note: 'Bay work active', isCompleted: false),
      const BookingTimelineItem(status: BookingStatus.serviceCompleted, title: 'Service Completed', time: 'Pending', note: 'Final QC passed', isCompleted: false),
      const BookingTimelineItem(status: BookingStatus.readyForPickup, title: 'Ready for Pickup', time: 'Pending', note: 'Invoice generated', isCompleted: false),
      const BookingTimelineItem(status: BookingStatus.delivered, title: 'Delivered & Closed', time: 'Pending', note: 'Handover done', isCompleted: false),
    ];

    final booking = Booking(
      id: id,
      bookingNumber: bookingNum,
      customerName: user?.name ?? 'Customer',
      customerPhone: user?.phone ?? '',
      workshopId: workshop.id,
      workshopName: workshop.name,
      workshopPhone: workshop.phone,
      workshopLocality: workshop.locality,
      vehicle: vehicle,
      services: services,
      scheduledDate: scheduledDate,
      scheduledTimeSlot: scheduledTimeSlot,
      isPickupRequired: isPickupRequired,
      pickupAddress: pickupAddress,
      customerNotes: customerNotes,
      subtotal: sub,
      discountAmount: discountAmount,
      totalAmount: total,
      paymentMethod: paymentMethod,
      isPaid: isPaidNow,
      status: BookingStatus.requested,
      timeline: timeline,
      createdAt: nowStr,
      customerId: (_cloud.firebaseUid != null && _cloud.firebaseUid!.isNotEmpty)
          ? _cloud.firebaseUid!
          : (user?.id ?? 'usr_cust_test_1'),
    );

    if (isPaidNow) {
      _workshops = _workshops.map((w) => w.id == workshop.id ? w.copyWith(unsettledEarnings: w.unsettledEarnings + (total * 0.9).round()) : w).toList();
      _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    }

    _bookings = [booking, ..._bookings];
    _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    _addNotification(
      role: UserRole.workshopPartner,
      workshopId: workshop.id,
      title: 'New Booking #$bookingNum',
      message: '${booking.customerName} booked ${services.map((e) => e.name).join(", ")} for ${vehicle.make} ${vehicle.model}.',
      type: 'BOOKING',
    );
    PushNotificationService.instance.notifyWorkshopBookingReceived(booking);
    PushNotificationService.instance.syncLiveTracking(booking);
    notifyListeners();
    return booking;
  }

  /// Updates booking status. Enforces Job Card verification gate before VEHICLE_RECEIVED
  /// and Paid verification gate before DELIVERED.
  String? advanceBookingStatus(
    String bookingId,
    BookingStatus nextStatus, {
    String? serviceAdvisor,
    String? technicianName,
  }) {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx < 0) return 'Booking not found.';
    final booking = _bookings[idx];

    if (nextStatus == BookingStatus.vehicleReceived && !isJobCardVerifiedForBooking(booking)) {
      return 'Complete and save Job Card inspection details before moving to Vehicle Received.';
    }
    if (nextStatus == BookingStatus.delivered && !booking.isPaid) {
      return 'Payment must be settled before marking vehicle Delivered & Closed.';
    }

    final nowDate = DateFormat('dd MMM yyyy').format(DateTime.now());
    final nowTime = DateFormat('hh:mm a').format(DateTime.now());
    final adv = serviceAdvisor ?? booking.serviceAdvisor;
    final tech = technicianName ?? booking.technicianName;

    final updatedTimeline = booking.timeline.map((t) {
      if (t.status.index <= nextStatus.index) {
        return t.copyWith(
          isCompleted: true,
          time: t.time == 'Pending' ? nowTime : t.time,
          serviceAdvisor: t.status == BookingStatus.accepted ? adv : t.serviceAdvisor,
        );
      }
      return t;
    }).toList();

    Invoice? inv = booking.invoice;
    if ((nextStatus == BookingStatus.serviceCompleted || nextStatus == BookingStatus.readyForPickup || nextStatus == BookingStatus.delivered) && inv == null) {
      final parts = (booking.subtotal * 0.6).round();
      final labour = booking.subtotal - parts;
      final gst = (booking.totalAmount * 0.18 / 1.18).round();
      inv = Invoice(
        invoiceNumber: 'INV-${booking.bookingNumber}',
        date: nowDate,
        partsTotal: parts,
        labourTotal: labour,
        discountTotal: booking.discountAmount,
        gstAmount: gst,
        grandTotal: booking.totalAmount,
        paymentMode: booking.paymentMethod,
        isPaid: booking.isPaid,
      );
    }

    final updated = booking.copyWith(
      status: nextStatus,
      previousStatus: booking.status,
      timeline: updatedTimeline,
      serviceAdvisor: adv,
      technicianName: tech,
      invoice: inv,
      statusHistory: [
        ...booking.statusHistory,
        StatusHistoryItem(
          previousStatus: booking.status,
          newStatus: nextStatus,
          date: nowDate,
          time: nowTime,
          changedBy: _authSession.currentUser?.name ?? 'Workshop Partner',
          serviceAdvisor: adv,
        ),
      ],
    );

    _bookings[idx] = updated;
    _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());

    // Create linked JobCard automatically when accepted if none exists
    if (nextStatus == BookingStatus.accepted && _jobCards.every((j) => j.bookingId != booking.id)) {
      final ws = _workshops.firstWhere((w) => w.id == booking.workshopId, orElse: () => _fallbackWorkshop);
      final freeBay = _workshopBays.firstWhere((b) => b.workshopId == ws.id && !b.isEffectivelyOccupied(_jobCards), orElse: () => WorkshopBay(id: 'bay_1', workshopId: ws.id, bayNumber: 1, name: 'Bay 1 - Alignment', isOccupied: false));
      final jc = JobCard(
        id: 'jc_${DateTime.now().millisecondsSinceEpoch}',
        jobCardNumber: 'JC-${booking.bookingNumber}',
        workshopId: booking.workshopId,
        customerName: booking.customerName,
        customerPhone: booking.customerPhone,
        vehicleRegNumber: booking.vehicle.regNumber,
        vehicleMakeModel: '${booking.vehicle.make} ${booking.vehicle.model}',
        odometerKm: booking.vehicle.odometerKm,
        fuelLevel: '1/2',
        assignedBay: freeBay.name,
        bayId: freeBay.id,
        assignedTechnician: tech ?? 'Arjun Kumar',
        serviceAdvisorName: adv ?? 'Santhosh Raj',
        stage: JobCardStage.checkIn,
        customerComplaints: booking.customerNotes.isNotEmpty ? booking.customerNotes : booking.services.map((s) => s.name).join(', '),
        estimatedDeliveryTime: booking.scheduledTimeSlot,
        createdAt: nowTime,
        totalEstimatedCost: booking.totalAmount,
        bookingId: booking.id,
      );
      _jobCards = [jc, ..._jobCards];
      _bookings[idx] = _bookings[idx].copyWith(jobCardId: jc.id);
      _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
      _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    }

    // Notify Customer about live status transition + update iOS/Android Live Tracking Widget
    final latestBooking = _bookings[idx];
    _addNotification(
      role: UserRole.customer,
      workshopId: latestBooking.workshopId,
      title: 'Booking #${latestBooking.bookingNumber} • ${nextStatus.display}',
      message: nextStatus == BookingStatus.readyForPickup
          ? 'Your ${latestBooking.vehicle.make} ${latestBooking.vehicle.model} is ready for pickup at ${latestBooking.workshopName}! Total: ₹${latestBooking.totalAmount}.'
          : 'Your vehicle at ${latestBooking.workshopName} is now ${nextStatus.display}.'
              '${(latestBooking.technicianName?.isNotEmpty == true) ? " Tech: ${latestBooking.technicianName}." : ""}',
      type: 'BOOKING',
    );
    PushNotificationService.instance.notifyCustomerBookingStatus(latestBooking);
    PushNotificationService.instance.syncLiveTracking(latestBooking);

    _appendAuditLog(
      AuditActionType.bookingStatusChanged,
      _authSession.currentUser?.name ?? 'Workshop',
      _authSession.currentUser?.role ?? UserRole.workshopPartner,
      booking.bookingNumber,
      'Changed status to ${nextStatus.display}',
      previousValue: booking.status.display,
      newValue: nextStatus.display,
    );
    notifyListeners();
    return null;
  }

  bool isJobCardVerifiedForBooking(Booking booking) {
    if (_verifiedJobCardBookingIds.contains(booking.id)) return true;
    final jc = _jobCards.where((j) => j.bookingId == booking.id || j.jobCardNumber == 'JC-${booking.bookingNumber}').firstOrNull;
    return jc != null && jc.odometerKm > 0 && jc.serviceAdvisorName.isNotEmpty && jc.assignedTechnician.isNotEmpty;
  }

  void saveBookingJobCardVerification({
    required Booking booking,
    required JobCard updatedJobCard,
  }) {
    final idx = _jobCards.indexWhere((j) => j.id == updatedJobCard.id || j.bookingId == booking.id);
    if (idx >= 0) {
      _jobCards[idx] = updatedJobCard;
    } else {
      _jobCards = [updatedJobCard, ..._jobCards];
    }
    _verifiedJobCardBookingIds.add(booking.id);
    final bIdx = _bookings.indexWhere((b) => b.id == booking.id);
    if (bIdx >= 0) {
      _bookings[bIdx] = _bookings[bIdx].copyWith(
        jobCardId: updatedJobCard.id,
        serviceAdvisor: updatedJobCard.serviceAdvisorName,
        technicianName: updatedJobCard.assignedTechnician,
      );
    }
    _prefs?.setStringList('verified_jc_bookings', _verifiedJobCardBookingIds.toList());
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void cancelBooking(String bookingId, String remarks) {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx < 0) return;
    final b = _bookings[idx];
    final nowDate = DateFormat('dd MMM yyyy').format(DateTime.now());
    final nowTime = DateFormat('hh:mm a').format(DateTime.now());

    _recentCancellation = RecentCancellationRecord(
      bookingId: b.id,
      bookingNumber: b.bookingNumber,
      previousStatus: b.status,
      previousTimeline: b.timeline,
      previousStatusHistory: b.statusHistory,
      remarks: remarks,
      expiresAtMs: DateTime.now().millisecondsSinceEpoch + 4000,
    );

    _bookings[idx] = b.copyWith(
      status: BookingStatus.cancelled,
      previousStatus: b.status,
      statusHistory: [
        ...b.statusHistory,
        StatusHistoryItem(
          previousStatus: b.status,
          newStatus: BookingStatus.cancelled,
          date: nowDate,
          time: nowTime,
          changedBy: _authSession.currentUser?.name ?? 'Workshop Partner',
          serviceAdvisor: remarks.isNotEmpty ? 'Remarks: $remarks' : null,
        ),
      ],
    );
    _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void revertBookingCancellation() {
    final rec = _recentCancellation;
    if (rec == null) return;
    final idx = _bookings.indexWhere((b) => b.id == rec.bookingId);
    if (idx >= 0) {
      _bookings[idx] = _bookings[idx].copyWith(
        status: rec.previousStatus,
        timeline: rec.previousTimeline,
        statusHistory: rec.previousStatusHistory,
      );
      _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    }
    _recentCancellation = null;
    notifyListeners();
  }

  void clearExpiredCancellation() {
    _recentCancellation = null;
    notifyListeners();
  }

  void rescheduleBooking(String bookingId, String newDate, String newSlot) {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx < 0) return;
    _bookings[idx] = _bookings[idx].copyWith(scheduledDate: newDate, scheduledTimeSlot: newSlot);
    _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void updateBookingAssignment(String bookingId, {String? advisor, String? technician}) {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx < 0) return;
    _bookings[idx] = _bookings[idx].copyWith(
      serviceAdvisor: advisor ?? _bookings[idx].serviceAdvisor,
      technicianName: technician ?? _bookings[idx].technicianName,
    );
    _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void revertBookingToPreviousStatus(String bookingId) {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx < 0) return;
    final b = _bookings[idx];
    final prev = b.previousStatus;
    if (prev == null || prev == b.status) return;
    _bookings[idx] = b.copyWith(
      status: prev,
      timeline: b.timeline.map((t) => t.status.index > prev.index ? t.copyWith(isCompleted: false, time: 'Pending') : t).toList(),
    );
    _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void sendBookingEstimate(String bookingId, List<EstimateLineItem> items, String note) {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx < 0) return;
    _bookings[idx] = _bookings[idx].copyWith(
      estimateItems: items,
      estimateNote: note,
      estimateStatus: items.isEmpty ? EstimateStatus.none : EstimateStatus.pendingApproval,
    );
    _addNotification(
      role: UserRole.customer,
      title: 'Estimate Ready • #${_bookings[idx].bookingNumber}',
      message: 'Please review & approve ₹${_bookings[idx].estimateTotal} additional inspection estimate.',
      type: 'ESTIMATE',
    );
    PushNotificationService.instance.notifyCustomerEstimateOrPayment(
      title: 'Estimate Ready • #${_bookings[idx].bookingNumber}',
      body: 'Review & approve ₹${_bookings[idx].estimateTotal} additional inspection estimate from ${_bookings[idx].workshopName}.',
      channel: 'booking_status',
    );
    _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void respondToBookingEstimate(String bookingId, bool approve) {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx < 0) return;
    final b = _bookings[idx];
    final extra = approve ? b.estimateTotal : 0;
    _bookings[idx] = b.copyWith(
      estimateStatus: approve ? EstimateStatus.approved : EstimateStatus.rejected,
      totalAmount: approve ? (b.subtotal - b.discountAmount + extra) : b.totalAmount,
    );
    _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void markBookingPaid(String bookingId, String method) {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx < 0) return;
    final b = _bookings[idx];
    // Display-only mirror of the server ledger: platform-collected (online / wallet) payments earn the
    // workshop its share net of commission; cash or counter payments are never credited by the platform.
    final platformCollected = RegExp(r'razorpay|online|wallet', caseSensitive: false).hasMatch(method) &&
        !RegExp(r'cash|counter|at workshop', caseSensitive: false).hasMatch(method);
    if (!b.isPaid && platformCollected) {
      _workshops = _workshops
          .map((w) => w.id == b.workshopId
              ? w.copyWith(unsettledEarnings: w.unsettledEarnings + (b.totalAmount * 0.9).round())
              : w)
          .toList();
      try {
        _prefs?.setString('workshops_v2', jsonEncode(_workshops.map((e) => e.toJson()).toList()));
      } catch (_) {}
    }
    final nowDate = DateFormat('dd MMM yyyy').format(DateTime.now());
    final parts = (b.subtotal * 0.6).round();
    final labour = b.subtotal - parts;
    final gst = (b.totalAmount * 0.18 / 1.18).round();
    final nextInvoice = (b.invoice ??
            Invoice(
              invoiceNumber: 'INV-${b.bookingNumber}',
              date: nowDate,
              partsTotal: parts,
              labourTotal: labour,
              discountTotal: b.discountAmount,
              gstAmount: gst,
              grandTotal: b.totalAmount,
              paymentMode: method,
              isPaid: true,
            ))
        .copyWith(isPaid: true, paymentMode: method);

    _bookings[idx] = b.copyWith(
      isPaid: true,
      paymentMethod: method,
      invoice: nextInvoice,
    );
    _addNotification(
      role: UserRole.workshopPartner,
      workshopId: b.workshopId,
      title: 'Payment Settled • #${b.bookingNumber}',
      message: '${b.customerName} paid ₹${b.totalAmount} via $method. Tax Invoice PDF ready.',
      type: 'PAYMENT',
    );
    PushNotificationService.instance.notifyCustomerEstimateOrPayment(
      title: 'Payment Confirmed • #${b.bookingNumber}',
      body: '₹${b.totalAmount} received via $method. Your GST Tax Invoice PDF is ready!',
      channel: 'booking_status',
    );
    PushNotificationService.instance.syncLiveTracking(_bookings[idx]);
    _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void submitWorkshopReview({
    required Booking booking,
    required int quality,
    required int cleanliness,
    required int behaviour,
    required int price,
    required String comment,
  }) {
    if (_authSession.currentUser?.role == UserRole.workshopPartner) return;
    final overall = double.parse(((quality + cleanliness + behaviour + price) / 4.0).toStringAsFixed(1));
    final rev = Review(
      id: 'rev_${DateTime.now().millisecondsSinceEpoch}',
      bookingId: booking.id,
      workshopId: booking.workshopId,
      customerName: booking.customerName,
      customerId: (_cloud.firebaseUid ?? _authSession.currentUser?.id ?? booking.customerId).trim(),
      date: DateFormat('dd MMM yyyy').format(DateTime.now()),
      ratingQuality: quality,
      ratingCleanliness: cleanliness,
      ratingBehaviour: behaviour,
      ratingPrice: price,
      overallRating: overall,
      comment: comment,
    );
    _reviews = [rev, ..._reviews];
    _bookings = _bookings.map((b) => b.id == booking.id ? b.copyWith(hasReview: true) : b).toList();
    _workshops = _workshops.map((w) {
      if (w.id == booking.workshopId) {
        final newCount = w.reviewCount + 1;
        final newRating = double.parse((((w.rating * w.reviewCount) + overall) / newCount).toStringAsFixed(1));
        return w.copyWith(rating: newRating, reviewCount: newCount);
      }
      return w;
    }).toList();
    _saveJson('reviews_v2', _reviews.map((e) => e.toJson()).toList());
    _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void revealScratchCard(String cardId) {
    final idx = _scratchCards.indexWhere((c) => c.id == cardId);
    if (idx < 0 || _scratchCards[idx].isScratched) return;
    final c = _scratchCards[idx];
    _scratchCards[idx] = c.copyWith(isScratched: true);
    _wallet = _wallet.copyWith(
      balance: _wallet.balance + c.rewardAmount,
      transactions: [
        WalletTransaction(
          id: 'wtx_${DateTime.now().millisecondsSinceEpoch}',
          type: 'CREDIT',
          amount: c.rewardAmount.toDouble(),
          source: 'SCRATCH_CARD',
          description: 'Scratch Reward: ${c.title}',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
        ..._wallet.transactions,
      ],
    );
    _saveJson('wallet_v2', _wallet.toJson());
    _persistUserPreferencesToCloud();
    notifyListeners();
  }

  /// Shows a wallet top-up that the SERVER already credited (verifyWalletTopUp). The balance is set to the
  /// server's value, never incremented locally, so it always matches the cloud wallet.
  ({bool ok, String message}) applyServerWalletTopUp({
    required double amount,
    required double newBalance,
    required String paymentMethod,
    required String paymentRef,
  }) {
    _wallet = _wallet.copyWith(
      balance: newBalance,
      transactions: [
        WalletTransaction(
          id: 'wtx_${DateTime.now().millisecondsSinceEpoch}',
          type: 'CREDIT',
          amount: amount,
          source: 'VERIFIED_PAYMENT',
          description: 'Added via $paymentMethod (Ref: $paymentRef)',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
        ..._wallet.transactions,
      ],
    );
    _saveJson('wallet_v2', _wallet.toJson());
    notifyListeners();
    return (ok: true, message: '₹${amount.toStringAsFixed(0)} added to Nandhi Wallet (Ref: $paymentRef)');
  }

  ({bool ok, String message}) addWalletTopUpWithVerifiedPayment({
    required double amount,
    required String paymentMethod,
    required String paymentRef,
  }) {
    if (amount < 10 || amount > 50000) {
      return (ok: false, message: 'Top-up amount must be between ₹10 and ₹50,000.');
    }
    final cleanRef = paymentRef.trim();
    if (cleanRef.length < 4) {
      return (ok: false, message: 'A verified payment reference is required before crediting your wallet.');
    }
    if (_wallet.transactions.any((t) => t.description.toLowerCase().contains(cleanRef.toLowerCase()))) {
      return (ok: false, message: 'Payment reference $cleanRef was already credited.');
    }
    _wallet = _wallet.copyWith(
      balance: _wallet.balance + amount,
      transactions: [
        WalletTransaction(
          id: 'wtx_${DateTime.now().millisecondsSinceEpoch}',
          type: 'CREDIT',
          amount: amount,
          source: 'VERIFIED_PAYMENT',
          description: 'Added via $paymentMethod (Ref: $cleanRef)',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
        ..._wallet.transactions,
      ],
    );
    _saveJson('wallet_v2', _wallet.toJson());
    _persistUserPreferencesToCloud();
    notifyListeners();
    return (ok: true, message: '₹${amount.toStringAsFixed(0)} added to Nandhi Wallet (Ref: $cleanRef)');
  }

  ({bool ok, String message}) redeemWalletVoucher(String rawCode) {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      return (ok: false, message: 'Please enter a valid voucher or reward coupon code.');
    }
    if (_redeemedWalletVouchers.contains(code)) {
      return (ok: false, message: 'Voucher $code has already been redeemed.');
    }
    OfferCoupon? match;
    for (final c in _coupons) {
      if (c.code.trim().toUpperCase() == code && c.isActive) {
        match = c;
        break;
      }
    }
    if (match == null) {
      return (ok: false, message: 'Invalid or expired voucher code "$code".');
    }
    final rewardCredit = (match.maxDiscount < 10 ? 10 : match.maxDiscount).toDouble();
    _redeemedWalletVouchers.add(code);
    _prefs?.setStringList('redeemed_wallet_vouchers_v1', _redeemedWalletVouchers.toList());
    _wallet = _wallet.copyWith(
      balance: _wallet.balance + rewardCredit,
      transactions: [
        WalletTransaction(
          id: 'wtx_vch_${DateTime.now().millisecondsSinceEpoch}',
          type: 'CREDIT',
          amount: rewardCredit,
          source: 'VOUCHER_REDEEM',
          description: 'Redeemed Voucher $code (${match.title})',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
        ..._wallet.transactions,
      ],
    );
    _saveJson('wallet_v2', _wallet.toJson());
    _persistUserPreferencesToCloud();
    notifyListeners();
    return (ok: true, message: 'Voucher $code redeemed! ₹${rewardCredit.toStringAsFixed(0)} credited to your wallet.');
  }

  ({bool ok, String message, String? receiptId}) debitWallet({
    required double amount,
    required String description,
  }) {
    if (amount <= 0) {
      return (ok: false, message: 'Invalid payment amount.', receiptId: null);
    }
    if (_wallet.balance + 0.001 < amount) {
      return (
        ok: false,
        message: 'Insufficient Nandhi Wallet balance (₹${_wallet.balance.toStringAsFixed(0)} available, ₹${amount.toStringAsFixed(0)} required).',
        receiptId: null,
      );
    }
    final receiptId = 'WLT_${DateTime.now().millisecondsSinceEpoch}';
    final nextBal = max(0.0, _wallet.balance - amount);
    _wallet = _wallet.copyWith(
      balance: nextBal,
      transactions: [
        WalletTransaction(
          id: receiptId,
          type: 'DEBIT',
          amount: amount,
          source: 'SHOP_ORDER',
          description: '$description (Receipt: $receiptId)',
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
        ..._wallet.transactions,
      ],
    );
    _saveJson('wallet_v2', _wallet.toJson());
    _persistUserPreferencesToCloud();
    notifyListeners();
    return (ok: true, message: 'Paid ₹${amount.toStringAsFixed(2)} from Nandhi Wallet', receiptId: receiptId);
  }

  void refundWalletDebit({
    required double amount,
    required String reason,
  }) {
    if (amount <= 0) return;
    _wallet = _wallet.copyWith(
      balance: _wallet.balance + amount,
      transactions: [
        WalletTransaction(
          id: 'wtx_ref_${DateTime.now().millisecondsSinceEpoch}',
          type: 'CREDIT',
          amount: amount,
          source: 'REFUND',
          description: reason,
          createdAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
        ..._wallet.transactions,
      ],
    );
    _saveJson('wallet_v2', _wallet.toJson());
    _persistUserPreferencesToCloud();
    notifyListeners();
  }

  void markNotificationsRead(UserRole role) {
    _notifications = _notifications.map((n) => n.recipientRole == role ? n.copyWith(isRead: true) : n).toList();
    notifyListeners();
  }

  // Partner services, offers, profile & settlements

  void submitNewServiceRequest(String workshopId, WorkshopService service) {
    final ws = _workshops.firstWhere((w) => w.id == workshopId, orElse: () => _fallbackWorkshop);
    final pendingSvc = service.copyWith(approvalStatus: ApprovalStatus.pending);
    _workshops = _workshops.map((w) => w.id == workshopId ? w.copyWith(services: [...w.services, pendingSvc]) : w).toList();
    final req = ApprovalRequest(
      id: 'req_svc_${DateTime.now().millisecondsSinceEpoch}',
      workshopId: workshopId,
      workshopName: ws.name,
      userId: _authSession.currentUser?.id ?? 'usr_partner_1',
      requestType: ApprovalRequestType.newService,
      entityId: pendingSvc.id,
      title: 'New Service: ${pendingSvc.name}',
      description: pendingSvc.description,
      proposedValue: 'Standard: ₹${pendingSvc.standardPrice}, Offer: ₹${pendingSvc.offerPrice ?? pendingSvc.standardPrice}',
      createdAt: 'Just now',
      updatedAt: 'Just now',
      servicePayload: pendingSvc,
    );
    _approvalRequests = [req, ..._approvalRequests];
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    _saveJson('approvals_v2', _approvalRequests.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void submitNewOfferRequest(String workshopId, WorkshopOffer offer) {
    final ws = _workshops.firstWhere((w) => w.id == workshopId, orElse: () => _fallbackWorkshop);
    final pendingOff = offer.copyWith(workshopId: workshopId, status: ApprovalStatus.pending);
    _workshops = _workshops.map((w) => w.id == workshopId ? w.copyWith(offers: [pendingOff, ...w.offers]) : w).toList();
    final req = ApprovalRequest(
      id: 'req_off_${DateTime.now().millisecondsSinceEpoch}',
      workshopId: workshopId,
      workshopName: ws.name,
      userId: _authSession.currentUser?.id ?? 'usr_partner_1',
      requestType: ApprovalRequestType.newOffer,
      entityId: pendingOff.id,
      title: 'New Offer: ${pendingOff.title}',
      description: pendingOff.description,
      proposedValue: '${pendingOff.discountPercent}% OFF • ₹${pendingOff.offerPrice} on ${pendingOff.applicableServiceName}',
      createdAt: 'Just now',
      updatedAt: 'Just now',
      offerPayload: pendingOff,
    );
    _approvalRequests = [req, ..._approvalRequests];
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    _saveJson('approvals_v2', _approvalRequests.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void submitOfferEdit(String workshopId, WorkshopOffer updatedOffer) {
    final ws = _workshops.firstWhere((w) => w.id == workshopId, orElse: () => _fallbackWorkshop);
    final existing = ws.offers.where((o) => o.id == updatedOffer.id).firstOrNull;
    final pendingOffer = updatedOffer.copyWith(
      workshopId: workshopId,
      status: ApprovalStatus.pending,
      clearRejectionReason: true,
    );
    _workshops = _workshops.map((w) {
      if (w.id != workshopId) return w;
      final newOffers = existing != null
          ? w.offers.map((o) => o.id == pendingOffer.id ? pendingOffer : o).toList()
          : [pendingOffer, ...w.offers];
      return w.copyWith(offers: newOffers);
    }).toList();

    final prevSummary = existing != null
        ? '${existing.title} (${existing.discountPercent}% OFF • ₹${existing.offerPrice} on ${existing.applicableServiceName})'
        : null;
    final req = ApprovalRequest(
      id: 'req_off_edit_${DateTime.now().millisecondsSinceEpoch}',
      workshopId: workshopId,
      workshopName: ws.name,
      userId: _authSession.currentUser?.id ?? 'usr_partner_1',
      requestType: ApprovalRequestType.offerChange,
      entityId: pendingOffer.id,
      title: 'Offer Edit: ${pendingOffer.title}',
      description: pendingOffer.description,
      previousValue: prevSummary,
      proposedValue: '${pendingOffer.discountPercent}% OFF • ₹${pendingOffer.offerPrice} on ${pendingOffer.applicableServiceName}',
      createdAt: 'Just now',
      updatedAt: 'Just now',
      offerPayload: pendingOffer,
    );
    _approvalRequests = [req, ..._approvalRequests];
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    _saveJson('approvals_v2', _approvalRequests.map((e) => e.toJson()).toList());
    _addNotification(
      role: UserRole.admin,
      title: 'Offer Edit Approval Request',
      message: "${ws.name} edited offer '${pendingOffer.title}' and awaits Admin approval.",
      type: 'APPROVAL',
    );
    notifyListeners();
  }

  void approveApprovalRequest(String requestId) {
    final idx = _approvalRequests.indexWhere((r) => r.id == requestId);
    if (idx < 0) return;
    final req = _approvalRequests[idx];
    final nowStr = DateFormat('dd MMM, hh:mm a').format(DateTime.now());
    _approvalRequests[idx] = req.copyWith(status: ApprovalStatus.approved, updatedAt: nowStr);

    if (req.requestType == ApprovalRequestType.newService || req.requestType == ApprovalRequestType.serviceChange) {
      final svc = req.servicePayload;
      if (svc != null) {
        _workshops = _workshops.map((ws) {
          if (ws.id != req.workshopId) return ws;
          final exists = ws.services.any((s) => s.id == svc.id);
          final updatedSvcs = exists
              ? ws.services.map((s) => s.id == svc.id ? svc.copyWith(approvalStatus: ApprovalStatus.approved, clearRejectionReason: true) : s).toList()
              : [...ws.services, svc.copyWith(approvalStatus: ApprovalStatus.approved, clearRejectionReason: true)];
          return ws.copyWith(services: updatedSvcs);
        }).toList();
      }
    } else if (req.requestType == ApprovalRequestType.newOffer || req.requestType == ApprovalRequestType.offerChange) {
      final off = req.offerPayload;
      if (off != null) {
        final approvedOff = off.copyWith(status: ApprovalStatus.approved, clearRejectionReason: true);
        _workshops = _workshops.map((ws) {
          if (ws.id != req.workshopId) return ws;
          final remaining = ws.offers.where((o) => o.id != approvedOff.id).toList();
          final reorderedOffers = [approvedOff, ...remaining];
          final target = approvedOff.applicableServiceName.trim().toLowerCase();
          final matchIdx = ws.services.indexWhere((s) =>
              target.isNotEmpty &&
              (s.name.toLowerCase() == target ||
                  s.name.toLowerCase().contains(target) ||
                  target.contains(s.name.toLowerCase())));
          final List<WorkshopService> reorderedServices;
          if (matchIdx >= 0) {
            final matched = ws.services[matchIdx].copyWith(
              standardPrice: approvedOff.originalPrice > 0 ? approvedOff.originalPrice : ws.services[matchIdx].standardPrice,
              offerPrice: approvedOff.offerPrice,
              isAvailable: true,
              approvalStatus: ApprovalStatus.approved,
              clearRejectionReason: true,
            );
            reorderedServices = [
              matched,
              for (var i = 0; i < ws.services.length; i++)
                if (i != matchIdx) ws.services[i],
            ];
          } else {
            final promoSvc = WorkshopService(
              id: 'svc_off_${approvedOff.id}',
              categoryId: ws.categories.isNotEmpty ? ws.categories.first : 'cat_service',
              name: approvedOff.applicableServiceName.isNotEmpty ? approvedOff.applicableServiceName : approvedOff.title,
              description: approvedOff.description.isNotEmpty ? approvedOff.description : approvedOff.title,
              durationMinutes: 60,
              standardPrice: max(approvedOff.originalPrice, approvedOff.offerPrice),
              offerPrice: approvedOff.offerPrice,
              isAvailable: true,
              approvalStatus: ApprovalStatus.approved,
            );
            reorderedServices = [promoSvc, ...ws.services.where((s) => s.id != promoSvc.id)];
          }
          return ws.copyWith(
            offers: reorderedOffers,
            services: reorderedServices,
            activeOfferText: '${approvedOff.title}: ₹${approvedOff.offerPrice} (${approvedOff.discountPercent}% OFF)',
          );
        }).toList();
      }
    } else if (req.requestType == ApprovalRequestType.workshopProfileChange) {
      final prof = req.profilePayload;
      if (prof != null) {
        updateWorkshopProfileImmediate(req.workshopId, prof, createRequest: false);
      }
    }

    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    _saveJson('approvals_v2', _approvalRequests.map((e) => e.toJson()).toList());
    _appendAuditLog(
      AuditActionType.workshopApproved,
      'Admin Master',
      UserRole.admin,
      req.title,
      'Approved ${req.requestType.display} for ${req.workshopName}',
    );
    notifyListeners();
  }

  void rejectApprovalRequest(String requestId, String reason) {
    final idx = _approvalRequests.indexWhere((r) => r.id == requestId);
    if (idx < 0) return;
    final req = _approvalRequests[idx];
    final nowStr = DateFormat('dd MMM, hh:mm a').format(DateTime.now());
    _approvalRequests[idx] = req.copyWith(status: ApprovalStatus.rejected, adminComments: reason, updatedAt: nowStr);
    if (req.offerPayload != null) {
      _workshops = _workshops.map((ws) {
        if (ws.id != req.workshopId) return ws;
        return ws.copyWith(
          offers: ws.offers.map((o) => o.id == req.entityId ? o.copyWith(status: ApprovalStatus.rejected, rejectionReason: reason) : o).toList(),
        );
      }).toList();
    }
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    _saveJson('approvals_v2', _approvalRequests.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  Future<String?> approveWorkshopRegistration(String referenceNumber) async {
    final idx = _workshopRegistrations.indexWhere((r) => r.referenceNumber == referenceNumber);
    final req = idx >= 0 ? _workshopRegistrations[idx] : null;
    final cleanEmail = (req?.email ?? '').trim().toLowerCase();
    final cleanPhone = (req?.phone ?? '').trim();
    String? approvedWsId;

    try {
      final res = await _cloud.callCloudFunction(
        'approveWorkshopRegistration',
        data: {'referenceNumber': referenceNumber},
      );
      if (res != null && (res['workshopId'] ?? '').toString().isNotEmpty) {
        approvedWsId = res['workshopId'].toString();
      }
    } catch (_) {
      if (req == null) return 'Registration $referenceNumber not found.';
      final wsId = 'ws_${DateTime.now().millisecondsSinceEpoch}';
      final adminUid = _cloud.firebaseUid ?? _authSession.currentUser?.id ?? 'admin';
      try {
        await _cloud.patchDocumentStrict(
          collectionPath: 'workshopRegistrations',
          docId: referenceNumber,
          fields: <String, dynamic>{
            'status': 'APPROVED',
            'approvedWorkshopId': wsId,
            'emailNotificationStatus': 'QUEUED_APPROVED',
            'reviewedBy': adminUid,
          },
          serverTimestampFields: const ['updatedAt'],
        );
        await _cloud.createDocumentStrict(
          collectionPath: 'workshops',
          docId: wsId,
          fields: <String, dynamic>{
            'id': wsId,
            'name': req.workshopName,
            'ownerName': req.ownerName,
            'ownerUserId': '',
            'phone': cleanPhone,
            'email': cleanEmail,
            'address': req.address.isNotEmpty ? req.address : 'Tamil Nadu',
            'locality': req.city.isNotEmpty ? req.city : 'Coimbatore',
            'city': req.city.isNotEmpty ? req.city : 'Coimbatore',
            'state': req.state.isNotEmpty ? req.state : 'Tamil Nadu',
            'pincode': '641001',
            'latitude': 11.0168,
            'longitude': 76.9558,
            'geohash': 't9y0',
            'rating': 0.0,
            'reviewCount': 0,
            'startingPrice': 499,
            'isVerified': true,
            'isOpen': true,
            'isActive': true,
            'isDoorstepAvailable': false,
            'approvalStatus': 'APPROVED',
            'gstNumber': req.gstNumber,
          },
          serverTimestampFields: const ['createdAt', 'updatedAt'],
        );
        final mappingPayload = <String, dynamic>{
          'email': cleanEmail,
          'phone': cleanPhone,
          'role': 'WORKSHOP_PARTNER',
          'workshopId': wsId,
          'approvalStatus': 'APPROVED',
          'referenceNumber': referenceNumber,
        };
        if (cleanEmail.isNotEmpty) {
          final emailKey = cleanEmail.replaceAll('.', '_at_').replaceAll('@', '_domain_');
          await _cloud.createDocumentStrict(
            collectionPath: 'email_mappings',
            docId: emailKey,
            fields: mappingPayload,
            serverTimestampFields: const ['updatedAt'],
          );
        }
        if (cleanPhone.isNotEmpty) {
          await _cloud.createDocumentStrict(
            collectionPath: 'phone_mappings',
            docId: cleanPhone,
            fields: mappingPayload,
            serverTimestampFields: const ['updatedAt'],
          );
        }
        approvedWsId = wsId;
      } catch (e) {
        return 'Failed to approve $referenceNumber in Firestore: ${e.toString().replaceFirst('Exception: ', '')}';
      }
    }

    if (idx >= 0) {
      _workshopRegistrations[idx] = _workshopRegistrations[idx].copyWith(
        status: ApprovalStatus.approved,
        approvedWorkshopId: approvedWsId,
        emailNotificationStatus: 'QUEUED_APPROVED',
        updatedAt: DateTime.now().toIso8601String(),
      );
      _prefs?.setString('workshop_registrations_v2', jsonEncode(_workshopRegistrations.map((e) => e.toJson()).toList()));
    }
    _appendAuditLog(
      AuditActionType.workshopApproved,
      _authSession.currentUser?.name ?? 'Admin Master',
      UserRole.admin,
      req?.workshopName ?? referenceNumber,
      'Verified & approved workshop registration $referenceNumber (${approvedWsId ?? "LIVE"})',
    );
    notifyListeners();
    unawaited(syncAllFromCloud(silent: true));
    return null;
  }

  Future<String?> rejectWorkshopRegistration(String referenceNumber, String reason) async {
    final idx = _workshopRegistrations.indexWhere((r) => r.referenceNumber == referenceNumber);
    final req = idx >= 0 ? _workshopRegistrations[idx] : null;
    final cleanReason = reason.trim().isEmpty ? 'Verification declined by Admin' : reason.trim();

    try {
      await _cloud.callCloudFunction(
        'rejectWorkshopRegistration',
        data: {'referenceNumber': referenceNumber, 'rejectionReason': cleanReason, 'reason': cleanReason},
      );
    } catch (_) {
      try {
        await _cloud.patchDocumentStrict(
          collectionPath: 'workshopRegistrations',
          docId: referenceNumber,
          fields: <String, dynamic>{
            'status': 'REJECTED',
            'rejectionReason': cleanReason,
            'emailNotificationStatus': 'QUEUED_REJECTED',
            'reviewedBy': _cloud.firebaseUid ?? _authSession.currentUser?.id ?? 'admin',
          },
          serverTimestampFields: const ['updatedAt'],
        );
      } catch (e) {
        return 'Failed to reject $referenceNumber in Firestore: ${e.toString().replaceFirst('Exception: ', '')}';
      }
    }

    if (idx >= 0) {
      _workshopRegistrations[idx] = _workshopRegistrations[idx].copyWith(
        status: ApprovalStatus.rejected,
        rejectionReason: cleanReason,
        emailNotificationStatus: 'QUEUED_REJECTED',
        updatedAt: DateTime.now().toIso8601String(),
      );
      _prefs?.setString('workshop_registrations_v2', jsonEncode(_workshopRegistrations.map((e) => e.toJson()).toList()));
    }
    _appendAuditLog(
      AuditActionType.workshopRejected,
      _authSession.currentUser?.name ?? 'Admin Master',
      UserRole.admin,
      req?.workshopName ?? referenceNumber,
      'Rejected workshop registration $referenceNumber: $cleanReason',
    );
    notifyListeners();
    unawaited(syncAllFromCloud(silent: true));
    return null;
  }

  void updateWorkshopLocation({
    required String workshopId,
    required double latitude,
    required double longitude,
    required String city,
    required String pincode,
    String? locality,
  }) {
    final geohash = LocationUtils.encodeGeohash(latitude, longitude);
    final (refLat, refLon) = referenceCoordinates;
    _workshops = _workshops.map((ws) {
      if (ws.id != workshopId) return ws;
      final dist = LocationUtils.calculateDistanceKm(refLat, refLon, latitude, longitude);
      return ws.copyWith(
        latitude: latitude,
        longitude: longitude,
        city: city.trim().isNotEmpty ? city.trim() : ws.city,
        pincode: pincode.trim().isNotEmpty ? pincode.trim() : ws.pincode,
        locality: (locality != null && locality.trim().isNotEmpty) ? locality.trim() : ws.locality,
        geohash: geohash,
        distanceKm: dist,
      );
    }).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      unawaited(
        _cloud.patchDocumentStrict(
          collectionPath: FirestoreCollections.workshops,
          docId: workshopId,
          fields: <String, dynamic>{
            'latitude': latitude,
            'longitude': longitude,
            'geohash': geohash,
            if (city.trim().isNotEmpty) 'city': city.trim(),
            if (pincode.trim().isNotEmpty) 'pincode': pincode.trim(),
            if (locality != null && locality.trim().isNotEmpty) 'locality': locality.trim(),
          },
          serverTimestampFields: const ['updatedAt'],
          requireExists: true,
        ).catchError((_) {}),
      );
    }
    notifyListeners();
  }

  void updateWorkshopFacilities(String workshopId, List<String> amenities) {
    final cleaned = amenities.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList();
    _workshops = _workshops.map((ws) => ws.id == workshopId ? ws.copyWith(amenities: cleaned) : ws).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      unawaited(
        _cloud.patchDocumentStrict(
          collectionPath: FirestoreCollections.workshops,
          docId: workshopId,
          fields: <String, dynamic>{'amenities': cleaned},
          serverTimestampFields: const ['updatedAt'],
          requireExists: false,
        ).catchError((_) {}),
      );
    }
    notifyListeners();
  }

  void updateWorkshopLogo(String workshopId, String logoBase64) {
    _workshops = _workshops.map((ws) => ws.id == workshopId ? ws.copyWith(logoBase64: logoBase64) : ws).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      unawaited(
        _cloud.patchDocumentStrict(
          collectionPath: FirestoreCollections.workshops,
          docId: workshopId,
          fields: <String, dynamic>{'logoBase64': logoBase64},
          serverTimestampFields: const ['updatedAt'],
          requireExists: false,
        ).catchError((_) {}),
      );
    }
    notifyListeners();
  }

  void updateWorkshopBanking(String workshopId, WorkshopBankingDetails bank) {
    final cleanBank = bank.copyWith(
      accountHolderName: bank.accountHolderName.trim(),
      bankName: bank.bankName.trim(),
      accountNumber: bank.accountNumber.trim(),
      ifscCode: bank.ifscCode.trim().toUpperCase(),
      branchName: bank.branchName.trim(),
      upiId: (bank.upiId ?? '').trim(),
      isVerified: true,
    );
    _workshops = _workshops
        .map((ws) => ws.id == workshopId
            ? ws.copyWith(
                bankingDetails: cleanBank,
                upiId: (cleanBank.upiId ?? '').isNotEmpty ? cleanBank.upiId : ws.upiId,
              )
            : ws)
        .toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      unawaited(
        _cloud.patchDocumentStrict(
          collectionPath: FirestoreCollections.workshops,
          docId: workshopId,
          fields: <String, dynamic>{
            'bankingDetails': cleanBank.toJson(),
            if ((cleanBank.upiId ?? '').isNotEmpty) 'upiId': cleanBank.upiId!,
          },
          serverTimestampFields: const ['updatedAt'],
          requireExists: false,
        ).catchError((_) {}),
      );
    }
    _appendAuditLog(
      AuditActionType.bankingDetailsModified,
      _authSession.currentUser?.name ?? 'Workshop Owner',
      _authSession.currentUser?.role ?? UserRole.workshopPartner,
      cleanBank.bankName,
      'Updated banking payout account (${cleanBank.maskedAccountNumber})',
    );
    notifyListeners();
  }

  // Availability management
  void toggleWorkshopWorkingDay(String workshopId, String day) {
    _workshops = _workshops.map((ws) {
      if (ws.id != workshopId) return ws;
      final days = List<String>.from(ws.workingDays);
      if (days.contains(day)) {
        if (days.length > 1) days.remove(day);
      } else {
        days.add(day);
      }
      return ws.copyWith(workingDays: days);
    }).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void addWorkshopTimeSlot(String workshopId, String slot) {
    final clean = slot.trim();
    if (clean.isEmpty) return;
    _workshops = _workshops.map((ws) {
      if (ws.id != workshopId) return ws;
      if (ws.availableTimeSlots.contains(clean)) return ws;
      return ws.copyWith(availableTimeSlots: [...ws.availableTimeSlots, clean]);
    }).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void editWorkshopTimeSlot(String workshopId, String oldSlot, String newSlot) {
    final clean = newSlot.trim();
    if (clean.isEmpty) return;
    _workshops = _workshops.map((ws) {
      if (ws.id != workshopId) return ws;
      final updatedSlots = ws.availableTimeSlots.map((s) => s == oldSlot ? clean : s).toList();
      final updatedDisabled = ws.disabledTimeSlots.map((s) => s == oldSlot ? clean : s).toList();
      return ws.copyWith(availableTimeSlots: updatedSlots, disabledTimeSlots: updatedDisabled);
    }).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteWorkshopTimeSlot(String workshopId, String slot) {
    _workshops = _workshops.map((ws) {
      if (ws.id != workshopId) return ws;
      return ws.copyWith(
        availableTimeSlots: ws.availableTimeSlots.where((s) => s != slot).toList(),
        disabledTimeSlots: ws.disabledTimeSlots.where((s) => s != slot).toList(),
      );
    }).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void toggleWorkshopTimeSlotEnabled(String workshopId, String slot) {
    _workshops = _workshops.map((ws) {
      if (ws.id != workshopId) return ws;
      final disabled = List<String>.from(ws.disabledTimeSlots);
      if (disabled.contains(slot)) {
        disabled.remove(slot);
      } else {
        disabled.add(slot);
      }
      return ws.copyWith(disabledTimeSlots: disabled);
    }).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void addWorkshopHolidayDate(String workshopId, String dateStr) {
    final clean = dateStr.trim();
    if (clean.isEmpty) return;
    _workshops = _workshops.map((ws) {
      if (ws.id != workshopId) return ws;
      if (ws.holidayDates.contains(clean)) return ws;
      return ws.copyWith(holidayDates: [...ws.holidayDates, clean]);
    }).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void removeWorkshopHolidayDate(String workshopId, String dateStr) {
    _workshops = _workshops.map((ws) {
      if (ws.id != workshopId) return ws;
      return ws.copyWith(holidayDates: ws.holidayDates.where((d) => d != dateStr).toList());
    }).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  // Partner & Admin Service / Offer CRUD
  void updateWorkshopService(String workshopId, WorkshopService svc, {bool requireApproval = false}) {
    _workshops = _workshops.map((ws) {
      if (ws.id != workshopId) return ws;
      final exists = ws.services.any((s) => s.id == svc.id);
      final updatedSvc = requireApproval ? svc.copyWith(approvalStatus: ApprovalStatus.pending) : svc;
      final updatedList = exists
          ? ws.services.map((s) => s.id == svc.id ? updatedSvc : s).toList()
          : [...ws.services, updatedSvc];
      return ws.copyWith(services: updatedList);
    }).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void toggleWorkshopServiceAvailability(String workshopId, String serviceId) {
    _workshops = _workshops.map((ws) {
      if (ws.id != workshopId) return ws;
      return ws.copyWith(
        services: ws.services.map((s) => s.id == serviceId ? s.copyWith(isAvailable: !s.isAvailable) : s).toList(),
      );
    }).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteWorkshopService(String workshopId, String serviceId) {
    final referenced = _bookings.any((b) => b.workshopId == workshopId && b.services.any((s) => s.id == serviceId));
    _workshops = _workshops.map((ws) {
      if (ws.id != workshopId) return ws;
      final updated = referenced
          ? ws.services.map((s) => s.id == serviceId ? s.copyWith(isDeleted: true, isAvailable: false) : s).toList()
          : ws.services.where((s) => s.id != serviceId).toList();
      return ws.copyWith(services: updated);
    }).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void toggleOfferActive(String workshopId, String offerId) {
    _workshops = _workshops.map((ws) {
      if (ws.id != workshopId) return ws;
      return ws.copyWith(
        offers: ws.offers.map((o) => o.id == offerId ? o.copyWith(isActive: !o.isActive) : o).toList(),
      );
    }).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteWorkshopOffer(String workshopId, String offerId) {
    _workshops = _workshops.map((ws) {
      if (ws.id != workshopId) return ws;
      return ws.copyWith(offers: ws.offers.where((o) => o.id != offerId).toList());
    }).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  // Admin Workshop Full Management
  void adminUpsertWorkshop(Workshop ws) {
    final idx = _workshops.indexWhere((w) => w.id == ws.id);
    final updated = ws.copyWith(geohash: LocationUtils.encodeGeohash(ws.latitude, ws.longitude));
    if (idx >= 0) {
      _workshops[idx] = updated;
    } else {
      _workshops = [updated, ..._workshops];
    }
    _recomputeDistances();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void adminToggleWorkshopActive(String workshopId) {
    _workshops = _workshops.map((w) => w.id == workshopId ? w.copyWith(isActive: !w.isActive) : w).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void adminToggleWorkshopShopEnabled(String workshopId, {bool? enabled}) {
    final target = _workshops.where((w) => w.id == workshopId).firstOrNull;
    if (target == null) return;
    final nextVal = enabled ?? !target.isShopEnabled;
    final nextPro = nextVal ? true : target.isProEnabled;
    _workshops = _workshops
        .map((w) => w.id == workshopId ? w.copyWith(isShopEnabled: nextVal, isProEnabled: nextPro) : w)
        .toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      unawaited(
        _cloud.callCloudFunction(
          'adminUpdateWorkshopModules',
          data: {
            'workshopId': workshopId,
            'isProEnabled': nextPro,
            'isShopEnabled': nextVal,
          },
        ),
      );
    }
    _appendAuditLog(
      AuditActionType.workshopShopToggled,
      'Nandhi Admin',
      UserRole.admin,
      target.name,
      nextVal
          ? 'Authorized My Shop & Product publishing (PRO) for ${target.name}'
          : 'Locked/Revoked My Shop & Product publishing for ${target.name}',
      previousValue: target.isShopEnabled ? 'Enabled' : 'Locked',
      newValue: nextVal ? 'Enabled' : 'Locked',
    );
    _addNotification(
      role: UserRole.workshopPartner,
      workshopId: target.id,
      title: nextVal ? 'My Shop (PRO) Feature Enabled!' : 'My Shop Feature Locked',
      message: nextVal
          ? 'Admin has authorized My Shop publishing for ${target.name}. Open CRM/ERP PRO -> My Shop to add & publish products.'
          : 'Admin has disabled My Shop publishing for ${target.name}. Existing workshop products are hidden from customers.',
      type: 'SHOP',
    );
    notifyListeners();
  }

  void adminToggleWorkshopProEnabled(String workshopId, {bool? enabled}) {
    final target = _workshops.where((w) => w.id == workshopId).firstOrNull;
    if (target == null) return;
    final nextVal = enabled ?? !target.isProEnabled;
    final nextShop = nextVal ? target.isShopEnabled : false;
    _workshops = _workshops
        .map((w) => w.id == workshopId
            ? w.copyWith(
                isProEnabled: nextVal,
                isShopEnabled: nextShop,
              )
            : w)
        .toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      unawaited(
        _cloud.callCloudFunction(
          'adminUpdateWorkshopModules',
          data: {
            'workshopId': workshopId,
            'isProEnabled': nextVal,
            'isShopEnabled': nextShop,
          },
        ),
      );
    }
    _appendAuditLog(
      AuditActionType.workshopProToggled,
      'Nandhi Admin',
      UserRole.admin,
      target.name,
      nextVal
          ? 'Upgraded ${target.name} to PRO Version (CRM/ERP/HRMS & My Shop)'
          : 'Reverted ${target.name} to Standard Version (PRO features locked)',
      previousValue: target.isProEnabled ? 'PRO' : 'Standard',
      newValue: nextVal ? 'PRO' : 'Standard',
    );
    _addNotification(
      role: UserRole.workshopPartner,
      workshopId: target.id,
      title: nextVal ? 'PRO Version Unlocked!' : 'PRO Version Disabled',
      message: nextVal
          ? 'Admin upgraded ${target.name} to PRO Plan. CRM/ERP/HRMS suite is now active.'
          : 'Admin disabled PRO Plan for ${target.name}.',
      type: 'SYSTEM',
    );
    notifyListeners();
  }

  String adminDeleteWorkshop(String workshopId) {
    final hasBookings = _bookings.any((b) => b.workshopId == workshopId);
    if (hasBookings) {
      _workshops = _workshops.map((w) => w.id == workshopId ? w.copyWith(isActive: false) : w).toList();
      _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
      notifyListeners();
      return 'Workshop has linked bookings — deactivated cleanly instead of permanent deletion.';
    }
    _workshops = _workshops.where((w) => w.id != workshopId).toList();
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
    return 'Workshop deleted permanently.';
  }

  Future<String?> updateWorkshopProfileImmediate(
    String workshopId,
    WorkshopProfileUpdate update, {
    bool createRequest = true,
  }) async {
    final ws = _workshops.firstWhere((w) => w.id == workshopId, orElse: () => _fallbackWorkshop);
    final lat = update.latitude ?? ws.latitude;
    final lon = update.longitude ?? ws.longitude;
    _workshops = _workshops.map((w) {
      if (w.id != workshopId) return w;
      return w.copyWith(
        name: update.name,
        ownerName: update.ownerName,
        phone: update.phone,
        email: update.email,
        address: update.address,
        locality: update.locality.isNotEmpty ? update.locality : w.locality,
        city: update.city,
        state: update.state,
        pincode: update.pincode,
        latitude: lat,
        longitude: lon,
        geohash: LocationUtils.encodeGeohash(lat, lon),
        openingHours: update.openingHours,
        weeklyHolidays: update.weeklyHolidays,
        about: update.about,
        gstNumber: update.gstNumber,
        amenities: update.amenities,
        isDoorstepAvailable: update.isDoorstepAvailable,
        logoBase64: update.logoBase64 ?? w.logoBase64,
      );
    }).toList();
    _recomputeDistances();
    if (createRequest) {
      _approvalRequests = [
        ApprovalRequest(
          id: 'req_prof_${DateTime.now().millisecondsSinceEpoch}',
          workshopId: workshopId,
          workshopName: ws.name,
          userId: _authSession.currentUser?.id ?? 'usr_partner_1',
          requestType: ApprovalRequestType.workshopProfileChange,
          entityId: workshopId,
          title: 'Profile Update: ${update.name}',
          description: 'Location, timings, and verified facilities updated.',
          previousValue: '${ws.locality}, ${ws.city}',
          proposedValue: '${update.locality}, ${update.city} (${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)})',
          createdAt: 'Just now',
          updatedAt: 'Just now',
          profilePayload: update,
        ),
        ..._approvalRequests,
      ];
      _saveJson('approvals_v2', _approvalRequests.map((e) => e.toJson()).toList());
    }
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());

    final cur = _authSession.currentUser;
    if (cur != null && (cur.workshopId == workshopId || cur.role == UserRole.workshopPartner)) {
      _authSession = AuthSession(
        currentUser: cur.copyWith(
          name: update.ownerName.trim().isNotEmpty ? update.ownerName.trim() : cur.name,
          phone: update.phone.trim().isNotEmpty ? update.phone.trim() : cur.phone,
          email: update.email.trim().isNotEmpty ? update.email.trim() : cur.email,
        ),
        isAuthenticated: true,
        token: _authSession.token,
      );
      _saveJson('auth_session', _authSession.toJson());
    }
    notifyListeners();

    if (!_cloud.hasAuthToken) {
      return 'Saved locally. Sign in with Cloud access to sync.';
    }
    final geohash = LocationUtils.encodeGeohash(lat, lon);
    try {
      await _cloud.patchDocumentStrict(
        collectionPath: FirestoreCollections.workshops,
        docId: workshopId,
        fields: <String, dynamic>{
          'name': update.name,
          'ownerName': update.ownerName,
          'phone': update.phone,
          'email': update.email,
          'address': update.address,
          'locality': update.locality.isNotEmpty ? update.locality : ws.locality,
          'city': update.city,
          'state': update.state,
          'pincode': update.pincode,
          'latitude': lat,
          'longitude': lon,
          'geohash': geohash,
          'openingHours': update.openingHours,
          'weeklyHolidays': update.weeklyHolidays,
          'about': update.about,
          'gstNumber': update.gstNumber,
          'amenities': update.amenities,
          'isDoorstepAvailable': update.isDoorstepAvailable,
          if ((update.logoBase64 ?? ws.logoBase64) != null) 'logoBase64': update.logoBase64 ?? ws.logoBase64,
        },
        serverTimestampFields: const ['updatedAt'],
        requireExists: false,
      );
      final uid = (_cloud.firebaseUid ?? cur?.id ?? '').trim();
      if (uid.isNotEmpty) {
        unawaited(
          _cloud.patchDocumentStrict(
            collectionPath: 'users',
            docId: uid,
            fields: <String, dynamic>{
              if (update.ownerName.trim().isNotEmpty) 'name': update.ownerName.trim(),
              if (update.phone.trim().isNotEmpty) 'phone': update.phone.trim(),
            },
            serverTimestampFields: const ['updatedAt'],
            requireExists: false,
          ).catchError((_) {}),
        );
      }
      return null;
    } catch (e) {
      return 'Saved locally, cloud sync failed: ${e.toString().replaceFirst('Exception: ', '')}';
    }
  }

  String? requestSettlementWithdrawal(String workshopId, int amount) {
    final wsIdx = _workshops.indexWhere((w) => w.id == workshopId);
    if (wsIdx < 0) return 'Workshop not found.';
    final ws = _workshops[wsIdx];
    final bank = ws.bankingDetails;
    if (bank == null || bank.accountNumber.trim().isEmpty || bank.ifscCode.trim().isEmpty) {
      return 'Please add and save your bank account details in Profile or Payouts before requesting a withdrawal.';
    }
    if (amount <= 0) return 'Enter a valid withdrawal amount.';
    if (amount > ws.unsettledEarnings) return 'Requested amount exceeds unsettled balance (₹${ws.unsettledEarnings}).';

    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    final sw = SettlementWithdrawal(
      id: 'settle_${DateTime.now().millisecondsSinceEpoch}',
      workshopId: workshopId,
      workshopName: ws.name,
      amount: amount,
      status: SettlementWithdrawalStatus.pendingConfirmation,
      bankName: bank.bankName,
      accountNumberMasked: bank.maskedAccountNumber,
      ifscCode: bank.ifscCode,
      accountHolderName: bank.accountHolderName.isNotEmpty ? bank.accountHolderName : ws.ownerName,
      upiId: (bank.upiId ?? '').isNotEmpty ? bank.upiId : ws.resolvedUpiId,
      requestedBy: _authSession.currentUser?.name ?? ws.ownerName,
      createdAt: nowStr,
    );
    _settlementWithdrawals = [sw, ..._settlementWithdrawals];
    _workshops[wsIdx] = ws.copyWith(unsettledEarnings: ws.unsettledEarnings - amount);
    _saveJson('settlements_v2', _settlementWithdrawals.map((e) => e.toJson()).toList());
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      unawaited(
        _cloud.createDocumentStrict(
          collectionPath: FirestoreCollections.settlementWithdrawals,
          docId: sw.id,
          fields: sw.toJson(),
          serverTimestampFields: const ['updatedAt'],
        ).catchError((_) {}),
      );
    }
    _appendAuditLog(
      AuditActionType.payoutRequested,
      ws.ownerName,
      UserRole.workshopPartner,
      ws.name,
      'Requested settlement withdrawal of ₹$amount',
    );
    notifyListeners();
    return null;
  }

  void confirmSettlementWithdrawal(String settlementId, {required String txnRef, String? adminNote}) {
    final idx = _settlementWithdrawals.indexWhere((s) => s.id == settlementId);
    if (idx < 0) return;
    final sw = _settlementWithdrawals[idx];
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    _settlementWithdrawals[idx] = sw.copyWith(
      status: SettlementWithdrawalStatus.confirmed,
      confirmedAt: nowStr,
      confirmedBy: _authSession.currentUser?.name ?? 'Admin Master',
      transactionRef: txnRef,
      adminNote: adminNote,
    );
    _saveJson('settlements_v2', _settlementWithdrawals.map((e) => e.toJson()).toList());
    _appendAuditLog(
      AuditActionType.paymentProcessed,
      'Admin Master',
      UserRole.admin,
      sw.workshopName,
      'Settled ₹${sw.amount} (Ref: $txnRef)',
    );
    notifyListeners();
  }

  void rejectSettlementWithdrawal(String settlementId, String reason) {
    final idx = _settlementWithdrawals.indexWhere((s) => s.id == settlementId);
    if (idx < 0) return;
    final sw = _settlementWithdrawals[idx];
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    _settlementWithdrawals[idx] = sw.copyWith(
      status: SettlementWithdrawalStatus.rejected,
      confirmedAt: nowStr,
      confirmedBy: 'Admin Master',
      adminNote: reason,
    );
    _workshops = _workshops
        .map((w) => w.id == sw.workshopId ? w.copyWith(unsettledEarnings: w.unsettledEarnings + sw.amount) : w)
        .toList();
    _saveJson('settlements_v2', _settlementWithdrawals.map((e) => e.toJson()).toList());
    _saveJson('workshops_v2', _workshops.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  // Workshop CRM, ERP & HRMS actions

  void releaseBay(String bayId) {
    final bays = List<WorkshopBay>.from(_workshopBays);
    final bIdx = bays.indexWhere((b) => b.id == bayId);
    if (bIdx < 0) return;
    final bay = bays[bIdx];
    final affectedJobIds = _jobCards
        .where((jc) =>
            bay.matchesJobCard(jc) ||
            (bay.currentJobCardNumber != null &&
                bay.currentJobCardNumber!.isNotEmpty &&
                jc.jobCardNumber == bay.currentJobCardNumber) ||
            (bay.currentVehicleReg != null &&
                bay.currentVehicleReg!.isNotEmpty &&
                jc.workshopId == bay.workshopId &&
                jc.stage.isActiveFloorStage &&
                jc.vehicleRegNumber.toLowerCase() == bay.currentVehicleReg!.toLowerCase()))
        .map((jc) => jc.id)
        .toSet();

    bays[bIdx] = bay.copyWith(
      isOccupied: false,
      clearCurrent: true,
      statusNote: 'Ready for allocation',
    );
    _workshopBays = bays;

    if (affectedJobIds.isNotEmpty) {
      _jobCards = _jobCards.map((jc) {
        if (!affectedJobIds.contains(jc.id)) return jc;
        return jc.copyWith(
          bayId: '',
          assignedBay: 'Unassigned',
          stage: jc.stage == JobCardStage.inProgress ? JobCardStage.qualityCheck : jc.stage,
        );
      }).toList();
    }
    _saveJson('bays_v2', _workshopBays.map((e) => e.toJson()).toList());
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void upsertWorkshopBay(WorkshopBay bay) {
    final bays = List<WorkshopBay>.from(_workshopBays);
    final idx = bays.indexWhere((b) => b.id == bay.id);
    if (idx >= 0) {
      bays[idx] = bay;
    } else {
      bays.add(bay);
    }
    _workshopBays = bays;
    _saveJson('bays_v2', _workshopBays.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteWorkshopBay(String bayId) {
    _workshopBays = _workshopBays.where((b) => b.id != bayId).toList();
    _saveJson('bays_v2', _workshopBays.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void allocateBay(String bayId, JobCard jc) {
    final bays = List<WorkshopBay>.from(_workshopBays);
    final bIdx = bays.indexWhere((b) => b.id == bayId);
    if (bIdx < 0) return;
    final bay = bays[bIdx];
    // Free any other bay previously holding this same job card
    for (var i = 0; i < bays.length; i++) {
      if (i != bIdx && bays[i].matchesJobCard(jc)) {
        bays[i] = bays[i].copyWith(
          isOccupied: false,
          clearCurrent: true,
          statusNote: 'Ready for allocation',
        );
      }
    }
    bays[bIdx] = bay.copyWith(
      isOccupied: true,
      currentJobCardNumber: jc.jobCardNumber,
      currentVehicleReg: jc.vehicleRegNumber,
      assignedTechnicianName: jc.assignedTechnician.isEmpty ? 'Assigned Tech' : jc.assignedTechnician,
      statusNote: 'Work in Progress',
    );
    _workshopBays = bays;
    final updatedStage = jc.stage.isActiveFloorStage ? jc.stage : JobCardStage.inProgress;
    _jobCards = _jobCards
        .map((j) => j.id == jc.id
            ? j.copyWith(
                bayId: bay.id,
                assignedBay: bay.name,
                stage: updatedStage,
              )
            : j)
        .toList();
    _saveJson('bays_v2', _workshopBays.map((e) => e.toJson()).toList());
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void allocateBayManual({
    required String bayId,
    required String vehicleReg,
    required String technicianName,
    String customerName = 'Walk-In Customer',
    String complaints = 'Bay Service',
  }) {
    final bIdx = _workshopBays.indexWhere((b) => b.id == bayId);
    if (bIdx < 0) return;
    final bay = _workshopBays[bIdx];
    createWalkInJobCard(
      workshopId: bay.workshopId,
      customerName: customerName.trim().isEmpty ? 'Walk-In Customer' : customerName.trim(),
      customerPhone: '',
      vehicleReg: vehicleReg.trim().isEmpty ? 'TN-38-WALKIN' : vehicleReg.trim().toUpperCase(),
      vehicleModel: 'Workshop Vehicle',
      odometerKm: 0,
      assignedBay: bay.name,
      technician: technicianName.trim().isEmpty ? 'Floor Technician' : technicianName.trim(),
      complaints: complaints.trim().isEmpty ? 'Bay Service' : complaints.trim(),
      estimate: 1000,
    );
  }

  JobCard ensureJobCardForBooking(Booking booking) {
    final existing = _jobCards
        .where((jc) =>
            jc.id == booking.jobCardId ||
            jc.bookingId == booking.id ||
            (booking.vehicle.regNumber.isNotEmpty &&
                jc.workshopId == booking.workshopId &&
                jc.vehicleRegNumber.toLowerCase() == booking.vehicle.regNumber.toLowerCase() &&
                jc.stage.isActiveFloorStage))
        .firstOrNull;
    if (existing != null) {
      if (booking.jobCardId != existing.id) {
        _bookings = _bookings
            .map((b) => b.id == booking.id ? b.copyWith(jobCardId: existing.id) : b)
            .toList();
        _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
        notifyListeners();
      }
      return existing;
    }

    final num = 'JC-${100 + _jobCards.length + 1}';
    final servicesDesc = booking.services.map((s) => s.name).join(', ');
    final firstFreeBay = _workshopBays
        .where((b) => b.workshopId == booking.workshopId && !b.isEffectivelyOccupied(_jobCards))
        .firstOrNull;
    final jc = JobCard(
      id: 'jc_${DateTime.now().millisecondsSinceEpoch}',
      jobCardNumber: num,
      workshopId: booking.workshopId,
      customerName: booking.customerName,
      customerPhone: booking.customerPhone,
      vehicleRegNumber: booking.vehicle.regNumber.toUpperCase(),
      vehicleMakeModel: '${booking.vehicle.make} ${booking.vehicle.model}'.trim(),
      odometerKm: booking.vehicle.odometerKm,
      fuelLevel: '1/2',
      assignedBay: firstFreeBay?.name ?? 'Unassigned',
      bayId: firstFreeBay?.id ?? '',
      assignedTechnician: booking.technicianName ?? 'Floor Technician',
      stage: JobCardStage.inProgress,
      customerComplaints: servicesDesc.isEmpty ? 'Vehicle General Service' : servicesDesc,
      estimatedDeliveryTime: '${booking.scheduledDate}, 6:00 PM',
      createdAt: DateFormat('dd MMM, hh:mm a').format(DateTime.now()),
      totalEstimatedCost: booking.totalAmount,
      bookingId: booking.id,
      serviceAdvisorName: booking.serviceAdvisor ?? 'Santhosh Raj',
      laborItems: booking.services
          .map((s) => JobCardLaborItem(description: s.name, hours: 1.0, charge: s.effectivePrice))
          .toList(),
    );
    _jobCards = [jc, ..._jobCards];
    _bookings = _bookings.map((b) {
      if (b.id != booking.id) return b;
      final nextStatus = (b.status == BookingStatus.requested || b.status == BookingStatus.accepted)
          ? BookingStatus.serviceStarted
          : b.status;
      return b.copyWith(status: nextStatus, jobCardId: jc.id);
    }).toList();
    _verifiedJobCardBookingIds = {..._verifiedJobCardBookingIds, booking.id};
    _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    if (firstFreeBay != null) {
      allocateBay(firstFreeBay.id, jc);
    } else {
      _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
      notifyListeners();
    }
    return jc;
  }

  void advanceJobCardStage(String jobCardId, JobCardStage nextStage) {
    final cards = List<JobCard>.from(_jobCards);
    final idx = cards.indexWhere((j) => j.id == jobCardId);
    if (idx < 0) return;
    final jc = cards[idx];
    cards[idx] = jc.copyWith(stage: nextStage);
    _jobCards = cards;
    if (!nextStage.isActiveFloorStage) {
      final bays = List<WorkshopBay>.from(_workshopBays);
      for (var i = 0; i < bays.length; i++) {
        if (bays[i].matchesJobCard(jc)) {
          bays[i] = bays[i].copyWith(isOccupied: false, clearCurrent: true, statusNote: 'Ready for allocation');
        }
      }
      _workshopBays = bays;
      _saveJson('bays_v2', _workshopBays.map((e) => e.toJson()).toList());
    }
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    final assignedEmp = _workshopEmployees.where((e) =>
        e.workshopId == jc.workshopId &&
        e.name.trim().toLowerCase() == jc.assignedTechnician.trim().toLowerCase()).firstOrNull;
    if (assignedEmp != null) {
      syncEmployeePerformanceSnapshot(jc.workshopId, assignedEmp.id);
    }
    notifyListeners();
  }

  void createWalkInJobCard({
    required String workshopId,
    required String customerName,
    required String customerPhone,
    required String vehicleReg,
    required String vehicleModel,
    required int odometerKm,
    required String assignedBay,
    required String technician,
    required String complaints,
    required int estimate,
  }) {
    final num = 'JC-${100 + _jobCards.length + 1}';
    final matchingBay = _workshopBays.where((b) => b.workshopId == workshopId && b.name == assignedBay).firstOrNull;
    final jc = JobCard(
      id: 'jc_${DateTime.now().millisecondsSinceEpoch}',
      jobCardNumber: num,
      workshopId: workshopId,
      customerName: customerName,
      customerPhone: customerPhone,
      vehicleRegNumber: vehicleReg.toUpperCase(),
      vehicleMakeModel: vehicleModel,
      odometerKm: odometerKm,
      fuelLevel: '1/2',
      assignedBay: assignedBay,
      bayId: matchingBay?.id ?? '',
      assignedTechnician: technician,
      stage: JobCardStage.inProgress,
      customerComplaints: complaints,
      estimatedDeliveryTime: '06:30 PM Today',
      createdAt: DateFormat('dd MMM, hh:mm a').format(DateTime.now()),
      totalEstimatedCost: estimate,
    );
    _jobCards = [jc, ..._jobCards];
    if (matchingBay != null) {
      allocateBay(matchingBay.id, jc);
    } else {
      _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
      notifyListeners();
    }
  }

  void updateJobCardFull(JobCard updated) {
    final cards = List<JobCard>.from(_jobCards);
    final idx = cards.indexWhere((j) => j.id == updated.id);
    if (idx < 0) return;
    final prev = cards[idx];
    cards[idx] = updated;
    _jobCards = cards;
    if (prev.assignedBay != updated.assignedBay || prev.bayId != updated.bayId) {
      final bays = List<WorkshopBay>.from(_workshopBays);
      for (var i = 0; i < bays.length; i++) {
        final b = bays[i];
        if (b.matchesJobCard(prev) && b.id != updated.bayId && b.name != updated.assignedBay) {
          bays[i] = b.copyWith(isOccupied: false, clearCurrent: true, statusNote: 'Ready for allocation');
        } else if (updated.stage.isActiveFloorStage && (b.id == updated.bayId || b.name == updated.assignedBay)) {
          bays[i] = b.copyWith(
            isOccupied: true,
            currentJobCardNumber: updated.jobCardNumber,
            currentVehicleReg: updated.vehicleRegNumber,
            assignedTechnicianName: updated.assignedTechnician,
            statusNote: 'Work in Progress',
          );
        }
      }
      _workshopBays = bays;
      _saveJson('bays_v2', _workshopBays.map((e) => e.toJson()).toList());
    }
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    final assignedEmp = _workshopEmployees.where((e) =>
        e.workshopId == updated.workshopId &&
        e.name.trim().toLowerCase() == updated.assignedTechnician.trim().toLowerCase()).firstOrNull;
    if (assignedEmp != null) {
      syncEmployeePerformanceSnapshot(updated.workshopId, assignedEmp.id);
    }
    notifyListeners();
  }

  void deleteJobCard(String jobCardId) {
    final target = _jobCards.where((j) => j.id == jobCardId).firstOrNull;
    _jobCards = _jobCards.where((j) => j.id != jobCardId).toList();
    if (target != null) {
      final bays = List<WorkshopBay>.from(_workshopBays);
      for (var i = 0; i < bays.length; i++) {
        if (bays[i].matchesJobCard(target)) {
          bays[i] = bays[i].copyWith(isOccupied: false, clearCurrent: true, statusNote: 'Ready for allocation');
        }
      }
      _workshopBays = bays;
      _saveJson('bays_v2', _workshopBays.map((e) => e.toJson()).toList());
    }
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void addPartToJobCard(String jobCardId, SparePartInventoryItem part, int qty) {
    if (qty <= 0) return;
    final cards = List<JobCard>.from(_jobCards);
    final idx = cards.indexWhere((j) => j.id == jobCardId);
    if (idx < 0) return;
    final jc = cards[idx];
    final existingIdx = jc.partsUsed.indexWhere((p) => p.partId == part.id);
    final updatedParts = List<JobCardPartItem>.from(jc.partsUsed);
    if (existingIdx >= 0) {
      final ex = updatedParts[existingIdx];
      updatedParts[existingIdx] = JobCardPartItem(
        partId: ex.partId,
        partName: ex.partName,
        quantity: ex.quantity + qty,
        unitPrice: ex.unitPrice,
        gstRate: ex.gstRate,
      );
    } else {
      updatedParts.add(JobCardPartItem(
        partId: part.id,
        partName: part.name,
        quantity: qty,
        unitPrice: part.sellingPrice,
        gstRate: part.gstRate.round(),
      ));
    }
    final newTotal = updatedParts.fold<int>(0, (s, p) => s + p.totalPrice) +
        jc.laborItems.fold<int>(0, (s, l) => s + l.charge);
    cards[idx] = jc.copyWith(partsUsed: updatedParts, totalEstimatedCost: newTotal);
    _jobCards = cards;
    adjustPartStock(part.id, -qty, reason: 'Consumed on ${jc.jobCardNumber}');
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void addCustomPartToJobCard(String jobCardId, String partName, int qty, int unitPrice) {
    if (partName.trim().isEmpty || qty <= 0 || unitPrice <= 0) return;
    final cards = List<JobCard>.from(_jobCards);
    final idx = cards.indexWhere((j) => j.id == jobCardId);
    if (idx < 0) return;
    final jc = cards[idx];
    final updatedParts = [
      ...jc.partsUsed,
      JobCardPartItem(
        partId: 'custom_${DateTime.now().millisecondsSinceEpoch}',
        partName: partName.trim(),
        quantity: qty,
        unitPrice: unitPrice,
      ),
    ];
    final newTotal = updatedParts.fold<int>(0, (s, p) => s + p.totalPrice) +
        jc.laborItems.fold<int>(0, (s, l) => s + l.charge);
    cards[idx] = jc.copyWith(partsUsed: updatedParts, totalEstimatedCost: newTotal);
    _jobCards = cards;
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void updatePartInJobCard(
    String jobCardId,
    int partIndex, {
    required String partName,
    required int quantity,
    required int unitPrice,
  }) {
    if (partName.trim().isEmpty || quantity <= 0 || unitPrice < 0) return;
    final cards = List<JobCard>.from(_jobCards);
    final idx = cards.indexWhere((j) => j.id == jobCardId);
    if (idx < 0) return;
    final jc = cards[idx];
    if (partIndex < 0 || partIndex >= jc.partsUsed.length) return;
    final oldPart = jc.partsUsed[partIndex];
    final qtyDelta = quantity - oldPart.quantity;
    final updatedParts = List<JobCardPartItem>.from(jc.partsUsed);
    updatedParts[partIndex] = JobCardPartItem(
      partId: oldPart.partId,
      partName: partName.trim(),
      quantity: quantity,
      unitPrice: unitPrice,
      gstRate: oldPart.gstRate,
    );
    final newTotal = updatedParts.fold<int>(0, (s, p) => s + p.totalPrice) +
        jc.laborItems.fold<int>(0, (s, l) => s + l.charge);
    cards[idx] = jc.copyWith(partsUsed: updatedParts, totalEstimatedCost: newTotal);
    _jobCards = cards;
    if (qtyDelta != 0 && _inventoryItems.any((p) => p.id == oldPart.partId)) {
      adjustPartStock(oldPart.partId, -qtyDelta, reason: 'Adjusted qty on ${jc.jobCardNumber}');
    }
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void removePartFromJobCard(String jobCardId, int partIndex) {
    final cards = List<JobCard>.from(_jobCards);
    final idx = cards.indexWhere((j) => j.id == jobCardId);
    if (idx < 0) return;
    final jc = cards[idx];
    if (partIndex < 0 || partIndex >= jc.partsUsed.length) return;
    final removed = jc.partsUsed[partIndex];
    final updatedParts = List<JobCardPartItem>.from(jc.partsUsed)..removeAt(partIndex);
    final newTotal = updatedParts.fold<int>(0, (s, p) => s + p.totalPrice) +
        jc.laborItems.fold<int>(0, (s, l) => s + l.charge);
    cards[idx] = jc.copyWith(partsUsed: updatedParts, totalEstimatedCost: newTotal);
    _jobCards = cards;
    if (_inventoryItems.any((p) => p.id == removed.partId)) {
      adjustPartStock(removed.partId, removed.quantity, reason: 'Returned from ${jc.jobCardNumber}');
    }
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void addLaborToJobCard(String jobCardId, JobCardLaborItem labor) {
    final cards = List<JobCard>.from(_jobCards);
    final idx = cards.indexWhere((j) => j.id == jobCardId);
    if (idx < 0) return;
    final jc = cards[idx];
    final updatedLabor = [...jc.laborItems, labor];
    final newTotal = jc.partsUsed.fold<int>(0, (s, p) => s + p.totalPrice) +
        updatedLabor.fold<int>(0, (s, l) => s + l.charge);
    cards[idx] = jc.copyWith(laborItems: updatedLabor, totalEstimatedCost: newTotal);
    _jobCards = cards;
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void updateLaborInJobCard(
    String jobCardId,
    int laborIndex, {
    required String description,
    required double hours,
    required int charge,
  }) {
    if (description.trim().isEmpty || charge < 0) return;
    final cards = List<JobCard>.from(_jobCards);
    final idx = cards.indexWhere((j) => j.id == jobCardId);
    if (idx < 0) return;
    final jc = cards[idx];
    if (laborIndex < 0 || laborIndex >= jc.laborItems.length) return;
    final updatedLabor = List<JobCardLaborItem>.from(jc.laborItems);
    updatedLabor[laborIndex] = JobCardLaborItem(
      description: description.trim(),
      hours: hours <= 0 ? 1.0 : hours,
      charge: charge,
    );
    final newTotal = jc.partsUsed.fold<int>(0, (s, p) => s + p.totalPrice) +
        updatedLabor.fold<int>(0, (s, l) => s + l.charge);
    cards[idx] = jc.copyWith(laborItems: updatedLabor, totalEstimatedCost: newTotal);
    _jobCards = cards;
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void removeLaborFromJobCard(String jobCardId, int laborIndex) {
    final cards = List<JobCard>.from(_jobCards);
    final idx = cards.indexWhere((j) => j.id == jobCardId);
    if (idx < 0) return;
    final jc = cards[idx];
    if (laborIndex < 0 || laborIndex >= jc.laborItems.length) return;
    final updatedLabor = List<JobCardLaborItem>.from(jc.laborItems)..removeAt(laborIndex);
    final newTotal = jc.partsUsed.fold<int>(0, (s, p) => s + p.totalPrice) +
        updatedLabor.fold<int>(0, (s, l) => s + l.charge);
    cards[idx] = jc.copyWith(laborItems: updatedLabor, totalEstimatedCost: newTotal);
    _jobCards = cards;
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  // Role switcher, audit events & sequence generators

  void setActiveStaffRole(EmployeeRole role, {String? employeeId}) {
    _activeStaffRole = role;
    _activeEmployeeId = employeeId ??
        _workshopEmployees.where((e) => e.role == role && e.isActive).firstOrNull?.id ??
        _workshopEmployees.where((e) => e.role == role).firstOrNull?.id;
    notifyListeners();
  }

  void setExpenseApprovalLimit(int limit) {
    _expenseApprovalLimit = max(0, limit);
    _prefs?.setInt('expense_approval_limit_v1', _expenseApprovalLimit);
    notifyListeners();
  }

  void recordAuditEvent(AuditEvent event) {
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    final stamped = AuditEvent(
      id: event.id.isNotEmpty
          ? event.id
          : 'audit_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(9999)}',
      who: event.who,
      action: event.action,
      entityType: event.entityType,
      entityId: event.entityId,
      reason: event.reason,
      at: event.at.isNotEmpty ? event.at : nowStr,
      previousState: event.previousState,
      newState: event.newState,
      workshopId: event.workshopId.isNotEmpty ? event.workshopId : 'ws_1',
    );
    _auditEvents = [stamped, ..._auditEvents];
    _saveJson('audit_events_v2', _auditEvents.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  String generateJobCardNumber(String workshopId) {
    final year = DateTime.now().year;
    final count = _jobCards.where((j) => j.workshopId == workshopId).length + 1;
    return 'JC-$year-${count.toString().padLeft(4, '0')}';
  }

  String generateInvoiceNumber(String workshopId) {
    final now = DateTime.now();
    final startYear = now.month >= 4 ? now.year : now.year - 1;
    final endYear = (startYear + 1) % 100;
    final fy = '$startYear-${endYear.toString().padLeft(2, '0')}';
    final count = max(
      _invoices.where((i) => i.workshopId == workshopId).length,
      _bookings.where((b) => b.workshopId == workshopId && b.invoice != null).length,
    ) +
        1;
    return 'INV-$fy-${count.toString().padLeft(4, '0')}';
  }

  String generatePoNumber(String workshopId) {
    final count = _purchaseOrders.where((p) => p.workshopId == workshopId).length + 1;
    return 'PO-${count.toString().padLeft(4, '0')}';
  }

  void _syncEmployeeBayStatus(
    String workshopId,
    String? technicianName,
    String? bayName,
    bool occupied,
  ) {
    final cleanTech = (technicianName ?? '').trim();
    if (cleanTech.isEmpty || cleanTech.toLowerCase() == 'unassigned') return;
    _workshopEmployees = _workshopEmployees.map((emp) {
      final matches = emp.workshopId == workshopId &&
          (emp.name.trim().toLowerCase() == cleanTech.toLowerCase() ||
              cleanTech.toLowerCase().contains(emp.name.trim().toLowerCase()));
      if (!matches) return emp;
      if (occupied) {
        return emp.copyWith(
          status: EmployeeWorkStatus.inBay,
          currentBay: (bayName ?? '').trim().isNotEmpty ? bayName!.trim() : emp.currentBay,
        );
      }
      final stillInAnotherBay = _workshopBays.any((b) =>
          b.workshopId == workshopId &&
          b.isOccupied &&
          (bayName == null || b.name.toLowerCase() != bayName.toLowerCase()) &&
          (b.assignedTechnicianName ?? '').toLowerCase().contains(emp.name.trim().toLowerCase()));
      if (stillInAnotherBay) return emp;
      final nextStatus = (emp.status == EmployeeWorkStatus.onLeave || emp.status == EmployeeWorkStatus.offDuty)
          ? emp.status
          : EmployeeWorkStatus.onDuty;
      return emp.copyWith(status: nextStatus, clearBay: true);
    }).toList();
    _saveJson('employees_v2', _workshopEmployees.map((e) => e.toJson()).toList());
  }

  void createJobCard(JobCard jobCard) {
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    _jobCards = [jobCard, ..._jobCards];
    if (jobCard.odometerKm > 0 && jobCard.vehicleId.isNotEmpty) {
      recordOdometerReading(OdometerReading(
        id: 'odo_${DateTime.now().millisecondsSinceEpoch}',
        vehicleId: jobCard.vehicleId,
        km: jobCard.odometerKm,
        recordedAt: nowStr,
        jobCardId: jobCard.id,
        customerId: jobCard.customerId,
        workshopId: jobCard.workshopId,
      ));
    }
    recordAuditEvent(AuditEvent(
      who: jobCard.serviceAdvisorName,
      action: 'JOB_CARD_CREATED',
      entityType: 'JobCard',
      entityId: jobCard.jobCardNumber,
      reason: 'Created for ${jobCard.customerName} (${jobCard.vehicleRegNumber})',
      at: nowStr,
      workshopId: jobCard.workshopId,
    ));
    if (jobCard.stage.isActiveFloorStage &&
        jobCard.assignedBay.trim().isNotEmpty &&
        jobCard.assignedBay.toLowerCase() != 'unassigned') {
      final matchingBay = _workshopBays
          .where((b) => b.workshopId == jobCard.workshopId && b.matchesJobCard(jobCard))
          .firstOrNull;
      if (matchingBay != null) {
        allocateBay(matchingBay.id, jobCard);
      } else {
        _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
      }
      _syncEmployeeBayStatus(
        jobCard.workshopId,
        jobCard.assignedTechnician,
        matchingBay?.name ?? jobCard.assignedBay,
        true,
      );
    } else {
      _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    }
    if ((jobCard.bookingId ?? '').isNotEmpty) {
      _bookings = _bookings
          .map((b) => b.id == jobCard.bookingId
              ? b.copyWith(
                  jobCardId: jobCard.id,
                  technicianName: jobCard.assignedTechnician.isNotEmpty ? jobCard.assignedTechnician : b.technicianName,
                )
              : b)
          .toList();
      _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    }
    notifyListeners();
  }

  void updateJobCardStage(
    String jobCardId,
    JobCardStage newStage, {
    String reason = '',
    String who = 'Service Advisor',
  }) {
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    final todayStr = DateFormat('dd MMM yyyy').format(DateTime.now());
    final dateOnly = DateFormat('dd-MM-yyyy').format(DateTime.now());
    JobCard? updatedJc;
    final cards = List<JobCard>.from(_jobCards);
    for (var i = 0; i < cards.length; i++) {
      final jc = cards[i];
      if (jc.id != jobCardId) continue;
      final prevStage = jc.stage;
      final historyEntry = JobCardStageHistoryItem(
        stage: newStage,
        changedBy: who,
        changedAt: nowStr,
        reason: reason,
      );
      final nextJc = jc.copyWith(
        stage: newStage,
        stageHistory: [...jc.stageHistory, historyEntry],
      );
      cards[i] = nextJc;
      updatedJc = nextJc;

      if (!newStage.isActiveFloorStage) {
        _workshopBays = _workshopBays
            .map((bay) => bay.matchesJobCard(jc)
                ? bay.copyWith(
                    isOccupied: false,
                    clearCurrent: true,
                    statusNote: 'Cleaned and available',
                  )
                : bay)
            .toList();
        _saveJson('bays_v2', _workshopBays.map((e) => e.toJson()).toList());
        _syncEmployeeBayStatus(jc.workshopId, jc.assignedTechnician, jc.assignedBay, false);

        if ((newStage == JobCardStage.delivered || newStage == JobCardStage.closed) &&
            prevStage != JobCardStage.delivered &&
            prevStage != JobCardStage.closed) {
          _workshopEmployees = _workshopEmployees.map((emp) {
            if (emp.workshopId == jc.workshopId &&
                (emp.id == jc.technicianId ||
                    emp.name.trim().toLowerCase() == jc.assignedTechnician.trim().toLowerCase() ||
                    jc.assignedTechnician.toLowerCase().contains(emp.name.trim().toLowerCase()))) {
              return emp.copyWith(jobsCompletedThisMonth: emp.jobsCompletedThisMonth + 1);
            }
            return emp;
          }).toList();
          _saveJson('employees_v2', _workshopEmployees.map((e) => e.toJson()).toList());
        }

        if (newStage == JobCardStage.closed) {
          _workshopCustomers = _workshopCustomers.map((cust) {
            if (cust.id == jc.customerId ||
                (jc.customerPhone.isNotEmpty && cust.phone == jc.customerPhone)) {
              return cust.copyWith(
                totalVisits: cust.totalVisits + 1,
                totalSpend: cust.totalSpend + jc.calculatedTotalCost,
                lastVisitDate: todayStr,
              );
            }
            return cust;
          }).toList();
          _saveJson('crm_customers_v2', _workshopCustomers.map((e) => e.toJson()).toList());
        }
      } else {
        _workshopBays = _workshopBays
            .map((bay) => bay.matchesJobCard(jc)
                ? bay.copyWith(
                    isOccupied: true,
                    currentJobCardNumber: jc.jobCardNumber,
                    currentVehicleReg: jc.vehicleRegNumber,
                    statusNote: 'Job #${jc.jobCardNumber}: ${newStage.displayName}',
                  )
                : bay)
            .toList();
        _saveJson('bays_v2', _workshopBays.map((e) => e.toJson()).toList());
      }

      recordAuditEvent(AuditEvent(
        who: who,
        action: 'STAGE_CHANGE',
        entityType: 'JobCard',
        entityId: jc.jobCardNumber,
        reason: reason.isNotEmpty ? reason : 'Stage updated to ${newStage.displayName}',
        at: nowStr,
        previousState: prevStage.name,
        newState: newStage.name,
        workshopId: jc.workshopId,
      ));
    }
    _jobCards = cards;
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());

    if (updatedJc != null) {
      final jc = updatedJc;
      _bookings = _bookings.map((b) {
        if (b.id != jc.bookingId && b.jobCardId != jc.id) return b;
        if (b.status == BookingStatus.cancelled) return b;
        var mappedStatus = b.status;
        switch (newStage) {
          case JobCardStage.checkIn:
          case JobCardStage.inspection:
          case JobCardStage.estimatePrepared:
          case JobCardStage.awaitingCustomerApproval:
            if (b.status.index < BookingStatus.vehicleReceived.index) {
              mappedStatus = BookingStatus.vehicleReceived;
            }
            break;
          case JobCardStage.approved:
          case JobCardStage.approvedEstimate:
          case JobCardStage.inProgress:
          case JobCardStage.sparesFitted:
            if (b.status.index < BookingStatus.serviceStarted.index) {
              mappedStatus = BookingStatus.serviceStarted;
            }
            break;
          case JobCardStage.qualityCheck:
            if (b.status.index < BookingStatus.serviceCompleted.index) {
              mappedStatus = BookingStatus.serviceCompleted;
            }
            break;
          case JobCardStage.readyForDelivery:
            if (b.status.index < BookingStatus.readyForPickup.index) {
              mappedStatus = BookingStatus.readyForPickup;
            }
            break;
          case JobCardStage.delivered:
          case JobCardStage.closed:
            if (b.isPaid) {
              mappedStatus = BookingStatus.delivered;
            } else if (b.status.index < BookingStatus.readyForPickup.index) {
              mappedStatus = BookingStatus.readyForPickup;
            }
            break;
          case JobCardStage.draft:
          case JobCardStage.cancelled:
          case JobCardStage.rejected:
            break;
        }
        if (mappedStatus == b.status) return b;
        final updatedTimeline = b.timeline.map((item) {
          if (item.status.index <= mappedStatus.index) {
            return item.copyWith(isCompleted: true, time: item.time == 'Pending' ? nowStr : item.time);
          }
          return item;
        }).toList();
        return b.copyWith(
          status: mappedStatus,
          previousStatus: b.status,
          technicianName: jc.assignedTechnician.isNotEmpty ? jc.assignedTechnician : b.technicianName,
          timeline: updatedTimeline,
          statusHistory: [
            ...b.statusHistory,
            StatusHistoryItem(
              previousStatus: b.status,
              newStatus: mappedStatus,
              date: dateOnly,
              time: nowStr,
              changedBy: who,
              serviceAdvisor: jc.serviceAdvisorName,
            ),
          ],
        );
      }).toList();
      _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());

      _addNotification(
        role: UserRole.customer,
        workshopId: jc.workshopId,
        title: 'Job Card Stage: ${newStage.displayName}',
        message: 'Job card #${jc.jobCardNumber} for ${jc.vehicleMakeModel} is now at ${newStage.displayName}.',
        type: 'JOB_CARD',
      );
      final assignedEmp = _workshopEmployees
          .where((e) =>
              e.workshopId == jc.workshopId &&
              (e.id == jc.technicianId || e.name.trim().toLowerCase() == jc.assignedTechnician.trim().toLowerCase()))
          .firstOrNull;
      if (assignedEmp != null) {
        syncEmployeePerformanceSnapshot(jc.workshopId, assignedEmp.id);
      }
    }
    notifyListeners();
  }

  void flagAdditionalWork(String jobCardId, String notes, {String who = 'Technician'}) {
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    JobCard? updatedJc;
    _jobCards = _jobCards.map((jc) {
      if (jc.id != jobCardId) return jc;
      updatedJc = jc.copyWith(
        isAdditionalWorkFlagged: true,
        additionalWorkNotes: notes,
      );
      return updatedJc!;
    }).toList();
    if (updatedJc != null) {
      _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
      recordAuditEvent(AuditEvent(
        who: who,
        action: 'ADDITIONAL_WORK_FLAGGED',
        entityType: 'JobCard',
        entityId: jobCardId,
        reason: notes,
        at: nowStr,
        workshopId: updatedJc!.workshopId,
      ));
      notifyListeners();
    }
  }

  void updateJobCardObservations(String jobCardId, String observations) {
    _jobCards = _jobCards
        .map((jc) => jc.id == jobCardId ? jc.copyWith(technicianObservations: observations) : jc)
        .toList();
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void submitJobCardForQualityCheck(String jobCardId, {String who = 'Technician'}) {
    updateJobCardStage(
      jobCardId,
      JobCardStage.qualityCheck,
      reason: 'Submitted by technician for final quality inspection',
      who: who,
    );
  }

  bool issuePartToJobCard(String jobCardId, JobCardPartItem partItem, {String who = 'Store Keeper'}) {
    final idx = _jobCards.indexWhere((j) => j.id == jobCardId);
    if (idx < 0) return false;
    final jc = _jobCards[idx];
    final invItem = _inventoryItems.where((p) => p.id == partItem.partId).firstOrNull;
    final ws = _workshops.where((w) => w.id == jc.workshopId).firstOrNull;
    final allowNeg = ws?.allowNegativeStock ?? false;
    if (!allowNeg && invItem != null && invItem.stockQuantity < partItem.quantity) {
      return false;
    }
    final updatedParts = [...jc.partsUsed, partItem];
    final newTotal = updatedParts.fold<int>(0, (s, p) => s + p.totalPrice) +
        jc.laborItems.fold<int>(0, (s, l) => s + l.charge);
    _jobCards[idx] = jc.copyWith(partsUsed: updatedParts, totalEstimatedCost: newTotal);
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());

    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    if (invItem != null) {
      recordStockMovement(
        StockMovement(
          id: 'sm_${DateTime.now().millisecondsSinceEpoch}',
          workshopId: jc.workshopId,
          partId: partItem.partId,
          partName: partItem.partName,
          type: StockMovementType.issueToJob,
          qty: partItem.quantity,
          delta: -partItem.quantity,
          reason: 'Fitted to Job Card #${jc.jobCardNumber}',
          jobCardId: jc.id,
          doneBy: who,
          at: nowStr,
        ),
        who: who,
      );
    }
    recordAuditEvent(AuditEvent(
      who: who,
      action: 'ISSUE_SPARES_TO_JOB',
      entityType: 'JobCard',
      entityId: jc.jobCardNumber,
      reason: '${partItem.partName} x${partItem.quantity} issued to bay',
      at: nowStr,
      workshopId: jc.workshopId,
    ));
    notifyListeners();
    return true;
  }

  EstimateCalculatedResult calculateEstimateTotals(
    List<JobCardLaborItem> labourItems,
    List<JobCardPartItem> partItems, {
    int discount = 0,
    bool isInterstate = false,
  }) {
    final partsSum = partItems.fold<int>(0, (s, p) => s + p.totalPrice);
    final labourSum = labourItems.fold<int>(0, (s, l) => s + l.charge);
    final sub = max(0, partsSum + labourSum - discount);
    final gstTotal = (sub * 0.18).toInt();
    final cgst = isInterstate ? 0 : gstTotal ~/ 2;
    final sgst = isInterstate ? 0 : (gstTotal - cgst);
    final igst = isInterstate ? gstTotal : 0;
    return EstimateCalculatedResult(
      partsTotal: partsSum,
      labourTotal: labourSum,
      discount: discount,
      subtotal: sub,
      cgst: cgst,
      sgst: sgst,
      igst: igst,
      gstAmount: gstTotal,
      grandTotal: sub + gstTotal,
    );
  }

  void saveEstimate(Estimate estimate, {String who = 'Service Advisor'}) {
    final exIdx = _estimates.indexWhere((e) => e.id == estimate.id);
    final existing = exIdx >= 0 ? _estimates[exIdx] : null;
    final jc = _jobCards.where((j) => j.id == estimate.jobCardId).firstOrNull;
    final nextVersion = (existing != null &&
            existing.status != JobCardEstimateStatus.draft &&
            existing.status != estimate.status)
        ? existing.version + 1
        : estimate.version;
    final finalEst = estimate.copyWith(
      version: nextVersion,
      workshopId: estimate.workshopId.isNotEmpty ? estimate.workshopId : (jc?.workshopId ?? 'ws_1'),
      customerId: estimate.customerId.isNotEmpty ? estimate.customerId : (jc?.customerId ?? ''),
    );
    if (exIdx >= 0) {
      _estimates[exIdx] = finalEst;
    } else {
      _estimates = [finalEst, ..._estimates];
    }
    _saveJson('estimates_v2', _estimates.map((e) => e.toJson()).toList());

    if (jc != null) {
      final jcIdx = _jobCards.indexWhere((j) => j.id == jc.id);
      if (jcIdx >= 0) {
        if (finalEst.status == JobCardEstimateStatus.sent) {
          _jobCards[jcIdx] = jc.copyWith(
            approvalStatus: JobCardApprovalStatus.pendingCustomer,
            stage: JobCardStage.awaitingCustomerApproval,
            currentEstimateVersion: finalEst.version,
            totalEstimatedCost: finalEst.total > 0 ? finalEst.total : finalEst.calculatedTotal,
          );
          _addNotification(
            role: UserRole.customer,
            workshopId: jc.workshopId,
            title: 'Estimate v${finalEst.version} Awaiting Approval',
            message: 'Detailed estimate for ${jc.vehicleMakeModel} is ready (₹${finalEst.calculatedTotal}).',
            type: 'ESTIMATE',
          );
        } else if (finalEst.status == JobCardEstimateStatus.approved) {
          _jobCards[jcIdx] = jc.copyWith(
            approvalStatus: JobCardApprovalStatus.approved,
            stage: JobCardStage.approved,
            partsUsed: finalEst.partItems.isNotEmpty ? finalEst.partItems : jc.partsUsed,
            laborItems: finalEst.labourItems.isNotEmpty ? finalEst.labourItems : jc.laborItems,
            totalEstimatedCost: finalEst.calculatedTotal,
            currentEstimateVersion: finalEst.version,
          );
          _addNotification(
            role: UserRole.workshopPartner,
            workshopId: jc.workshopId,
            title: 'Estimate Approved',
            message: 'Estimate v${finalEst.version} approved by ${finalEst.approvedBy ?? who}. Amount: ₹${finalEst.approvedAmount > 0 ? finalEst.approvedAmount : finalEst.calculatedTotal}.',
            type: 'ESTIMATE',
          );
        } else if (finalEst.status == JobCardEstimateStatus.rejected) {
          _jobCards[jcIdx] = jc.copyWith(
            approvalStatus: JobCardApprovalStatus.rejected,
            stage: JobCardStage.rejected,
            currentEstimateVersion: finalEst.version,
          );
        }
        _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
      }
    }
    recordAuditEvent(AuditEvent(
      who: who,
      action: existing == null ? 'ESTIMATE_CREATED' : 'ESTIMATE_UPDATED',
      entityType: 'Estimate',
      entityId: finalEst.id,
      reason: 'Version ${finalEst.version} ${finalEst.status.displayName} - Amount ₹${finalEst.calculatedTotal}',
      at: DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
      workshopId: finalEst.workshopId,
    ));
    notifyListeners();
  }

  Invoice? generateInvoiceFromJobCard(
    String jobCardId, {
    String customerGstin = '',
    bool isInterstate = false,
    String who = 'Accountant',
  }) {
    final jc = _jobCards.where((j) => j.id == jobCardId).firstOrNull;
    if (jc == null) return null;
    final ws = _workshops.where((w) => w.id == jc.workshopId).firstOrNull;
    final approvedEst = _estimates
        .where((e) => e.jobCardId == jobCardId && e.status == JobCardEstimateStatus.approved)
        .firstOrNull;
    final partsList = (approvedEst != null && approvedEst.partItems.isNotEmpty) ? approvedEst.partItems : jc.partsUsed;
    final labourList = (approvedEst != null && approvedEst.labourItems.isNotEmpty) ? approvedEst.labourItems : jc.laborItems;

    final invoiceItems = <InvoiceItemDetail>[];
    for (final p in partsList) {
      invoiceItems.add(InvoiceItemDetail(
        itemId: p.partId,
        description: p.partName,
        quantity: p.quantity.toDouble(),
        unitPrice: p.unitPrice,
        total: p.totalPrice,
        itemType: 'PART',
        hsnSac: p.hsnSac,
        gstRate: p.gstRate,
      ));
    }
    for (final l in labourList) {
      invoiceItems.add(InvoiceItemDetail(
        itemId: 'labour_${invoiceItems.length}',
        description: l.description,
        quantity: l.hours,
        unitPrice: l.charge,
        total: l.charge,
        itemType: 'LABOUR',
        hsnSac: l.hsnSac,
        gstRate: l.gstRate,
      ));
    }

    final partsTotal = invoiceItems.where((i) => i.itemType == 'PART').fold<int>(0, (s, i) => s + i.total);
    final labourTotal = invoiceItems.where((i) => i.itemType == 'LABOUR').fold<int>(0, (s, i) => s + i.total);
    final discountTotal = approvedEst?.discount ?? 0;
    final subtotal = max(0, partsTotal + labourTotal - discountTotal);
    final gstAmount = (subtotal * 0.18).toInt();
    final igst = isInterstate ? gstAmount : 0;
    final grandTotal = subtotal + gstAmount;
    final invNumber = 'INV-${DateTime.now().millisecondsSinceEpoch.toString().substring(DateTime.now().millisecondsSinceEpoch.toString().length - 6)}';
    final nowStr = DateFormat('dd MMM yyyy').format(DateTime.now());
    final existingPayments = _payments.where((p) => p.invoiceId == invNumber);
    final paidAmt = existingPayments.fold<int>(0, (s, p) => s + (p.type == PaymentType.refund ? -p.amount : p.amount));
    final isPaid = grandTotal > 0 && paidAmt >= grandTotal;
    final wsGstin = (ws?.isGstUnregistered == true)
        ? 'UNREGISTERED'
        : ((ws?.gstNumber ?? '').trim().isNotEmpty ? ws!.gstNumber.trim() : 'PENDING_VERIFICATION');

    final invoice = Invoice(
      invoiceNumber: invNumber,
      date: nowStr,
      partsTotal: partsTotal,
      labourTotal: labourTotal,
      discountTotal: discountTotal,
      gstAmount: gstAmount,
      grandTotal: grandTotal,
      paymentMode: isPaid ? 'Paid' : 'Pending',
      isPaid: isPaid,
      workshopGstin: wsGstin,
      jobCardId: jc.id,
      customerId: jc.customerId,
      items: invoiceItems,
      igst: igst,
      status: isPaid ? InvoiceStatus.issued : InvoiceStatus.draft,
      issuedAt: nowStr,
      customerGstin: customerGstin.trim(),
      paidAmount: paidAmt,
      workshopId: jc.workshopId,
    );

    _invoices = [invoice, ..._invoices.where((i) => i.jobCardId != jc.id && i.invoiceNumber != invNumber)];
    _saveJson('invoices_v2', _invoices.map((e) => e.toJson()).toList());

    if ((jc.bookingId ?? '').isNotEmpty) {
      _bookings = _bookings
          .map((b) => b.id == jc.bookingId ? b.copyWith(invoice: invoice) : b)
          .toList();
      _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());
    }

    _jobCards = _jobCards
        .map((j) => j.id == jobCardId
            ? j.copyWith(
                paymentStatus: isPaid
                    ? JobCardPaymentStatus.paid
                    : (paidAmt > 0 ? JobCardPaymentStatus.partial : JobCardPaymentStatus.pending),
              )
            : j)
        .toList();
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());

    recordAuditEvent(AuditEvent(
      who: who,
      action: 'INVOICE_GENERATED',
      entityType: 'Invoice',
      entityId: invNumber,
      reason: 'Grand Total ₹$grandTotal for Job Card #${jc.jobCardNumber}',
      at: DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
      workshopId: jc.workshopId,
    ));
    notifyListeners();
    return invoice;
  }

  Invoice? findInvoiceForJobCard(JobCard jc) {
    final fromInv = _invoices.where((i) => i.jobCardId == jc.id && i.status != InvoiceStatus.cancelled).firstOrNull;
    if (fromInv != null) return fromInv;
    final fromBooking = _bookings
        .where((b) => b.id == jc.bookingId || b.jobCardId == jc.id)
        .map((b) => b.invoice)
        .whereType<Invoice>()
        .firstOrNull;
    return fromBooking;
  }

  String? recordPayment(
    Payment payment, {
    String who = 'Cashier',
    UserRole userRole = UserRole.workshopPartner,
    String reason = '',
  }) {
    if (payment.idempotencyKey.isNotEmpty &&
        _payments.any((p) => p.idempotencyKey == payment.idempotencyKey)) {
      return null;
    }
    if (payment.type == PaymentType.refund || payment.type == PaymentType.creditNote) {
      if (!WorkshopRolePermissionManager.canIssueRefunds(_activeStaffRole) &&
          userRole != UserRole.workshopPartner &&
          userRole != UserRole.admin) {
        return 'Refunds and Credit Notes require Owner/Manager role.';
      }
      if (reason.trim().isEmpty && payment.notes.trim().isEmpty) {
        return 'Reason is strictly mandatory for Refunds and Credit Notes.';
      }
    }

    final targetBooking = _bookings.where((b) => b.invoice?.invoiceNumber == payment.invoiceId).firstOrNull;
    final standaloneInv = _invoices.where((i) => i.invoiceNumber == payment.invoiceId).firstOrNull;
    final invoice = targetBooking?.invoice ?? standaloneInv;

    if (invoice != null &&
        payment.type != PaymentType.refund &&
        payment.type != PaymentType.creditNote &&
        payment.amount > invoice.balanceAmount) {
      return 'Overpayment blocked! Amount ₹${payment.amount} exceeds invoice balance ₹${invoice.balanceAmount}.';
    }

    final resolvedWs = payment.workshopId.isNotEmpty
        ? payment.workshopId
        : (targetBooking?.workshopId ?? invoice?.workshopId ?? 'ws_1');
    final resolvedCust = payment.customerId.isNotEmpty
        ? payment.customerId
        : (targetBooking?.customerId ?? invoice?.customerId ?? '');
    final finalPay = payment.copyWith(
      id: payment.id.isNotEmpty ? payment.id : 'pay_${DateTime.now().millisecondsSinceEpoch}',
      workshopId: resolvedWs,
      customerId: resolvedCust,
    );
    _payments = [finalPay, ..._payments];
    _saveJson('payments_v2', _payments.map((e) => e.toJson()).toList());

    if (invoice != null) {
      final newPaid = finalPay.type == PaymentType.refund
          ? max(0, invoice.paidAmount - finalPay.amount)
          : (invoice.paidAmount + finalPay.amount);
      final isFullyPaid = invoice.grandTotal > 0 && newPaid >= invoice.grandTotal;
      final updatedInv = invoice.copyWith(
        paidAmount: newPaid,
        isPaid: isFullyPaid,
        status: isFullyPaid ? InvoiceStatus.issued : InvoiceStatus.draft,
        paymentMode: finalPay.method.displayName,
        workshopId: invoice.workshopId.isNotEmpty ? invoice.workshopId : resolvedWs,
        customerId: invoice.customerId.isNotEmpty ? invoice.customerId : resolvedCust,
      );
      _invoices = _invoices.any((i) => i.invoiceNumber == updatedInv.invoiceNumber)
          ? _invoices.map((i) => i.invoiceNumber == updatedInv.invoiceNumber ? updatedInv : i).toList()
          : [updatedInv, ..._invoices];
      _saveJson('invoices_v2', _invoices.map((e) => e.toJson()).toList());

      _bookings = _bookings
          .map((b) => b.invoice?.invoiceNumber == updatedInv.invoiceNumber
              ? b.copyWith(invoice: updatedInv, isPaid: isFullyPaid, paymentMethod: finalPay.method.displayName)
              : b)
          .toList();
      _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());

      if (invoice.jobCardId.isNotEmpty) {
        _jobCards = _jobCards
            .map((jc) => jc.id == invoice.jobCardId
                ? jc.copyWith(
                    paymentStatus: isFullyPaid
                        ? JobCardPaymentStatus.paid
                        : (newPaid > 0 ? JobCardPaymentStatus.partial : JobCardPaymentStatus.pending),
                  )
                : jc)
            .toList();
        _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
      }
    }

    recordAuditEvent(AuditEvent(
      who: who,
      action: payment.type == PaymentType.refund ? 'REFUND' : 'PAYMENT_RECEIVED',
      entityType: 'Payment',
      entityId: finalPay.id,
      reason: 'Amount ₹${payment.amount} via ${payment.method.displayName} (${payment.type.displayName})${reason.isNotEmpty ? ' - $reason' : ''}',
      at: DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
      workshopId: resolvedWs,
    ));
    notifyListeners();
    return null;
  }

  void cancelInvoice(String invoiceNumber, String reason, {String who = 'Workshop Manager'}) {
    var resolvedWs = 'ws_1';
    _invoices = _invoices.map((inv) {
      if (inv.invoiceNumber != invoiceNumber) return inv;
      resolvedWs = inv.workshopId;
      return inv.copyWith(status: InvoiceStatus.cancelled);
    }).toList();
    _saveJson('invoices_v2', _invoices.map((e) => e.toJson()).toList());

    _bookings = _bookings.map((b) {
      if (b.invoice?.invoiceNumber != invoiceNumber) return b;
      resolvedWs = b.workshopId;
      return b.copyWith(invoice: b.invoice!.copyWith(status: InvoiceStatus.cancelled));
    }).toList();
    _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());

    recordAuditEvent(AuditEvent(
      who: who,
      action: 'INVOICE_CANCEL',
      entityType: 'Invoice',
      entityId: invoiceNumber,
      reason: reason,
      at: DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
      workshopId: resolvedWs,
    ));
    notifyListeners();
  }

  Future<String> generateAiJobCardEstimate(String vehicleInfo, String complaints) async {
    await Future.delayed(const Duration(milliseconds: 450));
    final lower = complaints.toLowerCase();
    final checks = <String>[
      'OBD-II Fault Code Scan & Battery Voltage Check',
      'Engine Oil, Coolant & Brake Fluid Level Inspection',
      if (lower.contains('brake') || lower.contains('squeak') || lower.contains('pad'))
        'Front/Rear Brake Pad Thickness & Rotor Runout Check'
      else
        'Underbody Suspension, Bushings & Steering Play Check',
      if (lower.contains('ac') || lower.contains('cool'))
        'AC Compressor Clutch, Condenser Airflow & Refrigerant Pressure Check'
      else
        'Air Filter, Cabin Filter & Spark Plug Condition Check',
      if (lower.contains('align') || lower.contains('tyre') || lower.contains('pull') || lower.contains('vibrat'))
        '3D Wheel Alignment Angles & Dynamic Wheel Balancing Check'
      else
        'Road Test Verification (Noise, Vibration, Gear Shift & Braking)',
    ];
    final spares = <String>[
      if (lower.contains('oil') || lower.contains('periodic') || lower.contains('service')) ...[
        '• Fully Synthetic Engine Oil 5W-30 (4L OEM Spec)',
        '• OEM Engine Oil Filter & Drain Plug Washer',
      ],
      if (lower.contains('brake') || lower.contains('squeak'))
        '• Front Ceramic Brake Pad Set + Brake Cleaner Spray',
      if (lower.contains('ac') || lower.contains('cool'))
        '• R134a Refrigerant Top-Up + Cabin HEPA AC Filter',
      if (lower.contains('align') || lower.contains('tyre'))
        '• Adhesive Calibration Wheel Weights + Nitrogen Refill',
      '• Windshield Washer Concentrate & Standard Workshop Consumables',
    ];
    final estHours = (lower.contains('service') || lower.contains('brake')) ? '2.5 - 3.5 hrs' : '1.5 - 2.5 hrs';
    final minEst = lower.contains('service') ? 2400 : 1200;
    final maxEst = lower.contains('service') ? 4800 : 2800;
    final gstMin = (minEst * 0.18).round();
    final gstMax = (maxEst * 0.18).round();

    return '''
Workshop Intake Checklist for $vehicleInfo
Complaints: ${complaints.isEmpty ? 'General Periodic Inspection' : complaints}

1. Inspection Checklist (5 Key Check Items):
${checks.asMap().entries.map((e) => '${e.key + 1}. ${e.value}').join('\n')}

2. Recommended OEM / OES Spares:
${spares.join('\n')}

3. Estimated Labor Time:
• $estHours (Technician Bay Allocation)

4. Estimated Bill Range (with 18% GST Breakdown):
• Base Parts & Labor: ₹$minEst – ₹$maxEst
• GST (18% CGST+SGST): ₹$gstMin – ₹$gstMax
• Total Estimated Payable: ₹${minEst + gstMin} – ₹${maxEst + gstMax}''';
  }

  void addInventoryPart(SparePartInventoryItem part, {String who = 'Inventory Manager'}) {
    _inventoryItems = [part, ..._inventoryItems];
    if (part.stockQuantity > 0) {
      final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
      _stockMovements = [
        StockMovement(
          id: 'stm_${DateTime.now().millisecondsSinceEpoch}',
          workshopId: part.workshopId,
          partId: part.id,
          partName: part.name,
          delta: part.stockQuantity,
          qty: part.stockQuantity,
          type: StockMovementType.opening,
          reason: 'Initial opening stock upon item creation',
          doneBy: who,
          previousQty: 0,
          newQty: part.stockQuantity,
          referenceNumber: 'OPENING',
          date: nowStr,
          at: nowStr,
        ),
        ..._stockMovements,
      ];
      _saveJson('stock_movements_v2', _stockMovements.map((e) => e.toJson()).toList());
    }
    _saveJson('inventory_v2', _inventoryItems.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  bool recordStockMovement(StockMovement movement, {String who = 'Inventory Manager'}) {
    final currentPart = _inventoryItems.where((p) => p.id == movement.partId).firstOrNull;
    final resolvedWs = currentPart?.workshopId ?? (movement.workshopId.isNotEmpty ? movement.workshopId : 'ws_1');
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

    if (movement.type == StockMovementType.adjustment &&
        !WorkshopRolePermissionManager.canAdjustStock(_activeStaffRole)) {
      recordAuditEvent(AuditEvent(
        who: who,
        action: 'PERMISSION_DENIED',
        entityType: 'SparePartInventoryItem',
        entityId: movement.partId,
        reason: 'Unauthorized stock adjustment attempt by ${_activeStaffRole.displayName} (Only Owner/Manager can adjust stock)',
        at: nowStr,
        workshopId: resolvedWs,
      ));
      return false;
    }

    final previousQty = currentPart?.stockQuantity ?? 0;
    final signedDelta = movement.delta != 0 ? movement.delta : (movement.qty * movement.type.multiplier);
    final newQty = max(0, previousQty + signedDelta);
    final enriched = movement.copyWith(
      workshopId: resolvedWs,
      partName: movement.partName.isNotEmpty ? movement.partName : (currentPart?.name ?? ''),
      previousQty: previousQty,
      newQty: newQty,
      doneBy: movement.doneBy.isNotEmpty ? movement.doneBy : who,
      at: movement.at.isNotEmpty ? movement.at : nowStr,
    );
    _stockMovements = [enriched, ..._stockMovements];
    _saveJson('stock_movements_v2', _stockMovements.map((e) => e.toJson()).toList());

    final today = DateFormat('dd MMM yyyy').format(DateTime.now());
    _inventoryItems = _inventoryItems.map((p) {
      if (p.id != movement.partId) return p;
      final updated = p.copyWith(
        stockQuantity: newQty,
        lastRestockedDate: signedDelta > 0 ? today : p.lastRestockedDate,
      );
      if (updated.stockQuantity <= updated.reorderLevel) {
        if (!p.isLowStock || !_notifiedLowStockPartIds.contains(p.id)) {
          _notifiedLowStockPartIds.add(p.id);
          recordAuditEvent(AuditEvent(
            who: 'System Inventory Monitor',
            action: 'LOW_STOCK_ALERT',
            entityType: 'SparePartInventoryItem',
            entityId: p.id,
            reason: 'LOW STOCK: ${updated.name} (${updated.sku}) at $newQty ${updated.unit} (reorder: ${updated.reorderLevel})',
            at: nowStr,
            workshopId: updated.workshopId,
          ));
        }
      } else {
        _notifiedLowStockPartIds.remove(p.id);
      }
      return updated;
    }).toList();
    _saveJson('inventory_v2', _inventoryItems.map((e) => e.toJson()).toList());

    recordAuditEvent(AuditEvent(
      who: who,
      action: 'STOCK_MOVEMENT',
      entityType: 'SparePartInventoryItem',
      entityId: movement.partId,
      reason: '${movement.type.displayName}: ${movement.qty} qty (${movement.reason}). Qty $previousQty -> $newQty',
      at: nowStr,
      workshopId: resolvedWs,
    ));
    notifyListeners();
    return true;
  }

  void adjustPartStock(String partId, int delta, {String reason = 'Manual Adjustment', String who = 'Inventory Manager'}) {
    final target = _inventoryItems.where((p) => p.id == partId).firstOrNull;
    if (target == null) return;
    final previousQty = target.stockQuantity;
    final newQty = max(0, previousQty + delta);
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    final today = DateFormat('dd MMM yyyy').format(DateTime.now());
    _inventoryItems = _inventoryItems
        .map((p) => p.id == partId
            ? p.copyWith(
                stockQuantity: newQty,
                lastRestockedDate: delta > 0 ? today : p.lastRestockedDate,
              )
            : p)
        .toList();
    _stockMovements = [
      StockMovement(
        id: 'stm_${DateTime.now().millisecondsSinceEpoch}',
        workshopId: target.workshopId,
        partId: target.id,
        partName: target.name,
        delta: delta,
        qty: delta.abs(),
        type: delta >= 0 ? StockMovementType.adjustment : StockMovementType.issueToJob,
        reason: reason,
        doneBy: who,
        previousQty: previousQty,
        newQty: newQty,
        date: nowStr,
        at: nowStr,
      ),
      ..._stockMovements,
    ];
    _saveJson('stock_movements_v2', _stockMovements.map((e) => e.toJson()).toList());
    _saveJson('inventory_v2', _inventoryItems.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void updateInventoryPart(SparePartInventoryItem updated) {
    _inventoryItems = _inventoryItems.map((p) => p.id == updated.id ? updated : p).toList();
    _saveJson('inventory_v2', _inventoryItems.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteInventoryPart(String partId) {
    _inventoryItems = _inventoryItems.where((p) => p.id != partId).toList();
    _saveJson('inventory_v2', _inventoryItems.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void addSupplier(Supplier s) {
    _suppliers = [s, ..._suppliers];
    _saveJson('suppliers_v2', _suppliers.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void updateSupplier(Supplier updated) {
    _suppliers = _suppliers.map((s) => s.id == updated.id ? updated : s).toList();
    _saveJson('suppliers_v2', _suppliers.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteSupplier(String supplierId) {
    _suppliers = _suppliers.where((s) => s.id != supplierId).toList();
    _saveJson('suppliers_v2', _suppliers.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void createPurchaseOrder(PurchaseOrder po) {
    _purchaseOrders = [po, ..._purchaseOrders];
    _saveJson('purchase_orders_v2', _purchaseOrders.map((e) => e.toJson()).toList());
    recordAuditEvent(AuditEvent(
      who: po.createdBy.isNotEmpty ? po.createdBy : 'Store Manager',
      action: 'PO_CREATED',
      entityType: 'PurchaseOrder',
      entityId: po.id,
      reason: 'Created PO ${po.poNumber} for ${po.supplierName} (${po.items.length} items, ₹${po.totalAmount})',
      at: DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
      workshopId: po.workshopId,
    ));
    notifyListeners();
  }

  void updatePurchaseOrder(PurchaseOrder updated) {
    _purchaseOrders = _purchaseOrders.map((p) => p.id == updated.id ? updated : p).toList();
    _saveJson('purchase_orders_v2', _purchaseOrders.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deletePurchaseOrder(String poId) {
    _purchaseOrders = _purchaseOrders.where((p) => p.id != poId).toList();
    _saveJson('purchase_orders_v2', _purchaseOrders.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void recordGoodsReceipt(
    GoodsReceipt grn, {
    String who = 'Store Keeper',
    String invoiceNumber = '',
    int invoiceAmount = 0,
  }) {
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    _goodsReceipts = [grn, ..._goodsReceipts];
    _saveJson('goods_receipts_v2', _goodsReceipts.map((e) => e.toJson()).toList());

    _purchaseOrders = _purchaseOrders.map((po) {
      if (po.id != grn.purchaseOrderId) return po;
      final updatedItems = po.items.map((poItem) {
        final rec = grn.itemsReceived.where((r) => r.partId == poItem.partId).firstOrNull;
        if (rec == null) return poItem;
        return poItem.copyWith(receivedQuantity: poItem.receivedQuantity + rec.receivedQuantity);
      }).toList();
      final allFulfilled = updatedItems.isNotEmpty && updatedItems.every((i) => i.receivedQuantity >= i.orderQuantity);
      final partially = updatedItems.any((i) => i.receivedQuantity > 0);
      final nextStatus = allFulfilled
          ? PurchaseOrderStatus.received
          : (partially ? PurchaseOrderStatus.partiallyReceived : po.poStatus);
      return po.copyWith(items: updatedItems, poStatus: nextStatus);
    }).toList();
    _saveJson('purchase_orders_v2', _purchaseOrders.map((e) => e.toJson()).toList());

    for (final item in grn.itemsReceived) {
      if (item.receivedQuantity > 0) {
        recordStockMovement(
          StockMovement(
            id: 'sm_${DateTime.now().millisecondsSinceEpoch}_${item.partId}',
            workshopId: grn.workshopId,
            partId: item.partId,
            partName: item.partName,
            type: StockMovementType.purchase,
            qty: item.receivedQuantity,
            delta: item.receivedQuantity,
            reason: 'Received against GRN ${grn.grnNumber} (PO: ${grn.purchaseOrderId})',
            purchaseId: grn.purchaseOrderId,
            doneBy: who,
            at: nowStr,
            referenceNumber: grn.grnNumber,
          ),
          who: who,
        );
      }
    }

    final billAmt = invoiceAmount > 0 ? invoiceAmount : grn.invoiceAmount;
    final invNum = invoiceNumber.trim().isNotEmpty ? invoiceNumber.trim() : grn.invoiceNumber;
    if (billAmt > 0) {
      recordSupplierBill(
        grn.supplierId,
        invNum.isNotEmpty ? invNum : 'BILL-${grn.grnNumber}',
        billAmt,
        notes: 'Auto-billed from Goods Receipt ${grn.grnNumber}',
        who: who,
        workshopId: grn.workshopId,
      );
    }
    notifyListeners();
  }

  void recordSupplierBill(
    String supplierId,
    String invoiceNumber,
    int billAmount, {
    String notes = '',
    String who = 'Accounts',
    String workshopId = '',
  }) {
    var resolvedWs = workshopId.isNotEmpty ? workshopId : 'ws_1';
    _suppliers = _suppliers.map((s) {
      if (s.id != supplierId) return s;
      resolvedWs = s.workshopId;
      return s.copyWith(balancePayable: s.balancePayable + billAmount);
    }).toList();
    _saveJson('suppliers_v2', _suppliers.map((e) => e.toJson()).toList());
    recordAuditEvent(AuditEvent(
      who: who,
      action: 'SUPPLIER_BILL',
      entityType: 'Supplier',
      entityId: supplierId,
      reason: 'Recorded Supplier Bill $invoiceNumber for ₹$billAmount ($notes)',
      at: DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
      workshopId: resolvedWs,
    ));
    notifyListeners();
  }

  void recordPurchaseReturn(
    String supplierId,
    String partId,
    int returnQty,
    String reason, {
    String who = 'Inventory Manager',
  }) {
    final part = _inventoryItems.where((p) => p.id == partId).firstOrNull;
    if (part == null || returnQty <= 0) return;
    final returnAmt = (returnQty * part.purchasePrice).round();
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    recordStockMovement(
      StockMovement(
        id: 'sm_ret_${DateTime.now().millisecondsSinceEpoch}',
        workshopId: part.workshopId,
        partId: partId,
        partName: part.name,
        type: StockMovementType.purchaseReturn,
        qty: returnQty,
        delta: -returnQty,
        reason: 'Purchase Return to ${part.supplierName}: $reason',
        doneBy: who,
        at: nowStr,
      ),
      who: who,
    );
    _suppliers = _suppliers
        .map((s) => s.id == supplierId ? s.copyWith(balancePayable: max(0, s.balancePayable - returnAmt)) : s)
        .toList();
    _saveJson('suppliers_v2', _suppliers.map((e) => e.toJson()).toList());
    recordAuditEvent(AuditEvent(
      who: who,
      action: 'PURCHASE_RETURN',
      entityType: 'Supplier',
      entityId: supplierId,
      reason: 'Returned $returnQty ${part.unit} of ${part.name} (Credit ₹$returnAmt). Reason: $reason',
      at: nowStr,
      workshopId: part.workshopId,
    ));
    notifyListeners();
  }

  void recordSupplierPayment(SupplierPayment sp, {String who = 'Accounts'}) {
    _supplierPayments = [sp, ..._supplierPayments];
    _saveJson('supplier_payments_v2', _supplierPayments.map((e) => e.toJson()).toList());
    _suppliers = _suppliers
        .map((s) => s.id == sp.supplierId ? s.copyWith(balancePayable: max(0, s.balancePayable - sp.amount)) : s)
        .toList();
    _saveJson('suppliers_v2', _suppliers.map((e) => e.toJson()).toList());
    recordAuditEvent(AuditEvent(
      who: who,
      action: 'SUPPLIER_PAYMENT',
      entityType: 'Supplier',
      entityId: sp.supplierId,
      reason: 'Paid ₹${sp.amount} via ${sp.method.displayName}',
      at: DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
      workshopId: sp.workshopId,
    ));
    notifyListeners();
  }

  void markPurchaseOrderReceived(String poId) {
    final target = _purchaseOrders.where((p) => p.id == poId).firstOrNull;
    if (target == null || target.status == 'Received') return;
    _purchaseOrders = _purchaseOrders
        .map((p) => p.id == poId ? p.copyWith(poStatus: PurchaseOrderStatus.received) : p)
        .toList();
    _saveJson('purchase_orders_v2', _purchaseOrders.map((e) => e.toJson()).toList());
    if (target.items.isNotEmpty) {
      for (final item in target.items) {
        final rem = max(0, item.orderQuantity - item.receivedQuantity);
        if (rem > 0) {
          adjustPartStock(item.partId, rem, reason: 'PO Received (${target.poNumber})');
        }
      }
    } else {
      final segments = target.itemsSummary.split(RegExp(r'[,;\n]+')).map((s) => s.trim()).where((s) => s.isNotEmpty);
      for (final seg in segments) {
        final qtyMatch = RegExp(r'(?:x|×|\*|\()\s*(\d+)\s*\)?$').firstMatch(seg);
        final qty = int.tryParse(qtyMatch?.group(1) ?? '') ?? 1;
        final cleanName = seg.replaceAll(RegExp(r'(?:x|×|\*|\()\s*\d+\s*\)?$'), '').trim().toLowerCase();
        if (cleanName.isEmpty) continue;
        final matching = _inventoryItems
            .where((i) =>
                i.workshopId == target.workshopId &&
                (i.name.toLowerCase().contains(cleanName) ||
                    cleanName.contains(i.name.toLowerCase()) ||
                    i.partNumber.toLowerCase() == cleanName))
            .firstOrNull;
        if (matching != null && qty > 0) {
          adjustPartStock(matching.id, qty, reason: 'PO Received (${target.poNumber})');
        }
      }
    }
    notifyListeners();
  }

  void addWorkshopExpense(WorkshopExpense exp, {String who = 'Manager'}) {
    final needsApproval = exp.amount > _expenseApprovalLimit && exp.approvedBy != 'Owner';
    final finalExp = needsApproval
        ? exp.copyWith(isApproved: false, approvalStatus: ExpenseApprovalStatus.pendingApproval)
        : exp.copyWith(
            isApproved: true,
            approvedBy: exp.approvedBy ?? 'Auto-approved (<= ₹$_expenseApprovalLimit)',
            approvalStatus: ExpenseApprovalStatus.approved,
          );
    _workshopExpenses = [finalExp, ..._workshopExpenses];
    _saveJson('expenses_v2', _workshopExpenses.map((e) => e.toJson()).toList());
    recordAuditEvent(AuditEvent(
      who: who,
      action: 'EXPENSE_ADDED',
      entityType: 'WorkshopExpense',
      entityId: finalExp.id,
      reason: 'Recorded ₹${finalExp.amount} under ${finalExp.category}: ${finalExp.title}${needsApproval ? ' (Pending Approval > ₹$_expenseApprovalLimit)' : ''}',
      at: DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
      workshopId: finalExp.workshopId,
    ));
    notifyListeners();
  }

  void updateExpenseApproval(
    String expenseId,
    bool isApproved,
    String approvedBy, {
    String? rejectionReason,
  }) {
    var wsId = 'ws_1';
    _workshopExpenses = _workshopExpenses.map((exp) {
      if (exp.id != expenseId) return exp;
      wsId = exp.workshopId;
      return exp.copyWith(
        isApproved: isApproved,
        approvedBy: isApproved ? approvedBy : null,
        clearApprovedBy: !isApproved,
        approvalStatus: isApproved ? ExpenseApprovalStatus.approved : ExpenseApprovalStatus.rejected,
        rejectionReason: isApproved ? null : rejectionReason,
        clearRejectionReason: isApproved,
      );
    }).toList();
    _saveJson('expenses_v2', _workshopExpenses.map((e) => e.toJson()).toList());
    recordAuditEvent(AuditEvent(
      who: approvedBy,
      action: isApproved ? 'EXPENSE_APPROVED' : 'EXPENSE_REJECTED',
      entityType: 'WorkshopExpense',
      entityId: expenseId,
      reason: isApproved
          ? 'Expense approved by $approvedBy'
          : 'Expense rejected by $approvedBy: ${rejectionReason ?? 'Disallowed'}',
      at: DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
      workshopId: wsId,
    ));
    notifyListeners();
  }

  void updateWorkshopExpense(WorkshopExpense updated) {
    final needsApproval = updated.amount > _expenseApprovalLimit;
    final finalExp = (needsApproval &&
            updated.approvalStatus == ExpenseApprovalStatus.approved &&
            updated.approvedBy == 'Owner')
        ? updated
        : (needsApproval
            ? updated.copyWith(isApproved: false, approvalStatus: ExpenseApprovalStatus.pendingApproval)
            : updated);
    _workshopExpenses = _workshopExpenses.map((e) => e.id == finalExp.id ? finalExp : e).toList();
    _saveJson('expenses_v2', _workshopExpenses.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteWorkshopExpense(String expenseId) {
    _workshopExpenses = _workshopExpenses.where((e) => e.id != expenseId).toList();
    _saveJson('expenses_v2', _workshopExpenses.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  List<String> staffAccessKeysFor(String email, String phone) {
    final keys = <String>[];
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.contains('@') && cleanEmail.contains('.')) {
      keys.add('email_${cleanEmail.replaceAll('.', '_at_').replaceAll('@', '_domain_')}');
    }
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final digits10 = digits.length >= 10 ? digits.substring(digits.length - 10) : '';
    if (digits10.length == 10) {
      keys.add('phone_$digits10');
      keys.add('phone_+91$digits10');
    }
    return keys.toSet().toList();
  }

  void _provisionWorkshopStaffAccess(WorkshopEmployee emp, {WorkshopEmployee? previous}) {
    if (!_cloud.hasAuthToken) return;
    final cleanEmail = emp.email.trim().toLowerCase();
    final cleanPhone = emp.phone.trim();
    final newKeys = staffAccessKeysFor(cleanEmail, cleanPhone);
    if (previous != null) {
      final oldKeys = staffAccessKeysFor(previous.email, previous.phone);
      final obsoleteKeys = oldKeys.where((k) => !newKeys.contains(k)).toList();
      if (obsoleteKeys.isNotEmpty) {
        unawaited(dataService.operations.deleteStaffAccessKeys(obsoleteKeys));
      }
    }
    if (cleanEmail.isEmpty && cleanPhone.isEmpty) return;
    unawaited(
      dataService.operations.upsertStaffAccessDirect(
        emp,
        newKeys,
        updatedByUid: _cloud.firebaseUid,
      ),
    );
    unawaited(
      _cloud.callCloudFunction(
        'provisionWorkshopStaffAccess',
        data: <String, dynamic>{
          'workshopId': emp.workshopId,
          'employeeId': emp.id,
          'name': emp.name.trim(),
          'email': cleanEmail,
          'phone': cleanPhone,
          'employeeRole': emp.role.name.toUpperCase(),
          'isActive': emp.isActive && emp.loginEnabled,
          'loginEnabled': emp.loginEnabled,
        },
      ).catchError((_) => null),
    );
  }

  void addEmployee(WorkshopEmployee emp, {String who = 'Owner'}) {
    final normalized = emp.copyWith(
      name: emp.name.trim(),
      phone: emp.phone.trim(),
      email: emp.email.trim().toLowerCase(),
    );
    _workshopEmployees = [normalized, ..._workshopEmployees];
    _saveJson('employees_v2', _workshopEmployees.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      unawaited(
        _cloud.createDocumentStrict(
          collectionPath: FirestoreCollections.workshopEmployees,
          docId: normalized.id,
          fields: normalized.toJson(),
          serverTimestampFields: const ['createdAt', 'updatedAt'],
        ).catchError((_) {}),
      );
      _provisionWorkshopStaffAccess(normalized);
    }
    recordAuditEvent(AuditEvent(
      who: who,
      action: 'STAFF_ADDED',
      entityType: 'WorkshopEmployee',
      entityId: normalized.id,
      reason: 'Onboarded staff ${normalized.name} (${normalized.employeeId}, ${normalized.role.displayName})',
      workshopId: normalized.workshopId,
    ));
    notifyListeners();
  }

  void updateEmployee(
    WorkshopEmployee updated, {
    String who = 'Owner',
    EmployeeRole? callerRole,
  }) {
    final prev = _workshopEmployees.where((e) => e.id == updated.id).firstOrNull;
    final normalized = updated.copyWith(
      name: updated.name.trim(),
      phone: updated.phone.trim(),
      email: updated.email.trim().toLowerCase(),
    );
    final roleToCheck = callerRole ?? _activeStaffRole;
    if (prev != null && prev.role != normalized.role && !WorkshopRolePermissionManager.canChangeRoles(roleToCheck)) {
      recordAuditEvent(AuditEvent(
        who: who,
        action: 'PERMISSION_DENIED',
        entityType: 'WorkshopEmployee',
        entityId: normalized.id,
        reason: 'Unauthorized role change by ${roleToCheck.displayName}',
        workshopId: normalized.workshopId,
      ));
      return;
    }

    _workshopEmployees = _workshopEmployees.map((e) => e.id == normalized.id ? normalized : e).toList();
    _saveJson('employees_v2', _workshopEmployees.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      unawaited(
        _cloud.patchDocumentStrict(
          collectionPath: FirestoreCollections.workshopEmployees,
          docId: normalized.id,
          fields: normalized.toJson(),
          serverTimestampFields: const ['updatedAt'],
          requireExists: false,
        ).catchError((_) {}),
      );
      _provisionWorkshopStaffAccess(normalized, previous: prev);
    }

    if (prev != null && prev.name != normalized.name) {
      _jobCards = _jobCards.map((jc) {
        var next = jc;
        if (jc.technicianId == normalized.id || jc.assignedTechnician == prev.name) {
          next = next.copyWith(assignedTechnician: normalized.name, technicianId: normalized.id);
        }
        if (jc.serviceAdvisorId == normalized.id || jc.serviceAdvisorName == prev.name) {
          next = next.copyWith(serviceAdvisorName: normalized.name, serviceAdvisorId: normalized.id);
        }
        return next;
      }).toList();
      _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());

      _bookings = _bookings.map((b) {
        return b.copyWith(
          technicianName: b.technicianName == prev.name ? normalized.name : b.technicianName,
          serviceAdvisor: b.serviceAdvisor == prev.name ? normalized.name : b.serviceAdvisor,
        );
      }).toList();
      _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());

      _attendanceRecords = _attendanceRecords
          .map((a) => a.employeeId == normalized.id ? a.copyWith(employeeName: normalized.name) : a)
          .toList();
      _saveJson('attendance_v2', _attendanceRecords.map((e) => e.toJson()).toList());

      _leaveApplications = _leaveApplications
          .map((l) => l.employeeId == normalized.id ? l.copyWith(employeeName: normalized.name) : l)
          .toList();
      _saveJson('leaves_v2', _leaveApplications.map((e) => e.toJson()).toList());

      _feedbackRecords = _feedbackRecords
          .map((f) => (f.technicianId == normalized.id || f.technicianName == prev.name)
              ? f.copyWith(technicianName: normalized.name, technicianId: normalized.id)
              : f)
          .toList();
      _saveJson('crm_feedback_v2', _feedbackRecords.map((e) => e.toJson()).toList());

      _workshopBays = _workshopBays
          .map((b) => b.assignedTechnicianName == prev.name ? b.copyWith(assignedTechnicianName: normalized.name) : b)
          .toList();
      _saveJson('bays_v2', _workshopBays.map((e) => e.toJson()).toList());
    }

    if (prev != null && prev.role != normalized.role) {
      recordAuditEvent(AuditEvent(
        who: who,
        action: 'STAFF_ROLE_CHANGE',
        entityType: 'WorkshopEmployee',
        entityId: normalized.id,
        reason: 'Role changed from ${prev.role.displayName} to ${normalized.role.displayName}',
        previousState: prev.role.name,
        newState: normalized.role.name,
        workshopId: normalized.workshopId,
      ));
    }
    notifyListeners();
  }

  void deactivateEmployee(
    String employeeId, {
    String? reassignToEmployeeId,
    String who = 'Owner',
  }) {
    final emp = _workshopEmployees.where((e) => e.id == employeeId).firstOrNull;
    if (emp == null) return;
    final target = reassignToEmployeeId == null
        ? null
        : _workshopEmployees.where((e) => e.id == reassignToEmployeeId).firstOrNull;

    if (target != null) {
      _jobCards = _jobCards.map((jc) {
        if (!jc.stage.isActiveFloorStage) return jc;
        var next = jc;
        if (jc.technicianId == employeeId || jc.assignedTechnician == emp.name) {
          next = next.copyWith(
            assignedTechnician: target.name,
            technicianId: target.id,
            internalNotes: '${next.internalNotes} [Reassigned from ${emp.name} to ${target.name}]'.trim(),
          );
        }
        if (jc.serviceAdvisorId == employeeId || jc.serviceAdvisorName == emp.name) {
          next = next.copyWith(
            serviceAdvisorName: target.name,
            serviceAdvisorId: target.id,
            internalNotes: '${next.internalNotes} [Advisor reassigned from ${emp.name} to ${target.name}]'.trim(),
          );
        }
        return next;
      }).toList();
      _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());
    }

    final updated = emp.copyWith(
      isActive: false,
      status: EmployeeWorkStatus.offDuty,
      clearBay: true,
    );
    _workshopEmployees = _workshopEmployees.map((e) => e.id == employeeId ? updated : e).toList();
    _saveJson('employees_v2', _workshopEmployees.map((e) => e.toJson()).toList());
    _provisionWorkshopStaffAccess(updated, previous: emp);
    recordAuditEvent(AuditEvent(
      who: who,
      action: 'STAFF_DEACTIVATED',
      entityType: 'WorkshopEmployee',
      entityId: employeeId,
      reason: 'Deactivated staff ${emp.name} (${emp.employeeId}). Reassigned to ${target?.name ?? 'None'}',
      workshopId: emp.workshopId,
    ));
    notifyListeners();
  }

  void reactivateEmployee(String employeeId, {String who = 'Owner'}) {
    final emp = _workshopEmployees.where((e) => e.id == employeeId).firstOrNull;
    if (emp == null) return;
    final updated = emp.copyWith(isActive: true, status: EmployeeWorkStatus.onDuty);
    _workshopEmployees = _workshopEmployees.map((e) => e.id == employeeId ? updated : e).toList();
    _saveJson('employees_v2', _workshopEmployees.map((e) => e.toJson()).toList());
    _provisionWorkshopStaffAccess(updated, previous: emp);
    recordAuditEvent(AuditEvent(
      who: who,
      action: 'STAFF_REACTIVATED',
      entityType: 'WorkshopEmployee',
      entityId: employeeId,
      reason: 'Reactivated staff account ${emp.name}',
      workshopId: emp.workshopId,
    ));
    notifyListeners();
  }

  ({bool ok, String message}) deleteEmployeeWithResult(
    String employeeId, {
    String who = 'Owner',
    bool forceDelete = false,
  }) {
    final emp = _workshopEmployees.where((e) => e.id == employeeId).firstOrNull;
    if (emp == null) return (ok: false, message: 'Employee not found');

    final hasJobCards = _jobCards.any((j) =>
        j.technicianId == employeeId ||
        j.assignedTechnician == emp.name ||
        j.serviceAdvisorId == employeeId ||
        j.serviceAdvisorName == emp.name);
    final hasBookings = _bookings.any((b) => b.technicianName == emp.name || b.serviceAdvisor == emp.name);
    final hasMoves = _stockMovements.any((m) => m.doneBy.toLowerCase().contains(emp.name.toLowerCase()));
    final hasAtt = _attendanceRecords.any((a) => a.employeeId == employeeId);
    final hasLeaves = _leaveApplications.any((l) => l.employeeId == employeeId);

    if (!forceDelete && (hasJobCards || hasBookings || hasMoves || hasAtt || hasLeaves)) {
      recordAuditEvent(AuditEvent(
        who: who,
        action: 'DELETE_DENIED',
        entityType: 'WorkshopEmployee',
        entityId: employeeId,
        reason: 'Referenced in historical records. Confirm force delete or deactivate.',
        workshopId: emp.workshopId,
      ));
      return (
        ok: false,
        message: "Staff member '${emp.name}' is referenced in existing records. Confirm permanent delete to unassign active jobs and remove from cloud.",
      );
    }

    if (forceDelete) {
      _jobCards = _jobCards.map((jc) {
        if (!jc.stage.isActiveFloorStage) return jc;
        var next = jc;
        if (jc.technicianId == employeeId || jc.assignedTechnician == emp.name) {
          next = next.copyWith(assignedTechnician: 'Unassigned', technicianId: '');
        }
        if (jc.serviceAdvisorId == employeeId || jc.serviceAdvisorName == emp.name) {
          next = next.copyWith(serviceAdvisorName: 'Unassigned', serviceAdvisorId: '');
        }
        return next;
      }).toList();
      _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());

      _workshopBays = _workshopBays
          .map((b) => b.assignedTechnicianName == emp.name ? b.copyWith(assignedTechnicianName: '') : b)
          .toList();
      _saveJson('bays_v2', _workshopBays.map((e) => e.toJson()).toList());
    }

    _workshopEmployees = _workshopEmployees.where((e) => e.id != employeeId).toList();
    _saveJson('employees_v2', _workshopEmployees.map((e) => e.toJson()).toList());
    if (_cloud.hasAuthToken) {
      unawaited(_cloud.deleteDocument(FirestoreCollections.workshopEmployees, employeeId).catchError((_) => false));
      for (final key in staffAccessKeysFor(emp.email, emp.phone)) {
        unawaited(_cloud.deleteDocument('staff_access', key).catchError((_) => false));
      }
    }
    recordAuditEvent(AuditEvent(
      who: who,
      action: 'STAFF_DELETED',
      entityType: 'WorkshopEmployee',
      entityId: employeeId,
      reason: 'Deleted staff record ${emp.name} (${emp.employeeId})',
      workshopId: emp.workshopId,
    ));
    notifyListeners();
    return (ok: true, message: "Staff member '${emp.name}' deleted");
  }

  void deleteEmployee(String employeeId) {
    deleteEmployeeWithResult(employeeId, forceDelete: true);
  }

  void updateEmployeeStatus(String employeeId, EmployeeWorkStatus status) {
    _workshopEmployees = _workshopEmployees.map((e) => e.id == employeeId ? e.copyWith(status: status) : e).toList();
    _saveJson('employees_v2', _workshopEmployees.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void markAttendance(
    String employeeId,
    AttendanceStatus status, {
    String? checkIn,
    String shift = 'General (9 AM - 6 PM)',
    String? notes,
  }) {
    final today = DateFormat('dd MMM yyyy').format(DateTime.now());
    final nowTime = DateFormat('hh:mm a').format(DateTime.now());
    final emp = _workshopEmployees.where((e) => e.id == employeeId).firstOrNull;
    final empName = emp?.name ?? 'Technician';
    final empRole = emp?.role.displayName ?? 'Technician';
    final existingIdx = _attendanceRecords.indexWhere((a) => a.employeeId == employeeId && a.date == today);

    if (existingIdx >= 0) {
      _attendanceRecords[existingIdx] = _attendanceRecords[existingIdx].copyWith(
        workshopId: emp?.workshopId ?? _attendanceRecords[existingIdx].workshopId,
        status: status,
        checkInTime: checkIn ?? _attendanceRecords[existingIdx].checkInTime,
        shift: shift,
        notes: notes ?? _attendanceRecords[existingIdx].notes,
      );
    } else {
      _attendanceRecords = [
        AttendanceRecord(
          id: 'att_${DateTime.now().millisecondsSinceEpoch}',
          workshopId: emp?.workshopId ?? 'ws_1',
          employeeId: employeeId,
          employeeName: empName,
          role: empRole,
          date: today,
          checkInTime: checkIn ?? nowTime,
          status: status,
          shift: shift,
          notes: notes,
        ),
        ..._attendanceRecords,
      ];
    }
    _saveJson('attendance_v2', _attendanceRecords.map((e) => e.toJson()).toList());

    _workshopEmployees = _workshopEmployees.map((staff) {
      if (staff.id != employeeId) return staff;
      switch (status) {
        case AttendanceStatus.absent:
          return staff.copyWith(status: EmployeeWorkStatus.offDuty, clearBay: true);
        case AttendanceStatus.onLeave:
          return staff.copyWith(status: EmployeeWorkStatus.onLeave, clearBay: true);
        case AttendanceStatus.present:
        case AttendanceStatus.late:
        case AttendanceStatus.halfDay:
          final keep = (staff.status == EmployeeWorkStatus.inBay && (staff.currentBay ?? '').isNotEmpty)
              ? EmployeeWorkStatus.inBay
              : EmployeeWorkStatus.onDuty;
          return staff.copyWith(status: keep);
      }
    }).toList();
    _saveJson('employees_v2', _workshopEmployees.map((e) => e.toJson()).toList());
    syncEmployeePerformanceSnapshot(emp?.workshopId ?? 'ws_1', employeeId);
    notifyListeners();
  }

  void toggleAttendanceCheckInOut(WorkshopEmployee emp) {
    final today = DateFormat('dd MMM yyyy').format(DateTime.now());
    final nowTime = DateFormat('hh:mm a').format(DateTime.now());
    final openIdx = _attendanceRecords.indexWhere((a) => a.employeeId == emp.id && a.date == today && a.checkOutTime == null);
    if (openIdx >= 0) {
      _attendanceRecords[openIdx] = _attendanceRecords[openIdx].copyWith(checkOutTime: nowTime);
      updateEmployeeStatus(emp.id, EmployeeWorkStatus.offDuty);
      _saveJson('attendance_v2', _attendanceRecords.map((e) => e.toJson()).toList());
      syncEmployeePerformanceSnapshot(emp.workshopId, emp.id);
      notifyListeners();
    } else {
      markAttendance(emp.id, AttendanceStatus.present, checkIn: nowTime, shift: emp.shift);
    }
  }

  void syncEmployeePerformanceSnapshot(String workshopId, String employeeId) {
    final emp = _workshopEmployees.where((e) => e.id == employeeId).firstOrNull;
    if (emp == null) return;
    final att = _attendanceRecords.where((a) => a.employeeId == employeeId).toList();
    final latestAtt = att.isNotEmpty ? att.first : null;
    final techNameLower = emp.name.trim().toLowerCase();
    final jobs = _jobCards.where((j) =>
        j.workshopId == workshopId &&
        (j.technicianId == employeeId || j.assignedTechnician.trim().toLowerCase() == techNameLower)).toList();
    final completedJobs = jobs.where((j) => !j.stage.isActiveFloorStage).toList();
    final activeJobsCount = jobs.length - completedJobs.length;
    final revenue = completedJobs.fold<int>(0, (sum, j) => sum + j.calculatedTotalCost);
    final approvedLeaves = _leaveApplications
        .where((l) => l.employeeId == employeeId && l.status == ApprovalStatus.approved)
        .length;

    final perfId = 'perf_${workshopId}_$employeeId';
    final record = <String, dynamic>{
      'id': perfId,
      'workshopId': workshopId,
      'employeeId': employeeId,
      'employeeName': emp.name,
      'role': emp.role.name,
      'status': emp.status.name,
      'attendanceDays': att.length,
      'lastAttendanceDate': latestAtt?.date ?? '',
      'lastCheckInTime': latestAtt?.checkInTime ?? '',
      'lastCheckOutTime': latestAtt?.checkOutTime ?? '',
      'activeJobsCount': activeJobsCount,
      'completedJobsCount': completedJobs.length,
      'revenueGenerated': revenue,
      'approvedLeavesCount': approvedLeaves,
      'updatedAt': DateTime.now().toIso8601String(),
    };
    final idx = _employeePerformances.indexWhere((p) => p['id'] == perfId);
    if (idx >= 0) {
      _employeePerformances[idx] = record;
    } else {
      _employeePerformances = [record, ..._employeePerformances];
    }
    _saveJson('employee_performance_v2', _employeePerformances);
  }

  void submitLeaveApplication(LeaveApplication leave) {
    _leaveApplications = [leave, ..._leaveApplications];
    _saveJson('leaves_v2', _leaveApplications.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void reviewLeaveApplicationWithDetails(
    String applicationId, {
    required ApprovalStatus status,
    String reviewedBy = 'Manager',
    String? reviewReason,
  }) {
    final app = _leaveApplications.where((l) => l.id == applicationId).firstOrNull;
    if (app == null) return;
    var updatedBal = app.leaveBalanceRemaining;

    if (status == ApprovalStatus.approved) {
      _workshopEmployees = _workshopEmployees.map((emp) {
        if (emp.id != app.employeeId) return emp;
        updatedBal = max(0, emp.leaveBalance - 1);
        return emp.copyWith(
          leaveBalance: updatedBal,
          status: EmployeeWorkStatus.onLeave,
          clearBay: true,
        );
      }).toList();
      _saveJson('employees_v2', _workshopEmployees.map((e) => e.toJson()).toList());
      markAttendance(
        app.employeeId,
        AttendanceStatus.onLeave,
        checkIn: 'On Leave',
        notes: '${app.leaveType}: ${app.reason}',
      );
    }

    _leaveApplications = _leaveApplications
        .map((l) => l.id == applicationId
            ? l.copyWith(
                status: status,
                reviewedBy: reviewedBy,
                reviewReason: reviewReason,
                leaveBalanceRemaining: updatedBal,
              )
            : l)
        .toList();
    _saveJson('leaves_v2', _leaveApplications.map((e) => e.toJson()).toList());
    syncEmployeePerformanceSnapshot(app.workshopId, app.employeeId);
    recordAuditEvent(AuditEvent(
      who: reviewedBy,
      action: status == ApprovalStatus.approved ? 'LEAVE_APPROVED' : 'LEAVE_REJECTED',
      entityType: 'LeaveApplication',
      entityId: applicationId,
      reason: '${status.display} leave for ${app.employeeName} (${app.leaveType}). Note: ${reviewReason ?? 'None'}',
      workshopId: app.workshopId,
    ));
    notifyListeners();
  }

  void reviewLeaveApplication(String leaveId, bool approve) {
    reviewLeaveApplicationWithDetails(
      leaveId,
      status: approve ? ApprovalStatus.approved : ApprovalStatus.rejected,
      reviewedBy: _authSession.currentUser?.name ?? 'Workshop Owner',
    );
  }

  // CRM Customers, Inquiries, Reminders, Vehicles, Odometer & Feedback CRUD
  void upsertWorkshopCustomer(WorkshopCustomer c) {
    final idx = _workshopCustomers.indexWhere((x) => x.id == c.id);
    if (idx >= 0) {
      _workshopCustomers[idx] = c;
    } else {
      _workshopCustomers = [c, ..._workshopCustomers];
    }
    _saveJson('crm_customers_v2', _workshopCustomers.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteWorkshopCustomer(String id) {
    _workshopCustomers = _workshopCustomers.where((c) => c.id != id).toList();
    _saveJson('crm_customers_v2', _workshopCustomers.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void upsertCrmVehicle(Vehicle v) {
    final idx = _vehicles.indexWhere((x) => x.id == v.id);
    if (idx >= 0) {
      _vehicles[idx] = v;
    } else {
      _vehicles = [v, ..._vehicles];
    }
    _saveJson('vehicles_v2', _vehicles.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void recordOdometerReading(OdometerReading reading) {
    final matchingVehicle = _vehicles.where((v) => v.id == reading.vehicleId).firstOrNull;
    final stamped = OdometerReading(
      id: reading.id.isNotEmpty ? reading.id : 'odo_${DateTime.now().millisecondsSinceEpoch}',
      vehicleId: reading.vehicleId,
      km: reading.km,
      recordedAt: reading.recordedAt.isNotEmpty
          ? reading.recordedAt
          : DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
      jobCardId: reading.jobCardId,
      customerId: reading.customerId.isNotEmpty ? reading.customerId : (matchingVehicle?.customerId ?? ''),
      workshopId: reading.workshopId,
    );
    _odometerReadings = [stamped, ..._odometerReadings];
    _saveJson('odometer_readings_v2', _odometerReadings.map((e) => e.toJson()).toList());
    _vehicles = _vehicles
        .map((v) => v.id == stamped.vehicleId
            ? v.copyWith(odometerKm: stamped.km, odometerUpdatedAt: stamped.recordedAt)
            : v)
        .toList();
    _saveJson('vehicles_v2', _vehicles.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void mergeCustomers(String sourceCustomerId, String targetCustomerId, {String who = 'Owner'}) {
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    final srcWsId = _workshopCustomers.where((c) => c.id == sourceCustomerId).firstOrNull?.workshopId ?? 'ws_1';

    _workshopCustomers = _workshopCustomers
        .map((c) => c.id == sourceCustomerId ? c.copyWith(mergedInto: targetCustomerId) : c)
        .toList();
    _saveJson('crm_customers_v2', _workshopCustomers.map((e) => e.toJson()).toList());

    _vehicles = _vehicles
        .map((v) => v.customerId == sourceCustomerId ? v.copyWith(customerId: targetCustomerId) : v)
        .toList();
    _saveJson('vehicles_v2', _vehicles.map((e) => e.toJson()).toList());

    _jobCards = _jobCards
        .map((jc) => jc.customerId == sourceCustomerId ? jc.copyWith(customerId: targetCustomerId) : jc)
        .toList();
    _saveJson('jobcards_v2', _jobCards.map((e) => e.toJson()).toList());

    _bookings = _bookings
        .map((b) => b.customerId == sourceCustomerId ? b.copyWith(customerId: targetCustomerId) : b)
        .toList();
    _saveJson('bookings_v2', _bookings.map((e) => e.toJson()).toList());

    _customerLeads = _customerLeads
        .map((inq) => (inq.customerPhone == sourceCustomerId || inq.id == sourceCustomerId)
            ? inq.copyWith(notes: '${inq.notes} [Merged to $targetCustomerId]'.trim())
            : inq)
        .toList();
    _saveJson('crm_leads_v2', _customerLeads.map((e) => e.toJson()).toList());

    recordAuditEvent(AuditEvent(
      who: who,
      action: 'CUSTOMER_MERGE',
      entityType: 'WorkshopCustomer',
      entityId: sourceCustomerId,
      reason: 'Merged into $targetCustomerId',
      at: nowStr,
      previousState: sourceCustomerId,
      newState: targetCustomerId,
      workshopId: srcWsId,
    ));
    notifyListeners();
  }

  void upsertInquiryLead(CustomerInquiryLead lead) {
    final idx = _customerLeads.indexWhere((x) => x.id == lead.id);
    if (idx >= 0) {
      _customerLeads[idx] = lead;
    } else {
      _customerLeads = [lead, ..._customerLeads];
    }
    _saveJson('crm_leads_v2', _customerLeads.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteInquiryLead(String id) {
    _customerLeads = _customerLeads.where((l) => l.id != id).toList();
    _saveJson('crm_leads_v2', _customerLeads.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void updateInquiryStage(String inquiryId, LeadStage newStage, {String? notes}) {
    _customerLeads = _customerLeads
        .map((l) => l.id == inquiryId ? l.copyWith(stage: newStage, notes: notes ?? l.notes) : l)
        .toList();
    _saveJson('crm_leads_v2', _customerLeads.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void advanceLeadStage(String leadId, LeadStage stage) {
    updateInquiryStage(leadId, stage);
  }

  JobCard? convertInquiryToBookingOrJobCard(
    String inquiryId,
    String workshopId, {
    bool createJobCardFlag = true,
  }) {
    final inq = _customerLeads.where((l) => l.id == inquiryId).firstOrNull;
    if (inq == null) return null;
    final todayStr = DateFormat('dd MMM yyyy').format(DateTime.now());
    final ws = _workshops.where((w) => w.id == workshopId).firstOrNull;

    var customer = _workshopCustomers.where((c) => c.phone == inq.customerPhone.trim()).firstOrNull;
    if (customer == null) {
      customer = WorkshopCustomer(
        id: 'wc_${DateTime.now().millisecondsSinceEpoch}',
        workshopId: workshopId,
        name: inq.customerName,
        phone: inq.customerPhone,
        email: '${inq.customerPhone}@customer.nandhi.in',
        address: '${ws?.city.isNotEmpty == true ? ws!.city : 'Coimbatore'}, ${ws?.state.isNotEmpty == true ? ws!.state : 'Tamil Nadu'}',
        vehicles: [inq.vehicleDescription],
        totalVisits: 1,
        totalSpend: 0,
        loyaltyTier: LoyaltyTier.silver,
        lastVisitDate: todayStr,
        nextDueService: 'In 3 Months',
        leadSource: inq.leadSource,
      );
      upsertWorkshopCustomer(customer);
    }

    final normReg = inq.vehicleDescription.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    final existingVehicle = _vehicles
        .where((v) => v.registrationNumber == normReg || v.customerId == customer!.id)
        .firstOrNull;
    final vehicleId = existingVehicle?.id ?? 'veh_${DateTime.now().millisecondsSinceEpoch}';

    updateInquiryStage(
      inquiryId,
      LeadStage.converted,
      notes: 'Converted to ${createJobCardFlag ? 'Job Card' : 'Booking'}',
    );

    if (createJobCardFlag) {
      final jcNum = generateJobCardNumber(workshopId);
      final openBay = _workshopBays
              .where((b) => b.workshopId == workshopId && !b.isEffectivelyOccupied(_jobCards))
              .firstOrNull ??
          _workshopBays.where((b) => b.workshopId == workshopId).firstOrNull;
      final activeTech = _workshopEmployees
              .where((e) =>
                  e.workshopId == workshopId &&
                  e.isActive &&
                  WorkshopRolePermissionManager.isTechnicianRole(e.role) &&
                  e.status != EmployeeWorkStatus.onLeave)
              .firstOrNull ??
          _workshopEmployees.where((e) => e.workshopId == workshopId && e.isActive).firstOrNull;
      final newJc = JobCard(
        id: 'jc_${DateTime.now().millisecondsSinceEpoch}',
        jobCardNumber: jcNum,
        workshopId: workshopId,
        customerName: customer.name,
        customerPhone: customer.phone,
        vehicleRegNumber: existingVehicle != null ? existingVehicle.regNumber : inq.vehicleDescription,
        vehicleMakeModel: inq.vehicleDescription,
        odometerKm: existingVehicle?.odometerKm ?? 25000,
        fuelLevel: '1/2',
        assignedBay: openBay?.name ?? 'Bay 1',
        bayId: openBay?.id ?? '',
        assignedTechnician: activeTech?.name ?? 'Santhosh Raj',
        technicianId: activeTech?.id ?? '',
        stage: JobCardStage.checkIn,
        customerComplaints: inq.serviceRequested,
        estimatedDeliveryTime: 'Today, 6:00 PM',
        createdAt: todayStr,
        totalEstimatedCost: inq.estimatedQuote,
        customerId: customer.id,
        vehicleId: vehicleId,
        source: JobCardSource.walkIn,
      );
      createJobCard(newJc);
      return newJc;
    }
    return null;
  }

  void autoGenerateServiceReminders(String workshopId) {
    final nowStr = DateFormat('dd MMM yyyy').format(DateTime.now());
    final existing = List<ServiceReminderLead>.from(_reminderLeads);
    var counter = 0;

    for (final v in _vehicles) {
      final customer = _workshopCustomers.where((c) => c.id == v.customerId).firstOrNull;
      final custName = customer?.name ?? 'Valued Customer';
      final custPhone = customer?.phone ?? '';
      final vName = '${v.make} ${v.model} (${v.regNumber})'.trim();

      if (v.nextServiceDate.isNotEmpty && v.nextServiceDate != 'Not scheduled') {
        final dup = existing.any((r) =>
            r.vehicleId == v.id &&
            r.serviceType == 'Periodic General Service' &&
            r.dueDate == v.nextServiceDate);
        if (!dup) {
          upsertReminderLead(ServiceReminderLead(
            id: 'rem_${DateTime.now().millisecondsSinceEpoch}_${counter++}',
            workshopId: workshopId,
            customerName: custName,
            customerPhone: custPhone,
            vehicleName: vName,
            serviceType: 'Periodic General Service',
            dueDate: v.nextServiceDate,
            status: ReminderLeadStatus.due,
            customerId: v.customerId,
            vehicleId: v.id,
          ));
        }
      }

      if (v.nextServiceKm > 0 && v.odometerKm >= (v.nextServiceKm - 500)) {
        final dup = existing.any((r) => r.vehicleId == v.id && r.serviceType.contains('Mileage Due'));
        if (!dup) {
          upsertReminderLead(ServiceReminderLead(
            id: 'rem_km_${DateTime.now().millisecondsSinceEpoch}_${counter++}',
            workshopId: workshopId,
            customerName: custName,
            customerPhone: custPhone,
            vehicleName: vName,
            serviceType: 'Engine Oil & Filter (Mileage Due: ${v.nextServiceKm} KM)',
            dueDate: nowStr,
            status: ReminderLeadStatus.due,
            customerId: v.customerId,
            vehicleId: v.id,
          ));
        }
      }

      if (v.insuranceExpiryDate.isNotEmpty && v.insuranceExpiryDate != 'N/A') {
        final dup = existing.any((r) =>
            r.vehicleId == v.id && r.serviceType == 'Comprehensive Insurance Renewal');
        if (!dup) {
          upsertReminderLead(ServiceReminderLead(
            id: 'rem_ins_${DateTime.now().millisecondsSinceEpoch}_${counter++}',
            workshopId: workshopId,
            customerName: custName,
            customerPhone: custPhone,
            vehicleName: vName,
            serviceType: 'Comprehensive Insurance Renewal',
            dueDate: v.insuranceExpiryDate,
            status: ReminderLeadStatus.due,
            customerId: v.customerId,
            vehicleId: v.id,
          ));
        }
      }
    }

    for (final b in _bookings.where((b) => b.workshopId == workshopId && b.invoice != null && !b.invoice!.isPaid)) {
      final inv = b.invoice!;
      final dup = existing.any((r) => r.serviceType.contains(inv.invoiceNumber));
      if (!dup) {
        upsertReminderLead(ServiceReminderLead(
          id: 'rem_inv_${DateTime.now().millisecondsSinceEpoch}_${counter++}',
          workshopId: workshopId,
          customerName: b.customerName,
          customerPhone: b.customerPhone,
          vehicleName: '${b.vehicle.make} ${b.vehicle.model}'.trim(),
          serviceType: 'Pending Payment for Invoice #${inv.invoiceNumber} (₹${inv.grandTotal})',
          dueDate: nowStr,
          status: ReminderLeadStatus.due,
          customerId: b.customerId,
          vehicleId: b.vehicle.id,
        ));
      }
    }

    for (final est in _estimates.where((e) => e.status == JobCardEstimateStatus.sent || e.status == JobCardEstimateStatus.draft)) {
      final jc = _jobCards.where((j) => j.id == est.jobCardId).firstOrNull;
      final shortId = est.id.length > 6 ? est.id.substring(est.id.length - 6) : est.id;
      final dup = existing.any((r) => r.serviceType.contains('Pending Estimate') && r.serviceType.contains(shortId));
      if (!dup) {
        upsertReminderLead(ServiceReminderLead(
          id: 'rem_est_${DateTime.now().millisecondsSinceEpoch}_${counter++}',
          workshopId: workshopId,
          customerName: jc?.customerName ?? 'Customer',
          customerPhone: jc?.customerPhone ?? '',
          vehicleName: jc?.vehicleMakeModel ?? 'Vehicle',
          serviceType: 'Pending Estimate #$shortId Approval (₹${est.calculatedTotal})',
          dueDate: nowStr,
          status: ReminderLeadStatus.due,
          customerId: jc?.customerId ?? '',
          vehicleId: jc?.vehicleId ?? '',
        ));
      }
    }
  }

  Booking? convertLeadToBooking(String leadId) {
    final lead = _customerLeads.where((l) => l.id == leadId).firstOrNull;
    if (lead == null) return null;
    final ws = _workshops.firstWhere((w) => w.id == lead.workshopId, orElse: () => _fallbackWorkshop);
    final syntheticSvc = WorkshopService(
      id: 'svc_lead_${lead.id}',
      categoryId: 'cat_service',
      name: lead.serviceRequested,
      description: 'Converted from CRM Lead (${lead.leadSource})',
      durationMinutes: 90,
      standardPrice: lead.estimatedQuote,
    );
    final b = createBooking(
      workshop: ws,
      vehicle: Vehicle(
        id: 'veh_${DateTime.now().millisecondsSinceEpoch}',
        make: lead.vehicleDescription.split(' ').first,
        model: lead.vehicleDescription,
        year: 2023,
        type: VehicleType.car,
        fuelType: FuelType.petrol,
        regNumber: 'TN 38 LEAD',
      ),
      services: [syntheticSvc],
      scheduledDate: 'Today',
      scheduledTimeSlot: ws.enabledTimeSlots.firstOrNull ?? '11:30 AM - 12:30 PM',
      isPickupRequired: false,
      pickupAddress: '',
      customerNotes: lead.notes.isEmpty ? 'Converted CRM inquiry (${lead.leadSource})' : lead.notes,
      paymentMethod: 'Pay at Workshop',
    );
    advanceLeadStage(leadId, LeadStage.converted);
    return b;
  }

  void addReminderLead(ServiceReminderLead lead) {
    upsertReminderLead(lead);
  }

  void upsertReminderLead(ServiceReminderLead lead) {
    final idx = _reminderLeads.indexWhere((r) => r.id == lead.id);
    if (idx >= 0) {
      _reminderLeads[idx] = lead;
    } else {
      _reminderLeads = [lead, ..._reminderLeads];
    }
    _saveJson('crm_reminders_v2', _reminderLeads.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteReminderLead(String id) {
    _reminderLeads = _reminderLeads.where((r) => r.id != id).toList();
    _saveJson('crm_reminders_v2', _reminderLeads.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void updateReminderLeadStatus(String id, ReminderLeadStatus status, {String? notes}) {
    _reminderLeads = _reminderLeads
        .map((r) => r.id == id
            ? r.copyWith(
                status: status,
                lastContactedAt: status == ReminderLeadStatus.contacted
                    ? DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now())
                    : r.lastContactedAt,
                followUpNotes: (notes != null && notes.trim().isNotEmpty)
                    ? notes.trim()
                    : r.followUpNotes,
              )
            : r)
        .toList();
    _saveJson('crm_reminders_v2', _reminderLeads.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void replyToFeedback(String feedbackId, String reply) {
    _feedbackRecords = _feedbackRecords
        .map((f) => f.id == feedbackId ? f.copyWith(ownerReply: reply, status: 'Responded') : f)
        .toList();
    _saveJson('crm_feedback_v2', _feedbackRecords.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  // Online shop catalog, cart, wishlist, addresses & orders

  void upsertProduct(Product p) {
    final idx = _products.indexWhere((x) =>
        x.id == p.id ||
        (p.productCode.isNotEmpty &&
            x.productCode.toUpperCase() == p.productCode.toUpperCase() &&
            x.workshopId == p.workshopId &&
            x.isWorkshopProduct == p.isWorkshopProduct));
    if (idx >= 0) {
      _products[idx] = p;
    } else {
      _products = [p, ..._products];
    }
    _saveJson('shop_products_v2', _products.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void upsertProductsBatch(List<Product> items) {
    for (final p in items) {
      final idx = _products.indexWhere((x) =>
          x.id == p.id ||
          (p.productCode.isNotEmpty &&
              x.productCode.toUpperCase() == p.productCode.toUpperCase() &&
              x.workshopId == p.workshopId &&
              x.isWorkshopProduct == p.isWorkshopProduct));
      if (idx >= 0) {
        _products[idx] = p;
      } else {
        _products = [p, ..._products];
      }
    }
    _saveJson('shop_products_v2', _products.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteProduct(String id) {
    _products = _products.where((p) => p.id != id).toList();
    _saveJson('shop_products_v2', _products.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void upsertProductCategory(ProductCategory cat) {
    final idx = _productCategories.indexWhere((c) => c.id == cat.id);
    if (idx >= 0) {
      _productCategories[idx] = cat;
    } else {
      _productCategories = [..._productCategories, cat];
    }
    _productCategories.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    _saveJson('shop_categories_v2', _productCategories.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteProductCategory(String id) {
    _productCategories = _productCategories.where((c) => c.id != id).toList();
    _saveJson('shop_categories_v2', _productCategories.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void upsertShopBanner(ShopBanner banner) {
    final idx = _shopBanners.indexWhere((b) => b.id == banner.id);
    if (idx >= 0) {
      _shopBanners[idx] = banner;
    } else {
      _shopBanners = [..._shopBanners, banner];
    }
    _shopBanners.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    _saveJson('shop_banners_v2', _shopBanners.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteShopBanner(String id) {
    _shopBanners = _shopBanners.where((b) => b.id != id).toList();
    _saveJson('shop_banners_v2', _shopBanners.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void addToCart(Product product, {int quantity = 1, String variant = ''}) {
    if (!product.isInStock) return;
    final items = List<CartItem>.from(_userCart.items);
    final idx = items.indexWhere((i) => i.productId == product.id && i.variant == variant && !i.savedForLater);
    final now = DateTime.now().millisecondsSinceEpoch;
    if (idx >= 0) {
      final newQty = min(min(items[idx].quantity + quantity, product.stockQty), product.maxOrderQuantity);
      items[idx] = items[idx].copyWith(quantity: max(1, newQty));
    } else {
      final cap = min(min(quantity, product.stockQty), product.maxOrderQuantity);
      items.add(CartItem(
        productId: product.id,
        variant: variant,
        quantity: max(1, cap),
        addedAtMs: now,
        addedPriceSnapshot: product.price,
      ));
    }
    _userCart = _userCart.copyWith(
      uid: _authSession.currentUser?.id ?? 'guest',
      items: items,
      updatedAtMs: now,
    );
    _saveJson('shop_cart_v2', _userCart.toJson());
    notifyListeners();
  }

  void updateCartQuantity(String productId, String variant, int quantity) {
    final product = _products.where((p) => p.id == productId).firstOrNull;
    final maxCap = product != null ? min(product.stockQty, product.maxOrderQuantity) : quantity;
    final clamped = min(quantity, maxCap);
    final items = _userCart.items
        .map((i) => (i.productId == productId && i.variant == variant && !i.savedForLater) ? i.copyWith(quantity: max(1, clamped)) : i)
        .toList();
    _userCart = _userCart.copyWith(items: items, updatedAtMs: DateTime.now().millisecondsSinceEpoch);
    _saveJson('shop_cart_v2', _userCart.toJson());
    notifyListeners();
  }

  void toggleSaveForLater(String productId, String variant) {
    final items = _userCart.items
        .map((i) => (i.productId == productId && i.variant == variant) ? i.copyWith(savedForLater: !i.savedForLater) : i)
        .toList();
    _userCart = _userCart.copyWith(items: items, updatedAtMs: DateTime.now().millisecondsSinceEpoch);
    _saveJson('shop_cart_v2', _userCart.toJson());
    notifyListeners();
  }

  void removeFromCart(String productId, String variant) {
    final items = _userCart.items.where((i) => !(i.productId == productId && i.variant == variant)).toList();
    _userCart = _userCart.copyWith(items: items, updatedAtMs: DateTime.now().millisecondsSinceEpoch);
    _saveJson('shop_cart_v2', _userCart.toJson());
    notifyListeners();
  }

  void applyShopCoupon(String? code) {
    _userCart = _userCart.copyWith(
      couponCode: code?.trim().toUpperCase(),
      clearCoupon: code == null || code.trim().isEmpty,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    _saveJson('shop_cart_v2', _userCart.toJson());
    notifyListeners();
  }

  void clearActiveCart() {
    _userCart = _userCart.copyWith(
      items: _userCart.items.where((i) => i.savedForLater).toList(),
      clearCoupon: true,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    _saveJson('shop_cart_v2', _userCart.toJson());
    notifyListeners();
  }

  void toggleWishlist(String productId) {
    if (_wishlistProductIds.contains(productId)) {
      _wishlistProductIds.remove(productId);
    } else {
      _wishlistProductIds.add(productId);
    }
    _prefs?.setStringList('shop_wishlist_ids', _wishlistProductIds.toList());
    final uid = (_cloud.firebaseUid ?? _authSession.currentUser?.id ?? '').trim();
    if (_cloud.hasAuthToken && uid.isNotEmpty) {
      unawaited(
        _cloud
            .createDocumentStrict(
              collectionPath: FirestoreCollections.wishlists,
              docId: uid,
              fields: <String, dynamic>{
                'uid': uid,
                'productIds': _wishlistProductIds.toList(),
              },
              serverTimestampFields: const ['updatedAt'],
            )
            .catchError((_) {}),
      );
    }
    notifyListeners();
  }

  void saveAddress(DeliveryAddress address) {
    final idx = _addresses.indexWhere((a) => a.id == address.id);
    var updated = List<DeliveryAddress>.from(_addresses);
    if (address.isDefault || updated.isEmpty) {
      updated = updated.map((a) => DeliveryAddress(
            id: a.id,
            uid: a.uid,
            label: a.label,
            recipientName: a.recipientName,
            phone: a.phone,
            line1: a.line1,
            line2: a.line2,
            landmark: a.landmark,
            city: a.city,
            state: a.state,
            pincode: a.pincode,
            isDefault: false,
          )).toList();
    }
    if (idx >= 0) {
      updated[idx] = address;
    } else {
      updated.insert(0, address);
    }
    _addresses = updated;
    _saveJson('shop_addresses_v2', _addresses.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void updateShopConfig(ShopConfig cfg) {
    _shopConfig = cfg;
    _saveJson('shop_config_v2', _shopConfig.toJson());
    notifyListeners();
  }

  void upsertCoupon(OfferCoupon coupon) {
    final idx = _coupons.indexWhere((c) => c.id == coupon.id || c.code.toUpperCase() == coupon.code.toUpperCase());
    if (idx >= 0) {
      _coupons[idx] = coupon;
    } else {
      _coupons = [coupon, ..._coupons];
    }
    _saveJson('coupons_v2', _coupons.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteCoupon(String id) {
    _coupons = _coupons.where((c) => c.id != id).toList();
    _saveJson('coupons_v2', _coupons.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteAddress(String id) {
    _addresses = _addresses.where((a) => a.id != id).toList();
    if (_addresses.isNotEmpty && !_addresses.any((a) => a.isDefault)) {
      final first = _addresses.first;
      _addresses[0] = DeliveryAddress(
        id: first.id,
        uid: first.uid,
        label: first.label,
        recipientName: first.recipientName,
        phone: first.phone,
        line1: first.line1,
        line2: first.line2,
        landmark: first.landmark,
        city: first.city,
        state: first.state,
        pincode: first.pincode,
        isDefault: true,
      );
    }
    _saveJson('shop_addresses_v2', _addresses.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  List<ProductReview> reviewsForProduct(String productId) =>
      _productReviews.where((r) => r.productId == productId).toList();

  void addProductReview({
    required String productId,
    required int rating,
    required String comment,
  }) {
    final rev = ProductReview(
      id: 'prev_${DateTime.now().millisecondsSinceEpoch}',
      productId: productId,
      userName: _authSession.currentUser?.name ?? 'Verified Customer',
      rating: rating.clamp(1, 5),
      comment: comment.trim().isEmpty ? 'Genuine automotive part.' : comment.trim(),
      date: DateFormat('dd MMM yyyy').format(DateTime.now()),
    );
    _productReviews = [rev, ..._productReviews];
    final forProd = _productReviews.where((r) => r.productId == productId).toList();
    final avg = double.parse((forProd.fold<int>(0, (s, r) => s + r.rating) / forProd.length).toStringAsFixed(1));
    _products = _products
        .map((p) => p.id == productId ? p.copyWith(ratingAvg: avg, reviewCount: forProd.length) : p)
        .toList();
    _saveJson('shop_product_reviews_v2', _productReviews.map((e) => e.toJson()).toList());
    _saveJson('shop_products_v2', _products.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  ShopPricingPreview computeShopPricing(ShopDeliveryMethod method, {List<CartItem>? overrideItems}) {
    final sourceItems = overrideItems ?? _userCart.activeItems;
    var subtotal = 0.0;
    var gstTotal = 0.0;
    for (final item in sourceItems) {
      final p = _products.where((prod) => prod.id == item.productId).firstOrNull;
      if (p == null) continue;
      final lineSub = p.price * item.quantity;
      subtotal += lineSub;
      if (p.priceIncludesGst) {
        gstTotal += lineSub - (lineSub / (1.0 + p.gstRate / 100.0));
      } else {
        gstTotal += lineSub * (p.gstRate / 100.0);
      }
    }
    double discount = 0.0;
    final code = overrideItems != null ? null : _userCart.couponCode?.toUpperCase();
    if (code != null && code.isNotEmpty) {
      final matched = _coupons.where((c) => c.isActive && c.code.toUpperCase() == code).firstOrNull;
      if (matched != null && subtotal >= matched.minSpend) {
        discount = min(subtotal * matched.discountPercent / 100.0, matched.maxDiscount.toDouble());
      } else if (code == 'WELCOME20' || code == 'NANDHI100') {
        discount = min(subtotal * 0.15, 350.0);
      }
    }
    final discountedSub = max(0.0, subtotal - discount);
    final delivery = method == ShopDeliveryMethod.express
        ? _shopConfig.expressDeliveryCharge
        : (discountedSub >= _shopConfig.freeDeliveryThreshold || discountedSub == 0.0 ? 0.0 : _shopConfig.standardDeliveryCharge);
    final eta = method == ShopDeliveryMethod.express ? _shopConfig.expressDeliveryEta : _shopConfig.standardDeliveryEta;

    var extraGst = 0.0;
    for (final item in sourceItems) {
      final p = _products.where((prod) => prod.id == item.productId).firstOrNull;
      if (p != null && !p.priceIncludesGst) {
        extraGst += (p.price * item.quantity) * (p.gstRate / 100.0);
      }
    }

    return ShopPricingPreview(
      subtotal: subtotal,
      discountAmount: discount,
      couponCode: code,
      gstAmount: gstTotal,
      cgstAmount: gstTotal / 2.0,
      sgstAmount: gstTotal / 2.0,
      deliveryCharge: delivery,
      totalAmount: discountedSub + extraGst + delivery,
      deliveryEstimateText: eta,
    );
  }

  ShopOrder createShopOrder({
    required DeliveryAddress address,
    required ShopDeliveryMethod method,
    required String paymentId,
    CartItem? directBuyNowItem,
  }) {
    final overrideList = directBuyNowItem != null ? [directBuyNowItem] : null;
    final pricing = computeShopPricing(method, overrideItems: overrideList);
    final sourceItems = overrideList ?? _userCart.activeItems;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    final user = _authSession.currentUser;
    final orderItems = <ShopOrderItem>[];
    for (final ci in sourceItems) {
      final p = _products.where((prod) => prod.id == ci.productId).firstOrNull;
      if (p == null) continue;
      final lineSub = p.price * ci.quantity;
      final lineGst = p.priceIncludesGst ? lineSub - (lineSub / (1.0 + p.gstRate / 100.0)) : lineSub * (p.gstRate / 100.0);
      orderItems.add(ShopOrderItem(
        productId: p.id,
        productCode: p.productCode,
        name: p.name,
        brand: p.brand,
        imageUrl: p.primaryImageUrl,
        variant: ci.variant,
        quantity: ci.quantity,
        unitPrice: p.price,
        mrp: p.mrp,
        gstRate: p.gstRate,
        priceIncludesGst: p.priceIncludesGst,
        lineSubtotal: lineSub,
        lineGstAmount: lineGst,
        lineTotal: p.priceIncludesGst ? lineSub : (lineSub + lineGst),
        sellerType: p.sellerType,
        workshopId: p.workshopId,
        workshopName: p.workshopName,
      ));
      _products = _products.map((prod) => prod.id == p.id ? prod.copyWith(stockQty: max(0, prod.stockQty - ci.quantity)) : prod).toList();
    }

    final ordNum = 'NAN-ORD-${1000 + Random().nextInt(8999)}';
    final order = ShopOrder(
      id: 'ord_$nowMs',
      orderNumber: ordNum,
      customerId: user?.id ?? 'guest',
      customerName: user?.name ?? address.recipientName,
      customerPhone: address.phone,
      customerEmail: user?.email ?? '',
      items: orderItems,
      subtotal: pricing.subtotal,
      discountAmount: pricing.discountAmount,
      couponCode: pricing.couponCode,
      gstAmount: pricing.gstAmount,
      deliveryCharge: pricing.deliveryCharge,
      totalAmount: pricing.totalAmount,
      deliveryMethod: method,
      deliveryEstimateText: pricing.deliveryEstimateText,
      deliveryAddress: address,
      status: ShopOrderStatus.placed,
      paymentStatus: ShopPaymentStatus.paid,
      razorpayOrderId: 'order_rzp_$nowMs',
      razorpayPaymentId: paymentId,
      invoiceNumber: 'SINV-$ordNum',
      timeline: [
        ShopOrderTimelineEntry(status: 'PLACED', title: 'Order Placed', note: 'Payment verified ($paymentId)', at: nowStr),
      ],
      createdAtMs: nowMs,
      updatedAtMs: nowMs,
    );

    _shopOrders = [order, ..._shopOrders];
    _saveJson('shop_products_v2', _products.map((e) => e.toJson()).toList());
    _saveJson('shop_orders_v2', _shopOrders.map((e) => e.toJson()).toList());
    if (directBuyNowItem == null) {
      clearActiveCart();
    } else {
      notifyListeners();
    }
    return order;
  }

  /// Validates active products & live stock and atomically writes `/shopOrders/{orderId}`
  /// + clears checked-out items from `/carts/{uid}` via Cloud Firestore Native `:commit` batch.
  /// Falls back cleanly to validated local checkout when offline or unauthenticated.
  /// Builds the JSON payload for the server-side `createShopOrder` function from the current cart.
  Map<String, dynamic> buildServerShopOrderPayload({
    required DeliveryAddress address,
    required ShopDeliveryMethod method,
    CartItem? directBuyNowItem,
  }) {
    final items = directBuyNowItem != null ? [directBuyNowItem] : _userCart.activeItems;
    if (items.isEmpty) {
      throw ArgumentError('Your cart is empty. Add at least one item before checkout.');
    }
    final user = _authSession.currentUser;
    return {
      'items': items.map((i) => {'productId': i.productId, 'variant': i.variant, 'quantity': i.quantity}).toList(),
      'couponCode': directBuyNowItem == null ? _userCart.couponCode : null,
      'deliveryMethod': method.wireValue,
      'deliveryAddress': address.toJson(),
      'customerName': user?.name ?? address.recipientName,
      'customerPhone': address.phone,
      'customerEmail': user?.email ?? _cloud.userEmail ?? '',
    };
  }

  /// Loads a server-created (and server-verified) shop order and updates local state / cart.
  Future<ShopOrder> finalizeServerShopOrder(String shopOrderId, {CartItem? directBuyNowItem}) async {
    final raw = await _cloud.getDocument(FirestoreCollections.shopOrders, shopOrderId);
    if (raw == null) {
      throw StateError('Your payment was received, but the order could not be loaded yet. Please check My Orders shortly.');
    }
    final order = ShopOrder.fromJson(raw);
    _shopOrders = [order, ..._shopOrders.where((o) => o.id != order.id)];
    for (final oi in order.items) {
      _products = _products
          .map((prod) => prod.id == oi.productId ? prod.copyWith(stockQty: max(0, prod.stockQty - oi.quantity)) : prod)
          .toList();
    }
    if (directBuyNowItem == null && _cloud.firebaseUid != null) {
      _userCart = Cart(
        uid: _cloud.firebaseUid!,
        items: _userCart.items.where((i) => i.savedForLater).toList(),
        couponCode: null,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      try {
        _prefs?.setString('shop_cart_v2', jsonEncode(_userCart.toJson()));
      } catch (_) {}
    }
    final orderSnap = Map<String, String>.from(
      _lastSyncedDocSnapshots[FirestoreCollections.shopOrders] ?? const {},
    );
    orderSnap[order.id] = jsonEncode(order.toJson());
    _lastSyncedDocSnapshots[FirestoreCollections.shopOrders] = orderSnap;
    try {
      _prefs?.setString('shop_orders_v2', jsonEncode(_shopOrders.map((e) => e.toJson()).toList()));
      _prefs?.setString('shop_products_v2', jsonEncode(_products.map((e) => e.toJson()).toList()));
    } catch (_) {}
    notifyListeners();
    return order;
  }

  Future<ShopOrder> checkoutViaFirestore({
    required DeliveryAddress address,
    required ShopDeliveryMethod method,
    required String paymentId,
    CartItem? directBuyNowItem,
  }) async {
    final itemsToCheckout = directBuyNowItem != null
        ? [directBuyNowItem]
        : _userCart.activeItems;
    if (itemsToCheckout.isEmpty) {
      throw ArgumentError('Your cart is empty. Add at least one item before checkout.');
    }
    final cleanPaymentId = paymentId.trim();
    if (cleanPaymentId.length < 6) {
      throw ArgumentError('A verified payment receipt reference is required before confirming your order.');
    }

    final user = _authSession.currentUser;
    if (_cloud.isConfigured &&
        _cloud.hasAuthToken &&
        _cloud.firebaseUid != null &&
        _cloud.firebaseUid!.isNotEmpty) {
      final result = await dataService.shop.checkoutAndCreateOrder(
        items: itemsToCheckout,
        couponCode: directBuyNowItem == null ? _userCart.couponCode : null,
        deliveryMethod: method,
        address: address,
        customerName: user?.name ?? address.recipientName,
        customerPhone: address.phone,
        customerEmail: user?.email ?? _cloud.userEmail ?? '',
        config: _shopConfig,
        currentCart: _userCart,
        isDirectBuyNow: directBuyNowItem != null,
        paymentRef: paymentId,
        cachedProducts: _products,
        activeCoupons: _coupons,
      );

      if (result.isSuccess) {
        final order = result.requireData;
        _shopOrders = [order, ..._shopOrders];
        for (final oi in order.items) {
          _products = _products
              .map((prod) => prod.id == oi.productId
                  ? prod.copyWith(stockQty: max(0, prod.stockQty - oi.quantity))
                  : prod)
              .toList();
        }
        if (directBuyNowItem == null) {
          _userCart = Cart(
            uid: _cloud.firebaseUid!,
            items: _userCart.items.where((i) => i.savedForLater).toList(),
            couponCode: null,
            updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          );
          try {
            _prefs?.setString('shop_cart_v2', jsonEncode(_userCart.toJson()));
          } catch (_) {}
        }
        // Snapshot the already-committed order so _diffAndSyncCollection does not duplicate-write
        final orderSnap = Map<String, String>.from(
          _lastSyncedDocSnapshots[FirestoreCollections.shopOrders] ?? const {},
        );
        orderSnap[order.id] = jsonEncode(order.toJson());
        _lastSyncedDocSnapshots[FirestoreCollections.shopOrders] = orderSnap;
        try {
          _prefs?.setString('shop_orders_v2', jsonEncode(_shopOrders.map((e) => e.toJson()).toList()));
          _prefs?.setString('shop_products_v2', jsonEncode(_products.map((e) => e.toJson()).toList()));
        } catch (_) {}
        notifyListeners();
        return order;
      }

      if (result.error is ArgumentError || result.error is StateError) {
        throw result.error!;
      }
    }

    // Local / offline fallback still validates active status and available stock
    for (final ci in itemsToCheckout) {
      final prod = _products.where((p) => p.id == ci.productId).firstOrNull;
      if (prod == null) {
        throw ArgumentError('Product "${ci.productId}" is no longer available.');
      }
      if (prod.status != ProductStatus.active) {
        throw ArgumentError('"${prod.name}" is currently inactive and cannot be purchased.');
      }
      if (prod.stockQty < ci.quantity) {
        throw ArgumentError(
          'Insufficient stock for "${prod.name}" (${prod.stockQty} available, ${ci.quantity} requested).',
        );
      }
    }

    return createShopOrder(
      address: address,
      method: method,
      paymentId: paymentId,
      directBuyNowItem: directBuyNowItem,
    );
  }

  /// Cancels an eligible customer order via Cloud Firestore Native (`ShopFirestoreService.cancelOrder`),
  /// keeping immutable order fields untouched, and updates local order & stock state.
  Future<String?> cancelShopOrderAsync(String orderId, {String reason = ''}) async {
    final cleanReason = reason.trim().isNotEmpty ? reason.trim() : 'Cancelled by customer';
    if (_cloud.isConfigured &&
        _cloud.hasAuthToken &&
        _cloud.firebaseUid != null &&
        _cloud.firebaseUid!.isNotEmpty) {
      final res = await dataService.shop.cancelOrder(orderId, reason: cleanReason);
      if (res.isFailure && (res.error is StateError || res.error is ArgumentError)) {
        return res.error.toString();
      }
    }
    updateShopOrderStatus(orderId, ShopOrderStatus.cancelled, reason: cleanReason);
    return null;
  }

  void updateShopOrderStatus(String orderId, ShopOrderStatus nextStatus, {String reason = ''}) {
    final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    _shopOrders = _shopOrders.map((o) {
      if (o.id != orderId) return o;
      if (nextStatus == ShopOrderStatus.cancelled) {
        for (final item in o.items) {
          _products = _products.map((p) => p.id == item.productId ? p.copyWith(stockQty: p.stockQty + item.quantity) : p).toList();
        }
        _saveJson('shop_products_v2', _products.map((e) => e.toJson()).toList());
      }
      return o.copyWith(
        status: nextStatus,
        paymentStatus: nextStatus == ShopOrderStatus.cancelled ? ShopPaymentStatus.refunded : o.paymentStatus,
        cancellationReason: reason.isNotEmpty ? reason : o.cancellationReason,
        timeline: [
          ...o.timeline,
          ShopOrderTimelineEntry(
            status: nextStatus.wireValue,
            title: nextStatus.display,
            note: reason.isNotEmpty ? reason : 'Status updated',
            at: nowStr,
          ),
        ],
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
    }).toList();
    _saveJson('shop_orders_v2', _shopOrders.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  // Helpers

  void _addNotification({
    required UserRole role,
    String? workshopId,
    required String title,
    required String message,
    String type = 'SYSTEM',
  }) {
    _notifications = [
      AppNotification(
        id: 'n_${DateTime.now().millisecondsSinceEpoch}',
        recipientRole: role,
        workshopId: workshopId,
        title: title,
        message: message,
        type: type,
        timestamp: 'Just now',
      ),
      ..._notifications,
    ];
    _saveJson('notifications_v2', _notifications.map((e) => e.toJson()).toList());
  }

  void _appendAuditLog(
    AuditActionType type,
    String actorName,
    UserRole actorRole,
    String entity,
    String desc, {
    String? previousValue,
    String? newValue,
  }) {
    _auditLogs = [
      AdminAuditLog(
        id: 'aud_${DateTime.now().millisecondsSinceEpoch}',
        actionType: type,
        actorName: actorName,
        actorRole: actorRole,
        entityName: entity,
        description: desc,
        timestamp: DateFormat('dd MMM, hh:mm a').format(DateTime.now()),
        previousValue: previousValue,
        newValue: newValue,
      ),
      ..._auditLogs,
    ];
    if (_authSession.currentUser?.role == UserRole.admin) {
      _saveJson('audit_logs_v2', _auditLogs.map((e) => e.toJson()).toList());
    } else {
      try {
        _prefs?.setString('audit_logs_v2', jsonEncode(_auditLogs.map((e) => e.toJson()).toList()));
      } catch (_) {}
    }
  }

  // Initial seed data

  static List<ServiceCategory> _initialCategories() => const [
        ServiceCategory(id: 'cat_align', name: 'Wheel Alignment', iconName: 'alignment', description: '3D Camera Alignment & Balancing', startingPrice: 350, isPopular: true),
        ServiceCategory(id: 'cat_tyre', name: 'Tyre & Nitrogen', iconName: 'tyre', description: 'Tyre Replacement, Puncture & Air', startingPrice: 150, isPopular: true),
        ServiceCategory(id: 'cat_wash', name: 'Water & Foam Wash', iconName: 'wash', description: 'Body Wash, Interior Vacuum & Polish', startingPrice: 399, isPopular: true),
        ServiceCategory(id: 'cat_detail', name: 'Ceramic & Detailing', iconName: 'detailing', description: 'Paint Protection Film, Teflon & Glass', startingPrice: 1499, isPopular: true),
        ServiceCategory(id: 'cat_service', name: 'Periodic Service', iconName: 'service', description: 'Engine Oil, Filters & 40-Point Check', startingPrice: 1899, isPopular: true),
        ServiceCategory(id: 'cat_battery', name: 'Battery & Electrics', iconName: 'battery', description: 'Battery Health, Jumpstart & Sales', startingPrice: 450),
        ServiceCategory(id: 'cat_ac', name: 'AC Repair & Gas', iconName: 'ac', description: 'Cooling Coil, Compressor & Gas Refill', startingPrice: 699),
        ServiceCategory(id: 'cat_dent', name: 'Denting & Painting', iconName: 'paint', description: 'Tinkering, Scratch Removal & Touchup', startingPrice: 1200),
        ServiceCategory(id: 'cat_parts', name: 'Parts & Spares', iconName: 'parts', description: 'Genuine OEM Filters, Belts & Plugs', startingPrice: 299),
      ];

  static List<Workshop> _initialWorkshops() => const [
        Workshop(
          id: 'ws_1',
          name: 'Sri Nandhi Automotive Hub',
          ownerName: 'S. Raja & Team',
          phone: '77080 44044',
          email: 'contact@nandhiapp.co.in',
          address: '42, Avinashi Road, Near Fun Republic Mall, Peelamedu',
          locality: 'Peelamedu',
          city: 'Coimbatore',
          pincode: '641004',
          latitude: 11.0267,
          longitude: 77.0028,
          distanceKm: 1.4,
          rating: 4.9,
          reviewCount: 312,
          startingPrice: 349,
          openingHours: '08:00 AM - 09:00 PM',
          weeklyHolidays: 'None (Open 7 Days)',
          about: 'Official NandhiApp partner hub providing 3D computerized wheel alignment, tyre care, foam washing, and periodic maintenance.',
          amenities: ['AC Customer Lounge', 'High-Speed Wi-Fi', 'Free Pickup & Drop', 'Live CCTV Bay View', 'UPI / Card Accepted'],
          categories: ['cat_align', 'cat_tyre', 'cat_wash', 'cat_service', 'cat_detail', 'cat_battery'],
          activeOfferText: 'FLAT ₹150 OFF on 3D Alignment & Wheel Balancing combo',
          gstNumber: '',
          isGstVerified: true,
          unsettledEarnings: 2450,
          isProEnabled: true,
          services: [
            WorkshopService(id: 's_1', categoryId: 'cat_align', name: '3D Computerized Wheel Alignment', description: 'Front & Rear camber/toe precision adjustment with printout report', durationMinutes: 35, standardPrice: 450, offerPrice: 399),
            WorkshopService(id: 's_2', categoryId: 'cat_align', name: 'High-Speed Wheel Balancing (4 Wheels)', description: 'Dynamic computerized balancing with calibrated zinc weights', durationMinutes: 40, standardPrice: 400, offerPrice: 349),
            WorkshopService(id: 's_3', categoryId: 'cat_tyre', name: 'Pure Nitrogen Fill (All 5 Tyres)', description: 'High purity nitrogen for cooler running and stable tyre pressure', durationMinutes: 15, standardPrice: 200, offerPrice: 149),
            WorkshopService(id: 's_4', categoryId: 'cat_wash', name: 'Super Foam Wash & Deep Interior Vacuum', description: 'Foam bath, underbody spray, tyre dressing and interior sanitization', durationMinutes: 60, standardPrice: 699, offerPrice: 599),
            WorkshopService(id: 's_5', categoryId: 'cat_service', name: 'Comprehensive 40-Point Periodic Service', description: 'Engine oil change, oil filter, air filter cleaning, brake fluid top-up', durationMinutes: 120, standardPrice: 2499, offerPrice: 2199),
            WorkshopService(id: 's_6', categoryId: 'cat_battery', name: 'Computerized Battery Health & Load Test', description: 'CCA testing, terminal anti-corrosion grease & alternator test', durationMinutes: 20, standardPrice: 300, offerPrice: 199),
          ],
          offers: [
            WorkshopOffer(
              id: 'off_1',
              workshopId: 'ws_1',
              title: 'Alignment & Balancing Combo Special',
              description: 'Flat ₹150 discount when booking 3D Alignment and Wheel Balancing together.',
              applicableServiceName: '3D Computerized Wheel Alignment',
              originalPrice: 850,
              offerPrice: 699,
              discountPercent: 18,
              startDate: '01 Oct 2026',
              endDate: '31 Oct 2026',
              terms: 'Applicable on cars and compact SUVs.',
              status: ApprovalStatus.approved,
            ),
          ],
        ),
        Workshop(
          id: 'ws_2',
          name: 'SpeedWheel Tyre & Alignment Centre',
          ownerName: 'K. Murugan',
          phone: '',
          email: '',
          address: '120, Cross Cut Road, Gandhipuram',
          locality: 'Gandhipuram',
          city: 'Coimbatore',
          pincode: '641012',
          latitude: 11.0182,
          longitude: 76.9674,
          distanceKm: 2.8,
          rating: 4.8,
          reviewCount: 184,
          startingPrice: 299,
          openingHours: '08:30 AM - 08:30 PM',
          weeklyHolidays: 'Sunday Afternoons',
          about: 'Specialized alignment and balancing center with Bridgestone and MRF tyre distributorship.',
          amenities: ['AC Lounge', 'Card / UPI Accepted', 'Express Bay (30 min)'],
          categories: ['cat_align', 'cat_tyre', 'cat_battery'],
          activeOfferText: 'Free Nitrogen Fill with any 4-wheel alignment',
          services: [
            WorkshopService(id: 's_7', categoryId: 'cat_align', name: '3D Wheel Alignment', description: 'Precise steering centering and tyre angle calibration', durationMinutes: 30, standardPrice: 400, offerPrice: 350),
            WorkshopService(id: 's_8', categoryId: 'cat_tyre', name: 'Tubeless Puncture Repair (Mushroom Patch)', description: 'Permanent vulcanized mushroom plug repair', durationMinutes: 20, standardPrice: 250, offerPrice: 199),
            WorkshopService(id: 's_9', categoryId: 'cat_tyre', name: 'Tyre Rotation & Inspection', description: 'Even tread wear rotation pattern & tread depth analysis', durationMinutes: 25, standardPrice: 200, offerPrice: 150),
          ],
        ),
        Workshop(
          id: 'ws_3',
          name: 'AquaGleam Detailing Studio & Car Spa',
          ownerName: 'V. Karthik',
          phone: '',
          email: '',
          address: '15, DB Road, RS Puram',
          locality: 'RS Puram',
          city: 'Coimbatore',
          pincode: '641002',
          latitude: 11.0089,
          longitude: 76.9511,
          distanceKm: 3.6,
          rating: 4.9,
          reviewCount: 240,
          startingPrice: 499,
          openingHours: '09:00 AM - 08:00 PM',
          weeklyHolidays: 'None',
          about: 'High-end automotive detailing studio specializing in graphene and 9H ceramic coatings.',
          amenities: ['Air Conditioned Lounge', 'Café Bar', 'Free Wi-Fi', 'Dust-Free Studio'],
          categories: ['cat_wash', 'cat_detail'],
          activeOfferText: 'Monsoon Special: 20% OFF on 9H Ceramic Coating',
          services: [
            WorkshopService(id: 's_10', categoryId: 'cat_wash', name: 'Full Exterior Snow Foam Wash', description: 'pH neutral foam wash, microfiber dry, streak-free glass clean', durationMinutes: 45, standardPrice: 599, offerPrice: 499),
            WorkshopService(id: 's_11', categoryId: 'cat_detail', name: 'Deep Interior Steam Sanitization', description: 'Roof upholstery, leather conditioning, AC vent steam sanitization', durationMinutes: 90, standardPrice: 1799, offerPrice: 1499),
            WorkshopService(id: 's_12', categoryId: 'cat_detail', name: '3-Stage Paint Correction & Gloss Wax', description: 'Swirl mark reduction, polymer sealant layer and mirror gloss finish', durationMinutes: 150, standardPrice: 3200, offerPrice: 2699),
          ],
        ),
      ];
}