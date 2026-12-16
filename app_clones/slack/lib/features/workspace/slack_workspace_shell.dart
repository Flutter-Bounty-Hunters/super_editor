import "dart:async";

import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/domain/slack_workspace_controller.dart";
import "package:slack/features/composer/slack_message_composer.dart";
import "package:slack/features/workspace/slack_message_feed.dart";
import "package:slack/features/workspace/slack_secondary_views.dart";
import "package:slack/features/workspace/slack_sidebar.dart";
import "package:slack/features/workspace/slack_thread_panel.dart";
import "package:slack/infrastructure/overlays/slack_modals.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";

/// Authentic Dual-Sidebar Slack Desktop 4.53.304 Workspace Shell (`S01`, `S02`, `S08`, `S16`).
///
/// Zero invented showcase chrome: contains only genuine Slack Top Titlebar,
/// 70 px Primary Nav Rail, 240 px Channel Sidebar, Center Channel/View Pane,
/// and conditional right-hand Thread Side Panel.
class SlackWorkspaceShell extends StatefulWidget {
  const SlackWorkspaceShell({
    super.key,
    required this.controller,
    this.onMainComposerReady,
  });

  final SlackWorkspaceController controller;
  final ValueChanged<SlackComposerHandle>? onMainComposerReady;

  @override
  State<SlackWorkspaceShell> createState() => _SlackWorkspaceShellState();
}

class _SlackWorkspaceShellState extends State<SlackWorkspaceShell> {
  Timer? _toastTimer;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (widget.controller.toastMessage != null) {
      _toastTimer?.cancel();
      _toastTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) {
          widget.controller.clearToast();
        }
      });
    }
  }

  void _openQuickSwitcher() {
    unawaited(showSlackQuickSwitcherDialog(context, widget.controller));
  }

  void _openPreferences() {
    unawaited(showSlackPreferencesDialog(context, widget.controller));
  }

  void _openShortcuts() {
    unawaited(showSlackShortcutsDialog(context));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final palette = widget.controller.palette;
        final ctrl = widget.controller;
        final showChannelView =
            (ctrl.navSection == SlackNavSection.home && ctrl.homeSubView == SlackHomeSubView.channel) ||
                ctrl.navSection == SlackNavSection.dms;

        return SlackTheme(
          palette: palette,
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.keyK, meta: true): _openQuickSwitcher,
              const SingleActivator(LogicalKeyboardKey.keyK, control: true): _openQuickSwitcher,
              const SingleActivator(LogicalKeyboardKey.keyG, meta: true): _openQuickSwitcher,
              const SingleActivator(LogicalKeyboardKey.slash, meta: true): _openShortcuts,
              const SingleActivator(LogicalKeyboardKey.comma, meta: true): _openPreferences,
              const SingleActivator(LogicalKeyboardKey.comma, control: true): _openPreferences,
              const SingleActivator(LogicalKeyboardKey.arrowUp, alt: true): () =>
                  ctrl.selectAdjacentChannel(delta: -1),
              const SingleActivator(LogicalKeyboardKey.arrowDown, alt: true): () =>
                  ctrl.selectAdjacentChannel(delta: 1),
              const SingleActivator(LogicalKeyboardKey.escape, shift: true):
                  ctrl.markAllChannelsRead,
            },
            child: Scaffold(
              backgroundColor: palette.topTitlebarBg,
              body: Stack(
                children: [
                  Column(
                    children: [
                      // 1. Top Aubergine Titlebar (`40 px`, `S01`, `S02`)
                      _buildTopTitlebar(palette, ctrl),

                      // 2. Main Body: Primary Nav Rail + Rounded Workspace Shell (Sidebar + Channel + Thread)
                      Expanded(
                        child: Row(
                          children: [
                            SlackPrimaryNavRail(
                              controller: ctrl,
                              onOpenQuickSwitcher: _openQuickSwitcher,
                              onOpenPreferences: _openPreferences,
                              onOpenShortcuts: _openShortcuts,
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 4, bottom: 4),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Row(
                                    children: [
                                      SlackChannelSidebar(
                                        controller: ctrl,
                                        onOpenQuickSwitcher: _openQuickSwitcher,
                                        onOpenPreferences: _openPreferences,
                                      ),
                                      Expanded(
                                        child: showChannelView
                                            ? SlackChannelView(
                                                controller: ctrl,
                                                onOpenQuickSwitcher: _openQuickSwitcher,
                                                onOpenShortcutsModal: _openShortcuts,
                                                onOpenPreferences: _openPreferences,
                                                onMainComposerReady: widget.onMainComposerReady,
                                              )
                                            : SlackSecondaryView(controller: ctrl),
                                      ),
                                      if (ctrl.isThreadPanelOpen)
                                        SlackThreadPanel(controller: ctrl),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Subtle Slack bottom-center status toast when actions occur
                  if (ctrl.toastMessage != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 18,
                      child: IgnorePointer(
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1D1C1D),
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x33000000),
                                  blurRadius: 10,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Text(
                              ctrl.toastMessage!,
                              style: const TextStyle(
                                fontFamily: SlackTypography.primaryFontFamily,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopTitlebar(SlackPalette palette, SlackWorkspaceController ctrl) {
    return ColoredBox(
      color: palette.topTitlebarBg,
      child: SizedBox(
        height: SlackLayout.topTitlebarHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              // History navigation controls (Back / Forward / History, `S01`, `S02`)
              SizedBox(
                width: SlackLayout.primaryNavRailWidth - 14 + SlackLayout.channelSidebarWidth - 20,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Tooltip(
                      message: "Back",
                      child: IconButton(
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(5),
                        onPressed: ctrl.canGoBack ? ctrl.goBack : null,
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          size: 17,
                          color: ctrl.canGoBack
                              ? Colors.white.withValues(alpha: 0.9)
                              : Colors.white.withValues(alpha: 0.35),
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Tooltip(
                      message: "Forward",
                      child: IconButton(
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(5),
                        onPressed: ctrl.canGoForward ? ctrl.goForward : null,
                        icon: Icon(
                          Icons.arrow_forward_rounded,
                          size: 17,
                          color: ctrl.canGoForward
                              ? Colors.white.withValues(alpha: 0.9)
                              : Colors.white.withValues(alpha: 0.35),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Tooltip(
                      message: "History",
                      child: IconButton(
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(5),
                        onPressed: _openQuickSwitcher,
                        icon: Icon(
                          Icons.history_rounded,
                          size: 17,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 14),

              // Centered translucent `#754B78` Search bar (`S01`, `S02`)
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 660),
                    child: InkWell(
                      onTap: _openQuickSwitcher,
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        height: 27,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: palette.searchBarFill,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.search_rounded,
                              size: 15,
                              color: Colors.white.withValues(alpha: 0.82),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "Search ${ctrl.workspaceName}",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: SlackTypography.primaryFontFamily,
                                  fontSize: 13,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                            ),
                            Text(
                              "⌘K",
                              style: TextStyle(
                                fontFamily: SlackTypography.primaryFontFamily,
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // Right Help (`?`) icon -> Keyboard shortcuts (`S01`)
              Tooltip(
                message: "Keyboard shortcuts (⌘/)",
                child: IconButton(
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(5),
                  onPressed: _openShortcuts,
                  icon: Icon(
                    Icons.help_outline_rounded,
                    size: 18,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
