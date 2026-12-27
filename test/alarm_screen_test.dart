import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timetab/screens/alarm_screen.dart';

void main() {
  for (final (name, size, scale) in [
    ('phone', const Size(412, 915), 1.0),
    ('small phone with large text', const Size(360, 640), 2.0),
  ]) {
    testWidgets('the alarm shows the class and stops ($name)', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final calls = <String>[];
      const channel = MethodChannel('timetab/alarm_screen');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await tester.pumpWidget(
        AlarmApp(
          route: Uri(
            path: '/',
            queryParameters: {
              'title': 'Calculus & Geometry starts soon',
              'body': 'Rm 204 · 8:00 AM - 9:00 AM',
              'dark': '',
            },
          ).toString(),
          now: () => DateTime(2026, 8, 17, 7, 50),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('7:50 AM'), findsOneWidget);
      expect(find.text('Calculus & Geometry starts soon'), findsOneWidget);
      expect(find.text('Rm 204 · 8:00 AM - 9:00 AM'), findsOneWidget);
      await tester.tap(find.text('Stop'));
      await tester.tap(find.text('Open the app'));
      expect(calls, ['stop', 'openApp']);
    });
  }
}
