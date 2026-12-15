import "package:material_ui/material_ui.dart";

/// Design tokens for the Feather showcase webpage, mirroring the crisp studio-gray
/// hero, pure white architectural canvas, hairline dividers, sharp tracked action
/// buttons, and deep ink-navy closing band of modern structured rich text editors,
/// re-tinted to Feather's luminous teal accent ramp.
abstract final class FeatherTheme {
  static const fontFamily = "Aeonik";

  // Light studio & architectural surface ladder
  static const canvas = Color(0xFFFFFFFF);
  static const heroStudio = Color(0xFFF4F5F5);
  static const navInset = Color(0xFFF0EFEA);
  static const surfaceRecessed = Color(0xFFF7F8FA);
  static const surfaceCard = Color(0xFFFFFFFF);
  static const videoCanvas = Color(0xFFFDFDFD);

  // Signature deep ink-navy closing band & dark chrome
  static const navy = Color(0xFF1D1E30);
  static const navyElevated = Color(0xFF26283E);
  static const navyDeep = Color(0xFF151626);
  static const laptopBezel = Color(0xFF111219);
  static const laptopRim = Color(0xFF6B6E7D);

  // Hairlines & borders
  static const headerBorder = Color(0xFFE2E0E0);
  static const hairline = Color(0xFFD9DCE1);
  static const hairlineLight = Color(0xFFE8EAEE);
  static const darkHairline = Color(0xFF343752);

  // Typography ink ladder
  static const inkStrong = Color(0xFF1D1E30);
  static const ink = Color(0xFF323131);
  static const inkMuted = Color(0xFF55596B);
  static const inkFaint = Color(0xFF73788C);
  static const inkOnDark = Color(0xFFFFFFFF);
  static const inkMutedOnDark = Color(0xFFB8BCD0);

  // Feather Teal accent ramp (10.1:1 navy-on-accent; 5.4:1 accentText-on-white)
  static const accent = Color(0xFF2DD4BF);
  static const accentHover = Color(0xFF14B8A6);
  static const accentText = Color(0xFF0F766E);
  static const accentDeep = Color(0xFF0D9488);
  static const accentSurface = Color(0xFFE6FAF7);
  static const accentBorder = Color(0xFF99F6E4);

  // Radii & layout caps
  static const contentMaxWidth = 1160.0;
  static const narrowMaxWidth = 840.0;
  static const actionRadius = 4.0;
  static const badgeRadius = 8.0;
  static const cardRadius = 10.0;
  static const frameRadius = 8.0;
  static const laptopRadius = 24.0;
  static const pillRadius = 999.0;

  // Responsive breakpoints
  static const mobileBreakpoint = 600.0;
  static const compactHeaderBreakpoint = 900.0;
  static const compactBreakpoint = 1040.0;

  static List<BoxShadow> get heroWindowShadows => [
        BoxShadow(
          color: navy.withValues(alpha: 0.14),
          blurRadius: 42,
          offset: const Offset(0, 18),
        ),
        BoxShadow(
          color: navy.withValues(alpha: 0.06),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get videoCardShadows => [
        BoxShadow(
          color: navy.withValues(alpha: 0.07),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
        BoxShadow(
          color: navy.withValues(alpha: 0.03),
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
