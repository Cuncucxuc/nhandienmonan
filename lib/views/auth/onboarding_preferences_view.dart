import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../widgets/gradient_pill_button.dart';

class OnboardingPreferencesView extends StatefulWidget {
  final bool isEditingFromProfile;

  const OnboardingPreferencesView({
    super.key,
    this.isEditingFromProfile = false,
  });

  @override
  State<OnboardingPreferencesView> createState() =>
      _OnboardingPreferencesViewState();
}

class _OnboardingPreferencesViewState extends State<OnboardingPreferencesView> {
  final _customAllergyCtrl = TextEditingController();

  late List<String> _selectedDiets;
  late List<String> _allergies;
  late String _spicyLevel;
  late int _servings;
  late bool _prioritizeExpiring;

  @override
  void initState() {
    super.initState();
    final prefs =
        context.read<AuthViewModel>().currentUser?.preferences ??
        const UserPreferences();
    _selectedDiets = prefs.dietTypes.isEmpty
        ? ['Bình thường']
        : List<String>.from(prefs.dietTypes);
    _allergies = List<String>.from(prefs.allergies);
    _spicyLevel = prefs.spicyLevel;
    _servings = prefs.servings;
    _prioritizeExpiring = prefs.prioritizeExpiringItems;
  }

  @override
  void dispose() {
    _customAllergyCtrl.dispose();
    super.dispose();
  }

  void _toggleDiet(String diet, bool selected) {
    setState(() {
      if (diet == 'Bình thường') {
        if (selected) {
          _selectedDiets = ['Bình thường'];
        } else if (_selectedDiets.length > 1) {
          _selectedDiets.remove('Bình thường');
        }
        return;
      }

      if (selected) {
        _selectedDiets.remove('Bình thường');
        if (!_selectedDiets.contains(diet)) _selectedDiets.add(diet);
      } else {
        _selectedDiets.remove(diet);
        if (_selectedDiets.isEmpty) _selectedDiets = ['Bình thường'];
      }
    });
  }

  void _addCustomAllergy() {
    final raw = _customAllergyCtrl.text.trim();
    if (raw.isEmpty) return;

    final parts = raw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty);
    setState(() {
      for (final item in parts) {
        if (!_allergies.any((a) => a.toLowerCase() == item.toLowerCase())) {
          _allergies.add(item);
        }
      }
    });
    _customAllergyCtrl.clear();
  }

  Future<void> _savePreferences() async {
    if (_customAllergyCtrl.text.trim().isNotEmpty) {
      _addCustomAllergy();
    }

    final authVM = context.read<AuthViewModel>();
    final updated = UserPreferences(
      dietTypes: _selectedDiets,
      allergies: _allergies,
      spicyLevel: _spicyLevel,
      servings: _servings,
      prioritizeExpiringItems: _prioritizeExpiring,
    );

    if (widget.isEditingFromProfile) {
      await authVM.updateProfile(preferences: updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã lưu tùy chỉnh chế độ ăn uống!')),
        );
        Navigator.pop(context);
      }
    } else {
      await authVM.completeOnboarding(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customAllergies = _allergies
        .where((item) => !AppConstants.commonAllergies.contains(item))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditingFromProfile
              ? 'Tùy chỉnh khẩu vị & Chế độ ăn'
              : 'Cá nhân hóa Bếp của bạn',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            '1. Chế độ ăn ưu tiên (Có thể chọn nhiều)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppConstants.dietTypes.map((diet) {
              return FilterChip(
                label: Text(diet),
                selected: _selectedDiets.contains(diet),
                selectedColor: AppTheme.primaryGreen.withValues(alpha: 0.18),
                checkmarkColor: AppTheme.primaryGreen,
                onSelected: (val) => _toggleDiet(diet, val),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          const Text(
            '2. Thực phẩm dị ứng / Kiêng ăn (Chọn nhiều hoặc tự thêm)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...AppConstants.commonAllergies.map((item) {
                return FilterChip(
                  label: Text(item),
                  selected: _allergies.contains(item),
                  selectedColor: Colors.red.shade100,
                  checkmarkColor: Colors.red.shade800,
                  onSelected: (val) => setState(() {
                    if (val) {
                      if (!_allergies.contains(item)) _allergies.add(item);
                    } else {
                      _allergies.remove(item);
                    }
                  }),
                );
              }),
              ...customAllergies.map((custom) {
                return InputChip(
                  label: Text(custom),
                  selected: true,
                  selectedColor: Colors.red.shade100,
                  checkmarkColor: Colors.red.shade800,
                  deleteIconColor: Colors.red.shade700,
                  onDeleted: () => setState(() => _allergies.remove(custom)),
                );
              }),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customAllergyCtrl,
                  decoration: const InputDecoration(
                    hintText:
                        'Thêm dị ứng khác (VD: Dứa, Cà tím, Nhộng tằm...)',
                    isDense: true,
                    prefixIcon: Icon(Icons.add_alert_outlined, size: 20),
                  ),
                  onSubmitted: (_) => _addCustomAllergy(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.white,
                ),
                tooltip: 'Thêm thành phần dị ứng',
                onPressed: _addCustomAllergy,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            '3. Khẩu vị ăn cay',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppConstants.spicyLevels.map((level) {
              return ChoiceChip(
                label: Text(level),
                selected: _spicyLevel == level,
                selectedColor: AppTheme.accentOrange.withValues(alpha: 0.2),
                onSelected: (_) => setState(() => _spicyLevel = level),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.groups_rounded,
                    color: AppTheme.primaryGreen,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Số khẩu phần ăn mặc định',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Tự động cân đối lượng nguyên liệu',
                          style: TextStyle(fontSize: 12.5, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _servings > 1
                        ? () => setState(() => _servings--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                  ),
                  Text(
                    '$_servings người',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    onPressed: _servings < 10
                        ? () => setState(() => _servings++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              value: _prioritizeExpiring,
              onChanged: (v) => setState(() => _prioritizeExpiring = v),
              activeThumbColor: AppTheme.primaryGreen,
              title: const Text(
                'Ưu tiên giải cứu nguyên liệu sắp hết hạn',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
              ),
              subtitle: const Text(
                'Tự động ghép nguyên liệu cần dùng gấp trong Tủ lạnh ảo vào gợi ý món ăn.',
                style: TextStyle(fontSize: 12.5),
              ),
            ),
          ),
          const SizedBox(height: 28),
          GradientPillButton(
            onPressed: _savePreferences,
            icon: Icons.check_circle_outline_rounded,
            label: widget.isEditingFromProfile
                ? 'Lưu thay đổi hồ sơ'
                : 'Hoàn tất & Bắt đầu khám phá',
          ),
        ],
      ),
    );
  }
}
