import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../../domain/models/models.dart';

// ============================================================
// ProductDAO
// ============================================================
class ProductDAO {
  final DatabaseHelper _helper = DatabaseHelper();

  Future<int> insert(Product product) async {
    final db = await _helper.database;
    return db.insert('products', product.toMap()..remove('id'));
  }

  Future<List<Product>> getAll() async {
    final db = await _helper.database;
    final maps = await db.query('products', orderBy: 'name ASC');
    return maps.map(Product.fromMap).toList();
  }

  Future<Product?> getById(int id) async {
    final db = await _helper.database;
    final maps = await db.query('products', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Product.fromMap(maps.first);
  }

  Future<List<Product>> search(String query) async {
    final db = await _helper.database;
    final maps = await db.query(
      'products',
      where: 'name LIKE ?',
      whereArgs: ['%$query%'],
      orderBy: 'name ASC',
    );
    return maps.map(Product.fromMap).toList();
  }

  Future<int> update(Product product) async {
    final db = await _helper.database;
    return db.update('products', product.toMap(), where: 'id = ?', whereArgs: [product.id]);
  }

  Future<int> delete(int id) async {
    final db = await _helper.database;
    return db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateStock(Database db, int productId, int deltaQty) async {
    await db.rawUpdate(
      'UPDATE products SET stock_qty = stock_qty + ? WHERE id = ?',
      [deltaQty, productId],
    );
  }

  // Insert inventory batch (for FIFO)
  Future<int> insertBatch(Database db, InventoryBatch batch) async {
    return db.insert('inventory_batches', batch.toMap()..remove('id'));
  }

  // Get batches for FIFO (oldest first)
  Future<List<InventoryBatch>> getBatches(Database db, int productId) async {
    final maps = await db.query(
      'inventory_batches',
      where: 'product_id = ? AND quantity > 0',
      whereArgs: [productId],
      orderBy: 'entry_date ASC',
    );
    return maps.map(InventoryBatch.fromMap).toList();
  }

  Future<void> updateBatch(Database db, int batchId, int newQty) async {
    await db.update('inventory_batches', {'quantity': newQty}, where: 'id = ?', whereArgs: [batchId]);
  }
}

// ============================================================
// InvoiceDAO
// ============================================================
class InvoiceDAO {
  final DatabaseHelper _helper = DatabaseHelper();

  Future<int> insertInvoice(Database db, Invoice invoice) async {
    return db.insert('invoices', invoice.toMap()..remove('id'));
  }

  Future<void> insertItems(Database db, int invoiceId, List<InvoiceItem> items) async {
    final batch = db.batch();
    for (final item in items) {
      final map = item.toMap()..remove('id');
      map['invoice_id'] = invoiceId;
      batch.insert('invoice_items', map);
    }
    await batch.commit(noResult: true);
  }

  Future<List<Invoice>> getAll({InvoiceType? type}) async {
    final db = await _helper.database;
    final where = type != null ? 'invoice_type = ?' : null;
    final whereArgs = type != null ? [type.name] : null;
    final maps = await db.query('invoices', where: where, whereArgs: whereArgs, orderBy: 'invoice_date DESC');
    return maps.map(Invoice.fromMap).toList();
  }

  Future<List<InvoiceItem>> getItemsForInvoice(int invoiceId) async {
    final db = await _helper.database;
    final maps = await db.query('invoice_items', where: 'invoice_id = ?', whereArgs: [invoiceId]);
    return maps.map(InvoiceItem.fromMap).toList();
  }

  Future<void> updatePaidAmount(int invoiceId, double paidAmount, double dueAmount, DueStatus status) async {
    final db = await _helper.database;
    await db.update(
      'invoices',
      {'paid_amount': paidAmount, 'due_amount': dueAmount, 'due_status': status.name},
      where: 'id = ?',
      whereArgs: [invoiceId],
    );
  }

  // Get today's sales total
  Future<double> getTodaySalesTotal() async {
    final db = await _helper.database;
    final today = DateTime.now();
    final dateStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final result = await db.rawQuery(
      "SELECT COALESCE(SUM(total_amount),0) as total FROM invoices WHERE invoice_type='sale' AND date(invoice_date) = ?",
      [dateStr],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0;
  }

  Future<double> getTodayDueTotal() async {
    final db = await _helper.database;
    final today = DateTime.now();
    final dateStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final result = await db.rawQuery(
      "SELECT COALESCE(SUM(due_amount),0) as total FROM invoices WHERE invoice_type='sale' AND date(invoice_date) = ?",
      [dateStr],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0;
  }

  // Get due summaries grouped by partner
  Future<List<DueEntry>> getDueSummary({required InvoiceType type}) async {
    final db = await _helper.database;
    final maps = await db.rawQuery(
      '''SELECT partner_name, SUM(total_amount) as total_due, SUM(paid_amount) as total_paid
         FROM invoices
         WHERE invoice_type = ? AND due_status != 'paid'
         GROUP BY partner_name
         HAVING SUM(due_amount) > 0''',
      [type.name],
    );
    return maps
        .map((m) => DueEntry(
              partnerName: m['partner_name'] as String,
              type: type,
              totalDue: (m['total_due'] as num).toDouble(),
              totalPaid: (m['total_paid'] as num).toDouble(),
            ))
        .toList();
  }
}

// ============================================================
// ExpenseDAO
// ============================================================
class ExpenseDAO {
  final DatabaseHelper _helper = DatabaseHelper();

  Future<int> insert(Expense expense) async {
    final db = await _helper.database;
    return db.insert('expenses', expense.toMap()..remove('id'));
  }

  Future<List<Expense>> getAll() async {
    final db = await _helper.database;
    final maps = await db.query('expenses', orderBy: 'date DESC');
    return maps.map(Expense.fromMap).toList();
  }

  Future<double> getTodayExpenses() async {
    final db = await _helper.database;
    final today = DateTime.now();
    final dateStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final result = await db.rawQuery(
      "SELECT COALESCE(SUM(amount),0) as total FROM expenses WHERE date(date) = ?",
      [dateStr],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0;
  }

  Future<int> delete(int id) async {
    final db = await _helper.database;
    return db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }
}
