// Draws the app icon, the splash pictures and the Google Play graphics from the
// calendar character.
//
//   flutter test tool/app_icon_test.dart
//   dart run flutter_launcher_icons
//
// The first command writes the pictures in assets/logo and the splash
// pictures, the second makes every size of the icon from them.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'plain_png.dart';

// The soft green the character sits on inside the app.
const _background = Color(0xFFDDEBD9);
const _green = Color(0xFF2F6B3C);
const _lightGreen = Color(0xFF9BD3A2);

const _res = 'android/app/src/main/res';
const _launch = 'ios/Runner/Assets.xcassets/LaunchImage.imageset';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('app icon and splash', () async {
    // [scale] is how much of the picture's width the character takes up.
    await _write('assets/logo/icon.png', 1024, 0.80, background: _background);
    await _write('store/graphics/icon.png', 512, 0.80, background: _background);
    // Launchers cut the sides off this one, whatever shape they use.
    await _write('assets/logo/icon-foreground.png', 1024, 0.68);
    await _write('assets/logo/icon-one-color.png', 1024, 0.68, oneColor: true);

    // Android shows only a circle two thirds as wide as the picture.
    await _write('$_res/drawable-nodpi/splash_icon.png', 1024, 0.52);
    await _write(
      '$_res/drawable-night-nodpi/splash_icon.png',
      1024,
      0.52,
      rays: _lightGreen,
    );

    await _writeFeatureGraphic();

    for (final (name, scale) in [('', 1), ('@2x', 2), ('@3x', 3)]) {
      await _write('$_launch/LaunchImage$name.png', 160 * scale, 1);
      await _write(
        '$_launch/LaunchImageDark$name.png',
        160 * scale,
        1,
        rays: _lightGreen,
      );
    }
  });
}

/// The wide picture at the top of the Google Play page.
Future<void> _writeFeatureGraphic() async {
  final font = FontLoader('GoogleSans');
  for (final weight in ['Medium', 'Bold']) {
    font.addFont(rootBundle.load('assets/fonts/GoogleSans-$weight.ttf'));
  }
  await font.load();

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(
      const Rect.fromLTWH(0, 0, 1024, 500),
      Paint()..color = _background,
    );

  void text(String words, double top, double size, FontWeight weight, Color c) {
    TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: words,
          style: TextStyle(
            fontFamily: 'GoogleSans',
            fontSize: size,
            fontWeight: weight,
            height: 1.25,
            color: c,
          ),
        ),
      )
      ..layout(maxWidth: 500)
      ..paint(canvas, Offset(80, top));
  }

  text('TimeTab', 128, 104, FontWeight.w700, _green);
  text(
    'Always know\nyour next class',
    262,
    44,
    FontWeight.w500,
    const Color(0xFF1A1C19),
  );

  canvas
    ..translate(760, 250)
    ..scale(3.7)
    ..translate(-50, -49);
  _draw(canvas, _green);
  await writePlainPng(
    'store/graphics/feature-graphic.png',
    await recorder.endRecording().toImage(1024, 500),
  );
}

Future<void> _write(
  String path,
  int size,
  double scale, {
  Color? background,
  Color rays = _green,
  bool oneColor = false,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final side = size.toDouble();
  if (background != null) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, side, side),
      Paint()..color = background,
    );
  }
  canvas
    ..translate(side / 2, side / 2)
    ..scale(side * scale / 100)
    // The middle of the character, with its rays.
    ..translate(-50, -49);
  oneColor ? _drawOneColor(canvas) : _draw(canvas, rays);

  final image = await recorder.endRecording().toImage(size, size);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

final _page = RRect.fromLTRBR(12, 18, 88, 95, const Radius.circular(19));

Paint _line(Color color, double width) => Paint()
  ..color = color
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..style = PaintingStyle.stroke;

/// The happy calendar from lib/widgets/buddy.dart, on the same 100 by 100 grid.
/// Its face is bolder, to stay clear when the icon is small.
void _draw(Canvas canvas, Color rays) {
  const paper = Color(0xFFFBE9D3);
  const clay = Color(0xFFCF7A4F);
  const dark = Color(0xFFA9552F);
  const ink = Color(0xFF3A2016);

  _drawRays(canvas, _line(rays, 4.4));
  canvas
    ..drawRRect(_page, Paint()..color = paper)
    ..save()
    ..clipRRect(_page)
    ..drawRect(const Rect.fromLTRB(12, 18, 88, 39), Paint()..color = clay)
    ..drawRect(const Rect.fromLTRB(12, 39, 88, 43), Paint()..color = dark)
    ..restore();
  _drawRings(canvas, Paint()..color = dark);
  for (final x in [25.0, 75.0]) {
    canvas.drawCircle(
      Offset(x, 77),
      5.4,
      Paint()..color = const Color(0xFFF6C7AF),
    );
  }
  _drawFace(canvas, _line(ink, 4.6));
}

/// For phones that color every icon the same way.
void _drawOneColor(Canvas canvas) {
  const white = Color(0xFFFFFFFF);
  final cut = Paint()..blendMode = BlendMode.clear;
  canvas.saveLayer(null, Paint());
  _drawRays(canvas, _line(white, 4.4));
  canvas
    ..drawRRect(_page, Paint()..color = white)
    ..drawRect(const Rect.fromLTRB(12, 39, 88, 43.5), cut);
  // A gap around the rings, so they do not melt into the top.
  for (final x in [32.0, 68.0]) {
    canvas.drawRRect(
      RRect.fromLTRBR(x - 7.5, 5, x + 7.5, 32.5, const Radius.circular(7.5)),
      cut,
    );
  }
  _drawRings(canvas, Paint()..color = white);
  _drawFace(canvas, _line(white, 4.6)..blendMode = BlendMode.clear);
  canvas.restore();
}

void _drawRays(Canvas canvas, Paint paint) {
  for (final (from, to) in const [
    (Offset(50, 10), Offset(50, 3)),
    (Offset(12, 13), Offset(7, 8)),
    (Offset(88, 13), Offset(93, 8)),
  ]) {
    canvas.drawLine(from, to, paint);
  }
}

void _drawRings(Canvas canvas, Paint paint) {
  for (final x in [32.0, 68.0]) {
    canvas.drawRRect(
      RRect.fromLTRBR(x - 4, 9, x + 4, 29, const Radius.circular(4)),
      paint,
    );
  }
}

void _drawFace(Canvas canvas, Paint line) {
  for (final x in [36.0, 64.0]) {
    canvas.drawArc(
      Rect.fromCircle(center: Offset(x, 67), radius: 6.8),
      math.pi,
      math.pi,
      false,
      line,
    );
  }
  canvas.drawArc(
    Rect.fromCenter(center: const Offset(50, 75), width: 15, height: 14),
    0.1,
    math.pi - 0.2,
    false,
    line,
  );
}
