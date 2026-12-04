import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'avatar_options.dart';

// =========================================================
// JIMMY ACHIEVEMENT LIBRARY
// =========================================================
//
// (Replaces lib/data/milestones.dart)
//
// Every achievement has:
//   - a RARITY: Common, Rare, Epic or Legendary
//   - a TARGET value (e.g. complete 5 assignments)
//   - some are HIDDEN (secret) until unlocked
//   - some give a TITLE as a reward (e.g. "Early Bird"),
//     shown on the leaderboard
//
// Rewards are COSMETIC ONLY (titles + showcase). They never
// give extra points, so the leaderboard stays fair.
//
// Values come from users/{uid}:
//   stats.*, points, level, journalDays, diaryDays,
//   avatarId, achievementShares, challengesDone
//
// Once unlocked, an achievement stays unlocked forever:
//   users/{uid}.achievements = { "early_bird": Timestamp }
// (saved by refreshUserStats in user_stats.dart)
// Old unlocks in users/{uid}.milestones are still counted.
//
// The student can also save:
//   users/{uid}.equippedTitle = "early_bird"  (title shown)
//   users/{uid}.showcase      = ["early_bird", ...] (max 3)
// =========================================================

// ---------------------------------------------------------
// RARITY
// ---------------------------------------------------------

enum AchievementRarity {
  common,
  rare,
  epic,
  legendary,
}

class RarityInfo {
  final String label;
  final Color color;
  final Color softColor;

  const RarityInfo({
    required this.label,
    required this.color,
    required this.softColor,
  });
}

RarityInfo rarityInfo(
  AchievementRarity rarity,
) {
  switch (rarity) {
    case AchievementRarity.common:
      return const RarityInfo(
        label: 'Common',
        color: Color(0xFF5F8A6B),
        softColor: Color(0xFFE6F2E9),
      );
    case AchievementRarity.rare:
      return const RarityInfo(
        label: 'Rare',
        color: Color(0xFF2F6FDB),
        softColor: Color(0xFFE3EDFD),
      );
    case AchievementRarity.epic:
      return const RarityInfo(
        label: 'Epic',
        color: Color(0xFF8A3FD1),
        softColor: Color(0xFFF1E6FB),
      );
    case AchievementRarity.legendary:
      return const RarityInfo(
        label: 'Legendary',
        color: Color(0xFFD99A00),
        softColor: Color(0xFFFFF4CC),
      );
  }
}

// ---------------------------------------------------------
// CATEGORIES
// ---------------------------------------------------------

class AchievementCategory {
  final String id;
  final String title;
  final String emoji;

  const AchievementCategory({
    required this.id,
    required this.title,
    required this.emoji,
  });
}

const List<AchievementCategory> achievementCategories = [
  AchievementCategory(id: 'start', title: 'Getting started', emoji: '🚀'),
  AchievementCategory(id: 'complete', title: 'Completion', emoji: '✅'),
  AchievementCategory(id: 'time', title: 'On time', emoji: '⏰'),
  AchievementCategory(id: 'streak', title: 'Streak', emoji: '🔥'),
  AchievementCategory(id: 'weekly', title: 'Weekly goal', emoji: '🏆'),
  AchievementCategory(id: 'points', title: 'Points & level', emoji: '⭐'),
  AchievementCategory(id: 'rank', title: 'Ranking', emoji: '🥇'),
  AchievementCategory(id: 'journal', title: 'Journal', emoji: '📔'),
  AchievementCategory(id: 'challenge', title: 'Weekly challenges', emoji: '⚔️'),
  AchievementCategory(id: 'social', title: 'Social', emoji: '📣'),
  AchievementCategory(id: 'hidden', title: 'Hidden', emoji: '🔮'),
];

// ---------------------------------------------------------
// METRICS (which number an achievement is measured with)
// ---------------------------------------------------------

enum AchievementMetric {
  totalAssignments,
  completedAssignments,
  earlyCompletions,
  onTimeOrEarly,
  lateCompletions,
  highPriorityCompleted,
  weekendCompletions,
  longestStreak,
  activeDays,
  weeklyGoalsCompleted,
  points,
  level,
  rank,
  journalDays,
  checkinStreak,
  diaryDays,
  avatarChanged,
  shares,

  /// Weekly challenges finished (all weeks).
  challengesCompleted,

  /// Number of OTHER achievements unlocked.
  unlockedCount,
}

// ---------------------------------------------------------
// ACHIEVEMENT
// ---------------------------------------------------------

class Achievement {
  final String id;
  final String category;
  final String emoji;
  final String name;
  final String description;
  final AchievementMetric metric;

  /// For rank: the rank to reach (e.g. 15 = Top 15).
  final int target;

  final AchievementRarity rarity;

  /// Hidden until unlocked.
  final bool secret;

  /// Small clue shown while a hidden achievement is locked.
  final String secretHint;

  /// Title reward (null = no title).
  final String? title;

  const Achievement({
    required this.id,
    required this.category,
    required this.emoji,
    required this.name,
    required this.description,
    required this.metric,
    required this.target,
    required this.rarity,
    this.secret = false,
    this.secretHint = '',
    this.title,
  });
}

const List<Achievement> allAchievements = [
  // ---------------- Getting started ----------------
  Achievement(
    id: 'first_step',
    category: 'start',
    emoji: '👣',
    name: 'First Step',
    description: 'Add your first assignment',
    metric: AchievementMetric.totalAssignments,
    target: 1,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'first_finish',
    category: 'start',
    emoji: '🎉',
    name: 'First Finish',
    description: 'Complete your first assignment',
    metric: AchievementMetric.completedAssignments,
    target: 1,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'first_checkin',
    category: 'start',
    emoji: '💛',
    name: 'Hello, Jimmy',
    description: 'Do your first daily check-in',
    metric: AchievementMetric.journalDays,
    target: 1,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'fresh_look',
    category: 'start',
    emoji: '🎨',
    name: 'Fresh Look',
    description: 'Choose your own avatar in Settings',
    metric: AchievementMetric.avatarChanged,
    target: 1,
    rarity: AchievementRarity.common,
  ),

  // ---------------- Completion ----------------
  Achievement(
    id: 'complete_5',
    category: 'complete',
    emoji: '📚',
    name: 'Getting Things Done',
    description: 'Complete 5 assignments',
    metric: AchievementMetric.completedAssignments,
    target: 5,
    rarity: AchievementRarity.rare,
  ),
  Achievement(
    id: 'complete_10',
    category: 'complete',
    emoji: '🎓',
    name: 'Assignment Master',
    description: 'Complete 10 assignments',
    metric: AchievementMetric.completedAssignments,
    target: 10,
    rarity: AchievementRarity.epic,
    title: 'Assignment Master',
  ),
  Achievement(
    id: 'complete_20',
    category: 'complete',
    emoji: '🏛️',
    name: 'Unstoppable',
    description: 'Complete 20 assignments',
    metric: AchievementMetric.completedAssignments,
    target: 20,
    rarity: AchievementRarity.legendary,
    title: 'Unstoppable',
  ),
  Achievement(
    id: 'priority_pro',
    category: 'complete',
    emoji: '🎯',
    name: 'Priority Pro',
    description: 'Complete 3 High priority assignments',
    metric: AchievementMetric.highPriorityCompleted,
    target: 3,
    rarity: AchievementRarity.rare,
    title: 'Priority Pro',
  ),

  // ---------------- On time ----------------
  Achievement(
    id: 'early_bird',
    category: 'time',
    emoji: '🐦',
    name: 'Early Bird',
    description: 'Finish 1 assignment before the deadline day',
    metric: AchievementMetric.earlyCompletions,
    target: 1,
    rarity: AchievementRarity.common,
    title: 'Early Bird',
  ),
  Achievement(
    id: 'on_time_pro',
    category: 'time',
    emoji: '⏰',
    name: 'On-Time Pro',
    description: 'Finish 5 assignments on or before the deadline',
    metric: AchievementMetric.onTimeOrEarly,
    target: 5,
    rarity: AchievementRarity.rare,
  ),
  Achievement(
    id: 'ahead_of_time',
    category: 'time',
    emoji: '🚀',
    name: 'Ahead of Time',
    description: 'Finish 5 assignments before the deadline day',
    metric: AchievementMetric.earlyCompletions,
    target: 5,
    rarity: AchievementRarity.epic,
    title: 'Time Master',
  ),
  Achievement(
    id: 'deadline_slayer',
    category: 'time',
    emoji: '⚔️',
    name: 'Deadline Slayer',
    description: 'Finish 10 assignments before the deadline day',
    metric: AchievementMetric.earlyCompletions,
    target: 10,
    rarity: AchievementRarity.legendary,
    title: 'Deadline Slayer',
  ),

  // ---------------- Streak ----------------
  Achievement(
    id: 'streak_3',
    category: 'streak',
    emoji: '🔥',
    name: 'Warming Up',
    description: 'Reach a 3-day streak',
    metric: AchievementMetric.longestStreak,
    target: 3,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'streak_7',
    category: 'streak',
    emoji: '💪',
    name: 'One Week Strong',
    description: 'Reach a 7-day streak',
    metric: AchievementMetric.longestStreak,
    target: 7,
    rarity: AchievementRarity.rare,
    title: 'Week Warrior',
  ),
  Achievement(
    id: 'streak_14',
    category: 'streak',
    emoji: '🌟',
    name: 'Habit Builder',
    description: 'Reach a 14-day streak',
    metric: AchievementMetric.longestStreak,
    target: 14,
    rarity: AchievementRarity.epic,
    title: 'Streak Master',
  ),
  Achievement(
    id: 'streak_30',
    category: 'streak',
    emoji: '🌋',
    name: 'Unbreakable',
    description: 'Reach a 30-day streak',
    metric: AchievementMetric.longestStreak,
    target: 30,
    rarity: AchievementRarity.legendary,
    title: 'Unbreakable',
  ),
  Achievement(
    id: 'active_30',
    category: 'streak',
    emoji: '📆',
    name: 'Regular',
    description: 'Be active on 30 different days',
    metric: AchievementMetric.activeDays,
    target: 30,
    rarity: AchievementRarity.rare,
  ),

  // ---------------- Weekly goal ----------------
  Achievement(
    id: 'weekly_1',
    category: 'weekly',
    emoji: '🎯',
    name: 'Goal Getter',
    description: 'Reach your weekly goal once',
    metric: AchievementMetric.weeklyGoalsCompleted,
    target: 1,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'weekly_4',
    category: 'weekly',
    emoji: '🏆',
    name: 'Consistent Champion',
    description: 'Reach your weekly goal in 4 weeks',
    metric: AchievementMetric.weeklyGoalsCompleted,
    target: 4,
    rarity: AchievementRarity.rare,
    title: 'Consistent Bee',
  ),
  Achievement(
    id: 'weekly_8',
    category: 'weekly',
    emoji: '🗓️',
    name: 'Goal Machine',
    description: 'Reach your weekly goal in 8 weeks',
    metric: AchievementMetric.weeklyGoalsCompleted,
    target: 8,
    rarity: AchievementRarity.epic,
    title: 'Goal Machine',
  ),

  // ---------------- Points & level ----------------
  Achievement(
    id: 'points_500',
    category: 'points',
    emoji: '⭐',
    name: 'Star Collector',
    description: 'Collect 500 points',
    metric: AchievementMetric.points,
    target: 500,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'points_1000',
    category: 'points',
    emoji: '🌠',
    name: 'Point Hunter',
    description: 'Collect 1,000 points',
    metric: AchievementMetric.points,
    target: 1000,
    rarity: AchievementRarity.rare,
  ),
  Achievement(
    id: 'points_2000',
    category: 'points',
    emoji: '✨',
    name: 'Superstar',
    description: 'Collect 2,000 points',
    metric: AchievementMetric.points,
    target: 2000,
    rarity: AchievementRarity.epic,
    title: 'Superstar',
  ),
  Achievement(
    id: 'level_5',
    category: 'points',
    emoji: '🍯',
    name: 'Honey Maker',
    description: 'Reach Level 5',
    metric: AchievementMetric.level,
    target: 5,
    rarity: AchievementRarity.rare,
  ),
  Achievement(
    id: 'queen_bee',
    category: 'points',
    emoji: '👑',
    name: 'Queen Bee',
    description: 'Reach Level 10, the highest level',
    metric: AchievementMetric.level,
    target: 10,
    rarity: AchievementRarity.legendary,
    title: 'Queen Bee',
  ),

  // ---------------- Ranking ----------------
  Achievement(
    id: 'top_15',
    category: 'rank',
    emoji: '🏅',
    name: 'On the Board',
    description: 'Enter the Top 15 leaderboard',
    metric: AchievementMetric.rank,
    target: 15,
    rarity: AchievementRarity.rare,
  ),
  Achievement(
    id: 'top_3',
    category: 'rank',
    emoji: '🥉',
    name: 'Podium Finish',
    description: 'Reach the Top 3',
    metric: AchievementMetric.rank,
    target: 3,
    rarity: AchievementRarity.epic,
    title: 'Podium Star',
  ),
  Achievement(
    id: 'rank_1',
    category: 'rank',
    emoji: '🥇',
    name: 'Number One',
    description: 'Reach #1 on the leaderboard',
    metric: AchievementMetric.rank,
    target: 1,
    rarity: AchievementRarity.legendary,
    title: 'Champion',
  ),

  // ---------------- Journal ----------------
  Achievement(
    id: 'journal_3',
    category: 'journal',
    emoji: '📝',
    name: 'Dear Diary',
    description: 'Check in on 3 different days',
    metric: AchievementMetric.journalDays,
    target: 3,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'journal_7',
    category: 'journal',
    emoji: '📔',
    name: 'Self-Care Star',
    description: 'Check in on 7 different days',
    metric: AchievementMetric.journalDays,
    target: 7,
    rarity: AchievementRarity.rare,
  ),
  Achievement(
    id: 'checkin_streak_7',
    category: 'journal',
    emoji: '🌼',
    name: 'Daily Habit',
    description: 'Check in 7 days in a row',
    metric: AchievementMetric.checkinStreak,
    target: 7,
    rarity: AchievementRarity.rare,
    title: 'Mindful Bee',
  ),
  Achievement(
    id: 'journal_30',
    category: 'journal',
    emoji: '📚',
    name: 'Journal Keeper',
    description: 'Check in on 30 different days',
    metric: AchievementMetric.journalDays,
    target: 30,
    rarity: AchievementRarity.epic,
    title: 'Reflective Bee',
  ),

  // ---------------- Weekly challenges ----------------
  Achievement(
    id: 'challenge_1',
    category: 'challenge',
    emoji: '⚔️',
    name: 'Challenger',
    description: 'Finish your first weekly challenge',
    metric: AchievementMetric.challengesCompleted,
    target: 1,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'challenge_10',
    category: 'challenge',
    emoji: '🛡️',
    name: 'Challenge Hunter',
    description: 'Finish 10 weekly challenges',
    metric: AchievementMetric.challengesCompleted,
    target: 10,
    rarity: AchievementRarity.epic,
    title: 'Challenge Hunter',
  ),

  // ---------------- Social ----------------
  Achievement(
    id: 'first_share',
    category: 'social',
    emoji: '📣',
    name: 'Social Bee',
    description: 'Share an achievement on another platform',
    metric: AchievementMetric.shares,
    target: 1,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'share_5',
    category: 'social',
    emoji: '📢',
    name: 'Buzz Maker',
    description: 'Share 5 achievements on other platforms',
    metric: AchievementMetric.shares,
    target: 5,
    rarity: AchievementRarity.rare,
    title: 'Buzz Maker',
  ),

  // ---------------- Hidden ----------------
  Achievement(
    id: 'weekend_warrior',
    category: 'hidden',
    emoji: '🏖️',
    name: 'Weekend Warrior',
    description: 'Complete an assignment on a Saturday or Sunday',
    metric: AchievementMetric.weekendCompletions,
    target: 1,
    rarity: AchievementRarity.rare,
    secret: true,
    secretHint: 'Some heroes work when others rest...',
    title: 'Weekend Warrior',
  ),
  Achievement(
    id: 'better_late',
    category: 'hidden',
    emoji: '⌛',
    name: 'Better Late Than Never',
    description: 'Complete an assignment after its deadline',
    metric: AchievementMetric.lateCompletions,
    target: 1,
    rarity: AchievementRarity.common,
    secret: true,
    secretHint: 'Finishing is what matters...',
  ),
  Achievement(
    id: 'storyteller',
    category: 'hidden',
    emoji: '✍️',
    name: 'Storyteller',
    description: 'Write in your "Dear diary" on 5 different days',
    metric: AchievementMetric.diaryDays,
    target: 5,
    rarity: AchievementRarity.rare,
    secret: true,
    secretHint: 'Your diary has a lot to say...',
    title: 'Storyteller',
  ),
  Achievement(
    id: 'collector',
    category: 'hidden',
    emoji: '🧩',
    name: 'Collector',
    description: 'Unlock 15 achievements',
    metric: AchievementMetric.unlockedCount,
    target: 15,
    rarity: AchievementRarity.epic,
    secret: true,
    secretHint: 'Keep collecting...',
    title: 'Collector',
  ),
  Achievement(
    id: 'completionist',
    category: 'hidden',
    emoji: '💯',
    name: 'Completionist',
    description: 'Unlock every other achievement',
    metric: AchievementMetric.unlockedCount,
    // All achievements except this one (41 - 1).
    target: 40,
    rarity: AchievementRarity.legendary,
    secret: true,
    secretHint: 'Only for the true Jimmy legend...',
    title: 'Jimmy Legend',
  ),
];

Achievement? achievementById(
  String? id,
) {
  for (final Achievement a in allAchievements) {
    if (a.id == id) {
      return a;
    }
  }

  return null;
}

AchievementCategory? categoryById(
  String id,
) {
  for (final AchievementCategory c
      in achievementCategories) {
    if (c.id == id) {
      return c;
    }
  }

  return null;
}

// =========================================================
// PROGRESS
// =========================================================

class AchievementProgress {
  final Achievement achievement;

  /// Current value (for rank: current rank, 0 = not ranked).
  final int current;

  final bool unlocked;

  /// When it was first unlocked (null if not saved yet).
  final DateTime? unlockedAt;

  const AchievementProgress({
    required this.achievement,
    required this.current,
    required this.unlocked,
    required this.unlockedAt,
  });

  /// Hidden achievement that is still locked.
  bool get isHidden =>
      achievement.secret && !unlocked;

  /// 0.0 – 1.0 (rank: 0 or 1).
  double get fraction {
    if (unlocked) {
      return 1.0;
    }

    if (achievement.metric ==
        AchievementMetric.rank) {
      return 0.0;
    }

    if (achievement.target <= 0) {
      return 0.0;
    }

    return (current / achievement.target)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  /// "3 / 7", "Your rank: #12", "Not in the Top 15 yet"
  String get progressText {
    if (achievement.metric ==
        AchievementMetric.rank) {
      return current > 0
          ? 'Your rank: #$current'
          : 'Not in the Top 15 yet';
    }

    final int shown =
        current > achievement.target
            ? achievement.target
            : current;

    return '$shown / ${achievement.target}';
  }
}

int _num(
  dynamic value,
) {
  return value is num ? value.toInt() : 0;
}

int _listLength(
  dynamic value,
) {
  return value is List ? value.length : 0;
}

/// Current value of each metric from a users/{uid} document
/// (except unlockedCount, which is worked out later).
Map<AchievementMetric, int> achievementValuesFromUser(
  Map<String, dynamic> userData,
) {
  final dynamic rawStats =
      userData['stats'];

  final Map stats =
      rawStats is Map ? rawStats : {};

  final String avatarId =
      (userData['avatarId'] ?? '').toString();

  return {
    AchievementMetric.totalAssignments:
        _num(stats['totalAssignments']),
    AchievementMetric.completedAssignments:
        _num(stats['completedAssignments']),
    AchievementMetric.earlyCompletions:
        _num(stats['earlyCompletions']),
    AchievementMetric.onTimeOrEarly:
        _num(stats['earlyCompletions']) +
            _num(stats['onTimeCompletions']),
    AchievementMetric.lateCompletions:
        _num(stats['lateCompletions']),
    AchievementMetric.highPriorityCompleted:
        _num(stats['highPriorityCompleted']),
    AchievementMetric.weekendCompletions:
        _num(stats['weekendCompletions']),
    AchievementMetric.longestStreak:
        _num(stats['longestStreak']),
    AchievementMetric.activeDays:
        _num(stats['activeDays']),
    AchievementMetric.weeklyGoalsCompleted:
        _num(stats['weeklyGoalsCompleted']),
    AchievementMetric.points:
        _num(userData['points']),
    AchievementMetric.level:
        _num(userData['level']) == 0
            ? 1
            : _num(userData['level']),
    AchievementMetric.rank:
        _num(stats['rank']),
    AchievementMetric.journalDays:
        _listLength(userData['journalDays']),
    AchievementMetric.checkinStreak:
        _num(stats['checkinStreak']),
    AchievementMetric.diaryDays:
        _listLength(userData['diaryDays']),
    AchievementMetric.avatarChanged:
        avatarId.isNotEmpty &&
                avatarId != defaultAvatarId &&
                avatarOptions.any(
                  (avatar) => avatar.id == avatarId,
                )
            ? 1
            : 0,
    AchievementMetric.shares:
        _num(userData['achievementShares']),
    AchievementMetric.challengesCompleted:
        _listLength(userData['challengesDone']),
  };
}

bool isAchievementReached(
  Achievement achievement,
  int value,
) {
  if (achievement.metric ==
      AchievementMetric.rank) {
    return value > 0 &&
        value <= achievement.target;
  }

  return value >= achievement.target;
}

/// Saved unlock dates (new "achievements" map + old
/// "milestones" map from before the Achievement Library).
Map<String, DateTime> savedUnlocks(
  Map<String, dynamic> userData,
) {
  final Map<String, DateTime> result = {};

  for (final String field in [
    'milestones',
    'achievements',
  ]) {
    final dynamic raw =
        userData[field];

    if (raw is! Map) {
      continue;
    }

    raw.forEach(
      (key, value) {
        if (value is Timestamp) {
          result.putIfAbsent(
            key.toString(),
            () => value.toDate(),
          );
        }
      },
    );
  }

  return result;
}

/// Progress of every achievement for a users/{uid} document.
List<AchievementProgress> achievementProgressForUser(
  Map<String, dynamic> userData,
) {
  final Map<AchievementMetric, int> values =
      achievementValuesFromUser(
    userData,
  );

  final Map<String, DateTime> saved =
      savedUnlocks(
    userData,
  );

  AchievementProgress build(
    Achievement achievement,
    int value,
  ) {
    final DateTime? savedAt =
        saved[achievement.id];

    return AchievementProgress(
      achievement: achievement,
      current: value,
      unlocked: savedAt != null ||
          isAchievementReached(
            achievement,
            value,
          ),
      unlockedAt: savedAt,
    );
  }

  // 1. Normal achievements.
  final Map<String, AchievementProgress> byId = {};

  for (final Achievement a in allAchievements) {
    if (a.metric ==
        AchievementMetric.unlockedCount) {
      continue;
    }

    byId[a.id] = build(
      a,
      values[a.metric] ?? 0,
    );
  }

  // 2. "Collection" achievements count the others.
  final int unlockedCount =
      byId.values
          .where(
            (item) => item.unlocked,
          )
          .length;

  for (final Achievement a in allAchievements) {
    if (a.metric ==
        AchievementMetric.unlockedCount) {
      byId[a.id] = build(
        a,
        a.id == 'completionist'
            ? unlockedCount +
                (byId['collector']?.unlocked == true
                    ? 1
                    : 0)
            : unlockedCount,
      );
    }
  }

  // Keep the order of allAchievements.
  return allAchievements
      .map(
        (a) => byId[a.id]!,
      )
      .toList();
}

/// Up to [count] locked (not hidden) achievements
/// that are closest to done.
List<AchievementProgress> nextAchievements(
  List<AchievementProgress> progress, {
  int count = 3,
}) {
  final List<AchievementProgress> locked =
      progress
          .where(
            (item) =>
                !item.unlocked &&
                !item.achievement.secret,
          )
          .toList();

  locked.sort(
    (a, b) => b.fraction.compareTo(
      a.fraction,
    ),
  );

  return locked.take(count).toList();
}

/// Unlocked achievements, newest first.
List<AchievementProgress> recentUnlocks(
  List<AchievementProgress> progress,
) {
  final List<AchievementProgress> unlocked =
      progress
          .where(
            (item) => item.unlocked,
          )
          .toList();

  unlocked.sort(
    (a, b) {
      final DateTime aDate =
          a.unlockedAt ?? DateTime(2000);

      final DateTime bDate =
          b.unlockedAt ?? DateTime(2000);

      return bDate.compareTo(aDate);
    },
  );

  return unlocked;
}

// =========================================================
// TITLE + SHOWCASE (cosmetic rewards)
// =========================================================

const int showcaseSize = 3;

/// The title the student is using (only if still unlocked).
String equippedTitleText(
  Map<String, dynamic> userData,
  List<AchievementProgress> progress,
) {
  final String id =
      (userData['equippedTitle'] ?? '').toString();

  for (final AchievementProgress item
      in progress) {
    if (item.achievement.id == id &&
        item.unlocked &&
        item.achievement.title != null) {
      return item.achievement.title!;
    }
  }

  return '';
}

/// The student's showcase (only unlocked achievements, max 3).
List<String> showcaseIds(
  Map<String, dynamic> userData,
  List<AchievementProgress> progress,
) {
  final dynamic raw =
      userData['showcase'];

  if (raw is! List) {
    return [];
  }

  final Set<String> unlocked =
      progress
          .where(
            (item) => item.unlocked,
          )
          .map(
            (item) => item.achievement.id,
          )
          .toSet();

  return raw
      .map(
        (id) => id.toString(),
      )
      .where(
        unlocked.contains,
      )
      .take(showcaseSize)
      .toList();
}

Future<void> _saveUserFields(
  Map<String, dynamic> data,
) async {
  final User? user =
      FirebaseAuth.instance.currentUser;

  if (user == null) {
    return;
  }

  await FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .set(
    data,
    SetOptions(
      merge: true,
    ),
  );
}

/// Use an achievement's title ('' = no title).
Future<void> saveEquippedTitle(
  String achievementId,
) {
  return _saveUserFields(
    {
      'equippedTitle': achievementId,
    },
  );
}

/// Save the showcase (max 3).
Future<void> saveShowcase(
  List<String> ids,
) {
  return _saveUserFields(
    {
      'showcase': ids.take(showcaseSize).toList(),
    },
  );
}

/// Count a share (for the Social achievements).
Future<void> recordAchievementShare() {
  return _saveUserFields(
    {
      'achievementShares':
          FieldValue.increment(1),
    },
  );
}

/// Remember that the unlock pop-ups were seen.
Future<void> markAchievementsSeen() {
  return _saveUserFields(
    {
      'achievementsSeenAt': Timestamp.now(),
    },
  );
}