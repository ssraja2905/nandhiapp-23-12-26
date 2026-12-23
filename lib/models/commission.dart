import 'package:intl/intl.dart';

import 'models.dart';

/// One week of commission owed by a workshop to NandhiApp.
class CommissionWeek {
  final DateTime weekStart; // Monday
  final int jobs;
  final int serviceValue; // taxable service value (invoice total minus GST)
  final int commission;
  final int gstOnCommission;

  const CommissionWeek({
    required this.weekStart,
    required this.jobs,
    required this.serviceValue,
    required this.commission,
    required this.gstOnCommission,
  });

  int get totalDue => commission + gstOnCommission;

  String get label {
    final end = weekStart.add(const Duration(days: 6));
    final f = DateFormat('dd MMM');
    return '${f.format(weekStart)} - ${f.format(end)}';
  }
}

/// Commission statement for one workshop (Model 2: customers pay the workshop directly,
/// NandhiApp bills commission on jobs that have a NandhiApp invoice / e-bill).
class CommissionStatement {
  static const int ratePercent = 10;
  static const int gstPercent = 18;

  final List<CommissionWeek> weeks; // newest first

  const CommissionStatement(this.weeks);

  int get totalJobs => weeks.fold(0, (a, w) => a + w.jobs);
  int get totalServiceValue => weeks.fold(0, (a, w) => a + w.serviceValue);
  int get totalCommission => weeks.fold(0, (a, w) => a + w.commission);
  int get totalGst => weeks.fold(0, (a, w) => a + w.gstOnCommission);
  int get totalDue => totalCommission + totalGst;

  static bool _isBillable(Booking b) =>
      b.invoice != null &&
      (b.status == BookingStatus.delivered ||
          b.status == BookingStatus.serviceCompleted ||
          b.status == BookingStatus.readyForPickup);

  static DateTime _parseInvoiceDate(String raw) {
    try {
      return DateFormat('dd MMM yyyy').parse(raw.trim());
    } catch (_) {
      return DateTime.now();
    }
  }

  static CommissionStatement forWorkshop(Iterable<Booking> bookings, String workshopId) {
    final byWeek = <DateTime, List<int>>{}; // monday -> [jobs, serviceValue]
    for (final b in bookings) {
      if (b.workshopId != workshopId || !_isBillable(b)) continue;
      final inv = b.invoice!;
      final base = (inv.grandTotal - inv.gstAmount).clamp(0, 1 << 30).toInt();
      final d = _parseInvoiceDate(inv.date);
      final monday = DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));
      final cur = byWeek.putIfAbsent(monday, () => [0, 0]);
      cur[0] += 1;
      cur[1] += base;
    }
    final weeks = byWeek.entries.map((e) {
      final commission = (e.value[1] * ratePercent / 100).round();
      final gst = (commission * gstPercent / 100).round();
      return CommissionWeek(
        weekStart: e.key,
        jobs: e.value[0],
        serviceValue: e.value[1],
        commission: commission,
        gstOnCommission: gst,
      );
    }).toList()
      ..sort((a, b) => b.weekStart.compareTo(a.weekStart));
    return CommissionStatement(weeks);
  }

  /// Plain-text statement that can be copied or shared.
  String asText(String workshopName) {
    final b = StringBuffer()
      ..writeln('NandhiApp commission statement - $workshopName')
      ..writeln('Rate: $ratePercent% of service value + $gstPercent% GST on commission')
      ..writeln('');
    for (final w in weeks) {
      b.writeln('${w.label}: ${w.jobs} job(s), service Rs ${w.serviceValue}, '
          'commission Rs ${w.commission} + GST Rs ${w.gstOnCommission} = Rs ${w.totalDue}');
    }
    b
      ..writeln('')
      ..writeln('TOTAL DUE: Rs $totalDue');
    return b.toString();
  }
}
