import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/features/side_panel/antigravity_artifact_viewer.dart";
import "package:antigravity/features/side_panel/antigravity_aux_tabs.dart";
import "package:antigravity/features/side_panel/antigravity_review_pane.dart";
import "package:antigravity/infrastructure/theme/antigravity_icons.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:material_ui/material_ui.dart";

/// Reusable Side Panel tab strip rendered directly inside the unified `40 px` macOS window
/// top bar (`S01`, `S03`, `S04`, `S10`, `S15`).
class AntigravitySidePanelTabBar extends StatelessWidget {
  const AntigravitySidePanelTabBar({
    super.key,
    required this.controller,
  });

  final AntigravityWorkspaceController controller;

  Widget _iconForTab(SidePanelTab tab) {
    return switch (tab.kind) {
      SidePanelTabKind.artifact => const Icon(
          Icons.description_outlined,
          size: 14,
          color: AntigravityColors.textSecondary,
        ),
      SidePanelTabKind.review => const Icon(
          Icons.difference_outlined,
          size: 14,
          color: AntigravityColors.textSecondary,
        ),
      SidePanelTabKind.file => FileTypeBadge(filename: tab.title, size: 12.5),
      SidePanelTabKind.terminal => const Icon(
          Icons.terminal_rounded,
          size: 14,
          color: AntigravityColors.textSecondary,
        ),
      SidePanelTabKind.browser => const AntigravityLogoMark(size: 16, monochrome: false),
      SidePanelTabKind.newTab => const Icon(
          Icons.add_box_outlined,
          size: 14,
          color: AntigravityColors.textMuted,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final activeTab = controller.activeSidePanelTab;

    return Row(
      children: [
        Expanded(
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final tab in controller.sidePanelTabs)
                _SidePanelTabPill(
                  tab: tab,
                  icon: _iconForTab(tab),
                  isActive: tab.id == activeTab?.id,
                  showCloseAlways: controller.sidePanelTabs.length > 1,
                  onSelect: () => controller.selectSidePanelTab(tab.id),
                  onClose: () => controller.closeSidePanelTab(tab.id),
                ),
              // `+` New Tab trigger (`26x28` touch target at `x=1139..1165`)
              Center(
                child: Tooltip(
                  message: "New Tab (⌘T)",
                  child: InkWell(
                    key: const Key("antigravity_side_panel_new_tab"),
                    borderRadius: BorderRadius.circular(6),
                    onTap: controller.openNewTab,
                    child: const SizedBox(
                      width: 26,
                      height: 28,
                      child: Center(
                        child: Icon(Icons.add_rounded, size: 15, color: AntigravityColors.textMuted),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        // Fullscreen corners / Maximize Side Panel icon (`28x28` at `x=1852..1880`)
        Tooltip(
          message: controller.isSidePanelMaximized
              ? "Restore Side Panel (⌘⇧M)"
              : "Maximize Side Panel (⌘⇧M)",
          child: InkWell(
            key: const Key("antigravity_side_panel_maximize"),
            borderRadius: BorderRadius.circular(6),
            onTap: controller.toggleMaximizeSidePanel,
            child: SizedBox(
              width: 28,
              height: 28,
              child: Center(
                child: Icon(
                  controller.isSidePanelMaximized
                      ? Icons.fullscreen_exit_rounded
                      : Icons.crop_free_rounded,
                  size: 15,
                  color: AntigravityColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        // Right Side Panel Toggle icon (`28x28` at `x=1884..1912`, flush with workspace card right edge)
        Tooltip(
          message: "Hide Side Panel (⌘⌥B)",
          child: InkWell(
            key: const Key("antigravity_side_panel_close"),
            borderRadius: BorderRadius.circular(6),
            onTap: controller.toggleSidePanel,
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
    );
  }
}

/// Right-hand Tabbed Side Panel body housing Artifacts, Review Changes, Files, Terminal, Browser,
/// and New Tab directly inside the inset rounded workspace surface (`S01`, `S03`, `S10`, `S15`).
class AntigravitySidePanel extends StatelessWidget {
  const AntigravitySidePanel({
    super.key,
    required this.controller,
  });

  final AntigravityWorkspaceController controller;

  Widget _buildTabContent(SidePanelTab? tab) {
    if (tab == null) {
      return AntigravityNewTabView(controller: controller);
    }
    switch (tab.kind) {
      case SidePanelTabKind.artifact:
        final artifact = tab.artifactId == null ? null : controller.artifactById(tab.artifactId!);
        if (artifact == null) {
          return AntigravityNewTabView(controller: controller);
        }
        return AntigravityArtifactViewer(
          key: ValueKey("artifact_viewer_${artifact.id}"),
          controller: controller,
          artifact: artifact,
        );
      case SidePanelTabKind.review:
        return AntigravityReviewPane(controller: controller);
      case SidePanelTabKind.file:
        return AntigravityFileTabView(
          controller: controller,
          filePath: tab.filePath ?? tab.title,
        );
      case SidePanelTabKind.terminal:
        return AntigravityTerminalTabView(controller: controller);
      case SidePanelTabKind.browser:
        return AntigravityBrowserTabView(
          url: tab.browserUrl ?? "https://antigravity.google",
          controller: controller,
        );
      case SidePanelTabKind.newTab:
        return AntigravityNewTabView(controller: controller);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeTab = controller.activeSidePanelTab;

    return ColoredBox(
      key: const Key("antigravity_side_panel"),
      color: AntigravityColors.canvasPrimary,
      child: _buildTabContent(activeTab),
    );
  }
}

class _SidePanelTabPill extends StatefulWidget {
  const _SidePanelTabPill({
    required this.tab,
    required this.icon,
    required this.isActive,
    required this.showCloseAlways,
    required this.onSelect,
    required this.onClose,
  });

  final SidePanelTab tab;
  final Widget icon;
  final bool isActive;
  final bool showCloseAlways;
  final VoidCallback onSelect;
  final VoidCallback onClose;

  @override
  State<_SidePanelTabPill> createState() => _SidePanelTabPillState();
}

class _SidePanelTabPillState extends State<_SidePanelTabPill> {
  var _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final showClose = _isHovering || widget.showCloseAlways;
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(right: 2),
        child: MouseRegion(
          onEnter: (_) => setState(() => _isHovering = true),
          onExit: (_) => setState(() => _isHovering = false),
          child: InkWell(
            key: Key("antigravity_tab_${widget.tab.id}"),
            borderRadius: BorderRadius.circular(7),
            onTap: widget.onSelect,
            child: Container(
              height: 29,
              constraints: const BoxConstraints(minWidth: 140, maxWidth: 241),
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                color: widget.isActive
                    ? AntigravityColors.activeTabPill
                    : _isHovering
                        ? const Color(0xFF18181D)
                        : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
                border: widget.isActive
                    ? Border.all(color: const Color(0xFF28282E))
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  widget.icon,
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      widget.tab.title,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: widget.isActive
                            ? const Color(0xFFEAEAEF)
                            : AntigravityColors.textMuted,
                        fontSize: 12.5,
                        fontWeight: widget.isActive ? FontWeight.w500 : FontWeight.w400,
                        fontStyle: widget.tab.isPreview ? FontStyle.italic : FontStyle.normal,
                      ),
                    ),
                  ),
                  if (showClose) ...[
                    const SizedBox(width: 6),
                    InkWell(
                      key: Key("antigravity_tab_close_${widget.tab.id}"),
                      borderRadius: BorderRadius.circular(4),
                      onTap: widget.onClose,
                      child: const Icon(
                        Icons.close_rounded,
                        size: 12,
                        color: AntigravityColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
