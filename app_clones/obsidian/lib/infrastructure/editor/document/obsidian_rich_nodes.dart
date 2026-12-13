import "dart:ui";

import "package:flutter/foundation.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";

// ---------------------------------------------------------------------------
// 1. Visual Table Editor Node (`S10`, `C01`)
// ---------------------------------------------------------------------------

/// Caret or selection endpoint inside an [ObsidianTableNode] cell.
@immutable
class ObsidianTableCellPosition implements NodePosition {
  const ObsidianTableCellPosition({
    required this.row,
    required this.col,
    this.textPosition = const TextNodePosition(offset: 0),
  });

  final int row;
  final int col;
  final TextNodePosition textPosition;

  int get offset => textPosition.offset;

  ObsidianTableCellPosition copyWith({
    int? row,
    int? col,
    TextNodePosition? textPosition,
  }) {
    return ObsidianTableCellPosition(
      row: row ?? this.row,
      col: col ?? this.col,
      textPosition: textPosition ?? this.textPosition,
    );
  }

  @override
  bool isEquivalentTo(NodePosition other) =>
      other is ObsidianTableCellPosition &&
      other.row == row &&
      other.col == col &&
      other.textPosition.isEquivalentTo(textPosition);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ObsidianTableCellPosition &&
          other.row == row &&
          other.col == col &&
          other.textPosition == textPosition;

  @override
  int get hashCode => Object.hash(row, col, textPosition);

  @override
  String toString() => "ObsidianTableCellPosition(row: $row, col: $col, offset: ${textPosition.offset})";
}

/// Selection inside an [ObsidianTableNode].
@immutable
class ObsidianTableNodeSelection implements NodeSelection {
  const ObsidianTableNodeSelection({
    required this.base,
    required this.extent,
  });

  const ObsidianTableNodeSelection.collapsed(ObsidianTableCellPosition position)
      : base = position,
        extent = position;

  @override
  final ObsidianTableCellPosition base;

  @override
  final ObsidianTableCellPosition extent;

  bool get isCollapsed => base == extent;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ObsidianTableNodeSelection && other.base == base && other.extent == extent;

  @override
  int get hashCode => Object.hash(base, extent);
}

/// Obsidian 1.15.1 Visual Table Editor node backed by GFM pipe tables (`S10`, `C01`).
///
/// Extends [EditableDocumentNode] so Super Editor's native caret, IME, selection, and
/// undo/redo pipelines edit table cells directly through [TextComponent]s (zero `TextField`s).
@immutable
class ObsidianTableNode extends EditableDocumentNode {
  static const _imeCellSeparator = "\uFFFC";

  ObsidianTableNode({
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
          NodeMetadata.blockType: obsidianTableBlockAttribution,
        } {
    initAddToMetadata(_metadata);
  }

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

  ObsidianTableCellPosition clampPosition(ObsidianTableCellPosition pos) {
    if (rowCount == 0 || columnCount == 0) {
      return const ObsidianTableCellPosition(row: 0, col: 0);
    }
    final r = pos.row.clamp(0, rowCount - 1);
    final c = pos.col.clamp(0, columnCount - 1);
    final len = rows[r][c].length;
    return ObsidianTableCellPosition(
      row: r,
      col: c,
      textPosition: TextNodePosition(
        offset: pos.offset.clamp(0, len),
        affinity: pos.textPosition.affinity,
      ),
    );
  }

  ObsidianTableNode withCellText(int row, int col, AttributedText newText) {
    final nextRows = [
      for (var r = 0; r < rows.length; r++)
        [
          for (var c = 0; c < rows[r].length; c++)
            if (r == row && c == col) newText else rows[r][c],
        ],
    ];
    return ObsidianTableNode(
      id: id,
      rows: nextRows,
      columnAlignments: columnAlignments,
      metadata: _metadata,
    );
  }

  ObsidianTableNode withAddedRow({int? atIndex}) {
    final insertIndex = (atIndex ?? rowCount).clamp(1, rowCount);
    final nextRows = [
      for (final r in rows) List<AttributedText>.from(r),
    ]..insert(
        insertIndex,
        List<AttributedText>.generate(columnCount, (_) => AttributedText()),
      );
    return ObsidianTableNode(
      id: id,
      rows: nextRows,
      columnAlignments: columnAlignments,
      metadata: _metadata,
    );
  }

  ObsidianTableNode withDuplicatedRow(int rowIndex) {
    if (rowIndex <= 0 || rowIndex >= rowCount) {
      return this;
    }
    final nextRows = [
      for (final r in rows) List<AttributedText>.from(r),
    ]..insert(
        rowIndex + 1,
        [for (final cell in rows[rowIndex]) cell.copy()],
      );
    return ObsidianTableNode(
      id: id,
      rows: nextRows,
      columnAlignments: columnAlignments,
      metadata: _metadata,
    );
  }

  ObsidianTableNode withMovedRow(int fromIndex, int toIndex) {
    // Row 0 is the table header; only body rows (1..rowCount-1) reorder.
    if (fromIndex <= 0 || fromIndex >= rowCount) {
      return this;
    }
    final clampedTo = toIndex.clamp(1, rowCount - 1);
    if (fromIndex == clampedTo) {
      return this;
    }
    final nextRows = [for (final r in rows) List<AttributedText>.from(r)];
    final moved = nextRows.removeAt(fromIndex);
    nextRows.insert(clampedTo, moved);
    return ObsidianTableNode(
      id: id,
      rows: nextRows,
      columnAlignments: columnAlignments,
      metadata: _metadata,
    );
  }

  ObsidianTableNode withDeletedRow(int rowIndex) {
    if (rowCount <= 2 || rowIndex <= 0 || rowIndex >= rowCount) {
      return this;
    }
    final nextRows = [
      for (var r = 0; r < rows.length; r++)
        if (r != rowIndex) List<AttributedText>.from(rows[r]),
    ];
    return ObsidianTableNode(
      id: id,
      rows: nextRows,
      columnAlignments: columnAlignments,
      metadata: _metadata,
    );
  }

  ObsidianTableNode withAddedColumn({int? atIndex}) {
    final insertIndex = (atIndex ?? columnCount).clamp(0, columnCount);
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
    return ObsidianTableNode(
      id: id,
      rows: nextRows,
      columnAlignments: nextAligns,
      metadata: _metadata,
    );
  }

  ObsidianTableNode withDuplicatedColumn(int colIndex) {
    if (colIndex < 0 || colIndex >= columnCount) {
      return this;
    }
    final insertIndex = colIndex + 1;
    final nextRows = [
      for (var r = 0; r < rows.length; r++)
        [
          for (var c = 0; c < rows[r].length; c++) ...[
            rows[r][c],
            if (c == colIndex) rows[r][c].copy(),
          ],
        ],
    ];
    final nextAligns = List<TextAlign>.from(columnAlignments)..insert(insertIndex, alignmentForColumn(colIndex));
    return ObsidianTableNode(
      id: id,
      rows: nextRows,
      columnAlignments: nextAligns,
      metadata: _metadata,
    );
  }

  ObsidianTableNode withMovedColumn(int fromCol, int toCol) {
    if (fromCol < 0 || fromCol >= columnCount) {
      return this;
    }
    final clampedTo = toCol.clamp(0, columnCount - 1);
    if (fromCol == clampedTo) {
      return this;
    }
    final nextRows = [
      for (final r in rows)
        () {
          final copy = List<AttributedText>.from(r);
          final moved = copy.removeAt(fromCol);
          copy.insert(clampedTo, moved);
          return copy;
        }(),
    ];
    final nextAligns = List<TextAlign>.from(columnAlignments);
    final movedAlign = nextAligns.removeAt(fromCol);
    nextAligns.insert(clampedTo, movedAlign);
    return ObsidianTableNode(
      id: id,
      rows: nextRows,
      columnAlignments: nextAligns,
      metadata: _metadata,
    );
  }

  ObsidianTableNode withDeletedColumn(int colIndex) {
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
    return ObsidianTableNode(
      id: id,
      rows: nextRows,
      columnAlignments: nextAligns,
      metadata: _metadata,
    );
  }

  ObsidianTableNode withColumnAlignment(int colIndex, TextAlign align) {
    if (colIndex < 0 || colIndex >= columnCount) {
      return this;
    }
    final nextAligns = [
      for (var c = 0; c < columnCount; c++)
        if (c == colIndex) align else alignmentForColumn(c),
    ];
    return ObsidianTableNode(
      id: id,
      rows: rows,
      columnAlignments: nextAligns,
      metadata: _metadata,
    );
  }

  ObsidianTableNode withSortedByColumn(int colIndex, {required bool ascending}) {
    if (rowCount <= 2 || colIndex < 0 || colIndex >= columnCount) {
      return this;
    }
    final header = List<AttributedText>.from(rows.first);
    final body = [for (var r = 1; r < rowCount; r++) List<AttributedText>.from(rows[r])]
      ..sort((a, b) {
        final aText = a[colIndex].toPlainText().trim();
        final bText = b[colIndex].toPlainText().trim();
        final aNum = double.tryParse(aText.split(RegExp(r"[\s–-]")).first);
        final bNum = double.tryParse(bText.split(RegExp(r"[\s–-]")).first);
        final cmp = (aNum != null && bNum != null)
            ? aNum.compareTo(bNum)
            : aText.toLowerCase().compareTo(bText.toLowerCase());
        return ascending ? cmp : -cmp;
      });
    return ObsidianTableNode(
      id: id,
      rows: [header, ...body],
      columnAlignments: columnAlignments,
      metadata: _metadata,
    );
  }

  String toMarkdown() {
    if (rowCount == 0 || columnCount == 0) {
      return "";
    }
    final seps = [
      for (var c = 0; c < columnCount; c++)
        switch (alignmentForColumn(c)) {
          TextAlign.center => ":---:",
          TextAlign.right => "---:",
          _ => ":---",
        },
    ];
    final buf = StringBuffer()
      ..writeln("| ${rows.first.map((c) => c.toPlainText()).join(" | ")} |")
      ..writeln("| ${seps.join(" | ")} |");
    for (var r = 1; r < rowCount; r++) {
      buf.writeln("| ${rows[r].map((c) => c.toPlainText()).join(" | ")} |");
    }
    return buf.toString().trimRight();
  }

  // -------------------------------------------------------------------------
  // EditableDocumentNode contract
  // -------------------------------------------------------------------------

  @override
  bool canInsertTextAt(NodePosition position) =>
      position is ObsidianTableCellPosition && containsPosition(position);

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
    if (position is! ObsidianTableCellPosition || rowCount == 0 || columnCount == 0) {
      return 0;
    }
    final clamped = clampPosition(position);
    var imeOffset = 0;
    for (var r = 0; r < rowCount; r++) {
      for (var c = 0; c < columnCount; c++) {
        if (r == clamped.row && c == clamped.col) {
          return imeOffset + clamped.offset;
        }
        imeOffset += rows[r][c].length + 1;
      }
    }
    return imeOffset;
  }

  @override
  NodePosition imePositionToNodePosition(int imePosition, [TextAffinity? expandedSelectionEdge]) {
    if (rowCount == 0 || columnCount == 0) {
      return const ObsidianTableCellPosition(row: 0, col: 0);
    }
    var cursor = 0;
    for (var r = 0; r < rowCount; r++) {
      for (var c = 0; c < columnCount; c++) {
        final len = rows[r][c].length;
        if (imePosition <= cursor + len) {
          return ObsidianTableCellPosition(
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
  ObsidianTableCellPosition get beginningPosition => const ObsidianTableCellPosition(row: 0, col: 0);

  @override
  ObsidianTableCellPosition get endPosition {
    if (rowCount == 0 || columnCount == 0) {
      return const ObsidianTableCellPosition(row: 0, col: 0);
    }
    return ObsidianTableCellPosition(
      row: rowCount - 1,
      col: columnCount - 1,
      textPosition: TextNodePosition(offset: rows.last.last.length),
    );
  }

  @override
  bool containsPosition(Object position) {
    if (position is! ObsidianTableCellPosition) {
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

  int _comparePositions(ObsidianTableCellPosition a, ObsidianTableCellPosition b) {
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
    final p1 = position1 as ObsidianTableCellPosition;
    final p2 = position2 as ObsidianTableCellPosition;
    return _comparePositions(p1, p2) <= 0 ? p1 : p2;
  }

  @override
  NodePosition selectDownstreamPosition(NodePosition position1, NodePosition position2) {
    final p1 = position1 as ObsidianTableCellPosition;
    final p2 = position2 as ObsidianTableCellPosition;
    return _comparePositions(p1, p2) >= 0 ? p1 : p2;
  }

  @override
  NodeSelection computeSelection({required NodePosition base, required NodePosition extent}) {
    return ObsidianTableNodeSelection(
      base: base as ObsidianTableCellPosition,
      extent: extent as ObsidianTableCellPosition,
    );
  }

  @override
  bool canSplitAt(NodePosition position) => false;

  @override
  (DocumentNode, DocumentNode) splitAt(NodePosition nodePosition, {required String newId}) {
    throw UnsupportedError("ObsidianTableNode cannot be split");
  }

  @override
  bool canMergeWithEndOf(DocumentNode nodeBefore) => false;

  @override
  (DocumentNode, NodePosition) mergeWithEndOf(DocumentNode nodeBefore) {
    throw UnsupportedError("ObsidianTableNode cannot merge");
  }

  @override
  bool canMergeWithStartOf(DocumentNode nodeAfter) => false;

  @override
  (DocumentNode, NodePosition) mergeWithStartOf(DocumentNode nodeAfter) {
    throw UnsupportedError("ObsidianTableNode cannot merge");
  }

  @override
  (DocumentNode, NodePosition) deleteSelection(NodePosition base, NodePosition extent) {
    final start = clampPosition(selectUpstreamPosition(base, extent) as ObsidianTableCellPosition);
    final end = clampPosition(selectDownstreamPosition(base, extent) as ObsidianTableCellPosition);
    if (start == end) {
      return (this, start);
    }
    if (start == beginningPosition && end == endPosition) {
      return (ParagraphNode(id: id, text: AttributedText()), const TextNodePosition(offset: 0));
    }
    if (start.row == end.row && start.col == end.col) {
      final cell = rows[start.row][start.col];
      final updated = cell.removeRegion(startOffset: start.offset, endOffset: end.offset);
      return (withCellText(start.row, start.col, updated), start);
    }
    final startFlat = start.row * columnCount + start.col;
    final endFlat = end.row * columnCount + end.col;
    if (endFlat == startFlat + 1 && start.offset == rows[start.row][start.col].length && end.offset == 0) {
      return (this, end);
    }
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
      ObsidianTableNode(id: id, rows: nextRows, columnAlignments: columnAlignments, metadata: _metadata),
      start,
    );
  }

  @override
  (DocumentNode, NodePosition) deleteFromStartToPosition(NodePosition position) =>
      deleteSelection(beginningPosition, position);

  @override
  (DocumentNode, NodePosition) deleteFromPositionToEnd(NodePosition position) =>
      deleteSelection(position, endPosition);

  @override
  (DocumentNode, NodePosition)? deleteUpstream(NodePosition position) {
    final pos = clampPosition(position as ObsidianTableCellPosition);
    if (pos.offset > 0) {
      final cell = rows[pos.row][pos.col];
      final updated = cell.removeRegion(startOffset: pos.offset - 1, endOffset: pos.offset);
      return (
        withCellText(pos.row, pos.col, updated),
        ObsidianTableCellPosition(
          row: pos.row,
          col: pos.col,
          textPosition: TextNodePosition(offset: pos.offset - 1),
        ),
      );
    }
    if (pos.row == 0 && pos.col == 0) {
      return null;
    }
    return (this, pos);
  }

  @override
  (DocumentNode, NodePosition)? deleteDownstream(NodePosition position) {
    final pos = clampPosition(position as ObsidianTableCellPosition);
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

  (DocumentNode, NodePosition) insertPlainText(
    NodePosition position,
    String text, {
    Set<Attribution> attributions = const {},
  }) {
    final pos = clampPosition(position as ObsidianTableCellPosition);
    final cell = rows[pos.row][pos.col];
    final updated = cell.insertString(
      textToInsert: text,
      startOffset: pos.offset,
      applyAttributions: attributions,
    );
    return (
      withCellText(pos.row, pos.col, updated),
      ObsidianTableCellPosition(
        row: pos.row,
        col: pos.col,
        textPosition: TextNodePosition(offset: pos.offset + text.length),
      ),
    );
  }

  @override
  String copyContent(NodeSelection selection) {
    if (selection is! ObsidianTableNodeSelection) {
      return "";
    }
    final start = clampPosition(selectUpstreamPosition(selection.base, selection.extent) as ObsidianTableCellPosition);
    final end = clampPosition(selectDownstreamPosition(selection.base, selection.extent) as ObsidianTableCellPosition);
    if (start.row == end.row && start.col == end.col) {
      return rows[start.row][start.col].toPlainText().substring(start.offset, end.offset);
    }
    final buf = StringBuffer();
    for (var r = start.row; r <= end.row; r++) {
      if (r > start.row) {
        buf.writeln();
      }
      final cStart = r == start.row ? start.col : 0;
      final cEnd = r == end.row ? end.col : columnCount - 1;
      for (var c = cStart; c <= cEnd; c++) {
        if (c > cStart) {
          buf.write("\t");
        }
        buf.write(rows[r][c].toPlainText());
      }
    }
    return buf.toString();
  }

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return ObsidianTableNode(
      id: id,
      rows: rows,
      columnAlignments: columnAlignments,
      metadata: {..._metadata, ...newProperties},
    );
  }

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return ObsidianTableNode(
      id: id,
      rows: rows,
      columnAlignments: columnAlignments,
      metadata: newMetadata,
    );
  }

  DocumentNode copy() {
    return ObsidianTableNode(
      id: id,
      rows: [
        for (final row in rows) [for (final cell in row) cell.copy()],
      ],
      columnAlignments: List<TextAlign>.from(columnAlignments),
      metadata: Map<String, dynamic>.from(_metadata),
    );
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    if (other is! ObsidianTableNode) {
      return false;
    }
    if (other.rowCount != rowCount || other.columnCount != columnCount) {
      return false;
    }
    for (var c = 0; c < columnCount; c++) {
      if (other.alignmentForColumn(c) != alignmentForColumn(c)) {
        return false;
      }
    }
    for (var r = 0; r < rowCount; r++) {
      for (var c = 0; c < columnCount; c++) {
        if (other.rows[r][c] != rows[r][c]) {
          return false;
        }
      }
    }
    return true;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ObsidianTableNode &&
          other.id == id &&
          hasEquivalentContent(other) &&
          mapEquals(_metadata, other._metadata);

  @override
  int get hashCode => Object.hash(
        id,
        Object.hashAll(rows.expand((r) => r)),
        Object.hashAll(columnAlignments),
      );
}

// ---------------------------------------------------------------------------
// 2. Interactive Resizable Image Embed Node (`S15`, v1.13 Keyboard Workflow)
// ---------------------------------------------------------------------------

/// Resizable image embed node (`![[filename.png|width]]`) supporting:
/// - Purple `#8660D1` selection frame + corner drag-to-resize (`S15`)
/// - Floating top-right `</>` toggle to view/edit raw Markdown syntax
/// - v1.13 keyboard shortcuts (`+`/`-`/`0`/`Enter`) and full-screen Lightbox viewer
@immutable
class ObsidianImageNode extends BlockNode {
  static const minWidth = 140.0;
  static const maxWidth = 680.0;
  static const defaultEmbedWidth = 360.0;

  static final _wikiImagePattern = RegExp(
    r"^!\[\[([^\]|\n]+\.(?:png|jpe?g|webp|gif|svg))(?:\|(\d{2,4})(?:x(\d{2,4}))?)?\]\]$",
    caseSensitive: false,
  );
  static final _markdownImagePattern = RegExp(
    r"^!\[([^\]|\n]*)(?:\|(\d{2,4})(?:x(\d{2,4}))?)?\]\(([^)\s]+)\)$",
    caseSensitive: false,
  );
  static final _imageExtPattern = RegExp(r"\.(?:png|jpe?g|webp|gif|svg)(?:[?#].*)?$", caseSensitive: false);

  /// Parses Obsidian wiki-image (`![[file.png|360]]`) or Markdown image (`![caption|360](url.png)`) syntax.
  static ({String fileName, double? width, double? height, String caption})? parseMarkdownSyntax(String raw) {
    final trimmed = raw.trim();
    final wikiMatch = _wikiImagePattern.firstMatch(trimmed);
    if (wikiMatch != null) {
      final fileName = wikiMatch.group(1)!.trim();
      final width = wikiMatch.group(2) != null ? double.tryParse(wikiMatch.group(2)!) : null;
      final height = wikiMatch.group(3) != null ? double.tryParse(wikiMatch.group(3)!) : null;
      return (fileName: fileName, width: width, height: height, caption: "");
    }

    final mdMatch = _markdownImagePattern.firstMatch(trimmed);
    if (mdMatch != null) {
      final caption = (mdMatch.group(1) ?? "").trim();
      final width = mdMatch.group(2) != null ? double.tryParse(mdMatch.group(2)!) : null;
      final height = mdMatch.group(3) != null ? double.tryParse(mdMatch.group(3)!) : null;
      final target = mdMatch.group(4)!.trim();
      if (_imageExtPattern.hasMatch(target) || target.startsWith("http://") || target.startsWith("https://")) {
        final fileName = target.split("/").last.split("?").first;
        return (
          fileName: fileName.isNotEmpty ? fileName : target,
          width: width,
          height: height,
          caption: caption,
        );
      }
    }
    return null;
  }

  /// Infers a deterministic vector artwork key from an embedded image filename.
  static String inferArtworkKey(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.contains("arch") || lower.contains("system") || lower.contains("flow") || lower.contains("diagram")) {
      return "architecture";
    }
    return "constellation";
  }

  ObsidianImageNode({
    required this.id,
    required this.fileName,
    required this.artworkKey,
    this.caption = "",
    this.width = 460.0,
    this.defaultWidth = 460.0,
    this.aspectRatio = 16 / 10,
    this.showRawMarkdown = false,
    Map<String, dynamic>? metadata,
  }) : super(
          metadata: {
            ...?metadata,
            NodeMetadata.blockType: obsidianImageBlockAttribution,
          },
        );

  @override
  final String id;

  final String fileName;
  final String artworkKey;
  final String caption;
  final double width;
  final double defaultWidth;
  final double aspectRatio;
  final bool showRawMarkdown;

  String get markdownSyntax {
    final rounded = width.round();
    if ((width - defaultWidth).abs() < 2) {
      return "![[$fileName]]";
    }
    return "![[$fileName|$rounded]]";
  }

  ObsidianImageNode copyWithImage({
    String? fileName,
    String? artworkKey,
    double? width,
    double? aspectRatio,
    bool? showRawMarkdown,
    String? caption,
  }) {
    final nextFileName = fileName ?? this.fileName;
    return ObsidianImageNode(
      id: id,
      fileName: nextFileName,
      artworkKey: artworkKey ?? (fileName != null ? inferArtworkKey(nextFileName) : this.artworkKey),
      caption: caption ?? this.caption,
      width: (width ?? this.width).clamp(minWidth, maxWidth),
      defaultWidth: defaultWidth,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      showRawMarkdown: showRawMarkdown ?? this.showRawMarkdown,
      metadata: Map<String, dynamic>.from(metadata),
    );
  }

  @override
  String? copyContent(NodeSelection selection) => markdownSyntax;

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return ObsidianImageNode(
      id: id,
      fileName: fileName,
      artworkKey: artworkKey,
      caption: caption,
      width: width,
      defaultWidth: defaultWidth,
      aspectRatio: aspectRatio,
      showRawMarkdown: showRawMarkdown,
      metadata: {...metadata, ...newProperties},
    );
  }

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return ObsidianImageNode(
      id: id,
      fileName: fileName,
      artworkKey: artworkKey,
      caption: caption,
      width: width,
      defaultWidth: defaultWidth,
      aspectRatio: aspectRatio,
      showRawMarkdown: showRawMarkdown,
      metadata: newMetadata,
    );
  }

  DocumentNode copy() {
    return ObsidianImageNode(
      id: id,
      fileName: fileName,
      artworkKey: artworkKey,
      caption: caption,
      width: width,
      defaultWidth: defaultWidth,
      aspectRatio: aspectRatio,
      showRawMarkdown: showRawMarkdown,
      metadata: Map<String, dynamic>.from(metadata),
    );
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is ObsidianImageNode &&
        other.fileName == fileName &&
        other.artworkKey == artworkKey &&
        other.caption == caption &&
        other.width == width &&
        other.showRawMarkdown == showRawMarkdown;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ObsidianImageNode && other.id == id && hasEquivalentContent(other);

  @override
  int get hashCode => Object.hash(id, fileName, artworkKey, caption, width, showRawMarkdown);
}

// ---------------------------------------------------------------------------
// 3. Note / Heading / Block Transclusion Node (`![[Note]]`, `S16`)
// ---------------------------------------------------------------------------

/// Live transclusion embed (`![[Note]]`, `![[Note#Heading]]`, `![[Note#^block]]`) (`S16`).
@immutable
class ObsidianTransclusionNode extends BlockNode {
  static final _transclusionPattern = RegExp(r"^!\[\[([^\[\]\n]+)\]\]$");

  /// Parses standalone `![[Note]]`, `![[Note#Heading]]`, or `![[Note#^blockId]]` syntax.
  /// Returns `null` for image embeds (handled by [ObsidianImageNode.parseMarkdownSyntax]).
  static ({String targetNoteTitle, String? headingFragment, String? blockId})? parseMarkdownSyntax(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || ObsidianImageNode.parseMarkdownSyntax(trimmed) != null) {
      return null;
    }
    final match = _transclusionPattern.firstMatch(trimmed);
    if (match == null) {
      return null;
    }
    var inner = (match.group(1) ?? "").trim();
    if (inner.isEmpty) {
      return null;
    }
    final pipeIdx = inner.indexOf("|");
    if (pipeIdx >= 0) {
      inner = inner.substring(0, pipeIdx).trim();
    }
    if (inner.isEmpty) {
      return null;
    }

    var targetNoteTitle = inner;
    String? headingFragment;
    String? blockId;

    final hashIdx = inner.indexOf("#");
    if (hashIdx >= 0) {
      targetNoteTitle = inner.substring(0, hashIdx).trim();
      final frag = inner.substring(hashIdx + 1).trim();
      if (frag.startsWith("^")) {
        final id = frag.substring(1).trim();
        if (id.isNotEmpty) {
          blockId = id;
        }
      } else if (frag.isNotEmpty) {
        headingFragment = frag;
      }
    }

    if (targetNoteTitle.isEmpty) {
      return null;
    }
    return (
      targetNoteTitle: targetNoteTitle,
      headingFragment: headingFragment,
      blockId: blockId,
    );
  }

  ObsidianTransclusionNode({
    required this.id,
    required this.targetNoteTitle,
    this.headingFragment,
    this.blockId,
    this.showRawMarkdown = false,
    Map<String, dynamic>? metadata,
  }) : super(
          metadata: {
            ...?metadata,
            NodeMetadata.blockType: obsidianTransclusionBlockAttribution,
          },
        );

  @override
  final String id;

  final String targetNoteTitle;
  final String? headingFragment;
  final String? blockId;
  final bool showRawMarkdown;

  String get syntax {
    if (headingFragment != null && headingFragment!.isNotEmpty) {
      return "![[$targetNoteTitle#$headingFragment]]";
    }
    if (blockId != null && blockId!.isNotEmpty) {
      return "![[$targetNoteTitle#^$blockId]]";
    }
    return "![[$targetNoteTitle]]";
  }

  ObsidianTransclusionNode copyWithTransclusion({
    String? targetNoteTitle,
    String? headingFragment,
    bool clearHeadingFragment = false,
    String? blockId,
    bool clearBlockId = false,
    bool? showRawMarkdown,
  }) {
    return ObsidianTransclusionNode(
      id: id,
      targetNoteTitle: targetNoteTitle ?? this.targetNoteTitle,
      headingFragment: clearHeadingFragment ? null : (headingFragment ?? this.headingFragment),
      blockId: clearBlockId ? null : (blockId ?? this.blockId),
      showRawMarkdown: showRawMarkdown ?? this.showRawMarkdown,
      metadata: Map<String, dynamic>.from(metadata),
    );
  }

  @override
  String? copyContent(NodeSelection selection) => syntax;

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) {
    return ObsidianTransclusionNode(
      id: id,
      targetNoteTitle: targetNoteTitle,
      headingFragment: headingFragment,
      blockId: blockId,
      showRawMarkdown: showRawMarkdown,
      metadata: {...metadata, ...newProperties},
    );
  }

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) {
    return ObsidianTransclusionNode(
      id: id,
      targetNoteTitle: targetNoteTitle,
      headingFragment: headingFragment,
      blockId: blockId,
      showRawMarkdown: showRawMarkdown,
      metadata: newMetadata,
    );
  }

  DocumentNode copy() {
    return ObsidianTransclusionNode(
      id: id,
      targetNoteTitle: targetNoteTitle,
      headingFragment: headingFragment,
      blockId: blockId,
      showRawMarkdown: showRawMarkdown,
      metadata: Map<String, dynamic>.from(metadata),
    );
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is ObsidianTransclusionNode &&
        other.targetNoteTitle == targetNoteTitle &&
        other.headingFragment == headingFragment &&
        other.blockId == blockId &&
        other.showRawMarkdown == showRawMarkdown;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ObsidianTransclusionNode && other.id == id && hasEquivalentContent(other);

  @override
  int get hashCode => Object.hash(id, targetNoteTitle, headingFragment, blockId, showRawMarkdown);
}

// ---------------------------------------------------------------------------
// 4. Footnote Definition Node (`[^1]: ...`, `S14`)
// ---------------------------------------------------------------------------

/// Bottom-of-note footnote definition (`[^1]: ...`) with return arrow (`↩`, `S14`).
class ObsidianFootnoteDefinitionNode extends ParagraphNode {
  ObsidianFootnoteDefinitionNode({
    required super.id,
    required this.label,
    required super.text,
    Map<String, dynamic>? metadata,
  }) : super(
          metadata: {
            ...?metadata,
            NodeMetadata.blockType: obsidianFootnoteDefinitionBlockAttribution,
          },
        );

  final String label;

  @override
  ObsidianFootnoteDefinitionNode copyTextNodeWith({
    String? id,
    AttributedText? text,
    Map<String, dynamic>? metadata,
  }) {
    return ObsidianFootnoteDefinitionNode(
      id: id ?? this.id,
      label: label,
      text: text ?? this.text.copy(),
      metadata: metadata ?? Map<String, dynamic>.from(this.metadata),
    );
  }

  @override
  ObsidianFootnoteDefinitionNode copy() {
    return ObsidianFootnoteDefinitionNode(
      id: id,
      label: label,
      text: text.copy(),
      metadata: Map<String, dynamic>.from(metadata),
    );
  }

  @override
  bool hasEquivalentContent(DocumentNode other) {
    return other is ObsidianFootnoteDefinitionNode && other.label == label && super.hasEquivalentContent(other);
  }
}
