import "package:material_ui/material_ui.dart";

/// Design tokens and responsive breakpoints for the Spindle (`/spindle`) showcase page.
///
/// Mirrors the light-canvas, warm-cream band, and deep jewel-tone closing rhythm of
/// modern team-messaging marketing sites, re-tinted to Spindle's Deep Indigo identity.
abstract final class SpindleTheme {
  static const fontFamily = "Aeonik";

  // Surfaces
  static const canvas = Color(0xFFFFFFFF);
  static const surfaceWarm = Color(0xFFF4EFE6);
  static const surfaceTint = Color(0xFFF3F2FF);
  static const surfaceSubtle = Color(0xFFF7F7FA);
  static const videoCanvas = Color(0xFFFFFFFF);

  // Brand Deep Indigo (anchor band & logo base)
  static const brandDeep = Color(0xFF1F1B54);
  static const brandDeepElevated = Color(0xFF2B266D);
  static const brandDeepBorder = Color(0x33FFFFFF);

  // Primary Action Ramp (Royal Indigo)
  static const accent = Color(0xFF4F46E5);
  static const accentHover = Color(0xFF4338CA);
  static const accentDark = Color(0xFF3730A3);
  static const accentSoft = Color(0xFFE9E7FF);
  static const accentBorder = Color(0xFFC7C4FF);

  // Supporting UI accents matching the live Spindle workspace
  static const emerald = Color(0xFF007A5A);
  static const emeraldBright = Color(0xFF2EE6A6);
  static const emeraldSoft = Color(0xFFE6F6F1);
  static const linkBlue = Color(0xFF1264A3);

  // Text Ink Ladder
  static const inkPrimary = Color(0xFF1D1C1D);
  static const inkSecondary = Color(0xFF454245);
  static const inkMuted = Color(0xFF69686B);
  static const inkOnDark = Color(0xFFFFFFFF);
  static const inkOnDarkMuted = Color(0xFFD5D4F2);

  // Borders & Dividers
  static const border = Color(0xFFE5E5E8);
  static const borderWarm = Color(0xFFE4DDD1);
  static const borderStrong = Color(0xFFD0CFD6);

  // Radii
  static const buttonRadius = 6.0;
  static const pillRadius = 999.0;
  static const cardRadius = 12.0;
  static const frameRadius = 12.0;
  static const heroWindowRadius = 12.0;

  // Layout caps
  static const maxContentWidth = 1160.0;
  static const maxHeroWindowWidth = 1080.0;
  static const maxProseWidth = 680.0;

  // Shadows
  static const cardShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x0D1F1B54),
      blurRadius: 20,
      offset: Offset(0, 6),
    ),
    BoxShadow(
      color: Color(0x08000000),
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
  ];

  static const heroWindowShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x1F1F1B54),
      blurRadius: 48,
      spreadRadius: -4,
      offset: Offset(0, 22),
    ),
    BoxShadow(
      color: Color(0x12000000),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];

  static const videoStageShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x121F1B54),
      blurRadius: 28,
      spreadRadius: -4,
      offset: Offset(0, 12),
    ),
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
  ];

  // Responsive Breakpoints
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
