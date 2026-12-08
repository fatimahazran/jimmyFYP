import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/level_rules.dart';
import 'auth_widgets.dart';
import 'hex_widgets.dart';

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
                          const ShapeDecoration(color: _yellowColor, shape: HexagonBorder(),),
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
//
// Dark hive header (current level + progress),
// then a "hive path" of all levels joined by a line.
// Levels are hexagons, like cells in a bee hive.
// =========================================================

const Color _cream =
    Color(0xFFFFF9EC);

const Color _honeyBorder =
    Color(0xFFEDE3C8);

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
        backgroundColor: _cream,
        surfaceTintColor: _cream,
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.all(
          20,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            28,
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 460,
            maxHeight: 700,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _levelsHeader(
                context,
                info,
              ),

              Flexible(
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: CustomPaint(
                        painter: AuthDotsPainter(),
                      ),
                    ),

                    ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(
                        18,
                        18,
                        18,
                        22,
                      ),
                      itemCount: jimmyLevels.length,
                      itemBuilder: (
                        context,
                        index,
                      ) {
                        final JimmyLevel level =
                            jimmyLevels[index];

                        final bool hasNext =
                            index + 1 < jimmyLevels.length;

                        return _levelRow(
                          level: level,
                          points: info.points,
                          unlocked: info.points >= level.minPoints,
                          isCurrent: level.level == info.current.level,
                          isFirst: index == 0,
                          isLast: !hasNext,
                          nextUnlocked: hasNext &&
                              info.points >=
                                  jimmyLevels[index + 1].minPoints,
                        );
                      },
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

Widget _levelsHeader(
  BuildContext context,
  LevelInfo info,
) {
  return Container(
    width: double.infinity,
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
      children: [
        const Positioned.fill(
          child: CustomPaint(
            painter: HoneycombPainter(),
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(
            22,
            18,
            10,
            22,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Levels',
                      style: GoogleFonts.fredoka(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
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
                      Icons.close_rounded,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),

              const SizedBox(
                height: 8,
              ),

              Padding(
                padding: const EdgeInsets.only(
                  right: 12,
                ),
                child: Row(
                  children: [
                    FloatingBee(
                      child: HexBadge(
                        size: 66,
                        color: _yellowColor,
                        glowColor: _yellowColor.withValues(
                          alpha: 0.45,
                        ),
                        child: Text(
                          info.current.emoji,
                          style: const TextStyle(
                            fontSize: 30,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      width: 14,
                    ),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'You are Level ${info.current.level}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFB8BCC8),
                            ),
                          ),
                          Text(
                            info.current.name,
                            style: GoogleFonts.fredoka(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: _yellowColor,
                              height: 1.1,
                            ),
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
                                begin: 0,
                                end: info.progress,
                              ),
                              duration: const Duration(
                                milliseconds: 1000,
                              ),
                              curve: Curves.easeOutCubic,
                              builder: (context, value, _) {
                                return LinearProgressIndicator(
                                  value: value,
                                  minHeight: 8,
                                  backgroundColor: Colors.white.withValues(
                                    alpha: 0.12,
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
                            info.isMaxLevel
                                ? '${info.points} points • Highest level reached 👑'
                                : '${info.points} points • ${info.pointsToNext} to ${info.next!.emoji} ${info.next!.name}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFD4D7E0),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// One level on the hive path:
///   [line] hexagon [line]   Level name / points   status
Widget _levelRow({
  required JimmyLevel level,
  required int points,
  required bool unlocked,
  required bool isCurrent,
  required bool isFirst,
  required bool isLast,
  required bool nextUnlocked,
}) {
  final Color lineDone =
      _yellowColor;

  const Color lineTodo =
      _honeyBorder;

  final int toGo =
      level.minPoints - points;

  return IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ---------- Path + hexagon ----------
        SizedBox(
          width: 56,
          child: Column(
            children: [
              Expanded(
                child: Container(
                  width: 4,
                  color: isFirst
                      ? Colors.transparent
                      : unlocked
                          ? lineDone
                          : lineTodo,
                ),
              ),
              HexBadge(
                size: isCurrent
                    ? 52
                    : 44,
                color: unlocked
                    ? _yellowColor
                    : Colors.white,
                borderColor: isCurrent
                    ? _darkColor
                    : unlocked
                        ? const Color(0xFFC98B1C)
                        : _honeyBorder,
                borderWidth: isCurrent
                    ? 2.5
                    : 1.5,
                shadowColor: isCurrent
                    ? _darkColor
                    : null,
                child: Opacity(
                  opacity: unlocked
                      ? 1
                      : 0.35,
                  child: Text(
                    level.emoji,
                    style: TextStyle(
                      fontSize: isCurrent
                          ? 24
                          : 20,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  width: 4,
                  color: isLast
                      ? Colors.transparent
                      : nextUnlocked
                          ? lineDone
                          : lineTodo,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(
          width: 10,
        ),

        // ---------- Card ----------
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 5,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: isCurrent
                    ? _softYellow
                    : Colors.white,
                borderRadius: BorderRadius.circular(
                  16,
                ),
                border: Border.all(
                  color: isCurrent
                      ? _darkColor
                      : _honeyBorder,
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isCurrent
                        ? _darkColor
                        : _honeyBorder,
                    offset: const Offset(
                      0,
                      4,
                    ),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LEVEL ${level.level}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: Color(0xFFC98B1C),
                          ),
                        ),
                        Text(
                          level.name,
                          style: GoogleFonts.fredoka(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: unlocked
                                ? _darkColor
                                : _greyText,
                          ),
                        ),
                        Text(
                          unlocked || level.minPoints == 0
                              ? '${level.minPoints} points'
                              : '${level.minPoints} points • $toGo to go',
                          style: const TextStyle(
                            fontSize: 12,
                            color: _greyText,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (isCurrent)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _darkColor,
                        borderRadius: BorderRadius.circular(
                          20,
                        ),
                      ),
                      child: const Text(
                        '🐝 YOU',
                        style: TextStyle(
                          color: _yellowColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    )
                  else
                    Text(
                      unlocked
                          ? '✅'
                          : '🔒',
                      style: const TextStyle(
                        fontSize: 17,
                      ),
                    ),
                ],
              ),
            ),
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
          maxWidth: 380,
        ),
        // Sticker card: dark border + solid shadow.
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF9EC),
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
          child: Stack(
            children: [
              SingleChildScrollView(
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
                              22,
                              20,
                              24,
                            ),
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _yellowColor,
                                    borderRadius: BorderRadius.circular(
                                      20,
                                    ),
                                  ),
                                  child: Text(
                                    'LEVEL UP! 🎉',
                                    style: GoogleFonts.fredoka(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1,
                                      color: _darkColor,
                                    ),
                                  ),
                                ),

                                const SizedBox(
                                  height: 18,
                                ),

                                // Level badge pops in with a bounce.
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
                                  child: FloatingBee(
                                    child: HexBadge(
                                      size: 104,
                                      color: _yellowColor,
                                      glowColor: _yellowColor,
                                      child: Text(
                                        level.emoji,
                                        style: const TextStyle(
                                          fontSize: 50,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(
                                  height: 16,
                                ),

                                Text(
                                  'Level ${level.level}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFD0D2D8),
                                  ),
                                ),

                                Text(
                                  level.name,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.fredoka(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w700,
                                    color: _yellowColor,
                                    height: 1.15,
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
                            20,
                            20,
                            22,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Next level in a sticker card.
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(
                                    16,
                                  ),
                                  border: Border.all(
                                    color: const Color(0xFFEDE3C8),
                                    width: 1.5,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xFFEDE3C8),
                                      offset: Offset(
                                        0,
                                        4,
                                      ),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      next?.emoji ?? '👑',
                                      style: const TextStyle(
                                        fontSize: 26,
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
                                            next == null
                                                ? 'Highest level reached'
                                                : 'NEXT LEVEL',
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 1,
                                              color: Color(0xFFC98B1C),
                                            ),
                                          ),
                                          const SizedBox(
                                            height: 2,
                                          ),
                                          Text(
                                            next == null
                                                ? 'You are the Queen Bee! 👑'
                                                : '${next.name} at ${next.minPoints} points',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: _darkColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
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
                                    'Awesome!',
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
