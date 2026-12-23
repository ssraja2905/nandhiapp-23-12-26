import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/models.dart';
import '../../../repository/nandhi_repository.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../widgets/brand_widgets.dart';
import '../../../widgets/nandhi_dropin_motion.dart';

class AttendanceSubTab extends StatelessWidget {
  final NandhiRepository repo;
  final String workshopId;
  final List<WorkshopEmployee> activeStaff;
  final List<AttendanceRecord> attendance;

  const AttendanceSubTab({
    super.key,
    required this.repo,
    required this.workshopId,
    required this.activeStaff,
    required this.attendance,
  });

  Color _statusColor(AttendanceStatus st) {
    switch (st) {
      case AttendanceStatus.present:
        return NandhiColors.emeraldGreen;
      case AttendanceStatus.late:
        return NandhiColors.accentOrange;
      case AttendanceStatus.halfDay:
        return NandhiColors.primaryBlue;
      case AttendanceStatus.onLeave:
        return const Color(0xFF7C3AED);
      case AttendanceStatus.absent:
        return NandhiColors.errorRed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final today = DateFormat('dd MMM yyyy').format(DateTime.now());
    final nowTime = DateFormat('hh:mm a').format(DateTime.now());

    final todayRecords = attendance.where((a) => a.date == today).toList();
    final presentCount = todayRecords.where((a) => a.status == AttendanceStatus.present).length;
    final lateCount = todayRecords.where((a) => a.status == AttendanceStatus.late).length;
    final halfDayCount = todayRecords.where((a) => a.status == AttendanceStatus.halfDay).length;
    final onLeaveCount = todayRecords.where((a) => a.status == AttendanceStatus.onLeave).length;
    final absentCount = todayRecords.where((a) => a.status == AttendanceStatus.absent).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.fingerprint, color: NandhiColors.primaryBlue, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Attendance Register • $today',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                          ),
                          Text(
                            'Monthly Shift Basis: 26 Working Days • Live Floor Punch Sync',
                            style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    const StatusBadge(text: 'SHIFT ACTIVE', color: NandhiColors.emeraldGreen),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _CountBadge('Present', presentCount, NandhiColors.emeraldGreen)),
                    const SizedBox(width: 6),
                    Expanded(child: _CountBadge('Late', lateCount, NandhiColors.accentOrange)),
                    const SizedBox(width: 6),
                    Expanded(child: _CountBadge('Half Day', halfDayCount, NandhiColors.primaryBlue)),
                    const SizedBox(width: 6),
                    Expanded(child: _CountBadge('On Leave', onLeaveCount, const Color(0xFF7C3AED))),
                    const SizedBox(width: 6),
                    Expanded(child: _CountBadge('Absent', absentCount, NandhiColors.errorRed)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (activeStaff.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No active staff members available for attendance marking.',
                  style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          )
        else
          ...activeStaff.map((emp) {
            final record = todayRecords.where((a) => a.employeeId == emp.id).firstOrNull;
            final isCheckedInOpen = record != null &&
                record.checkOutTime == null &&
                (record.status == AttendanceStatus.present ||
                    record.status == AttendanceStatus.late ||
                    record.status == AttendanceStatus.halfDay);

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${emp.name} (${emp.employeeId})',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${emp.role.displayName} • ${emp.shift}',
                                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                record == null
                                    ? 'Not punched in yet today'
                                    : 'In: ${record.checkInTime}${record.checkOutTime != null ? ' • Out: ${record.checkOutTime}' : ' (On Duty)'}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: record == null ? cs.onSurfaceVariant : _statusColor(record.status),
                                ),
                              ),
                              if (record?.notes != null && record!.notes!.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Note: ${record.notes}',
                                  style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                                ),
                              ],
                            ],
                          ),
                        ),
                        SizedBox(
                          height: 48,
                          child: MotionElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isCheckedInOpen ? NandhiColors.accentOrange : NandhiColors.emeraldGreen,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => repo.toggleAttendanceCheckInOut(emp),
                            icon: Icon(isCheckedInOpen ? Icons.logout : Icons.login, size: 17),
                            label: Text(isCheckedInOpen ? 'Check Out' : 'Check In'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: AttendanceStatus.values.map((st) {
                          final selected = record?.status == st;
                          final c = _statusColor(st);
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: FilterChip(
                              selected: selected,
                              selectedColor: c.withOpacity(0.18),
                              checkmarkColor: c,
                              label: Text(
                                st.displayName,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                  color: selected ? c : null,
                                ),
                              ),
                              onSelected: (_) {
                                repo.markAttendance(
                                  emp.id,
                                  st,
                                  checkIn: st == AttendanceStatus.absent
                                      ? 'Absent'
                                      : (st == AttendanceStatus.onLeave ? 'On Leave' : nowTime),
                                  shift: emp.shift,
                                  notes: st == AttendanceStatus.late
                                      ? 'Late arrival logged'
                                      : (st == AttendanceStatus.halfDay ? 'Half-day duty logged' : null),
                                );
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _CountBadge extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _CountBadge(this.label, this.count, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text('$count', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: color)),
          Text(
            label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
