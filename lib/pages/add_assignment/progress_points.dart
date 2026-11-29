part of '../add_assignment_page.dart';

// Progress slider and live points preview.

extension _AddAssignmentProgress on _AddAssignmentPageState {
  // =========================================================
  // PROGRESS
  // =========================================================

  Widget _buildProgressSection() {
    return Container(
      padding:
          const EdgeInsets.all(
        22,
      ),

      decoration:
          BoxDecoration(
        color:
            const Color(
          0xFFFFFBEC,
        ),

        borderRadius:
            BorderRadius.circular(
          18,
        ),
      ),

      child:
          Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              const Text(
                'Current Progress',

                style:
                    TextStyle(
                  fontSize:
                      17,

                  fontWeight:
                      FontWeight.w700,
                ),
              ),

              const SizedBox(
                width: 4,
              ),

              // "How points work" button
              IconButton(
                tooltip:
                    'How points work',
                visualDensity:
                    VisualDensity.compact,
                onPressed: () {
                  showPointsInfoDialog(
                    context,
                  );
                },
                icon:
                    const Icon(
                  Icons.help_outline,
                  size: 20,
                  color:
                      _AddAssignmentPageState.greyText,
                ),
              ),

              const Spacer(),

              Text(
                '${_progress.round()}%',

                style:
                    const TextStyle(
                  fontSize:
                      17,

                  fontWeight:
                      FontWeight.w800,
                ),
              ),
            ],
          ),

          if (widget.isEditMode) ...[
            const SizedBox(
              height:
                  8,
            ),

            Text(
              'Previous progress: ${_originalProgress.round()}%',

              style:
                  const TextStyle(
                color:
                    _AddAssignmentPageState.greyText,

                fontSize:
                    13,
              ),
            ),
          ],

          Slider(
            value:
                _progress,

            min:
                0,

            max:
                100,

            divisions:
                20,

            activeColor:
                _AddAssignmentPageState.yellowColor,

            label:
                '${_progress.round()}%',

            onChanged:
                (
              value,
            ) {
              _setProgress(
                value,
              );
            },
          ),

          const SizedBox(
            height: 6,
          ),

          // Live points preview
          _buildPointsPreview(),
        ],
      ),
    );
  }

  // =========================================================
  // POINTS PREVIEW (under the slider)
  // =========================================================
  //
  // Tells the student, before saving:
  //   - how many points this save will give, or
  //   - why there are no new points, and
  //   - what the next reward is.
  // =========================================================

  Widget _buildPointsPreview() {
    final int progress =
        _progress.round();

    final PointsResult preview =
        _previewPoints();

    // Highest level the current progress is in.
    ProgressLevel? currentLevel;

    for (final ProgressLevel level
        in PointRules.levels) {
      if (progress >= level.threshold) {
        currentLevel = level;
      }
    }

    final ProgressLevel? nextLevel =
        nextLevelToEarn(
      progress: progress,
      rewardedLevels:
          preview.rewardedLevels,
    );

    String title;
    String? message;

    if (preview.hasRewards) {
      title =
          'Save now to earn +${preview.total} points';
    } else if (preview.completionRewarded &&
        progress >= 100) {
      title =
          'All points for this assignment are earned ✅';
    } else if (preview.completionRewarded) {
      title =
          'No new points for this update';

      message =
          'This assignment was already completed, so its points are already earned.';
    } else if (currentLevel != null) {
      title =
          'No new points for this update';

      message =
          'You already earned points for the ${currentLevel.name} level.';
    } else {
      title =
          'Move the slider to start earning points';
    }

    String? nextHint;

    if (nextLevel != null) {
      nextHint =
          'Next reward: reach ${nextLevel.threshold}% '
          '(${nextLevel.name}) for +${nextLevel.points} points';
    } else if (!preview.completionRewarded) {
      nextHint =
          'Next reward: complete it (100%) for '
          '+${PointRules.completeAssignment} points + time bonus';
    }

    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(
        14,
      ),

      decoration:
          BoxDecoration(
        color:
            Colors.white,

        borderRadius:
            BorderRadius.circular(
          14,
        ),

        border:
            Border.all(
          color:
              preview.hasRewards
                  ? _AddAssignmentPageState.yellowColor
                  : const Color(
                      0xFFEDE7D3,
                    ),
          width:
              preview.hasRewards
                  ? 1.5
                  : 1,
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                preview.hasRewards
                    ? '🎯'
                    : '💡',
                style:
                    const TextStyle(
                  fontSize: 18,
                ),
              ),

              const SizedBox(
                width: 8,
              ),

              Expanded(
                child: Text(
                  title,
                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.w700,
                    color:
                        _AddAssignmentPageState.darkColor,
                  ),
                ),
              ),
            ],
          ),

          if (message != null) ...[
            const SizedBox(
              height: 6,
            ),

            Text(
              message,
              style:
                  const TextStyle(
                fontSize: 12,
                color: _AddAssignmentPageState.greyText,
              ),
            ),
          ],

          if (preview.hasRewards) ...[
            const SizedBox(
              height: 10,
            ),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final PointReward reward
                    in preview.rewards)
                  Container(
                    padding:
                        const EdgeInsets
                            .symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration:
                        BoxDecoration(
                      color:
                          _AddAssignmentPageState.softYellow,
                      borderRadius:
                          BorderRadius
                              .circular(
                        20,
                      ),
                    ),
                    child: Text(
                      '${reward.emoji} ${reward.label}  +${reward.points}',
                      style:
                          const TextStyle(
                        fontSize: 12,
                        fontWeight:
                            FontWeight
                                .w600,
                        color:
                            _AddAssignmentPageState.darkColor,
                      ),
                    ),
                  ),
              ],
            ),
          ],

          if (preview.completedLate) ...[
            const SizedBox(
              height: 10,
            ),

            const Text(
              '🐢 Completed after the deadline: no time bonus, '
              'but you still get the completion points.',
              style:
                  TextStyle(
                fontSize: 12,
                color: _AddAssignmentPageState.greyText,
              ),
            ),
          ],

          if (preview.bonusTooSoon) ...[
            const SizedBox(
              height: 10,
            ),

            const Text(
              '📅 No time bonus when an assignment is completed on the '
              'same day it was added. Add assignments early and finish '
              'them on a later day to earn the bonus.',
              style:
                  TextStyle(
                fontSize: 12,
                color: _AddAssignmentPageState.greyText,
              ),
            ),
          ],

          if (preview.createLimitReached) ...[
            const SizedBox(
              height: 10,
            ),

            const Text(
              '📝 You already got create points for '
              '${PointRules.maxCreateRewardsPerDay} new assignments today. '
              'This one still earns progress and completion points.',
              style:
                  TextStyle(
                fontSize: 12,
                color: _AddAssignmentPageState.greyText,
              ),
            ),
          ],

          if (nextHint != null) ...[
            const SizedBox(
              height: 10,
            ),

            Text(
              nextHint,
              style:
                  const TextStyle(
                fontSize: 12,
                color: _AddAssignmentPageState.greyText,
                fontWeight:
                    FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
