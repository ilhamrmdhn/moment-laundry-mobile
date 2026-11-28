class PaymentMethodModel {
  final String id;
  final String name;
  final String category; // 'CASH' or 'NON_CASH'
  final String? description;
  final bool isActive;
  final DateTime? createdAt;

  const PaymentMethodModel({
    required this.id,
    required this.name,
    required this.category,
    this.description,
    this.isActive = true,
    this.createdAt,
  });

  bool get isCash => category.toUpperCase() == 'CASH';
  bool get isNonCash => !isCash;

  String get categoryDisplayName => isCash ? 'Tunai' : 'Non-Tunai';

  factory PaymentMethodModel.fromJson(Map<String, dynamic> json) {
    return PaymentMethodModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? 'Tunai',
      category: json['category'] as String? ?? 'NON_CASH',
      description: json['description'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'description': description,
      'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }

  PaymentMethodModel copyWith({
    String? id,
    String? name,
    String? category,
    String? description,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return PaymentMethodModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

