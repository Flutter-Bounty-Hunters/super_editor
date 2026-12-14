import "package:material_ui/material_ui.dart";

/// Complete visual token set for Medium Web Story Editor (M2, November 2026),
/// programmatically pixel-sampled in `doc/clone_spec/design_tokens.json`.
@immutable
class MediumThemeData {
  static const wordmarkFontFamily = "Georgia";
  static const wordmarkFontFallback = <String>[
    "Charter",
    "Playfair Display",
    "Times New Roman",
    "serif",
  ];

  static const serifFontFamily = "Charter";
  static const serifFontFallback = <String>[
    "Apple Color Emoji",
    "Georgia",
    "Source Serif 4",
    "Cambria",
    "Times New Roman",
    "serif",
  ];

  static const sansFontFamily = ".AppleSystemUIFont";
  static const sansFontFallback = <String>[
    "Apple Color Emoji",
    "Inter",
    "-apple-system",
    "Roboto",
    "Helvetica Neue",
    "Arial",
    "sans-serif",
  ];

  static const monoFontFamily = "Menlo";
  static const monoFontFallback = <String>[
    "SF Mono",
    "Monaco",
    "JetBrains Mono",
    "Courier New",
    "monospace",
  ];

  // Layout geometry (`design_tokens.json`)
  static const double headerHeight = 65;
  static const double headerMaxWidth = 1032;
  static const double headerHorizontalPadding = 20;
  static const double publishPillHeight = 25;
  static const double avatarDiameter = 32;

  static const double columnMaxWidth = 740;
  static const double columnTextWidth = 700;
  static const double imageOutsetMaxWidth = 1000;
  static const double plusButtonDiameter = 32;
  static const double floatingToolbarHeight = 44;
  static const double floatingToolbarRadius = 5;
  static const double floatingToolbarCaretSize = 8;
  static const double codeBlockRadius = 4;
  static const double linkEmbedCardHeight = 162;
  static const double linkEmbedThumbWidth = 160;
  static const double overflowMenuWidth = 248;

  // Typography scale (`design_tokens.json`)
  static const double kickerFontSize = 20;
  static const double titleFontSize = 42;
  static const double subtitleFontSize = 24;
  static const double headerFontSize = 32;
  static const double subheaderFontSize = 24;
  static const double bodyFontSize = 21;
  static const bodyLineHeight = 1.58;
  static const double pullQuoteFontSize = 30;
  static const double dropCapFontSize = 60;
  static const double codeBlockFontSize = 15;
  static const double inlineCodeFontSize = 16;
  static const double imageCaptionFontSize = 14;

  static const light = MediumThemeData(
    brightness: Brightness.light,
    canvasBackground: Color(0xFFFFFFFF),
    floatingToolbarTop: Color(0xFF30302E),
    floatingToolbarMid: Color(0xFF2A2A29),
    floatingToolbarBottom: Color(0xFF272726),
    codeBlockBackground: Color(0xFFF9F9F9),
    inlineCodeBackground: Color(0xFFF0F0F0),
    popoverSurface: Color(0xFFFFFFFF),
    publishInputBackground: Color(0xFFFAFAFA),
    publishGreen: Color(0xFF1A8917),
    publishGreenHover: Color(0xFF156D12),
    featuredImageGreen: Color(0xFF0F730D),
    publishCheckboxGreen: Color(0xFF10740E),
    toolbarActiveGreen: Color(0xFFB5E5A4),
    codeCaretGreen: Color(0xFF5AA45A),
    tkAmber: Color(0xFFE7AF0D),
    gutterHairline: Color(0xFFE6E6E6),
    toolbarDivider: Color(0xFF565655),
    codeBlockFocusBorder: Color(0xFF939393),
    codeBlockUnfocusedBorder: Color(0xFFE6E6E6),
    embedCardBorder: Color(0xFFF2F2F2),
    popoverBorder: Color(0xFFCDCECC),
    publishInputBorder: Color(0xFFD5D5D5),
    plusButtonStroke: Color(0xFF292929),
    selectionFill: Color(0x55B5D8FF),
    primaryInk: Color(0xFF292929),
    secondaryInk: Color(0xFF6B6B6B),
    headerIconGray: Color(0xFF757575),
    placeholderInk: Color(0xFFB3B3B1),
    codeLanguageLabel: Color(0xFF686868),
    toolbarIconEnabled: Color(0xFFFFFFFF),
    toolbarIconDisabled: Color(0xFF616160),
    syntaxKeyword: Color(0xFFC662B6),
    syntaxNumberAndMethod: Color(0xFF8172E2),
    syntaxBuiltin: Color(0xFF79999D),
    syntaxComment: Color(0xFF66AA66),
    syntaxString: Color(0xFF4078F2),
    blockquoteBar: Color(0xFF292929),
    popoverHoverFill: Color(0xFFF5F5F5),
    popoverShadow: Color(0x26000000),
  );

  static const dark = MediumThemeData(
    brightness: Brightness.dark,
    canvasBackground: Color(0xFF171717),
    floatingToolbarTop: Color(0xFF333331),
    floatingToolbarMid: Color(0xFF2C2C2A),
    floatingToolbarBottom: Color(0xFF262625),
    codeBlockBackground: Color(0xFF242424),
    inlineCodeBackground: Color(0xFF2E2E2E),
    popoverSurface: Color(0xFF242424),
    publishInputBackground: Color(0xFF202020),
    publishGreen: Color(0xFF1A8917),
    publishGreenHover: Color(0xFF22A31E),
    featuredImageGreen: Color(0xFF26A623),
    publishCheckboxGreen: Color(0xFF1A8917),
    toolbarActiveGreen: Color(0xFFB5E5A4),
    codeCaretGreen: Color(0xFF6CC46C),
    tkAmber: Color(0xFFE7AF0D),
    gutterHairline: Color(0xFF333333),
    toolbarDivider: Color(0xFF565655),
    codeBlockFocusBorder: Color(0xFF7A7A7A),
    codeBlockUnfocusedBorder: Color(0xFF333333),
    embedCardBorder: Color(0xFF2E2E2E),
    popoverBorder: Color(0xFF3A3A3A),
    publishInputBorder: Color(0xFF3D3D3D),
    plusButtonStroke: Color(0xFFD6D6D6),
    selectionFill: Color(0x553B7DD8),
    primaryInk: Color(0xFFD6D6D6),
    secondaryInk: Color(0xFF9E9E9E),
    headerIconGray: Color(0xFF9E9E9E),
    placeholderInk: Color(0xFF6E6E6E),
    codeLanguageLabel: Color(0xFFA3A3A3),
    toolbarIconEnabled: Color(0xFFFFFFFF),
    toolbarIconDisabled: Color(0xFF6B6B69),
    syntaxKeyword: Color(0xFFE08AD2),
    syntaxNumberAndMethod: Color(0xFFA79BF5),
    syntaxBuiltin: Color(0xFF95BDC2),
    syntaxComment: Color(0xFF83C783),
    syntaxString: Color(0xFF79A8FF),
    blockquoteBar: Color(0xFFD6D6D6),
    popoverHoverFill: Color(0xFF303030),
    popoverShadow: Color(0x66000000),
  );

  const MediumThemeData({
    required this.brightness,
    required this.canvasBackground,
    required this.floatingToolbarTop,
    required this.floatingToolbarMid,
    required this.floatingToolbarBottom,
    required this.codeBlockBackground,
    required this.inlineCodeBackground,
    required this.popoverSurface,
    required this.publishInputBackground,
    required this.publishGreen,
    required this.publishGreenHover,
    required this.featuredImageGreen,
    required this.publishCheckboxGreen,
    required this.toolbarActiveGreen,
    required this.codeCaretGreen,
    required this.tkAmber,
    required this.gutterHairline,
    required this.toolbarDivider,
    required this.codeBlockFocusBorder,
    required this.codeBlockUnfocusedBorder,
    required this.embedCardBorder,
    required this.popoverBorder,
    required this.publishInputBorder,
    required this.plusButtonStroke,
    required this.selectionFill,
    required this.primaryInk,
    required this.secondaryInk,
    required this.headerIconGray,
    required this.placeholderInk,
    required this.codeLanguageLabel,
    required this.toolbarIconEnabled,
    required this.toolbarIconDisabled,
    required this.syntaxKeyword,
    required this.syntaxNumberAndMethod,
    required this.syntaxBuiltin,
    required this.syntaxComment,
    required this.syntaxString,
    required this.blockquoteBar,
    required this.popoverHoverFill,
    required this.popoverShadow,
  });

  final Brightness brightness;
  final Color canvasBackground;
  final Color floatingToolbarTop;
  final Color floatingToolbarMid;
  final Color floatingToolbarBottom;
  final Color codeBlockBackground;
  final Color inlineCodeBackground;
  final Color popoverSurface;
  final Color publishInputBackground;
  final Color publishGreen;
  final Color publishGreenHover;
  final Color featuredImageGreen;
  final Color publishCheckboxGreen;
  final Color toolbarActiveGreen;
  final Color codeCaretGreen;
  final Color tkAmber;
  final Color gutterHairline;
  final Color toolbarDivider;
  final Color codeBlockFocusBorder;
  final Color codeBlockUnfocusedBorder;
  final Color embedCardBorder;
  final Color popoverBorder;
  final Color publishInputBorder;
  final Color plusButtonStroke;
  final Color selectionFill;
  final Color primaryInk;
  final Color secondaryInk;
  final Color headerIconGray;
  final Color placeholderInk;
  final Color codeLanguageLabel;
  final Color toolbarIconEnabled;
  final Color toolbarIconDisabled;
  final Color syntaxKeyword;
  final Color syntaxNumberAndMethod;
  final Color syntaxBuiltin;
  final Color syntaxComment;
  final Color syntaxString;
  final Color blockquoteBar;
  final Color popoverHoverFill;
  final Color popoverShadow;

  bool get isDark => brightness == Brightness.dark;

  TextStyle get uiTextStyle => TextStyle(
        fontFamily: sansFontFamily,
        fontFamilyFallback: sansFontFallback,
        color: primaryInk,
        fontSize: 14,
      );

  TextStyle get serifBodyStyle => TextStyle(
        fontFamily: serifFontFamily,
        fontFamilyFallback: serifFontFallback,
        color: primaryInk,
        fontSize: bodyFontSize,
        height: bodyLineHeight,
        letterSpacing: -0.06,
      );
}
