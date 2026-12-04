import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jimmy/data/level_rules.dart';
import 'package:jimmy/data/user_stats.dart';

// Tests for lib/data/user_stats.dart and lib/data/level_rules.dart.
// Run with: flutter test test/user_stats_test.dart

void main() {
  // A fixed "today" so the tests never change.
  final DateTime now = DateTime(2026, 11, 30, 12);

  /// One assignment, as saved in Firestore.
  Map<String, dynamic> assignment({
    required DateTime created,
    required DateTime deadline,
    DateTime? completed,
    DateTime? originalDeadline,
    String priority = 'Medium',
    String info = '',
    String reflection = '',
  }) {
    return {
      'createdAt': Timestamp.fromDate(created),
      'deadline': Timestamp.fromDate(deadline),
      if (originalDeadline != null)
        'originalDeadline': Timestamp.fromDate(originalDeadline),
      if (completed != null)
        'completedAt': Timestamp.fromDate(completed),
      'status': completed != null ? 'Completed' : 'Pending',
      'progress': completed != null ? 100 : 0,
      'priority': priority,
      'info': info,
      'reflection': reflection,
    };
  }

  UserStats stats(
    List<Map<String, dynamic>> assignments,
  ) {
    return calculateUserStats(
      assignments: assignments,
      activityDays: const [],
      achievedWeeks: const [],
      weeklyGoal: 3,
      now: now,
    );
  }

  group('Completion stats', () {
    test('early, on time and late are counted correctly', () {
      final UserStats result = stats([
        // Early (day before the deadline)
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 11, 10),
          completed: DateTime(2026, 11, 9, 15),
        ),
        // On time (deadline day)
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 11, 12),
          completed: DateTime(2026, 11, 12, 10),
        ),
        // Late
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 11, 14),
          completed: DateTime(2026, 11, 16, 10),
        ),
      ]);

      expect(result.completedAssignments, 3);
      expect(result.earlyCompletions, 1);
      expect(result.onTimeCompletions, 1);
      expect(result.lateCompletions, 1);
    });

    test('night and morning completions', () {
      final UserStats result = stats([
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 11, 20),
          completed: DateTime(2026, 11, 10, 23, 30),
        ),
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 11, 20),
          completed: DateTime(2026, 11, 11, 7),
        ),
      ]);

      expect(result.nightCompletions, 1);
      expect(result.morningCompletions, 1);
    });

    test('best day, week and month', () {
      final DateTime day = DateTime(2026, 11, 18);

      final UserStats result = stats([
        for (int hour in [9, 13, 17])
          assignment(
            created: DateTime(2026, 11, 1),
            deadline: DateTime(2026, 11, 25),
            completed: day.add(Duration(hours: hour)),
          ),
      ]);

      expect(result.bestDayCompletions, 3);
      expect(result.bestWeekCompletions, 3);
      expect(result.bestMonthCompletions, 3);
    });

    test('a late completion breaks the Flawless run', () {
      final UserStats result = stats([
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 11, 10),
          completed: DateTime(2026, 11, 5),
        ),
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 11, 10),
          completed: DateTime(2026, 11, 6),
        ),
        // Late
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 11, 3),
          completed: DateTime(2026, 11, 7),
        ),
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 11, 20),
          completed: DateTime(2026, 11, 8),
        ),
      ]);

      expect(result.flawlessRun, 2);
    });

    test('Speed Runner only counts completions within 24 hours', () {
      final UserStats result = stats([
        assignment(
          created: DateTime(2026, 11, 10, 10),
          deadline: DateTime(2026, 11, 20),
          completed: DateTime(2026, 11, 11, 9),
        ),
        assignment(
          created: DateTime(2026, 11, 10, 10),
          deadline: DateTime(2026, 11, 20),
          completed: DateTime(2026, 11, 12, 10),
        ),
      ]);

      expect(result.quickCompletions, 1);
    });

    test('an extended deadline does not count for Deadline Keeper', () {
      final UserStats result = stats([
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 11, 10),
          completed: DateTime(2026, 11, 9),
        ),
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 11, 15),
          originalDeadline: DateTime(2026, 11, 12),
          completed: DateTime(2026, 11, 11),
        ),
      ]);

      expect(result.keptDeadlines, 1);
    });

    test('on-time rate only after 10 completions', () {
      final UserStats few = stats([
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 11, 20),
          completed: DateTime(2026, 11, 5),
        ),
      ]);

      expect(few.onTimeRate, 0);

      final UserStats many = stats([
        for (int i = 1; i <= 10; i++)
          assignment(
            created: DateTime(2026, 11, 1),
            // Two of them are late.
            deadline: i <= 2
                ? DateTime(2026, 11, 2)
                : DateTime(2026, 11, 25),
            completed: DateTime(2026, 11, 2 + i),
          ),
      ]);

      expect(many.onTimeRate, 80);
    });
  });

  group('Clean Sweep / All Clear', () {
    test('all done -> number of assignments', () {
      final UserStats result = stats([
        for (int i = 0; i < 5; i++)
          assignment(
            created: DateTime(2026, 11, 1),
            deadline: DateTime(2026, 11, 20),
            completed: DateTime(2026, 11, 10),
          ),
      ]);

      expect(result.clearedList, 5);
      expect(result.clearedNoLate, 5);
    });

    test('one unfinished assignment -> 0', () {
      final UserStats result = stats([
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 11, 20),
          completed: DateTime(2026, 11, 10),
        ),
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 12, 20),
        ),
      ]);

      expect(result.clearedList, 0);
    });
  });

  group('Planning, notes and reflections', () {
    test('info and reflection are counted', () {
      final UserStats result = stats([
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 12, 20),
          info: 'Chapter 3 only',
          reflection: 'Finished the intro',
        ),
        assignment(
          created: DateTime(2026, 11, 1),
          deadline: DateTime(2026, 12, 20),
        ),
      ]);

      expect(result.detailedAssignments, 1);
      expect(result.reflections, 1);
      expect(result.totalAssignments, 2);
    });
  });

  group('Streak', () {
    test('three days in a row ending today', () {
      final StreakResult result = calculateStreak(
        {
          dayKey(DateTime(2026, 11, 28)),
          dayKey(DateTime(2026, 11, 29)),
          dayKey(DateTime(2026, 11, 30)),
        },
        now: now,
      );

      expect(result.current, 3);
      expect(result.longest, 3);
      expect(result.activeToday, isTrue);
    });

    test('a missed day resets the current streak', () {
      final StreakResult result = calculateStreak(
        {
          dayKey(DateTime(2026, 11, 25)),
          dayKey(DateTime(2026, 11, 26)),
          dayKey(DateTime(2026, 11, 30)),
        },
        now: now,
      );

      expect(result.current, 1);
      expect(result.longest, 2);
    });
  });

  group('Levels', () {
    test('level boundaries', () {
      expect(levelForPoints(0).current.level, 1);
      expect(levelForPoints(199).current.level, 1);
      expect(levelForPoints(200).current.level, 2);
      expect(levelForPoints(2000).current.level, 8);
    });

    test('max level and negative points', () {
      expect(levelForPoints(3300).isMaxLevel, isTrue);
      expect(levelForPoints(99999).current.level, 10);
      expect(levelForPoints(-50).current.level, 1);
    });

    test('points to the next level', () {
      expect(levelForPoints(150).pointsToNext, 50);
    });
  });
}
