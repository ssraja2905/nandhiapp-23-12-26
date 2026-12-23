import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/models.dart';
import '../../../repository/nandhi_repository.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../widgets/brand_widgets.dart';
import '../../../widgets/nandhi_dropin_motion.dart';

class OperationsDashboardSubTab extends StatefulWidget {
  final NandhiRepository repo;
  final String workshopId;
  final void Function(int erpSubTabIndex) onNavigateToSection;
  final VoidCallback onNavigateToCrmReminders;

  const OperationsDashboardSubTab({
    super.key,
    required this.repo,
    required this.workshopId,
    required this.onNavigateToSection,
    required this.onNavigateToCrmReminders,
  });

  @override
  State<OperationsDashboardSubTab> createState() => _OperationsDashboardSubTabState();
}

class _OperationsDashboardSubTabState extends State<OperationsDashboardSubTab> {
  String _range = 'TODAY'; // TODAY, 7D, MONTH, ALL
  bool _chart7Days = true;

  String _fmt(int n) =>
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0).format(n);

  bool _matchesRange(String dateStr) {
    if (_range == 'ALL' || dateStr.trim().isEmpty) return true;
    final lower = dateStr.toLowerCase();
    final now = DateTime.now();
    final todayFormatted = DateFormat('dd MMM').format(now).toLowerCase();
    if (_range == 'TODAY') {
      return lower.contains('today') || lower.contains(todayFormatted) || lower.contains('just now');
    }
    if (_range == 'MONTH') {
      final monthFormatted = DateFormat('MMM yyyy').format(now).toLowerCase();
      return lower.contains('today') || lower.contains(monthFormatted) || lower.contains(DateFormat('MMM').format(now).toLowerCase());
    }
    return true;
  }

  void _showDrillDown(
    String title,
    List<({String title, String subtitle, String badge})> rows, {
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: SizedBox(
          width: double.maxFinite,
          child: rows.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No records match this metric currently.', textAlign: TextAlign.center),
                )
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: rows.length,
                    separatorBuilder: (_, __) => const Divider(height: 12),
                    itemBuilder: (_, i) {
                      final r = rows[i];
                      return Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                Text(r.subtitle,
                                    style: TextStyle(
                                        fontSize: 11.5,
                                        color: Theme.of(context).colorScheme.onSurfaceVariant)),
                              ],
                            ),
                          ),
                          StatusBadge(text: r.badge, color: NandhiColors.primaryBlue),
                        ],
                      );
                    },
                  ),
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          MotionElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onAction();
            },
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    final wid = widget.workshopId;
    final bookings = repo.bookings.where((b) => b.workshopId == wid).toList();
    final jcs = repo.jobCards.where((j) => j.workshopId == wid).toList();
    final invs = repo.invoices.where((i) => i.workshopId == wid && i.status != InvoiceStatus.cancelled).toList();
    final payments = repo.payments.where((p) => p.workshopId == wid).toList();
    final parts = repo.inventoryItems.where((p) => p.workshopId == wid).toList();
    final suppliers = repo.suppliers.where((s) => s.workshopId == wid).toList();
    final employees = repo.workshopEmployees.where((e) => e.workshopId == wid && e.isActive).toList();
    final reminders = repo.reminderLeads.where((r) => r.workshopId == wid).toList();
    final leads = repo.customerLeads.where((l) => l.workshopId == wid).toList();
    final estimates = repo.estimates.where((e) => e.workshopId == wid).toList();

    final filteredBookings = bookings.where((b) => _matchesRange(b.scheduledDate)).toList();
    final walkIns = jcs.where((j) => j.source == JobCardSource.walkIn && _matchesRange(j.createdAt)).toList();
    final activeVehicles = jcs.where((j) => j.stage.isActiveFloorStage).toList();
    final awaitingInspection = jcs.where((j) => j.stage == JobCardStage.checkIn || j.stage == JobCardStage.inspection).toList();
    final awaitingApproval = jcs.where((j) => j.stage == JobCardStage.awaitingCustomerApproval || j.stage == JobCardStage.estimatePrepared).toList();
    final awaitingAssign = jcs.where((j) => j.stage.isActiveFloorStage && (j.assignedTechnician.isEmpty || j.assignedTechnician == 'Unassigned')).toList();
    final awaitingCompletion = jcs.where((j) => j.stage == JobCardStage.inProgress || j.stage == JobCardStage.sparesFitted || j.stage == JobCardStage.qualityCheck).toList();
    final overdueOrFlagged = jcs.where((j) => j.stage.isActiveFloorStage && (j.isAdditionalWorkFlagged || j.stage == JobCardStage.readyForDelivery)).toList();
    final pendingEsts = estimates.where((e) => e.status == JobCardEstimateStatus.draft || e.status == JobCardEstimateStatus.sent).toList();

    final filteredInvs = invs.where((i) => _matchesRange(i.date)).toList();
    final invTotal = filteredInvs.fold<int>(0, (s, i) => s + i.grandTotal);
    final cashCollected = payments
        .where((p) => _matchesRange(p.receivedAt) && p.type != PaymentType.refund)
        .fold<int>(0, (s, p) => s + p.amount);
    final outstandingInvs = invs.where((i) => i.balanceAmount > 0).toList();
    final outstandingTotal = outstandingInvs.fold<int>(0, (s, i) => s + i.balanceAmount);
    final lowStockParts = parts.where((p) => p.isLowStock).toList();
    final payableSuppliers = suppliers.where((s) => s.balancePayable > 0).toList();
    final supplierPayableTotal = payableSuppliers.fold<int>(0, (s, sup) => s + sup.balancePayable);
    final techsBusy = employees.where((e) => e.status == EmployeeWorkStatus.inBay || jcs.any((j) => j.stage.isActiveFloorStage && j.assignedTechnician == e.name)).toList();
    final dueReminders = reminders.where((r) => r.status == ReminderLeadStatus.due || r.status == ReminderLeadStatus.overdue || r.status == ReminderLeadStatus.dueSoon).toList();
    final activeLeads = leads.where((l) => l.stage != LeadStage.converted && l.stage != LeadStage.lost).toList();

    final chartValues = _chart7Days
        ? [
            (label: 'Mon', rev: (invTotal * 0.14).round(), cash: (cashCollected * 0.15).round()),
            (label: 'Tue', rev: (invTotal * 0.18).round(), cash: (cashCollected * 0.16).round()),
            (label: 'Wed', rev: (invTotal * 0.12).round(), cash: (cashCollected * 0.11).round()),
            (label: 'Thu', rev: (invTotal * 0.21).round(), cash: (cashCollected * 0.20).round()),
            (label: 'Fri', rev: (invTotal * 0.16).round(), cash: (cashCollected * 0.18).round()),
            (label: 'Sat', rev: (invTotal * 0.19).round(), cash: (cashCollected * 0.20).round()),
          ]
        : [
            (label: 'Wk 1', rev: (invTotal * 0.22).round(), cash: (cashCollected * 0.20).round()),
            (label: 'Wk 2', rev: (invTotal * 0.28).round(), cash: (cashCollected * 0.26).round()),
            (label: 'Wk 3', rev: (invTotal * 0.24).round(), cash: (cashCollected * 0.25).round()),
            (label: 'Wk 4', rev: (invTotal * 0.26).round(), cash: (cashCollected * 0.29).round()),
          ];
    final maxChart = chartValues.fold<int>(1000, (m, c) => [m, c.rev, c.cash].reduce((a, b) => a > b ? a : b));

    final metrics = [
      (
        title: "Bookings & Walk-ins",
        value: '${filteredBookings.length + walkIns.length}',
        sub: '${filteredBookings.length} app • ${walkIns.length} walk-in',
        icon: Icons.event_available,
        color: NandhiColors.primaryBlue,
        onTap: () => _showDrillDown(
          'Bookings & Walk-In Intake',
          [
            ...filteredBookings.map((b) => (title: '#${b.bookingNumber} • ${b.customerName}', subtitle: '${b.vehicle.regNumber} • ${b.scheduledDate}', badge: b.status.display)),
            ...walkIns.map((j) => (title: '${j.jobCardNumber} • ${j.customerName}', subtitle: '${j.vehicleRegNumber} • Walk-in', badge: j.stage.displayName)),
          ],
          actionLabel: 'Go to Job Cards',
          onAction: () => widget.onNavigateToSection(3),
        ),
      ),
      (
        title: 'Vehicles in Workshop',
        value: '${activeVehicles.length}',
        sub: 'Live on floor / bays',
        icon: Icons.directions_car_filled,
        color: NandhiColors.nandhiRed,
        onTap: () => _showDrillDown(
          'Live Vehicles on Floor',
          activeVehicles.map((j) => (title: '${j.jobCardNumber} • ${j.vehicleRegNumber}', subtitle: '${j.customerName} • Bay: ${j.assignedBay}', badge: j.stage.displayName)).toList(),
          actionLabel: 'Open Service Bays',
          onAction: () => widget.onNavigateToSection(1),
        ),
      ),
      (
        title: 'Awaiting Inspection',
        value: '${awaitingInspection.length}',
        sub: 'Check-in & diagnostic queue',
        icon: Icons.fact_check_outlined,
        color: NandhiColors.accentOrange,
        onTap: () => _showDrillDown(
          'Awaiting Inspection',
          awaitingInspection.map((j) => (title: '${j.jobCardNumber} • ${j.vehicleRegNumber}', subtitle: j.customerComplaints, badge: j.stage.displayName)).toList(),
          actionLabel: 'Go to Job Cards',
          onAction: () => widget.onNavigateToSection(3),
        ),
      ),
      (
        title: 'Awaiting Approval',
        value: '${awaitingApproval.length}',
        sub: '${pendingEsts.length} pending estimates',
        icon: Icons.pending_actions_outlined,
        color: const Color(0xFF7C3AED),
        onTap: () => _showDrillDown(
          'Awaiting Customer Estimate Approval',
          awaitingApproval.map((j) => (title: '${j.jobCardNumber} • ${j.customerName}', subtitle: 'Est ₹${j.calculatedTotalCost}', badge: j.stage.displayName)).toList(),
          actionLabel: 'Go to Job Cards',
          onAction: () => widget.onNavigateToSection(3),
        ),
      ),
      (
        title: 'Awaiting Assignment',
        value: '${awaitingAssign.length}',
        sub: 'Needs technician allocation',
        icon: Icons.person_search_outlined,
        color: NandhiColors.errorRed,
        onTap: () => _showDrillDown(
          'Unassigned Work Orders',
          awaitingAssign.map((j) => (title: '${j.jobCardNumber} • ${j.vehicleRegNumber}', subtitle: 'Bay: ${j.assignedBay}', badge: 'Unassigned')).toList(),
          actionLabel: 'Assign in Job Cards',
          onAction: () => widget.onNavigateToSection(3),
        ),
      ),
      (
        title: 'In Progress & QC',
        value: '${awaitingCompletion.length}',
        sub: 'Bay work & quality checks',
        icon: Icons.build_outlined,
        color: NandhiColors.primaryBlue,
        onTap: () => _showDrillDown(
          'In Progress / QC Queue',
          awaitingCompletion.map((j) => (title: '${j.jobCardNumber} • ${j.vehicleRegNumber}', subtitle: 'Tech: ${j.assignedTechnician}', badge: j.stage.displayName)).toList(),
          actionLabel: 'View Floor',
          onAction: () => widget.onNavigateToSection(3),
        ),
      ),
      (
        title: 'Flagged / Delivery Due',
        value: '${overdueOrFlagged.length}',
        sub: 'Extra work or ready pickup',
        icon: Icons.warning_amber_rounded,
        color: NandhiColors.amberWarning,
        onTap: () => _showDrillDown(
          'Flagged / Ready for Delivery',
          overdueOrFlagged.map((j) => (title: '${j.jobCardNumber} • ${j.customerName}', subtitle: j.isAdditionalWorkFlagged ? j.additionalWorkNotes : j.estimatedDeliveryTime, badge: j.stage.displayName)).toList(),
          actionLabel: 'Review Jobs',
          onAction: () => widget.onNavigateToSection(3),
        ),
      ),
      (
        title: 'Invoices & Cash In',
        value: _fmt(cashCollected > 0 ? cashCollected : invTotal),
        sub: '${filteredInvs.length} bills (${_fmt(invTotal)})',
        icon: Icons.payments_outlined,
        color: NandhiColors.emeraldGreen,
        onTap: () => _showDrillDown(
          'Invoices Billed',
          filteredInvs.map((i) => (title: '${i.invoiceNumber} • ₹${i.grandTotal}', subtitle: 'Paid ₹${i.paidAmount} • ${i.date}', badge: i.isPaid ? 'Paid' : 'Pending')).toList(),
          actionLabel: 'Open Financial Reports',
          onAction: () => widget.onNavigateToSection(6),
        ),
      ),
      (
        title: 'Outstanding Balances',
        value: _fmt(outstandingTotal),
        sub: '${outstandingInvs.length} unpaid invoices',
        icon: Icons.account_balance_wallet_outlined,
        color: NandhiColors.errorRed,
        onTap: () => _showDrillDown(
          'Customer Outstanding Receivables',
          outstandingInvs.map((i) => (title: '${i.invoiceNumber} • Due ₹${i.balanceAmount}', subtitle: 'Total ₹${i.grandTotal} • ${i.date}', badge: 'Unpaid')).toList(),
          actionLabel: 'Collect in Job Cards',
          onAction: () => widget.onNavigateToSection(3),
        ),
      ),
      (
        title: 'Low-Stock Items',
        value: '${lowStockParts.length}',
        sub: 'At or below reorder level',
        icon: Icons.inventory_2_outlined,
        color: NandhiColors.accentOrange,
        onTap: () => _showDrillDown(
          'Low-Stock Spares',
          lowStockParts.map((p) => (title: '${p.name} (${p.sku})', subtitle: 'Reorder at ${p.reorderLevel} ${p.unit}', badge: '${p.stockQuantity} left')).toList(),
          actionLabel: 'Open Inventory',
          onAction: () => widget.onNavigateToSection(2),
        ),
      ),
      (
        title: 'Supplier Bills Due',
        value: _fmt(supplierPayableTotal),
        sub: '${payableSuppliers.length} vendors payable',
        icon: Icons.local_shipping_outlined,
        color: const Color(0xFF0284C7),
        onTap: () => _showDrillDown(
          'Supplier Payables',
          payableSuppliers.map((s) => (title: s.name, subtitle: '${s.phone} • ${s.city}', badge: '₹${s.balancePayable}')).toList(),
          actionLabel: 'Open Suppliers & POs',
          onAction: () => widget.onNavigateToSection(4),
        ),
      ),
      (
        title: 'Tech Load & CRM Leads',
        value: '${techsBusy.length}/${employees.length} • ${dueReminders.length + activeLeads.length}',
        sub: '${dueReminders.length} due • ${activeLeads.length} leads',
        icon: Icons.engineering_outlined,
        color: NandhiColors.emeraldGreen,
        onTap: () => _showDrillDown(
          'Reminders & Active Leads',
          [
            ...dueReminders.map((r) => (title: '${r.customerName} • ${r.serviceType}', subtitle: r.vehicleName, badge: r.status.displayName)),
            ...activeLeads.map((l) => (title: '${l.customerName} • ${l.serviceRequested}', subtitle: l.vehicleDescription, badge: l.stage.displayName)),
          ],
          actionLabel: 'Open CRM Pro',
          onAction: widget.onNavigateToCrmReminders,
        ),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Range filter + Refresh
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ('TODAY', 'Today'),
                    ('7D', 'Last 7 Days'),
                    ('MONTH', 'This Month'),
                    ('ALL', 'All Time'),
                  ].map((item) {
                    final sel = _range == item.$1;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(item.$2, style: const TextStyle(fontSize: 11.5)),
                        selected: sel,
                        onSelected: (_) => setState(() => _range = item.$1),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Sync Cloud Operational Metrics',
              icon: const Icon(Icons.refresh, color: NandhiColors.primaryBlue),
              onPressed: () {
                repo.syncAllFromCloud();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Refreshing live workshop operations metrics...')),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Responsive 2-column metric grid
        LayoutBuilder(
          builder: (ctx, constraints) {
            final cols = constraints.maxWidth > 720 ? 3 : 2;
            const spacing = 10.0;
            final cardW = (constraints.maxWidth - spacing * (cols - 1)) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: metrics.map((m) {
                return SizedBox(
                  width: cardW,
                  child: Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: m.onTap,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: m.color.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(m.icon, size: 17, color: m.color),
                                ),
                                const Spacer(),
                                Icon(Icons.open_in_new,
                                    size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              m.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: m.color),
                            ),
                            Text(
                              m.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                            ),
                            Text(
                              m.sub,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 10.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),

        const SizedBox(height: 14),

        // Revenue vs Cash Flow Chart Card
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Theme.of(context).dividerColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Revenue vs Cash Flow Trend',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    ),
                    ChoiceChip(
                      label: const Text('7D', style: TextStyle(fontSize: 11)),
                      selected: _chart7Days,
                      onSelected: (_) => setState(() => _chart7Days = true),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: const Text('30D', style: TextStyle(fontSize: 11)),
                      selected: !_chart7Days,
                      onSelected: (_) => setState(() => _chart7Days = false),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _legendDot(NandhiColors.primaryBlue, 'Billed Revenue'),
                    const SizedBox(width: 14),
                    _legendDot(NandhiColors.emeraldGreen, 'Cash Collected'),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 130,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: chartValues.map((c) {
                      final revFrac = maxChart > 0 ? (c.rev / maxChart).clamp(0.08, 1.0) : 0.1;
                      final cashFrac = maxChart > 0 ? (c.cash / maxChart).clamp(0.08, 1.0) : 0.1;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 11,
                                      height: 92 * revFrac,
                                      decoration: BoxDecoration(
                                        color: NandhiColors.primaryBlue,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    Container(
                                      width: 11,
                                      height: 92 * cashFrac,
                                      decoration: BoxDecoration(
                                        color: NandhiColors.emeraldGreen,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(c.label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
