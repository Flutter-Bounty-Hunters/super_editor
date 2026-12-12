import "package:bear/infrastructure/notes/bear_note.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:cupertino_ui/cupertino_ui.dart" show CupertinoIcons;
import "package:material_ui/material_ui.dart";

/// Bear 3.0.7 floating rounded dark left sidebar (`#2E3235`, `12 px` radius, `8 px` inset) (`S03`).
class BearSidebar extends StatefulWidget {
  const BearSidebar({
    super.key,
    required this.activeFilter,
    required this.tags,
    required this.pinnedTags,
    required this.onSelectFilter,
    required this.onToggleTheme,
  });

  final BearSidebarFilter activeFilter;
  final List<String> tags;
  final Set<String> pinnedTags;
  final ValueChanged<BearSidebarFilter> onSelectFilter;
  final VoidCallback onToggleTheme;

  @override
  State<BearSidebar> createState() => _BearSidebarState();
}

class _BearSidebarState extends State<BearSidebar> {
  var _notesExpanded = true;

  @override
  Widget build(BuildContext context) {
    final theme = BearTheme.of(context);

    return Container(
      width: BearThemeData.sidebarWidth + (BearThemeData.sidebarInset * 2),
      color: theme.noteListBackground,
      padding: const EdgeInsets.all(BearThemeData.sidebarInset),
      child: DecoratedBox(
        key: const Key("bear_sidebar"),
        decoration: BoxDecoration(
          color: theme.sidebarBackground,
          borderRadius: BorderRadius.circular(BearThemeData.sidebarRadius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: theme.isDark ? 0.35 : 0.14),
              blurRadius: 12,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // Top bar: room for macOS traffic lights on the left + sliders icon on the right (`S03`)
            SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    const SizedBox(width: 68),
                    const Spacer(),
                    Tooltip(
                      message: "Toggle Light / Dark Theme",
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          key: const Key("bear_sidebar_theme_button"),
                          onTap: widget.onToggleTheme,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              CupertinoIcons.slider_horizontal_3,
                              size: 16,
                              color: theme.sidebarIcon,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Scrollable smart sections & tags
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                children: [
                  _SidebarItemRow(
                    label: "Notes",
                    icon: Icons.description_outlined,
                    isSelected: widget.activeFilter == const BearSidebarFilter.section(BearSmartSection.notes),
                    hasDisclosure: true,
                    isExpanded: _notesExpanded,
                    onToggleDisclosure: () => setState(() => _notesExpanded = !_notesExpanded),
                    onTap: () => widget.onSelectFilter(const BearSidebarFilter.section(BearSmartSection.notes)),
                  ),
                  if (_notesExpanded) ...[
                    _SidebarItemRow(
                      label: "Untagged",
                      icon: Icons.inbox_outlined,
                      indent: 18,
                      isSelected: widget.activeFilter == const BearSidebarFilter.section(BearSmartSection.untagged),
                      onTap: () => widget.onSelectFilter(const BearSidebarFilter.section(BearSmartSection.untagged)),
                    ),
                    _SidebarItemRow(
                      label: "Todo",
                      icon: Icons.check_box_outlined,
                      indent: 18,
                      isSelected: widget.activeFilter == const BearSidebarFilter.section(BearSmartSection.todo),
                      onTap: () => widget.onSelectFilter(const BearSidebarFilter.section(BearSmartSection.todo)),
                    ),
                    _SidebarItemRow(
                      label: "Today",
                      icon: Icons.calendar_today_outlined,
                      indent: 18,
                      isSelected: widget.activeFilter == const BearSidebarFilter.section(BearSmartSection.today),
                      onTap: () => widget.onSelectFilter(const BearSidebarFilter.section(BearSmartSection.today)),
                    ),
                    _SidebarItemRow(
                      label: "Locked",
                      icon: Icons.lock_outline,
                      indent: 18,
                      isSelected: widget.activeFilter == const BearSidebarFilter.section(BearSmartSection.locked),
                      onTap: () => widget.onSelectFilter(const BearSidebarFilter.section(BearSmartSection.locked)),
                    ),
                    _SidebarItemRow(
                      label: "Pinned",
                      icon: Icons.push_pin_outlined,
                      indent: 18,
                      isSelected: widget.activeFilter == const BearSidebarFilter.section(BearSmartSection.pinned),
                      onTap: () => widget.onSelectFilter(const BearSidebarFilter.section(BearSmartSection.pinned)),
                    ),
                  ],
                  _SidebarItemRow(
                    label: "Archive",
                    icon: Icons.archive_outlined,
                    isSelected: widget.activeFilter == const BearSidebarFilter.section(BearSmartSection.archive),
                    onTap: () => widget.onSelectFilter(const BearSidebarFilter.section(BearSmartSection.archive)),
                  ),
                  _SidebarItemRow(
                    label: "Trash",
                    icon: Icons.delete_outline,
                    isSelected: widget.activeFilter == const BearSidebarFilter.section(BearSmartSection.trash),
                    onTap: () => widget.onSelectFilter(const BearSidebarFilter.section(BearSmartSection.trash)),
                  ),

                  const SizedBox(height: 16),

                  // Dynamic #tags list with Bear TagCons & subtle pins (`S03`)
                  for (final tag in widget.tags)
                    _SidebarItemRow(
                      key: Key("sidebar_tag_$tag"),
                      label: tag,
                      icon: tagConForTag(tag),
                      isSelected: widget.activeFilter == BearSidebarFilter.tag(tag),
                      isPinned: widget.pinnedTags.contains(tag),
                      showCollapsedChevron: tag.contains("/"),
                      onTap: () => widget.onSelectFilter(BearSidebarFilter.tag(tag)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItemRow extends StatefulWidget {
  const _SidebarItemRow({
    super.key,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    this.indent = 0,
    this.hasDisclosure = false,
    this.isExpanded = false,
    this.showCollapsedChevron = false,
    this.isPinned = false,
    this.onToggleDisclosure,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final double indent;
  final bool hasDisclosure;
  final bool isExpanded;
  final bool showCollapsedChevron;
  final bool isPinned;
  final VoidCallback? onToggleDisclosure;

  @override
  State<_SidebarItemRow> createState() => _SidebarItemRowState();
}

class _SidebarItemRowState extends State<_SidebarItemRow> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BearTheme.of(context);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: 30,
          margin: const EdgeInsets.symmetric(vertical: 1),
          padding: EdgeInsets.only(left: 6 + widget.indent, right: 8),
          decoration: BoxDecoration(
            color: widget.isSelected
                ? theme.sidebarSelectedPillBackground
                : _hovered
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 16,
                child: widget.hasDisclosure
                    ? GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.onToggleDisclosure,
                        child: Icon(
                          widget.isExpanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_right,
                          size: 14,
                          color: theme.sidebarIcon,
                        ),
                      )
                    : widget.showCollapsedChevron
                        ? Icon(Icons.keyboard_arrow_right, size: 13, color: theme.sidebarIcon)
                        : null,
              ),
              Icon(
                widget.icon,
                size: 15,
                color: widget.isSelected ? theme.sidebarText : theme.sidebarIcon,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: BearThemeData.bodyFontFamily,
                    fontFamilyFallback: BearThemeData.bodyFontFallback,
                    fontSize: 13.5,
                    fontWeight: widget.isSelected ? FontWeight.w500 : FontWeight.w400,
                    color: theme.sidebarText,
                  ),
                ),
              ),
              if (widget.isPinned)
                Icon(
                  Icons.push_pin_outlined,
                  size: 12,
                  color: theme.sidebarIcon.withValues(alpha: 0.8),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
