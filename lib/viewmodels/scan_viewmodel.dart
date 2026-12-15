import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../data/models/ingredient_model.dart';
import '../data/models/pantry_item_model.dart';
import '../data/models/recipe_model.dart';
import '../data/models/scan_history_model.dart';
import '../data/models/user_model.dart';
import '../data/repositories/ai_chef_repository.dart';
import '../data/services/seed_data_service.dart';

class ScanViewModel extends ChangeNotifier {
  final AiChefRepository _aiChefRepository;
  final ImagePicker _imagePicker = ImagePicker();

  ScanViewModel({required AiChefRepository aiChefRepository})
    : _aiChefRepository = aiChefRepository;

  Uint8List? _selectedImageBytes;
  String _sourceLabel = '';
  String? _detectionMessage;
  bool _isValidFoodImage = true;

  List<DetectedIngredient> _confirmedIngredients = [];
  List<RecipeModel> _generatedRecipes = [];
  List<ScanSessionModel> _scanHistory = [];

  bool _isDetecting = false;
  bool _isGeneratingRecipes = false;
  String? _errorMessage;

  Uint8List? get selectedImageBytes => _selectedImageBytes;
  String get sourceLabel => _sourceLabel;
  String? get detectionMessage => _detectionMessage;
  bool get isValidFoodImage => _isValidFoodImage;

  List<DetectedIngredient> get confirmedIngredients => _confirmedIngredients;
  List<String> get confirmedIngredientNames =>
      _confirmedIngredients.map((e) => e.name).toList();
  List<RecipeModel> get generatedRecipes => _generatedRecipes;
  List<ScanSessionModel> get scanHistory => _scanHistory;

  bool get isDetecting => _isDetecting;
  bool get isGeneratingRecipes => _isGeneratingRecipes;
  String? get errorMessage => _errorMessage;

  Future<void> loadHistoryForUser(String uid) async {
    _scanHistory = await _aiChefRepository.getScanHistory(uid);
    notifyListeners();
  }

  Future<void> pickAndAnalyzeImage(ImageSource source) async {
    _errorMessage = null;
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 82,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final mimeType =
          picked.mimeType ??
          (picked.name.toLowerCase().endsWith('.png')
              ? 'image/png'
              : 'image/jpeg');

      _selectedImageBytes = bytes;
      _sourceLabel = source == ImageSource.camera
          ? 'Ảnh chụp Camera'
          : 'Ảnh từ Thư viện';
      _generatedRecipes = [];
      _isDetecting = true;
      notifyListeners();

      final result = await _aiChefRepository.detectIngredients(
        imageBytes: bytes,
        mimeType: mimeType,
      );

      _isValidFoodImage = result.isFoodImage;
      _detectionMessage = result.message;
      _confirmedIngredients = result.isFoodImage ? result.ingredients : [];
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isDetecting = false;
      notifyListeners();
    }
  }

  void loadSampleBasket(SampleBasketPreset preset) {
    _errorMessage = null;
    _selectedImageBytes = null;
    _sourceLabel = preset.title;
    _isValidFoodImage = true;
    _detectionMessage =
        'Đã nạp bộ mẫu "${preset.title}". Bạn có thể thêm/bớt nguyên liệu bên dưới rồi bấm Gợi ý món ăn!';
    _confirmedIngredients = List<DetectedIngredient>.from(preset.ingredients);
    _generatedRecipes = [];
    notifyListeners();
  }

  void loadFromPantryItems(List<PantryItemModel> items) {
    _errorMessage = null;
    _selectedImageBytes = null;
    _sourceLabel = 'Tủ lạnh của tôi';
    _isValidFoodImage = true;
    _detectionMessage =
        'Đã lấy ${items.length} nguyên liệu từ Tủ lạnh ảo (ưu tiên món sắp hết hạn).';
    _confirmedIngredients = items
        .map(
          (p) => DetectedIngredient(
            id: p.id,
            name: p.name,
            quantity: p.quantity,
            category: p.category,
            freshness: p.isUrgent
                ? 'Còn ${p.expiryDaysLeft} ngày - Cần nấu sớm'
                : 'Còn ${p.expiryDaysLeft} ngày',
            isUrgent: p.isUrgent,
          ),
        )
        .toList();
    _generatedRecipes = [];
    notifyListeners();
  }

  void addManualIngredient({
    required String name,
    String quantity = 'Vừa đủ',
    String category = 'Rau củ quả',
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    if (_confirmedIngredients.any(
      (e) => e.name.toLowerCase() == trimmed.toLowerCase(),
    )) {
      return;
    }

    _confirmedIngredients = [
      ..._confirmedIngredients,
      DetectedIngredient(
        id: 'manual_${DateTime.now().microsecondsSinceEpoch}',
        name: trimmed,
        quantity: quantity.trim().isEmpty ? 'Vừa đủ' : quantity.trim(),
        category: category,
        freshness: 'Người dùng thêm',
        confidence: 1.0,
      ),
    ];
    _isValidFoodImage = true;
    notifyListeners();
  }

  void removeIngredient(String id) {
    _confirmedIngredients = _confirmedIngredients
        .where((e) => e.id != id)
        .toList();
    notifyListeners();
  }

  void toggleIngredientUrgent(String id) {
    _confirmedIngredients = _confirmedIngredients
        .map(
          (item) =>
              item.id == id ? item.copyWith(isUrgent: !item.isUrgent) : item,
        )
        .toList();
    notifyListeners();
  }

  Future<void> generateRecipes({
    required String uid,
    required UserPreferences preferences,
    required List<String> urgentPantryNames,
  }) async {
    if (_confirmedIngredients.isEmpty) {
      _errorMessage = 'Vui lòng có ít nhất 1 nguyên liệu để AI gợi ý món ăn.';
      notifyListeners();
      return;
    }

    _isGeneratingRecipes = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final recipes = await _aiChefRepository.suggestRecipes(
        ingredients: _confirmedIngredients,
        preferences: preferences,
        urgentPantryNames: urgentPantryNames,
      );
      _generatedRecipes = recipes;

      final session = ScanSessionModel(
        id: 'scan_${DateTime.now().millisecondsSinceEpoch}',
        userId: uid,
        sourceLabel: _sourceLabel.isEmpty
            ? 'Nguyên liệu tự chọn'
            : _sourceLabel,
        appliedDiet: preferences.dietType,
        confirmedIngredients: List.from(_confirmedIngredients),
        generatedRecipes: recipes,
        createdAt: DateTime.now(),
      );

      _scanHistory = await _aiChefRepository.recordScanSession(
        uid: uid,
        session: session,
        currentHistory: _scanHistory,
      );
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isGeneratingRecipes = false;
      notifyListeners();
    }
  }

  void resetScan() {
    _selectedImageBytes = null;
    _sourceLabel = '';
    _detectionMessage = null;
    _isValidFoodImage = true;
    _confirmedIngredients = [];
    _generatedRecipes = [];
    _errorMessage = null;
    notifyListeners();
  }
}
