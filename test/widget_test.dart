import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nhandienmonan/core/utils/ingredient_matcher.dart';
import 'package:nhandienmonan/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Kiểm thử logic IngredientMatcher', () {
    test('Tính đúng tỷ lệ % khớp nguyên liệu và bỏ qua gia vị cơ bản', () {
      final percent = IngredientMatcher.calculateMatchPercent(
        ['Đậu phụ', 'Cà chua', 'Thịt ba chỉ', 'Nước mắm', 'Hạt nêm'],
        ['Đậu phụ', 'Cà chua'],
      );
      expect(percent, 67);
    });

    test('Tìm kiếm tiếng Việt khớp đúng từ, không khớp nhầm từ ghép', () {
      expect(
        IngredientMatcher.matchesSearchQuery(
          'Thịt ba chỉ mềm rục lên màu cánh gián',
          'cá',
        ),
        isFalse,
      );
      expect(IngredientMatcher.matchesSearchQuery('Cà chua', 'cá'), isFalse);
      expect(
        IngredientMatcher.matchesSearchQuery('Cá hồi áp chảo bơ tỏi', 'cá'),
        isTrue,
      );
      expect(
        IngredientMatcher.matchesSearchQuery('Cá hồi áp chảo bơ tỏi', 'ca hoi'),
        isTrue,
      );
    });
  });

  testWidgets(
    'Luồng MVVM đầy đủ: Đăng nhập nhanh & chuyển qua 5 màn hình chính',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SmartFoodApp());
      await tester.pumpAndSettle();

      expect(find.text('Bếp Thông Minh AI'), findsOneWidget);
      expect(find.text('Truy cập nhanh (Demo 2 phân quyền)'), findsNothing);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'user@bepthongminh.vn');
      await tester.enterText(fields.at(1), '123456');
      await tester.tap(find.text('Đăng nhập'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Xin chào,'), findsOneWidget);

      await tester.tap(find.text('Quét AI'));
      await tester.pumpAndSettle();
      expect(find.text('Nhận diện Thực phẩm AI'), findsOneWidget);

      await tester.tap(find.text('Tủ lạnh'));
      await tester.pumpAndSettle();
      expect(find.text('Tủ lạnh & Giỏ đi chợ'), findsOneWidget);

      await tester.tap(find.text('Đã lưu'));
      await tester.pumpAndSettle();
      expect(find.text('Đã lưu & Lịch sử AI'), findsOneWidget);

      await tester.tap(find.text('Hồ sơ'));
      await tester.pumpAndSettle();
      expect(find.text('Hồ sơ & Tùy chỉnh'), findsOneWidget);

      expect(find.text('Hỏi AI'), findsOneWidget);
      await tester.tap(find.text('Hỏi AI'));
      await tester.pumpAndSettle();
      expect(find.text('Trợ lý Đầu bếp AI'), findsOneWidget);
    },
  );

  testWidgets(
    'Đăng ký tài khoản mới từ trạng thái ban đầu không lỗi kiểu Map',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SmartFoodApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Đăng ký miễn phí'));
      await tester.pumpAndSettle();
      expect(find.text('Tạo tài khoản mới'), findsOneWidget);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'thanh');
      await tester.enterText(fields.at(1), 'thanh@gmail.com');
      await tester.enterText(fields.at(2), '123456');

      await tester.tap(find.text('Đăng ký miễn phí'));
      await tester.pumpAndSettle();

      expect(find.text('Cá nhân hóa Bếp của bạn'), findsOneWidget);
    },
  );
}
