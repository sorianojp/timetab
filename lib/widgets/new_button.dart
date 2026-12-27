import 'package:flutter/material.dart';

import 'line_icon.dart';

/// The small green button in the top bar that adds a class.
class NewClassButton extends StatelessWidget {
  const NewClassButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 16),
    // Leaves room for the title with very large text.
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Tooltip(
        message: 'Add a class',
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.only(left: 12, right: 16),
          ),
          onPressed: onPressed,
          icon: const LineIcon(Glyph.plus, size: 18),
          label: const Text('New'),
        ),
      ),
    ),
  );
}
