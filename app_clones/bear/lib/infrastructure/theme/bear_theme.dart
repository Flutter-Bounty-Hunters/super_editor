import "package:material_ui/material_ui.dart";

/// Bear 3.0.7 design tokens, pixel-sampled from official Bear macOS screenshots
/// (see `doc/clone_spec/design_tokens.json`).
@immutable
class BearThemeData {
  // Typography defaults (from S15 & S01)
  static const bodyFontFamily = "Avenir Next";
  static const bodyFontFallback = [
    ".AppleSystemUIFont",
    "Apple Color Emoji",
    "NotoColorEmoji",
    "Inter",
    "Helvetica Neue",
    "sans-serif",
  ];
  static const codeFontFamily = "Menlo";
  static const codeFontFallback = ["RobotoMono", "SF Mono", "monospace"];

  static const bodyFontSize = 15.0;
  static const bodyLineHeight = 1.5;
  static const editorMaxWidth = 720.0;

  static const h1FontSize = 28.0;
  static const h2FontSize = 22.0;
  static const h3FontSize = 19.0;
  static const h4FontSize = 17.0;
  static const h5FontSize = 15.0;
  static const h6FontSize = 14.0;

  // Layout & radii constants (from design_tokens.json)
  static const sidebarWidth = 210.0;
  static const sidebarInset = 8.0;
  static const sidebarRadius = 12.0;
  static const noteListWidth = 290.0;
  static const selectedNoteCardRadius = 8.0;
  static const selectedNoteAccentWidth = 4.0;
  static const topPillHeight = 36.0;
  static const topPillRadius = 18.0;
  static const topPillTopInset = 10.0;
  static const topPillRightInset = 12.0;
  static const formattingBarHeight = 38.0;
  static const formattingBarRadius = 10.0;
  static const codeBlockRadius = 6.0;
  static const tableRadius = 6.0;
  static const calloutRadius = 6.0;
  static const tagPillRadius = 12.0;
  static const todoCheckboxSize = 16.0;
  static const todoCheckboxRadius = 4.0;
  static const caretWidth = 2.0;

  /// Bear 3.0.7 default theme: Red Graphite (Light).
  static const redGraphiteLight = BearThemeData(
    name: "Red Graphite",
    brightness: Brightness.light,
    sidebarBackground: Color(0xFF2E3235),
    sidebarSelectedPillBackground: Color(0xFF474747),
    sidebarText: Color(0xFFE2E4E6),
    sidebarIcon: Color(0xFF9FA4A8),
    noteListBackground: Color(0xFFFFFFFF),
    noteListSelectedCardBackground: Color(0xFFF3F5F7),
    noteListDivider: Color(0xFFEFEFEF),
    editorBackground: Color(0xFFFFFFFF),
    glassPillBackground: Color(0xE6FFFFFF),
    glassPillBorder: Color(0xFFE6E6E6),
    formattingBarBackground: Color(0xFFF2F0F0),
    formattingBarIcon: Color(0xFF4D4D4D),
    inlineTagPillBackground: Color(0xFFE4E5E6),
    codeBlockBackground: Color(0xFFF3F5F7),
    tableHeaderBackground: Color(0xFFF3F5F7),
    tableAltRowBackground: Color(0xFFF3F5F7),
    foldedEllipsisPillBackground: Color(0xFFEEEEEE),
    popoverBackground: Color(0xFFFFFFFF),
    accent: Color(0xFFDA5052),
    paneDivider: Color(0xFFE6E6E6),
    cardBorder: Color(0xFFDFDFE2),
    highlightBackground: Color(0xFFFAF1A0),
    findActiveMatchBackground: Color(0xFFFFEE58),
    findInactiveMatchBackground: Color(0xFFD2E3FC),
    selectionColor: Color(0x33DA5052),
    headingText: Color(0xFF444444),
    bodyText: Color(0xFF444444),
    secondaryText: Color(0xFF7D7D7D),
    mutedSyntaxText: Color(0xFFB5B5B5),
    checkedTodoText: Color(0xFF9E9E9E),
  );

  /// Bear 3.0.7 Dark reference theme (sampled from S02).
  static const dark = BearThemeData(
    name: "Dark Graphite",
    brightness: Brightness.dark,
    sidebarBackground: Color(0xFF23252F),
    sidebarSelectedPillBackground: Color(0xFF3E4152),
    sidebarText: Color(0xFFE4E6ED),
    sidebarIcon: Color(0xFF9A9EAE),
    noteListBackground: Color(0xFF2E313D),
    noteListSelectedCardBackground: Color(0xFF3D4152),
    noteListDivider: Color(0xFF3C404E),
    editorBackground: Color(0xFF353845),
    glassPillBackground: Color(0xE64F5261),
    glassPillBorder: Color(0xFF5D6172),
    formattingBarBackground: Color(0xFF454857),
    formattingBarIcon: Color(0xFFE6E8EE),
    inlineTagPillBackground: Color(0xFF4B4F61),
    codeBlockBackground: Color(0xFF2B2E3A),
    tableHeaderBackground: Color(0xFF2E313E),
    tableAltRowBackground: Color(0xFF303340),
    foldedEllipsisPillBackground: Color(0xFF4B4F61),
    popoverBackground: Color(0xFF3B3E4D),
    accent: Color(0xFFE06264),
    paneDivider: Color(0xFF444857),
    cardBorder: Color(0xFF4D5163),
    highlightBackground: Color(0xFF6B6232),
    findActiveMatchBackground: Color(0xFFB59F29),
    findInactiveMatchBackground: Color(0xFF3D5378),
    selectionColor: Color(0x4DE06264),
    headingText: Color(0xFFF0F1F5),
    bodyText: Color(0xFFE2E4EC),
    secondaryText: Color(0xFFA7ABB9),
    mutedSyntaxText: Color(0xFF838798),
    checkedTodoText: Color(0xFF8C90A0),
  );

  const BearThemeData({
    required this.name,
    required this.brightness,
    required this.sidebarBackground,
    required this.sidebarSelectedPillBackground,
    required this.sidebarText,
    required this.sidebarIcon,
    required this.noteListBackground,
    required this.noteListSelectedCardBackground,
    required this.noteListDivider,
    required this.editorBackground,
    required this.glassPillBackground,
    required this.glassPillBorder,
    required this.formattingBarBackground,
    required this.formattingBarIcon,
    required this.inlineTagPillBackground,
    required this.codeBlockBackground,
    required this.tableHeaderBackground,
    required this.tableAltRowBackground,
    required this.foldedEllipsisPillBackground,
    required this.accent,
    required this.paneDivider,
    required this.cardBorder,
    required this.highlightBackground,
    required this.findActiveMatchBackground,
    required this.findInactiveMatchBackground,
    required this.headingText,
    required this.bodyText,
    required this.secondaryText,
    required this.mutedSyntaxText,
    required this.checkedTodoText,
    required this.popoverBackground,
    required this.selectionColor,
  });

  final String name;
  final Brightness brightness;

  // Surfaces
  final Color sidebarBackground;
  final Color sidebarSelectedPillBackground;
  final Color sidebarText;
  final Color sidebarIcon;
  final Color noteListBackground;
  final Color noteListSelectedCardBackground;
  final Color noteListDivider;
  final Color editorBackground;
  final Color glassPillBackground;
  final Color glassPillBorder;
  final Color formattingBarBackground;
  final Color formattingBarIcon;
  final Color inlineTagPillBackground;
  final Color codeBlockBackground;
  final Color tableHeaderBackground;
  final Color tableAltRowBackground;
  final Color foldedEllipsisPillBackground;
  final Color popoverBackground;

  // Accents & borders
  final Color accent;
  final Color paneDivider;
  final Color cardBorder;
  final Color highlightBackground;
  final Color findActiveMatchBackground;
  final Color findInactiveMatchBackground;
  final Color selectionColor;

  // Text hierarchy
  final Color headingText;
  final Color bodyText;
  final Color secondaryText;
  final Color mutedSyntaxText;
  final Color checkedTodoText;

  bool get isDark => brightness == Brightness.dark;
}

/// Inherited accessor for the active [BearThemeData].
class BearTheme extends InheritedWidget {
  static BearThemeData of(BuildContext context) {
    final inherited = context.dependOnInheritedWidgetOfExactType<BearTheme>();
    return inherited?.data ?? BearThemeData.redGraphiteLight;
  }

  const BearTheme({
    super.key,
    required this.data,
    required super.child,
  });

  final BearThemeData data;

  @override
  bool updateShouldNotify(BearTheme oldWidget) => data != oldWidget.data;
}
