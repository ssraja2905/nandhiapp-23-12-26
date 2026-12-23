import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../models/models.dart';
import '../../../repository/nandhi_repository.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../utils/platform_bridge.dart';
import '../job_card_detail_screen.dart';
import '../../../widgets/nandhi_dropin_motion.dart';
import '../../../widgets/nandhi_motion_widgets.dart';

String _formatInr(int amount) {
  return NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0).format(amount);
}

Future<void> showCustomer360ProfileDialog(
  BuildContext context, {
  required WorkshopCustomer customer,
}) {
  return showDialog<void>(
    context: context,
    useSafeArea: false,
    builder: (_) => Customer360ProfileDialog(customerId: customer.id, initialCustomer: customer),
  );
}

class Customer360ProfileDialog extends StatefulWidget {
  final String customerId;
  final WorkshopCustomer initialCustomer;

  const Customer360ProfileDialog({
    super.key,
    required this.customerId,
    required this.initialCustomer,
  });

  @override
  State<Customer360ProfileDialog> createState() => _Customer360ProfileDialogState();
}

class _Customer360ProfileDialogState extends State<Customer360ProfileDialog>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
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

  Future<void> _showNotesEditor(NandhiRepository repo, WorkshopCustomer customer) async {
    final notesCtrl = TextEditingController(text: customer.notes);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Customer Preferences & Notes', style: TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: TextField(
            controller: notesCtrl,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Notes & Specific Preferences',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          MotionElevatedButton(
            onPressed: () {
              repo.upsertWorkshopCustomer(customer.copyWith(notes: notesCtrl.text.trim()));
              Navigator.pop(ctx);
              _showSnack('Customer preferences updated');
            },
            style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    notesCtrl.dispose();
  }

  Future<void> _showAddVehicleDialog(
    NandhiRepository repo,
    WorkshopCustomer customer,
    List<Vehicle> allVehicles,
  ) async {
    final makeCtrl = TextEditingController();
    final modelCtrl = TextEditingController();
    final variantCtrl = TextEditingController();
    final regCtrl = TextEditingController();
    final yearCtrl = TextEditingController(text: '2022');
    final odoCtrl = TextEditingController(text: '30000');
    var selectedFuel = FuelType.petrol;
    var selectedType = VehicleType.car;
    String? duplicateWarning;
    String? regError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Vehicle to Customer', style: TextStyle(fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: makeCtrl,
                  decoration: const InputDecoration(labelText: 'Vehicle Make (e.g. Hyundai, Tata) *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: modelCtrl,
                  decoration: const InputDecoration(labelText: 'Vehicle Model (e.g. Creta, Nexon) *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: variantCtrl,
                  decoration: const InputDecoration(labelText: 'Variant (optional)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: regCtrl,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (val) {
                    final norm = val.replaceAll(' ', '').toUpperCase();
                    final match = allVehicles.where((v) => v.registrationNumber == norm).firstOrNull;
                    setDialogState(() {
                      regError = norm.length < 5 && norm.isNotEmpty
                          ? 'Registration number must be at least 5 chars'
                          : null;
                      duplicateWarning =
                          match != null ? 'Vehicle $norm is already registered!' : null;
                    });
                  },
                  decoration: InputDecoration(
                    labelText: 'Registration Number (e.g. TN 38 BZ 4090) *',
                    errorText: duplicateWarning ?? regError,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: yearCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Year'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: odoCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Odometer KM'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text('Vehicle Type:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  children: VehicleType.values
                      .map((vt) => FilterChip(
                            selected: selectedType == vt,
                            onSelected: (_) => setDialogState(() => selectedType = vt),
                            label: Text(vt.display, style: const TextStyle(fontSize: 11)),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 8),
                const Text('Fuel Type:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  children: [FuelType.petrol, FuelType.diesel, FuelType.ev, FuelType.cng]
                      .map((ft) => FilterChip(
                            selected: selectedFuel == ft,
                            onSelected: (_) => setDialogState(() => selectedFuel = ft),
                            label: Text(ft.display, style: const TextStyle(fontSize: 11)),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            MotionElevatedButton(
              onPressed: () {
                final norm = regCtrl.text.replaceAll(' ', '').toUpperCase();
                if (makeCtrl.text.trim().isEmpty || modelCtrl.text.trim().isEmpty || norm.isEmpty) {
                  setDialogState(() => regError = 'Make, model and registration are required');
                  return;
                }
                final newVeh = Vehicle(
                  id: 'veh_${DateTime.now().millisecondsSinceEpoch}',
                  make: makeCtrl.text.trim(),
                  model: modelCtrl.text.trim(),
                  variant: variantCtrl.text.trim(),
                  year: int.tryParse(yearCtrl.text.trim()) ?? 2022,
                  type: selectedType,
                  fuelType: selectedFuel,
                  regNumber: norm,
                  odometerKm: int.tryParse(odoCtrl.text.trim()) ?? 30000,
                  customerId: customer.id,
                  insuranceExpiryDate: '15 Nov 2026',
                  nextServiceDate: '15 Dec 2026',
                  odometerUpdatedAt: DateFormat('dd MMM yyyy').format(DateTime.now()),
                );
                repo.upsertCrmVehicle(newVeh);
                final updatedList = [...customer.vehicles, '${newVeh.make} ${newVeh.model} • ${newVeh.regNumber}'];
                repo.upsertWorkshopCustomer(customer.copyWith(vehicles: updatedList));
                Navigator.pop(ctx);
                _showSnack('Vehicle ${newVeh.regNumber} registered');
              },
              style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed),
              child: const Text('Register Vehicle'),
            ),
          ],
        ),
      ),
    );
    makeCtrl.dispose();
    modelCtrl.dispose();
    variantCtrl.dispose();
    regCtrl.dispose();
    yearCtrl.dispose();
    odoCtrl.dispose();
  }

  Future<void> _showUpdateOdometerDialog(NandhiRepository repo, Vehicle vehicle) async {
    final kmCtrl = TextEditingController(text: vehicle.odometerKm.toString());
    String? errorMsg;

    final enteredKm = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Update Odometer Reading', style: TextStyle(fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Vehicle: ${vehicle.make} ${vehicle.model} (${vehicle.registrationNumber})',
                style: const TextStyle(fontSize: 12.5, color: NandhiColors.textSecondary),
              ),
              const SizedBox(height: 4),
              Text(
                'Last Recorded: ${vehicle.odometerKm} KM',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: NandhiColors.primaryBlue,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: kmCtrl,
                keyboardType: TextInputType.number,
                onChanged: (v) {
                  final parsed = int.tryParse(v.trim());
                  setDialogState(() {
                    errorMsg = (parsed == null || parsed < 0)
                        ? 'Enter a valid non-negative integer'
                        : null;
                  });
                },
                decoration: InputDecoration(
                  labelText: 'New Odometer (KM)',
                  errorText: errorMsg,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            MotionElevatedButton(
              onPressed: () {
                final parsed = int.tryParse(kmCtrl.text.trim());
                if (parsed == null || parsed < 0) {
                  setDialogState(() => errorMsg = 'Enter a valid non-negative integer');
                  return;
                }
                Navigator.pop(ctx, parsed);
              },
              style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed),
              child: const Text('Save Reading'),
            ),
          ],
        ),
      ),
    );
    kmCtrl.dispose();
    if (enteredKm == null || !mounted) return;

    var proceed = true;
    if (enteredKm < vehicle.odometerKm) {
      proceed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              icon: const Icon(Icons.warning_amber_rounded, color: NandhiColors.nandhiRed, size: 32),
              title: const Text('Odometer Rollback Warning', style: TextStyle(fontWeight: FontWeight.w800)),
              content: Text(
                'The entered reading ($enteredKm KM) is lower than the previous recorded reading (${vehicle.odometerKm} KM). Are you sure you want to proceed?',
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                MotionElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed),
                  child: const Text('Confirm Rollback'),
                ),
              ],
            ),
          ) ??
          false;
    }

    if (proceed && mounted) {
      repo.recordOdometerReading(
        OdometerReading(
          id: 'odo_${DateTime.now().millisecondsSinceEpoch}',
          vehicleId: vehicle.id,
          km: enteredKm,
          recordedAt: DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
          customerId: vehicle.customerId,
        ),
      );
      _showSnack('Odometer updated to $enteredKm KM');
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<NandhiRepository>();
    final customer = repo.workshopCustomers.where((c) => c.id == widget.customerId).firstOrNull ??
        widget.initialCustomer;

    final customerVehicles = repo.vehicles.where((v) {
      if (v.customerId == customer.id) return true;
      return customer.vehicles.any((cv) {
        final low = cv.toLowerCase();
        return (v.regNumber.isNotEmpty && low.contains(v.regNumber.toLowerCase())) ||
            (v.registrationNumber.isNotEmpty && low.contains(v.registrationNumber.toLowerCase()));
      });
    }).toList();

    final customerBookings = repo.bookings
        .where((b) => b.customerId == customer.id || b.customerPhone == customer.phone)
        .toList();
    final customerJobCards = repo.jobCards
        .where((jc) => jc.customerId == customer.id || jc.customerPhone == customer.phone)
        .toList();
    final jcIds = customerJobCards.map((e) => e.id).toSet();
    final customerEstimates = repo.estimates.where((e) => jcIds.contains(e.jobCardId)).toList();

    final invoiceMap = <String, Invoice>{};
    for (final b in customerBookings) {
      if (b.invoice != null) invoiceMap[b.invoice!.invoiceNumber] = b.invoice!;
    }
    for (final inv in repo.invoices) {
      if (inv.customerId == customer.id || jcIds.contains(inv.jobCardId)) {
        invoiceMap[inv.invoiceNumber] = inv;
      }
    }
    final customerInvoices = invoiceMap.values.toList();
    final invoiceNumbers = customerInvoices.map((i) => i.invoiceNumber).toSet();
    final customerPayments = repo.payments.where((p) => invoiceNumbers.contains(p.invoiceId)).toList();

    final outstandingBalance = customerInvoices
        .where((i) => !i.isPaid && i.status != InvoiceStatus.cancelled)
        .fold<int>(0, (s, i) => s + i.balanceAmount);

    final customerReminders = repo.reminderLeads
        .where((r) => r.customerId == customer.id || r.customerPhone == customer.phone)
        .toList();
    final customerFeedbacks = repo.feedbackRecords
        .where((f) =>
            f.customerId == customer.id ||
            f.customerName.trim().toLowerCase() == customer.name.trim().toLowerCase())
        .toList();

    return Dialog(
      insetPadding: EdgeInsets.zero,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      customer.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: customer.customerType == CustomerType.fleet
                          ? NandhiColors.nandhiRed.withOpacity(0.14)
                          : NandhiColors.statusBlueBg,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      customer.customerType.displayName,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: customer.customerType == CustomerType.fleet
                            ? NandhiColors.nandhiRed
                            : NandhiColors.statusBlue,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                'ID: ${customer.customerId} • ${customer.phone}',
                style: const TextStyle(fontSize: 12, color: NandhiColors.textSecondary),
              ),
            ],
          ),
          actions: [
            Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _tierBg(customer.loyaltyTier),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                customer.loyaltyTier.displayName,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: _tierFg(customer.loyaltyTier),
                ),
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(outstandingBalance > 0 ? 84 : 48),
            child: Column(
              children: [
                if (outstandingBalance > 0)
                  Container(
                    width: double.infinity,
                    color: const Color(0xFFFEE2E2),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: NandhiColors.nandhiRed, size: 16),
                            SizedBox(width: 6),
                            Text(
                              'Outstanding Unpaid Invoices',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: NandhiColors.nandhiRed,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          _formatInr(outstandingBalance),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: NandhiColors.nandhiRed,
                          ),
                        ),
                      ],
                    ),
                  ),
                MotionTabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: NandhiColors.nandhiRed,
                  indicatorColor: NandhiColors.nandhiRed,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                  tabs: [
                    const Tab(text: 'Overview & Consent'),
                    Tab(text: 'Vehicles (${customerVehicles.length})'),
                    Tab(text: 'Job Cards (${customerJobCards.length})'),
                    Tab(text: 'Invoices & Payments (${customerInvoices.length})'),
                    const Tab(text: 'Timeline & History'),
                  ],
                ),
              ],
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildOverviewTab(repo, customer),
            _buildVehiclesTab(repo, customer, customerVehicles),
            _buildJobCardsTab(customerJobCards, customerEstimates),
            _buildInvoicesPaymentsTab(customerInvoices, customerPayments, outstandingBalance),
            _buildTimelineTab(customerBookings, customerJobCards, customerReminders, customerFeedbacks),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab(NandhiRepository repo, WorkshopCustomer customer) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Quick Actions & Communication', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: MotionElevatedButton.icon(
                        onPressed: () => PlatformBridge.dialPhone(customer.phone),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: NandhiColors.statusBlue,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        icon: const Icon(Icons.phone, size: 15),
                        label: const Text('Call', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MotionElevatedButton.icon(
                        onPressed: customer.consentWhatsApp
                            ? () => PlatformBridge.openWhatsApp(
                                  phone: customer.phone,
                                  message: 'Hi ${customer.name}, greetings from NandhiApp Workshop!',
                                )
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366),
                          disabledBackgroundColor: Colors.grey.shade300,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        icon: const Icon(Icons.chat, size: 15),
                        label: const Text('WhatsApp', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MotionOutlinedButton.icon(
                        onPressed: () async {
                          await PlatformBridge.copyToClipboard('${customer.name}: ${customer.phone}');
                          _showSnack('Contact copied to clipboard');
                        },
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10)),
                        icon: const Icon(Icons.content_copy, size: 15),
                        label: const Text('Copy Info', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Customer Privacy & Marketing Consent', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                const SizedBox(height: 10),
                _consentRow(
                  'WhatsApp Reminders & Estimates',
                  customer.consentWhatsApp,
                  (v) => repo.upsertWorkshopCustomer(customer.copyWith(consentWhatsApp: v)),
                ),
                const SizedBox(height: 8),
                _consentRow(
                  'SMS Notifications & Alerts',
                  customer.consentSms,
                  (v) => repo.upsertWorkshopCustomer(customer.copyWith(consentSms: v)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Account & Profile Details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                const SizedBox(height: 8),
                _detailRow('Customer ID', customer.customerId),
                _detailRow('Primary Phone', customer.phone),
                if (customer.altPhone.trim().isNotEmpty) _detailRow('Alt Phone', customer.altPhone),
                _detailRow('Email', customer.email),
                _detailRow('Address', customer.address),
                _detailRow('Lead Source', customer.leadSource),
                _detailRow('Lifetime Spend', _formatInr(customer.totalSpend)),
                _detailRow('Total Visits', '${customer.totalVisits} Times'),
                _detailRow('Last Visit', customer.lastVisitDate),
                _detailRow('Next Due Service', customer.nextDueService),
                if (customer.mergedInto != null && customer.mergedInto!.isNotEmpty)
                  _detailRow('Merged Into Record', customer.mergedInto!),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Preferences & Notes', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    IconButton(
                      onPressed: () => _showNotesEditor(repo, customer),
                      icon: const Icon(Icons.edit, color: NandhiColors.nandhiRed, size: 18),
                      tooltip: 'Edit Notes',
                    ),
                  ],
                ),
                Text(
                  customer.notes.trim().isNotEmpty
                      ? customer.notes
                      : 'No specific preferences logged. Tap edit to add instructions.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: customer.notes.trim().isNotEmpty
                        ? Theme.of(context).colorScheme.onSurface
                        : NandhiColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _consentRow(String label, bool optedIn, ValueChanged<bool> onChanged) {
    return Row(
      children: [
        Icon(
          optedIn ? Icons.check_circle : Icons.cancel,
          color: optedIn ? NandhiColors.statusGreen : NandhiColors.textSecondary,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
        Text(
          optedIn ? 'OPTED IN' : 'OPTED OUT',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: optedIn ? NandhiColors.statusGreen : NandhiColors.textSecondary,
          ),
        ),
        const SizedBox(width: 6),
        NandhiSquashToggle(
          value: optedIn,
          onChanged: onChanged,
          activeColor: NandhiColors.statusGreen,
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12.5, color: NandhiColors.textSecondary)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehiclesTab(NandhiRepository repo, WorkshopCustomer customer, List<Vehicle> vehicles) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Customer Garage (${vehicles.length})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            MotionElevatedButton.icon(
              onPressed: () => _showAddVehicleDialog(repo, customer, repo.vehicles),
              style: ElevatedButton.styleFrom(
                backgroundColor: NandhiColors.nandhiRed,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Vehicle', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (vehicles.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: const [
                  Icon(Icons.directions_car, size: 36, color: NandhiColors.textSecondary),
                  SizedBox(height: 8),
                  Text('No vehicle records directly attached', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  SizedBox(height: 4),
                  Text(
                    'Tap "Add Vehicle" above to register customer car or bike',
                    style: TextStyle(fontSize: 12, color: NandhiColors.textSecondary),
                  ),
                ],
              ),
            ),
          )
        else
          ...vehicles.map((v) {
            final odoHistory = repo.odometerReadings.where((o) => o.vehicleId == v.id).take(3).toList();
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${v.make} ${v.model} ${v.variant}'.trim(),
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                              Text('Reg: ${v.registrationNumber} • Year: ${v.year}',
                                  style: const TextStyle(fontSize: 12, color: NandhiColors.textSecondary)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: NandhiColors.statusBlueBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            v.fuelType.display,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: NandhiColors.statusBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _miniStat('Odometer KM', '${v.odometerKm} KM', bold: true),
                        _miniStat('Next Service', v.nextServiceDate.trim().isNotEmpty ? v.nextServiceDate : 'Due Soon'),
                        _miniStat('Insurance Till', v.insuranceExpiryDate),
                      ],
                    ),
                    if (odoHistory.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Recent Odometer Logs: ${odoHistory.map((e) => '${e.km} km (${e.recordedAt})').join(' • ')}',
                        style: const TextStyle(fontSize: 11, color: NandhiColors.textSecondary),
                      ),
                    ],
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: MotionOutlinedButton.icon(
                        onPressed: () => _showUpdateOdometerDialog(repo, v),
                        icon: const Icon(Icons.speed, size: 15),
                        label: const Text('Update Odometer (Log Reading)', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _miniStat(String label, String value, {bool bold = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: NandhiColors.textSecondary)),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildJobCardsTab(List<JobCard> jobCards, List<Estimate> estimates) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Job Cards & Estimates History (${jobCards.length})',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
        const SizedBox(height: 12),
        if (jobCards.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: const [
                  Icon(Icons.assignment_outlined, size: 36, color: NandhiColors.textSecondary),
                  SizedBox(height: 8),
                  Text('No job cards created for this customer yet', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                ],
              ),
            ),
          )
        else
          ...jobCards.map((jc) {
            final linkedEst = estimates.where((e) => e.jobCardId == jc.id).firstOrNull;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => JobCardDetailScreen(
                        workshopId: jc.workshopId,
                        jobCardId: jc.id,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(jc.jobCardNumber, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                Text('${jc.vehicleMakeModel} • ${jc.vehicleRegNumber}',
                                    style: const TextStyle(fontSize: 12, color: NandhiColors.textSecondary)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: NandhiColors.statusOrangeBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              jc.stage.displayName,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: NandhiColors.statusOrange,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Complaints: ${jc.customerComplaints}', style: const TextStyle(fontSize: 12.5)),
                      Text('Technician: ${jc.assignedTechnician} • Bay: ${jc.assignedBay}',
                          style: const TextStyle(fontSize: 12, color: NandhiColors.textSecondary)),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Billed: ${_formatInr(jc.calculatedTotalCost)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: NandhiColors.statusGreen,
                            ),
                          ),
                          const Text(
                            'Open Job Card ›',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: NandhiColors.primaryBlue),
                          ),
                        ],
                      ),
                      if (linkedEst != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: NandhiColors.canvasCoolGrey100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Estimate v${linkedEst.version}: ${_formatInr(linkedEst.calculatedTotal)}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                linkedEst.status.displayName,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: NandhiColors.nandhiRed,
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
            );
          }),
      ],
    );
  }

  Widget _buildInvoicesPaymentsTab(
    List<Invoice> invoices,
    List<Payment> payments,
    int outstandingBalance,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Invoices & Payment Records', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            Text(
              'Balance: ${_formatInr(outstandingBalance)}',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 14,
                color: outstandingBalance > 0 ? NandhiColors.nandhiRed : NandhiColors.statusGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (invoices.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: const [
                  Icon(Icons.receipt_long_outlined, size: 36, color: NandhiColors.textSecondary),
                  SizedBox(height: 8),
                  Text('No invoices generated yet for this customer', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                ],
              ),
            ),
          )
        else
          ...invoices.map((inv) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(inv.invoiceNumber, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                              Text('Date: ${inv.date}', style: const TextStyle(fontSize: 12, color: NandhiColors.textSecondary)),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: inv.isPaid ? NandhiColors.statusGreenBg : const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              inv.isPaid ? 'PAID' : 'UNPAID',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: inv.isPaid ? NandhiColors.statusGreen : NandhiColors.nandhiRed,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Spares: ${_formatInr(inv.partsTotal)} | Labour: ${_formatInr(inv.labourTotal)}',
                            style: const TextStyle(fontSize: 12, color: NandhiColors.textSecondary),
                          ),
                          Text(
                            _formatInr(inv.grandTotal),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                              color: NandhiColors.statusBlue,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )),
        if (payments.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('Payment Transactions (${payments.length})', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 8),
          ...payments.map((p) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${p.type.displayName} via ${p.method.displayName}',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            Text(
                              'Ref: ${p.reference.trim().isNotEmpty ? p.reference : "Cash Desk"} • ${p.receivedAt}',
                              style: const TextStyle(fontSize: 11.5, color: NandhiColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        _formatInr(p.amount),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: NandhiColors.statusGreen,
                        ),
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ],
    );
  }

  Widget _buildTimelineTab(
    List<Booking> bookings,
    List<JobCard> jobCards,
    List<ServiceReminderLead> reminders,
    List<CustomerFeedbackRecord> feedbacks,
  ) {
    final entries = <Widget>[
      ...bookings.map((b) => _timelineEntry(
            title: 'Service Booking #${b.bookingNumber}',
            subtitle: '${b.vehicle.make} ${b.vehicle.model} • ${b.status.display}',
            timestamp: '${b.scheduledDate} (${b.scheduledTimeSlot})',
            icon: Icons.calendar_month,
            color: NandhiColors.nandhiRed,
          )),
      ...jobCards.map((jc) => _timelineEntry(
            title: 'Job Card ${jc.jobCardNumber}',
            subtitle: '${jc.stage.displayName} • Tech: ${jc.assignedTechnician} • ${jc.customerComplaints}',
            timestamp: jc.createdAt,
            icon: Icons.build,
            color: NandhiColors.statusBlue,
          )),
      ...reminders.map((rem) => _timelineEntry(
            title: 'Service Reminder: ${rem.serviceType}',
            subtitle: 'Due: ${rem.dueDate} • Status: ${rem.status.displayName}',
            timestamp: rem.lastContactedAt ?? 'Scheduled',
            icon: Icons.alarm,
            color: NandhiColors.statusOrange,
          )),
      ...feedbacks.map((fb) => _timelineEntry(
            title: 'Customer Feedback: ${fb.rating} ★',
            subtitle: '"${fb.feedbackText}" (${fb.serviceTaken})',
            timestamp: fb.date,
            icon: Icons.star,
            color: const Color(0xFFF59E0B),
          )),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Complete Service History Timeline', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          const Text('No historical events recorded yet.', style: TextStyle(color: NandhiColors.textSecondary))
        else
          ...entries,
      ],
    );
  }

  Widget _timelineEntry({
    required String title,
    required String subtitle,
    required String timestamp,
    required IconData icon,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: color.withOpacity(0.14), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: NandhiColors.textSecondary)),
                Text(timestamp, style: const TextStyle(fontSize: 11, color: NandhiColors.textTertiary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _tierBg(LoyaltyTier tier) {
    switch (tier) {
      case LoyaltyTier.platinum:
        return const Color(0xFFEDE9FE);
      case LoyaltyTier.gold:
        return const Color(0xFFFEF3C7);
      case LoyaltyTier.silver:
        return const Color(0xFFF1F5F9);
    }
  }

  Color _tierFg(LoyaltyTier tier) {
    switch (tier) {
      case LoyaltyTier.platinum:
        return const Color(0xFF7C3AED);
      case LoyaltyTier.gold:
        return const Color(0xFFD97706);
      case LoyaltyTier.silver:
        return const Color(0xFF475569);
    }
  }
}
