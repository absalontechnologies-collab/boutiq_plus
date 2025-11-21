import 'package:flutter/foundation.dart';

@immutable
class StockEntry {
  const StockEntry({
    required this.id,
    required this.productId,
    required this.quantity,
    required this.costPrice,
    required this.receivedAt,
    this.supplierName,
    this.batchNumber,
    this.expirationDate,
    this.notes,
  });

  final String id;
  final String productId;
  final int quantity;
  final double costPrice;
  final DateTime receivedAt;
  final String? supplierName;
  final String? batchNumber;
  final DateTime? expirationDate;
  final String? notes;

  bool get isExpired =>
      expirationDate != null && expirationDate!.isBefore(DateTime.now());

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'quantity': quantity,
      'costPrice': costPrice,
      'receivedAt': receivedAt.toIso8601String(),
      'supplierName': supplierName,
      'batchNumber': batchNumber,
      'expirationDate': expirationDate?.toIso8601String(),
      'notes': notes,
    };
  }

  factory StockEntry.fromJson(Map<String, dynamic> json) {
    return StockEntry(
      id: json['id'] as String,
      productId: json['productId'] as String,
      quantity: json['quantity'] as int,
      costPrice: (json['costPrice'] as num).toDouble(),
      receivedAt: DateTime.parse(json['receivedAt'] as String),
      supplierName: json['supplierName'] as String?,
      batchNumber: json['batchNumber'] as String?,
      expirationDate: (json['expirationDate'] as String?) != null
          ? DateTime.parse(json['expirationDate'] as String)
          : null,
      notes: json['notes'] as String?,
    );
  }
}





