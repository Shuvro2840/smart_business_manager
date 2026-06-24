import '../data/database_helper.dart';
import '../domain/product.dart';

class ProductRepository {
  final dbHelper = DatabaseHelper.instance;

  // Adds a product to SQLite - as defined in your report
  Future<int> addProduct(Product product) async {
    final db = await dbHelper.database;
    return await db.insert('products', product.toMap());
  }

  // Retrieves all products for the 'Product List' screen
  Future<List<Product>> getAllProducts() async {
    final db = await dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query('products');

    return List.generate(maps.length, (i) {
      return Product.fromMap(maps[i]);
    });
  }
}