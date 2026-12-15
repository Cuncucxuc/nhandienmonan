import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/pantry_item_model.dart';
import '../models/recipe_model.dart';
import '../models/scan_history_model.dart';
import '../models/user_model.dart';
import 'seed_data_service.dart';

class FirebaseService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _userSub(String uid, String name) =>
      _db.collection('users').doc(uid).collection(name);

  Future<UserModel> _loadOrCreateUser(
    String uid,
    String email,
    String? displayName,
  ) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return UserModel.fromJson(doc.data()!);
    }
    final user = UserModel(
      uid: uid,
      email: email.trim(),
      displayName: (displayName != null && displayName.trim().isNotEmpty)
          ? displayName.trim()
          : 'Người dùng',
      role: 'user',
      createdAt: DateTime.now(),
    );
    await saveUserProfile(user);
    return user;
  }

  Future<UserModel?> getCurrentFirebaseUser() async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) return null;
    return _loadOrCreateUser(
      fbUser.uid,
      fbUser.email ?? '',
      fbUser.displayName,
    );
  }

  Future<UserModel> signInWithEmail(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _loadOrCreateUser(
      credential.user!.uid,
      email,
      credential.user?.displayName,
    );
  }

  Future<UserModel> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.updateDisplayName(displayName.trim());
    final userModel = UserModel(
      uid: credential.user!.uid,
      email: email.trim(),
      displayName: displayName.trim(),
      role: 'user',
      hasCompletedOnboarding: false,
      createdAt: DateTime.now(),
    );
    await saveUserProfile(userModel);
    return userModel;
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();

  Future<void> saveUserProfile(UserModel user) =>
      _db.collection('users').doc(user.uid).set(user.toJson());

  Future<List<RecipeModel>> fetchSystemRecipes() async {
    final snap = await _db.collection('recipes').get();
    if (snap.docs.isEmpty) {
      final seeded = SeedDataService.initialRecipes();
      final batch = _db.batch();
      for (final recipe in seeded) {
        batch.set(_db.collection('recipes').doc(recipe.id), recipe.toJson());
      }
      await batch.commit();
      return seeded;
    }
    final list = snap.docs.map((d) => RecipeModel.fromJson(d.data())).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<List<RecipeModel>> fetchFavorites(String uid) async {
    final snap = await _userSub(uid, 'favorites').get();
    return snap.docs.map((d) => RecipeModel.fromJson(d.data())).toList();
  }

  Future<void> setFavorite(String uid, RecipeModel recipe, bool isFav) {
    final ref = _userSub(uid, 'favorites').doc(recipe.id);
    return isFav ? ref.set(recipe.toJson()) : ref.delete();
  }

  Future<List<PantryItemModel>> fetchPantry(String uid) async {
    final snap = await _userSub(uid, 'pantry_items').get();
    return snap.docs.map((d) => PantryItemModel.fromJson(d.data())).toList();
  }

  Future<void> upsertPantryItem(String uid, PantryItemModel item) =>
      _userSub(uid, 'pantry_items').doc(item.id).set(item.toJson());

  Future<void> deletePantryItem(String uid, String itemId) =>
      _userSub(uid, 'pantry_items').doc(itemId).delete();

  Future<List<ShoppingItemModel>> fetchShoppingList(String uid) async {
    final snap = await _userSub(uid, 'shopping_list').get();
    return snap.docs.map((d) => ShoppingItemModel.fromJson(d.data())).toList();
  }

  Future<void> upsertShoppingItem(String uid, ShoppingItemModel item) =>
      _userSub(uid, 'shopping_list').doc(item.id).set(item.toJson());

  Future<void> deleteShoppingItem(String uid, String itemId) =>
      _userSub(uid, 'shopping_list').doc(itemId).delete();

  Future<List<ScanSessionModel>> fetchScanHistory(String uid) async {
    final snap = await _db
        .collection('scan_history')
        .where('userId', isEqualTo: uid)
        .get();
    final list =
        snap.docs.map((d) => ScanSessionModel.fromJson(d.data())).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> saveScanSession(ScanSessionModel session) =>
      _db.collection('scan_history').doc(session.id).set(session.toJson());
}
