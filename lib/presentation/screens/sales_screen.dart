import 'package:flutter/material.dart';
import '../../repository/business_repository.dart';
import '../../domain/models/models.dart';
import '../app_theme.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});
  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final _repo = BusinessRepository();
  List<Product> _products = [];
  final List<CartItem> _cart = [];
  String _searchQuery = '';
  bool _discount = false;
  bool _delivery = false;
  final _discountCtrl = TextEditingController(text: '0');
  final _deliveryCtrl = TextEditingController(text: '0');
  final _customerCtrl = TextEditingController(text: 'কাস্টমার');
  final _paidCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final list = _searchQuery.isEmpty ? await _repo.getProducts() : await _repo.searchProducts(_searchQuery);
    setState(() => _products = list);
  }

  double get _subTotal => _cart.fold(0, (s, i) => s + i.total);
  double get _discountAmt => _discount ? (double.tryParse(_discountCtrl.text) ?? 0) : 0;
  double get _deliveryAmt => _delivery ? (double.tryParse(_deliveryCtrl.text) ?? 0) : 0;
  double get _grandTotal => _subTotal - _discountAmt + _deliveryAmt;

  void _addToCart(Product p) {
    final idx = _cart.indexWhere((c) => c.product.id == p.id);
    if (idx >= 0) {
      if (_cart[idx].quantity < p.stockQty) {
        setState(() => _cart[idx].quantity++);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('স্টক কম! মাত্র ${p.stockQty}টি আছে')));
      }
    } else {
      if (p.stockQty > 0) {
        setState(() => _cart.add(CartItem(product: p, quantity: 1)));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('স্টক নেই!')));
      }
    }
  }

  void _showCartSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _CartSheet(
        cart: _cart,
        subTotal: _subTotal,
        discount: _discount,
        delivery: _delivery,
        discountCtrl: _discountCtrl,
        deliveryCtrl: _deliveryCtrl,
        customerCtrl: _customerCtrl,
        paidCtrl: _paidCtrl,
        grandTotal: _grandTotal,
        discountAmt: _discountAmt,
        deliveryAmt: _deliveryAmt,
        onDiscountToggle: (v) => setState(() => _discount = v),
        onDeliveryToggle: (v) => setState(() => _delivery = v),
        onQtyChange: (item, qty) => setState(() {
          if (qty <= 0) _cart.remove(item);
          else item.quantity = qty;
        }),
        onConfirm: _confirmSale,
      ),
    );
  }

  Future<void> _confirmSale() async {
    if (_cart.isEmpty) return;
    _paidCtrl.text = _paidCtrl.text.isEmpty ? _grandTotal.toStringAsFixed(0) : _paidCtrl.text;
    final paid = double.tryParse(_paidCtrl.text) ?? _grandTotal;
    await _repo.recordSale(
      customerName: _customerCtrl.text.trim().isEmpty ? 'কাস্টমার' : _customerCtrl.text.trim(),
      items: List.from(_cart),
      paidAmount: paid,
      discount: _discountAmt,
      deliveryCharge: _deliveryAmt,
    );
    if (mounted) {
      Navigator.pop(context); // close sheet
      setState(() => _cart.clear());
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('বিক্রয় সফল হয়েছে!'), backgroundColor: AppTheme.success));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('বেচা'), actions: [
        if (_cart.isNotEmpty)
          Badge(label: Text('${_cart.length}'), child: IconButton(icon: const Icon(Icons.shopping_cart), onPressed: _showCartSheet)),
      ]),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(hintText: 'পণ্য খুঁজুন', prefixIcon: Icon(Icons.search)),
              onChanged: (v) { _searchQuery = v; _loadProducts(); },
            ),
          ),
          Expanded(
            child: _products.isEmpty
                ? const Center(child: Text('কোনো পণ্য নেই'))
                : ListView.builder(
                    itemCount: _products.length,
                    itemBuilder: (_, i) {
                      final p = _products[i];
                      final inCart = _cart.firstWhere((c) => c.product.id == p.id, orElse: () => CartItem(product: p, quantity: 0));
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        child: ListTile(
                          title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('বিক্রয় মূল্য: ${formatTaka(p.sellPrice)} | স্টক: ${p.stockQty}'),
                          trailing: inCart.quantity > 0
                              ? Row(mainAxisSize: MainAxisSize.min, children: [
                                  IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () {
                                    final c = _cart.firstWhere((x) => x.product.id == p.id);
                                    setState(() { if (c.quantity > 1) c.quantity--; else _cart.remove(c); });
                                  }),
                                  Text('${inCart.quantity}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => _addToCart(p)),
                                ])
                              : IconButton(icon: const Icon(Icons.add_circle, color: AppTheme.primaryDark), onPressed: () => _addToCart(p)),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: _cart.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _showCartSheet,
              backgroundColor: AppTheme.primaryDark,
              label: Text('কার্ট (${_cart.length}) - ${formatTaka(_grandTotal)}'),
              icon: const Icon(Icons.shopping_cart),
            )
          : null,
    );
  }
}

// ─── Cart Bottom Sheet ───────────────────────────────────────
class _CartSheet extends StatefulWidget {
  final List<CartItem> cart;
  final double subTotal, grandTotal, discountAmt, deliveryAmt;
  final bool discount, delivery;
  final TextEditingController discountCtrl, deliveryCtrl, customerCtrl, paidCtrl;
  final void Function(bool) onDiscountToggle, onDeliveryToggle;
  final void Function(CartItem, int) onQtyChange;
  final VoidCallback onConfirm;

  const _CartSheet({
    required this.cart, required this.subTotal, required this.grandTotal,
    required this.discountAmt, required this.deliveryAmt,
    required this.discount, required this.delivery,
    required this.discountCtrl, required this.deliveryCtrl,
    required this.customerCtrl, required this.paidCtrl,
    required this.onDiscountToggle, required this.onDeliveryToggle,
    required this.onQtyChange, required this.onConfirm,
  });

  @override
  State<_CartSheet> createState() => _CartSheetState();
}

class _CartSheetState extends State<_CartSheet> {
  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      builder: (_, ctrl) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          children: [
            Container(width: 40, height: 4, margin: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(2))),
            const Text('কার্ট', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Expanded(
              child: ListView(
                controller: ctrl,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  // Cart header
                  Row(children: const [
                    Expanded(flex: 3, child: Text('পণ্য', style: TextStyle(fontWeight: FontWeight.bold))),
                    Expanded(child: Text('পরিমাণ', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.center)),
                    Expanded(child: Text('দাম', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
                    Expanded(child: Text('মোট', style: TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
                  ]),
                  const Divider(),
                  ...widget.cart.map((item) => Row(children: [
                    Expanded(flex: 3, child: Text(item.product.name)),
                    Expanded(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      GestureDetector(onTap: () => setState(() => widget.onQtyChange(item, item.quantity - 1)), child: const Icon(Icons.remove, size: 18)),
                      Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text('${item.quantity}')),
                      GestureDetector(onTap: () => setState(() => widget.onQtyChange(item, item.quantity + 1)), child: const Icon(Icons.add, size: 18)),
                    ])),
                    Expanded(child: Text(formatTaka(item.product.sellPrice), textAlign: TextAlign.right)),
                    Expanded(child: Text(formatTaka(item.total), textAlign: TextAlign.right)),
                  ])),
                  const Divider(),
                  _summaryRow('মোট', widget.subTotal),
                  // Discount toggle
                  Row(children: [
                    const Expanded(child: Text('ডিসকাউন্ট')),
                    Switch(value: widget.discount, onChanged: widget.onDiscountToggle, activeColor: AppTheme.accent),
                  ]),
                  if (widget.discount) TextField(controller: widget.discountCtrl, decoration: const InputDecoration(labelText: 'ডিসকাউন্ট পরিমাণ'), keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {})),
                  // Delivery toggle
                  Row(children: [
                    const Expanded(child: Text('ডেলিভারি চার্জ')),
                    Switch(value: widget.delivery, onChanged: widget.onDeliveryToggle, activeColor: AppTheme.accent),
                  ]),
                  if (widget.delivery) TextField(controller: widget.deliveryCtrl, decoration: const InputDecoration(labelText: 'ডেলিভারি চার্জ'), keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {})),
                  const Divider(),
                  _summaryRow('সর্বমোট', widget.grandTotal, bold: true),
                  const SizedBox(height: 12),
                  TextField(controller: widget.customerCtrl, decoration: const InputDecoration(labelText: 'কাস্টমারের নাম')),
                  const SizedBox(height: 8),
                  TextField(controller: widget.paidCtrl, decoration: InputDecoration(labelText: 'পরিশোধিত পরিমাণ', hintText: formatTaka(widget.grandTotal)), keyboardType: TextInputType.number),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: widget.onConfirm, child: const Text('বিক্রয় নিশ্চিত করুন')),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, double amount, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(formatTaka(amount), style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal, fontSize: bold ? 18 : 14)),
        ],
      ),
    );
  }
}
