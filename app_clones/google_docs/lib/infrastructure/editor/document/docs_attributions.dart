import "package:flutter/foundation.dart";
import "package:super_editor/super_editor.dart";

/// Additional block type attributions matching Google Docs' full Styles menu
/// (`Normal text`, `Title`, `Subtitle`, `Heading 1` – `Heading 6`).
const docsTitleBlockAttribution = NamedAttribution("docs_title");
const docsSubtitleBlockAttribution = NamedAttribution("docs_subtitle");

/// Inline monospace code attribution (used in `.MD` mode and Markdown paste, `S06`).
const docsInlineCodeAttribution = NamedAttribution("docs_inline_code");

/// Anchors a text span to a comment thread in the right margin (`S01`, `C04`).
@immutable
class DocsCommentAttribution implements Attribution {
  const DocsCommentAttribution(this.threadId);

  final String threadId;

  @override
  String get id => "docs_comment_$threadId";

  @override
  bool canMergeWith(Attribution other) => other is DocsCommentAttribution && other.threadId == threadId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is DocsCommentAttribution && other.threadId == threadId;

  @override
  int get hashCode => threadId.hashCode;
}

/// Suggesting mode tracked insertion (`#006F21` green ink, `S05`).
@immutable
class DocsSuggestedInsertionAttribution implements Attribution {
  const DocsSuggestedInsertionAttribution(this.suggestionId);

  final String suggestionId;

  @override
  String get id => "docs_suggest_ins_$suggestionId";

  @override
  bool canMergeWith(Attribution other) =>
      other is DocsSuggestedInsertionAttribution && other.suggestionId == suggestionId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is DocsSuggestedInsertionAttribution && other.suggestionId == suggestionId;

  @override
  int get hashCode => suggestionId.hashCode;
}

/// Suggesting mode tracked deletion (`#006F21` green strikethrough ink, `S05`).
@immutable
class DocsSuggestedDeletionAttribution implements Attribution {
  const DocsSuggestedDeletionAttribution(this.suggestionId);

  final String suggestionId;

  @override
  String get id => "docs_suggest_del_$suggestionId";

  @override
  bool canMergeWith(Attribution other) =>
      other is DocsSuggestedDeletionAttribution && other.suggestionId == suggestionId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is DocsSuggestedDeletionAttribution && other.suggestionId == suggestionId;

  @override
  int get hashCode => suggestionId.hashCode;
}

/// Bookmark anchor attribution for internal `Headings and bookmarks` links (`S07`, `S12`).
@immutable
class DocsBookmarkAttribution implements Attribution {
  const DocsBookmarkAttribution(this.bookmarkId, this.label);

  final String bookmarkId;
  final String label;

  @override
  String get id => "docs_bookmark_$bookmarkId";

  @override
  bool canMergeWith(Attribution other) => other is DocsBookmarkAttribution && other.bookmarkId == bookmarkId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is DocsBookmarkAttribution && other.bookmarkId == bookmarkId;

  @override
  int get hashCode => bookmarkId.hashCode;
}

/// Paragraph metadata keys used by Google Docs blocks.
abstract final class DocsNodeMetadata {
  static const leftIndentPx = "docsLeftIndentPx";
  static const firstLineIndentPx = "docsFirstLineIndentPx";
  static const rightIndentPx = "docsRightIndentPx";
  static const lineSpacing = "docsLineSpacing";
  static const spaceBeforePt = "docsSpaceBeforePt";
  static const spaceAfterPt = "docsSpaceAfterPt";
  static const checklistStrikethrough = "docsChecklistStrikethrough";
  static const collapsedHeading = "docsCollapsedHeading";
  static const headingSectionHidden = "docsHeadingSectionHidden";
}
