import 'dart:typed_data';

enum DoublesPosition {
  deuce('Deuce court'),
  ad('Ad court'),
  both('Both / flexible');

  const DoublesPosition(this.label);
  final String label;
}

class UserProfile {
  UserProfile({
    required this.name,
    required this.age,
    required this.grade,
    required this.doublesPosition,
    required this.streakDays,
    required this.questionPoints,
    required this.techniqueScore,
    this.avatarIconId = 'tennis',
    this.photoBytes,
  });

  String name;
  int age;
  String grade;
  DoublesPosition doublesPosition;
  int streakDays;
  int questionPoints;

  /// Overall technique score, 0–100.
  int techniqueScore;

  /// Premade icon id when [photoBytes] is null.
  String avatarIconId;
  Uint8List? photoBytes;

  bool get hasCustomPhoto => photoBytes != null;
}

class TrainingStats {
  const TrainingStats({
    required this.totalSessions,
    required this.totalSwings,
    required this.overallAccuracy,
    required this.bestAccuracy,
    required this.avgSessionMinutes,
    required this.swingsByStroke,
    required this.accuracyByStroke,
  });

  final int totalSessions;
  final int totalSwings;
  final int overallAccuracy;
  final int bestAccuracy;
  final int avgSessionMinutes;
  final Map<String, int> swingsByStroke;
  final Map<String, int> accuracyByStroke;
}
