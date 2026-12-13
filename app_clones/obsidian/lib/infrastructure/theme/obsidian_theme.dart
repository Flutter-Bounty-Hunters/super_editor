import "package:material_ui/material_ui.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_callout_node.dart";

/// Complete visual token set for Obsidian 1.15.1 (macOS Desktop Default Theme),
/// sampled directly from `doc/clone_spec/design_tokens.json`.
@immutable
class ObsidianThemeData {
  static const interfaceFontFamily = ".AppleSystemUIFont";
  static const bodyFontFamily = "Inter";
  static const bodyFontFallback = <String>[
    "Apple Color Emoji",
    "SF Pro Text",
    "Apple Symbols",
    "-apple-system",
    "Roboto",
    "Helvetica Neue",
    "sans-serif",
  ];
  static const codeFontFamily = "SF Mono";
  static const codeFontFallback = <String>[
    "Menlo",
    "SF Pro Text",
    "Apple Symbols",
    "JetBrains Mono",
    "Consolas",
    "monospace",
  ];

  // Typography scale (design_tokens.json)
  static const bodyFontSize = 16.0;
  static const bodyLineHeight = 1.5;
  static const inlineTitleSize = 25.9;
  static const h1FontSize = 25.9;
  static const h2FontSize = 23.4;
  static const h3FontSize = 21.1;
  static const h4FontSize = 19.0;
  static const h5FontSize = 17.2;
  static const h6FontSize = 16.0;
  static const codeFontSize = 14.0;
  static const tagFontSize = 13.5;
  static const statusBarFontSize = 12.0;

  // Layout geometry (design_tokens.json)
  static const readableLineWidth = 700.0;
  static const windowHeaderHeight = 40.0;
  static const viewHeaderHeight = 40.0;
  static const ribbonWidth = 44.0;
  static const leftSidebarDefaultWidth = 260.0;
  static const rightSidebarDefaultWidth = 280.0;
  static const vaultFooterHeight = 40.0;
  static const tabDefaultWidth = 200.0;
  static const tabMaxWidth = 320.0;
  static const stackedTabSpineWidth = 40.0;
  static const stackedTabPaneWidth = 700.0;

  static const dark = ObsidianThemeData(
    brightness: Brightness.dark,
    editorCanvas: Color(0xFF1C1C1C),
    codeSurface: Color(0xFF232323),
    sidebarSurface: Color(0xFF262626),
    ribbonSurface: Color(0xFF1C1C1C),
    tabBarStrip: Color(0xFF2B2B2B),
    tabActiveSurface: Color(0xFF1C1C1C),
    sidebarActivePill: Color(0xFF343434),
    sidebarHoverPill: Color(0xFF2E2E2E),
    modalSurface: Color(0xFF262626),
    modalSelectedRow: Color(0xFF343434),
    statusBarSurface: Color(0xFF262626),
    contextMenuSurface: Color(0xFF2B2B2B),
    contextMenuHoverRow: Color(0xFF3D3D3D),
    accent: Color(0xFF8B5CED),
    accentCheckboxFill: Color(0xFF815EEE),
    accentBlockquoteBar: Color(0xFF7753CF),
    accentImageBorder: Color(0xFF8660D1),
    accentTableSelectionTint: Color(0x308B5CED),
    divider: Color(0xFF333333),
    horizontalRule: Color(0xFF363636),
    checkboxBorder: Color(0xFF666666),
    tagPillBackground: Color(0xFF2E293F),
    tagPillPropertiesBg: Color(0xFF282633),
    tagPillText: Color(0xFFAA92FF),
    headingInk: Color(0xFFEFEFEF),
    bodyInk: Color(0xFFDADADA),
    mutedText: Color(0xFF999999),
    faintText: Color(0xFF666666),
    internalLink: Color(0xFFAF94FF),
    selectionFill: Color(0x478B5CED),
    findMatchFill: Color(0x4DEAB308),
    activeFindMatchFill: Color(0xB3F59E0B),
    scrimColor: Color(0x55000000),
  );

  static const light = ObsidianThemeData(
    brightness: Brightness.light,
    editorCanvas: Color(0xFFFFFFFF),
    codeSurface: Color(0xFFFAFAFA),
    sidebarSurface: Color(0xFFF6F6F6),
    ribbonSurface: Color(0xFFF3F3F3),
    tabBarStrip: Color(0xFFF0F0F0),
    tabActiveSurface: Color(0xFFFFFFFF),
    sidebarActivePill: Color(0xFFE6E6E6),
    sidebarHoverPill: Color(0xFFECECEC),
    modalSurface: Color(0xFFFFFFFF),
    modalSelectedRow: Color(0xFFECECEC),
    statusBarSurface: Color(0xFFF6F6F6),
    contextMenuSurface: Color(0xFFF2F2F2),
    contextMenuHoverRow: Color(0xFFE0E0E0),
    accent: Color(0xFF8B5CED),
    accentCheckboxFill: Color(0xFF9075F5),
    accentBlockquoteBar: Color(0xFF8B5CED),
    accentImageBorder: Color(0xFF8660D1),
    accentTableSelectionTint: Color(0xFFEFE8FC),
    divider: Color(0xFFE1E1E1),
    horizontalRule: Color(0xFFE4E4E4),
    checkboxBorder: Color(0xFFBABABA),
    tagPillBackground: Color(0xFFF2EFFF),
    tagPillPropertiesBg: Color(0xFFF2EFFF),
    tagPillText: Color(0xFF7C67CC),
    headingInk: Color(0xFF1A1A1A),
    bodyInk: Color(0xFF222222),
    mutedText: Color(0xFF6B6B6B),
    faintText: Color(0xFFABABAB),
    internalLink: Color(0xFF7C67CC),
    selectionFill: Color(0x388B5CED),
    findMatchFill: Color(0x66F3E9AD),
    activeFindMatchFill: Color(0xCCF59E0B),
    scrimColor: Color(0x33000000),
  );

  const ObsidianThemeData({
    required this.brightness,
    required this.editorCanvas,
    required this.codeSurface,
    required this.sidebarSurface,
    required this.ribbonSurface,
    required this.tabBarStrip,
    required this.tabActiveSurface,
    required this.sidebarActivePill,
    required this.sidebarHoverPill,
    required this.modalSurface,
    required this.modalSelectedRow,
    required this.statusBarSurface,
    required this.contextMenuSurface,
    required this.contextMenuHoverRow,
    required this.accent,
    required this.accentCheckboxFill,
    required this.accentBlockquoteBar,
    required this.accentImageBorder,
    required this.accentTableSelectionTint,
    required this.divider,
    required this.horizontalRule,
    required this.checkboxBorder,
    required this.tagPillBackground,
    required this.tagPillPropertiesBg,
    required this.tagPillText,
    required this.headingInk,
    required this.bodyInk,
    required this.mutedText,
    required this.faintText,
    required this.internalLink,
    required this.selectionFill,
    required this.findMatchFill,
    required this.activeFindMatchFill,
    required this.scrimColor,
  });

  final Brightness brightness;
  final Color editorCanvas;
  final Color codeSurface;
  final Color sidebarSurface;
  final Color ribbonSurface;
  final Color tabBarStrip;
  final Color tabActiveSurface;
  final Color sidebarActivePill;
  final Color sidebarHoverPill;
  final Color modalSurface;
  final Color modalSelectedRow;
  final Color statusBarSurface;
  final Color contextMenuSurface;
  final Color contextMenuHoverRow;
  final Color accent;
  final Color accentCheckboxFill;
  final Color accentBlockquoteBar;
  final Color accentImageBorder;
  final Color accentTableSelectionTint;
  final Color divider;
  final Color horizontalRule;
  final Color checkboxBorder;
  final Color tagPillBackground;
  final Color tagPillPropertiesBg;
  final Color tagPillText;
  final Color headingInk;
  final Color bodyInk;
  final Color mutedText;
  final Color faintText;
  final Color internalLink;
  final Color selectionFill;
  final Color findMatchFill;
  final Color activeFindMatchFill;
  final Color scrimColor;

  bool get isDark => brightness == Brightness.dark;

  /// Returns the Obsidian 1.14 highlight fill color for [highlightColor].
  Color highlightFill(ObsidianHighlightColor highlightColor) {
    if (isDark) {
      return switch (highlightColor) {
        ObsidianHighlightColor.defaultYellow => const Color(0x66C7A32E),
        ObsidianHighlightColor.red => const Color(0x52E93147),
        ObsidianHighlightColor.orange => const Color(0x52EC7500),
        ObsidianHighlightColor.yellow => const Color(0x52E0AC00),
        ObsidianHighlightColor.green => const Color(0x5208B94E),
        ObsidianHighlightColor.blue => const Color(0x52086DDD),
        ObsidianHighlightColor.purple => const Color(0x528B5CED),
      };
    }

    return switch (highlightColor) {
      ObsidianHighlightColor.defaultYellow => const Color(0xFFF3E9AD),
      ObsidianHighlightColor.red => const Color(0xFFFAD3D8),
      ObsidianHighlightColor.orange => const Color(0xFFFBE2C4),
      ObsidianHighlightColor.yellow => const Color(0xFFF9EEB8),
      ObsidianHighlightColor.green => const Color(0xFFCCF2DC),
      ObsidianHighlightColor.blue => const Color(0xFFCEE4FA),
      ObsidianHighlightColor.purple => const Color(0xFFE6DDFA),
    };
  }

  /// Returns the Obsidian 1.15.1 OKLCH-sampled Callout palette for [type] (`S11`).
  ObsidianCalloutPalette calloutPalette(ObsidianCalloutType type) {
    if (isDark) {
      return switch (type) {
        ObsidianCalloutType.note ||
        ObsidianCalloutType.info ||
        ObsidianCalloutType.todo =>
          const ObsidianCalloutPalette(
            background: Color(0xFF172432),
            titleColor: Color(0xFF3E9BFF),
          ),
        ObsidianCalloutType.abstract || ObsidianCalloutType.tip => const ObsidianCalloutPalette(
            background: Color(0xFF162726),
            titleColor: Color(0xFF53DFDD),
          ),
        ObsidianCalloutType.success => const ObsidianCalloutPalette(
            background: Color(0xFF16261B),
            titleColor: Color(0xFF44CF6E),
          ),
        ObsidianCalloutType.question || ObsidianCalloutType.warning => const ObsidianCalloutPalette(
            background: Color(0xFF292116),
            titleColor: Color(0xFFE9973F),
          ),
        ObsidianCalloutType.failure ||
        ObsidianCalloutType.danger ||
        ObsidianCalloutType.bug =>
          const ObsidianCalloutPalette(
            background: Color(0xFF2B181A),
            titleColor: Color(0xFFFB464C),
          ),
        ObsidianCalloutType.example => const ObsidianCalloutPalette(
            background: Color(0xFF221E2E),
            titleColor: Color(0xFFA882FF),
          ),
        ObsidianCalloutType.quote => const ObsidianCalloutPalette(
            background: Color(0xFF252525),
            titleColor: Color(0xFFB3B3B3),
          ),
      };
    }

    return switch (type) {
      ObsidianCalloutType.note ||
      ObsidianCalloutType.info ||
      ObsidianCalloutType.todo =>
        const ObsidianCalloutPalette(
          background: Color(0xFFE6F0FB),
          titleColor: Color(0xFF0273DF),
        ),
      ObsidianCalloutType.abstract || ObsidianCalloutType.tip => const ObsidianCalloutPalette(
          background: Color(0xFFE4F8F8),
          titleColor: Color(0xFF00A89E),
        ),
      ObsidianCalloutType.success => const ObsidianCalloutPalette(
          background: Color(0xFFE4F9EC),
          titleColor: Color(0xFF08B34C),
        ),
      ObsidianCalloutType.question || ObsidianCalloutType.warning => const ObsidianCalloutPalette(
          background: Color(0xFFFBF3E3),
          titleColor: Color(0xFFEA7B00),
        ),
      ObsidianCalloutType.failure ||
      ObsidianCalloutType.danger ||
      ObsidianCalloutType.bug =>
        const ObsidianCalloutPalette(
          background: Color(0xFFFDEBEB),
          titleColor: Color(0xFFD91E3F),
        ),
      ObsidianCalloutType.example => const ObsidianCalloutPalette(
          background: Color(0xFFF0EEFD),
          titleColor: Color(0xFF6B49E7),
        ),
      ObsidianCalloutType.quote => const ObsidianCalloutPalette(
          background: Color(0xFFF5F5F5),
          titleColor: Color(0xFF7D7D7D),
        ),
    };
  }
}

@immutable
class ObsidianCalloutPalette {
  const ObsidianCalloutPalette({
    required this.background,
    required this.titleColor,
  });

  final Color background;
  final Color titleColor;
}

/// Inherited theme container supplying [ObsidianThemeData] throughout the app.
class ObsidianTheme extends InheritedWidget {
  static ObsidianThemeData of(BuildContext context) {
    final widget = context.dependOnInheritedWidgetOfExactType<ObsidianTheme>();
    assert(widget != null, "No ObsidianTheme found in widget tree.");
    return widget!.data;
  }

  const ObsidianTheme({
    super.key,
    required this.data,
    required super.child,
  });

  final ObsidianThemeData data;

  @override
  bool updateShouldNotify(ObsidianTheme oldWidget) => data != oldWidget.data;
}
