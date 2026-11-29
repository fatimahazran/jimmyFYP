// =========================================================
// JIMMY POINTS RULES (single source of truth)
// =========================================================
//
// All point values live here, so they can be changed in
// ONE place and the explanation dialog stays correct.
//
// PROGRESS LEVELS (each rewarded ONCE per assignment):
//   5%  - 24%  Started        +5
//   25% - 49%  Quarter way    +10
//   50% - 74%  Halfway        +15
//   75% - 99%  Almost done    +20
//   100%       Completed      +50
//
// EXTRA:
//   Create assignment                      +5
//   Finish BEFORE deadline day             +30 bonus
//   Finish ON deadline day                 +15 bonus
//   Finish after deadline                  +0 bonus
//
// ANTI-CHEAT:
//   - Each level is rewarded only once (rewardedLevels).
//   - Completion is rewarded only once (completionRewarded).
//   - Bonus uses the EARLIER of the original deadline and
//     the current deadline (extending a deadline does not
//     give a bigger bonus).
//   - Deleting an assignment removes its pointsEarned.
//   - Time bonus only if the assignment is completed on a
//     LATER day than it was created (no instant
//     create-and-complete bonus).
//   - Only the first 2 new assignments each day get the
//     create points (maxCreateRewardsPerDay).
//   - Changing the progress needs a reflection of at least
//     20 characters (minReflectionLength).
// =========================================================

class ProgressLevel {
  final int threshold;
  final String name;
  final String emoji;
  final int points;

  const ProgressLevel({
    required this.threshold,
    required this.name,
    required this.emoji,
    required this.points,
  });
}

class PointRules {
  static const int createAssignment = 5;

  static const int completeAssignment = 50;

  static const int earlyBonus = 30;

  static const int onDeadlineBonus = 15;

  /// New assignments per day that still get the create points.
  static const int maxCreateRewardsPerDay = 2;

  /// Minimum reflection length. A reflection is required
  /// whenever the progress changes.
  static const int minReflectionLength = 20;
  /// Levels below 100%. Must be sorted from lowest to highest.
  static const List<ProgressLevel> levels = [
    ProgressLevel(
      threshold: 5,
      name: 'Started',
      emoji: '🌱',
      points: 5,
    ),
    ProgressLevel(
      threshold: 25,
      name: 'Quarter way',
      emoji: '📘',
      points: 10,
    ),
    ProgressLevel(
      threshold: 50,
      name: 'Halfway',
      emoji: '⚡',
      points: 15,
    ),
    ProgressLevel(
      threshold: 75,
      name: 'Almost done',
      emoji: '🔥',
      points: 20,
    ),
  ];

  /// Highest points one assignment can give (5 + 100 + 30).
  static int get maxPerAssignment {
    int total =
        createAssignment +
            completeAssignment +
            earlyBonus;

    for (final ProgressLevel level in levels) {
      total += level.points;
    }

    return total;
  }
}

// =========================================================
// RESULT TYPES
// =========================================================

class PointReward {
  /// Saved in pointHistory.type (useful for Achievements later):
  /// create, progress_level, completion,
  /// early_bonus, on_deadline_bonus
  final String type;

  /// Short text for the user, e.g. "Halfway (50%)".
  final String label;

  final String emoji;

  final int points;

  /// Only for progress_level rewards.
  final int? level;

  const PointReward({
    required this.type,
    required this.label,
    required this.emoji,
    required this.points,
    this.level,
  });
}

class PointsResult {
  final List<PointReward> rewards;

  /// Levels rewarded AFTER this save (old + new).
  final List<int> rewardedLevels;

  /// True if completion has been rewarded (old or new).
  final bool completionRewarded;

  /// True if this save completes the assignment after the
  /// deadline (no bonus). Used to show a friendly note.
  final bool completedLate;

  /// True if this save completes the assignment on the same
  /// day it was created, so no time bonus is given.
  final bool bonusTooSoon;

  /// True if this is a new assignment but today's create
  /// rewards are already used up.
  final bool createLimitReached;

  const PointsResult({
    required this.rewards,
    required this.rewardedLevels,
    required this.completionRewarded,
    required this.completedLate,
    this.bonusTooSoon = false,
    this.createLimitReached = false,
  });

  int get total {
    int sum = 0;

    for (final PointReward reward in rewards) {
      sum += reward.points;
    }

    return sum;
  }

  bool get hasRewards => rewards.isNotEmpty;
}

// =========================================================
// HELPERS
// =========================================================

/// Reads rewardedLevels safely from Firestore data.
List<int> readRewardedLevels(
  dynamic value,
) {
  if (value is! List) {
    return [];
  }

  final List<int> result = [];

  for (final dynamic item in value) {
    if (item is num) {
      result.add(item.toInt());
    }
  }

  return result;
}

DateTime _dateOnly(
  DateTime date,
) {
  return DateTime(
    date.year,
    date.month,
    date.day,
  );
}

/// The deadline used for the bonus:
/// the EARLIER of the original deadline and current deadline.
DateTime? bonusDeadline({
  DateTime? deadline,
  DateTime? originalDeadline,
}) {
  if (deadline == null) {
    return originalDeadline;
  }

  if (originalDeadline == null) {
    return deadline;
  }

  return originalDeadline.isBefore(deadline)
      ? originalDeadline
      : deadline;
}

/// The next level the user can still earn, or null.
ProgressLevel? nextLevelToEarn({
  required int progress,
  required List<int> rewardedLevels,
}) {
  for (final ProgressLevel level in PointRules.levels) {
    if (progress < level.threshold &&
        !rewardedLevels.contains(level.threshold)) {
      return level;
    }
  }

  return null;
}

// =========================================================
// MAIN CALCULATION
// =========================================================
//
// Used for BOTH:
//   1. The live preview under the slider.
//   2. The real points saved to Firestore.
// =========================================================

PointsResult calculatePointRewards({
  required int progress,
  required List<int> alreadyRewardedLevels,
  required bool alreadyCompletionRewarded,
  required bool isNewAssignment,
  DateTime? deadline,
  DateTime? originalDeadline,
  DateTime? now,
  /// When the assignment was created. null = older
  /// assignment without createdAt (bonus still allowed).
  DateTime? createdAt,
  /// false when today's create rewards are used up.
  bool createRewardAllowed = true,
}) {
  final DateTime today =
      _dateOnly(
    now ?? DateTime.now(),
  );

  // A new assignment is always created today.
  final DateTime? createdDay =
      isNewAssignment
          ? today
          : createdAt == null
              ? null
              : _dateOnly(createdAt);

  bool bonusTooSoon = false;
  bool createLimitReached = false;

  final List<PointReward> rewards = [];

  final List<int> rewardedLevels =
      List<int>.from(
    alreadyRewardedLevels,
  );

  bool completionRewarded =
      alreadyCompletionRewarded;

  bool completedLate = false;

  // 1. Create assignment
  if (isNewAssignment &&
      !createRewardAllowed) {
    createLimitReached = true;
  } else if (isNewAssignment) {
    rewards.add(
      const PointReward(
        type: 'create',
        label: 'Created assignment',
        emoji: '📝',
        points: PointRules.createAssignment,
      ),
    );
  }

  // 2. Progress levels (all levels passed, each only once)
  for (final ProgressLevel level in PointRules.levels) {
    if (progress >= level.threshold &&
        !rewardedLevels.contains(level.threshold)) {
      rewards.add(
        PointReward(
          type: 'progress_level',
          label:
              '${level.name} (${level.threshold}%)',
          emoji: level.emoji,
          points: level.points,
          level: level.threshold,
        ),
      );

      rewardedLevels.add(
        level.threshold,
      );
    }
  }

  // 3. Completion (only once)
  if (progress >= 100 &&
      !completionRewarded) {
    rewards.add(
      const PointReward(
        type: 'completion',
        label: 'Completed (100%)',
        emoji: '✅',
        points: PointRules.completeAssignment,
      ),
    );

    completionRewarded = true;

    // 4. Deadline bonus
    final DateTime? bonusDate =
        bonusDeadline(
      deadline: deadline,
      originalDeadline: originalDeadline,
    );

    if (bonusDate != null) {
      final DateTime due =
          _dateOnly(
        bonusDate,
      );

      // Created today = no time bonus (stops instant
      // create-and-complete). Older assignments without
      // createdAt are still allowed.
      final bool createdToday =
          createdDay != null &&
              !createdDay.isBefore(today);

      if (today.isAfter(due)) {
        completedLate = true;
      } else if (createdToday) {
        bonusTooSoon = true;
      } else if (today.isBefore(due)) {
        rewards.add(
          const PointReward(
            type: 'early_bonus',
            label: 'Finished before deadline',
            emoji: '🚀',
            points: PointRules.earlyBonus,
          ),
        );
      } else {
        // Same day as the deadline.
        rewards.add(
          const PointReward(
            type: 'on_deadline_bonus',
            label: 'Finished on deadline day',
            emoji: '⏰',
            points: PointRules.onDeadlineBonus,
          ),
        );
      }
    }
  }

  rewardedLevels.sort();

  return PointsResult(
    rewards: rewards,
    rewardedLevels: rewardedLevels,
    completionRewarded: completionRewarded,
    completedLate: completedLate,
    bonusTooSoon: bonusTooSoon,
    createLimitReached: createLimitReached,
  );
}