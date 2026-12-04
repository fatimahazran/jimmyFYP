part of '../add_assignment_page.dart';

// Progress slider and live points preview.

extension _AddAssignmentProgress on _AddAssignmentPageState {
  // =========================================================
  // PROGRESS
  // =========================================================
  //
  //   [📈 Current Progress]  [How points work]      45%
  //   (previous progress chip, edit mode only)
  //   ====== slider ======
  //   🌱 5%   🌿 25%   🌻 50%  ...  ✅ 100%   (level track)
  //   live points preview card
  // =========================================================

  Widget _buildProgressSection() {
    final int progress =
        _progress.round();

    return Container(
      padding: const EdgeInsets.all(
        22,
      ),
      decoration: BoxDecoration(
        color: const Color(
          0xFFFFFBEC,
        ),
        borderRadius: BorderRadius.circular(
          20,
        ),
        border: Border.all(
          color: jimmyCardBorder,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    jimmySectionTitle(
                      emoji: '📈',
                      title: 'Current Progress',
                      size: 19,
                    ),

                    // "How points work" pill
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(
                        20,
                      ),
                      child: InkWell(
                        onTap: () {
                          showPointsInfoDialog(
                            context,
                          );
                        },
                        borderRadius: BorderRadius.circular(
                          20,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              20,
                            ),
                            border: Border.all(
                              color: jimmyCardBorder,
                              width: 1.5,
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '⭐',
                                style: TextStyle(
                                  fontSize: 12,
                                ),
                              ),
                              SizedBox(
                                width: 5,
                              ),
                              Text(
                                'How points work',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _AddAssignmentPageState.darkColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(
                width: 10,
              ),

              // Big percentage
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _AddAssignmentPageState.darkColor,
                  borderRadius: BorderRadius.circular(
                    16,
                  ),
                ),
                child: Text(
                  '$progress%',
                  style: GoogleFonts.fredoka(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: _AddAssignmentPageState.yellowColor,
                  ),
                ),
              ),
            ],
          ),

          if (widget.isEditMode) ...[
            const SizedBox(
              height: 10,
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(
                  20,
                ),
              ),
              child: Text(
                '💾 Previous progress: ${_originalProgress.round()}%',
                style: const TextStyle(
                  color: _AddAssignmentPageState.greyText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],

          const SizedBox(
            height: 10,
          ),

          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 10,
              activeTrackColor: _AddAssignmentPageState.yellowColor,
              inactiveTrackColor: Colors.white,
              thumbColor: _AddAssignmentPageState.darkColor,
              overlayColor: _AddAssignmentPageState.yellowColor.withValues(
                alpha: 0.25,
              ),
              activeTickMarkColor: Colors.transparent,
              inactiveTickMarkColor: Colors.transparent,
              valueIndicatorColor: _AddAssignmentPageState.darkColor,
              valueIndicatorTextStyle: const TextStyle(
                color: _AddAssignmentPageState.yellowColor,
                fontWeight: FontWeight.w800,
              ),
              thumbShape: const HexSliderThumb(),
            ),
            child: Slider(
              value: _progress,
              min: 0,
              max: 100,
              divisions: 20,
              label: '$progress%',
              onChanged: (
                value,
              ) {
                _setProgress(
                  value,
                );
              },
            ),
          ),

          // Level track
          _buildLevelTrack(
            progress,
          ),

          const SizedBox(
            height: 16,
          ),

          // Live points preview
          _buildPointsPreview(),
        ],
      ),
    );
  }

  /// Small chips for each level; reached ones light up.
  Widget _buildLevelTrack(
    int progress,
  ) {
    Widget chip(
      String emoji,
      String label,
      bool reached,
    ) {
      return AnimatedContainer(
        duration: const Duration(
          milliseconds: 200,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: reached
              ? _AddAssignmentPageState.yellowColor
              : Colors.white,
          borderRadius: BorderRadius.circular(
            20,
          ),
          border: Border.all(
            color: reached
                ? _AddAssignmentPageState.darkColor
                : jimmyCardBorder,
            width: 1.5,
          ),
        ),
        child: Opacity(
          opacity: reached
              ? 1
              : 0.6,
          child: Text(
            '$emoji $label',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _AddAssignmentPageState.darkColor,
            ),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final ProgressLevel level
            in PointRules.levels)
          chip(
            level.emoji,
            '${level.threshold}%',
            progress >= level.threshold,
          ),
        chip(
          '✅',
          '100%',
          progress >= 100,
        ),
      ],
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
      rewardedLevels: preview.rewardedLevels,
    );

    String title;
    String? message;

    if (preview.hasRewards) {
      title = 'Save now to earn';
    } else if (preview.completionRewarded &&
        progress >= 100) {
      title = 'All points for this assignment are earned ✅';
    } else if (preview.completionRewarded) {
      title = 'No new points for this update';
      message =
          'This assignment was already completed, so its points are already earned.';
    } else if (currentLevel != null) {
      title = 'No new points for this update';
      message =
          'You already earned points for the ${currentLevel.name} level.';
    } else {
      title = 'Move the slider to start earning points';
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

    // Dark card when there are points to earn,
    // white card otherwise.
    final bool dark =
        preview.hasRewards;

    final Color mainText =
        dark
            ? Colors.white
            : _AddAssignmentPageState.darkColor;

    final Color subText =
        dark
            ? const Color(0xFFB8BCC8)
            : _AddAssignmentPageState.greyText;

    Widget note(
      String text,
    ) {
      return Padding(
        padding: const EdgeInsets.only(
          top: 10,
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            color: subText,
            height: 1.4,
          ),
        ),
      );
    }

    return AnimatedContainer(
      duration: const Duration(
        milliseconds: 220,
      ),
      width: double.infinity,
      padding: const EdgeInsets.all(
        16,
      ),
      decoration: BoxDecoration(
        color: dark
            ? _AddAssignmentPageState.darkColor
            : Colors.white,
        borderRadius: BorderRadius.circular(
          18,
        ),
        border: Border.all(
          color: dark
              ? _AddAssignmentPageState.darkColor
              : jimmyCardBorder,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: dark
                ? _AddAssignmentPageState.yellowColor
                : jimmyCardBorder,
            offset: const Offset(
              0,
              4,
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                dark
                    ? '🎯'
                    : '💡',
                style: const TextStyle(
                  fontSize: 20,
                ),
              ),

              const SizedBox(
                width: 10,
              ),

              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: mainText,
                  ),
                ),
              ),

              if (dark)
                Text(
                  '+${preview.total}',
                  style: GoogleFonts.fredoka(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: _AddAssignmentPageState.yellowColor,
                    height: 1,
                  ),
                ),
            ],
          ),

          if (message != null)
            Padding(
              padding: const EdgeInsets.only(
                top: 6,
              ),
              child: Text(
                message,
                style: TextStyle(
                  fontSize: 12,
                  color: subText,
                ),
              ),
            ),

          if (preview.hasRewards) ...[
            const SizedBox(
              height: 12,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final PointReward reward
                    in preview.rewards)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(
                        alpha: 0.08,
                      ),
                      borderRadius: BorderRadius.circular(
                        20,
                      ),
                      border: Border.all(
                        color: _AddAssignmentPageState.yellowColor.withValues(
                          alpha: 0.5,
                        ),
                      ),
                    ),
                    child: Text(
                      '${reward.emoji} ${reward.label} +${reward.points}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ],

          if (preview.completedLate)
            note(
              '🐢 Completed after the deadline: no time bonus, '
              'but you still get the completion points.',
            ),

          if (preview.bonusTooSoon)
            note(
              '📅 No time bonus when an assignment is completed on the '
              'same day it was added. Add assignments early and finish '
              'them on a later day to earn the bonus.',
            ),

          if (preview.createLimitReached)
            note(
              '📝 You already got create points for '
              '${PointRules.maxCreateRewardsPerDay} new assignments today. '
              'This one still earns progress and completion points.',
            ),

          if (nextHint != null)
            Padding(
              padding: const EdgeInsets.only(
                top: 10,
              ),
              child: Text(
                '➡️ $nextHint',
                style: TextStyle(
                  fontSize: 12,
                  color: subText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
