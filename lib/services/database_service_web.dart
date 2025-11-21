import 'dart:convert';
import 'dart:html' as html;
import 'idatabase_service.dart';

class DatabaseService implements IDatabaseService {
  static const int _defaultLowStockThreshold = 5;
  static List<Map<String, dynamic>> _decodeList(String? raw) {
    if (raw == null) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  static Future<List<Map<String, dynamic>>> getClients() async {
    final raw = html.window.localStorage[_clientsKey];
    return _decodeList(raw);
  }

  static Future<List<Map<String, dynamic>>> getSales() async {
    final raw = html.window.localStorage[_salesKey];
    return _decodeList(raw);
  }
  static const String _productsKey = 'boutiq_products';
  static const String _clientsKey = 'boutiq_clients';
  static const String _salesKey = 'boutiq_sales';
  static const String _debtsKey = 'boutiq_debts';

  // -----------------------
  // Products (original)
  // -----------------------

  @override
  Future<void> addProduct(String name, int quantity, double? price, [String? category]) async {
    final products = await getProducts();
    final nextId = (products.isEmpty) ? 1 : (products.map((p) => p['id'] as int).reduce((a, b) => a > b ? a : b) + 1);
    final item = {'id': nextId, 'name': name, 'quantity': quantity, 'price': price, 'category': category};
    products.add(item);
    html.window.localStorage[_productsKey] = jsonEncode(products);
  }

  @override
  Future<List<Map<String, dynamic>>> getProducts() async {
    final raw = html.window.localStorage[_productsKey];
    if (raw == null) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  @override
  Future<void> deleteProduct(int id) async {
    final products = await getProducts();
    products.removeWhere((p) => p['id'] == id);
    html.window.localStorage[_productsKey] = jsonEncode(products);
    // Pas de retour, conforme à l'interface
  }

  @override
  Future<void> updateProduct(int id, String name, int quantity, double? price, [String? category]) async {
    final products = await getProducts();
    for (var p in products) {
      if (p['id'] == id) {
        p['name'] = name;
        p['quantity'] = quantity;
        p['price'] = price;
        if (category != null) p['category'] = category;
        break;
      }
    }
    html.window.localStorage[_productsKey] = jsonEncode(products);
  }
  @override
  Future<List<String>> getCategories() async {
    final products = await getProducts();
    final categories = <String>{};
    for (var p in products) {
      final cat = p['category'];
      if (cat != null && cat is String && cat.isNotEmpty) {
        categories.add(cat);
      }
    }
    return categories.toList();
  }

  // -----------------------
  // Clients (new)
  // -----------------------

  static Future<int> addClient(String name, String? phone, String? address) async {
    final clients = await getClients();
    final nextId = (clients.isEmpty) ? 1 : (clients.map((c) => c['id'] as int).reduce((a, b) => a > b ? a : b) + 1);
    final now = DateTime.now().toIso8601String();
    final item = {'id': nextId, 'name': name, 'phone': phone, 'address': address, 'created_at': now};
    clients.add(item);
    html.window.localStorage[_clientsKey] = jsonEncode(clients);
    return nextId;
  }

  // Les méthodes statiques pour getClients/getSales sont supprimées car elles existent en instance

  static Future<int> updateClient(int id, String name, String? phone, String? address) async {
    final clients = await getClients();
    for (var c in clients) {
      if (c['id'] == id) {
        c['name'] = name;
        c['phone'] = phone;
        c['address'] = address;
        break;
      }
    }
    html.window.localStorage[_clientsKey] = jsonEncode(clients);
    return 1;
  }

  static Future<int> deleteClient(int id) async {
    final clients = await getClients();
    clients.removeWhere((c) => c['id'] == id);
    html.window.localStorage[_clientsKey] = jsonEncode(clients);
    return 1;
  }

  // -----------------------
  // Debts (new)
  // -----------------------

  static Future<int> addDebt(int clientId, double amount, String? reason) async {
    final debts = await _getAllDebts();
    final nextId = (debts.isEmpty) ? 1 : (debts.map((d) => d['id'] as int).reduce((a, b) => a > b ? a : b) + 1);
    final now = DateTime.now().toIso8601String();
    final item = {'id': nextId, 'client_id': clientId, 'amount': amount, 'reason': reason, 'date': now, 'status': 'pending'};
    debts.add(item);
    html.window.localStorage[_debtsKey] = jsonEncode(debts);
    return nextId;
  }

  // -----------------------
  // Sales
  // -----------------------

  static Future<int> addSale(int productId, int quantity, double unitPrice, int? clientId, String? date) async {
    final db = DatabaseService();
    final products = await db.getProducts();
    final prodIndex = products.indexWhere((p) => p['id'] == productId);
    if (prodIndex == -1) throw Exception('Produit introuvable');
    final currentQty = (products[prodIndex]['quantity'] is int)
        ? products[prodIndex]['quantity'] as int
        : int.tryParse(products[prodIndex]['quantity'].toString()) ?? 0;
    if (currentQty < quantity) throw Exception('Stock insuffisant');

    // reduce stock
    products[prodIndex]['quantity'] = currentQty - quantity;
    html.window.localStorage[_productsKey] = jsonEncode(products);

    final salesRaw = html.window.localStorage[_salesKey];
    List<Map<String, dynamic>> sales = [];
    if (salesRaw != null) {
      try {
        final decoded = jsonDecode(salesRaw) as List<dynamic>;
        sales = decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {}
    }
    final nextId = (sales.isEmpty) ? 1 : (sales.map((s) => s['id'] as int).reduce((a, b) => a > b ? a : b) + 1);
    final now = date ?? DateTime.now().toIso8601String();
    final total = quantity * unitPrice;
    final item = {
      'id': nextId,
      'product_id': productId,
      'quantity': quantity,
      'unit_price': unitPrice,
      'total': total,
      'client_id': clientId,
      'date': now,
    };
    sales.add(item);
    html.window.localStorage[_salesKey] = jsonEncode(sales);
    return nextId;
  }

  // La méthode statique getSales est supprimée car elle existe en instance

  static Future<List<Map<String, dynamic>>> getSalesByDateRange(String startIso, String endIso) async {
    final sales = await getSales();
    DateTime start = DateTime.parse(startIso);
    DateTime end = DateTime.parse(endIso);
    final filtered = <Map<String, dynamic>>[];
    for (var s in sales) {
      try {
        final d = DateTime.parse(s['date']);
        if (!d.isBefore(start) && !d.isAfter(end)) {
          filtered.add(s);
        }
      } catch (_) {}
    }
    return filtered;
  }

  static Future<double> getTotalSalesByPeriod(String startIso, String endIso) async {
    final sales = await getSales();
    DateTime start = DateTime.parse(startIso);
    DateTime end = DateTime.parse(endIso);
    double total = 0.0;
    for (var s in sales) {
      try {
        final d = DateTime.parse(s['date']);
        if (!d.isBefore(start) && !d.isAfter(end)) {
          final amt = s['total'];
          if (amt is int) total += amt.toDouble();
          if (amt is double) total += amt;
          if (amt is String) total += double.tryParse(amt) ?? 0.0;
        }
      } catch (_) {}
    }
    return total;
  }

  static Future<List<Map<String, dynamic>>> getDebts() async {
    final raw = html.window.localStorage[_debtsKey];
    if (raw == null) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final allDebts = decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      // Filtrer seulement les dettes en attente (non payées)
      return allDebts.where((d) => d['status'] == null || d['status'] != 'paid').toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  static Future<List<Map<String, dynamic>>> getDebtsByClient(int clientId) async {
    final debts = await getDebts();
    return debts.where((d) => d['client_id'] == clientId).toList();
  }

  static Future<double> getTotalDebtByClient(int clientId) async {
    final allDebts = await _getAllDebts();
    double total = 0.0;
    for (var d in allDebts) {
      if (d['client_id'] == clientId && (d['status'] == null || d['status'] != 'paid')) {
        final amt = d['amount'];
        if (amt is int) {
          total += amt.toDouble();
        } else if (amt is double) {
          total += amt;
        } else if (amt is String) {
          total += double.tryParse(amt) ?? 0.0;
        }
      }
    }
    return total;
  }

  static Future<int> payDebt(int debtId, double amount) async {
    final allDebts = await _getAllDebts();
    for (var d in allDebts) {
      if (d['id'] == debtId) {
        final currentAmount = (d['amount'] is int) ? (d['amount'] as int).toDouble() : (d['amount'] as double);
        final remainingAmount = currentAmount - amount;
        if (remainingAmount <= 0) {
          d['status'] = 'paid';
        } else {
          d['amount'] = remainingAmount;
        }
        break;
      }
    }
    html.window.localStorage[_debtsKey] = jsonEncode(allDebts);
    return 1;
  }

  static Future<int> updateDebt(int debtId, double amount, String? reason) async {
    final allDebts = await _getAllDebts();
    for (var d in allDebts) {
      if (d['id'] == debtId) {
        d['amount'] = amount;
        d['reason'] = reason;
        break;
      }
    }
    html.window.localStorage[_debtsKey] = jsonEncode(allDebts);
    return 1;
  }

  static Future<int> deleteDebt(int debtId) async {
    final allDebts = await _getAllDebts();
    allDebts.removeWhere((d) => d['id'] == debtId);
    html.window.localStorage[_debtsKey] = jsonEncode(allDebts);
    return 1;
  }

  static Future<List<Map<String, dynamic>>> _getAllDebts() async {
    final raw = html.window.localStorage[_debtsKey];
    if (raw == null) return <Map<String, dynamic>>[];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  // -----------------------
  // Insights & agrégats
  // -----------------------

  static Future<List<Map<String, dynamic>>> getLowStockProducts({int threshold = _defaultLowStockThreshold, int limit = 5}) async {
    final products = await DatabaseService().getProducts();
    final sorted = products
        .where((p) {
          final qty = p['quantity'];
          final value = (qty is int) ? qty : int.tryParse(qty.toString()) ?? 0;
          return value <= threshold;
        })
        .toList()
      ..sort((a, b) {
        final aQty = (a['quantity'] is int) ? a['quantity'] as int : int.tryParse(a['quantity'].toString()) ?? 0;
        final bQty = (b['quantity'] is int) ? b['quantity'] as int : int.tryParse(b['quantity'].toString()) ?? 0;
        return aQty.compareTo(bQty);
      });
    return sorted.take(limit).toList();
  }

  static Future<List<Map<String, dynamic>>> getTopSellingProducts({int days = 30, int limit = 5}) async {
    final since = DateTime.now().subtract(Duration(days: days));
    final sales = await getSales();
    final products = await DatabaseService().getProducts();
    final aggregates = <int, Map<String, dynamic>>{};

    for (final sale in sales) {
      final dateRaw = sale['date'];
      DateTime? saleDate;
      if (dateRaw is String) {
        try {
          saleDate = DateTime.parse(dateRaw);
        } catch (_) {}
      }
      saleDate ??= DateTime.now();
      if (saleDate.isBefore(since)) continue;

      final productId = sale['product_id'];
      final quantity = _asInt(sale['quantity']);
      final total = _asDouble(sale['total']);
      if (productId is! int) continue;

      aggregates.putIfAbsent(productId, () {
        final product = products.firstWhere(
          (p) => p['id'] == productId,
          orElse: () => <String, dynamic>{},
        );
        return {
          'id': productId,
          'name': product['name'],
          'category': product['category'],
          'soldQuantity': 0,
          'totalSales': 0.0,
        };
      });

      aggregates[productId]!['soldQuantity'] = (_asInt(aggregates[productId]!['soldQuantity']) + quantity);
      aggregates[productId]!['totalSales'] = (_asDouble(aggregates[productId]!['totalSales']) + total);
    }

    final list = aggregates.values.where((entry) => _asInt(entry['soldQuantity']) > 0).toList()
      ..sort((a, b) => _asInt(b['soldQuantity']).compareTo(_asInt(a['soldQuantity'])));
    return list.take(limit).toList();
  }

  static Future<Map<String, dynamic>> getStockOverview({int lowStockThreshold = _defaultLowStockThreshold}) async {
    final products = await DatabaseService().getProducts();
    final categories = <String>{};
    int lowStockCount = 0;
    double inventoryValue = 0.0;

    for (final product in products) {
      final cat = product['category'];
      if (cat != null && cat is String && cat.trim().isNotEmpty) {
        categories.add(cat.trim());
      }
      final qty = _asInt(product['quantity']);
      final price = _asDouble(product['price']);
      inventoryValue += qty * price;
      if (qty <= lowStockThreshold) {
        lowStockCount += 1;
      }
    }

    return {
      'productCount': products.length,
      'categoryCount': categories.length,
      'lowStockCount': lowStockCount,
      'inventoryValue': inventoryValue,
      'threshold': lowStockThreshold,
    };
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static double _asDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }
}
