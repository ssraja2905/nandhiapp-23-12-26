import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../models/permissions_models.dart';
import '../../repository/nandhi_repository.dart';
import '../../theme/nandhi_theme.dart';
import '../../utils/invoice_pdf_generator.dart';
import '../../utils/job_card_pdf_generator.dart';
import '../../widgets/brand_widgets.dart';
import '../../widgets/nandhi_dropin_motion.dart';
import '../../widgets/nandhi_motion_widgets.dart';

class JobCardDetailScreen extends StatefulWidget {
  final String workshopId;
  final String jobCardId;

  const JobCardDetailScreen({
    super.key,
    required this.workshopId,
    required this.jobCardId,
  });

  @override
  State<JobCardDetailScreen> createState() => _JobCardDetailScreenState();
}

class _JobCardDetailScreenState extends State<JobCardDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _discountCtrl = TextEditingController(text: '0');
  final TextEditingController _customerGstinCtrl = TextEditingController();
  bool _isInterstateGst = false;
  bool _isGeneratingAi = false;
  String? _initializedEstimateJcId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _discountCtrl.dispose();
    _customerGstinCtrl.dispose();
    super.dispose();
  }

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

  String _actorName(NandhiRepository repo) {
    final activeEmp = repo.workshopEmployees
        .where((e) => e.id == repo.activeEmployeeId)
        .firstOrNull;
    if (activeEmp != null && activeEmp.name.isNotEmpty) {
      return '${activeEmp.name} (${repo.activeStaffRole.displayName})';
    }
    return repo.authSession.currentUser?.name ?? repo.activeStaffRole.displayName;
  }

  List<JobCardStage> _validNextStagesFor(JobCardStage current) {
    switch (current) {
      case JobCardStage.draft:
        return [JobCardStage.checkIn];
      case JobCardStage.checkIn:
        return [JobCardStage.inspection];
      case JobCardStage.inspection:
        return [JobCardStage.estimatePrepared, JobCardStage.inProgress];
      case JobCardStage.estimatePrepared:
        return [JobCardStage.awaitingCustomerApproval, JobCardStage.approved];
      case JobCardStage.awaitingCustomerApproval:
        return [JobCardStage.approved, JobCardStage.rejected];
      case JobCardStage.approved:
      case JobCardStage.approvedEstimate:
        return [JobCardStage.inProgress];
      case JobCardStage.inProgress:
      case JobCardStage.sparesFitted:
        return [JobCardStage.qualityCheck, JobCardStage.inspection];
      case JobCardStage.qualityCheck:
        return [JobCardStage.readyForDelivery, JobCardStage.inProgress];
      case JobCardStage.readyForDelivery:
        return [JobCardStage.delivered];
      case JobCardStage.delivered:
        return [JobCardStage.closed];
      case JobCardStage.closed:
      case JobCardStage.cancelled:
      case JobCardStage.rejected:
        return const [];
    }
  }

  Future<void> _transitionStage(
    NandhiRepository repo,
    JobCard jc,
    JobCardStage targetStage,
  ) async {
    final isBackward = targetStage.stepOrder < jc.stage.stepOrder;
    final needsReason = isBackward ||
        targetStage == JobCardStage.rejected ||
        targetStage == JobCardStage.cancelled;
    if (!needsReason) {
      repo.updateJobCardStage(
        jc.id,
        targetStage,
        reason: 'Advanced to ${targetStage.displayName}',
        who: _actorName(repo),
      );
      _showSnack('Moved ${jc.jobCardNumber} to ${targetStage.displayName}');
      return;
    }

    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Confirm ${targetStage.displayName}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isBackward
                    ? 'Moving backward from ${jc.stage.displayName} to ${targetStage.displayName} requires an audit reason.'
                    : 'Please provide an audit reason for marking ${jc.jobCardNumber} as ${targetStage.displayName}.',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Audit Reason *',
                  hintText: 'e.g. Re-inspection needed after road test / Customer declined quote',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          MotionElevatedButton(
            onPressed: () {
              if (reasonCtrl.text.trim().length < 3) {
                _showSnack('Audit reason is mandatory (min 3 chars)', isError: true);
                return;
              }
              Navigator.pop(ctx, true);
            },
            child: const Text('Confirm Stage'),
          ),
        ],
      ),
    );
    final reasonText = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (confirmed == true && reasonText.isNotEmpty) {
      repo.updateJobCardStage(
        jc.id,
        targetStage,
        reason: reasonText,
        who: _actorName(repo),
      );
      _showSnack('${jc.jobCardNumber} -> ${targetStage.displayName}');
    }
  }

  Future<void> _showFlagAdditionalWorkDialog(NandhiRepository repo, JobCard jc) async {
    final notesCtrl = TextEditingController(text: jc.additionalWorkNotes);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Flag Additional Work', style: TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Alert the Service Advisor & Customer about unexpected repairs or worn parts discovered during work.',
                style: TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Additional Work Details *',
                  hintText: 'e.g. Front lower arm bush cracked; needs replacement before alignment.',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          MotionElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.accentOrange),
            onPressed: () {
              final text = notesCtrl.text.trim();
              if (text.isEmpty) {
                _showSnack('Describe the additional work needed', isError: true);
                return;
              }
              repo.flagAdditionalWork(jc.id, text, who: _actorName(repo));
              Navigator.pop(ctx);
              _showSnack('Additional work flagged for customer approval');
            },
            child: const Text('Flag Extra Work'),
          ),
        ],
      ),
    );
    notesCtrl.dispose();
  }

  Future<void> _showEditJobCardDialog(NandhiRepository repo, JobCard jc) async {
    final bays = repo.workshopBays.where((b) => b.workshopId == widget.workshopId).toList();
    final staff = repo.workshopEmployees
        .where((e) => e.workshopId == widget.workshopId && e.isActive)
        .toList();
    final nameCtrl = TextEditingController(text: jc.customerName);
    final phoneCtrl = TextEditingController(text: jc.customerPhone);
    final regCtrl = TextEditingController(text: jc.vehicleRegNumber);
    final modelCtrl = TextEditingController(text: jc.vehicleMakeModel);
    final odoCtrl = TextEditingController(text: jc.odometerKm.toString());
    final techCtrl = TextEditingController(text: jc.assignedTechnician);
    final advisorCtrl = TextEditingController(text: jc.serviceAdvisorName);
    final compCtrl = TextEditingController(text: jc.customerComplaints);
    final deliveryCtrl = TextEditingController(text: jc.estimatedDeliveryTime);
    final obsCtrl = TextEditingController(text: jc.technicianObservations);
    final bayOptions = <String>['Unassigned', ...bays.map((b) => b.name)];
    String selectedBay = bayOptions.contains(jc.assignedBay) ? jc.assignedBay : bayOptions.first;
    JobCardStage selectedStage = jc.stage;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Edit ${jc.jobCardNumber}', style: const TextStyle(fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Customer Name *')),
                const SizedBox(height: 8),
                TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone')),
                const SizedBox(height: 8),
                TextField(controller: regCtrl, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Vehicle Reg *')),
                const SizedBox(height: 8),
                TextField(controller: modelCtrl, decoration: const InputDecoration(labelText: 'Vehicle Make & Model')),
                const SizedBox(height: 8),
                TextField(controller: odoCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Odometer (km)')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedBay,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Assigned Bay'),
                  items: bayOptions.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
                  onChanged: (v) => setDlg(() => selectedBay = v ?? 'Unassigned'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<JobCardStage>(
                  value: selectedStage,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Workflow Stage'),
                  items: JobCardStage.values
                      .map((s) => DropdownMenuItem(value: s, child: Text(s.displayName)))
                      .toList(),
                  onChanged: (v) => setDlg(() => selectedStage = v ?? jc.stage),
                ),
                const SizedBox(height: 8),
                if (staff.isNotEmpty) ...[
                  const Text('Quick Pick Technician:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: staff
                        .where((e) => WorkshopRolePermissionManager.isTechnicianRole(e.role))
                        .map((e) => ActionChip(
                              label: Text(e.name, style: const TextStyle(fontSize: 11)),
                              onPressed: () => setDlg(() => techCtrl.text = e.name),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 6),
                ],
                TextField(controller: techCtrl, decoration: const InputDecoration(labelText: 'Assigned Technician')),
                const SizedBox(height: 8),
                TextField(controller: advisorCtrl, decoration: const InputDecoration(labelText: 'Service Advisor')),
                const SizedBox(height: 8),
                TextField(controller: compCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Complaints / Work Scope')),
                const SizedBox(height: 8),
                TextField(controller: obsCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Technician Observations')),
                const SizedBox(height: 8),
                TextField(controller: deliveryCtrl, decoration: const InputDecoration(labelText: 'Estimated Delivery')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            MotionElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty || regCtrl.text.trim().isEmpty) {
                  _showSnack('Customer name and vehicle reg are required', isError: true);
                  return;
                }
                final matchedBay = bays.where((b) => b.name == selectedBay).firstOrNull;
                final matchedTech = staff
                    .where((e) => e.name.toLowerCase() == techCtrl.text.trim().toLowerCase())
                    .firstOrNull;
                repo.updateJobCardFull(
                  jc.copyWith(
                    customerName: nameCtrl.text.trim(),
                    customerPhone: phoneCtrl.text.trim(),
                    vehicleRegNumber: regCtrl.text.trim().toUpperCase(),
                    vehicleMakeModel: modelCtrl.text.trim(),
                    odometerKm: int.tryParse(odoCtrl.text.trim()) ?? jc.odometerKm,
                    assignedBay: selectedBay,
                    bayId: matchedBay?.id ?? '',
                    assignedTechnician: techCtrl.text.trim(),
                    technicianId: matchedTech?.id ?? jc.technicianId,
                    serviceAdvisorName: advisorCtrl.text.trim(),
                    customerComplaints: compCtrl.text.trim(),
                    technicianObservations: obsCtrl.text.trim(),
                    estimatedDeliveryTime: deliveryCtrl.text.trim(),
                    stage: selectedStage,
                  ),
                );
                Navigator.pop(ctx);
                _showSnack('Updated ${jc.jobCardNumber}');
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    phoneCtrl.dispose();
    regCtrl.dispose();
    modelCtrl.dispose();
    odoCtrl.dispose();
    techCtrl.dispose();
    advisorCtrl.dispose();
    compCtrl.dispose();
    deliveryCtrl.dispose();
    obsCtrl.dispose();
  }

  Future<void> _showAddPartDialog(NandhiRepository repo, JobCard jc) async {
    final stockParts = repo.inventoryItems
        .where((p) => p.workshopId == widget.workshopId && p.stockQuantity > 0)
        .toList();
    bool useCustom = stockParts.isEmpty;
    String? selectedPartId = stockParts.isNotEmpty ? stockParts.first.id : null;
    final qtyCtrl = TextEditingController(text: '1');
    final customNameCtrl = TextEditingController();
    final customPriceCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Add Spare Part', style: TextStyle(fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (stockParts.isNotEmpty) ...[
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Inventory Stock'),
                        selected: !useCustom,
                        onSelected: (_) => setDlg(() => useCustom = false),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Custom Part'),
                        selected: useCustom,
                        onSelected: (_) => setDlg(() => useCustom = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                if (!useCustom && stockParts.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    value: stockParts.any((p) => p.id == selectedPartId)
                        ? selectedPartId
                        : stockParts.first.id,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Select Stock Part'),
                    items: stockParts
                        .map((p) => DropdownMenuItem(
                              value: p.id,
                              child: Text(
                                '${p.name} (Stock: ${p.stockQuantity}) • ₹${p.sellingPrice}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setDlg(() => selectedPartId = v),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Quantity *'),
                  ),
                ] else ...[
                  TextField(
                    controller: customNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Part Name *',
                      hintText: 'e.g. Wiper Blade Pair',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Qty *'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: customPriceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Unit Price (₹) *'),
                        ),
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
              onPressed: () {
                final qty = int.tryParse(qtyCtrl.text.trim()) ?? 1;
                if (qty <= 0) {
                  _showSnack('Quantity must be at least 1', isError: true);
                  return;
                }
                if (!useCustom && stockParts.isNotEmpty) {
                  final part =
                      stockParts.where((p) => p.id == selectedPartId).firstOrNull ?? stockParts.first;
                  final ok = repo.issuePartToJobCard(
                    jc.id,
                    JobCardPartItem(
                      partId: part.id,
                      partName: part.name,
                      quantity: qty,
                      unitPrice: part.sellingPrice,
                      gstRate: part.gstRate.round(),
                      unitCost: part.purchasePrice.round(),
                    ),
                    who: _actorName(repo),
                  );
                  if (!ok) {
                    _showSnack(
                      'Insufficient stock (${part.stockQuantity} ${part.unit} left) for ${part.name}',
                      isError: true,
                    );
                    return;
                  }
                  Navigator.pop(ctx);
                  _showSnack('Issued ${part.name} x$qty');
                } else {
                  final name = customNameCtrl.text.trim();
                  final price = int.tryParse(customPriceCtrl.text.trim()) ?? 0;
                  if (name.isEmpty || price <= 0) {
                    _showSnack('Enter part name and valid price', isError: true);
                    return;
                  }
                  repo.addCustomPartToJobCard(jc.id, name, qty, price);
                  Navigator.pop(ctx);
                  _showSnack('Added $name x$qty (₹${qty * price})');
                }
              },
              child: const Text('Add Spare'),
            ),
          ],
        ),
      ),
    );

    qtyCtrl.dispose();
    customNameCtrl.dispose();
    customPriceCtrl.dispose();
  }

  Future<void> _showEditPartDialog(
    NandhiRepository repo,
    JobCard jc,
    int index,
    JobCardPartItem part,
  ) async {
    final nameCtrl = TextEditingController(text: part.partName);
    final qtyCtrl = TextEditingController(text: part.quantity.toString());
    final priceCtrl = TextEditingController(text: part.unitPrice.toString());

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Spare Part', style: TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Part Name *')),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: qtyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Quantity *'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Unit Price (₹) *'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          MotionElevatedButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
              final price = int.tryParse(priceCtrl.text.trim()) ?? -1;
              if (name.isEmpty || qty <= 0 || price < 0) {
                _showSnack('Enter valid part name, quantity, and price', isError: true);
                return;
              }
              repo.updatePartInJobCard(jc.id, index, partName: name, quantity: qty, unitPrice: price);
              Navigator.pop(ctx);
              _showSnack('Updated $name (x$qty)');
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    qtyCtrl.dispose();
    priceCtrl.dispose();
  }

  Future<void> _showAddOrEditLaborDialog(
    NandhiRepository repo,
    JobCard jc, {
    int? editIndex,
    JobCardLaborItem? existing,
  }) async {
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final hoursCtrl = TextEditingController(text: (existing?.hours ?? 1.0).toString());
    final chargeCtrl = TextEditingController(text: existing != null ? existing.charge.toString() : '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          existing == null ? 'Add Labour Charge' : 'Edit Labour Charge',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Labour Description *',
                  hintText: 'e.g. Brake Overhaul / Wheel Alignment',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: hoursCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Hours'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: chargeCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Charge (₹) *'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          MotionElevatedButton(
            onPressed: () {
              final desc = descCtrl.text.trim();
              final hrs = double.tryParse(hoursCtrl.text.trim()) ?? 1.0;
              final chg = int.tryParse(chargeCtrl.text.trim()) ?? 0;
              if (desc.isEmpty || chg <= 0) {
                _showSnack('Enter description and labour charge amount', isError: true);
                return;
              }
              if (editIndex != null && existing != null) {
                repo.updateLaborInJobCard(jc.id, editIndex, description: desc, hours: hrs, charge: chg);
                Navigator.pop(ctx);
                _showSnack('Updated labour: $desc');
              } else {
                repo.addLaborToJobCard(jc.id, JobCardLaborItem(description: desc, hours: hrs, charge: chg));
                Navigator.pop(ctx);
                _showSnack('Added labour: $desc (₹$chg)');
              }
            },
            child: Text(existing == null ? 'Add Labour' : 'Save Changes'),
          ),
        ],
      ),
    );

    descCtrl.dispose();
    hoursCtrl.dispose();
    chargeCtrl.dispose();
  }

  Future<void> _showAiEstimateDialog(NandhiRepository repo, JobCard jc) async {
    setState(() => _isGeneratingAi = true);
    try {
      final result = await repo.generateAiJobCardEstimate(
        jc.vehicleMakeModel.isNotEmpty ? jc.vehicleMakeModel : jc.vehicleRegNumber,
        jc.customerComplaints,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.auto_awesome, color: NandhiColors.primaryBlue),
              SizedBox(width: 8),
              Expanded(
                child: Text('Smart Workshop Estimate Guide',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: SelectableText(result, style: const TextStyle(fontSize: 13, height: 1.45)),
          ),
          actions: [
            MotionElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _isGeneratingAi = false);
    }
  }

  void _saveAndOptionallySendEstimate(
    NandhiRepository repo,
    JobCard jc,
    Estimate? existingEst,
    JobCardEstimateStatus status,
  ) {
    final discount = int.tryParse(_discountCtrl.text.trim()) ?? 0;
    final calc = repo.calculateEstimateTotals(
      jc.laborItems,
      jc.partsUsed,
      discount: discount,
      isInterstate: _isInterstateGst,
    );
    final est = Estimate(
      id: existingEst?.id ?? 'est_${jc.id}',
      jobCardId: jc.id,
      version: existingEst?.version ?? jc.currentEstimateVersion,
      labourItems: jc.laborItems,
      partItems: jc.partsUsed,
      discount: calc.discount,
      gstAmount: calc.gstAmount,
      cgst: calc.cgst,
      sgst: calc.sgst,
      igst: calc.igst,
      total: calc.grandTotal,
      validTill: '7 Days',
      status: status,
      approvedAt: status == JobCardEstimateStatus.approved
          ? DateTime.now().toIso8601String()
          : existingEst?.approvedAt,
      approvedBy: status == JobCardEstimateStatus.approved ? _actorName(repo) : existingEst?.approvedBy,
      approvedAmount: status == JobCardEstimateStatus.approved ? calc.grandTotal : (existingEst?.approvedAmount ?? 0),
      workshopId: jc.workshopId,
      customerId: jc.customerId,
    );
    repo.saveEstimate(est, who: _actorName(repo));
    _showSnack('Estimate v${est.version} saved as ${status.displayName} (₹${calc.grandTotal})');
  }

  Future<void> _showCancelInvoiceDialog(NandhiRepository repo, Invoice inv) async {
    final reasonCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Cancel ${inv.invoiceNumber}?', style: const TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'GST Compliance Notice: Tax invoices cannot be deleted once generated. Cancelling logs a permanent audit trail.',
                style: TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Cancellation Reason *',
                  hintText: 'e.g. Incorrect GSTIN / Revised estimate approved',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Keep Invoice')),
          MotionElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.errorRed),
            onPressed: () {
              if (reasonCtrl.text.trim().length < 4) {
                _showSnack('Please enter a valid cancellation reason', isError: true);
                return;
              }
              repo.cancelInvoice(inv.invoiceNumber, reasonCtrl.text.trim(), who: _actorName(repo));
              Navigator.pop(ctx);
              _showSnack('Invoice ${inv.invoiceNumber} cancelled');
            },
            child: const Text('Cancel Invoice'),
          ),
        ],
      ),
    );
    reasonCtrl.dispose();
  }

  Future<void> _showRecordPaymentModal(
    NandhiRepository repo,
    JobCard jc,
    Invoice inv,
  ) async {
    final amountCtrl = TextEditingController(
      text: inv.balanceAmount > 0 ? inv.balanceAmount.toString() : '',
    );
    final refCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    var method = PaymentMethod.upi;
    var type = inv.balanceAmount > 0 ? PaymentType.finalSettlement : PaymentType.advance;
    final canRefund = WorkshopRolePermissionManager.canIssueRefunds(repo.activeStaffRole) ||
        repo.authSession.currentUser?.role == UserRole.workshopPartner ||
        repo.authSession.currentUser?.role == UserRole.admin;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Record Payment • ${inv.invoiceNumber}',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Grand Total: ₹${inv.grandTotal} • Paid: ₹${inv.paidAmount} • Balance: ₹${inv.balanceAmount}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount (₹) *'),
                ),
                const SizedBox(height: 12),
                const Text('Payment Method', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: PaymentMethod.values
                      .map((m) => ChoiceChip(
                            label: Text(m.displayName, style: const TextStyle(fontSize: 11.5)),
                            selected: method == m,
                            onSelected: (_) => setDlg(() => method = m),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 12),
                const Text('Payment Type', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: PaymentType.values
                      .where((t) => canRefund || (t != PaymentType.refund && t != PaymentType.creditNote))
                      .map((t) => ChoiceChip(
                            label: Text(t.displayName, style: const TextStyle(fontSize: 11.5)),
                            selected: type == t,
                            onSelected: (_) => setDlg(() => type = t),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: refCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Reference / UTR / Cheque #',
                    hintText: 'Optional for cash, recommended for UPI/Bank',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: (type == PaymentType.refund || type == PaymentType.creditNote)
                        ? 'Refund / Credit Note Reason *'
                        : 'Payment Notes',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            MotionElevatedButton(
              onPressed: () {
                final amt = int.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amt <= 0) {
                  _showSnack('Enter a valid positive payment amount', isError: true);
                  return;
                }
                final idempKey =
                    'pay_${inv.invoiceNumber}_${amt}_${type.name}_${DateTime.now().millisecondsSinceEpoch ~/ 3000}';
                final err = repo.recordPayment(
                  Payment(
                    id: 'pay_${DateTime.now().millisecondsSinceEpoch}',
                    invoiceId: inv.invoiceNumber,
                    amount: amt,
                    method: method,
                    reference: refCtrl.text.trim(),
                    receivedAt: DateTime.now().toIso8601String(),
                    receivedBy: _actorName(repo),
                    type: type,
                    notes: notesCtrl.text.trim(),
                    idempotencyKey: idempKey,
                    workshopId: jc.workshopId,
                    customerId: jc.customerId,
                  ),
                  who: _actorName(repo),
                  userRole: repo.authSession.currentUser?.role ?? UserRole.workshopPartner,
                  reason: notesCtrl.text.trim(),
                );
                if (err != null) {
                  _showSnack(err, isError: true);
                  return;
                }
                Navigator.pop(ctx);
                _showSnack('Recorded ${type.displayName} of ₹$amt via ${method.displayName}');
              },
              child: const Text('Save Payment'),
            ),
          ],
        ),
      ),
    );

    amountCtrl.dispose();
    refCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _confirmDelete(String title, String message, VoidCallback onConfirm) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Text(message),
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
    if (ok == true) onConfirm();
  }

  Future<void> _sharePdfViaWhatsApp(NandhiRepository repo, JobCard jc) async {
    final ws = repo.workshops.where((w) => w.id == widget.workshopId).firstOrNull;
    final bookingForPdf = repo.bookings
            .where((b) =>
                b.id == jc.bookingId ||
                b.jobCardId == jc.id ||
                (jc.vehicleRegNumber.isNotEmpty &&
                    b.vehicle.regNumber.toLowerCase() == jc.vehicleRegNumber.toLowerCase()))
            .firstOrNull ??
        Booking(
          id: jc.id,
          bookingNumber: jc.jobCardNumber,
          customerName: jc.customerName,
          customerPhone: jc.customerPhone,
          workshopId: widget.workshopId,
          workshopName: ws?.name ?? 'Sri Nandhi Car Care',
          workshopPhone: ws?.phone ?? '+919842211223',
          workshopLocality: ws?.locality ?? '',
          vehicle: Vehicle(
            id: 'v_${jc.id}',
            make: jc.vehicleMakeModel,
            model: '',
            year: 2023,
            type: VehicleType.car,
            fuelType: FuelType.petrol,
            regNumber: jc.vehicleRegNumber,
          ),
          services: const [],
          scheduledDate: jc.createdAt.isEmpty ? 'Today' : jc.createdAt,
          scheduledTimeSlot: jc.estimatedDeliveryTime,
          totalAmount: jc.calculatedTotalCost,
          subtotal: jc.calculatedTotalCost,
          createdAt: jc.createdAt,
          timeline: const [],
        );
    try {
      final payload = JobCardPdfGenerator.buildPayload(bookingForPdf, jc);
      final ok = await JobCardPdfGenerator.shareJobCardPdfViaWhatsApp(
        booking: bookingForPdf,
        workshop: ws,
        jobCard: jc,
        payload: payload,
        whatsappMessageText: jc.generateWhatsAppShareText(
          ws?.name ?? 'Sri Nandhi Car Care',
          ws?.phone ?? '+919842211223',
        ),
      );
      _showSnack(
        ok ? 'Job Card PDF ready to share via WhatsApp!' : 'Unable to open WhatsApp share sheet on this device.',
        isError: !ok,
      );
    } catch (err) {
      _showSnack('PDF generation failed: $err', isError: true);
    }
  }

  Future<void> _shareTaxInvoicePdf(NandhiRepository repo, JobCard jc, Invoice inv) async {
    final ws = repo.workshops.where((w) => w.id == widget.workshopId).firstOrNull;
    final ok = await JobCardInvoicePdfGenerator.generateAndShareInvoicePdf(
      invoice: inv,
      jobCard: jc,
      workshop: ws,
    );
    _showSnack(
      ok ? 'Tax Invoice ${inv.invoiceNumber} PDF ready!' : 'Share sheet unavailable on this device.',
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<NandhiRepository>();
    final jc = repo.jobCards.where((j) => j.id == widget.jobCardId).firstOrNull;

    if (jc == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Job Card')),
        body: const Center(child: Text('Job Card not found or deleted.')),
      );
    }

    final est = repo.estimates.where((e) => e.jobCardId == jc.id).firstOrNull;
    if (_initializedEstimateJcId != jc.id) {
      _initializedEstimateJcId = jc.id;
      if (est != null && est.discount > 0) {
        _discountCtrl.text = est.discount.toString();
      }
      if (est != null && est.igst > 0) {
        _isInterstateGst = true;
      }
    }

    final activeInvoice = repo.findInvoiceForJobCard(jc);
    final anyInvoice = activeInvoice ??
        repo.invoices.where((i) => i.jobCardId == jc.id).firstOrNull;
    final invoicePayments = anyInvoice == null
        ? const <Payment>[]
        : repo.payments.where((p) => p.invoiceId == anyInvoice.invoiceNumber).toList();

    final discountVal = int.tryParse(_discountCtrl.text.trim()) ?? 0;
    final calc = repo.calculateEstimateTotals(
      jc.laborItems,
      jc.partsUsed,
      discount: discountVal,
      isInterstate: _isInterstateGst,
    );
    final validNext = _validNextStagesFor(jc.stage);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${jc.jobCardNumber} • ${jc.vehicleRegNumber}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(jc.customerName,
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
        actions: [
          if (activeInvoice != null)
            IconButton(
              tooltip: 'Share Tax Invoice PDF',
              icon: const Icon(Icons.picture_as_pdf_outlined, color: NandhiColors.emeraldGreen),
              onPressed: () => _shareTaxInvoicePdf(repo, jc, activeInvoice),
            ),
          IconButton(
            tooltip: 'Edit Job Card',
            icon: const Icon(Icons.edit_outlined, color: NandhiColors.primaryBlue),
            onPressed: () => _showEditJobCardDialog(repo, jc),
          ),
          IconButton(
            tooltip: 'Delete Job Card',
            icon: const Icon(Icons.delete_outline, color: NandhiColors.errorRed),
            onPressed: () => _confirmDelete(
              'Delete ${jc.jobCardNumber}?',
              'This permanently removes the job card and releases any occupied bay.',
              () {
                repo.deleteJobCard(jc.id);
                if (mounted) Navigator.of(context).pop();
              },
            ),
          ),
        ],
        bottom: MotionTabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: NandhiColors.nandhiRed,
          labelColor: NandhiColors.nandhiRed,
          unselectedLabelColor: Theme.of(context).colorScheme.onSurfaceVariant,
          tabs: [
            const Tab(icon: Icon(Icons.build_circle_outlined, size: 18), text: 'Overview & Stages'),
            Tab(
              icon: const Icon(Icons.request_quote_outlined, size: 18),
              text: 'Estimate & Spares (${jc.partsUsed.length + jc.laborItems.length})',
            ),
            const Tab(icon: Icon(Icons.receipt_long_outlined, size: 18), text: 'Tax Invoice'),
            Tab(
              icon: const Icon(Icons.payments_outlined, size: 18),
              text: 'Payments (${invoicePayments.length})',
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  StatusBadge(text: 'Stage: ${jc.stage.displayName}', color: NandhiColors.primaryBlue),
                  const SizedBox(width: 8),
                  StatusBadge(
                    text: 'Estimate: ${(est?.status.displayName ?? jc.approvalStatus.displayName)}',
                    color: jc.approvalStatus == JobCardApprovalStatus.approved
                        ? NandhiColors.emeraldGreen
                        : NandhiColors.accentOrange,
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(
                    text: 'Payment: ${jc.paymentStatus.displayName}',
                    color: jc.paymentStatus == JobCardPaymentStatus.paid
                        ? NandhiColors.emeraldGreen
                        : (jc.paymentStatus == JobCardPaymentStatus.partial
                            ? NandhiColors.accentOrange
                            : NandhiColors.errorRed),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(
                    text: 'Bay: ${jc.assignedBay.isEmpty ? "Unassigned" : jc.assignedBay}',
                    color: NandhiColors.secondaryNavy,
                  ),
                ],
              ),
            ),
          ),
          if (jc.isAdditionalWorkFlagged)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: NandhiColors.warningAmberBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: NandhiColors.amberWarning.withOpacity(0.6)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: NandhiColors.accentOrange),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Additional Work Flagged',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF92400E)),
                        ),
                        Text(
                          jc.additionalWorkNotes.isNotEmpty
                              ? jc.additionalWorkNotes
                              : 'Extra work requires customer approval before execution.',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF78350F)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(repo, jc, validNext),
                _buildEstimateTab(repo, jc, est, calc),
                _buildInvoiceTab(repo, jc, anyInvoice, calc),
                _buildPaymentsTab(repo, jc, anyInvoice, invoicePayments),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(
    NandhiRepository repo,
    JobCard jc,
    List<JobCardStage> validNext,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
                    HsrpNumberPlate(regNumber: jc.vehicleRegNumber),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            jc.vehicleMakeModel.isEmpty ? 'Workshop Vehicle' : jc.vehicleMakeModel,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                          Text(
                            '${jc.source.displayName} • Check-in: ${jc.checkInAt}',
                            style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _infoRow(Icons.person_outline, 'Customer',
                    '${jc.customerName}${jc.customerPhone.isNotEmpty ? " • ${jc.customerPhone}" : ""}'),
                _infoRow(Icons.garage_outlined, 'Assigned Bay', jc.assignedBay.isEmpty ? 'Unassigned' : jc.assignedBay),
                _infoRow(Icons.engineering_outlined, 'Technician',
                    jc.assignedTechnician.isEmpty ? 'Unassigned' : jc.assignedTechnician),
                _infoRow(Icons.support_agent_outlined, 'Service Advisor', jc.serviceAdvisorName),
                _infoRow(Icons.speed_outlined, 'Odometer & Fuel', '${jc.odometerKm} km • Fuel ${jc.fuelLevel}'),
                _infoRow(Icons.schedule_outlined, 'Promised Delivery', jc.estimatedDeliveryTime),
                if (jc.customerComplaints.isNotEmpty) ...[
                  const Divider(height: 18),
                  const Text('Complaints & Work Scope',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                  const SizedBox(height: 4),
                  Text(jc.customerComplaints, style: const TextStyle(fontSize: 13)),
                ],
                if (jc.technicianObservations.isNotEmpty) ...[
                  const Divider(height: 18),
                  const Text('Technician Observations',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: NandhiColors.primaryBlue)),
                  const SizedBox(height: 4),
                  Text(jc.technicianObservations, style: const TextStyle(fontSize: 13)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Intake Condition & 40-Point Accessories Checklist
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
                const Text('Vehicle Check-In & Inventory Condition',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _checkPill('Spare Wheel', jc.spareWheelPresent),
                    _checkPill('Toolkit / Jack', jc.toolkitPresent),
                    _checkPill('Floor Mats', jc.floorMatsPresent),
                    _checkPill('Music System', jc.musicSystemPresent),
                    ...jc.conditionChecklist.entries.map((e) => _checkPill(e.key, e.value)),
                  ],
                ),
                if (jc.scratchesReport.isNotEmpty || jc.conditionNotes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Body Inspection: ${jc.conditionNotes.isNotEmpty ? jc.conditionNotes : jc.scratchesReport}',
                    style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
                if (jc.photos.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Intake Photos Attached: ${jc.photos.length} photo(s)',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: NandhiColors.primaryBlue),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Workflow Stage Flow & Audit Gate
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
                const Text('Workflow Stage Control',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                const SizedBox(height: 10),
                if (validNext.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: validNext.asMap().entries.map((entry) {
                      final isPrimary = entry.key == 0;
                      final st = entry.value;
                      return isPrimary
                          ? MotionElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: NandhiColors.nandhiRed,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => _transitionStage(repo, jc, st),
                              icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                              label: Text('Next: ${st.displayName}'),
                            )
                          : MotionOutlinedButton.icon(
                              onPressed: () => _transitionStage(repo, jc, st),
                              icon: const Icon(Icons.alt_route, size: 16),
                              label: Text(st.displayName),
                            );
                    }).toList(),
                  )
                else
                  StatusBadge(
                    text: 'Job Card ${jc.stage.displayName}',
                    color: jc.stage == JobCardStage.cancelled || jc.stage == JobCardStage.rejected
                        ? NandhiColors.errorRed
                        : NandhiColors.emeraldGreen,
                  ),
                if (jc.stage.isActiveFloorStage) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: MotionOutlinedButton.icon(
                          style: OutlinedButton.styleFrom(foregroundColor: NandhiColors.accentOrange),
                          onPressed: () => _showFlagAdditionalWorkDialog(repo, jc),
                          icon: const Icon(Icons.flag_outlined, size: 17),
                          label: const Text('Flag Extra Work'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MotionOutlinedButton.icon(
                          style: OutlinedButton.styleFrom(foregroundColor: NandhiColors.errorRed),
                          onPressed: () => _transitionStage(repo, jc, JobCardStage.cancelled),
                          icon: const Icon(Icons.cancel_outlined, size: 17),
                          label: const Text('Cancel Job'),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                const Text('Jump to workflow stage (backward moves require audit reason):',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    JobCardStage.checkIn,
                    JobCardStage.inspection,
                    JobCardStage.estimatePrepared,
                    JobCardStage.awaitingCustomerApproval,
                    JobCardStage.approved,
                    JobCardStage.inProgress,
                    JobCardStage.qualityCheck,
                    JobCardStage.readyForDelivery,
                    JobCardStage.delivered,
                    JobCardStage.closed,
                  ].map((st) {
                    final isCurrent = jc.stage == st;
                    return ChoiceChip(
                      label: Text(st.displayName, style: const TextStyle(fontSize: 11.5)),
                      selected: isCurrent,
                      onSelected: (_) {
                        if (!isCurrent) _transitionStage(repo, jc, st);
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Share PDF + Edit Row
        Row(
          children: [
            Expanded(
              child: MotionOutlinedButton.icon(
                onPressed: () => _showEditJobCardDialog(repo, jc),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit Details'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MotionElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _sharePdfViaWhatsApp(repo, jc),
                icon: const Icon(Icons.picture_as_pdf, size: 18),
                label: const Text('PDF + WhatsApp'),
              ),
            ),
          ],
        ),

        if (jc.stageHistory.isNotEmpty) ...[
          const SizedBox(height: 14),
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
                  const Text('Stage Audit History',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                  const SizedBox(height: 8),
                  ...jc.stageHistory.reversed.take(8).map(
                        (h) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.history, size: 15, color: NandhiColors.primaryBlue),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${h.stage.displayName} • ${h.changedBy}',
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                                    ),
                                    Text(
                                      '${h.changedAt}${h.reason.isNotEmpty ? " — ${h.reason}" : ""}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEstimateTab(
    NandhiRepository repo,
    JobCard jc,
    Estimate? est,
    EstimateCalculatedResult calc,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Estimate Header + AI + Send Controls
        Card(
          elevation: 0,
          color: NandhiColors.primaryBlueSoft.withOpacity(0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: NandhiColors.primaryBlue.withOpacity(0.25)),
          ),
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
                            'Estimate v${est?.version ?? jc.currentEstimateVersion}',
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                          ),
                          Text(
                            'Status: ${est?.status.displayName ?? jc.approvalStatus.displayName}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    MotionOutlinedButton.icon(
                      onPressed: _isGeneratingAi ? null : () => _showAiEstimateDialog(repo, jc),
                      icon: _isGeneratingAi
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.auto_awesome, size: 16),
                      label: Text(_isGeneratingAi ? 'Thinking...' : 'AI Estimate'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    MotionElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.primaryBlue),
                      onPressed: () => _saveAndOptionallySendEstimate(
                          repo, jc, est, JobCardEstimateStatus.sent),
                      icon: const Icon(Icons.send_outlined, size: 16),
                      label: const Text('Send to Customer'),
                    ),
                    MotionOutlinedButton.icon(
                      onPressed: () => _saveAndOptionallySendEstimate(
                          repo, jc, est, JobCardEstimateStatus.approved),
                      icon: const Icon(Icons.check_circle_outline, size: 16, color: NandhiColors.emeraldGreen),
                      label: const Text('Mark Approved'),
                    ),
                    MotionOutlinedButton.icon(
                      onPressed: () => _saveAndOptionallySendEstimate(
                          repo, jc, est, JobCardEstimateStatus.draft),
                      icon: const Icon(Icons.save_outlined, size: 16),
                      label: const Text('Save Draft'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // SPARE PARTS SECTION
        Row(
          children: [
            Expanded(
              child: Text(
                'Spare Parts & Consumables (${jc.partsUsed.length})',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
            ),
            MotionElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: NandhiColors.nandhiRed,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              onPressed: () => _showAddPartDialog(repo, jc),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Spare', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (jc.partsUsed.isEmpty)
          Card(
            elevation: 0,
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Text('No spare parts added yet. Tap "Add Spare" to issue from inventory or add a custom part.'),
            ),
          )
        else
          ...jc.partsUsed.asMap().entries.map((entry) {
            final idx = entry.key;
            final p = entry.value;
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.partName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                          Text(
                            'Qty: ${p.quantity} × ₹${p.unitPrice} • HSN ${p.hsnSac}',
                            style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    Text('₹${p.totalPrice}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    IconButton(
                      tooltip: 'Edit Spare Part',
                      icon: const Icon(Icons.edit_outlined, size: 20, color: NandhiColors.accentOrange),
                      onPressed: () => _showEditPartDialog(repo, jc, idx, p),
                    ),
                    IconButton(
                      tooltip: 'Delete Spare Part',
                      icon: const Icon(Icons.delete_outline, size: 20, color: NandhiColors.errorRed),
                      onPressed: () => _confirmDelete(
                        'Delete Spare Part?',
                        'Remove "${p.partName}" (Qty ${p.quantity}, ₹${p.totalPrice}) from ${jc.jobCardNumber}? Stock will be restored automatically.',
                        () {
                          repo.removePartFromJobCard(jc.id, idx);
                          _showSnack('Removed ${p.partName}');
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

        const SizedBox(height: 16),

        // LABOUR SECTION
        Row(
          children: [
            Expanded(
              child: Text(
                'Labour & Service Charges (${jc.laborItems.length})',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
            ),
            MotionElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: NandhiColors.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              onPressed: () => _showAddOrEditLaborDialog(repo, jc),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Labour', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (jc.laborItems.isEmpty)
          Card(
            elevation: 0,
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Text('No labour operations added yet. Tap "Add Labour" to add service charges.'),
            ),
          )
        else
          ...jc.laborItems.asMap().entries.map((entry) {
            final idx = entry.key;
            final l = entry.value;
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.description, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                          Text(
                            '${l.hours} hrs • SAC ${l.hsnSac}',
                            style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    Text('₹${l.charge}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    IconButton(
                      tooltip: 'Edit Labour',
                      icon: const Icon(Icons.edit_outlined, size: 20, color: NandhiColors.accentOrange),
                      onPressed: () => _showAddOrEditLaborDialog(repo, jc, editIndex: idx, existing: l),
                    ),
                    IconButton(
                      tooltip: 'Delete Labour',
                      icon: const Icon(Icons.delete_outline, size: 20, color: NandhiColors.errorRed),
                      onPressed: () => _confirmDelete(
                        'Delete Labour Charge?',
                        'Remove "${l.description}" (₹${l.charge}) from ${jc.jobCardNumber}?',
                        () {
                          repo.removeLaborFromJobCard(jc.id, idx);
                          _showSnack('Removed ${l.description}');
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

        const SizedBox(height: 16),

        // DISCOUNT + GST BREAKDOWN CARD
        Card(
          elevation: 0,
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.55),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _discountCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Discount (₹)',
                          isDense: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: _isInterstateGst,
                          onChanged: (v) => setState(() => _isInterstateGst = v ?? false),
                        ),
                        const Text('IGST 18%', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _totalRow('Spare Parts Subtotal', '₹${calc.partsTotal}'),
                const SizedBox(height: 4),
                _totalRow('Labour Charges Subtotal', '₹${calc.labourTotal}'),
                if (calc.discount > 0) ...[
                  const SizedBox(height: 4),
                  _totalRow('Discount Applied', '-₹${calc.discount}'),
                ],
                const SizedBox(height: 4),
                _totalRow('Taxable Subtotal', '₹${calc.subtotal}'),
                const SizedBox(height: 4),
                if (calc.igst > 0)
                  _totalRow('IGST (18%)', '₹${calc.igst}')
                else ...[
                  _totalRow('CGST (9%)', '₹${calc.cgst}'),
                  const SizedBox(height: 4),
                  _totalRow('SGST (9%)', '₹${calc.sgst}'),
                ],
                const Divider(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Grand Estimate Total (incl. GST)',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                    Text('₹${calc.grandTotal}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            color: NandhiColors.emeraldGreen)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: MotionElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
            ),
            onPressed: () => _sharePdfViaWhatsApp(repo, jc),
            icon: const Icon(Icons.picture_as_pdf, size: 17),
            label: const Text('Share Job Card PDF + WhatsApp'),
          ),
        ),
      ],
    );
  }

  Widget _buildInvoiceTab(
    NandhiRepository repo,
    JobCard jc,
    Invoice? inv,
    EstimateCalculatedResult calc,
  ) {
    final isCancelled = inv?.status == InvoiceStatus.cancelled;
    if (inv == null || isCancelled) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (inv != null && isCancelled) ...[
            Card(
              elevation: 0,
              color: NandhiColors.errorRedBg,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Previous Invoice #${inv.invoiceNumber} Was Cancelled',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: NandhiColors.errorRed),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Cancelled tax invoices remain archived for GST audit compliance. You can issue a fresh Tax Invoice below.',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Theme.of(context).dividerColor),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.receipt_long_outlined, color: NandhiColors.primaryBlue),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text('Generate GST Tax Invoice',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Current Job Card Taxable Base: ₹${calc.subtotal} • Estimated Grand Total: ₹${calc.grandTotal}',
                    style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _customerGstinCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Customer GSTIN (Optional - B2B only)',
                      hintText: 'e.g. 33AABCU9603R1ZM',
                    ),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _isInterstateGst,
                    onChanged: (v) => setState(() => _isInterstateGst = v ?? false),
                    title: const Text('Inter-state Supply (18% IGST)', style: TextStyle(fontSize: 13.5)),
                    subtitle: const Text('Leave unchecked for intra-state 9% CGST + 9% SGST',
                        style: TextStyle(fontSize: 12)),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: MotionElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: NandhiColors.nandhiRed,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () {
                        final created = repo.generateInvoiceFromJobCard(
                          jc.id,
                          customerGstin: _customerGstinCtrl.text.trim().toUpperCase(),
                          isInterstate: _isInterstateGst,
                          who: _actorName(repo),
                        );
                        if (created != null) {
                          _showSnack('Generated Tax Invoice ${created.invoiceNumber}');
                        }
                      },
                      icon: const Icon(Icons.receipt),
                      label: const Text('Generate Tax Invoice', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Theme.of(context).dividerColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(inv.invoiceNumber,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                          Text('Issued: ${inv.date} • GSTIN: ${inv.workshopGstin}',
                              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    StatusBadge(
                      text: inv.isPaid ? 'PAID' : 'DUE ₹${inv.balanceAmount}',
                      color: inv.isPaid ? NandhiColors.emeraldGreen : NandhiColors.errorRed,
                    ),
                  ],
                ),
                if (inv.customerGstin.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('Customer GSTIN: ${inv.customerGstin}',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                ],
                const Divider(height: 20),
                if (inv.items.isNotEmpty) ...[
                  const Text('Line Items (HSN / SAC)',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  const SizedBox(height: 8),
                  ...inv.items.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${item.description} (${item.itemType} • ${item.hsnSac})',
                                style: const TextStyle(fontSize: 12.5),
                              ),
                            ),
                            Text('₹${item.total}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          ],
                        ),
                      )),
                  const Divider(height: 18),
                ],
                _totalRow('Parts Total', '₹${inv.partsTotal}'),
                const SizedBox(height: 4),
                _totalRow('Labour Total', '₹${inv.labourTotal}'),
                if (inv.discount > 0) ...[
                  const SizedBox(height: 4),
                  _totalRow('Discount', '-₹${inv.discount}'),
                ],
                const SizedBox(height: 4),
                _totalRow('Taxable Subtotal', '₹${inv.subtotal}'),
                const SizedBox(height: 4),
                if (inv.igst > 0)
                  _totalRow('IGST (18%)', '₹${inv.igst}')
                else ...[
                  _totalRow('CGST (9%)', '₹${inv.cgst}'),
                  const SizedBox(height: 4),
                  _totalRow('SGST (9%)', '₹${inv.sgst}'),
                ],
                const Divider(height: 18),
                _totalRow('Grand Total', '₹${inv.grandTotal}', bold: true),
                const SizedBox(height: 4),
                _totalRow('Amount Paid', '₹${inv.paidAmount}'),
                const SizedBox(height: 4),
                _totalRow('Balance Due', '₹${inv.balanceAmount}', bold: true),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: MotionElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: NandhiColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    onPressed: () => _shareTaxInvoicePdf(repo, jc, inv),
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Generate & Share PDF Bill'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: MotionOutlinedButton.icon(
                        onPressed: () => _tabController.animateTo(3),
                        icon: const Icon(Icons.payments_outlined, size: 17),
                        label: const Text('Go to Payments'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MotionOutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: NandhiColors.errorRed),
                        onPressed: () => _showCancelInvoiceDialog(repo, inv),
                        icon: const Icon(Icons.cancel_outlined, size: 17),
                        label: const Text('Cancel Invoice'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          elevation: 0,
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
          child: const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'GST Audit Notice: Tax invoices cannot be deleted once issued. Use "Cancel Invoice" with an audit reason if revisions are required.',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentsTab(
    NandhiRepository repo,
    JobCard jc,
    Invoice? inv,
    List<Payment> payments,
  ) {
    if (inv == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.receipt_long_outlined, size: 48, color: NandhiColors.primaryBlue),
              const SizedBox(height: 12),
              const Text('Generate a Tax Invoice First',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 6),
              const Text(
                'Generate the GST Tax Invoice in the Tax Invoice tab before recording customer payments.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 14),
              MotionElevatedButton(
                onPressed: () => _tabController.animateTo(2),
                child: const Text('Open Tax Invoice Tab'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 0,
          color: inv.balanceAmount == 0
              ? NandhiColors.successGreenBg
              : NandhiColors.warningAmberBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Invoice #${inv.invoiceNumber}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: NandhiColors.secondaryNavy),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Balance Due',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: NandhiColors.secondaryNavy)),
                    Text(
                      '₹${inv.balanceAmount}',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 22,
                        color: inv.balanceAmount == 0 ? NandhiColors.successGreenDark : NandhiColors.errorRed,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Total: ₹${inv.grandTotal} • Collected: ₹${inv.paidAmount}',
                  style: const TextStyle(fontSize: 12.5, color: NandhiColors.textSecondary),
                ),
                if (inv.status != InvoiceStatus.cancelled) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: MotionElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: NandhiColors.nandhiRed,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _showRecordPaymentModal(repo, jc, inv),
                      icon: const Icon(Icons.add_card_outlined, size: 18),
                      label: Text(
                        inv.balanceAmount > 0 ? 'Record Payment (₹${inv.balanceAmount})' : 'Record Refund / Credit Note',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Payment Ledger (${payments.length})',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
        const SizedBox(height: 8),
        if (payments.isEmpty)
          Card(
            elevation: 0,
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Text('No payments recorded for this invoice yet.'),
            ),
          )
        else
          ...payments.map((p) {
            final isRefund = p.type == PaymentType.refund || p.type == PaymentType.creditNote;
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isRefund
                      ? NandhiColors.errorRedBg
                      : NandhiColors.successGreenBg,
                  child: Icon(
                    isRefund ? Icons.undo : Icons.payments_outlined,
                    color: isRefund ? NandhiColors.errorRed : NandhiColors.emeraldGreen,
                  ),
                ),
                title: Text(
                  '${isRefund ? '-' : '+'}₹${p.amount} • ${p.method.displayName}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                subtitle: Text(
                  '${p.type.displayName}${p.reference.isNotEmpty ? " • Ref: ${p.reference}" : ""}\nBy ${p.receivedBy}${p.notes.isNotEmpty ? " • ${p.notes}" : ""}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _checkPill(String label, bool present) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: present ? NandhiColors.successGreenBg : NandhiColors.errorRedBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '${present ? "✓" : "✗"} $label',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: present ? NandhiColors.successGreenDark : NandhiColors.errorRed,
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: NandhiColors.primaryBlue),
          const SizedBox(width: 8),
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _totalRow(String label, String value, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: bold ? 14 : 13,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            fontSize: bold ? 15 : 13.5,
          ),
        ),
      ],
    );
  }
}
