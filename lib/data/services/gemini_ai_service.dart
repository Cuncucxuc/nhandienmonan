import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/utils/ingredient_matcher.dart';
import '../models/chat_message_model.dart';
import '../models/ingredient_model.dart';
import '../models/recipe_model.dart';
import '../models/user_model.dart';
import 'seed_data_service.dart';

class GeminiAiService {
  final http.Client _client = http.Client();

  bool _isRetryableError(int statusCode, String body) {
    if (statusCode == 429 ||
        statusCode == 500 ||
        statusCode == 502 ||
        statusCode == 503 ||
        statusCode == 504) {
      return true;
    }
    final lower = body.toLowerCase();
    return lower.contains('high demand') ||
        lower.contains('unavailable') ||
        lower.contains('overloaded');
  }

  Map<String, dynamic> _bodyForModel(
    String model,
    Map<String, dynamic> baseBody,
  ) {
    if (!model.startsWith('gemini-2.5')) return baseBody;
    final genConfig = Map<String, dynamic>.from(
      baseBody['generationConfig'] as Map? ?? const {},
    );
    genConfig['thinkingConfig'] = const {'thinkingBudget': 0};
    return {...baseBody, 'generationConfig': genConfig};
  }

  Future<String> _postGenerateContent({
    required String apiKey,
    required Map<String, dynamic> body,
    List<String> models = AppConfig.geminiFallbackModels,
    Duration timeout = const Duration(seconds: 25),
  }) async {
    final trimmedKey = apiKey.trim();
    Object? lastError;

    for (final model in models) {
      final url = Uri.parse(
        '${AppConfig.geminiBaseUrl}/$model:generateContent?key=$trimmedKey',
      );
      final encodedBody = jsonEncode(_bodyForModel(model, body));

      try {
        final response = await _client
            .post(
              url,
              headers: {'Content-Type': 'application/json'},
              body: encodedBody,
            )
            .timeout(timeout);

        if (response.statusCode == 200) {
          return _extractCandidateText(response.body);
        }

        final errMsg = _extractGeminiError(response.body, response.statusCode);
        if (response.statusCode == 404 ||
            _isRetryableError(response.statusCode, response.body)) {
          lastError = Exception(errMsg);
          continue;
        }
        throw Exception(errMsg);
      } catch (e) {
        final msg = e.toString().toLowerCase();
        final isTransient =
            msg.contains('timeout') ||
            msg.contains('quá tải') ||
            msg.contains('429') ||
            msg.contains('503') ||
            msg.contains('high demand');
        if (!isTransient) rethrow;
        lastError = e;
      }
    }

    throw lastError ??
        Exception(
          'Máy chủ Gemini AI đang quá tải tạm thời. Vui lòng thử lại sau vài giây.',
        );
  }

  Future<IngredientDetectionResult> detectIngredientsFromImage({
    required Uint8List imageBytes,
    required String mimeType,
    required String apiKey,
  }) async {
    if (apiKey.trim().isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 950));
      final preset =
          SeedDataService.sampleBaskets[imageBytes.length %
              SeedDataService.sampleBaskets.length];
      return IngredientDetectionResult(
        isFoodImage: true,
        message:
            'Chế độ Demo AI: Đã phân tích ảnh và nhận diện ${preset.ingredients.length} nguyên liệu.',
        ingredients: preset.ingredients,
      );
    }

    final schema = {
      'type': 'OBJECT',
      'properties': {
        'isFoodImage': {
          'type': 'BOOLEAN',
          'description':
              'True nếu ảnh có chứa thực phẩm, nguyên liệu nấu ăn hoặc tủ lạnh. False nếu là ảnh đồ vật không ăn được hoặc thực phẩm mốc hỏng nặng.',
        },
        'message': {
          'type': 'STRING',
          'description':
              'Thông báo tiếng Việt ngắn gọn nhận xét về ảnh hoặc lý do từ chối nếu không phải thực phẩm.',
        },
        'ingredients': {
          'type': 'ARRAY',
          'items': {
            'type': 'OBJECT',
            'properties': {
              'name': {
                'type': 'STRING',
                'description':
                    'Tên nguyên liệu bằng tiếng Việt ngắn gọn, ví dụ: Thịt ba chỉ, Cà chua',
              },
              'quantity': {
                'type': 'STRING',
                'description':
                    'Định lượng ước tính bằng tiếng Việt, ví dụ: ~300g, 3 quả, 1 bó',
              },
              'category': {
                'type': 'STRING',
                'description':
                    'Một trong các nhóm: Thịt & Gia cầm, Thủy hải sản, Trứng & Đậu phụ, Rau củ quả, Nấm, Tinh bột & Ngũ cốc, Sữa & Phô mai, Gia vị & Khác',
              },
              'freshness': {
                'type': 'STRING',
                'description':
                    'Đánh giá độ tươi ngắn gọn, ví dụ: Tươi ngon, Chín kỹ - nên dùng sớm',
              },
              'confidence': {'type': 'NUMBER'},
              'isUrgent': {
                'type': 'BOOLEAN',
                'description':
                    'True nếu nguyên liệu trông đã chín kỹ hoặc hơi héo cần ưu tiên nấu sớm',
              },
            },
            'required': [
              'name',
              'quantity',
              'category',
              'freshness',
              'confidence',
              'isUrgent',
            ],
          },
        },
      },
      'required': ['isFoodImage', 'message', 'ingredients'],
    };

    final jsonText = await _postGenerateContent(
      apiKey: apiKey,
      body: {
        'systemInstruction': {
          'parts': [
            {
              'text':
                  'Bạn là chuyên gia nhận diện thực phẩm và đầu bếp gia đình Việt Nam. Hãy quan sát kỹ bức ảnh để liệt kê chính xác từng loại nguyên liệu nấu ăn có trong hình bằng tiếng Việt chuẩn xác. Nếu ảnh hoàn toàn không có thực phẩm/đồ ăn (ví dụ: bàn phím, xe cộ, phong cảnh), hãy trả về isFoodImage = false và danh sách rỗng.',
            },
          ],
        },
        'contents': [
          {
            'parts': [
              {
                'text':
                    'Hãy nhận diện tất cả nguyên liệu thực phẩm xuất hiện trong bức ảnh này kèm định lượng ước tính và độ tươi.',
              },
              {
                'inline_data': {
                  'mime_type': mimeType.isEmpty ? 'image/jpeg' : mimeType,
                  'data': base64Encode(imageBytes),
                },
              },
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.2,
          'responseMimeType': 'application/json',
          'responseSchema': schema,
        },
      },
    );

    return IngredientDetectionResult.fromJson(
      jsonDecode(jsonText) as Map<String, dynamic>,
    );
  }

  static const Map<String, dynamic> _recipeListSchema = {
    'type': 'OBJECT',
    'properties': {
      'recipes': {
        'type': 'ARRAY',
        'items': {
          'type': 'OBJECT',
          'properties': {
            'title': {'type': 'STRING'},
            'description': {'type': 'STRING'},
            'emoji': {'type': 'STRING'},
            'mealCategory': {
              'type': 'STRING',
              'description':
                  'Một trong: Bữa sáng, Món mặn, Món canh, Món xào / luộc, Ăn chay, Eat Clean',
            },
            'dietTags': {
              'type': 'ARRAY',
              'items': {'type': 'STRING'},
            },
            'prepTimeMinutes': {'type': 'INTEGER'},
            'cookTimeMinutes': {'type': 'INTEGER'},
            'difficulty': {
              'type': 'STRING',
              'description': 'Dễ, Trung bình, hoặc Khó',
            },
            'servings': {'type': 'INTEGER'},
            'aiMatchPercent': {'type': 'INTEGER'},
            'chefTip': {'type': 'STRING'},
            'nutrition': {
              'type': 'OBJECT',
              'properties': {
                'calories': {'type': 'INTEGER'},
                'proteinGrams': {'type': 'INTEGER'},
                'carbsGrams': {'type': 'INTEGER'},
                'fatGrams': {'type': 'INTEGER'},
              },
              'required': [
                'calories',
                'proteinGrams',
                'carbsGrams',
                'fatGrams',
              ],
            },
            'ingredients': {
              'type': 'ARRAY',
              'items': {
                'type': 'OBJECT',
                'properties': {
                  'name': {'type': 'STRING'},
                  'amount': {'type': 'STRING'},
                  'isOptional': {'type': 'BOOLEAN'},
                },
                'required': ['name', 'amount', 'isOptional'],
              },
            },
            'steps': {
              'type': 'ARRAY',
              'items': {
                'type': 'OBJECT',
                'properties': {
                  'stepNumber': {'type': 'INTEGER'},
                  'title': {'type': 'STRING'},
                  'instruction': {'type': 'STRING'},
                  'timerMinutes': {
                    'type': 'INTEGER',
                    'description':
                        'Số phút cần hẹn giờ cho bước này (0 nếu không cần hẹn giờ)',
                  },
                },
                'required': [
                  'stepNumber',
                  'title',
                  'instruction',
                  'timerMinutes',
                ],
              },
            },
          },
          'required': [
            'title',
            'description',
            'emoji',
            'mealCategory',
            'dietTags',
            'prepTimeMinutes',
            'cookTimeMinutes',
            'difficulty',
            'servings',
            'aiMatchPercent',
            'chefTip',
            'nutrition',
            'ingredients',
            'steps',
          ],
        },
      },
    },
    'required': ['recipes'],
  };

  List<RecipeModel> _parseRecipeListJson(
    String jsonText, {
    String idPrefix = 'ai',
  }) {
    final parsed = jsonDecode(jsonText) as Map<String, dynamic>;
    final rawRecipes = parsed['recipes'] as List<dynamic>? ?? const [];
    final now = DateTime.now();
    var index = 0;

    return rawRecipes.map((item) {
      index++;
      final map = Map<String, dynamic>.from(item as Map);
      map['id'] = '${idPrefix}_${now.millisecondsSinceEpoch}_$index';
      map['isAiGenerated'] = true;
      map['createdAt'] = now.toIso8601String();
      return RecipeModel.fromJson(map);
    }).toList();
  }

  Future<List<RecipeModel>> generatePersonalizedRecipes({
    required List<DetectedIngredient> ingredients,
    required UserPreferences preferences,
    required List<String> urgentPantryNames,
    required String apiKey,
  }) async {
    if (ingredients.isEmpty) {
      throw Exception('Vui lòng chọn ít nhất 1 nguyên liệu để gợi ý món ăn.');
    }

    if (apiKey.trim().isEmpty) {
      return _generateSmartDemoRecipes(
        ingredients: ingredients,
        preferences: preferences,
        urgentPantryNames: urgentPantryNames,
      );
    }

    final ingredientSummary = ingredients
        .map(
          (e) =>
              '${e.name} (${e.quantity}${e.isUrgent ? ", cần dùng gấp" : ""})',
        )
        .join(', ');
    final allergyNote = preferences.allergies.isEmpty
        ? 'Không có dị ứng'
        : 'TUYỆT ĐỐI KHÔNG DÙNG các nguyên liệu gây dị ứng sau: ${preferences.allergies.join(", ")}';
    final urgentNote = urgentPantryNames.isEmpty
        ? ''
        : '- Ưu tiên tận dụng thêm nguyên liệu sắp hết hạn trong tủ lạnh (chỉ khi thực sự hợp vị): ${urgentPantryNames.join(", ")}.';

    final prompt =
        '''
Hãy đóng vai Đầu bếp trưởng ẩm thực Việt Nam & Chuyên gia dinh dưỡng.
Nguyên liệu chính người dùng VỪA CHỤP / XÁC NHẬN: $ingredientSummary.
Yêu cầu cá nhân hóa:
- Chế độ ăn: ${preferences.dietType}
- Mức độ ăn cay: ${preferences.spicyLevel}
- Số người ăn: ${preferences.servings} người
- Ràng buộc dị ứng: $allergyNote
$urgentNote

QUY TẮC BẮT BUỘC:
1. ĐÚNG NGUYÊN LIỆU, KHÔNG BỊ LẠC MÓN: Cả 4 món ăn đề xuất ĐỀU PHẢI sử dụng trực tiếp các nguyên liệu chính ở trên ($ingredientSummary) làm thành phần chủ đạo. TUYỆT ĐỐI KHÔNG tự ý bỏ quên nguyên liệu vừa chụp để gợi ý món khác, và TUYỆT ĐỐI KHÔNG ghép nguyên liệu lạ lệch vị (ví dụ không ghép sốt cà chua vào xôi/bánh ngọt).
2. ĐA DẠNG 4 PHONG CÁCH CHẾ BIẾN KHÁC NHAU: 4 món phải đại diện cho 4 cách chế biến / kiểu món rõ rệt khác nhau (ví dụ: áp chảo/chiên giòn, hấp/luộc/cuốn, xào/trộn/gỏi, kho/rim/canh/súp/món biến tấu sáng tạo — chọn kiểu chế biến tự nhiên, hợp khẩu vị Việt Nam nhất với đúng nguyên liệu trên).
3. THỰC TẾ & DỄ NẤU: Chỉ bổ sung gia vị cơ bản hoặc tối đa 1–2 nguyên liệu phụ thật sự hợp vị. Hướng dẫn từng bước chi tiết, rõ định lượng, mức lửa và thời gian bằng tiếng Việt chuẩn xác.
''';

    final jsonText = await _postGenerateContent(
      apiKey: apiKey,
      timeout: const Duration(seconds: 45),
      body: {
        'contents': [
          {
            'parts': [
              {'text': prompt},
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.65,
          'responseMimeType': 'application/json',
          'responseSchema': _recipeListSchema,
        },
      },
    );

    return _parseRecipeListJson(jsonText);
  }

  Future<List<RecipeModel>> suggestRecipesByKeyword({
    required String query,
    required UserPreferences preferences,
    required List<String> pantryItems,
    required String apiKey,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    if (apiKey.trim().isEmpty) {
      final parts = trimmed
          .split(RegExp(r'[,;]+'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final detected = parts
          .asMap()
          .entries
          .map(
            (e) => DetectedIngredient(
              id: 'kw_${e.key}',
              name: e.value,
              quantity: 'Vừa đủ',
            ),
          )
          .toList();
      return _generateSmartDemoRecipes(
        ingredients: detected,
        preferences: preferences,
        urgentPantryNames: const [],
      ).take(3).toList();
    }

    final allergyNote = preferences.allergies.isEmpty
        ? 'Không có'
        : preferences.allergies.join(', ');
    final pantryNote = pantryItems.isEmpty
        ? 'Gia vị bếp cơ bản'
        : pantryItems.join(', ');

    final prompt =
        '''
Bạn là Đầu bếp gia đình Việt Nam.
Người dùng vừa nhập từ khóa / nguyên liệu tìm kiếm: "$trimmed".
Hồ sơ người dùng:
- Chế độ ăn: ${preferences.dietType}
- Mức cay: ${preferences.spicyLevel}
- Khẩu phần: ${preferences.servings} người
- Dị ứng cần tránh: $allergyNote
- Nguyên liệu phụ có sẵn trong tủ lạnh (chỉ kết hợp nếu THẬT SỰ hợp vị): $pantryNote

Hãy gợi ý đúng 3 món ăn Việt Nam thực tế, ngon, dễ nấu, sử dụng trực tiếp "$trimmed" làm nguyên liệu chủ đạo với 3 kiểu chế biến đa dạng khác nhau (không lặp kiểu món, không ghép nguyên liệu lệch vị). Mỗi món có định lượng rõ ràng, các bước nấu chi tiết kèm thời gian hẹn giờ và dinh dưỡng ước tính bằng tiếng Việt chuẩn xác.
''';

    final jsonText = await _postGenerateContent(
      apiKey: apiKey,
      models: AppConfig.geminiFallbackModels,
      timeout: const Duration(seconds: 30),
      body: {
        'contents': [
          {
            'parts': [
              {'text': prompt},
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.4,
          'responseMimeType': 'application/json',
          'responseSchema': _recipeListSchema,
        },
      },
    );

    return _parseRecipeListJson(jsonText, idPrefix: 'ai_kw');
  }

  Future<String> askChefAboutRecipe({
    required RecipeModel recipe,
    required String question,
    required UserPreferences preferences,
    required String apiKey,
  }) async {
    if (apiKey.trim().isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 650));
      return _answerDemoChefQuestion(recipe, question, preferences);
    }

    final ingList = recipe.ingredients
        .map((e) => '${e.name} (${e.amount})')
        .join(', ');
    final prompt =
        '''
Món: "${recipe.title}" (${recipe.servings} người). Nguyên liệu: $ingList.
Câu hỏi của người dùng: "$question"

Quy tắc trả lời:
- Trả lời ĐÚNG TRỌNG TÂM câu hỏi, tuyệt đối không chào hỏi, không lặp lại câu hỏi, không nhắc lại hồ sơ ăn uống vòng vo.
- Đi thẳng vào nội dung cần giải đáp (định lượng, tỷ lệ thay thế hoặc mẹo nấu cụ thể, đầy đủ, dễ làm theo).
- Trình bày gọn bằng gạch đầu dòng • hoặc số bước, không dùng ký tự markdown ** hay #.
''';

    final text = await _postGenerateContent(
      apiKey: apiKey,
      models: AppConfig.geminiChatModels,
      timeout: const Duration(seconds: 22),
      body: {
        'contents': [
          {
            'parts': [
              {'text': prompt},
            ],
          },
        ],
        'generationConfig': {'temperature': 0.25, 'maxOutputTokens': 1200},
      },
    );
    return text.trim();
  }

  bool _isAskingAboutPantryOrMenu(String message) {
    final norm = IngredientMatcher.normalize(message);
    const triggers = [
      'tủ lạnh',
      'trong nhà',
      'có sẵn',
      'giải cứu',
      'hết hạn',
      'sắp hỏng',
      'hôm nay ăn gì',
      'tối nay ăn gì',
      'trưa nay ăn gì',
      'sáng nay ăn gì',
      'ăn gì bây giờ',
      'ăn gì đây',
      'gợi ý món',
      'thực đơn',
    ];
    return triggers.any(norm.contains);
  }

  Future<String> sendGeneralChefChat({
    required List<ChatMessageModel> history,
    required String newMessage,
    required UserPreferences preferences,
    required List<String> pantryItems,
    required List<String> urgentItems,
    required String apiKey,
  }) async {
    if (apiKey.trim().isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      return _answerDemoGeneralChat(
        question: newMessage,
        preferences: preferences,
        pantryItems: pantryItems,
        urgentItems: urgentItems,
      );
    }

    final recentHistory = history
        .where((m) => !m.isError && !m.id.startsWith('welcome_'))
        .toList()
        .reversed
        .take(6)
        .toList()
        .reversed;

    final contents = <Map<String, dynamic>>[
      for (final msg in recentHistory)
        {
          'role': msg.isUser ? 'user' : 'model',
          'parts': [
            {'text': msg.text},
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': newMessage},
        ],
      },
    ];

    final includePantry = _isAskingAboutPantryOrMenu(newMessage);
    final pantryContext = includePantry && pantryItems.isNotEmpty
        ? '\nNguyên liệu hiện có trong tủ lạnh: ${pantryItems.join(', ')}${urgentItems.isEmpty ? '' : ' (nên dùng sớm: ${urgentItems.join(', ')})'}.'
        : '';
    final allergyContext = preferences.allergies.isEmpty
        ? ''
        : '\nDị ứng cần tránh (chỉ lưu ý khi món có thành phần này, không tự nhắc lại nếu không liên quan): ${preferences.allergies.join(', ')}.';

    final systemText =
        '''
Bạn là Trợ lý Đầu bếp Việt Nam. Khẩu phần mặc định: ${preferences.servings} người.$allergyContext$pantryContext

QUY TẮC BẮT BUỘC:
1. TRẢ LỜI ĐÚNG VẤN ĐỀ & ĐÚNG MÓN NGƯỜI DÙNG HỎI:
   • Người dùng hỏi món nào thì trả lời CHÍNH XÁC món đó (ví dụ hỏi "canh cá chua" thì trả lời nguyên liệu/cách nấu canh cá chua với cá, dọc mùng/bạc hà, cà chua, dứa, me/sấu, rau thơm...; TUYỆT ĐỐI KHÔNG tự ý đổi sang món khác như canh đậu phụ hay món trong tủ lạnh).
   • Tự hiểu đúng ý người dùng kể cả khi gõ nhầm chính tả hoặc nhận diện giọng nói bị sai nhẹ (ví dụ: "lấu" = "nấu", "cân" = "cần", "canh cá chua" = canh chua cá).
   • Nếu người dùng đính chính lại món họ muốn nấu, lập tức bỏ qua món ở lượt trước và trả lời đúng món người dùng vừa nêu.
2. KHÔNG VÒNG VO, ĐI THẲNG VÀO CÂU TRẢ LỜI:
   • Tuyệt đối KHÔNG chào hỏi, KHÔNG lặp lại câu hỏi, KHÔNG kể lể hay nhắc lại chế độ ăn/dị ứng/tủ lạnh ở câu mở đầu.
   • Hỏi nguyên liệu -> trả lời thẳng danh sách nguyên liệu kèm định lượng rõ ràng cho ${preferences.servings} người (phân nhóm gọn: Nguyên liệu chính, Rau gia vị).
   • Hỏi cách nấu -> trả lời thẳng từng bước ngắn gọn, rõ mức lửa và thời gian.
   • Hỏi mẹo/câu hỏi cụ thể -> trả lời đúng trọng tâm câu hỏi đó.
3. TRÌNH BÀY SẠCH ĐẸP, ĐẦY ĐỦ:
   • Viết trọn vẹn câu chữ bằng tiếng Việt tự nhiên, dùng gạch đầu dòng • hoặc Bước 1, Bước 2..., tuyệt đối không dùng ký tự markdown ** hay #.
''';

    final text = await _postGenerateContent(
      apiKey: apiKey,
      models: AppConfig.geminiChatModels,
      timeout: const Duration(seconds: 25),
      body: {
        'systemInstruction': {
          'parts': [
            {'text': systemText},
          ],
        },
        'contents': contents,
        'generationConfig': {'temperature': 0.25, 'maxOutputTokens': 2048},
      },
    );
    return text.trim();
  }

  static const _allergyKeywords = <String, List<String>>{
    'hải sản': ['tôm'],
    'trứng': ['trứng'],
    'đậu nành': ['đậu phụ'],
    'thịt heo': ['ba chỉ', 'thịt heo'],
    'hành': ['hành', 'tỏi'],
    'ngò': ['ngò'],
    'nấm': ['nấm'],
  };

  bool _violatesAllergies(RecipeModel recipe, List<String> allergies) {
    for (final allergy in allergies) {
      final normAllergy = allergy.toLowerCase();
      for (final ing in recipe.ingredientNames) {
        final normIng = ing.toLowerCase();
        if (normIng.contains(normAllergy)) return true;
        for (final entry in _allergyKeywords.entries) {
          if (normAllergy.contains(entry.key) &&
              entry.value.any(normIng.contains)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  List<RecipeModel> _generateSmartDemoRecipes({
    required List<DetectedIngredient> ingredients,
    required UserPreferences preferences,
    required List<String> urgentPantryNames,
  }) {
    final availableNames = <String>{
      ...ingredients.map((e) => e.name),
      ...urgentPantryNames,
    }.toList();

    final safeRecipes = SeedDataService.initialRecipes().where((recipe) {
      if (_violatesAllergies(recipe, preferences.allergies)) return false;
      if (preferences.dietTypes.contains('Ăn chay') &&
          !recipe.dietTags.contains('Ăn chay')) {
        return false;
      }
      return true;
    }).toList();

    final scored = safeRecipes.map((recipe) {
      final match = IngredientMatcher.calculateMatchPercent(
        recipe.ingredientNames,
        availableNames,
      );
      final dietBonus =
          preferences.dietTypes.where(recipe.dietTags.contains).length * 10;
      return MapEntry(
        recipe.copyWith(
          isAiGenerated: true,
          servings: preferences.servings,
          aiMatchPercent: match,
        ),
        match + dietBonus,
      );
    }).toList()..sort((a, b) => b.value.compareTo(a.value));

    final mainNames = ingredients.take(4).map((e) => e.name).toList();
    final customTitle = mainNames.length >= 2
        ? '${mainNames[0]} kết hợp ${mainNames.sublist(1).join(", ")} kiểu ${preferences.dietType}'
        : '${mainNames.first} chế biến nhanh chuẩn vị nhà';

    final customRecipe = RecipeModel(
      id: 'ai_demo_${DateTime.now().millisecondsSinceEpoch}',
      title: customTitle,
      description:
          'Công thức được thiết kế riêng cho ${preferences.servings} người ăn theo chế độ "${preferences.dietType}" (${preferences.spicyLevel}), tận dụng trọn vẹn 100% nguyên liệu bạn vừa xác nhận.',
      emoji: '✨',
      mealCategory: preferences.dietType == 'Ăn chay'
          ? 'Ăn chay'
          : (preferences.dietType == 'Eat Clean'
                ? 'Eat Clean'
                : 'Món xào / luộc'),
      dietTags: [preferences.dietType, 'Chống lãng phí'],
      prepTimeMinutes: 8,
      cookTimeMinutes: 12,
      difficulty: 'Dễ',
      servings: preferences.servings,
      aiMatchPercent: 100,
      isAiGenerated: true,
      nutrition: NutritionInfo(
        calories: preferences.dietType.contains('Giảm cân') ? 260 : 340,
        proteinGrams: 24,
        carbsGrams: 22,
        fatGrams: 12,
      ),
      ingredients: [
        ...ingredients.map(
          (e) => RecipeIngredient(name: e.name, amount: e.quantity),
        ),
        RecipeIngredient(
          name: preferences.dietType == 'Ăn chay' ? 'Nước tương' : 'Nước mắm',
          amount: '1.5 muỗng canh',
        ),
        const RecipeIngredient(name: 'Tỏi', amount: '2 tép'),
      ],
      steps: [
        CookingStep(
          stepNumber: 1,
          title: 'Sơ chế nguyên liệu vừa quét',
          instruction:
              'Rửa sạch và thái miếng vừa ăn các nguyên liệu: ${ingredients.map((e) => e.name).join(", ")}. Ướp nhẹ gia vị cơ bản trong 5 phút.',
          timerMinutes: 5,
        ),
        CookingStep(
          stepNumber: 2,
          title: 'Chế biến giữ trọn độ tươi ngọt',
          instruction:
              'Phi thơm tỏi với 1 muỗng dầu ăn, cho nguyên liệu lâu chín vào đảo săn trước, tiếp theo cho phần rau củ vào đảo đều trên lửa vừa (${preferences.spicyLevel}).',
          timerMinutes: 8,
        ),
        const CookingStep(
          stepNumber: 3,
          title: 'Cân chỉnh gia vị & trình bày',
          instruction:
              'Nêm nếm lại vừa khẩu vị, rắc chút tiêu xay và dùng nóng ngay để giữ tối đa dưỡng chất.',
        ),
      ],
      chefTip:
          'Món ăn này giúp bạn giải quyết gọn nguyên liệu sẵn có trong bếp mà không cần đi chợ mua thêm.',
      createdAt: DateTime.now(),
    );

    return [customRecipe, ...scored.take(3).map((e) => e.key)];
  }

  String _answerDemoChefQuestion(
    RecipeModel recipe,
    String question,
    UserPreferences preferences,
  ) {
    final q = question.toLowerCase();
    if (q.contains('thay') || q.contains('không có') || q.contains('hết')) {
      return 'Với món "${recipe.title}", nếu hết gia vị/nguyên liệu phụ đó bạn hoàn toàn có thể thay nước mắm bằng nước tương (xì dầu), dầu hào bằng chút hạt nêm + nửa muỗng đường, hoặc thay hành lá bằng ngò rí mà vẫn giữ được vị ngon hài hòa nhé!';
    }
    if (q.contains('người') || q.contains('khẩu phần') || q.contains('nhân')) {
      return 'Công thức gốc đang tính cho ${recipe.servings} người ăn. Khi tăng/giảm số người, bạn nhân tỷ lệ nguyên liệu chính tương ứng, nhưng lượng gia vị mặn (nước mắm, muối) chỉ nên tăng khoảng 70-80% rồi nếm lại để tránh bị mặn nhé!';
    }
    if (q.contains('bảo quản') ||
        q.contains('tủ lạnh') ||
        q.contains('để qua đêm')) {
      return 'Bạn có thể cho món "${recipe.title}" vào hộp kín sau khi nguội hoàn toàn và bảo quản ngăn mát tủ lạnh từ 1–2 ngày. Khi ăn chỉ cần hâm nóng kỹ lại khoảng 3–4 phút là ngon như mới nấu.';
    }
    return 'Mẹo cho món "${recipe.title}" theo chế độ ${preferences.dietType}: Bạn nên sơ chế ráo nước nguyên liệu trước khi nấu, giữ lửa vừa và nêm gia vị từ nhạt đến đậm để giữ vị ngọt tự nhiên.';
  }

  String _answerDemoGeneralChat({
    required String question,
    required UserPreferences preferences,
    required List<String> pantryItems,
    required List<String> urgentItems,
  }) {
    final q = question.toLowerCase();
    final avoidNote = preferences.allergies.isEmpty
        ? ''
        : '\n• Đã loại trừ hoàn toàn: ${preferences.allergies.join(", ")}.';

    if (q.contains('hôm nay ăn gì') ||
        q.contains('tủ lạnh') ||
        q.contains('giải cứu') ||
        q.contains('hết hạn') ||
        q.contains('gợi ý')) {
      final urgentStr = urgentItems.isNotEmpty
          ? 'Ưu tiên dùng sớm: **${urgentItems.join(", ")}**.\n'
          : '';
      final pantryStr = pantryItems.isNotEmpty
          ? 'Dựa trên tủ lạnh hiện có (${pantryItems.join(", ")}), mình gợi ý thực đơn cho ${preferences.servings} người theo chế độ ${preferences.dietType}:\n'
          : 'Gợi ý thực đơn nhanh cho ${preferences.servings} người theo chế độ ${preferences.dietType}:\n';
      return '$pantryStr$urgentStr'
          '• Món chính: Đậu phụ sốt cà chua đậm đà hoặc Ức gà áp chảo nấm.\n'
          '• Món canh: Canh cà chua trứng vân mây thanh mát (10 phút).\n'
          '• Mẹo: Bạn có thể bấm sang tab **Quét AI** để chụp thêm nguyên liệu nhận công thức chi tiết kèm hẹn giờ nhé!$avoidNote';
    }

    if (q.contains('eat clean') ||
        q.contains('giảm cân') ||
        q.contains('calo') ||
        q.contains('tăng cơ') ||
        q.contains('thực đơn')) {
      return 'Gợi ý thực đơn 1 ngày chuẩn **${preferences.dietType}** (~1.500–1.700 kcal):\n'
          '• Sáng: Trứng cuộn rau củ ít dầu + 1 củ khoai lang nhỏ (~380 kcal).\n'
          '• Trưa: Ức gà áp chảo bông cải xanh & nấm đùi gà + cơm gạo lứt (~520 kcal).\n'
          '• Tối: Đậu phụ áp chảo sốt cà chua nhẹ + canh rau xanh (~420 kcal).\n'
          '• Lưu ý: Hạn chế chiên ngập dầu, ưu tiên áp chảo, hấp hoặc luộc để giữ tối đa dinh dưỡng.$avoidNote';
    }

    if (q.contains('tanh') ||
        q.contains('sơ chế') ||
        q.contains('bảo quản') ||
        q.contains('mẹo')) {
      return 'Mẹo bếp nhanh giúp giữ thực phẩm tươi ngon & khử mùi hiệu quả:\n'
          '• Khử mùi tanh thịt/cá: Rửa nhanh với nước muối loãng pha chút gừng đập dập hoặc nước cốt chanh trong 3 phút rồi thấm khô.\n'
          '• Bảo quản rau xanh tươi 5–7 ngày: Nhặt bỏ lá úa, để thật ráo nước rồi bọc giấy thấm trước khi cho vào hộp kín ngăn mát.\n'
          '• Đậu phụ dùng chưa hết: Ngâm ngập trong tô nước lọc sạch, thay nước mỗi ngày sẽ giữ được 2–3 ngày không bị chua.';
    }

    return 'Chào bạn! Với hồ sơ **${preferences.dietType}** (${preferences.servings} người ăn, ${preferences.spicyLevel}), mình có thể giúp bạn:\n'
        '• Lên thực đơn từ nguyên liệu đang có trong tủ lạnh.\n'
        '• Gợi ý thay thế gia vị hoặc điều chỉnh định lượng calo.\n'
        '• Chia sẻ mẹo sơ chế, bảo quản chống lãng phí thực phẩm.';
  }

  String _extractCandidateText(String responseBody) {
    final decoded = jsonDecode(responseBody) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception(
        'Gemini AI không trả về kết quả. Vui lòng thử lại với ảnh rõ nét hơn.',
      );
    }
    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) {
      throw Exception('Phản hồi từ Gemini AI trống.');
    }
    final buffer = StringBuffer();
    for (final rawPart in parts) {
      if (rawPart is! Map) continue;
      if (rawPart['thought'] == true) continue;
      final chunk = rawPart['text'] as String?;
      if (chunk != null && chunk.isNotEmpty) {
        buffer.write(chunk);
      }
    }
    final result = buffer.toString().trim();
    if (result.isEmpty) {
      throw Exception('Phản hồi từ Gemini AI trống.');
    }
    return result;
  }

  String _extractGeminiError(String responseBody, int statusCode) {
    try {
      final decoded = jsonDecode(responseBody) as Map<String, dynamic>;
      final msg =
          (decoded['error'] as Map<String, dynamic>?)?['message'] as String?;
      if (statusCode == 400 || statusCode == 403) {
        return 'Gemini API Key không hợp lệ hoặc chưa được cấp quyền ($statusCode): ${msg ?? ""}';
      }
      if (statusCode == 429) {
        return 'Đã vượt giới hạn lượt gọi miễn phí mỗi phút của Gemini API (429). Vui lòng đợi vài giây rồi thử lại.';
      }
      if (statusCode == 503 ||
          (msg != null &&
              (msg.toLowerCase().contains('high demand') ||
                  msg.toLowerCase().contains('overloaded')))) {
        return 'Máy chủ Gemini AI đang quá tải tạm thời (503). Vui lòng thử gửi lại sau vài giây.';
      }
      return msg ?? 'Lỗi kết nối Gemini API (Mã $statusCode).';
    } catch (_) {
      return 'Lỗi kết nối Gemini API (Mã $statusCode).';
    }
  }
}
