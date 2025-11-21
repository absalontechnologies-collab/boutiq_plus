import 'package:flutter/foundation.dart';

enum PaymentMethod {
  cash,
  mobileMoney,
  credit,
}

@immutable
class SaleLine {
  const SaleLine({
    required this.productId,
    required this.quantity,
    required this.unitPrice,
    this.productName,
  });

  final String productId;
  final int quantity;
  final double unitPrice;
  final String? productName;

  double get total => unitPrice * quantity;

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'productName': productName,
    };
  }

  factory SaleLine.fromJson(Map<String, dynamic> json) {
    return SaleLine(
      productId: json['productId'] as String,
      quantity: json['quantity'] as int,
      unitPrice: (json['unitPrice'] as num).toDouble(),
      productName: json['productName'] as String?,
    );
  }
}

@immutable
class Sale {
  const Sale({
    required this.id,
    required this.lines,
    required this.paymentMethod,
    required this.occurredAt,
    this.customerId,
    this.customerName,
    this.discount = 0,
    this.notes,
  }) : assert(lines.length > 0, 'A sale must have at least one line');

  final String id;
  final List<SaleLine> lines;
  final PaymentMethod paymentMethod;
  final DateTime occurredAt;
  final String? customerId;
  final String? customerName;
  final double discount;
  final String? notes;

  double get totalBeforeDiscount =>
      lines.fold(0, (sum, line) => sum + line.total);

  double get total => (totalBeforeDiscount - discount).clamp(0, double.infinity);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lines': lines.map((line) => line.toJson()).toList(),
      'paymentMethod': paymentMethod.name,
      'occurredAt': occurredAt.toIso8601String(),
      'customerId': customerId,
      'customerName': customerName,
      'discount': discount,
      'notes': notes,
    };
  }

  factory Sale.fromJson(Map<String, dynamic> json) {
    return Sale(
      id: json['id'] as String,
      lines: (json['lines'] as List<dynamic>)
          .map((raw) => SaleLine.fromJson(raw as Map<String, dynamic>))
          .toList(),
      paymentMethod: PaymentMethod.values.firstWhere(
        (method) => method.name == json['paymentMethod'],
        orElse: () => PaymentMethod.cash,
      ),
      occurredAt: DateTime.parse(json['occurredAt'] as String),
      customerId: json['customerId'] as String?,
      customerName: json['customerName'] as String?,
      discount: (json['discount'] as num?)?.toDouble() ?? 0,
      notes: json['notes'] as String?,
    );
  }
}





