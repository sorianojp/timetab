import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The widest a page gets, so lines stay easy to read on a tablet.
const _maxWidth = 720.0;

/// The space around the content of a page that scrolls.
EdgeInsets pagePadding(BuildContext context, {double top = 4}) {
  final side = math.max(
    16.0,
    (MediaQuery.sizeOf(context).width - _maxWidth) / 2,
  );
  return EdgeInsets.fromLTRB(side, top, side, 24);
}

/// The same for a tab. It has room to scroll the last row clear of the bottom
/// bar and of a message, which gets taller with larger text.
EdgeInsets tabPadding(BuildContext context) => pagePadding(context).copyWith(
  bottom:
      MediaQuery.paddingOf(context).bottom +
      MediaQuery.textScalerOf(context).scale(96),
);
