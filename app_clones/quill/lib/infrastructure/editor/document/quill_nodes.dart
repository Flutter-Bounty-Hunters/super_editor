import "package:collection/collection.dart";
import "package:flutter/foundation.dart";
import "package:super_editor/super_editor.dart";

/// A single line inside a Quill v2 line-oriented code block (`.ql-code-block`).
///
/// Adjacent [QuillCodeBlockLineNode]s visually coalesce into a single dark
/// `#23241F` container with one top-right language dropdown (`S03`, `S11`).
/// Toggling code-block off on a subset of lines splits only those lines back
/// into plain paragraphs.
class QuillCodeBlockLineNode extends TextNode {
  QuillCodeBlockLineNode({
    required super.id,
    required super.text,
    this.language = "plain",
    super.metadata,
  });

  final String language;

  QuillCodeBlockLineNode copyWithLine({
    String? id,
    AttributedText? text,
    String? language,
    Map<String, dynamic>? metadata,
  }) {
    return QuillCodeBlockLineNode(
      id: id ?? this.id,
      text: text ?? this.text.copyText(0),
      language: language ?? this.language,
      metadata: metadata ?? copyMetadata(),
    );
  }

  @override
  QuillCodeBlockLineNode copyTextNodeWith({
    String? id,
    AttributedText? text,
    Map<String, dynamic>? metadata,
  }) {
    return copyWithLine(
      id: id,
      text: text,
      metadata: metadata,
    );
  }

  @override
  QuillCodeBlockLineNode copy() {
    return QuillCodeBlockLineNode(
      id: id,
      text: text.copyText(0),
      language: language,
      metadata: copyMetadata(),
    );
  }

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return copyWithLine(metadata: {...metadata, ...newProperties});
  }

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return copyWithLine(metadata: Map<String, dynamic>.from(newMetadata));
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is QuillCodeBlockLineNode && super.hasEquivalentContent(other) && language == other.language;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other && other is QuillCodeBlockLineNode && runtimeType == other.runtimeType && language == other.language;

  @override
  int get hashCode => super.hashCode ^ language.hashCode;
}

/// Block video embed node (`iframe.ql-video`, `S12`).
class QuillVideoNode extends BlockNode {
  QuillVideoNode({
    required this.id,
    required this.videoUrl,
    super.metadata,
  });

  @override
  final String id;

  final String videoUrl;

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return QuillVideoNode(
      id: id,
      videoUrl: videoUrl,
      metadata: {...metadata, ...newProperties},
    );
  }

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return QuillVideoNode(
      id: id,
      videoUrl: videoUrl,
      metadata: Map<String, dynamic>.from(newMetadata),
    );
  }

  @override
  String? copyContent(dynamic selection) {
    if (selection is UpstreamDownstreamNodeSelection && !selection.isCollapsed) {
      return videoUrl;
    }
    return null;
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is QuillVideoNode && videoUrl == other.videoUrl;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other && other is QuillVideoNode && runtimeType == other.runtimeType && id == other.id && videoUrl == other.videoUrl;

  @override
  int get hashCode => super.hashCode ^ id.hashCode ^ videoUrl.hashCode;
}

/// A single cell inside a [QuillTableNode].
@immutable
class QuillTableCell {
  const QuillTableCell({
    required this.id,
    required this.text,
  });

  final String id;
  final AttributedText text;

  QuillTableCell copyWith({AttributedText? text}) {
    return QuillTableCell(
      id: id,
      text: text ?? this.text.copyText(0),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuillTableCell && runtimeType == other.runtimeType && id == other.id && text == other.text;

  @override
  int get hashCode => id.hashCode ^ text.hashCode;
}

/// Built-in Quill v2 fixed-layout table node (`S13`, `modules/table.ts`).
class QuillTableNode extends BlockNode {
  QuillTableNode({
    required this.id,
    required List<List<QuillTableCell>> rows,
    super.metadata,
  }) : rows = rows.map(List<QuillTableCell>.unmodifiable).toList(growable: false);

  @override
  final String id;

  final List<List<QuillTableCell>> rows;

  int get rowCount => rows.length;
  int get columnCount => rows.isEmpty ? 0 : rows.first.length;

  QuillTableNode copyWithRows(List<List<QuillTableCell>> newRows) {
    return QuillTableNode(
      id: id,
      rows: newRows,
      metadata: copyMetadata(),
    );
  }

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return QuillTableNode(
      id: id,
      rows: rows,
      metadata: {...metadata, ...newProperties},
    );
  }

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return QuillTableNode(
      id: id,
      rows: rows,
      metadata: Map<String, dynamic>.from(newMetadata),
    );
  }

  @override
  String? copyContent(dynamic selection) {
    if (selection is UpstreamDownstreamNodeSelection && !selection.isCollapsed) {
      return rows.map((r) => r.map((c) => c.text.toPlainText()).join("\t")).join("\n");
    }
    return null;
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is QuillTableNode && const DeepCollectionEquality().equals(rows, other.rows);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is QuillTableNode &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          const DeepCollectionEquality().equals(rows, other.rows);

  @override
  int get hashCode => super.hashCode ^ id.hashCode ^ const DeepCollectionEquality().hash(rows);
}
