import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../models/permissions_models.dart';
import '../../../repository/nandhi_repository.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../widgets/brand_widgets.dart';
import '../../../widgets/nandhi_dropin_motion.dart';

class LeavesSubTab extends StatefulWidget {
  final NandhiRepository repo;
  final List<WorkshopEmployee> activeStaff;
  final List<LeaveApplication> leaves;
  final VoidCallback onApplyLeaveClick;

  const LeavesSubTab({
    super.key,
    required this.repo,
    required this.activeStaff,
    required this.leaves,
    required this.onApplyLeaveClick,
  });

  @override
  State<LeavesSubTab> createState() => _LeavesSubTabState();
}

class _LeavesSubTabState extends State<LeavesSubTab> {
  Future<void> _showReviewDialog(LeaveApplication lv, bool approve) async {
    final noteCtrl = TextEditingController(
      text: approve ? 'Approved by Floor Leadership' : 'Declined due to bay coverage demand',
    );
    final reviewer = widget.repo.activeStaffRole.displayName;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          approve ? 'Approve Leave Request' : 'Reject Leave Request',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${lv.employeeName} • ${lv.leaveType}',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
              const SizedBox(height: 3),
              Text('${lv.startDate} to ${lv.endDate}', style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 6),
              Text('Reason: ${lv.reason}', style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Manager Review Note',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          MotionElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: approve ? NandhiColors.emeraldGreen : NandhiColors.errorRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              widget.repo.reviewLeaveApplicationWithDetails(
                lv.id,
                status: approve ? ApprovalStatus.approved : ApprovalStatus.rejected,
                reviewedBy: reviewer,
                reviewReason: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
              );
              Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      approve
                          ? 'Leave approved for ${lv.employeeName}'
                          : 'Leave rejected for ${lv.employeeName}',
                    ),
                  ),
                );
              }
            },
            child: Text(approve ? 'Confirm Approval' : 'Confirm Rejection'),
          ),
        ],
      ),
    );
    noteCtrl.dispose();
  }

  Color _approvalColor(ApprovalStatus status) {
    switch (status) {
      case ApprovalStatus.approved:
        return NandhiColors.emeraldGreen;
      case ApprovalStatus.rejected:
        return NandhiColors.errorRed;
      case ApprovalStatus.pending:
        return NandhiColors.accentOrange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final canApprove = WorkshopRolePermissionManager.canApproveLeaves(widget.repo.activeStaffRole);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Leave Management & Approvals',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
            ),
            SizedBox(
              height: 48,
              child: MotionElevatedButton.icon(
                onPressed: widget.onApplyLeaveClick,
                icon: const Icon(Icons.event_available, size: 17),
                label: const Text('Apply Leave'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Active Staff Annual Leave Balances (18 Days Quota)',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                const SizedBox(height: 8),
                if (widget.activeStaff.isEmpty)
                  Text('No active staff available.', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: widget.activeStaff.map((emp) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Theme.of(context).dividerColor),
                        ),
                        child: Text(
                          '${emp.name}: ${emp.leaveBalance}/18 days',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (widget.leaves.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No leave applications submitted yet.',
                  style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          )
        else
          ...widget.leaves.map((lv) {
            final stColor = _approvalColor(lv.status);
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
                                '${lv.employeeName} • ${lv.leaveType}',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${lv.startDate} to ${lv.endDate} • Balance: ${lv.leaveBalanceRemaining} days',
                                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(text: lv.status.display, color: stColor),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('Reason: ${lv.reason}', style: const TextStyle(fontSize: 12.5)),
                    if (lv.reviewedBy != null || (lv.reviewReason?.isNotEmpty ?? false)) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: stColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Reviewed by ${lv.reviewedBy ?? 'Manager'}${lv.reviewReason != null ? ' • ${lv.reviewReason}' : ''}',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: stColor),
                        ),
                      ),
                    ],
                    if (lv.status == ApprovalStatus.pending && canApprove) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: MotionOutlinedButton.icon(
                                style: OutlinedButton.styleFrom(foregroundColor: NandhiColors.errorRed),
                                onPressed: () => _showReviewDialog(lv, false),
                                icon: const Icon(Icons.close, size: 17),
                                label: const Text('Reject'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SizedBox(
                              height: 48,
                              child: MotionElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: NandhiColors.emeraldGreen,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () => _showReviewDialog(lv, true),
                                icon: const Icon(Icons.check, size: 17),
                                label: const Text('Approve Leave'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
