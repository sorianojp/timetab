import 'package:flutter/material.dart';

import 'line_icon.dart';

/// What to look for in a subject's name, the most telling words first: "Computer
/// Science" is about computers, and "Social Science" is not about flasks.
final _subjects = <(RegExp, Glyph)>[
  (
    RegExp(
      r'comput|program|software|\bdata|network|\bweb\b|coding|robot|digital|'
      r'information tech|\b(ict|it|cs)\b',
    ),
    Glyph.laptop,
  ),
  (
    RegExp(
      r'physical ed|\bp\.?e\b|pathfit|sport|gym|ball\b|swim|fitness|dance',
    ),
    Glyph.ball,
  ),
  (
    RegExp(
      r'social|politic|histor|geograph|world|econom|societ|cultur|araling|'
      r'civic|rizal|govern|\blaw\b',
    ),
    Glyph.globe,
  ),
  (
    RegExp(
      r'english|filipino|literat|writing|reading|language|communicat|grammar|'
      r'essay|journalis|speech',
    ),
    Glyph.pencil,
  ),
  (RegExp(r'music|choir|\bband\b|orchestra|piano|guitar|\bsong'), Glyph.note),
  (
    RegExp(r'\barts?\b|design|drawing|paint|architect|photo|studio'),
    Glyph.palette,
  ),
  (
    RegExp(r'math|calculus|algebra|geometr|trigonom|statistic|account'),
    Glyph.calculator,
  ),
  (RegExp(r'chem|scien|biolog|physics|\blab\b|anatom|ecolog'), Glyph.flask),
];

/// An icon that fits the name of a subject, or a book.
Glyph subjectIcon(String title) {
  final name = title.toLowerCase();
  for (final (words, icon) in _subjects) {
    if (words.hasMatch(name)) return icon;
  }
  return Glyph.book;
}

/// A soft color for behind a subject's icon, and a deep one of the same kind for
/// the icon and words on it. In the dark it is the other way around.
({Color behind, Color icon}) subjectColors(
  Color chosen,
  Brightness brightness,
) {
  final HSLColor(:hue, saturation: strength) = HSLColor.fromColor(chosen);
  Color color(double saturation, double lightness) =>
      HSLColor.fromAHSL(1, hue, saturation * strength, lightness).toColor();
  return brightness == Brightness.light
      ? (behind: color(0.75, 0.91), icon: color(0.55, 0.27))
      : (behind: color(0.35, 0.21), icon: color(0.6, 0.82));
}

/// Shows a subject in the color the student gave it, so it is quick to spot in
/// a list. The name is always written in words too.
class SubjectPicture extends StatelessWidget {
  const SubjectPicture({
    super.key,
    required this.title,
    required this.color,
    this.size = 44,
    this.done = false,
  });

  final String title;
  final Color color;
  final double size;

  /// Adds a check for a class that is over for today.
  final bool done;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (:behind, :icon) = subjectColors(color, colors.brightness);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(color: behind, shape: BoxShape.circle),
            child: LineIcon(subjectIcon(title), size: size * 0.55, color: icon),
          ),
          if (done)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
                child: LineIcon(Glyph.check, size: 12, color: colors.onPrimary),
              ),
            ),
        ],
      ),
    );
  }
}

/// A picture to choose, with its name below and a green ring when chosen.
class PictureChoice extends StatelessWidget {
  const PictureChoice({
    super.key,
    required this.picture,
    required this.label,
    required this.isChosen,
    required this.onTap,
  });

  final Widget picture;
  final String label;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isChosen,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Column(
              spacing: 4,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      width: 2,
                      color: isChosen ? colors.primary : Colors.transparent,
                    ),
                  ),
                  child: picture,
                ),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    letterSpacing: 0,
                    fontWeight: isChosen ? FontWeight.w600 : FontWeight.w500,
                    color: isChosen ? colors.primary : colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
