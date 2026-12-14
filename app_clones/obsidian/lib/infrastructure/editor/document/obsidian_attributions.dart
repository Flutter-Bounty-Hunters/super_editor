import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Highlight color palette introduced in Obsidian 1.14 (`==🔴..🟣...==`) plus default yellow (`==...==`).
enum ObsidianHighlightColor {
  defaultYellow(
    id: "default",
    label: "Default",
    emoji: "",
    swatchColor: Color(0xFFE5C84B),
  ),
  red(
    id: "red",
    label: "Red",
    emoji: "🔴",
    swatchColor: Color(0xFFE93147),
  ),
  orange(
    id: "orange",
    label: "Orange",
    emoji: "🟠",
    swatchColor: Color(0xFFEC7500),
  ),
  yellow(
    id: "yellow",
    label: "Yellow",
    emoji: "🟡",
    swatchColor: Color(0xFFE0AC00),
  ),
  green(
    id: "green",
    label: "Green",
    emoji: "🟢",
    swatchColor: Color(0xFF08B94E),
  ),
  blue(
    id: "blue",
    label: "Blue",
    emoji: "🔵",
    swatchColor: Color(0xFF086DDD),
  ),
  purple(
    id: "purple",
    label: "Purple",
    emoji: "🟣",
    swatchColor: Color(0xFF8B5CED),
  );

  static ObsidianHighlightColor? fromEmoji(String emoji) {
    for (final color in values) {
      if (color.emoji.isNotEmpty && color.emoji == emoji) {
        return color;
      }
    }
    return null;
  }

  ObsidianHighlightColor({
    required this.id,
    required this.label,
    required this.emoji,
    required this.swatchColor,
  });

  final String id;
  final String label;
  final String emoji;
  final Color swatchColor;
}

/// Highlight attribution supporting Obsidian's default yellow `==text==` and v1.14 6-color `==🔴text==` syntax.
@immutable
class ObsidianHighlightAttribution implements Attribution {
  const ObsidianHighlightAttribution(this.color);

  final ObsidianHighlightColor color;

  @override
  String get id => "obsidian_highlight_${color.id}";

  @override
  bool canMergeWith(Attribution other) => other is ObsidianHighlightAttribution && other.color == color;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ObsidianHighlightAttribution && other.color == color;

  @override
  int get hashCode => color.hashCode;

  @override
  String toString() => "ObsidianHighlightAttribution(${color.id})";
}

const obsidianDefaultHighlightAttribution = ObsidianHighlightAttribution(ObsidianHighlightColor.defaultYellow);

/// Inline `#tag` or `#parent/child` pill attribution (`S01`, `S07`, `S08`).
const obsidianTagAttribution = NamedAttribution("obsidian_tag");

/// Obsidian `%%comment%%` attribution (muted in Live Preview/Source, hidden in Reading View, `S14`).
const obsidianCommentAttribution = NamedAttribution("obsidian_comment");

/// Inline footnote reference `[^1]` superscript attribution (`S14`).
@immutable
class ObsidianFootnoteRefAttribution implements Attribution {
  const ObsidianFootnoteRefAttribution(this.label);

  final String label;

  @override
  String get id => "obsidian_footnote_ref_$label";

  @override
  bool canMergeWith(Attribution other) => other is ObsidianFootnoteRefAttribution && other.label == label;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ObsidianFootnoteRefAttribution && other.label == label;

  @override
  int get hashCode => label.hashCode;
}

/// Internal wikilink attribution (`[[Note]]`, `[[Note|Alias]]`, `[[Note#Heading]]`, `[[Note#^block]]`).
@immutable
class ObsidianWikiLinkAttribution implements Attribution {
  const ObsidianWikiLinkAttribution({
    required this.targetNoteTitle,
    this.headingFragment,
    this.blockId,
    this.alias,
    this.isResolved = true,
  });

  final String targetNoteTitle;
  final String? headingFragment;
  final String? blockId;
  final String? alias;
  final bool isResolved;

  String get rawLinkSyntax {
    final buf = StringBuffer(targetNoteTitle);
    if (headingFragment != null && headingFragment!.isNotEmpty) {
      buf.write("#$headingFragment");
    } else if (blockId != null && blockId!.isNotEmpty) {
      buf.write("#^$blockId");
    }
    if (alias != null && alias!.isNotEmpty) {
      buf.write("|$alias");
    }
    return buf.toString();
  }

  @override
  String get id => "obsidian_wikilink_$rawLinkSyntax";

  @override
  bool canMergeWith(Attribution other) => other is ObsidianWikiLinkAttribution && other == this;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ObsidianWikiLinkAttribution &&
          other.targetNoteTitle == targetNoteTitle &&
          other.headingFragment == headingFragment &&
          other.blockId == blockId &&
          other.alias == alias &&
          other.isResolved == isResolved;

  @override
  int get hashCode => Object.hash(targetNoteTitle, headingFragment, blockId, alias, isResolved);
}

/// External web link attribution (`[Label](https://...)` with trailing `↗`, `S14`).
@immutable
class ObsidianExternalLinkAttribution implements Attribution {
  const ObsidianExternalLinkAttribution(this.url);

  final String url;

  @override
  String get id => "obsidian_external_link_$url";

  @override
  bool canMergeWith(Attribution other) => other is ObsidianExternalLinkAttribution && other.url == url;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ObsidianExternalLinkAttribution && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

/// Trailing block ID anchor (`^block-id`) subtle tag attribution (`S09`).
const obsidianBlockIdAttribution = NamedAttribution("obsidian_block_id");

/// Temporary Live Preview revealed Markdown syntax delimiter (`**`, `*`, `~~`, `` ` ``, `==`, `## `, `[[`, `]]`).
@immutable
class ObsidianMarkdownSyntaxAttribution implements Attribution {
  const ObsidianMarkdownSyntaxAttribution({
    required this.forStyleId,
    required this.isOpening,
  });

  final String forStyleId;
  final bool isOpening;

  @override
  String get id => "obsidian_md_syntax_${forStyleId}_${isOpening ? 'open' : 'close'}";

  @override
  bool canMergeWith(Attribution other) =>
      other is ObsidianMarkdownSyntaxAttribution &&
      other.forStyleId == forStyleId &&
      other.isOpening == isOpening;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ObsidianMarkdownSyntaxAttribution &&
          other.forStyleId == forStyleId &&
          other.isOpening == isOpening;

  @override
  int get hashCode => Object.hash(forStyleId, isOpening);
}

/// In-note Find & Replace match attributions.
const obsidianFindMatchAttribution = NamedAttribution("obsidian_find_match");
const obsidianActiveFindMatchAttribution = NamedAttribution("obsidian_active_find_match");

/// Custom block-type attributions.
const obsidianCalloutBlockAttribution = NamedAttribution("obsidianCallout");
const obsidianTableBlockAttribution = NamedAttribution("obsidianTable");
const obsidianImageBlockAttribution = NamedAttribution("obsidianImage");
const obsidianTransclusionBlockAttribution = NamedAttribution("obsidianTransclusion");
const obsidianFootnoteDefinitionBlockAttribution = NamedAttribution("obsidianFootnoteDefinition");

/// Metadata key storing fenced code block language (`md`, `dart`, `js`, `python`, etc.).
const obsidianCodeLanguageMetadataKey = "obsidianCodeLanguage";

/// Regex matching Obsidian `#tag` and `#nested/tag` tokens.
final obsidianInlineTagRegExp = RegExp(r"(?:^|(?<=\s))#[A-Za-z][A-Za-z0-9_/-]*");

/// Returns the heading level (1–6) of [node], or `null` if it is not a heading.
int? obsidianHeadingLevelForNode(DocumentNode node) {
  if (node is! ParagraphNode) {
    return null;
  }
  final blockType = node.getMetadataValue(NodeMetadata.blockType);
  if (blockType == header1Attribution) {
    return 1;
  }
  if (blockType == header2Attribution) {
    return 2;
  }
  if (blockType == header3Attribution) {
    return 3;
  }
  if (blockType == header4Attribution) {
    return 4;
  }
  if (blockType == header5Attribution) {
    return 5;
  }
  if (blockType == header6Attribution) {
    return 6;
  }
  return null;
}

/// Returns the heading [Attribution] for a 1–6 [level].
Attribution obsidianHeaderAttributionForLevel(int level) {
  return switch (level.clamp(1, 6)) {
    1 => header1Attribution,
    2 => header2Attribution,
    3 => header3Attribution,
    4 => header4Attribution,
    5 => header5Attribution,
    _ => header6Attribution,
  };
}
