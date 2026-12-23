import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../models/permissions_models.dart';
import '../../../repository/nandhi_repository.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../widgets/brand_widgets.dart';
import '../../../widgets/nandhi_dropin_motion.dart';

class InventoryDialogs {
  static Future<void> showAddOrEditPartDialog(
    BuildContext context, {
    required NandhiRepository repo,
    required String workshopId,
    SparePartInventoryItem? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final skuCtrl = TextEditingController(text: existing?.sku ?? existing?.partNumber ?? '');
    final barcodeCtrl = TextEditingController(text: existing?.barcode ?? '');
    final brandCtrl = TextEditingController(text: existing?.brand ?? 'OEM');
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'Pcs');
    final catCtrl = TextEditingController(text: existing?.category ?? 'Filters & Oils');
    final compatCtrl = TextEditingController(text: existing?.compatibleVehicles.join(', ') ?? '');
    final buyPriceCtrl = TextEditingController(
        text: existing != null ? existing.purchasePrice.round().toString() : '');
    final sellPriceCtrl =
        TextEditingController(text: existing != null ? existing.sellingPrice.toString() : '');
    final gstCtrl = TextEditingController(text: (existing?.gstRate ?? 18.0).toString());
    final qtyCtrl = TextEditingController(text: (existing?.stockQuantity ?? 10).toString());
    final reorderCtrl = TextEditingController(text: (existing?.reorderLevel ?? 5).toString());
    final locCtrl = TextEditingController(text: existing?.location ?? 'Rack A1');
    final supplierCtrl = TextEditingController(text: existing?.supplierName ?? '');
    final warrantyCtrl = TextEditingController(text: (existing?.warrantyMonths ?? 6).toString());
    final batchCtrl = TextEditingController(text: existing?.batchOrSerial ?? '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Spare Part' : 'Edit ${existing.name}',
            style: const TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Part Name *')),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: TextField(controller: skuCtrl, decoration: const InputDecoration(labelText: 'SKU / Part # *'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: barcodeCtrl, decoration: const InputDecoration(labelText: 'Barcode / QR'))),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: TextField(controller: brandCtrl, decoration: const InputDecoration(labelText: 'Brand'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: unitCtrl, decoration: const InputDecoration(labelText: 'Unit (Pcs/Ltrs)'))),
                ],
              ),
              const SizedBox(height: 8),
              TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Category')),
              const SizedBox(height: 8),
              TextField(
                controller: compatCtrl,
                decoration: const InputDecoration(labelText: 'Compatible Vehicles (comma separated)'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: TextField(controller: buyPriceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Purchase ₹ *'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: sellPriceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Selling ₹ *'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: gstCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'GST %'))),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: qtyCtrl,
                      enabled: existing == null,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: existing == null ? 'Opening Stock *' : 'Current Stock (via Adjust)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: reorderCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Reorder Level'))),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'Rack / Shelf'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: warrantyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Warranty (Months)'))),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: TextField(controller: supplierCtrl, decoration: const InputDecoration(labelText: 'Supplier Name'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: batchCtrl, decoration: const InputDecoration(labelText: 'Batch / Serial'))),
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
              final sku = skuCtrl.text.trim();
              final buy = double.tryParse(buyPriceCtrl.text.trim()) ?? 0.0;
              final sell = int.tryParse(sellPriceCtrl.text.trim()) ?? 0;
              if (name.isEmpty || sku.isEmpty || sell <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Name, SKU, and valid Selling Price are required')),
                );
                return;
              }
              final item = SparePartInventoryItem(
                id: existing?.id ?? 'inv_${DateTime.now().millisecondsSinceEpoch}',
                workshopId: workshopId,
                partNumber: sku,
                sku: sku,
                barcode: barcodeCtrl.text.trim().isEmpty ? sku : barcodeCtrl.text.trim(),
                name: name,
                brand: brandCtrl.text.trim().isEmpty ? 'OEM' : brandCtrl.text.trim(),
                unit: unitCtrl.text.trim().isEmpty ? 'Pcs' : unitCtrl.text.trim(),
                category: catCtrl.text.trim().isEmpty ? 'Spares' : catCtrl.text.trim(),
                compatibleVehicles: compatCtrl.text
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList(),
                costPrice: buy.round(),
                purchasePrice: buy,
                sellingPrice: sell,
                gstRate: double.tryParse(gstCtrl.text.trim()) ?? 18.0,
                stockQuantity: existing?.stockQuantity ?? (int.tryParse(qtyCtrl.text.trim()) ?? 0),
                minReorderThreshold: int.tryParse(reorderCtrl.text.trim()) ?? 5,
                reorderLevel: int.tryParse(reorderCtrl.text.trim()) ?? 5,
                shelfLocation: locCtrl.text.trim(),
                location: locCtrl.text.trim(),
                supplierName: supplierCtrl.text.trim(),
                warrantyMonths: int.tryParse(warrantyCtrl.text.trim()) ?? 6,
                batchOrSerial: batchCtrl.text.trim(),
              );
              if (existing == null) {
                repo.addInventoryPart(item);
              } else {
                repo.updateInventoryPart(item);
              }
              Navigator.pop(ctx);
            },
            child: Text(existing == null ? 'Add Spare Part' : 'Save Changes'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    skuCtrl.dispose();
    barcodeCtrl.dispose();
    brandCtrl.dispose();
    unitCtrl.dispose();
    catCtrl.dispose();
    compatCtrl.dispose();
    buyPriceCtrl.dispose();
    sellPriceCtrl.dispose();
    gstCtrl.dispose();
    qtyCtrl.dispose();
    reorderCtrl.dispose();
    locCtrl.dispose();
    supplierCtrl.dispose();
    warrantyCtrl.dispose();
    batchCtrl.dispose();
  }

  static Future<void> showStockAdjustmentDialog(
    BuildContext context, {
    required NandhiRepository repo,
    required SparePartInventoryItem part,
  }) async {
    final canAdjust = WorkshopRolePermissionManager.canAdjustStock(repo.activeStaffRole) ||
        repo.authSession.currentUser?.role == UserRole.workshopPartner ||
        repo.authSession.currentUser?.role == UserRole.admin;
    if (!canAdjust) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stock adjustments require Owner or Manager role.'),
          backgroundColor: NandhiColors.errorRed,
        ),
      );
      return;
    }

    bool useDelta = true;
    final valCtrl = TextEditingController(text: '1');
    final reasonCtrl = TextEditingController();
    const presets = [
      'Damaged in storage',
      'Lost / Shrinkage',
      'Physical audit reconciliation',
      'Supplier bonus units',
    ];

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final parsed = int.tryParse(valCtrl.text.trim()) ?? 0;
          final resulting = useDelta ? (part.stockQuantity + parsed) : parsed;
          return AlertDialog(
            title: Text('Adjust Stock • ${part.name}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Current On-Hand: ${part.stockQuantity} ${part.unit}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Delta (+/-)'),
                        selected: useDelta,
                        onSelected: (_) => setDlg(() => useDelta = true),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Exact Count'),
                        selected: !useDelta,
                        onSelected: (_) => setDlg(() {
                          useDelta = false;
                          valCtrl.text = part.stockQuantity.toString();
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: valCtrl,
                    keyboardType: const TextInputType.numberWithOptions(signed: true),
                    decoration: InputDecoration(
                      labelText: useDelta ? 'Delta (+/- qty) *' : 'New Exact Stock Qty *',
                    ),
                    onChanged: (_) => setDlg(() {}),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Resulting Stock: ${resulting < 0 ? 0 : resulting} ${part.unit}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      color: resulting < part.stockQuantity ? NandhiColors.errorRed : NandhiColors.emeraldGreen,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text('Audit Reason Presets:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: presets
                        .map((p) => ActionChip(
                              label: Text(p, style: const TextStyle(fontSize: 11)),
                              onPressed: () => setDlg(() => reasonCtrl.text = p),
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: reasonCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Mandatory Audit Reason *'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              MotionElevatedButton(
                onPressed: () {
                  final raw = int.tryParse(valCtrl.text.trim());
                  final reason = reasonCtrl.text.trim();
                  if (raw == null || reason.length < 3) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Valid quantity and audit reason are mandatory')),
                    );
                    return;
                  }
                  final delta = useDelta ? raw : (raw - part.stockQuantity);
                  if (delta == 0) {
                    Navigator.pop(ctx);
                    return;
                  }
                  final ok = repo.recordStockMovement(
                    StockMovement(
                      id: 'sm_${DateTime.now().millisecondsSinceEpoch}',
                      workshopId: part.workshopId,
                      partId: part.id,
                      partName: part.name,
                      type: StockMovementType.adjustment,
                      delta: delta,
                      qty: delta.abs(),
                      reason: reason,
                    ),
                  );
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok
                          ? 'Adjusted ${part.name} by ${delta >= 0 ? "+$delta" : delta}'
                          : 'Stock adjustment denied by RBAC permissions'),
                    ),
                  );
                },
                child: const Text('Apply Adjustment'),
              ),
            ],
          );
        },
      ),
    );

    valCtrl.dispose();
    reasonCtrl.dispose();
  }

  static Future<void> showPhysicalStockCountDialog(
    BuildContext context, {
    required NandhiRepository repo,
    required List<SparePartInventoryItem> parts,
  }) async {
    final counts = <String, int>{for (final p in parts) p.id: p.stockQuantity};
    final noteCtrl = TextEditingController(text: 'Scheduled Cycle Physical Count');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final variances = parts.where((p) => (counts[p.id] ?? p.stockQuantity) != p.stockQuantity).toList();
          return AlertDialog(
            title: const Text('Physical Stock Count & Audit', style: TextStyle(fontWeight: FontWeight.w800)),
            content: SizedBox(
              width: double.maxFinite,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: noteCtrl,
                      decoration: const InputDecoration(labelText: 'Cycle Count Reference'),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: parts.length,
                        itemBuilder: (_, i) {
                          final p = parts[i];
                          final counted = counts[p.id] ?? p.stockQuantity;
                          final diff = counted - p.stockQuantity;
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            subtitle: Text(
                              'System: ${p.stockQuantity} ${p.unit}${diff != 0 ? " • Variance: ${diff > 0 ? "+$diff" : diff}" : ""}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: diff == 0 ? null : (diff < 0 ? NandhiColors.errorRed : NandhiColors.emeraldGreen),
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: counted > 0
                                      ? () => setDlg(() => counts[p.id] = counted - 1)
                                      : null,
                                ),
                                Text('$counted', style: const TextStyle(fontWeight: FontWeight.w900)),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: () => setDlg(() => counts[p.id] = counted + 1),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    if (variances.isNotEmpty)
                      Text(
                        '${variances.length} item(s) have variance and will create Stock Adjustments.',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: NandhiColors.accentOrange),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              MotionElevatedButton(
                onPressed: () {
                  final note = noteCtrl.text.trim().isEmpty ? 'Physical Stock Count' : noteCtrl.text.trim();
                  var applied = 0;
                  for (final p in variances) {
                    final delta = (counts[p.id] ?? p.stockQuantity) - p.stockQuantity;
                    if (delta != 0) {
                      final ok = repo.recordStockMovement(
                        StockMovement(
                          id: 'sm_cnt_${DateTime.now().millisecondsSinceEpoch}_${p.id}',
                          workshopId: p.workshopId,
                          partId: p.id,
                          partName: p.name,
                          type: StockMovementType.adjustment,
                          delta: delta,
                          qty: delta.abs(),
                          reason: note,
                        ),
                      );
                      if (ok) applied++;
                    }
                  }
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Physical count reconciled: $applied item(s) updated')),
                  );
                },
                child: Text('Post ${variances.length} Adjustments'),
              ),
            ],
          );
        },
      ),
    );
    noteCtrl.dispose();
  }

  static Future<void> showStockLedgerDialog(
    BuildContext context, {
    required SparePartInventoryItem part,
    required List<StockMovement> movements,
  }) async {
    final partMoves = movements.where((m) => m.partId == part.id).toList();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Stock Ledger • ${part.name}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        content: SizedBox(
          width: double.maxFinite,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 380),
            child: partMoves.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No stock movements recorded yet for this item.'),
                  )
                : ListView.separated(
                    itemCount: partMoves.length,
                    separatorBuilder: (_, __) => const Divider(height: 10),
                    itemBuilder: (_, i) {
                      final m = partMoves[i];
                      final d = m.signedDelta;
                      return Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: d >= 0 ? NandhiColors.successGreenBg : NandhiColors.errorRedBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${d >= 0 ? "+$d" : "$d"}',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: d >= 0 ? NandhiColors.successGreenDark : NandhiColors.errorRed,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.type.displayName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                                Text(
                                  '${m.reason}\n${m.previousQty} → ${m.newQty} • ${m.doneBy} • ${m.at}',
                                  style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  static Future<void> showBarcodeScanDialog(
    BuildContext context, {
    required List<SparePartInventoryItem> parts,
    required void Function(String code) onSelectCode,
  }) async {
    final codeCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final q = codeCtrl.text.trim().toLowerCase();
          final matched = q.isEmpty
              ? parts.take(6).toList()
              : parts
                  .where((p) =>
                      p.barcode.toLowerCase().contains(q) ||
                      p.sku.toLowerCase().contains(q) ||
                      p.partNumber.toLowerCase().contains(q) ||
                      p.name.toLowerCase().contains(q))
                  .toList();
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.qr_code_scanner, color: NandhiColors.primaryBlue),
                SizedBox(width: 8),
                Text('Barcode / SKU Lookup', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: codeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Enter or Scan Barcode / SKU',
                      prefixIcon: Icon(Icons.qr_code),
                    ),
                    onChanged: (_) => setDlg(() {}),
                  ),
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: matched.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('No part matched that barcode or SKU.'),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: matched.length,
                            itemBuilder: (_, i) {
                              final p = matched[i];
                              return ListTile(
                                dense: true,
                                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                subtitle: Text('SKU: ${p.sku} • Barcode: ${p.barcode.isEmpty ? "-" : p.barcode}'),
                                trailing: StatusBadge(text: '${p.stockQuantity} ${p.unit}', color: NandhiColors.primaryBlue),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  onSelectCode(p.sku);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
              MotionElevatedButton(
                onPressed: () {
                  final val = codeCtrl.text.trim();
                  Navigator.pop(ctx);
                  if (val.isNotEmpty) onSelectCode(val);
                },
                child: const Text('Apply Filter'),
              ),
            ],
          );
        },
      ),
    );
    codeCtrl.dispose();
  }
}
