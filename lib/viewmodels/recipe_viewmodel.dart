import 'package:flutter/foundation.dart';

import '../core/utils/ingredient_matcher.dart';
import '../data/models/recipe_model.dart';
import '../data/models/user_model.dart';
import '../data/repositories/ai_chef_repository.dart';
import '../data/repositories/recipe_repository.dart';

class RecipeViewModel extends ChangeNotifier {
  final RecipeRepository _recipeRepository;
  final AiChefRepository _aiChefRepository;

  RecipeViewModel({
    required RecipeRepository recipeRepository,
    required AiChefRepository aiChefRepository,
  }) : _recipeRepository = recipeRepository,
       _aiChefRepository = aiChefRepository;

  List<RecipeModel> _allRecipes = [];
  List<RecipeModel> _favorites = [];
  String _searchQuery = '';
  String _selectedCategory = 'Tất cả';
  int? _maxMinutesFilter;
  bool _onlyMatchUserDiet = false;
  bool _isLoading = false;
  bool _isAskingChef = false;

  final Map<String, List<RecipeModel>> _aiSearchCache = {};
  List<RecipeModel> _aiSearchRecipes = [];
  String _aiSearchQuery = '';
  bool _isSearchingAi = false;
  String? _aiSearchError;
  int _aiSearchRequestId = 0;

  List<RecipeModel> get allRecipes => _allRecipes;
  List<RecipeModel> get favorites => _favorites;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  int? get maxMinutesFilter => _maxMinutesFilter;
  bool get onlyMatchUserDiet => _onlyMatchUserDiet;
  bool get isLoading => _isLoading;
  bool get isAskingChef => _isAskingChef;

  List<RecipeModel> get aiSearchRecipes => _aiSearchRecipes;
  String get aiSearchQuery => _aiSearchQuery;
  bool get isSearchingAi => _isSearchingAi;
  String? get aiSearchError => _aiSearchError;
  bool get hasAiResultsForCurrentQuery =>
      _searchQuery.trim().isNotEmpty &&
      IngredientMatcher.normalize(_aiSearchQuery) ==
          IngredientMatcher.normalize(_searchQuery) &&
      _aiSearchRecipes.isNotEmpty;

  Future<void> loadForUser(String uid) async {
    _isLoading = true;
    notifyListeners();
    try {
      _allRecipes = await _recipeRepository.getAllRecipes();
      _favorites = await _recipeRepository.getFavorites(uid);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    final norm = IngredientMatcher.normalize(query);
    if (norm.isEmpty) {
      _aiSearchRequestId++;
      _aiSearchRecipes = [];
      _aiSearchQuery = '';
      _aiSearchError = null;
      _isSearchingAi = false;
    } else if (IngredientMatcher.normalize(_aiSearchQuery) != norm) {
      _aiSearchRecipes = [];
      _aiSearchError = null;
      _isSearchingAi = false;
    }
    notifyListeners();
  }

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setMaxMinutesFilter(int? minutes) {
    _maxMinutesFilter = minutes;
    notifyListeners();
  }

  void setOnlyMatchUserDiet(bool value) {
    _onlyMatchUserDiet = value;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = 'Tất cả';
    _maxMinutesFilter = null;
    _onlyMatchUserDiet = false;
    _aiSearchRequestId++;
    _aiSearchRecipes = [];
    _aiSearchQuery = '';
    _aiSearchError = null;
    _isSearchingAi = false;
    notifyListeners();
  }

  bool isFavorite(String recipeId) =>
      _favorites.any((item) => item.id == recipeId);

  Future<bool> toggleFavorite(String uid, RecipeModel recipe) async {
    final wasFav = isFavorite(recipe.id);
    _favorites = await _recipeRepository.toggleFavorite(
      uid: uid,
      recipe: recipe,
      currentFavorites: _favorites,
    );
    notifyListeners();
    return !wasFav;
  }

  List<RecipeModel> getFilteredRecipes({
    required UserPreferences preferences,
    required List<String> pantryIngredientNames,
  }) {
    final q = _searchQuery.trim();

    final list = _allRecipes.where((recipe) {
      if (_selectedCategory != 'Tất cả' &&
          recipe.mealCategory != _selectedCategory &&
          !recipe.dietTags.contains(_selectedCategory)) {
        return false;
      }
      if (_maxMinutesFilter != null &&
          recipe.totalTimeMinutes > _maxMinutesFilter!) {
        return false;
      }
      if (_onlyMatchUserDiet &&
          preferences.hasCustomDiet &&
          !preferences.dietTypes.any(recipe.dietTags.contains)) {
        return false;
      }
      if (q.isNotEmpty) {
        final matched =
            IngredientMatcher.matchesSearchQuery(recipe.title, q) ||
            recipe.ingredients.any(
              (ing) => IngredientMatcher.matchesSearchQuery(ing.name, q),
            ) ||
            IngredientMatcher.matchesSearchQuery(recipe.mealCategory, q) ||
            recipe.dietTags.any(
              (tag) => IngredientMatcher.matchesSearchQuery(tag, q),
            );
        if (!matched) return false;
      }
      return true;
    }).toList();

    if (pantryIngredientNames.isNotEmpty) {
      list.sort(
        (a, b) => b
            .computedMatchPercent(pantryIngredientNames)
            .compareTo(a.computedMatchPercent(pantryIngredientNames)),
      );
    }

    return list;
  }

  Future<void> suggestRecipesForQuery({
    required String query,
    required UserPreferences preferences,
    required List<String> pantryIngredientNames,
    bool forceRefresh = false,
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return;

    final cacheKey =
        '${IngredientMatcher.normalize(trimmed)}|${preferences.dietType}|${preferences.servings}';
    if (!forceRefresh && _aiSearchCache.containsKey(cacheKey)) {
      _aiSearchQuery = trimmed;
      _aiSearchRecipes = _aiSearchCache[cacheKey]!;
      _aiSearchError = null;
      _isSearchingAi = false;
      notifyListeners();
      return;
    }

    final reqId = ++_aiSearchRequestId;
    _aiSearchQuery = trimmed;
    _isSearchingAi = true;
    _aiSearchError = null;
    notifyListeners();

    try {
      final results = await _aiChefRepository.suggestRecipesByKeyword(
        query: trimmed,
        preferences: preferences,
        pantryItems: pantryIngredientNames,
      );
      if (reqId != _aiSearchRequestId) return;
      _aiSearchCache[cacheKey] = results;
      _aiSearchRecipes = results;
    } catch (e) {
      if (reqId != _aiSearchRequestId) return;
      _aiSearchError = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (reqId == _aiSearchRequestId) {
        _isSearchingAi = false;
        notifyListeners();
      }
    }
  }

  Future<String> askChef({
    required RecipeModel recipe,
    required String question,
    required UserPreferences preferences,
  }) async {
    _isAskingChef = true;
    notifyListeners();
    try {
      return await _aiChefRepository.askChef(
        recipe: recipe,
        question: question,
        preferences: preferences,
      );
    } finally {
      _isAskingChef = false;
      notifyListeners();
    }
  }
}
