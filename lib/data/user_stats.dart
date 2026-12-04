import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'leaderboard_service.dart';
import 'level_rules.dart';
import 'achievements.dart';
import 'avatar_options.dart';
import 'points_rules.dart';
import 'weekly_challenges.dart';

// =========================================================
// JIMMY USER STATISTICS, WEEKLY GOAL AND STREAK
// =========================================================
//
// STREAK
//   A day is "active" when the student INCREASES the
//   progress of any assignment (or completes one).
//   Saved in users/{uid}.activityDays: ["2026-11-06", ...]
//   Old completion days (completedAt) also count.
//
//   - Active today + yesterday + ...  -> streak continues
//   - Active yesterday, not yet today -> streak still counts
//                                         (shown as "at risk")
//   - Not active yesterday or today   -> streak = 0
//
// WEEKLY GOAL
//   - Week = Monday to Sunday.
//   - Counts assignments whose completedAt is in this week.
//   - Target = Settings weeklyGoal.
//   - When reached, the week is saved forever in
//     users/{uid}.weeklyGoalAchievedWeeks: ["2026-11-02", ...]
//     (the Monday of that week).
//
// STATISTICS
//   users/{uid}.stats is RECALCULATED from the real data
//   (assignments + activityDays) after every save/delete,
//   so the numbers are always correct and never counted twice.
// =========================================================

// =========================================================
// DATE HELPERS
// =========================================================

DateTime _dateOnly(
  DateTime date,
) {
  return DateTime(
    date.year,
    date.month,
    date.day,
  );
}

/// "2026-11-06"
String dayKey(
  DateTime date,
) {
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

/// Monday of the week of [date].
DateTime weekStartOf(
  DateTime date,
) {
  final DateTime day =
      _dateOnly(
    date,
  );

  return day.subtract(
    Duration(
      days: day.weekday - 1,
    ),
  );
}

/// "2026-11-02" (the Monday of that week).
String weekKey(
  DateTime date,
) {
  return dayKey(
    weekStartOf(
      date,
    ),
  );
}

/// "2026-11-06" -> DateTime (UTC, so no daylight-saving issues).
DateTime? _parseDayKey(
  String key,
) {
  final List<String> parts =
      key.split('-');

  if (parts.length != 3) {
    return null;
  }

  final int? year =
      int.tryParse(parts[0]);

  final int? month =
      int.tryParse(parts[1]);

  final int? day =
      int.tryParse(parts[2]);

  if (year == null ||
      month == null ||
      day == null) {
    return null;
  }

  return DateTime.utc(
    year,
    month,
    day,
  );
}

List<String> readStringList(
  dynamic value,
) {
  if (value is! List) {
    return [];
  }

  return value
      .map(
        (item) => item.toString(),
      )
      .toList();
}

// =========================================================
// STREAK
// =========================================================

class StreakResult {
  final int current;

  final int longest;

  /// True if the student was already active today.
  final bool activeToday;

  const StreakResult({
    required this.current,
    required this.longest,
    required this.activeToday,
  });
}

/// All active days: activityDays + days an assignment was
/// completed (so older data still counts).
Set<String> collectActiveDays({
  required List<String> activityDays,
  required List<Map<String, dynamic>> assignments,
}) {
  final Set<String> days = {
    ...activityDays,
  };

  for (final Map<String, dynamic> data
      in assignments) {
    final dynamic completedAt =
        data['completedAt'];

    if (completedAt is Timestamp) {
      days.add(
        dayKey(
          completedAt.toDate(),
        ),
      );
    }
  }

  return days;
}

StreakResult calculateStreak(
  Set<String> activeDays, {
  DateTime? now,
}) {
  final DateTime today =
      _dateOnly(
    now ?? DateTime.now(),
  );

  final DateTime yesterday =
      today.subtract(
    const Duration(
      days: 1,
    ),
  );

  final bool activeToday =
      activeDays.contains(
    dayKey(today),
  );

  // ---------- Current streak ----------
  int current = 0;

  DateTime? checking;

  if (activeToday) {
    checking = today;
  } else if (activeDays.contains(
    dayKey(yesterday),
  )) {
    checking = yesterday;
  }

  while (checking != null &&
      activeDays.contains(
        dayKey(checking),
      )) {
    current++;

    checking = DateTime(
      checking.year,
      checking.month,
      checking.day - 1,
    );
  }

  // ---------- Longest streak ----------
  final List<DateTime> sorted =
      activeDays
          .map(_parseDayKey)
          .whereType<DateTime>()
          .toList()
        ..sort();

  int longest = 0;

  int run = 0;

  DateTime? previous;

  for (final DateTime day in sorted) {
    if (previous != null &&
        day.difference(previous).inDays == 1) {
      run++;
    } else {
      run = 1;
    }

    if (run > longest) {
      longest = run;
    }

    previous = day;
  }

  if (current > longest) {
    longest = current;
  }

  return StreakResult(
    current: current,
    longest: longest,
    activeToday: activeToday,
  );
}

// =========================================================
// WEEKLY GOAL
// =========================================================

int completedInWeek(
  List<Map<String, dynamic>> assignments, {
  DateTime? now,
}) {
  final DateTime monday =
      weekStartOf(
    now ?? DateTime.now(),
  );

  final DateTime nextMonday =
      DateTime(
    monday.year,
    monday.month,
    monday.day + 7,
  );

  int total = 0;

  for (final Map<String, dynamic> data
      in assignments) {
    final dynamic completedAt =
        data['completedAt'];

    if (completedAt is! Timestamp) {
      continue;
    }

    final DateTime date =
        completedAt.toDate();

    if (!date.isBefore(monday) &&
        date.isBefore(nextMonday)) {
      total++;
    }
  }

  return total;
}

/// Number of weeks the goal was reached
/// (saved weeks + this week if reached now).
int weeklyGoalsCompletedCount({
  required List<String> achievedWeeks,
  required bool reachedThisWeek,
  DateTime? now,
}) {
  final Set<String> weeks = {
    ...achievedWeeks,
  };

  if (reachedThisWeek) {
    weeks.add(
      weekKey(
        now ?? DateTime.now(),
      ),
    );
  }

  return weeks.length;
}

// =========================================================
// FULL STATISTICS
// =========================================================

class UserStats {
  final int totalAssignments;
  final int completedAssignments;
  final int earlyCompletions;
  final int onTimeCompletions;
  final int lateCompletions;
  final int levelsReached;
  final int currentStreak;
  final int longestStreak;
  final int activeDays;
  final int weeklyGoal;
  final int completedThisWeek;
  final bool weeklyGoalReached;
  final int weeklyGoalsCompleted;

  /// Completed assignments with High priority.
  final int highPriorityCompleted;

  /// Assignments completed on a Saturday or Sunday.
  final int weekendCompletions;

  /// Longest run of daily check-ins in a row.
  final int checkinStreak;

  /// This week (Mon–Sun): finished before the deadline day.
  final int earlyThisWeek;

  /// This week (Mon–Sun): new assignments added.
  final int createdThisWeek;

  const UserStats({
    required this.totalAssignments,
    required this.completedAssignments,
    required this.earlyCompletions,
    required this.onTimeCompletions,
    required this.lateCompletions,
    required this.levelsReached,
    required this.currentStreak,
    required this.longestStreak,
    required this.activeDays,
    required this.weeklyGoal,
    required this.completedThisWeek,
    required this.weeklyGoalReached,
    required this.weeklyGoalsCompleted,
    required this.highPriorityCompleted,
    required this.weekendCompletions,
    required this.checkinStreak,
    required this.earlyThisWeek,
    required this.createdThisWeek,
  });

  Map<String, dynamic> toMap() {
    return {
      'totalAssignments': totalAssignments,
      'completedAssignments': completedAssignments,
      'earlyCompletions': earlyCompletions,
      'onTimeCompletions': onTimeCompletions,
      'lateCompletions': lateCompletions,
      'levelsReached': levelsReached,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'activeDays': activeDays,
      'weeklyGoal': weeklyGoal,
      'completedThisWeek': completedThisWeek,
      'weeklyGoalReached': weeklyGoalReached,
      'weeklyGoalsCompleted': weeklyGoalsCompleted,
      'highPriorityCompleted': highPriorityCompleted,
      'weekendCompletions': weekendCompletions,
      'checkinStreak': checkinStreak,
      'earlyThisWeek': earlyThisWeek,
      'createdThisWeek': createdThisWeek,
    };
  }
}

UserStats calculateUserStats({
  required List<Map<String, dynamic>> assignments,
  required List<String> activityDays,
  required List<String> achievedWeeks,
  required int weeklyGoal,
  List<String> journalDays = const [],
  DateTime? now,
}) {
  final DateTime current =
      now ?? DateTime.now();

  int completed = 0;
  int highPriority = 0;
  int weekend = 0;
  int earlyWeek = 0;
  int createdWeek = 0;

  // This week = Monday 00:00 to next Monday 00:00.
  final DateTime weekStart =
      weekStartOf(
    current,
  );

  final DateTime nextWeekStart =
      DateTime(
    weekStart.year,
    weekStart.month,
    weekStart.day + 7,
  );

  bool inThisWeek(
    DateTime date,
  ) {
    return !date.isBefore(weekStart) &&
        date.isBefore(nextWeekStart);
  }
  int early = 0;
  int onTime = 0;
  int late = 0;
  int levels = 0;

  for (final Map<String, dynamic> data
      in assignments) {
    // ---------- Added this week ----------
    final dynamic createdAt =
        data['createdAt'];

    if (createdAt is Timestamp &&
        inThisWeek(
          createdAt.toDate(),
        )) {
      createdWeek++;
    }

    // ---------- Levels reached ----------
    if (data['rewardedLevels'] is List) {
      levels += readRewardedLevels(
        data['rewardedLevels'],
      ).length;

      if (data['completionRewarded'] == true) {
        levels++;
      }
    } else {
      // Older assignment: work it out from progress.
      final int progress =
          data['progress'] is num
              ? (data['progress'] as num).toInt()
              : 0;

      for (final ProgressLevel level
          in PointRules.levels) {
        if (progress >= level.threshold) {
          levels++;
        }
      }

      if (progress >= 100) {
        levels++;
      }
    }

    // ---------- Completions ----------
    if (data['status'] != 'Completed') {
      continue;
    }

    completed++;

    if ((data['priority'] ?? '').toString() ==
        'High') {
      highPriority++;
    }

    final dynamic completedAt =
        data['completedAt'];

    if (completedAt is Timestamp) {
      final int weekday =
          completedAt.toDate().weekday;

      if (weekday == DateTime.saturday ||
          weekday == DateTime.sunday) {
        weekend++;
      }
    }

    final DateTime? deadline =
        data['deadline'] is Timestamp
            ? (data['deadline'] as Timestamp).toDate()
            : null;

    final DateTime? originalDeadline =
        data['originalDeadline'] is Timestamp
            ? (data['originalDeadline'] as Timestamp)
                .toDate()
            : null;

    // Same rule as the points bonus.
    final DateTime? due =
        bonusDeadline(
      deadline: deadline,
      originalDeadline: originalDeadline,
    );

    if (completedAt is! Timestamp ||
        due == null) {
      continue;
    }

    final DateTime doneDay =
        _dateOnly(
      completedAt.toDate(),
    );

    final DateTime dueDay =
        _dateOnly(
      due,
    );

    if (doneDay.isBefore(dueDay)) {
      early++;

      if (inThisWeek(
        completedAt.toDate(),
      )) {
        earlyWeek++;
      }
    } else if (doneDay.isAtSameMomentAs(dueDay)) {
      onTime++;
    } else {
      late++;
    }
  }

  final Set<String> activeDays =
      collectActiveDays(
    activityDays: activityDays,
    assignments: assignments,
  );

  final StreakResult streak =
      calculateStreak(
    activeDays,
    now: current,
  );

  final int goal =
      weeklyGoal < 1 ? 1 : weeklyGoal;

  final int thisWeek =
      completedInWeek(
    assignments,
    now: current,
  );

  final bool reached =
      thisWeek >= goal;

  return UserStats(
    totalAssignments: assignments.length,
    completedAssignments: completed,
    earlyCompletions: early,
    onTimeCompletions: onTime,
    lateCompletions: late,
    levelsReached: levels,
    currentStreak: streak.current,
    longestStreak: streak.longest,
    activeDays: activeDays.length,
    weeklyGoal: goal,
    completedThisWeek: thisWeek,
    weeklyGoalReached: reached,
    weeklyGoalsCompleted: weeklyGoalsCompletedCount(
      achievedWeeks: achievedWeeks,
      reachedThisWeek: reached,
      now: current,
    ),
    highPriorityCompleted: highPriority,
    weekendCompletions: weekend,
    // Same streak logic, using check-in days.
    checkinStreak: calculateStreak(
      journalDays.toSet(),
      now: current,
    ).longest,
    earlyThisWeek: earlyWeek,
    createdThisWeek: createdWeek,
  );
}

// =========================================================
// FIRESTORE
// =========================================================

/// Add to a WriteBatch when the student INCREASES progress.
/// Marks today as an active day (for the streak).
void addActivityDayToBatch(
  WriteBatch batch,
  String uid,
) {
  batch.set(
    FirebaseFirestore.instance
        .collection('users')
        .doc(uid),
    {
      'activityDays':
          FieldValue.arrayUnion(
        [
          dayKey(
            DateTime.now(),
          ),
        ],
      ),
    },
    SetOptions(
      merge: true,
    ),
  );
}

/// Recalculates users/{uid}.stats from the real data.
/// Call after saving or deleting an assignment, and when
/// the Dashboard opens. Safe to call many times.
Future<UserStats?> refreshUserStats() async {
  final User? user =
      FirebaseAuth.instance.currentUser;

  if (user == null) {
    return null;
  }

  try {
    final FirebaseFirestore db =
        FirebaseFirestore.instance;

    final DocumentReference<Map<String, dynamic>>
        userRef =
        db.collection('users').doc(user.uid);

    final DocumentSnapshot<Map<String, dynamic>>
        userDoc =
        await userRef.get();

    final QuerySnapshot<Map<String, dynamic>>
        assignmentSnapshot =
        await db
            .collection('assignments')
            .where(
              'userId',
              isEqualTo: user.uid,
            )
            .get();

    final Map<String, dynamic> userData =
        userDoc.data() ?? {};

    final dynamic settings =
        userData['settings'];

    final int weeklyGoal =
        settings is Map &&
                settings['weeklyGoal'] is num
            ? (settings['weeklyGoal'] as num).toInt()
            : 4;

    final UserStats stats =
        calculateUserStats(
      assignments: assignmentSnapshot.docs
          .map(
            (doc) => doc.data(),
          )
          .toList(),
      activityDays: readStringList(
        userData['activityDays'],
      ),
      achievedWeeks: readStringList(
        userData['weeklyGoalAchievedWeeks'],
      ),
      weeklyGoal: weeklyGoal,
      journalDays: readStringList(
        userData['journalDays'],
      ),
    );

    // Level from current points (lib/data/level_rules.dart).
    final int points =
        userData['points'] is num
            ? (userData['points'] as num).toInt()
            : 0;

    final LevelInfo levelInfo =
        levelForPoints(
      points,
    );

    // =====================================================
    // LEADERBOARD (lib/data/leaderboard_service.dart)
    // 1. Save my public entry.
    // 2. Read the Top 15 and find my rank.
    // =====================================================

    final String username =
        (userData['username'] ?? '').toString();

    // Title + showcase (lib/data/achievements.dart).
    // Uses the achievements unlocked so far.
    final List<AchievementProgress> currentProgress =
        achievementProgressForUser(
      {
        ...userData,
        'level': levelInfo.current.level,
        'stats': {
          ...stats.toMap(),
          'rank': (userData['stats'] is Map)
              ? ((userData['stats'] as Map)['rank'] ?? 0)
              : 0,
        },
      },
    );

    int myRank = 0;

    int pointsToTop = 0;

    try {
      await db
          .collection('leaderboard')
          .doc(user.uid)
          .set(
        {
          'firstName': firstNameOf(
            (userData['fullName'] ?? '').toString(),
            username,
          ),
          'username': username,
          'avatarId':
              (userData['avatarId'] ?? defaultAvatarId)
                  .toString(),
          'points': points,
          'level': levelInfo.current.level,
          'completedAssignments':
              stats.completedAssignments,
          'currentStreak': stats.currentStreak,
          'title': equippedTitleText(
            userData,
            currentProgress,
          ),
          'showcase': showcaseIds(
            userData,
            currentProgress,
          ),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(
          merge: true,
        ),
      );

      final QuerySnapshot<Map<String, dynamic>>
          topSnapshot =
          await topLeaderboardQuery().get();

      final List<LeaderboardEntry> top =
          rankLeaderboard(
        topSnapshot.docs,
      );

      myRank =
          findMyEntry(top)?.rank ?? 0;

      pointsToTop =
          pointsToEnterTop(
        top,
        points,
      );
    } catch (error) {
      // e.g. Firestore rules for leaderboard not published.
      debugPrint(
        'Unable to update leaderboard: $error',
      );
    }

    final Map<String, dynamic> newStats = {
      ...stats.toMap(),
      'level': levelInfo.current.level,
      'levelName': levelInfo.current.name,
      'rank': myRank,
      'pointsToTop': pointsToTop,
      // Week of the "this week" numbers (weekly challenges).
      'statsWeek': weekKey(
        DateTime.now(),
      ),
    };

    // =====================================================
    // WEEKLY CHALLENGES (lib/data/weekly_challenges.dart)
    // Save every challenge finished this week (forever).
    // =====================================================

    final List<String> challengesDone =
        readStringList(
      userData['challengesDone'],
    );

    final List<String> newChallenges = [];

    for (final ChallengeProgress item
        in challengeProgressForUser(
      {
        ...userData,
        'stats': newStats,
      },
    )) {
      final String key =
          challengeDoneKey(
        DateTime.now(),
        item.challenge,
      );

      if (item.done &&
          !challengesDone.contains(key)) {
        newChallenges.add(key);
      }
    }

    // =====================================================
    // ACHIEVEMENTS (lib/data/achievements.dart)
    // Save the date of every NEW achievement (kept forever).
    // =====================================================

    final List<AchievementProgress> achievementProgress =
        achievementProgressForUser(
      {
        ...userData,
        'level': levelInfo.current.level,
        'stats': newStats,
        'challengesDone': [
          ...challengesDone,
          ...newChallenges,
        ],
      },
    );

    final Map<String, DateTime> savedAchievements =
        savedUnlocks(
      userData,
    );

    final Map<String, dynamic> newlyUnlocked = {};

    for (final AchievementProgress item
        in achievementProgress) {
      if (item.unlocked &&
          !savedAchievements.containsKey(
            item.achievement.id,
          )) {
        newlyUnlocked[item.achievement.id] =
            Timestamp.now();
      }
    }

    final Map<String, dynamic> update = {
      // Top-level level (used by Leaderboard).
      'level': levelInfo.current.level,

      'stats': {
        ...newStats,
        'updatedAt': FieldValue.serverTimestamp(),
      },
    };

    if (newlyUnlocked.isNotEmpty) {
      update['achievements'] =
          newlyUnlocked;
    }

    if (newChallenges.isNotEmpty) {
      update['challengesDone'] =
          FieldValue.arrayUnion(
        newChallenges,
      );
    }

    // Save this week as achieved (kept forever).
    if (stats.weeklyGoalReached) {
      update['weeklyGoalAchievedWeeks'] =
          FieldValue.arrayUnion(
        [
          weekKey(
            DateTime.now(),
          ),
        ],
      );
    }

    await userRef.set(
      update,
      SetOptions(
        merge: true,
      ),
    );

    return stats;
  } catch (error) {
    debugPrint(
      'Unable to refresh user stats: $error',
    );

    return null;
  }
}