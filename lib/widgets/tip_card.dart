import 'package:flutter/material.dart';

import 'buddy.dart';

/// The buddy and what it says.
class TipCard extends StatelessWidget {
  const TipCard({
    super.key,
    required this.title,
    required this.body,
    this.happy = false,
  });

  final String title;
  final String body;
  final bool happy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bubble = theme.colorScheme.surfaceContainerLow;
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          spacing: 14,
          children: [
            Buddy(size: 76, happy: happy),
            Expanded(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // The corner that points at the buddy.
                  Positioned(
                    left: -5,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: Transform.rotate(
                        angle: 0.785,
                        child: Container(width: 14, height: 14, color: bubble),
                      ),
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    decoration: BoxDecoration(
                      color: bubble,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(title, style: theme.textTheme.titleMedium),
                        Text(
                          body,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
