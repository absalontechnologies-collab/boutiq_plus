import 'package:flutter/foundation.dart';

enum ProductTag {
  flagship,
  lossLeader,
  slowMover,
}

@immutable
class Product {
  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.costPrice,
    required this.sellingPrice,
    required this.alertThreshold,
    this.description,
    Set<ProductTag> tags = const <ProductTag>{},
    this.availableQuantity = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        tags = Set.unmodifiable(tags),
        updatedAt = updatedAt ?? createdAt;

  final String id;
  final String name;
  final String category;
  final String unit;
  final double costPrice;
  final double sellingPrice;
  final int alertThreshold;
  final String? description;
  final Set<ProductTag> tags;
  final int availableQuantity;
  final DateTime createdAt;
  final DateTime? updatedAt;

  bool get isUnderThreshold => availableQuantity <= alertThreshold;

  Product copyWith({
    String? name,
    String? category,
    String? unit,
    double? costPrice,
    double? sellingPrice,
    int? alertThreshold,
    String? description,
    Set<ProductTag>? tags,
    int? availableQuantity,
    DateTime? createdAtOverride,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      unit: unit ?? this.unit,
      costPrice: costPrice ?? this.costPrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      alertThreshold: alertThreshold ?? this.alertThreshold,
      description: description ?? this.description,
      tags: tags ?? this.tags,
      availableQuantity: availableQuantity ?? this.availableQuantity,
      createdAt: createdAtOverride ?? createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'unit': unit,
      'costPrice': costPrice,
      'sellingPrice': sellingPrice,
      'alertThreshold': alertThreshold,
      'description': description,
      'tags': tags.map((tag) => tag.name).toList(),
      'availableQuantity': availableQuantity,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      unit: json['unit'] as String,
      costPrice: (json['costPrice'] as num).toDouble(),
      sellingPrice: (json['sellingPrice'] as num).toDouble(),
      alertThreshold: json['alertThreshold'] as int,
      description: json['description'] as String?,
      tags: (json['tags'] as List<dynamic>? ?? const [])
          .map((raw) => ProductTag.values.firstWhere(
                (tag) => tag.name == raw,
                orElse: () => ProductTag.flagship,
              ))
          .toSet(),
      availableQuantity: json['availableQuantity'] as int? ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: (json['updatedAt'] as String?) != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }
}

