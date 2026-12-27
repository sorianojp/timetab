import 'package:flutter/material.dart';

/// How much of the whole something is, from 0 to 1. The same amount is always
/// written in words beside it.
class AmountBar extends StatelessWidget {
  const AmountBar(this.part, {super.key, this.height = 4});

  final double part;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final corners = BorderRadius.circular(height / 2);
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.12),
          borderRadius: corners,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: TweenAnimationBuilder(
            tween: Tween(end: part.clamp(0.0, 1.0)),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            builder: (_, width, _) => FractionallySizedBox(
              widthFactor: width,
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: corners,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
