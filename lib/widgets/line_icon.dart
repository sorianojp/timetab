import 'package:flutter/material.dart';

/// The app's own icons: thin round lines on a grid of 24 by 24.
///
/// Each drawing is written like an SVG path, with capital letters only (M, L,
/// H, V, C, Q, A, Z), plus two of our own: `O x y r` is a circle and `D x y r`
/// is a filled dot.
enum Glyph {
  // The bottom bar
  sun(
    'O12 12 4 M12 2.5 V4.5 M12 19.5 V21.5 M2.5 12 H4.5 M19.5 12 H21.5 '
    'M5.3 5.3 L6.7 6.7 M17.3 17.3 L18.7 18.7 M5.3 18.7 L6.7 17.3 '
    'M17.3 6.7 L18.7 5.3',
  ),
  listed('M4 6 H18 M4 12 H14 M4 18 H9 M13.5 17.5 L16 20 L20.5 14.5'),
  week(
    'M5.5 4.5 H18.5 A1.5 1.5 0 0 1 20 6 V18 A1.5 1.5 0 0 1 18.5 19.5 H5.5 '
    'A1.5 1.5 0 0 1 4 18 V6 A1.5 1.5 0 0 1 5.5 4.5 Z M4 9.5 H20 M9.3 9.5 '
    'V19.5 M14.7 9.5 V19.5',
  ),

  // Actions
  plus('M12 5 V19 M5 12 H19'),
  close('M6 6 L18 18 M18 6 L6 18'),
  check('M5 12.5 L10 17.5 L19 7'),
  back('M20 12 H4 M10.5 5.5 L4 12 L10.5 18.5'),
  chevronRight('M9 5.5 L15.5 12 L9 18.5'),
  chevronDown('M5.5 9 L12 15.5 L18.5 9'),
  share('M12 15 V3.5 M7.5 8 L12 3.5 L16.5 8 M5 12.5 V20 H19 V12.5'),
  gear(
    'M9.7 6 L9.9 3.3 L14.1 3.3 L14.3 6 L16.1 7.1 L18.5 5.8 L20.6 9.5 '
    'L18.3 11 L18.3 13 L20.6 14.5 L18.5 18.2 L16.1 16.9 L14.3 18 L14.1 '
    '20.7 L9.9 20.7 L9.7 18 L7.9 16.9 L5.5 18.2 L3.4 14.5 L5.7 13 L5.7 '
    '11 L3.4 9.5 L5.5 5.8 L7.9 7.1 Z O12 12 2.6',
  ),
  trash(
    'M4.5 7 H19.5 M9.5 7 V4.5 H14.5 V7 M6.5 7 L7.4 20 H16.6 L17.5 7 '
    'M10.2 11 V16.5 M13.8 11 V16.5',
  ),
  save('M12 3.5 V15 M7.5 10.5 L12 15 L16.5 10.5 M4.5 16 V20 H19.5 V16'),
  folder(
    'M3.5 18 V6 A1.5 1.5 0 0 1 5 4.5 H9.5 L12 7.5 H19 A1.5 1.5 0 0 1 20.5 9 '
    'V18 A1.5 1.5 0 0 1 19 19.5 H5 A1.5 1.5 0 0 1 3.5 18 Z',
  ),
  scan(
    'M4 8 V5.5 A1.5 1.5 0 0 1 5.5 4 H8 M16 4 H18.5 A1.5 1.5 0 0 1 20 5.5 '
    'V8 M20 16 V18.5 A1.5 1.5 0 0 1 18.5 20 H16 M8 20 H5.5 A1.5 1.5 0 0 1 '
    '4 18.5 V16 M8 9 H16 M8 12 H16 M8 15 H13',
  ),
  camera(
    'M5 7.5 H8 L9.5 5 H14.5 L16 7.5 H19 A1.5 1.5 0 0 1 20.5 9 V18 A1.5 '
    '1.5 0 0 1 19 19.5 H5 A1.5 1.5 0 0 1 3.5 18 V9 A1.5 1.5 0 0 1 5 7.5 Z '
    'O12 13.3 3.4',
  ),
  image(
    'M5.5 4.5 H18.5 A1.5 1.5 0 0 1 20 6 V18 A1.5 1.5 0 0 1 18.5 19.5 H5.5 '
    'A1.5 1.5 0 0 1 4 18 V6 A1.5 1.5 0 0 1 5.5 4.5 Z M4 16 L9 11.5 L13 15 '
    'L15.5 13 L20 16.5 D15.3 8.8 1.2',
  ),

  // What a row is about
  calendar(
    'M6.5 5 H17.5 A2.5 2.5 0 0 1 20 7.5 V17.5 A2.5 2.5 0 0 1 17.5 20 H6.5 '
    'A2.5 2.5 0 0 1 4 17.5 V7.5 A2.5 2.5 0 0 1 6.5 5 Z '
    'M4 10 H20 M8.5 3 V6.5 M15.5 3 V6.5',
  ),
  clock('O12 12 8.5 M12 7 V12 L15.5 14'),
  alarm(
    'O12 13 7 M12 9.5 V13 L14.5 14.5 M3.5 6.5 L6.5 4 M17.5 4 L20.5 6.5 '
    'M7.2 18.3 L5.5 20.3 M16.8 18.3 L18.5 20.3',
  ),
  lock(
    'M7 10.5 H17 A2 2 0 0 1 19 12.5 V18.5 A2 2 0 0 1 17 20.5 H7 '
    'A2 2 0 0 1 5 18.5 V12.5 A2 2 0 0 1 7 10.5 Z '
    'M8 10.5 V7.5 A4 4 0 0 1 16 7.5 V10.5 M12 14.5 V16.5',
  ),
  moon('M20 14.5 A8.5 8.5 0 1 1 9.5 4 A7.5 7.5 0 0 0 20 14.5 Z'),
  widget(
    'M4 4 H10.5 V10.5 H4 Z M13.5 4 H20 V10.5 H13.5 Z M4 13.5 H10.5 V20 H4 '
    'Z M13.5 13.5 H20 V20 H13.5 Z',
  ),
  alert('M12 4 L21 19.5 H3 Z M12 10 V14 D12 16.8 1'),
  pin(
    'M12 21 C8 16.5 5.5 13.5 5.5 10 A6.5 6.5 0 0 1 18.5 10 C18.5 13.5 16 '
    '16.5 12 21 Z O12 10 2.3',
  ),
  person('O12 8 4 M4.5 20 A7.5 6.5 0 0 1 19.5 20'),
  bell(
    'M6 16.5 V11 A6 6 0 0 1 18 11 V16.5 L19.5 18 H4.5 Z M10 20.8 H14 M12 '
    '5 V3.3',
  ),
  repeat(
    'M5 11 V10 A3 3 0 0 1 8 7 H19 M16 4 L19 7 L16 10 M19 13 V14 A3 3 0 0 '
    '1 16 17 H5 M8 14 L5 17 L8 20',
  ),
  flag('M6 21 V4 M6 5 H18 L15.5 9 L18 13 H6'),

  // Subjects
  book(
    'M12 6.5 C10 5 7 4.5 3.5 4.8 V18 C7 17.7 10 18.2 12 19.7 C14 18.2 17 '
    '17.7 20.5 18 V4.8 C17 4.5 14 5 12 6.5 Z M12 6.5 V19.7',
  ),
  calculator(
    'M7 3.5 H17 A2 2 0 0 1 19 5.5 V18.5 A2 2 0 0 1 17 20.5 H7 A2 2 0 0 1 '
    '5 18.5 V5.5 A2 2 0 0 1 7 3.5 Z M8.5 7.5 H15.5 D8.8 12 1 D12 12 1 '
    'D15.2 12 1 D8.8 16.2 1 D12 16.2 1 D15.2 16.2 1',
  ),
  flask(
    'M9 3.5 H15 M10 3.5 V9 L4.8 17.6 A2 2 0 0 0 6.5 20.5 H17.5 A2 2 0 0 0 '
    '19.2 17.6 L14 9 V3.5 M7.2 14.5 H16.8',
  ),
  laptop(
    'M6.5 5 H17.5 A1.5 1.5 0 0 1 19 6.5 V15 H5 V6.5 A1.5 1.5 0 0 1 6.5 5 '
    'Z M2.5 18.5 H21.5',
  ),
  ball(
    'O12 12 8.5 M3.5 12 H20.5 M12 3.5 V20.5 M6 6 C9 9 9 15 6 18 M18 6 C15 '
    '9 15 15 18 18',
  ),
  palette(
    'M12 3.5 A8.5 8.5 0 1 0 12 20.5 C14 20.5 14.2 19 13.5 17.8 C12.8 16.3 '
    '13.6 15 15.2 15 H17.5 A3 3 0 0 0 20.5 12 A8.5 8.5 0 0 0 12 3.5 Z '
    'D7.8 11 1.1 D11 7.6 1.1 D15.5 8.6 1.1',
  ),
  note('M9 17.5 V5.5 L19 3.5 V15.5 O6.5 17.5 2.5 O16.5 15.5 2.5'),
  pencil(
    'M4 20 L5 15.5 L15.8 4.7 A2 2 0 0 1 18.6 4.7 L19.3 5.4 A2 2 0 0 1 '
    '19.3 8.2 L8.5 19 Z M14 6.5 L17.5 10',
  ),
  globe(
    'O12 12 8.5 M3.5 12 H20.5 '
    'M12 3.5 C7.5 8 7.5 16 12 20.5 C16.5 16 16.5 8 12 3.5 Z',
  );

  const Glyph(this._drawing);

  final String _drawing;
}

/// Shows a [Glyph] in the size and color an [Icon] would have here.
class LineIcon extends StatelessWidget {
  const LineIcon(
    this.glyph, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });

  final Glyph glyph;
  final double? size;
  final Color? color;

  /// Only needed when no words beside the icon say the same.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final size = this.size ?? theme.size ?? 24;
    final color = this.color ?? theme.color ?? Colors.black;
    return Semantics(
      label: semanticLabel,
      // Keeps its size where the space is larger, such as in a search field.
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: CustomPaint(
            size: Size.square(size),
            painter: _LinePainter(
              glyph,
              color.withValues(alpha: color.a * (theme.opacity ?? 1)),
            ),
          ),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.glyph, this.color);

  final Glyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final (lines, dots) = _drawn[glyph] ??= _read(glyph._drawing);
    final scale = size.width / 24;
    final fill = Paint()..color = color;
    canvas
      ..save()
      ..scale(scale)
      ..drawPath(dots, fill)
      ..drawPath(
        lines,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          // Not too faint when small, and still thin when large.
          ..strokeWidth = (size.width / 15).clamp(1.5, 2.5) / scale
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.glyph != glyph || old.color != color;
}

final _drawn = <Glyph, (Path, Path)>{};
final _parts = RegExp(r'[A-Z]|-?[0-9.]+');

(Path, Path) _read(String drawing) {
  final parts = _parts.allMatches(drawing).map((m) => m[0]!).iterator;
  final lines = Path();
  final dots = Path();
  var (x, y) = (0.0, 0.0);
  double next() {
    parts.moveNext();
    return double.parse(parts.current);
  }

  void to(double newX, double newY) => (x, y) = (newX, newY);

  while (parts.moveNext()) {
    switch (parts.current) {
      case 'M':
        to(next(), next());
        lines.moveTo(x, y);
      case 'L':
        to(next(), next());
        lines.lineTo(x, y);
      case 'H':
        to(next(), y);
        lines.lineTo(x, y);
      case 'V':
        to(x, next());
        lines.lineTo(x, y);
      case 'C':
        final (x1, y1, x2, y2) = (next(), next(), next(), next());
        to(next(), next());
        lines.cubicTo(x1, y1, x2, y2, x, y);
      case 'Q':
        final (x1, y1) = (next(), next());
        to(next(), next());
        lines.quadraticBezierTo(x1, y1, x, y);
      case 'A':
        final radius = Radius.elliptical(next(), next());
        final (rotation, large, clockwise) = (next(), next(), next());
        to(next(), next());
        lines.arcToPoint(
          Offset(x, y),
          radius: radius,
          rotation: rotation,
          largeArc: large == 1,
          clockwise: clockwise == 1,
        );
      case 'O':
        final center = Offset(next(), next());
        lines.addOval(Rect.fromCircle(center: center, radius: next()));
      case 'D':
        final center = Offset(next(), next());
        dots.addOval(Rect.fromCircle(center: center, radius: next()));
      case 'Z':
        lines.close();
      case final other:
        throw FormatException('Unknown part of an icon', other);
    }
  }
  return (lines, dots);
}
