class UserPreferences {
  final List<String> dietTypes;
  final List<String> allergies;
  final String spicyLevel;
  final int servings;
  final bool prioritizeExpiringItems;

  const UserPreferences({
    this.dietTypes = const ['Bình thường'],
    this.allergies = const [],
    this.spicyLevel = 'Cay nhẹ',
    this.servings = 2,
    this.prioritizeExpiringItems = true,
  });

  String get dietType =>
      dietTypes.isEmpty ? 'Bình thường' : dietTypes.join(', ');

  bool get hasCustomDiet => dietTypes.any((d) => d != 'Bình thường');

  UserPreferences copyWith({
    List<String>? dietTypes,
    List<String>? allergies,
    String? spicyLevel,
    int? servings,
    bool? prioritizeExpiringItems,
  }) => UserPreferences(
    dietTypes: dietTypes ?? this.dietTypes,
    allergies: allergies ?? this.allergies,
    spicyLevel: spicyLevel ?? this.spicyLevel,
    servings: servings ?? this.servings,
    prioritizeExpiringItems:
        prioritizeExpiringItems ?? this.prioritizeExpiringItems,
  );

  Map<String, dynamic> toJson() => {
    'dietTypes': dietTypes,
    'dietType': dietType,
    'allergies': allergies,
    'spicyLevel': spicyLevel,
    'servings': servings,
    'prioritizeExpiringItems': prioritizeExpiringItems,
  };

  factory UserPreferences.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const UserPreferences();

    final rawDiets = json['dietTypes'] is List
        ? (json['dietTypes'] as List<dynamic>).map((e) => e.toString())
        : (json['dietType'] is String
              ? (json['dietType'] as String).split(',').map((e) => e.trim())
              : const <String>[]);
    final parsedDiets = rawDiets.where((e) => e.trim().isNotEmpty).toList();

    return UserPreferences(
      dietTypes: parsedDiets.isEmpty ? const ['Bình thường'] : parsedDiets,
      allergies:
          (json['allergies'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      spicyLevel: json['spicyLevel'] as String? ?? 'Cay nhẹ',
      servings: (json['servings'] as num?)?.toInt() ?? 2,
      prioritizeExpiringItems: json['prioritizeExpiringItems'] as bool? ?? true,
    );
  }
}

class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String role;
  final bool hasCompletedOnboarding;
  final UserPreferences preferences;
  final DateTime createdAt;

  const UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.role = 'user',
    this.hasCompletedOnboarding = false,
    this.preferences = const UserPreferences(),
    required this.createdAt,
  });

  UserModel copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? role,
    bool? hasCompletedOnboarding,
    UserPreferences? preferences,
    DateTime? createdAt,
  }) => UserModel(
    uid: uid ?? this.uid,
    email: email ?? this.email,
    displayName: displayName ?? this.displayName,
    role: role ?? this.role,
    hasCompletedOnboarding:
        hasCompletedOnboarding ?? this.hasCompletedOnboarding,
    preferences: preferences ?? this.preferences,
    createdAt: createdAt ?? this.createdAt,
  );

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'email': email,
    'displayName': displayName,
    'role': role,
    'hasCompletedOnboarding': hasCompletedOnboarding,
    'preferences': preferences.toJson(),
    'createdAt': createdAt.toIso8601String(),
  };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    uid: json['uid'] as String? ?? '',
    email: json['email'] as String? ?? '',
    displayName: json['displayName'] as String? ?? 'Người dùng',
    role: json['role'] as String? ?? 'user',
    hasCompletedOnboarding: json['hasCompletedOnboarding'] as bool? ?? false,
    preferences: UserPreferences.fromJson(
      json['preferences'] is Map
          ? Map<String, dynamic>.from(json['preferences'] as Map)
          : null,
    ),
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}
