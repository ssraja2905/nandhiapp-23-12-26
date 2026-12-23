import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/models.dart';
import '../../../models/permissions_models.dart';
import '../../../repository/nandhi_repository.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../widgets/brand_widgets.dart';
import '../job_card_detail_screen.dart';
import '../../../widgets/nandhi_dropin_motion.dart';
import '../../../widgets/nandhi_motion_widgets.dart';

class JobCardsSubTab extends StatefulWidget {
  final NandhiRepository repo;
  final String workshopId;
  final List<JobCard> jobCards;
  final List<Booking> activeUnlinkedBookings;
  final List<WorkshopEmployee> employees;
  final List<WorkshopBay> bays;
  final List<SparePartInventoryItem> inventory;
  final bool isTechnician;
  final String? activeTechEmployeeId;
  final VoidCallback onAddNew;

  const JobCardsSubTab({
    super.key,
    required this.repo,
    required this.workshopId,
    required this.jobCards,
    required this.activeUnlinkedBookings,
    required this.employees,
    required this.bays,
    required this.inventory,
    required this.isTechnician,
    required this.activeTechEmployeeId,
    required this.onAddNew,
  });

  @override
  State<JobCardsSubTab> createState() => _JobCardsSubTabState();
}

class _JobCardsSubTabState extends State<JobCardsSubTab> {
  int _viewMode = 0; // 0: Floor View, 1: Technician View
  String _selectedTechId = '';
  final Set<String> _obsOpenIds = {};
  final Map<String, TextEditingController> _obsCtrls = {};

  List<WorkshopEmployee> get _technicians {
    final list = widget.employees.where((e) {
      return e.isActive &&
          (WorkshopRolePermissionManager.isTechnicianRole(e.role) ||
              e.role == EmployeeRole.detailerWasher ||
              e.role == EmployeeRole.helper);
    }).toList();
    return list.isNotEmpty ? list : widget.employees.where((e) => e.isActive).toList();
  }

  @override
  void initState() {
    super.initState();
    _viewMode = widget.isTechnician ? 1 : 0;
    _selectedTechId = widget.activeTechEmployeeId ?? _technicians.firstOrNull?.id ?? '';
  }

  @override
  void didUpdateWidget(covariant JobCardsSubTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isTechnician && _viewMode != 1) {
      _viewMode = 1;
    }
    if (!widget.isTechnician && oldWidget.isTechnician) {
      _viewMode = 0;
    }
    if (widget.isTechnician && (widget.activeTechEmployeeId ?? '').isNotEmpty) {
      _selectedTechId = widget.activeTechEmployeeId!;
    }
  }

  @override
  void dispose() {
    for (final c in _obsCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerForObs(JobCard jc) {
    return _obsCtrls.putIfAbsent(
      jc.id,
      () => TextEditingController(text: jc.technicianObservations),
    );
  }

  void _openJobCardDetail(String jobCardId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => JobCardDetailScreen(
          workshopId: widget.workshopId,
          jobCardId: jobCardId,
        ),
      ),
    );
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

  JobCardStage? _nextStageFor(JobCardStage s) {
    switch (s) {
      case JobCardStage.draft:
        return JobCardStage.checkIn;
      case JobCardStage.checkIn:
        return JobCardStage.inspection;
      case JobCardStage.inspection:
        return JobCardStage.estimatePrepared;
      case JobCardStage.estimatePrepared:
        return JobCardStage.awaitingCustomerApproval;
      case JobCardStage.awaitingCustomerApproval:
        return JobCardStage.approved;
      case JobCardStage.approved:
      case JobCardStage.approvedEstimate:
        return JobCardStage.inProgress;
      case JobCardStage.inProgress:
      case JobCardStage.sparesFitted:
        return JobCardStage.qualityCheck;
      case JobCardStage.qualityCheck:
        return JobCardStage.readyForDelivery;
      case JobCardStage.readyForDelivery:
        return JobCardStage.delivered;
      case JobCardStage.delivered:
        return JobCardStage.closed;
      case JobCardStage.closed:
      case JobCardStage.cancelled:
      case JobCardStage.rejected:
        return null;
    }
  }

  Future<void> _showIssueSparesDialog(JobCard jc) async {
    if (widget.inventory.isEmpty) {
      _showSnack('No spare parts available in inventory.', isError: true);
      return;
    }
    SparePartInventoryItem? selected = widget.inventory.first;
    final qtyCtrl = TextEditingController(text: '1');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Issue Spare Part to ${jc.jobCardNumber}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          content: SizedBox(
            width: double.maxFinite,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select parts from live inventory. Stock deducts in real time.',
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      itemCount: widget.inventory.length,
                      itemBuilder: (_, i) {
                        final p = widget.inventory[i];
                        final sel = selected?.id == p.id;
                        return ListTile(
                          dense: true,
                          selected: sel,
                          selectedTileColor: NandhiColors.nandhiRed.withOpacity(0.08),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          subtitle: Text('In Stock: ${p.stockQuantity} ${p.unit} • ₹${p.sellingPrice}'),
                          trailing: sel ? const Icon(Icons.check, color: NandhiColors.nandhiRed) : null,
                          onTap: () => setDlg(() => selected = p),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Quantity to Issue'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            MotionElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.emeraldGreen, foregroundColor: Colors.white),
              onPressed: () {
                final part = selected;
                final qty = int.tryParse(qtyCtrl.text.trim()) ?? 1;
                if (part == null || qty <= 0) return;
                final item = JobCardPartItem(
                  partId: part.id,
                  partName: part.name,
                  quantity: qty,
                  unitPrice: part.sellingPrice,
                  gstRate: part.gstRate.round(),
                  unitCost: part.purchasePrice.round(),
                );
                final ok = widget.repo.issuePartToJobCard(
                  jc.id,
                  item,
                  who: widget.isTechnician ? 'Technician' : 'Store Keeper',
                );
                Navigator.pop(ctx);
                _showSnack(
                  ok ? 'Issued ${part.name} (x$qty) to ${jc.jobCardNumber}' : 'Insufficient stock for ${part.name}',
                  isError: !ok,
                );
              },
              child: const Text('Issue & Deduct Stock'),
            ),
          ],
        ),
      ),
    );
    qtyCtrl.dispose();
  }

  Future<void> _showEditJobCardDialog(JobCard jc) async {
    final nameCtrl = TextEditingController(text: jc.customerName);
    final phoneCtrl = TextEditingController(text: jc.customerPhone);
    final regCtrl = TextEditingController(text: jc.vehicleRegNumber);
    final modelCtrl = TextEditingController(text: jc.vehicleMakeModel);
    final odoCtrl = TextEditingController(text: jc.odometerKm.toString());
    final compCtrl = TextEditingController(text: jc.customerComplaints);
    final deliveryCtrl = TextEditingController(text: jc.estimatedDeliveryTime);
    final estCtrl = TextEditingController(text: jc.totalEstimatedCost.toString());

    String assignedBay = jc.assignedBay;
    String assignedTech = jc.assignedTechnician;
    JobCardStage stage = jc.stage;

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
                TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Customer Phone')),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: TextField(controller: regCtrl, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Reg No *'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: odoCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Odo KM'))),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(controller: modelCtrl, decoration: const InputDecoration(labelText: 'Vehicle Make & Model')),
                const SizedBox(height: 8),
                DropdownButtonFormField<JobCardStage>(
                  value: stage,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Workflow Stage'),
                  items: JobCardStage.values
                      .map((s) => DropdownMenuItem(value: s, child: Text(s.displayName)))
                      .toList(),
                  onChanged: (v) => setDlg(() => stage = v ?? jc.stage),
                ),
                const SizedBox(height: 8),
                if (widget.bays.isNotEmpty) ...[
                  const Text('Bay Allocation:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: widget.bays.map((b) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            selected: assignedBay.toLowerCase() == b.name.toLowerCase(),
                            label: Text(b.name, style: const TextStyle(fontSize: 11)),
                            onSelected: (_) => setDlg(() => assignedBay = b.name),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                if (_technicians.isNotEmpty) ...[
                  const Text('Technician:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _technicians.map((emp) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            selected: assignedTech.toLowerCase() == emp.name.toLowerCase(),
                            label: Text(emp.name, style: const TextStyle(fontSize: 11)),
                            onSelected: (_) => setDlg(() => assignedTech = emp.name),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                TextField(controller: compCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Customer Complaints / Scope')),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: TextField(controller: deliveryCtrl, decoration: const InputDecoration(labelText: 'Est. Delivery'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: estCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Est. ₹'))),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            MotionElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty || regCtrl.text.trim().isEmpty) {
                  _showSnack('Customer Name and Reg No are required', isError: true);
                  return;
                }
                final matchingBay = widget.bays.where((b) => b.name.toLowerCase() == assignedBay.toLowerCase()).firstOrNull;
                final matchingTech = widget.employees.where((e) => e.name.toLowerCase() == assignedTech.toLowerCase()).firstOrNull;
                widget.repo.updateJobCardFull(
                  jc.copyWith(
                    customerName: nameCtrl.text.trim(),
                    customerPhone: phoneCtrl.text.trim(),
                    vehicleRegNumber: regCtrl.text.trim().toUpperCase(),
                    vehicleMakeModel: modelCtrl.text.trim(),
                    odometerKm: int.tryParse(odoCtrl.text.trim()) ?? jc.odometerKm,
                    assignedBay: assignedBay.trim(),
                    bayId: matchingBay?.id ?? jc.bayId,
                    assignedTechnician: assignedTech.trim(),
                    technicianId: matchingTech?.id ?? jc.technicianId,
                    stage: stage,
                    customerComplaints: compCtrl.text.trim(),
                    estimatedDeliveryTime: deliveryCtrl.text.trim(),
                    totalEstimatedCost: int.tryParse(estCtrl.text.trim()) ?? jc.totalEstimatedCost,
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
    compCtrl.dispose();
    deliveryCtrl.dispose();
    estCtrl.dispose();
  }

  Future<void> _confirmDeleteJobCard(JobCard jc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Job Card?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text('Delete ${jc.jobCardNumber} for ${jc.customerName} (${jc.vehicleRegNumber})?'),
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
      widget.repo.deleteJobCard(jc.id);
      _showSnack('Deleted ${jc.jobCardNumber}');
    }
  }

  Color _stageColor(JobCardStage s) {
    switch (s) {
      case JobCardStage.closed:
      case JobCardStage.delivered:
        return NandhiColors.emeraldGreen;
      case JobCardStage.cancelled:
      case JobCardStage.rejected:
        return NandhiColors.errorRed;
      case JobCardStage.qualityCheck:
      case JobCardStage.readyForDelivery:
        return const Color(0xFF7C3AED);
      default:
        return NandhiColors.primaryBlue;
    }
  }

  Color _approvalColor(JobCardApprovalStatus s) {
    switch (s) {
      case JobCardApprovalStatus.approved:
        return NandhiColors.emeraldGreen;
      case JobCardApprovalStatus.rejected:
        return NandhiColors.errorRed;
      case JobCardApprovalStatus.pendingCustomer:
        return NandhiColors.accentOrange;
      case JobCardApprovalStatus.draft:
        return Colors.grey;
    }
  }

  Color _paymentColor(JobCardPaymentStatus s) {
    switch (s) {
      case JobCardPaymentStatus.paid:
        return NandhiColors.emeraldGreen;
      case JobCardPaymentStatus.partial:
        return NandhiColors.accentOrange;
      case JobCardPaymentStatus.pending:
        return NandhiColors.errorRed;
      case JobCardPaymentStatus.refunded:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final techs = _technicians;
    final activeTech = techs.where((t) => t.id == _selectedTechId).firstOrNull ?? techs.firstOrNull;
    final displayed = (_viewMode == 0 || widget.isTechnician)
        ? widget.jobCards
        : widget.jobCards.where((jc) {
            return jc.technicianId == _selectedTechId ||
                (activeTech != null && jc.assignedTechnician.toLowerCase() == activeTech.name.toLowerCase());
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header + Create JC button
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.isTechnician ? 'My Assigned Job Cards' : 'Digital Job Cards & Floor Control',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  Text(
                    widget.isTechnician
                        ? 'Bay task actions, inspection notes & spare requisitions'
                        : 'Live garage operations, bay actions & invoicing',
                    style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (!widget.isTechnician)
              MotionElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
                onPressed: widget.onAddNew,
                icon: const Icon(Icons.add, size: 17),
                label: const Text('Create JC'),
              ),
          ],
        ),
        const SizedBox(height: 8),

        // Floor View vs Technician View toggle (hidden when locked to Technician RBAC)
        if (!widget.isTechnician) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  selected: _viewMode == 0,
                  avatar: const Icon(Icons.dashboard_outlined, size: 15),
                  label: Text('Floor View (${widget.jobCards.length})', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                  onSelected: (_) => setState(() => _viewMode = 0),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  selected: _viewMode == 1,
                  avatar: const Icon(Icons.engineering_outlined, size: 15),
                  label: const Text('Technician View', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                  onSelected: (_) => setState(() => _viewMode = 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],

        // Technician Picker when Floor manager previews Tech View
        if (_viewMode == 1 && !widget.isTechnician && techs.isNotEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: NandhiColors.primaryBlueSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Select Technician:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: NandhiColors.primaryBlue)),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: techs.map((t) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          selected: t.id == activeTech?.id,
                          label: Text(t.name, style: const TextStyle(fontSize: 11.5)),
                          onSelected: (_) => setState(() => _selectedTechId = t.id),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Empty State
        if (displayed.isEmpty && (widget.isTechnician || _viewMode != 0 || widget.activeUnlinkedBookings.isEmpty))
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.assignment_late_outlined, size: 36, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    const SizedBox(height: 8),
                    Text(
                      _viewMode == 1
                          ? 'No jobs currently assigned to ${activeTech?.name ?? "this technician"}.'
                          : 'No job cards available.',
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ),

        // Unlinked Active Bookings Queue (Floor View)
        if (_viewMode == 0 && !widget.isTechnician && widget.activeUnlinkedBookings.isNotEmpty) ...[
          Row(
            children: [
              const Icon(Icons.event_available, size: 16, color: NandhiColors.primaryBlue),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Active Workshop Jobs (${widget.activeUnlinkedBookings.length})',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: NandhiColors.primaryBlue),
                ),
              ),
              Text('Synced from Bookings', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          ),
          const SizedBox(height: 6),
          ...widget.activeUnlinkedBookings.map((b) {
            final svcNames = b.services.map((s) => s.name).join(', ');
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  final jc = widget.repo.ensureJobCardForBooking(b);
                  _openJobCardDetail(jc.id);
                },
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(b.bookingNumber, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5)),
                          const SizedBox(width: 6),
                          const StatusBadge(text: 'WORKSHOP JOB', color: NandhiColors.primaryBlue),
                          const Spacer(),
                          StatusBadge(text: b.status.display, color: NandhiColors.accentOrange),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('${b.customerName} • ${b.customerPhone}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                      Text(
                        'Vehicle: ${b.vehicle.make} ${b.vehicle.model} • ${b.vehicle.regNumber}',
                        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      Text(
                        'Services: ${svcNames.isEmpty ? "General Service" : svcNames}',
                        style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Slot: ${b.scheduledDate} • ${b.scheduledTimeSlot}',
                                  style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                ),
                                Text(
                                  'Est: ₹${NumberFormat('#,##,###').format(b.totalAmount)}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: NandhiColors.primaryBlue),
                                ),
                              ],
                            ),
                          ),
                          MotionElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
                            onPressed: () {
                              final jc = widget.repo.ensureJobCardForBooking(b);
                              _openJobCardDetail(jc.id);
                            },
                            icon: const Icon(Icons.assignment, size: 15),
                            label: const Text('Open Live Job Card', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 6),
        ],

        // Job Card List
        ...displayed.map((jc) {
          final totalVal = jc.calculatedTotalCost > 0 ? jc.calculatedTotalCost : jc.totalEstimatedCost;
          final nextStage = _nextStageFor(jc.stage);
          final obsOpen = _obsOpenIds.contains(jc.id);
          final obsCtrl = _controllerForObs(jc);

          return Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Theme.of(context).dividerColor),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openJobCardDetail(jc.id),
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
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      jc.jobCardNumber,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  StatusBadge(text: jc.source.displayName, color: NandhiColors.secondaryNavy),
                                ],
                              ),
                              Text(
                                '${jc.customerName} • ${jc.customerPhone}',
                                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'View Job Card',
                          icon: const Icon(Icons.visibility_outlined, size: 19, color: NandhiColors.primaryBlue),
                          onPressed: () => _openJobCardDetail(jc.id),
                        ),
                        if (!widget.isTechnician) ...[
                          IconButton(
                            tooltip: 'Edit Job Card',
                            icon: const Icon(Icons.edit_outlined, size: 19, color: NandhiColors.amberWarning),
                            onPressed: () => _showEditJobCardDialog(jc),
                          ),
                          IconButton(
                            tooltip: 'Delete Job Card',
                            icon: const Icon(Icons.delete_outline, size: 19, color: NandhiColors.errorRed),
                            onPressed: () => _confirmDeleteJobCard(jc),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          StatusBadge(text: 'Stage: ${jc.stage.displayName}', color: _stageColor(jc.stage)),
                          const SizedBox(width: 6),
                          StatusBadge(text: 'Approval: ${jc.approvalStatus.displayName}', color: _approvalColor(jc.approvalStatus)),
                          const SizedBox(width: 6),
                          StatusBadge(text: 'Billing: ${jc.paymentStatus.displayName}', color: _paymentColor(jc.paymentStatus)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        HsrpNumberPlate(regNumber: jc.vehicleRegNumber),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(jc.vehicleMakeModel, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Bay: ${jc.assignedBay} | Technician: ${jc.assignedTechnician}',
                      style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    Text(
                      'Complaints: ${jc.customerComplaints}',
                      style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    if (jc.partsUsed.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Spares Consumed (${jc.partsUsed.length} parts):',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
                            ),
                            ...jc.partsUsed.take(3).map((p) => Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '• ${p.partName} (x${p.quantity})',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 11.5),
                                      ),
                                    ),
                                    Text('₹${p.totalPrice}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5)),
                                  ],
                                )),
                            if (jc.partsUsed.length > 3)
                              Text(
                                '+ ${jc.partsUsed.length - 3} more parts',
                                style: TextStyle(fontSize: 10.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                              ),
                          ],
                        ),
                      ),
                    ],
                    if (jc.technicianObservations.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: NandhiColors.primaryBlueSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.remove_red_eye_outlined, size: 14, color: NandhiColors.primaryBlue),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Observation: ${jc.technicianObservations}',
                                style: const TextStyle(fontSize: 11.5, color: NandhiColors.primaryBlue, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total Value', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                            Text(
                              '₹${NumberFormat('#,##,###').format(totalVal)}',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: NandhiColors.emeraldGreen),
                            ),
                          ],
                        ),
                        Text(
                          'Est. Delivery: ${jc.estimatedDeliveryTime}',
                          style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_viewMode == 0 && !widget.isTechnician)
                      Row(
                        children: [
                          Expanded(
                            child: MotionOutlinedButton.icon(
                              onPressed: () => _showIssueSparesDialog(jc),
                              icon: const Icon(Icons.add_shopping_cart, size: 15),
                              label: const Text('Issue Spares', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12)),
                            ),
                          ),
                          if (nextStage != null) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: MotionElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
                                onPressed: () {
                                  widget.repo.updateJobCardStage(jc.id, nextStage);
                                  _showSnack('${jc.jobCardNumber} moved to ${nextStage.displayName}');
                                },
                                child: Text(
                                  '→ ${nextStage.displayName}',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                          ],
                        ],
                      )
                    else
                      Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: jc.stage.stepOrder < JobCardStage.inProgress.stepOrder
                                    ? MotionElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: NandhiColors.emeraldGreen,
                                          foregroundColor: Colors.white,
                                        ),
                                        onPressed: () {
                                          widget.repo.updateJobCardStage(
                                            jc.id,
                                            JobCardStage.inProgress,
                                            who: activeTech?.name ?? 'Technician',
                                          );
                                          _showSnack('Started work on ${jc.jobCardNumber}');
                                        },
                                        icon: const Icon(Icons.play_arrow, size: 16),
                                        label: const Text('Start Work', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                      )
                                    : MotionOutlinedButton.icon(
                                        onPressed: () {
                                          widget.repo.updateJobCardStage(
                                            jc.id,
                                            JobCardStage.inspection,
                                            who: activeTech?.name ?? 'Technician',
                                          );
                                          _showSnack('Paused ${jc.jobCardNumber}');
                                        },
                                        icon: const Icon(Icons.pause, size: 16),
                                        label: const Text('Pause Work', style: TextStyle(fontSize: 12)),
                                      ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: MotionElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: NandhiColors.nandhiRed,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () {
                                    widget.repo.submitJobCardForQualityCheck(
                                      jc.id,
                                      who: activeTech?.name ?? 'Technician',
                                    );
                                    _showSnack('${jc.jobCardNumber} submitted for Quality Check');
                                  },
                                  icon: const Icon(Icons.verified_outlined, size: 15),
                                  label: const Text('Submit QC', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: MotionOutlinedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      if (obsOpen) {
                                        _obsOpenIds.remove(jc.id);
                                      } else {
                                        _obsOpenIds.add(jc.id);
                                      }
                                    });
                                  },
                                  icon: const Icon(Icons.edit_note, size: 16),
                                  label: const Text('Observations', style: TextStyle(fontSize: 12)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: MotionOutlinedButton.icon(
                                  onPressed: () => _showIssueSparesDialog(jc),
                                  icon: const Icon(Icons.add_shopping_cart, size: 15),
                                  label: const Text('Request Parts', style: TextStyle(fontSize: 12)),
                                ),
                              ),
                            ],
                          ),
                          if (obsOpen) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: obsCtrl,
                                    decoration: const InputDecoration(
                                      hintText: 'Enter bay observations & findings...',
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                MotionElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.primaryBlue, foregroundColor: Colors.white),
                                  onPressed: () {
                                    widget.repo.updateJobCardObservations(jc.id, obsCtrl.text.trim());
                                    setState(() => _obsOpenIds.remove(jc.id));
                                    _showSnack('Saved observations for ${jc.jobCardNumber}');
                                  },
                                  child: const Text('Save'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
