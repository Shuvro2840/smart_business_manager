import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('business.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
    CREATE TABLE products(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT,
      price REAL,
      quantity INTEGER
    )
    ''');

    await db.execute('''
    CREATE TABLE sales(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      amount REAL,
      date TEXT
    )
    ''');

    await db.execute('''
    CREATE TABLE dues(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      amount REAL
    )
    ''');
  }

  // INSERT
  Future insertSale(double amount) async {
    final db = await instance.database;
    await db.insert('sales', {
      'amount': amount,
      'date': DateTime.now().toString(),
    });
  }

  Future insertProduct(String name, double price, int qty) async {
    final db = await instance.database;
    await db.insert('products', {
      'name': name,
      'price': price,
      'quantity': qty,
    });
  }

  Future insertDue(double amount) async {
    final db = await instance.database;
    await db.insert('dues', {
      'amount': amount,
    });
  }

  // GET DATA
  Future<double> getTotalSales() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT SUM(amount) as total FROM sales');
    return result.first['total'] == null ? 0 : (result.first['total'] as num).toDouble();
  }

  Future<double> getTotalDue() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT SUM(amount) as total FROM dues');
    return result.first['total'] == null ? 0 : (result.first['total'] as num).toDouble();
  }

  Future<int> getStockCount() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT SUM(quantity) as total FROM products');
    return result.first['total'] == null ? 0 : (result.first['total'] as num).toInt();
  }
}