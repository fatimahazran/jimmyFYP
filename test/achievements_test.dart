import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jimmy/data/achievements.dart';

// Tests for lib/data/achievements.dart.
// Run with: flutter test test/achievements_test.dart

void main() {
  /// Progress of every achievement, by id.
  Map<String, AchievementProgress> progressFor(
    Map<String, dynamic> userData,
  ) {
    return {
      for (final AchievementProgress item
          in achievementProgressForUser(userData))
        item.achievement.id: item,
    };
  }

  group('Achievement list', () {
    test('every id is unique', () {
      final Set<String> ids =
          allAchievements.map((a) => a.id).toSet();

      expect(ids.length, allAchievements.length);
    });

    test('every badge tells the student what to do', () {
      for (final Achievement a in allAchievements) {
        expect(
          a.description.trim(),
          isNotEmpty,
          reason: '${a.id} has no description',
        );
      }
    });

    test('every badge has a picture', () {
      for (final Achievement a in allAchievements) {
        expect(
          File(achievementImage(a)).existsSync(),
          isTrue,
          reason: 'Missing ${achievementImage(a)}',
        );
      }

      expect(
        File(hiddenAchievementImage).existsSync(),
        isTrue,
      );
    });

    test('every badge is in a real category', () {
      for (final Achievement a in allAchievements) {
        expect(
          categoryById(a.category),
          isNotNull,
          reason: '${a.id} uses unknown category ${a.category}',
        );
      }
    });

    test('Completionist needs every other badge', () {
      expect(
        achievementById('completionist')!.target,
        allAchievements.length - 1,
      );
    });
  });

  group('Unlocking', () {
    test('a brand new student has nothing unlocked', () {
      final unlocked = achievementProgressForUser({})
          .where((item) => item.unlocked);

      expect(unlocked, isEmpty);
    });

    test('completion badges unlock at their target', () {
      final progress = progressFor({
        'stats': {
          'totalAssignments': 5,
          'completedAssignments': 5,
        },
      });

      expect(progress['first_finish']!.unlocked, isTrue);
      expect(progress['complete_5']!.unlocked, isTrue);
      expect(progress['complete_10']!.unlocked, isFalse);
      expect(progress['complete_10']!.progressText, '5 / 10');
    });

    test('rank badges use "rank or better"', () {
      final progress = progressFor({
        'stats': {
          'rank': 2,
        },
      });

      expect(progress['top_15']!.unlocked, isTrue);
      expect(progress['top_3']!.unlocked, isTrue);
      expect(progress['rank_1']!.unlocked, isFalse);
    });

    test('a saved unlock stays unlocked even if the value drops', () {
      final progress = progressFor({
        'stats': {
          'completedAssignments': 2,
        },
        'achievements': {
          'complete_10': Timestamp.fromDate(
            DateTime(2026, 11, 1),
          ),
        },
      });

      expect(progress['complete_10']!.unlocked, isTrue);
      expect(
        progress['complete_10']!.unlockedAt,
        DateTime(2026, 11, 1),
      );
    });

    test('Secret Explorer counts hidden badges', () {
      final progress = progressFor({
        'tickledJimmy': true,
        'stats': {
          'nightCompletions': 1,
          'luckyCompletions': 1,
        },
      });

      expect(progress['tickle_jimmy']!.unlocked, isTrue);
      expect(progress['night_owl']!.unlocked, isTrue);
      expect(progress['lucky_clover']!.unlocked, isTrue);
      expect(progress['secret_explorer']!.unlocked, isTrue);
    });

    test('hidden badges stay hidden until unlocked', () {
      final progress = progressFor({});

      expect(progress['night_owl']!.isHidden, isTrue);
      expect(progress['complete_5']!.isHidden, isFalse);
    });

    test('Birthday Buzz needs a check-in on the birthday', () {
      expect(
        progressFor({
          'birthday': '03-12',
          'journalDays': ['2026-03-12'],
        })['birthday_buzz']!.unlocked,
        isTrue,
      );

      expect(
        progressFor({
          'birthday': '03-12',
          'journalDays': ['2026-03-13'],
        })['birthday_buzz']!.unlocked,
        isFalse,
      );

      // No birthday set -> never unlocks.
      expect(
        progressFor({
          'journalDays': ['2026-03-12'],
        })['birthday_buzz']!.unlocked,
        isFalse,
      );
    });

    test('Profile Ready needs name, new avatar and birthday', () {
      final Map<String, dynamic> almost = {
        'fullName': 'Test Student',
        'avatarId': 'avatar_05',
      };

      expect(progressFor(almost)['profile_ready']!.unlocked, isFalse);

      expect(
        progressFor({
          ...almost,
          'birthday': '01-30',
        })['profile_ready']!.unlocked,
        isTrue,
      );
    });

    test('Stay Alert needs deadline reminders on', () {
      expect(
        progressFor({
          'settings': {'deadlineReminder': true},
        })['stay_alert']!.unlocked,
        isTrue,
      );

      expect(
        progressFor({
          'settings': {'deadlineReminder': false},
        })['stay_alert']!.unlocked,
        isFalse,
      );
    });

    test('Moving Forward also counts assignments already started', () {
      final progress = progressFor({
        'stats': {
          'startedAssignments': 1,
        },
      });

      expect(progress['moving_forward']!.unlocked, isTrue);
      expect(progress['progress_tracker']!.unlocked, isFalse);
    });
  });
}
