import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timetab/constants.dart';
import 'package:timetab/theme.dart';
import 'package:timetab/widgets/line_icon.dart';
import 'package:timetab/widgets/subject_picture.dart';

/// The rules of the design that this app shares with Nay, Ano Ulam.
void main() {
  testWidgets('every icon can be drawn', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Wrap(children: [for (final g in Glyph.values) LineIcon(g)]),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(LineIcon).first), const Size(24, 24));
  });

  test('a subject gets an icon that fits its name', () {
    const expected = {
      'General Mathematics': Glyph.calculator,
      'Calculus': Glyph.calculator,
      'Physics Lab': Glyph.flask,
      'Computer Science': Glyph.laptop,
      'Data Structures': Glyph.laptop,
      'Social Science': Glyph.globe,
      'Philippine History': Glyph.globe,
      'English': Glyph.pencil,
      'Physical Education': Glyph.ball,
      'PE': Glyph.ball,
      'Art Appreciation': Glyph.palette,
      'Music': Glyph.note,
      'Homeroom': Glyph.book,
      'Typewriting': Glyph.pencil,
      'Party Planning': Glyph.book,
      '': Glyph.book,
    };
    for (final MapEntry(key: title, value: icon) in expected.entries) {
      expect(subjectIcon(title), icon, reason: title);
    }
  });

  for (final phone in Brightness.values) {
    test('subject icons and words stand out in ${phone.name}', () {
      for (final (i, color) in classColorOptions.indexed) {
        final (:behind, :icon) = subjectColors(color, phone);
        final (a, b) = (behind.computeLuminance(), icon.computeLuminance());
        final contrast = a > b
            ? (a + 0.05) / (b + 0.05)
            : (b + 0.05) / (a + 0.05);
        expect(contrast, greaterThan(4.5), reason: classColorNames[i]);
      }
    });
  }

  test("every text uses the app's font", () {
    final listed = File('pubspec.yaml').readAsStringSync();
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      final file = 'assets/fonts/$appFont-$weight.ttf';
      expect(File(file).existsSync(), isTrue, reason: file);
      expect(listed, contains(file));
    }
    for (final brightness in Brightness.values) {
      final theme = buildTheme(brightness);
      for (final style in [
        theme.textTheme.headlineMedium,
        theme.textTheme.headlineSmall,
        theme.textTheme.titleLarge,
        theme.textTheme.titleMedium,
        theme.textTheme.bodyMedium,
        theme.textTheme.labelLarge,
        theme.appBarTheme.titleTextStyle,
        theme.listTileTheme.titleTextStyle,
        theme.filledButtonTheme.style?.textStyle?.resolve({}),
        theme.textButtonTheme.style?.textStyle?.resolve({}),
      ]) {
        expect(style?.fontFamily, appFont);
      }
      // A style without a size falls back to 14, so a title given one
      // directly would come out small.
      expect(theme.textTheme.headlineMedium?.fontSize, greaterThan(24));
      expect(theme.textTheme.titleLarge?.fontSize, greaterThan(18));
    }
  });

  test('no button is see-through', () {
    for (final brightness in Brightness.values) {
      final theme = buildTheme(brightness);
      for (final style in [
        theme.textButtonTheme.style,
        theme.outlinedButtonTheme.style,
        theme.timePickerTheme.confirmButtonStyle,
      ]) {
        expect(style?.backgroundColor?.resolve({})?.a, 1);
      }
    }
  });

  test('no screen uses the old Material icons', () {
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      expect(
        file.readAsStringSync(),
        isNot(matches(RegExp(r'\bIcons\.'))),
        reason: file.path,
      );
    }
  });
}
