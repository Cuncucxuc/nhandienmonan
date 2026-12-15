import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../auth/onboarding_preferences_view.dart';

class ProfileSettingsView extends StatelessWidget {
  const ProfileSettingsView({super.key});

  Future<void> _showEditNameDialog(BuildContext context) async {
    final authVM = context.read<AuthViewModel>();
    final ctrl = TextEditingController(
      text: authVM.currentUser?.displayName ?? '',
    );

    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Đổi tên hiển thị'),
          content: TextField(
            controller: ctrl,
            decoration: const InputDecoration(labelText: 'Tên của bạn'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () async {
                if (ctrl.text.trim().isNotEmpty) {
                  await authVM.updateProfile(displayName: ctrl.text.trim());
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Cập nhật'),
            ),
          ],
        ),
      );
    } finally {
      ctrl.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authVM = context.watch<AuthViewModel>();
    final user = authVM.currentUser;
    final prefs = user?.preferences ?? const UserPreferences();

    return Scaffold(
      appBar: AppBar(title: const Text('Hồ sơ & Tùy chỉnh')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                    child: Text(
                      (user?.displayName.isNotEmpty == true)
                          ? user!.displayName[0].toUpperCase()
                          : 'U',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.displayName ?? 'Người dùng',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user?.email ?? '',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đổi tên',
                    onPressed: () => _showEditNameDialog(context),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Hồ sơ ăn uống cá nhân hóa',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const OnboardingPreferencesView(
                              isEditingFromProfile: true,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.tune_rounded, size: 18),
                        label: const Text('Chỉnh sửa'),
                      ),
                    ],
                  ),
                  const Divider(),
                  _InfoRow(label: 'Chế độ ăn', value: prefs.dietType),
                  _InfoRow(label: 'Mức độ ăn cay', value: prefs.spicyLevel),
                  _InfoRow(
                    label: 'Khẩu phần mặc định',
                    value: '${prefs.servings} người',
                  ),
                  _InfoRow(
                    label: 'Dị ứng / Kiêng ăn',
                    value: prefs.allergies.isEmpty
                        ? 'Không có'
                        : prefs.allergies.join(', '),
                  ),
                  _InfoRow(
                    label: 'Ưu tiên đồ sắp hết hạn',
                    value: prefs.prioritizeExpiringItems ? 'Đang bật' : 'Tắt',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red.shade700,
              side: BorderSide(color: Colors.red.shade300),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: authVM.signOut,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Đăng xuất tài khoản'),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 150,
          child: Text(
            label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13.5),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          ),
        ),
      ],
    ),
  );
}
