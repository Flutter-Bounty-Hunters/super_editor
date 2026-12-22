import "package:material_ui/material_ui.dart";

/// Design tokens for the Elemental showcase webpage, mirroring the crisp
/// architectural light-mode system of `antigravity.google` (`#FFFFFF` canvas,
/// `#F8F9FC` / `#EFF2F7` cool tonal surfaces, `#121317` obsidian primary pills
/// and inverse-dark showcase blocks) re-tinted with Elemental teal accents.
abstract final class ElementalTheme {
  static const fontFamily = "Aeonik";

  // Light surface ladder (exact match to antigravity.google palette tokens)
  static const canvas = Color(0xFFFFFFFF);
  static const surfaceContainer = Color(0xFFF8F9FC);
  static const surfaceContainerHigh = Color(0xFFEFF2F7);
  static const surfaceContainerHigher = Color(0xFFE6EAF0);
  static const surfaceHover = Color(0xFFF0F1F5);
  static const hairlineBorder = Color(0xFFE1E6EC);
  static const hairlineSubtle = Color(0x14121317);

  // Light ink ladder
  static const primaryInk = Color(0xFF121317);
  static const secondaryInk = Color(0xFF45474D);
  static const mutedInk = Color(0xFF6A6A71);

  // Obsidian pill button fills
  static const primaryButton = Color(0xFF121317);
  static const primaryButtonHover = Color(0xFF2F3034);
  static const tonalButton = Color(0xFFEFF2F7);
  static const tonalButtonHover = Color(0xFFE6EAF0);

  // Inverse dark surface ladder (hero app bezel, dark video stage, bottom spotlight card)
  static const inverseSurface = Color(0xFF121317);
  static const inverseCard = Color(0xFF18191D);
  static const inverseCardHover = Color(0xFF212226);
  static const inverseOutline = Color(0x1FE6EAF0);
  static const inverseInk = Color(0xFFF8F9FC);
  static const inverseMutedInk = Color(0xFFB2BBC5);
  static const videoCanvas = Color(0xFF101012);

  // Elemental teal-cyan accent ramp (remapped from antigravity.google blue)
  static const accentDeep = Color(0xFF0F766E);
  static const accentPrimary = Color(0xFF0D9488);
  static const accentBright = Color(0xFF14B8A6);
  static const accentCyan = Color(0xFF38BDF8);
  static const accentTint = Color(0xFFEAF7F5);
  static const accentBorder = Color(0xFFBEE7E2);

  // Width caps & radii
  static const maxContentWidth = 1160.0;
  static const maxHeroTextWidth = 860.0;
  static const cardRadius = 24.0;
  static const videoRadius = 16.0;
  static const pillRadius = 999.0;

  static final heroWindowShadow = [
    BoxShadow(
      color: const Color(0xFF121317).withValues(alpha: 0.16),
      blurRadius: 54,
      spreadRadius: -8,
      offset: const Offset(0, 26),
    ),
    BoxShadow(
      color: const Color(0xFF121317).withValues(alpha: 0.08),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  static bool isMobile(BuildContext context) => MediaQuery.sizeOf(context).width < 600;
  static bool isCompactHeader(BuildContext context) => MediaQuery.sizeOf(context).width < 900;
  static bool isCompact(BuildContext context) => MediaQuery.sizeOf(context).width < 1040;

  static double horizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < 600) {
      return 20;
    }
    if (width < 900) {
      return 28;
    }
    return 40;
  }
}

/// Replicates CSS `text-wrap: balance` deterministically in Flutter so display
/// headlines and feature titles wrap evenly without single-word orphans.
class ElementalBalancedHeading extends StatelessWidget {
  const ElementalBalancedHeading(
    this.text, {
    super.key,
    required this.style,
    this.textAlign = TextAlign.start,
  });

  final String text;
  final TextStyle style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        if (!maxWidth.isFinite || maxWidth <= 0) {
          return Text(text, style: style, textAlign: textAlign);
        }

        int lineCountFor(double width) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textAlign: textAlign,
            textDirection: textDirection,
            textScaler: textScaler,
          )..layout(maxWidth: width);
          return painter.computeLineMetrics().length;
        }

        final naturalLines = lineCountFor(maxWidth);
        if (naturalLines <= 1) {
          return Text(text, style: style, textAlign: textAlign);
        }

        var low = maxWidth * 0.45;
        var high = maxWidth;
        for (var i = 0; i < 12; i++) {
          final mid = (low + high) / 2;
          if (lineCountFor(mid) <= naturalLines) {
            high = mid;
          } else {
            low = mid;
          }
        }

        final alignment = switch (textAlign) {
          TextAlign.center => Alignment.center,
          TextAlign.right || TextAlign.end => Alignment.centerRight,
          _ => Alignment.centerLeft,
        };

        return Align(
          alignment: alignment,
          widthFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: high.ceilToDouble() + 2),
            child: Text(
              text,
              style: style,
              textAlign: textAlign,
            ),
          ),
        );
      },
    );
  }
}
