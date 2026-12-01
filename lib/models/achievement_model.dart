class AchievementModel {
  final int? id;
  final String achievementCode;
  final String name;
  final String description;
  final String category;
  final int targetValue;
  final String imageAsset;
  final String? earnedAt;
  final bool isUnlocked;

  AchievementModel({
    this.id,
    required this.achievementCode,
    required this.name,
    required this.description,
    required this.category,
    this.targetValue = 1,
    this.imageAsset = '',
    this.earnedAt,
    this.isUnlocked = false,
  });

  factory AchievementModel.fromMap(Map<String, dynamic> map) {
    return AchievementModel(
      id: map['id'] as int?,
      achievementCode: map['achievement_code']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      category: map['category']?.toString() ?? '',
      targetValue: (map['target_value'] as num?)?.toInt() ?? 1,
      imageAsset: map['image_asset']?.toString() ?? '',
      earnedAt: map['earned_at']?.toString(),
      isUnlocked: map['earned_at'] != null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'achievement_code': achievementCode,
      'name': name,
      'description': description,
      'category': category,
      'target_value': targetValue,
      'image_asset': imageAsset,
      'earned_at': earnedAt,
    };
  }

  AchievementModel copyWith({
    int? id,
    String? achievementCode,
    String? name,
    String? description,
    String? category,
    int? targetValue,
    String? imageAsset,
    String? earnedAt,
    bool? isUnlocked,
  }) {
    return AchievementModel(
      id: id ?? this.id,
      achievementCode: achievementCode ?? this.achievementCode,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      targetValue: targetValue ?? this.targetValue,
      imageAsset: imageAsset ?? this.imageAsset,
      earnedAt: earnedAt ?? this.earnedAt,
      isUnlocked: isUnlocked ?? this.isUnlocked,
    );
  }
}
