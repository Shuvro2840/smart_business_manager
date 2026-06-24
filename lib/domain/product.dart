class Product {
  final int? id;
  final String name;
  final String category;
  final int stockQty;

  Product({
    this.id,
    required this.name,
    required this.category,
    this.stockQty = 0,
  });

  // This helps convert the raw data from SQLite into a Product object
  factory Product.fromMap(Map<String, dynamic> json) => Product(
        id: json['id'],
        name: json['name'],
        category: json['category'],
        stockQty: json['stock_qty'],
      );

  // This prepares a Product object to be saved into SQLite
  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'stock_qty': stockQty,
      };
}