import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../utils/platform_bridge.dart';
import '../utils/upi_payment.dart';
import './nandhi_dropin_motion.dart';

/// Fallback when a UPI app will not open: shows a QR code (scan it from any UPI app) and the UPI ID to copy.
Future<void> showUpiQrSheet(
  BuildContext context, {
  required String vpa,
  required String payeeName,
  required double amount,
  required String note,
  required String txnRef,
}) {
  final link = 'upi://pay?${UpiPayment.query(
    payeeVpa: vpa,
    payeeName: payeeName,
    amount: amount,
    note: note,
    txnRef: txnRef,
  )}';
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Pay ₹${amount.toStringAsFixed(2)} to $payeeName',
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text(
              'Open GPay, PhonePe, Paytm or any UPI app and scan this QR, or pay to the UPI ID below.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(10),
              child: QrImageView(data: link, version: QrVersions.auto, size: 210),
            ),
            const SizedBox(height: 12),
            SelectableText(vpa, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            MotionOutlinedButton.icon(
              onPressed: () async {
                await PlatformBridge.copyToClipboard(vpa);
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('UPI ID copied')));
                }
              },
              icon: const Icon(Icons.copy, size: 18),
              label: const Text('Copy UPI ID'),
            ),
            const SizedBox(height: 6),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("I've paid / Close")),
          ],
        ),
      ),
    ),
  );
}
