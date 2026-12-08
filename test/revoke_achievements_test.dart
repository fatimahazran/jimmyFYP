import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy/data/achievements.dart';

void main() {
  final Timestamp when = Timestamp.fromDate(DateTime(2026, 12, 1));

  Map<String, dynamic> user({
    required Map<String, dynamic> saved,
    int total = 0,
    int completed = 0,
    int points = 0,
  }) {
    return {
      'achievements': saved,
      'points': points,
      'level': 1,
      'stats': {
        'totalAssignments': total,
        'completedAssignments': completed,
      },
    };
  }

  group('achievementsToRevoke (after deleting an assignment)', () {
    test('takes back assignment badges that are no longer reached', () {
      final Set<String> revoke = achievementsToRevoke(
        user(
          saved: {'first_step': when, 'first_finish': when},
          total: 0,
          completed: 0,
        ),
      );

      expect(revoke, containsAll(['first_step', 'first_finish']));
    });

    test('keeps assignment badges that are still reached', () {
      final Set<String> revoke = achievementsToRevoke(
        user(
          saved: {'first_step': when, 'first_finish': when},
          total: 2,
          completed: 1,
        ),
      );

      expect(revoke, isEmpty);
    });

    test('keeps badges that are not about assignments', () {
      final Set<String> revoke = achievementsToRevoke(
        user(
          saved: {
            'first_step': when,
            'first_checkin': when,
            'journal_3': when,
          },
        ),
      );

      expect(revoke, contains('first_step'));
      expect(revoke, isNot(contains('first_checkin')));
      expect(revoke, isNot(contains('journal_3')));
    });

    test('nothing saved, nothing to take back', () {
      expect(achievementsToRevoke(user(saved: {})), isEmpty);
    });
  });

  group('withoutAchievements', () {
    test('removes ids from both saved maps', () {
      final Map<String, dynamic> result = withoutAchievements(
        {
          'achievements': {'first_step': when, 'first_finish': when},
          'milestones': {'first_step': when},
        },
        {'first_step'},
      );

      expect((result['achievements'] as Map).keys, ['first_finish']);
      expect((result['milestones'] as Map).keys, isEmpty);
    });
  });
}
