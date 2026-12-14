import "package:material_ui/material_ui.dart";
import "package:medium/infrastructure/theme/medium_theme.dart";

/// Active inline typeahead match (`@mention` or `:emoji:`) detected at the caret.
@immutable
class MediumTypeaheadMatch {
  const MediumTypeaheadMatch({
    required this.kind,
    required this.nodeId,
    required this.startOffset,
    required this.endOffset,
    required this.query,
  });

  final MediumTypeaheadKind kind;
  final String nodeId;
  final int startOffset;
  final int endOffset;
  final String query;
}

enum MediumTypeaheadKind { mention, emoji }

@immutable
class MediumAuthorSuggestion {
  const MediumAuthorSuggestion({
    required this.handle,
    required this.displayName,
    required this.bio,
    required this.avatarColor,
  });

  final String handle;
  final String displayName;
  final String bio;
  final Color avatarColor;
}

@immutable
class MediumEmojiSuggestion {
  const MediumEmojiSuggestion({
    required this.shortcode,
    required this.emoji,
  });

  final String shortcode;
  final String emoji;
}

/// Curated offline catalogs & query detection for Medium's `@mention` and `:emoji:` popovers.
abstract final class MediumTypeaheadCatalog {
  static const authors = <MediumAuthorSuggestion>[
    MediumAuthorSuggestion(
      handle: "elena_rostova",
      displayName: "Elena Rostova",
      bio: "Staff Design Editor · Typography & digital publishing",
      avatarColor: Color(0xFF2D5F4E),
    ),
    MediumAuthorSuggestion(
      handle: "marcus_chen",
      displayName: "Marcus Chen",
      bio: "Systems engineer writing on distributed editors",
      avatarColor: Color(0xFF3E4C6E),
    ),
    MediumAuthorSuggestion(
      handle: "clara_vance",
      displayName: "Clara Vance",
      bio: "Photojournalist & Pacific Coast essayist",
      avatarColor: Color(0xFF7B4D3A),
    ),
    MediumAuthorSuggestion(
      handle: "david_okafor",
      displayName: "David Okafor",
      bio: "Editor-in-Chief, The Craft of Software",
      avatarColor: Color(0xFF56426B),
    ),
    MediumAuthorSuggestion(
      handle: "maya_sato",
      displayName: "Maya Sato",
      bio: "Architecture critic & visual systems researcher",
      avatarColor: Color(0xFF2E5B74),
    ),
  ];

  static const emojis = <MediumEmojiSuggestion>[
    MediumEmojiSuggestion(shortcode: "sparkles", emoji: "✨"),
    MediumEmojiSuggestion(shortcode: "writing", emoji: "✍️"),
    MediumEmojiSuggestion(shortcode: "clap", emoji: "👏"),
    MediumEmojiSuggestion(shortcode: "book", emoji: "📖"),
    MediumEmojiSuggestion(shortcode: "bulb", emoji: "💡"),
    MediumEmojiSuggestion(shortcode: "fire", emoji: "🔥"),
    MediumEmojiSuggestion(shortcode: "rocket", emoji: "🚀"),
    MediumEmojiSuggestion(shortcode: "coffee", emoji: "☕"),
    MediumEmojiSuggestion(shortcode: "heart", emoji: "💚"),
    MediumEmojiSuggestion(shortcode: "check", emoji: "✅"),
  ];

  /// Detects an active `@query` or `:query` immediately preceding [caretOffset] in [plainText].
  static MediumTypeaheadMatch? detect(String nodeId, String plainText, int caretOffset) {
    if (caretOffset <= 0 || caretOffset > plainText.length) {
      return null;
    }
    final prefix = plainText.substring(0, caretOffset);

    final mentionMatch = RegExp(r"(?:^|\s)@([A-Za-z0-9_]{0,24})$").firstMatch(prefix);
    if (mentionMatch != null) {
      final query = mentionMatch.group(1) ?? "";
      final start = caretOffset - query.length - 1;
      return MediumTypeaheadMatch(
        kind: MediumTypeaheadKind.mention,
        nodeId: nodeId,
        startOffset: start,
        endOffset: caretOffset,
        query: query,
      );
    }

    final emojiMatch = RegExp(r"(?:^|\s):([a-z0-9_]{1,20})$").firstMatch(prefix);
    if (emojiMatch == null) {
      return null;
    }
    final query = emojiMatch.group(1) ?? "";
    final start = caretOffset - query.length - 1;
    return MediumTypeaheadMatch(
      kind: MediumTypeaheadKind.emoji,
      nodeId: nodeId,
      startOffset: start,
      endOffset: caretOffset,
      query: query,
    );
  }

  static List<MediumAuthorSuggestion> filterAuthors(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return authors;
    }
    return authors
        .where((a) => a.displayName.toLowerCase().contains(q) || a.handle.toLowerCase().contains(q))
        .toList();
  }

  static List<MediumEmojiSuggestion> filterEmojis(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return emojis;
    }
    return emojis.where((e) => e.shortcode.contains(q)).toList();
  }
}

/// Caret-anchored popover displaying `@mention` or `:emoji:` suggestions.
class MediumTypeaheadPopover extends StatelessWidget {
  const MediumTypeaheadPopover({
    super.key,
    required this.theme,
    required this.match,
    required this.onSelectAuthor,
    required this.onSelectEmoji,
    this.maxHeight,
  });

  final MediumThemeData theme;
  final MediumTypeaheadMatch match;
  final ValueChanged<MediumAuthorSuggestion> onSelectAuthor;
  final ValueChanged<MediumEmojiSuggestion> onSelectEmoji;
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    if (match.kind == MediumTypeaheadKind.mention) {
      final results = MediumTypeaheadCatalog.filterAuthors(match.query);
      if (results.isEmpty) {
        return const SizedBox.shrink();
      }
      return _popoverContainer(
        key: const Key("medium_mention_popover"),
        width: 280,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final author in results.take(5))
              InkWell(
                key: Key("medium_mention_option_${author.handle}"),
                onTap: () => onSelectAuthor(author),
                hoverColor: theme.popoverHoverFill,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: author.avatarColor,
                        child: Text(
                          author.displayName.substring(0, 1),
                          style: const TextStyle(
                            fontFamily: MediumThemeData.sansFontFamily,
                            fontFamilyFallback: MediumThemeData.sansFontFallback,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              author.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: MediumThemeData.sansFontFamily,
                                fontFamilyFallback: MediumThemeData.sansFontFallback,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: theme.primaryInk,
                              ),
                            ),
                            Text(
                              "@${author.handle}",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: MediumThemeData.sansFontFamily,
                                fontFamilyFallback: MediumThemeData.sansFontFallback,
                                fontSize: 12,
                                color: theme.secondaryInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final results = MediumTypeaheadCatalog.filterEmojis(match.query);
    if (results.isEmpty) {
      return const SizedBox.shrink();
    }
    return _popoverContainer(
      key: const Key("medium_emoji_popover"),
      width: 210,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in results.take(6))
            InkWell(
              key: Key("medium_emoji_option_${item.shortcode}"),
              onTap: () => onSelectEmoji(item),
              hoverColor: theme.popoverHoverFill,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                child: Row(
                  children: [
                    Text(item.emoji, style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 10),
                    Text(
                      ":${item.shortcode}:",
                      style: TextStyle(
                        fontFamily: MediumThemeData.sansFontFamily,
                        fontFamilyFallback: MediumThemeData.sansFontFallback,
                        fontSize: 13,
                        color: theme.primaryInk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _popoverContainer({
    required Key key,
    required double width,
    required Widget child,
  }) {
    return Material(
      color: Colors.transparent,
      child: DecoratedBox(
        key: key,
        decoration: BoxDecoration(
          color: theme.popoverSurface,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: theme.popoverBorder),
          boxShadow: [
            BoxShadow(
              color: theme.popoverShadow,
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: SizedBox(
          width: width,
          child: maxHeight != null
              ? ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: maxHeight!),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: child,
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: child,
                ),
        ),
      ),
    );
  }
}
