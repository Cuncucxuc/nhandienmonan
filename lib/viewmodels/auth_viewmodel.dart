import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/foundation.dart';

import '../core/config/app_config.dart';
import '../data/models/user_model.dart';
import '../data/repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _authRepository;

  AuthViewModel({required AuthRepository authRepository})
    : _authRepository = authRepository;

  UserModel? _currentUser;
  bool _isInitializing = true;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isInitializing => _isInitializing;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasGeminiApiKey => AppConfig.effectiveGeminiApiKey.isNotEmpty;

  Future<void> initialize() async {
    _isInitializing = true;
    notifyListeners();
    try {
      _currentUser = await _authRepository.restoreSession();
    } catch (_) {
      _currentUser = null;
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _runAuthAction(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      _errorMessage = _cleanError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signIn({required String email, required String password}) =>
      _runAuthAction(() async {
        _currentUser = await _authRepository.signIn(
          email: email,
          password: password,
        );
      });

  Future<bool> register({
    required String email,
    required String password,
    required String displayName,
  }) => _runAuthAction(() async {
    _currentUser = await _authRepository.register(
      email: email,
      password: password,
      displayName: displayName,
    );
  });

  Future<bool> sendPasswordReset(String email) =>
      _runAuthAction(() => _authRepository.sendPasswordReset(email));

  Future<void> completeOnboarding(UserPreferences preferences) async {
    final user = _currentUser;
    if (user == null) return;
    _currentUser = await _authRepository.updateUserProfile(
      user.copyWith(hasCompletedOnboarding: true, preferences: preferences),
    );
    notifyListeners();
  }

  Future<void> updateProfile({
    String? displayName,
    UserPreferences? preferences,
  }) async {
    final user = _currentUser;
    if (user == null) return;
    _currentUser = await _authRepository.updateUserProfile(
      user.copyWith(
        displayName: displayName ?? user.displayName,
        preferences: preferences ?? user.preferences,
      ),
    );
    notifyListeners();
  }

  Future<void> signOut() async {
    await _authRepository.signOut();
    _currentUser = null;
    notifyListeners();
  }

  String _cleanError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return 'Địa chỉ email không hợp lệ.';
        case 'user-disabled':
          return 'Tài khoản này đã bị vô hiệu hóa.';
        case 'user-not-found':
          return 'Không tìm thấy tài khoản với email này.';
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email hoặc mật khẩu chưa chính xác.';
        case 'email-already-in-use':
          return 'Email này đã được đăng ký. Vui lòng đăng nhập hoặc dùng email khác.';
        case 'weak-password':
          return 'Mật khẩu quá yếu. Vui lòng nhập ít nhất 6 ký tự.';
        case 'operation-not-allowed':
          return 'Phương thức đăng nhập Email/Mật khẩu chưa được bật trên Firebase Console.';
        case 'too-many-requests':
          return 'Bạn thao tác quá nhiều lần. Vui lòng thử lại sau ít phút.';
        case 'network-request-failed':
          return 'Lỗi kết nối mạng. Vui lòng kiểm tra Internet và thử lại.';
      }
      if ((e.message ?? '').contains('CONFIGURATION_NOT_FOUND')) {
        return 'Firebase Authentication chưa được kích hoạt trên dự án monanai. Hãy bật Email/Password trong Firebase Console.';
      }
      return e.message ?? 'Lỗi xác thực Firebase (${e.code}).';
    }
    return e.toString().replaceFirst('Exception: ', '');
  }
}
