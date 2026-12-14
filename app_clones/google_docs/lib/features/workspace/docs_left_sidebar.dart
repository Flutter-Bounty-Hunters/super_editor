import "package:example_docs/features/workspace/docs_models.dart";
import "package:example_docs/infrastructure/editor/components/docs_text_components.dart";
import "package:example_docs/infrastructure/editor/document/docs_attributions.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Floating circular toggle rendered at top-left of the canvas when the left sidebar is collapsed (`S02`).
class DocsCollapsedSidebarButton extends StatelessWidget {
  const DocsCollapsedSidebarButton({
    super.key,
    required this.onExpand,
  });

  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: "Show tabs & outlines",
      child: Material(
        color: Colors.white,
        elevation: 2,
        shadowColor: const Color(0x22000000),
        shape: const CircleBorder(side: BorderSide(color: DocsThemeData.pageSheetBorder)),
        child: InkWell(
          key: const Key("docs_expand_left_sidebar"),
          onTap: onExpand,
          customBorder: const CircleBorder(),
          child: const SizedBox(
            width: 36,
            height: 36,
            child: Icon(Icons.menu_open, size: 19, color: DocsThemeData.chromeInk),
          ),
        ),
      ),
    );
  }
}

/// 248px collapsible Document Tabs & Outline sidebar (`S03`, `C01`).
class DocsLeftSidebar extends StatefulWidget {
  const DocsLeftSidebar({
    super.key,
    required this.tabs,
    required this.activeTabId,
    required this.commentCountByTab,
    required this.onCollapse,
    required this.onSelectTab,
    required this.onToggleTabExpanded,
    required this.onAddTab,
    required this.onRenameTab,
    required this.onChangeTabEmoji,
    required this.onDuplicateTab,
    required this.onDeleteTab,
    required this.onSelectOutlineNode,
    this.activeOutlineNodeId,
  });

  final List<DocsTab> tabs;
  final String activeTabId;
  final Map<String, int> commentCountByTab;
  final VoidCallback onCollapse;
  final ValueChanged<String> onSelectTab;
  final ValueChanged<String> onToggleTabExpanded;
  final void Function({String? parentId}) onAddTab;
  final void Function(String tabId, String newTitle) onRenameTab;
  final void Function(String tabId, String emoji) onChangeTabEmoji;
  final ValueChanged<String> onDuplicateTab;
  final ValueChanged<String> onDeleteTab;
  final ValueChanged<String> onSelectOutlineNode;
  final String? activeOutlineNodeId;

  @override
  State<DocsLeftSidebar> createState() => _DocsLeftSidebarState();
}

class _DocsLeftSidebarState extends State<DocsLeftSidebar> {
  static const _emojiChoices = <String>["📄", "📌", "🗓️", "📋", "🔍", "📈", "💡", "✅", "🚀", "⚙️"];

  String? _renamingTabId;
  final _renameController = TextEditingController();

  @override
  void dispose() {
    _renameController.dispose();
    super.dispose();
  }

  void _startRename(DocsTab tab) {
    setState(() {
      _renamingTabId = tab.id;
      _renameController.text = tab.title;
      _renameController.selection = TextSelection(baseOffset: 0, extentOffset: tab.title.length);
    });
  }

  void _commitRename(String tabId) {
    final text = _renameController.text.trim();
    if (text.isNotEmpty) {
      widget.onRenameTab(tabId, text);
    }
    setState(() => _renamingTabId = null);
  }

  List<({DocsTab tab, int depth, bool hasChildren})> _buildVisibleTabRows() {
    final rows = <({DocsTab tab, int depth, bool hasChildren})>[];
    final byParent = <String?, List<DocsTab>>{};
    for (final tab in widget.tabs) {
      byParent.putIfAbsent(tab.parentId, () => <DocsTab>[]).add(tab);
    }

    void visit(String? parentId, int depth) {
      final children = byParent[parentId] ?? const <DocsTab>[];
      for (final tab in children) {
        final nested = byParent[tab.id] ?? const <DocsTab>[];
        rows.add((tab: tab, depth: depth, hasChildren: nested.isNotEmpty));
        if (nested.isNotEmpty && tab.isExpanded && depth < 2) {
          visit(tab.id, depth + 1);
        }
      }
    }

    visit(null, 0);
    return rows;
  }

  List<({String nodeId, String text, int level})> _extractOutline(Document doc) {
    final entries = <({String nodeId, String text, int level})>[];
    for (var i = 0; i < doc.nodeCount; i++) {
      final node = doc.getNodeAt(i);
      if (node is! ParagraphNode) {
        continue;
      }
      final plain = node.text.toPlainText().trim();
      if (plain.isEmpty) {
        continue;
      }

      final bt = node.getMetadataValue("blockType");
      if (bt == docsTitleBlockAttribution) {
        entries.add((nodeId: node.id, text: plain, level: 0));
      } else {
        final rank = docsHeadingRank(node);
        if (rank != null) {
          entries.add((nodeId: node.id, text: plain, level: rank));
        }
      }
    }
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final tabRows = _buildVisibleTabRows();
    final activeTab = widget.tabs.firstWhere(
      (t) => t.id == widget.activeTabId,
      orElse: () => widget.tabs.first,
    );
    final outline = _extractOutline(activeTab.document);

    return Container(
      key: const Key("docs_left_sidebar"),
      width: DocsThemeData.leftSidebarWidth,
      decoration: const BoxDecoration(
        color: DocsThemeData.leftSidebarBackground,
        border: Border(
          right: BorderSide(color: DocsThemeData.sidebarDivider, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top header (`<-` + `Document tabs` + `+`)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
            child: Row(
              children: [
                IconButton(
                  key: const Key("docs_collapse_left_sidebar"),
                  icon: const Icon(Icons.arrow_back, size: 18, color: DocsThemeData.chromeInk),
                  tooltip: "Hide tabs & outlines",
                  onPressed: widget.onCollapse,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                ),
                const SizedBox(width: 4),
                const Expanded(
                  child: Text(
                    "Document tabs",
                    style: TextStyle(
                      fontFamily: DocsThemeData.uiFontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: DocsThemeData.chromeTitleInk,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key("docs_add_tab_button"),
                  icon: const Icon(Icons.add, size: 19, color: DocsThemeData.chromeInk),
                  tooltip: "Add tab",
                  onPressed: () => widget.onAddTab(),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                ),
              ],
            ),
          ),

          // Hierarchical Tabs & Active Outline
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 16),
              children: [
                for (final row in tabRows) ...[
                  _TabTreeRow(
                    tab: row.tab,
                    depth: row.depth,
                    hasChildren: row.hasChildren,
                    isActive: row.tab.id == widget.activeTabId,
                    isRenaming: row.tab.id == _renamingTabId,
                    renameController: _renameController,
                    commentCount: widget.commentCountByTab[row.tab.id] ?? 0,
                    canDelete: widget.tabs.length > 1,
                    emojiChoices: _emojiChoices,
                    onTap: () => widget.onSelectTab(row.tab.id),
                    onToggleExpand: () => widget.onToggleTabExpanded(row.tab.id),
                    onStartRename: () => _startRename(row.tab),
                    onCommitRename: () => _commitRename(row.tab.id),
                    onAddSubtab: () => widget.onAddTab(parentId: row.tab.id),
                    onDuplicate: () => widget.onDuplicateTab(row.tab.id),
                    onDelete: () => widget.onDeleteTab(row.tab.id),
                    onChangeEmoji: (emoji) => widget.onChangeTabEmoji(row.tab.id, emoji),
                  ),
                  // Render inline Document Outline right underneath the active tab (`S03`)
                  if (row.tab.id == widget.activeTabId && outline.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(left: 22.0 + row.depth * 14.0, top: 4, bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final item in outline)
                            _OutlineEntryTile(
                              nodeId: item.nodeId,
                              text: item.text,
                              level: item.level,
                              isActive: item.nodeId == widget.activeOutlineNodeId,
                              onTap: () => widget.onSelectOutlineNode(item.nodeId),
                            ),
                        ],
                      ),
                    ),
                ],
                if (outline.isEmpty)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 16, 12, 8),
                    child: Text(
                      "Headings you add to the document will appear here.",
                      style: TextStyle(
                        fontFamily: DocsThemeData.uiFontFamily,
                        fontSize: 12,
                        color: DocsThemeData.chromeMutedInk,
                        height: 1.4,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabTreeRow extends StatefulWidget {
  const _TabTreeRow({
    required this.tab,
    required this.depth,
    required this.hasChildren,
    required this.isActive,
    required this.isRenaming,
    required this.renameController,
    required this.commentCount,
    required this.canDelete,
    required this.emojiChoices,
    required this.onTap,
    required this.onToggleExpand,
    required this.onStartRename,
    required this.onCommitRename,
    required this.onAddSubtab,
    required this.onDuplicate,
    required this.onDelete,
    required this.onChangeEmoji,
  });

  final DocsTab tab;
  final int depth;
  final bool hasChildren;
  final bool isActive;
  final bool isRenaming;
  final TextEditingController renameController;
  final int commentCount;
  final bool canDelete;
  final List<String> emojiChoices;
  final VoidCallback onTap;
  final VoidCallback onToggleExpand;
  final VoidCallback onStartRename;
  final VoidCallback onCommitRename;
  final VoidCallback onAddSubtab;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;
  final ValueChanged<String> onChangeEmoji;

  @override
  State<_TabTreeRow> createState() => _TabTreeRowState();
}

class _TabTreeRowState extends State<_TabTreeRow> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isActive
        ? DocsThemeData.activeTabPillFill
        : (_hovered ? DocsThemeData.hoverTabPillFill : Colors.transparent);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        key: Key("docs_tab_${widget.tab.id}"),
        onTap: widget.onTap,
        child: Container(
          height: 36,
          margin: const EdgeInsets.symmetric(vertical: 1.5),
          padding: EdgeInsets.only(left: 6.0 + widget.depth * 14.0, right: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              // Expand/collapse arrow for parent tabs
              SizedBox(
                width: 18,
                child: widget.hasChildren
                    ? GestureDetector(
                        key: Key("docs_tab_expand_${widget.tab.id}"),
                        onTap: widget.onToggleExpand,
                        child: Icon(
                          widget.tab.isExpanded
                              ? Icons.keyboard_arrow_down
                              : Icons.keyboard_arrow_right,
                          size: 16,
                          color: DocsThemeData.chromeInk,
                        ),
                      )
                    : null,
              ),
              _buildTabIcon(widget.tab.emoji, isActive: widget.isActive),
              const SizedBox(width: 7),
              Expanded(
                child: widget.isRenaming
                    ? TextField(
                        key: Key("docs_tab_rename_input_${widget.tab.id}"),
                        controller: widget.renameController,
                        autofocus: true,
                        onSubmitted: (_) => widget.onCommitRename(),
                        style: const TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontSize: 13,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                      )
                    : Text(
                        widget.tab.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontFamilyFallback: DocsThemeData.uiFontFallback,
                          fontSize: 13,
                          fontWeight: widget.isActive ? FontWeight.w600 : FontWeight.w400,
                          color: widget.isActive
                              ? DocsThemeData.activeTabLabelInk
                              : DocsThemeData.chromeTitleInk,
                        ),
                      ),
              ),
              if (widget.commentCount > 0 && !_hovered)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    color: widget.isActive
                        ? Colors.white.withValues(alpha: 0.85)
                        : const Color(0xFFE8EAED),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    "${widget.commentCount}",
                    style: TextStyle(
                      fontFamily: DocsThemeData.uiFontFamily,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: widget.isActive
                          ? DocsThemeData.activeTabIndicatorBlue
                          : DocsThemeData.chromeInk,
                    ),
                  ),
                ),
              if (_hovered || widget.isActive)
                PopupMenuButton<String>(
                  key: Key("docs_tab_menu_${widget.tab.id}"),
                  tooltip: "Tab options",
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 196, maxWidth: 224),
                  offset: const Offset(0, 28),
                  color: DocsThemeData.popoverSurface,
                  surfaceTintColor: Colors.transparent,
                  elevation: 6,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: DocsThemeData.pageSheetBorder),
                  ),
                  child: const SizedBox(
                    width: 26,
                    height: 26,
                    child: Icon(Icons.more_vert, size: 16, color: DocsThemeData.chromeInk),
                  ),
                  onSelected: (value) {
                    if (value == "subtab") {
                      widget.onAddSubtab();
                    } else if (value == "rename") {
                      widget.onStartRename();
                    } else if (value == "duplicate") {
                      widget.onDuplicate();
                    } else if (value == "delete") {
                      widget.onDelete();
                    } else if (value.startsWith("emoji:")) {
                      widget.onChangeEmoji(value.substring(6));
                    }
                  },
                  itemBuilder: (_) => [
                    if (widget.depth < 2)
                      const PopupMenuItem(
                        key: Key("docs_tab_menu_subtab"),
                        value: "subtab",
                        height: 34,
                        child: Row(
                          children: [
                            Icon(Icons.subdirectory_arrow_right, size: 16, color: DocsThemeData.chromeInk),
                            SizedBox(width: 8),
                            Text("Add subtab", style: TextStyle(fontSize: 13)),
                          ],
                        ),
                      ),
                    const PopupMenuItem(
                      key: Key("docs_tab_menu_rename"),
                      value: "rename",
                      height: 34,
                      child: Row(
                        children: [
                          Icon(Icons.drive_file_rename_outline, size: 16, color: DocsThemeData.chromeInk),
                          SizedBox(width: 8),
                          Text("Rename", style: TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      key: Key("docs_tab_menu_duplicate"),
                      value: "duplicate",
                      height: 34,
                      child: Row(
                        children: [
                          Icon(Icons.content_copy_outlined, size: 15, color: DocsThemeData.chromeInk),
                          SizedBox(width: 8),
                          Text("Duplicate", style: TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(height: 8),
                    PopupMenuItem<String>(
                      enabled: false,
                      height: 54,
                      child: SizedBox(
                        width: 168,
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final emoji in widget.emojiChoices)
                              InkWell(
                                onTap: () {
                                  Navigator.of(context).pop();
                                  widget.onChangeEmoji(emoji);
                                },
                                borderRadius: BorderRadius.circular(6),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: _buildTabIcon(emoji, isActive: false),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (widget.canDelete) ...[
                      const PopupMenuDivider(height: 8),
                      const PopupMenuItem(
                        key: Key("docs_tab_menu_delete"),
                        value: "delete",
                        height: 34,
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, size: 16, color: Color(0xFFC5221F)),
                            SizedBox(width: 8),
                            Text("Delete", style: TextStyle(fontSize: 13, color: Color(0xFFC5221F))),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutlineEntryTile extends StatefulWidget {
  const _OutlineEntryTile({
    required this.nodeId,
    required this.text,
    required this.level,
    required this.isActive,
    required this.onTap,
  });

  final String nodeId;
  final String text;
  final int level;
  final bool isActive;
  final VoidCallback onTap;

  @override
  State<_OutlineEntryTile> createState() => _OutlineEntryTileState();
}

class _OutlineEntryTileState extends State<_OutlineEntryTile> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final indent = (widget.level.clamp(0, 4)) * 10.0;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        key: Key("docs_outline_${widget.nodeId}"),
        onTap: widget.onTap,
        child: Container(
          padding: EdgeInsets.fromLTRB(8 + indent, 4.5, 8, 4.5),
          decoration: BoxDecoration(
            color: _hovered ? DocsThemeData.hoverTabPillFill : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            widget.text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: DocsThemeData.uiFontFamily,
              fontFamilyFallback: DocsThemeData.uiFontFallback,
              fontSize: widget.level <= 1 ? 12.5 : 12,
              fontWeight: widget.isActive
                  ? FontWeight.w600
                  : (widget.level == 0 ? FontWeight.w500 : FontWeight.w400),
              color: widget.isActive
                  ? DocsThemeData.activeTabIndicatorBlue
                  : DocsThemeData.chromeInk,
            ),
          ),
        ),
      ),
    );
  }
}

Widget _buildTabIcon(String emoji, {required bool isActive}) {
  final (IconData? icon, Color color) = switch (emoji) {
    "📌" => (Icons.push_pin_rounded, const Color(0xFFEA4335)),
    "🗓️" => (Icons.calendar_month_rounded, const Color(0xFF1A73E8)),
    "📋" => (Icons.assignment_outlined, const Color(0xFF5F6368)),
    "🔍" => (Icons.search_rounded, const Color(0xFF1A73E8)),
    "📈" => (Icons.trending_up_rounded, const Color(0xFF0F9D58)),
    "📄" => (Icons.article_outlined, isActive ? DocsThemeData.activeTabIndicatorBlue : DocsThemeData.chromeInk),
    "✨" => (Icons.auto_awesome_rounded, const Color(0xFFF4B400)),
    "🚀" => (Icons.rocket_launch_outlined, const Color(0xFFEA4335)),
    "🎯" => (Icons.track_changes_rounded, const Color(0xFFD93025)),
    "💡" => (Icons.lightbulb_outline_rounded, const Color(0xFFF29900)),
    "✅" => (Icons.check_circle_outline_rounded, const Color(0xFF1E8E3E)),
    "⚙️" => (Icons.settings_outlined, const Color(0xFF5F6368)),
    _ => (null, DocsThemeData.chromeInk),
  };

  if (icon != null) {
    return Icon(icon, size: 15, color: color);
  }

  return Text(
    emoji,
    style: const TextStyle(
      fontSize: 13.5,
      fontFamilyFallback: DocsThemeData.uiFontFallback,
    ),
  );
}
