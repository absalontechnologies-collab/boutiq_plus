import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;

    _db = await initDb();
    return _db!;
  }

  static Future<Database> initDb() async {
    final dbPath = await getDatabasesPath();
    String path = join(dbPath, 'boutiqplus.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS products(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT,
            quantity INTEGER,
            price REAL
          )
        ''');

        await db.execute('''
          CREATE TABLE IF NOT EXISTS clients(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT,
            phone TEXT,
            address TEXT,
            created_at TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE IF NOT EXISTS debts(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            client_id INTEGER,
            amount REAL,
            reason TEXT,
            date TEXT,
            status TEXT,
            FOREIGN KEY(client_id) REFERENCES clients(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS sales(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            product_id INTEGER,
            quantity INTEGER,
            unit_price REAL,
            total REAL,
            client_id INTEGER,
            date TEXT,
            FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE SET NULL,
            FOREIGN KEY(client_id) REFERENCES clients(id) ON DELETE SET NULL
          )
        ''');
      },
      onOpen: (db) async {
        // Ensure tables exist for older DBs
        await db.execute('''
          CREATE TABLE IF NOT EXISTS products(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT,
            quantity INTEGER,
            price REAL
          )
        ''');
        // Add price column if not exists (migration for existing DBs)
        try {
          await db.execute('ALTER TABLE products ADD COLUMN price REAL');
        } catch (_) {
          // Column already exists
        }

        await db.execute('''
          CREATE TABLE IF NOT EXISTS clients(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT,
            phone TEXT,
            address TEXT,
            created_at TEXT
          )
        ''');

        await db.execute('''
          CREATE TABLE IF NOT EXISTS debts(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            client_id INTEGER,
            amount REAL,
            reason TEXT,
            date TEXT,
            status TEXT,
            FOREIGN KEY(client_id) REFERENCES clients(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS sales(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            product_id INTEGER,
            quantity INTEGER,
            unit_price REAL,
            total REAL,
            client_id INTEGER,
            date TEXT,
            FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE SET NULL,
            FOREIGN KEY(client_id) REFERENCES clients(id) ON DELETE SET NULL
          )
        ''');
      },
    );
  }

  // -----------------------
  // Products (original)
  // -----------------------

  static Future<int> addProduct(String name, int quantity, [double? price]) async {
    final db = await database;
    return await db.insert('products', {'name': name, 'quantity': quantity, 'price': price});
  }

  static Future<List<Map<String, dynamic>>> getProducts() async {
    final db = await database;
    return await db.query('products');
  }

  static Future<int> deleteProduct(int id) async {
    final db = await database;
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  static Future<int> updateProduct(int id, String name, int quantity, [double? price]) async {
    final db = await database;
    return await db.update(
      'products',
      {'name': name, 'quantity': quantity, 'price': price},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // -----------------------
  // Clients (new)
  // -----------------------

  static Future<int> addClient(String name, String? phone, String? address) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    return await db.insert('clients', {
      'name': name,
      'phone': phone,
      'address': address,
      'created_at': now,
    });
  }

  static Future<List<Map<String, dynamic>>> getClients() async {
    final db = await database;
    return await db.query('clients', orderBy: 'created_at DESC');
  }

  static Future<Map<String, dynamic>?> getClient(int id) async {
    final db = await database;
    final result = await db.query('clients', where: 'id = ?', whereArgs: [id], limit: 1);
    if (result.isEmpty) return null;
    return result.first;
  }

  static Future<int> updateClient(int id, String name, String? phone, String? address) async {
    final db = await database;
    return await db.update(
      'clients',
      {'name': name, 'phone': phone, 'address': address},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<int> deleteClient(int id) async {
    final db = await database;
    return await db.delete('clients', where: 'id = ?', whereArgs: [id]);
  }

  // -----------------------
  // Debts (new)
  // -----------------------

  static Future<int> addDebt(int clientId, double amount, String? reason) async {
    final db = await database;
    final now = DateTime.now().toIso8601String();
    return await db.insert('debts', {
      'client_id': clientId,
      'amount': amount,
      'reason': reason,
      'date': now,
      'status': 'pending',
    });
  }

  static Future<List<Map<String, dynamic>>> getDebts() async {
    final db = await database;
    return await db.query('debts', where: 'status IS NULL OR status != ?', whereArgs: ['paid'], orderBy: 'date DESC');
  }

  static Future<List<Map<String, dynamic>>> getDebtsByClient(int clientId) async {
    final db = await database;
    return await db.query('debts', where: 'client_id = ?', whereArgs: [clientId], orderBy: 'date DESC');
  }

  static Future<double> getTotalDebtByClient(int clientId) async {
    final db = await database;
    final result = await db.rawQuery('SELECT SUM(amount) as total FROM debts WHERE client_id = ? AND (status IS NULL OR status != ?)', [clientId, 'paid']);
    if (result.isNotEmpty && result.first['total'] != null) {
      final val = result.first['total'];
      if (val is int) return val.toDouble();
      if (val is double) return val;
      return double.tryParse(val.toString()) ?? 0.0;
    }
    return 0.0;
  }

  static Future<int> payDebt(int debtId, double amount) async {
    final db = await database;
    final all = await db.query('debts');
    for (var d in all) {
      if (d['id'] == debtId) {
        final currentAmount = (d['amount'] is int) ? (d['amount'] as int).toDouble() : (d['amount'] as double);
        final remaining = currentAmount - amount;
        if (remaining <= 0) {
          return await db.update('debts', {'status': 'paid', 'amount': 0}, where: 'id = ?', whereArgs: [debtId]);
        } else {
          return await db.update('debts', {'amount': remaining}, where: 'id = ?', whereArgs: [debtId]);
        }
      }
    }
    return 0;
  }

  static Future<int> updateDebt(int debtId, double amount, String? reason) async {
    final db = await database;
    return await db.update(
      'debts',
      {
        'amount': amount,
        'reason': reason,
      },
      where: 'id = ?',
      whereArgs: [debtId],
    );
  }

  static Future<int> deleteDebt(int id) async {
    final db = await database;
    return await db.delete('debts', where: 'id = ?', whereArgs: [id]);
  }

  // -----------------------
  // Sales
  // -----------------------

  static Future<int> addSale(int productId, int quantity, double unitPrice, int? clientId, String? date) async {
    final db = await database;
    return await db.transaction((txn) async {
      final prodRes = await txn.query('products', where: 'id = ?', whereArgs: [productId], limit: 1);
      if (prodRes.isEmpty) throw Exception('Produit introuvable');
      final prod = prodRes.first;
      final currentQty = (prod['quantity'] is int) ? prod['quantity'] as int : int.tryParse(prod['quantity'].toString()) ?? 0;
      if (currentQty < quantity) throw Exception('Stock insuffisant');

      final total = quantity * unitPrice;
      final now = date ?? DateTime.now().toIso8601String();

      final saleId = await txn.insert('sales', {
        'product_id': productId,
        'quantity': quantity,
        'unit_price': unitPrice,
        'total': total,
        'client_id': clientId,
        'date': now,
      });

      await txn.update('products', {'quantity': currentQty - quantity}, where: 'id = ?', whereArgs: [productId]);
      return saleId;
    });
  }

  static Future<List<Map<String, dynamic>>> getSales() async {
    final db = await database;
    return await db.query('sales', orderBy: 'date DESC');
  }

  static Future<List<Map<String, dynamic>>> getSalesByDateRange(String startIso, String endIso) async {
    final db = await database;
    return await db.rawQuery('SELECT * FROM sales WHERE date BETWEEN ? AND ? ORDER BY date DESC', [startIso, endIso]).then((r) => r.map((e) => e).toList());
  }

  static Future<double> getTotalSalesByPeriod(String startIso, String endIso) async {
    final db = await database;
    final res = await db.rawQuery('SELECT SUM(total) as total FROM sales WHERE date BETWEEN ? AND ?', [startIso, endIso]);
    if (res.isNotEmpty && res.first['total'] != null) {
      final v = res.first['total'];
      if (v is int) return v.toDouble();
      if (v is double) return v;
      return double.tryParse(v.toString()) ?? 0.0;
    }
    return 0.0;
  }

  static Future<int> reduceProductQuantity(int productId, int quantity) async {
    final db = await database;
    final prodRes = await db.query('products', where: 'id = ?', whereArgs: [productId], limit: 1);
    if (prodRes.isEmpty) throw Exception('Produit introuvable');
    final prod = prodRes.first;
    final currentQty = (prod['quantity'] is int) ? prod['quantity'] as int : int.tryParse(prod['quantity'].toString()) ?? 0;
    final newQty = currentQty - quantity;
    if (newQty < 0) throw Exception('Stock insuffisant');
    return await db.update('products', {'quantity': newQty}, where: 'id = ?', whereArgs: [productId]);
  }
}
