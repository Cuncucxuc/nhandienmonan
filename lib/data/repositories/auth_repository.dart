import '../../core/config/app_config.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import '../services/local_storage_service.dart';

class AuthRepository {
  final FirebaseService _firebaseService;
  final LocalStorageService _localStorageService;

  AuthRepository({
    required FirebaseService firebaseService,
    required LocalStorageService localStorageService,
  }) : _firebaseService = firebaseService,
       _localStorageService = localStorageService;

  Future<UserModel?> restoreSession() async {
    if (AppConfig.isFirebaseInitialized) {
      try {
        final fbUser = await _firebaseService.getCurrentFirebaseUser();
        if (fbUser != null) return fbUser;
      } catch (_) {}
    }
    return _localStorageService.getCurrentSessionUser();
  }

  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    if (AppConfig.isFirebaseInitialized &&
        !email.trim().toLowerCase().endsWith('@bepthongminh.vn')) {
      final user = await _firebaseService.signInWithEmail(email, password);
      await _localStorageService.saveCurrentSessionUser(user);
      return user;
    }
    return _localStorageService.signInLocal(email, password);
  }

  Future<UserModel> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    if (AppConfig.isFirebaseInitialized) {
      final user = await _firebaseService.registerWithEmail(
        email: email,
        password: password,
        displayName: displayName,
      );
      await _localStorageService.saveCurrentSessionUser(user);
      return user;
    }
    return _localStorageService.registerLocal(
      email: email,
      password: password,
      displayName: displayName,
    );
  }

  Future<void> sendPasswordReset(String email) async {
    if (AppConfig.isFirebaseInitialized) {
      await _firebaseService.sendPasswordReset(email);
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }

  Future<UserModel> updateUserProfile(UserModel updatedUser) async {
    if (AppConfig.canSyncUser(updatedUser.uid)) {
      await _firebaseService.saveUserProfile(updatedUser);
    }
    await _localStorageService.saveCurrentSessionUser(updatedUser);
    return updatedUser;
  }

  Future<void> signOut() async {
    if (AppConfig.isFirebaseInitialized) {
      try {
        await _firebaseService.signOut();
      } catch (_) {}
    }
    await _localStorageService.saveCurrentSessionUser(null);
  }
}
