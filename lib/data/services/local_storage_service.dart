import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/pantry_item_model.dart';
import '../models/recipe_model.dart';
import '../models/scan_history_model.dart';
import '../models/user_model.dart';
import 'seed_data_service.dart';

class LocalStorageService {
  static const String _keyCurrentUser = 'btm_current_user';
  static const String _keyRegisteredUsers = 'btm_registered_users';
  static const String _keyRecipes = 'btm_system_recipes';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<List<T>> _readList<T>(
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final raw = (await _prefs).getString(key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _writeList<T>(
    String key,
    List<T> items,
    Map<String, dynamic> Function(T) toJson,
  ) async {
    await (await _prefs).setString(key, jsonEncode(items.map(toJson).toList()));
  }

  Future<List<Map<String, dynamic>>> _loadRawUsers() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_keyRegisteredUsers);
    if (raw == null || raw.isEmpty) {
      final seeded = <Map<String, dynamic>>[
        {
          'password': '123456',
          'user': UserModel(
            uid: 'demo_user_01',
            email: 'user@bepthongminh.vn',
            displayName: 'Nguyễn Minh Anh',
            role: 'user',
            hasCompletedOnboarding: true,
            preferences: const UserPreferences(
              dietTypes: ['Eat Clean'],
              spicyLevel: 'Cay nhẹ',
              servings: 2,
              prioritizeExpiringItems: true,
            ),
            createdAt: DateTime(2026, 11, 15),
          ).toJson(),
        },
      ];
      await prefs.setString(_keyRegisteredUsers, jsonEncode(seeded));
      return seeded;
    }
    return (jsonDecode(raw) as List<dynamic>)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<UserModel?> getCurrentSessionUser() async {
    final raw = (await _prefs).getString(_keyCurrentUser);
    if (raw == null || raw.isEmpty) return null;
    return UserModel.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
  }

  Future<void> saveCurrentSessionUser(UserModel? user) async {
    final prefs = await _prefs;
    if (user == null) {
      await prefs.remove(_keyCurrentUser);
      return;
    }
    await prefs.setString(_keyCurrentUser, jsonEncode(user.toJson()));
    final list = await _loadRawUsers();
    final idx = list.indexWhere(
      (entry) => (entry['user'] as Map)['uid'] == user.uid,
    );
    if (idx != -1) {
      list[idx]['user'] = user.toJson();
      await prefs.setString(_keyRegisteredUsers, jsonEncode(list));
    }
  }

  Future<UserModel> signInLocal(String email, String password) async {
    final list = await _loadRawUsers();
    final normEmail = email.trim().toLowerCase();
    for (final entry in list) {
      final userMap = Map<String, dynamic>.from(entry['user'] as Map);
      if ((userMap['email'] as String).toLowerCase() == normEmail) {
        if (entry['password'] == password) {
          final user = UserModel.fromJson(userMap);
          await saveCurrentSessionUser(user);
          return user;
        }
        throw Exception('Mật khẩu không chính xác. Vui lòng kiểm tra lại.');
      }
    }
    throw Exception('Không tìm thấy tài khoản với email "$email".');
  }

  Future<UserModel> registerLocal({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final prefs = await _prefs;
    final list = await _loadRawUsers();
    final normEmail = email.trim().toLowerCase();
    final exists = list.any(
      (entry) =>
          ((entry['user'] as Map)['email'] as String).toLowerCase() ==
          normEmail,
    );
    if (exists) {
      throw Exception('Email "$email" đã được đăng ký trước đó.');
    }

    final newUser = UserModel(
      uid: 'local_${DateTime.now().millisecondsSinceEpoch}',
      email: normEmail,
      displayName: displayName.trim().isEmpty
          ? 'Đầu bếp mới'
          : displayName.trim(),
      role: 'user',
      hasCompletedOnboarding: false,
      preferences: const UserPreferences(),
      createdAt: DateTime.now(),
    );

    list.add({'password': password, 'user': newUser.toJson()});
    await prefs.setString(_keyRegisteredUsers, jsonEncode(list));
    await saveCurrentSessionUser(newUser);
    return newUser;
  }

  Future<List<RecipeModel>> getRecipes() async {
    final list = await _readList(_keyRecipes, RecipeModel.fromJson);
    if (list.isNotEmpty) return list;
    final seeded = SeedDataService.initialRecipes();
    await saveRecipes(seeded);
    return seeded;
  }

  Future<void> saveRecipes(List<RecipeModel> recipes) =>
      _writeList(_keyRecipes, recipes, (e) => e.toJson());

  Future<List<RecipeModel>> getFavorites(String uid) =>
      _readList('btm_favorites_$uid', RecipeModel.fromJson);

  Future<void> saveFavorites(String uid, List<RecipeModel> favorites) =>
      _writeList('btm_favorites_$uid', favorites, (e) => e.toJson());

  Future<List<PantryItemModel>> getPantryItems(String uid) async {
    final prefs = await _prefs;
    if (prefs.getString('btm_pantry_$uid') == null) {
      final seeded = SeedDataService.initialPantryItems();
      await savePantryItems(uid, seeded);
      return seeded;
    }
    return _readList('btm_pantry_$uid', PantryItemModel.fromJson);
  }

  Future<void> savePantryItems(String uid, List<PantryItemModel> items) =>
      _writeList('btm_pantry_$uid', items, (e) => e.toJson());

  Future<List<ShoppingItemModel>> getShoppingItems(String uid) =>
      _readList('btm_shopping_$uid', ShoppingItemModel.fromJson);

  Future<void> saveShoppingItems(String uid, List<ShoppingItemModel> items) =>
      _writeList('btm_shopping_$uid', items, (e) => e.toJson());

  Future<List<ScanSessionModel>> getScanHistory(String uid) =>
      _readList('btm_scans_$uid', ScanSessionModel.fromJson);

  Future<void> saveScanHistory(String uid, List<ScanSessionModel> sessions) =>
      _writeList('btm_scans_$uid', sessions, (e) => e.toJson());
}
