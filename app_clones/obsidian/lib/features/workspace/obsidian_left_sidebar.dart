import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

/// Collapsible `260 px` Left Sidebar (`S01`–`S04`):
/// - **Files**: 5-button action bar + expandable folder tree with indent guides & rounded active pill
/// - **Search**: Live vault-wide search across titles, tags, properties, and document body (`⌘⇧F`)
/// - **Bookmarks**: Pinned favorite notes
/// - **Vault Profile Footer**: Pinned `40 px` bottom strip with vault switcher, theme toggle, ribbon toggle, and settings
class ObsidianLeftSidebar extends StatefulWidget {
  const ObsidianLeftSidebar({
    super.key,
    required this.theme,
    required this.width,
    required this.activeTab,
    required this.notes,
    required this.folders,
    required this.activeNoteId,
    required this.sortOrder,
    required this.searchQuery,
    required this.searchFocusNode,
    required this.isRibbonVisible,
    this.vaultName = "Obsidian Vault",
    required this.onSelectNote,
    required this.onCreateNote,
    required this.onCreateFolder,
    required this.onChangeSortOrder,
    required this.onSearchQueryChanged,
    required this.onToggleBookmark,
    required this.onRenameNoteRequested,
    required this.onDeleteNote,
    required this.onSplitNoteRight,
    required this.onToggleTheme,
    required this.onToggleRibbon,
    required this.onOpenCommandPalette,
  });

  final ObsidianThemeData theme;
  final double width;
  final ObsidianLeftSidebarTab activeTab;
  final List<ObsidianNote> notes;
  final List<String> folders;
  final String activeNoteId;
  final ObsidianFileSortOrder sortOrder;
  final String searchQuery;
  final FocusNode searchFocusNode;
  final bool isRibbonVisible;
  final String vaultName;

  final void Function(String noteId, {bool openInNewTab}) onSelectNote;
  final ValueChanged<String> onCreateNote;
  final ValueChanged<String> onCreateFolder;
  final ValueChanged<ObsidianFileSortOrder> onChangeSortOrder;
  final ValueChanged<String> onSearchQueryChanged;
  final ValueChanged<String> onToggleBookmark;
  final ValueChanged<String> onRenameNoteRequested;
  final ValueChanged<String> onDeleteNote;
  final ValueChanged<String> onSplitNoteRight;
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleRibbon;
  final VoidCallback onOpenCommandPalette;

  @override
  State<ObsidianLeftSidebar> createState() => _ObsidianLeftSidebarState();
}

class _ObsidianLeftSidebarState extends State<ObsidianLeftSidebar> {
  final _collapsedFolders = <String>{};
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchQuery);
  }

  @override
  void didUpdateWidget(ObsidianLeftSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.searchQuery != widget.searchQuery && _searchController.text != widget.searchQuery) {
      _searchController.text = widget.searchQuery;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> _allFolderNames() {
    final set = <String>{...widget.folders};
    for (final note in widget.notes) {
      if (note.folder.isNotEmpty) {
        set.add(note.folder);
      }
    }
    final list = set.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    if (widget.sortOrder == ObsidianFileSortOrder.nameDesc) {
      return list.reversed.toList();
    }
    return list;
  }

  List<ObsidianNote> _sortedNotes(List<ObsidianNote> items) {
    final sorted = List<ObsidianNote>.from(items);
    switch (widget.sortOrder) {
      case ObsidianFileSortOrder.nameAsc:
        sorted.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      case ObsidianFileSortOrder.nameDesc:
        sorted.sort((a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()));
      case ObsidianFileSortOrder.modifiedDesc:
        sorted.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    }
    return sorted;
  }

  void _toggleCollapseAll() {
    final allFolders = _allFolderNames();
    setState(() {
      if (_collapsedFolders.length >= allFolders.length) {
        _collapsedFolders.clear();
      } else {
        _collapsedFolders.addAll(allFolders);
      }
    });
  }

  void _revealActiveNote() {
    final active = widget.notes.where((n) => n.id == widget.activeNoteId).firstOrNull;
    if (active != null && active.folder.isNotEmpty) {
      setState(() => _collapsedFolders.remove(active.folder));
    }
  }

  Future<void> _promptNewFolder() async {
    final controller = TextEditingController();
    final created = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: widget.theme.modalSurface,
        title: Text("New folder", style: TextStyle(fontSize: 15, color: widget.theme.headingInk)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(fontSize: 13.5, color: widget.theme.bodyInk),
          decoration: InputDecoration(
            hintText: "Folder name",
            hintStyle: TextStyle(color: widget.theme.faintText),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: widget.theme.divider),
              borderRadius: BorderRadius.circular(6),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: widget.theme.accent),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text("Cancel", style: TextStyle(color: widget.theme.mutedText)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text("Create", style: TextStyle(color: widget.theme.accent)),
          ),
        ],
      ),
    );
    controller.dispose();
    if (created != null && created.isNotEmpty) {
      widget.onCreateFolder(created);
      setState(() => _collapsedFolders.remove(created));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;

    return SizedBox(
      width: widget.width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.sidebarSurface,
          border: Border(right: BorderSide(color: theme.divider, width: 1)),
        ),
        child: Column(
          children: [
            Expanded(
              child: switch (widget.activeTab) {
                ObsidianLeftSidebarTab.files => _buildFileExplorer(),
                ObsidianLeftSidebarTab.search => _buildVaultSearch(),
                ObsidianLeftSidebarTab.bookmarks => _buildBookmarks(),
              },
            ),
            _buildVaultFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildFileExplorer() {
    final theme = widget.theme;
    final folders = _allFolderNames();
    final rootNotes = _sortedNotes(widget.notes.where((n) => n.folder.isEmpty).toList());
    final allCollapsed = folders.isNotEmpty && _collapsedFolders.length >= folders.length;

    return Column(
      children: [
        // 5-button File Explorer action bar (`S01`–`S03`)
        SizedBox(
          height: 36,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _SidebarActionIcon(
                key: const ValueKey("obsidian-explorer-new-note"),
                icon: Icons.edit_square,
                tooltip: "New note (⌘N)",
                theme: theme,
                onTap: () => widget.onCreateNote(""),
              ),
              const SizedBox(width: 4),
              _SidebarActionIcon(
                key: const ValueKey("obsidian-explorer-new-folder"),
                icon: Icons.create_new_folder_outlined,
                tooltip: "New folder",
                theme: theme,
                onTap: _promptNewFolder,
              ),
              const SizedBox(width: 4),
              PopupMenuButton<ObsidianFileSortOrder>(
                key: const ValueKey("obsidian-explorer-sort"),
                tooltip: "Change sort order",
                color: theme.contextMenuSurface,
                elevation: 8,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: theme.divider),
                ),
                onSelected: widget.onChangeSortOrder,
                itemBuilder: (_) => [
                  for (final order in ObsidianFileSortOrder.values)
                    PopupMenuItem<ObsidianFileSortOrder>(
                      value: order,
                      height: 30,
                      child: Row(
                        children: [
                          Icon(
                            widget.sortOrder == order ? Icons.check : Icons.sort,
                            size: 14,
                            color: widget.sortOrder == order ? theme.accent : theme.mutedText,
                          ),
                          const SizedBox(width: 8),
                          Text(order.label, style: TextStyle(fontSize: 13, color: theme.bodyInk)),
                        ],
                      ),
                    ),
                ],
                child: SizedBox(
                  width: 28,
                  height: 26,
                  child: Center(
                    child: Icon(Icons.swap_vert, size: 16, color: theme.mutedText),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              _SidebarActionIcon(
                key: const ValueKey("obsidian-explorer-reveal"),
                icon: Icons.my_location,
                tooltip: "Reveal current file",
                theme: theme,
                onTap: _revealActiveNote,
              ),
              const SizedBox(width: 4),
              _SidebarActionIcon(
                key: const ValueKey("obsidian-explorer-collapse-all"),
                icon: allCollapsed ? Icons.unfold_more : Icons.unfold_less,
                tooltip: allCollapsed ? "Expand all" : "Collapse all",
                theme: theme,
                onTap: _toggleCollapseAll,
              ),
            ],
          ),
        ),

        // Folder + Note Tree
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            children: [
              for (final folder in folders) ...[
                _FolderRow(
                  folderName: folder,
                  isCollapsed: _collapsedFolders.contains(folder),
                  theme: theme,
                  onToggle: () {
                    setState(() {
                      if (_collapsedFolders.contains(folder)) {
                        _collapsedFolders.remove(folder);
                      } else {
                        _collapsedFolders.add(folder);
                      }
                    });
                  },
                  onCreateNoteInFolder: () => widget.onCreateNote(folder),
                ),
                if (!_collapsedFolders.contains(folder))
                  Padding(
                    padding: const EdgeInsets.only(left: 11),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(left: BorderSide(color: theme.divider, width: 1)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Column(
                          children: [
                            for (final note in _sortedNotes(
                              widget.notes.where((n) => n.folder == folder).toList(),
                            ))
                              _NoteTreeRow(
                                note: note,
                                isSelected: note.id == widget.activeNoteId,
                                theme: theme,
                                onSelect: (newTab) => widget.onSelectNote(note.id, openInNewTab: newTab),
                                onToggleBookmark: () => widget.onToggleBookmark(note.id),
                                onRename: () => widget.onRenameNoteRequested(note.id),
                                onDelete: () => widget.onDeleteNote(note.id),
                                onSplitRight: () => widget.onSplitNoteRight(note.id),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
              for (final note in rootNotes)
                _NoteTreeRow(
                  note: note,
                  isSelected: note.id == widget.activeNoteId,
                  theme: theme,
                  onSelect: (newTab) => widget.onSelectNote(note.id, openInNewTab: newTab),
                  onToggleBookmark: () => widget.onToggleBookmark(note.id),
                  onRename: () => widget.onRenameNoteRequested(note.id),
                  onDelete: () => widget.onDeleteNote(note.id),
                  onSplitRight: () => widget.onSplitNoteRight(note.id),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVaultSearch() {
    final theme = widget.theme;
    final query = widget.searchQuery.trim().toLowerCase();
    final results = <_SearchResult>[];

    if (query.isNotEmpty) {
      final isTagQuery = query.startsWith("tag:") || query.startsWith("#");
      final normalizedTag = query.replaceFirst(RegExp("^(tag:|#)"), "").trim();

      for (final note in widget.notes) {
        if (isTagQuery) {
          final tags = note.extractAllTags();
          if (tags.any((t) => t.toLowerCase().contains(normalizedTag))) {
            results.add(_SearchResult(note: note, excerpt: "Tags: ${tags.map((t) => "#$t").join(" ")}"));
          }
          continue;
        }

        if (note.title.toLowerCase().contains(query)) {
          results.add(_SearchResult(note: note, excerpt: note.vaultPath));
          continue;
        }

        for (var i = 0; i < note.document.nodeCount; i++) {
          final node = note.document.getNodeAt(i);
          if (node is! TextNode) {
            continue;
          }
          final plain = node.text.toPlainText();
          if (!plain.toLowerCase().contains(query)) {
            continue;
          }
          results.add(
            _SearchResult(
              note: note,
              excerpt: plain.length > 95 ? "${plain.substring(0, 92)}..." : plain,
            ),
          );
          break;
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
          child: SizedBox(
            height: 32,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.editorCanvas,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: theme.divider),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Icon(Icons.search, size: 15, color: theme.mutedText),
                    const SizedBox(width: 6),
                    Expanded(
                      child: TextField(
                        key: const ValueKey("obsidian-vault-search-input"),
                        controller: _searchController,
                        focusNode: widget.searchFocusNode,
                        onChanged: widget.onSearchQueryChanged,
                        style: TextStyle(fontSize: 13, color: theme.bodyInk),
                        decoration: InputDecoration(
                          isCollapsed: true,
                          border: InputBorder.none,
                          hintText: "Search vault...",
                          hintStyle: TextStyle(fontSize: 13, color: theme.faintText),
                        ),
                      ),
                    ),
                    if (query.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          widget.onSearchQueryChanged("");
                        },
                        child: Icon(Icons.close, size: 14, color: theme.mutedText),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: Text(
            query.isEmpty ? "Type to search notes or #tags" : "${results.length} results",
            style: TextStyle(fontSize: 11.5, color: theme.faintText),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            itemCount: results.length,
            itemBuilder: (_, index) {
              final result = results[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => widget.onSelectNote(result.note.id),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.editorCanvas.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: theme.divider.withValues(alpha: 0.7)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            result.note.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: theme.headingInk,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            result.excerpt,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: theme.mutedText, height: 1.35),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBookmarks() {
    final theme = widget.theme;
    final bookmarked = widget.notes.where((n) => n.isBookmarked).toList();

    if (bookmarked.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            "No bookmarks yet.\nRight-click any note to bookmark it.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: theme.faintText, height: 1.5),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(8),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Text(
            "BOOKMARKS",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
              color: theme.faintText,
            ),
          ),
        ),
        for (final note in bookmarked)
          _NoteTreeRow(
            note: note,
            isSelected: note.id == widget.activeNoteId,
            theme: theme,
            leadingIcon: Icons.bookmark,
            onSelect: (newTab) => widget.onSelectNote(note.id, openInNewTab: newTab),
            onToggleBookmark: () => widget.onToggleBookmark(note.id),
            onRename: () => widget.onRenameNoteRequested(note.id),
            onDelete: () => widget.onDeleteNote(note.id),
            onSplitRight: () => widget.onSplitNoteRight(note.id),
          ),
      ],
    );
  }

  Widget _buildVaultFooter() {
    final theme = widget.theme;

    return SizedBox(
      height: ObsidianThemeData.vaultFooterHeight,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.sidebarSurface,
          border: Border(top: BorderSide(color: theme.divider, width: 1)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              Icon(Icons.unfold_more, size: 15, color: theme.mutedText),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.vaultName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: theme.headingInk,
                  ),
                ),
              ),
              _SidebarActionIcon(
                key: const ValueKey("obsidian-footer-ribbon-toggle"),
                icon: Icons.view_column_outlined,
                tooltip: widget.isRibbonVisible ? "Hide left ribbon" : "Show left ribbon",
                theme: theme,
                onTap: widget.onToggleRibbon,
              ),
              _SidebarActionIcon(
                key: const ValueKey("obsidian-footer-theme-toggle"),
                icon: theme.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                tooltip: theme.isDark ? "Switch to light mode" : "Switch to dark mode",
                theme: theme,
                onTap: widget.onToggleTheme,
              ),
              _SidebarActionIcon(
                key: const ValueKey("obsidian-footer-settings"),
                icon: Icons.settings_outlined,
                tooltip: "Command palette & settings (⌘P)",
                theme: theme,
                onTap: widget.onOpenCommandPalette,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FolderRow extends StatefulWidget {
  const _FolderRow({
    required this.folderName,
    required this.isCollapsed,
    required this.theme,
    required this.onToggle,
    required this.onCreateNoteInFolder,
  });

  final String folderName;
  final bool isCollapsed;
  final ObsidianThemeData theme;
  final VoidCallback onToggle;
  final VoidCallback onCreateNoteInFolder;

  @override
  State<_FolderRow> createState() => _FolderRowState();
}

class _FolderRowState extends State<_FolderRow> {
  var _hovering = false;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        onTap: widget.onToggle,
        child: SizedBox(
          height: 28,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _hovering ? theme.sidebarHoverPill : Colors.transparent,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  Icon(
                    widget.isCollapsed ? Icons.chevron_right : Icons.keyboard_arrow_down,
                    size: 15,
                    color: theme.faintText,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      widget.folderName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: theme.bodyInk,
                      ),
                    ),
                  ),
                  if (_hovering)
                    GestureDetector(
                      onTap: widget.onCreateNoteInFolder,
                      child: Tooltip(
                        message: "New note in ${widget.folderName}",
                        child: Icon(Icons.add, size: 14, color: theme.mutedText),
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

class _NoteTreeRow extends StatefulWidget {
  const _NoteTreeRow({
    required this.note,
    required this.isSelected,
    required this.theme,
    required this.onSelect,
    required this.onToggleBookmark,
    required this.onRename,
    required this.onDelete,
    required this.onSplitRight,
    this.leadingIcon,
  });

  final ObsidianNote note;
  final bool isSelected;
  final ObsidianThemeData theme;
  final ValueChanged<bool> onSelect;
  final VoidCallback onToggleBookmark;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onSplitRight;
  final IconData? leadingIcon;

  @override
  State<_NoteTreeRow> createState() => _NoteTreeRowState();
}

class _NoteTreeRowState extends State<_NoteTreeRow> {
  var _hovering = false;

  Future<void> _showContextMenu(Offset globalPosition) async {
    final choice = await showMenu<String>(
      context: context,
      color: widget.theme.contextMenuSurface,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: widget.theme.divider),
      ),
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        globalPosition.dx + 1,
        globalPosition.dy + 1,
      ),
      items: [
        PopupMenuItem<String>(
          value: "new_tab",
          height: 30,
          child: Text("Open in new tab", style: TextStyle(fontSize: 13, color: widget.theme.bodyInk)),
        ),
        PopupMenuItem<String>(
          value: "split",
          height: 30,
          child: Text("Open to the right", style: TextStyle(fontSize: 13, color: widget.theme.bodyInk)),
        ),
        PopupMenuItem<String>(
          value: "bookmark",
          height: 30,
          child: Text(
            widget.note.isBookmarked ? "Remove bookmark" : "Bookmark",
            style: TextStyle(fontSize: 13, color: widget.theme.bodyInk),
          ),
        ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<String>(
          value: "rename",
          height: 30,
          child: Text("Rename...", style: TextStyle(fontSize: 13, color: widget.theme.bodyInk)),
        ),
        const PopupMenuItem<String>(
          value: "delete",
          height: 30,
          child: Text("Delete", style: TextStyle(fontSize: 13, color: Color(0xFFE93147))),
        ),
      ],
    );

    if (choice == "new_tab") {
      widget.onSelect(true);
    } else if (choice == "split") {
      widget.onSplitRight();
    } else if (choice == "bookmark") {
      widget.onToggleBookmark();
    } else if (choice == "rename") {
      widget.onRename();
    } else if (choice == "delete") {
      widget.onDelete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final bg = widget.isSelected
        ? theme.sidebarActivePill
        : (_hovering ? theme.sidebarHoverPill : Colors.transparent);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        key: ValueKey("obsidian-sidebar-note-${widget.note.id}"),
        onTap: () {
          final keys = HardwareKeyboard.instance.logicalKeysPressed;
          final openInNewTab =
              keys.contains(LogicalKeyboardKey.metaLeft) || keys.contains(LogicalKeyboardKey.metaRight);
          widget.onSelect(openInNewTab);
        },
        onSecondaryTapDown: (details) => _showContextMenu(details.globalPosition),
        child: SizedBox(
          height: 28,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  if (widget.leadingIcon != null) ...[
                    Icon(widget.leadingIcon, size: 13.5, color: theme.accent),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      widget.note.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: widget.isSelected ? FontWeight.w500 : FontWeight.w400,
                        color: widget.isSelected ? theme.headingInk : theme.mutedText,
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

class _SidebarActionIcon extends StatefulWidget {
  const _SidebarActionIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.theme,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final ObsidianThemeData theme;
  final VoidCallback onTap;

  @override
  State<_SidebarActionIcon> createState() => _SidebarActionIconState();
}

class _SidebarActionIconState extends State<_SidebarActionIcon> {
  var _hovering = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: SizedBox(
            width: 28,
            height: 26,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _hovering ? widget.theme.sidebarHoverPill : Colors.transparent,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Center(
                child: Icon(
                  widget.icon,
                  size: 16,
                  color: _hovering ? widget.theme.headingInk : widget.theme.mutedText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchResult {
  const _SearchResult({required this.note, required this.excerpt});

  final ObsidianNote note;
  final String excerpt;
}
