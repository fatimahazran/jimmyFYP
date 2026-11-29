import 'dart:math' as math;

import 'user_stats.dart';

// =========================================================
// WEEKLY CHALLENGES
// =========================================================
//
// - Every week (Monday – Sunday) Jimmy picks 3 challenges
//   from the pool below. Same 3 challenges for every
//   student that week. New ones next Monday.
// - Progress only counts what happens THIS week.
// - Finished challenges are saved forever in
//   users/{uid}.challengesDone = ["2026-11-16|checkin_3", ...]
//   (saved by refreshUserStats in user_stats.dart)
// - They count towards the "Challenger" achievements.
//
// Values come from users/{uid}:
//   stats.completedThisWeek, stats.earlyThisWeek,
//   stats.createdThisWeek, stats.weeklyGoalReached
//   (only if stats.statsWeek is this week)
//   journalDays, activityDays, diaryDays (dates this week)
// =========================================================

enum ChallengeMetric {
  completed,
  early,
  created,
  checkins,
  activeDays,
  diaryDays,
  weeklyGoal,
}

class WeeklyChallenge {
  final String id;

  /// Only one challenge per group each week.
  final String group;

  final String emoji;
  final String name;
  final String description;
  final ChallengeMetric metric;
  final int target;

  const WeeklyChallenge({
    required this.id,
    required this.group,
    required this.emoji,
    required this.name,
    required this.description,
    required this.metric,
    required this.target,
  });
}

const List<WeeklyChallenge> challengePool = [
  WeeklyChallenge(
    id: 'complete_1',
    group: 'complete',
    emoji: '✅',
    name: 'Finisher',
    description: 'Complete 1 assignment this week',
    metric: ChallengeMetric.completed,
    target: 1,
  ),
  WeeklyChallenge(
    id: 'complete_2',
    group: 'complete',
    emoji: '🏁',
    name: 'Double Finish',
    description: 'Complete 2 assignments this week',
    metric: ChallengeMetric.completed,
    target: 2,
  ),
  WeeklyChallenge(
    id: 'early_1',
    group: 'early',
    emoji: '🐦',
    name: 'Early Week',
    description: 'Finish 1 assignment before its deadline day',
    metric: ChallengeMetric.early,
    target: 1,
  ),
  WeeklyChallenge(
    id: 'create_2',
    group: 'create',
    emoji: '📝',
    name: 'Planner',
    description: 'Add 2 new assignments this week',
    metric: ChallengeMetric.created,
    target: 2,
  ),
  WeeklyChallenge(
    id: 'checkin_3',
    group: 'checkin',
    emoji: '💛',
    name: 'Check-in Trio',
    description: 'Do your daily check-in on 3 days',
    metric: ChallengeMetric.checkins,
    target: 3,
  ),
  WeeklyChallenge(
    id: 'checkin_5',
    group: 'checkin',
    emoji: '🌼',
    name: 'Check-in Five',
    description: 'Do your daily check-in on 5 days',
    metric: ChallengeMetric.checkins,
    target: 5,
  ),
  WeeklyChallenge(
    id: 'active_3',
    group: 'active',
    emoji: '🔥',
    name: 'Busy Bee',
    description: 'Update assignment progress on 3 different days',
    metric: ChallengeMetric.activeDays,
    target: 3,
  ),
  WeeklyChallenge(
    id: 'active_5',
    group: 'active',
    emoji: '⚡',
    name: 'Super Busy Bee',
    description: 'Update assignment progress on 5 different days',
    metric: ChallengeMetric.activeDays,
    target: 5,
  ),
  WeeklyChallenge(
    id: 'diary_2',
    group: 'diary',
    emoji: '✍️',
    name: 'Little Writer',
    description: 'Write in "Dear diary" on 2 days',
    metric: ChallengeMetric.diaryDays,
    target: 2,
  ),
  WeeklyChallenge(
    id: 'goal_1',
    group: 'goal',
    emoji: '🎯',
    name: 'Goal Crusher',
    description: 'Reach your weekly goal',
    metric: ChallengeMetric.weeklyGoal,
    target: 1,
  ),
];

const int challengesPerWeek = 3;

/// The 3 challenges for the week of [date]
/// (same for everyone, new ones every Monday).
List<WeeklyChallenge> challengesForWeek(
  DateTime date,
) {
  final String key =
      weekKey(
    date,
  );

  int seed = 7;

  for (final int unit in key.codeUnits) {
    seed = (seed * 31 + unit) & 0x7fffffff;
  }

  final List<WeeklyChallenge> pool =
      List<WeeklyChallenge>.from(
    challengePool,
  )..shuffle(
          math.Random(seed),
        );

  final List<WeeklyChallenge> picked = [];

  final Set<String> groups = {};

  for (final WeeklyChallenge challenge in pool) {
    if (groups.contains(challenge.group)) {
      continue;
    }

    picked.add(challenge);

    groups.add(challenge.group);

    if (picked.length == challengesPerWeek) {
      break;
    }
  }

  return picked;
}

/// Days left this week, counting today (Sunday = 1).
int daysLeftInWeek(
  DateTime date,
) {
  return 8 - date.weekday;
}

// =========================================================
// PROGRESS
// =========================================================

class ChallengeProgress {
  final WeeklyChallenge challenge;
  final int current;
  final bool done;

  const ChallengeProgress({
    required this.challenge,
    required this.current,
    required this.done,
  });

  double get fraction =>
      done
          ? 1.0
          : (current / challenge.target)
              .clamp(0.0, 1.0)
              .toDouble();

  String get progressText {
    final int shown =
        current > challenge.target
            ? challenge.target
            : current;

    return '$shown / ${challenge.target}';
  }
}

/// "2026-11-16|checkin_3"
String challengeDoneKey(
  DateTime date,
  WeeklyChallenge challenge,
) {
  return '${weekKey(date)}|${challenge.id}';
}

int _num(
  dynamic value,
) {
  return value is num ? value.toInt() : 0;
}

/// How many dates in [rawList] are in the week of [date].
int _daysThisWeek(
  dynamic rawList,
  DateTime date,
) {
  final String start =
      weekKey(
    date,
  );

  final DateTime monday =
      weekStartOf(
    date,
  );

  final String end =
      dayKey(
    DateTime(
      monday.year,
      monday.month,
      monday.day + 7,
    ),
  );

  return readStringList(
    rawList,
  )
      .toSet()
      .where(
        (day) =>
            day.compareTo(start) >= 0 &&
            day.compareTo(end) < 0,
      )
      .length;
}

/// Progress of this week's 3 challenges.
List<ChallengeProgress> challengeProgressForUser(
  Map<String, dynamic> userData, {
  DateTime? now,
}) {
  final DateTime date =
      now ?? DateTime.now();

  final dynamic rawStats =
      userData['stats'];

  final Map stats =
      rawStats is Map ? rawStats : {};

  // Week-based stats only count if they are for THIS week.
  final bool statsThisWeek =
      stats['statsWeek'] == weekKey(date);

  final Set<String> saved =
      readStringList(
    userData['challengesDone'],
  ).toSet();

  int valueFor(
    ChallengeMetric metric,
  ) {
    switch (metric) {
      case ChallengeMetric.completed:
        return statsThisWeek
            ? _num(stats['completedThisWeek'])
            : 0;
      case ChallengeMetric.early:
        return statsThisWeek
            ? _num(stats['earlyThisWeek'])
            : 0;
      case ChallengeMetric.created:
        return statsThisWeek
            ? _num(stats['createdThisWeek'])
            : 0;
      case ChallengeMetric.weeklyGoal:
        return statsThisWeek &&
                stats['weeklyGoalReached'] == true
            ? 1
            : 0;
      case ChallengeMetric.checkins:
        return _daysThisWeek(
          userData['journalDays'],
          date,
        );
      case ChallengeMetric.activeDays:
        return _daysThisWeek(
          userData['activityDays'],
          date,
        );
      case ChallengeMetric.diaryDays:
        return _daysThisWeek(
          userData['diaryDays'],
          date,
        );
    }
  }

  return challengesForWeek(
    date,
  )
      .map(
        (challenge) {
          final int value =
              valueFor(
            challenge.metric,
          );

          return ChallengeProgress(
            challenge: challenge,
            current: value,
            done: value >= challenge.target ||
                saved.contains(
                  challengeDoneKey(
                    date,
                    challenge,
                  ),
                ),
          );
        },
      )
      .toList();
}

/// Total challenges finished (all weeks).
int challengesCompletedCount(
  Map<String, dynamic> userData,
) {
  return readStringList(
    userData['challengesDone'],
  ).toSet().length;
}