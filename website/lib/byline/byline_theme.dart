import "package:material_ui/material_ui.dart";

/// Print-editorial design tokens for the Byline showcase page.
///
/// Mirrors the warm newsprint cream (`#F7F4ED`), high-contrast ink (`#242424`),
/// sharp broadsheet rules, oversized regular-weight book serif headlines, and
/// binary pill/architectural shape language of a flagship independent publishing site.
abstract final class BylineTheme {
  // Surfaces
  static const canvas = Color(0xFFF7F4ED);
  static const canvasBand = Color(0xFFF0ECE2);
  static const surfaceWhite = Color(0xFFFFFFFF);
  static const videoCanvas = Color(0xFFFDFDFD);
  static const videoCanvasDark = Color(0xFF171717);
  static const darkBand = Color(0xFF191919);
  static const darkCard = Color(0xFF222222);

  // Ink ladder (14.1:1 AAA primary contrast on #F7F4ED)
  static const ink = Color(0xFF242424);
  static const inkStrong = Color(0xFF191919);
  static const inkPure = Color(0xFF000000);
  static const inkHover = Color(0xFF080808);
  static const inkMuted = Color(0xFF6B6B6B);
  static const inkFaint = Color(0xFF8C8982);
  static const darkBandInk = Color(0xFFF7F4ED);
  static const darkBandMuted = Color(0xFFB5B2AA);

  // Rules & borders
  static const rule = Color(0xFF242424);
  static const hairline = Color(0xFFE3DED2);
  static const hairlineStrong = Color(0xFFCEC8BA);
  static const darkHairline = Color(0xFF333333);

  // Restrained editorial green accent (unified with the live editor demos)
  static const accent = Color(0xFF1A8917);
  static const accentHover = Color(0xFF156D12);
  static const accentSoft = Color(0xFFE9F4E8);
  static const accentRule = Color(0xFF2E9E2B);

  // Typography
  static const serifFontFamily = "Georgia";
  static const serifFallback = ["Charter", "Times New Roman", "serif"];
  static const sansFontFamily = "Aeonik";

  // Layout width caps
  static const maxContentWidth = 1192.0;
  static const maxReadingWidth = 760.0;

  // Radii (binary broadsheet language: full pills for CTAs, crisp 2–6px for frames)
  static const frameRadius = 4.0;
  static const cardRadius = 4.0;
  static const pillRadius = 999.0;

  static List<BoxShadow> get printElevation => const [
        BoxShadow(
          color: Color(0x14000000),
          blurRadius: 24,
          offset: Offset(0, 10),
        ),
        BoxShadow(
          color: Color(0x0A000000),
          blurRadius: 4,
          offset: Offset(0, 2),
        ),
      ];

  // Responsive breakpoints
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

  static TextStyle serifStyle({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.08,
    double letterSpacing = -0.8,
    Color color = ink,
  }) {
    return TextStyle(
      fontFamily: serifFontFamily,
      fontFamilyFallback: serifFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  static TextStyle sansStyle({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.5,
    double letterSpacing = 0,
    Color color = ink,
  }) {
    return TextStyle(
      fontFamily: sansFontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }
}
