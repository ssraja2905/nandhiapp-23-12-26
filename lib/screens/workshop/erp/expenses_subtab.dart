import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/models.dart';
import '../../../repository/nandhi_repository.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../utils/platform_bridge.dart';
import '../../../widgets/brand_widgets.dart';
import '../../../widgets/nandhi_dropin_motion.dart';
import '../../../widgets/nandhi_motion_widgets.dart';

class ExpensesSubTab extends StatefulWidget {
  final NandhiRepository repo;
  final String workshopId;
  final List<WorkshopExpense> expenses;

  const ExpensesSubTab({
    super.key,
    required this.repo,
    required this.workshopId,
    required this.expenses,
  });

  @override
  State<ExpensesSubTab> createState() => _ExpensesSubTabState();
}

class _ExpensesSubTabState extends State<ExpensesSubTab> {
  String _selectedCategory = 'All';
  String _timeFilter = 'ALL'; // ALL, TODAY, MONTH
  bool _pendingOnly = false;

  static const _categories = ['All', 'Rent', 'Wages', 'Utilities', 'Consumables', 'Maintenance', 'Other'];

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? NandhiColors.errorRed : NandhiColors.secondaryNavy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showConfigLimitDialog() async {
    final limitCtrl = TextEditingController(text: widget.repo.expenseApprovalLimit.toString());
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Configure Expense Approval Limit', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Expenses exceeding this amount will automatically require Owner / Manager approval before being posted.',
              style: TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: limitCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Approval Threshold (₹)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          MotionElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
            onPressed: () {
              final next = int.tryParse(limitCtrl.text.trim()) ?? 5000;
              widget.repo.setExpenseApprovalLimit(next);
              Navigator.pop(ctx);
              _showSnack('Approval limit updated to ₹$next');
            },
            child: const Text('Save Limit'),
          ),
        ],
      ),
    );
    limitCtrl.dispose();
  }

  Future<void> _showLogOrEditExpenseDialog({WorkshopExpense? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final amountCtrl = TextEditingController(text: (existing?.amount ?? 1500).toString());
    final refCtrl = TextEditingController(text: existing?.reference ?? '');
    final paidByCtrl = TextEditingController(text: existing?.paidBy ?? 'Workshop Cash Ledger');
    String category = existing?.category ?? 'Maintenance';
    PaymentMethod method = existing?.paymentMethodEnum ?? PaymentMethod.cash;
    String? receiptPhotoUrl = existing?.receiptPhotoUrl;
    final threshold = widget.repo.expenseApprovalLimit;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final parsedAmt = int.tryParse(amountCtrl.text.trim()) ?? 0;
          final requiresApproval = parsedAmt > threshold;
          return AlertDialog(
            title: Text(existing == null ? 'Log Workshop Expense' : 'Edit Workshop Expense',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Expense Title / Purpose *', hintText: 'e.g. Compressor Oil Servicing'),
                  ),
                  const SizedBox(height: 10),
                  const Text('Expense Category:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categories.where((c) => c != 'All').map((cat) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            selected: category == cat,
                            label: Text(cat, style: const TextStyle(fontSize: 11)),
                            onSelected: (_) => setDlg(() => category = cat),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setDlg(() {}),
                    decoration: const InputDecoration(labelText: 'Amount (₹) *'),
                  ),
                  if (requiresApproval) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, size: 16, color: Color(0xFFB45309)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Amount exceeds ₹$threshold. This expense will require Manager/Owner approval.',
                              style: const TextStyle(fontSize: 11, color: Color(0xFFB45309), fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  const Text('Payment Method:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        PaymentMethod.cash,
                        PaymentMethod.upi,
                        PaymentMethod.bankTransfer,
                        PaymentMethod.card,
                        PaymentMethod.cheque,
                      ].map((m) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            selected: method == m,
                            label: Text(m.displayName, style: const TextStyle(fontSize: 11)),
                            onSelected: (_) => setDlg(() => method = m),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: refCtrl, decoration: const InputDecoration(labelText: 'Voucher / UTR / Cheque Ref No.')),
                  const SizedBox(height: 8),
                  TextField(controller: paidByCtrl, decoration: const InputDecoration(labelText: 'Paid From Account / By')),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.camera_alt_outlined, size: 18),
                      const SizedBox(width: 6),
                      const Expanded(child: Text('Receipt Bill Photo:', style: TextStyle(fontSize: 12))),
                      MotionOutlinedButton(
                        onPressed: () async {
                          final b64 = await PlatformBridge.pickImageBase64();
                          if (b64 != null && b64.trim().isNotEmpty) {
                            setDlg(() => receiptPhotoUrl = 'data:image/jpeg;base64,${b64.trim()}');
                          }
                        },
                        child: Text(receiptPhotoUrl != null ? 'Change Photo' : '+ Attach Photo', style: const TextStyle(fontSize: 11.5)),
                      ),
                    ],
                  ),
                  if (receiptPhotoUrl != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (receiptPhotoUrl!.startsWith('data:image'))
                          Builder(
                            builder: (_) {
                              try {
                                final bytes = base64Decode(receiptPhotoUrl!.split(',').last);
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.memory(bytes, width: 52, height: 52, fit: BoxFit.cover),
                                );
                              } catch (_) {
                                return const Icon(Icons.receipt_long, color: NandhiColors.primaryBlue);
                              }
                            },
                          )
                        else
                          const Icon(Icons.receipt_long, color: NandhiColors.primaryBlue),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text('Receipt photo attached', style: TextStyle(fontSize: 11.5, color: NandhiColors.emeraldGreen, fontWeight: FontWeight.w700)),
                        ),
                        TextButton(
                          onPressed: () => setDlg(() => receiptPhotoUrl = null),
                          child: const Text('Remove', style: TextStyle(color: NandhiColors.errorRed, fontSize: 11.5)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              MotionElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
                onPressed: () {
                  final amt = int.tryParse(amountCtrl.text.trim()) ?? 0;
                  if (titleCtrl.text.trim().isEmpty || amt <= 0) {
                    _showSnack('Title and valid amount are required', isError: true);
                    return;
                  }
                  final exp = WorkshopExpense(
                    id: existing?.id ?? 'exp_${DateTime.now().millisecondsSinceEpoch}',
                    workshopId: existing?.workshopId.isNotEmpty == true ? existing!.workshopId : widget.workshopId,
                    title: titleCtrl.text.trim(),
                    category: category,
                    amount: amt,
                    date: existing?.date ?? DateFormat('dd MMM yyyy').format(DateTime.now()),
                    paidBy: paidByCtrl.text.trim(),
                    paymentMethod: method.displayName,
                    reference: refCtrl.text.trim(),
                    receiptPhotoUrl: receiptPhotoUrl,
                    isApproved: !requiresApproval,
                    approvalStatus: requiresApproval
                        ? ExpenseApprovalStatus.pendingApproval
                        : ExpenseApprovalStatus.approved,
                    approvedBy: !requiresApproval ? 'Owner' : null,
                  );
                  if (existing == null) {
                    widget.repo.addWorkshopExpense(exp);
                    _showSnack(requiresApproval ? 'Expense logged — pending Manager approval' : 'Expense logged & approved');
                  } else {
                    widget.repo.updateWorkshopExpense(exp);
                    _showSnack('Updated expense ${exp.title}');
                  }
                  Navigator.pop(ctx);
                },
                child: Text(existing == null ? 'Save Expense' : 'Update Expense'),
              ),
            ],
          );
        },
      ),
    );
    titleCtrl.dispose();
    amountCtrl.dispose();
    refCtrl.dispose();
    paidByCtrl.dispose();
  }

  Future<void> _showExpenseDetailDialog(WorkshopExpense exp) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(exp.title, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Amount: ₹${exp.amount}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: NandhiColors.nandhiRed)),
              const SizedBox(height: 6),
              Text('Category: ${exp.category}'),
              Text('Payment Mode: ${exp.paymentMethodEnum.displayName}'),
              if (exp.reference.isNotEmpty) Text('Reference: ${exp.reference}'),
              Text('Paid By: ${exp.paidBy} on ${exp.date}'),
              Text('Approval Status: ${exp.approvalStatus.displayName}', style: const TextStyle(fontWeight: FontWeight.w700, color: NandhiColors.primaryBlue)),
              if (exp.receiptPhotoUrl != null) ...[
                const SizedBox(height: 8),
                if (exp.receiptPhotoUrl!.startsWith('data:image'))
                  Builder(
                    builder: (_) {
                      try {
                        final bytes = base64Decode(exp.receiptPhotoUrl!.split(',').last);
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(bytes, height: 140, fit: BoxFit.cover),
                        );
                      } catch (_) {
                        return const Text('Receipt Attachment: Verified Photo', style: TextStyle(color: NandhiColors.emeraldGreen));
                      }
                    },
                  )
                else
                  const Text('Receipt Attachment: Verified Photo', style: TextStyle(color: NandhiColors.emeraldGreen)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          MotionElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx);
              _showLogOrEditExpenseDialog(existing: exp);
            },
            child: const Text('Edit'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteExpense(WorkshopExpense exp) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Expense?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text("Delete '${exp.title}' (₹${exp.amount})?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          SizedBox(

            width: 190,

            child: NandhiHoldToConfirmButton(

              label: 'Delete',

              onConfirmed: () => Navigator.pop(ctx, true),

            ),

          )],
      ),
    );
    if (ok == true) {
      widget.repo.deleteWorkshopExpense(exp.id);
      _showSnack('Deleted ${exp.title}');
    }
  }

  Color _approvalColor(ExpenseApprovalStatus s) {
    switch (s) {
      case ExpenseApprovalStatus.approved:
        return NandhiColors.emeraldGreen;
      case ExpenseApprovalStatus.pendingApproval:
        return NandhiColors.amberWarning;
      case ExpenseApprovalStatus.rejected:
        return NandhiColors.errorRed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final threshold = widget.repo.expenseApprovalLimit;
    final totalApproved = widget.expenses
        .where((e) => e.approvalStatus == ExpenseApprovalStatus.approved)
        .fold<int>(0, (s, e) => s + e.amount);
    final pendingCount = widget.expenses
        .where((e) => e.approvalStatus == ExpenseApprovalStatus.pendingApproval)
        .length;

    final now = DateTime.now();
    final todayStr = DateFormat('dd MMM').format(now).toLowerCase();
    final monthStr = DateFormat('MMM yyyy').format(now).toLowerCase();

    final filtered = widget.expenses.where((e) {
      final matchesCat = _selectedCategory == 'All' || e.category.toLowerCase() == _selectedCategory.toLowerCase();
      final matchesPending = !_pendingOnly || e.approvalStatus == ExpenseApprovalStatus.pendingApproval;
      final dLower = e.date.toLowerCase();
      final matchesTime = _timeFilter == 'ALL' ||
          (_timeFilter == 'TODAY' && (dLower.contains('today') || dLower.contains(todayStr))) ||
          (_timeFilter == 'MONTH' && (dLower.contains('today') || dLower.contains(monthStr)));
      return matchesCat && matchesPending && matchesTime;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Summary Banner + Log Expense
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.55),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Approved Shop Expenses', style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    Text(
                      '₹${NumberFormat('#,##,###').format(totalApproved)}',
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: NandhiColors.nandhiRed),
                    ),
                    Row(
                      children: [
                        Text(
                          'Approval Limit: ₹$threshold',
                          style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                        IconButton(
                          tooltip: 'Edit Approval Limit',
                          icon: const Icon(Icons.edit_outlined, size: 15),
                          onPressed: _showConfigLimitDialog,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              MotionElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
                onPressed: () => _showLogOrEditExpenseDialog(),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Log Expense'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                selected: _pendingOnly,
                label: Text('Pending ($pendingCount)', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5)),
                onSelected: (v) => setState(() => _pendingOnly = v),
              ),
              const SizedBox(width: 6),
              FilterChip(
                selected: _timeFilter == 'TODAY',
                label: const Text('Today', style: TextStyle(fontSize: 11.5)),
                onSelected: (_) => setState(() => _timeFilter = _timeFilter == 'TODAY' ? 'ALL' : 'TODAY'),
              ),
              const SizedBox(width: 6),
              FilterChip(
                selected: _timeFilter == 'MONTH',
                label: const Text('This Month', style: TextStyle(fontSize: 11.5)),
                onSelected: (_) => setState(() => _timeFilter = _timeFilter == 'MONTH' ? 'ALL' : 'MONTH'),
              ),
              const SizedBox(width: 6),
              ..._categories.map((cat) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      selected: _selectedCategory == cat,
                      label: Text(cat, style: const TextStyle(fontSize: 11.5)),
                      onSelected: (_) => setState(() => _selectedCategory = cat),
                    ),
                  )),
            ],
          ),
        ),
        const SizedBox(height: 10),

        if (filtered.isEmpty)
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.account_balance_wallet_outlined, size: 36, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    const SizedBox(height: 8),
                    Text('No expenses found matching the selected filters.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ),
          )
        else
          ...filtered.map((exp) {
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(exp.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                              Text(
                                '${exp.category} • ${exp.paymentMethodEnum.displayName}${exp.reference.isNotEmpty ? " (Ref: ${exp.reference})" : ""}',
                                style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                              ),
                              Text(
                                '${exp.date} • Paid by: ${exp.paidBy}',
                                style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('₹${exp.amount}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: NandhiColors.nandhiRed)),
                            const SizedBox(height: 4),
                            StatusBadge(text: exp.approvalStatus.displayName, color: _approvalColor(exp.approvalStatus)),
                          ],
                        ),
                      ],
                    ),
                    if (exp.receiptPhotoUrl != null) ...[
                      const SizedBox(height: 6),
                      const Row(
                        children: [
                          Icon(Icons.receipt_long, size: 14, color: NandhiColors.primaryBlue),
                          SizedBox(width: 4),
                          Text('Receipt Photo Attached (Verified)', style: TextStyle(fontSize: 11.5, color: NandhiColors.primaryBlue, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          tooltip: 'View Expense',
                          icon: const Icon(Icons.visibility_outlined, size: 19, color: NandhiColors.primaryBlue),
                          onPressed: () => _showExpenseDetailDialog(exp),
                        ),
                        IconButton(
                          tooltip: 'Edit Expense',
                          icon: const Icon(Icons.edit_outlined, size: 19, color: NandhiColors.amberWarning),
                          onPressed: () => _showLogOrEditExpenseDialog(existing: exp),
                        ),
                        IconButton(
                          tooltip: 'Delete Expense',
                          icon: const Icon(Icons.delete_outline, size: 19, color: NandhiColors.errorRed),
                          onPressed: () => _confirmDeleteExpense(exp),
                        ),
                      ],
                    ),
                    if (exp.approvalStatus == ExpenseApprovalStatus.pendingApproval) ...[
                      const Divider(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Amount exceeds ₹$threshold threshold:',
                              style: const TextStyle(fontSize: 11, color: Color(0xFFB45309), fontWeight: FontWeight.w600),
                            ),
                          ),
                          MotionOutlinedButton(
                            onPressed: () {
                              widget.repo.updateExpenseApproval(exp.id, false, 'Workshop Owner', rejectionReason: 'Disallowed by Manager');
                              _showSnack('Rejected ${exp.title}');
                            },
                            child: const Text('Reject', style: TextStyle(color: NandhiColors.errorRed, fontSize: 11.5)),
                          ),
                          const SizedBox(width: 6),
                          MotionElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.emeraldGreen, foregroundColor: Colors.white),
                            onPressed: () {
                              widget.repo.updateExpenseApproval(exp.id, true, 'Workshop Owner');
                              _showSnack('Approved ${exp.title}');
                            },
                            icon: const Icon(Icons.check, size: 14),
                            label: const Text('Approve', style: TextStyle(fontSize: 11.5)),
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
