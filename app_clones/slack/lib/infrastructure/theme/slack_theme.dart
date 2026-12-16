import "package:material_ui/material_ui.dart";

/// Slack Desktop color mode (Light Aubergine Default vs. Dark Mode, `S01`, `S16`).
enum SlackColorMode {
  light,
  dark,
}

/// Exact typography scale for Slack Desktop 4.53.304 (`design_tokens.json`).
abstract final class SlackTypography {
  static const primaryFontFamily = "Lato";
  static const monospaceFontFamily = "FiraMono";
  static const fontFamilyFallback = [
    "Apple Color Emoji",
    "Apple Symbols",
    "Hiragino Sans GB",
  ];

  static const double messageBodySize = 15;
  static const messageLineHeight = 1.46668;
  static const double senderNameSize = 15;
  static const double timestampSize = 12;
  static const double channelHeaderTitleSize = 18;
  static const double sidebarItemSize = 15;
  static const inlineCodeSize = 12.5;
  static const codeBlockSize = 12.5;

  static const double bigHeadingSize = 22;
  static const double mediumHeadingSize = 18;
  static const double smallHeadingSize = 15;
}

/// Exact layout dimensions and border radii for Slack Desktop (`design_tokens.json`).
abstract final class SlackLayout {
  static const double topTitlebarHeight = 40;
  static const double primaryNavRailWidth = 70;
  static const double channelSidebarWidth = 240;
  static const double channelHeaderHeight = 49;
  static const double threadPanelWidth = 380;

  static const double messageAvatarSize = 36;
  static const double messageAvatarRadius = 6;
  static const double messageHorizontalPadding = 20;
  static const double messageVerticalPadding = 8;

  static const double composerOuterRadius = 8;
  static const double composerToolbarHeight = 38;
  static const double composerBottomBarHeight = 40;
  static const double sendButtonRadius = 6;
  static const double reactionPillRadius = 12;
  static const double dateDividerPillRadius = 24;
  static const double blockquoteBarWidth = 4;
  static const double blockquoteBarRadius = 2;
  static const double codeBlockRadius = 4;
  static const double inlineCodeRadius = 3;
  static const double tableOuterRadius = 8;
  static const double popoverRadius = 8;
  static const double hoverActionBarRadius = 6;
}

/// Full color token palette for Slack Desktop Light Aubergine & Dark Modes (`design_tokens.json`).
@immutable
class SlackPalette {
  static const light = SlackPalette(
    mode: SlackColorMode.light,
    topTitlebarBg: Color(0xFF4A154B),
    primaryNavRailBg: Color(0xFF4A154B),
    primaryNavActiveTile: Color(0x33FFFFFF),
    channelSidebarBg: Color(0xFF522854),
    searchBarFill: Color(0xFF754B78),
    sidebarSelectedChannelPill: Color(0xFFF9F0FF),
    sidebarSelectedChannelInk: Color(0xFF481C4A),
    sidebarHoverPill: Color(0x22FFFFFF),
    sidebarDefaultInk: Color(0xFFFFFFFF),
    sidebarMutedInk: Color(0xCCF3E6F5),
    sidebarDivider: Color(0x26FFFFFF),
    mainCanvasBg: Color(0xFFFFFFFF),
    threadPanelBg: Color(0xFFFFFFFF),
    composerBg: Color(0xFFFFFFFF),
    composerToolbarBg: Color(0xFFF8F8F8),
    composerPlusButtonBg: Color(0xFFF2F2F2),
    composerActiveFormatPill: Color(0xFFEAEAEA),
    composerBorder: Color(0xFFDDDDDD),
    composerFocusedBorder: Color(0xFF868686),
    messageHoverBg: Color(0xFFF8F8F8),
    messageHighlightBg: Color(0xFFFFFAE0),
    inlineCodeBg: Color(0xFFF6F6F6),
    inlineCodeBorder: Color(0xFFDADADA),
    inlineCodeInk: Color(0xFFC01343),
    codeBlockBg: Color(0xFFF8F8F8),
    codeBlockBorder: Color(0xFFDDDDDD),
    codeGutterBg: Color(0xFFF3F3F3),
    blockquoteBar: Color(0xFFDDDDDD),
    reactionPillBg: Color(0xFFF2F2F2),
    reactionPillActiveBg: Color(0xFFE8F5FA),
    reactionPillActiveBorder: Color(0xFF1264A3),
    mentionChipBg: Color(0xFFE5F7FD),
    selfMentionChipBg: Color(0x66F2C744),
    huddleBannerBg: Color(0xFFDCFFF2),
    huddleLiveBadgeBg: Color(0xFF007A5A),
    sendButtonActiveBg: Color(0xFF007A5A),
    sendButtonDisabledBg: Color(0x00000000),
    sendIconDisabledInk: Color(0xFFBBBBBB),
    linkAndMentionBlue: Color(0xFF1264A3),
    autocompleteSelectedRowBg: Color(0xFF1264A3),
    emojiMatchHighlightBg: Color(0xFFF2C744),
    panelDivider: Color(0xFFE2E2E2),
    destructiveRed: Color(0xFFC01343),
    presenceActiveGreen: Color(0xFF2ACA41),
    primaryInk: Color(0xFF1D1C1D),
    headerTitleInk: Color(0xFF1D1C1D),
    secondaryMutedInk: Color(0xFF616061),
    tertiaryMutedInk: Color(0xFF757475),
    popoverBg: Color(0xFFFFFFFF),
    popoverBorder: Color(0xFFDDDDDD),
    appBadgeBg: Color(0xFFECECEC),
    appBadgeInk: Color(0xFF616061),
    tableHeaderBg: Color(0xFFFAFAFA),
    tableBorder: Color(0xFFDDDDDD),
    syntaxKeyword: Color(0xFF7A288A),
    syntaxString: Color(0xFFC01343),
    syntaxComment: Color(0xFFD97706),
    syntaxNumber: Color(0xFF007A5A),
  );

  static const dark = SlackPalette(
    mode: SlackColorMode.dark,
    topTitlebarBg: Color(0xFF19121B),
    primaryNavRailBg: Color(0xFF19121B),
    primaryNavActiveTile: Color(0x33FFFFFF),
    channelSidebarBg: Color(0xFF221A26),
    searchBarFill: Color(0xFF3A2D40),
    sidebarSelectedChannelPill: Color(0xFF3F2D49),
    sidebarSelectedChannelInk: Color(0xFFFFFFFF),
    sidebarHoverPill: Color(0x1EFFFFFF),
    sidebarDefaultInk: Color(0xFFF8F8F8),
    sidebarMutedInk: Color(0xB8D1D2D3),
    sidebarDivider: Color(0x22FFFFFF),
    mainCanvasBg: Color(0xFF1B1D21),
    threadPanelBg: Color(0xFF1B1D21),
    composerBg: Color(0xFF222428),
    composerToolbarBg: Color(0xFF222428),
    composerPlusButtonBg: Color(0xFF2E3035),
    composerActiveFormatPill: Color(0xFF383A3F),
    composerBorder: Color(0xFF414346),
    composerFocusedBorder: Color(0xFF696B6E),
    messageHoverBg: Color(0xFF242629),
    messageHighlightBg: Color(0xFF332D1B),
    inlineCodeBg: Color(0xFF282A2E),
    inlineCodeBorder: Color(0xFF414346),
    inlineCodeInk: Color(0xFFE8912D),
    codeBlockBg: Color(0xFF222529),
    codeBlockBorder: Color(0xFF414346),
    codeGutterBg: Color(0xFF1E2024),
    blockquoteBar: Color(0xFF4C4E51),
    reactionPillBg: Color(0xFF282A2E),
    reactionPillActiveBg: Color(0xFF1D3443),
    reactionPillActiveBorder: Color(0xFF1D9BD1),
    mentionChipBg: Color(0xFF1D3443),
    selfMentionChipBg: Color(0x66E8912D),
    huddleBannerBg: Color(0xFF16332B),
    huddleLiveBadgeBg: Color(0xFF007A5A),
    sendButtonActiveBg: Color(0xFF007A5A),
    sendButtonDisabledBg: Color(0x00000000),
    sendIconDisabledInk: Color(0xFF5A5C60),
    linkAndMentionBlue: Color(0xFF1D9BD1),
    autocompleteSelectedRowBg: Color(0xFF1264A3),
    emojiMatchHighlightBg: Color(0xFFF2C744),
    panelDivider: Color(0xFF34363A),
    destructiveRed: Color(0xFFE01E5A),
    presenceActiveGreen: Color(0xFF2ACA41),
    primaryInk: Color(0xFFD1D2D3),
    headerTitleInk: Color(0xFFF8F8F8),
    secondaryMutedInk: Color(0xFFABABAD),
    tertiaryMutedInk: Color(0xFF8F9092),
    popoverBg: Color(0xFF222529),
    popoverBorder: Color(0xFF414346),
    appBadgeBg: Color(0xFF282A2E),
    appBadgeInk: Color(0xFFABABAD),
    tableHeaderBg: Color(0xFF26282C),
    tableBorder: Color(0xFF414346),
    syntaxKeyword: Color(0xFFC678DD),
    syntaxString: Color(0xFF98C379),
    syntaxComment: Color(0xFFE5C07B),
    syntaxNumber: Color(0xFF56B6C2),
  );

  static SlackPalette forMode(SlackColorMode mode) {
    return mode == SlackColorMode.dark ? dark : light;
  }

  const SlackPalette({
    required this.mode,
    required this.topTitlebarBg,
    required this.primaryNavRailBg,
    required this.primaryNavActiveTile,
    required this.channelSidebarBg,
    required this.searchBarFill,
    required this.sidebarSelectedChannelPill,
    required this.sidebarSelectedChannelInk,
    required this.sidebarHoverPill,
    required this.sidebarDefaultInk,
    required this.sidebarMutedInk,
    required this.sidebarDivider,
    required this.mainCanvasBg,
    required this.threadPanelBg,
    required this.composerBg,
    required this.composerToolbarBg,
    required this.composerPlusButtonBg,
    required this.composerActiveFormatPill,
    required this.composerBorder,
    required this.composerFocusedBorder,
    required this.messageHoverBg,
    required this.messageHighlightBg,
    required this.inlineCodeBg,
    required this.inlineCodeBorder,
    required this.inlineCodeInk,
    required this.codeBlockBg,
    required this.codeBlockBorder,
    required this.codeGutterBg,
    required this.blockquoteBar,
    required this.reactionPillBg,
    required this.reactionPillActiveBg,
    required this.reactionPillActiveBorder,
    required this.mentionChipBg,
    required this.selfMentionChipBg,
    required this.huddleBannerBg,
    required this.huddleLiveBadgeBg,
    required this.sendButtonActiveBg,
    required this.sendButtonDisabledBg,
    required this.sendIconDisabledInk,
    required this.linkAndMentionBlue,
    required this.autocompleteSelectedRowBg,
    required this.emojiMatchHighlightBg,
    required this.panelDivider,
    required this.destructiveRed,
    required this.presenceActiveGreen,
    required this.primaryInk,
    required this.headerTitleInk,
    required this.secondaryMutedInk,
    required this.tertiaryMutedInk,
    required this.popoverBg,
    required this.popoverBorder,
    required this.appBadgeBg,
    required this.appBadgeInk,
    required this.tableHeaderBg,
    required this.tableBorder,
    required this.syntaxKeyword,
    required this.syntaxString,
    required this.syntaxComment,
    required this.syntaxNumber,
  });

  final SlackColorMode mode;
  final Color topTitlebarBg;
  final Color primaryNavRailBg;
  final Color primaryNavActiveTile;
  final Color channelSidebarBg;
  final Color searchBarFill;
  final Color sidebarSelectedChannelPill;
  final Color sidebarSelectedChannelInk;
  final Color sidebarHoverPill;
  final Color sidebarDefaultInk;
  final Color sidebarMutedInk;
  final Color sidebarDivider;
  final Color mainCanvasBg;
  final Color threadPanelBg;
  final Color composerBg;
  final Color composerToolbarBg;
  final Color composerPlusButtonBg;
  final Color composerActiveFormatPill;
  final Color composerBorder;
  final Color composerFocusedBorder;
  final Color messageHoverBg;
  final Color messageHighlightBg;
  final Color inlineCodeBg;
  final Color inlineCodeBorder;
  final Color inlineCodeInk;
  final Color codeBlockBg;
  final Color codeBlockBorder;
  final Color codeGutterBg;
  final Color blockquoteBar;
  final Color reactionPillBg;
  final Color reactionPillActiveBg;
  final Color reactionPillActiveBorder;
  final Color mentionChipBg;
  final Color selfMentionChipBg;
  final Color huddleBannerBg;
  final Color huddleLiveBadgeBg;
  final Color sendButtonActiveBg;
  final Color sendButtonDisabledBg;
  final Color sendIconDisabledInk;
  final Color linkAndMentionBlue;
  final Color autocompleteSelectedRowBg;
  final Color emojiMatchHighlightBg;
  final Color panelDivider;
  final Color destructiveRed;
  final Color presenceActiveGreen;
  final Color primaryInk;
  final Color headerTitleInk;
  final Color secondaryMutedInk;
  final Color tertiaryMutedInk;
  final Color popoverBg;
  final Color popoverBorder;
  final Color appBadgeBg;
  final Color appBadgeInk;
  final Color tableHeaderBg;
  final Color tableBorder;
  final Color syntaxKeyword;
  final Color syntaxString;
  final Color syntaxComment;
  final Color syntaxNumber;

  bool get isDark => mode == SlackColorMode.dark;
}

/// Provides the active [SlackPalette] to the subtree.
class SlackTheme extends InheritedWidget {
  static SlackPalette of(BuildContext context) {
    final inherited = context.dependOnInheritedWidgetOfExactType<SlackTheme>();
    return inherited?.palette ?? SlackPalette.light;
  }

  const SlackTheme({
    super.key,
    required this.palette,
    required super.child,
  });

  final SlackPalette palette;

  @override
  bool updateShouldNotify(SlackTheme oldWidget) => palette.mode != oldWidget.palette.mode;
}
