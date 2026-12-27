import 'package:flutter/material.dart';

/// Rows that belong together, on one card with thin lines between them.
class Group extends StatelessWidget {
  const Group({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const Divider(indent: 76, endIndent: 16),
          child,
        ],
      ],
    ),
  );
}
