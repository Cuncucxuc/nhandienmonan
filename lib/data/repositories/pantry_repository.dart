import '../../core/config/app_config.dart';
import '../models/pantry_item_model.dart';
import '../services/firebase_service.dart';
import '../services/local_storage_service.dart';

class PantryRepository {
  final FirebaseService _firebaseService;
  final LocalStorageService _localStorageService;

  PantryRepository({
    required FirebaseService firebaseService,
    required LocalStorageService localStorageService,
  }) : _firebaseService = firebaseService,
       _localStorageService = localStorageService;

  Future<List<PantryItemModel>> getPantryItems(String uid) async {
    if (AppConfig.canSyncUser(uid)) {
      try {
        final remote = await _firebaseService.fetchPantry(uid);
        if (remote.isNotEmpty) {
          await _localStorageService.savePantryItems(uid, remote);
          return remote;
        }
      } catch (_) {}
    }
    return _localStorageService.getPantryItems(uid);
  }

  Future<void> savePantryItems(String uid, List<PantryItemModel> items) =>
      _localStorageService.savePantryItems(uid, items);

  Future<void> upsertPantryItem(
    String uid,
    PantryItemModel item,
    List<PantryItemModel> allItems,
  ) async {
    await _localStorageService.savePantryItems(uid, allItems);
    if (AppConfig.canSyncUser(uid)) {
      try {
        await _firebaseService.upsertPantryItem(uid, item);
      } catch (_) {}
    }
  }

  Future<void> deletePantryItem(
    String uid,
    String itemId,
    List<PantryItemModel> remainingItems,
  ) async {
    await _localStorageService.savePantryItems(uid, remainingItems);
    if (AppConfig.canSyncUser(uid)) {
      try {
        await _firebaseService.deletePantryItem(uid, itemId);
      } catch (_) {}
    }
  }

  Future<List<ShoppingItemModel>> getShoppingList(String uid) async {
    if (AppConfig.canSyncUser(uid)) {
      try {
        final remote = await _firebaseService.fetchShoppingList(uid);
        await _localStorageService.saveShoppingItems(uid, remote);
        return remote;
      } catch (_) {}
    }
    return _localStorageService.getShoppingItems(uid);
  }

  Future<void> upsertShoppingItem(
    String uid,
    ShoppingItemModel item,
    List<ShoppingItemModel> allItems,
  ) async {
    await _localStorageService.saveShoppingItems(uid, allItems);
    if (AppConfig.canSyncUser(uid)) {
      try {
        await _firebaseService.upsertShoppingItem(uid, item);
      } catch (_) {}
    }
  }

  Future<void> saveAllShoppingItems(
    String uid,
    List<ShoppingItemModel> items,
  ) => _localStorageService.saveShoppingItems(uid, items);

  Future<void> deleteShoppingItem(
    String uid,
    String itemId,
    List<ShoppingItemModel> remaining,
  ) async {
    await _localStorageService.saveShoppingItems(uid, remaining);
    if (AppConfig.canSyncUser(uid)) {
      try {
        await _firebaseService.deleteShoppingItem(uid, itemId);
      } catch (_) {}
    }
  }
}
