import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../widgets/brand_widgets.dart';
import '../../../widgets/nandhi_dropin_motion.dart';

class ReassignJobCardsDialog extends StatefulWidget {
  final WorkshopEmployee employee;
  final List<JobCard> openJobs;
  final List<WorkshopEmployee> activeStaff;
  final void Function(String? reassignToEmployeeId) onConfirmReassignmentAndDeactivate;

  const ReassignJobCardsDialog({
    super.key,
    required this.employee,
    required this.openJobs,
    required this.activeStaff,
    required this.onConfirmReassignmentAndDeactivate,
  });

  @override
  State<ReassignJobCardsDialog> createState() => _ReassignJobCardsDialogState();
}

class _ReassignJobCardsDialogState extends State<ReassignJobCardsDialog> {
  late String? _selectedColleagueId;

  List<WorkshopEmployee> get _candidates => widget.activeStaff
      .where((e) => e.id != widget.employee.id && e.isActive)
      .toList();

  @override
  void initState() {
    super.initState();
    _selectedColleagueId = _candidates.isNotEmpty ? _candidates.first.id : null;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final candidates = _candidates;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.assignment_ind_outlined, color: NandhiColors.accentOrange),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Reassign Open Job Cards (${widget.openJobs.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: NandhiColors.warningAmberBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: NandhiColors.amberWarning.withOpacity(0.5)),
                ),
                child: Text(
                  '${widget.employee.name} (${widget.employee.employeeId}) currently holds ${widget.openJobs.length} open floor job card(s). Reassign them to an active colleague before deactivating.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF92400E),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Open Job Cards Affected:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              ...widget.openJobs.map(
                (jc) => Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${jc.jobCardNumber} • ${jc.vehicleRegNumber}',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                            ),
                            Text(
                              '${jc.vehicleMakeModel} • ${jc.customerName}',
                              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(text: jc.stage.displayName, color: NandhiColors.primaryBlue),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Reassign To Active Staff Member:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              if (candidates.isEmpty)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: NandhiColors.errorRedBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'No other active staff found. Job cards will stay unassigned until another technician is active.',
                    style: TextStyle(fontSize: 12, color: NandhiColors.errorRed, fontWeight: FontWeight.w600),
                  ),
                )
              else
                ...candidates.map((c) {
                  final selected = _selectedColleagueId == c.id;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _selectedColleagueId = c.id),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected
                              ? NandhiColors.primaryBlueSoft
                              : cs.surfaceContainerHighest.withOpacity(0.35),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected ? NandhiColors.primaryBlue : Theme.of(context).dividerColor,
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selected ? Icons.radio_button_checked : Icons.radio_button_off,
                              size: 18,
                              color: selected ? NandhiColors.primaryBlue : cs.onSurfaceVariant,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${c.name} (${c.employeeId})',
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                  ),
                                  Text(
                                    '${c.role.displayName} • ${c.shift}',
                                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        MotionElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: NandhiColors.accentOrange,
            foregroundColor: Colors.white,
          ),
          icon: const Icon(Icons.swap_horiz, size: 18),
          label: Text(candidates.isEmpty ? 'Deactivate Anyway' : 'Reassign & Deactivate'),
          onPressed: () {
            Navigator.pop(context);
            widget.onConfirmReassignmentAndDeactivate(_selectedColleagueId);
          },
        ),
      ],
    );
  }
}
