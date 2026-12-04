import 'package:flutter/material.dart';

// =========================================================
// HEXAGON (honeycomb cell) WIDGETS
// =========================================================
//
// Pointy-top hexagon with softly rounded corners, like a
// cell in a bee hive. Jimmy uses hexagons everywhere
// instead of circles (avatars, badges, dots, buttons).
//
//   HexBadge(
//     size: 54,
//     color: Colors.yellow,
//     borderColor: Colors.white,
//     child: Text('🐜'),
//   )
//
//   // Anywhere a circle was used:
//   ShapeDecoration(
//     color: Colors.yellow,
//     shape: HexagonBorder(
//       side: BorderSide(color: Colors.white, width: 2),
//     ),
//   )
// =========================================================

/// Rounded hexagon path inside [rect] (pointy top and bottom).
Path hexagonPathInRect(
  Rect rect,
) {
  final double w = rect.width;
  final double h = rect.height;

  final List<Offset> points = [
    Offset(w / 2, 0),
    Offset(w, h * 0.25),
    Offset(w, h * 0.75),
    Offset(w / 2, h),
    Offset(0, h * 0.75),
    Offset(0, h * 0.25),
  ].map((p) => p + rect.topLeft).toList();

  // Corner rounding: a small part of each edge.
  const double round = 0.16;

  final Path path = Path();

  for (int i = 0; i < points.length; i++) {
    final Offset prev = points[(i + points.length - 1) % points.length];
    final Offset corner = points[i];
    final Offset next = points[(i + 1) % points.length];

    final Offset start = Offset.lerp(corner, prev, round)!;
    final Offset end = Offset.lerp(corner, next, round)!;

    if (i == 0) {
      path.moveTo(start.dx, start.dy);
    } else {
      path.lineTo(start.dx, start.dy);
    }

    path.quadraticBezierTo(
      corner.dx,
      corner.dy,
      end.dx,
      end.dy,
    );
  }

  return path..close();
}

/// Rounded hexagon path that fills [size].
Path hexagonPath(
  Size size,
) {
  return hexagonPathInRect(
    Offset.zero & size,
  );
}

// =========================================================
// HEXAGON BORDER (use like CircleBorder)
// =========================================================

class HexagonBorder extends OutlinedBorder {
  const HexagonBorder({
    super.side,
  });

  @override
  EdgeInsetsGeometry get dimensions =>
      EdgeInsets.all(
        side.strokeInset,
      );

  @override
  Path getInnerPath(
    Rect rect, {
    TextDirection? textDirection,
  }) {
    return hexagonPathInRect(
      rect.deflate(
        side.strokeInset,
      ),
    );
  }

  @override
  Path getOuterPath(
    Rect rect, {
    TextDirection? textDirection,
  }) {
    return hexagonPathInRect(
      rect,
    );
  }

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    TextDirection? textDirection,
  }) {
    if (side.style == BorderStyle.none ||
        side.width == 0) {
      return;
    }

    canvas.drawPath(
      hexagonPathInRect(
        rect.deflate(
          side.width / 2,
        ),
      ),
      side.toPaint()..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  HexagonBorder copyWith({
    BorderSide? side,
  }) {
    return HexagonBorder(
      side: side ?? this.side,
    );
  }

  @override
  ShapeBorder scale(
    double t,
  ) {
    return HexagonBorder(
      side: side.scale(t),
    );
  }

  @override
  ShapeBorder? lerpFrom(
    ShapeBorder? a,
    double t,
  ) {
    if (a is HexagonBorder) {
      return HexagonBorder(
        side: BorderSide.lerp(a.side, side, t),
      );
    }

    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(
    ShapeBorder? b,
    double t,
  ) {
    if (b is HexagonBorder) {
      return HexagonBorder(
        side: BorderSide.lerp(side, b.side, t),
      );
    }

    return super.lerpTo(b, t);
  }

  @override
  bool operator ==(
    Object other,
  ) {
    return other is HexagonBorder &&
        other.side == side;
  }

  @override
  int get hashCode => side.hashCode;
}

class HexBadge extends StatelessWidget {
  /// Width of the hexagon. Height is a little taller.
  final double size;

  final Color color;

  final Color? borderColor;

  final double borderWidth;

  /// Soft glow around the cell (e.g. the #1 student).
  final Color? glowColor;

  /// Solid "sticker" shadow under the cell.
  final Color? shadowColor;

  final Widget? child;

  const HexBadge({
    super.key,
    required this.size,
    required this.color,
    this.borderColor,
    this.borderWidth = 2,
    this.glowColor,
    this.shadowColor,
    this.child,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    return SizedBox(
      width: size,
      height: size * 1.12,
      child: CustomPaint(
        painter: _HexPainter(
          color: color,
          borderColor: borderColor,
          borderWidth: borderWidth,
          glowColor: glowColor,
          shadowColor: shadowColor,
        ),
        child: Center(
          child: child,
        ),
      ),
    );
  }
}

class _HexPainter extends CustomPainter {
  final Color color;
  final Color? borderColor;
  final double borderWidth;
  final Color? glowColor;
  final Color? shadowColor;

  const _HexPainter({
    required this.color,
    required this.borderColor,
    required this.borderWidth,
    required this.glowColor,
    required this.shadowColor,
  });

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final Path path =
        hexagonPath(
      size,
    );

    if (glowColor != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = glowColor!
          ..maskFilter = const MaskFilter.blur(
            BlurStyle.normal,
            12,
          ),
      );
    }

    if (shadowColor != null) {
      canvas.drawPath(
        path.shift(
          const Offset(
            0,
            4,
          ),
        ),
        Paint()..color = shadowColor!,
      );
    }

    canvas.drawPath(
      path,
      Paint()..color = color,
    );

    if (borderColor != null &&
        borderWidth > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = borderColor!
          ..style = PaintingStyle.stroke
          ..strokeWidth = borderWidth
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(
    covariant _HexPainter oldDelegate,
  ) {
    return oldDelegate.color != color ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.borderWidth != borderWidth ||
        oldDelegate.glowColor != glowColor ||
        oldDelegate.shadowColor != shadowColor;
  }
}

// =========================================================
// HEXAGON SLIDER THUMB
// =========================================================
//
//   SliderTheme(
//     data: ...copyWith(thumbShape: const HexSliderThumb()),
//   )
// =========================================================

class HexSliderThumb extends SliderComponentShape {
  final double radius;

  const HexSliderThumb({
    this.radius = 12,
  });

  @override
  Size getPreferredSize(
    bool isEnabled,
    bool isDiscrete,
  ) {
    return Size.fromRadius(
      radius,
    );
  }

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final Canvas canvas = context.canvas;

    // Grows a little while dragging.
    final double r =
        radius * (1 + 0.15 * activationAnimation.value);

    final Rect rect = Rect.fromCenter(
      center: center,
      width: r * 2,
      height: r * 2.24,
    );

    // Solid sticker shadow
    canvas.drawPath(
      hexagonPathInRect(
        rect.shift(
          const Offset(
            0,
            2.5,
          ),
        ),
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.25),
    );

    canvas.drawPath(
      hexagonPathInRect(
        rect,
      ),
      Paint()..color = sliderTheme.thumbColor ?? Colors.black,
    );

    canvas.drawPath(
      hexagonPathInRect(
        rect.deflate(
          1.5,
        ),
      ),
      Paint()
        ..color = sliderTheme.activeTrackColor ?? Colors.yellow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }
}

// =========================================================
// HEXAGON PROGRESS RING
// =========================================================
//
// Like CircularProgressIndicator, but a honeycomb cell.
//   HexProgress(value: 0.4, size: 96, color: Colors.yellow)
// =========================================================

class HexProgress extends StatelessWidget {
  final double value;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color trackColor;
  final Widget? child;

  const HexProgress({
    super.key,
    required this.value,
    this.size = 96,
    this.strokeWidth = 8,
    this.color = const Color(0xFFFFDB38),
    this.trackColor = const Color(0x1AFFFFFF),
    this.child,
  });

  @override
  Widget build(
    BuildContext context,
  ) {
    // Fills up when it first appears.
    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: 0,
        end: value.clamp(0.0, 1.0).toDouble(),
      ),
      duration: const Duration(
        milliseconds: 1100,
      ),
      curve: Curves.easeOutCubic,
      builder: (context, shown, _) {
        return SizedBox(
          width: size,
          height: size * 1.12,
          child: CustomPaint(
            painter: _HexProgressPainter(
              value: shown,
              strokeWidth: strokeWidth,
              color: color,
              trackColor: trackColor,
            ),
            child: Center(
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _HexProgressPainter extends CustomPainter {
  final double value;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  const _HexProgressPainter({
    required this.value,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final Path path = hexagonPathInRect(
      (Offset.zero & size).deflate(
        strokeWidth / 2,
      ),
    );

    final Paint base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(
      path,
      base..color = trackColor,
    );

    if (value <= 0) {
      return;
    }

    for (final metric in path.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(
          0,
          metric.length * value,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(
    covariant _HexProgressPainter oldDelegate,
  ) {
    return oldDelegate.value != value ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
