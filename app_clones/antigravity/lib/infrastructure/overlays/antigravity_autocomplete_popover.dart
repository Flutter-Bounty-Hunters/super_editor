import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/infrastructure/theme/antigravity_icons.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:material_ui/material_ui.dart";

/// Floating `@` context-mention fuzzy autocomplete popover (`S06`).
class AntigravityMentionPopover extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final visible = items.take(8).toList(growable: false);
    return Container(
      key: const Key("antigravity_mention_popover"),
      width: 390,
      constraints: const BoxConstraints(maxHeight: 280),
      decoration: BoxDecoration(
        color: AntigravityColors.elevatedCard,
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
          : ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: visible.length,
              itemBuilder: (context, index) {
                final item = visible[index];
                final isSelected = index == selectedIndex;
                return _MentionRow(
                  key: Key("antigravity_mention_item_$index"),
                  item: item,
                  query: query,
                  isSelected: isSelected,
                  onTap: () => onSelect(item),
                );
              },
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      child: InkWell(
        borderRadius: BorderRadius.circular(7),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? AntigravityColors.popoverHoverRow : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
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
                      Flexible(
                        child: Text(
                          item.subtitle,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AntigravityColors.textMuted,
                            fontSize: 12,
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
      ),
    );
  }
}

/// Floating `/` slash command autocomplete popover (`S03`, docs: `slash-commands`).
class AntigravitySlashPopover extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final visible = items.take(8).toList(growable: false);
    return Container(
      key: const Key("antigravity_slash_popover"),
      width: 390,
      constraints: const BoxConstraints(maxHeight: 280),
      decoration: BoxDecoration(
        color: AntigravityColors.elevatedCard,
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
          : ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: visible.length,
              itemBuilder: (context, index) {
                final item = visible[index];
                final isSelected = index == selectedIndex;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  child: InkWell(
                    key: Key("antigravity_slash_item_$index"),
                    borderRadius: BorderRadius.circular(7),
                    onTap: () => onSelect(item),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? AntigravityColors.popoverHoverRow : Colors.transparent,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Row(
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 165),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1F2736),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: _FuzzyHighlightedText(
                                text: "/${item.name}",
                                query: query,
                                baseStyle: const TextStyle(
                                  color: AntigravityColors.inlineCode,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: AntigravityTypography.monoFamily,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.description,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AntigravityColors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 84),
                            child: Text(
                              item.group,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AntigravityColors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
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
      var qi = 0;
      for (var i = 0; i < lower.length && qi < q.length; i++) {
        if (lower[i] == q[qi]) {
          matchedIndices.add(i);
          qi++;
        }
      }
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
