import 'package:flutter/foundation.dart';

enum CustomerTier {
  standard,
  loyal,
  vip,
}

@immutable
class Customer {
  const Customer({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    this.tier = CustomerTier.standard,
    this.outstandingBalance = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? createdAt;

  final String id;
  final String name;
  final String? phone;
  final String? address;
  final CustomerTier tier;
  final double outstandingBalance;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Customer copyWith({
    String? name,
    String? phone,
    String? address,
    CustomerTier? tier,
    double? outstandingBalance,
    DateTime? updatedAt,
  }) {
    return Customer(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      tier: tier ?? this.tier,
      outstandingBalance: outstandingBalance ?? this.outstandingBalance,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'address': address,
      'tier': tier.name,
      'outstandingBalance': outstandingBalance,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
      tier: CustomerTier.values.firstWhere(
        (tier) => tier.name == json['tier'],
        orElse: () => CustomerTier.standard,
      ),
      outstandingBalance:
          (json['outstandingBalance'] as num?)?.toDouble() ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: (json['updatedAt'] as String?) != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }
}





