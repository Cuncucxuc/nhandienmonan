import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/user_model.dart';
import '../../data/services/seed_data_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/pantry_viewmodel.dart';
import '../../viewmodels/recipe_viewmodel.dart';
import '../../viewmodels/scan_viewmodel.dart';
import '../recipe/recipe_detail_view.dart';
import '../widgets/gradient_pill_button.dart';
import '../widgets/recipe_card.dart';

class ScanFoodView extends StatefulWidget {
  const ScanFoodView({super.key});

  @override
  State<ScanFoodView> createState() => _ScanFoodViewState();
}

class _ScanFoodViewState extends State<ScanFoodView> {
  final _manualNameCtrl = TextEditingController();
  final _manualQtyCtrl = TextEditingController();

  @override
  void dispose() {
    _manualNameCtrl.dispose();
    _manualQtyCtrl.dispose();
    super.dispose();
  }

  void _addManual(ScanViewModel scanVM) {
    if (_manualNameCtrl.text.trim().isEmpty) return;
    scanVM.addManualIngredient(
      name: _manualNameCtrl.text,
      quantity: _manualQtyCtrl.text.isEmpty ? 'Vừa đủ' : _manualQtyCtrl.text,
    );
    _manualNameCtrl.clear();
    _manualQtyCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final authVM = context.watch<AuthViewModel>();
    final scanVM = context.watch<ScanViewModel>();
    final pantryVM = context.watch<PantryViewModel>();
    final recipeVM = context.watch<RecipeViewModel>();

    final user = authVM.currentUser;
    final prefs = user?.preferences ?? const UserPreferences();
    final uid = user?.uid ?? 'guest';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nhận diện Thực phẩm AI'),
        actions: [
          if (scanVM.confirmedIngredients.isNotEmpty ||
              scanVM.selectedImageBytes != null)
            TextButton.icon(
              onPressed: scanVM.resetScan,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Làm mới'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (scanVM.selectedImageBytes != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        scanVM.selectedImageBytes!,
                        height: 210,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 14),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 18,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFEDF9F0), Color(0xFFF9FEFA)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppTheme.brightLeafGreen.withValues(
                            alpha: 0.35,
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          Image.asset(
                            'assets/images/cutting_board_veggies.png',
                            height: 92,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.center_focus_strong_rounded,
                              size: 46,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Chụp ảnh ngăn tủ lạnh hoặc rổ nguyên liệu',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                              color: Color(0xFF16271E),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: scanVM.isDetecting
                              ? null
                              : () => scanVM.pickAndAnalyzeImage(
                                  ImageSource.camera,
                                ),
                          icon: const Icon(Icons.camera_alt_rounded),
                          label: const Text('Chụp ảnh'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: scanVM.isDetecting
                              ? null
                              : () => scanVM.pickAndAnalyzeImage(
                                  ImageSource.gallery,
                                ),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Tải ảnh lên'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Hoặc chọn nhanh rổ thực phẩm mẫu (tiện thử trên Máy ảo):',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...SeedDataService.sampleBaskets.map(
                        (preset) => ActionChip(
                          avatar: Text(preset.emoji),
                          label: Text(preset.title),
                          onPressed: () => scanVM.loadSampleBasket(preset),
                        ),
                      ),
                      if (pantryVM.pantryItems.isNotEmpty)
                        ActionChip(
                          avatar: const Icon(Icons.kitchen_rounded, size: 16),
                          label: Text(
                            'Từ Tủ lạnh ảo (${pantryVM.pantryItems.length})',
                          ),
                          onPressed: () =>
                              scanVM.loadFromPantryItems(pantryVM.pantryItems),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (scanVM.isDetecting) ...[
            const SizedBox(height: 20),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text(
                      'Gemini Vision đang phân tích hình ảnh & nhận diện nguyên liệu...',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (scanVM.errorMessage != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Text(
                scanVM.errorMessage!,
                style: TextStyle(color: Colors.red.shade800, fontSize: 13),
              ),
            ),
          ],
          if (scanVM.detectionMessage != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scanVM.isValidFoodImage
                    ? AppTheme.primaryGreen.withValues(alpha: 0.09)
                    : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    scanVM.isValidFoodImage
                        ? Icons.verified_rounded
                        : Icons.warning_amber_rounded,
                    color: scanVM.isValidFoodImage
                        ? AppTheme.primaryGreen
                        : Colors.orange.shade800,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      scanVM.detectionMessage!,
                      style: const TextStyle(fontSize: 13, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Nguyên liệu sẵn có (${scanVM.confirmedIngredients.length})',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (scanVM.confirmedIngredients.isNotEmpty)
                        TextButton.icon(
                          onPressed: () async {
                            final count = await pantryVM.saveDetectedToPantry(
                              uid,
                              scanVM.confirmedIngredients,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    count > 0
                                        ? '🧊 Đã lưu thêm $count nguyên liệu vào Tủ lạnh ảo!'
                                        : 'Tất cả nguyên liệu này đã có trong Tủ lạnh ảo.',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.kitchen_rounded, size: 18),
                          label: const Text('Lưu vào Tủ lạnh'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (scanVM.confirmedIngredients.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        'Chưa có nguyên liệu nào. Hãy chụp ảnh phía trên hoặc bấm thêm nhanh nguyên liệu bên dưới.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: scanVM.confirmedIngredients.map((ing) {
                        return InputChip(
                          avatar: GestureDetector(
                            onTap: () => scanVM.toggleIngredientUrgent(ing.id),
                            child: Icon(
                              ing.isUrgent
                                  ? Icons.local_fire_department_rounded
                                  : Icons.eco_rounded,
                              size: 17,
                              color: ing.isUrgent
                                  ? AppTheme.urgentAmber
                                  : AppTheme.primaryGreen,
                            ),
                          ),
                          backgroundColor: ing.isUrgent
                              ? Colors.amber.shade50
                              : AppTheme.primaryGreen.withValues(alpha: 0.08),
                          label: Text('${ing.name} (${ing.quantity})'),
                          onDeleted: () => scanVM.removeIngredient(ing.id),
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _manualNameCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Thêm nguyên liệu (VD: Cà rốt)',
                            isDense: true,
                          ),
                          onSubmitted: (_) => _addManual(scanVM),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _manualQtyCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Số lượng',
                            isDense: true,
                          ),
                          onSubmitted: (_) => _addManual(scanVM),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filled(
                        onPressed: () => _addManual(scanVM),
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: AppConstants.quickSuggestIngredients.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (_, i) {
                        final name = AppConstants.quickSuggestIngredients[i];
                        return ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            '+ $name',
                            style: const TextStyle(fontSize: 12),
                          ),
                          onPressed: () =>
                              scanVM.addManualIngredient(name: name),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '🎯 Tùy chỉnh áp dụng: Chế độ "${prefs.dietType}" • ${prefs.spicyLevel} • ${prefs.servings} người'
                      '${prefs.allergies.isNotEmpty ? " • Tránh dị ứng: ${prefs.allergies.join(", ")}" : ""}',
                      style: const TextStyle(fontSize: 12, height: 1.35),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GradientPillButton(
                    label: scanVM.isGeneratingRecipes
                        ? 'Đang thiết kế thực đơn phù hợp...'
                        : 'Gợi ý món ăn phù hợp ngay',
                    icon: Icons.auto_awesome_rounded,
                    isLoading: scanVM.isGeneratingRecipes,
                    onPressed: scanVM.confirmedIngredients.isEmpty
                        ? null
                        : () => scanVM.generateRecipes(
                            uid: uid,
                            preferences: prefs,
                            urgentPantryNames:
                                scanVM.sourceLabel == 'Tủ lạnh của tôi' &&
                                    prefs.prioritizeExpiringItems
                                ? pantryVM.urgentIngredientNames
                                : const [],
                          ),
                  ),
                ],
              ),
            ),
          ),
          if (scanVM.generatedRecipes.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(
              '✨ Món ngon gợi ý cho bạn (${scanVM.generatedRecipes.length})',
              style: const TextStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            ...scanVM.generatedRecipes.map(
              (recipe) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: RecipeCard(
                  recipe: recipe,
                  isFavorite: recipeVM.isFavorite(recipe.id),
                  availableIngredientNames: [
                    ...scanVM.confirmedIngredientNames,
                    ...pantryVM.pantryIngredientNames,
                  ],
                  onToggleFavorite: () => recipeVM.toggleFavorite(uid, recipe),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => RecipeDetailView(recipe: recipe),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
