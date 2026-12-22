import "package:material_ui/material_ui.dart";

/// Pixel-sampled Antigravity Dark design tokens from `doc/clone_spec/design_tokens.json`
/// (Google Antigravity App v2.41.1, December 2026).
abstract final class AntigravityColors {
  // Surfaces
  static const canvasPrimary = Color(0xFF070708);
  static const sidebarAndTitlebar = Color(0xFF111114);
  static const sidebarActiveRow = Color(0xFF1F1F24);
  static const sidebarHoverRow = Color(0xFF18181D);
  static const composerOuterDock = Color(0xFF0A0A0C);
  static const composerSurface = Color(0xFF15151A);
  static const elevatedCard = Color(0xFF131317);
  static const codeBlockBg = Color(0xFF121214);
  static const activeTabPill = Color(0xFF1F1F22);
  static const popoverHoverRow = Color(0xFF252528);

  // Accents & Borders
  static const primaryBlue = Color(0xFF4280F5);
  static const primaryBlueHover = Color(0xFF518DF8);
  static const calloutNoteBar = Color(0xFF1F6FEB);
  static const calloutTipBar = Color(0xFF3FB950);
  static const calloutWarningBar = Color(0xFFD29922);
  static const calloutImportantBar = Color(0xFFA371F7);
  static const selectionHighlightBg = Color(0xFF112242);
  static const inlineCommentHighlightBg = Color(0xFF0F1D34);
  static const hairlineBorder = Color(0xFF25252B);
  static const workspaceCardBorder = Color(0xFF1C1C20);
  static const cardBorder = Color(0xFF202026);
  static const dividerSubtle = Color(0xFF18181D);

  // Diff & Syntax
  static const diffAddedBg = Color(0xFF232A16);
  static const diffRemovedBg = Color(0xFF31181B);
  static const diffAddedText = Color(0xFFA6E22E);
  static const diffRemovedText = Color(0xFFFF6B6B);
  static const diffStatAdd = Color(0xFF61954D);
  static const diffStatRemove = Color(0xFFD85353);
  static const syntaxKeyword = Color(0xFF66D9EF);
  static const syntaxString = Color(0xFFA6E22E);
  static const syntaxFunction = Color(0xFFE6DB74);
  static const syntaxNumber = Color(0xFFAE81FF);
  static const syntaxKey = Color(0xFFF92672);

  // Text Hierarchy
  static const textPrimary = Color(0xFFFFFFFF);
  static const textBody = Color(0xFFEAEAEF);
  static const textSecondary = Color(0xFFBCBDC6);
  static const textMuted = Color(0xFF8A8B92);
  static const inlineCode = Color(0xFFD2D5DF);
  static const linkBlue = Color(0xFF7BBAEE);
  static const fileBadgeJs = Color(0xFFF0C643);
  static const fileBadgeMd = Color(0xFF6098EC);
  static const fileBadgeJson = Color(0xFFE6B450);
  static const fileBadgeDart = Color(0xFF40C4FF);
}

abstract final class AntigravityTypography {
  static const sansFamily = "OpenSans";
  static const monoFamily = "FiraMono";

  static const baseBodySize = 13.5;
  static const bodyLineHeight = 1.55;
  static const composerFontSize = 13.5;
  static const artifactH1Size = 22.0;
  static const artifactH2Size = 17.5;
  static const artifactH3Size = 15.0;
  static const codeFontSize = 12.0;
  static const sidebarItemSize = 13.0;
  static const metadataSize = 12.0;
}

abstract final class AntigravityLayout {
  static const leftSidebarWidth = 257.0;
  static const topBarHeight = 40.0;
  static const sidePanelTabBarHeight = 40.0;
  static const conversationSplitFlex = 638;
  static const sidePanelSplitFlex = 1016;
  static const overviewPanelWidth = 248.0;
  static const artifactOutlineRailWidth = 216.0;
  static const conversationMaxWidth = 760.0;
  static const artifactColumnMaxWidth = 820.0;
  static const workspaceCardRadius = 12.0;
  static const composerRadius = 12.0;
  static const cardRadius = 12.0;
  static const popoverRadius = 12.0;
  static const userBubbleRadius = 14.0;
}

ThemeData buildAntigravityThemeData() {
  const colorScheme = ColorScheme.dark(
    primary: AntigravityColors.primaryBlue,
    onPrimary: AntigravityColors.textPrimary,
    secondary: AntigravityColors.inlineCode,
    onSecondary: AntigravityColors.canvasPrimary,
    surface: AntigravityColors.canvasPrimary,
    onSurface: AntigravityColors.textBody,
    outline: AntigravityColors.hairlineBorder,
  );

  return ThemeData(
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AntigravityColors.sidebarAndTitlebar,
    canvasColor: AntigravityColors.canvasPrimary,
    cardColor: AntigravityColors.elevatedCard,
    dividerColor: AntigravityColors.dividerSubtle,
    fontFamily: AntigravityTypography.sansFamily,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AntigravityColors.textPrimary,
      selectionColor: AntigravityColors.selectionHighlightBg,
      selectionHandleColor: AntigravityColors.primaryBlue,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(const Color(0xFF2B2B31)),
      thickness: WidgetStateProperty.all(6.0),
      radius: const Radius.circular(3.0),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: AntigravityColors.elevatedCard,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AntigravityColors.hairlineBorder),
      ),
      textStyle: const TextStyle(
        color: AntigravityColors.textBody,
        fontSize: 12,
        fontFamily: AntigravityTypography.sansFamily,
      ),
    ),
  );
}
