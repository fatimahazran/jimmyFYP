import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/level_rules.dart';
import '../data/points_rules.dart';
import 'auth_widgets.dart';
import 'hex_widgets.dart';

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

const Color _cream =
    Color(0xFFFFF9EC);

const Color _honeyBorder =
    Color(0xFFEDE3C8);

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

    final bool phone =
        MediaQuery.sizeOf(context).width < 600;

    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(
        horizontal: phone ? 18 : 40,
        vertical: 24,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 400,
        ),
        // Sticker card: dark border + solid shadow.
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: _cream,
            borderRadius: BorderRadius.circular(
              28,
            ),
            border: Border.all(
              color: _darkColor,
              width: 1.5,
            ),
            boxShadow: const [
              BoxShadow(
                color: _darkColor,
                offset: Offset(
                  0,
                  6,
                ),
              ),
            ],
          ),
          child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ---------- Header (dark hive) ----------
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF232838),
                      Color(0xFF12141D),
                    ],
                  ),
                ),
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    const Positioned.fill(
                      child: CustomPaint(
                        painter: HoneycombPainter(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        20,
                        24,
                        20,
                        22,
                      ),
                      child: Column(
                        children: [
                          // Bouncing Jimmy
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
                            child: FloatingBee(
                              child: HexBadge(
                                size: 78,
                                color: _yellowColor,
                                glowColor: _yellowColor,
                                child: Padding(
                                  padding: const EdgeInsets.all(
                                    12,
                                  ),
                                  child: Image.asset(
                                    'assets/images/bee.png',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(
                            height: 12,
                          ),

                          // Count-up total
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
                                textAlign: TextAlign.center,
                                style: GoogleFonts.fredoka(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w700,
                                  color: _yellowColor,
                                  height: 1.1,
                                ),
                              );
                            },
                          ),

                          const SizedBox(
                            height: 4,
                          ),

                          const Text(
                            'Nice work, keep buzzing! 🐝',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFFD0D2D8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ---------- Body (cream, dotted) ----------
              Stack(
                children: [
                  const Positioned.fill(
                    child: CustomPaint(
                      painter: AuthDotsPainter(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      20,
                      18,
                      20,
                      20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          '🍯 YOU EARNED',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: Color(0xFFC98B1C),
                          ),
                        ),

                        const SizedBox(
                          height: 8,
                        ),

                        for (int i = 0; i < rewards.length; i++)
                          _RewardRow(
                            reward: rewards[i],
                            delayIndex: i,
                          ),

                        const SizedBox(
                          height: 8,
                        ),

                        // Level bar in a sticker card
                        Container(
                          padding: const EdgeInsets.all(
                            14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(
                              16,
                            ),
                            border: Border.all(
                              color: _honeyBorder,
                              width: 1.5,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: _honeyBorder,
                                offset: Offset(
                                  0,
                                  4,
                                ),
                              ),
                            ],
                          ),
                          child: _LevelBar(
                            after: after,
                            barStart: barStart,
                          ),
                        ),

                        const SizedBox(
                          height: 20,
                        ),

                        DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              14,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: _darkColor,
                                offset: Offset(
                                  0,
                                  4,
                                ),
                              ),
                            ],
                          ),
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
                                side: const BorderSide(
                                  color: _darkColor,
                                  width: 1.5,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                vertical: 15,
                              ),
                            ),
                            child: const Text(
                              'Nice!',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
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
          color: Colors.white,
          borderRadius: BorderRadius.circular(
            14,
          ),
          border: Border.all(
            color: _honeyBorder,
            width: 1.5,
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

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: _softYellow,
                borderRadius: BorderRadius.circular(
                  20,
                ),
                border: Border.all(
                  color: _yellowColor,
                  width: 1.5,
                ),
              ),
              child: Text(
                '+${reward.points}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _darkColor,
                ),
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
