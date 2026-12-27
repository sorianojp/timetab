import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import 'line_icon.dart';

typedef BottomTab = ({Glyph icon, String label});

/// The tabs of the app, in a plain rounded bar that floats above the page. A
/// soft green shape marks the chosen one.
///
/// The Scaffold must use `extendBody`, so the page goes on behind the bar.
class BottomBar extends StatelessWidget {
  const BottomBar({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelected,
  });

  final List<BottomTab> tabs;
  final int selected;

  /// Also called for the tab that is already open.
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      // The page fades out behind the bar, so no cut-off words show around it.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.6],
          colors: [colors.surface.withValues(alpha: 0), colors.surface],
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        math.max(MediaQuery.viewPaddingOf(context).bottom + 8, 16),
      ),
      child: Center(
        heightFactor: 1,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480),
          decoration: ShapeDecoration(
            color: colors.surfaceContainerLowest,
            shape: StadiumBorder(
              side: BorderSide(color: colors.outlineVariant),
            ),
            // The only shadow in the app: it says the page goes on below.
            shadows: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 20,
                offset: Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(5),
          child: Material(
            type: MaterialType.transparency,
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedAlign(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment(
                      2 * selected / (tabs.length - 1) - 1,
                      0,
                    ),
                    child: FractionallySizedBox(
                      widthFactor: 1 / tabs.length,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          color: colors.primaryContainer,
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                  ),
                ),
                Semantics(
                  role: SemanticsRole.tabBar,
                  explicitChildNodes: true,
                  child: Row(
                    children: [
                      for (var i = 0; i < tabs.length; i++)
                        Expanded(child: _buildTab(context, i)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTab(BuildContext context, int i) {
    final colors = Theme.of(context).colorScheme;
    final isChosen = i == selected;
    final color = isChosen ? colors.primary : colors.onSurfaceVariant;
    return MergeSemantics(
      child: Semantics(
        role: SemanticsRole.tab,
        selected: isChosen,
        // The green shape already answers the tap.
        child: InkResponse(
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: () {
            if (!isChosen) HapticFeedback.selectionClick();
            onSelected(i);
          },
          child: SizedBox(
            height: 54,
            // The bar has one height, so very large text stops growing here.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 2,
                children: [
                  LineIcon(tabs[i].icon, color: color),
                  Text(
                    tabs[i].label,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: color,
                      letterSpacing: 0,
                      fontWeight: isChosen ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
