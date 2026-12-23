import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../models/permissions_models.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../widgets/brand_widgets.dart';
import 'productivity_info_sheet_dialog.dart';

class ProductivitySubTab extends StatelessWidget {
  final List<WorkshopEmployee> staff;

  const ProductivitySubTab({
    super.key,
    required this.staff,
  });

  bool _isFloorTechOrHelper(EmployeeRole role) {
    return WorkshopRolePermissionManager.isTechnicianRole(role) ||
        role == EmployeeRole.helper ||
        role == EmployeeRole.detailerWasher;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final techStaff = staff.where((e) => e.isActive && _isFloorTechOrHelper(e.role)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Technician Productivity & Turnaround',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
            ),
            IconButton(
              tooltip: 'Productivity KPI Formulas & Fair Labor Policy',
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (_) => const ProductivityInfoSheetDialog(),
                );
              },
              icon: const Icon(Icons.help_outline, color: NandhiColors.primaryBlue),
            ),
          ],
        ),
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: NandhiColors.primaryBlueSoft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: NandhiColors.primaryBlue.withOpacity(0.3)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.verified_user_outlined, size: 18, color: NandhiColors.primaryBlue),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Advisory Coaching Metrics Only (No Automated Penalties) — Used to recognize excellence, spot diagnostic bottlenecks, and balance bay workloads.',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: NandhiColors.primaryBlueDark,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (techStaff.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No active technicians or bay helpers registered yet.',
                  style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          )
        else
          ...techStaff.map((emp) {
            final eff = (emp.efficiencyScore / 100.0).clamp(0.0, 1.0);
            final effColor = emp.efficiencyScore >= 90
                ? NandhiColors.emeraldGreen
                : (emp.efficiencyScore >= 75 ? NandhiColors.primaryBlue : NandhiColors.accentOrange);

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
                                emp.name,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                              ),
                              Text(
                                '${emp.role.displayName} • ${emp.currentBay ?? 'General Bay Floor'}',
                                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(
                          text: '${emp.jobsCompletedThisMonth} Jobs Done',
                          color: NandhiColors.primaryBlue,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _ProdKpiTile(
                            label: 'Avg Time / Job',
                            value: '${emp.averageTimePerJobHours.toStringAsFixed(1)} hrs',
                            color: NandhiColors.accentOrange,
                            cs: cs,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _ProdKpiTile(
                            label: 'Customer Rating',
                            value: '${emp.customerRating.toStringAsFixed(1)} ★',
                            color: NandhiColors.emeraldGreen,
                            cs: cs,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _ProdKpiTile(
                            label: 'Rework / Returns',
                            value: '${emp.reworkCount}',
                            color: emp.reworkCount == 0 ? NandhiColors.emeraldGreen : NandhiColors.errorRed,
                            cs: cs,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _ProdKpiTile(
                            label: 'Efficiency',
                            value: '${emp.efficiencyScore}%',
                            color: effColor,
                            cs: cs,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Technical Efficiency Index',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant),
                        ),
                        Text(
                          '${emp.efficiencyScore}%',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: effColor),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: eff,
                        minHeight: 7,
                        backgroundColor: cs.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(effColor),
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

class _ProdKpiTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final ColorScheme cs;
  const _ProdKpiTile({required this.label, required this.value, required this.color, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.45),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}
