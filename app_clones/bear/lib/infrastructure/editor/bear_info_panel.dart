import "dart:async";

import "package:bear/infrastructure/editor/document/bear_attributions.dart";
import "package:bear/infrastructure/editor/document/bear_rich_nodes.dart";
import "package:bear/infrastructure/notes/bear_note.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:cupertino_ui/cupertino_ui.dart" show CupertinoIcons;
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// A single heading entry displayed inside the Table Of Contents tab (`06_info_panel_v3.jpg`).
@immutable
class BearTocEntry {
  const BearTocEntry({
    required this.nodeId,
    required this.level,
    required this.title,
    required this.isFolded,
  });

  final String nodeId;
  final int level;
  final String title;
  final bool isFolded;
}

/// A single backlink reference from another note in the vault (`06_info_panel_v3.jpg`).
@immutable
class BearBacklinkEntry {
  const BearBacklinkEntry({
    required this.sourceNote,
    required this.snippet,
    required this.matchedPhrase,
    required this.isExplicitWikiLink,
  });

  final BearNote sourceNote;
  final String snippet;
  final String matchedPhrase;
  final bool isExplicitWikiLink;
}

/// Extracts all H1–H6 headings from [document] for the Info Panel Table of Contents.
List<BearTocEntry> extractBearToc(Document document, {Set<String> foldedNodeIds = const {}}) {
  final entries = <BearTocEntry>[];
  for (final node in document) {
    final level = bearHeadingLevelForNode(node);
    if (level != null && node is ParagraphNode) {
      final text = node.text.toPlainText().trim();
      if (text.isNotEmpty) {
        entries.add(
          BearTocEntry(
            nodeId: node.id,
            level: level,
            title: text,
            isFolded: foldedNodeIds.contains(node.id),
          ),
        );
      }
    }
  }
  return entries;
}

/// Scans [allNotes] for explicit `[[Active Note Title]]` wikilinks (and unlinked title mentions)
/// referencing [activeNote] (`06_info_panel_v3.jpg`).
List<BearBacklinkEntry> findBearBacklinks(BearNote activeNote, List<BearNote> allNotes) {
  final targetTitle = activeNote.title.trim();
  if (targetTitle.isEmpty || targetTitle == "Untitled Note") {
    return const [];
  }
  final targetLower = targetTitle.toLowerCase();
  final results = <BearBacklinkEntry>[];

  for (final note in allNotes) {
    if (note.id == activeNote.id || note.isTrashed) {
      continue;
    }

    String? bestSnippet;
    String? bestMatch;
    var isExplicit = false;

    for (final node in note.document) {
      if (node is! TextNode || node.text.isEmpty) {
        continue;
      }
      final plain = node.text.toPlainText();
      final lower = plain.toLowerCase();

      // Check explicit [[Target Title]] or [[Target Title/...]] first.
      final explicitPattern = "[[$targetLower";
      final explicitIdx = lower.indexOf(explicitPattern);
      if (explicitIdx >= 0) {
        final closeIdx = plain.indexOf("]]", explicitIdx);
        if (closeIdx > explicitIdx) {
          final inner = plain.substring(explicitIdx + 2, closeIdx);
          final baseTarget = inner.split("/").first.trim().toLowerCase();
          if (baseTarget == targetLower) {
            bestSnippet = plain.replaceAll("[[", "").replaceAll("]]", "");
            bestMatch = inner;
            isExplicit = true;
            break;
          }
        }
      }

      // Fallback: unlinked plain mention in body nodes (skip the note's own H1 title).
      if (bestSnippet == null && note.document.getNodeIndexById(node.id) > 0) {
        final mentionIdx = lower.indexOf(targetLower);
        if (mentionIdx >= 0) {
          bestSnippet = plain;
          bestMatch = plain.substring(mentionIdx, mentionIdx + targetTitle.length);
        }
      }
    }

    if (bestSnippet != null && bestMatch != null) {
      results.add(
        BearBacklinkEntry(
          sourceNote: note,
          snippet: bestSnippet,
          matchedPhrase: bestMatch,
          isExplicitWikiLink: isExplicit,
        ),
      );
    }
  }

  return results;
}

/// Full Bear 3.0.7 3-tab Info Panel (`Statistics` | `Table Of Contents` | `Backlinks`)
/// matching `clone_spec/media/screenshots/06_info_panel_v3.jpg`.
class BearInfoPanel extends StatefulWidget {
  const BearInfoPanel({
    super.key,
    required this.note,
    required this.allNotes,
    required this.foldedNodeIds,
    required this.theme,
    required this.onJumpToHeading,
    required this.onOpenNote,
    required this.onClose,
  });

  final BearNote note;
  final List<BearNote> allNotes;
  final Set<String> foldedNodeIds;
  final BearThemeData theme;
  final ValueChanged<String> onJumpToHeading;
  final ValueChanged<String> onOpenNote;
  final VoidCallback onClose;

  @override
  State<BearInfoPanel> createState() => _BearInfoPanelState();
}

class _BearInfoPanelState extends State<BearInfoPanel> {
  var _selectedTab = 0; // 0 = Statistics, 1 = TOC, 2 = Backlinks
  var _copiedMarkdown = false;

  String get _headerTitle => switch (_selectedTab) {
        0 => "Statistics",
        1 => "Table Of Contents",
        _ => "Backlinks",
      };

  String _exportMarkdown() {
    final buf = StringBuffer();
    for (final node in widget.note.document) {
      if (node is ParagraphNode) {
        final level = bearHeadingLevelForNode(node);
        if (level != null) {
          buf.writeln("${"#" * level} ${node.text.toPlainText()}\n");
        } else if (node.getMetadataValue(NodeMetadata.blockType) == blockquoteAttribution) {
          buf.writeln("> ${node.text.toPlainText()}\n");
        } else if (node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
          buf.writeln("```\n${node.text.toPlainText()}\n```\n");
        } else {
          buf.writeln("${node.text.toPlainText()}\n");
        }
      } else if (node is ListItemNode) {
        final indent = "  " * node.indent;
        final marker = node.type == ListItemType.ordered ? "1." : "-";
        buf.writeln("$indent$marker ${node.text.toPlainText()}");
      } else if (node is TaskNode) {
        buf.writeln("- [${node.isComplete ? "x" : " "}] ${node.text.toPlainText()}");
      } else if (node is BearTableNode) {
        buf.writeln("${node.toMarkdown()}\n");
      } else if (node is HorizontalRuleNode) {
        buf.writeln("---\n");
      } else if (node is BearFootnoteDefinitionNode) {
        buf.writeln("[^${node.number}]: ${node.text.toPlainText()}");
      }
    }
    return buf.toString().trimRight();
  }

  void _copyMarkdown() {
    unawaited(Clipboard.setData(ClipboardData(text: _exportMarkdown())));
    setState(() => _copiedMarkdown = true);
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copiedMarkdown = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final pillTrack = theme.isDark ? const Color(0xFF2D303D) : const Color(0xFFECECEC);
    final pillActive = theme.isDark ? const Color(0xFF525668) : Colors.white;

    return Container(
      key: const Key("bear_quick_info_popover"),
      width: 286,
      constraints: const BoxConstraints(maxHeight: 430),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: theme.popoverBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: theme.isDark ? 0.34 : 0.12),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Centered panel title + subtle close icon
          Stack(
            alignment: Alignment.center,
            children: [
              Text(
                _headerTitle,
                key: const Key("bear_info_panel_title"),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: theme.secondaryText,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: widget.onClose,
                    child: Icon(Icons.close, size: 15, color: theme.mutedSyntaxText),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 3-segment pill tab bar (`Statistics | TOC | Backlinks`) matching 06_info_panel_v3.jpg
          Container(
            height: 30,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              color: pillTrack,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                _SegmentTab(
                  tabKey: const Key("bear_info_tab_stats"),
                  icon: CupertinoIcons.chart_bar,
                  tooltip: "Statistics",
                  isSelected: _selectedTab == 0,
                  activeFill: pillActive,
                  theme: theme,
                  onTap: () => setState(() => _selectedTab = 0),
                ),
                _SegmentTab(
                  tabKey: const Key("bear_info_tab_toc"),
                  icon: CupertinoIcons.list_bullet,
                  tooltip: "Table Of Contents",
                  isSelected: _selectedTab == 1,
                  activeFill: pillActive,
                  theme: theme,
                  onTap: () => setState(() => _selectedTab = 1),
                ),
                _SegmentTab(
                  tabKey: const Key("bear_info_tab_backlinks"),
                  icon: CupertinoIcons.arrow_turn_up_left,
                  tooltip: "Backlinks",
                  isSelected: _selectedTab == 2,
                  activeFill: pillActive,
                  theme: theme,
                  onTap: () => setState(() => _selectedTab = 2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Tab content
          Flexible(
            child: SingleChildScrollView(
              child: switch (_selectedTab) {
                0 => _buildStatisticsTab(theme),
                1 => _buildTocTab(theme),
                _ => _buildBacklinksTab(theme),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsTab(BearThemeData theme) {
    final fullText = widget.note.plainText;
    final trimmed = fullText.trim();
    final words = trimmed.isEmpty ? 0 : trimmed.split(RegExp(r"\s+")).length;
    final chars = fullText.length;
    final paragraphs = widget.note.document.whereType<TextNode>().where((n) => n.text.isNotEmpty).length;
    final readSeconds = (words / 220 * 60).round();
    final readLabel = readSeconds < 60 ? "${readSeconds.clamp(1, 59)} sec" : "${(words / 220).ceil()} min";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: _StatMetricBlock(
                value: _formatNumber(words),
                label: "Words",
                icon: CupertinoIcons.chat_bubble_text,
                theme: theme,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatMetricBlock(
                value: _formatNumber(chars),
                label: "Characters",
                icon: CupertinoIcons.textformat,
                theme: theme,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _StatMetricBlock(
                value: _formatNumber(paragraphs),
                label: "Paragraphs",
                icon: Icons.format_textdirection_l_to_r,
                theme: theme,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatMetricBlock(
                value: readLabel,
                label: "Read Time",
                icon: CupertinoIcons.clock,
                theme: theme,
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Divider(height: 1, color: theme.paneDivider),
        ),
        _DateMetaRow(
          timestamp: _formatTimestamp(widget.note.updatedAt),
          label: "Modification Date",
          theme: theme,
        ),
        const SizedBox(height: 10),
        _DateMetaRow(
          timestamp: _formatTimestamp(widget.note.createdAt),
          label: "Creation Date",
          theme: theme,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Divider(height: 1, color: theme.paneDivider),
        ),
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            key: const Key("bear_info_copy_markdown"),
            onTap: _copyMarkdown,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: theme.codeBlockBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _copiedMarkdown ? Icons.check : Icons.copy_outlined,
                    size: 14,
                    color: _copiedMarkdown ? theme.accent : theme.secondaryText,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _copiedMarkdown ? "Copied Markdown!" : "Copy as Markdown",
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: _copiedMarkdown ? theme.accent : theme.bodyText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTocTab(BearThemeData theme) {
    final entries = extractBearToc(widget.note.document, foldedNodeIds: widget.foldedNodeIds);
    if (entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            "No headings in this note",
            style: TextStyle(fontSize: 12.5, color: theme.mutedSyntaxText),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) Divider(height: 1, color: theme.paneDivider.withValues(alpha: 0.7)),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              key: Key("bear_toc_item_${entries[i].nodeId}"),
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onJumpToHeading(entries[i].nodeId),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  ((entries[i].level - 1) * 12.0).clamp(0.0, 48.0),
                  9,
                  4,
                  9,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        entries[i].title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: entries[i].level == 1 ? 13.5 : 12.5,
                          fontWeight: entries[i].level == 1 ? FontWeight.w600 : FontWeight.w400,
                          color: entries[i].level == 1 ? theme.headingText : theme.bodyText,
                        ),
                      ),
                    ),
                    if (entries[i].isFolded)
                      Icon(Icons.chevron_right, size: 14, color: theme.mutedSyntaxText),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBacklinksTab(BearThemeData theme) {
    final backlinks = findBearBacklinks(widget.note, widget.allNotes);
    if (backlinks.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.arrow_turn_up_left, size: 22, color: theme.mutedSyntaxText),
              const SizedBox(height: 8),
              Text(
                "No backlinks yet",
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: theme.secondaryText),
              ),
              const SizedBox(height: 4),
              Text(
                "Link to this note from another note using [[${widget.note.title}]]",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: theme.mutedSyntaxText),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < backlinks.length; i++) ...[
          if (i > 0) Divider(height: 1, color: theme.paneDivider.withValues(alpha: 0.7)),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              key: Key("bear_backlink_${backlinks[i].sourceNote.id}"),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                widget.onOpenNote(backlinks[i].sourceNote.id);
                widget.onClose();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            backlinks[i].sourceNote.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: theme.headingText,
                            ),
                          ),
                        ),
                        Icon(Icons.keyboard_arrow_down, size: 15, color: theme.mutedSyntaxText),
                      ],
                    ),
                    const SizedBox(height: 4),
                    _BacklinkSnippetText(entry: backlinks[i], theme: theme),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SegmentTab extends StatelessWidget {
  const _SegmentTab({
    required this.tabKey,
    required this.icon,
    required this.tooltip,
    required this.isSelected,
    required this.activeFill,
    required this.theme,
    required this.onTap,
  });

  final Key tabKey;
  final IconData icon;
  final String tooltip;
  final bool isSelected;
  final Color activeFill;
  final BearThemeData theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Tooltip(
        message: tooltip,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            key: tabKey,
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              decoration: BoxDecoration(
                color: isSelected ? activeFill : Colors.transparent,
                borderRadius: BorderRadius.circular(13),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: theme.isDark ? 0.22 : 0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 15,
                color: isSelected ? theme.headingText : theme.secondaryText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatMetricBlock extends StatelessWidget {
  const _StatMetricBlock({
    required this.value,
    required this.label,
    required this.icon,
    required this.theme,
  });

  final String value;
  final String label;
  final IconData icon;
  final BearThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: theme.headingText,
                  height: 1.15,
                ),
              ),
            ),
            Icon(icon, size: 13.5, color: theme.mutedSyntaxText),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: theme.secondaryText),
        ),
      ],
    );
  }
}

class _DateMetaRow extends StatelessWidget {
  const _DateMetaRow({
    required this.timestamp,
    required this.label,
    required this.theme,
  });

  final String timestamp;
  final String label;
  final BearThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          timestamp,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: theme.headingText,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: theme.secondaryText),
        ),
      ],
    );
  }
}

class _BacklinkSnippetText extends StatelessWidget {
  const _BacklinkSnippetText({
    required this.entry,
    required this.theme,
  });

  final BearBacklinkEntry entry;
  final BearThemeData theme;

  @override
  Widget build(BuildContext context) {
    final snippet = entry.snippet;
    final idx = snippet.toLowerCase().indexOf(entry.matchedPhrase.toLowerCase());
    if (idx < 0) {
      return Text(
        snippet,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12, color: theme.secondaryText, height: 1.35),
      );
    }

    final before = snippet.substring(0, idx);
    final match = snippet.substring(idx, idx + entry.matchedPhrase.length);
    final after = snippet.substring(idx + entry.matchedPhrase.length);

    return Text.rich(
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      TextSpan(
        style: TextStyle(fontSize: 12, color: theme.secondaryText, height: 1.35),
        children: [
          if (before.isNotEmpty) TextSpan(text: before),
          TextSpan(
            text: match,
            style: entry.isExplicitWikiLink
                ? TextStyle(color: theme.accent, fontWeight: FontWeight.w500)
                : TextStyle(
                    color: theme.headingText,
                    backgroundColor: theme.highlightBackground,
                    fontWeight: FontWeight.w500,
                  ),
          ),
          if (after.isNotEmpty) TextSpan(text: after),
        ],
      ),
    );
  }
}

String _formatNumber(int n) {
  final str = n.toString();
  if (str.length <= 3) {
    return str;
  }
  final buf = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    if (i > 0 && (str.length - i) % 3 == 0) {
      buf.write(",");
    }
    buf.write(str[i]);
  }
  return buf.toString();
}

String _formatTimestamp(DateTime dt) {
  const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
  final hh = dt.hour.toString().padLeft(2, "0");
  final mm = dt.minute.toString().padLeft(2, "0");
  return "${dt.day} ${months[dt.month - 1]} ${dt.year} at $hh:$mm";
}
