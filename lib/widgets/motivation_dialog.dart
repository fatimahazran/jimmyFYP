import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'auth_widgets.dart';

// =========================================================
// JIMMY MOTIVATION DIALOG
// =========================================================
//
// Shown after login on the Dashboard
// (maybeShowDailyMotivation in daily_checkin_card.dart).
// Same look as the Login / Sign up pages:
//   - dark hive header with honeycomb, floating bee,
//     date and greeting
//   - cream dotted body with a big quote card
//   - dark "Let's go!" button
// =========================================================

const Color _dark =
    Color(0xFF161925);

const Color _yellow =
    Color.fromARGB(255, 241, 220, 83);

const Color _honey =
    Color(0xFFC98B1C);

const Color _grey =
    Color(0xFF667085);

const Color _cream =
    Color(0xFFFFF9EC);

const Color _softYellow =
    Color.fromARGB(255, 255, 244, 197);

class JimmyMotivationDialog extends StatelessWidget {
  /// e.g. "Good morning, Aina!"
  final String greeting;

  /// e.g. "Friday, 4 Dec 2026"
  final String dateText;

  /// The motivation message for this visit.
  final String message;

  const JimmyMotivationDialog({
    super.key,
    required this.greeting,
    required this.dateText,
    required this.message,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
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
          maxWidth: 420,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(),
              _buildBody(
                context,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // HEADER (dark hive)
  // =========================================================

  Widget _buildHeader() {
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
              20,
              24,
              26,
            ),
            child: Column(
              children: [
                // Date chip
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _yellow.withValues(
                        alpha: 0.1,
                      ),
                      borderRadius: BorderRadius.circular(
                        20,
                      ),
                      border: Border.all(
                        color: _yellow.withValues(
                          alpha: 0.4,
                        ),
                      ),
                    ),
                    child: Text(
                      '📅 $dateText',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                const SizedBox(
                  height: 18,
                ),

                // Floating bee
                FloatingBee(
                  child: Container(
                    width: 84,
                    height: 84,
                    padding: const EdgeInsets.all(
                      14,
                    ),
                    decoration: BoxDecoration(
                      color: _yellow,
                      borderRadius: BorderRadius.circular(
                        24,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _yellow.withValues(
                            alpha: 0.35,
                          ),
                          blurRadius: 24,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/images/bee.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),

                const SizedBox(
                  height: 18,
                ),

                Text(
                  greeting,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.fredoka(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.15,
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
  // BODY (cream, quote card, button)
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
            24,
            22,
            24,
            24,
          ),
          child: Column(
            children: [
              const Text(
                "✨  JIMMY'S MOTIVATION FOR YOU",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: _honey,
                ),
              ),

              const SizedBox(
                height: 14,
              ),

              // Quote card (fades in)
              AuthFadeIn(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(
                    22,
                    16,
                    22,
                    24,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(
                      20,
                    ),
                    border: Border.all(
                      color: const Color(0xFFEDE3C8),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: 0.04,
                        ),
                        blurRadius: 16,
                        offset: const Offset(
                          0,
                          6,
                        ),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '“',
                          style: GoogleFonts.fredoka(
                            fontSize: 56,
                            height: 0.9,
                            fontWeight: FontWeight.w700,
                            color: _yellow,
                          ),
                        ),
                      ),

                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.fredoka(
                          fontSize: 21,
                          fontWeight: FontWeight.w600,
                          color: _dark,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(
                height: 16,
              ),

              // Daily check-in reminder
              Container(
                padding: const EdgeInsets.all(
                  12,
                ),
                decoration: BoxDecoration(
                  color: _softYellow.withValues(
                    alpha: 0.6,
                  ),
                  borderRadius: BorderRadius.circular(
                    14,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(
                          10,
                        ),
                      ),
                      child: const Text(
                        '📝',
                        style: TextStyle(
                          fontSize: 17,
                        ),
                      ),
                    ),

                    const SizedBox(
                      width: 12,
                    ),

                    const Expanded(
                      child: Text(
                        'Take 1 minute to do your Daily check-in. '
                        'Just tap your answers!',
                        style: TextStyle(
                          fontSize: 13,
                          color: _grey,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(
                height: 22,
              ),

              AuthPrimaryButton(
                label: "Let's go! 🐝",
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
}
