import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/infrastructure/theme/slack_avatar.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";

/// Trigger kind for Slack's floating inline autocomplete popover (`S06`, `S10`, `S11`, `C02`).
enum SlackAutocompleteKind {
  mention,
  channel,
  emoji,
  slash,
}

/// Active trigger query detected at the composer caret.
@immutable
class SlackAutocompleteTrigger {
  const SlackAutocompleteTrigger({
    required this.kind,
    required this.nodeId,
    required this.startOffset,
    required this.endOffset,
    required this.query,
  });

  final SlackAutocompleteKind kind;
  final String nodeId;
  final int startOffset;
  final int endOffset;
  final String query;
}

/// Candidate item inside [SlackAutocompletePopover].
@immutable
class SlackAutocompleteItem {
  const SlackAutocompleteItem.user(this.user)
      : broadcastHandle = null,
        broadcastDescription = null,
        channel = null,
        emoji = null,
        slashCommand = null;

  const SlackAutocompleteItem.broadcast({
    required String handle,
    required String description,
  })  : broadcastHandle = handle,
        broadcastDescription = description,
        user = null,
        channel = null,
        emoji = null,
        slashCommand = null;

  const SlackAutocompleteItem.channel(this.channel)
      : user = null,
        broadcastHandle = null,
        broadcastDescription = null,
        emoji = null,
        slashCommand = null;

  const SlackAutocompleteItem.emoji(this.emoji)
      : user = null,
        broadcastHandle = null,
        broadcastDescription = null,
        channel = null,
        slashCommand = null;

  const SlackAutocompleteItem.slash(this.slashCommand)
      : user = null,
        broadcastHandle = null,
        broadcastDescription = null,
        channel = null,
        emoji = null;

  final SlackUser? user;
  final String? broadcastHandle;
  final String? broadcastDescription;
  final SlackChannel? channel;
  final SlackEmojiItem? emoji;
  final SlackSlashCommand? slashCommand;
}

/// Floating `@mention`, `#channel`, `:emoji:`, and `/slash` autocomplete card (`S06`, `S10`, `S11`, `C02`).
class SlackAutocompletePopover extends StatelessWidget {
  const SlackAutocompletePopover({
    super.key,
    required this.kind,
    required this.query,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    required this.onHoverIndex,
  });

  final SlackAutocompleteKind kind;
  final String query;
  final List<SlackAutocompleteItem> items;
  final int selectedIndex;
  final ValueChanged<SlackAutocompleteItem> onSelect;
  final ValueChanged<int> onHoverIndex;

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final headerLabel = switch (kind) {
      SlackAutocompleteKind.mention => "People & broadcast mentions",
      SlackAutocompleteKind.channel => "Channels",
      SlackAutocompleteKind.emoji => 'Emoji matching ":$query"',
      SlackAutocompleteKind.slash => "Commands",
    };

    return Material(
      color: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxHeight: 260, minWidth: 280, maxWidth: 440),
        decoration: BoxDecoration(
          color: palette.popoverBg,
          borderRadius: BorderRadius.circular(SlackLayout.popoverRadius),
          border: Border.all(color: palette.popoverBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: palette.isDark ? 0.45 : 0.14),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              child: Text(
                headerLabel,
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.secondaryMutedInk,
                ),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: 6),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final isSelected = index == selectedIndex;
                  return MouseRegion(
                    onEnter: (_) => onHoverIndex(index),
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => onSelect(item),
                      child: ColoredBox(
                        color: isSelected
                            ? palette.autocompleteSelectedRowBg
                            : Colors.transparent,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          child: _buildRow(item, palette, isSelected: isSelected),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(
    SlackAutocompleteItem item,
    SlackPalette palette, {
    required bool isSelected,
  }) {
    final primaryColor = isSelected ? Colors.white : palette.primaryInk;
    final secondaryColor =
        isSelected ? Colors.white.withValues(alpha: 0.85) : palette.secondaryMutedInk;

    if (item.user != null) {
      final user = item.user!;
      return Row(
        children: [
          SlackAvatar(user: user, size: 20, borderRadius: 4),
          const SizedBox(width: 8),
          Text(
            user.displayName,
            style: TextStyle(
              fontFamily: SlackTypography.primaryFontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: primaryColor,
            ),
          ),
          const SizedBox(width: 6),
          SlackPresenceDot(
            presence: user.presence,
            size: 8,
            awayBorderColor: isSelected ? Colors.white70 : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              user.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 13,
                color: secondaryColor,
              ),
            ),
          ),
        ],
      );
    }

    if (item.broadcastHandle != null) {
      return Row(
        children: [
          Icon(Icons.campaign_rounded, size: 18, color: primaryColor),
          const SizedBox(width: 8),
          Text(
            "@${item.broadcastHandle}",
            style: TextStyle(
              fontFamily: SlackTypography.primaryFontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: primaryColor,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              item.broadcastDescription ?? "",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 13,
                color: secondaryColor,
              ),
            ),
          ),
        ],
      );
    }

    if (item.channel != null) {
      final ch = item.channel!;
      return Row(
        children: [
          Text(
            "#",
            style: TextStyle(
              fontFamily: SlackTypography.primaryFontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: primaryColor,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            ch.name,
            style: TextStyle(
              fontFamily: SlackTypography.primaryFontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: primaryColor,
            ),
          ),
          if (ch.topic.isNotEmpty) ...[
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                ch.topic,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: 12.5,
                  color: secondaryColor,
                ),
              ),
            ),
          ],
        ],
      );
    }

    if (item.emoji != null) {
      final emoji = item.emoji!;
      return Row(
        children: [
          Text(emoji.emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 10),
          _HighlightedShortcode(
            shortcode: ":${emoji.shortcode}:",
            query: query,
            textColor: primaryColor,
            highlightBg: palette.emojiMatchHighlightBg,
          ),
        ],
      );
    }

    if (item.slashCommand != null) {
      final cmd = item.slashCommand!;
      return Row(
        children: [
          Text(
            cmd.name,
            style: TextStyle(
              fontFamily: SlackTypography.primaryFontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: primaryColor,
            ),
          ),
          if (cmd.hint.isNotEmpty) ...[
            const SizedBox(width: 6),
            Text(
              cmd.hint,
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 13,
                color: secondaryColor,
              ),
            ),
          ],
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              cmd.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontFamilyFallback: SlackTypography.fontFamilyFallback,
                fontSize: 12.5,
                color: secondaryColor,
              ),
            ),
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }
}

/// Highlights the matched substring in `:shortcode:` with Slack's signature `#F2C744` pale yellow (`S11`).
class _HighlightedShortcode extends StatelessWidget {
  const _HighlightedShortcode({
    required this.shortcode,
    required this.query,
    required this.textColor,
    required this.highlightBg,
  });

  final String shortcode;
  final String query;
  final Color textColor;
  final Color highlightBg;

  @override
  Widget build(BuildContext context) {
    final lower = shortcode.toLowerCase();
    final q = query.toLowerCase();
    final matchIdx = q.isEmpty ? -1 : lower.indexOf(q);

    final baseStyle = TextStyle(
      fontFamily: SlackTypography.primaryFontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: textColor,
    );

    if (matchIdx == -1) {
      return Text(shortcode, style: baseStyle);
    }

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: shortcode.substring(0, matchIdx)),
          TextSpan(
            text: shortcode.substring(matchIdx, matchIdx + q.length),
            style: baseStyle.copyWith(
              backgroundColor: highlightBg,
              color: const Color(0xFF1D1C1D),
            ),
          ),
          TextSpan(text: shortcode.substring(matchIdx + q.length)),
        ],
      ),
    );
  }
}
