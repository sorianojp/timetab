import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../constants.dart';
import '../widgets/bar_title.dart';
import '../widgets/page_padding.dart';

/// The stores need this inside the app too. PRIVACY.md and docs/index.html say
/// the same in more words and for both phones, so change all three together.
const _parts = [
  (
    'The short version',
    'The app has no accounts, ads or servers of its own. The developer cannot '
        'see your classes, your name or your photos.',
  ),
  (
    'What stays on your phone',
    'Your name, classes, term dates and settings. The app saves them on this '
        'phone and does not send them to the developer.',
  ),
  (
    'Photos you scan',
    'The app reads the text on your phone. It does not upload the photo, and '
        'it deletes its temporary copy after the scan.',
  ),
  (
    'When you choose to share',
    'When you share an image or save a backup file, you choose where it goes, '
        'such as Messenger or Google Drive. The privacy policy of that app or '
        'service then applies.',
  ),
];

const _android = [
  (
    "What Google's scanner sends",
    'Scanning uses Google ML Kit. It may send Google technical information: '
        "the phone's model and Android version, the app's version, an "
        'identifier for this installation, speed measurements and error '
        'codes. It does not include your photos or the text in them.',
  ),
  (
    'Android backup',
    'If backup is turned on in the phone settings, Android may save the app '
        'data to your own Google account. The developer cannot see it.',
  ),
  (
    'Permissions',
    'The app asks to show notifications and set alarms, also on the lock '
        'screen, to remind you before class. You can turn reminders off in '
        'Settings.',
  ),
  (
    'Deleting your data',
    'Uninstall the app, or clear its data in the phone settings. Delete any '
        'backup files you saved yourself.',
  ),
  (
    'Questions?',
    'The email for questions is on the Google Play page of the app.',
  ),
];

/// Apple does not allow the names of other phones inside the app.
const _iPhone = [
  (
    "What Google's scanner sends",
    'Scanning uses Google ML Kit. It may send Google technical information: '
        "the phone's model and iOS version, the app's version, an identifier "
        'for this installation, speed measurements, error codes and how often '
        'the scanner is used. It does not include your photos or the text in '
        'them.',
  ),
  (
    'iCloud backup',
    'If iCloud Backup is turned on in the iPhone settings, your iPhone may '
        'save the app data to your own iCloud. The developer cannot see it.',
  ),
  (
    'Permissions',
    'The app asks to show notifications, to remind you before class. To scan '
        'a schedule, it asks to use the camera or a photo. You can turn '
        'reminders off in Settings.',
  ),
  (
    'Deleting your data',
    'Delete the app from your iPhone. Delete any backup files you saved '
        'yourself.',
  ),
  (
    'Questions?',
    'The email for questions is on the App Store page of the app.',
  ),
];

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parts = [
      ..._parts,
      ...defaultTargetPlatform == TargetPlatform.iOS ? _iPhone : _android,
    ];
    return Scaffold(
      appBar: AppBar(title: const BarTitle('Privacy policy')),
      body: SafeArea(
        child: ListView(
          padding: pagePadding(context),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (i, (title, body)) in parts.indexed) ...[
                      if (i > 0) const SizedBox(height: 20),
                      Semantics(
                        header: true,
                        child: Text(title, style: theme.textTheme.titleMedium),
                      ),
                      const SizedBox(height: 4),
                      Text(body, style: theme.textTheme.bodyLarge),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '$appTitle • December 27, 2026',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
