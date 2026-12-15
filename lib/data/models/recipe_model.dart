import '../../core/utils/ingredient_matcher.dart';

class NutritionInfo {
  final int calories;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;

  const NutritionInfo({
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
  });

  Map<String, dynamic> toJson() => {
    'calories': calories,
    'proteinGrams': proteinGrams,
    'carbsGrams': carbsGrams,
    'fatGrams': fatGrams,
  };

  factory NutritionInfo.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const NutritionInfo(
        calories: 380,
        proteinGrams: 22,
        carbsGrams: 35,
        fatGrams: 14,
      );
    }
    return NutritionInfo(
      calories: (json['calories'] as num?)?.toInt() ?? 350,
      proteinGrams: (json['proteinGrams'] as num?)?.toInt() ?? 20,
      carbsGrams: (json['carbsGrams'] as num?)?.toInt() ?? 30,
      fatGrams: (json['fatGrams'] as num?)?.toInt() ?? 12,
    );
  }
}

class RecipeIngredient {
  final String name;
  final String amount;
  final bool isOptional;

  const RecipeIngredient({
    required this.name,
    required this.amount,
    this.isOptional = false,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'amount': amount,
    'isOptional': isOptional,
  };

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) =>
      RecipeIngredient(
        name: json['name'] as String? ?? '',
        amount: json['amount'] as String? ?? 'Vừa đủ',
        isOptional: json['isOptional'] as bool? ?? false,
      );
}

class CookingStep {
  final int stepNumber;
  final String title;
  final String instruction;
  final int? timerMinutes;

  const CookingStep({
    required this.stepNumber,
    required this.title,
    required this.instruction,
    this.timerMinutes,
  });

  Map<String, dynamic> toJson() => {
    'stepNumber': stepNumber,
    'title': title,
    'instruction': instruction,
    'timerMinutes': timerMinutes,
  };

  factory CookingStep.fromJson(Map<String, dynamic> json) {
    final timerVal = (json['timerMinutes'] as num?)?.toInt();
    return CookingStep(
      stepNumber: (json['stepNumber'] as num?)?.toInt() ?? 1,
      title: json['title'] as String? ?? 'Bước thực hiện',
      instruction: json['instruction'] as String? ?? '',
      timerMinutes: (timerVal != null && timerVal > 0) ? timerVal : null,
    );
  }
}

class RecipeModel {
  final String id;
  final String title;
  final String description;
  final String emoji;
  final String mealCategory;
  final List<String> dietTags;
  final int prepTimeMinutes;
  final int cookTimeMinutes;
  final String difficulty;
  final int servings;
  final List<RecipeIngredient> ingredients;
  final List<CookingStep> steps;
  final NutritionInfo nutrition;
  final String chefTip;
  final bool isAiGenerated;
  final int? aiMatchPercent;
  final DateTime createdAt;

  const RecipeModel({
    required this.id,
    required this.title,
    required this.description,
    this.emoji = '🍲',
    this.mealCategory = 'Món mặn',
    this.dietTags = const ['Bình thường'],
    this.prepTimeMinutes = 10,
    this.cookTimeMinutes = 20,
    this.difficulty = 'Dễ',
    this.servings = 2,
    required this.ingredients,
    required this.steps,
    required this.nutrition,
    this.chefTip = 'Nêm nếm lại vừa khẩu vị gia đình trước khi tắt bếp.',
    this.isAiGenerated = false,
    this.aiMatchPercent,
    required this.createdAt,
  });

  int get totalTimeMinutes => prepTimeMinutes + cookTimeMinutes;

  List<String> get ingredientNames => ingredients.map((e) => e.name).toList();

  List<RecipeIngredient> missingIngredients(List<String> availableNames) =>
      ingredients
          .where(
            (ing) =>
                !ing.isOptional &&
                !IngredientMatcher.isAvailable(ing.name, availableNames),
          )
          .toList();

  int computedMatchPercent(List<String> availableNames) {
    if (availableNames.isEmpty && aiMatchPercent != null) {
      return aiMatchPercent!;
    }
    return IngredientMatcher.calculateMatchPercent(
      ingredientNames,
      availableNames,
    );
  }

  RecipeModel copyWith({
    String? id,
    String? title,
    String? description,
    String? emoji,
    String? mealCategory,
    List<String>? dietTags,
    int? prepTimeMinutes,
    int? cookTimeMinutes,
    String? difficulty,
    int? servings,
    List<RecipeIngredient>? ingredients,
    List<CookingStep>? steps,
    NutritionInfo? nutrition,
    String? chefTip,
    bool? isAiGenerated,
    int? aiMatchPercent,
    DateTime? createdAt,
  }) => RecipeModel(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    emoji: emoji ?? this.emoji,
    mealCategory: mealCategory ?? this.mealCategory,
    dietTags: dietTags ?? this.dietTags,
    prepTimeMinutes: prepTimeMinutes ?? this.prepTimeMinutes,
    cookTimeMinutes: cookTimeMinutes ?? this.cookTimeMinutes,
    difficulty: difficulty ?? this.difficulty,
    servings: servings ?? this.servings,
    ingredients: ingredients ?? this.ingredients,
    steps: steps ?? this.steps,
    nutrition: nutrition ?? this.nutrition,
    chefTip: chefTip ?? this.chefTip,
    isAiGenerated: isAiGenerated ?? this.isAiGenerated,
    aiMatchPercent: aiMatchPercent ?? this.aiMatchPercent,
    createdAt: createdAt ?? this.createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'emoji': emoji,
    'mealCategory': mealCategory,
    'dietTags': dietTags,
    'prepTimeMinutes': prepTimeMinutes,
    'cookTimeMinutes': cookTimeMinutes,
    'difficulty': difficulty,
    'servings': servings,
    'ingredients': ingredients.map((e) => e.toJson()).toList(),
    'steps': steps.map((e) => e.toJson()).toList(),
    'nutrition': nutrition.toJson(),
    'chefTip': chefTip,
    'isAiGenerated': isAiGenerated,
    'aiMatchPercent': aiMatchPercent,
    'createdAt': createdAt.toIso8601String(),
  };

  static String _sanitizeEmoji(Object? raw) {
    final value = (raw as String? ?? '').trim();
    if (value.isEmpty) return '🍲';
    final hasValidEmoji = value.runes.any((r) => r >= 0x2600);
    return hasValidEmoji ? value : '🍲';
  }

  factory RecipeModel.fromJson(Map<String, dynamic> json) {
    final rawIngredients = json['ingredients'] as List<dynamic>? ?? const [];
    final rawSteps = json['steps'] as List<dynamic>? ?? const [];

    return RecipeModel(
      id:
          json['id'] as String? ??
          'recipe_${DateTime.now().microsecondsSinceEpoch}',
      title: json['title'] as String? ?? 'Món ngon gợi ý',
      description: json['description'] as String? ?? '',
      emoji: _sanitizeEmoji(json['emoji']),
      mealCategory: json['mealCategory'] as String? ?? 'Món mặn',
      dietTags:
          (json['dietTags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const ['Bình thường'],
      prepTimeMinutes: (json['prepTimeMinutes'] as num?)?.toInt() ?? 10,
      cookTimeMinutes: (json['cookTimeMinutes'] as num?)?.toInt() ?? 20,
      difficulty: json['difficulty'] as String? ?? 'Dễ',
      servings: (json['servings'] as num?)?.toInt() ?? 2,
      ingredients: rawIngredients
          .map(
            (e) =>
                RecipeIngredient.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      steps: rawSteps
          .map((e) => CookingStep.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      nutrition: NutritionInfo.fromJson(
        json['nutrition'] != null
            ? Map<String, dynamic>.from(json['nutrition'] as Map)
            : null,
      ),
      chefTip:
          json['chefTip'] as String? ??
          'Thưởng thức khi món ăn còn nóng để giữ trọn hương vị.',
      isAiGenerated: json['isAiGenerated'] as bool? ?? false,
      aiMatchPercent: (json['aiMatchPercent'] as num?)?.toInt(),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
