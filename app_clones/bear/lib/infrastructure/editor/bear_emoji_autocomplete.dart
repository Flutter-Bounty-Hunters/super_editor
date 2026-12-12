import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:material_ui/material_ui.dart";

/// A single entry in Bear's `:emoji` autocomplete catalog (`S20`).
@immutable
class BearEmojiEntry {
  const BearEmojiEntry({
    required this.emoji,
    required this.alias,
    required this.description,
  });

  final String emoji;
  final String alias;
  final String description;
}

/// Curated `:alias` catalog covering Bear's common emoji autocomplete queries (`S20`).
const kBearEmojiCatalog = [
  BearEmojiEntry(emoji: "😃", alias: "smile", description: "grinning face with big eyes"),
  BearEmojiEntry(emoji: "😄", alias: "smile", description: "grinning face with smiling eyes"),
  BearEmojiEntry(emoji: "😁", alias: "smile", description: "beaming face with smiling eyes"),
  BearEmojiEntry(emoji: "😆", alias: "smile", description: "grinning squinting face"),
  BearEmojiEntry(emoji: "😅", alias: "smile", description: "grinning face with sweat"),
  BearEmojiEntry(emoji: "😊", alias: "blush", description: "smiling face with smiling eyes"),
  BearEmojiEntry(emoji: "😎", alias: "sunglasses", description: "smiling face with sunglasses"),
  BearEmojiEntry(emoji: "🤔", alias: "thinking", description: "thinking face"),
  BearEmojiEntry(emoji: "🥳", alias: "party", description: "partying face"),
  BearEmojiEntry(emoji: "🐻", alias: "bear", description: "bear face"),
  BearEmojiEntry(emoji: "🐻‍❄️", alias: "polar_bear", description: "polar bear"),
  BearEmojiEntry(emoji: "🐼", alias: "panda", description: "panda face"),
  BearEmojiEntry(emoji: "🚀", alias: "rocket", description: "rocket launch"),
  BearEmojiEntry(emoji: "🔥", alias: "fire", description: "fire"),
  BearEmojiEntry(emoji: "✨", alias: "sparkles", description: "sparkles"),
  BearEmojiEntry(emoji: "⭐", alias: "star", description: "white medium star"),
  BearEmojiEntry(emoji: "💡", alias: "bulb", description: "light bulb"),
  BearEmojiEntry(emoji: "✅", alias: "check", description: "check mark button"),
  BearEmojiEntry(emoji: "❌", alias: "cross", description: "cross mark"),
  BearEmojiEntry(emoji: "⚠️", alias: "warning", description: "warning sign"),
  BearEmojiEntry(emoji: "📌", alias: "pin", description: "pushpin"),
  BearEmojiEntry(emoji: "📝", alias: "memo", description: "memo pad"),
  BearEmojiEntry(emoji: "📚", alias: "books", description: "stack of books"),
  BearEmojiEntry(emoji: "📖", alias: "book", description: "open book"),
  BearEmojiEntry(emoji: "❤️", alias: "heart", description: "red heart"),
  BearEmojiEntry(emoji: "👍", alias: "thumbsup", description: "thumbs up"),
  BearEmojiEntry(emoji: "🎉", alias: "tada", description: "party popper"),
  BearEmojiEntry(emoji: "🛠️", alias: "tools", description: "hammer and wrench"),
  BearEmojiEntry(emoji: "🔧", alias: "wrench", description: "wrench"),
  BearEmojiEntry(emoji: "⚙️", alias: "gear", description: "gear"),
  BearEmojiEntry(emoji: "🖨️", alias: "printer", description: "printer"),
  BearEmojiEntry(emoji: "🏔️", alias: "mountain", description: "snow-capped mountain"),
  BearEmojiEntry(emoji: "🌲", alias: "tree", description: "evergreen tree"),
  BearEmojiEntry(emoji: "📷", alias: "camera", description: "camera"),
  BearEmojiEntry(emoji: "✈️", alias: "airplane", description: "airplane"),
  BearEmojiEntry(emoji: "☕", alias: "coffee", description: "hot beverage"),
  BearEmojiEntry(emoji: "🍕", alias: "pizza", description: "slice of pizza"),
  BearEmojiEntry(emoji: "🎵", alias: "music", description: "musical note"),
  BearEmojiEntry(emoji: "💻", alias: "laptop", description: "laptop computer"),
  BearEmojiEntry(emoji: "🔒", alias: "lock", description: "locked padlock"),
  BearEmojiEntry(emoji: "📎", alias: "paperclip", description: "paperclip"),
  BearEmojiEntry(emoji: "🗓️", alias: "calendar", description: "spiral calendar"),
];

/// Returns matching emoji entries for a `:query` string (without leading colon).
List<BearEmojiEntry> searchBearEmojis(String query, {int limit = 6}) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) {
    return const [];
  }
  final prefixMatches = <BearEmojiEntry>[];
  final containsMatches = <BearEmojiEntry>[];
  for (final entry in kBearEmojiCatalog) {
    if (entry.alias.startsWith(q)) {
      prefixMatches.add(entry);
    } else if (entry.alias.contains(q) || entry.description.toLowerCase().contains(q)) {
      containsMatches.add(entry);
    }
  }
  return [...prefixMatches, ...containsMatches].take(limit).toList();
}

/// Active `:alias` trigger detected immediately before the caret.
@immutable
class BearEmojiTrigger {
  const BearEmojiTrigger({
    required this.nodeId,
    required this.colonOffset,
    required this.endOffset,
    required this.query,
  });

  final String nodeId;
  final int colonOffset;
  final int endOffset;
  final String query;
}

/// Bear 3.0.7 floating `:emoji` autocomplete popover (`S20`):
/// `[emoji] **matched**rest - description` with active row highlight & mouse/keyboard selection.
class BearEmojiAutocompletePopover extends StatelessWidget {
  const BearEmojiAutocompletePopover({
    super.key,
    required this.query,
    required this.matches,
    required this.selectedIndex,
    required this.theme,
    required this.onSelect,
  });

  final String query;
  final List<BearEmojiEntry> matches;
  final int selectedIndex;
  final BearThemeData theme;
  final ValueChanged<BearEmojiEntry> onSelect;

  @override
  Widget build(BuildContext context) {
    if (matches.isEmpty) {
      return const SizedBox.shrink();
    }

    final q = query.toLowerCase();

    return Material(
      color: Colors.transparent,
      child: Container(
        key: const Key("bear_emoji_popover"),
        width: 280,
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
        decoration: BoxDecoration(
          color: theme.popoverBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: theme.cardBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: theme.isDark ? 0.34 : 0.12),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < matches.length; i++)
              _EmojiRow(
                key: Key("bear_emoji_option_$i"),
                entry: matches[i],
                query: q,
                isSelected: i == selectedIndex,
                theme: theme,
                onTap: () => onSelect(matches[i]),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmojiRow extends StatefulWidget {
  const _EmojiRow({
    super.key,
    required this.entry,
    required this.query,
    required this.isSelected,
    required this.theme,
    required this.onTap,
  });

  final BearEmojiEntry entry;
  final String query;
  final bool isSelected;
  final BearThemeData theme;
  final VoidCallback onTap;

  @override
  State<_EmojiRow> createState() => _EmojiRowState();
}

class _EmojiRowState extends State<_EmojiRow> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final alias = widget.entry.alias;
    final matchStart = alias.toLowerCase().indexOf(widget.query);
    final highlighted = widget.isSelected || _hovered;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: highlighted
                ? (widget.theme.isDark ? const Color(0xFF474B5E) : const Color(0xFFEBEBEB))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              Text(
                widget.entry.emoji,
                style: const TextStyle(
                  fontSize: 17,
                  height: 1.1,
                  fontFamilyFallback: BearThemeData.bodyFontFallback,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  TextSpan(
                    style: TextStyle(
                      fontFamily: BearThemeData.bodyFontFamily,
                      fontFamilyFallback: BearThemeData.bodyFontFallback,
                      fontSize: 13.5,
                      color: widget.theme.bodyText,
                    ),
                    children: [
                      if (matchStart >= 0) ...[
                        if (matchStart > 0) TextSpan(text: alias.substring(0, matchStart)),
                        TextSpan(
                          text: alias.substring(matchStart, matchStart + widget.query.length),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: alias.substring(matchStart + widget.query.length)),
                      ] else
                        TextSpan(text: alias),
                      TextSpan(
                        text: " - ${widget.entry.description}",
                        style: TextStyle(color: widget.theme.secondaryText),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
