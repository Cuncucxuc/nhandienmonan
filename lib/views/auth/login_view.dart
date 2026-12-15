import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../widgets/gradient_pill_button.dart';
import '../widgets/organic_kitchen_background.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isRegisterMode = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthViewModel authVM) async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    if (_isRegisterMode) {
      await authVM.register(
        email: _emailController.text,
        password: _passwordController.text,
        displayName: _nameController.text,
      );
    } else {
      await authVM.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }
  }

  Future<void> _showForgotPasswordDialog(AuthViewModel authVM) async {
    final resetCtrl = TextEditingController(text: _emailController.text);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text('Khôi phục mật khẩu'),
          content: TextField(
            controller: resetCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              hintText: 'Nhập email đã đăng ký',
              prefixIcon: const Icon(Icons.mail_outline_rounded),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Gửi yêu cầu'),
            ),
          ],
        ),
      );

      if (confirmed == true && resetCtrl.text.trim().isNotEmpty) {
        final ok = await authVM.sendPasswordReset(resetCtrl.text);
        if (ok) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'Đã gửi hướng dẫn đặt lại mật khẩu! Vui lòng kiểm tra hộp thư.',
              ),
            ),
          );
        }
      }
    } finally {
      resetCtrl.dispose();
    }
  }

  OutlineInputBorder _pillBorder(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(30),
        borderSide: BorderSide(color: color, width: width),
      );

  InputDecoration _pillInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) => InputDecoration(
    hintText: hintText,
    hintStyle: const TextStyle(
      color: Color(0xFF6B7B72),
      fontSize: 15,
      fontWeight: FontWeight.w500,
    ),
    prefixIcon: Padding(
      padding: const EdgeInsets.only(left: 14, right: 6),
      child: Icon(prefixIcon, color: const Color(0xFF28382F), size: 22),
    ),
    prefixIconConstraints: const BoxConstraints(minWidth: 48),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    border: _pillBorder(const Color(0xFFD8E3DC), 1.2),
    enabledBorder: _pillBorder(const Color(0xFFD8E3DC), 1.2),
    focusedBorder: _pillBorder(const Color(0xFF289640), 1.8),
    errorBorder: _pillBorder(Colors.red.shade400, 1.4),
    focusedErrorBorder: _pillBorder(Colors.red.shade600, 1.8),
  );

  @override
  Widget build(BuildContext context) {
    final authVM = context.watch<AuthViewModel>();

    return Scaffold(
      body: OrganicKitchenBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: SizedBox(
                        width: 156,
                        height: 82,
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            Image.asset(
                              'assets/images/salad_bowl_logo.png',
                              height: 76,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Text(
                                '🥗',
                                style: TextStyle(fontSize: 54),
                              ),
                            ),
                            const Positioned(
                              top: 0,
                              right: 12,
                              child: FreshAccentSparkles(size: 28),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      AppConfig.appName,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 29,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                        color: Color(0xFF17271E),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      AppConfig.appTagline,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF4F6258),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          const Positioned(
                            left: 0,
                            top: 28,
                            child: FloatingFreshLeaves(),
                          ),
                          const Positioned(
                            right: 0,
                            top: 28,
                            child: FloatingFreshLeaves(flipHorizontal: true),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            child: Image.asset(
                              'assets/images/cutting_board_veggies.png',
                              height: 118,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const SizedBox(
                                height: 70,
                                child: Center(
                                  child: Text(
                                    '🍅🫑🥦',
                                    style: TextStyle(fontSize: 44),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.fromLTRB(22, 26, 22, 26),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF196B3D,
                            ).withValues(alpha: 0.10),
                            blurRadius: 32,
                            spreadRadius: 2,
                            offset: const Offset(0, 14),
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _isRegisterMode
                                  ? 'Tạo tài khoản mới'
                                  : 'Đăng nhập tài khoản',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF18281F),
                              ),
                            ),
                            const SizedBox(height: 22),
                            if (authVM.errorMessage != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.red.shade200,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.error_outline_rounded,
                                      color: Colors.red.shade700,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        authVM.errorMessage!,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.red.shade800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            if (_isRegisterMode) ...[
                              TextFormField(
                                controller: _nameController,
                                textCapitalization: TextCapitalization.words,
                                decoration: _pillInputDecoration(
                                  hintText: 'Họ và tên hiển thị',
                                  prefixIcon: Icons.person_outline_rounded,
                                ),
                                validator: (val) =>
                                    (val == null || val.trim().isEmpty)
                                    ? 'Vui lòng nhập tên của bạn'
                                    : null,
                              ),
                              const SizedBox(height: 14),
                            ],
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: _pillInputDecoration(
                                hintText: 'Địa chỉ Email',
                                prefixIcon: Icons.mail_outline_rounded,
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Vui lòng nhập email';
                                }
                                if (!val.contains('@')) {
                                  return 'Email chưa đúng định dạng';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              decoration: _pillInputDecoration(
                                hintText: 'Mật khẩu',
                                prefixIcon: Icons.lock_outline_rounded,
                                suffixIcon: Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: IconButton(
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: const Color(0xFF28382F),
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ),
                              validator: (val) =>
                                  (val == null || val.length < 6)
                                  ? 'Mật khẩu tối thiểu 6 ký tự'
                                  : null,
                            ),
                            if (!_isRegisterMode) ...[
                              const SizedBox(height: 6),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFF198744),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                  ),
                                  onPressed: authVM.isLoading
                                      ? null
                                      : () => _showForgotPasswordDialog(authVM),
                                  child: const Text(
                                    'Quên mật khẩu?',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                            ] else
                              const SizedBox(height: 22),
                            GradientPillButton(
                              label: _isRegisterMode
                                  ? 'Đăng ký miễn phí'
                                  : 'Đăng nhập',
                              icon: _isRegisterMode
                                  ? Icons.person_add_alt_1_rounded
                                  : Icons.login_rounded,
                              isLoading: authVM.isLoading,
                              onPressed: () => _submit(authVM),
                            ),
                            const SizedBox(height: 20),
                            Center(
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    _isRegisterMode
                                        ? 'Đã có tài khoản? '
                                        : 'Chưa có tài khoản? ',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF4D5F55),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: authVM.isLoading
                                        ? null
                                        : () {
                                            authVM.clearError();
                                            setState(
                                              () => _isRegisterMode =
                                                  !_isRegisterMode,
                                            );
                                          },
                                    child: Text(
                                      _isRegisterMode
                                          ? 'Đăng nhập ngay'
                                          : 'Đăng ký miễn phí',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF15803D),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
