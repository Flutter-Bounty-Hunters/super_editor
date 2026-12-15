import "package:material_ui/material_ui.dart";

/// Design tokens for the Super Docs showcase webpage, mirroring the airy
/// Material Design 3 light surface ladder, cobalt tonal accents, hairline borders,
/// and spacious geometric typography of modern collaborative document workspaces.
abstract final class SuperDocsTheme {
  static const fontFamily = "Aeonik";

  // Light M3 surface ladder
  static const canvas = Color(0xFFFFFFFF);
  static const surfaceTint = Color(0xFFF8F9FA);
  static const surfaceBlueTint = Color(0xFFF0F4F9);
  static const surfaceCard = Color(0xFFFFFFFF);
  static const videoCanvas = Color(0xFFFFFFFF);
  static const videoStageFrame = Color(0xFFF0F4F9);

  // Hairlines & borders
  static const hairline = Color(0xFFE0E3E7);
  static const hairlineStrong = Color(0xFFDADCE0);

  // Typography ink ladder
  static const inkStrong = Color(0xFF1F1F1F);
  static const ink = Color(0xFF3C4043);
  static const inkMuted = Color(0xFF5F6368);
  static const inkFaint = Color(0xFF747775);

  // Super Docs Royal Cobalt accent ramp (WCAG AA compliant on white & tonal pills)
  static const accent = Color(0xFF1B6EF3);
  static const accentHover = Color(0xFF1557C0);
  static const accentDeep = Color(0xFF0B47B0);
  static const accentLightPlane = Color(0xFFA8C7FA);
  static const accentSurface = Color(0xFFE8F1FF);
  static const accentContainer = Color(0xFFD3E3FD);
  static const accentContainerInk = Color(0xFF041E49);

  // Radii & layout caps
  static const contentMaxWidth = 1140.0;
  static const narrowMaxWidth = 820.0;
  static const cardRadius = 20.0;
  static const frameRadius = 14.0;
  static const pillRadius = 999.0;

  // Responsive breakpoints
  static const mobileBreakpoint = 600.0;
  static const compactHeaderBreakpoint = 900.0;
  static const compactBreakpoint = 1040.0;

  static List<BoxShadow> get heroWindowShadows => [
        BoxShadow(
          color: const Color(0xFF0B2545).withValues(alpha: 0.08),
          blurRadius: 36,
          offset: const Offset(0, 18),
        ),
        BoxShadow(
          color: const Color(0xFF0B2545).withValues(alpha: 0.04),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get videoCardShadows => [
        BoxShadow(
          color: const Color(0xFF0B2545).withValues(alpha: 0.06),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
        BoxShadow(
          color: const Color(0xFF0B2545).withValues(alpha: 0.03),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];

  static bool isMobile(BuildContext context) => MediaQuery.sizeOf(context).width < mobileBreakpoint;

  static bool isCompactHeader(BuildContext context) => MediaQuery.sizeOf(context).width < compactHeaderBreakpoint;

  static bool isCompact(BuildContext context) => MediaQuery.sizeOf(context).width < compactBreakpoint;

  static double horizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < mobileBreakpoint) {
      return 20;
    }
    if (width < compactHeaderBreakpoint) {
      return 28;
    }
    return 40;
  }

  static TextStyle sansStyle({
    double? fontSize,
    FontWeight? fontWeight,
    double? height,
    double? letterSpacing,
    Color? color,
    TextDecoration? decoration,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? ink,
      decoration: decoration,
    );
  }
}
