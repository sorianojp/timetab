import 'package:flutter/material.dart';

import 'line_icon.dart';
import 'row_icon.dart';

typedef QuickAction = ({Glyph icon, String label, VoidCallback onTap});

/// Things to do in one tap, next to each other.
class QuickActions extends StatelessWidget {
  const QuickActions(this.actions, {super.key});

  final List<QuickAction> actions;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        for (final (:icon, :label, :onTap) in actions)
          Expanded(
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: MergeSemantics(
                child: Semantics(
                  button: true,
                  child: InkWell(
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        spacing: 10,
                        children: [
                          SoftIcon(icon, size: 36),
                          Expanded(
                            child: Text(
                              label,
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
