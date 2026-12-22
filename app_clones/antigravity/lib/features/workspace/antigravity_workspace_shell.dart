import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/features/composer/antigravity_composer.dart";
import "package:antigravity/features/side_panel/antigravity_side_panel.dart";
import "package:antigravity/features/workspace/antigravity_conversation_stream.dart";
import "package:antigravity/features/workspace/antigravity_overview_panel.dart";
import "package:antigravity/features/workspace/antigravity_sidebar.dart";
import "package:antigravity/infrastructure/overlays/antigravity_command_palette.dart";
import "package:antigravity/infrastructure/overlays/antigravity_find_bar.dart";
import "package:antigravity/infrastructure/theme/antigravity_icons.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";

/// Full 3-pane Google Antigravity App desktop workspace shell (`S01`, `S02`, `S03`):
/// - Single unified `40 px` macOS window toolbar spanning the full window width (`#111114`)
/// - Borderless collapsible Left Project Sidebar (`248 px`, `#111114`)
/// - Inset `12 px`-rounded workspace container (`#070709`, `1 px #1E1E24` border) housing the
///   Conversation Stream + flush Side Panel body starting at the exact same `y = 40 px`
/// - Floating Overview card (`S02`), Maximized Side Panel + Floating Composer Pill (`S04`),
///   Find Bar (`⌘F`), and Command Palette (`⌘K` / `⌘⇧P`).
class AntigravityWorkspaceShell extends StatefulWidget {
  const AntigravityWorkspaceShell({
    super.key,
    required this.controller,
    this.brandMark,
    this.brandName = "Antigravity",
  });

  final AntigravityWorkspaceController controller;
  final Widget? brandMark;
  final String brandName;

  @override
  State<AntigravityWorkspaceShell> createState() => _AntigravityWorkspaceShellState();
}

class _AntigravityWorkspaceShellState extends State<AntigravityWorkspaceShell> {
  int _countFindMatches() {
    final c = widget.controller;
    final query = c.findQuery;
    if (!c.isFindBarOpen || query.isEmpty) {
      return 0;
    }
    final activeTab = c.activeSidePanelTab;
    var haystack = "";
    if (c.isSidePanelOpen && activeTab?.kind == SidePanelTabKind.artifact && activeTab?.artifactId != null) {
      haystack = c.artifactById(activeTab!.artifactId!)?.markdownContent ?? "";
    } else {
      haystack = c.activeConversation.turns.map((t) => t.markdownText).join("\n");
    }
    if (haystack.isEmpty) {
      return 0;
    }
    if (c.findUseRegex) {
      try {
        return RegExp(query, caseSensitive: c.findMatchCase).allMatches(haystack).length;
      } on FormatException {
        return 0;
      }
    }
    final escaped = RegExp.escape(query);
    final pattern = c.findWholeWord ? "\\b$escaped\\b" : escaped;
    return RegExp(pattern, caseSensitive: c.findMatchCase).allMatches(haystack).length;
  }

  void _triggerProceedIfAvailable() {
    final c = widget.controller;
    for (final art in c.activeConversation.artifacts) {
      if (art.awaitingApproval) {
        c.proceedWithArtifact(art.id);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;

    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final findMatches = _countFindMatches();
        final showSidebar = c.isSidebarOpen && !c.isSidePanelMaximized;

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyB, meta: true): c.toggleSidebar,
            const SingleActivator(LogicalKeyboardKey.period, meta: true): c.toggleOverviewPanel,
            const SingleActivator(LogicalKeyboardKey.keyB, meta: true, alt: true): c.toggleSidePanel,
            const SingleActivator(LogicalKeyboardKey.keyM, meta: true, shift: true):
                c.toggleMaximizeSidePanel,
            const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
                c.openCommandPalette(CommandPaletteCategory.conversations),
            const SingleActivator(LogicalKeyboardKey.keyP, meta: true): () =>
                c.openCommandPalette(CommandPaletteCategory.files),
            const SingleActivator(LogicalKeyboardKey.keyP, meta: true, shift: true): () =>
                c.openCommandPalette(CommandPaletteCategory.commands),
            const SingleActivator(LogicalKeyboardKey.keyK, meta: true, shift: true): () =>
                c.openCommandPalette(CommandPaletteCategory.projects),
            const SingleActivator(LogicalKeyboardKey.keyF, meta: true): c.openFindBar,
            const SingleActivator(LogicalKeyboardKey.keyN, meta: true): c.createNewConversation,
            const SingleActivator(LogicalKeyboardKey.keyT, meta: true): c.openNewTab,
            const SingleActivator(LogicalKeyboardKey.keyT, meta: true, shift: true):
                c.reopenLastClosedTab,
            const SingleActivator(LogicalKeyboardKey.keyD, meta: true): () =>
                c.openSplitView(horizontal: true),
            const SingleActivator(LogicalKeyboardKey.keyD, meta: true, shift: true): () =>
                c.openSplitView(horizontal: false),
            const SingleActivator(LogicalKeyboardKey.bracketLeft, meta: true): c.goBack,
            const SingleActivator(LogicalKeyboardKey.bracketRight, meta: true): c.goForward,
            const SingleActivator(LogicalKeyboardKey.enter, control: true): _triggerProceedIfAvailable,
            const SingleActivator(LogicalKeyboardKey.escape): () {
              if (c.isCommandPaletteOpen) {
                c.closeCommandPalette();
              } else if (c.isFindBarOpen) {
                c.closeFindBar();
              }
            },
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              backgroundColor: AntigravityColors.sidebarAndTitlebar,
              body: Stack(
                children: [
                  Column(
                    children: [
                      // Single unified `40 px` macOS window toolbar spanning Sidebar + Conversation + Side Panel
                      _AntigravityUnifiedTopBar(
                        controller: c,
                        brandMark: widget.brandMark,
                        brandName: widget.brandName,
                      ),
                      // Main body: Borderless Sidebar on `#111114` + Inset Rounded Workspace Card
                      Expanded(
                        child: Row(
                          children: [
                            if (showSidebar) AntigravitySidebar(controller: c),
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(showSidebar ? 0 : 8, 0, 8, 8),
                                child: DecoratedBox(
                                  key: const Key("antigravity_workspace_card"),
                                  decoration: BoxDecoration(
                                    color: AntigravityColors.canvasPrimary,
                                    borderRadius: BorderRadius.circular(AntigravityLayout.workspaceCardRadius),
                                    border: Border.all(color: AntigravityColors.workspaceCardBorder),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      AntigravityLayout.workspaceCardRadius - 1,
                                    ),
                                    child: Row(
                                      children: [
                                        if (!c.isSidePanelMaximized)
                                          Expanded(
                                            flex: c.isSidePanelOpen ? AntigravityLayout.conversationSplitFlex : 100,
                                            child: Stack(
                                              children: [
                                                _buildCenterConversationArea(c),
                                                // Floating Overview Panel anchored inside conversation pane (`S02`)
                                                if (c.isOverviewPanelOpen)
                                                  Positioned(
                                                    top: 12,
                                                    right: 12,
                                                    child: AntigravityOverviewPanel(controller: c),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        if (c.isSidePanelOpen && !c.isSidePanelMaximized)
                                          Container(
                                            width: 1,
                                            color: AntigravityColors.dividerSubtle,
                                          ),
                                        if (c.isSidePanelOpen)
                                          Expanded(
                                            flex: c.isSidePanelMaximized ? 100 : AntigravityLayout.sidePanelSplitFlex,
                                            child: AntigravitySidePanel(controller: c),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  // Floating Composer Pill when Side Panel is maximized (`S04`)
                  if (c.isSidePanelMaximized)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 22,
                      child: Center(
                        child: AntigravityFloatingComposerPill(controller: c),
                      ),
                    ),
                  // In-Pane Find Bar (`⌘F`)
                  if (c.isFindBarOpen)
                    Positioned(
                      top: AntigravityLayout.topBarHeight + 8,
                      right: 20,
                      child: AntigravityFindBar(
                        controller: c,
                        totalMatches: findMatches,
                      ),
                    ),
                  // Ephemeral status pill
                  if (c.statusMessage != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 8,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AntigravityColors.elevatedCard,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AntigravityColors.hairlineBorder),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x88000000),
                                blurRadius: 16,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle_outline_rounded,
                                size: 14,
                                color: AntigravityColors.diffStatAdd,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                c.statusMessage!,
                                style: const TextStyle(
                                  color: AntigravityColors.textPrimary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: c.clearStatus,
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 13,
                                  color: AntigravityColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  // Command Palette Modal (`S17`, `S18`)
                  if (c.isCommandPaletteOpen)
                    AntigravityCommandPaletteModal(controller: c),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCenterConversationArea(AntigravityWorkspaceController c) {
    if (!c.isSplitViewOpen || c.splitConversation == null) {
      return AntigravityConversationStream(controller: c);
    }
    if (c.isSplitHorizontal) {
      return Row(
        children: [
          Expanded(child: AntigravityConversationStream(controller: c)),
          Container(width: 1, color: AntigravityColors.dividerSubtle),
          Expanded(
            child: AntigravityConversationStream(
              controller: c,
              conversationOverride: c.splitConversation,
              isSecondarySplitPane: true,
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        Expanded(child: AntigravityConversationStream(controller: c)),
        Container(height: 1, color: AntigravityColors.dividerSubtle),
        Expanded(
          child: AntigravityConversationStream(
            controller: c,
            conversationOverride: c.splitConversation,
            isSecondarySplitPane: true,
          ),
        ),
      ],
    );
  }
}

/// Single unified `40 px` macOS desktop toolbar across the entire window width (`S01`, `S02`, `S03`).
/// Aligns pixel-for-pixel with the Sidebar (`257 px`) and the `638:1016` Conversation/Side Panel split below.
class _AntigravityUnifiedTopBar extends StatelessWidget {
  const _AntigravityUnifiedTopBar({
    required this.controller,
    this.brandMark,
    this.brandName = "Antigravity",
  });

  final AntigravityWorkspaceController controller;
  final Widget? brandMark;
  final String brandName;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final showSidebar = c.isSidebarOpen && !c.isSidePanelMaximized;
    final conv = c.activeConversation;
    final project = c.projectById(conv.projectId) ?? c.activeProject;

    return Container(
      height: AntigravityLayout.topBarHeight,
      color: AntigravityColors.sidebarAndTitlebar,
      child: Row(
        children: [
          // Zone 1: Left navigation controls aligned with Sidebar when open (`257 px`)
          if (showSidebar)
            SizedBox(
              width: AntigravityLayout.leftSidebarWidth,
              child: Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Row(
                  children: [
                    // 28x28 Brand logo button (`x=14..42`)
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: Center(child: brandMark ?? const AntigravityLogoMark(size: 18)),
                    ),
                    const SizedBox(width: 8),
                    // Uniform 28x28 icon buttons on 32px pitch (`x=50, 82, 114, 146`)
                    _TopBarIconButton(
                      key: const Key("antigravity_sidebar_toggle"),
                      icon: Icons.view_sidebar_outlined,
                      iconSize: 15,
                      tooltip: "Hide Sidebar (⌘B)",
                      onTap: c.toggleSidebar,
                    ),
                    const SizedBox(width: 4),
                    _TopBarIconButton(
                      icon: Icons.arrow_back_rounded,
                      iconSize: 14,
                      tooltip: "Back (⌘[)",
                      enabled: c.canGoBack,
                      onTap: c.goBack,
                    ),
                    const SizedBox(width: 4),
                    _TopBarIconButton(
                      icon: Icons.arrow_forward_rounded,
                      iconSize: 14,
                      tooltip: "Forward (⌘])",
                      enabled: c.canGoForward,
                      onTap: c.goForward,
                    ),
                    const SizedBox(width: 4),
                    _TopBarIconButton(
                      key: const Key("antigravity_sidebar_search"),
                      icon: Icons.search_rounded,
                      iconSize: 15,
                      tooltip: "Search (⌘K)",
                      onTap: () => c.openCommandPalette(CommandPaletteCategory.conversations),
                    ),
                  ],
                ),
              ),
            )
          else
            const SizedBox(width: 8),

          // Zone 2 + Zone 3: Mathematically aligned with the inset rounded card below (`right: 8`)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                children: [
                  // Center Conversation header zone (`flex: 638` when side panel open, `100` otherwise)
                  if (!c.isSidePanelMaximized)
                    Expanded(
                      flex: c.isSidePanelOpen ? AntigravityLayout.conversationSplitFlex : 100,
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: showSidebar ? 7 : 6,
                          right: 7,
                        ),
                        child: Row(
                          children: [
                            // Collapsed-sidebar controls live inline before breadcrumb (`S02`, `S03`)
                            if (!showSidebar) ...[
                              if (!c.isSidePanelOpen) ...[
                                Text(
                                  brandName,
                                  style: const TextStyle(
                                    color: AntigravityColors.textPrimary,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(width: 12),
                              ],
                              _TopBarIconButton(
                                key: const Key("antigravity_sidebar_toggle"),
                                icon: Icons.view_sidebar_outlined,
                                iconSize: 15,
                                tooltip: "Show Sidebar (⌘B)",
                                onTap: c.toggleSidebar,
                              ),
                              if (c.isSidePanelOpen) ...[
                                const SizedBox(width: 4),
                                _TopBarIconButton(
                                  icon: Icons.arrow_back_rounded,
                                  iconSize: 14,
                                  tooltip: "Back (⌘[)",
                                  enabled: c.canGoBack,
                                  onTap: c.goBack,
                                ),
                                const SizedBox(width: 4),
                                _TopBarIconButton(
                                  icon: Icons.arrow_forward_rounded,
                                  iconSize: 14,
                                  tooltip: "Forward (⌘])",
                                  enabled: c.canGoForward,
                                  onTap: c.goForward,
                                ),
                              ],
                              const SizedBox(width: 4),
                              _TopBarIconButton(
                                key: const Key("antigravity_sidebar_search"),
                                icon: Icons.search_rounded,
                                iconSize: 15,
                                tooltip: "Search (⌘K)",
                                onTap: () => c.openCommandPalette(CommandPaletteCategory.conversations),
                              ),
                              const SizedBox(width: 8),
                            ],
                            // Breadcrumb: `[project button] / [Expanded Conversation Title]`
                            Expanded(
                              child: Row(
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(6),
                                    onTap: () => c.openCommandPalette(CommandPaletteCategory.projects),
                                    child: Container(
                                      height: 28,
                                      padding: const EdgeInsets.symmetric(horizontal: 6),
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        project.name,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFFB4B6C0),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.only(left: 3, right: 8),
                                    child: Text(
                                      "/",
                                      style: TextStyle(
                                        color: Color(0xFF5C5D66),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      conv.title,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFEAEAEF),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            // `⋮` Conversation actions menu (`28x28` touch target at `x=828..856`)
                            PopupMenuButton<String>(
                              key: const Key("antigravity_conversation_more_menu"),
                              tooltip: "Conversation actions",
                              padding: EdgeInsets.zero,
                              color: AntigravityColors.elevatedCard,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: const BorderSide(color: AntigravityColors.hairlineBorder),
                              ),
                              onSelected: (value) {
                                switch (value) {
                                  case "review":
                                    c.openReviewTab();
                                  case "split":
                                    c.openSplitView(horizontal: true);
                                  case "find":
                                    c.openFindBar();
                                  case "new":
                                    c.createNewConversation();
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: "review",
                                  height: 34,
                                  child: Text(
                                    "Review Changes",
                                    style: TextStyle(color: AntigravityColors.textBody, fontSize: 12.5),
                                  ),
                                ),
                                PopupMenuItem(
                                  value: "split",
                                  height: 34,
                                  child: Text(
                                    "Split Conversation Right",
                                    style: TextStyle(color: AntigravityColors.textBody, fontSize: 12.5),
                                  ),
                                ),
                                PopupMenuItem(
                                  value: "find",
                                  height: 34,
                                  child: Text(
                                    "Find in Pane (⌘F)",
                                    style: TextStyle(color: AntigravityColors.textBody, fontSize: 12.5),
                                  ),
                                ),
                                PopupMenuItem(
                                  value: "new",
                                  height: 34,
                                  child: Text(
                                    "New Conversation (⌘N)",
                                    style: TextStyle(color: AntigravityColors.textBody, fontSize: 12.5),
                                  ),
                                ),
                              ],
                              child: const SizedBox(
                                width: 28,
                                height: 28,
                                child: Center(
                                  child: Icon(
                                    Icons.more_vert_rounded,
                                    size: 15,
                                    color: AntigravityColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            // Overview toggle button (`28x28` touch target at `x=860..888`)
                            _TopBarIconButton(
                              key: const Key("antigravity_header_overview_btn"),
                              icon: Icons.article_outlined,
                              iconSize: 15,
                              tooltip: "Overview (⌘.)",
                              isActive: c.isOverviewPanelOpen,
                              circularActive: true,
                              onTap: c.toggleOverviewPanel,
                            ),
                            // Show right-side panel toggle here when side panel is closed (`S02`)
                            if (!c.isSidePanelOpen) ...[
                              const SizedBox(width: 4),
                              Tooltip(
                                message: "Show Side Panel (⌘⌥B)",
                                child: InkWell(
                                  key: const Key("antigravity_header_side_panel_btn"),
                                  borderRadius: BorderRadius.circular(6),
                                  onTap: c.toggleSidePanel,
                                  child: SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: Center(
                                      child: Transform.flip(
                                        flipX: true,
                                        child: const Icon(
                                          Icons.view_sidebar_outlined,
                                          size: 15,
                                          color: AntigravityColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  if (c.isSidePanelOpen && !c.isSidePanelMaximized) const SizedBox(width: 1),
                  // Right Side Panel tab strip (`flex: 1016` when side-by-side, `100` when maximized)
                  if (c.isSidePanelOpen)
                    Expanded(
                      flex: c.isSidePanelMaximized ? 100 : AntigravityLayout.sidePanelSplitFlex,
                      child: Row(
                        children: [
                          if (c.isSidePanelMaximized) ...[
                            const SizedBox(width: 6),
                            const SizedBox(
                              width: 28,
                              height: 28,
                              child: Center(child: AntigravityLogoMark(size: 16)),
                            ),
                            const SizedBox(width: 6),
                            _TopBarIconButton(
                              key: const Key("antigravity_sidebar_search"),
                              icon: Icons.search_rounded,
                              iconSize: 15,
                              tooltip: "Search (⌘K)",
                              onTap: () => c.openCommandPalette(CommandPaletteCategory.conversations),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(child: AntigravitySidePanelTabBar(controller: c)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBarIconButton extends StatelessWidget {
  const _TopBarIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconSize = 15.0,
    this.enabled = true,
    this.isActive = false,
    this.circularActive = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double iconSize;
  final bool enabled;
  final bool isActive;
  final bool circularActive;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(circularActive ? 999 : 6),
        onTap: enabled ? onTap : null,
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF25252C) : Colors.transparent,
            borderRadius: BorderRadius.circular(circularActive ? 999 : 6),
          ),
          child: Icon(
            icon,
            size: iconSize,
            color: !enabled
                ? const Color(0xFF42434A)
                : isActive
                    ? AntigravityColors.textPrimary
                    : AntigravityColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
