import 'package:flutter/material.dart';

import 'line_icon.dart';

/// A small round x that empties a field or takes something away. The area to tap
/// is bigger than the circle.
class ClearButton extends StatelessWidget {
  const ClearButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
  });

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.12),
        ),
        child: LineIcon(Glyph.close, size: 14, color: color),
      ),
    );
  }
}
