# Bếp Thông Minh AI — Ứng dụng Gợi ý Món ăn từ Hình ảnh Thực phẩm

Đồ án phát triển ứng dụng di động đa nền tảng với **Flutter**, **Firebase (Auth & Cloud Firestore)** và **Google Gemini API (Vision & Structured JSON)**, tuân thủ chặt chẽ kiến trúc **MVVM (Model – View – ViewModel)** kết hợp `Provider` + `ChangeNotifier` và tầng `Repository`.

---

## 1. Cấu trúc Kiến trúc MVVM (`lib/`)

```text
lib/
├── core/
│   ├── config/app_config.dart          # Cấu hình trung tâm Gemini 2.5 Flash & Firebase
│   ├── constants/app_constants.dart    # Danh mục chế độ ăn, dị ứng, gia vị cơ bản
│   ├── theme/app_theme.dart            # Giao diện Material 3
│   └── utils/ingredient_matcher.dart   # Thuật toán tính % khớp nguyên liệu
├── data/
│   ├── models/                         # Các lớp Model thuần (fromJson / toJson / copyWith)
│   ├── services/                       # FirebaseService, GeminiAiService, LocalStorageService, SeedDataService
│   └── repositories/                   # AuthRepository, RecipeRepository, AiChefRepository, PantryRepository
├── viewmodels/                         # Các lớp kế thừa ChangeNotifier (AuthVM, ScanVM, RecipeVM, PantryVM, ChatVM)
└── views/                              # Giao diện người dùng (lắng nghe dữ liệu từ ViewModel)
```

---

## 2. Chạy thử ngay lập tức (Chế độ Demo sẵn có)

Ứng dụng được thiết kế tự động chạy mượt ngay cả khi chưa gắn khóa API:

```bash
flutter pub get
flutter run
```

Tại màn hình Đăng nhập, bạn có thể đăng ký tài khoản mới hoặc đăng nhập bằng tài khoản có sẵn:
* **Tài khoản Demo cục bộ**: `user@bepthongminh.vn` / Mật khẩu: `123456`

---

## 3. Hướng dẫn gắn Google Gemini API Key thật (Miễn phí)

1. Truy cập **Google AI Studio** (`https://aistudio.google.com/apikey`), đăng nhập Gmail và bấm **Create API Key** (hoàn toàn miễn phí).
2. Mở file `lib/core/config/app_config.dart`, dán mã `AIzaSy...` trực tiếp vào hằng số `AppConfig.geminiApiKey`:
   ```dart
   static const String geminiApiKey = 'AIzaSy...';
   ```
   *(Hoặc truyền khi chạy lệnh: `flutter run --dart-define=GEMINI_API_KEY=AIzaSy...`)*
3. Ngay lập tức, tính năng **Chụp ảnh / Tải ảnh lên** ở tab **Quét AI** và **Hỏi Đầu bếp AI** sẽ kết nối trực tiếp tới model `gemini-2.5-flash` kèm kiểm tra cấu trúc JSON Schema.

---

## 4. Hướng dẫn kết nối Firebase thật (Gói Spark miễn phí)

1. Vào **Firebase Console** (`https://console.firebase.google.com/`), tạo Project mới.
2. Bật **Authentication** -> Sign-in method -> Bật **Email/Password**.
3. Bật **Cloud Firestore** -> Chọn chế độ Test mode (hoặc cấu hình Rules cho `users`, `recipes`, `scan_history`).
4. Trên máy tính, cài đặt và chạy công cụ cấu hình tự động:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
5. Trong `lib/main.dart`, import `firebase_options.dart` vừa sinh ra và truyền `options: DefaultFirebaseOptions.currentPlatform` vào `Firebase.initializeApp(...)`. Toàn bộ Repository sẽ tự động chuyển sang đồng bộ Cloud Firestore thời gian thực (và tự động nạp kho công thức mẫu lên Firestore trong lần chạy đầu tiên).
