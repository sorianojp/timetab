import 'package:flutter/material.dart';

import '../constants.dart';
import 'choice_sheet.dart';

/// Asks how long before class to remind. Gives 0 for no reminder, and null when
/// it is closed without choosing.
Future<int?> showReminderSheet(
  BuildContext context, {
  required String title,
  required int? chosen,
}) => showChoiceSheet(
  context,
  title: title,
  body: 'How long before class?',
  choices: {
    for (final minutes in reminderMinuteOptions)
      minutes: switch (minutes) {
        0 => ('Off', 'no alert'),
        60 => ('1', 'hour'),
        _ => ('$minutes', 'minutes'),
      },
  },
  chosen: chosen,
);
