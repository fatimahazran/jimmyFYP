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
                  child:
                      LinearProgressIndicator(
                    value: info.progress,
                    minHeight: 9,
                    backgroundColor:
                        Colors.white
                            .withValues(
                      alpha: 0.15,
                    ),
                    color: _yellowColor,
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
      return Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape:
            RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(
            24,
          ),
        ),
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(
            maxWidth: 360,
          ),
          child: Padding(
            padding:
                const EdgeInsets.all(
              28,
            ),
            child: Column(
              mainAxisSize:
                  MainAxisSize.min,
              children: [
                const Text(
                  '🎉',
                  style: TextStyle(
                    fontSize: 34,
                  ),
                ),

                const SizedBox(
                  height: 6,
                ),

                const Text(
                  'Level up!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight:
                        FontWeight.w800,
                    color: _darkColor,
                  ),
                ),

                const SizedBox(
                  height: 18,
                ),

                Container(
                  width: 86,
                  height: 86,
                  alignment:
                      Alignment.center,
                  decoration:
                      const BoxDecoration(
                    color: _yellowColor,
                    shape:
                        BoxShape.circle,
                  ),
                  child: Text(
                    level.emoji,
                    style:
                        const TextStyle(
                      fontSize: 42,
                    ),
                  ),
                ),

                const SizedBox(
                  height: 16,
                ),

                Text(
                  'You\'re now ${level.title}',
                  textAlign:
                      TextAlign.center,
                  style:
                      const TextStyle(
                    fontSize: 17,
                    fontWeight:
                        FontWeight.w700,
                    color: _darkColor,
                  ),
                ),

                const SizedBox(
                  height: 6,
                ),

                const Text(
                  'Keep making progress to reach the next level.',
                  textAlign:
                      TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: _greyText,
                  ),
                ),

                const SizedBox(
                  height: 22,
                ),

                SizedBox(
                  width:
                      double.infinity,
                  child:
                      ElevatedButton(
                    onPressed: () {
                      Navigator.pop(
                        context,
                      );
                    },
                    style:
                        ElevatedButton
                            .styleFrom(
                      backgroundColor:
                          _yellowColor,
                      foregroundColor:
                          _darkColor,
                      elevation: 0,
                      padding:
                          const EdgeInsets
                              .symmetric(
                        vertical: 15,
                      ),
                    ),
                    child: const Text(
                      'Awesome!',
                      style: TextStyle(
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}