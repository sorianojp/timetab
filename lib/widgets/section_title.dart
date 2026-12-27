import 'package:flutter/material.dart';

/// Names the group of rows or choices below it.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.top = 28});

  final String text;

  /// The space above, which separates it from the group before.
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 10),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}
