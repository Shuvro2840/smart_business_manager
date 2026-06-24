import 'package:flutter/material.dart';
import '../../repository/business_repository.dart';
import '../app_theme.dart';
import 'product_list_screen.dart';
import 'sales_screen.dart';
import 'purchase_screen.dart';
import 'due_ledger_screen.dart';
import 'sales_ledger_screen.dart';
import 'purchase_ledger_screen.dart';
import 'expense_screen.dart';
import 'stock_report_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _repo = BusinessRepository();
  Map<String, double> _stats = {};
  bool _loading = true;
  bool _salesToggle = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _loading = true);
    final stats = await _repo.getDashboardStats();
    setState(() {
      _stats = stats;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const Icon(Icons.arrow_back),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Smart Business', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('সর্বশেষ ব্যাকআপ: আজ', style: TextStyle(fontSize: 11)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.headset_mic_outlined), onPressed: () {}),
          IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () {}),
          IconButton(icon: const Icon(Icons.settings_outlined), onPressed: () {}),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadStats,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              _buildSummaryCard(),
              _buildPromoBanner(),
              _buildMainActions(),
              _buildGridMenu(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('আজকের বিক্রি', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Switch(
                  value: _salesToggle,
                  onChanged: (v) => setState(() => _salesToggle = v),
                  activeColor: AppTheme.accent,
                ),
              ],
            ),
            const Divider(),
            if (_loading)
              const CircularProgressIndicator()
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _statItem(formatTaka(_stats['today_expense'] ?? 0), 'আজকের ব্যয়', AppTheme.primary),
                  _statItem(formatTaka(_stats['today_due'] ?? 0), 'আজকের বাকী', AppTheme.primary),
                  _statItem((_stats['stock_count'] ?? 0).toInt().toString(), 'স্টক সংখ্যা', AppTheme.danger),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _statItem(String value, String label, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
      ],
    );
  }

  Widget _buildPromoBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryDark.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.card_giftcard, color: AppTheme.primaryDark, size: 28),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('নতুন বছরে ব্যবসায় নতুন মাত্রা', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                Text('৩০০০ টাকার লাইফটাইম প্যাক মাত্র ৩০০০ টাকায়', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Expanded(child: _actionBtn('কেনা', Icons.shopping_basket_outlined, () => _navigate(const PurchaseScreen()))),
          const SizedBox(width: 12),
          Expanded(child: _actionBtn('বেচা', Icons.shopping_bag_outlined, () => _navigate(const SalesScreen()))),
        ],
      ),
    );
  }

  Widget _actionBtn(String label, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 36, color: AppTheme.primaryDark),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGridMenu() {
    final items = [
      _MenuItem('কেনার খাতা', Icons.receipt_long_outlined, () => _navigate(const PurchaseLedgerScreen())),
      _MenuItem('বেচার খাতা', Icons.description_outlined, () => _navigate(const SalesLedgerScreen())),
      _MenuItem('বাকির খাতা', Icons.book_outlined, () => _navigate(const DueLedgerScreen())),
      _MenuItem('খরচের খাতা', Icons.calculate_outlined, () => _navigate(const ExpenseScreen())),
      _MenuItem('যোগাযোগ', Icons.person_outlined, () {}),
      _MenuItem('প্রোডাক্ট লিস্ট', Icons.inventory_2_outlined, () => _navigate(const ProductListScreen())),
      _MenuItem('স্টকের হিসাব', Icons.list_alt_outlined, () => _navigate(const StockReportScreen())),
      _MenuItem('ব্যবসার রিপোর্ট', Icons.bar_chart_outlined, () {}),
      _MenuItem('অ্যাপ এক্সেস', Icons.phone_android_outlined, () {}),
      _MenuItem('প্রিন্টার', Icons.print_outlined, () {}),
      _MenuItem('অনলাইন শপ', Icons.store_outlined, () {}),
      _MenuItem('SMS মার্কেটিং', Icons.sms_outlined, () {}),
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
      ),
      child: GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(8),
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        children: items.map(_buildGridItem).toList(),
      ),
    );
  }

  Widget _buildGridItem(_MenuItem item) {
    return GestureDetector(
      onTap: item.onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.bgGrey,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(item.icon, size: 26, color: AppTheme.primaryDark),
          ),
          const SizedBox(height: 4),
          Text(item.label, style: const TextStyle(fontSize: 10), textAlign: TextAlign.center, maxLines: 2),
        ],
      ),
    );
  }

  void _navigate(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen)).then((_) => _loadStats());
  }
}

class _MenuItem {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  _MenuItem(this.label, this.icon, this.onTap);
}
