import 'package:flutter/foundation.dart';

import '../core/utils/ingredient_matcher.dart';
import '../data/models/ingredient_model.dart';
import '../data/models/pantry_item_model.dart';
import '../data/models/recipe_model.dart';
import '../data/repositories/pantry_repository.dart';

class PantryViewModel extends ChangeNotifier {
  final PantryRepository _pantryRepository;

  PantryViewModel({required PantryRepository pantryRepository})
    : _pantryRepository = pantryRepository;

  List<PantryItemModel> _pantryItems = [];
  List<ShoppingItemModel> _shoppingItems = [];
  bool _isLoading = false;

  List<PantryItemModel> get pantryItems => _pantryItems;
  List<ShoppingItemModel> get shoppingItems => _shoppingItems;
  bool get isLoading => _isLoading;

  List<String> get pantryIngredientNames =>
      _pantryItems.map((e) => e.name).toList();

  List<PantryItemModel> get urgentItems =>
      _pantryItems.where((e) => e.isUrgent).toList();

  List<String> get urgentIngredientNames =>
      urgentItems.map((e) => e.name).toList();

  int get pendingShoppingCount =>
      _shoppingItems.where((e) => !e.isChecked).length;

  Future<void> loadForUser(String uid) async {
    _isLoading = true;
    notifyListeners();
    try {
      _pantryItems = await _pantryRepository.getPantryItems(uid);
      _shoppingItems = await _pantryRepository.getShoppingList(uid);
      _sortPantry();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _sortPantry() {
    _pantryItems.sort((a, b) {
      if (a.isUrgent != b.isUrgent) return a.isUrgent ? -1 : 1;
      return a.expiryDaysLeft.compareTo(b.expiryDaysLeft);
    });
  }

  Future<void> addPantryItem({
    required String uid,
    required String name,
    required String quantity,
    required String category,
    required int expiryDaysLeft,
    bool isManualUrgent = false,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    final item = PantryItemModel(
      id: 'pantry_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
      quantity: quantity.trim().isEmpty ? '1 phần' : quantity.trim(),
      category: category,
      expiryDaysLeft: expiryDaysLeft,
      isManualUrgent: isManualUrgent,
      addedAt: DateTime.now(),
    );

    _pantryItems = [item, ..._pantryItems];
    _sortPantry();
    notifyListeners();
    await _pantryRepository.upsertPantryItem(uid, item, _pantryItems);
  }

  Future<int> saveDetectedToPantry(
    String uid,
    List<DetectedIngredient> detected,
  ) async {
    var addedCount = 0;
    final existingNames = pantryIngredientNames;

    for (final ing in detected) {
      if (IngredientMatcher.isAvailable(ing.name, existingNames)) continue;
      final newItem = PantryItemModel(
        id: 'pantry_${DateTime.now().microsecondsSinceEpoch}_$addedCount',
        name: ing.name,
        quantity: ing.quantity,
        category: ing.category,
        expiryDaysLeft: ing.isUrgent ? 2 : 5,
        isManualUrgent: ing.isUrgent,
        addedAt: DateTime.now(),
      );
      _pantryItems.insert(0, newItem);
      existingNames.add(ing.name);
      addedCount++;
    }

    if (addedCount > 0) {
      _sortPantry();
      notifyListeners();
      await _pantryRepository.savePantryItems(uid, _pantryItems);
    }
    return addedCount;
  }

  Future<void> toggleUrgent(String uid, String itemId) async {
    final idx = _pantryItems.indexWhere((e) => e.id == itemId);
    if (idx < 0) return;
    final current = _pantryItems[idx];
    final nextUrgent = !current.isUrgent;
    final updated = current.copyWith(
      isManualUrgent: nextUrgent,
      expiryDaysLeft: nextUrgent
          ? (current.expiryDaysLeft > 2 ? 2 : current.expiryDaysLeft)
          : (current.expiryDaysLeft <= 2 ? 5 : current.expiryDaysLeft),
    );
    _pantryItems[idx] = updated;
    _sortPantry();
    notifyListeners();
    await _pantryRepository.upsertPantryItem(uid, updated, _pantryItems);
  }

  Future<void> deletePantryItem(String uid, String itemId) async {
    _pantryItems = _pantryItems.where((e) => e.id != itemId).toList();
    notifyListeners();
    await _pantryRepository.deletePantryItem(uid, itemId, _pantryItems);
  }

  Future<void> addShoppingItem({
    required String uid,
    required String name,
    String amount = 'Vừa đủ',
    String fromRecipeTitle = '',
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    final item = ShoppingItemModel(
      id: 'shop_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
      amount: amount.trim().isEmpty ? 'Vừa đủ' : amount.trim(),
      fromRecipeTitle: fromRecipeTitle,
      addedAt: DateTime.now(),
    );

    _shoppingItems = [item, ..._shoppingItems];
    notifyListeners();
    await _pantryRepository.upsertShoppingItem(uid, item, _shoppingItems);
  }

  Future<int> addMissingIngredientsFromRecipe({
    required String uid,
    required RecipeModel recipe,
    List<String> extraAvailableNames = const [],
  }) async {
    final missing = recipe.missingIngredients([
      ...pantryIngredientNames,
      ...extraAvailableNames,
    ]);
    final existingShopNames = _shoppingItems.map((e) => e.name).toList();

    var added = 0;
    for (final ing in missing) {
      if (IngredientMatcher.isAvailable(ing.name, existingShopNames)) continue;
      _shoppingItems.insert(
        0,
        ShoppingItemModel(
          id: 'shop_${DateTime.now().microsecondsSinceEpoch}_$added',
          name: ing.name,
          amount: ing.amount,
          fromRecipeTitle: recipe.title,
          addedAt: DateTime.now(),
        ),
      );
      existingShopNames.add(ing.name);
      added++;
    }

    if (added > 0) {
      notifyListeners();
      await _pantryRepository.saveAllShoppingItems(uid, _shoppingItems);
    }
    return added;
  }

  Future<void> toggleShoppingChecked(String uid, String itemId) async {
    final idx = _shoppingItems.indexWhere((e) => e.id == itemId);
    if (idx < 0) return;
    final updated = _shoppingItems[idx].copyWith(
      isChecked: !_shoppingItems[idx].isChecked,
    );
    _shoppingItems[idx] = updated;
    notifyListeners();
    await _pantryRepository.upsertShoppingItem(uid, updated, _shoppingItems);
  }

  Future<void> deleteShoppingItem(String uid, String itemId) async {
    _shoppingItems = _shoppingItems.where((e) => e.id != itemId).toList();
    notifyListeners();
    await _pantryRepository.deleteShoppingItem(uid, itemId, _shoppingItems);
  }

  Future<void> clearCheckedShoppingItems(String uid) async {
    _shoppingItems = _shoppingItems.where((e) => !e.isChecked).toList();
    notifyListeners();
    await _pantryRepository.saveAllShoppingItems(uid, _shoppingItems);
  }
}
