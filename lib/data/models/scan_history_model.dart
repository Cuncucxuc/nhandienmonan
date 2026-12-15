import 'ingredient_model.dart';
import 'recipe_model.dart';

class ScanSessionModel {
  final String id;
  final String userId;
  final String sourceLabel;
  final String appliedDiet;
  final List<DetectedIngredient> confirmedIngredients;
  final List<RecipeModel> generatedRecipes;
  final DateTime createdAt;

  const ScanSessionModel({
    required this.id,
    required this.userId,
    required this.sourceLabel,
    required this.appliedDiet,
    required this.confirmedIngredients,
    required this.generatedRecipes,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'userId': userId,
    'sourceLabel': sourceLabel,
    'appliedDiet': appliedDiet,
    'confirmedIngredients': confirmedIngredients
        .map((e) => e.toJson())
        .toList(),
    'generatedRecipes': generatedRecipes.map((e) => e.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
  };

  factory ScanSessionModel.fromJson(Map<String, dynamic> json) {
    final rawIng = json['confirmedIngredients'] as List<dynamic>? ?? const [];
    final rawRec = json['generatedRecipes'] as List<dynamic>? ?? const [];
    return ScanSessionModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      sourceLabel: json['sourceLabel'] as String? ?? 'Quét ảnh thực phẩm',
      appliedDiet: json['appliedDiet'] as String? ?? 'Bình thường',
      confirmedIngredients: rawIng
          .map(
            (e) => DetectedIngredient.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList(),
      generatedRecipes: rawRec
          .map((e) => RecipeModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
