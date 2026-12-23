import 'package:flutter/material.dart';
import '../../../models/models.dart';
import '../../../models/permissions_models.dart';
import '../../../repository/nandhi_repository.dart';
import '../../../theme/nandhi_theme.dart';
import '../../../widgets/brand_widgets.dart';
import 'inventory_dialogs.dart';
import '../../../widgets/nandhi_dropin_motion.dart';
import '../../../widgets/nandhi_motion_widgets.dart';

class InventorySubTab extends StatefulWidget {
  final NandhiRepository repo;
  final String workshopId;
  final List<SparePartInventoryItem> parts;
  final List<StockMovement> movements;
  final bool isTechnician;

  const InventorySubTab({
    super.key,
    required this.repo,
    required this.workshopId,
    required this.parts,
    required this.movements,
    required this.isTechnician,
  });

  @override
  State<InventorySubTab> createState() => _InventorySubTabState();
}

class _InventorySubTabState extends State<InventorySubTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _lowStockOnly = false;
  String _categoryFilter = 'ALL';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showPartDetail(SparePartInventoryItem p) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _kv('SKU / Part #', p.sku),
              _kv('Barcode', p.barcode.isEmpty ? '-' : p.barcode),
              _kv('Brand & Unit', '${p.brand} • ${p.unit}'),
              _kv('Category', p.category),
              _kv('Stock On Hand', '${p.stockQuantity} ${p.unit} (Reorder <= ${p.reorderLevel})'),
              _kv('Purchase Cost', '₹${p.purchasePrice.round()}'),
              _kv('Selling Price', '₹${p.sellingPrice} (Margin ${p.profitMarginPercent}%)'),
              _kv('GST Rate', '${p.gstRate.round()}%'),
              _kv('Shelf / Rack', p.location),
              _kv('Supplier', p.supplierName.isEmpty ? '-' : p.supplierName),
              _kv('Warranty', '${p.warrantyMonths} Months'),
              if (p.compatibleVehicles.isNotEmpty)
                _kv('Compatible Models', p.compatibleVehicles.join(', ')),
              if (p.batchOrSerial.isNotEmpty) _kv('Batch / Serial', p.batchOrSerial),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 118, child: Text(k, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
          Expanded(child: Text(v, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repo;
    final canAdjust = !widget.isTechnician &&
        (WorkshopRolePermissionManager.canAdjustStock(repo.activeStaffRole) ||
            repo.authSession.currentUser?.role == UserRole.workshopPartner ||
            repo.authSession.currentUser?.role == UserRole.admin);
    final categories = <String>{'ALL', ...widget.parts.map((p) => p.category).where((c) => c.isNotEmpty)}.toList();
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = widget.parts.where((p) {
      if (_lowStockOnly && !p.isLowStock) return false;
      if (_categoryFilter != 'ALL' && p.category != _categoryFilter) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.sku.toLowerCase().contains(q) ||
          p.barcode.toLowerCase().contains(q) ||
          p.brand.toLowerCase().contains(q) ||
          p.compatibleVehicles.any((v) => v.toLowerCase().contains(q));
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search + Barcode + Actions
        Row(
          children: [
            Expanded(
              child: NandhiExpandingSearchPill(
 controller: _searchCtrl,
 onChanged: (_) => setState(() {}),
 hintText: 'Search spares, SKU, barcode, model...',
 ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Barcode / QR Scan Lookup',
              icon: const Icon(Icons.qr_code_scanner, color: NandhiColors.primaryBlue),
              onPressed: () => InventoryDialogs.showBarcodeScanDialog(
                context,
                parts: widget.parts,
                onSelectCode: (code) => setState(() => _searchCtrl.text = code),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (!widget.isTechnician)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              MotionElevatedButton.icon(
                onPressed: () => InventoryDialogs.showAddOrEditPartDialog(
                  context,
                  repo: repo,
                  workshopId: widget.workshopId,
                ),
                icon: const Icon(Icons.add, size: 17),
                label: const Text('Add Part'),
              ),
              MotionOutlinedButton.icon(
                onPressed: () => InventoryDialogs.showPhysicalStockCountDialog(
                  context,
                  repo: repo,
                  parts: widget.parts,
                ),
                icon: const Icon(Icons.inventory_outlined, size: 17),
                label: const Text('Physical Count'),
              ),
            ],
          ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                label: Text('Low Stock (${widget.parts.where((p) => p.isLowStock).length})'),
                selected: _lowStockOnly,
                onSelected: (v) => setState(() => _lowStockOnly = v),
              ),
              const SizedBox(width: 6),
              ...categories.map((c) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(c, style: const TextStyle(fontSize: 11.5)),
                      selected: _categoryFilter == c,
                      onSelected: (_) => setState(() => _categoryFilter = c),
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
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Text(
                  'No spare parts match your filter.',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ),
            ),
          )
        else
          ...filtered.map((p) {
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: p.isLowStock
                      ? NandhiColors.errorRed.withOpacity(0.5)
                      : Theme.of(context).dividerColor,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 8, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${p.name} (${p.brand})',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                              Text(
                                'SKU: ${p.sku} • Loc: ${p.location} • Cost ₹${p.purchasePrice.round()} • Sell ₹${p.sellingPrice}',
                                style: TextStyle(
                                    fontSize: 11.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(
                          text: '${p.stockQuantity} ${p.unit}',
                          color: p.isLowStock ? NandhiColors.errorRed : NandhiColors.emeraldGreen,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 2,
                      children: [
                        TextButton.icon(
                          onPressed: () => _showPartDetail(p),
                          icon: const Icon(Icons.visibility_outlined, size: 16),
                          label: const Text('View'),
                        ),
                        TextButton.icon(
                          onPressed: () => InventoryDialogs.showStockLedgerDialog(
                            context,
                            part: p,
                            movements: widget.movements,
                          ),
                          icon: const Icon(Icons.history, size: 16),
                          label: const Text('Ledger'),
                        ),
                        if (canAdjust)
                          TextButton.icon(
                            onPressed: () => InventoryDialogs.showStockAdjustmentDialog(
                              context,
                              repo: repo,
                              part: p,
                            ),
                            icon: const Icon(Icons.tune, size: 16),
                            label: const Text('Adjust'),
                          ),
                        if (!widget.isTechnician) ...[
                          TextButton.icon(
                            onPressed: () => InventoryDialogs.showAddOrEditPartDialog(
                              context,
                              repo: repo,
                              workshopId: widget.workshopId,
                              existing: p,
                            ),
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Edit'),
                          ),
                          TextButton.icon(
                            onPressed: () => repo.deleteInventoryPart(p.id),
                            icon: const Icon(Icons.delete_outline, size: 16, color: NandhiColors.errorRed),
                            label: const Text('Delete', style: TextStyle(color: NandhiColors.errorRed)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
