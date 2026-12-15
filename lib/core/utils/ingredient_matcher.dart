import '../constants/app_constants.dart';

class IngredientMatcher {
  IngredientMatcher._();

  static const _diacriticGroups = <String, String>{
    'àáạảãâầấậẩẫăằắặẳẵ': 'a',
    'èéẹẻẽêềếệểễ': 'e',
    'ìíịỉĩ': 'i',
    'òóọỏõôồốộổỗơờớợởỡ': 'o',
    'ùúụủũưừứựửữ': 'u',
    'ỳýỵỷỹ': 'y',
    'đ': 'd',
  };

  static final RegExp _tokenSeparator = RegExp(r'[\s,.;:!?()/\\•\-+]+');

  static String normalize(String input) => input.trim().toLowerCase();

  static String stripDiacritics(String input) {
    var result = normalize(input);
    for (final entry in _diacriticGroups.entries) {
      for (var i = 0; i < entry.key.length; i++) {
        result = result.replaceAll(entry.key[i], entry.value);
      }
    }
    return result;
  }

  static bool matchesSearchQuery(String text, String rawQuery) {
    final normQuery = normalize(rawQuery);
    if (normQuery.isEmpty) return true;

    final hasDiacritics = stripDiacritics(normQuery) != normQuery;
    final queryForMatch = hasDiacritics
        ? normQuery
        : stripDiacritics(normQuery);
    final textForMatch = hasDiacritics
        ? normalize(text)
        : stripDiacritics(text);

    final queryTokens = queryForMatch
        .split(_tokenSeparator)
        .where((t) => t.isNotEmpty)
        .toList();
    if (queryTokens.isEmpty) return true;

    final textTokens = textForMatch
        .split(_tokenSeparator)
        .where((t) => t.isNotEmpty)
        .toList();
    if (textTokens.isEmpty) return false;

    return queryTokens.every((qt) {
      if (qt.length <= 3) {
        return textTokens.any((tt) => tt == qt);
      }
      return textTokens.any((tt) => tt.startsWith(qt));
    });
  }

  static bool isBasicStaple(String ingredientName) {
    final norm = normalize(ingredientName);
    return AppConstants.basicPantryStaples.any(
      (staple) => norm == staple || norm.contains(staple),
    );
  }

  static bool isAvailable(
    String recipeIngredient,
    List<String> availableIngredientNames,
  ) {
    if (isBasicStaple(recipeIngredient)) return true;
    final target = normalize(recipeIngredient);
    if (target.isEmpty) return false;

    return availableIngredientNames.any((raw) {
      final candidate = normalize(raw);
      return candidate.isNotEmpty &&
          (target == candidate ||
              target.contains(candidate) ||
              candidate.contains(target));
    });
  }

  static int calculateMatchPercent(
    List<String> recipeIngredients,
    List<String> availableIngredientNames,
  ) {
    if (recipeIngredients.isEmpty) return 100;
    final nonStaples = recipeIngredients
        .where((item) => !isBasicStaple(item))
        .toList();
    if (nonStaples.isEmpty) return 100;
    if (availableIngredientNames.isEmpty) return 0;

    final matched = nonStaples
        .where((item) => isAvailable(item, availableIngredientNames))
        .length;
    return ((matched / nonStaples.length) * 100).round().clamp(0, 100);
  }
}
