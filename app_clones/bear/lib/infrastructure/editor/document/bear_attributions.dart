import "package:flutter/foundation.dart";
import "package:super_editor/super_editor.dart";

/// Bear's custom red-underlined text (`~text~`, `⌘U`).
///
/// Rendered with [CustomUnderlineStyler] using Bear Red (`#DA5052`) while keeping
/// the text glyph color dark (`#444444`).
const bearUnderlineType = "bear_underline";
const bearUnderlineAttribution = CustomUnderlineAttribution(bearUnderlineType);

/// Bear's yellow marker highlighter (`==text==`, `⇧⌘M`).
const bearHighlightAttribution = NamedAttribution("bear_highlight");

/// Bear's inline `#tag` pill (e.g., `#bear`, `#hobby/3D printing#`).
const bearTagAttribution = NamedAttribution("bear_tag");

/// Bear's inline `[[WikiLink]]` attribution.
@immutable
class BearWikiLinkAttribution implements Attribution {
  const BearWikiLinkAttribution({
    required this.targetNoteTitle,
    this.heading,
  });

  final String targetNoteTitle;
  final String? heading;

  @override
  String get id => "bear_wiki_link";

  @override
  bool canMergeWith(Attribution other) => this == other;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BearWikiLinkAttribution &&
          targetNoteTitle == other.targetNoteTitle &&
          heading == other.heading;

  @override
  int get hashCode => Object.hash(targetNoteTitle, heading);
}

/// Bear's muted gray revealed Markdown syntax token (`**`, `_`, `~`, `~~`, `==`, `` ` ``)
/// that appears when the caret enters/adjoins a formatted span and collapses when it leaves.
@immutable
class BearMarkdownSyntaxAttribution implements Attribution {
  const BearMarkdownSyntaxAttribution({
    required this.forStyleId,
    required this.isOpening,
  });

  /// Identifier of the style attribution this syntax token belongs to.
  final String forStyleId;

  /// `true` for opening delimiter (`**` before text), `false` for closing delimiter.
  final bool isOpening;

  @override
  String get id => "bear_markdown_syntax";

  @override
  bool canMergeWith(Attribution other) => this == other;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BearMarkdownSyntaxAttribution &&
          forStyleId == other.forStyleId &&
          isOpening == other.isOpening;

  @override
  int get hashCode => Object.hash(forStyleId, isOpening);
}

/// Bear's inline footnote superscript reference (`[^1]`, `⇧⌘E`, `S19`).
@immutable
class BearFootnoteRefAttribution implements Attribution {
  const BearFootnoteRefAttribution({
    required this.number,
  });

  final int number;

  @override
  String get id => "bear_footnote_ref";

  @override
  bool canMergeWith(Attribution other) => false;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is BearFootnoteRefAttribution && number == other.number;

  @override
  int get hashCode => number.hashCode;
}

/// Converts a positive integer into Unicode superscript digits (e.g., `12` -> `¹²`).
String bearSuperscriptNumber(int number) {
  const digits = ["⁰", "¹", "²", "³", "⁴", "⁵", "⁶", "⁷", "⁸", "⁹"];
  final chars = number.toString().split("");
  return chars.map((c) {
    final idx = int.tryParse(c);
    return idx != null ? digits[idx] : c;
  }).join();
}

/// Block type attributions for Bear rich document nodes.
const bearTableBlockAttribution = NamedAttribution("bearTable");
const bearLinkPreviewBlockAttribution = NamedAttribution("bearLinkPreview");
const bearMediaBlockAttribution = NamedAttribution("bearMedia");
const bearPdfAttachmentBlockAttribution = NamedAttribution("bearPdfAttachment");
const bearFootnoteBlockAttribution = NamedAttribution("bearFootnote");
const bearCalloutBlockAttribution = NamedAttribution("bearCallout");

/// Muted bracket attribution for `[[` and `]]` delimiters around inline wikilinks (`S13`).
const bearWikiBracketAttribution = NamedAttribution("bear_wiki_bracket");

/// Metadata key storing an optional code language tag (e.g., `py`, `dart`) on a code [ParagraphNode].
const bearCodeLanguageMetadataKey = "bearCodeLanguage";

/// Regex matching Bear tags: `#multi word#`, `#parent/child#`, or `#single_tag`.
final bearInlineTagRegExp = RegExp(
  r"(?:^|(?<=\s))(?:#([^#\n]+?)#|#([A-Za-z0-9_/\-]+))(?=$|[\s.,;:!?)])",
);

/// Returns the Markdown heading level (`1..6`) for [node], or `null` if [node] is not a heading.
int? bearHeadingLevelForNode(DocumentNode node) {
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
