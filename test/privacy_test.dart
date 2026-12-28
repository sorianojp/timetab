import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timetab/screens/privacy_page.dart';

void main() {
  test('the web page has the same privacy policy as PRIVACY.md', () {
    String words(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

    final markdown = File(
      'PRIVACY.md',
    ).readAsStringSync().replaceAll(RegExp('^#+ ', multiLine: true), '');
    final page = File('docs/index.html')
        .readAsStringSync()
        .split('<main>')
        .last
        .replaceAll(RegExp('<[^>]+>'), '')
        .replaceAll('&amp;', '&');

    expect(words(page), words(markdown));
  });

  testWidgets('the iPhone app does not name other phones', (tester) async {
    // Apple's review guideline 2.3.10.
    tester.view.physicalSize = const Size(400, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PrivacyPage()));
    expect(find.textContaining('iCloud'), findsWidgets);
    expect(find.textContaining('iOS version'), findsOneWidget);
    expect(find.textContaining(RegExp('Android|Google Play')), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
