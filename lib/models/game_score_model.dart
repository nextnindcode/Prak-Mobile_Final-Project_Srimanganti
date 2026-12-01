class GameScoreModel {
  final int? id;
  final String userEmail;
  final int level;
  final int latestScore;
  final int bestScore;
  final bool completed;
  final String updatedAt;

  GameScoreModel({
    this.id,
    required this.userEmail,
    required this.level,
    required this.latestScore,
    required this.bestScore,
    required this.completed,
    required this.updatedAt,
  });

  factory GameScoreModel.fromMap(Map<String, dynamic> map) {
    return GameScoreModel(
      id: map['id'] as int?,
      userEmail: map['user_email']?.toString() ?? '',
      level: (map['level'] as num?)?.toInt() ?? 1,
      latestScore: (map['latest_score'] as num?)?.toInt() ?? 0,
      bestScore: (map['best_score'] as num?)?.toInt() ?? 0,
      completed: (map['completed'] as num?)?.toInt() == 1,
      updatedAt: map['updated_at']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_email': userEmail,
      'level': level,
      'latest_score': latestScore,
      'best_score': bestScore,
      'completed': completed ? 1 : 0,
      'updated_at': updatedAt,
    };
  }
}
