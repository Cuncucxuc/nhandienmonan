class AppConfig {
  AppConfig._();

  static const String appName = 'Bếp Thông Minh AI';
  static const String appTagline =
      'Nhận diện thực phẩm • Gợi ý món ngon • Chống lãng phí';

  static const String geminiApiKey =
      'AQ.Ab8RN6ILpGtvPtKfH3QlD_dYqKspgoMQPX6QIo60TE7OcK-KfQ';

  static const String envGeminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  static String get effectiveGeminiApiKey => envGeminiApiKey.trim().isNotEmpty
      ? envGeminiApiKey.trim()
      : geminiApiKey.trim();

  static const String geminiModel = 'gemini-2.5-flash';
  static const List<String> geminiChatModels = [
    geminiModel,
    'gemini-flash-lite-latest',
    'gemini-3.5-flash-lite',
  ];
  static const List<String> geminiFallbackModels = [
    geminiModel,
    'gemini-flash-lite-latest',
    'gemini-3.5-flash-lite',
  ];
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  static bool isFirebaseInitialized = false;

  static bool canSyncUser(String uid) =>
      isFirebaseInitialized &&
      !uid.startsWith('demo_') &&
      !uid.startsWith('local_');
}
