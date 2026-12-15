import '../../core/config/app_config.dart';
import '../models/recipe_model.dart';
import '../services/firebase_service.dart';
import '../services/local_storage_service.dart';

class RecipeRepository {
  final FirebaseService _firebaseService;
  final LocalStorageService _localStorageService;

  RecipeRepository({
    required FirebaseService firebaseService,
    required LocalStorageService localStorageService,
  }) : _firebaseService = firebaseService,
       _localStorageService = localStorageService;

  Future<List<RecipeModel>> getAllRecipes() async {
    if (AppConfig.isFirebaseInitialized) {
      try {
        final remote = await _firebaseService.fetchSystemRecipes();
        await _localStorageService.saveRecipes(remote);
        return remote;
      } catch (_) {}
    }
    return _localStorageService.getRecipes();
  }

  Future<List<RecipeModel>> getFavorites(String uid) async {
    if (AppConfig.canSyncUser(uid)) {
      try {
        final remote = await _firebaseService.fetchFavorites(uid);
        await _localStorageService.saveFavorites(uid, remote);
        return remote;
      } catch (_) {}
    }
    return _localStorageService.getFavorites(uid);
  }

  Future<List<RecipeModel>> toggleFavorite({
    required String uid,
    required RecipeModel recipe,
    required List<RecipeModel> currentFavorites,
  }) async {
    final exists = currentFavorites.any((item) => item.id == recipe.id);
    final updated = List<RecipeModel>.from(currentFavorites);
    if (exists) {
      updated.removeWhere((item) => item.id == recipe.id);
    } else {
      updated.insert(0, recipe);
    }

    await _localStorageService.saveFavorites(uid, updated);
    if (AppConfig.canSyncUser(uid)) {
      try {
        await _firebaseService.setFavorite(uid, recipe, !exists);
      } catch (_) {}
    }
    return updated;
  }
}
