import 'dart:async';

import 'package:razorpay_flutter/razorpay_flutter.dart';

import 'cloud_firestore_service.dart';

/// Outcome of a Razorpay payment that was created AND verified by the backend.
class OnlinePaymentResult {
  final bool success;
  final String message;
  final String paymentId;
  final String orderId;
  final bool newlyProcessed;
  final double? newBalance;
  final double? creditedAmount;
  final String shopOrderId;

  const OnlinePaymentResult({
    required this.success,
    this.message = '',
    this.paymentId = '',
    this.orderId = '',
    this.newlyProcessed = true,
    this.newBalance,
    this.creditedAmount,
    this.shopOrderId = '',
  });

  const OnlinePaymentResult.failure(String msg)
      : success = false,
        message = msg,
        paymentId = '',
        orderId = '',
        newlyProcessed = false,
        newBalance = null,
        creditedAmount = null,
        shopOrderId = '';
}

/// Real online payments (UPI / GPay / PhonePe / cards / netbanking) through Razorpay.
///
/// Why not a raw `upi://pay` deep link: it carries no merchant code or signature, so Google Pay /
/// PhonePe accept the PIN and then decline the payment. Razorpay creates a registered-merchant UPI
/// intent, and every payment is confirmed on the server by checking its signature.
class OnlinePaymentService {
  OnlinePaymentService._();

  static final CloudFirestoreService _cloud = CloudFirestoreService.instance;

  /// Pay for an existing booking (the booking must already be saved to the cloud).
  static Future<OnlinePaymentResult> payBooking({
    required String bookingId,
    required int amountRupees,
    required String name,
    required String phone,
    String email = '',
    bool preferUpi = true,
  }) {
    return _run(
      createData: {'amount': amountRupees, 'bookingId': bookingId},
      description: 'Booking payment',
      name: name,
      phone: phone,
      email: email,
      preferUpi: preferUpi,
      verifyFunction: 'verifyRazorpayPaymentSignature',
      verifyData: (orderId, paymentId, signature) => {
        'bookingId': bookingId,
        'orderId': orderId,
        'paymentId': paymentId,
        'signature': signature,
      },
    );
  }

  /// Server-authoritative shop checkout (same flow as the Kotlin app):
  /// `createShopOrder` prices the cart and reserves stock on the server -> Razorpay ->
  /// `verifyShopPayment` confirms the signature. The order is read back from the cloud afterwards.
  static Future<OnlinePaymentResult> checkoutShopOrder({
    required Map<String, dynamic> payload,
    required String name,
    required String phone,
    String email = '',
    bool preferUpi = false,
  }) async {
    final created = await _cloud.callCloudFunctionDetailed('createShopOrder', data: payload);
    final d = created.data ?? const <String, dynamic>{};
    final shopOrderId = d['shopOrderId']?.toString() ?? '';
    final orderId = d['razorpayOrderId']?.toString() ?? '';
    final keyId = d['keyId']?.toString() ?? '';
    final amount = (d['amount'] as num?)?.toDouble() ?? 0;
    if (!created.success || shopOrderId.isEmpty || orderId.isEmpty || !keyId.startsWith('rzp_') || amount <= 0) {
      return OnlinePaymentResult.failure(
        created.error ?? 'Could not start the payment. Please try again.',
      );
    }

    final paid = await _openCheckout(
      keyId: keyId,
      orderId: orderId,
      amountRupees: amount,
      name: name,
      description: 'NandhiApp Store order ${d['orderNumber'] ?? ''}'.trim(),
      phone: phone,
      email: email,
      preferUpi: preferUpi,
    );
    if (!paid.success) return paid;

    final verified = await _cloud.callCloudFunctionDetailed('verifyShopPayment', data: {
      'shopOrderId': shopOrderId,
      'orderId': orderId,
      'paymentId': paid.paymentId,
      'signature': paid.message,
    });
    if (!verified.success) {
      return OnlinePaymentResult.failure(
        'Payment received (Ref: ${paid.paymentId}) but could not be verified yet. '
        'Your order is saved; please check My Orders or contact support. ${verified.error ?? ''}'.trim(),
      );
    }
    return OnlinePaymentResult(
      success: true,
      paymentId: paid.paymentId,
      orderId: orderId,
      shopOrderId: shopOrderId,
    );
  }

  /// Wallet recharge. Credit the wallet ONLY when [OnlinePaymentResult.newlyProcessed] is true.
  static Future<OnlinePaymentResult> topUpWallet({
    required int amountRupees,
    required String name,
    required String phone,
    String email = '',
    bool preferUpi = true,
  }) {
    return _run(
      createData: {'amount': amountRupees, 'purpose': 'WALLET_TOPUP'},
      description: 'Wallet top-up',
      name: name,
      phone: phone,
      email: email,
      preferUpi: preferUpi,
      verifyFunction: 'verifyWalletTopUp',
      verifyData: (orderId, paymentId, signature) => {
        'orderId': orderId,
        'paymentId': paymentId,
        'signature': signature,
      },
    );
  }

  static Future<OnlinePaymentResult> _run({
    required Map<String, dynamic> createData,
    required String description,
    required String name,
    required String phone,
    required String email,
    required bool preferUpi,
    required String verifyFunction,
    required Map<String, dynamic> Function(String orderId, String paymentId, String signature) verifyData,
  }) async {
    // 1. The server creates the Razorpay order (authoritative amount, merchant key).
    final created = await _cloud.callCloudFunctionDetailed('createPaymentOrder', data: createData);
    final orderId = created.data?['orderId']?.toString().trim() ?? '';
    final keyId = created.data?['keyId']?.toString().trim() ?? '';
    if (!created.success || orderId.isEmpty || !keyId.startsWith('rzp_')) {
      return OnlinePaymentResult.failure(
        created.error ?? 'Online payments are not available right now. Please try again later.',
      );
    }
    final amountRupees = (createData['amount'] as num).toDouble();

    // 2. Razorpay checkout (UPI apps / cards / netbanking).
    final paid = await _openCheckout(
      keyId: keyId,
      orderId: orderId,
      amountRupees: amountRupees,
      name: name,
      description: description,
      phone: phone,
      email: email,
      preferUpi: preferUpi,
    );
    if (!paid.success) return paid;

    // 3. The server verifies the signature. Only then is the payment treated as real.
    final verified = await _cloud.callCloudFunctionDetailed(
      verifyFunction,
      data: verifyData(orderId, paid.paymentId, paid.message),
    );
    if (!verified.success) {
      return OnlinePaymentResult.failure(
        'Payment received (Ref: ${paid.paymentId}) but could not be verified yet. '
        'Please contact support if it is not confirmed shortly. ${verified.error ?? ''}'.trim(),
      );
    }
    final newly = verified.data?['newlyProcessed'];
    return OnlinePaymentResult(
      success: true,
      paymentId: paid.paymentId,
      orderId: orderId,
      newlyProcessed: newly is bool ? newly : true,
      newBalance: (verified.data?['newBalance'] as num?)?.toDouble(),
      creditedAmount: (verified.data?['amount'] as num?)?.toDouble(),
    );
  }

  // `message` carries the signature on success (kept private to this file).
  static Future<OnlinePaymentResult> _openCheckout({
    required String keyId,
    required String orderId,
    required double amountRupees,
    required String name,
    required String description,
    required String phone,
    required String email,
    required bool preferUpi,
  }) {
    final completer = Completer<OnlinePaymentResult>();
    final rzp = Razorpay();

    void finish(OnlinePaymentResult r) {
      if (!completer.isCompleted) completer.complete(r);
      rzp.clear();
    }

    rzp.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse r) {
      finish(OnlinePaymentResult(
        success: true,
        paymentId: r.paymentId ?? '',
        message: r.signature ?? '',
        orderId: r.orderId ?? orderId,
      ));
    });
    rzp.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) {
      finish(OnlinePaymentResult.failure(r.message ?? 'Payment was cancelled or failed. No money was taken.'));
    });
    rzp.on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse r) {
      finish(const OnlinePaymentResult.failure('Please choose UPI, card or netbanking.'));
    });

    try {
      rzp.open({
        'key': keyId,
        'order_id': orderId,
        'amount': (amountRupees * 100).round(),
        'currency': 'INR',
        'name': 'NandhiApp',
        'description': description,
        'prefill': {
          'contact': phone,
          'email': email,
          'name': name,
          if (preferUpi) 'method': 'upi',
        },
        'theme': {'color': '#C62828'},
      });
    } catch (e) {
      finish(OnlinePaymentResult.failure('Could not open the payment screen: $e'));
    }
    return completer.future;
  }
}
