class BadgeModel {
  final String id;
  final String studentId;
  final String sessionId;
  final String emoji;
  final String label;
  final bool isPositive;
  final DateTime timestamp;

  const BadgeModel({
    required this.id,
    required this.studentId,
    required this.sessionId,
    required this.emoji,
    required this.label,
    required this.isPositive,
    required this.timestamp,
  });
}

class BadgePreset {
  final String emoji;
  final String label;
  final bool isPositive;

  const BadgePreset({
    required this.emoji,
    required this.label,
    required this.isPositive,
  });
}

const List<BadgePreset> badgePresets = [
  BadgePreset(emoji: '⭐', label: 'Great Work', isPositive: true),
  BadgePreset(emoji: '🙋', label: 'Participation', isPositive: true),
  BadgePreset(emoji: '👏', label: 'Helpful', isPositive: true),
  BadgePreset(emoji: '⚠️', label: 'Disruptive', isPositive: false),
  BadgePreset(emoji: '📵', label: 'Phone Usage', isPositive: false),
  BadgePreset(emoji: '💤', label: 'Inattentive', isPositive: false),
];
