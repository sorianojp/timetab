import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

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
}
