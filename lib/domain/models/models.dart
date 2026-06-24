// ============================================================
// lib/domain/models/product.dart
// ============================================================

class Product {
  final int? id;
  final String name;
  final String category;
  final double costPrice;
  final double sellPrice;
  int stockQty;
  final String? imagePath;

  Product({
    this.id,
    required this.name,
    required this.category,
    required this.costPrice,
    required this.sellPrice,
    this.stockQty = 0,
    this.imagePath,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'cost_price': costPrice,
        'sell_price': sellPrice,
        'stock_qty': stockQty,
        'image_path': imagePath,
      };

  factory Product.fromMap(Map<String, dynamic> map) => Product(
        id: map['id'],
        name: map['name'],
        category: map['category'],
        costPrice: (map['cost_price'] as num).toDouble(),
        sellPrice: (map['sell_price'] as num).toDouble(),
        stockQty: map['stock_qty'] ?? 0,
        imagePath: map['image_path'],
      );

  Product copyWith({
    int? id,
    String? name,
    String? category,
    double? costPrice,
    double? sellPrice,
    int? stockQty,
    String? imagePath,
  }) =>
      Product(
        id: id ?? this.id,
        name: name ?? this.name,
        category: category ?? this.category,
        costPrice: costPrice ?? this.costPrice,
        sellPrice: sellPrice ?? this.sellPrice,
        stockQty: stockQty ?? this.stockQty,
        imagePath: imagePath ?? this.imagePath,
      );
}

// ============================================================
// InventoryBatch - tracks FIFO stock batches
// ============================================================
class InventoryBatch {
  final int? id;
  final int productId;
  final double purchasePrice;
  int quantity;
  final DateTime entryDate;

  InventoryBatch({
    this.id,
    required this.productId,
    required this.purchasePrice,
    required this.quantity,
    required this.entryDate,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'product_id': productId,
        'purchase_price': purchasePrice,
        'quantity': quantity,
        'entry_date': entryDate.toIso8601String(),
      };

  factory InventoryBatch.fromMap(Map<String, dynamic> map) => InventoryBatch(
        id: map['id'],
        productId: map['product_id'],
        purchasePrice: (map['purchase_price'] as num).toDouble(),
        quantity: map['quantity'],
        entryDate: DateTime.parse(map['entry_date']),
      );
}

// ============================================================
// Invoice - covers both sales (receivable) and purchases (payable)
// ============================================================
enum InvoiceType { sale, purchase }
enum DueStatus { paid, partial, due }

class Invoice {
  final int? id;
  final InvoiceType invoiceType;
  final String partnerName;
  final double totalAmount;
  double paidAmount;
  double dueAmount;
  DueStatus dueStatus;
  final DateTime invoiceDate;
  final List<InvoiceItem> items;

  Invoice({
    this.id,
    required this.invoiceType,
    required this.partnerName,
    required this.totalAmount,
    required this.paidAmount,
    required this.dueAmount,
    required this.dueStatus,
    required this.invoiceDate,
    this.items = const [],
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'invoice_type': invoiceType.name,
        'partner_name': partnerName,
        'total_amount': totalAmount,
        'paid_amount': paidAmount,
        'due_amount': dueAmount,
        'due_status': dueStatus.name,
        'invoice_date': invoiceDate.toIso8601String(),
      };

  factory Invoice.fromMap(Map<String, dynamic> map) => Invoice(
        id: map['id'],
        invoiceType: InvoiceType.values.firstWhere((e) => e.name == map['invoice_type']),
        partnerName: map['partner_name'],
        totalAmount: (map['total_amount'] as num).toDouble(),
        paidAmount: (map['paid_amount'] as num).toDouble(),
        dueAmount: (map['due_amount'] as num).toDouble(),
        dueStatus: DueStatus.values.firstWhere((e) => e.name == map['due_status']),
        invoiceDate: DateTime.parse(map['invoice_date']),
      );
}

class InvoiceItem {
  final int? id;
  final int? invoiceId;
  final int productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double unitCost;

  InvoiceItem({
    this.id,
    this.invoiceId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.unitCost,
  });

  double get totalPrice => quantity * unitPrice;
  double get totalCost => quantity * unitCost;

  Map<String, dynamic> toMap() => {
        'id': id,
        'invoice_id': invoiceId,
        'product_id': productId,
        'product_name': productName,
        'quantity': quantity,
        'unit_price': unitPrice,
        'unit_cost': unitCost,
      };

  factory InvoiceItem.fromMap(Map<String, dynamic> map) => InvoiceItem(
        id: map['id'],
        invoiceId: map['invoice_id'],
        productId: map['product_id'],
        productName: map['product_name'],
        quantity: map['quantity'],
        unitPrice: (map['unit_price'] as num).toDouble(),
        unitCost: (map['unit_cost'] as num).toDouble(),
      );
}

// ============================================================
// CartItem - transient, not stored
// ============================================================
class CartItem {
  final Product product;
  int quantity;

  CartItem({required this.product, required this.quantity});

  double get total => product.sellPrice * quantity;
}

// ============================================================
// DueEntry - a partner's due summary
// ============================================================
class DueEntry {
  final String partnerName;
  final InvoiceType type; // sale = customer owes us; purchase = we owe supplier
  final double totalDue;
  final double totalPaid;
  double get balance => totalDue - totalPaid;

  DueEntry({
    required this.partnerName,
    required this.type,
    required this.totalDue,
    required this.totalPaid,
  });
}

// ============================================================
// Expense
// ============================================================
class Expense {
  final int? id;
  final String title;
  final double amount;
  final DateTime date;
  final String? note;

  Expense({
    this.id,
    required this.title,
    required this.amount,
    required this.date,
    this.note,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'date': date.toIso8601String(),
        'note': note,
      };

  factory Expense.fromMap(Map<String, dynamic> map) => Expense(
        id: map['id'],
        title: map['title'],
        amount: (map['amount'] as num).toDouble(),
        date: DateTime.parse(map['date']),
        note: map['note'],
      );
}
