import "package:material_ui/material_ui.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

/// Collapsible `280 px` Right Sidebar (`visual_spec.md` §1.5):
/// - **Outline**: Clickable hierarchical H1–H6 TOC for the active note
/// - **Backlinks**: Live linked mentions pointing to the active note
/// - **Tags**: Vault-wide `#tag` index with note counts
/// - **Footnotes**: All footnote definitions in the active note
class ObsidianRightSidebar extends StatelessWidget {
  const ObsidianRightSidebar({
    super.key,
    required this.theme,
    required this.width,
    required this.activeTab,
    required this.activeNote,
    required this.allNotes,
    required this.onJumpToHeading,
    required this.onOpenNoteById,
    required this.onSearchTag,
  });

  final ObsidianThemeData theme;
  final double width;
  final ObsidianRightSidebarTab activeTab;
  final ObsidianNote activeNote;
  final List<ObsidianNote> allNotes;
  final ValueChanged<String> onJumpToHeading;
  final ValueChanged<String> onOpenNoteById;
  final ValueChanged<String> onSearchTag;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.sidebarSurface,
          border: Border(left: BorderSide(color: theme.divider, width: 1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
              child: Text(
                activeTab.label.toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  color: theme.faintText,
                ),
              ),
            ),
            Expanded(
              child: switch (activeTab) {
                ObsidianRightSidebarTab.outline => _buildOutline(),
                ObsidianRightSidebarTab.backlinks => _buildBacklinks(),
                ObsidianRightSidebarTab.tags => _buildTags(),
                ObsidianRightSidebarTab.footnotes => _buildFootnotes(),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOutline() {
    final headings = activeNote.extractHeadings();
    if (headings.isEmpty) {
      return _emptyState("No headings in this note.");
    }

    final minLevel = headings.map((h) => h.level).reduce((a, b) => a < b ? a : b);

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      itemCount: headings.length,
      itemBuilder: (_, index) {
        final heading = headings[index];
        final indent = ((heading.level - minLevel) * 14.0).clamp(0.0, 56.0);
        return _HoverableSidebarRow(
          key: ValueKey("obsidian-outline-${heading.nodeId}"),
          theme: theme,
          onTap: () => onJumpToHeading(heading.nodeId),
          child: Padding(
            padding: EdgeInsets.only(left: 8 + indent, right: 8, top: 5, bottom: 5),
            child: Text(
              heading.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: heading.level <= 2 ? FontWeight.w500 : FontWeight.w400,
                color: heading.level <= 2 ? theme.headingInk : theme.mutedText,
                height: 1.3,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBacklinks() {
    final backlinks = computeBacklinksForNote(activeNote, allNotes);
    if (backlinks.isEmpty) {
      return _emptyState('No linked mentions pointing to "${activeNote.title}".');
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      itemCount: backlinks.length,
      itemBuilder: (_, index) {
        final link = backlinks[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            key: ValueKey("obsidian-backlink-${link.sourceNoteId}"),
            borderRadius: BorderRadius.circular(6),
            onTap: () => onOpenNoteById(link.sourceNoteId),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.editorCanvas.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: theme.divider.withValues(alpha: 0.7)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.description_outlined, size: 13.5, color: theme.accent),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            link.sourceTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: theme.headingInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (link.sourceFolder.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        link.sourceFolder,
                        style: TextStyle(fontSize: 11, color: theme.faintText),
                      ),
                    ],
                    const SizedBox(height: 5),
                    Text(
                      link.excerpt,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: theme.mutedText, height: 1.38),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTags() {
    final counts = <String, int>{};
    for (final note in allNotes) {
      for (final tag in note.extractAllTags()) {
        counts[tag] = (counts[tag] ?? 0) + 1;
      }
    }

    if (counts.isEmpty) {
      return _emptyState("No tags found in this vault.");
    }

    final sortedTags = counts.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        if (cmp != 0) {
          return cmp;
        }
        return a.key.toLowerCase().compareTo(b.key.toLowerCase());
      });

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      itemCount: sortedTags.length,
      itemBuilder: (_, index) {
        final entry = sortedTags[index];
        return _HoverableSidebarRow(
          key: ValueKey("obsidian-tag-row-${entry.key}"),
          theme: theme,
          onTap: () => onSearchTag(entry.key),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.tagPillBackground,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    child: Text(
                      "#${entry.key}",
                      style: TextStyle(
                        fontSize: 12.5,
                        color: theme.tagPillText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  "${entry.value}",
                  style: TextStyle(fontSize: 12, color: theme.faintText),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFootnotes() {
    final footnotes = <ObsidianFootnoteDefinitionNode>[];
    for (var i = 0; i < activeNote.document.nodeCount; i++) {
      final node = activeNote.document.getNodeAt(i);
      if (node is ObsidianFootnoteDefinitionNode) {
        footnotes.add(node);
      }
    }

    if (footnotes.isEmpty) {
      return _emptyState("No footnotes in this note.");
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      itemCount: footnotes.length,
      itemBuilder: (_, index) {
        final fn = footnotes[index];
        return _HoverableSidebarRow(
          theme: theme,
          onTap: () => onJumpToHeading(fn.id),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "[${fn.label}]",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.accent,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    fn.text.toPlainText(),
                    style: TextStyle(fontSize: 12.5, color: theme.mutedText, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _emptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: theme.faintText, height: 1.5),
        ),
      ),
    );
  }
}

class _HoverableSidebarRow extends StatefulWidget {
  const _HoverableSidebarRow({
    super.key,
    required this.theme,
    required this.onTap,
    required this.child,
  });

  final ObsidianThemeData theme;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_HoverableSidebarRow> createState() => _HoverableSidebarRowState();
}

class _HoverableSidebarRowState extends State<_HoverableSidebarRow> {
  var _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _hovering ? widget.theme.sidebarHoverPill : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
