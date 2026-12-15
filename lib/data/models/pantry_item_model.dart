class PantryItemModel {
  final String id;
  final String name;
  final String quantity;
  final String category;
  final int expiryDaysLeft;
  final bool isManualUrgent;
  final DateTime addedAt;

  const PantryItemModel({
    required this.id,
    required this.name,
    this.quantity = '1 phần',
    this.category = 'Rau củ quả',
    this.expiryDaysLeft = 5,
    this.isManualUrgent = false,
    required this.addedAt,
  });

  bool get isUrgent => isManualUrgent || expiryDaysLeft <= 2;

  PantryItemModel copyWith({
    String? id,
    String? name,
    String? quantity,
    String? category,
    int? expiryDaysLeft,
    bool? isManualUrgent,
    DateTime? addedAt,
  }) => PantryItemModel(
    id: id ?? this.id,
    name: name ?? this.name,
    quantity: quantity ?? this.quantity,
    category: category ?? this.category,
    expiryDaysLeft: expiryDaysLeft ?? this.expiryDaysLeft,
    isManualUrgent: isManualUrgent ?? this.isManualUrgent,
    addedAt: addedAt ?? this.addedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'quantity': quantity,
    'category': category,
    'expiryDaysLeft': expiryDaysLeft,
    'isManualUrgent': isManualUrgent,
    'addedAt': addedAt.toIso8601String(),
  };

  factory PantryItemModel.fromJson(Map<String, dynamic> json) =>
      PantryItemModel(
        id:
            json['id'] as String? ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        name: json['name'] as String? ?? '',
        quantity: json['quantity'] as String? ?? '1 phần',
        category: json['category'] as String? ?? 'Rau củ quả',
        expiryDaysLeft: (json['expiryDaysLeft'] as num?)?.toInt() ?? 5,
        isManualUrgent: json['isManualUrgent'] as bool? ?? false,
        addedAt:
            DateTime.tryParse(json['addedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class ShoppingItemModel {
  final String id;
  final String name;
  final String amount;
  final String fromRecipeTitle;
  final bool isChecked;
  final DateTime addedAt;

  const ShoppingItemModel({
    required this.id,
    required this.name,
    this.amount = 'Vừa đủ',
    this.fromRecipeTitle = '',
    this.isChecked = false,
    required this.addedAt,
  });

  ShoppingItemModel copyWith({
    String? id,
    String? name,
    String? amount,
    String? fromRecipeTitle,
    bool? isChecked,
    DateTime? addedAt,
  }) => ShoppingItemModel(
    id: id ?? this.id,
    name: name ?? this.name,
    amount: amount ?? this.amount,
    fromRecipeTitle: fromRecipeTitle ?? this.fromRecipeTitle,
    isChecked: isChecked ?? this.isChecked,
    addedAt: addedAt ?? this.addedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'amount': amount,
    'fromRecipeTitle': fromRecipeTitle,
    'isChecked': isChecked,
    'addedAt': addedAt.toIso8601String(),
  };

  factory ShoppingItemModel.fromJson(Map<String, dynamic> json) =>
      ShoppingItemModel(
        id:
            json['id'] as String? ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        name: json['name'] as String? ?? '',
        amount: json['amount'] as String? ?? 'Vừa đủ',
        fromRecipeTitle: json['fromRecipeTitle'] as String? ?? '',
        isChecked: json['isChecked'] as bool? ?? false,
        addedAt:
            DateTime.tryParse(json['addedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
