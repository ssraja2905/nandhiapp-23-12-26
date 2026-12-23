import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../models/permissions_models.dart';
import '../../../repository/nandhi_repository.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../widgets/brand_widgets.dart';
import '../job_card_detail_screen.dart';
import '../../../widgets/nandhi_dropin_motion.dart';
import '../../../widgets/nandhi_motion_widgets.dart';

class ServiceBaysSubTab extends StatelessWidget {
  final NandhiRepository repo;
  final String workshopId;
  final List<WorkshopBay> bays;
  final List<JobCard> jobCards;
  final bool isTechnician;

  const ServiceBaysSubTab({
    super.key,
    required this.repo,
    required this.workshopId,
    required this.bays,
    required this.jobCards,
    required this.isTechnician,
  });

  void _showSnack(BuildContext context, String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? NandhiColors.errorRed : NandhiColors.secondaryNavy,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showBayEditorDialog(
    BuildContext context, {
    WorkshopBay? existing,
  }) async {
    final staff = repo.workshopEmployees
        .where((e) => e.workshopId == workshopId && e.isActive)
        .toList();
    final nameCtrl = TextEditingController(
      text: existing?.name ?? 'Bay ${bays.length + 1}: Alignment / General',
    );
    final numCtrl = TextEditingController(
      text: (existing?.bayNumber ?? (bays.length + 1)).toString(),
    );
    final techCtrl = TextEditingController(text: existing?.assignedTechnicianName ?? '');
    final noteCtrl = TextEditingController(text: existing?.statusNote ?? 'Ready for allocation');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(existing == null ? 'Add Service Bay' : 'Edit ${existing.name}',
              style: const TextStyle(fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Bay Name *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: numCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Bay Number *'),
                ),
                const SizedBox(height: 8),
                if (staff.isNotEmpty) ...[
                  const Text('Assign Technician from HRMS:',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: staff
                        .where((e) =>
                            WorkshopRolePermissionManager.isTechnicianRole(e.role) ||
                            e.role == EmployeeRole.helper)
                        .map((e) => ActionChip(
                              label: Text(e.name, style: const TextStyle(fontSize: 11)),
                              onPressed: () => setDlg(() => techCtrl.text = e.name),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 6),
                ],
                TextField(
                  controller: techCtrl,
                  decoration: const InputDecoration(labelText: 'Assigned Technician'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: 'Bay Status / Capabilities Note'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            MotionElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                final num = int.tryParse(numCtrl.text.trim()) ?? (bays.length + 1);
                if (name.isEmpty) {
                  _showSnack(context, 'Bay name is required', isError: true);
                  return;
                }
                final bay = existing != null
                    ? existing.copyWith(
                        name: name,
                        bayNumber: num,
                        assignedTechnicianName: techCtrl.text.trim().isEmpty
                            ? null
                            : techCtrl.text.trim(),
                        statusNote: noteCtrl.text.trim(),
                      )
                    : WorkshopBay(
                        id: 'bay_${DateTime.now().millisecondsSinceEpoch}',
                        workshopId: workshopId,
                        bayNumber: num,
                        name: name,
                        isOccupied: false,
                        assignedTechnicianName: techCtrl.text.trim().isEmpty
                            ? null
                            : techCtrl.text.trim(),
                        statusNote: noteCtrl.text.trim().isEmpty
                            ? 'Ready for allocation'
                            : noteCtrl.text.trim(),
                      );
                repo.upsertWorkshopBay(bay);
                Navigator.pop(ctx);
                if (context.mounted) {
                  _showSnack(context, existing == null ? 'Added ${bay.name}' : 'Updated ${bay.name}');
                }
              },
              child: const Text('Save Bay'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    numCtrl.dispose();
    techCtrl.dispose();
    noteCtrl.dispose();
  }

  Future<void> _showAllocateBayDialog(
    BuildContext context,
    WorkshopBay bay,
  ) async {
    final activeUnassigned = jobCards
        .where((j) =>
            j.stage.isActiveFloorStage &&
            (j.assignedBay.isEmpty || j.assignedBay == 'Unassigned' || !bay.matchesJobCard(j)))
        .toList();
    bool createWalkIn = activeUnassigned.isEmpty;
    String? selectedJcId = activeUnassigned.isNotEmpty ? activeUnassigned.first.id : null;
    final custCtrl = TextEditingController();
    final regCtrl = TextEditingController();
    final techCtrl = TextEditingController(text: bay.assignedTechnicianName ?? '');
    final compCtrl = TextEditingController(text: 'General Bay Inspection');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Allocate ${bay.name}', style: const TextStyle(fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (activeUnassigned.isNotEmpty) ...[
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Existing Job Card'),
                        selected: !createWalkIn,
                        onSelected: (_) => setDlg(() => createWalkIn = false),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Walk-In Vehicle'),
                        selected: createWalkIn,
                        onSelected: (_) => setDlg(() => createWalkIn = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                if (!createWalkIn && activeUnassigned.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: activeUnassigned.any((j) => j.id == selectedJcId)
                        ? selectedJcId
                        : activeUnassigned.first.id,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Select Active Job Card'),
                    items: activeUnassigned
                        .map((j) => DropdownMenuItem(
                              value: j.id,
                              child: Text('${j.jobCardNumber} • ${j.vehicleRegNumber} (${j.customerName})'),
                            ))
                        .toList(),
                    onChanged: (v) => setDlg(() => selectedJcId = v),
                  )
                else ...[
                  TextField(controller: regCtrl, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Vehicle Reg # *')),
                  const SizedBox(height: 8),
                  TextField(controller: custCtrl, decoration: const InputDecoration(labelText: 'Customer Name')),
                  const SizedBox(height: 8),
                  TextField(controller: techCtrl, decoration: const InputDecoration(labelText: 'Assigned Technician')),
                  const SizedBox(height: 8),
                  TextField(controller: compCtrl, decoration: const InputDecoration(labelText: 'Service Scope')),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            MotionElevatedButton(
              onPressed: () {
                if (!createWalkIn && activeUnassigned.isNotEmpty) {
                  final jc = activeUnassigned.where((j) => j.id == selectedJcId).firstOrNull ??
                      activeUnassigned.first;
                  repo.allocateBay(bay.id, jc);
                  Navigator.pop(ctx);
                  if (context.mounted) {
                    _showSnack(context, '${jc.jobCardNumber} allocated to ${bay.name}');
                  }
                } else {
                  if (regCtrl.text.trim().isEmpty) {
                    _showSnack(context, 'Enter vehicle registration number', isError: true);
                    return;
                  }
                  repo.allocateBayManual(
                    bayId: bay.id,
                    vehicleReg: regCtrl.text.trim(),
                    technicianName: techCtrl.text.trim(),
                    customerName: custCtrl.text.trim(),
                    complaints: compCtrl.text.trim(),
                  );
                  Navigator.pop(ctx);
                  if (context.mounted) {
                    _showSnack(context, 'Walk-in allocated to ${bay.name}');
                  }
                }
              },
              child: const Text('Allocate Bay'),
            ),
          ],
        ),
      ),
    );

    custCtrl.dispose();
    regCtrl.dispose();
    techCtrl.dispose();
    compCtrl.dispose();
  }

  Future<void> _confirmDeleteBay(BuildContext context, WorkshopBay bay) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${bay.name}?', style: const TextStyle(fontWeight: FontWeight.w800)),
        content: const Text('Remove this service bay from workshop floor configuration?'),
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
      repo.deleteWorkshopBay(bay.id);
      if (context.mounted) _showSnack(context, '${bay.name} removed');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isTechnician)
          Align(
            alignment: Alignment.centerRight,
            child: MotionElevatedButton.icon(
              onPressed: () => _showBayEditorDialog(context),
              icon: const Icon(Icons.add, size: 17),
              label: const Text('Add Bay'),
            ),
          ),
        const SizedBox(height: 8),
        if (bays.isEmpty)
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Text(
                  'No service bays configured yet.',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ),
            ),
          )
        else
          ...bays.map((b) {
            final matchedCards = jobCards
                .where((jc) => jc.stage.isActiveFloorStage && b.matchesJobCard(jc))
                .toList();
            final hasConflict = matchedCards.length > 1;
            final occupied = b.isOccupied || matchedCards.isNotEmpty;
            final activeJc = matchedCards.firstOrNull;
            final jcNum = activeJc?.jobCardNumber ?? b.currentJobCardNumber ?? '';
            final reg = activeJc?.vehicleRegNumber ?? b.currentVehicleReg ?? '';
            final tech = (activeJc?.assignedTechnician.isNotEmpty == true)
                ? activeJc!.assignedTechnician
                : (b.assignedTechnicianName ?? 'Unassigned');

            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: hasConflict
                      ? NandhiColors.errorRed
                      : (occupied
                          ? NandhiColors.accentOrange.withOpacity(0.5)
                          : Theme.of(context).dividerColor),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasConflict) ...[
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: NandhiColors.errorRedBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'BAY OCCUPANCY CONFLICT: ${matchedCards.length} active Job Cards assigned (${matchedCards.map((e) => e.jobCardNumber).join(', ')})',
                          style: const TextStyle(
                            color: NandhiColors.errorRed,
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ],
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: occupied
                                ? NandhiColors.accentOrangeSoft
                                : NandhiColors.successGreenBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'B${b.bayNumber}',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: occupied ? NandhiColors.accentOrange : NandhiColors.successGreenDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(b.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                              Text(
                                'Tech: $tech • ${b.statusNote}',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context).colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(
                          text: occupied ? 'Occupied' : 'Available',
                          color: occupied ? NandhiColors.accentOrange : NandhiColors.emeraldGreen,
                        ),
                      ],
                    ),
                    if (occupied && (jcNum.isNotEmpty || reg.isNotEmpty)) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (reg.isNotEmpty) ...[
                            HsrpNumberPlate(regNumber: reg),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              'Job: ${jcNum.isEmpty ? "Bay Vehicle" : jcNum}${activeJc != null ? " • ${activeJc.stage.displayName}" : ""}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                            ),
                          ),
                          if (activeJc != null)
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => JobCardDetailScreen(
                                    workshopId: workshopId,
                                    jobCardId: activeJc.id,
                                  ),
                                ),
                              ),
                              child: const Text('Open Job Card'),
                            ),
                        ],
                      ),
                    ],
                    if (!isTechnician) ...[
                      const Divider(height: 16),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () => _showBayEditorDialog(context, existing: b),
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Edit'),
                          ),
                          if (!occupied)
                            TextButton.icon(
                              onPressed: () => _confirmDeleteBay(context, b),
                              icon: const Icon(Icons.delete_outline, size: 16, color: NandhiColors.errorRed),
                              label: const Text('Delete', style: TextStyle(color: NandhiColors.errorRed)),
                            ),
                          const Spacer(),
                          occupied
                              ? MotionOutlinedButton.icon(
                                  onPressed: () {
                                    repo.releaseBay(b.id);
                                    _showSnack(context, '${b.name} released and ready for allocation');
                                  },
                                  icon: const Icon(Icons.lock_open_outlined, size: 16),
                                  label: const Text('Release Bay'),
                                )
                              : MotionElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: NandhiColors.nandhiRed,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () => _showAllocateBayDialog(context, b),
                                  icon: const Icon(Icons.directions_car_outlined, size: 16),
                                  label: const Text('Allocate Bay'),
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
