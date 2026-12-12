import "dart:ui";

import "package:bear/infrastructure/editor/document/bear_attributions.dart";
import "package:flutter/foundation.dart";
import "package:super_editor/super_editor.dart";

// ---------------------------------------------------------------------------
// 1. Editable Bear Table Node (`S08`, `S18`)
// ---------------------------------------------------------------------------

/// A caret or selection endpoint inside a [BearTableNode] cell.
@immutable
class BearTableCellPosition implements NodePosition {
  const BearTableCellPosition({
    required this.row,
    required this.col,
    this.textPosition = const TextNodePosition(offset: 0),
  });

  final int row;
  final int col;
  final TextNodePosition textPosition;

  int get offset => textPosition.offset;

  BearTableCellPosition copyWith({
    int? row,
    int? col,
    TextNodePosition? textPosition,
  }) {
    return BearTableCellPosition(
      row: row ?? this.row,
      col: col ?? this.col,
      textPosition: textPosition ?? this.textPosition,
    );
  }

  @override
  bool isEquivalentTo(NodePosition other) =>
      other is BearTableCellPosition &&
      other.row == row &&
      other.col == col &&
      other.textPosition.isEquivalentTo(textPosition);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BearTableCellPosition &&
          other.row == row &&
          other.col == col &&
          other.textPosition == textPosition;

  @override
  int get hashCode => Object.hash(row, col, textPosition);

  @override
  String toString() => "BearTableCellPosition(row: $row, col: $col, offset: ${textPosition.offset})";
}

/// A selection within a [BearTableNode], spanning either within a single cell or across cells.
@immutable
class BearTableNodeSelection implements NodeSelection {
  const BearTableNodeSelection({
    required this.base,
    required this.extent,
  });

  const BearTableNodeSelection.collapsed(BearTableCellPosition position)
      : base = position,
        extent = position;

  @override
  final BearTableCellPosition base;

  @override
  final BearTableCellPosition extent;

  bool get isCollapsed => base == extent;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BearTableNodeSelection && other.base == base && other.extent == extent;

  @override
  int get hashCode => Object.hash(base, extent);

  @override
  String toString() => "BearTableNodeSelection(base: $base, extent: $extent)";
}

/// Bear 3.0.7 editable Markdown table node with header row, alternating body rows,
/// per-column text alignment, and rich [AttributedText] cell contents.
///
/// Extends [EditableDocumentNode] so Super Editor's native caret, selection,
/// gesture, and IME pipelines edit table cells directly through `TextComponent`s
/// with zero embedded `TextField` widgets.
@immutable
class BearTableNode extends EditableDocumentNode {
  static const _imeCellSeparator = "\uFFFC";

  BearTableNode({
    required this.id,
    required List<List<AttributedText>> rows,
    List<TextAlign>? columnAlignments,
    Map<String, dynamic>? metadata,
  })  : rows = List.unmodifiable(rows.map(List<AttributedText>.unmodifiable)),
        columnAlignments = List.unmodifiable(
          columnAlignments ??
              List<TextAlign>.filled(
                rows.isEmpty ? 0 : rows.first.length,
                TextAlign.left,
              ),
        ),
        _metadata = {
          ...?metadata,
          NodeMetadata.blockType: bearTableBlockAttribution,
        };

  @override
  final String id;

  final List<List<AttributedText>> rows;
  final List<TextAlign> columnAlignments;
  final Map<String, dynamic> _metadata;

  @override
  Map<String, dynamic> get metadata => _metadata;

  int get rowCount => rows.length;
  int get columnCount => rows.isEmpty ? 0 : rows.first.length;

  TextAlign alignmentForColumn(int col) {
    if (col < 0 || col >= columnAlignments.length) {
      return TextAlign.left;
    }
    return columnAlignments[col];
  }

  BearTableCellPosition clampPosition(BearTableCellPosition pos) {
    if (rowCount == 0 || columnCount == 0) {
      return const BearTableCellPosition(row: 0, col: 0);
    }
    final r = pos.row.clamp(0, rowCount - 1);
    final c = pos.col.clamp(0, columnCount - 1);
    final len = rows[r][c].length;
    return BearTableCellPosition(
      row: r,
      col: c,
      textPosition: TextNodePosition(
        offset: pos.offset.clamp(0, len),
        affinity: pos.textPosition.affinity,
      ),
    );
  }

  BearTableNode withCellText(int row, int col, AttributedText newText) {
    final nextRows = [
      for (var r = 0; r < rows.length; r++)
        [
          for (var c = 0; c < rows[r].length; c++)
            if (r == row && c == col) newText else rows[r][c],
        ],
    ];
    return BearTableNode(
      id: id,
      rows: nextRows,
      columnAlignments: columnAlignments,
      metadata: _metadata,
    );
  }

  BearTableNode withAddedRow({int? afterRow}) {
    final insertIndex = ((afterRow ?? (rowCount - 1)) + 1).clamp(1, rowCount);
    final nextRows = [
      for (final r in rows) List<AttributedText>.from(r),
    ]..insert(
        insertIndex,
        List<AttributedText>.generate(columnCount, (_) => AttributedText()),
      );
    return BearTableNode(
      id: id,
      rows: nextRows,
      columnAlignments: columnAlignments,
      metadata: _metadata,
    );
  }

  BearTableNode withDeletedRow(int rowIndex) {
    // Always preserve at least header + 1 body row.
    if (rowCount <= 2 || rowIndex <= 0 || rowIndex >= rowCount) {
      return this;
    }
    final nextRows = [
      for (var r = 0; r < rows.length; r++)
        if (r != rowIndex) List<AttributedText>.from(rows[r]),
    ];
    return BearTableNode(
      id: id,
      rows: nextRows,
      columnAlignments: columnAlignments,
      metadata: _metadata,
    );
  }

  BearTableNode withAddedColumn({int? afterCol}) {
    final insertIndex = ((afterCol ?? (columnCount - 1)) + 1).clamp(0, columnCount);
    final nextRows = [
      for (var r = 0; r < rows.length; r++)
        [
          for (var c = 0; c < rows[r].length; c++) ...[
            if (c == insertIndex) AttributedText(r == 0 ? "Column" : ""),
            rows[r][c],
          ],
          if (insertIndex == rows[r].length) AttributedText(r == 0 ? "Column" : ""),
        ],
    ];
    final nextAligns = List<TextAlign>.from(columnAlignments)..insert(insertIndex, TextAlign.left);
    return BearTableNode(
      id: id,
      rows: nextRows,
      columnAlignments: nextAligns,
      metadata: _metadata,
    );
  }

  BearTableNode withDeletedColumn(int colIndex) {
    if (columnCount <= 1 || colIndex < 0 || colIndex >= columnCount) {
      return this;
    }
    final nextRows = [
      for (final row in rows)
        [
          for (var c = 0; c < row.length; c++)
            if (c != colIndex) row[c],
        ],
    ];
    final nextAligns = [
      for (var c = 0; c < columnAlignments.length; c++)
        if (c != colIndex) columnAlignments[c],
    ];
    return BearTableNode(
      id: id,
      rows: nextRows,
      columnAlignments: nextAligns,
      metadata: _metadata,
    );
  }

  BearTableNode withColumnAlignment(int colIndex, TextAlign align) {
    if (colIndex < 0 || colIndex >= columnCount) {
      return this;
    }
    final nextAligns = [
      for (var c = 0; c < columnCount; c++)
        if (c == colIndex) align else alignmentForColumn(c),
    ];
    return BearTableNode(
      id: id,
      rows: rows,
      columnAlignments: nextAligns,
      metadata: _metadata,
    );
  }

  // -------------------------------------------------------------------------
  // EditableDocumentNode contract
  // -------------------------------------------------------------------------

  @override
  bool canInsertTextAt(NodePosition position) => position is BearTableCellPosition && containsPosition(position);

  @override
  String serializeForIme() {
    if (rowCount == 0 || columnCount == 0) {
      return "";
    }
    final buf = StringBuffer();
    for (var r = 0; r < rowCount; r++) {
      for (var c = 0; c < columnCount; c++) {
        if (r > 0 || c > 0) {
          buf.write(_imeCellSeparator);
        }
        buf.write(rows[r][c].toPlainText());
      }
    }
    return buf.toString();
  }

  @override
  int nodePositionToImePosition(NodePosition position) {
    if (position is! BearTableCellPosition || rowCount == 0 || columnCount == 0) {
      return 0;
    }
    final clamped = clampPosition(position);
    var imeOffset = 0;
    for (var r = 0; r < rowCount; r++) {
      for (var c = 0; c < columnCount; c++) {
        if (r == clamped.row && c == clamped.col) {
          return imeOffset + clamped.offset;
        }
        imeOffset += rows[r][c].length + 1; // +1 for _imeCellSeparator
      }
    }
    return imeOffset;
  }

  @override
  NodePosition imePositionToNodePosition(int imePosition, [TextAffinity? expandedSelectionEdge]) {
    if (rowCount == 0 || columnCount == 0) {
      return const BearTableCellPosition(row: 0, col: 0);
    }
    var cursor = 0;
    for (var r = 0; r < rowCount; r++) {
      for (var c = 0; c < columnCount; c++) {
        final len = rows[r][c].length;
        if (imePosition <= cursor + len) {
          return BearTableCellPosition(
            row: r,
            col: c,
            textPosition: TextNodePosition(offset: (imePosition - cursor).clamp(0, len)),
          );
        }
        cursor += len + 1;
      }
    }
    return endPosition;
  }

  @override
  BearTableCellPosition get beginningPosition => const BearTableCellPosition(row: 0, col: 0);

  @override
  BearTableCellPosition get endPosition {
    if (rowCount == 0 || columnCount == 0) {
      return const BearTableCellPosition(row: 0, col: 0);
    }
    return BearTableCellPosition(
      row: rowCount - 1,
      col: columnCount - 1,
      textPosition: TextNodePosition(offset: rows.last.last.length),
    );
  }

  @override
  bool containsPosition(Object position) {
    if (position is! BearTableCellPosition) {
      return false;
    }
    if (position.row < 0 || position.row >= rowCount || position.col < 0 || position.col >= columnCount) {
      return false;
    }
    return position.offset >= 0 && position.offset <= rows[position.row][position.col].length;
  }

  @override
  bool isPositionCloserToStart(NodePosition position) {
    final total = serializeForIme().length;
    return nodePositionToImePosition(position) <= total / 2;
  }

  int _comparePositions(BearTableCellPosition a, BearTableCellPosition b) {
    if (a.row != b.row) {
      return a.row.compareTo(b.row);
    }
    if (a.col != b.col) {
      return a.col.compareTo(b.col);
    }
    return a.offset.compareTo(b.offset);
  }

  @override
  NodePosition selectUpstreamPosition(NodePosition position1, NodePosition position2) {
    final p1 = position1 as BearTableCellPosition;
    final p2 = position2 as BearTableCellPosition;
    return _comparePositions(p1, p2) <= 0 ? p1 : p2;
  }

  @override
  NodePosition selectDownstreamPosition(NodePosition position1, NodePosition position2) {
    final p1 = position1 as BearTableCellPosition;
    final p2 = position2 as BearTableCellPosition;
    return _comparePositions(p1, p2) >= 0 ? p1 : p2;
  }

  @override
  NodeSelection computeSelection({required NodePosition base, required NodePosition extent}) {
    return BearTableNodeSelection(
      base: base as BearTableCellPosition,
      extent: extent as BearTableCellPosition,
    );
  }

  @override
  bool canSplitAt(NodePosition position) => false;

  @override
  (DocumentNode, DocumentNode) splitAt(NodePosition nodePosition, {required String newId}) {
    throw UnsupportedError("BearTableNode cannot be split");
  }

  @override
  bool canMergeWithEndOf(DocumentNode nodeBefore) => false;

  @override
  (DocumentNode, NodePosition) mergeWithEndOf(DocumentNode nodeBefore) {
    throw UnsupportedError("BearTableNode cannot merge with previous node");
  }

  @override
  bool canMergeWithStartOf(DocumentNode nodeAfter) => false;

  @override
  (DocumentNode, NodePosition) mergeWithStartOf(DocumentNode nodeAfter) {
    throw UnsupportedError("BearTableNode cannot merge with next node");
  }

  @override
  (DocumentNode, NodePosition) deleteSelection(NodePosition base, NodePosition extent) {
    final start = clampPosition(selectUpstreamPosition(base, extent) as BearTableCellPosition);
    final end = clampPosition(selectDownstreamPosition(base, extent) as BearTableCellPosition);

    if (start == end) {
      return (this, start);
    }

    // Whole-table selection (e.g. Select All + Backspace): replace table with an empty paragraph.
    if (start == beginningPosition && end == endPosition) {
      return (
        ParagraphNode(id: id, text: AttributedText()),
        const TextNodePosition(offset: 0),
      );
    }

    // Same-cell range deletion.
    if (start.row == end.row && start.col == end.col) {
      final cell = rows[start.row][start.col];
      final updated = cell.removeRegion(startOffset: start.offset, endOffset: end.offset);
      return (withCellText(start.row, start.col, updated), start);
    }

    // Guard against IME backspace at offset 0 of a cell trying to delete only the
    // 1-char cell separator between adjacent cells: never corrupt cell boundaries.
    final startFlat = start.row * columnCount + start.col;
    final endFlat = end.row * columnCount + end.col;
    if (endFlat == startFlat + 1 &&
        start.offset == rows[start.row][start.col].length &&
        end.offset == 0) {
      return (this, end);
    }

    // Multi-cell range deletion: clear touched slices while preserving table structure.
    final nextRows = [
      for (var r = 0; r < rowCount; r++)
        [
          for (var c = 0; c < columnCount; c++)
            () {
              final flat = r * columnCount + c;
              final cell = rows[r][c];
              if (flat < startFlat || flat > endFlat) {
                return cell;
              }
              if (flat == startFlat) {
                return cell.removeRegion(startOffset: start.offset, endOffset: cell.length);
              }
              if (flat == endFlat) {
                return cell.removeRegion(startOffset: 0, endOffset: end.offset);
              }
              return AttributedText();
            }(),
        ],
    ];
    return (
      BearTableNode(
        id: id,
        rows: nextRows,
        columnAlignments: columnAlignments,
        metadata: _metadata,
      ),
      start,
    );
  }

  @override
  (DocumentNode, NodePosition) deleteFromStartToPosition(NodePosition position) {
    return deleteSelection(beginningPosition, position);
  }

  @override
  (DocumentNode, NodePosition) deleteFromPositionToEnd(NodePosition position) {
    return deleteSelection(position, endPosition);
  }

  @override
  (DocumentNode, NodePosition)? deleteUpstream(NodePosition position) {
    final pos = clampPosition(position as BearTableCellPosition);
    if (pos.offset > 0) {
      final cell = rows[pos.row][pos.col];
      final updated = cell.removeRegion(startOffset: pos.offset - 1, endOffset: pos.offset);
      return (
        withCellText(pos.row, pos.col, updated),
        BearTableCellPosition(
          row: pos.row,
          col: pos.col,
          textPosition: TextNodePosition(offset: pos.offset - 1),
        ),
      );
    }
    if (pos.row == 0 && pos.col == 0) {
      // At very start of table: let Super Editor handle upstream node interaction.
      return null;
    }
    // At start of any interior cell: keep cell boundary intact.
    return (this, pos);
  }

  @override
  (DocumentNode, NodePosition)? deleteDownstream(NodePosition position) {
    final pos = clampPosition(position as BearTableCellPosition);
    final cell = rows[pos.row][pos.col];
    if (pos.offset < cell.length) {
      final updated = cell.removeRegion(startOffset: pos.offset, endOffset: pos.offset + 1);
      return (withCellText(pos.row, pos.col, updated), pos);
    }
    if (pos.row == rowCount - 1 && pos.col == columnCount - 1) {
      return null;
    }
    return (this, pos);
  }

  String toMarkdown() {
    if (rows.isEmpty) {
      return "";
    }
    final separators = [
      for (var c = 0; c < columnCount; c++)
        switch (alignmentForColumn(c)) {
          TextAlign.center => ":---:",
          TextAlign.right => "---:",
          _ => "---",
        },
    ];
    final buf = StringBuffer()
      ..writeln("| ${rows.first.map((c) => c.toPlainText()).join(" | ")} |")
      ..writeln("| ${separators.join(" | ")} |");
    for (var r = 1; r < rows.length; r++) {
      buf.writeln("| ${rows[r].map((c) => c.toPlainText()).join(" | ")} |");
    }
    return buf.toString().trimRight();
  }

  String toCsv() {
    return rows
        .map(
          (row) => row.map((c) {
            final t = c.toPlainText().replaceAll('"', '""');
            return t.contains(",") || t.contains('"') || t.contains("\n") ? '"$t"' : t;
          }).join(","),
        )
        .join("\n");
  }

  @override
  String? copyContent(NodeSelection selection) {
    if (selection is! BearTableNodeSelection) {
      return null;
    }
    final start = clampPosition(selectUpstreamPosition(selection.base, selection.extent) as BearTableCellPosition);
    final end = clampPosition(selectDownstreamPosition(selection.base, selection.extent) as BearTableCellPosition);
    if (start == end) {
      return null;
    }
    if (start == beginningPosition && end == endPosition) {
      return toMarkdown();
    }
    if (start.row == end.row && start.col == end.col) {
      return rows[start.row][start.col].toPlainText().substring(start.offset, end.offset);
    }
    final buf = StringBuffer();
    for (var r = start.row; r <= end.row; r++) {
      if (r > start.row) {
        buf.writeln();
      }
      final colStart = r == start.row ? start.col : 0;
      final colEnd = r == end.row ? end.col : columnCount - 1;
      for (var c = colStart; c <= colEnd; c++) {
        if (c > colStart) {
          buf.write("\t");
        }
        final text = rows[r][c].toPlainText();
        final s = (r == start.row && c == start.col) ? start.offset : 0;
        final e = (r == end.row && c == end.col) ? end.offset : text.length;
        buf.write(text.substring(s, e));
      }
    }
    return buf.toString();
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    if (other is! BearTableNode) {
      return false;
    }
    return _tableRowsEqual(rows, other.rows) && listEquals(columnAlignments, other.columnAlignments);
  }

  DocumentNode copy() {
    return BearTableNode(
      id: id,
      rows: [
        for (final row in rows) [for (final cell in row) cell.copy()],
      ],
      columnAlignments: List<TextAlign>.from(columnAlignments),
      metadata: Map<String, dynamic>.from(_metadata),
    );
  }

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return BearTableNode(
      id: id,
      rows: rows,
      columnAlignments: columnAlignments,
      metadata: {..._metadata, ...newProperties},
    );
  }

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return BearTableNode(
      id: id,
      rows: rows,
      columnAlignments: columnAlignments,
      metadata: newMetadata,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BearTableNode &&
          id == other.id &&
          _tableRowsEqual(rows, other.rows) &&
          listEquals(columnAlignments, other.columnAlignments);

  @override
  int get hashCode => Object.hash(
        id,
        Object.hashAll(rows.map(Object.hashAll)),
        Object.hashAll(columnAlignments),
      );
}

bool _tableRowsEqual(List<List<AttributedText>> a, List<List<AttributedText>> b) {
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (!listEquals(a[i], b[i])) {
      return false;
    }
  }
  return true;
}

// ---------------------------------------------------------------------------
// 2. Link Preview Card Node (`S16`)
// ---------------------------------------------------------------------------

/// Bear 3.0.7 rich Link Preview card (`S16` right): hero preview banner, bold title,
/// muted domain subtitle, and bottom-right edit pencil to reopen Edit Link or revert to inline link.
@immutable
class BearLinkPreviewNode extends BlockNode {
  BearLinkPreviewNode({
    required this.id,
    required this.title,
    required this.url,
    this.subtitle,
    this.thumbnailKey = "bear_web",
    super.metadata,
  }) {
    initAddToMetadata({NodeMetadata.blockType: bearLinkPreviewBlockAttribution});
  }

  @override
  final String id;
  final String title;
  final String url;
  final String? subtitle;
  final String thumbnailKey;

  String get displayDomain {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.host.isNotEmpty) {
      return uri.host.replaceFirst(RegExp(r"^www\."), "");
    }
    return url;
  }

  BearLinkPreviewNode copyWith({
    String? title,
    String? url,
    String? subtitle,
    String? thumbnailKey,
  }) {
    return BearLinkPreviewNode(
      id: id,
      title: title ?? this.title,
      url: url ?? this.url,
      subtitle: subtitle ?? this.subtitle,
      thumbnailKey: thumbnailKey ?? this.thumbnailKey,
      metadata: metadata,
    );
  }

  @override
  String? copyContent(dynamic selection) {
    if (selection is UpstreamDownstreamNodeSelection && !selection.isCollapsed) {
      return "[$title]($url)";
    }
    return null;
  }

  @override
  bool hasEquivalentContent(DocumentNode other) =>
      other is BearLinkPreviewNode && title == other.title && url == other.url;

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) => BearLinkPreviewNode(
        id: id,
        title: title,
        url: url,
        subtitle: subtitle,
        thumbnailKey: thumbnailKey,
        metadata: {...metadata, ...newProperties},
      );

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) => BearLinkPreviewNode(
        id: id,
        title: title,
        url: url,
        subtitle: subtitle,
        thumbnailKey: thumbnailKey,
        metadata: newMetadata,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BearLinkPreviewNode &&
          id == other.id &&
          title == other.title &&
          url == other.url &&
          subtitle == other.subtitle &&
          thumbnailKey == other.thumbnailKey;

  @override
  int get hashCode => Object.hash(id, title, url, subtitle, thumbnailKey);
}

// ---------------------------------------------------------------------------
// 3. Resizable Image & Interactive GIF Media Node (`S17`)
// ---------------------------------------------------------------------------

/// Bear 3.0.7 inline resizable image or click-to-play GIF block (`S17`).
@immutable
class BearMediaNode extends BlockNode {
  BearMediaNode({
    required this.id,
    required this.caption,
    required this.artworkKey,
    this.displayWidth = 440.0,
    this.aspectRatio = 16 / 10,
    this.isGif = false,
    super.metadata,
  }) {
    initAddToMetadata({NodeMetadata.blockType: bearMediaBlockAttribution});
  }

  @override
  final String id;
  final String caption;
  final String artworkKey;
  final double displayWidth;
  final double aspectRatio;
  final bool isGif;

  BearMediaNode copyWith({
    String? caption,
    String? artworkKey,
    double? displayWidth,
    double? aspectRatio,
    bool? isGif,
  }) {
    return BearMediaNode(
      id: id,
      caption: caption ?? this.caption,
      artworkKey: artworkKey ?? this.artworkKey,
      displayWidth: displayWidth ?? this.displayWidth,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      isGif: isGif ?? this.isGif,
      metadata: metadata,
    );
  }

  @override
  String? copyContent(dynamic selection) {
    if (selection is UpstreamDownstreamNodeSelection && !selection.isCollapsed) {
      return "![$caption]($artworkKey)";
    }
    return null;
  }

  @override
  bool hasEquivalentContent(DocumentNode other) =>
      other is BearMediaNode &&
      caption == other.caption &&
      artworkKey == other.artworkKey &&
      displayWidth == other.displayWidth &&
      isGif == other.isGif;

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) => BearMediaNode(
        id: id,
        caption: caption,
        artworkKey: artworkKey,
        displayWidth: displayWidth,
        aspectRatio: aspectRatio,
        isGif: isGif,
        metadata: {...metadata, ...newProperties},
      );

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) => BearMediaNode(
        id: id,
        caption: caption,
        artworkKey: artworkKey,
        displayWidth: displayWidth,
        aspectRatio: aspectRatio,
        isGif: isGif,
        metadata: newMetadata,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BearMediaNode &&
          id == other.id &&
          caption == other.caption &&
          artworkKey == other.artworkKey &&
          displayWidth == other.displayWidth &&
          aspectRatio == other.aspectRatio &&
          isGif == other.isGif;

  @override
  int get hashCode => Object.hash(id, caption, artworkKey, displayWidth, aspectRatio, isGif);
}

// ---------------------------------------------------------------------------
// 4. PDF Attachment Card Node (Compact <-> Full-Page Preview) (`S17`)
// ---------------------------------------------------------------------------

/// Bear 3.0.7 PDF attachment node with toggleable Compact File Chip & Full-Page Preview modes (`S17` right).
@immutable
class BearPdfAttachmentNode extends BlockNode {
  BearPdfAttachmentNode({
    required this.id,
    required this.fileName,
    required this.fileSize,
    required this.dateLabel,
    this.previewSummary = "",
    this.previewBullets = const [],
    this.isExpandedPreview = false,
    super.metadata,
  }) {
    initAddToMetadata({NodeMetadata.blockType: bearPdfAttachmentBlockAttribution});
  }

  @override
  final String id;
  final String fileName;
  final String fileSize;
  final String dateLabel;
  final String previewSummary;
  final List<String> previewBullets;
  final bool isExpandedPreview;

  BearPdfAttachmentNode copyWith({
    String? fileName,
    String? fileSize,
    String? dateLabel,
    String? previewSummary,
    List<String>? previewBullets,
    bool? isExpandedPreview,
  }) {
    return BearPdfAttachmentNode(
      id: id,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      dateLabel: dateLabel ?? this.dateLabel,
      previewSummary: previewSummary ?? this.previewSummary,
      previewBullets: previewBullets ?? this.previewBullets,
      isExpandedPreview: isExpandedPreview ?? this.isExpandedPreview,
      metadata: metadata,
    );
  }

  @override
  String? copyContent(dynamic selection) {
    if (selection is UpstreamDownstreamNodeSelection && !selection.isCollapsed) {
      return "[$fileName.pdf]";
    }
    return null;
  }

  @override
  bool hasEquivalentContent(DocumentNode other) =>
      other is BearPdfAttachmentNode &&
      fileName == other.fileName &&
      isExpandedPreview == other.isExpandedPreview;

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) => BearPdfAttachmentNode(
        id: id,
        fileName: fileName,
        fileSize: fileSize,
        dateLabel: dateLabel,
        previewSummary: previewSummary,
        previewBullets: previewBullets,
        isExpandedPreview: isExpandedPreview,
        metadata: {...metadata, ...newProperties},
      );

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) => BearPdfAttachmentNode(
        id: id,
        fileName: fileName,
        fileSize: fileSize,
        dateLabel: dateLabel,
        previewSummary: previewSummary,
        previewBullets: previewBullets,
        isExpandedPreview: isExpandedPreview,
        metadata: newMetadata,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BearPdfAttachmentNode &&
          id == other.id &&
          fileName == other.fileName &&
          fileSize == other.fileSize &&
          dateLabel == other.dateLabel &&
          isExpandedPreview == other.isExpandedPreview;

  @override
  int get hashCode => Object.hash(id, fileName, fileSize, dateLabel, isExpandedPreview);
}

// ---------------------------------------------------------------------------
// 5. Editable Footnote Definition Node (`S19`, `⇧⌘E`)
// ---------------------------------------------------------------------------

/// Editable footnote definition placed at the bottom of a Bear note (`[^1]: ...`).
class BearFootnoteDefinitionNode extends TextNode {
  BearFootnoteDefinitionNode({
    required super.id,
    required this.number,
    required super.text,
    super.metadata,
  }) {
    initAddToMetadata({NodeMetadata.blockType: bearFootnoteBlockAttribution});
  }

  final int number;

  @override
  BearFootnoteDefinitionNode copyTextNodeWith({
    String? id,
    AttributedText? text,
    Map<String, dynamic>? metadata,
  }) {
    return BearFootnoteDefinitionNode(
      id: id ?? this.id,
      number: number,
      text: text ?? this.text,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return BearFootnoteDefinitionNode(
      id: id,
      number: number,
      text: text,
      metadata: {...metadata, ...newProperties},
    );
  }

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return BearFootnoteDefinitionNode(
      id: id,
      number: number,
      text: text,
      metadata: newMetadata,
    );
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is BearFootnoteDefinitionNode && number == other.number && text == other.text;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other && other is BearFootnoteDefinitionNode && number == other.number;

  @override
  int get hashCode => Object.hash(super.hashCode, number);
}
