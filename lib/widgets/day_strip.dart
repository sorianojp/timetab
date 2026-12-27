import 'package:flutter/material.dart';

import '../constants.dart';

/// The whole week in one row, with how many classes each day has. Tapping a day
/// shows its classes.
class DayStrip extends StatelessWidget {
  const DayStrip({
    super.key,
    required this.counts,
    required this.selected,
    required this.today,
    required this.onSelected,
  });

  final List<int> counts;
  final int selected;
  final int today;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    // Seven days have to fit next to each other.
    maxScaleFactor: 1.2,
    child: Row(
      children: [
        for (var day = 0; day < weekdayNames.length; day++)
          Expanded(child: _buildDay(context, day)),
      ],
    ),
  );

  Widget _buildDay(BuildContext context, int day) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isSelected = day == selected;
    final color = isSelected ? colors.primary : colors.onSurfaceVariant;
    final count = counts[day];
    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${weekdayNames[day]}, ${classCount(count)}'
          '${day == today ? ', today' : ''}',
      excludeSemantics: true,
      onTap: () => onSelected(day),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => onSelected(day),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: colors.primaryContainer.withValues(
              alpha: isSelected ? 1 : 0,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            spacing: 6,
            children: [
              Text(
                weekdayShortNames[day],
                style: theme.textTheme.labelMedium?.copyWith(
                  letterSpacing: 0,
                  color: color,
                ),
              ),
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? colors.surfaceContainerLow
                      : colors.surface,
                  shape: BoxShape.circle,
                ),
                child: count == 0
                    ? null
                    : Text(
                        '$count',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: isSelected ? colors.primary : colors.onSurface,
                        ),
                      ),
              ),
              // A dot marks today.
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: day == today ? colors.primary : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
