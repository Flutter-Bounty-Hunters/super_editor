import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Atomic `@mention` pill attribution (`#E5F7FD` light / `#1D3443` dark; `#FFFAE0` for self/broadcast, `S01`, `S06`, `S10`, `S14`).
@immutable
class SlackMentionAttribution implements Attribution {
  const SlackMentionAttribution({
    required this.targetId,
    required this.label,
    this.isSelf = false,
    this.isBroadcast = false,
  });

  final String targetId;
  final String label;
  final bool isSelf;
  final bool isBroadcast;

  @override
  String get id => "slack_mention";

  @override
  bool canMergeWith(Attribution other) => this == other;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SlackMentionAttribution &&
          targetId == other.targetId &&
          label == other.label &&
          isSelf == other.isSelf &&
          isBroadcast == other.isBroadcast;

  @override
  int get hashCode => Object.hash(targetId, label, isSelf, isBroadcast);
}

/// Atomic `#channel` mention pill attribution (`S06`).
@immutable
class SlackChannelAttribution implements Attribution {
  const SlackChannelAttribution({
    required this.channelId,
    required this.channelName,
  });

  final String channelId;
  final String channelName;

  @override
  String get id => "slack_channel";

  @override
  bool canMergeWith(Attribution other) => this == other;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SlackChannelAttribution &&
          channelId == other.channelId &&
          channelName == other.channelName;

  @override
  int get hashCode => Object.hash(channelId, channelName);
}

/// Inline `#RRGGBB` hex color token attribution used to paint an adjacent `12x12` swatch (`S14`).
@immutable
class SlackHexColorAttribution implements Attribution {
  const SlackHexColorAttribution(this.color);

  final Color color;

  @override
  String get id => "slack_hex_color";

  @override
  bool canMergeWith(Attribution other) => this == other;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SlackHexColorAttribution && color == other.color;

  @override
  int get hashCode => color.hashCode;
}

/// Metadata key storing an optional language label on a fenced code block [ParagraphNode].
const slackCodeLanguageMetadataKey = "slackCodeLanguage";

/// Regex matching 6-digit hex color codes like `#EF4444` or `#4A154B` (`S14`).
final slackHexColorRegExp = RegExp(r"(?:^|(?<=\s|\())#([0-9A-Fa-f]{6})(?=$|[\s.,;:!?)])");

/// Regex matching bare `http(s)://...` URLs.
final slackUrlRegExp = RegExp(r"https?://[^\s<>()]+");

/// Slack's 3 late-2026 heading tiers (`¶ ⌄`: Big / Medium / Small, `S03`, `S14`).
enum SlackHeadingLevel {
  normal,
  big,
  medium,
  small,
}

SlackHeadingLevel slackHeadingLevelForNode(DocumentNode node) {
  if (node is! ParagraphNode) {
    return SlackHeadingLevel.normal;
  }
  final blockType = node.getMetadataValue(NodeMetadata.blockType);
  if (blockType == header1Attribution) {
    return SlackHeadingLevel.big;
  }
  if (blockType == header2Attribution) {
    return SlackHeadingLevel.medium;
  }
  if (blockType == header3Attribution) {
    return SlackHeadingLevel.small;
  }
  return SlackHeadingLevel.normal;
}

Attribution slackBlockAttributionForHeading(SlackHeadingLevel level) {
  return switch (level) {
    SlackHeadingLevel.big => header1Attribution,
    SlackHeadingLevel.medium => header2Attribution,
    SlackHeadingLevel.small => header3Attribution,
    SlackHeadingLevel.normal => paragraphAttribution,
  };
}

/// Parses a `#RRGGBB` hex string (with or without leading `#`) into a [Color].
Color? tryParseHexColor(String hex) {
  final clean = hex.startsWith("#") ? hex.substring(1) : hex;
  if (clean.length != 6) {
    return null;
  }
  final value = int.tryParse(clean, radix: 16);
  if (value == null) {
    return null;
  }
  return Color(0xFF000000 | value);
}
