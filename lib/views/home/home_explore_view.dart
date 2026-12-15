import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/recipe_model.dart';
import '../../data/models/user_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/navigation_viewmodel.dart';
import '../../viewmodels/pantry_viewmodel.dart';
import '../../viewmodels/recipe_viewmodel.dart';
import '../../viewmodels/scan_viewmodel.dart';
import '../recipe/recipe_detail_view.dart';
import '../widgets/recipe_card.dart';

class HomeExploreView extends StatefulWidget {
  const HomeExploreView({super.key});

  @override
  State<HomeExploreView> createState() => _HomeExploreViewState();
}

class _HomeExploreViewState extends State<HomeExploreView> {
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _clearAllFilters(RecipeViewModel recipeVM) {
    _searchDebounce?.cancel();
    _searchCtrl.clear();
    recipeVM.clearFilters();
  }

  void _triggerAiSearch({
    required String query,
    required UserPreferences preferences,
    required List<String> pantryNames,
    bool forceRefresh = false,
  }) {
    _searchDebounce?.cancel();
    if (query.trim().length < 2) return;
    context.read<RecipeViewModel>().suggestRecipesForQuery(
      query: query,
      preferences: preferences,
      pantryIngredientNames: pantryNames,
      forceRefresh: forceRefresh,
    );
  }

  void _onSearchChanged(
    String value,
    UserPreferences prefs,
    List<String> pantryNames,
  ) {
    final recipeVM = context.read<RecipeViewModel>();
    recipeVM.setSearchQuery(value);
    _searchDebounce?.cancel();

    final trimmed = value.trim();
    if (trimmed.length < 2) return;

    final localMatches = recipeVM.getFilteredRecipes(
      preferences: prefs,
      pantryIngredientNames: pantryNames,
    );
    if (localMatches.length < 2) {
      _searchDebounce = Timer(const Duration(milliseconds: 650), () {
        if (!mounted) return;
        recipeVM.suggestRecipesForQuery(
          query: trimmed,
          preferences: prefs,
          pantryIngredientNames: pantryNames,
        );
      });
    }
  }

  Widget _buildRecipeItem(
    BuildContext context, {
    required RecipeModel recipe,
    required RecipeViewModel recipeVM,
    required List<String> availableNames,
    required String uid,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: RecipeCard(
      recipe: recipe,
      isFavorite: recipeVM.isFavorite(recipe.id),
      availableIngredientNames: availableNames,
      onToggleFavorite: () => recipeVM.toggleFavorite(uid, recipe),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => RecipeDetailView(recipe: recipe),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final authVM = context.watch<AuthViewModel>();
    final recipeVM = context.watch<RecipeViewModel>();
    final pantryVM = context.watch<PantryViewModel>();
    final user = authVM.currentUser;
    final uid = user?.uid ?? 'guest';
    final prefs = user?.preferences ?? const UserPreferences();
    final pantryNames = pantryVM.pantryIngredientNames;
    final trimmedQuery = recipeVM.searchQuery.trim();

    final recipes = recipeVM.getFilteredRecipes(
      preferences: prefs,
      pantryIngredientNames: pantryNames,
    );
    final hasActiveFilter =
        trimmedQuery.isNotEmpty ||
        recipeVM.selectedCategory != 'Tất cả' ||
        recipeVM.maxMinutesFilter != null ||
        recipeVM.onlyMatchUserDiet;
    final availableWithQuery = trimmedQuery.isEmpty
        ? pantryNames
        : [...pantryNames, trimmedQuery];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/images/salad_bowl_logo.png',
              width: 34,
              height: 34,
              errorBuilder: (_, _, _) =>
                  const Text('🥗', style: TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Xin chào, ${user?.displayName ?? "Đầu bếp"} 👋',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Chế độ: ${prefs.dietType} • ${prefs.servings} người',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (user == null) return;
          await recipeVM.loadForUser(user.uid);
          await pantryVM.loadForUser(user.uid);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.28),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tủ lạnh hôm nay có gì?',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Chụp ảnh thực phẩm để Gemini AI nhận diện và gợi ý món ngon tức thì.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.94),
                            fontSize: 12.8,
                            height: 1.38,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.primaryGreen,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 10,
                            ),
                          ),
                          onPressed: () =>
                              context.read<NavigationViewModel>().setTab(1),
                          icon: const Icon(Icons.camera_alt_rounded, size: 18),
                          label: const Text('Quét thực phẩm ngay'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Image.asset(
                        'assets/images/cutting_board_veggies.png',
                        height: 82,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Text(
                          '📸🥗',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 38),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (pantryVM.urgentItems.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppTheme.urgentAmber,
                      size: 28,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cần giải cứu ${pantryVM.urgentItems.length} nguyên liệu sắp hết hạn!',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            pantryVM.urgentIngredientNames.join(', '),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        context.read<ScanViewModel>().loadFromPantryItems(
                          pantryVM.pantryItems,
                        );
                        context.read<NavigationViewModel>().setTab(1);
                      },
                      child: const Text('Gợi ý nấu'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onChanged: (v) => _onSearchChanged(v, prefs, pantryNames),
              onSubmitted: (v) => _triggerAiSearch(
                query: v,
                preferences: prefs,
                pantryNames: pantryNames,
              ),
              decoration: InputDecoration(
                hintText:
                    'Nhập tên món hoặc nguyên liệu bất kỳ (VD: cá, thịt bò, mực)...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: trimmedQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchDebounce?.cancel();
                          _searchCtrl.clear();
                          recipeVM.setSearchQuery('');
                        },
                        icon: const Icon(Icons.clear_rounded),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: AppConstants.mealCategories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (ctx, idx) {
                  final cat = AppConstants.mealCategories[idx];
                  return ChoiceChip(
                    label: Text(cat),
                    selected: recipeVM.selectedCategory == cat,
                    selectedColor: AppTheme.primaryGreen.withValues(
                      alpha: 0.18,
                    ),
                    onSelected: (_) => recipeVM.setCategory(cat),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                FilterChip(
                  label: const Text('⚡ Nhanh ≤ 15 phút'),
                  selected: recipeVM.maxMinutesFilter == 15,
                  onSelected: (v) =>
                      recipeVM.setMaxMinutesFilter(v ? 15 : null),
                ),
                FilterChip(
                  label: const Text('⏱ Dưới 30 phút'),
                  selected: recipeVM.maxMinutesFilter == 30,
                  onSelected: (v) =>
                      recipeVM.setMaxMinutesFilter(v ? 30 : null),
                ),
                if (prefs.dietType != 'Bình thường')
                  FilterChip(
                    label: Text('Đúng chế độ: ${prefs.dietType}'),
                    selected: recipeVM.onlyMatchUserDiet,
                    onSelected: recipeVM.setOnlyMatchUserDiet,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (trimmedQuery.length >= 2) ...[
              if (recipeVM.isSearchingAi)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'Đang gợi ý các món ngon phù hợp với "$trimmedQuery"...',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (recipeVM.aiSearchError != null)
                Card(
                  color: Colors.red.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: Colors.red.shade700,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            recipeVM.aiSearchError!,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.red.shade800,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _triggerAiSearch(
                            query: trimmedQuery,
                            preferences: prefs,
                            pantryNames: pantryNames,
                            forceRefresh: true,
                          ),
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (recipeVM.hasAiResultsForCurrentQuery) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '✨ Gợi ý món ngon với "$trimmedQuery" (${recipeVM.aiSearchRecipes.length})',
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _triggerAiSearch(
                        query: trimmedQuery,
                        preferences: prefs,
                        pantryNames: pantryNames,
                        forceRefresh: true,
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: const Text('Đổi gợi ý'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...recipeVM.aiSearchRecipes.map(
                  (recipe) => _buildRecipeItem(
                    context,
                    recipe: recipe,
                    recipeVM: recipeVM,
                    availableNames: availableWithQuery,
                    uid: uid,
                  ),
                ),
              ] else
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: OutlinedButton.icon(
                    onPressed: () => _triggerAiSearch(
                      query: trimmedQuery,
                      preferences: prefs,
                      pantryNames: pantryNames,
                    ),
                    icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: Text('Gợi ý thêm món với "$trimmedQuery" bằng AI'),
                  ),
                ),
              const SizedBox(height: 8),
            ],
            if (!(recipes.isEmpty &&
                trimmedQuery.length >= 2 &&
                (recipeVM.isSearchingAi ||
                    recipeVM.hasAiResultsForCurrentQuery))) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Kho món ngon gợi ý (${recipes.length})',
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (hasActiveFilter)
                    TextButton(
                      onPressed: () => _clearAllFilters(recipeVM),
                      child: const Text('Xóa lọc'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            if (recipeVM.isLoading)
              const Padding(
                padding: EdgeInsets.all(36),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (recipes.isEmpty)
              if (trimmedQuery.length >= 2 &&
                  (recipeVM.isSearchingAi ||
                      recipeVM.hasAiResultsForCurrentQuery))
                const SizedBox.shrink()
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Text('🍲', style: TextStyle(fontSize: 38)),
                        const SizedBox(height: 8),
                        Text(
                          trimmedQuery.isNotEmpty
                              ? 'Kho mẫu chưa có món với "$trimmedQuery".'
                              : 'Không tìm thấy món ăn khớp bộ lọc hiện tại.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            if (trimmedQuery.length >= 2)
                              FilledButton.icon(
                                onPressed: () => _triggerAiSearch(
                                  query: trimmedQuery,
                                  preferences: prefs,
                                  pantryNames: pantryNames,
                                  forceRefresh: true,
                                ),
                                icon: const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 18,
                                ),
                                label: Text('Gợi ý món với "$trimmedQuery"'),
                              ),
                            TextButton(
                              onPressed: () => _clearAllFilters(recipeVM),
                              child: const Text('Hiển thị lại tất cả món ăn'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
            else
              ...recipes.map(
                (recipe) => _buildRecipeItem(
                  context,
                  recipe: recipe,
                  recipeVM: recipeVM,
                  availableNames: pantryNames,
                  uid: uid,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
