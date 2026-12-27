import 'package:flutter/material.dart';

/// Text for the top bar or a wide button. It stays on one line and gets smaller
/// instead of being cut off when the phone uses large text.
class BarTitle extends StatelessWidget {
  const BarTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(text));
}
