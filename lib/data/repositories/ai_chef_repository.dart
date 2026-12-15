import 'dart:typed_data';

import '../../core/config/app_config.dart';
import '../models/chat_message_model.dart';
import '../models/ingredient_model.dart';
import '../models/recipe_model.dart';
import '../models/scan_history_model.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import '../services/gemini_ai_service.dart';
import '../services/local_storage_service.dart';

class AiChefRepository {
  final GeminiAiService _geminiAiService;
  final FirebaseService _firebaseService;
  final LocalStorageService _localStorageService;

  AiChefRepository({
    required GeminiAiService geminiAiService,
    required FirebaseService firebaseService,
    required LocalStorageService localStorageService,
  }) : _geminiAiService = geminiAiService,
       _firebaseService = firebaseService,
       _localStorageService = localStorageService;

  String get _apiKey => AppConfig.effectiveGeminiApiKey;

  Future<IngredientDetectionResult> detectIngredients({
    required Uint8List imageBytes,
    required String mimeType,
  }) => _geminiAiService.detectIngredientsFromImage(
    imageBytes: imageBytes,
    mimeType: mimeType,
    apiKey: _apiKey,
  );

  Future<List<RecipeModel>> suggestRecipes({
    required List<DetectedIngredient> ingredients,
    required UserPreferences preferences,
    required List<String> urgentPantryNames,
  }) => _geminiAiService.generatePersonalizedRecipes(
    ingredients: ingredients,
    preferences: preferences,
    urgentPantryNames: urgentPantryNames,
    apiKey: _apiKey,
  );

  Future<List<RecipeModel>> suggestRecipesByKeyword({
    required String query,
    required UserPreferences preferences,
    required List<String> pantryItems,
  }) => _geminiAiService.suggestRecipesByKeyword(
    query: query,
    preferences: preferences,
    pantryItems: pantryItems,
    apiKey: _apiKey,
  );

  Future<String> askChef({
    required RecipeModel recipe,
    required String question,
    required UserPreferences preferences,
  }) => _geminiAiService.askChefAboutRecipe(
    recipe: recipe,
    question: question,
    preferences: preferences,
    apiKey: _apiKey,
  );

  Future<String> sendGeneralChat({
    required List<ChatMessageModel> history,
    required String newMessage,
    required UserPreferences preferences,
    required List<String> pantryItems,
    required List<String> urgentItems,
  }) => _geminiAiService.sendGeneralChefChat(
    history: history,
    newMessage: newMessage,
    preferences: preferences,
    pantryItems: pantryItems,
    urgentItems: urgentItems,
    apiKey: _apiKey,
  );

  Future<List<ScanSessionModel>> getScanHistory(String uid) async {
    if (AppConfig.canSyncUser(uid)) {
      try {
        final remote = await _firebaseService.fetchScanHistory(uid);
        await _localStorageService.saveScanHistory(uid, remote);
        return remote;
      } catch (_) {}
    }
    return _localStorageService.getScanHistory(uid);
  }

  Future<List<ScanSessionModel>> recordScanSession({
    required String uid,
    required ScanSessionModel session,
    required List<ScanSessionModel> currentHistory,
  }) async {
    final updated = [session, ...currentHistory].take(30).toList();
    await _localStorageService.saveScanHistory(uid, updated);

    if (AppConfig.canSyncUser(uid)) {
      try {
        await _firebaseService.saveScanSession(session);
      } catch (_) {}
    }
    return updated;
  }
}
