import 'package:flutter/material.dart';

import 'line_icon.dart';

/// An icon that takes as much room as a subject's picture, so words line up.
class RowIcon extends StatelessWidget {
  const RowIcon(this.glyph, {super.key});

  final Glyph glyph;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 44,
    child: Center(
      child: LineIcon(
        glyph,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// A green icon on soft green, for buttons.
class SoftIcon extends StatelessWidget {
  const SoftIcon(this.glyph, {super.key, this.size = 40});

  final Glyph glyph;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.35),
      ),
      child: LineIcon(glyph, size: size * 0.55, color: colors.primary),
    );
  }
}
