import "package:flutter/foundation.dart";
import "package:super_editor/super_editor.dart";

/// Block attribution for Medium's **Pull Quote** (2nd toggle of `"` / `⌘+Opt+5`).
const mediumPullQuoteAttribution = NamedAttribution("medium_pull_quote");

/// Block attribution for Medium's **Syntax-Highlighted Code Block** (` ``` ` / `⌘+Opt+6` / `+ -> { }`).
const mediumCodeBlockAttribution = NamedAttribution("medium_code_block");

/// Inline attribution representing **upright roman inversion** inside an italic Blockquote.
const mediumInverseItalicsAttribution = NamedAttribution("medium_inverse_italics");

/// Inline attribution for numeric superscripts created via `^` + digits (`6^7` -> `6⁷`).
const mediumSuperscriptAttribution = NamedAttribution("medium_superscript");

/// Inline attribution for `@user` mentions rendered in Medium green (`#1A8917`).
@immutable
class MediumMentionAttribution implements Attribution {
  const MediumMentionAttribution({
    required this.handle,
    required this.displayName,
  });

  final String handle;
  final String displayName;

  @override
  String get id => "medium_mention:$handle";

  @override
  bool canMergeWith(Attribution other) => other is MediumMentionAttribution && other.handle == handle;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MediumMentionAttribution && handle == other.handle && displayName == other.displayName;

  @override
  int get hashCode => Object.hash(handle, displayName);
}

/// Metadata keys stored on [ParagraphNode] for Medium-specific block state.
abstract final class MediumMetadataKeys {
  static const dropCap = "medium_drop_cap";
  static const codeLanguage = "medium_code_language";
  static const privateNote = "medium_private_note";
}

/// Semantic positional role computed for a [ParagraphNode] inside a Medium story (`C01`, `S02`).
///
/// Medium does NOT use separate Kicker/Title/Subtitle block buttons; instead,
/// Large `T` (`header1Attribution`) and Small `T` (`header2Attribution`) resolve
/// dynamically based on their position at the top of the document:
/// - Line 0 (`header1`) -> [title]
/// - Line 0 (`header2`) followed immediately by Line 1 (`header1`) -> [kicker], [title]
/// - Line immediately after [title] with `header2` -> [subtitle]
/// - All other `header1` / `header2` nodes -> [header] / [subheader]
enum MediumPositionalRole {
  kicker,
  title,
  subtitle,
  header,
  subheader,
  blockquote,
  pullQuote,
  codeBlock,
  paragraph,
}

/// Utilities for computing Medium's positional header state machine, TK detection,
/// formatting permissions, and live selection word count.
abstract final class MediumDocumentSemantics {
  static final _tkWordRegex = RegExp(r"\bTK\b");
  static final _wordSplitRegex = RegExp(r"\S+");

  /// Resolves the exact [MediumPositionalRole] of [node] inside [document].
  static MediumPositionalRole resolveRole(Document document, ParagraphNode node) {
    final blockType = node.getMetadataValue(NodeMetadata.blockType);
    if (blockType == mediumCodeBlockAttribution) {
      return MediumPositionalRole.codeBlock;
    }
    if (blockType == blockquoteAttribution) {
      return MediumPositionalRole.blockquote;
    }
    if (blockType == mediumPullQuoteAttribution) {
      return MediumPositionalRole.pullQuote;
    }

    final index = document.getNodeIndexById(node.id);
    if (index < 0) {
      if (blockType == header1Attribution) {
        return MediumPositionalRole.header;
      }
      if (blockType == header2Attribution) {
        return MediumPositionalRole.subheader;
      }
      return MediumPositionalRole.paragraph;
    }

    // Check if document starts with Kicker (idx 0 = H2) + Title (idx 1 = H1).
    final firstNode = document.getNodeAt(0);
    final secondNode = document.nodeCount > 1 ? document.getNodeAt(1) : null;
    final hasKickerAboveTitle = firstNode is ParagraphNode &&
        firstNode.getMetadataValue(NodeMetadata.blockType) == header2Attribution &&
        secondNode is ParagraphNode &&
        secondNode.getMetadataValue(NodeMetadata.blockType) == header1Attribution;

    if (hasKickerAboveTitle) {
      if (index == 0) {
        return MediumPositionalRole.kicker;
      }
      if (index == 1) {
        return MediumPositionalRole.title;
      }
      if (index == 2 && blockType == header2Attribution) {
        return MediumPositionalRole.subtitle;
      }
    } else {
      final hasTitleAtZero =
          firstNode is ParagraphNode && firstNode.getMetadataValue(NodeMetadata.blockType) == header1Attribution;
      if (hasTitleAtZero) {
        if (index == 0) {
          return MediumPositionalRole.title;
        }
        if (index == 1 && blockType == header2Attribution) {
          return MediumPositionalRole.subtitle;
        }
      }
    }

    if (blockType == header1Attribution) {
      return MediumPositionalRole.header;
    }
    if (blockType == header2Attribution) {
      return MediumPositionalRole.subheader;
    }
    return MediumPositionalRole.paragraph;
  }

  /// Whether Bold (`B`) and Italic (`i`) are permitted for [role] (`S03`, `C03`).
  ///
  /// Medium disables Bold and Italic on Kickers, Titles, Subtitles, Headers,
  /// Subheaders, Pull Quotes, and Code Blocks.
  static bool allowsBoldAndItalic(MediumPositionalRole role) {
    return switch (role) {
      MediumPositionalRole.paragraph || MediumPositionalRole.blockquote => true,
      MediumPositionalRole.kicker ||
      MediumPositionalRole.title ||
      MediumPositionalRole.subtitle ||
      MediumPositionalRole.header ||
      MediumPositionalRole.subheader ||
      MediumPositionalRole.pullQuote ||
      MediumPositionalRole.codeBlock =>
        false,
    };
  }

  /// Whether the contextual Drop Cap icon should appear in the floating dark toolbar (`S04`, `S05`, `S01`).
  ///
  /// Appears ONLY when the normalized selection starts at offset 0 of a normal body paragraph.
  static bool canShowDropCapForSelection(Document document, DocumentSelection selection) {
    if (selection.isCollapsed) {
      return false;
    }
    final normalized = selection.normalize(document);
    final startNode = document.getNodeById(normalized.start.nodeId);
    if (startNode is! ParagraphNode) {
      return false;
    }
    final role = resolveRole(document, startNode);
    if (role != MediumPositionalRole.paragraph) {
      return false;
    }
    final startPos = normalized.start.nodePosition;
    if (startPos is! TextNodePosition) {
      return false;
    }
    return startPos.offset == 0 && startNode.text.toPlainText().trim().isNotEmpty;
  }

  /// Returns `true` if [text] contains a standalone uppercase `TK` publishing placeholder (`S07`).
  static bool containsTkPlaceholder(String text) => _tkWordRegex.hasMatch(text);

  /// Counts paragraphs in [document] containing an unresolved `TK` placeholder.
  static int countTkReminders(Document document) {
    var count = 0;
    for (var i = 0; i < document.nodeCount; i++) {
      final node = document.getNodeAt(i);
      if (node is TextNode && containsTkPlaceholder(node.text.toPlainText())) {
        count++;
      }
    }
    return count;
  }

  /// Computes the live selected word count displayed in the top-left header (`S01`).
  static int countSelectedWords(Document document, DocumentSelection? selection) {
    if (selection == null || selection.isCollapsed) {
      return 0;
    }
    final normalized = selection.normalize(document);
    final nodes = document.getNodesInside(normalized.start, normalized.end);
    final buffer = StringBuffer();

    for (final node in nodes) {
      if (node is! TextNode) {
        continue;
      }
      final plain = node.text.toPlainText();
      var start = 0;
      var end = plain.length;

      if (node.id == normalized.start.nodeId && normalized.start.nodePosition is TextNodePosition) {
        start = (normalized.start.nodePosition as TextNodePosition).offset.clamp(0, plain.length);
      }
      if (node.id == normalized.end.nodeId && normalized.end.nodePosition is TextNodePosition) {
        end = (normalized.end.nodePosition as TextNodePosition).offset.clamp(0, plain.length);
      }
      if (start < end) {
        if (buffer.isNotEmpty) {
          buffer.write(" ");
        }
        buffer.write(plain.substring(start, end));
      }
    }

    final text = buffer.toString().trim();
    if (text.isEmpty) {
      return 0;
    }
    return _wordSplitRegex.allMatches(text).length;
  }

  /// Extracts the current story's primary title text (falls back to `"Untitled story"`).
  static String extractStoryTitle(Document document) {
    for (var i = 0; i < document.nodeCount; i++) {
      final node = document.getNodeAt(i);
      if (node is! ParagraphNode || resolveRole(document, node) != MediumPositionalRole.title) {
        continue;
      }
      final t = node.text.toPlainText().trim();
      if (t.isNotEmpty) {
        return t;
      }
    }
    for (var i = 0; i < document.nodeCount; i++) {
      final node = document.getNodeAt(i);
      if (node is! TextNode) {
        continue;
      }
      final t = node.text.toPlainText().trim();
      if (t.isNotEmpty) {
        return t;
      }
    }
    return "Untitled story";
  }

  /// Extracts the current story's subtitle text (or first body sentence fallback).
  static String extractStorySubtitle(Document document) {
    for (var i = 0; i < document.nodeCount; i++) {
      final node = document.getNodeAt(i);
      if (node is! ParagraphNode || resolveRole(document, node) != MediumPositionalRole.subtitle) {
        continue;
      }
      final t = node.text.toPlainText().trim();
      if (t.isNotEmpty) {
        return t;
      }
    }
    for (var i = 0; i < document.nodeCount; i++) {
      final node = document.getNodeAt(i);
      if (node is! ParagraphNode || resolveRole(document, node) != MediumPositionalRole.paragraph) {
        continue;
      }
      final t = node.text.toPlainText().trim();
      if (t.isNotEmpty) {
        return t.length > 140 ? "${t.substring(0, 140)}..." : t;
      }
    }
    return "";
  }
}
