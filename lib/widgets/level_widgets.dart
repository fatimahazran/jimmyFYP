import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/level_rules.dart';

// =========================================================
// LEVEL WIDGETS
// =========================================================
//
//   LevelProgressCard   -> Dashboard (Gamification box)
//   showLevelsDialog    -> list of all levels (✅ / 🔒)
//   showLevelUpDialog   -> "Level up!" celebration
// =========================================================

const Color _darkColor =
    Color(0xFF161925);

const Color _greyText =
    Color(0xFF667085);

const Color _yellowColor =
    Color.fromARGB(255, 255, 219, 56);

const Color _softYellow =
    Color.fromARGB(255, 255, 244, 197);

const Color _lightGrey =
    Color(0xFFF8F6EE);

// =========================================================
// DASHBOARD LEVEL CARD
// =========================================================

class LevelProgressCard extends StatelessWidget {
  final int points;

  const LevelProgressCard({
    super.key,
    required this.points,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    final LevelInfo info =
        levelForPoints(
      points,
    );

    return Tooltip(
      message: 'See all levels',
      child: Material(
        color: _darkColor,
        borderRadius:
            BorderRadius.circular(
          20,
        ),
        child: InkWell(
          onTap: () {
            showLevelsDialog(
              context,
              points,
            );
          },
          borderRadius:
              BorderRadius.circular(
            20,
          ),
          child: Padding(
            padding:
                const EdgeInsets.all(
              18,
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment:
                          Alignment.center,
                      decoration:
                          const BoxDecoration(
                        color: _yellowColor,
                        shape:
                            BoxShape.circle,
                      ),
                      child: Text(
                        info.current.emoji,
                        style:
                            const TextStyle(
                          fontSize: 22,
                        ),
                      ),
                    ),

                    const SizedBox(
                      width: 12,
                    ),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          Text(
                            'LEVEL ${info.current.level}',
                            style:
                                const TextStyle(
                              color:
                                  _yellowColor,
                              fontSize: 11,
                              fontWeight:
                                  FontWeight
                                      .w800,
                              letterSpacing:
                                  0.8,
                            ),
                          ),

                          const SizedBox(
                            height: 2,
                          ),

                          Text(
                            info.current.name,
                            style:
                                const TextStyle(
                              color:
                                  Colors.white,
                              fontSize: 19,
                              fontWeight:
                                  FontWeight
                                      .w800,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Icon(
                      Icons
                          .chevron_right_rounded,
                      color:
                          Color(0xFFB9BBC3),
                    ),
                  ],
                ),

                const SizedBox(
                  height: 16,
                ),

                ClipRRect(
                  borderRadius:
                      BorderRadius.circular(
                    20,
                  ),
                  // Fills up when the card first appears, and
                  // slides to the new value when points change.
                  child:
                      TweenAnimationBuilder<double>(
                    tween: Tween(
                      begin: 0,
                      end: info.progress,
                    ),
                    duration: const Duration(
                      milliseconds: 1200,
                    ),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 9,
                        backgroundColor:
                            Colors.white
                                .withValues(
                          alpha: 0.15,
                        ),
                        color: _yellowColor,
                      );
                    },
                  ),
                ),

                const SizedBox(
                  height: 10,
                ),

                Row(
                  children: [
                    Text(
                      info.isMaxLevel
                          ? '${info.points} points'
                          : '${info.points} / ${info.next!.minPoints} points',
                      style:
                          const TextStyle(
                        color:
                            Colors.white,
                        fontSize: 12,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),

                    const Spacer(),

                    Flexible(
                      child: Text(
                        info.isMaxLevel
                            ? 'Max level reached 👑'
                            : '${info.pointsToNext} more to '
                                '${info.next!.name} ${info.next!.emoji}',
                        textAlign:
                            TextAlign.right,
                        overflow:
                            TextOverflow.ellipsis,
                        style:
                            const TextStyle(
                          color: Color(
                            0xFFB9BBC3,
                          ),
                          fontSize: 12,
                        ),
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
// ALL LEVELS DIALOG
// =========================================================

Future<void> showLevelsDialog(
  BuildContext context,
  int points,
) {
  final LevelInfo info =
      levelForPoints(
    points,
  );

  return showDialog<void>(
    context: context,
    builder: (context) {
      return Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape:
            RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(
            22,
          ),
        ),
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(
            maxWidth: 440,
            maxHeight: 640,
          ),
          child: Column(
            mainAxisSize:
                MainAxisSize.min,
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Padding(
                padding:
                    const EdgeInsets.fromLTRB(
                  24,
                  20,
                  12,
                  4,
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Levels',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight:
                              FontWeight.w800,
                          color: _darkColor,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () {
                        Navigator.pop(
                          context,
                        );
                      },
                      icon: const Icon(
                        Icons.close,
                        color: _darkColor,
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 24,
                ),
                child: Text(
                  'You have ${info.points} points. '
                  'Earn points by making progress and finishing assignments on time.',
                  style:
                      const TextStyle(
                    fontSize: 13,
                    color: _greyText,
                    height: 1.4,
                  ),
                ),
              ),

              const SizedBox(
                height: 14,
              ),

              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding:
                      const EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    16,
                  ),
                  children: [
                    for (final JimmyLevel level
                        in jimmyLevels)
                      _levelRow(
                        level: level,
                        unlocked:
                            info.points >=
                                level.minPoints,
                        isCurrent:
                            level.level ==
                                info.current.level,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _levelRow({
  required JimmyLevel level,
  required bool unlocked,
  required bool isCurrent,
}) {
  return Container(
    margin:
        const EdgeInsets.only(
      bottom: 6,
    ),
    padding:
        const EdgeInsets.symmetric(
      horizontal: 12,
      vertical: 10,
    ),
    decoration:
        BoxDecoration(
      color: isCurrent
          ? _softYellow
          : Colors.transparent,
      borderRadius:
          BorderRadius.circular(
        14,
      ),
      border: Border.all(
        color: isCurrent
            ? _yellowColor
            : const Color(
                0xFFEFEBE0,
              ),
        width: isCurrent ? 2 : 1,
      ),
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration:
              BoxDecoration(
            color: unlocked
                ? _yellowColor
                : _lightGrey,
            shape: BoxShape.circle,
          ),
          child: Opacity(
            opacity: unlocked ? 1 : 0.4,
            child: Text(
              level.emoji,
              style:
                  const TextStyle(
                fontSize: 19,
              ),
            ),
          ),
        ),

        const SizedBox(
          width: 12,
        ),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                level.title,
                style: TextStyle(
                  fontWeight:
                      FontWeight.w700,
                  color: unlocked
                      ? _darkColor
                      : _greyText,
                ),
              ),
              Text(
                '${level.minPoints} points',
                style:
                    const TextStyle(
                  fontSize: 12,
                  color: _greyText,
                ),
              ),
            ],
          ),
        ),

        if (isCurrent)
          Container(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 4,
            ),
            decoration:
                BoxDecoration(
              color: _darkColor,
              borderRadius:
                  BorderRadius.circular(
                20,
              ),
            ),
            child: const Text(
              'You',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight:
                    FontWeight.w700,
              ),
            ),
          )
        else
          Text(
            unlocked ? '✅' : '🔒',
            style:
                const TextStyle(
              fontSize: 16,
            ),
          ),
      ],
    ),
  );
}

// =========================================================
// LEVEL UP DIALOG
// =========================================================

Future<void> showLevelUpDialog(
  BuildContext context,
  JimmyLevel level,
) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return _LevelUpDialog(
        level: level,
      );
    },
  );
}

class _LevelUpDialog extends StatefulWidget {
  final JimmyLevel level;

  const _LevelUpDialog({
    required this.level,
  });

  @override
  State<_LevelUpDialog> createState() =>
      _LevelUpDialogState();
}

class _LevelUpDialogState extends State<_LevelUpDialog>
    with SingleTickerProviderStateMixin {
  // Drives the falling confetti (plays once).
  late final AnimationController _confetti =
      AnimationController(
    vsync: this,
    duration: const Duration(
      milliseconds: 2600,
    ),
  )..forward();

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    final JimmyLevel level =
        widget.level;

    // jimmyLevels is ordered by level (1..10), so the next
    // level sits at index "level".
    final JimmyLevel? next =
        level.level < jimmyLevels.length
            ? jimmyLevels[level.level]
            : null;

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          24,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 360,
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(
                28,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'LEVEL UP!',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                      color: _greyText,
                    ),
                  ),

                  const SizedBox(
                    height: 18,
                  ),

                  // Emoji pops in with a bounce.
                  TweenAnimationBuilder<double>(
                    tween: Tween(
                      begin: 0,
                      end: 1,
                    ),
                    duration: const Duration(
                      milliseconds: 900,
                    ),
                    curve: Curves.elasticOut,
                    builder: (context, scale, child) {
                      return Transform.scale(
                        scale: scale,
                        child: child,
                      );
                    },
                    child: Container(
                      width: 104,
                      height: 104,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _yellowColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _yellowColor.withValues(
                              alpha: 0.55,
                            ),
                            blurRadius: 28,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Text(
                        level.emoji,
                        style: const TextStyle(
                          fontSize: 52,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 20,
                  ),

                  Text(
                    'Level ${level.level}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _greyText,
                    ),
                  ),

                  const SizedBox(
                    height: 2,
                  ),

                  Text(
                    level.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: _darkColor,
                    ),
                  ),

                  const SizedBox(
                    height: 16,
                  ),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: _softYellow,
                      borderRadius: BorderRadius.circular(
                        14,
                      ),
                    ),
                    child: Text(
                      next == null
                          ? 'You reached the highest level. You are the Queen Bee! 👑'
                          : 'Next: ${next.emoji} ${next.name} at ${next.minPoints} points',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _darkColor,
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 22,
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
                        'Awesome!',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Confetti on top (does not block taps).
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _ConfettiPainter(
                    progress: _confetti,
                  ),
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
// CONFETTI
// =========================================================
//
// Falling paper pieces drawn with CustomPainter, so no
// extra package is needed. A fixed seed gives the same
// pieces every time.
// =========================================================

class _ConfettiPiece {
  final double x;
  final double delay;
  final double speed;
  final double size;
  final double spin;
  final double drift;
  final Color color;

  const _ConfettiPiece({
    required this.x,
    required this.delay,
    required this.speed,
    required this.size,
    required this.spin,
    required this.drift,
    required this.color,
  });
}

final List<_ConfettiPiece> _confettiPieces =
    _makeConfetti();

List<_ConfettiPiece> _makeConfetti() {
  final math.Random random =
      math.Random(7);

  const List<Color> colors = [
    _yellowColor,
    Color(0xFFF0997B),
    Color(0xFF7BC8F0),
    Color(0xFF9BD67B),
    Color(0xFFC59BF0),
    _darkColor,
  ];

  return List.generate(
    46,
    (i) {
      return _ConfettiPiece(
        x: random.nextDouble(),
        delay: random.nextDouble() * 0.35,
        speed: 0.7 + random.nextDouble() * 0.6,
        size: 5 + random.nextDouble() * 5,
        spin: (random.nextDouble() - 0.5) * 12,
        drift: (random.nextDouble() - 0.5) * 50,
        color: colors[i % colors.length],
      );
    },
  );
}

class _ConfettiPainter extends CustomPainter {
  final Animation<double> progress;

  _ConfettiPainter({
    required this.progress,
  }) : super(
          repaint: progress,
        );

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final double t =
        progress.value;

    if (t >= 1) {
      return;
    }

    final Paint paint =
        Paint();

    for (final _ConfettiPiece piece in _confettiPieces) {
      final double local =
          ((t - piece.delay) / (1 - piece.delay))
              .clamp(0.0, 1.0);

      if (local <= 0) {
        continue;
      }

      final double y =
          -20 + local * piece.speed * (size.height + 40);

      final double x =
          piece.x * size.width +
              math.sin(local * math.pi * 2) * piece.drift * 0.4;

      // Fade out near the end.
      final double opacity =
          local > 0.75
              ? (1 - local) / 0.25
              : 1;

      paint.color = piece.color.withValues(
        alpha: opacity.clamp(0.0, 1.0),
      );

      canvas.save();
      canvas.translate(
        x,
        y,
      );
      canvas.rotate(
        local * piece.spin,
      );
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: piece.size,
          height: piece.size * 0.55,
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(
    covariant _ConfettiPainter oldDelegate,
  ) {
    return false;
  }
}
