import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// =========================================================
// JIMMY CARD STYLE (shared)
// =========================================================
//
// "Sticker" look used by the Dashboard and the
// Assignment Management page (same style as Login):
//   - white card, soft honey border
//   - solid shadow under the card
//   - Fredoka title with an emoji icon tile
// =========================================================

const Color jimmyCardBorder =
    Color(0xFFEDE3C8);

const Color _dark =
    Color(0xFF161925);

const Color _grey =
    Color(0xFF667085);

const Color _yellow =
    Color.fromARGB(255, 255, 219, 56);

/// White sticker card with a honey border and solid shadow.
BoxDecoration jimmyCardDecoration({
  Color color = Colors.white,
  double radius = 24,
}) {
  return BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(
      radius,
    ),
    border: Border.all(
      color: jimmyCardBorder,
      width: 1.5,
    ),
    boxShadow: const [
      BoxShadow(
        color: jimmyCardBorder,
        offset: Offset(
          0,
          6,
        ),
      ),
    ],
  );
}

/// Section title: emoji tile + Fredoka title + optional subtitle.
Widget jimmySectionTitle({
  required String emoji,
  required String title,
  String? subtitle,
  Color accent = _yellow,
  double size = 24,
}) {
  final double tile =
      size * 2;

  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: tile,
        height: tile,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: accent.withValues(
            alpha: 0.22,
          ),
          borderRadius: BorderRadius.circular(
            tile * 0.31,
          ),
        ),
        child: Text(
          emoji,
          style: TextStyle(
            fontSize: size * 0.9,
          ),
        ),
      ),

      SizedBox(
        width: size * 0.58,
      ),

      Flexible(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.fredoka(
                fontSize: size,
                fontWeight: FontWeight.w700,
                color: _dark,
                height: 1.15,
              ),
            ),

            if (subtitle != null) ...[
              const SizedBox(
                height: 3,
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 14,
                  color: _grey,
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}
