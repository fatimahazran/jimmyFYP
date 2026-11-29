import 'package:flutter/material.dart';

import '../data/level_rules.dart';
import '../data/points_rules.dart';

// =========================================================
// POINTS REWARD DIALOG
// =========================================================
//
// Shown after saving an assignment that earned points:
//   - total points count up ("+15")
//   - each reward slides in one by one
//   - the level bar fills from the old points to the new
//
// Used by lib/pages/add_assignment_page.dart. If the user
// also levels up, showLevelUpDialog is shown after this.
// =========================================================

const Color _darkColor =
    Color(0xFF161925);

const Color _greyText =
    Color(0xFF667085);

const Color _yellowColor =
    Color.fromARGB(255, 255, 219, 56);

const Color _softYellow =
    Color.fromARGB(255, 255, 249, 224);

Future<void> showPointsRewardDialog(
  BuildContext context, {
  required List<PointReward> rewards,
  required int pointsBefore,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return _PointsRewardDialog(
        rewards: rewards,
        pointsBefore: pointsBefore,
      );
    },
  );
}

class _PointsRewardDialog extends StatelessWidget {
  final List<PointReward> rewards;
  final int pointsBefore;

  const _PointsRewardDialog({
    required this.rewards,
    required this.pointsBefore,
  });

  int get _total {
    int sum = 0;

    for (final PointReward reward in rewards) {
      sum += reward.points;
    }

    return sum;
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    final int total = _total;

    final LevelInfo before =
        levelForPoints(
      pointsBefore,
    );

    final LevelInfo after =
        levelForPoints(
      pointsBefore + total,
    );

    // Same level: fill from the old position.
    // New level: fill from the start of the new level.
    final double barStart =
        after.current.level == before.current.level
            ? before.progress
            : 0;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          24,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 360,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            24,
            26,
            24,
            22,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ---------- Bouncing bee ----------
              TweenAnimationBuilder<double>(
                tween: Tween(
                  begin: 0.4,
                  end: 1,
                ),
                duration: const Duration(
                  milliseconds: 700,
                ),
                curve: Curves.elasticOut,
                builder: (context, scale, child) {
                  return Transform.scale(
                    scale: scale,
                    child: child,
                  );
                },
                child: Container(
                  width: 68,
                  height: 68,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: _yellowColor,
                    shape: BoxShape.circle,
                  ),
                  child: const Text(
                    '🐝',
                    style: TextStyle(
                      fontSize: 34,
                    ),
                  ),
                ),
              ),

              const SizedBox(
                height: 14,
              ),

              // ---------- Count-up total ----------
              TweenAnimationBuilder<int>(
                tween: IntTween(
                  begin: 0,
                  end: total,
                ),
                duration: const Duration(
                  milliseconds: 900,
                ),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return Text(
                    '+$value points',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: _darkColor,
                    ),
                  );
                },
              ),

              const SizedBox(
                height: 4,
              ),

              const Text(
                'Nice work, keep it up!',
                style: TextStyle(
                  fontSize: 13,
                  color: _greyText,
                ),
              ),

              const SizedBox(
                height: 18,
              ),

              // ---------- Reward list ----------
              for (int i = 0; i < rewards.length; i++)
                _RewardRow(
                  reward: rewards[i],
                  delayIndex: i,
                ),

              const SizedBox(
                height: 14,
              ),

              // ---------- Level bar ----------
              _LevelBar(
                after: after,
                barStart: barStart,
              ),

              const SizedBox(
                height: 20,
              ),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(
                      context,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _yellowColor,
                    foregroundColor: _darkColor,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        14,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 15,
                    ),
                  ),
                  child: const Text(
                    'Nice!',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================
// ONE REWARD ROW (slides in one after another)
// =========================================================

class _RewardRow extends StatelessWidget {
  final PointReward reward;
  final int delayIndex;

  const _RewardRow({
    required this.reward,
    required this.delayIndex,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    // Each row waits a little longer than the one before.
    final int delay =
        200 + delayIndex * 150;

    final int totalMs =
        delay + 350;

    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: 0,
        end: 1,
      ),
      duration: Duration(
        milliseconds: totalMs,
      ),
      curve: Interval(
        delay / totalMs,
        1,
        curve: Curves.easeOutCubic,
      ),
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(
              0,
              (1 - t) * 14,
            ),
            child: child,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(
          bottom: 8,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: _softYellow,
          borderRadius: BorderRadius.circular(
            12,
          ),
        ),
        child: Row(
          children: [
            Text(
              reward.emoji,
              style: const TextStyle(
                fontSize: 18,
              ),
            ),

            const SizedBox(
              width: 10,
            ),

            Expanded(
              child: Text(
                reward.label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _darkColor,
                ),
              ),
            ),

            Text(
              '+${reward.points}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: _darkColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// LEVEL BAR (fills from old to new points)
// =========================================================

class _LevelBar extends StatelessWidget {
  final LevelInfo after;
  final double barStart;

  const _LevelBar({
    required this.after,
    required this.barStart,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    final String caption =
        after.isMaxLevel
            ? 'Highest level reached 👑'
            : '${after.pointsToNext} points to '
                '${after.next!.emoji} ${after.next!.name}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '${after.current.emoji} ${after.current.title}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _darkColor,
              ),
            ),

            const Spacer(),

            Text(
              '${after.points} pts',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _greyText,
              ),
            ),
          ],
        ),

        const SizedBox(
          height: 8,
        ),

        ClipRRect(
          borderRadius: BorderRadius.circular(
            20,
          ),
          child: TweenAnimationBuilder<double>(
            tween: Tween(
              begin: barStart,
              end: after.progress,
            ),
            duration: const Duration(
              milliseconds: 1200,
            ),
            curve: const Interval(
              0.3,
              1,
              curve: Curves.easeOutCubic,
            ),
            builder: (context, value, _) {
              return LinearProgressIndicator(
                value: value,
                minHeight: 10,
                backgroundColor: const Color(
                  0xFFF0EDE2,
                ),
                color: _yellowColor,
              );
            },
          ),
        ),

        const SizedBox(
          height: 6,
        ),

        Text(
          caption,
          style: const TextStyle(
            fontSize: 12,
            color: _greyText,
          ),
        ),
      ],
    );
  }
}
