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

  // ---------- Added with the badge artwork ----------

  /// Completed between 10 PM and 4 AM.
  nightCompletions,

  /// Completed on the 7th of a month.
  luckyCompletions,

  /// Completed on the deadline day after 9 PM.
  lastSecondCompletions,

  /// Most assignments completed on one day.
  bestDayCompletions,

  /// Most assignments completed in one week (Mon–Sun).
  bestWeekCompletions,

  /// Longest run of completions in a row that were not late.
  flawlessRun,

  /// Assignments with a "Planned finish" date.
  plannedAssignments,

  /// Assignments with an evidence link.
  evidenceLinks,

  /// Times the student came back after 7+ days away.
  comebacks,

  /// 1 after tapping the Jimmy logo 10 times.
  tickledJimmy,

  /// 1 after a Daily check-in on the student's birthday.
  birthdayCheckin,

  /// Number of hidden achievements unlocked.
  hiddenUnlocked,

  // ---------- Badge artwork 57-75 ----------

  /// Completed between 5 AM and 9 AM.
  morningCompletions,

  /// Progress updates saved (or assignments started).
  progressUpdates,

  /// 1 after using the search bar.
  usedSearch,

  /// 1 after saving Settings with Deadline reminders on.
  remindersOn,

  /// Profile parts filled in: name, avatar, birthday.
  profileParts,

  /// Finished on time without changing the deadline.
  keptDeadlines,

  /// Assignments with a reflection.
  reflections,

  /// On-time rate % (after 10 completions).
  onTimeRate,

  /// All assignments completed (count, else 0).
  clearedList,

  /// Assignments with extra info.
  detailedAssignments,

  /// Completed within 24 hours of being added.
  quickCompletions,

  /// All completed and none late (count, else 0).
  clearedNoLate,

  /// Most assignments completed in one month.
  bestMonthCompletions,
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
    // All achievements except this one (75 - 1).
    target: 74,
    rarity: AchievementRarity.legendary,
    secret: true,
    secretHint: 'Only for the true Jimmy legend...',
    title: 'Jimmy Legend',
  ),

  // =======================================================
  // MORE BADGES (added with the badge artwork)
  // =======================================================

  // ---------------- Getting started ----------------
  Achievement(
    id: 'new_sprout',
    category: 'start',
    emoji: '🌱',
    name: 'New Sprout',
    description: 'Reach Level 2 by collecting 200 points',
    metric: AchievementMetric.level,
    target: 2,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'bright_idea',
    category: 'start',
    emoji: '💡',
    name: 'Bright Idea',
    description: 'Add an evidence link (your work) to 3 assignments',
    metric: AchievementMetric.evidenceLinks,
    target: 3,
    rarity: AchievementRarity.common,
  ),

  // ---------------- Completion ----------------
  Achievement(
    id: 'focus_mode',
    category: 'complete',
    emoji: '🎧',
    name: 'Focus Mode',
    description: 'Complete 3 assignments in the same week (Mon–Sun)',
    metric: AchievementMetric.bestWeekCompletions,
    target: 3,
    rarity: AchievementRarity.rare,
  ),
  Achievement(
    id: 'one_day_legend',
    category: 'complete',
    emoji: '⚡',
    name: 'One Day Legend',
    description: 'Complete 3 assignments on the same day',
    metric: AchievementMetric.bestDayCompletions,
    target: 3,
    rarity: AchievementRarity.epic,
    title: 'One Day Legend',
  ),

  // ---------------- On time ----------------
  Achievement(
    id: 'planner_pro',
    category: 'time',
    emoji: '🗓️',
    name: 'Planner Pro',
    description: 'Set a "Planned finish" date on 5 assignments',
    metric: AchievementMetric.plannedAssignments,
    target: 5,
    rarity: AchievementRarity.rare,
    title: 'Planner Pro',
  ),
  Achievement(
    id: 'flawless',
    category: 'time',
    emoji: '💎',
    name: 'Flawless',
    description: 'Finish 10 assignments in a row on or before the deadline (none late)',
    metric: AchievementMetric.flawlessRun,
    target: 10,
    rarity: AchievementRarity.legendary,
    title: 'Flawless',
  ),

  // ---------------- Streak ----------------
  Achievement(
    id: 'study_fuel',
    category: 'streak',
    emoji: '☕',
    name: 'Study Fuel',
    description: 'Work on your assignments on 10 different days',
    metric: AchievementMetric.activeDays,
    target: 10,
    rarity: AchievementRarity.common,
  ),

  // ---------------- Points & level ----------------
  Achievement(
    id: 'hall_of_fame',
    category: 'points',
    emoji: '🏛️',
    name: 'Hall of Fame',
    description: 'Collect 5,000 points',
    metric: AchievementMetric.points,
    target: 5000,
    rarity: AchievementRarity.legendary,
    title: 'Hall of Famer',
  ),

  // ---------------- Hidden ----------------
  Achievement(
    id: 'night_owl',
    category: 'hidden',
    emoji: '🦉',
    name: 'Night Owl',
    description: 'Complete an assignment late at night (between 10 PM and 4 AM)',
    metric: AchievementMetric.nightCompletions,
    target: 1,
    rarity: AchievementRarity.rare,
    secret: true,
    secretHint: 'The moon is up and you are still buzzing...',
    title: 'Night Owl',
  ),
  Achievement(
    id: 'comeback_kid',
    category: 'hidden',
    emoji: '🔄',
    name: 'Comeback Kid',
    description: 'Come back and update an assignment after 7 or more days away',
    metric: AchievementMetric.comebacks,
    target: 1,
    rarity: AchievementRarity.rare,
    secret: true,
    secretHint: 'Every hive welcomes its bees back...',
  ),
  Achievement(
    id: 'tickle_jimmy',
    category: 'hidden',
    emoji: '🤭',
    name: 'Tickle Jimmy',
    description: 'Tap the Jimmy bee logo in the top bar 10 times quickly',
    metric: AchievementMetric.tickledJimmy,
    target: 1,
    rarity: AchievementRarity.common,
    secret: true,
    secretHint: 'Jimmy is a little ticklish...',
  ),
  Achievement(
    id: 'birthday_buzz',
    category: 'hidden',
    emoji: '🎂',
    name: 'Birthday Buzz',
    description: 'Set your birthday in Settings, then do your Daily check-in on your birthday',
    metric: AchievementMetric.birthdayCheckin,
    target: 1,
    rarity: AchievementRarity.rare,
    secret: true,
    secretHint: 'A special day deserves a special check-in...',
  ),
  Achievement(
    id: 'lucky_clover',
    category: 'hidden',
    emoji: '🍀',
    name: 'Lucky Clover',
    description: 'Complete an assignment on the 7th day of any month',
    metric: AchievementMetric.luckyCompletions,
    target: 1,
    rarity: AchievementRarity.common,
    secret: true,
    secretHint: 'Lucky number seven...',
  ),
  Achievement(
    id: 'last_second_hero',
    category: 'hidden',
    emoji: '🦸',
    name: 'Last Second Hero',
    description: 'Complete an assignment on its deadline day after 9 PM',
    metric: AchievementMetric.lastSecondCompletions,
    target: 1,
    rarity: AchievementRarity.rare,
    secret: true,
    secretHint: 'Just before the clock runs out...',
  ),
  Achievement(
    id: 'secret_explorer',
    category: 'hidden',
    emoji: '🗝️',
    name: 'Secret Explorer',
    description: 'Unlock 3 hidden achievements',
    metric: AchievementMetric.hiddenUnlocked,
    target: 3,
    rarity: AchievementRarity.epic,
    secret: true,
    secretHint: 'Some badges like to hide...',
    title: 'Secret Explorer',
  ),

  // =======================================================
  // EVEN MORE BADGES (badge artwork 57-75)
  // =======================================================

  // ---------------- Getting started ----------------
  Achievement(
    id: 'moving_forward',
    category: 'start',
    emoji: '➡️',
    name: 'Moving Forward',
    description: 'Update the progress of an assignment (move the slider and save)',
    metric: AchievementMetric.progressUpdates,
    target: 1,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'search_scout',
    category: 'start',
    emoji: '🔍',
    name: 'Search Scout',
    description: 'Use the search bar in Assignment Management to find an assignment',
    metric: AchievementMetric.usedSearch,
    target: 1,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'stay_alert',
    category: 'start',
    emoji: '🔔',
    name: 'Stay Alert',
    description: 'Turn on Deadline reminders in Settings and press Save',
    metric: AchievementMetric.remindersOn,
    target: 1,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'profile_ready',
    category: 'start',
    emoji: '🪪',
    name: 'Profile Ready',
    description: 'Complete your profile in Settings: full name, a new avatar and your birthday',
    metric: AchievementMetric.profileParts,
    target: 3,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'cloud_uploader',
    category: 'start',
    emoji: '☁️',
    name: 'Cloud Uploader',
    description: 'Add your first evidence link (e.g. Google Drive) to an assignment',
    metric: AchievementMetric.evidenceLinks,
    target: 1,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'task_builder',
    category: 'start',
    emoji: '🧱',
    name: 'Task Builder',
    description: 'Add 20 assignments',
    metric: AchievementMetric.totalAssignments,
    target: 20,
    rarity: AchievementRarity.rare,
  ),
  Achievement(
    id: 'detail_keeper',
    category: 'start',
    emoji: '📝',
    name: 'Detail Keeper',
    description: 'Write extra info (notes) on 10 assignments',
    metric: AchievementMetric.detailedAssignments,
    target: 10,
    rarity: AchievementRarity.rare,
  ),

  // ---------------- Completion ----------------
  Achievement(
    id: 'progress_tracker',
    category: 'complete',
    emoji: '📈',
    name: 'Progress Tracker',
    description: 'Save 25 progress updates on your assignments',
    metric: AchievementMetric.progressUpdates,
    target: 25,
    rarity: AchievementRarity.rare,
  ),
  Achievement(
    id: 'speed_runner',
    category: 'complete',
    emoji: '👟',
    name: 'Speed Runner',
    description: 'Complete 3 assignments within 24 hours of adding them',
    metric: AchievementMetric.quickCompletions,
    target: 3,
    rarity: AchievementRarity.rare,
  ),
  Achievement(
    id: 'clean_sweep',
    category: 'complete',
    emoji: '🧹',
    name: 'Clean Sweep',
    description: 'Complete every assignment on your list (at least 5 added, none left unfinished)',
    metric: AchievementMetric.clearedList,
    target: 5,
    rarity: AchievementRarity.rare,
  ),
  Achievement(
    id: 'all_clear',
    category: 'complete',
    emoji: '📦',
    name: 'All Clear',
    description: 'Complete every assignment on your list with none late (at least 15 added)',
    metric: AchievementMetric.clearedNoLate,
    target: 15,
    rarity: AchievementRarity.epic,
    title: 'All Clear',
  ),
  Achievement(
    id: 'month_master',
    category: 'complete',
    emoji: '📅',
    name: 'Month Master',
    description: 'Complete 10 assignments in the same month',
    metric: AchievementMetric.bestMonthCompletions,
    target: 10,
    rarity: AchievementRarity.epic,
    title: 'Month Master',
  ),

  // ---------------- On time ----------------
  Achievement(
    id: 'morning_person',
    category: 'time',
    emoji: '🌅',
    name: 'Morning Person',
    description: 'Complete an assignment in the morning (between 5 AM and 9 AM)',
    metric: AchievementMetric.morningCompletions,
    target: 1,
    rarity: AchievementRarity.common,
  ),
  Achievement(
    id: 'deadline_keeper',
    category: 'time',
    emoji: '🛡️',
    name: 'Deadline Keeper',
    description: 'Finish 5 assignments on time without ever extending their deadline',
    metric: AchievementMetric.keptDeadlines,
    target: 5,
    rarity: AchievementRarity.rare,
  ),
  Achievement(
    id: 'dashboard_pro',
    category: 'time',
    emoji: '📊',
    name: 'Dashboard Pro',
    description: 'Keep your on-time rate at 80% or higher after completing at least 10 assignments',
    metric: AchievementMetric.onTimeRate,
    target: 80,
    rarity: AchievementRarity.rare,
  ),
  Achievement(
    id: 'time_wizard',
    category: 'time',
    emoji: '🧙',
    name: 'Time Wizard',
    description: 'Finish 20 assignments early (before the deadline day)',
    metric: AchievementMetric.earlyCompletions,
    target: 20,
    rarity: AchievementRarity.legendary,
    title: 'Time Wizard',
  ),

  // ---------------- Journal ----------------
  Achievement(
    id: 'deep_thinker',
    category: 'journal',
    emoji: '💭',
    name: 'Deep Thinker',
    description: 'Write a reflection (what you did or learned) when updating 5 assignments',
    metric: AchievementMetric.reflections,
    target: 5,
    rarity: AchievementRarity.rare,
  ),

  // ---------------- Points & level ----------------
  Achievement(
    id: 'peak_performer',
    category: 'points',
    emoji: '🏔️',
    name: 'Peak Performer',
    description: 'Reach Level 8 (Honey Master) by collecting 2,000 points',
    metric: AchievementMetric.level,
    target: 8,
    rarity: AchievementRarity.epic,
    title: 'Peak Performer',
  ),

  // ---------------- Collection ----------------
  Achievement(
    id: 'treasure_keeper',
    category: 'social',
    emoji: '💰',
    name: 'Treasure Keeper',
    description: 'Unlock 40 other achievements',
    metric: AchievementMetric.unlockedCount,
    target: 40,
    rarity: AchievementRarity.legendary,
    title: 'Treasure Keeper',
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

/// True if a Daily check-in was done on the student's
/// birthday. users/{uid}.birthday = "MM-DD" (set in Settings),
/// journalDays = ["2026-03-12", ...].
bool _checkedInOnBirthday(
  Map<String, dynamic> userData,
) {
  final String birthday =
      (userData['birthday'] ?? '').toString();

  if (birthday.length != 5) {
    return false;
  }

  final dynamic days =
      userData['journalDays'];

  if (days is! List) {
    return false;
  }

  return days.any(
    (day) => day.toString().endsWith(
          '-$birthday',
        ),
  );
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
    AchievementMetric.nightCompletions:
        _num(stats['nightCompletions']),
    AchievementMetric.luckyCompletions:
        _num(stats['luckyCompletions']),
    AchievementMetric.lastSecondCompletions:
        _num(stats['lastSecondCompletions']),
    AchievementMetric.bestDayCompletions:
        _num(stats['bestDayCompletions']),
    AchievementMetric.bestWeekCompletions:
        _num(stats['bestWeekCompletions']),
    AchievementMetric.flawlessRun:
        _num(stats['flawlessRun']),
    AchievementMetric.plannedAssignments:
        _num(stats['plannedAssignments']),
    AchievementMetric.evidenceLinks:
        _num(stats['evidenceLinks']),
    AchievementMetric.comebacks:
        _num(stats['comebacks']),
    AchievementMetric.tickledJimmy:
        userData['tickledJimmy'] == true ? 1 : 0,
    AchievementMetric.birthdayCheckin:
        _checkedInOnBirthday(userData) ? 1 : 0,
    AchievementMetric.morningCompletions:
        _num(stats['morningCompletions']),
    // Saved updates, or at least the assignments
    // already started (for older accounts).
    AchievementMetric.progressUpdates:
        _num(userData['progressUpdates']) >
                _num(stats['startedAssignments'])
            ? _num(userData['progressUpdates'])
            : _num(stats['startedAssignments']),
    AchievementMetric.usedSearch:
        userData['usedSearch'] == true ? 1 : 0,
    AchievementMetric.remindersOn:
        userData['settings'] is Map &&
                (userData['settings'] as Map)['deadlineReminder'] == true
            ? 1
            : 0,
    AchievementMetric.profileParts:
        ((userData['fullName'] ?? '').toString().trim().isNotEmpty ? 1 : 0) +
            (avatarId.isNotEmpty && avatarId != defaultAvatarId ? 1 : 0) +
            ((userData['birthday'] ?? '').toString().length == 5 ? 1 : 0),
    AchievementMetric.keptDeadlines:
        _num(stats['keptDeadlines']),
    AchievementMetric.reflections:
        _num(stats['reflections']),
    AchievementMetric.onTimeRate:
        _num(stats['onTimeRate']),
    AchievementMetric.clearedList:
        _num(stats['clearedList']),
    AchievementMetric.detailedAssignments:
        _num(stats['detailedAssignments']),
    AchievementMetric.quickCompletions:
        _num(stats['quickCompletions']),
    AchievementMetric.clearedNoLate:
        _num(stats['clearedNoLate']),
    AchievementMetric.bestMonthCompletions:
        _num(stats['bestMonthCompletions']),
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

  // "Collection" achievements count the others, so they
  // are worked out after the normal ones.
  bool isCollection(
    Achievement a,
  ) {
    return a.metric == AchievementMetric.unlockedCount ||
        a.metric == AchievementMetric.hiddenUnlocked;
  }

  // 1. Normal achievements.
  final Map<String, AchievementProgress> byId = {};

  for (final Achievement a in allAchievements) {
    if (isCollection(a)) {
      continue;
    }

    byId[a.id] = build(
      a,
      values[a.metric] ?? 0,
    );
  }

  final int unlockedCount =
      byId.values
          .where(
            (item) => item.unlocked,
          )
          .length;

  final int hiddenCount =
      byId.values
          .where(
            (item) =>
                item.unlocked &&
                item.achievement.secret,
          )
          .length;

  // 2. Secret Explorer (hidden badges unlocked).
  for (final Achievement a in allAchievements) {
    if (a.metric ==
        AchievementMetric.hiddenUnlocked) {
      byId[a.id] = build(
        a,
        hiddenCount,
      );
    }
  }

  // 3. Collector, then Completionist (counts everything
  //    else, including Collector and Secret Explorer).
  for (final Achievement a in allAchievements) {
    if (a.metric !=
        AchievementMetric.unlockedCount) {
      continue;
    }

    if (a.id == 'completionist') {
      continue;
    }

    byId[a.id] = build(
      a,
      unlockedCount,
    );
  }

  for (final Achievement a in allAchievements) {
    if (a.id != 'completionist') {
      continue;
    }

    final int others =
        byId.entries
            .where(
              (entry) =>
                  entry.key != 'completionist' &&
                  entry.value.unlocked,
            )
            .length;

    byId[a.id] = build(
      a,
      others,
    );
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

// ---------------------------------------------------------
// BADGE ARTWORK
// ---------------------------------------------------------
//
// assets/images/badges/<achievement id>.png
// (320 x 320, transparent; originals in design/badges_original)
// ---------------------------------------------------------

String achievementImage(
  Achievement achievement,
) {
  return 'assets/images/badges/${achievement.id}.png';
}

/// Shown for hidden achievements that are still locked.
const String hiddenAchievementImage =
    'assets/images/badges/hidden_locked.png';

// ---------------------------------------------------------
// TAKING BADGES BACK (after an assignment is deleted)
// ---------------------------------------------------------
//
// Points from a deleted assignment are removed, so badges that
// came from that assignment are removed too. Only badges based
// on assignments (and points/level) can be taken back. Badges
// for other things (streaks, journal, check-ins, profile,
// challenges, leaderboard rank...) are kept forever.
// ---------------------------------------------------------

/// Metrics worked out only from the student's assignments
/// (or from points, which go down when an assignment is deleted).
const Set<AchievementMetric> assignmentBasedMetrics = {
  AchievementMetric.totalAssignments,
  AchievementMetric.completedAssignments,
  AchievementMetric.earlyCompletions,
  AchievementMetric.onTimeOrEarly,
  AchievementMetric.lateCompletions,
  AchievementMetric.highPriorityCompleted,
  AchievementMetric.weekendCompletions,
  AchievementMetric.points,
  AchievementMetric.level,
  AchievementMetric.nightCompletions,
  AchievementMetric.luckyCompletions,
  AchievementMetric.lastSecondCompletions,
  AchievementMetric.bestDayCompletions,
  AchievementMetric.bestWeekCompletions,
  AchievementMetric.bestMonthCompletions,
  AchievementMetric.flawlessRun,
  AchievementMetric.plannedAssignments,
  AchievementMetric.evidenceLinks,
  AchievementMetric.morningCompletions,
  AchievementMetric.keptDeadlines,
  AchievementMetric.reflections,
  AchievementMetric.onTimeRate,
  AchievementMetric.clearedList,
  AchievementMetric.detailedAssignments,
  AchievementMetric.quickCompletions,
  AchievementMetric.clearedNoLate,
};

/// A copy of [userData] without the given saved achievements.
Map<String, dynamic> withoutAchievements(
  Map<String, dynamic> userData,
  Set<String> ids,
) {
  final Map<String, dynamic> copy = {...userData};

  for (final String field in ['milestones', 'achievements']) {
    final dynamic raw = copy[field];
    if (raw is Map) {
      copy[field] = Map<String, dynamic>.fromEntries(
        raw.entries
            .where((e) => !ids.contains(e.key.toString()))
            .map((e) => MapEntry(e.key.toString(), e.value)),
      );
    }
  }

  return copy;
}

/// Saved achievements to take back after an assignment is
/// deleted. [userData] must already hold the NEW stats, points
/// and level. Collection badges ("unlock N badges") are checked
/// again after the others are removed.
Set<String> achievementsToRevoke(
  Map<String, dynamic> userData,
) {
  final Map<String, DateTime> saved = savedUnlocks(userData);

  if (saved.isEmpty) {
    return {};
  }

  final Map<AchievementMetric, int> values =
      achievementValuesFromUser(userData);

  final Set<String> revoke = {};

  for (final Achievement a in allAchievements) {
    if (saved.containsKey(a.id) &&
        assignmentBasedMetrics.contains(a.metric) &&
        !isAchievementReached(a, values[a.metric] ?? 0)) {
      revoke.add(a.id);
    }
  }

  if (revoke.isEmpty) {
    return revoke;
  }

  // Collection badges count the others: check them again.
  for (final AchievementProgress item in achievementProgressForUser(
    withoutAchievements(userData, revoke),
  )) {
    final AchievementMetric m = item.achievement.metric;
    final bool isCollection = m == AchievementMetric.unlockedCount ||
        m == AchievementMetric.hiddenUnlocked;

    if (isCollection &&
        saved.containsKey(item.achievement.id) &&
        !isAchievementReached(item.achievement, item.current)) {
      revoke.add(item.achievement.id);
    }
  }

  return revoke;
}
