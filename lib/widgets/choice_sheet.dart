import 'package:flutter/material.dart';

/// Lets the student choose one of a few amounts, such as "15" and "minutes". Gives
/// null when it is closed without choosing.
Future<int?> showChoiceSheet(
  BuildContext context, {
  required String title,
  required String body,
  required Map<int, (String, String)> choices,

  /// Null when nothing is chosen yet.
  required int? chosen,
}) => showModalBottomSheet<int>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          // Three next to each other leave no room for very large text.
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: LayoutBuilder(
              builder: (context, box) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final MapEntry(key: value, value: (number, unit))
                      in choices.entries)
                    SizedBox(
                      width: (box.maxWidth - 16) / 3,
                      child: _Tile(
                        number: number,
                        unit: unit,
                        isChosen: value == chosen,
                        onTap: () => Navigator.of(context).pop(value),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  },
);

class _Tile extends StatelessWidget {
  const _Tile({
    required this.number,
    required this.unit,
    required this.isChosen,
    required this.onTap,
  });

  final String number;
  final String unit;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = isChosen ? colors.onPrimary : colors.primary;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isChosen,
        child: Material(
          color: isChosen ? colors.primary : colors.primaryContainer,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                children: [
                  Text(
                    number,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: color,
                    ),
                  ),
                  Text(
                    unit,
                    style: theme.textTheme.labelLarge?.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
