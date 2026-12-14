import "package:material_ui/material_ui.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

/// Unified `40 px` macOS desktop window header & Chrome-style tab bar (`S01`, `S05`, `S06`).
///
/// Houses:
/// - macOS traffic-lights slot + Left Sidebar tab icons & `◧` toggle
/// - Multi-pane tab strips with seamless `10 px` rounded active tabs, pinned pushpins, `+` new tab, and `⌄` dropdown
/// - Right Sidebar tab icons & `◨` toggle
class ObsidianTabBar extends StatelessWidget {
  const ObsidianTabBar({
    super.key,
    required this.theme,
    required this.panes,
    required this.activePaneId,
    required this.notesById,
    required this.isLeftSidebarOpen,
    required this.leftSidebarWidth,
    required this.activeLeftSidebarTab,
    required this.isRightSidebarOpen,
    required this.rightSidebarWidth,
    required this.activeRightSidebarTab,
    required this.isRibbonVisible,
    required this.isStackedTabs,
    required this.canReopenClosedTab,
    required this.showWindowTrafficLights,
    required this.onToggleLeftSidebar,
    required this.onSelectLeftSidebarTab,
    required this.onToggleRightSidebar,
    required this.onSelectRightSidebarTab,
    required this.onSelectTab,
    required this.onCloseTab,
    required this.onNewTab,
    required this.onTogglePinTab,
    required this.onDuplicateTab,
    required this.onCloseOtherTabs,
    required this.onSplitRight,
    required this.onToggleStackedTabs,
    required this.onReopenClosedTab,
  });

  final ObsidianThemeData theme;
  final List<ObsidianPaneGroup> panes;
  final String activePaneId;
  final Map<String, ObsidianNote> notesById;
  final bool isLeftSidebarOpen;
  final double leftSidebarWidth;
  final ObsidianLeftSidebarTab activeLeftSidebarTab;
  final bool isRightSidebarOpen;
  final double rightSidebarWidth;
  final ObsidianRightSidebarTab activeRightSidebarTab;
  final bool isRibbonVisible;
  final bool isStackedTabs;
  final bool canReopenClosedTab;
  final bool showWindowTrafficLights;

  final VoidCallback onToggleLeftSidebar;
  final ValueChanged<ObsidianLeftSidebarTab> onSelectLeftSidebarTab;
  final VoidCallback onToggleRightSidebar;
  final ValueChanged<ObsidianRightSidebarTab> onSelectRightSidebarTab;
  final void Function(String paneId, String tabId) onSelectTab;
  final void Function(String paneId, String tabId) onCloseTab;
  final ValueChanged<String> onNewTab;
  final void Function(String paneId, String tabId) onTogglePinTab;
  final void Function(String paneId, String tabId) onDuplicateTab;
  final void Function(String paneId, String tabId) onCloseOtherTabs;
  final ValueChanged<String> onSplitRight;
  final VoidCallback onToggleStackedTabs;
  final VoidCallback onReopenClosedTab;

  @override
  Widget build(BuildContext context) {
    final leftHeaderWidth = isLeftSidebarOpen
        ? leftSidebarWidth + (isRibbonVisible ? ObsidianThemeData.ribbonWidth : 0.0)
        : (showWindowTrafficLights ? 112.0 : 48.0) + (isRibbonVisible ? ObsidianThemeData.ribbonWidth : 0.0);

    return SizedBox(
      height: ObsidianThemeData.windowHeaderHeight,
      child: ColoredBox(
        color: theme.tabBarStrip,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left section: Traffic lights + Left Sidebar controls
            SizedBox(
              width: leftHeaderWidth,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: isLeftSidebarOpen ? theme.sidebarSurface : theme.tabBarStrip,
                  border: Border(
                    bottom: BorderSide(color: theme.divider, width: 1),
                    right: isLeftSidebarOpen ? BorderSide(color: theme.divider, width: 1) : BorderSide.none,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      if (showWindowTrafficLights) ...[
                        const _MacTrafficLights(),
                        const SizedBox(width: 12),
                      ],
                      _HeaderIconButton(
                        key: const ValueKey("obsidian-toggle-left-sidebar"),
                        icon: Icons.view_sidebar_outlined,
                        tooltip: "Toggle left sidebar",
                        isActive: isLeftSidebarOpen,
                        theme: theme,
                        onTap: onToggleLeftSidebar,
                      ),
                      if (isLeftSidebarOpen) ...[
                        const SizedBox(width: 4),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _HeaderIconButton(
                                key: const ValueKey("obsidian-left-tab-files"),
                                icon: Icons.folder_outlined,
                                tooltip: "Files",
                                isActive: activeLeftSidebarTab == ObsidianLeftSidebarTab.files,
                                theme: theme,
                                onTap: () => onSelectLeftSidebarTab(ObsidianLeftSidebarTab.files),
                              ),
                              const SizedBox(width: 2),
                              _HeaderIconButton(
                                key: const ValueKey("obsidian-left-tab-search"),
                                icon: Icons.search,
                                tooltip: "Search (⌘⇧F)",
                                isActive: activeLeftSidebarTab == ObsidianLeftSidebarTab.search,
                                theme: theme,
                                onTap: () => onSelectLeftSidebarTab(ObsidianLeftSidebarTab.search),
                              ),
                              const SizedBox(width: 2),
                              _HeaderIconButton(
                                key: const ValueKey("obsidian-left-tab-bookmarks"),
                                icon: Icons.bookmark_border,
                                tooltip: "Bookmarks",
                                isActive: activeLeftSidebarTab == ObsidianLeftSidebarTab.bookmarks,
                                theme: theme,
                                onTap: () => onSelectLeftSidebarTab(ObsidianLeftSidebarTab.bookmarks),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Center section: One tab strip per pane group (or unified stacked header)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < panes.length; i++) ...[
                    if (i > 0)
                      SizedBox(
                        width: 1,
                        child: ColoredBox(color: theme.divider),
                      ),
                    Expanded(
                      child: _PaneTabStrip(
                        pane: panes[i],
                        isActivePane: panes[i].id == activePaneId,
                        theme: theme,
                        notesById: notesById,
                        isStackedTabs: isStackedTabs && panes.length == 1,
                        canReopenClosedTab: canReopenClosedTab,
                        onSelectTab: (tabId) => onSelectTab(panes[i].id, tabId),
                        onCloseTab: (tabId) => onCloseTab(panes[i].id, tabId),
                        onNewTab: () => onNewTab(panes[i].id),
                        onTogglePinTab: (tabId) => onTogglePinTab(panes[i].id, tabId),
                        onDuplicateTab: (tabId) => onDuplicateTab(panes[i].id, tabId),
                        onCloseOtherTabs: (tabId) => onCloseOtherTabs(panes[i].id, tabId),
                        onSplitRight: () => onSplitRight(panes[i].id),
                        onToggleStackedTabs: onToggleStackedTabs,
                        onReopenClosedTab: onReopenClosedTab,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Right section: Right Sidebar tabs & toggle
            SizedBox(
              width: isRightSidebarOpen ? rightSidebarWidth : 44,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: isRightSidebarOpen ? theme.sidebarSurface : theme.tabBarStrip,
                  border: Border(
                    bottom: BorderSide(color: theme.divider, width: 1),
                    left: isRightSidebarOpen ? BorderSide(color: theme.divider, width: 1) : BorderSide.none,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (isRightSidebarOpen) ...[
                        _HeaderIconButton(
                          key: const ValueKey("obsidian-right-tab-outline"),
                          icon: Icons.format_list_bulleted,
                          tooltip: "Outline",
                          isActive: activeRightSidebarTab == ObsidianRightSidebarTab.outline,
                          theme: theme,
                          onTap: () => onSelectRightSidebarTab(ObsidianRightSidebarTab.outline),
                        ),
                        const SizedBox(width: 2),
                        _HeaderIconButton(
                          key: const ValueKey("obsidian-right-tab-backlinks"),
                          icon: Icons.link,
                          tooltip: "Backlinks",
                          isActive: activeRightSidebarTab == ObsidianRightSidebarTab.backlinks,
                          theme: theme,
                          onTap: () => onSelectRightSidebarTab(ObsidianRightSidebarTab.backlinks),
                        ),
                        const SizedBox(width: 2),
                        _HeaderIconButton(
                          key: const ValueKey("obsidian-right-tab-tags"),
                          icon: Icons.tag,
                          tooltip: "Tags",
                          isActive: activeRightSidebarTab == ObsidianRightSidebarTab.tags,
                          theme: theme,
                          onTap: () => onSelectRightSidebarTab(ObsidianRightSidebarTab.tags),
                        ),
                        const SizedBox(width: 2),
                        _HeaderIconButton(
                          key: const ValueKey("obsidian-right-tab-footnotes"),
                          icon: Icons.notes,
                          tooltip: "Footnotes",
                          isActive: activeRightSidebarTab == ObsidianRightSidebarTab.footnotes,
                          theme: theme,
                          onTap: () => onSelectRightSidebarTab(ObsidianRightSidebarTab.footnotes),
                        ),
                        const Spacer(),
                      ],
                      _HeaderIconButton(
                        key: const ValueKey("obsidian-toggle-right-sidebar"),
                        icon: Icons.view_sidebar,
                        tooltip: "Toggle right sidebar",
                        isActive: isRightSidebarOpen,
                        theme: theme,
                        onTap: onToggleRightSidebar,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaneTabStrip extends StatelessWidget {
  const _PaneTabStrip({
    required this.pane,
    required this.isActivePane,
    required this.theme,
    required this.notesById,
    required this.isStackedTabs,
    required this.canReopenClosedTab,
    required this.onSelectTab,
    required this.onCloseTab,
    required this.onNewTab,
    required this.onTogglePinTab,
    required this.onDuplicateTab,
    required this.onCloseOtherTabs,
    required this.onSplitRight,
    required this.onToggleStackedTabs,
    required this.onReopenClosedTab,
  });

  final ObsidianPaneGroup pane;
  final bool isActivePane;
  final ObsidianThemeData theme;
  final Map<String, ObsidianNote> notesById;
  final bool isStackedTabs;
  final bool canReopenClosedTab;
  final ValueChanged<String> onSelectTab;
  final ValueChanged<String> onCloseTab;
  final VoidCallback onNewTab;
  final ValueChanged<String> onTogglePinTab;
  final ValueChanged<String> onDuplicateTab;
  final ValueChanged<String> onCloseOtherTabs;
  final VoidCallback onSplitRight;
  final VoidCallback onToggleStackedTabs;
  final VoidCallback onReopenClosedTab;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Bottom hairline under the tab bar strip (covered seamlessly by the active tab)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 1,
          child: ColoredBox(color: theme.divider),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 6, right: 6, top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!isStackedTabs)
                      Flexible(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < pane.tabs.length; i++)
                                _ObsidianTabItem(
                                  tab: pane.tabs[i],
                                  title: notesById[pane.tabs[i].noteId]?.title ?? "Untitled",
                                  isActive: pane.tabs[i].id == pane.activeTabId,
                                  isActivePane: isActivePane,
                                  showTrailingDivider:
                                      pane.tabs[i].id != pane.activeTabId &&
                                      (i + 1 >= pane.tabs.length || pane.tabs[i + 1].id != pane.activeTabId),
                                  theme: theme,
                                  onSelect: () => onSelectTab(pane.tabs[i].id),
                                  onClose: () => onCloseTab(pane.tabs[i].id),
                                  onTogglePin: () => onTogglePinTab(pane.tabs[i].id),
                                  onDuplicate: () => onDuplicateTab(pane.tabs[i].id),
                                  onCloseOthers: () => onCloseOtherTabs(pane.tabs[i].id),
                                  onSplitRight: onSplitRight,
                                ),
                            ],
                          ),
                        ),
                      ),

                    // New tab (+) button
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 5),
                      child: _HeaderIconButton(
                        key: ValueKey("obsidian-new-tab-${pane.id}"),
                        icon: Icons.add,
                        tooltip: "New tab (⌘T)",
                        isActive: false,
                        theme: theme,
                        onTap: onNewTab,
                      ),
                    ),
                  ],
                ),
              ),

              // Tab overflow & Stack tabs dropdown (⌄)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: PopupMenuButton<String>(
                  key: ValueKey("obsidian-tab-menu-${pane.id}"),
                  tooltip: "Tab options",
                  color: theme.contextMenuSurface,
                  elevation: 8,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(color: theme.divider, width: 1),
                  ),
                  onSelected: (value) {
                    if (value == "stack") {
                      onToggleStackedTabs();
                    } else if (value == "split") {
                      onSplitRight();
                    } else if (value == "reopen") {
                      onReopenClosedTab();
                    } else if (value.startsWith("tab:")) {
                      onSelectTab(value.substring(4));
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem<String>(
                      key: const ValueKey("obsidian-tab-menu-stack"),
                      value: "stack",
                      height: 32,
                      child: Row(
                        children: [
                          Icon(
                            isStackedTabs ? Icons.check : Icons.view_carousel_outlined,
                            size: 15,
                            color: isStackedTabs ? theme.accent : theme.mutedText,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              isStackedTabs ? "Unstack tabs" : "Stack tabs",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13, color: theme.bodyInk),
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
                      key: const ValueKey("obsidian-tab-menu-split"),
                      value: "split",
                      height: 32,
                      child: Row(
                        children: [
                          Icon(Icons.vertical_split_outlined, size: 15, color: theme.mutedText),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              "Split right",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13, color: theme.bodyInk),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (canReopenClosedTab)
                      PopupMenuItem<String>(
                        key: const ValueKey("obsidian-tab-menu-reopen"),
                        value: "reopen",
                        height: 32,
                        child: Row(
                          children: [
                            Icon(Icons.history, size: 15, color: theme.mutedText),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                "Reopen closed tab",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 13, color: theme.bodyInk),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const PopupMenuDivider(height: 8),
                    for (final tab in pane.tabs)
                      PopupMenuItem<String>(
                        key: ValueKey("obsidian-tab-menu-tab-${tab.id}"),
                        value: "tab:${tab.id}",
                        height: 30,
                        child: Row(
                          children: [
                            Icon(
                              tab.id == pane.activeTabId ? Icons.check : Icons.description_outlined,
                              size: 14,
                              color: tab.id == pane.activeTabId ? theme.accent : theme.mutedText,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                notesById[tab.noteId]?.title ?? "Untitled",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 13, color: theme.bodyInk),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  child: SizedBox(
                    width: 26,
                    height: 26,
                    child: Center(
                      child: Icon(Icons.keyboard_arrow_down, size: 16, color: theme.mutedText),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ObsidianTabItem extends StatefulWidget {
  const _ObsidianTabItem({
    required this.tab,
    required this.title,
    required this.isActive,
    required this.isActivePane,
    required this.showTrailingDivider,
    required this.theme,
    required this.onSelect,
    required this.onClose,
    required this.onTogglePin,
    required this.onDuplicate,
    required this.onCloseOthers,
    required this.onSplitRight,
  });

  final ObsidianEditorTab tab;
  final String title;
  final bool isActive;
  final bool isActivePane;
  final bool showTrailingDivider;
  final ObsidianThemeData theme;
  final VoidCallback onSelect;
  final VoidCallback onClose;
  final VoidCallback onTogglePin;
  final VoidCallback onDuplicate;
  final VoidCallback onCloseOthers;
  final VoidCallback onSplitRight;

  @override
  State<_ObsidianTabItem> createState() => _ObsidianTabItemState();
}

class _ObsidianTabItemState extends State<_ObsidianTabItem> {
  var _isHovering = false;

  Future<void> _showContextMenu(Offset globalPosition) async {
    final choice = await showMenu<String>(
      context: context,
      color: widget.theme.contextMenuSurface,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: widget.theme.divider, width: 1),
      ),
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        globalPosition.dx + 1,
        globalPosition.dy + 1,
      ),
      items: [
        PopupMenuItem<String>(
          value: "pin",
          height: 30,
          child: Text(
            widget.tab.isPinned ? "Unpin" : "Pin",
            style: TextStyle(fontSize: 13, color: widget.theme.bodyInk),
          ),
        ),
        PopupMenuItem<String>(
          value: "split",
          height: 30,
          child: Text("Split right", style: TextStyle(fontSize: 13, color: widget.theme.bodyInk)),
        ),
        PopupMenuItem<String>(
          value: "duplicate",
          height: 30,
          child: Text("Duplicate tab", style: TextStyle(fontSize: 13, color: widget.theme.bodyInk)),
        ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<String>(
          value: "close",
          height: 30,
          child: Text("Close", style: TextStyle(fontSize: 13, color: widget.theme.bodyInk)),
        ),
        PopupMenuItem<String>(
          value: "close_others",
          height: 30,
          child: Text("Close others", style: TextStyle(fontSize: 13, color: widget.theme.bodyInk)),
        ),
      ],
    );

    if (choice == "pin") {
      widget.onTogglePin();
    } else if (choice == "split") {
      widget.onSplitRight();
    } else if (choice == "duplicate") {
      widget.onDuplicate();
    } else if (choice == "close") {
      widget.onClose();
    } else if (choice == "close_others") {
      widget.onCloseOthers();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final isActive = widget.isActive;
    final tabWidth = widget.tab.isPinned ? 136.0 : 186.0;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: GestureDetector(
        key: ValueKey("obsidian-tab-${widget.tab.id}"),
        onTap: widget.onSelect,
        onSecondaryTapDown: (details) => _showContextMenu(details.globalPosition),
        child: SizedBox(
          width: tabWidth,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isActive
                        ? theme.tabActiveSurface
                        : (_isHovering ? theme.sidebarHoverPill.withValues(alpha: 0.65) : Colors.transparent),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                    border: isActive
                        ? Border(
                            top: BorderSide(color: theme.divider, width: 1),
                            left: BorderSide(color: theme.divider, width: 1),
                            right: BorderSide(color: theme.divider, width: 1),
                          )
                        : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 10, right: 6),
                    child: Row(
                      children: [
                        Icon(
                          widget.tab.viewMode.isReading ? Icons.menu_book_outlined : Icons.description_outlined,
                          size: 13.5,
                          color: isActive && widget.isActivePane ? theme.mutedText : theme.faintText,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: isActive ? FontWeight.w500 : FontWeight.w400,
                              color: isActive ? theme.headingInk : theme.mutedText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        if (widget.tab.isPinned)
                          GestureDetector(
                            onTap: widget.onTogglePin,
                            child: Tooltip(
                              message: "Unpin tab",
                              child: Icon(Icons.push_pin, size: 13, color: theme.accent),
                            ),
                          )
                        else if (isActive || _isHovering)
                          GestureDetector(
                            key: ValueKey("obsidian-close-tab-${widget.tab.id}"),
                            onTap: widget.onClose,
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: Center(
                                child: Icon(Icons.close, size: 13, color: theme.mutedText),
                              ),
                            ),
                          )
                        else
                          const SizedBox(width: 18),
                      ],
                    ),
                  ),
                ),
              ),
              if (widget.showTrailingDivider)
                Center(
                  child: SizedBox(
                    width: 1,
                    height: 16,
                    child: ColoredBox(color: theme.divider),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatefulWidget {
  const _HeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.isActive,
    required this.theme,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool isActive;
  final ObsidianThemeData theme;
  final VoidCallback onTap;

  @override
  State<_HeaderIconButton> createState() => _HeaderIconButtonState();
}

class _HeaderIconButtonState extends State<_HeaderIconButton> {
  var _hovering = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isActive
        ? widget.theme.sidebarActivePill
        : (_hovering ? widget.theme.sidebarHoverPill : Colors.transparent);

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: SizedBox(
            width: 26,
            height: 26,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Center(
                child: Icon(
                  widget.icon,
                  size: 16,
                  color: widget.isActive ? widget.theme.headingInk : widget.theme.mutedText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MacTrafficLights extends StatelessWidget {
  const _MacTrafficLights();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _TrafficDot(color: Color(0xFFFF5F56)),
        SizedBox(width: 8),
        _TrafficDot(color: Color(0xFFFFBD2E)),
        SizedBox(width: 8),
        _TrafficDot(color: Color(0xFF27C93F)),
      ],
    );
  }
}

class _TrafficDot extends StatelessWidget {
  const _TrafficDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 12,
      height: 12,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0x26000000), width: 0.5),
        ),
      ),
    );
  }
}
