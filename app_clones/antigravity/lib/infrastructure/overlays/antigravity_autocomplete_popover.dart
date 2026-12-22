import "dart:async";

import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/infrastructure/theme/antigravity_icons.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:flutter/material.dart";

/// Floating `@` context-mention fuzzy autocomplete popover (`S06`).
class AntigravityMentionPopover extends StatefulWidget {
  static String _sectionLabel(MentionItemKind kind) {
    switch (kind) {
      case MentionItemKind.rule:
      case MentionItemKind.conversation:
        return "Browse";
      case MentionItemKind.plugin:
        return "Plugins";
      case MentionItemKind.file:
      case MentionItemKind.folder:
        return "Files";
      case MentionItemKind.artifact:
        return "Artifacts";
    }
  }

  const AntigravityMentionPopover({
    super.key,
    required this.items,
    required this.query,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<MentionItem> items;
  final String query;
  final int selectedIndex;
  final ValueChanged<MentionItem> onSelect;

  @override
  State<AntigravityMentionPopover> createState() => _AntigravityMentionPopoverState();
}

class _AntigravityMentionPopoverState extends State<AntigravityMentionPopover> {
  final _rowKeys = <int, GlobalKey>{};

  @override
  void didUpdateWidget(covariant AntigravityMentionPopover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final ctx = _rowKeys[widget.selectedIndex]?.currentContext;
        if (ctx != null) {
          unawaited(
            Scrollable.ensureVisible(
              ctx,
              alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
            ),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.items.take(8).toList(growable: false);
    final lowerQuery = widget.query.trim().toLowerCase();
    final isRulesScope = lowerQuery.startsWith("rules:");
    final isConvScope = lowerQuery.startsWith("conversation:");
    final highlightQuery = isRulesScope
        ? widget.query.trim().substring("rules:".length).trim()
        : isConvScope
            ? widget.query.trim().substring("conversation:".length).trim()
            : widget.query;

    // Build flat widget rows with grouped section headers (`Browse`, `Plugins`, `Files`) matching `S06`.
    final rows = <Widget>[];
    String? lastSection;
    for (var index = 0; index < visible.length; index++) {
      final item = visible[index];
      final section = isRulesScope
          ? "Rules"
          : isConvScope
              ? "Conversations"
              : AntigravityMentionPopover._sectionLabel(item.kind);
      if (section != lastSection) {
        rows.add(
          Padding(
            padding: EdgeInsets.fromLTRB(12, lastSection == null ? 8 : 10, 12, 4),
            child: Text(
              section,
              style: const TextStyle(
                color: AntigravityColors.textMuted,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );
        lastSection = section;
      }
      final rowKey = _rowKeys.putIfAbsent(index, GlobalKey.new);
      rows.add(
        KeyedSubtree(
          key: rowKey,
          child: _MentionRow(
            key: Key("antigravity_mention_item_$index"),
            item: item,
            query: highlightQuery,
            isSelected: index == widget.selectedIndex,
            onTap: () => widget.onSelect(item),
          ),
        ),
      );
    }

    return Container(
      key: const Key("antigravity_mention_popover"),
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 296),
      decoration: BoxDecoration(
        color: AntigravityColors.sidebarAndTitlebar,
        borderRadius: BorderRadius.circular(AntigravityLayout.popoverRadius),
        border: Border.all(color: AntigravityColors.hairlineBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: visible.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Text(
                "No matching files, rules, or conversations",
                style: TextStyle(
                  color: AntigravityColors.textMuted,
                  fontSize: 13,
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rows,
              ),
            ),
    );
  }
}

class _MentionRow extends StatelessWidget {
  const _MentionRow({
    super.key,
    required this.item,
    required this.query,
    required this.isSelected,
    required this.onTap,
  });

  final MentionItem item;
  final String query;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        color: isSelected ? AntigravityColors.sidebarActiveRow : Colors.transparent,
        child: Row(
          children: [
            SizedBox(
              width: 18,
              child: Center(
                child: FileTypeBadge(
                  filename: item.label,
                  isFolder: item.kind == MentionItemKind.folder,
                  isRule: item.kind == MentionItemKind.rule,
                  isPlugin: item.kind == MentionItemKind.plugin,
                  isConversation: item.kind == MentionItemKind.conversation,
                ),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: _FuzzyHighlightedText(
                      text: item.label,
                      query: query,
                      baseStyle: const TextStyle(
                        color: AntigravityColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (item.subtitle.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FuzzyHighlightedText(
                        text: item.subtitle,
                        query: query,
                        baseStyle: const TextStyle(
                          color: AntigravityColors.textMuted,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Floating `/` slash command autocomplete popover (`S19`, `S20`, `S21`).
///
/// Flat, ungrouped single list with monochrome outline icon, command name without a leading `/`,
/// blue `#2F71E3` fuzzy-match tinting, and muted inline description on the same line.
class AntigravitySlashPopover extends StatefulWidget {
  const AntigravitySlashPopover({
    super.key,
    required this.items,
    required this.query,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<SlashCommandItem> items;
  final String query;
  final int selectedIndex;
  final ValueChanged<SlashCommandItem> onSelect;

  @override
  State<AntigravitySlashPopover> createState() => _AntigravitySlashPopoverState();
}

class _AntigravitySlashPopoverState extends State<AntigravitySlashPopover> {
  final _rowKeys = <int, GlobalKey>{};

  @override
  void didUpdateWidget(covariant AntigravitySlashPopover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        final ctx = _rowKeys[widget.selectedIndex]?.currentContext;
        if (ctx != null) {
          unawaited(
            Scrollable.ensureVisible(
              ctx,
              alignmentPolicy: widget.selectedIndex > oldWidget.selectedIndex
                  ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
                  : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
            ),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = widget.items.take(8).toList(growable: false);
    final rows = <Widget>[];
    for (var index = 0; index < visible.length; index++) {
      final item = visible[index];
      final isSelected = index == widget.selectedIndex;
      final rowKey = _rowKeys.putIfAbsent(index, GlobalKey.new);
      rows.add(
        KeyedSubtree(
          key: rowKey,
          child: InkWell(
            key: Key("antigravity_slash_item_$index"),
            onTap: () => widget.onSelect(item),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7.5),
              color: isSelected ? AntigravityColors.sidebarActiveRow : Colors.transparent,
              child: Row(
                children: [
                  SizedBox(
                    width: 18,
                    child: Center(
                      child: Icon(
                        slashCommandIcon(item.name),
                        size: 14.5,
                        color: AntigravityColors.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _FuzzyHighlightedText(
                    text: item.name,
                    query: widget.query,
                    baseStyle: const TextStyle(
                      color: AntigravityColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      item.description,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AntigravityColors.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      key: const Key("antigravity_slash_popover"),
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 280),
      decoration: BoxDecoration(
        color: AntigravityColors.sidebarAndTitlebar,
        borderRadius: BorderRadius.circular(AntigravityLayout.popoverRadius),
        border: Border.all(color: AntigravityColors.hairlineBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: visible.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Text(
                "No matching slash commands",
                style: TextStyle(
                  color: AntigravityColors.textMuted,
                  fontSize: 13,
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rows,
              ),
            ),
    );
  }
}

class _FuzzyHighlightedText extends StatelessWidget {
  const _FuzzyHighlightedText({
    required this.text,
    required this.query,
    required this.baseStyle,
  });

  final String text;
  final String query;
  final TextStyle baseStyle;

  @override
  Widget build(BuildContext context) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return Text(text, style: baseStyle, overflow: TextOverflow.ellipsis);
    }

    final lower = text.toLowerCase();
    final matchedIndices = <int>{};
    final contiguous = lower.indexOf(q);
    if (contiguous != -1) {
      for (var i = contiguous; i < contiguous + q.length; i++) {
        matchedIndices.add(i);
      }
    } else {
      final candidate = <int>{};
      var qi = 0;
      for (var i = 0; i < lower.length && qi < q.length; i++) {
        if (lower[i] == q[qi]) {
          candidate.add(i);
          qi++;
        }
      }
      if (qi == q.length) {
        matchedIndices.addAll(candidate);
      }
    }

    if (matchedIndices.isEmpty) {
      return Text(text, style: baseStyle, overflow: TextOverflow.ellipsis, maxLines: 1);
    }

    final spans = <TextSpan>[];
    for (var i = 0; i < text.length; i++) {
      final isMatch = matchedIndices.contains(i);
      spans.add(
        TextSpan(
          text: text[i],
          style: isMatch
              ? baseStyle.copyWith(
                  color: AntigravityColors.primaryBlue,
                  fontWeight: FontWeight.w700,
                )
              : baseStyle,
        ),
      );
    }

    return Text.rich(
      TextSpan(children: spans),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    );
  }
}
