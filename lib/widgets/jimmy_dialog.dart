import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'auth_widgets.dart';
import 'hex_widgets.dart';

// =========================================================
// JIMMY DIALOG (shared)
// =========================================================
//
// Same "hive" look as the Share and Level dialogs:
//   - dark header with honeycomb + emoji in a hexagon
//   - cream body with soft dots
//   - sticker buttons (solid dark shadow)
//
// Used for: Log out, Password reset, Delete assignment,
// Choose title, Showcase.
// =========================================================

const Color _dark =
    Color(0xFF161925);

const Color _grey =
    Color(0xFF667085);

const Color _yellow =
    Color.fromARGB(255, 255, 219, 56);

const Color _cream =
    Color(0xFFFFF9EC);

const Color _honeyBorder =
    Color(0xFFEDE3C8);

const Color _danger =
    Color(0xFFD64545);

class JimmyDialog extends StatelessWidget {
  final String emoji;
  final String title;
  final String? subtitle;

  /// Colour of the hexagon behind the emoji.
  final Color badgeColor;

  final Widget child;

  final List<Widget> actions;

  final double maxWidth;

  const JimmyDialog({
    super.key,
    required this.emoji,
    required this.title,
    required this.child,
    this.subtitle,
    this.badgeColor = _yellow,
    this.actions = const [],
    this.maxWidth = 420,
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
        constraints: BoxConstraints(
          maxWidth: maxWidth,
        ),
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
                children: [
                  const Positioned.fill(
                    child: CustomPaint(
                      painter: HoneycombPainter(),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      20,
                      18,
                      20,
                      18,
                    ),
                    child: Row(
                      children: [
                        FloatingBee(
                          child: HexBadge(
                            size: 50,
                            color: badgeColor,
                            child: Text(
                              emoji,
                              style: const TextStyle(
                                fontSize: 22,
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
                                title,
                                style: GoogleFonts.fredoka(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  height: 1.15,
                                ),
                              ),
                              if (subtitle != null) ...[
                                const SizedBox(
                                  height: 3,
                                ),
                                Text(
                                  subtitle!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFFB8BCC8),
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ---------- Body (cream, dotted) ----------
            Flexible(
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: CustomPaint(
                      painter: AuthDotsPainter(),
                    ),
                  ),
                  SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      20,
                      20,
                      20,
                      20,
                    ),
                    child: child,
                  ),
                ],
              ),
            ),

            // ---------- Buttons ----------
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  0,
                  20,
                  20,
                ),
                child: Row(
                  children: [
                    for (int i = 0; i < actions.length; i++) ...[
                      if (i > 0)
                        const SizedBox(
                          width: 10,
                        ),
                      Expanded(
                        child: actions[i],
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Simple message in a white sticker box (dialog body).
class JimmyDialogMessage extends StatelessWidget {
  final String text;

  /// Optional extra line in a coloured note.
  final String? note;

  final Color noteColor;

  const JimmyDialogMessage({
    super.key,
    required this.text,
    this.note,
    this.noteColor = const Color(0xFFFFF4CC),
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(
            16,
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
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              color: _dark,
              height: 1.45,
            ),
          ),
        ),
        if (note != null) ...[
          const SizedBox(
            height: 12,
          ),
          Container(
            padding: const EdgeInsets.all(
              12,
            ),
            decoration: BoxDecoration(
              color: noteColor,
              borderRadius: BorderRadius.circular(
                14,
              ),
            ),
            child: Text(
              note!,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _dark,
                height: 1.4,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

enum JimmyButtonStyle {
  /// Yellow, main action.
  primary,

  /// Dark, main action (e.g. Log out).
  dark,

  /// Red, for delete.
  danger,

  /// White, for Cancel.
  plain,
}

/// Sticker button used in Jimmy dialogs.
class JimmyDialogButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final JimmyButtonStyle style;

  const JimmyDialogButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.style = JimmyButtonStyle.primary,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    final Color background;
    final Color foreground;

    switch (style) {
      case JimmyButtonStyle.primary:
        background = _yellow;
        foreground = _dark;
      case JimmyButtonStyle.dark:
        background = _dark;
        foreground = Colors.white;
      case JimmyButtonStyle.danger:
        background = _danger;
        foreground = Colors.white;
      case JimmyButtonStyle.plain:
        background = Colors.white;
        foreground = _dark;
    }

    final bool plain =
        style == JimmyButtonStyle.plain;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(
          14,
        ),
        boxShadow: [
          BoxShadow(
            color: plain
                ? _honeyBorder
                : _dark,
            offset: const Offset(
              0,
              4,
            ),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              14,
            ),
            side: BorderSide(
              color: plain
                  ? _honeyBorder
                  : _dark,
              width: 1.5,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 18,
              ),
              const SizedBox(
                width: 6,
              ),
            ],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Grey helper text used inside dialogs.
const TextStyle jimmyDialogHint = TextStyle(
  fontSize: 12.5,
  color: _grey,
  height: 1.4,
);
