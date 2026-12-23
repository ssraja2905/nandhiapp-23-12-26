import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/models.dart';
import '../../../repository/nandhi_repository.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../widgets/brand_widgets.dart';
import '../../../widgets/nandhi_dropin_motion.dart';
import '../../../widgets/nandhi_motion_widgets.dart';

class SuppliersSubTab extends StatefulWidget {
  final NandhiRepository repo;
  final String workshopId;
  final List<Supplier> suppliers;
  final List<PurchaseOrder> purchaseOrders;
  final List<GoodsReceipt> goodsReceipts;
  final List<SupplierPayment> supplierPayments;
  final List<SparePartInventoryItem> inventory;

  const SuppliersSubTab({
    super.key,
    required this.repo,
    required this.workshopId,
    required this.suppliers,
    required this.purchaseOrders,
    required this.goodsReceipts,
    required this.supplierPayments,
    required this.inventory,
  });

  @override
  State<SuppliersSubTab> createState() => _SuppliersSubTabState();
}

class _SuppliersSubTabState extends State<SuppliersSubTab> {
  int _section = 0; // 0: Suppliers, 1: Orders (PO), 2: GRN, 3: Payments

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

  Future<void> _showAddOrEditSupplierDialog({Supplier? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final gstinCtrl = TextEditingController(text: existing?.gstin ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final cityCtrl = TextEditingController(text: existing?.city ?? 'Coimbatore');
    final termsCtrl = TextEditingController(text: (existing?.paymentTermsDays ?? 30).toString());
    final productsCtrl = TextEditingController(
      text: existing != null && existing.products.isNotEmpty
          ? existing.products.join(', ')
          : 'Engine Oils, Filters, Brake Pads',
    );
    final balanceCtrl = TextEditingController(text: (existing?.balancePayable ?? 0).toString());

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add New Parts Supplier' : 'Edit Parts Supplier',
            style: const TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Supplier Company Name *')),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone *'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email'))),
                ],
              ),
              const SizedBox(height: 8),
              TextField(controller: gstinCtrl, decoration: const InputDecoration(labelText: 'GSTIN Tax ID', hintText: '33AAAAA0000A1Z5')),
              const SizedBox(height: 8),
              TextField(controller: addressCtrl, decoration: const InputDecoration(labelText: 'Street Address')),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: TextField(controller: cityCtrl, decoration: const InputDecoration(labelText: 'City'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: termsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Terms (Days)'))),
                ],
              ),
              const SizedBox(height: 8),
              TextField(controller: productsCtrl, decoration: const InputDecoration(labelText: 'Supplied Products (comma separated)')),
              const SizedBox(height: 8),
              TextField(controller: balanceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Outstanding Balance (₹)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          MotionElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) {
                _showSnack('Supplier name and phone are required', isError: true);
                return;
              }
              final prods = productsCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
              final sup = Supplier(
                id: existing?.id ?? 'sup_${DateTime.now().millisecondsSinceEpoch}',
                workshopId: existing?.workshopId.isNotEmpty == true ? existing!.workshopId : widget.workshopId,
                name: nameCtrl.text.trim(),
                phone: phoneCtrl.text.trim(),
                email: emailCtrl.text.trim(),
                city: cityCtrl.text.trim(),
                gstNumber: gstinCtrl.text.trim(),
                address: addressCtrl.text.trim(),
                paymentTermsDays: int.tryParse(termsCtrl.text.trim()) ?? 30,
                balancePayable: int.tryParse(balanceCtrl.text.trim()) ?? 0,
                products: prods,
              );
              if (existing == null) {
                widget.repo.addSupplier(sup);
                _showSnack('Added supplier ${sup.name}');
              } else {
                widget.repo.updateSupplier(sup);
                _showSnack('Updated supplier ${sup.name}');
              }
              Navigator.pop(ctx);
            },
            child: Text(existing == null ? 'Save Supplier' : 'Update Supplier'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();
    gstinCtrl.dispose();
    addressCtrl.dispose();
    cityCtrl.dispose();
    termsCtrl.dispose();
    productsCtrl.dispose();
    balanceCtrl.dispose();
  }

  Future<void> _showSupplierDetailDialog(Supplier sup) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(sup.name, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Phone: ${sup.phone}'),
              if (sup.email.isNotEmpty) Text('Email: ${sup.email}'),
              Text('GSTIN: ${sup.gstin.isEmpty ? "Unregistered" : sup.gstin}'),
              Text('Address: ${sup.address.isEmpty ? "N/A" : sup.address}, ${sup.city}'),
              Text('Payment Terms: Net ${sup.paymentTermsDays} Days'),
              const SizedBox(height: 6),
              Text(
                'Balance Payable: ₹${sup.balancePayable}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: sup.balancePayable > 0 ? NandhiColors.errorRed : NandhiColors.emeraldGreen,
                ),
              ),
              if (sup.products.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('Products: ${sup.products.join(", ")}', style: const TextStyle(color: NandhiColors.primaryBlue)),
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
              _showAddOrEditSupplierDialog(existing: sup);
            },
            child: const Text('Edit'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteSupplier(Supplier sup) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Supplier?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text("Are you sure you want to remove '${sup.name}' from workshop suppliers?"),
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
      widget.repo.deleteSupplier(sup.id);
      _showSnack('Deleted ${sup.name}');
    }
  }

  Future<void> _showCreatePurchaseOrderDialog({String? initialSupplierId}) async {
    if (widget.suppliers.isEmpty) {
      _showSnack('Please add a supplier before creating a PO.', isError: true);
      return;
    }
    String selectedSupplierId = initialSupplierId ?? widget.suppliers.first.id;
    String selectedPartId = widget.inventory.firstOrNull?.id ?? '';
    final qtyCtrl = TextEditingController(text: '10');
    final costCtrl = TextEditingController(
      text: widget.inventory.firstOrNull?.purchasePrice.round().toString() ?? '500',
    );
    final daysCtrl = TextEditingController(text: '3');
    final notesCtrl = TextEditingController(text: 'Standard shop replenishment');
    final List<PurchaseOrderItem> items = [];

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final subtotal = items.fold<int>(0, (s, i) => s + i.totalPrice);
          final tax = (subtotal * 0.18).round();
          final total = subtotal + tax;
          return AlertDialog(
            title: const Text('Create Purchase Order (PO)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Select Supplier:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<String>(
                      value: widget.suppliers.any((s) => s.id == selectedSupplierId)
                          ? selectedSupplierId
                          : widget.suppliers.first.id,
                      isExpanded: true,
                      items: widget.suppliers
                          .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) => setDlg(() => selectedSupplierId = v ?? widget.suppliers.first.id),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Add Part to Order:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                          if (widget.inventory.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              value: widget.inventory.any((p) => p.id == selectedPartId)
                                  ? selectedPartId
                                  : widget.inventory.first.id,
                              isExpanded: true,
                              items: widget.inventory
                                  .map((p) => DropdownMenuItem(
                                        value: p.id,
                                        child: Text('${p.name} (Stock: ${p.stockQuantity})', overflow: TextOverflow.ellipsis),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                final matched = widget.inventory.where((p) => p.id == v).firstOrNull;
                                setDlg(() {
                                  selectedPartId = v ?? '';
                                  if (matched != null) {
                                    costCtrl.text = matched.purchasePrice.round().toString();
                                  }
                                });
                              },
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: qtyCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(labelText: 'Qty', isDense: true),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: costCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(labelText: 'Cost (₹)', isDense: true),
                                ),
                              ),
                              const SizedBox(width: 8),
                              MotionElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.primaryBlue, foregroundColor: Colors.white),
                                onPressed: () {
                                  final part = widget.inventory.where((p) => p.id == selectedPartId).firstOrNull;
                                  final q = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                                  final c = int.tryParse(costCtrl.text.trim()) ?? 0;
                                  if (part != null && q > 0 && c > 0) {
                                    setDlg(() {
                                      items.add(PurchaseOrderItem(
                                        partId: part.id,
                                        partName: part.name,
                                        orderQuantity: q,
                                        unitCost: c,
                                      ));
                                    });
                                  }
                                },
                                child: const Text('+ Add'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text('Order Line Items (${items.length}):', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                    const SizedBox(height: 4),
                    if (items.isEmpty)
                      Text(
                        'Add at least one spare part line item above.',
                        style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      )
                    else
                      ...List.generate(items.length, (idx) {
                        final it = items[idx];
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text('${it.partName} x${it.orderQuantity}', style: const TextStyle(fontSize: 12))),
                            Text('₹${it.totalPrice}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                            IconButton(
                              tooltip: 'Remove item',
                              icon: const Icon(Icons.close, size: 16, color: NandhiColors.errorRed),
                              onPressed: () => setDlg(() => items.removeAt(idx)),
                            ),
                          ],
                        );
                      }),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: TextField(controller: daysCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ETA (Days)', isDense: true))),
                        const SizedBox(width: 8),
                        Expanded(flex: 2, child: TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes', isDense: true))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: NandhiColors.primaryBlueSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Amount (incl. 18% GST):', style: TextStyle(fontSize: 12, color: NandhiColors.primaryBlue)),
                          Text('₹$total', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: NandhiColors.primaryBlue)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              MotionElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
                onPressed: items.isEmpty
                    ? null
                    : () {
                        final supplier = widget.suppliers.where((s) => s.id == selectedSupplierId).firstOrNull ?? widget.suppliers.first;
                        final poNo = 'PO-${DateFormat('yyyyMMdd').format(DateTime.now())}-${100 + Random().nextInt(900)}';
                        final po = PurchaseOrder(
                          id: 'po_${DateTime.now().millisecondsSinceEpoch}',
                          poNumber: poNo,
                          workshopId: widget.workshopId,
                          supplierId: supplier.id,
                          supplierName: supplier.name,
                          items: List<PurchaseOrderItem>.from(items),
                          subtotal: subtotal,
                          taxAmount: tax,
                          totalAmount: total,
                          status: 'Ordered',
                          poStatus: PurchaseOrderStatus.ordered,
                          orderedAt: DateFormat('dd MMM yyyy').format(DateTime.now()),
                          expectedDeliveryAt: 'In ${daysCtrl.text.trim().isEmpty ? "3" : daysCtrl.text.trim()} days',
                          createdBy: 'Store Manager',
                          notes: notesCtrl.text.trim(),
                        );
                        widget.repo.createPurchaseOrder(po);
                        Navigator.pop(ctx);
                        _showSnack('Placed ${po.poNumber} with ${supplier.name}');
                      },
                child: const Text('Submit & Place PO'),
              ),
            ],
          );
        },
      ),
    );

    qtyCtrl.dispose();
    costCtrl.dispose();
    daysCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _showPoDetailDialog(PurchaseOrder po) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('PO ${po.poNumber}', style: const TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Supplier: ${po.supplierName}', style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('Status: ${po.poStatus.displayName}', style: const TextStyle(color: NandhiColors.primaryBlue, fontWeight: FontWeight.w700)),
              Text('Ordered: ${po.orderedAt} • Expected: ${po.expectedDeliveryAt}'),
              const Divider(),
              if (po.items.isEmpty)
                Text(po.displaySummary)
              else
                ...po.items.map((item) => Text('• ${item.partName}: ${item.receivedQuantity}/${item.orderQuantity} @ ₹${item.unitCost} = ₹${item.totalPrice}')),
              const Divider(),
              Text('Subtotal: ₹${po.subtotal} • Tax: ₹${po.taxAmount}'),
              Text('Total Amount: ₹${po.totalAmount}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: NandhiColors.nandhiRed)),
              if (po.notes.isNotEmpty) Text('Notes: ${po.notes}'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          MotionElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx);
              _showEditPoDialog(po);
            },
            child: const Text('Edit PO'),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditPoDialog(PurchaseOrder po) async {
    var status = po.poStatus;
    final expCtrl = TextEditingController(text: po.expectedDeliveryAt);
    final notesCtrl = TextEditingController(text: po.notes);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Edit Purchase Order ${po.poNumber}', style: const TextStyle(fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Order Status:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [PurchaseOrderStatus.draft, PurchaseOrderStatus.ordered, PurchaseOrderStatus.cancelled].map((st) {
                    return FilterChip(
                      selected: status == st,
                      label: Text(st.displayName, style: const TextStyle(fontSize: 11.5)),
                      onSelected: (_) => setDlg(() => status = st),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                TextField(controller: expCtrl, decoration: const InputDecoration(labelText: 'Expected Delivery')),
                const SizedBox(height: 8),
                TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Order Notes')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            MotionElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
              onPressed: () {
                widget.repo.updatePurchaseOrder(
                  po.copyWith(
                    poStatus: status,
                    status: status.displayName,
                    expectedDeliveryAt: expCtrl.text.trim(),
                    notes: notesCtrl.text.trim(),
                  ),
                );
                Navigator.pop(ctx);
                _showSnack('Updated ${po.poNumber}');
              },
              child: const Text('Update PO'),
            ),
          ],
        ),
      ),
    );
    expCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _confirmDeletePo(PurchaseOrder po) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Purchase Order?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text('Delete ${po.poNumber} for ${po.supplierName} (₹${po.totalAmount})?'),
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
      widget.repo.deletePurchaseOrder(po.id);
      _showSnack('Deleted ${po.poNumber}');
    }
  }

  Future<void> _showReceiveGrnDialog(PurchaseOrder po) async {
    final qtyCtrls = <String, TextEditingController>{
      for (final it in po.items)
        it.partId: TextEditingController(
          text: (it.orderQuantity - it.receivedQuantity).clamp(0, 99999).toString(),
        ),
    };
    final estBill = po.items.fold<int>(
      0,
      (s, it) => s + ((it.orderQuantity - it.receivedQuantity).clamp(0, 99999) * it.unitCost),
    );
    final invNoCtrl = TextEditingController(
      text: 'INV-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
    );
    final invAmtCtrl = TextEditingController(text: (estBill > 0 ? estBill : po.totalAmount).toString());
    final recByCtrl = TextEditingController(text: 'Store Keeper');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Goods Receipt Note (GRN)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text('PO: ${po.poNumber} • ${po.supplierName}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: NandhiColors.successGreenBg, borderRadius: BorderRadius.circular(8)),
                child: const Text(
                  'Stock quantities increase ONLY when goods are received here.',
                  style: TextStyle(fontSize: 11.5, color: NandhiColors.successGreenDark, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 10),
              const Text('Verify Items Delivered (Partial Allowed):', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
              const SizedBox(height: 6),
              ...po.items.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.partName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                              Text('Ordered: ${item.orderQuantity} | Prev Rec\'d: ${item.receivedQuantity}', style: const TextStyle(fontSize: 11)),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 90,
                          child: TextField(
                            controller: qtyCtrls[item.partId],
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Rec Qty', isDense: true),
                          ),
                        ),
                      ],
                    ),
                  )),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(controller: invNoCtrl, decoration: const InputDecoration(labelText: 'Supplier Bill No. *', isDense: true)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextField(controller: invAmtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Bill ₹', isDense: true)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(controller: recByCtrl, decoration: const InputDecoration(labelText: 'Inspected & Received By', isDense: true)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          MotionElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
            onPressed: () {
              final recItems = po.items
                  .map((it) => it.copyWith(receivedQuantity: int.tryParse(qtyCtrls[it.partId]?.text.trim() ?? '0') ?? 0))
                  .where((it) => it.receivedQuantity > 0)
                  .toList();
              final billAmt = int.tryParse(invAmtCtrl.text.trim()) ?? 0;
              final grn = GoodsReceipt(
                id: 'grn_${DateTime.now().millisecondsSinceEpoch}',
                grnNumber: 'GRN-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
                purchaseOrderId: po.id,
                supplierId: po.supplierId,
                workshopId: po.workshopId,
                itemsReceived: recItems,
                receivedAt: DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
                receivedBy: recByCtrl.text.trim().isEmpty ? 'Store Keeper' : recByCtrl.text.trim(),
                invoiceNumber: invNoCtrl.text.trim(),
                invoiceAmount: billAmt,
              );
              widget.repo.recordGoodsReceipt(
                grn,
                who: grn.receivedBy,
                invoiceNumber: invNoCtrl.text.trim(),
                invoiceAmount: billAmt,
              );
              Navigator.pop(ctx);
              _showSnack('GRN ${grn.grnNumber} posted & stock updated');
            },
            child: const Text('Confirm Receipt & Add Stock'),
          ),
        ],
      ),
    );

    for (final c in qtyCtrls.values) {
      c.dispose();
    }
    invNoCtrl.dispose();
    invAmtCtrl.dispose();
    recByCtrl.dispose();
  }

  Future<void> _showPaySupplierDialog(Supplier sup) async {
    final amtCtrl = TextEditingController(text: sup.balancePayable.clamp(0, 9999999).toString());
    final refCtrl = TextEditingController(text: 'NEFT-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}');
    final notesCtrl = TextEditingController(text: 'Settlement against pending invoices');
    var method = PaymentMethod.bankTransfer;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Record Supplier Payment', style: TextStyle(fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Supplier: ${sup.name} • Current Due: ₹${sup.balancePayable}', style: const TextStyle(fontSize: 12.5)),
                const SizedBox(height: 10),
                TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Payment Amount (₹) *')),
                const SizedBox(height: 10),
                const Text('Payment Method:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  children: [PaymentMethod.bankTransfer, PaymentMethod.upi, PaymentMethod.cash, PaymentMethod.cheque].map((m) {
                    return FilterChip(
                      selected: method == m,
                      label: Text(m.displayName, style: const TextStyle(fontSize: 11)),
                      onSelected: (_) => setDlg(() => method = m),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                TextField(controller: refCtrl, decoration: const InputDecoration(labelText: 'Transaction / Cheque / UTR Ref')),
                const SizedBox(height: 8),
                TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Payment Memo / Notes')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            MotionElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.emeraldGreen, foregroundColor: Colors.white),
              onPressed: () {
                final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
                if (amt <= 0) return;
                final sp = SupplierPayment(
                  id: 'sp_pay_${DateTime.now().millisecondsSinceEpoch}',
                  supplierId: sup.id,
                  workshopId: sup.workshopId,
                  amount: amt,
                  method: method,
                  reference: refCtrl.text.trim(),
                  paidAt: DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
                  paidBy: 'Workshop Accounts',
                  notes: notesCtrl.text.trim(),
                );
                widget.repo.recordSupplierPayment(sp, who: 'Workshop Accounts');
                Navigator.pop(ctx);
                _showSnack('Recorded ₹$amt payment to ${sup.name}');
              },
              child: const Text('Record Payment'),
            ),
          ],
        ),
      ),
    );
    amtCtrl.dispose();
    refCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _showPurchaseReturnDialog(Supplier sup) async {
    if (widget.inventory.isEmpty) {
      _showSnack('No spare parts available to return.', isError: true);
      return;
    }
    String selectedPartId = widget.inventory.first.id;
    final qtyCtrl = TextEditingController(text: '1');
    final reasonCtrl = TextEditingController(text: 'Damaged packaging / Defective batch');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final selectedPart = widget.inventory.where((p) => p.id == selectedPartId).firstOrNull;
          final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
          final credit = qty * (selectedPart?.purchasePrice.round() ?? 0);
          return AlertDialog(
            title: Text('Purchase Return • ${sup.name}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: NandhiColors.errorRedBg, borderRadius: BorderRadius.circular(8)),
                    child: const Text(
                      'This reduces inventory stock and deducts cost from supplier balance.',
                      style: TextStyle(fontSize: 11.5, color: NandhiColors.errorRed, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: widget.inventory.any((p) => p.id == selectedPartId) ? selectedPartId : widget.inventory.first.id,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Select Part to Return'),
                    items: widget.inventory.map((p) => DropdownMenuItem(value: p.id, child: Text('${p.name} (${p.stockQuantity} left)'))).toList(),
                    onChanged: (v) => setDlg(() => selectedPartId = v ?? widget.inventory.first.id),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setDlg(() {}),
                    decoration: const InputDecoration(labelText: 'Return Quantity'),
                  ),
                  const SizedBox(height: 8),
                  TextField(controller: reasonCtrl, decoration: const InputDecoration(labelText: 'Return Reason * (Mandatory)')),
                  const SizedBox(height: 8),
                  Text(
                    'Credit to Supplier Balance: ₹$credit',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: NandhiColors.emeraldGreen),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              MotionElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
                onPressed: () {
                  final q = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                  if (q <= 0 || reasonCtrl.text.trim().isEmpty) return;
                  widget.repo.recordPurchaseReturn(sup.id, selectedPartId, q, reasonCtrl.text.trim());
                  Navigator.pop(ctx);
                  _showSnack('Purchase return posted for ${sup.name}');
                },
                child: const Text('Post Return'),
              ),
            ],
          );
        },
      ),
    );
    qtyCtrl.dispose();
    reasonCtrl.dispose();
  }

  Future<void> _showRecordBillDialog(Supplier sup) async {
    final invCtrl = TextEditingController(text: 'BILL-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}');
    final amtCtrl = TextEditingController(text: '5000');
    final notesCtrl = TextEditingController(text: 'Monthly consumables & lubes supply');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record Supplier Invoice / Bill', style: TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Supplier: ${sup.name}', style: const TextStyle(fontSize: 12.5)),
              const SizedBox(height: 8),
              TextField(controller: invCtrl, decoration: const InputDecoration(labelText: 'Supplier Bill / Invoice No. *')),
              const SizedBox(height: 8),
              TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Bill Amount (₹) *')),
              const SizedBox(height: 8),
              TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes / Description')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          MotionElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
            onPressed: () {
              final amt = int.tryParse(amtCtrl.text.trim()) ?? 0;
              if (invCtrl.text.trim().isEmpty || amt <= 0) return;
              widget.repo.recordSupplierBill(
                sup.id,
                invCtrl.text.trim(),
                amt,
                notes: notesCtrl.text.trim(),
                workshopId: widget.workshopId,
              );
              Navigator.pop(ctx);
              _showSnack('Added ₹$amt bill to ${sup.name} balance');
            },
            child: const Text('Add to Balance'),
          ),
        ],
      ),
    );
    invCtrl.dispose();
    amtCtrl.dispose();
    notesCtrl.dispose();
  }

  Color _poColor(PurchaseOrderStatus s) {
    switch (s) {
      case PurchaseOrderStatus.received:
        return NandhiColors.emeraldGreen;
      case PurchaseOrderStatus.partiallyReceived:
        return NandhiColors.amberWarning;
      case PurchaseOrderStatus.ordered:
        return NandhiColors.primaryBlue;
      case PurchaseOrderStatus.draft:
        return Colors.grey;
      case PurchaseOrderStatus.cancelled:
        return NandhiColors.errorRed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPayable = widget.suppliers.fold<int>(0, (s, sup) => s + sup.balancePayable);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Payables Summary Banner + Create PO / Add Supplier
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
                    Text('Total Supplier Payables', style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    Text(
                      '₹${NumberFormat('#,##,###').format(totalPayable)}',
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: NandhiColors.nandhiRed),
                    ),
                  ],
                ),
              ),
              MotionElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
                onPressed: () => _showCreatePurchaseOrderDialog(),
                icon: const Icon(Icons.add_shopping_cart, size: 15),
                label: const Text('Create PO', style: TextStyle(fontSize: 11.5)),
              ),
              const SizedBox(width: 6),
              MotionOutlinedButton.icon(
                onPressed: () => _showAddOrEditSupplierDialog(),
                icon: const Icon(Icons.person_add_outlined, size: 15),
                label: const Text('Add Supplier', style: TextStyle(fontSize: 11.5)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 4 Sub-section Tabs
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ('Suppliers (${widget.suppliers.length})', 0),
              ('Orders (${widget.purchaseOrders.length})', 1),
              ('GRN (${widget.goodsReceipts.length})', 2),
              ('Payments (${widget.supplierPayments.length})', 3),
            ].map((item) {
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  selected: _section == item.$2,
                  label: Text(item.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                  onSelected: (_) => setState(() => _section = item.$2),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),

        if (_section == 0) ...[
          if (widget.suppliers.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('No suppliers added yet.')))
          else
            ...widget.suppliers.map((sup) {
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
                                Text(sup.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                Text(
                                  'GSTIN: ${sup.gstin.isEmpty ? "Not Registered" : sup.gstin}',
                                  style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                ),
                                Text(
                                  '${sup.phone}${sup.email.isNotEmpty ? " • ${sup.email}" : ""}',
                                  style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Balance Payable', style: TextStyle(fontSize: 10.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                              Text(
                                '₹${sup.balancePayable}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: sup.balancePayable > 0 ? NandhiColors.nandhiRed : NandhiColors.emeraldGreen,
                                ),
                              ),
                              Text('Terms: Net ${sup.paymentTermsDays}d', style: const TextStyle(fontSize: 10.5)),
                            ],
                          ),
                        ],
                      ),
                      if (sup.address.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text('Address: ${sup.address}, ${sup.city}', style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      ],
                      if (sup.products.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text('Products: ${sup.products.join(", ")}', style: const TextStyle(fontSize: 11.5, color: NandhiColors.primaryBlue, fontWeight: FontWeight.w600)),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            tooltip: 'View Supplier',
                            icon: const Icon(Icons.visibility_outlined, size: 19, color: NandhiColors.primaryBlue),
                            onPressed: () => _showSupplierDetailDialog(sup),
                          ),
                          IconButton(
                            tooltip: 'Edit Supplier',
                            icon: const Icon(Icons.edit_outlined, size: 19, color: NandhiColors.amberWarning),
                            onPressed: () => _showAddOrEditSupplierDialog(existing: sup),
                          ),
                          IconButton(
                            tooltip: 'Delete Supplier',
                            icon: const Icon(Icons.delete_outline, size: 19, color: NandhiColors.errorRed),
                            onPressed: () => _confirmDeleteSupplier(sup),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          MotionOutlinedButton.icon(
                            onPressed: () => _showCreatePurchaseOrderDialog(initialSupplierId: sup.id),
                            icon: const Icon(Icons.add_shopping_cart, size: 14),
                            label: const Text('New PO', style: TextStyle(fontSize: 11.5)),
                          ),
                          MotionOutlinedButton.icon(
                            onPressed: () => _showRecordBillDialog(sup),
                            icon: const Icon(Icons.receipt_outlined, size: 14),
                            label: const Text('Add Bill', style: TextStyle(fontSize: 11.5)),
                          ),
                          MotionElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.emeraldGreen, foregroundColor: Colors.white),
                            onPressed: () => _showPaySupplierDialog(sup),
                            icon: const Icon(Icons.payments_outlined, size: 14),
                            label: const Text('Pay Due', style: TextStyle(fontSize: 11.5)),
                          ),
                          MotionOutlinedButton.icon(
                            onPressed: () => _showPurchaseReturnDialog(sup),
                            icon: const Icon(Icons.assignment_return_outlined, size: 14, color: NandhiColors.nandhiRed),
                            label: const Text('Return', style: TextStyle(fontSize: 11.5, color: NandhiColors.nandhiRed)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ] else if (_section == 1) ...[
          if (widget.purchaseOrders.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('No purchase orders placed yet.')))
          else
            ...widget.purchaseOrders.map((po) {
              final canGrn = po.poStatus == PurchaseOrderStatus.ordered ||
                  po.poStatus == PurchaseOrderStatus.partiallyReceived;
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
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(po.poNumber, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                                Text('Supplier: ${po.supplierName}', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                                Text('Ordered: ${po.orderedAt}', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                              ],
                            ),
                          ),
                          StatusBadge(text: po.poStatus.displayName, color: _poColor(po.poStatus)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: po.items.isEmpty
                            ? Text(po.displaySummary, style: const TextStyle(fontSize: 12))
                            : Column(
                                children: po.items
                                    .map((it) => Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(child: Text(it.partName, style: const TextStyle(fontSize: 11.5))),
                                            Text('${it.receivedQuantity}/${it.orderQuantity} rec\'d @ ₹${it.unitCost}', style: const TextStyle(fontSize: 11.5)),
                                          ],
                                        ))
                                    .toList(),
                              ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Total: ₹${po.totalAmount}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                              Row(
                                children: [
                                  IconButton(
                                    tooltip: 'View PO',
                                    icon: const Icon(Icons.visibility_outlined, size: 19, color: NandhiColors.primaryBlue),
                                    onPressed: () => _showPoDetailDialog(po),
                                  ),
                                  IconButton(
                                    tooltip: 'Edit PO',
                                    icon: const Icon(Icons.edit_outlined, size: 19, color: NandhiColors.amberWarning),
                                    onPressed: () => _showEditPoDialog(po),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete PO',
                                    icon: const Icon(Icons.delete_outline, size: 19, color: NandhiColors.errorRed),
                                    onPressed: () => _confirmDeletePo(po),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const Spacer(),
                          if (canGrn)
                            MotionElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: NandhiColors.nandhiRed, foregroundColor: Colors.white),
                              onPressed: () => _showReceiveGrnDialog(po),
                              icon: const Icon(Icons.download_outlined, size: 15),
                              label: const Text('Receive GRN', style: TextStyle(fontSize: 11.5)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ] else if (_section == 2) ...[
          if (widget.goodsReceipts.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('No goods receipts recorded yet.')))
          else
            ...widget.goodsReceipts.map((grn) {
              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Theme.of(context).dividerColor),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(grn.grnNumber, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                          Text(grn.receivedAt, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                        ],
                      ),
                      Text('PO: ${grn.purchaseOrderId} • By: ${grn.receivedBy}', style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      if (grn.invoiceNumber.isNotEmpty)
                        Text('Supplier Bill: ${grn.invoiceNumber} (₹${grn.invoiceAmount})', style: const TextStyle(fontSize: 12, color: NandhiColors.primaryBlue, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      ...grn.itemsReceived.map((it) => Text('• ${it.partName}: +${it.receivedQuantity} received', style: const TextStyle(fontSize: 11.5))),
                    ],
                  ),
                ),
              );
            }),
        ] else ...[
          if (widget.supplierPayments.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('No supplier payments recorded yet.')))
          else
            ...widget.supplierPayments.map((sp) {
              final supName = widget.suppliers.where((s) => s.id == sp.supplierId).firstOrNull?.name ?? 'Supplier';
              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Theme.of(context).dividerColor),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(supName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                            Text('${sp.method.displayName} • Ref: ${sp.reference.isEmpty ? "N/A" : sp.reference}', style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                            Text('${sp.paidAt} (${sp.paidBy})', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                          ],
                        ),
                      ),
                      Text('₹${sp.amount}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: NandhiColors.emeraldGreen)),
                    ],
                  ),
                ),
              );
            }),
        ],
      ],
    );
  }
}
