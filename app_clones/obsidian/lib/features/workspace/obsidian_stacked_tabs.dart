import "package:material_ui/material_ui.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

/// Andy Matuschak–style **Stacked Tabs** workspace mode (`S07`, `C02`):
/// - Each tab has a `40 px` vertical spine (`×`, file icon, 90°-rotated title reading downward)
/// - The active tab expands to reveal its full `700 px`–width editor pane with a soft left drop shadow
/// - Clicking any spine brings that note into active focus cleanly
class ObsidianStackedTabsView extends StatelessWidget {
  const ObsidianStackedTabsView({
    super.key,
    required this.theme,
    required this.pane,
    required this.notesById,
    required this.onSelectTab,
    required this.onCloseTab,
    required this.activePaneBuilder,
  });

  final ObsidianThemeData theme;
  final ObsidianPaneGroup pane;
  final Map<String, ObsidianNote> notesById;
  final ValueChanged<String> onSelectTab;
  final ValueChanged<String> onCloseTab;
  final Widget Function(ObsidianEditorTab tab, ObsidianNote note) activePaneBuilder;

  @override
  Widget build(BuildContext context) {
    final activeIndex = pane.tabs.indexWhere((t) => t.id == pane.activeTabId);
    final resolvedActiveIndex = activeIndex >= 0 ? activeIndex : 0;

    return ColoredBox(
      key: const ValueKey("obsidian-stacked-tabs-view"),
      color: theme.editorCanvas,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final totalSpinesWidth = pane.tabs.length * ObsidianThemeData.stackedTabSpineWidth;
          final availableForActive = (constraints.maxWidth - totalSpinesWidth).clamp(
            300.0,
            ObsidianThemeData.stackedTabPaneWidth + 120.0,
          );
          final useHorizontalScroll =
              totalSpinesWidth + availableForActive > constraints.maxWidth + 1.0;

          final content = Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < pane.tabs.length; i++) ...[
                _StackedTabSpine(
                  tab: pane.tabs[i],
                  title: notesById[pane.tabs[i].noteId]?.title ?? "Untitled",
                  isActive: i == resolvedActiveIndex,
                  hasLeftNeighbor: i > 0,
                  hasRightNeighbor: i < pane.tabs.length - 1,
                  theme: theme,
                  onTap: () => onSelectTab(pane.tabs[i].id),
                  onClose: () => onCloseTab(pane.tabs[i].id),
                ),
                if (i == resolvedActiveIndex)
                  Expanded(
                    flex: useHorizontalScroll ? 0 : 1,
                    child: SizedBox(
                      width: useHorizontalScroll ? availableForActive : null,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.editorCanvas,
                          border: Border(
                            right: i < pane.tabs.length - 1
                                ? BorderSide(color: theme.divider, width: 1)
                                : BorderSide.none,
                          ),
                        ),
                        child: _buildActiveContent(pane.tabs[i]),
                      ),
                    ),
                  ),
              ],
            ],
          );

          if (!useHorizontalScroll) {
            return content;
          }

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              height: constraints.maxHeight,
              child: content,
            ),
          );
        },
      ),
    );
  }

  Widget _buildActiveContent(ObsidianEditorTab tab) {
    final note = notesById[tab.noteId];
    if (note == null) {
      return const SizedBox.shrink();
    }
    return activePaneBuilder(tab, note);
  }
}

class _StackedTabSpine extends StatefulWidget {
  const _StackedTabSpine({
    required this.tab,
    required this.title,
    required this.isActive,
    required this.hasLeftNeighbor,
    required this.hasRightNeighbor,
    required this.theme,
    required this.onTap,
    required this.onClose,
  });

  final ObsidianEditorTab tab;
  final String title;
  final bool isActive;
  final bool hasLeftNeighbor;
  final bool hasRightNeighbor;
  final ObsidianThemeData theme;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  State<_StackedTabSpine> createState() => _StackedTabSpineState();
}

class _StackedTabSpineState extends State<_StackedTabSpine> {
  var _hovering = false;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final bg = widget.isActive
        ? theme.editorCanvas
        : (_hovering ? theme.sidebarHoverPill : theme.sidebarSurface);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        key: ValueKey("obsidian-stacked-spine-${widget.tab.id}"),
        onTap: widget.onTap,
        child: SizedBox(
          width: ObsidianThemeData.stackedTabSpineWidth,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: bg,
              border: Border(
                left: widget.isActive && widget.hasLeftNeighbor
                    ? BorderSide(color: theme.divider, width: 1)
                    : BorderSide.none,
                right: widget.isActive
                    ? BorderSide.none
                    : BorderSide(color: theme.divider, width: 1),
              ),
              boxShadow: [
                if (widget.hasLeftNeighbor)
                  BoxShadow(
                    color: widget.isActive
                        ? (theme.isDark ? const Color(0x55000000) : const Color(0x1C000000))
                        : (theme.isDark ? const Color(0x28000000) : const Color(0x0D000000)),
                    blurRadius: widget.isActive ? 14 : 8,
                    offset: Offset(widget.isActive ? -4 : -2, 0),
                  ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: widget.onClose,
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: Center(
                        child: Icon(
                          widget.tab.isPinned ? Icons.push_pin : Icons.close,
                          size: 14,
                          color: widget.tab.isPinned ? theme.accent : theme.mutedText,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Icon(
                    Icons.description_outlined,
                    size: 15,
                    color: widget.isActive ? theme.accent : theme.faintText,
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: RotatedBox(
                        quarterTurns: 1,
                        child: Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: widget.isActive ? FontWeight.w600 : FontWeight.w400,
                            color: widget.isActive ? theme.headingInk : theme.mutedText,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
