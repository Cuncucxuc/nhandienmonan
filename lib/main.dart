import 'package:firebase_core/firebase_core.dart' show Firebase;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/ai_chef_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/pantry_repository.dart';
import 'data/repositories/recipe_repository.dart';
import 'data/services/firebase_service.dart';
import 'data/services/gemini_ai_service.dart';
import 'data/services/local_storage_service.dart';
import 'firebase_options.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/chat_viewmodel.dart';
import 'viewmodels/navigation_viewmodel.dart';
import 'viewmodels/pantry_viewmodel.dart';
import 'viewmodels/recipe_viewmodel.dart';
import 'viewmodels/scan_viewmodel.dart';
import 'views/auth/login_view.dart';
import 'views/auth/onboarding_preferences_view.dart';
import 'views/main_shell_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    AppConfig.isFirebaseInitialized = true;
  } catch (e, stackTrace) {
    debugPrint('Firebase initialization failed: $e\n$stackTrace');
    AppConfig.isFirebaseInitialized = false;
  }

  runApp(const SmartFoodApp());
}

class SmartFoodApp extends StatelessWidget {
  const SmartFoodApp({super.key});

  @override
  Widget build(BuildContext context) {
    final localStorageService = LocalStorageService();
    final firebaseService = FirebaseService();
    final geminiAiService = GeminiAiService();

    final authRepository = AuthRepository(
      firebaseService: firebaseService,
      localStorageService: localStorageService,
    );
    final recipeRepository = RecipeRepository(
      firebaseService: firebaseService,
      localStorageService: localStorageService,
    );
    final aiChefRepository = AiChefRepository(
      geminiAiService: geminiAiService,
      firebaseService: firebaseService,
      localStorageService: localStorageService,
    );
    final pantryRepository = PantryRepository(
      firebaseService: firebaseService,
      localStorageService: localStorageService,
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NavigationViewModel()),
        ChangeNotifierProvider(
          create: (_) =>
              AuthViewModel(authRepository: authRepository)..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) => RecipeViewModel(
            recipeRepository: recipeRepository,
            aiChefRepository: aiChefRepository,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => PantryViewModel(pantryRepository: pantryRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => ScanViewModel(aiChefRepository: aiChefRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => ChatViewModel(aiChefRepository: aiChefRepository),
        ),
      ],
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const _RootAuthGate(),
      ),
    );
  }
}

class _RootAuthGate extends StatelessWidget {
  const _RootAuthGate();

  @override
  Widget build(BuildContext context) {
    final authVM = context.watch<AuthViewModel>();
    if (authVM.isInitializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = authVM.currentUser;
    if (user == null) return const LoginView();
    if (!user.hasCompletedOnboarding) return const OnboardingPreferencesView();
    return const MainShellView();
  }
}
