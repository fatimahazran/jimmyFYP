import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// =========================================================
// AUTH WIDGETS (shared by Login and Sign up)
// =========================================================
//
//   HivePanel          -> dark left panel with the honey hill
//   AuthDotsPainter    -> dotted cream background
//   JimmyLogo          -> bee tile + "Jimmy"
//   AuthTabs           -> Login | Register switch
//   AuthFieldLabel, authInputDecoration, AuthLinkText,
//   AuthPrimaryButton  -> form parts
//   AuthFadeIn, FloatingBee -> small animations
// =========================================================

// ===========================================================
// ANIMATIONS
// ===========================================================

/// Fades and slides the login content in when the page opens.
class AuthFadeIn extends StatelessWidget {
  final Widget child;

  const AuthFadeIn({
    super.key,
    required this.child,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: 0,
        end: 1,
      ),
      duration: const Duration(
        milliseconds: 700,
      ),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(
              0,
              (1 - t) * 24,
            ),
            child: child,
          ),
        );
      },
    );
  }
}

/// Makes the bee gently float up and down.
class FloatingBee extends StatefulWidget {
  final Widget child;

  const FloatingBee({
    super.key,
    required this.child,
  });

  @override
  State<FloatingBee> createState() =>
      _FloatingBeeState();
}

class _FloatingBeeState extends State<FloatingBee>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(
    vsync: this,
    duration: const Duration(
      milliseconds: 1800,
    ),
  )..repeat(
      reverse: true,
    );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    // Respect "reduce motion" on the device.
    if (MediaQuery.of(context).disableAnimations) {
      return widget.child;
    }

    // RepaintBoundary: only the bee is redrawn each frame,
    // not the card (and honeycomb pattern) around it. This
    // keeps pages smooth on phones.
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: RepaintBoundary(
          child: widget.child,
        ),
        builder: (context, child) {
          final double t =
              Curves.easeInOut.transform(
            _controller.value,
          );

          return Transform.translate(
            offset: Offset(
              0,
              -6 * t,
            ),
            child: Transform.rotate(
              angle: (t - 0.5) * 0.1,
              child: child,
            ),
          );
        },
      ),
    );
  }
}


// ===========================================================
// LOGO, PANEL AND BACKGROUND
// ===========================================================

const Color _authDark =
    Color(0xFF161925);

const Color _authYellow =
    Color.fromARGB(255, 241, 220, 83);

/// Bee tile + "Jimmy" text.
class JimmyLogo extends StatelessWidget {
  final Color textColor;

  const JimmyLogo({
    super.key,
    required this.textColor,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 50,
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _authYellow,
            borderRadius: BorderRadius.circular(
              14,
            ),
          ),
          child: FloatingBee(
            child: Image.asset(
              'assets/images/bee.png',
              width: 36,
              height: 36,
            ),
          ),
        ),

        const SizedBox(
          width: 12,
        ),

        Text(
          'Jimmy',
          style: GoogleFonts.pacifico(
            fontSize: 28,
            color: textColor,
          ),
        ),
      ],
    );
  }
}

// ===========================================================
// HIVE PANEL (left side on wide screens)
// ===========================================================

class HivePanel extends StatelessWidget {
  final String headline;
  final String description;
  final List<String> pills;

  const HivePanel({
    super.key,
    required this.headline,
    required this.description,
    required this.pills,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return Container(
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
          // Big faded bee silhouette in the corner.
          Positioned(
            top: -30,
            right: -70,
            child: Transform.rotate(
              angle: -0.35,
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  Colors.white.withValues(
                    alpha: 0.05,
                  ),
                  BlendMode.srcIn,
                ),
                child: Image.asset(
                  'assets/images/bee.png',
                  width: 380,
                  height: 380,
                ),
              ),
            ),
          ),

          // Hill with the hive entrance and flying bees.
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 190,
            child: _HiveHill(),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(
              56,
              44,
              56,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const JimmyLogo(
                  textColor: _authYellow,
                ),

                const Spacer(
                  flex: 2,
                ),

                Text(
                  headline,
                  style: GoogleFonts.fredoka(
                    fontSize: 60,
                    height: 1.08,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(
                  height: 20,
                ),

                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.55,
                    color: Color(0xFFD4D7E0),
                  ),
                ),

                const SizedBox(
                  height: 24,
                ),

                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final String pill in pills)
                      _FeaturePill(
                        pill,
                      ),
                  ],
                ),

                const Spacer(
                  flex: 3,
                ),

                // Room for the hill.
                const SizedBox(
                  height: 170,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  final String text;

  const _FeaturePill(
    this.text,
  );

  @override
  Widget build(
    BuildContext context,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: _authYellow.withValues(
          alpha: 0.08,
        ),
        borderRadius: BorderRadius.circular(
          30,
        ),
        border: Border.all(
          color: _authYellow.withValues(
            alpha: 0.45,
          ),
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

// ===========================================================
// HIVE HILL (honey hill + bees flying across)
// ===========================================================

class _HiveHill extends StatefulWidget {
  const _HiveHill();

  @override
  State<_HiveHill> createState() =>
      _HiveHillState();
}

class _HiveHillState extends State<_HiveHill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(
    vsync: this,
    duration: const Duration(
      seconds: 16,
    ),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    // The hill is painted once. The bees are Text widgets,
    // because emoji drawn straight onto a canvas show as
    // empty boxes on Flutter Web (a Text widget loads the
    // emoji font automatically).
    // RepaintBoundary keeps the moving bees from redrawing
    // the rest of the login page every frame.
    return RepaintBoundary(
      child: LayoutBuilder(
      builder: (context, constraints) {
        final double w =
            constraints.maxWidth;

        final double h =
            constraints.maxHeight;

        const double beeSize = 30;

        const int beeCount = 5;

        const Widget beeImage = SizedBox(
          width: beeSize,
          height: beeSize,
          child: Center(
            child: Text(
              '🐝',
              style: TextStyle(
                fontSize: 24,
              ),
            ),
          ),
        );

        return Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned.fill(
              child: CustomPaint(
                painter: _HiveHillPainter(),
              ),
            ),

            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final double t =
                    _controller.value;

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (int i = 0; i < beeCount; i++)
                      Builder(
                        builder: (context) {
                          final double phase =
                              (t + i / beeCount) % 1;

                          // Fly from right to left, then loop.
                          final double x =
                              w + 30 - phase * (w + 60);

                          final double y =
                              h - 150 +
                                  math.sin(
                                        (phase * 6 + i) * math.pi,
                                      ) *
                                      10;

                          return Positioned(
                            left: x - beeSize / 2,
                            top: y - beeSize / 2,
                            child: beeImage,
                          );
                        },
                      ),
                  ],
                );
              },
            ),
          ],
        );
      },
      ),
    );
  }
}

class _HiveHillPainter extends CustomPainter {
  const _HiveHillPainter();

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final double w =
        size.width;

    final double h =
        size.height;

    // ---------- Honey hill ----------
    final Path hill = Path()
      ..moveTo(
        w * 0.08,
        h,
      )
      ..cubicTo(
        w * 0.35,
        h - 150,
        w * 0.65,
        h - 150,
        w * 0.92,
        h,
      )
      ..close();

    canvas.drawPath(
      hill,
      Paint()
        ..color = const Color(0xFFB7801E),
    );

    // Honeycomb lines on the hill.
    final Paint comb = Paint()
      ..color = const Color(0x22000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.save();
    canvas.clipPath(
      hill,
    );

    const double r = 16;

    for (double y = h - 130; y < h + r; y += r * 1.5) {
      final bool odd =
          ((y - (h - 130)) / (r * 1.5)).round().isOdd;

      for (double x = odd ? r * 0.87 : 0; x < w; x += r * 1.74) {
        final Path hex = Path();

        for (int i = 0; i < 6; i++) {
          final double angle =
              math.pi / 6 + i * math.pi / 3;

          final Offset point = Offset(
            x + r * math.cos(angle),
            y + r * math.sin(angle),
          );

          if (i == 0) {
            hex.moveTo(
              point.dx,
              point.dy,
            );
          } else {
            hex.lineTo(
              point.dx,
              point.dy,
            );
          }
        }

        hex.close();

        canvas.drawPath(
          hex,
          comb,
        );
      }
    }

    canvas.restore();

    // ---------- Hive entrance ----------
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          w * 0.5,
          h - 110,
        ),
        width: 72,
        height: 20,
      ),
      Paint()
        ..color = _authDark,
    );
  }

  @override
  bool shouldRepaint(
    covariant _HiveHillPainter oldDelegate,
  ) {
    return false;
  }
}

// ===========================================================
// DOTTED BACKGROUND (form side)
// ===========================================================

class AuthDotsPainter extends CustomPainter {
  const AuthDotsPainter();

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final Paint paint = Paint()
      ..color = const Color(0xFFE9DDBD);

    const double spacing = 24;

    for (double y = spacing / 2; y < size.height; y += spacing) {
      for (double x = spacing / 2; x < size.width; x += spacing) {
        canvas.drawCircle(
          Offset(
            x,
            y,
          ),
          1.3,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(
    covariant AuthDotsPainter oldDelegate,
  ) {
    return false;
  }
}


// ===========================================================
// PAGE LAYOUT
// ===========================================================

const Color _authCream =
    Color(0xFFFFF9EC);

const Color _authHoney =
    Color(0xFFC98B1C);

const Color _authGrey =
    Color(0xFF667085);

const Color _authFieldFill =
    Color(0xFFFFFDF7);

const Color _authFieldBorder =
    Color(0xFFEDE3C8);

/// Wide screens: [panel] on the left, form on the right.
/// Narrow screens: form only, and [formBuilder] is told to
/// show the logo.
class AuthLayout extends StatelessWidget {
  final HivePanel panel;
  final Widget Function(bool showLogo) formBuilder;

  const AuthLayout({
    super.key,
    required this.panel,
    required this.formBuilder,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor: _authCream,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final bool wide =
              constraints.maxWidth >= 900;

          final Widget formSide = Stack(
            children: [
              const Positioned.fill(
                child: CustomPaint(
                  painter: AuthDotsPainter(),
                ),
              ),

              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 440,
                      ),
                      child: AuthFadeIn(
                        child: formBuilder(
                          !wide,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );

          if (!wide) {
            return formSide;
          }

          return Row(
            children: [
              Expanded(
                child: panel,
              ),
              Expanded(
                child: formSide,
              ),
            ],
          );
        },
      ),
    );
  }
}

// ===========================================================
// FORM PARTS
// ===========================================================

/// Login | Register switch at the top of the form.
class AuthTabs extends StatelessWidget {
  final bool loginSelected;
  final VoidCallback? onLogin;
  final VoidCallback? onRegister;

  const AuthTabs({
    super.key,
    required this.loginSelected,
    this.onLogin,
    this.onRegister,
  });

  Widget _tab(
    String label, {
    required bool selected,
    required VoidCallback? onTap,
  }) {
    if (selected) {
      return Container(
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _authFieldFill,
          borderRadius: BorderRadius.circular(
            12,
          ),
          border: Border.all(
            color: _authYellow,
            width: 2,
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: _authDark,
          ),
        ),
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(
        12,
      ),
      child: SizedBox(
        height: 50,
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF8A8270),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return Container(
      padding: const EdgeInsets.all(
        5,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF3EAD3),
        borderRadius: BorderRadius.circular(
          16,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _tab(
              'Login',
              selected: loginSelected,
              onTap: onLogin,
            ),
          ),
          Expanded(
            child: _tab(
              'Register',
              selected: !loginSelected,
              onTap: onRegister,
            ),
          ),
        ],
      ),
    );
  }
}

/// Big title + one line under it.
class AuthFormTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const AuthFormTitle({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.fredoka(
            fontSize: 32,
            fontWeight: FontWeight.w700,
            color: _authDark,
            height: 1.15,
          ),
        ),

        const SizedBox(
          height: 6,
        ),

        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 15,
            color: _authGrey,
          ),
        ),
      ],
    );
  }
}

/// Label shown above a text field.
class AuthFieldLabel extends StatelessWidget {
  final String text;

  const AuthFieldLabel(
    this.text, {
    super.key,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: _authDark,
      ),
    );
  }
}

/// Same look for every text field on Login and Sign up.
InputDecoration authInputDecoration({
  required String hint,
  Widget? suffix,
}) {
  OutlineInputBorder border(
    Color color, {
    double width = 1.5,
  }) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(
        14,
      ),
      borderSide: BorderSide(
        color: color,
        width: width,
      ),
    );
  }

  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(
      color: Color(0xFFB0A68C),
    ),
    suffixIcon: suffix,
    filled: true,
    fillColor: _authFieldFill,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 18,
      vertical: 18,
    ),
    border: border(
      _authFieldBorder,
    ),
    enabledBorder: border(
      _authFieldBorder,
    ),
    disabledBorder: border(
      _authFieldBorder,
    ),
    focusedBorder: border(
      _authYellow,
      width: 2,
    ),
  );
}

/// Underlined honey-coloured text link.
class AuthLinkText extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;

  const AuthLinkText(
    this.text, {
    super.key,
    required this.onTap,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(
        6,
      ),
      child: Padding(
        padding: const EdgeInsets.all(
          2,
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _authHoney,
            decoration: TextDecoration.underline,
            decorationColor: _authHoney,
          ),
        ),
      ),
    );
  }
}

/// "Show" / "Hide" link inside a password field.
Widget authShowHideButton({
  required bool visible,
  required VoidCallback onTap,
}) {
  return Padding(
    padding: const EdgeInsets.only(
      right: 12,
    ),
    child: Center(
      widthFactor: 1,
      child: AuthLinkText(
        visible
            ? 'Hide'
            : 'Show',
        onTap: onTap,
      ),
    ),
  );
}

/// Dark main button with a solid shadow underneath.
class AuthPrimaryButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback? onPressed;

  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(
          14,
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black,
            offset: Offset(
              0,
              4,
            ),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: loading
              ? null
              : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: _authDark,
            foregroundColor: Colors.white,
            disabledBackgroundColor: _authDark,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                14,
              ),
            ),
          ),
          child: loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: _authYellow,
                  ),
                )
              : Text(
                  label,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
      ),
    );
  }
}

/// "New here? Create an account" style line.
class AuthSwitchLine extends StatelessWidget {
  final String question;
  final String linkText;
  final VoidCallback? onTap;

  const AuthSwitchLine({
    super.key,
    required this.question,
    required this.linkText,
    required this.onTap,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return Center(
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            '$question ',
            style: const TextStyle(
              fontSize: 14,
              color: _authGrey,
            ),
          ),
          AuthLinkText(
            linkText,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

// =========================================================
// HONEYCOMB PATTERN (header background)
// =========================================================

/// Faint yellow honeycomb lines for dark backgrounds.
class HoneycombPainter extends CustomPainter {
  const HoneycombPainter();

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final Paint paint = Paint()
      ..color = _authYellow.withValues(
        alpha: 0.07,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    const double r = 18;

    int row = 0;

    for (double y = 0; y < size.height + r; y += r * 1.5) {
      final double startX =
          row.isOdd ? r * 0.87 : 0;

      for (double x = startX; x < size.width + r; x += r * 1.74) {
        final Path hex = Path();

        for (int i = 0; i < 6; i++) {
          final double angle =
              math.pi / 6 + i * math.pi / 3;

          final double px =
              x + r * math.cos(angle);

          final double py =
              y + r * math.sin(angle);

          if (i == 0) {
            hex.moveTo(
              px,
              py,
            );
          } else {
            hex.lineTo(
              px,
              py,
            );
          }
        }

        hex.close();

        canvas.drawPath(
          hex,
          paint,
        );
      }

      row++;
    }
  }

  @override
  bool shouldRepaint(
    covariant HoneycombPainter oldDelegate,
  ) {
    return false;
  }
}
