import 'package:flutter/foundation.dart';

import '../models/analytics.dart';
import '../models/product.dart';
import '../models/sale.dart';
import 'database_service.dart';

/// Service orchestration entre les flux stock → produit → vente → client.
class BusinessFlowService {
  const BusinessFlowService({this.lowStockThreshold = 5});

  final int lowStockThreshold;

  Future<List<Product>> fetchProducts() async {
    final raw = await DatabaseService().getProducts();
    return raw
        .map(
          (row) => Product(
            id: row['id'].toString(),
            name: row['name'] as String? ?? 'Produit',
            category: (row['category'] as String?) ?? 'Divers',
            unit: 'pièce',
            costPrice: (row['price'] as num?)?.toDouble() ?? 0,
            sellingPrice: (row['price'] as num?)?.toDouble() ?? 0,
            alertThreshold: lowStockThreshold,
            availableQuantity: row['quantity'] as int? ?? 0,
          ),
        )
        .toList();
  }

  Future<void> recordSale(Sale sale) async {
    for (final line in sale.lines) {
      await DatabaseService.addSale(
        int.parse(line.productId),
        line.quantity,
        line.unitPrice,
        sale.customerId != null ? int.tryParse(sale.customerId!) : null,
        sale.occurredAt.toIso8601String(),
      );
    }
  }

  Future<DailyReport> loadDailyReport() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).toIso8601String();
    final end =
        DateTime(now.year, now.month, now.day, 23, 59, 59).toIso8601String();

    final totalRevenue =
        await DatabaseService.getTotalSalesByPeriod(start, end);
    final sales = await DatabaseService.getSalesByDateRange(start, end);
    final overview =
        await DatabaseService.getStockOverview(lowStockThreshold: lowStockThreshold);

    return DailyReport(
      totalRevenue: totalRevenue,
      salesCount: sales.length,
      inventoryValue:
          (overview['inventoryValue'] as num?)?.toDouble() ?? 0,
      generatedAt: now,
    );
  }

  Future<List<Product>> loadLowStockProducts() async {
    final raw = await DatabaseService.getLowStockProducts(
      threshold: lowStockThreshold,
      limit: 10,
    );
    return raw
        .map(
          (row) => Product(
            id: row['id'].toString(),
            name: row['name'] as String? ?? 'Produit',
            category: (row['category'] as String?) ?? 'Divers',
            unit: 'pièce',
            costPrice: (row['price'] as num?)?.toDouble() ?? 0,
            sellingPrice: (row['price'] as num?)?.toDouble() ?? 0,
            alertThreshold: lowStockThreshold,
            availableQuantity: row['quantity'] as int? ?? 0,
          ),
        )
        .toList();
  }
}





