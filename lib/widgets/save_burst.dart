import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Wraps the Save button and draws a burst of short lines around its outline.
///
/// - [animation] runs 0 -> 1 (the screen owns the 600 ms controller).
///   At 0 and at 1 nothing is drawn, so an idle controller costs nothing.
/// - [fade] is a multiplier for the whole burst (1 = normal, 0 = invisible).
///   The screen animates it 1 -> 0 over 150 ms when the user interrupts the
///   Saved state, and sets it back to 1 before the next burst.
///
/// The burst is decoration only: it takes no taps, has no semantics, and
/// never changes the layout (the painter overflows the button's box).
class SaveBurst extends StatelessWidget {
  const SaveBurst({
    super.key,
    required this.animation,
    required this.child,
    this.fade = kAlwaysCompleteAnimation,
    this.cornerRadius = 14,
    this.skipTop = true,
  });

  final Animation<double> animation;
  final Animation<double> fade;
  final Widget child;

  /// Corner radius of the button the burst surrounds.
  final double cornerRadius;

  /// If the lines look messy over the "+" slots above the button,
  /// set this to true to draw only the sides and the bottom.
  final bool skipTop;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _BurstPainter(
                    progress: animation,
                    fade: fade,
                    cornerRadius: cornerRadius,
                    skipTop: skipTop,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BurstPainter extends CustomPainter {
  _BurstPainter({
    required this.progress,
    required this.fade,
    required this.cornerRadius,
    required this.skipTop,
  }) : super(repaint: Listenable.merge([progress, fade]));

  final Animation<double> progress;
  final Animation<double> fade;
  final double cornerRadius;
  final bool skipTop;

  static const int _count = 20; // lines around the outline
  static const double _inflate = 8; // outline sits 8 dp outside the button
  static const double _lineLength = 7;
  static const double _travel = 10; // extra distance moved outward
  static const double _stroke = 2.5;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.value;
    final f = fade.value;
    if (p <= 0 || p >= 1 || f <= 0) return;

    final t = Curves.easeOut.transform(p);
    final opacity = (1 - t) * f;
    // Shortens slightly while moving: 7 dp -> about 5 dp.
    final length = _lineLength * (1 - 0.3 * t);

    final rect = (Offset.zero & size).inflate(_inflate);
    final r = cornerRadius + _inflate;
    final rad = Radius.circular(r);
    // Starts at the top center and runs clockwise, so equal spacing
    // gives a pattern that mirrors left/right and top/bottom.
    final path = Path()
      ..moveTo(rect.center.dx, rect.top)
      ..lineTo(rect.right - r, rect.top)
      ..arcToPoint(Offset(rect.right, rect.top + r), radius: rad)
      ..lineTo(rect.right, rect.bottom - r)
      ..arcToPoint(Offset(rect.right - r, rect.bottom), radius: rad)
      ..lineTo(rect.left + r, rect.bottom)
      ..arcToPoint(Offset(rect.left, rect.bottom - r), radius: rad)
      ..lineTo(rect.left, rect.top + r)
      ..arcToPoint(Offset(rect.left + r, rect.top), radius: rad)
      ..close();
    final center = rect.center;

    final paint = Paint()
      ..color = AppColors.accent.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;

    for (final metric in path.computeMetrics()) {
      final total = metric.length;
      for (var i = 0; i < _count; i++) {
        final tangent = metric.getTangentForOffset(total * i / _count);
        if (tangent == null) continue;

        // Perpendicular to the path. Which way is "out" depends on the
        // path direction, so check it against the center and flip if needed.
        var n = Offset(tangent.vector.dy, -tangent.vector.dx);
        final away = tangent.position - center;
        if (n.dx * away.dx + n.dy * away.dy < 0) n = -n;

        if (skipTop && n.dy < -0.5) continue;

        final start = tangent.position + n * (_travel * t);
        final end = start + n * length;
        canvas.drawLine(start, end, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) =>
      old.progress != progress ||
          old.fade != fade ||
          old.cornerRadius != cornerRadius ||
          old.skipTop != skipTop;
}