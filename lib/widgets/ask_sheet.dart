import 'package:flutter/material.dart';

import 'buddy.dart';

/// Asks one question at the bottom of the screen. The answers are above each
/// other, with the safest or most likely one as the big button. Closing it any
/// other way gives null.
Future<T?> askSheet<T>(
  BuildContext context, {
  required String title,
  required String body,
  required (String, T) answer,
  required List<(String, T)> others,

  /// Which of [others] loses something. It is red.
  T? danger,
}) => showModalBottomSheet<T>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) {
    final theme = Theme.of(context);
    void close(T value) => Navigator.of(context).pop(value);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: Buddy(size: 72)),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => close(answer.$2),
            child: Text(answer.$1),
          ),
          for (final (label, value) in others) ...[
            const SizedBox(height: 8),
            TextButton(
              style: value == danger
                  ? TextButton.styleFrom(
                      backgroundColor: theme.colorScheme.errorContainer,
                      foregroundColor: theme.colorScheme.onErrorContainer,
                    )
                  : null,
              onPressed: () => close(value),
              child: Text(label),
            ),
          ],
        ],
      ),
    );
  },
);
