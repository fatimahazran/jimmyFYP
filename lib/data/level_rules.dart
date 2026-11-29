// =========================================================
// JIMMY LEVEL SYSTEM (single source of truth)
// =========================================================
//
// Level is calculated directly from users/{uid}.points.
// If points go down (assignment deleted), the level can
// go down too.
//
//   Level 1   🥚 Bee Egg        0
//   Level 2   🐛 Larva          200   (needs at least 2 assignments)
//   Level 3   🐝 Worker Bee     350
//   Level 4   🌼 Busy Bee       550
//   Level 5   🍯 Honey Maker    800
//   Level 6   🏠 Hive Builder   1100
//   Level 7   🌸 Pollen Pro     1500
//   Level 8   🏅 Honey Master   2000
//   Level 9   🦸 Hive Hero      2600
//   Level 10  👑 Queen Bee      3300  (max)
// =========================================================

class JimmyLevel {
  final int level;
  final String name;
  final String emoji;
  final int minPoints;

  const JimmyLevel({
    required this.level,
    required this.name,
    required this.emoji,
    required this.minPoints,
  });

  /// e.g. "Level 3 · Worker Bee"
  String get title => 'Level $level · $name';
}

const List<JimmyLevel> jimmyLevels = [
  JimmyLevel(level: 1, name: 'Bee Egg', emoji: '🥚', minPoints: 0),
  JimmyLevel(level: 2, name: 'Larva', emoji: '🐛', minPoints: 200),
  JimmyLevel(level: 3, name: 'Worker Bee', emoji: '🐝', minPoints: 350),
  JimmyLevel(level: 4, name: 'Busy Bee', emoji: '🌼', minPoints: 550),
  JimmyLevel(level: 5, name: 'Honey Maker', emoji: '🍯', minPoints: 800),
  JimmyLevel(level: 6, name: 'Hive Builder', emoji: '🏠', minPoints: 1100),
  JimmyLevel(level: 7, name: 'Pollen Pro', emoji: '🌸', minPoints: 1500),
  JimmyLevel(level: 8, name: 'Honey Master', emoji: '🏅', minPoints: 2000),
  JimmyLevel(level: 9, name: 'Hive Hero', emoji: '🦸', minPoints: 2600),
  JimmyLevel(level: 10, name: 'Queen Bee', emoji: '👑', minPoints: 3300),
];

class LevelInfo {
  final int points;

  final JimmyLevel current;

  /// null when already at the max level.
  final JimmyLevel? next;

  const LevelInfo({
    required this.points,
    required this.current,
    required this.next,
  });

  bool get isMaxLevel => next == null;

  /// Points still needed for the next level.
  int get pointsToNext =>
      next == null ? 0 : next!.minPoints - points;

  /// 0.0 – 1.0 progress inside the current level.
  double get progress {
    if (next == null) {
      return 1.0;
    }

    final int range =
        next!.minPoints - current.minPoints;

    final int done =
        points - current.minPoints;

    if (range <= 0) {
      return 1.0;
    }

    return (done / range).clamp(0.0, 1.0).toDouble();
  }
}

LevelInfo levelForPoints(
  int points,
) {
  final int safePoints =
      points < 0 ? 0 : points;

  JimmyLevel current = jimmyLevels.first;

  JimmyLevel? next;

  for (int i = 0; i < jimmyLevels.length; i++) {
    if (safePoints >= jimmyLevels[i].minPoints) {
      current = jimmyLevels[i];

      next = i + 1 < jimmyLevels.length
          ? jimmyLevels[i + 1]
          : null;
    }
  }

  return LevelInfo(
    points: safePoints,
    current: current,
    next: next,
  );
}