import "package:material_ui/material_ui.dart";

/// Complete visual token set for Google Docs Web (Material Design 3 Refresh +
/// 2024–2026 updates), programmatically pixel-sampled in
/// `doc/clone_spec/design_tokens.json`.
///
/// Google Docs Web is strictly light-themed (Help Center `answer/9955476`).
abstract final class DocsThemeData {

  // ---------------------------------------------------------------------------
  // Font families & fallbacks (works cleanly on macOS, Web, and headless tests)
  // ---------------------------------------------------------------------------
  static const uiFontFamily = "Roboto";
  static const uiFontFallback = <String>[
    "Apple Color Emoji",
    ".AppleSystemUIFont",
    "Inter",
    "Helvetica Neue",
    "Arial",
    "sans-serif",
  ];

  static const defaultDocumentFontFamily = "Arial";
  static const defaultDocumentFontFallback = <String>[
    "Apple Color Emoji",
    "Arimo",
    "Helvetica Neue",
    "Roboto",
    "sans-serif",
  ];

  static const monoFontFamily = "Roboto Mono";
  static const monoFontFallback = <String>[
    "Apple Color Emoji",
    "Menlo",
    "SF Mono",
    "Courier New",
    "monospace",
  ];

  static const availableDocumentFonts = <String>[
    "Arial",
    "Roboto",
    "Georgia",
    "Times New Roman",
    "Courier New",
    "Verdana",
    "Trebuchet MS",
    "Roboto Mono",
  ];

  // ---------------------------------------------------------------------------
  // Sampled Surfaces (`design_tokens.json`)
  // ---------------------------------------------------------------------------
  /// Cool M3 slate canvas surrounding paged sheets (`S01`).
  static const canvasPagedBackground = Color(0xFFFAFCFD);

  /// Pure white full-bleed canvas in Pageless mode (`S02`).
  static const canvasPagelessBackground = Color(0xFFFFFFFF);

  /// Top header bar backdrop in Paged mode (`S01`).
  static const headerPagedBackground = Color(0xFFFAFCFD);

  /// Top header bar backdrop in Pageless mode (`S02`).
  static const headerPagelessBackground = Color(0xFFFFFFFF);

  /// White paper sheet surface (`S01`).
  static const pageSheet = Color(0xFFFFFFFF);

  /// Main M3 rounded formatting toolbar container (`S02`).
  static const toolbarPillSurface = Color(0xFFF3F6FC);

  /// Slightly cooler M3 toolbar variant (`S01`).
  static const toolbarPillSurfaceAlt = Color(0xFFEDF2FA);

  /// Hovered toolbar button fill.
  static const toolbarButtonHover = Color(0xFFE1E7F0);

  /// Active/toggled toolbar button fill (`S05`).
  static const toolbarButtonSelected = Color(0xFFD3E3FD);

  /// Left Document Tabs & Outline sidebar background (`S03`).
  static const leftSidebarBackground = Color(0xFFFFFFFF);

  /// Active Document Tab pill fill (`S03`).
  static const activeTabPillFill = Color(0xFFD2E2FD);

  /// Hovered inactive Document Tab pill fill (`S03`).
  static const hoverTabPillFill = Color(0xFFECECED);

  /// Docked right Comments sidebar surface (`S05`).
  static const commentsSidebarBackground = Color(0xFFF0F4F9);

  /// Unselected right-margin comment card fill (`S01`, `S02`).
  static const commentCardInactive = Color(0xFFEDF2FA);

  /// Active elevated comment card fill (`C04`).
  static const commentCardActive = Color(0xFFFFFFFF);

  /// 'Assigned to you' banner inside comment cards (`S05`).
  static const commentAssignedBanner = Color(0xFFD3E3FD);

  /// Popover menus, Link dialog, `@` Search menu, floating bars (`S07`, `S08`).
  static const popoverSurface = Color(0xFFFFFFFF);

  /// Menu bar dropdown hover row (`S07`).
  static const menuRowHover = Color(0xFFE3E5E4);

  /// Inline `@` Search menu hover row (`S08`).
  static const atMenuRowHover = Color(0xFFF1F3F5);

  /// Blank-doc quick-insert pill chips (`S04`).
  static const quickInsertChipBg = Color(0xFFEFF4F8);

  /// Neutral inline Smart Chip pill fill (`S09`).
  static const smartChipPillBg = Color(0xFFE8EAED);

  /// Building Block table shaded title & header row fill (`S09`).
  static const tableBuildingBlockHeaderBg = Color(0xFFF1F3F4);

  /// Rounded Code Block container fill (`S11`).
  static const codeBlockSurface = Color(0xFFEEF1F2);

  /// Horizontal & vertical ruler track (`S02`).
  static const rulerSurface = Color(0xFFFFFFFF);

  /// Shaded ruler margin region (`S10`).
  static const rulerMarginShade = Color(0xFFE8EAED);

  // ---------------------------------------------------------------------------
  // Sampled Accents & Borders (`design_tokens.json`)
  // ---------------------------------------------------------------------------
  /// Google Docs folded-sheet brand icon blue (`S02`).
  static const docsBrandBlue = Color(0xFF2684FC);

  /// Signature M3 Share split-button container (`S02`).
  static const sharePillFill = Color(0xFFC2E7FF);

  /// Share split-button hover fill.
  static const sharePillHover = Color(0xFFB3DDFB);

  /// Dark navy icon/text ink inside Share pill (`S02`).
  static const sharePillInk = Color(0xFF002760);

  /// Primary Workspace blue (`S05`).
  static const primaryBlue = Color(0xFF1A73E8);

  /// Active tab indicator bar inside Comments sidebar (`S05`).
  static const activeTabIndicatorBlue = Color(0xFF1156CF);

  /// Suggesting mode active pill fill (`S05`).
  static const suggestingModePillBg = Color(0xFFD3E3FD);

  /// Filled blue `.MD` badge pill next to document title (`S06`).
  static const markdownBadgeBg = Color(0xFF1157CE);

  /// 2px focused text input outline in Link & Find popovers (`S12`).
  static const inputFocusBorderBlue = Color(0xFF004BE5);

  /// Ruler first-line / left / right indent markers (`S02`).
  static const rulerIndentBlue = Color(0xFF3D7DEE);

  /// 1px hairline border framing paged sheets (`S01`).
  static const pageSheetBorder = Color(0xFFD7D9DA);

  /// 1px vertical sidebar divider (`S03`).
  static const sidebarDivider = Color(0xFFD7D7D8);

  /// Bottom hairline under horizontal ruler (`S02`).
  static const rulerBottomDivider = Color(0xFFAFB1B0);

  /// Toolbar vertical group divider.
  static const toolbarDivider = Color(0xFFC7C7C7);

  /// Default crisp 1pt table cell gridline (`S06`).
  static const tableBorderDefault = Color(0xFFA6A6A6);

  /// Subtle gridline for Building Block smart-chip tables (`S09`).
  static const tableBorderSubtle = Color(0xFFD5D7DA);

  /// Translucent pale amber highlight for unselected comments (`S01`).
  static const commentHighlightInactive = Color(0xFFFFF0D1);

  /// High-contrast warm amber highlight for selected comment (`C04`).
  static const commentHighlightActive = Color(0xFFFFCA34);

  /// Google Docs Find match highlights (soft green passive & vivid green active).
  static const findMatchHighlight = Color(0xFFC6E7CE);
  static const findActiveMatchHighlight = Color(0xFF5BB974);

  /// Suggesting mode green insertion / strikethrough deletion ink (`S05`).
  static const suggestingGreen = Color(0xFF006F21);

  /// Live collaborator caret line and floating name flag (`S06`).
  static const collaboratorCaretRed = Color(0xFFC5221F);

  /// Non-printing characters (`¶`, `·`, breaks) and left-margin line numbers (`S16`).
  static const nonPrintingCharBlue = Color(0xFF1E49BA);

  /// Editor selection highlight (classic Google Docs light blue).
  static const selectionFill = Color(0xFFC9DAF8);

  /// Unfocused editor selection fill.
  static const unfocusedSelectionFill = Color(0xFFDDDDDD);

  // ---------------------------------------------------------------------------
  // Sampled Text Inks (`design_tokens.json`)
  // ---------------------------------------------------------------------------
  static const bodyTextPrimary = Color(0xFF000000);
  static const headingAccentBlue = Color(0xFF00468D);
  static const heading3Ink = Color(0xFF434343);
  static const subtitleInk = Color(0xFF666666);
  static const mutedDateInk = Color(0xFF838383);
  static const linkBlue = Color(0xFF1155CC);
  static const inlineCodeGreen = Color(0xFF19903F);
  static const chromeInk = Color(0xFF3A3D3B);
  static const chromeTitleInk = Color(0xFF1F1F1F);
  static const chromeMutedInk = Color(0xFF5F6368);
  static const activeTabLabelInk = Color(0xFF001338);

  // ---------------------------------------------------------------------------
  // Code Block Syntax Palette (`S11`)
  // ---------------------------------------------------------------------------
  static const codeKeywordBlue = Color(0xFF1C58BC);
  static const codeCommentMagenta = Color(0xFF871B4A);
  static const codeNumberRed = Color(0xFF810B41);
  static const codeStringGreen = Color(0xFF137333);
  static const codeIdentifierDark = Color(0xFF222737);

  // ---------------------------------------------------------------------------
  // Sampled Dropdown Status Chip Palettes (`S09`)
  // ---------------------------------------------------------------------------
  static const dropdownColorPresets = <DropdownChipColorPreset>[
    DropdownChipColorPreset(id: "gray", label: "Gray", background: Color(0xFFE6E6E6), ink: Color(0xFF313131)),
    DropdownChipColorPreset(id: "peach", label: "Orange", background: Color(0xFFFFC8AA), ink: Color(0xFF642200)),
    DropdownChipColorPreset(id: "yellow", label: "Yellow", background: Color(0xFFFFE59F), ink: Color(0xFF372813)),
    DropdownChipColorPreset(id: "blue", label: "Blue", background: Color(0xFFBEE1F6), ink: Color(0xFF0641A3)),
    DropdownChipColorPreset(id: "green", label: "Green", background: Color(0xFFD4EDBB), ink: Color(0xFF006A43)),
    DropdownChipColorPreset(id: "red", label: "Red", background: Color(0xFFFECFC8), ink: Color(0xFFAB0000)),
  ];

  // ---------------------------------------------------------------------------
  // Official 8×10 Text & Highlight Color Swatch Grid (`design_tokens.json`)
  // ---------------------------------------------------------------------------
  static const standardColorPalette = <List<Color>>[
    [
      Color(0xFF000000), Color(0xFF434343), Color(0xFF666666), Color(0xFF999999), Color(0xFFB7B7B7),
      Color(0xFFCCCCCC), Color(0xFFD9D9D9), Color(0xFFEFEFEF), Color(0xFFF3F3F3), Color(0xFFFFFFFF),
    ],
    [
      Color(0xFF980000), Color(0xFFFF0000), Color(0xFFFF9900), Color(0xFFFFFF00), Color(0xFF00FF00),
      Color(0xFF00FFFF), Color(0xFF4A86E8), Color(0xFF0000FF), Color(0xFF9900FF), Color(0xFFFF00FF),
    ],
    [
      Color(0xFFE6B8AF), Color(0xFFF4CCCC), Color(0xFFFCE5CD), Color(0xFFFFF2CC), Color(0xFFD9EAD3),
      Color(0xFFD0E0E3), Color(0xFFC9DAF8), Color(0xFFCFE2F3), Color(0xFFD9D2E9), Color(0xFFEAD1DC),
    ],
    [
      Color(0xFFDD7E6B), Color(0xFFEA9999), Color(0xFFF9CB9C), Color(0xFFFFE599), Color(0xFFB6D7A8),
      Color(0xFFA2C4C9), Color(0xFFA4C2F4), Color(0xFF9FC5E8), Color(0xFFB4A7D6), Color(0xFFD5A6BD),
    ],
    [
      Color(0xFFCC4125), Color(0xFFE06666), Color(0xFFF6B26B), Color(0xFFFFD966), Color(0xFF93C47D),
      Color(0xFF76A5AF), Color(0xFF6D9EEB), Color(0xFF6FA8DC), Color(0xFF8E7CC3), Color(0xFFC27BA0),
    ],
    [
      Color(0xFFA61C00), Color(0xFFCC0000), Color(0xFFE69138), Color(0xFFF1C232), Color(0xFF6AA84F),
      Color(0xFF45818E), Color(0xFF3C78D8), Color(0xFF3D85C6), Color(0xFF674EA7), Color(0xFFA64D79),
    ],
    [
      Color(0xFF85200C), Color(0xFF990000), Color(0xFFB45F06), Color(0xFFBF9000), Color(0xFF38761D),
      Color(0xFF134F5C), Color(0xFF1155CC), Color(0xFF0B5394), Color(0xFF351C75), Color(0xFF741B47),
    ],
    [
      Color(0xFF5B0F00), Color(0xFF660000), Color(0xFF783F04), Color(0xFF7F6000), Color(0xFF274E13),
      Color(0xFF0C343D), Color(0xFF1C4587), Color(0xFF073763), Color(0xFF20124D), Color(0xFF4C1130),
    ],
  ];

  // ---------------------------------------------------------------------------
  // Layout Geometry & Radii (`design_tokens.json`)
  // ---------------------------------------------------------------------------
  static const double headerBarHeight = 64;
  static const double toolbarPillHeight = 40;
  static const double toolbarPillHorizontalMargin = 16;
  static const double toolbarPillRadius = 24;
  static const double toolbarButtonSize = 28;
  static const double toolbarButtonRadius = 4;
  static const double sharePillHeight = 40;
  static const double sharePillRadius = 20;
  static const double rulerHeight = 22;
  static const double rulerThickness = 22;
  static const double pixelsPerInch = 96;
  static const double leftSidebarWidth = 248;
  static const double leftTabPillHeight = 34;
  static const double leftTabPillRadius = 17;
  static const double rightSidebarWidth = 300;
  static const double marginCommentCardWidth = 268;
  static const double marginCommentCardRadius = 12;
  static const double commentCardRadius = 12;
  static const double popoverRadius = 8;
  static const double smartChipRadius = 10;
  static const double dropdownChipRadius = 6;
  static const double codeBlockRadius = 8;
  static const double coverImageRadius = 16;
  static const double coverImageHeight = 220;

  // US Letter page geometry at 96dpi (`8.5" × 11"`, `1"` margins)
  static const double pageLetterWidth = 816;
  static const double pageLetterHeight = 1056;
  static const double usLetterWidth = 816;
  static const double usLetterHeight = 1056;
  static const double defaultPageMargin = 96;
  static const double pagedContentWidth = 624;
  static const double pageGap = 16;

  // Pageless readable text widths (`View > Text width`)
  static const double pagelessNarrowWidth = 624;
  static const double pagelessMediumWidth = 768;
  static const double pagelessWideWidth = 960;

  // ---------------------------------------------------------------------------
  // Google Docs Typography Scale (pt -> logical px at 96dpi: pt * 4 / 3)
  // ---------------------------------------------------------------------------
  static const titleFontSize = 34.7; // 26 pt
  static const subtitleFontSize = 20.0; // 15 pt
  static const h1FontSize = 26.7; // 20 pt
  static const h2FontSize = 21.3; // 16 pt
  static const h3FontSize = 18.7; // 14 pt
  static const h4FontSize = 16.0; // 12 pt
  static const h5FontSize = 14.7; // 11 pt
  static const h6FontSize = 14.7; // 11 pt italic
  static const normalFontSize = 14.7; // 11 pt
  static const defaultLineHeight = 1.15;

  /// Converts a point size (e.g., `11`) to logical pixels at 96dpi (`14.67`).
  static double ptToPx(double pt) => pt * (4.0 / 3.0);

  /// Converts logical pixels back to rounded points for toolbar display.
  static int pxToPt(double px) => (px * (3.0 / 4.0)).round();

  static TextStyle uiTextStyle({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w400,
    Color color = chromeTitleInk,
    double? height,
    FontStyle fontStyle = FontStyle.normal,
  }) {
    return TextStyle(
      fontFamily: uiFontFamily,
      fontFamilyFallback: uiFontFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      fontStyle: fontStyle,
    );
  }
}

@immutable
class DropdownChipColorPreset {
  const DropdownChipColorPreset({
    required this.id,
    required this.label,
    required this.background,
    required this.ink,
  });

  final String id;
  final String label;
  final Color background;
  final Color ink;
}
