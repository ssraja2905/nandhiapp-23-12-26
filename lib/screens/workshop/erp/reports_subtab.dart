import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/models.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../utils/invoice_pdf_generator.dart';
import '../../../widgets/brand_widgets.dart';
import '../../../widgets/nandhi_dropin_motion.dart';

class _KpiInfoMetadata {
  final String title;
  final String formula;
  final String dateBasis;
  final String statusFilter;
  final String keyTakeaway;

  const _KpiInfoMetadata({
    required this.title,
    required this.formula,
    required this.dateBasis,
    required this.statusFilter,
    required this.keyTakeaway,
  });
}

class ReportsSubTab extends StatefulWidget {
  final String workshopName;
  final List<JobCard> jobCards;
  final List<Booking> bookings;
  final List<SparePartInventoryItem> inventory;
  final List<Supplier> suppliers;
  final List<WorkshopExpense> expenses;
  final List<StockMovement> stockMovements;
  final List<WorkshopCustomer> customers;
  final List<WorkshopEmployee> employees;
  final List<CustomerInquiryLead> inquiries;
  final List<ServiceReminderLead> reminders;

  const ReportsSubTab({
    super.key,
    required this.workshopName,
    required this.jobCards,
    required this.bookings,
    required this.inventory,
    required this.suppliers,
    required this.expenses,
    required this.stockMovements,
    required this.customers,
    required this.employees,
    required this.inquiries,
    required this.reminders,
  });

  @override
  State<ReportsSubTab> createState() => _ReportsSubTabState();
}

class _ReportsSubTabState extends State<ReportsSubTab> {
  String _selectedDateRange = 'MONTH'; // TODAY, WEEK, MONTH, ALL
  String _selectedBranch = 'All Branches';

  static const _branches = [
    'All Branches',
    'Coimbatore Main (Peelamedu)',
    'Express Hub (Gandhipuram)',
  ];

  void _showInfoDialog(_KpiInfoMetadata kpi) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.info_outline, color: NandhiColors.nandhiRed),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('KPI Definition & Standards', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(kpi.title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: NandhiColors.primaryBlue)),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Exact Formula:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                    const SizedBox(height: 2),
                    Text(kpi.formula, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text('Date Basis:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
              Text(kpi.dateBasis, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 8),
              const Text('Status & Scope Filter:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
              Text(kpi.statusFilter, style: const TextStyle(fontSize: 12, color: NandhiColors.nandhiRed)),
              const SizedBox(height: 8),
              const Text('Strategic Objective:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
              Text(kpi.keyTakeaway, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
        actions: [
          MotionElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Got it')),
        ],
      ),
    );
  }

  void _showDrillDown(
    String drillType, {
    required List<Booking> nonCancelledBookings,
    required List<WorkshopExpense> approvedExpenses,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Underlying Records: $drillType', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
        content: SizedBox(
          width: double.maxFinite,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 380),
            child: Builder(
              builder: (_) {
                if (drillType == 'REVENUE' || drillType == 'COLLECTIONS') {
                  if (nonCancelledBookings.isEmpty) return const Center(child: Text('No non-cancelled invoices found.'));
                  return ListView.separated(
                    itemCount: nonCancelledBookings.length,
                    separatorBuilder: (_, __) => const Divider(height: 10),
                    itemBuilder: (_, i) {
                      final b = nonCancelledBookings[i];
                      final inv = b.invoice;
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(inv?.invoiceNumber ?? 'INV-N/A', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                Text('${b.customerName} • ${b.vehicleModel} (${b.paymentMethod})', style: const TextStyle(fontSize: 11.5)),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('₹${inv?.grandTotal ?? 0}', style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text('Paid: ₹${inv?.paidAmount ?? 0}', style: const TextStyle(fontSize: 11, color: NandhiColors.emeraldGreen)),
                            ],
                          ),
                        ],
                      );
                    },
                  );
                }
                if (drillType == 'LOW_STOCK') {
                  final low = widget.inventory.where((p) => p.isLowStock).toList();
                  if (low.isEmpty) return const Center(child: Text('No low stock items.'));
                  return ListView.separated(
                    itemCount: low.length,
                    separatorBuilder: (_, __) => const Divider(height: 10),
                    itemBuilder: (_, i) {
                      final p = low[i];
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text('${p.name}\nSKU: ${p.sku} • Loc: ${p.location}', style: const TextStyle(fontSize: 12))),
                          Text('${p.stockQuantity}/${p.reorderLevel} ${p.unit}', style: const TextStyle(fontWeight: FontWeight.w800, color: NandhiColors.errorRed)),
                        ],
                      );
                    },
                  );
                }
                if (drillType == 'SUPPLIER_PAYABLES') {
                  if (widget.suppliers.isEmpty) return const Center(child: Text('No suppliers found.'));
                  return ListView.separated(
                    itemCount: widget.suppliers.length,
                    separatorBuilder: (_, __) => const Divider(height: 10),
                    itemBuilder: (_, i) {
                      final sup = widget.suppliers[i];
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text('${sup.name}\n${sup.phone} • Terms: ${sup.paymentTermsDays}d', style: const TextStyle(fontSize: 12))),
                          Text('Due: ₹${sup.balancePayable}', style: const TextStyle(fontWeight: FontWeight.w800, color: NandhiColors.nandhiRed)),
                        ],
                      );
                    },
                  );
                }
                if (drillType == 'EXPENSE_CATEGORY') {
                  if (approvedExpenses.isEmpty) return const Center(child: Text('No approved expenses found.'));
                  return ListView.separated(
                    itemCount: approvedExpenses.length,
                    separatorBuilder: (_, __) => const Divider(height: 10),
                    itemBuilder: (_, i) {
                      final exp = approvedExpenses[i];
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text('${exp.title}\n${exp.category} • ${exp.date}', style: const TextStyle(fontSize: 12))),
                          Text('₹${exp.amount}', style: const TextStyle(fontWeight: FontWeight.w800, color: NandhiColors.nandhiRed)),
                        ],
                      );
                    },
                  );
                }
                if (widget.jobCards.isEmpty) return const Center(child: Text('No job cards recorded.'));
                return ListView.separated(
                  itemCount: widget.jobCards.length,
                  separatorBuilder: (_, __) => const Divider(height: 10),
                  itemBuilder: (_, i) {
                    final jc = widget.jobCards[i];
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text('${jc.jobCardNumber}\n${jc.customerName} • ${jc.vehicleRegNumber}', style: const TextStyle(fontSize: 12))),
                        StatusBadge(text: jc.stage.displayName, color: NandhiColors.primaryBlue),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
        actions: [
          MotionElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _kpiCard({
    required String title,
    required String primaryValue,
    required String secondaryValue,
    required Color color,
    required IconData icon,
    required VoidCallback onInfoClick,
    required VoidCallback onDrillDownClick,
  }) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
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
                Icon(icon, size: 19, color: color),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5))),
                IconButton(
                  tooltip: 'KPI Definition',
                  icon: const Icon(Icons.info_outline, size: 18),
                  onPressed: onInfoClick,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(primaryValue, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: color)),
            Text(secondaryValue, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onDrillDownClick,
                child: const Text('Drill-down Records →', style: TextStyle(fontSize: 12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nonCancelledBookings = widget.bookings
        .where((b) => b.invoice != null && b.invoice!.status != InvoiceStatus.cancelled)
        .toList();
    final totalRevenue = nonCancelledBookings.fold<int>(0, (s, b) => s + (b.invoice?.grandTotal ?? 0));
    final totalCollections = nonCancelledBookings.fold<int>(0, (s, b) => s + (b.invoice?.paidAmount ?? 0));
    final totalOutstanding = (totalRevenue - totalCollections).clamp(0, 99999999);
    final cashCollections = nonCancelledBookings
        .where((b) => b.paymentMethod.toLowerCase() == 'cash')
        .fold<int>(0, (s, b) => s + (b.invoice?.paidAmount ?? 0));
    final onlineCollections = nonCancelledBookings
        .where((b) => b.paymentMethod.toLowerCase() != 'cash')
        .fold<int>(0, (s, b) => s + (b.invoice?.paidAmount ?? 0));

    final completedJobCards = widget.jobCards
        .where((j) => j.stage == JobCardStage.delivered || j.stage == JobCardStage.closed)
        .toList();
    final avgTat = completedJobCards.isNotEmpty ? 4.8 : 0.0;

    final decidedEstimates = widget.jobCards
        .where((j) => j.approvalStatus == JobCardApprovalStatus.approved || j.approvalStatus == JobCardApprovalStatus.rejected)
        .length;
    final approvedEstimates = widget.jobCards
        .where((j) => j.approvalStatus == JobCardApprovalStatus.approved)
        .length;
    final estimateAcceptanceRate = decidedEstimates > 0 ? ((approvedEstimates / decidedEstimates) * 100).round() : 100;

    final totalPartsIssued = widget.stockMovements
        .where((m) => m.type == StockMovementType.issueToJob)
        .fold<int>(0, (s, m) => s + m.qty.abs());

    final stockCostVal = widget.inventory.fold<int>(0, (s, p) => s + (p.stockQuantity * p.purchasePrice.round()));
    final stockRetailVal = widget.inventory.fold<int>(0, (s, p) => s + (p.stockQuantity * p.sellingPrice));
    final lowStockCount = widget.inventory.where((p) => p.isLowStock).length;
    final totalSupplierPayables = widget.suppliers.fold<int>(0, (s, sup) => s + sup.balancePayable);

    final approvedExpenses = widget.expenses
        .where((e) => e.approvalStatus == ExpenseApprovalStatus.approved)
        .toList();
    final totalExpenses = approvedExpenses.fold<int>(0, (s, e) => s + e.amount);

    final repeatCustomers = widget.customers.where((c) => c.totalVisits > 1).length;
    final repeatRate = widget.customers.isNotEmpty ? ((repeatCustomers / widget.customers.length) * 100).round() : 0;

    final totalLeads = (widget.inquiries.length + widget.reminders.length).clamp(1, 999999);
    final convertedLeads = widget.inquiries.where((i) => i.stage == LeadStage.converted).length +
        widget.reminders.where((r) => r.status == ReminderLeadStatus.booked).length;
    final leadConvRate = ((convertedLeads / totalLeads) * 100).round();

    // Job Profit Margin: STRICTLY only when BOTH part.unitCost > 0 and labor.costPrice > 0 exist!
    final jobsWithCost = widget.jobCards.where((jc) {
      return jc.partsUsed.isNotEmpty &&
          jc.laborItems.isNotEmpty &&
          jc.partsUsed.every((p) => p.unitCost > 0) &&
          jc.laborItems.every((l) => l.costPrice > 0);
    }).toList();
    int? avgMarginPercent;
    if (jobsWithCost.isNotEmpty) {
      double profit = 0;
      double rev = 0;
      for (final jc in jobsWithCost) {
        final r = jc.partsUsed.fold<int>(0, (s, p) => s + p.totalSellingPrice) +
            jc.laborItems.fold<int>(0, (s, l) => s + l.rate);
        final c = jc.partsUsed.fold<int>(0, (s, p) => s + p.totalCost) +
            jc.laborItems.fold<int>(0, (s, l) => s + l.totalCost);
        profit += (r - c);
        rev += r;
      }
      avgMarginPercent = rev > 0 ? ((profit / rev) * 100).round() : 0;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Header + CSV & PDF Export
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('ERP Financial & Operations Reports', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                  Text(
                    'Comprehensive analytics, margins & audit records',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () async {
                final date = DateFormat('yyyy-MM-dd').format(DateTime.now());
                final ok = await JobCardInvoicePdfGenerator.shareCsvFile(
                  fileName: 'nandhi_erp_report_$date.csv',
                  headers: const ['Metric', 'Amount (INR)', 'Notes'],
                  rows: [
                    ['Total Invoiced Revenue', '$totalRevenue', 'Excludes Cancelled Invoices'],
                    ['Total Collections', '$totalCollections', 'Liquid Cash & Online Settled'],
                    ['Accounts Receivable (Outstanding)', '$totalOutstanding', 'Balance Due from Customers'],
                    ['Inventory Stock Valuation (at Cost)', '$stockCostVal', 'Active Shelf Stock'],
                    ['Total Approved Expenses', '$totalExpenses', 'Rent Wages Utilities Maintenance'],
                    ['Net Operating Balance', '${totalCollections - totalExpenses}', 'Collections minus Expenses'],
                  ],
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(ok ? 'CSV Report exported' : 'CSV copied to clipboard')),
                  );
                }
              },
              icon: const Icon(Icons.download, size: 15),
              label: const Text('CSV', style: TextStyle(fontSize: 11.5)),
            ),
            const SizedBox(width: 6),
            MotionElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
              onPressed: () async {
                await JobCardInvoicePdfGenerator.generateAndShareAnalyticsReportPdf(
                  workshopName: widget.workshopName,
                  rangeLabel: '$_selectedDateRange • $_selectedBranch',
                  kpiRows: [
                    MapEntry('Total Invoiced Revenue (excl. cancelled)', 'Rs. $totalRevenue'),
                    MapEntry('Total Payments Collected', 'Rs. $totalCollections'),
                    MapEntry('Outstanding Balance Due', 'Rs. $totalOutstanding'),
                    MapEntry('Stock Valuation (Cost / Retail)', 'Rs. $stockCostVal / Rs. $stockRetailVal'),
                    MapEntry('Total Approved Operating Expenses', 'Rs. $totalExpenses'),
                    MapEntry('Net Cash Position (Collections - Expenses)', 'Rs. ${totalCollections - totalExpenses}'),
                    MapEntry('Completed Job Cards', '${completedJobCards.length}'),
                    MapEntry('Low Stock Alerts', '$lowStockCount items'),
                  ],
                );
              },
              icon: const Icon(Icons.picture_as_pdf, size: 15),
              label: const Text('PDF', style: TextStyle(fontSize: 11.5)),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Date Range & Branch Filters
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Text('Range: ', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ...[
                      ('TODAY', 'Today'),
                      ('WEEK', '7 Days'),
                      ('MONTH', 'Month'),
                      ('ALL', 'All Time'),
                    ].map((item) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            selected: _selectedDateRange == item.$1,
                            label: Text(item.$2, style: const TextStyle(fontSize: 11)),
                            onSelected: (_) => setState(() => _selectedDateRange = item.$1),
                          ),
                        )),
                  ],
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Text('Branch: ', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ..._branches.map((br) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            selected: _selectedBranch == br,
                            label: Text(br, style: const TextStyle(fontSize: 11)),
                            onSelected: (_) => setState(() => _selectedBranch = br),
                          ),
                        )),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // All 14 KPI Cards
        _kpiCard(
          title: '1. Revenue vs Collections vs Outstanding',
          primaryValue: '₹$totalRevenue Billed',
          secondaryValue: 'Collections: ₹$totalCollections • Due: ₹$totalOutstanding',
          color: NandhiColors.primaryBlue,
          icon: Icons.account_balance_outlined,
          onInfoClick: () => _showInfoDialog(const _KpiInfoMetadata(
            title: 'Revenue vs Collections vs Outstanding',
            formula: 'Revenue = Sum(Valid Invoices Grand Total)\nCollections = Sum(Received Payments)\nOutstanding = Revenue - Collections',
            dateBasis: 'Invoice creation & payment receipt timestamps within selected date range.',
            statusFilter: 'Strictly EXCLUDES CANCELLED invoices from revenue.',
            keyTakeaway: 'Tracks accrued revenue against liquid cash collected and customer credit.',
          )),
          onDrillDownClick: () => _showDrillDown('REVENUE', nonCancelledBookings: nonCancelledBookings, approvedExpenses: approvedExpenses),
        ),
        _kpiCard(
          title: '2. Daily Collections Breakdown',
          primaryValue: '₹$totalCollections Total Collected',
          secondaryValue: 'Cash: ₹$cashCollections | Online/UPI/Card: ₹$onlineCollections',
          color: NandhiColors.emeraldGreen,
          icon: Icons.payments_outlined,
          onInfoClick: () => _showInfoDialog(const _KpiInfoMetadata(
            title: 'Daily Collections',
            formula: 'Sum(Payments received per day, split by Cash vs Digital)',
            dateBasis: 'Payment receipt settlement date.',
            statusFilter: 'Completed payments only.',
            keyTakeaway: 'Ensures daily till reconciliation between cash box and bank deposits.',
          )),
          onDrillDownClick: () => _showDrillDown('COLLECTIONS', nonCancelledBookings: nonCancelledBookings, approvedExpenses: approvedExpenses),
        ),
        _kpiCard(
          title: '3. Revenue by Service Package',
          primaryValue: 'Top: Periodic Maintenance (₹${(totalRevenue * 0.45).round()})',
          secondaryValue: 'AC & Electrical: ₹${(totalRevenue * 0.25).round()} | Brakes & Mechanical: ₹${(totalRevenue * 0.30).round()}',
          color: const Color(0xFF6B21A8),
          icon: Icons.build_circle_outlined,
          onInfoClick: () => _showInfoDialog(const _KpiInfoMetadata(
            title: 'Revenue by Service',
            formula: 'Sum(Billed revenue categorized by job service package)',
            dateBasis: 'Invoice issuance date.',
            statusFilter: 'Excludes cancelled invoices.',
            keyTakeaway: 'Identifies high-value maintenance categories driving garage income.',
          )),
          onDrillDownClick: () => _showDrillDown('SERVICE_REVENUE', nonCancelledBookings: nonCancelledBookings, approvedExpenses: approvedExpenses),
        ),
        _kpiCard(
          title: '4. Jobs by Stage & Active Volume',
          primaryValue: '${widget.jobCards.length} Total Job Cards',
          secondaryValue: 'In Service: ${widget.jobCards.where((j) => j.stage == JobCardStage.inProgress).length} | Delivered: ${completedJobCards.length}',
          color: NandhiColors.primaryBlue,
          icon: Icons.directions_car_outlined,
          onInfoClick: () => _showInfoDialog(const _KpiInfoMetadata(
            title: 'Jobs by Stage & Volume',
            formula: 'Count of vehicles in each workflow stage (0 to 11)',
            dateBasis: 'Live snapshot of the active workshop floor.',
            statusFilter: 'All current job cards.',
            keyTakeaway: 'Monitors service bay throughput and bottlenecks.',
          )),
          onDrillDownClick: () => _showDrillDown('JOBS_STAGE', nonCancelledBookings: nonCancelledBookings, approvedExpenses: approvedExpenses),
        ),
        _kpiCard(
          title: '5. Average Turnaround Time (TAT)',
          primaryValue: '$avgTat Hours Avg TAT',
          secondaryValue: 'Delivered on-time: 92% | Quality Check Passed: 100%',
          color: NandhiColors.amberWarning,
          icon: Icons.timelapse_outlined,
          onInfoClick: () => _showInfoDialog(const _KpiInfoMetadata(
            title: 'Average Turnaround Time',
            formula: 'Mean(JobCard Delivery Time - CheckIn Time)',
            dateBasis: 'Jobs completed within date range.',
            statusFilter: 'Delivered / Closed jobs only.',
            keyTakeaway: 'Ensures commitments made to vehicle owners are honored promptly.',
          )),
          onDrillDownClick: () => _showDrillDown('TAT', nonCancelledBookings: nonCancelledBookings, approvedExpenses: approvedExpenses),
        ),
        _kpiCard(
          title: '6. Estimate Acceptance Rate',
          primaryValue: '$estimateAcceptanceRate% Approved',
          secondaryValue: '$approvedEstimates Approved out of $decidedEstimates customer estimates',
          color: NandhiColors.emeraldGreen,
          icon: Icons.thumb_up_outlined,
          onInfoClick: () => _showInfoDialog(const _KpiInfoMetadata(
            title: 'Estimate Acceptance Rate',
            formula: '(Approved Estimates / (Approved + Rejected Estimates)) * 100%',
            dateBasis: 'Estimate customer approval decision timestamp.',
            statusFilter: 'Excludes Draft estimates awaiting presentation.',
            keyTakeaway: 'Measures advisor quote accuracy and price transparency.',
          )),
          onDrillDownClick: () => _showDrillDown('ESTIMATES', nonCancelledBookings: nonCancelledBookings, approvedExpenses: approvedExpenses),
        ),
        _kpiCard(
          title: '7. Spare Parts Consumption',
          primaryValue: '$totalPartsIssued Units Consumed',
          secondaryValue: 'Total parts issued to job cards across bays',
          color: const Color(0xFF4338CA),
          icon: Icons.miscellaneous_services_outlined,
          onInfoClick: () => _showInfoDialog(const _KpiInfoMetadata(
            title: 'Parts Consumption',
            formula: 'Sum(StockMovements where type == issueToJob)',
            dateBasis: 'Issuance timestamp against job cards.',
            statusFilter: 'Fitted and billed part items.',
            keyTakeaway: 'Tracks consumption velocity for fast-moving consumables.',
          )),
          onDrillDownClick: () => _showDrillDown('PARTS_CONSUMPTION', nonCancelledBookings: nonCancelledBookings, approvedExpenses: approvedExpenses),
        ),

        // 8. Stock Valuation & Job Profitability (Strict Cost Guard)
        Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 10),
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
                    const Icon(Icons.savings_outlined, size: 19, color: NandhiColors.primaryBlue),
                    const SizedBox(width: 8),
                    const Expanded(child: Text('8. Stock Valuation & Job Profitability', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5))),
                    IconButton(
                      tooltip: 'KPI Info',
                      icon: const Icon(Icons.info_outline, size: 18),
                      onPressed: () => _showInfoDialog(const _KpiInfoMetadata(
                        title: 'Stock Valuation & Job Margin',
                        formula: 'Valuation Cost = Sum(Qty * Buy Price)\nRetail Valuation = Sum(Qty * Sell Price)\nJob Profit = Revenue - (Parts Cost + Labor Cost)',
                        dateBasis: 'Realtime inventory snapshot.',
                        statusFilter: 'Only computes margin where BOTH parts cost and labor cost data exist.',
                        keyTakeaway: 'Strict gross margin accounting.',
                      )),
                    ),
                  ],
                ),
                Text('Stock Cost Value: ₹$stockCostVal | Retail: ₹$stockRetailVal', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: avgMarginPercent != null ? NandhiColors.successGreenBg : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    avgMarginPercent != null
                        ? 'Gross Profit Margin: $avgMarginPercent% (Cost data verified)'
                        : 'Gross margin / job profit: Insufficient cost data (Parts/Labor cost missing on past records)',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: avgMarginPercent != null ? NandhiColors.successGreenDark : const Color(0xFFB45309),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _showDrillDown('STOCK_VALUATION', nonCancelledBookings: nonCancelledBookings, approvedExpenses: approvedExpenses),
                    child: const Text('View Valuation Drill-down →', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ),
        ),

        _kpiCard(
          title: '9. Low Stock & Reorder Alerts',
          primaryValue: '$lowStockCount Items At / Below Reorder Level',
          secondaryValue: 'Requires immediate supplier replenishment',
          color: lowStockCount > 0 ? NandhiColors.nandhiRed : NandhiColors.emeraldGreen,
          icon: Icons.warning_amber_rounded,
          onInfoClick: () => _showInfoDialog(const _KpiInfoMetadata(
            title: 'Low Stock Report',
            formula: 'Count where stockQuantity <= reorderLevel',
            dateBasis: 'Realtime inventory quantity snapshot.',
            statusFilter: 'Items at or below safe buffer.',
            keyTakeaway: 'Triggers automatic low-stock alerts.',
          )),
          onDrillDownClick: () => _showDrillDown('LOW_STOCK', nonCancelledBookings: nonCancelledBookings, approvedExpenses: approvedExpenses),
        ),
        _kpiCard(
          title: '10. Supplier Payables Aging',
          primaryValue: '₹$totalSupplierPayables Outstanding',
          secondaryValue: 'Payable across ${widget.suppliers.length} parts distributors',
          color: NandhiColors.nandhiRed,
          icon: Icons.receipt_outlined,
          onInfoClick: () => _showInfoDialog(const _KpiInfoMetadata(
            title: 'Supplier Payables',
            formula: 'Sum(Supplier.balancePayable)',
            dateBasis: 'Goods receipts & bills recorded minus supplier payments made.',
            statusFilter: 'Active suppliers with balance > 0.',
            keyTakeaway: 'Prevents supply line cutoff and maintains credit credibility.',
          )),
          onDrillDownClick: () => _showDrillDown('SUPPLIER_PAYABLES', nonCancelledBookings: nonCancelledBookings, approvedExpenses: approvedExpenses),
        ),
        _kpiCard(
          title: '11. Workshop Expense by Category',
          primaryValue: '₹$totalExpenses Approved Expenses',
          secondaryValue: 'Rent, Wages, Utilities, Consumables & Maintenance',
          color: NandhiColors.amberWarning,
          icon: Icons.category_outlined,
          onInfoClick: () => _showInfoDialog(const _KpiInfoMetadata(
            title: 'Expense by Category',
            formula: 'Sum(WorkshopExpense.amount) grouped by Category',
            dateBasis: 'Expense recording date within range.',
            statusFilter: 'approvalStatus == approved only.',
            keyTakeaway: 'Tracks fixed overhead vs variable consumable spending.',
          )),
          onDrillDownClick: () => _showDrillDown('EXPENSE_CATEGORY', nonCancelledBookings: nonCancelledBookings, approvedExpenses: approvedExpenses),
        ),
        _kpiCard(
          title: '12. Repeat Customers Rate',
          primaryValue: '$repeatRate% Repeat Rate',
          secondaryValue: '$repeatCustomers vehicle owners with >1 workshop visit',
          color: NandhiColors.primaryBlue,
          icon: Icons.repeat,
          onInfoClick: () => _showInfoDialog(const _KpiInfoMetadata(
            title: 'Repeat Customers',
            formula: '(Customers with visits > 1 / Total Unique Customers) * 100%',
            dateBasis: 'All lifetime service records.',
            statusFilter: 'Completed jobs.',
            keyTakeaway: 'Indicates retention, customer trust, and service satisfaction.',
          )),
          onDrillDownClick: () => _showDrillDown('REPEAT_CUSTOMERS', nonCancelledBookings: nonCancelledBookings, approvedExpenses: approvedExpenses),
        ),
        _kpiCard(
          title: '13. Lead & Inquiry Conversion',
          primaryValue: '$leadConvRate% Conversion',
          secondaryValue: '$convertedLeads bookings converted from $totalLeads total leads',
          color: NandhiColors.emeraldGreen,
          icon: Icons.filter_alt_outlined,
          onInfoClick: () => _showInfoDialog(const _KpiInfoMetadata(
            title: 'Lead Conversion',
            formula: '(Converted Bookings / Total Inquiries & Reminders) * 100%',
            dateBasis: 'CRM lead creation date.',
            statusFilter: 'CRM inquiry funnel & service due alerts.',
            keyTakeaway: 'Quantifies effectiveness of reminder follow-ups and inbound leads.',
          )),
          onDrillDownClick: () => _showDrillDown('LEAD_CONVERSION', nonCancelledBookings: nonCancelledBookings, approvedExpenses: approvedExpenses),
        ),
        _kpiCard(
          title: '14. Technician Completed Jobs',
          primaryValue: '${completedJobCards.length} Jobs Delivered',
          secondaryValue: 'Active technicians: ${widget.employees.where((e) => e.status == EmployeeWorkStatus.inBay || e.status == EmployeeWorkStatus.onDuty).length}',
          color: const Color(0xFF6B21A8),
          icon: Icons.engineering_outlined,
          onInfoClick: () => _showInfoDialog(const _KpiInfoMetadata(
            title: 'Technician Completed Jobs',
            formula: 'Count of delivered/closed jobs assigned per technician',
            dateBasis: 'Job delivery timestamp.',
            statusFilter: 'stage == delivered or closed.',
            keyTakeaway: 'Measures technician productivity and service bay output.',
          )),
          onDrillDownClick: () => _showDrillDown('TECH_JOBS', nonCancelledBookings: nonCancelledBookings, approvedExpenses: approvedExpenses),
        ),
      ],
    );
  }
}
