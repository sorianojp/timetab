import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The friendly calendar that talks to the student, a cousin of the clay pot
/// in Nay, Ano Ulam. Drawn by us in code, on a grid of 100 by 100.
class Buddy extends StatelessWidget {
  const Buddy({super.key, this.size = 88, this.happy = false});

  final double size;

  /// Smiling eyes and little rays, when there is nothing left to do.
  final bool happy;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _BuddyPainter(happy, Theme.of(context).colorScheme.primary),
    ),
  );
}

class _BuddyPainter extends CustomPainter {
  const _BuddyPainter(this.happy, this.rays);

  final bool happy;
  final Color rays;

  static const _paper = Color(0xFFFBE9D3);
  static const _clay = Color(0xFFCF7A4F);
  static const _dark = Color(0xFFA9552F);
  static const _ink = Color(0xFF3A2016);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final fill = Paint();
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (happy) {
      line
        ..color = rays.withValues(alpha: 0.55)
        ..strokeWidth = 3;
      for (final (from, to) in const [
        (Offset(50, 9), Offset(50, 3)),
        (Offset(10, 15), Offset(5, 10)),
        (Offset(90, 15), Offset(95, 10)),
      ]) {
        canvas.drawLine(from, to, line);
      }
    }

    // The page, with a clay top.
    final page = RRect.fromLTRBR(12, 18, 88, 95, const Radius.circular(19));
    canvas
      ..drawRRect(page, fill..color = _paper)
      ..save()
      ..clipRRect(page)
      ..drawRect(const Rect.fromLTRB(12, 18, 88, 39), fill..color = _clay)
      ..drawRect(const Rect.fromLTRB(12, 39, 88, 43), fill..color = _dark)
      ..restore();

    // Rings.
    for (final x in [32.0, 68.0]) {
      canvas.drawRRect(
        RRect.fromLTRBR(x - 4, 9, x + 4, 29, const Radius.circular(4)),
        fill..color = _dark,
      );
    }

    // Face.
    fill.color = const Color(0x88F2A58A);
    canvas
      ..drawCircle(const Offset(26, 75), 5, fill)
      ..drawCircle(const Offset(74, 75), 5, fill);
    line
      ..color = _ink
      ..strokeWidth = 3;
    for (final x in [37.0, 63.0]) {
      if (happy) {
        canvas.drawArc(
          Rect.fromCircle(center: Offset(x, 66), radius: 6),
          math.pi,
          math.pi,
          false,
          line,
        );
      } else {
        canvas
          ..drawCircle(Offset(x, 63.5), 6.4, fill..color = _ink)
          ..drawCircle(Offset(x + 2.2, 61), 2.1, fill..color = Colors.white);
      }
    }
    canvas.drawArc(
      Rect.fromCenter(
        center: const Offset(50, 75),
        width: happy ? 16 : 11,
        height: happy ? 13 : 8,
      ),
      0.15,
      math.pi - 0.3,
      false,
      line,
    );
  }

  @override
  bool shouldRepaint(_BuddyPainter old) =>
      old.happy != happy || old.rays != rays;
}
