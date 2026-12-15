import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/ingredient_matcher.dart';
import '../../data/models/recipe_model.dart';
import '../../data/models/user_model.dart';
import '../../data/services/voice_service.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/pantry_viewmodel.dart';
import '../../viewmodels/recipe_viewmodel.dart';
import '../../viewmodels/scan_viewmodel.dart';
import '../widgets/gradient_pill_button.dart';
import 'cooking_mode_view.dart';

class RecipeDetailView extends StatelessWidget {
  final RecipeModel recipe;

  const RecipeDetailView({super.key, required this.recipe});

  static const _quickQuestions = [
    (
      label: 'Hết gia vị phụ thay bằng gì?',
      prompt:
          'Nếu nhà hết một số gia vị phụ trong công thức thì thay thế bằng gì?',
    ),
    (
      label: 'Tăng lên 4 người ăn?',
      prompt:
          'Muốn nấu món này cho 4 người ăn thì tăng định lượng và gia vị sao cho vừa?',
    ),
    (
      label: 'Cách bảo quản tủ lạnh?',
      prompt: 'Món này ăn không hết thì bảo quản tủ lạnh được bao lâu?',
    ),
  ];

  void _showAskChefSheet(BuildContext context) {
    final questionCtrl = TextEditingController();
    final voiceService = createVoiceService();
    String? chefReply;
    String? askError;
    bool isListening = false;
    bool isSpeaking = false;
    bool isSheetOpen = true;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final recipeVM = ctx.watch<RecipeViewModel>();
          final prefs =
              ctx.read<AuthViewModel>().currentUser?.preferences ??
              const UserPreferences();

          void safeSetState(VoidCallback fn) {
            if (!isSheetOpen) return;
            setModalState(fn);
          }

          void stopSpeaking() {
            voiceService.stopSpeaking();
            safeSetState(() => isSpeaking = false);
          }

          void speakReply(String text) {
            if (isSpeaking) {
              stopSpeaking();
              return;
            }
            safeSetState(() {
              askError = null;
              isSpeaking = true;
            });
            voiceService.speak(
              text,
              onComplete: () => safeSetState(() => isSpeaking = false),
              onError: (err) => safeSetState(() {
                isSpeaking = false;
                askError = err;
              }),
            );
          }

          Future<void> submitQuestion(
            String q, {
            bool autoSpeak = false,
          }) async {
            if (q.trim().isEmpty) return;
            stopSpeaking();
            questionCtrl.text = q;
            safeSetState(() => askError = null);
            try {
              final answer = await recipeVM.askChef(
                recipe: recipe,
                question: q,
                preferences: prefs,
              );
              safeSetState(() => chefReply = answer);
              if (autoSpeak && isSheetOpen) {
                speakReply(answer);
              }
            } catch (e) {
              safeSetState(
                () => askError = e.toString().replaceFirst('Exception: ', ''),
              );
            }
          }

          void toggleListening() {
            if (isListening) {
              voiceService.stopListening();
              safeSetState(() => isListening = false);
              return;
            }
            stopSpeaking();
            safeSetState(() {
              askError = null;
              isListening = true;
            });
            var dispatched = false;
            var latest = '';
            voiceService.startListening(
              onResult: (transcript, isFinal) {
                latest = transcript;
                questionCtrl.text = transcript;
                safeSetState(() {});
                if (isFinal && !dispatched) {
                  dispatched = true;
                  voiceService.stopListening();
                  safeSetState(() => isListening = false);
                  submitQuestion(transcript, autoSpeak: true);
                }
              },
              onError: (err) => safeSetState(() {
                isListening = false;
                askError = err;
              }),
              onEnd: () {
                safeSetState(() => isListening = false);
                if (!dispatched && latest.trim().isNotEmpty && isSheetOpen) {
                  dispatched = true;
                  submitQuestion(latest, autoSpeak: true);
                }
              },
            );
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Text('👨‍🍳', style: TextStyle(fontSize: 26)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Hỏi Đầu bếp AI về "${recipe.title}"',
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _quickQuestions
                      .map(
                        (item) => ActionChip(
                          label: Text(item.label),
                          onPressed: recipeVM.isAskingChef
                              ? null
                              : () => submitQuestion(item.prompt),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    IconButton.outlined(
                      tooltip: isListening
                          ? 'Dừng nghe'
                          : 'Nói câu hỏi bằng giọng nói',
                      style: IconButton.styleFrom(
                        backgroundColor: isListening
                            ? Colors.red.shade600
                            : const Color(0xFFEAF6EE),
                        foregroundColor: isListening
                            ? Colors.white
                            : AppTheme.primaryGreen,
                        side: BorderSide(
                          color: isListening
                              ? Colors.red.shade600
                              : const Color(0xFFBCE0C8),
                        ),
                      ),
                      onPressed: recipeVM.isAskingChef ? null : toggleListening,
                      icon: Icon(
                        isListening ? Icons.stop_rounded : Icons.mic_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: questionCtrl,
                        decoration: InputDecoration(
                          hintText: isListening
                              ? 'Đang nghe bạn nói...'
                              : 'Nhập hoặc bấm micro để hỏi AI...',
                        ),
                        onSubmitted: submitQuestion,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: recipeVM.isAskingChef
                          ? null
                          : () => submitQuestion(questionCtrl.text),
                      icon: recipeVM.isAskingChef
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
                if (askError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    askError!,
                    style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                  ),
                ],
                if (chefReply != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          chefReply!,
                          style: const TextStyle(fontSize: 14, height: 1.45),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () => speakReply(chefReply!),
                            icon: Icon(
                              isSpeaking
                                  ? Icons.stop_circle_rounded
                                  : Icons.volume_up_rounded,
                              size: 16,
                            ),
                            label: Text(
                              isSpeaking ? 'Dừng đọc' : 'Nghe câu trả lời',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    ).whenComplete(() {
      isSheetOpen = false;
      voiceService.dispose();
      questionCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authVM = context.watch<AuthViewModel>();
    final recipeVM = context.watch<RecipeViewModel>();
    final pantryVM = context.watch<PantryViewModel>();
    final scanVM = context.watch<ScanViewModel>();

    final uid = authVM.currentUser?.uid ?? 'guest';
    final isFav = recipeVM.isFavorite(recipe.id);
    final availableNames = <String>{
      ...pantryVM.pantryIngredientNames,
      ...scanVM.confirmedIngredientNames,
    }.toList();
    final missingList = recipe.missingIngredients(availableNames);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết công thức'),
        actions: [
          IconButton(
            tooltip: isFav ? 'Bỏ lưu yêu thích' : 'Lưu vào Yêu thích',
            onPressed: () async {
              final added = await recipeVM.toggleFavorite(uid, recipe);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      added
                          ? '❤️ Đã lưu vào Công thức yêu thích!'
                          : 'Đã xóa khỏi danh sách yêu thích.',
                    ),
                  ),
                );
              }
            },
            icon: Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: isFav ? Colors.redAccent : null,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: () => _showAskChefSheet(context),
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                label: const Text('Hỏi AI'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GradientPillButton(
                  height: 48,
                  onPressed: recipe.steps.isEmpty
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => CookingModeView(recipe: recipe),
                          ),
                        ),
                  icon: Icons.play_circle_fill_rounded,
                  label: 'Vào bếp ngay',
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 6,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipe.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _TagChip(label: recipe.mealCategory),
                          ...recipe.dietTags.map(
                            (t) => _TagChip(label: t, isHighlight: true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        recipe.description,
                        style: TextStyle(
                          fontSize: 14.5,
                          color: Colors.grey.shade800,
                          height: 1.45,
                        ),
                      ),
                      const Divider(height: 26),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _QuickStat(
                            icon: Icons.schedule_rounded,
                            value: '${recipe.totalTimeMinutes} phút',
                            label: 'Tổng thời gian',
                          ),
                          _QuickStat(
                            icon: Icons.bar_chart_rounded,
                            value: recipe.difficulty,
                            label: 'Độ khó',
                          ),
                          _QuickStat(
                            icon: Icons.people_alt_outlined,
                            value: '${recipe.servings} người',
                            label: 'Khẩu phần',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Dinh dưỡng ước tính / khẩu phần',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _MacroBox(
                          label: 'Năng lượng',
                          value: '${recipe.nutrition.calories} kcal',
                          color: AppTheme.accentOrange,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MacroBox(
                          label: 'Chất đạm',
                          value: '${recipe.nutrition.proteinGrams}g',
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MacroBox(
                          label: 'Tinh bột',
                          value: '${recipe.nutrition.carbsGrams}g',
                          color: Colors.blue.shade700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MacroBox(
                          label: 'Chất béo',
                          value: '${recipe.nutrition.fatGrams}g',
                          color: Colors.purple.shade700,
                        ),
                      ),
                    ],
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
                      Expanded(
                        child: Text(
                          'Nguyên liệu cần chuẩn bị (${recipe.ingredients.length})',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (missingList.isNotEmpty)
                        TextButton.icon(
                          onPressed: () async {
                            final added = await pantryVM
                                .addMissingIngredientsFromRecipe(
                                  uid: uid,
                                  recipe: recipe,
                                  extraAvailableNames:
                                      scanVM.confirmedIngredientNames,
                                );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    added > 0
                                        ? '🛒 Đã thêm $added nguyên liệu còn thiếu vào Danh sách đi chợ!'
                                        : 'Các nguyên liệu thiếu đã nằm sẵn trong Danh sách đi chợ.',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(
                            Icons.add_shopping_cart_rounded,
                            size: 18,
                          ),
                          label: Text('Mua thêm (${missingList.length})'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...recipe.ingredients.map((ing) {
                    final hasIt = IngredientMatcher.isAvailable(
                      ing.name,
                      availableNames,
                    );
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            hasIt
                                ? Icons.check_circle_rounded
                                : (ing.isOptional
                                      ? Icons.radio_button_unchecked_rounded
                                      : Icons.shopping_bag_outlined),
                            size: 20,
                            color: hasIt
                                ? AppTheme.primaryGreen
                                : (ing.isOptional
                                      ? Colors.grey
                                      : AppTheme.urgentAmber),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              ing.name + (ing.isOptional ? ' (tùy chọn)' : ''),
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Text(
                            ing.amount,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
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
                  const Text(
                    'Hướng dẫn chế biến từng bước',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  ...recipe.steps.map(
                    (step) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: AppTheme.primaryGreen,
                            foregroundColor: Colors.white,
                            child: Text(
                              '${step.stepNumber}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        step.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                    ),
                                    if (step.timerMinutes != null)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.accentOrange
                                              .withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Text(
                                          '⏱ ${step.timerMinutes} phút',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.accentOrange,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  step.instruction,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade800,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('💡', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mẹo nhỏ giúp món ăn ngon hơn',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        recipe.chefTip,
                        style: const TextStyle(fontSize: 13.5, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  final bool isHighlight;

  const _TagChip({required this.label, this.isHighlight = false});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: isHighlight
          ? AppTheme.primaryGreen.withValues(alpha: 0.12)
          : Colors.grey.shade200,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: isHighlight ? AppTheme.primaryGreen : Colors.grey.shade800,
      ),
    ),
  );
}

class _QuickStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _QuickStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Icon(icon, color: AppTheme.primaryGreen, size: 22),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
      Text(
        label,
        style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
      ),
    ],
  );
}

class _MacroBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MacroBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
        ),
      ],
    ),
  );
}
