import "package:flutter/foundation.dart";
import "package:super_editor/super_editor.dart";

/// Custom metadata keys stored on [DocumentNode]s in Antigravity artifacts & composer.
abstract final class AntigravityNodeMetadata {
  static const codeLanguage = "antigravity_code_language";
  static const calloutKind = "antigravity_callout_kind";
  static const imageCaption = "antigravity_image_caption";
  static const tableHeaders = "antigravity_table_headers";
  static const tableRows = "antigravity_table_rows";
}

/// Custom block types for [ParagraphNode] metadata.
const calloutBlockAttribution = NamedAttribution("antigravity_callout");

/// Inline attribution for a clickable file or artifact chip (`JS bookmarks.js`, `M↓ api-conventions.md`).
@immutable
class FileReferenceAttribution implements Attribution {
  const FileReferenceAttribution({
    required this.target,
    required this.isArtifact,
  });

  final String target;
  final bool isArtifact;

  @override
  String get id => "antigravity_file_ref_${isArtifact ? 'art' : 'file'}_$target";

  @override
  bool canMergeWith(Attribution other) =>
      other is FileReferenceAttribution && other.target == target && other.isArtifact == isArtifact;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FileReferenceAttribution &&
          runtimeType == other.runtimeType &&
          target == other.target &&
          isArtifact == other.isArtifact;

  @override
  int get hashCode => Object.hash(target, isArtifact);
}

/// Inline attribution for an anchored inline review comment highlight (`S10`, `S11`).
@immutable
class InlineCommentHighlightAttribution implements Attribution {
  const InlineCommentHighlightAttribution(this.commentId);

  final String commentId;

  @override
  String get id => "antigravity_comment_$commentId";

  @override
  bool canMergeWith(Attribution other) =>
      other is InlineCommentHighlightAttribution && other.commentId == commentId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InlineCommentHighlightAttribution &&
          runtimeType == other.runtimeType &&
          commentId == other.commentId;

  @override
  int get hashCode => commentId.hashCode;
}

/// Inline attribution for `⌘F` Find-in-Document match highlighting.
const findMatchAttribution = NamedAttribution("antigravity_find_match");
const activeFindMatchAttribution = NamedAttribution("antigravity_active_find_match");

/// Inline attribution for `@mention` chips typed inside the `SuperEditor` composer (`S06`, `S07`).
@immutable
class ComposerMentionAttribution implements Attribution {
  const ComposerMentionAttribution({
    required this.label,
    required this.kind,
    this.path,
  });

  final String label;
  final String kind;
  final String? path;

  @override
  String get id => "antigravity_mention_${kind}_${path ?? label}";

  @override
  bool canMergeWith(Attribution other) =>
      other is ComposerMentionAttribution && other.label == label && other.kind == kind && other.path == path;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ComposerMentionAttribution &&
          runtimeType == other.runtimeType &&
          label == other.label &&
          kind == other.kind &&
          path == other.path;

  @override
  int get hashCode => Object.hash(label, kind, path);
}

/// Custom [BlockNode] representing a GFM Markdown table inside Antigravity artifacts & replies.
class AntigravityTableNode extends BlockNode {
  AntigravityTableNode({
    required this.id,
    required this.headers,
    required this.rows,
    super.metadata,
  });

  @override
  final String id;

  final List<String> headers;
  final List<List<String>> rows;

  @override
  String? copyContent(dynamic selection) {
    final buf = StringBuffer()
      ..writeln("| ${headers.join(' | ')} |")
      ..writeln("| ${headers.map((_) => '---').join(' | ')} |");
    for (final row in rows) {
      buf.writeln("| ${row.join(' | ')} |");
    }
    return buf.toString();
  }

  @override
  AntigravityTableNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return AntigravityTableNode(
      id: id,
      headers: headers,
      rows: rows,
      metadata: {
        ...metadata,
        ...newProperties,
      },
    );
  }

  @override
  AntigravityTableNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return AntigravityTableNode(
      id: id,
      headers: headers,
      rows: rows,
      metadata: newMetadata,
    );
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    if (other is! AntigravityTableNode) {
      return false;
    }
    if (headers.length != other.headers.length || rows.length != other.rows.length) {
      return false;
    }
    for (var i = 0; i < headers.length; i++) {
      if (headers[i] != other.headers[i]) {
        return false;
      }
    }
    for (var r = 0; r < rows.length; r++) {
      if (rows[r].length != other.rows[r].length) {
        return false;
      }
      for (var c = 0; c < rows[r].length; c++) {
        if (rows[r][c] != other.rows[r][c]) {
          return false;
        }
      }
    }
    return true;
  }

  DocumentNode copy() {
    return AntigravityTableNode(
      id: id,
      headers: List<String>.from(headers),
      rows: rows.map(List<String>.from).toList(growable: false),
      metadata: Map<String, dynamic>.from(metadata),
    );
  }
}

/// Custom [BlockNode] representing an embedded screenshot/visual with italic caption (`S14`).
class AntigravityEmbeddedImageNode extends BlockNode {
  AntigravityEmbeddedImageNode({
    required this.id,
    required this.sourceUri,
    required this.caption,
    super.metadata,
  });

  @override
  final String id;

  final String sourceUri;
  final String caption;

  @override
  String? copyContent(dynamic selection) => "![$caption]($sourceUri)";

  @override
  AntigravityEmbeddedImageNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return AntigravityEmbeddedImageNode(
      id: id,
      sourceUri: sourceUri,
      caption: caption,
      metadata: {
        ...metadata,
        ...newProperties,
      },
    );
  }

  @override
  AntigravityEmbeddedImageNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return AntigravityEmbeddedImageNode(
      id: id,
      sourceUri: sourceUri,
      caption: caption,
      metadata: newMetadata,
    );
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is AntigravityEmbeddedImageNode &&
        other.sourceUri == sourceUri &&
        other.caption == caption;
  }

  DocumentNode copy() {
    return AntigravityEmbeddedImageNode(
      id: id,
      sourceUri: sourceUri,
      caption: caption,
      metadata: Map<String, dynamic>.from(metadata),
    );
  }
}
