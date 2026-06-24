import 'package:flutter/material.dart';
import '../data/database_helper.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  double totalSales = 0;
  double totalDue = 0;
  int stock = 0;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future loadData() async {
    // Test data (remove later)
    await DatabaseHelper.instance.insertSale(500);
    await DatabaseHelper.instance.insertDue(200);
    await DatabaseHelper.instance.insertProduct("Rice", 50, 10);

    totalSales = await DatabaseHelper.instance.getTotalSales();
    totalDue = await DatabaseHelper.instance.getTotalDue();
    stock = await DatabaseHelper.instance.getStockCount();

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: AppBar(
        backgroundColor: Colors.orange,
        title: const Text("Sonali"),
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(children: [Text("৳ $totalSales"), const Text("Sales")]),
                  Column(children: [Text("৳ $totalDue"), const Text("Due")]),
                  Column(children: [Text("$stock"), const Text("Stock")]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}