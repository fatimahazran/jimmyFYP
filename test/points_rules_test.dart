import 'package:flutter_test/flutter_test.dart';

import 'package:jimmy/data/points_rules.dart';

// Tests for lib/data/points_rules.dart.
// Run with: flutter test test/points_rules_test.dart

void main() {
  final DateTime today = DateTime(2026, 11, 30, 15);
  final DateTime yesterday = DateTime(2026, 11, 29, 9);
  final DateTime nextWeek = DateTime(2026, 12, 7);

  List<String> types(PointsResult result) =>
      result.rewards.map((reward) => reward.type).toList();

  group('Same-day time bonus rule', () {
    test('new assignment completed instantly gets NO time bonus', () {
      final PointsResult result = calculatePointRewards(
        progress: 100,
        alreadyRewardedLevels: const [],
        alreadyCompletionRewarded: false,
        isNewAssignment: true,
        deadline: nextWeek,
        originalDeadline: nextWeek,
        now: today,
      );

      expect(types(result), isNot(contains('early_bonus')));
      expect(result.bonusTooSoon, isTrue);
      // 5 create + 50 levels + 50 completion = 105 (was 135).
      expect(result.total, 105);
    });

    test('assignment created yesterday and completed today gets early bonus', () {
      final PointsResult result = calculatePointRewards(
        progress: 100,
        alreadyRewardedLevels: const [5, 25, 50, 75],
        alreadyCompletionRewarded: false,
        isNewAssignment: false,
        deadline: nextWeek,
        originalDeadline: nextWeek,
        createdAt: yesterday,
        now: today,
      );

      expect(types(result), ['completion', 'early_bonus']);
      expect(result.bonusTooSoon, isFalse);
      expect(result.total, 80);
    });

    test('edit on the same day as created gets NO time bonus', () {
      final PointsResult result = calculatePointRewards(
        progress: 100,
        alreadyRewardedLevels: const [5, 25, 50, 75],
        alreadyCompletionRewarded: false,
        isNewAssignment: false,
        deadline: nextWeek,
        originalDeadline: nextWeek,
        createdAt: DateTime(2026, 11, 30, 8),
        now: today,
      );

      expect(types(result), ['completion']);
      expect(result.bonusTooSoon, isTrue);
    });

    test('older assignment without createdAt still gets the bonus', () {
      final PointsResult result = calculatePointRewards(
        progress: 100,
        alreadyRewardedLevels: const [5, 25, 50, 75],
        alreadyCompletionRewarded: false,
        isNewAssignment: false,
        deadline: nextWeek,
        originalDeadline: nextWeek,
        now: today,
      );

      expect(types(result), contains('early_bonus'));
    });

    test('deadline day bonus still works when created earlier', () {
      final PointsResult result = calculatePointRewards(
        progress: 100,
        alreadyRewardedLevels: const [5, 25, 50, 75],
        alreadyCompletionRewarded: false,
        isNewAssignment: false,
        deadline: DateTime(2026, 11, 30),
        originalDeadline: DateTime(2026, 11, 30),
        createdAt: yesterday,
        now: today,
      );

      expect(types(result), ['completion', 'on_deadline_bonus']);
    });

    test('late completion is still marked late, not "too soon"', () {
      final PointsResult result = calculatePointRewards(
        progress: 100,
        alreadyRewardedLevels: const [5, 25, 50, 75],
        alreadyCompletionRewarded: false,
        isNewAssignment: false,
        deadline: DateTime(2026, 11, 28),
        originalDeadline: DateTime(2026, 11, 28),
        createdAt: DateTime(2026, 11, 20),
        now: today,
      );

      expect(types(result), ['completion']);
      expect(result.completedLate, isTrue);
      expect(result.bonusTooSoon, isFalse);
    });
  });

  group('Daily create limit', () {
    test('create points given when allowed', () {
      final PointsResult result = calculatePointRewards(
        progress: 0,
        alreadyRewardedLevels: const [],
        alreadyCompletionRewarded: false,
        isNewAssignment: true,
        now: today,
      );

      expect(types(result), ['create']);
      expect(result.createLimitReached, isFalse);
    });

    test('no create points when limit reached, progress still counts', () {
      final PointsResult result = calculatePointRewards(
        progress: 30,
        alreadyRewardedLevels: const [],
        alreadyCompletionRewarded: false,
        isNewAssignment: true,
        now: today,
        createRewardAllowed: false,
      );

      expect(types(result), ['progress_level', 'progress_level']);
      expect(result.createLimitReached, isTrue);
      expect(result.total, 15);
    });
  });

  group('Existing rules still work', () {
    test('levels are not rewarded twice', () {
      final PointsResult result = calculatePointRewards(
        progress: 60,
        alreadyRewardedLevels: const [5, 25, 50],
        alreadyCompletionRewarded: false,
        isNewAssignment: false,
        now: today,
      );

      expect(result.hasRewards, isFalse);
    });

    test('completion is not rewarded twice', () {
      final PointsResult result = calculatePointRewards(
        progress: 100,
        alreadyRewardedLevels: const [5, 25, 50, 75],
        alreadyCompletionRewarded: true,
        isNewAssignment: false,
        createdAt: yesterday,
        now: today,
      );

      expect(result.hasRewards, isFalse);
    });

    test('extending the deadline does not give a bigger bonus', () {
      final PointsResult result = calculatePointRewards(
        progress: 100,
        alreadyRewardedLevels: const [5, 25, 50, 75],
        alreadyCompletionRewarded: false,
        isNewAssignment: false,
        deadline: nextWeek,
        originalDeadline: DateTime(2026, 11, 30),
        createdAt: yesterday,
        now: today,
      );

      expect(types(result), ['completion', 'on_deadline_bonus']);
    });
  });
}
