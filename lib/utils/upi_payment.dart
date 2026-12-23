/// Helpers for building universal NPCI-compliant UPI payment links.
///
/// Uses clean standard UPI parameters (`pa`, `pn`, `am`, `cu`, `tn`) without
/// unsigned merchant-only fields (`mc`, `tr`), keeping `@` literal in `pa`
/// and `%20` for spaces so PhonePe, GPay, Paytm, and BHIM parse reliably.
class UpiPayment {
  static final RegExp _vpaPattern = RegExp(r'^[a-zA-Z0-9.\-_]{2,256}@[a-zA-Z]{2,64}$');

  /// Merchant category code constant preserved for compatibility.
  static const String autoServiceMcc = '7538';

  /// True when [vpa] looks like a real UPI ID (name@bank).
  static bool isValidVpa(String? vpa) {
    final v = (vpa ?? '').trim();
    return v.isNotEmpty && _vpaPattern.hasMatch(v);
  }

  static String _clean(String input, {required String allowed, required int max, required String fallback}) {
    final cleaned = input.replaceAll(RegExp('[^$allowed]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    final cut = cleaned.length > max ? cleaned.substring(0, max).trim() : cleaned;
    return cut.isEmpty ? fallback : cut;
  }

  /// Query string of a `upi://pay` link (`pa`, `pn`, `am`, `cu`, `tn`) with literal `@` in `pa`.
  static String query({
    required String payeeVpa,
    required String payeeName,
    required double amount,
    required String note,
    String txnRef = '',
    String? merchantCode,
  }) {
    final name = _clean(payeeName, allowed: 'A-Za-z0-9 ', max: 40, fallback: 'NandhiApp');
    final tn = _clean(note, allowed: 'A-Za-z0-9 ', max: 40, fallback: 'NandhiApp Payment');
    final formattedAmount = amount.toStringAsFixed(2);
    return 'pa=${payeeVpa.trim()}'
        '&pn=${Uri.encodeComponent(name)}'
        '&am=$formattedAmount'
        '&cu=INR'
        '&tn=${Uri.encodeComponent(tn)}';
  }
}
