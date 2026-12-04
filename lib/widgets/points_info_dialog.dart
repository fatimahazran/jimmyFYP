import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/points_rules.dart';
import 'auth_widgets.dart';
import 'jimmy_card.dart';

// =========================================================
// "HOW POINTS WORK" DIALOG
// =========================================================
//
// Simple explanation for students.
// Values come from lib/data/points_rules.dart, so this
// dialog always matches the real rules.
//
// Same look as the Jimmy motivation dialog:
//   - dark hive header with a floating star
//   - cream dotted body with sticker cards
//   - dark "Got it" button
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

const Color _cream =
    Color(0xFFFFF9EC);

Future<void> showPointsInfoDialog(
  BuildContext context,
) {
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
            maxWidth: 500,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeader(
                  context,
                ),
                _buildBody(
                  context,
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
// HEADER (dark hive)
// =========================================================

Widget _buildHeader(
  BuildContext context,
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
            24,
            22,
            24,
            24,
          ),
          child: Row(
            children: [
              FloatingBee(
                child: Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _yellowColor,
                    borderRadius: BorderRadius.circular(
                      20,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _yellowColor.withValues(
                          alpha: 0.35,
                        ),
                        blurRadius: 20,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: const Text(
                    '⭐',
                    style: TextStyle(
                      fontSize: 32,
                    ),
                  ),
                ),
              ),

              const SizedBox(
                width: 16,
              ),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How points work',
                      style: GoogleFonts.fredoka(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.1,
                      ),
                    ),

                    const SizedBox(
                      height: 6,
                    ),

                    const Text(
                      'Make progress and finish on time to fill your hive with points.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: Color(0xFFD4D7E0),
                      ),
                    ),
                  ],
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
        ),
      ],
    ),
  );
}

// =========================================================
// BODY (cream, sticker cards, button)
// =========================================================

Widget _buildBody(
  BuildContext context,
) {
  return Stack(
    children: [
      const Positioned.fill(
        child: CustomPaint(
          painter: AuthDotsPainter(),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---------- PROGRESS LEVELS ----------
            AuthFadeIn(
              child: _card(
                emoji: '📈',
                title: 'Progress levels',
                subtitle: 'You get points the first time you reach each level.',
                children: [
                  for (int i = 0;
                      i < PointRules.levels.length;
                      i++)
                    _ruleRow(
                      emoji: PointRules.levels[i].emoji,
                      title: PointRules.levels[i].name,
                      subtitle: _levelRange(
                        i,
                      ),
                      points: PointRules.levels[i].points,
                    ),
                  _ruleRow(
                    emoji: '✅',
                    title: 'Completed',
                    subtitle: '100%',
                    points: PointRules.completeAssignment,
                    last: true,
                  ),
                ],
              ),
            ),

            const SizedBox(
              height: 16,
            ),

            // ---------- EXTRA POINTS ----------
            _card(
              emoji: '🎁',
              title: 'Extra points',
              children: [
                _ruleRow(
                  emoji: '📝',
                  title: 'Create an assignment',
                  subtitle:
                      'First ${PointRules.maxCreateRewardsPerDay} new assignments each day',
                  points: PointRules.createAssignment,
                ),
                _ruleRow(
                  emoji: '🚀',
                  title: 'Finish early',
                  subtitle: 'Before the deadline day',
                  points: PointRules.earlyBonus,
                ),
                _ruleRow(
                  emoji: '⏰',
                  title: 'Finish on the deadline day',
                  subtitle: 'Just in time',
                  points: PointRules.onDeadlineBonus,
                ),
                _ruleRow(
                  emoji: '🐢',
                  title: 'Finish after the deadline',
                  subtitle:
                      'You still get the +${PointRules.completeAssignment} for completing',
                  points: 0,
                  last: true,
                ),
              ],
            ),

            const SizedBox(
              height: 16,
            ),

            // ---------- FAIR PLAY ----------
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(
                18,
              ),
              decoration: BoxDecoration(
                color: _softYellow.withValues(
                  alpha: 0.7,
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
                      const Text(
                        '🛡️',
                        style: TextStyle(
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(
                        width: 8,
                      ),
                      Text(
                        'Fair play',
                        style: GoogleFonts.fredoka(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: _darkColor,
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

            // ---------- MAX ----------
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _darkColor,
                  borderRadius: BorderRadius.circular(
                    20,
                  ),
                ),
                child: Text(
                  '🏆 Max per assignment: ${PointRules.maxPerAssignment} points',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: _yellowColor,
                  ),
                ),
              ),
            ),

            const SizedBox(
              height: 20,
            ),

            AuthPrimaryButton(
              label: 'Got it! 🐝',
              loading: false,
              onPressed: () {
                Navigator.pop(
                  context,
                );
              },
            ),
          ],
        ),
      ),
    ],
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
      index + 1 < PointRules.levels.length
          ? PointRules.levels[index + 1].threshold - 1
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

/// White sticker card with an emoji title.
Widget _card({
  required String emoji,
  required String title,
  String? subtitle,
  required List<Widget> children,
}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(
      18,
      18,
      18,
      8,
    ),
    decoration: jimmyCardDecoration(
      radius: 20,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        jimmySectionTitle(
          emoji: emoji,
          title: title,
          subtitle: subtitle,
          size: 19,
        ),

        const SizedBox(
          height: 12,
        ),

        ...children,
      ],
    ),
  );
}

Widget _ruleRow({
  required String emoji,
  required String title,
  required String subtitle,
  required int points,
  bool last = false,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(
      vertical: 10,
    ),
    decoration: BoxDecoration(
      border: last
          ? null
          : const Border(
              bottom: BorderSide(
                color: Color(0xFFF3EDDC),
              ),
            ),
    ),
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _cream,
            borderRadius: BorderRadius.circular(
              12,
            ),
            border: Border.all(
              color: jimmyCardBorder,
            ),
          ),
          child: Text(
            emoji,
            style: const TextStyle(
              fontSize: 18,
            ),
          ),
        ),

        const SizedBox(
          width: 12,
        ),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _darkColor,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: _greyText,
                ),
              ),
            ],
          ),
        ),

        // Points pill
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 11,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: points > 0
                ? _yellowColor
                : const Color(0xFFF0EEE8),
            borderRadius: BorderRadius.circular(
              20,
            ),
          ),
          child: Text(
            '+$points',
            style: GoogleFonts.fredoka(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: points > 0
                  ? _darkColor
                  : _greyText,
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
    padding: const EdgeInsets.only(
      bottom: 7,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(
            top: 1,
          ),
          child: Text(
            '🐝',
            style: TextStyle(
              fontSize: 11,
            ),
          ),
        ),

        const SizedBox(
          width: 8,
        ),

        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              color: _darkColor,
              height: 1.45,
            ),
          ),
        ),
      ],
    ),
  );
}
