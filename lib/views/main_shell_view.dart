import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/navigation_viewmodel.dart';
import '../viewmodels/pantry_viewmodel.dart';
import '../viewmodels/recipe_viewmodel.dart';
import '../viewmodels/scan_viewmodel.dart';
import 'favorites/favorites_history_view.dart';
import 'home/home_explore_view.dart';
import 'pantry/pantry_shopping_view.dart';
import 'profile/profile_settings_view.dart';
import 'scan/scan_food_view.dart';
import 'widgets/ai_chat_bubble.dart';

class MainShellView extends StatefulWidget {
  const MainShellView({super.key});

  @override
  State<MainShellView> createState() => _MainShellViewState();
}

class _MainShellViewState extends State<MainShellView> {
  static const _pages = [
    HomeExploreView(),
    ScanFoodView(),
    PantryShoppingView(),
    FavoritesHistoryView(),
    ProfileSettingsView(),
  ];

  String? _loadedUid;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uid = context.watch<AuthViewModel>().currentUser?.uid;
    if (uid != null && uid != _loadedUid) {
      _loadedUid = uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<RecipeViewModel>().loadForUser(uid);
        context.read<PantryViewModel>().loadForUser(uid);
        context.read<ScanViewModel>().loadHistoryForUser(uid);
      });
    }
  }

  Widget _pantryBadge(int urgentCount, IconData icon) => Badge(
    isLabelVisible: urgentCount > 0,
    label: Text('$urgentCount'),
    child: Icon(icon),
  );

  @override
  Widget build(BuildContext context) {
    final navVM = context.watch<NavigationViewModel>();
    final urgentCount = context.watch<PantryViewModel>().urgentItems.length;

    return Scaffold(
      body: AiChatBubbleOverlay(
        child: IndexedStack(index: navVM.currentIndex, children: _pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navVM.currentIndex,
        onDestinationSelected: navVM.setTab,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Khám phá',
          ),
          const NavigationDestination(
            icon: Icon(Icons.camera_enhance_outlined),
            selectedIcon: Icon(Icons.camera_enhance_rounded),
            label: 'Quét AI',
          ),
          NavigationDestination(
            icon: _pantryBadge(urgentCount, Icons.kitchen_outlined),
            selectedIcon: _pantryBadge(urgentCount, Icons.kitchen_rounded),
            label: 'Tủ lạnh',
          ),
          const NavigationDestination(
            icon: Icon(Icons.favorite_outline_rounded),
            selectedIcon: Icon(Icons.favorite_rounded),
            label: 'Đã lưu',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Hồ sơ',
          ),
        ],
      ),
    );
  }
}
