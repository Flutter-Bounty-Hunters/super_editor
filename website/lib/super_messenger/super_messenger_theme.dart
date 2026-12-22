import "package:material_ui/material_ui.dart";

/// Visual tokens for the Super Messenger showcase webpage.
///
/// Mirrors the clean, airy Apple product marketing aesthetic: pure white `#FFFFFF`
/// canvas, `#F5F5F7` bento surfaces, `#1D1D1F` tight-tracked display typography,
/// subtle `#E5E5EA` hairlines, vibrant electric-blue `#0071E3` primary actions,
/// and a deep `#161617` contrast spotlight section near the bottom.
abstract final class SuperMessengerTheme {
  // --- Surface ladder ---
  static const canvas = Color(0xFFFFFFFF);
  static const surfaceBento = Color(0xFFF5F5F7);
  static const surfaceElevated = Color(0xFFFFFFFF);
  static const surfaceBlueTint = Color(0xFFEFF6FF);
  static const surfaceGreenTint = Color(0xFFECFDF3);
  static const surfaceDark = Color(0xFF161617);
  static const surfaceDarkCard = Color(0xFF222224);
  static const videoCanvas = Color(0xFFFFFFFF);

  // --- Ink ladder ---
  static const inkStrong = Color(0xFF1D1D1F);
  static const ink = Color(0xFF2C2C2E);
  static const inkMuted = Color(0xFF6E6E73);
  static const inkFaint = Color(0xFF86868B);
  static const inkOnDark = Color(0xFFF5F5F7);
  static const inkOnDarkMuted = Color(0xFFA1A1A6);

  // --- Accent ramp (Super Messenger Electric Blue + Fresh Emerald) ---
  static const accent = Color(0xFF0071E3);
  static const accentHover = Color(0xFF0062C4);
  static const accentBright = Color(0xFF0A84FF);
  static const accentSoft = Color(0xFFE8F3FF);
  static const accentInk = Color(0xFF0058B0);
  static const emerald = Color(0xFF24B453);
  static const emeraldSoft = Color(0xFFE8FAEE);

  // --- Hairlines ---
  static const hairline = Color(0xFFE5E5EA);
  static const hairlineStrong = Color(0xFFD2D2D7);
  static const darkHairline = Color(0xFF333336);

  // --- Radii & Layout Caps ---
  static const contentMaxWidth = 1140.0;
  static const narrowMaxWidth = 860.0;
  static const bentoRadius = 28.0;
  static const cardRadius = 22.0;
  static const frameRadius = 22.0;
  static const pillRadius = 999.0;

  // --- Elevation ---
  static const heroWindowShadows = <BoxShadow>[
    BoxShadow(
      color: Color(0x14000000),
      blurRadius: 48,
      spreadRadius: -8,
      offset: Offset(0, 22),
    ),
    BoxShadow(
      color: Color(0x0C000000),
      blurRadius: 14,
      offset: Offset(0, 4),
    ),
  ];

  static const phoneFrameShadows = <BoxShadow>[
    BoxShadow(
      color: Color(0x12000000),
      blurRadius: 30,
      spreadRadius: -6,
      offset: Offset(0, 14),
    ),
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  // --- Responsive Breakpoints ---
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

  static TextStyle sansStyle({
    double? fontSize,
    FontWeight? fontWeight,
    double? height,
    double? letterSpacing,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: "Aeonik",
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
    );
  }
}
