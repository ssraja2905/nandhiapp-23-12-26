import 'package:flutter/material.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../widgets/nandhi_dropin_motion.dart';

class ProductivityInfoSheetDialog extends StatelessWidget {
  const ProductivityInfoSheetDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.analytics_outlined, color: NandhiColors.primaryBlue),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Productivity KPIs & Fair Labor Policy',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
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
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: NandhiColors.warningAmberBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: NandhiColors.amberWarning.withOpacity(0.55)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.gpp_good_outlined, size: 18, color: Color(0xFF92400E)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Fair Labor Policy: All technician KPIs are strictly advisory coaching & resource-allocation metrics. No automated salary deductions or punitive actions are permitted.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF92400E),
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _KpiFormulaCard(
                title: '1. Jobs Completed (Monthly)',
                formula: 'Count of Ready / Delivered Job Cards assigned to the technician in the active cycle.',
                purpose: 'Measures workload throughput & helps balance bay allocation fairly.',
                color: NandhiColors.primaryBlue,
                cs: cs,
              ),
              _KpiFormulaCard(
                title: '2. Average Time per Job (hrs)',
                formula: 'Total Bay Active Hours ÷ Completed Job Cards for the technician.',
                purpose: 'Identifies complex diagnostic bottlenecks or missing special tools.',
                color: NandhiColors.accentOrange,
                cs: cs,
              ),
              _KpiFormulaCard(
                title: '3. Customer Feedback Rating (★)',
                formula: 'Weighted average of post-delivery NPS & 5-star customer ratings linked to their job cards.',
                purpose: 'Recognizes high-quality workmanship & customer satisfaction.',
                color: NandhiColors.emeraldGreen,
                cs: cs,
              ),
              _KpiFormulaCard(
                title: '4. Rework & Bay Return Count',
                formula: 'Job cards flagged for repeat quality rework or post-QC return within 7 days.',
                purpose: 'Pinpoints targeted technical training & mentoring needs.',
                color: NandhiColors.errorRed,
                cs: cs,
              ),
              _KpiFormulaCard(
                title: '5. Efficiency Benchmark Index (%)',
                formula: '(Standard Book Hours ÷ Actual Clocked Hours) × 100%, capped cleanly for quality parity.',
                purpose: 'Supports fair incentive & recognition decisions by workshop leadership.',
                color: NandhiColors.primaryBlueDark,
                cs: cs,
              ),
            ],
          ),
        ),
      ),
      actions: [
        MotionElevatedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Got It'),
        ),
      ],
    );
  }
}

class _KpiFormulaCard extends StatelessWidget {
  final String title;
  final String formula;
  final String purpose;
  final Color color;
  final ColorScheme cs;

  const _KpiFormulaCard({
    required this.title,
    required this.formula,
    required this.purpose,
    required this.color,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.45),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: color)),
          const SizedBox(height: 3),
          Text('Formula: $formula', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text('Purpose: $purpose', style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}
