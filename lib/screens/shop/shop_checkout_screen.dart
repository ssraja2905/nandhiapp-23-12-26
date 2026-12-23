import 'package:flutter/material.dart';
import '../../services/online_payment_service.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../repository/nandhi_repository.dart';
import '../../services/cloud_firestore_service.dart';
import '../../theme/nandhi_theme.dart';
import '../../viewmodels/shop_viewmodel.dart';
import '../../widgets/brand_widgets.dart';
import 'shop_orders_screen.dart';
import '../../widgets/nandhi_dropin_motion.dart';

class ShopCheckoutScreen extends StatefulWidget {
  final CartItem? directBuyNowItem;

  const ShopCheckoutScreen({super.key, this.directBuyNowItem});

  @override
  State<ShopCheckoutScreen> createState() => _ShopCheckoutScreenState();
}

class _ShopCheckoutScreenState extends State<ShopCheckoutScreen> {
  String? _selectedAddressId;
  String _paymentChannel = 'razorpay'; // razorpay | wallet | upi
  bool _isPlacing = false;
  ShopOrder? _completedOrder;
  String? _paymentFailureMessage;

  Future<void> _showAddressFormDialog(NandhiRepository repo, {DeliveryAddress? existing}) async {
    final labelCtrl = TextEditingController(text: existing?.label ?? 'Home');
    final nameCtrl = TextEditingController(text: existing?.recipientName ?? repo.authSession.currentUser?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '9876543210');
    final line1Ctrl = TextEditingController(text: existing?.line1 ?? '');
    final landmarkCtrl = TextEditingController(text: existing?.landmark ?? '');
    final cityCtrl = TextEditingController(text: existing?.city ?? 'Coimbatore');
    final pinCtrl = TextEditingController(text: existing?.pincode ?? '641004');
    var isDefault = existing?.isDefault ?? repo.addresses.isEmpty;
    String? err;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add Delivery Address' : 'Edit Address'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: labelCtrl, decoration: const InputDecoration(labelText: 'Label (Home / Garage / Office)')),
                const SizedBox(height: 8),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Recipient Name *')),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: '10-Digit Mobile *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: line1Ctrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'House / Street / Area *'),
                ),
                const SizedBox(height: 8),
                TextField(controller: landmarkCtrl, decoration: const InputDecoration(labelText: 'Landmark (Optional)')),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: TextField(controller: cityCtrl, decoration: const InputDecoration(labelText: 'City *'))),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: pinCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        decoration: const InputDecoration(labelText: '6-Digit Pincode *'),
                      ),
                    ),
                  ],
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: isDefault,
                  onChanged: (v) => setState(() => isDefault = v ?? false),
                  title: const Text('Default Delivery Address', style: TextStyle(fontSize: 13)),
                ),
                if (err != null)
                  Text(err!, style: const TextStyle(color: NandhiColors.errorRed, fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            MotionElevatedButton(
              onPressed: () {
                final phoneDigits = phoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
                final pin = pinCtrl.text.trim();
                if (nameCtrl.text.trim().length < 2) {
                  setState(() => err = 'Enter recipient name.');
                  return;
                }
                if (phoneDigits.length < 10) {
                  setState(() => err = 'Enter a valid 10-digit mobile number.');
                  return;
                }
                if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
                  setState(() => err = 'Enter a valid 6-digit Indian pincode.');
                  return;
                }
                if (line1Ctrl.text.trim().length < 5) {
                  setState(() => err = 'Enter complete street address.');
                  return;
                }
                final addr = DeliveryAddress(
                  id: existing?.id ?? 'addr_${DateTime.now().millisecondsSinceEpoch}',
                  uid: repo.authSession.currentUser?.id ?? 'guest',
                  label: labelCtrl.text.trim().isEmpty ? 'Home' : labelCtrl.text.trim(),
                  recipientName: nameCtrl.text.trim(),
                  phone: phoneDigits.substring(phoneDigits.length - 10),
                  line1: line1Ctrl.text.trim(),
                  landmark: landmarkCtrl.text.trim(),
                  city: cityCtrl.text.trim(),
                  state: 'Tamil Nadu',
                  pincode: pin,
                  isDefault: isDefault,
                );
                repo.saveAddress(addr);
                this.setState(() => _selectedAddressId = addr.id);
                Navigator.pop(ctx);
              },
              child: const Text('Save Address'),
            ),
          ],
        ),
      ),
    );
    labelCtrl.dispose();
    nameCtrl.dispose();
    phoneCtrl.dispose();
    line1Ctrl.dispose();
    landmarkCtrl.dispose();
    cityCtrl.dispose();
    pinCtrl.dispose();
  }

  Future<void> _placeOrder(NandhiRepository repo, ShopViewModel shopVm, DeliveryAddress address, ShopPricingPreview pricing) async {
    setState(() {
      _isPlacing = true;
      _paymentFailureMessage = null;
    });

    String verifiedPaymentRef = '';
    var walletDebited = false;

    if (_paymentChannel == 'wallet') {
      // Strict Nandhi Wallet payment with balance check & atomic debit receipt
      final debitRes = repo.debitWallet(
        amount: pricing.totalAmount,
        description: 'Nandhi Auto Store order',
      );
      if (!debitRes.ok || debitRes.receiptId == null) {
        setState(() {
          _isPlacing = false;
          _paymentFailureMessage = debitRes.message;
        });
        return;
      }
      walletDebited = true;
      verifiedPaymentRef = debitRes.receiptId!;
    } else {
      // UPI (GPay / PhonePe / Paytm) and Card / NetBanking both run through Razorpay.
      // The server creates the order and verifies the payment signature; nothing is typed by the user.
      final user = repo.authSession.currentUser;
      try {
        final result = await OnlinePaymentService.checkoutShopOrder(
          payload: repo.buildServerShopOrderPayload(
            address: address,
            method: shopVm.deliveryMethod,
            directBuyNowItem: widget.directBuyNowItem,
          ),
          name: user?.name ?? address.recipientName,
          phone: address.phone,
          email: user?.email ?? '',
          preferUpi: _paymentChannel == 'upi',
        );
        if (!mounted) return;
        if (!result.success) {
          setState(() {
            _isPlacing = false;
            _paymentFailureMessage = '${result.message} Your cart items are safe - retry below.';
          });
          return;
        }
        final order = await repo.finalizeServerShopOrder(
          result.shopOrderId,
          directBuyNowItem: widget.directBuyNowItem,
        );
        if (!mounted) return;
        setState(() {
          _isPlacing = false;
          _completedOrder = order;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _isPlacing = false;
          _paymentFailureMessage = e.toString().replaceFirst('Invalid argument(s): ', '').replaceFirst('Bad state: ', '').trim();
        });
      }
      return;
    }

    try {
      final order = await repo.checkoutViaFirestore(
        address: address,
        method: shopVm.deliveryMethod,
        paymentId: verifiedPaymentRef,
        directBuyNowItem: widget.directBuyNowItem,
      );
      if (!mounted) return;
      setState(() {
        _isPlacing = false;
        _completedOrder = order;
      });
    } catch (e) {
      if (walletDebited) {
        repo.refundWalletDebit(
          amount: pricing.totalAmount,
          reason: 'Auto-refund: Shop order could not be completed',
        );
      }
      if (!mounted) return;
      final cleanMsg = e
          .toString()
          .replaceFirst('Invalid argument(s): ', '')
          .replaceFirst('Bad state: ', '')
          .trim();
      setState(() {
        _isPlacing = false;
        _paymentFailureMessage = cleanMsg.isNotEmpty
            ? cleanMsg
            : 'Checkout could not be completed. Please review your cart and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<NandhiRepository>();
    final shopVm = context.watch<ShopViewModel>();

    if (_completedOrder != null) {
      final ord = _completedOrder!;
      return Scaffold(
        appBar: AppBar(title: const Text('Order Confirmed')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: NandhiColors.emeraldGreen, size: 72),
                const SizedBox(height: 14),
                const Text('Order Placed Successfully!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text('Order #${ord.orderNumber} • Total ₹${ord.totalAmount.toStringAsFixed(2)}'),
                Text('Payment Receipt: ${ord.razorpayPaymentId}', style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 20),
                MotionElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => ShopOrderDetailScreen(orderId: ord.id)),
                  ),
                  icon: const Icon(Icons.receipt_long),
                  label: const Text('Track Order & Download GST Invoice'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                  child: const Text('Back to Home'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_paymentFailureMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Payment Not Verified')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: NandhiColors.errorRed, size: 68),
                const SizedBox(height: 14),
                const Text('Payment Receipt Required', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(_paymentFailureMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 18),
                MotionElevatedButton.icon(
                  onPressed: () => setState(() => _paymentFailureMessage = null),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry Checkout'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final addresses = repo.addresses;
    final selectedAddress = addresses.where((a) => a.id == _selectedAddressId).firstOrNull ??
        addresses.where((a) => a.isDefault).firstOrNull ??
        addresses.firstOrNull;

    final pricing = widget.directBuyNowItem != null
        ? shopVm.pricingForSingleItem(widget.directBuyNowItem!)
        : shopVm.pricing;
    final walletBalance = repo.wallet.balance;
    final walletSufficient = walletBalance + 0.001 >= pricing.totalAmount;

    return Scaffold(
      appBar: AppBar(title: Text(widget.directBuyNowItem != null ? 'Express Buy Now Checkout' : 'Shop Checkout')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('1. Delivery Address', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
              TextButton.icon(
                onPressed: () => _showAddressFormDialog(repo),
                icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                label: const Text('Add New'),
              ),
            ],
          ),
          if (addresses.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text('No saved delivery addresses yet.'),
                    const SizedBox(height: 8),
                    MotionElevatedButton(
                      onPressed: () => _showAddressFormDialog(repo),
                      child: const Text('Add Delivery Address'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...addresses.map(
              (a) => Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: selectedAddress?.id == a.id ? NandhiColors.primaryBlue : Theme.of(context).dividerColor,
                    width: selectedAddress?.id == a.id ? 1.5 : 1,
                  ),
                ),
                child: RadioListTile<String>(
                  value: a.id,
                  groupValue: selectedAddress?.id,
                  onChanged: (v) => setState(() => _selectedAddressId = v),
                  title: Row(
                    children: [
                      Text(a.recipientName, style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(width: 6),
                      StatusBadge(text: a.label, color: NandhiColors.primaryBlue),
                    ],
                  ),
                  subtitle: Text('${a.formattedFull()}\nPhone: ${a.phone}', style: const TextStyle(fontSize: 12)),
                  isThreeLine: true,
                  secondary: MotionPopupMenuButton<String>(
                    onSelected: (act) {
                      if (act == 'edit') _showAddressFormDialog(repo, existing: a);
                      if (act == 'delete') repo.deleteAddress(a.id);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
              ),
            ),

          const SizedBox(height: 14),
          const Text('2. Delivery Speed', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          RadioListTile<ShopDeliveryMethod>(
            contentPadding: EdgeInsets.zero,
            value: ShopDeliveryMethod.standard,
            groupValue: shopVm.deliveryMethod,
            onChanged: (v) => shopVm.setDeliveryMethod(v!),
            title: const Text('Standard Delivery', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${repo.shopConfig.standardDeliveryEta} • Free above ₹${repo.shopConfig.freeDeliveryThreshold.toInt()}'),
          ),
          RadioListTile<ShopDeliveryMethod>(
            contentPadding: EdgeInsets.zero,
            value: ShopDeliveryMethod.express,
            groupValue: shopVm.deliveryMethod,
            onChanged: (v) => shopVm.setDeliveryMethod(v!),
            title: Text('Express Dispatch (₹${repo.shopConfig.expressDeliveryCharge.toInt()})',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(repo.shopConfig.expressDeliveryEta),
          ),

          const SizedBox(height: 14),
          const Text('3. Payment Method (Receipt Required)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          RadioListTile<String>(
            contentPadding: EdgeInsets.zero,
            value: 'razorpay',
            groupValue: _paymentChannel,
            onChanged: (v) => setState(() => _paymentChannel = v!),
            title: const Text('Card / NetBanking (Razorpay Online)', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Requires verified Razorpay payment receipt ID'),
          ),
          RadioListTile<String>(
            contentPadding: EdgeInsets.zero,
            value: 'wallet',
            groupValue: _paymentChannel,
            onChanged: (v) => setState(() => _paymentChannel = v!),
            title: Text(
              'Nandhi Wallet (Balance: ₹${walletBalance.toStringAsFixed(0)})',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              walletSufficient
                  ? 'Instant verified wallet debit receipt'
                  : 'Insufficient balance — top up wallet or choose UPI / Card',
              style: TextStyle(
                color: walletSufficient ? NandhiColors.emeraldGreen : NandhiColors.errorRed,
              ),
            ),
          ),
          RadioListTile<String>(
            contentPadding: EdgeInsets.zero,
            value: 'upi',
            groupValue: _paymentChannel,
            onChanged: (v) => setState(() => _paymentChannel = v!),
            title: const Text('UPI App Switch / QR (GPay / PhonePe / Paytm)', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Requires verified 12-digit UPI UTR receipt'),
          ),

          const SizedBox(height: 12),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Theme.of(context).dividerColor),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Items Subtotal'),
                    Text('₹${pricing.subtotal.toStringAsFixed(2)}'),
                  ]),
                  if (pricing.discountAmount > 0)
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      const Text('Discount', style: TextStyle(color: NandhiColors.emeraldGreen)),
                      Text('-₹${pricing.discountAmount.toStringAsFixed(2)}',
                          style: const TextStyle(color: NandhiColors.emeraldGreen)),
                    ]),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('GST (CGST + SGST)'),
                    Text('₹${pricing.gstAmount.toStringAsFixed(2)}'),
                  ]),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Delivery Fee'),
                    Text(pricing.deliveryCharge == 0 ? 'FREE' : '₹${pricing.deliveryCharge.toStringAsFixed(0)}'),
                  ]),
                  const Divider(height: 16),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Grand Total', style: TextStyle(fontWeight: FontWeight.w800)),
                    Text('₹${pricing.totalAmount.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: NandhiColors.primaryBlue)),
                  ]),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            width: double.infinity,
            child: MotionElevatedButton.icon(
              onPressed: (_isPlacing ||
                      selectedAddress == null ||
                      (_paymentChannel == 'wallet' && !walletSufficient))
                  ? null
                  : () => _placeOrder(repo, shopVm, selectedAddress, pricing),
              icon: _isPlacing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.verified_user),
              label: Text(
                selectedAddress == null
                    ? 'Add Address to Continue'
                    : (_paymentChannel == 'wallet' && !walletSufficient)
                        ? 'Insufficient Wallet Balance'
                        : 'Pay ₹${pricing.totalAmount.toStringAsFixed(2)} & Place Order',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
