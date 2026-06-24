import 'package:sqflite/sqflite.dart';
import '../data/dao/daos.dart';
import '../data/database/database_helper.dart';
import '../domain/models/models.dart';

/// BusinessRepository: coordinates DAOs, enforces business rules (FIFO etc.)
class BusinessRepository {
  final ProductDAO _productDAO = ProductDAO();
  final InvoiceDAO _invoiceDAO = InvoiceDAO();
  final ExpenseDAO _expenseDAO = ExpenseDAO();
  final DatabaseHelper _helper = DatabaseHelper();

  // ─── Products ───────────────────────────────────────────────
  Future<List<Product>> getProducts() => _productDAO.getAll();
  Future<List<Product>> searchProducts(String q) => _productDAO.search(q);

  Future<int> addProduct(Product product) => _productDAO.insert(product);

  Future<void> updateProduct(Product product) => _productDAO.update(product);

  Future<void> deleteProduct(int id) => _productDAO.delete(id);

  // ─── Purchase (Stock-In) ────────────────────────────────────
  /// Records a purchase: creates invoice, adds stock batches, updates stock count
  Future<void> recordPurchase({
    required String supplierName,
    required List<CartItem> items,
    required double paidAmount,
  }) async {
    final db = await _helper.database;
    await db.transaction((txn) async {
      final total = items.fold<double>(0, (s, i) => s + i.product.costPrice * i.quantity);
      final dueAmount = total - paidAmount;
      final status = paidAmount >= total
          ? DueStatus.paid
          : paidAmount > 0
              ? DueStatus.partial
              : DueStatus.due;

      // Create payable invoice
      final invoiceId = await _invoiceDAO.insertInvoice(
        txn as Database,
        Invoice(
          invoiceType: InvoiceType.purchase,
          partnerName: supplierName,
          totalAmount: total,
          paidAmount: paidAmount,
          dueAmount: dueAmount,
          dueStatus: status,
          invoiceDate: DateTime.now(),
        ),
      );

      // Insert invoice items + batches + update stock
      final invoiceItems = <InvoiceItem>[];
      for (final item in items) {
        invoiceItems.add(InvoiceItem(
          invoiceId: invoiceId,
          productId: item.product.id!,
          productName: item.product.name,
          quantity: item.quantity,
          unitPrice: item.product.costPrice,
          unitCost: item.product.costPrice,
        ));

        // FIFO batch
        await _productDAO.insertBatch(
          txn as Database,
          InventoryBatch(
            productId: item.product.id!,
            purchasePrice: item.product.costPrice,
            quantity: item.quantity,
            entryDate: DateTime.now(),
          ),
        );

        // Update stock count
        await _productDAO.updateStock(txn as Database, item.product.id!, item.quantity);
      }

      await _invoiceDAO.insertItems(txn as Database, invoiceId, invoiceItems);
    });
  }

  // ─── Sale (Stock-Out with FIFO) ─────────────────────────────
  Future<void> recordSale({
    required String customerName,
    required List<CartItem> items,
    required double paidAmount,
    double discount = 0,
    double deliveryCharge = 0,
  }) async {
    final db = await _helper.database;
    await db.transaction((txn) async {
      final subTotal = items.fold<double>(0, (s, i) => s + i.total);
      final total = subTotal - discount + deliveryCharge;
      final dueAmount = total - paidAmount;
      final status = paidAmount >= total
          ? DueStatus.paid
          : paidAmount > 0
              ? DueStatus.partial
              : DueStatus.due;

      final invoiceId = await _invoiceDAO.insertInvoice(
        txn as Database,
        Invoice(
          invoiceType: InvoiceType.sale,
          partnerName: customerName,
          totalAmount: total,
          paidAmount: paidAmount,
          dueAmount: dueAmount,
          dueStatus: status,
          invoiceDate: DateTime.now(),
        ),
      );

      final invoiceItems = <InvoiceItem>[];
      for (final item in items) {
        // FIFO deduction
        double avgCost = await _fifoDeduct(txn as Database, item.product.id!, item.quantity);

        invoiceItems.add(InvoiceItem(
          invoiceId: invoiceId,
          productId: item.product.id!,
          productName: item.product.name,
          quantity: item.quantity,
          unitPrice: item.product.sellPrice,
          unitCost: avgCost,
        ));

        // Reduce stock count
        await _productDAO.updateStock(txn as Database, item.product.id!, -item.quantity);
      }

      await _invoiceDAO.insertItems(txn as Database, invoiceId, invoiceItems);
    });
  }

  /// FIFO: consume oldest batches, return weighted avg cost
  Future<double> _fifoDeduct(Database txn, int productId, int qtyToDeduct) async {
    final batches = await _productDAO.getBatches(txn, productId);
    int remaining = qtyToDeduct;
    double totalCost = 0;

    for (final batch in batches) {
      if (remaining <= 0) break;
      final consume = batch.quantity >= remaining ? remaining : batch.quantity;
      totalCost += consume * batch.purchasePrice;
      remaining -= consume;
      await _productDAO.updateBatch(txn, batch.id!, batch.quantity - consume);
    }

    return qtyToDeduct > 0 ? totalCost / qtyToDeduct : 0;
  }

  // ─── Invoices & Ledgers ─────────────────────────────────────
  Future<List<Invoice>> getSalesLedger() => _invoiceDAO.getAll(type: InvoiceType.sale);
  Future<List<Invoice>> getPurchaseLedger() => _invoiceDAO.getAll(type: InvoiceType.purchase);

  Future<List<DueEntry>> getCustomerDues() => _invoiceDAO.getDueSummary(type: InvoiceType.sale);
  Future<List<DueEntry>> getSupplierDues() => _invoiceDAO.getDueSummary(type: InvoiceType.purchase);

  Future<void> recordPayment(int invoiceId, double additionalPayment, double currentPaid, double totalAmount) async {
    final newPaid = currentPaid + additionalPayment;
    final newDue = totalAmount - newPaid;
    final status = newPaid >= totalAmount ? DueStatus.paid : DueStatus.partial;
    await _invoiceDAO.updatePaidAmount(invoiceId, newPaid, newDue, status);
  }

  // ─── Expenses ───────────────────────────────────────────────
  Future<List<Expense>> getExpenses() => _expenseDAO.getAll();
  Future<int> addExpense(Expense expense) => _expenseDAO.insert(expense);
  Future<void> deleteExpense(int id) => _expenseDAO.delete(id);

  // ─── Dashboard Stats ────────────────────────────────────────
  Future<Map<String, double>> getDashboardStats() async {
    final todaySales = await _invoiceDAO.getTodaySalesTotal();
    final todayDue = await _invoiceDAO.getTodayDueTotal();
    final todayExpenses = await _expenseDAO.getTodayExpenses();
    final products = await _productDAO.getAll();
    final totalStock = products.fold<int>(0, (s, p) => s + p.stockQty);
    return {
      'today_sales': todaySales,
      'today_due': todayDue,
      'today_expense': todayExpenses,
      'stock_count': totalStock.toDouble(),
    };
  }
}
