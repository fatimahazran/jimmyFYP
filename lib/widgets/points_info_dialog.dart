import 'package:flutter/material.dart';

import '../data/points_rules.dart';

// =========================================================
// "HOW POINTS WORK" DIALOG
// =========================================================
//
// Simple explanation for students.
// Values come from lib/data/points_rules.dart, so this
// dialog always matches the real rules.
//
// Usage:
//   showPointsInfoDialog(context);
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

Future<void> showPointsInfoDialog(
  BuildContext context,
) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return Dialog(
        backgroundColor:
            Colors.white,

        surfaceTintColor:
            Colors.white,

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
            maxWidth: 480,
          ),

          child: SingleChildScrollView(
            padding:
                const EdgeInsets.all(
              26,
            ),

            child: Column(
              mainAxisSize:
                  MainAxisSize.min,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                // ===================================
                // TITLE
                // ===================================

                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment:
                          Alignment.center,
                      decoration:
                          BoxDecoration(
                        color:
                            _softYellow,
                        borderRadius:
                            BorderRadius
                                .circular(
                          14,
                        ),
                      ),
                      child:
                          const Text(
                        '⭐',
                        style:
                            TextStyle(
                          fontSize: 22,
                        ),
                      ),
                    ),

                    const SizedBox(
                      width: 12,
                    ),

                    const Expanded(
                      child: Text(
                        'How points work',
                        style:
                            TextStyle(
                          fontSize: 21,
                          fontWeight:
                              FontWeight
                                  .w800,
                          color:
                              _darkColor,
                        ),
                      ),
                    ),

                    IconButton(
                      tooltip:
                          'Close',
                      onPressed: () {
                        Navigator.pop(
                          context,
                        );
                      },
                      icon:
                          const Icon(
                        Icons.close,
                        color:
                            _darkColor,
                      ),
                    ),
                  ],
                ),

                const SizedBox(
                  height: 8,
                ),

                const Text(
                  'Earn points by making progress on your assignments '
                  'and finishing them on time.',
                  style:
                      TextStyle(
                    color:
                        _greyText,
                    height: 1.5,
                  ),
                ),

                const SizedBox(
                  height: 22,
                ),

                // ===================================
                // PROGRESS LEVELS
                // ===================================

                _sectionTitle(
                  'Progress levels',
                ),

                const SizedBox(
                  height: 4,
                ),

                const Text(
                  'You get points the first time you reach each level.',
                  style:
                      TextStyle(
                    color:
                        _greyText,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(
                  height: 10,
                ),

                for (int i = 0;
                    i <
                        PointRules
                            .levels
                            .length;
                    i++)
                  _ruleRow(
                    emoji:
                        PointRules
                            .levels[i]
                            .emoji,
                    title:
                        PointRules
                            .levels[i]
                            .name,
                    subtitle:
                        _levelRange(
                      i,
                    ),
                    points:
                        PointRules
                            .levels[i]
                            .points,
                  ),

                _ruleRow(
                  emoji: '✅',
                  title:
                      'Completed',
                  subtitle:
                      '100%',
                  points:
                      PointRules
                          .completeAssignment,
                ),

                const SizedBox(
                  height: 18,
                ),

                // ===================================
                // EXTRA POINTS
                // ===================================

                _sectionTitle(
                  'Extra points',
                ),

                const SizedBox(
                  height: 10,
                ),

                _ruleRow(
                  emoji: '📝',
                  title:
                      'Create an assignment',
                  subtitle:
                      'First ${PointRules.maxCreateRewardsPerDay} new assignments each day',
                  points:
                      PointRules
                          .createAssignment,
                ),

                _ruleRow(
                  emoji: '🚀',
                  title:
                      'Finish early',
                  subtitle:
                      'Before the deadline day',
                  points:
                      PointRules
                          .earlyBonus,
                ),

                _ruleRow(
                  emoji: '⏰',
                  title:
                      'Finish on the deadline day',
                  subtitle:
                      'Just in time',
                  points:
                      PointRules
                          .onDeadlineBonus,
                ),

                _ruleRow(
                  emoji: '🐢',
                  title:
                      'Finish after the deadline',
                  subtitle:
                      'You still get the +${PointRules.completeAssignment} for completing',
                  points: 0,
                ),

                const SizedBox(
                  height: 18,
                ),

                // ===================================
                // FAIR PLAY RULES
                // ===================================

                Container(
                  width:
                      double.infinity,
                  padding:
                      const EdgeInsets.all(
                    16,
                  ),
                  decoration:
                      BoxDecoration(
                    color:
                        _lightGrey,
                    borderRadius:
                        BorderRadius
                            .circular(
                      14,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons
                                .verified_user_outlined,
                            size: 18,
                            color:
                                _darkColor,
                          ),
                          SizedBox(
                            width: 8,
                          ),
                          Text(
                            'Fair play',
                            style:
                                TextStyle(
                              fontWeight:
                                  FontWeight
                                      .w700,
                              color:
                                  _darkColor,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(
                        height: 10,
                      ),

                      _bullet(
                        'Each level gives points only once. '
                        'Moving the slider down and up again won\'t give extra points.',
                      ),

                      _bullet(
                        'Jumping several levels at once gives you all of them, '
                        'e.g. 0% → 60% = +${_pointsUpTo(60)} points.',
                      ),

                      _bullet(
                        'The finish-early bonus uses your original deadline, '
                        'even if you extend it later.',
                      ),

                      _bullet(
                        'Deleting an assignment removes the points it earned.',
                      ),

                      _bullet(
                        'No time bonus if you complete an assignment on the '
                        'same day you added it. Add it early, finish it later!',
                      ),

                      _bullet(
                        'Every time you change the progress, write a reflection of at least '
                        '${PointRules.minReflectionLength} characters about what you did.',
                      ),
                    ],
                  ),
                ),

                const SizedBox(
                  height: 16,
                ),

                Text(
                  'Maximum per assignment: '
                  '${PointRules.maxPerAssignment} points',
                  style:
                      const TextStyle(
                    color:
                        _greyText,
                    fontSize: 12,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),

                const SizedBox(
                  height: 20,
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
                    child:
                        const Text(
                      'Got it',
                      style:
                          TextStyle(
                        fontWeight:
                            FontWeight
                                .w700,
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

// =========================================================
// SMALL HELPERS
// =========================================================

/// e.g. "5% – 24%"
String _levelRange(
  int index,
) {
  final int start =
      PointRules.levels[index].threshold;

  final int end =
      index + 1 <
              PointRules.levels.length
          ? PointRules
                  .levels[index + 1]
                  .threshold -
              1
          : 99;

  return '$start% – $end%';
}

/// Total level points from 0% up to [progress].
int _pointsUpTo(
  int progress,
) {
  int total = 0;

  for (final ProgressLevel level
      in PointRules.levels) {
    if (progress >= level.threshold) {
      total += level.points;
    }
  }

  return total;
}

Widget _sectionTitle(
  String text,
) {
  return Text(
    text,
    style:
        const TextStyle(
      fontSize: 15,
      fontWeight:
          FontWeight.w700,
      color: _darkColor,
    ),
  );
}

Widget _ruleRow({
  required String emoji,
  required String title,
  required String subtitle,
  required int points,
}) {
  return Padding(
    padding:
        const EdgeInsets.only(
      bottom: 8,
    ),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          alignment:
              Alignment.center,
          decoration:
              const BoxDecoration(
            color: _lightGrey,
            shape:
                BoxShape.circle,
          ),
          child: Text(
            emoji,
            style:
                const TextStyle(
              fontSize: 17,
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
                title,
                style:
                    const TextStyle(
                  fontWeight:
                      FontWeight.w600,
                  color:
                      _darkColor,
                ),
              ),
              Text(
                subtitle,
                style:
                    const TextStyle(
                  fontSize: 12,
                  color:
                      _greyText,
                ),
              ),
            ],
          ),
        ),

        Container(
          padding:
              const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 5,
          ),
          decoration:
              BoxDecoration(
            color: points > 0
                ? _softYellow
                : _lightGrey,
            borderRadius:
                BorderRadius.circular(
              20,
            ),
          ),
          child: Text(
            '+$points',
            style:
                const TextStyle(
              fontWeight:
                  FontWeight.w800,
              color:
                  _darkColor,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _bullet(
  String text,
) {
  return Padding(
    padding:
        const EdgeInsets.only(
      bottom: 6,
    ),
    child: Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        const Padding(
          padding:
              EdgeInsets.only(
            top: 6,
          ),
          child: Icon(
            Icons.circle,
            size: 5,
            color: _greyText,
          ),
        ),

        const SizedBox(
          width: 8,
        ),

        Expanded(
          child: Text(
            text,
            style:
                const TextStyle(
              fontSize: 12,
              color: _greyText,
              height: 1.45,
            ),
          ),
        ),
      ],
    ),
  );
}