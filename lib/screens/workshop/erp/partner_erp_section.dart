import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/models.dart';
import '../../../models/permissions_models.dart';
import '../../../repository/nandhi_repository.dart';
import '../../../theme/nandhi_theme.dart';
import '../hrms/staff_role_switcher_bar.dart';
import 'create_job_card_dialog.dart';
import 'expenses_subtab.dart';
import 'inventory_subtab.dart';
import 'job_cards_subtab.dart';
import 'operations_dashboard_subtab.dart';
import 'reports_subtab.dart';
import 'service_bays_subtab.dart';
import 'suppliers_subtab.dart';

class PartnerErpSection extends StatefulWidget {
  final String workshopId;
  final VoidCallback onNavigateToCrmReminders;

  const PartnerErpSection({
    super.key,
    required this.workshopId,
    required this.onNavigateToCrmReminders,
  });

  @override
  State<PartnerErpSection> createState() => _PartnerErpSectionState();
}

class _PartnerErpSectionState extends State<PartnerErpSection> {
  int _erpSubTab = 0; // 0: Dashboard, 1: Bays, 2: Inventory, 3: Job Cards, 4: Suppliers, 5: Expenses, 6: Reports
  bool _lastIsTechnician = false;

  void _openCreateJobCard(
    NandhiRepository repo, {
    required List<WorkshopBay> bays,
    required List<WorkshopEmployee> employees,
    required List<WorkshopCustomer> customers,
    required List<Booking> bookings,
    required List<JobCard> jobCards,
  }) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CreateJobCardDialog(
        workshopId: widget.workshopId,
        bays: bays,
        employees: employees,
        customers: customers,
        bookings: bookings,
        jobCards: jobCards,
        onSave: (jc) {
          repo.createJobCard(jc);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Created ${jc.jobCardNumber} for ${jc.customerName}')),
          );
        },
      ),
    );
  }

  Widget _erpKpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Theme.of(context).dividerColor),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Icon(icon, size: 15, color: color),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<NandhiRepository>();
    final wid = widget.workshopId;
    final workshop = repo.workshops.where((w) => w.id == wid).firstOrNull;
    final bays = repo.workshopBays.where((b) => b.workshopId == wid).toList();
    final inventory = repo.inventoryItems.where((i) => i.workshopId == wid).toList();
    final jobCards = repo.jobCards.where((j) => j.workshopId == wid).toList();
    final suppliers = repo.suppliers.where((s) => s.workshopId == wid).toList();
    final purchaseOrders = repo.purchaseOrders.where((p) => p.workshopId == wid).toList();
    final goodsReceipts = repo.goodsReceipts.where((g) => g.workshopId == wid).toList();
    final supplierPayments = repo.supplierPayments.where((p) => p.workshopId == wid).toList();
    final expenses = repo.workshopExpenses.where((e) => e.workshopId == wid).toList();
    final employees = repo.workshopEmployees.where((e) => e.workshopId == wid).toList();
    final customers = repo.workshopCustomers.where((c) => c.workshopId == wid).toList();
    final bookings = repo.bookings.where((b) => b.workshopId == wid).toList();
    final stockMovements = repo.stockMovements.where((m) => m.workshopId == wid).toList();
    final inquiries = repo.customerLeads.where((l) => l.workshopId == wid).toList();
    final reminders = repo.reminderLeads.where((r) => r.workshopId == wid).toList();

    final isTechnician = WorkshopRolePermissionManager.isTechnicianRole(repo.activeStaffRole);
    if (isTechnician != _lastIsTechnician) {
      _lastIsTechnician = isTechnician;
      _erpSubTab = isTechnician ? 1 : 0;
    }

    final currentEmployee = employees.where((e) => e.id == repo.activeEmployeeId).firstOrNull ??
        employees.where((e) => e.role == repo.activeStaffRole).firstOrNull;

    final effectiveJobCards = (isTechnician && currentEmployee != null)
        ? jobCards.where((jc) {
            return jc.technicianId == currentEmployee.id ||
                jc.assignedTechnician.toLowerCase() == currentEmployee.name.toLowerCase();
          }).toList()
        : jobCards;

    final unlinkedActiveBookings = bookings.where((b) {
      return b.status != BookingStatus.delivered &&
          b.status != BookingStatus.cancelled &&
          !jobCards.any((jc) =>
              jc.bookingId == b.id ||
              jc.id == b.jobCardId ||
              (b.vehicle.regNumber.isNotEmpty &&
                  jc.vehicleRegNumber.toLowerCase() == b.vehicle.regNumber.toLowerCase() &&
                  jc.stage.isActiveFloorStage));
    }).toList();

    final lowStockCount = inventory.where((i) => i.isLowStock).length;
    final activeBaysCount = bays.where((b) => b.isEffectivelyOccupied(jobCards)).length;
    final activeJobsCount = effectiveJobCards
            .where((jc) => jc.stage != JobCardStage.closed && jc.stage != JobCardStage.cancelled)
            .length +
        (isTechnician ? 0 : unlinkedActiveBookings.length);
    final totalExpensesToday = expenses.fold<int>(0, (s, e) => s + e.amount);

    final safeTabIndex = isTechnician ? _erpSubTab.clamp(0, 2) : _erpSubTab.clamp(0, 6);
    final effectiveSubTab = isTechnician
        ? (safeTabIndex == 0 ? 1 : (safeTabIndex == 1 ? 3 : 2))
        : safeTabIndex;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StaffRoleSwitcherBar(repo: repo, workshopId: wid),

          if (isTechnician)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF0369A1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.build, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Technician Workspace • ${currentEmployee?.name ?? "Mechanic"}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5),
                        ),
                        Text(
                          'Showing ${effectiveJobCards.length} assigned job cards & parts requisition.',
                          style: const TextStyle(color: Color(0xFFE0F2FE), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // 4 ERP KPI Cards
          Row(
            children: [
              _erpKpiCard(
                title: 'Active Bays',
                value: '$activeBaysCount / ${bays.length}',
                icon: Icons.garage_outlined,
                color: NandhiColors.primaryBlue,
              ),
              const SizedBox(width: 6),
              _erpKpiCard(
                title: isTechnician ? 'My Jobs' : 'Live Jobs',
                value: '$activeJobsCount Live',
                icon: Icons.receipt_long_outlined,
                color: NandhiColors.nandhiRed,
              ),
              const SizedBox(width: 6),
              _erpKpiCard(
                title: 'Low Spares',
                value: '$lowStockCount Alerts',
                icon: Icons.warning_amber_rounded,
                color: lowStockCount > 0 ? NandhiColors.nandhiRed : NandhiColors.emeraldGreen,
              ),
              if (!isTechnician) ...[
                const SizedBox(width: 6),
                _erpKpiCard(
                  title: 'Expenses',
                  value: '₹$totalExpensesToday',
                  icon: Icons.account_balance_wallet_outlined,
                  color: NandhiColors.amberWarning,
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),

          // Sub-Tab Selector Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: (isTechnician
                      ? [
                          ('Service Bays ($activeBaysCount/${bays.length})', 0),
                          ('My Assigned Jobs (${effectiveJobCards.length})', 1),
                          ('Parts Requisition (${inventory.length})', 2),
                        ]
                      : [
                          ('Dashboard', 0),
                          ('Service Bays ($activeBaysCount/${bays.length})', 1),
                          ('Spares & Inventory (${inventory.length})', 2),
                          ('Live Job Cards ($activeJobsCount)', 3),
                          ('Suppliers & PO (${suppliers.length})', 4),
                          ('Expenses & Cash (${expenses.length})', 5),
                          ('Reports & Analytics', 6),
                        ])
                  .map((item) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    selected: safeTabIndex == item.$2,
                    label: Text(item.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                    onSelected: (_) => setState(() => _erpSubTab = item.$2),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          if (effectiveSubTab == 0)
            OperationsDashboardSubTab(
              repo: repo,
              workshopId: wid,
              onNavigateToSection: (idx) => setState(() => _erpSubTab = idx),
              onNavigateToCrmReminders: widget.onNavigateToCrmReminders,
            )
          else if (effectiveSubTab == 1)
            ServiceBaysSubTab(
              repo: repo,
              workshopId: wid,
              bays: bays,
              jobCards: jobCards,
              isTechnician: isTechnician,
            )
          else if (effectiveSubTab == 2)
            InventorySubTab(
              repo: repo,
              workshopId: wid,
              parts: inventory,
              movements: stockMovements,
              isTechnician: isTechnician,
            )
          else if (effectiveSubTab == 3)
            JobCardsSubTab(
              repo: repo,
              workshopId: wid,
              jobCards: effectiveJobCards,
              activeUnlinkedBookings: isTechnician ? const [] : unlinkedActiveBookings,
              employees: employees,
              bays: bays,
              inventory: inventory,
              isTechnician: isTechnician,
              activeTechEmployeeId: currentEmployee?.id,
              onAddNew: () => _openCreateJobCard(
                repo,
                bays: bays,
                employees: employees,
                customers: customers,
                bookings: bookings,
                jobCards: jobCards,
              ),
            )
          else if (effectiveSubTab == 4)
            SuppliersSubTab(
              repo: repo,
              workshopId: wid,
              suppliers: suppliers,
              purchaseOrders: purchaseOrders,
              goodsReceipts: goodsReceipts,
              supplierPayments: supplierPayments,
              inventory: inventory,
            )
          else if (effectiveSubTab == 5)
            ExpensesSubTab(
              repo: repo,
              workshopId: wid,
              expenses: expenses,
            )
          else
            ReportsSubTab(
              workshopName: workshop?.name ?? 'Nandhi Workshop',
              jobCards: jobCards,
              bookings: bookings,
              inventory: inventory,
              suppliers: suppliers,
              expenses: expenses,
              stockMovements: stockMovements,
              customers: customers,
              employees: employees,
              inquiries: inquiries,
              reminders: reminders,
            ),
        ],
      ),
    );
  }
}
