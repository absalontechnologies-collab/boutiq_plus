import 'package:flutter/foundation.dart';

@immutable
class ProductPerformanceStats {
  const ProductPerformanceStats({
    required this.productId,
    required this.averageDailySales,
    required this.daysOfCover,
    required this.rotationCategory,
  });

  final String productId;
  final double averageDailySales;
  final double daysOfCover;
  final String rotationCategory;

  bool get isAtRisk => daysOfCover <= 3;
}

@immutable
class DailyReport {
  const DailyReport({
    required this.totalRevenue,
    required this.salesCount,
    required this.inventoryValue,
    required this.generatedAt,
  });

  final double totalRevenue;
  final int salesCount;
  final double inventoryValue;
  final DateTime generatedAt;
}





