import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/recipe_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/pantry_viewmodel.dart';
import '../../viewmodels/recipe_viewmodel.dart';
import '../../viewmodels/scan_viewmodel.dart';
import '../recipe/recipe_detail_view.dart';
import '../widgets/recipe_card.dart';

class FavoritesHistoryView extends StatelessWidget {
  const FavoritesHistoryView({super.key});

  void _openRecipe(BuildContext context, RecipeModel recipe) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => RecipeDetailView(recipe: recipe)),
    );
  }

  Widget _emptyState(String text) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthViewModel>().currentUser?.uid ?? 'guest';
    final recipeVM = context.watch<RecipeViewModel>();
    final scanVM = context.watch<ScanViewModel>();
    final pantryVM = context.watch<PantryViewModel>();
    final dateFmt = DateFormat('HH:mm - dd/MM/yyyy');

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Đã lưu & Lịch sử AI'),
          bottom: TabBar(
            labelColor: AppTheme.primaryGreen,
            indicatorColor: AppTheme.primaryGreen,
            tabs: [
              Tab(text: '❤️ Yêu thích (${recipeVM.favorites.length})'),
              Tab(text: '🕘 Lịch sử quét (${scanVM.scanHistory.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            recipeVM.favorites.isEmpty
                ? _emptyState(
                    'Bạn chưa lưu công thức yêu thích nào.\nHãy bấm biểu tượng trái tim ❤️ ở món ăn bạn thích để lưu lại!',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: recipeVM.favorites.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, idx) {
                      final rec = recipeVM.favorites[idx];
                      return RecipeCard(
                        recipe: rec,
                        isFavorite: true,
                        availableIngredientNames:
                            pantryVM.pantryIngredientNames,
                        onToggleFavorite: () =>
                            recipeVM.toggleFavorite(uid, rec),
                        onTap: () => _openRecipe(context, rec),
                      );
                    },
                  ),
            scanVM.scanHistory.isEmpty
                ? _emptyState(
                    'Chưa có lịch sử nhận diện thực phẩm nào.\nMỗi lần bạn quét nguyên liệu ở tab Quét AI sẽ được lưu tự động tại đây.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: scanVM.scanHistory.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, idx) {
                      final session = scanVM.scanHistory[idx];
                      return Card(
                        child: ExpansionTile(
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.primaryGreen.withValues(
                              alpha: 0.12,
                            ),
                            child: const Icon(
                              Icons.history_rounded,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                          title: Text(
                            session.sourceLabel,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${dateFmt.format(session.createdAt)} • ${session.confirmedIngredients.map((e) => e.name).join(", ")}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5),
                          ),
                          children: session.generatedRecipes.map((rec) {
                            return ListTile(
                              leading: CircleAvatar(
                                radius: 18,
                                backgroundColor: AppTheme.primaryGreen
                                    .withValues(alpha: 0.1),
                                child: const Icon(
                                  Icons.restaurant_menu_rounded,
                                  color: AppTheme.primaryGreen,
                                  size: 18,
                                ),
                              ),
                              title: Text(
                                rec.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                '${rec.totalTimeMinutes} phút • ${rec.nutrition.calories} kcal',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => _openRecipe(context, rec),
                            );
                          }).toList(),
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }
}
