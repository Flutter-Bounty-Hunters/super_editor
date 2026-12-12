import "package:material_ui/material_ui.dart";

/// Design tokens for the Elephant showcase page, inspired by the calm,
/// editorial light-mode minimalism of classic Markdown note-taking websites.
abstract final class ElephantTheme {
  // Core canvas & surface colors
  static const canvas = Color(0xFFFFFFFF);
  static const subtleSurface = Color(0xFFF7F8FA);
  static const cardBorder = Color(0xFFE6E8EC);
  static const divider = Color(0xFFECEEF1);

  // Signature coral-red brand accent (matches the caret & accents in the demos)
  static const accent = Color(0xFFDD4C4F);
  static const accentDark = Color(0xFFC43B3E);
  static const accentSoft = Color(0xFFFDF0F0);
  static const accentBorder = Color(0xFFF6CACA);

  // Editorial typography ink colors
  static const headingInk = Color(0xFF262626);
  static const bodyInk = Color(0xFF4A4A4A);
  static const secondaryInk = Color(0xFF767B84);
  static const mutedInk = Color(0xFF9EA4AE);

  // Signature pastel backdrop palette for alternating feature sections
  static const pastelBlue = Color(0xFFDEF0FF);
  static const pastelBlueAccent = Color(0xFF5BA4F5);

  static const pastelLavender = Color(0xFFEDE5FD);
  static const pastelLavenderAccent = Color(0xFF9673F0);

  static const pastelMint = Color(0xFFDDF5E8);
  static const pastelMintAccent = Color(0xFF43B581);

  static const pastelButter = Color(0xFFFEF3CE);
  static const pastelButterAccent = Color(0xFFE3AC2B);

  static const pastelBlush = Color(0xFFFCE8E8);
  static const pastelBlushAccent = Color(0xFFDD4C4F);

  // Layout constraints
  static const double maxPageWidth = 1120;
  static const double maxEditorialWidth = 760;

  static const videoCardShadow = [
    BoxShadow(
      color: Color(0x12101828),
      blurRadius: 36,
      offset: Offset(0, 16),
      spreadRadius: -4,
    ),
    BoxShadow(
      color: Color(0x0A101828),
      blurRadius: 10,
      offset: Offset(0, 4),
    ),
  ];

  static const heroWindowShadow = [
    BoxShadow(
      color: Color(0x18101828),
      blurRadius: 56,
      offset: Offset(0, 24),
      spreadRadius: -8,
    ),
    BoxShadow(
      color: Color(0x0D101828),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  static const subtleCardShadow = [
    BoxShadow(
      color: Color(0x0A101828),
      blurRadius: 20,
      offset: Offset(0, 8),
      spreadRadius: -4,
    ),
  ];

  // Responsive breakpoints
  static bool isCompactHeader(BuildContext context) {
    return MediaQuery.sizeOf(context).width < 980;
  }

  static bool isCompact(BuildContext context) {
    return MediaQuery.sizeOf(context).width < 880;
  }

  static bool isMobile(BuildContext context) {
    return MediaQuery.sizeOf(context).width < 600;
  }

  static double horizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < 600) {
      return 20;
    }
    if (width < 960) {
      return 32;
    }
    return 40;
  }
}
