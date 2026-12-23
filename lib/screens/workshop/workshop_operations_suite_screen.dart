import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/permissions_models.dart';
import '../../repository/nandhi_repository.dart';
import '../../theme/nandhi_theme.dart';
import '../../viewmodels/app_viewmodel.dart';
import '../../widgets/brand_widgets.dart';
import 'crm/partner_crm_section.dart';
import 'erp/partner_erp_section.dart';
import 'hrms/partner_hrms_section.dart';
import 'workshop_shop_screen.dart';
import '../../widgets/nandhi_dropin_motion.dart';

class WorkshopOperationsSuiteScreen extends StatefulWidget {
  final String workshopId;

  const WorkshopOperationsSuiteScreen({super.key, required this.workshopId});

  @override
  State<WorkshopOperationsSuiteScreen> createState() => _WorkshopOperationsSuiteScreenState();
}

class _WorkshopOperationsSuiteScreenState extends State<WorkshopOperationsSuiteScreen> {
  int _suiteTab = 0; // 0=CRM Pro, 1=ERP Floor, 2=HRMS, 3=My Shop

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<NandhiRepository>();
    final appVm = context.watch<AppViewModel>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final ws = repo.workshops.where((w) => w.id == widget.workshopId).firstOrNull;
    final canPop = Navigator.canPop(context);

    final isProAuthorized = ws != null && ws.isActive && ws.isProEnabled;
    final isTechnician = WorkshopRolePermissionManager.isTechnicianRole(repo.activeStaffRole);

    final statusPillText = !isProAuthorized
        ? 'PRO LOCKED'
        : (isTechnician ? 'TECH MODE' : 'PRO LIVE');
    final statusPillColor = !isProAuthorized
        ? NandhiColors.accentOrange
        : (isTechnician ? NandhiColors.amberWarning : NandhiColors.emeraldGreen);

    final headerBar = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        children: [
          if (canPop) ...[
            IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
            ),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isTechnician ? 'Technician Floor Workbench' : 'Operations Suite (CRM • ERP • HRMS)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'Sora', fontWeight: FontWeight.w800, fontSize: 14.5),
                ),
                Text(
                  ws?.name ?? 'Workshop Console',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          StatusBadge(text: statusPillText, color: statusPillColor),
          if (canPop) ...[
            const SizedBox(width: 8),
            KotlinThemeToggleButton(
              isDark: isDark,
              onToggle: () => appVm.toggleDarkMode(),
            ),
          ],
        ],
      ),
    );

    Widget body;
    if (!isProAuthorized) {
      body = Column(
        children: [
          headerBar,
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: const Color(0xFFD97706).withOpacity(0.5)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: const BoxDecoration(color: Color(0xFFFEF3C7), shape: BoxShape.circle),
                          child: const Icon(Icons.workspace_premium, color: Color(0xFFD97706), size: 32),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Nandhi PRO Version Required',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          ws?.isActive == false
                              ? 'Your workshop account is inactive. Contact Platform Admin to reactivate your account and enable PRO features.'
                              : 'CRM Pro, ERP Floor, HRMS & My Shop are exclusive to PRO Version Workshop Partners. Ask Platform Admin to enable PRO Version Access for "${ws?.name ?? 'your workshop'}" inside Admin -> Workshops.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 13, height: 1.4),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('PRO Suite Includes:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                              SizedBox(height: 6),
                              Text('• CRM Pro: Customers 360, Leads Pipeline, Reminders & NPS Feedback', style: TextStyle(fontSize: 12)),
                              Text('• ERP Floor: Bays, Job Cards, Inventory, Suppliers & GRN, Expenses & P/L Reports', style: TextStyle(fontSize: 12)),
                              Text('• HRMS: Staff Directory, Attendance Register, Productivity & Leave Approvals', style: TextStyle(fontSize: 12)),
                              Text('• My Shop: Sell products directly to customers (with Admin Shop authorization)', style: TextStyle(fontSize: 12)),
                            ],
                          ),
                        ),
                        if (canPop) ...[
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 48,
                            width: double.infinity,
                            child: MotionOutlinedButton.icon(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.arrow_back, size: 18),
                              label: const Text('Go Back'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    } else if (isTechnician) {
      body = Column(
        children: [
          headerBar,
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: const Color(0xFF1E293B),
            child: const Row(
              children: [
                Icon(Icons.build_circle, size: 17, color: NandhiColors.amberWarning),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Technician Workbench Mode — CRM, Financials, HRMS & Shop tabs are locked for this role.',
                    style: TextStyle(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: PartnerErpSection(
              workshopId: widget.workshopId,
              onNavigateToCrmReminders: () {},
            ),
          ),
        ],
      );
    } else {
      final suiteTabs = <({String label, IconData icon})>[
        (label: 'CRM Pro', icon: Icons.people_alt_outlined),
        (label: 'ERP Floor', icon: Icons.precision_manufacturing_outlined),
        (label: 'HRMS', icon: Icons.badge_outlined),
        (label: 'My Shop', icon: Icons.storefront_outlined),
      ];
      final safeTab = _suiteTab.clamp(0, suiteTabs.length - 1);

      body = Column(
        children: [
          headerBar,
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: cs.surface,
              border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(suiteTabs.length, (i) {
                  final tab = suiteTabs[i];
                  final selected = safeTab == i;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: Icon(
                        tab.icon,
                        size: 16,
                        color: selected ? NandhiColors.primaryBlue : cs.onSurfaceVariant,
                      ),
                      label: Text(
                        tab.label,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                          color: selected ? NandhiColors.primaryBlue : null,
                        ),
                      ),
                      selected: selected,
                      selectedColor: NandhiColors.primaryBlueSoft,
                      onSelected: (_) => setState(() => _suiteTab = i),
                    ),
                  );
                }),
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: safeTab,
              children: [
                PartnerCrmSection(workshopId: widget.workshopId),
                PartnerErpSection(
                  workshopId: widget.workshopId,
                  onNavigateToCrmReminders: () => setState(() => _suiteTab = 0),
                ),
                PartnerHrmsSection(workshopId: widget.workshopId),
                WorkshopShopScreen(workshopId: widget.workshopId),
              ],
            ),
          ),
        ],
      );
    }

    if (canPop) {
      return Scaffold(
        body: SafeArea(child: body),
      );
    }
    return body;
  }
}
