import "package:material_ui/material_ui.dart";

/// Visual design system for the Amber showcase webpage (`/amber`).
///
/// Faithfully mirrors the sleek, restrained dark-mode architectural palette of
/// obsidian.md (`#0F0F0F` canvas, `#1F1F1F` hairline-ringed cards, `#262626`
/// dividers, crisp white/silver ink ladder) with its accent ramp re-tinted to
/// luminous Baltic amber.
abstract final class AmberTheme {
  // Core dark surface ladder (matched 1:1 to obsidian.md's neutral scale)
  static const canvas = Color(0xFF0F0F0F); // bg-primary: rgb(15 15 15)
  static const surface = Color(0xFF1F1F1F); // bg-secondary: rgb(31 31 31)
  static const surfaceHover = Color(0xFF262626); // elevated hover surface
  static const videoStage = Color(0xFF151515); // recessed video container backdrop
  static const videoCanvas = Color(0xFF1C1C1C); // matches recorded MP4 editor background

  // Borders, rings & neutral buttons
  static const hairlineBorder = Color(0xFF262626); // border-gray-800
  static const subtleBorder = Color(0xFF303030);
  static const cardRing = Color(0x14FFFFFF); // ring-1 ring-inset ring-white/8
  static const cardRingHover = Color(0x28FFFFFF); // brighter hover rim
  static const windowRing = Color(0x2EFFFFFF); // ring-1 ring-white/18 on hero window
  static const neutralButton = Color(0xFF404040); // bg-gray-700
  static const neutralButtonHover = Color(0xFF525252); // bg-gray-600

  // Ink ladder (matched 1:1 to obsidian.md's text-normal / text-muted / text-faint)
  static const brightInk = Color(0xFFFFFFFF);
  static const headingInk = Color(0xFFEEEEEE);
  static const bodyInk = Color(0xFFE5E5E5); // text-normal: rgb(229 229 229)
  static const mutedInk = Color(0xFFBCBCBC); // text-muted: rgb(188 188 188)
  static const faintInk = Color(0xFFA3A3A3); // text-faint: rgb(163 163 163)

  // Amber hue accent ramp (replaces violet #7C3AED / #8B5CF6 / #A78BFA / #C4B5FD)
  static const accentButton = Color(0xFFB45309); // rich amber-700 (WCAG AA 5.0:1 w/ white)
  static const accentButtonHover = Color(0xFFD97706); // amber-600 hover
  static const accentText = Color(0xFFFBBF24); // amber-400 links & icons (11.6:1 on #0F0F0F)
  static const accentTextHover = Color(0xFFFCD34D); // amber-300 hover
  static const accentSubtleFill = Color(0x1AF59E0B); // subtle warm tint for active tags

  // Gemstone facet palette (used by AmberLogoMark & matching amber_favicon.svg)
  static const accent = Color(0xFFD97706);
  static const accentDark = Color(0xFFB45309);
  static const accentDeep = Color(0xFF92400E);
  static const accentGlow = Color(0xFFF59E0B);
  static const accentHighlight = Color(0xFFFDE68A);

  // Typography & width caps
  static const fontFamily = "Aeonik";
  static const maxContentWidth = 1180.0;
  static const maxHeroTextWidth = 680.0;

  // Radii (sharper obsidian.md geometry)
  static const radiusButton = 8.0; // rounded-lg
  static const radiusCard = 12.0; // rounded-xl
  static const radiusWindow = 12.0; // rounded-xl

  // Deep dark elevation shadows
  static const heroWindowShadow = [
    BoxShadow(
      color: Color(0x88000000),
      blurRadius: 64,
      offset: Offset(0, 28),
      spreadRadius: -8,
    ),
    BoxShadow(
      color: Color(0x20F59E0B),
      blurRadius: 90,
      offset: Offset(0, 12),
      spreadRadius: -24,
    ),
  ];

  static const logoTileShadow = [
    BoxShadow(
      color: Color(0x80000000),
      blurRadius: 48,
      offset: Offset(0, 22),
      spreadRadius: -6,
    ),
    BoxShadow(
      color: Color(0x1AF59E0B),
      blurRadius: 64,
      offset: Offset(0, 8),
      spreadRadius: -16,
    ),
  ];

  static const videoFrameShadow = [
    BoxShadow(
      color: Color(0x55000000),
      blurRadius: 24,
      offset: Offset(0, 10),
      spreadRadius: -6,
    ),
  ];

  static const eyebrow = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.1,
    color: accentText,
  );

  // Responsive breakpoint helpers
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

  static TextStyle displayTitle(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final size = width < 600
        ? 44.0
        : width < 900
            ? 54.0
            : 62.0;
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: FontWeight.w600,
      height: 1.04,
      letterSpacing: -1.4,
      color: brightInk,
    );
  }

  static TextStyle sectionTitle(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final size = width < 600
        ? 34.0
        : width < 900
            ? 44.0
            : 54.0;
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: FontWeight.w600,
      height: 1.08,
      letterSpacing: -1.1,
      color: headingInk,
    );
  }

  static TextStyle chapterTitle(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final size = width < 600 ? 28.0 : 36.0;
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: FontWeight.w600,
      height: 1.12,
      letterSpacing: -0.7,
      color: headingInk,
    );
  }

  static TextStyle featureTitle(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final size = width < 600 ? 20.0 : 22.0;
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: FontWeight.w600,
      height: 1.24,
      letterSpacing: -0.35,
      color: headingInk,
    );
  }

  static TextStyle body(BuildContext context, {double? fontSize, Color? color}) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: fontSize ?? (isMobile(context) ? 15.5 : 16.5),
      fontWeight: FontWeight.w400,
      height: 1.55,
      color: color ?? mutedInk,
    );
  }
}
