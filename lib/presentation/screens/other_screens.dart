// ============================================================
// Purchase Screen
// ============================================================
import 'package:flutter/material.dart';
import '../../repository/business_repository.dart';
import '../../domain/models/models.dart';
import '../app_theme.dart';

class PurchaseScreen extends StatefulWidget {
  const PurchaseScreen({super.key});
  @override
  State<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends State<PurchaseScreen> {
  final _repo = BusinessRepository();
  List<Product> _products = [];
  final List<CartItem> _cart = [];
  String _searchQuery = '';
  final _supplierCtrl = TextEditingController(text: 'সাপ্লায়ার');
  final _paidCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final list = _searchQuery.isEmpty ? await _repo.getProducts() : await _repo.searchProducts(_searchQuery);
    setState(() => _products = list);
  }

  double get _total => _cart.fold(0, (s, i) => s + i.product.costPrice * i.quantity);

  void _addToCart(Product p) {
    final idx = _cart.indexWhere((c) => c.product.id == p.id);
    if (idx >= 0) setState(() => _cart[idx].quantity++);
    else setState(() => _cart.add(CartItem(product: p, quantity: 1)));
  }

  Future<void> _confirmPurchase() async {
    if (_cart.isEmpty) return;
    final paid = double.tryParse(_paidCtrl.text) ?? _total;
    await _repo.recordPurchase(
      supplierName: _supplierCtrl.text.trim().isEmpty ? 'সাপ্লায়ার' : _supplierCtrl.text.trim(),
      items: List.from(_cart),
      paidAmount: paid,
    );
    if (mounted) {
      Navigator.pop(context); // close sheet
      setState(() => _cart.clear());
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ক্রয় সম্পন্ন হয়েছে!'), backgroundColor: AppTheme.success));
      _load();
    }
  }

  void _showPurchaseSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          builder: (_, ctrl) => ListView(
            controller: ctrl,
            padding: const EdgeInsets.all(16),
            children: [
              const Text('ক্রয় নিশ্চিত করুন', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ..._cart.map((item) => ListTile(
                title: Text(item.product.name),
                subtitle: Text('${formatTaka(item.product.costPrice)} × ${item.quantity}'),
                trailing: Text(formatTaka(item.product.costPrice * item.quantity), style: const TextStyle(fontWeight: FontWeight.bold)),
                leading: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () => setState(() { if (item.quantity > 1) item.quantity--; else _cart.remove(item); })),
                  Text('${item.quantity}'),
                  IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => setState(() => item.quantity++)),
                ]),
              )),
              const Divider(),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('মোট:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                Text(formatTaka(_total), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ]),
              const SizedBox(height: 12),
              TextField(controller: _supplierCtrl, decoration: const InputDecoration(labelText: 'সাপ্লায়ারের নাম')),
              const SizedBox(height: 8),
              TextField(controller: _paidCtrl, decoration: InputDecoration(labelText: 'পরিশোধ করলেন (৳)', hintText: formatTaka(_total)), keyboardType: TextInputType.number),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _confirmPurchase, child: const Text('ক্রয় নিশ্চিত করুন')),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('কেনা'),
        actions: [if (_cart.isNotEmpty) Badge(label: Text('${_cart.length}'), child: IconButton(icon: const Icon(Icons.shopping_basket), onPressed: _showPurchaseSheet))],
      ),
      body: Column(
        children: [
          Padding(padding: const EdgeInsets.all(12), child: TextField(
            decoration: const InputDecoration(hintText: 'পণ্য খুঁজুন', prefixIcon: Icon(Icons.search)),
            onChanged: (v) { _searchQuery = v; _load(); },
          )),
          Expanded(child: ListView.builder(
            itemCount: _products.length,
            itemBuilder: (_, i) {
              final p = _products[i];
              return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: ListTile(
                title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('ক্রয় মূল্য: ${formatTaka(p.costPrice)}'),
                trailing: IconButton(icon: const Icon(Icons.add_circle, color: AppTheme.primaryDark, size: 28), onPressed: () => _addToCart(p)),
              ));
            },
          )),
        ],
      ),
      floatingActionButton: _cart.isNotEmpty
          ? FloatingActionButton.extended(onPressed: _showPurchaseSheet, backgroundColor: AppTheme.primaryDark,
              label: Text('কার্ট (${_cart.length}) - ${formatTaka(_total)}'), icon: const Icon(Icons.shopping_basket))
          : null,
    );
  }
}

// ============================================================
// Due Ledger Screen
// ============================================================
class DueLedgerScreen extends StatefulWidget {
  const DueLedgerScreen({super.key});
  @override
  State<DueLedgerScreen> createState() => _DueLedgerScreenState();
}

class _DueLedgerScreenState extends State<DueLedgerScreen> with SingleTickerProviderStateMixin {
  final _repo = BusinessRepository();
  List<DueEntry> _customer = [], _supplier = [];
  late TabController _tab;

  @override
  void initState() { super.initState(); _tab = TabController(length: 2, vsync: this); _load(); }

  Future<void> _load() async {
    final c = await _repo.getCustomerDues();
    final s = await _repo.getSupplierDues();
    setState(() { _customer = c; _supplier = s; });
  }

  @override
  Widget build(BuildContext context) {
    final totalReceivable = _customer.fold(0.0, (s, e) => s + e.balance);
    final totalPayable = _supplier.fold(0.0, (s, e) => s + e.balance);

    return Scaffold(
      appBar: AppBar(title: const Text('বাকি'), bottom: TabBar(controller: _tab, tabs: const [Tab(text: 'পাবো'), Tab(text: 'দেবো')])),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)]),
            child: Row(children: [
              Expanded(child: Column(children: [
                const Text('পাবো'), Text(formatTaka(totalReceivable), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.success)),
              ])),
              const VerticalDivider(width: 1),
              Expanded(child: Column(children: [
                const Text('দেবো'), Text(formatTaka(totalPayable), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.danger)),
              ])),
            ]),
          ),
          Expanded(child: TabBarView(controller: _tab, children: [
            _dueList(_customer, AppTheme.success),
            _dueList(_supplier, AppTheme.danger),
          ])),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDueDialog(),
        backgroundColor: AppTheme.primary,
        label: const Text('নতুন বাকি'),
        icon: const Icon(Icons.add),
      ),
    );
  }

  Widget _dueList(List<DueEntry> entries, Color color) {
    if (entries.isEmpty) return const Center(child: Text('কোনো বাকি নেই', style: TextStyle(color: AppTheme.textSecondary)));
    return ListView.builder(
      itemCount: entries.length,
      itemBuilder: (_, i) {
        final e = entries[i];
        return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: ListTile(
          leading: CircleAvatar(backgroundColor: color.withOpacity(0.2), child: Text(e.partnerName[0], style: TextStyle(color: color, fontWeight: FontWeight.bold))),
          title: Text(e.partnerName, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text('মোট: ${formatTaka(e.totalDue)} | পরিশোধ: ${formatTaka(e.totalPaid)}'),
          trailing: Text(formatTaka(e.balance), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
        ));
      },
    );
  }

  void _showAddDueDialog() {
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('নতুন বাকি যুক্ত করুন'),
      content: const Text('বেচা বা কেনার মাধ্যমে বাকি তৈরি হয়।'),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('ঠিক আছে'))],
    ));
  }
}

// ============================================================
// Sales Ledger Screen
// ============================================================
class SalesLedgerScreen extends StatefulWidget {
  const SalesLedgerScreen({super.key});
  @override
  State<SalesLedgerScreen> createState() => _SalesLedgerScreenState();
}

class _SalesLedgerScreenState extends State<SalesLedgerScreen> {
  final _repo = BusinessRepository();
  List<Invoice> _invoices = [];
  String _filter = 'মাস';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final all = await _repo.getSalesLedger();
    final now = DateTime.now();
    setState(() {
      _invoices = all.where((inv) {
        switch (_filter) {
          case 'দিন': return inv.invoiceDate.day == now.day && inv.invoiceDate.month == now.month;
          case 'সপ্তাহ': return now.difference(inv.invoiceDate).inDays <= 7;
          case 'মাস': return inv.invoiceDate.month == now.month && inv.invoiceDate.year == now.year;
          default: return inv.invoiceDate.year == now.year;
        }
      }).toList();
    });
  }

  double get _total => _invoices.fold(0, (s, i) => s + i.totalAmount);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('বেচার খাতা')),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.blue.shade700, borderRadius: BorderRadius.circular(12)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('মোট বেচা', style: TextStyle(color: Colors.white70)),
                Text(formatTaka(_total), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              ]),
              Row(children: ['দিন', 'সপ্তাহ', 'মাস', 'বছর'].map((f) => GestureDetector(
                onTap: () { setState(() => _filter = f); _load(); },
                child: Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _filter == f ? Colors.white : Colors.blue.shade600,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(f, style: TextStyle(color: _filter == f ? Colors.blue.shade700 : Colors.white, fontSize: 12)),
                ),
              )).toList()),
            ]),
          ),
          Expanded(child: _invoices.isEmpty
              ? const Center(child: Text('কোনো বিক্রয় নেই'))
              : ListView.builder(
                  itemCount: _invoices.length,
                  itemBuilder: (_, i) {
                    final inv = _invoices[i];
                    return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: ListTile(
                      title: Text(inv.partnerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(formatDate(inv.invoiceDate)),
                      trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(formatTaka(inv.totalAmount), style: const TextStyle(fontWeight: FontWeight.bold)),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: _statusColor(inv.dueStatus).withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
                          child: Text(_statusLabel(inv.dueStatus), style: TextStyle(color: _statusColor(inv.dueStatus), fontSize: 11))),
                      ]),
                    ));
                  })),
        ],
      ),
    );
  }

  Color _statusColor(DueStatus s) => s == DueStatus.paid ? AppTheme.success : s == DueStatus.partial ? Colors.orange : AppTheme.danger;
  String _statusLabel(DueStatus s) => s == DueStatus.paid ? 'পরিশোধিত' : s == DueStatus.partial ? 'আংশিক' : 'বাকি';
}

// ============================================================
// Purchase Ledger Screen
// ============================================================
class PurchaseLedgerScreen extends StatefulWidget {
  const PurchaseLedgerScreen({super.key});
  @override
  State<PurchaseLedgerScreen> createState() => _PurchaseLedgerScreenState();
}

class _PurchaseLedgerScreenState extends State<PurchaseLedgerScreen> {
  final _repo = BusinessRepository();
  List<Invoice> _invoices = [];
  String _filter = 'মাস';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final all = await _repo.getPurchaseLedger();
    final now = DateTime.now();
    setState(() {
      _invoices = all.where((inv) {
        switch (_filter) {
          case 'দিন': return inv.invoiceDate.day == now.day && inv.invoiceDate.month == now.month;
          case 'সপ্তাহ': return now.difference(inv.invoiceDate).inDays <= 7;
          case 'মাস': return inv.invoiceDate.month == now.month && inv.invoiceDate.year == now.year;
          default: return inv.invoiceDate.year == now.year;
        }
      }).toList();
    });
  }

  double get _total => _invoices.fold(0, (s, i) => s + i.totalAmount);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('কেনার খাতা')),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppTheme.primaryDark, borderRadius: BorderRadius.circular(12)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('মোট কেনা', style: TextStyle(color: Colors.white70)),
                Text(formatTaka(_total), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              ]),
              Row(children: ['দিন', 'সপ্তাহ', 'মাস', 'বছর'].map((f) => GestureDetector(
                onTap: () { setState(() => _filter = f); _load(); },
                child: Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: _filter == f ? Colors.white : AppTheme.primaryDark.withOpacity(0.5), borderRadius: BorderRadius.circular(20)),
                  child: Text(f, style: TextStyle(color: _filter == f ? AppTheme.primaryDark : Colors.white, fontSize: 12)),
                ),
              )).toList()),
            ]),
          ),
          Expanded(child: _invoices.isEmpty
              ? const Center(child: Text('কোনো ক্রয় নেই'))
              : ListView.builder(
                  itemCount: _invoices.length,
                  itemBuilder: (_, i) {
                    final inv = _invoices[i];
                    return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: ListTile(
                      title: Text(inv.partnerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(formatDate(inv.invoiceDate)),
                      trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(formatTaka(inv.totalAmount), style: const TextStyle(fontWeight: FontWeight.bold)),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: inv.dueStatus == DueStatus.paid ? AppTheme.success.withOpacity(0.2) : AppTheme.danger.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
                          child: Text(inv.dueStatus == DueStatus.paid ? 'পরিশোধিত' : 'বাকি', style: TextStyle(color: inv.dueStatus == DueStatus.paid ? AppTheme.success : AppTheme.danger, fontSize: 11))),
                      ]),
                    ));
                  })),
        ],
      ),
    );
  }
}

// ============================================================
// Expense Screen
// ============================================================
class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key});
  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  final _repo = BusinessRepository();
  List<Expense> _expenses = [];

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async { setState(() {}); _expenses = await _repo.getExpenses(); setState(() {}); }

  void _addExpense() {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('নতুন খরচ যুক্ত করুন'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'খরচের নাম')),
        const SizedBox(height: 8),
        TextField(controller: amountCtrl, decoration: const InputDecoration(labelText: 'পরিমাণ (৳)'), keyboardType: TextInputType.number),
        const SizedBox(height: 8),
        TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'নোট (ঐচ্ছিক)')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('বাতিল')),
        ElevatedButton(onPressed: () async {
          if (titleCtrl.text.isEmpty || amountCtrl.text.isEmpty) return;
          await _repo.addExpense(Expense(title: titleCtrl.text, amount: double.parse(amountCtrl.text), date: DateTime.now(), note: noteCtrl.text.isEmpty ? null : noteCtrl.text));
          if (mounted) { Navigator.pop(context); _load(); }
        }, child: const Text('যুক্ত করুন')),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final total = _expenses.fold(0.0, (s, e) => s + e.amount);
    return Scaffold(
      appBar: AppBar(title: const Text('খরচের খাতা')),
      body: Column(
        children: [
          Container(margin: const EdgeInsets.all(12), padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.orange.shade700, borderRadius: BorderRadius.circular(12)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('মোট খরচ', style: TextStyle(color: Colors.white70)),
                Text(formatTaka(total), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              ]),
            ])),
          Expanded(child: _expenses.isEmpty
              ? const Center(child: Text('কোনো খরচ নেই'))
              : ListView.builder(
                  itemCount: _expenses.length,
                  itemBuilder: (_, i) {
                    final e = _expenses[i];
                    return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: ListTile(
                      leading: const CircleAvatar(backgroundColor: Colors.orange, child: Icon(Icons.money_off, color: Colors.white)),
                      title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${formatDate(e.date)}${e.note != null ? ' · ${e.note}' : ''}'),
                      trailing: Text(formatTaka(e.amount), style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.danger)),
                      onLongPress: () async { await _repo.deleteExpense(e.id!); _load(); },
                    ));
                  })),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _addExpense, backgroundColor: AppTheme.primary, label: const Text('নতুন খরচ'), icon: const Icon(Icons.add)),
    );
  }
}

// ============================================================
// Stock Report Screen
// ============================================================
class StockReportScreen extends StatefulWidget {
  const StockReportScreen({super.key});
  @override
  State<StockReportScreen> createState() => _StockReportScreenState();
}

class _StockReportScreenState extends State<StockReportScreen> {
  final _repo = BusinessRepository();
  List<Product> _products = [];

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async { _products = await _repo.getProducts(); setState(() {}); }

  @override
  Widget build(BuildContext context) {
    final totalItems = _products.fold(0, (s, p) => s + p.stockQty);
    final totalValue = _products.fold(0.0, (s, p) => s + p.costPrice * p.stockQty);

    return Scaffold(
      appBar: AppBar(title: const Text('স্টকের হিসাব')),
      body: Column(
        children: [
          Padding(padding: const EdgeInsets.all(12), child: Row(children: [
            Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
              Text('$totalItems', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const Text('মোট পণ্য'),
            ])))),
            const SizedBox(width: 8),
            Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
              Text(formatTaka(totalValue), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.primaryDark)),
              const Text('স্টক মূল্য'),
            ])))),
          ])),
          Expanded(child: _products.isEmpty
              ? const Center(child: Text('কোনো পণ্য নেই'))
              : ListView.builder(
                  itemCount: _products.length,
                  itemBuilder: (_, i) {
                    final p = _products[i];
                    return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: ListTile(
                      title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('মূল্য: ${formatTaka(p.costPrice)}'),
                      trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text('${p.stockQty}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: p.stockQty > 5 ? AppTheme.success : AppTheme.danger)),
                        const Text('পিস', style: TextStyle(fontSize: 11)),
                      ]),
                    ));
                  })),
        ],
      ),
    );
  }
}
