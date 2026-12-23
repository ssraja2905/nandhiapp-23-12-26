import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/models.dart';
import '../../../models/permissions_models.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../utils/platform_bridge.dart';
import '../../../widgets/nandhi_dropin_motion.dart';

class CreateJobCardDialog extends StatefulWidget {
  final String workshopId;
  final List<WorkshopBay> bays;
  final List<WorkshopEmployee> employees;
  final List<WorkshopCustomer> customers;
  final List<Booking> bookings;
  final List<JobCard> jobCards;
  final void Function(JobCard newJobCard) onSave;

  const CreateJobCardDialog({
    super.key,
    required this.workshopId,
    required this.bays,
    required this.employees,
    required this.customers,
    required this.bookings,
    required this.jobCards,
    required this.onSave,
  });

  @override
  State<CreateJobCardDialog> createState() => _CreateJobCardDialogState();
}

class _CreateJobCardDialogState extends State<CreateJobCardDialog> {
  int _modeTab = 0; // 0: From Confirmed Booking, 1: Walk-in Customer
  Booking? _selectedBooking;
  WorkshopCustomer? _selectedCustomer;

  final _custNameCtrl = TextEditingController();
  final _custPhoneCtrl = TextEditingController();
  final _vehicleRegCtrl = TextEditingController();
  final _vehicleModelCtrl = TextEditingController();
  final _odoCtrl = TextEditingController(text: '32000');
  final _fuelCtrl = TextEditingController(text: '1/2');
  final _complaintsCtrl = TextEditingController();
  final _scratchesCtrl = TextEditingController(
    text: 'Inspected: minor road scratches on rear bumper',
  );
  final _signatureCtrl = TextEditingController();

  bool _dentsPresent = false;
  bool _lightsFunctional = true;
  bool _tyresOk = true;
  bool _wipersFunctional = true;
  bool _spareWheelPresent = true;
  bool _toolkitPresent = true;
  bool _floorMatsPresent = true;
  bool _musicSystemPresent = true;

  final List<String> _photosList = [];
  String? _photoWarning;

  WorkshopBay? _selectedBay;
  WorkshopEmployee? _selectedAdvisor;
  WorkshopEmployee? _selectedTech;

  List<Booking> get _unassignedBookings {
    final existingBookingIds = widget.jobCards.map((j) => j.bookingId).whereType<String>().toSet();
    final existingRegs = widget.jobCards.map((j) => j.vehicleRegNumber.toUpperCase()).toSet();
    return widget.bookings.where((b) {
      return !existingBookingIds.contains(b.id) &&
          !existingRegs.contains(b.vehicle.regNumber.toUpperCase()) &&
          (b.status == BookingStatus.requested ||
              b.status == BookingStatus.accepted ||
              b.status == BookingStatus.vehicleReceived ||
              b.status == BookingStatus.serviceStarted);
    }).toList();
  }

  List<WorkshopEmployee> get _serviceAdvisors {
    final list = widget.employees.where((e) {
      return e.isActive &&
          (e.role == EmployeeRole.serviceAdvisor ||
              e.role == EmployeeRole.manager ||
              e.role == EmployeeRole.owner ||
              e.role == EmployeeRole.floorSupervisor);
    }).toList();
    return list.isNotEmpty ? list : widget.employees.where((e) => e.isActive).toList();
  }

  List<WorkshopEmployee> get _technicians {
    final list = widget.employees.where((e) {
      return e.isActive &&
          (WorkshopRolePermissionManager.isTechnicianRole(e.role) ||
              e.role == EmployeeRole.detailerWasher ||
              e.role == EmployeeRole.helper);
    }).toList();
    return list;
  }

  int get _techWorkload {
    final tech = _selectedTech;
    if (tech == null) return 0;
    return widget.jobCards.where((jc) {
      final matchesTech = jc.technicianId == tech.id ||
          jc.assignedTechnician.toLowerCase() == tech.name.toLowerCase();
      return matchesTech &&
          jc.stage != JobCardStage.closed &&
          jc.stage != JobCardStage.cancelled;
    }).length;
  }

  @override
  void initState() {
    super.initState();
    final unlinked = _unassignedBookings;
    if (unlinked.isNotEmpty) {
      _selectedBooking = unlinked.first;
      _odoCtrl.text = _selectedBooking!.vehicle.odometerKm.toString();
      final svcs = _selectedBooking!.services.map((s) => s.name).join(', ');
      _complaintsCtrl.text = svcs.isEmpty ? 'Vehicle General Service' : svcs;
    } else {
      _modeTab = 1;
    }
    _selectedBay = widget.bays.firstOrNull;
    _selectedAdvisor = _serviceAdvisors.firstOrNull;
    _selectedTech = _technicians.firstOrNull;
  }

  @override
  void dispose() {
    _custNameCtrl.dispose();
    _custPhoneCtrl.dispose();
    _vehicleRegCtrl.dispose();
    _vehicleModelCtrl.dispose();
    _odoCtrl.dispose();
    _fuelCtrl.dispose();
    _complaintsCtrl.dispose();
    _scratchesCtrl.dispose();
    _signatureCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickIntakePhoto() async {
    if (_photosList.length >= 5) {
      setState(() {
        _photoWarning = 'Maximum 5 check-in inspection photos allowed.';
      });
      return;
    }
    final b64 = await PlatformBridge.pickImageBase64();
    if (!mounted) return;
    if (b64 != null && b64.trim().isNotEmpty) {
      setState(() {
        _photosList.add('data:image/jpeg;base64,${b64.trim()}');
        _photoWarning = null;
      });
    } else {
      setState(() {
        _photoWarning = 'No photo selected from gallery/camera.';
      });
    }
  }

  void _submit() {
    final nowStr = DateFormat('dd MMM yyyy').format(DateTime.now());
    final odo = int.tryParse(_odoCtrl.text.trim()) ?? 30000;
    final jcNo = 'JC-2026-${1000 + Random().nextInt(9000)}';
    final checklist = <String, bool>{
      'dents': _dentsPresent,
      'lights': _lightsFunctional,
      'tyres': _tyresOk,
      'wipers': _wipersFunctional,
      'spareWheel': _spareWheelPresent,
      'toolkit': _toolkitPresent,
      'mats': _floorMatsPresent,
      'music': _musicSystemPresent,
    };

    if (_modeTab == 0 && _selectedBooking != null) {
      final b = _selectedBooking!;
      final defaultComplaints = b.services.map((s) => s.name).join(', ');
      final newJc = JobCard(
        id: 'jc_${DateTime.now().millisecondsSinceEpoch}',
        jobCardNumber: jcNo,
        workshopId: widget.workshopId,
        customerName: b.customerName,
        customerPhone: b.customerPhone,
        vehicleRegNumber: b.vehicle.regNumber,
        vehicleMakeModel: '${b.vehicle.make} ${b.vehicle.model}'.trim(),
        odometerKm: odo,
        fuelLevel: _fuelCtrl.text.trim().isEmpty ? '1/2' : _fuelCtrl.text.trim(),
        assignedBay: _selectedBay?.name ?? 'Bay 1',
        assignedTechnician: _selectedTech?.name ?? 'Santhosh Raj',
        serviceAdvisorName: _selectedAdvisor?.name ?? 'Service Desk',
        serviceAdvisorId: _selectedAdvisor?.id ?? '',
        stage: JobCardStage.checkIn,
        customerComplaints: _complaintsCtrl.text.trim().isEmpty
            ? (defaultComplaints.isEmpty ? 'General Check-up & Service' : defaultComplaints)
            : _complaintsCtrl.text.trim(),
        estimatedDeliveryTime: '${b.scheduledDate}, 6:00 PM',
        createdAt: nowStr,
        totalEstimatedCost: b.totalAmount,
        customerId: b.customerId,
        vehicleId: b.vehicle.id,
        bookingId: b.id,
        source: JobCardSource.booking,
        technicianId: _selectedTech?.id ?? '',
        bayId: _selectedBay?.id ?? '',
        scratchesReport: _scratchesCtrl.text.trim(),
        spareWheelPresent: _spareWheelPresent,
        toolkitPresent: _toolkitPresent,
        floorMatsPresent: _floorMatsPresent,
        musicSystemPresent: _musicSystemPresent,
        customerSignature: _signatureCtrl.text.trim().isEmpty ? null : _signatureCtrl.text.trim(),
        photos: List<String>.from(_photosList),
        conditionChecklist: checklist,
      );
      widget.onSave(newJc);
      Navigator.pop(context);
      return;
    }

    if (_custNameCtrl.text.trim().isEmpty || _vehicleRegCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Customer Name and Vehicle Registration Plate are required.'),
          backgroundColor: NandhiColors.errorRed,
        ),
      );
      return;
    }

    final newJc = JobCard(
      id: 'jc_${DateTime.now().millisecondsSinceEpoch}',
      jobCardNumber: jcNo,
      workshopId: widget.workshopId,
      customerName: _custNameCtrl.text.trim(),
      customerPhone: _custPhoneCtrl.text.trim(),
      vehicleRegNumber: _vehicleRegCtrl.text.trim().toUpperCase(),
      vehicleMakeModel: _vehicleModelCtrl.text.trim().isEmpty
          ? 'Vehicle'
          : _vehicleModelCtrl.text.trim(),
      odometerKm: odo,
      fuelLevel: _fuelCtrl.text.trim().isEmpty ? '1/2' : _fuelCtrl.text.trim(),
      assignedBay: _selectedBay?.name ?? 'Bay 1',
      assignedTechnician: _selectedTech?.name ?? 'Santhosh Raj',
      serviceAdvisorName: _selectedAdvisor?.name ?? 'Service Desk',
      serviceAdvisorId: _selectedAdvisor?.id ?? '',
      stage: JobCardStage.checkIn,
      customerComplaints: _complaintsCtrl.text.trim().isEmpty
          ? 'General Check-up & Service'
          : _complaintsCtrl.text.trim(),
      estimatedDeliveryTime: 'Today, 6:00 PM',
      createdAt: nowStr,
      totalEstimatedCost: 2500,
      customerId: _selectedCustomer?.id ?? 'wc_${DateTime.now().millisecondsSinceEpoch}',
      vehicleId: 'veh_${DateTime.now().millisecondsSinceEpoch}',
      source: JobCardSource.walkIn,
      technicianId: _selectedTech?.id ?? '',
      bayId: _selectedBay?.id ?? '',
      scratchesReport: _scratchesCtrl.text.trim(),
      spareWheelPresent: _spareWheelPresent,
      toolkitPresent: _toolkitPresent,
      floorMatsPresent: _floorMatsPresent,
      musicSystemPresent: _musicSystemPresent,
      customerSignature: _signatureCtrl.text.trim().isEmpty ? null : _signatureCtrl.text.trim(),
      photos: List<String>.from(_photosList),
      conditionChecklist: checklist,
    );
    widget.onSave(newJc);
    Navigator.pop(context);
  }

  Widget _buildPhotoPreview(String photoData, int index) {
    Widget thumb;
    if (photoData.startsWith('data:image')) {
      try {
        final raw = photoData.split(',').last;
        final bytes = base64Decode(raw);
        thumb = ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(bytes, width: 64, height: 64, fit: BoxFit.cover),
        );
      } catch (_) {
        thumb = _fallbackPhotoChip('Photo ${index + 1}');
      }
    } else {
      thumb = _fallbackPhotoChip(photoData);
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        thumb,
        Positioned(
          top: -6,
          right: -6,
          child: IconButton(
            padding: EdgeInsets.zero,
            tooltip: 'Remove photo',
            onPressed: () => setState(() => _photosList.removeAt(index)),
            icon: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                color: NandhiColors.errorRed,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 13, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _fallbackPhotoChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.photo_camera, size: 14, color: NandhiColors.primaryBlue),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unlinked = _unassignedBookings;
    final bays = widget.bays;
    final advisors = _serviceAdvisors;
    final techs = _technicians;
    final workload = _techWorkload;

    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'Create Digital Job Card & Check-in',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _modeTab = 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: _modeTab == 0 ? NandhiColors.nandhiRed : Theme.of(context).dividerColor,
                              width: _modeTab == 0 ? 2.5 : 1,
                            ),
                          ),
                        ),
                        child: Text(
                          'From Confirmed Booking (${unlinked.length})',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            color: _modeTab == 0 ? NandhiColors.nandhiRed : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _modeTab = 1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: _modeTab == 1 ? NandhiColors.nandhiRed : Theme.of(context).dividerColor,
                              width: _modeTab == 1 ? 2.5 : 1,
                            ),
                          ),
                        ),
                        child: Text(
                          'Walk-in Customer',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            color: _modeTab == 1 ? NandhiColors.nandhiRed : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    14,
                    16,
                    MediaQuery.of(context).viewInsets.bottom + 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_modeTab == 0) ...[
                        const Text(
                          'Select Confirmed Customer Booking:',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                        ),
                        const SizedBox(height: 8),
                        if (unlinked.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              "No pending confirmed bookings without a job card. Use the 'Walk-in Customer' tab to create a direct garage work order.",
                              style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                            ),
                          )
                        else
                          ...unlinked.map((b) {
                            final sel = _selectedBooking?.id == b.id;
                            final svcNames = b.services.map((s) => s.name).join(', ');
                            return Card(
                              elevation: 0,
                              margin: const EdgeInsets.only(bottom: 8),
                              color: sel ? const Color(0xFFFEE2E2) : null,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: sel ? NandhiColors.nandhiRed : Theme.of(context).dividerColor,
                                  width: sel ? 1.5 : 1,
                                ),
                              ),
                              child: RadioListTile<String>(
                                value: b.id,
                                groupValue: _selectedBooking?.id,
                                onChanged: (_) {
                                  setState(() {
                                    _selectedBooking = b;
                                    _odoCtrl.text = b.vehicle.odometerKm.toString();
                                    _complaintsCtrl.text = svcNames.isEmpty ? 'Vehicle General Service' : svcNames;
                                  });
                                },
                                title: Text(
                                  '#${b.bookingNumber} • ${b.vehicle.make} ${b.vehicle.model}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${b.customerName} (${b.customerPhone}) • ${b.vehicle.regNumber}', style: const TextStyle(fontSize: 12)),
                                    Text(
                                      'Services: ${svcNames.isEmpty ? "General Service" : svcNames} • ₹${b.totalAmount}',
                                      style: const TextStyle(fontSize: 12, color: NandhiColors.emeraldGreen, fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                      ] else ...[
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
                                const Text('Customer & Vehicle Details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                if (widget.customers.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Or Select Existing Customer:',
                                    style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                  ),
                                  const SizedBox(height: 4),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: widget.customers.take(6).map((c) {
                                        return Padding(
                                          padding: const EdgeInsets.only(right: 6),
                                          child: FilterChip(
                                            selected: _selectedCustomer?.id == c.id,
                                            label: Text(c.name, style: const TextStyle(fontSize: 11.5)),
                                            onSelected: (_) {
                                              setState(() {
                                                _selectedCustomer = c;
                                                _custNameCtrl.text = c.name;
                                                _custPhoneCtrl.text = c.phone;
                                                if (c.vehicles.isNotEmpty) {
                                                  _vehicleModelCtrl.text = c.vehicles.first;
                                                }
                                              });
                                            },
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _custNameCtrl,
                                  decoration: const InputDecoration(labelText: 'Customer Name *'),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _custPhoneCtrl,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(labelText: 'Customer Mobile Number (10 Digits) *'),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _vehicleRegCtrl,
                                  textCapitalization: TextCapitalization.characters,
                                  decoration: const InputDecoration(labelText: 'Vehicle Registration Plate (e.g. TN 38 AB 1234) *'),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _vehicleModelCtrl,
                                  decoration: const InputDecoration(labelText: 'Make & Model (e.g. Hyundai Creta SX) *'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),

                      // Intake Inspection & Condition Checklist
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
                              const Text('Intake Inspection & Condition Checklist', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _odoCtrl,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(labelText: 'Odometer KM *'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: _fuelCtrl,
                                      decoration: const InputDecoration(labelText: 'Fuel (1/4, 1/2, Full)'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _complaintsCtrl,
                                maxLines: 2,
                                decoration: const InputDecoration(labelText: 'Customer Complaints & Reported Faults *'),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _scratchesCtrl,
                                decoration: const InputDecoration(labelText: 'Exterior Scratches / Dents Observation'),
                              ),
                              const SizedBox(height: 10),
                              const Text('Vehicle Condition Checklist:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                              SwitchListTile.adaptive(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Dents / Scratches Inspected', style: TextStyle(fontSize: 12.5)),
                                value: _dentsPresent,
                                onChanged: (v) => setState(() => _dentsPresent = v),
                              ),
                              SwitchListTile.adaptive(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Lights & Indicators Functional', style: TextStyle(fontSize: 12.5)),
                                value: _lightsFunctional,
                                onChanged: (v) => setState(() => _lightsFunctional = v),
                              ),
                              SwitchListTile.adaptive(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Tyres & Tread Condition OK', style: TextStyle(fontSize: 12.5)),
                                value: _tyresOk,
                                onChanged: (v) => setState(() => _tyresOk = v),
                              ),
                              SwitchListTile.adaptive(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Wipers & Windshield Clear', style: TextStyle(fontSize: 12.5)),
                                value: _wipersFunctional,
                                onChanged: (v) => setState(() => _wipersFunctional = v),
                              ),
                              SwitchListTile.adaptive(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Spare Tyre & Jack Present', style: TextStyle(fontSize: 12.5)),
                                value: _spareWheelPresent,
                                onChanged: (v) => setState(() => _spareWheelPresent = v),
                              ),
                              SwitchListTile.adaptive(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Toolkit & Triangle Present', style: TextStyle(fontSize: 12.5)),
                                value: _toolkitPresent,
                                onChanged: (v) => setState(() => _toolkitPresent = v),
                              ),
                              SwitchListTile.adaptive(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Floor Mats & Cabin Trim', style: TextStyle(fontSize: 12.5)),
                                value: _floorMatsPresent,
                                onChanged: (v) => setState(() => _floorMatsPresent = v),
                              ),
                              SwitchListTile.adaptive(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Audio System / Dashcam Functional', style: TextStyle(fontSize: 12.5)),
                                value: _musicSystemPresent,
                                onChanged: (v) => setState(() => _musicSystemPresent = v),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Check-in Inspection Photos (Max 5):',
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  for (int i = 0; i < _photosList.length; i++) _buildPhotoPreview(_photosList[i], i),
                                  MotionOutlinedButton.icon(
                                    onPressed: _pickIntakePhoto,
                                    icon: const Icon(Icons.add_a_photo, size: 16),
                                    label: Text('Add Photo (${_photosList.length}/5)'),
                                  ),
                                ],
                              ),
                              if (_photoWarning != null) ...[
                                const SizedBox(height: 4),
                                Text(_photoWarning!, style: const TextStyle(fontSize: 11.5, color: NandhiColors.errorRed)),
                              ],
                              const SizedBox(height: 10),
                              TextField(
                                controller: _signatureCtrl,
                                decoration: const InputDecoration(labelText: 'Customer Intake Sign / Authorised Name (Optional)'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Bay & Technician Allocation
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
                              const Text('Bay & Technician Allocation', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                              const SizedBox(height: 8),
                              const Text('Allocate Service Bay:', style: TextStyle(fontSize: 12)),
                              const SizedBox(height: 4),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: bays.map((b) {
                                    final occupied = b.isEffectivelyOccupied(widget.jobCards);
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: FilterChip(
                                        selected: _selectedBay?.id == b.id,
                                        label: Text('${b.name} (${occupied ? "Occupied" : "Free"})', style: const TextStyle(fontSize: 11.5)),
                                        onSelected: (_) => setState(() => _selectedBay = b),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text('Service Advisor (from CRM/HRMS):', style: TextStyle(fontSize: 12)),
                              const SizedBox(height: 4),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: advisors.map((adv) {
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: FilterChip(
                                        selected: _selectedAdvisor?.id == adv.id,
                                        label: Text('${adv.name} (${adv.role.displayName})', style: const TextStyle(fontSize: 11.5)),
                                        onSelected: (_) => setState(() => _selectedAdvisor = adv),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text('Assign Technician:', style: TextStyle(fontSize: 12)),
                              const SizedBox(height: 4),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: techs.map((tech) {
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: FilterChip(
                                        selected: _selectedTech?.id == tech.id,
                                        label: Text(tech.name, style: const TextStyle(fontSize: 11.5)),
                                        onSelected: (_) => setState(() => _selectedTech = tech),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              if (_selectedTech != null) ...[
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: workload >= 2 ? const Color(0xFFFEF3C7) : NandhiColors.successGreenBg,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        workload >= 2 ? Icons.warning_amber_rounded : Icons.check_circle,
                                        size: 16,
                                        color: workload >= 2 ? const Color(0xFFD97706) : NandhiColors.emeraldGreen,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          workload >= 2
                                              ? 'Workload Warning: ${_selectedTech!.name} has $workload active jobs in bay (Over Capacity)!'
                                              : 'Workload Normal: ${_selectedTech!.name} has $workload active jobs in bay.',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: workload >= 2 ? const Color(0xFF92400E) : NandhiColors.successGreenDark,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                    const SizedBox(width: 10),
                    MotionElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: NandhiColors.nandhiRed,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _submit,
                      icon: const Icon(Icons.add, size: 17),
                      label: const Text('Create Job Card', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
