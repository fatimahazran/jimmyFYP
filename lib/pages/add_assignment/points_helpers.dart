part of '../add_assignment_page.dart';

// Points helpers: preview, level-up check and points batch writes.

extension _AddAssignmentPoints on _AddAssignmentPageState {
  // =========================================================
  // POINTS HELPERS
  // =========================================================

  PointsResult _previewPoints() {
    return calculatePointRewards(
      progress:
          _progress.round(),
      alreadyRewardedLevels:
          _rewardedLevels,
      alreadyCompletionRewarded:
          _completionRewarded,
      isNewAssignment:
          !widget.isEditMode,
      deadline:
          _deadline,
      originalDeadline:
          _originalDeadline,
    );
  }

  /// Current total points of the user (for "Level up!").
  Future<int> _readUserPoints(
    String uid,
  ) async {
    try {
      final DocumentSnapshot<
              Map<String, dynamic>>
          userDoc =
          await FirebaseFirestore.instance
              .collection(
                'users',
              )
              .doc(
                uid,
              )
              .get();

      final dynamic value =
          userDoc.data()?['points'];

      return value is num
          ? value.toInt()
          : 0;
    } catch (_) {
      return 0;
    }
  }

  /// Shows "Level up!" if these points move the user
  /// to a higher level.
  Future<void> _showLevelUpIfNeeded({
    required int pointsBefore,
    required int pointsAdded,
  }) async {
    if (pointsAdded <= 0 ||
        !mounted) {
      return;
    }

    final LevelInfo before =
        levelForPoints(
      pointsBefore,
    );

    final LevelInfo after =
        levelForPoints(
      pointsBefore + pointsAdded,
    );

    if (after.current.level >
        before.current.level) {
      await showLevelUpDialog(
        context,
        after.current,
      );
    }
  }

  /// Adds points + point history to the same batch as the
  /// assignment save, so everything is saved together.
  void _addPointsToBatch({
    required WriteBatch batch,
    required String uid,
    required String assignmentId,
    required String assignmentTitle,
    required PointsResult result,
  }) {
    if (!result.hasRewards) {
      return;
    }

    final DocumentReference<
            Map<String, dynamic>>
        userReference =
        FirebaseFirestore.instance
            .collection(
              'users',
            )
            .doc(
              uid,
            );

    // Total points on the user document.
    batch.set(
      userReference,
      {
        'points':
            FieldValue.increment(
          result.total,
        ),
      },
      SetOptions(
        merge: true,
      ),
    );

    // One history record per reward.
    for (final PointReward reward
        in result.rewards) {
      final Map<String, dynamic> history = {
        'points':
            reward.points,

        'reason':
            reward.label,

        'type':
            reward.type,

        'assignmentId':
            assignmentId,

        'assignmentTitle':
            assignmentTitle,

        'userId':
            uid,

        'createdAt':
            FieldValue
                .serverTimestamp(),
      };

      if (reward.level != null) {
        history['level'] =
            reward.level;
      }

      batch.set(
        userReference
            .collection(
              'pointHistory',
            )
            .doc(),
        history,
      );
    }
  }

  bool _isValidEvidenceLink(
    String link,
  ) {
    if (link.isEmpty) {
      return true;
    }

    final Uri? uri =
        Uri.tryParse(link);

    if (uri == null) {
      return false;
    }

    return uri.scheme == 'http' ||
        uri.scheme == 'https';
  }
}
