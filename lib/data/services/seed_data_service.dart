import '../models/ingredient_model.dart';
import '../models/pantry_item_model.dart';
import '../models/recipe_model.dart';

class SampleBasketPreset {
  final String id;
  final String title;
  final String subtitle;
  final String emoji;
  final List<DetectedIngredient> ingredients;

  const SampleBasketPreset({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.ingredients,
  });
}

class SeedDataService {
  SeedDataService._();

  static List<SampleBasketPreset> get sampleBaskets => [
    const SampleBasketPreset(
      id: 'basket_family',
      title: 'Rổ đi chợ Gia đình Việt',
      subtitle: 'Thịt ba chỉ, Trứng gà, Cà chua, Đậu phụ, Hành lá',
      emoji: '🧺',
      ingredients: [
        DetectedIngredient(
          id: 'ing_1',
          name: 'Thịt ba chỉ',
          quantity: '300g',
          category: 'Thịt & Gia cầm',
          freshness: 'Tươi ngon',
          confidence: 0.97,
        ),
        DetectedIngredient(
          id: 'ing_2',
          name: 'Trứng gà',
          quantity: '4 quả',
          category: 'Trứng & Đậu phụ',
          freshness: 'Tươi mới',
          confidence: 0.98,
        ),
        DetectedIngredient(
          id: 'ing_3',
          name: 'Cà chua',
          quantity: '3 quả',
          category: 'Rau củ quả',
          freshness: 'Chín đỏ - Nên nấu sớm',
          confidence: 0.96,
          isUrgent: true,
        ),
        DetectedIngredient(
          id: 'ing_4',
          name: 'Đậu phụ',
          quantity: '2 bìa',
          category: 'Trứng & Đậu phụ',
          freshness: 'Dùng trong ngày',
          confidence: 0.94,
          isUrgent: true,
        ),
        DetectedIngredient(
          id: 'ing_5',
          name: 'Hành lá',
          quantity: '1 bó nhỏ',
          category: 'Rau củ quả',
          freshness: 'Tươi xanh',
          confidence: 0.93,
        ),
      ],
    ),
    const SampleBasketPreset(
      id: 'basket_eatclean',
      title: 'Combo Eat Clean & Giữ dáng',
      subtitle: 'Ức gà, Bông cải xanh, Nấm đùi gà, Cà rốt, Trứng',
      emoji: '🥗',
      ingredients: [
        DetectedIngredient(
          id: 'ec_1',
          name: 'Ức gà',
          quantity: '250g',
          category: 'Thịt & Gia cầm',
          freshness: 'Tươi ngon',
          confidence: 0.97,
        ),
        DetectedIngredient(
          id: 'ec_2',
          name: 'Bông cải xanh',
          quantity: '1 bông',
          category: 'Rau củ quả',
          freshness: 'Tươi xanh',
          confidence: 0.96,
        ),
        DetectedIngredient(
          id: 'ec_3',
          name: 'Nấm đùi gà',
          quantity: '200g',
          category: 'Nấm',
          freshness: 'Tươi ngon',
          confidence: 0.95,
        ),
        DetectedIngredient(
          id: 'ec_4',
          name: 'Cà rốt',
          quantity: '1 củ',
          category: 'Rau củ quả',
          freshness: 'Còn tươi',
          confidence: 0.95,
        ),
        DetectedIngredient(
          id: 'ec_5',
          name: 'Trứng gà',
          quantity: '2 quả',
          category: 'Trứng & Đậu phụ',
          freshness: 'Tươi mới',
          confidence: 0.98,
        ),
      ],
    ),
    const SampleBasketPreset(
      id: 'basket_vegan',
      title: 'Ngăn rau nấm Thanh đạm (Chay)',
      subtitle: 'Đậu phụ, Nấm đùi gà, Cải thìa, Cà chua, Cà rốt',
      emoji: '🍄',
      ingredients: [
        DetectedIngredient(
          id: 'vg_1',
          name: 'Đậu phụ',
          quantity: '3 bìa',
          category: 'Trứng & Đậu phụ',
          freshness: 'Cần dùng trong ngày',
          confidence: 0.96,
          isUrgent: true,
        ),
        DetectedIngredient(
          id: 'vg_2',
          name: 'Nấm đùi gà',
          quantity: '250g',
          category: 'Nấm',
          freshness: 'Tươi ngon',
          confidence: 0.95,
        ),
        DetectedIngredient(
          id: 'vg_3',
          name: 'Cải thìa',
          quantity: '1 bó',
          category: 'Rau củ quả',
          freshness: 'Hơi héo nhẹ - Nên dùng gấp',
          confidence: 0.92,
          isUrgent: true,
        ),
        DetectedIngredient(
          id: 'vg_4',
          name: 'Cà chua',
          quantity: '2 quả',
          category: 'Rau củ quả',
          freshness: 'Tươi ngon',
          confidence: 0.96,
        ),
        DetectedIngredient(
          id: 'vg_5',
          name: 'Cà rốt',
          quantity: '1 củ',
          category: 'Rau củ quả',
          freshness: 'Tươi ngon',
          confidence: 0.94,
        ),
      ],
    ),
  ];

  static List<PantryItemModel> initialPantryItems() {
    final now = DateTime.now();
    return [
      PantryItemModel(
        id: 'pantry_1',
        name: 'Cà chua',
        quantity: '3 quả',
        category: 'Rau củ quả',
        expiryDaysLeft: 1,
        isManualUrgent: true,
        addedAt: now.subtract(const Duration(days: 3)),
      ),
      PantryItemModel(
        id: 'pantry_2',
        name: 'Đậu phụ',
        quantity: '2 bìa',
        category: 'Trứng & Đậu phụ',
        expiryDaysLeft: 1,
        isManualUrgent: true,
        addedAt: now.subtract(const Duration(days: 1)),
      ),
      PantryItemModel(
        id: 'pantry_3',
        name: 'Trứng gà',
        quantity: '6 quả',
        category: 'Trứng & Đậu phụ',
        expiryDaysLeft: 7,
        addedAt: now.subtract(const Duration(days: 2)),
      ),
      PantryItemModel(
        id: 'pantry_4',
        name: 'Hành lá',
        quantity: '1 bó',
        category: 'Rau củ quả',
        expiryDaysLeft: 3,
        addedAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }

  static List<RecipeModel> initialRecipes() {
    final baseDate = DateTime(2026, 11, 20);
    return [
      RecipeModel(
        id: 'rec_1',
        title: 'Đậu phụ nhồi thịt sốt cà chua',
        description:
            'Món mặn quốc dân đưa cơm với vỏ đậu vàng giòn thấm đẫm sốt cà chua chua ngọt tự nhiên.',
        emoji: '🍅',
        mealCategory: 'Món mặn',
        dietTags: const ['Bình thường', 'Giàu đạm (Tăng cơ)'],
        prepTimeMinutes: 15,
        cookTimeMinutes: 20,
        difficulty: 'Dễ',
        servings: 3,
        nutrition: const NutritionInfo(
          calories: 410,
          proteinGrams: 26,
          carbsGrams: 18,
          fatGrams: 24,
        ),
        ingredients: const [
          RecipeIngredient(name: 'Đậu phụ', amount: '3 bìa'),
          RecipeIngredient(name: 'Thịt ba chỉ', amount: '200g (băm nhỏ)'),
          RecipeIngredient(name: 'Cà chua', amount: '3 quả chín'),
          RecipeIngredient(name: 'Hành lá', amount: '2 nhánh'),
          RecipeIngredient(
            name: 'Mộc nhĩ',
            amount: '2 tai nhỏ',
            isOptional: true,
          ),
          RecipeIngredient(name: 'Nước mắm', amount: '1.5 muỗng canh'),
          RecipeIngredient(name: 'Hạt nêm', amount: '1 muỗng cà phê'),
        ],
        steps: const [
          CookingStep(
            stepNumber: 1,
            title: 'Sơ chế & ướp nhân thịt',
            instruction:
                'Thịt ba chỉ băm nhuyễn trộn cùng đầu hành băm, 1 muỗng cà phê hạt nêm và chút tiêu. Cà chua thái hạt lựu.',
            timerMinutes: 5,
          ),
          CookingStep(
            stepNumber: 2,
            title: 'Nhồi đậu & chiên vàng',
            instruction:
                'Cắt đôi bìa đậu phụ, khoét nhẹ phần ruột trắng trộn vào nhân thịt rồi nhồi đầy vào miếng đậu. Áp chảo vàng đều các mặt.',
            timerMinutes: 8,
          ),
          CookingStep(
            stepNumber: 3,
            title: 'Rim sốt cà chua đậm đà',
            instruction:
                'Phi thơm hành tím, xào mềm cà chua với chút nước lọc tạo sốt sánh, nêm nước mắm rồi xếp đậu vào rim lửa nhỏ cho thấm.',
            timerMinutes: 10,
          ),
        ],
        chefTip:
            'Chiên sơ mặt đậu trước khi khoét ruột giúp miếng đậu dai chắc, không bị vỡ khi nhồi nhân.',
        createdAt: baseDate,
      ),
      RecipeModel(
        id: 'rec_2',
        title: 'Canh cà chua trứng vân mây',
        description:
            'Món canh thanh mát nấu siêu tốc trong 10 phút, giải cứu cà chua chín và trứng gà sẵn có trong tủ lạnh.',
        emoji: '🥣',
        mealCategory: 'Món canh',
        dietTags: const ['Bình thường', 'Eat Clean', 'Giảm cân (Low Calorie)'],
        prepTimeMinutes: 5,
        cookTimeMinutes: 7,
        difficulty: 'Dễ',
        servings: 2,
        nutrition: const NutritionInfo(
          calories: 165,
          proteinGrams: 12,
          carbsGrams: 9,
          fatGrams: 9,
        ),
        ingredients: const [
          RecipeIngredient(name: 'Trứng gà', amount: '2 quả'),
          RecipeIngredient(name: 'Cà chua', amount: '2 quả'),
          RecipeIngredient(name: 'Hành lá', amount: '2 nhánh'),
          RecipeIngredient(name: 'Ngò rí', amount: '1 ít', isOptional: true),
          RecipeIngredient(name: 'Hạt nêm', amount: '1.5 muỗng cà phê'),
          RecipeIngredient(name: 'Dầu ăn', amount: '1 muỗng cà phê'),
        ],
        steps: const [
          CookingStep(
            stepNumber: 1,
            title: 'Xào cà chua lên màu đẹp',
            instruction:
                'Cà chua bổ múi cau. Phi thơm đầu hành trắng với 1 muỗng dầu ăn, cho cà chua vào xào mềm để ra màu đỏ cam tự nhiên.',
            timerMinutes: 3,
          ),
          CookingStep(
            stepNumber: 2,
            title: 'Đun sôi nước canh & tạo vân mây',
            instruction:
                'Thêm 600ml nước lọc đun sôi, nêm hạt nêm vừa miệng. Đánh tan trứng gà rồi rót từ từ theo vòng tròn một chiều để tạo vân mây mềm mịn.',
            timerMinutes: 4,
          ),
          CookingStep(
            stepNumber: 3,
            title: 'Hoàn thiện & thưởng thức',
            instruction:
                'Tắt bếp ngay khi trứng vừa chín tới, rắc hành lá cắt nhỏ và chút tiêu xay lên trên.',
          ),
        ],
        chefTip:
            'Khuấy nước canh xoáy nhẹ theo 1 chiều trước khi rót trứng sẽ tạo ra các dải vân mây mỏng đẹp mắt, nước canh không bị tanh.',
        createdAt: baseDate.add(const Duration(days: 1)),
      ),
      RecipeModel(
        id: 'rec_3',
        title: 'Thịt ba chỉ kho trứng lòng đào nước dừa',
        description:
            'Thịt ba chỉ mềm rục lên màu cánh gián óng ả, quyện cùng trứng gà béo bùi chuẩn vị cơm nhà.',
        emoji: '🥩',
        mealCategory: 'Món mặn',
        dietTags: const ['Bình thường', 'Keto (Ít tinh bột)'],
        prepTimeMinutes: 15,
        cookTimeMinutes: 35,
        difficulty: 'Trung bình',
        servings: 4,
        nutrition: const NutritionInfo(
          calories: 520,
          proteinGrams: 28,
          carbsGrams: 12,
          fatGrams: 39,
        ),
        ingredients: const [
          RecipeIngredient(name: 'Thịt ba chỉ', amount: '400g'),
          RecipeIngredient(name: 'Trứng gà', amount: '4 quả'),
          RecipeIngredient(
            name: 'Nước dừa tươi',
            amount: '300ml',
            isOptional: true,
          ),
          RecipeIngredient(name: 'Hành tím', amount: '3 củ'),
          RecipeIngredient(name: 'Nước mắm', amount: '3 muỗng canh'),
          RecipeIngredient(name: 'Đường', amount: '1 muỗng canh'),
        ],
        steps: const [
          CookingStep(
            stepNumber: 1,
            title: 'Ướp thịt & luộc trứng',
            instruction:
                'Thịt ba chỉ thái miếng vuông vừa ăn, ướp với hành tím băm, nước mắm và tiêu. Luộc chín trứng gà trong 7 phút rồi bóc vỏ.',
            timerMinutes: 15,
          ),
          CookingStep(
            stepNumber: 2,
            title: 'Thắng nước màu & săn thịt',
            instruction:
                'Thắng 1 muỗng đường đến màu cánh gián, cho thịt đã ướp vào đảo săn đều các mặt.',
            timerMinutes: 5,
          ),
          CookingStep(
            stepNumber: 3,
            title: 'Kho liu riu thấm vị',
            instruction:
                'Đổ nước dừa tươi (hoặc nước ấm) xâm xấp mặt thịt, thả trứng vào kho lửa liu riu đến khi nước kho sánh nhẹ.',
            timerMinutes: 25,
          ),
        ],
        chefTip:
            'Vớt bọt trong 5 phút đầu khi nước sôi và không đậy kín nắp nồi để nước kho trong veo, thịt bóng đẹp.',
        createdAt: baseDate.add(const Duration(days: 2)),
      ),
      RecipeModel(
        id: 'rec_4',
        title: 'Ức gà áp chảo bông cải xanh & nấm đùi gà',
        description:
            'Thực đơn chuẩn Eat Clean giàu đạm, ít béo, giữ trọn độ mọng nước của ức gà và vị ngọt giòn từ rau nấm.',
        emoji: '🥦',
        mealCategory: 'Eat Clean',
        dietTags: const [
          'Eat Clean',
          'Giảm cân (Low Calorie)',
          'Giàu đạm (Tăng cơ)',
          'Keto (Ít tinh bột)',
        ],
        prepTimeMinutes: 10,
        cookTimeMinutes: 12,
        difficulty: 'Dễ',
        servings: 2,
        nutrition: const NutritionInfo(
          calories: 310,
          proteinGrams: 38,
          carbsGrams: 14,
          fatGrams: 9,
        ),
        ingredients: const [
          RecipeIngredient(name: 'Ức gà', amount: '250g'),
          RecipeIngredient(name: 'Bông cải xanh', amount: '200g'),
          RecipeIngredient(name: 'Nấm đùi gà', amount: '150g'),
          RecipeIngredient(name: 'Cà rốt', amount: '1/2 củ', isOptional: true),
          RecipeIngredient(name: 'Tỏi', amount: '3 tép'),
          RecipeIngredient(name: 'Dầu hào', amount: '1 muỗng canh'),
        ],
        steps: const [
          CookingStep(
            stepNumber: 1,
            title: 'Ướp ức gà mềm mọng',
            instruction:
                'Ức gà khứa nhẹ bề mặt, ướp chút muối, tiêu và 1 muỗng cà phê dầu ăn để khóa ẩm trong 10 phút.',
            timerMinutes: 10,
          ),
          CookingStep(
            stepNumber: 2,
            title: 'Áp chảo ức gà vàng cạnh',
            instruction:
                'Làm nóng chảo chống dính lửa vừa, áp chảo mỗi mặt ức gà khoảng 3-4 phút kèm 2 tép tỏi đập dập cho dậy mùi thơm.',
            timerMinutes: 7,
          ),
          CookingStep(
            stepNumber: 3,
            title: 'Xào nhanh bông cải & nấm',
            instruction:
                'Trần sơ bông cải xanh 1 phút cho xanh giòn, sau đó xào nhanh cùng nấm đùi gà thái lát và 1 muỗng dầu hào trên lửa lớn.',
            timerMinutes: 5,
          ),
        ],
        chefTip:
            'Sau khi áp chảo, để miếng ức gà nghỉ 3 phút trên thớt trước khi thái lát để nước ngọt không bị chảy ra ngoài.',
        createdAt: baseDate.add(const Duration(days: 3)),
      ),
      RecipeModel(
        id: 'rec_5',
        title: 'Đậu phụ sốt cà chua chay thanh đạm',
        description:
            'Món chay giản dị, dễ nấu từ nguyên liệu rẻ tiền nhưng cực kỳ bắt cơm và tốt cho tim mạch.',
        emoji: '🌱',
        mealCategory: 'Ăn chay',
        dietTags: const [
          'Ăn chay',
          'Eat Clean',
          'Giảm cân (Low Calorie)',
          'Bình thường',
        ],
        prepTimeMinutes: 8,
        cookTimeMinutes: 12,
        difficulty: 'Dễ',
        servings: 2,
        nutrition: const NutritionInfo(
          calories: 240,
          proteinGrams: 16,
          carbsGrams: 14,
          fatGrams: 13,
        ),
        ingredients: const [
          RecipeIngredient(name: 'Đậu phụ', amount: '3 bìa'),
          RecipeIngredient(name: 'Cà chua', amount: '3 quả'),
          RecipeIngredient(name: 'Hành lá', amount: '2 nhánh'),
          RecipeIngredient(name: 'Nước tương', amount: '1.5 muỗng canh'),
          RecipeIngredient(name: 'Đường', amount: '1/2 muỗng cà phê'),
        ],
        steps: const [
          CookingStep(
            stepNumber: 1,
            title: 'Áp chảo đậu phụ vàng giòn',
            instruction:
                'Thái đậu phụ thành khối vuông vừa ăn, thấm khô nước rồi áp chảo ít dầu cho vàng đều hai mặt.',
            timerMinutes: 6,
          ),
          CookingStep(
            stepNumber: 2,
            title: 'Nấu sốt cà chua sánh mịn',
            instruction:
                'Xào nhuyễn cà chua thái nhỏ với nước tương, chút đường và 50ml nước lọc tạo hỗn hợp sốt đỏ sánh.',
            timerMinutes: 4,
          ),
          CookingStep(
            stepNumber: 3,
            title: 'Đảo đậu thấm sốt',
            instruction:
                'Cho đậu phụ vào đảo nhẹ tay trên lửa nhỏ 3 phút cho ngấm sốt, thêm hành lá (hoặc ngò rí nếu ăn thuần chay).',
            timerMinutes: 3,
          ),
        ],
        chefTip:
            'Thấm khô bề mặt đậu phụ bằng giấy ăn trước khi cho vào chảo giúp không bị bắn dầu và vỏ đậu giòn nhanh hơn.',
        createdAt: baseDate.add(const Duration(days: 4)),
      ),
      RecipeModel(
        id: 'rec_6',
        title: 'Nấm đùi gà xào cải thìa sốt dầu hào chay',
        description:
            'Cải thìa xanh mướt giòn ngọt kết hợp nấm đùi gà dai giòn sần sật, hoàn thành chỉ trong 12 phút.',
        emoji: '🥬',
        mealCategory: 'Món xào / luộc',
        dietTags: const [
          'Ăn chay',
          'Eat Clean',
          'Giảm cân (Low Calorie)',
          'Keto (Ít tinh bột)',
        ],
        prepTimeMinutes: 7,
        cookTimeMinutes: 6,
        difficulty: 'Dễ',
        servings: 2,
        nutrition: const NutritionInfo(
          calories: 155,
          proteinGrams: 8,
          carbsGrams: 16,
          fatGrams: 6,
        ),
        ingredients: const [
          RecipeIngredient(name: 'Nấm đùi gà', amount: '200g'),
          RecipeIngredient(name: 'Cải thìa', amount: '300g'),
          RecipeIngredient(name: 'Cà rốt', amount: '1/2 củ'),
          RecipeIngredient(name: 'Tỏi', amount: '3 tép'),
          RecipeIngredient(name: 'Nước tương', amount: '1 muỗng canh'),
        ],
        steps: const [
          CookingStep(
            stepNumber: 1,
            title: 'Sơ chế & chần rau xanh',
            instruction:
                'Tách bẹ cải thìa rửa sạch, chần nhanh trong nước sôi có nhúm muối khoảng 45 giây rồi vớt ra để ráo.',
            timerMinutes: 2,
          ),
          CookingStep(
            stepNumber: 2,
            title: 'Xào nấm và cà rốt lửa lớn',
            instruction:
                'Phi thơm tỏi băm, cho nấm đùi gà thái lát dọc và cà rốt tỉa hoa vào xào lửa lớn cho săn thơm.',
            timerMinutes: 3,
          ),
          CookingStep(
            stepNumber: 3,
            title: 'Kết hợp cải thìa & nước sốt',
            instruction:
                'Cho cải thìa vào đảo đều cùng nước tương và chút tiêu xay trong 1 phút rồi trình bày ra đĩa.',
            timerMinutes: 1,
          ),
        ],
        chefTip:
            'Xào nấm trên lửa lớn giúp nấm xém cạnh thơm lừng mà không bị tiết quá nhiều nước làm nhũn rau.',
        createdAt: baseDate.add(const Duration(days: 5)),
      ),
      RecipeModel(
        id: 'rec_7',
        title: 'Trứng cuộn rau củ dinh dưỡng bữa sáng',
        description:
            'Bữa sáng nhanh gọn trong 10 phút, tận dụng phần cà rốt, hành lá và trứng gà sẵn có trong bếp.',
        emoji: '🍳',
        mealCategory: 'Bữa sáng',
        dietTags: const [
          'Bình thường',
          'Eat Clean',
          'Keto (Ít tinh bột)',
          'Giàu đạm (Tăng cơ)',
        ],
        prepTimeMinutes: 5,
        cookTimeMinutes: 5,
        difficulty: 'Dễ',
        servings: 2,
        nutrition: const NutritionInfo(
          calories: 230,
          proteinGrams: 17,
          carbsGrams: 6,
          fatGrams: 15,
        ),
        ingredients: const [
          RecipeIngredient(name: 'Trứng gà', amount: '3 quả'),
          RecipeIngredient(name: 'Cà rốt', amount: '1/3 củ (băm nhỏ)'),
          RecipeIngredient(name: 'Hành lá', amount: '2 nhánh'),
          RecipeIngredient(name: 'Nước mắm', amount: '1/2 muỗng cà phê'),
        ],
        steps: const [
          CookingStep(
            stepNumber: 1,
            title: 'Đánh trứng cùng rau củ',
            instruction:
                'Đánh đều 3 quả trứng với cà rốt băm thật nhuyễn, hành lá thái nhỏ và nửa muỗng cà phê nước mắm.',
            timerMinutes: 2,
          ),
          CookingStep(
            stepNumber: 2,
            title: 'Tráng mỏng & cuộn nhiều lớp',
            instruction:
                'Quét lớp dầu mỏng lên chảo lửa nhỏ, đổ 1/3 lượng trứng tráng đều. Khi mặt trứng se lại thì cuộn tròn về một góc, tiếp tục đổ lớp kế tiếp.',
            timerMinutes: 4,
          ),
        ],
        chefTip:
            'Luôn giữ lửa nhỏ nhất khi cuộn để mặt ngoài vàng mịn mà bên trong trứng vẫn mềm ẩm không bị khô.',
        createdAt: baseDate.add(const Duration(days: 6)),
      ),
      RecipeModel(
        id: 'rec_8',
        title: 'Tôm tươi rim tỏi ớt mặn ngọt',
        description:
            'Tôm săn giòn, vỏ bóng mượt thấm vị mặn ngọt hài hòa, ăn kèm cơm nóng ngày mưa cực kỳ hấp dẫn.',
        emoji: '🦐',
        mealCategory: 'Món mặn',
        dietTags: const ['Bình thường', 'Giàu đạm (Tăng cơ)'],
        prepTimeMinutes: 10,
        cookTimeMinutes: 10,
        difficulty: 'Dễ',
        servings: 3,
        nutrition: const NutritionInfo(
          calories: 295,
          proteinGrams: 32,
          carbsGrams: 11,
          fatGrams: 12,
        ),
        ingredients: const [
          RecipeIngredient(name: 'Tôm tươi', amount: '300g'),
          RecipeIngredient(name: 'Tỏi', amount: '4 tép'),
          RecipeIngredient(name: 'Hành lá', amount: '2 nhánh'),
          RecipeIngredient(name: 'Nước mắm', amount: '2 muỗng canh'),
          RecipeIngredient(name: 'Đường', amount: '1 muỗng canh'),
        ],
        steps: const [
          CookingStep(
            stepNumber: 1,
            title: 'Làm sạch & ướp tôm',
            instruction:
                'Cắt râu tôm, rút chỉ lưng, rửa sạch để ráo rồi ướp với nửa muỗng hạt nêm và tiêu trong 8 phút.',
            timerMinutes: 8,
          ),
          CookingStep(
            stepNumber: 2,
            title: 'Rim tôm săn bóng với sốt mắm tỏi',
            instruction:
                'Phi vàng tỏi băm, cho tôm vào đảo lửa vừa đến khi chuyển màu đỏ cam thì rưới hỗn hợp nước mắm + đường vào rim sệt lại.',
            timerMinutes: 7,
          ),
        ],
        chefTip:
            'Không rim tôm quá lâu trên bếp vì thịt tôm sẽ bị khô cứng và teo nhỏ.',
        createdAt: baseDate.add(const Duration(days: 7)),
      ),
    ];
  }
}
