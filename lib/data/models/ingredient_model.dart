class DetectedIngredient {
  final String id;
  final String name;
  final String quantity;
  final String category;
  final String freshness;
  final double confidence;
  final bool isUrgent;

  const DetectedIngredient({
    required this.id,
    required this.name,
    this.quantity = 'Vừa đủ',
    this.category = 'Rau củ quả',
    this.freshness = 'Tươi ngon',
    this.confidence = 0.95,
    this.isUrgent = false,
  });

  DetectedIngredient copyWith({
    String? id,
    String? name,
    String? quantity,
    String? category,
    String? freshness,
    double? confidence,
    bool? isUrgent,
  }) => DetectedIngredient(
    id: id ?? this.id,
    name: name ?? this.name,
    quantity: quantity ?? this.quantity,
    category: category ?? this.category,
    freshness: freshness ?? this.freshness,
    confidence: confidence ?? this.confidence,
    isUrgent: isUrgent ?? this.isUrgent,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'quantity': quantity,
    'category': category,
    'freshness': freshness,
    'confidence': confidence,
    'isUrgent': isUrgent,
  };

  factory DetectedIngredient.fromJson(Map<String, dynamic> json) =>
      DetectedIngredient(
        id:
            json['id'] as String? ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        name: json['name'] as String? ?? '',
        quantity: json['quantity'] as String? ?? 'Vừa đủ',
        category: json['category'] as String? ?? 'Rau củ quả',
        freshness: json['freshness'] as String? ?? 'Tươi ngon',
        confidence: (json['confidence'] as num?)?.toDouble() ?? 0.9,
        isUrgent: json['isUrgent'] as bool? ?? false,
      );
}

class IngredientDetectionResult {
  final bool isFoodImage;
  final String message;
  final List<DetectedIngredient> ingredients;

  const IngredientDetectionResult({
    required this.isFoodImage,
    required this.message,
    required this.ingredients,
  });

  factory IngredientDetectionResult.fromJson(Map<String, dynamic> json) {
    final rawList = json['ingredients'] as List<dynamic>? ?? const [];
    var idx = 0;
    return IngredientDetectionResult(
      isFoodImage: json['isFoodImage'] as bool? ?? true,
      message:
          json['message'] as String? ?? 'Đã nhận diện nguyên liệu thành công.',
      ingredients: rawList.map((item) {
        idx++;
        final map = Map<String, dynamic>.from(item as Map);
        map['id'] ??= '${DateTime.now().millisecondsSinceEpoch}_$idx';
        return DetectedIngredient.fromJson(map);
      }).toList(),
    );
  }
}
