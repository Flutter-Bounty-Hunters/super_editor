import "dart:async";
import "dart:math" as math;

import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";

/// Builds Obsidian 1.15.1's Visual Table Editor component (`S10`, `C01`):
/// - Clean `1 px` full borders (`#E4E4E4` light / `#333333` dark), bold transparent header row
/// - Pure Super Editor [DocumentComponent] backed by one [TextComponent] per cell (zero `TextField`s)
/// - `Tab` / `Shift+Tab` traversal with automatic row creation past the final cell
/// - Hover six-dot drag handles (`⋮⋮`) to reorder rows & columns with purple outline, `#EFE8FC` tint, and `2 px` purple drop guide
/// - Right-click Table Context Menu (`Row >`, `Column >`, `Align`, `Sort A–Z / Z–A`, `Copy Markdown`)
class ObsidianTableComponentBuilder implements ComponentBuilder {
  const ObsidianTableComponentBuilder({
    required this.editor,
    required this.theme,
    this.isReadingView = false,
  });

  final Editor editor;
  final ObsidianThemeData theme;
  final bool isReadingView;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! ObsidianTableNode) {
      return null;
    }

    return ObsidianTableComponentViewModel(
      nodeId: node.id,
      createdAt: node.metadata[NodeMetadata.createdAt] as DateTime?,
      tableNode: node,
      selectionColor: const Color(0x00000000),
      caretColor: const Color(0x00000000),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! ObsidianTableComponentViewModel) {
      return null;
    }
    return _ObsidianTableComponent(
      key: componentContext.componentKey,
      viewModel: componentViewModel,
      editor: editor,
      theme: theme,
      isReadingView: isReadingView,
    );
  }
}

class ObsidianTableComponentViewModel extends SingleColumnLayoutComponentViewModel with SelectionAwareViewModelMixin {
  ObsidianTableComponentViewModel({
    required super.nodeId,
    required this.tableNode,
    super.createdAt,
    super.maxWidth,
    super.padding = EdgeInsets.zero,
    super.opacity = 1.0,
    DocumentNodeSelection? selection,
    Color selectionColor = Colors.transparent,
    required this.caretColor,
  }) {
    super.selection = selection;
    super.selectionColor = selectionColor;
  }

  final ObsidianTableNode tableNode;
  final Color caretColor;

  @override
  ObsidianTableComponentViewModel copy() {
    return ObsidianTableComponentViewModel(
      nodeId: nodeId,
      tableNode: tableNode,
      createdAt: createdAt,
      maxWidth: maxWidth,
      padding: padding,
      opacity: opacity,
      selection: selection,
      selectionColor: selectionColor,
      caretColor: caretColor,
    );
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is ObsidianTableComponentViewModel &&
          tableNode == other.tableNode &&
          selection == other.selection &&
          selectionColor == other.selectionColor &&
          caretColor == other.caretColor;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, tableNode, selection, selectionColor, caretColor);
}

// ---------------------------------------------------------------------------
// Request Handler & Keyboard Actions
// ---------------------------------------------------------------------------

EditCommand? obsidianTableRequestHandler(Editor editor, EditRequest request) {
  final selection = editor.composer.selection;
  if (selection == null) {
    return null;
  }
  final baseNode = editor.document.getNodeById(selection.base.nodeId);
  final extentNode = editor.document.getNodeById(selection.extent.nodeId);
  if (baseNode is! ObsidianTableNode || extentNode is! ObsidianTableNode || baseNode.id != extentNode.id) {
    return null;
  }

  if (request is InsertPlainTextAtCaretRequest) {
    return _InsertTextInObsidianTableCommand(
      text: request.plainText,
      attributions: editor.composer.preferences.currentAttributions,
    );
  }
  if (request is InsertNewlineAtCaretRequest) {
    return _InsertNewlineInObsidianTableCommand(newNodeId: request.newNodeId);
  }
  return null;
}

class _InsertTextInObsidianTableCommand extends EditCommand {
  const _InsertTextInObsidianTableCommand({
    required this.text,
    this.attributions = const {},
  });

  final String text;
  final Set<Attribution> attributions;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Insert text in ObsidianTableNode: '$text'";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final selection = context.composer.selection;
    if (selection == null) {
      return;
    }
    if (!selection.isCollapsed) {
      executor.executeCommand(DeleteSelectionCommand(affinity: TextAffinity.upstream));
    }
    final caret = context.composer.selection?.extent;
    if (caret == null) {
      return;
    }
    final node = context.document.getNodeById(caret.nodeId);
    if (node is! ObsidianTableNode || caret.nodePosition is! ObsidianTableCellPosition) {
      return;
    }

    final pos = node.clampPosition(caret.nodePosition as ObsidianTableCellPosition);
    final cell = node.rows[pos.row][pos.col];
    final updatedCell = cell.insertString(
      textToInsert: text,
      startOffset: pos.offset,
      applyAttributions: attributions,
    );
    final updatedTable = node.withCellText(pos.row, pos.col, updatedCell);
    final nextPos = ObsidianTableCellPosition(
      row: pos.row,
      col: pos.col,
      textPosition: TextNodePosition(offset: pos.offset + text.length),
    );
    executor
      ..executeCommand(ReplaceNodeCommand(existingNodeId: node.id, newNode: updatedTable))
      ..executeCommand(
        ChangeSelectionCommand(
          DocumentSelection.collapsed(position: DocumentPosition(nodeId: node.id, nodePosition: nextPos)),
          SelectionChangeType.insertContent,
          SelectionReason.userInteraction,
        ),
      );
  }
}

class _InsertNewlineInObsidianTableCommand extends EditCommand {
  const _InsertNewlineInObsidianTableCommand({required this.newNodeId});

  final String newNodeId;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Move down or exit ObsidianTableNode on Enter";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final selection = context.composer.selection;
    if (selection == null || selection.extent.nodePosition is! ObsidianTableCellPosition) {
      return;
    }
    final node = context.document.getNodeById(selection.extent.nodeId);
    if (node is! ObsidianTableNode) {
      return;
    }
    final pos = node.clampPosition(selection.extent.nodePosition as ObsidianTableCellPosition);
    if (pos.row + 1 < node.rowCount) {
      final nextRow = pos.row + 1;
      executor.executeCommand(
        ChangeSelectionCommand(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: node.id,
              nodePosition: ObsidianTableCellPosition(
                row: nextRow,
                col: pos.col,
                textPosition: TextNodePosition(offset: node.rows[nextRow][pos.col].length),
              ),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      );
      return;
    }

    final idx = context.document.getNodeIndexById(node.id);
    final nextNode = idx + 1 < context.document.nodeCount ? context.document.getNodeAt(idx + 1) : null;
    if (nextNode != null) {
      executor.executeCommand(
        ChangeSelectionCommand(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: nextNode.id, nodePosition: nextNode.beginningPosition),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      );
      return;
    }

    executor
      ..executeCommand(
        InsertNodeAfterNodeCommand(
          existingNodeId: node.id,
          newNode: ParagraphNode(id: newNodeId, text: AttributedText()),
        ),
      )
      ..executeCommand(
        ChangeSelectionCommand(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: newNodeId, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.userInteraction,
        ),
      );
  }
}

/// Handles `Tab` / `Shift+Tab` traversal and auto-row append in [ObsidianTableNode] (`C01`).
ExecutionInstruction obsidianTableKeyboardAction({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }
  final selection = editContext.composer.selection;
  if (selection == null) {
    return ExecutionInstruction.continueExecution;
  }
  final node = editContext.document.getNodeById(selection.extent.nodeId);
  if (node is! ObsidianTableNode || selection.extent.nodePosition is! ObsidianTableCellPosition) {
    return ExecutionInstruction.continueExecution;
  }

  final kb = HardwareKeyboard.instance;
  if (keyEvent.logicalKey != LogicalKeyboardKey.tab || kb.isMetaPressed || kb.isControlPressed || kb.isAltPressed) {
    return ExecutionInstruction.continueExecution;
  }

  final pos = node.clampPosition(selection.extent.nodePosition as ObsidianTableCellPosition);
  final total = node.rowCount * node.columnCount;
  final flat = pos.row * node.columnCount + pos.col;
  final delta = kb.isShiftPressed ? -1 : 1;
  final nextFlat = flat + delta;

  if (nextFlat >= 0 && nextFlat < total) {
    final nextRow = nextFlat ~/ node.columnCount;
    final nextCol = nextFlat % node.columnCount;
    editContext.editor.execute([
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: node.id,
            nodePosition: ObsidianTableCellPosition(
              row: nextRow,
              col: nextCol,
              textPosition: TextNodePosition(offset: node.rows[nextRow][nextCol].length),
            ),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
    return ExecutionInstruction.haltExecution;
  }

  if (delta <= 0) {
    return ExecutionInstruction.haltExecution;
  }

  final nextTable = node.withAddedRow();
  final newRow = nextTable.rowCount - 1;
  editContext.editor.execute([
    ReplaceNodeRequest(existingNodeId: node.id, newNode: nextTable),
    ChangeSelectionRequest(
      DocumentSelection.collapsed(
        position: DocumentPosition(
          nodeId: node.id,
          nodePosition: ObsidianTableCellPosition(row: newRow, col: 0),
        ),
      ),
      SelectionChangeType.insertContent,
      SelectionReason.userInteraction,
    ),
  ]);
  return ExecutionInstruction.haltExecution;
}

// ---------------------------------------------------------------------------
// DocumentComponent Implementation (Pure TextComponent cells, zero TextFields)
// ---------------------------------------------------------------------------

class _ObsidianTableComponent extends StatefulWidget {
  const _ObsidianTableComponent({
    super.key,
    required this.viewModel,
    required this.editor,
    required this.theme,
    required this.isReadingView,
  });

  final ObsidianTableComponentViewModel viewModel;
  final Editor editor;
  final ObsidianThemeData theme;
  final bool isReadingView;

  @override
  State<_ObsidianTableComponent> createState() => _ObsidianTableComponentState();
}

class _ObsidianTableComponentState extends State<_ObsidianTableComponent> with DocumentComponent {
  final GlobalKey _tableGridKey = GlobalKey();
  final Map<(int, int), GlobalKey> _cellBoxKeys = {};
  final Map<(int, int), GlobalKey> _cellTextKeys = {};

  OverlayEntry? _contextMenuOverlay;
  (int, int)? _hoveredCell;
  int? _selectedRowIndex;
  int? _selectedColIndex;
  int? _draggingRowIndex;
  int? _dropRowTarget;
  int? _draggingColIndex;
  int? _dropColTarget;

  ObsidianTableNode get _table => widget.viewModel.tableNode;

  GlobalKey _cellBoxKey(int row, int col) => _cellBoxKeys.putIfAbsent((row, col), GlobalKey.new);

  GlobalKey _cellTextKey(int row, int col) => _cellTextKeys.putIfAbsent((row, col), GlobalKey.new);

  DocumentComponent? _cellTextComponent(int row, int col) =>
      _cellTextKeys[(row, col)]?.currentState as DocumentComponent?;

  RenderBox? _cellTextBox(int row, int col) =>
      _cellTextKeys[(row, col)]?.currentContext?.findRenderObject() as RenderBox?;

  RenderBox? _cellContainerBox(int row, int col) =>
      _cellBoxKeys[(row, col)]?.currentContext?.findRenderObject() as RenderBox?;

  Offset _cellTextOriginInSelf(int row, int col) {
    final selfBox = context.findRenderObject() as RenderBox?;
    final cellBox = _cellTextBox(row, col);
    if (selfBox == null || cellBox == null || !selfBox.attached || !cellBox.attached) {
      return Offset.zero;
    }
    return selfBox.globalToLocal(cellBox.localToGlobal(Offset.zero));
  }

  @override
  void didUpdateWidget(covariant _ObsidianTableComponent oldWidget) {
    super.didUpdateWidget(oldWidget);
    _cellBoxKeys.removeWhere((k, _) => k.$1 >= _table.rowCount || k.$2 >= _table.columnCount);
    _cellTextKeys.removeWhere((k, _) => k.$1 >= _table.rowCount || k.$2 >= _table.columnCount);
  }

  @override
  void dispose() {
    _dismissContextMenu();
    super.dispose();
  }

  void _dismissContextMenu() {
    _contextMenuOverlay?.remove();
    _contextMenuOverlay = null;
  }

  int _rowIndexForGlobalDy(double globalDy, int fallbackRow) {
    var bestRow = fallbackRow;
    var bestDist = double.infinity;
    for (var r = 1; r < _table.rowCount; r++) {
      final box = _cellContainerBox(r, 0);
      if (box == null || !box.attached) {
        continue;
      }
      final top = box.localToGlobal(Offset.zero).dy;
      final bottom = top + box.size.height;
      if (globalDy >= top && globalDy <= bottom) {
        return r;
      }
      final centerY = (top + bottom) / 2;
      final dist = (globalDy - centerY).abs();
      if (dist < bestDist) {
        bestDist = dist;
        bestRow = r;
      }
    }
    return bestRow.clamp(1, math.max(1, _table.rowCount - 1));
  }

  int _colIndexForGlobalDx(double globalDx, int fallbackCol) {
    var bestCol = fallbackCol;
    var bestDist = double.infinity;
    for (var c = 0; c < _table.columnCount; c++) {
      final box = _cellContainerBox(0, c);
      if (box == null || !box.attached) {
        continue;
      }
      final left = box.localToGlobal(Offset.zero).dx;
      final right = left + box.size.width;
      if (globalDx >= left && globalDx <= right) {
        return c;
      }
      final centerX = (left + right) / 2;
      final dist = (globalDx - centerX).abs();
      if (dist < bestDist) {
        bestDist = dist;
        bestCol = c;
      }
    }
    return bestCol.clamp(0, math.max(0, _table.columnCount - 1));
  }

  Rect? _columnRectInTableGrid(int col) {
    final gridBox = _tableGridKey.currentContext?.findRenderObject() as RenderBox?;
    final topBox = _cellContainerBox(0, col);
    if (gridBox == null || topBox == null || !gridBox.attached || !topBox.attached) {
      return null;
    }
    final topLeft = gridBox.globalToLocal(topBox.localToGlobal(Offset.zero));
    return Rect.fromLTWH(topLeft.dx, 0, topBox.size.width, gridBox.size.height);
  }

  void _replaceTable(ObsidianTableNode nextTable, {ObsidianTableCellPosition? nextCaret}) {
    widget.editor.execute([
      ReplaceNodeRequest(existingNodeId: _table.id, newNode: nextTable),
      if (nextCaret != null)
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: _table.id, nodePosition: nextTable.clampPosition(nextCaret)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
    ]);
  }

  // -------------------------------------------------------------------------
  // DocumentComponent contract
  // -------------------------------------------------------------------------

  @override
  NodePosition getBeginningPosition() => _table.beginningPosition;

  @override
  NodePosition getBeginningPositionNearX(double x) => _positionInRowNearX(0, x, preferTop: true);

  @override
  NodePosition getEndPosition() => _table.endPosition;

  @override
  NodePosition getEndPositionNearX(double x) => _positionInRowNearX(_table.rowCount - 1, x, preferTop: false);

  ObsidianTableCellPosition _positionInRowNearX(int row, double x, {required bool preferTop}) {
    if (_table.rowCount == 0 || _table.columnCount == 0) {
      return const ObsidianTableCellPosition(row: 0, col: 0);
    }
    final clampedRow = row.clamp(0, _table.rowCount - 1);
    final selfBox = context.findRenderObject() as RenderBox?;
    if (selfBox == null || !selfBox.attached) {
      return ObsidianTableCellPosition(row: clampedRow, col: 0);
    }

    var bestCol = 0;
    var bestDistance = double.infinity;
    for (var c = 0; c < _table.columnCount; c++) {
      final box = _cellContainerBox(clampedRow, c);
      if (box == null || !box.attached) {
        continue;
      }
      final topLeft = selfBox.globalToLocal(box.localToGlobal(Offset.zero));
      final left = topLeft.dx;
      final right = left + box.size.width;
      final dist = x < left
          ? left - x
          : x > right
              ? x - right
              : 0.0;
      if (dist < bestDistance) {
        bestDistance = dist;
        bestCol = c;
      }
    }

    final textComp = _cellTextComponent(clampedRow, bestCol);
    final textBox = _cellTextBox(clampedRow, bestCol);
    if (textComp == null || textBox == null || !textBox.attached) {
      return ObsidianTableCellPosition(
        row: clampedRow,
        col: bestCol,
        textPosition: TextNodePosition(offset: preferTop ? 0 : _table.rows[clampedRow][bestCol].length),
      );
    }
    final origin = _cellTextOriginInSelf(clampedRow, bestCol);
    final localX = (x - origin.dx).clamp(0.0, textBox.size.width);
    final textPos = preferTop
        ? textComp.getBeginningPositionNearX(localX) as TextNodePosition
        : textComp.getEndPositionNearX(localX) as TextNodePosition;
    return ObsidianTableCellPosition(row: clampedRow, col: bestCol, textPosition: textPos);
  }

  @override
  NodePosition? getPositionAtOffset(Offset localOffset) {
    final selfBox = context.findRenderObject() as RenderBox?;
    if (selfBox == null || !selfBox.attached || _table.rowCount == 0 || _table.columnCount == 0) {
      return _table.beginningPosition;
    }
    final globalOffset = selfBox.localToGlobal(localOffset);

    (int, int)? hitCell;
    var nearestCell = (0, 0);
    var nearestDistSq = double.infinity;

    for (var r = 0; r < _table.rowCount; r++) {
      for (var c = 0; c < _table.columnCount; c++) {
        final box = _cellContainerBox(r, c);
        if (box == null || !box.attached) {
          continue;
        }
        final cellLocal = box.globalToLocal(globalOffset);
        final w = box.size.width;
        final h = box.size.height;
        if (cellLocal.dx >= 0 && cellLocal.dx <= w && cellLocal.dy >= 0 && cellLocal.dy <= h) {
          hitCell = (r, c);
          break;
        }
        final dx = cellLocal.dx - cellLocal.dx.clamp(0.0, w);
        final dy = cellLocal.dy - cellLocal.dy.clamp(0.0, h);
        final distSq = dx * dx + dy * dy;
        if (distSq < nearestDistSq) {
          nearestDistSq = distSq;
          nearestCell = (r, c);
        }
      }
      if (hitCell != null) {
        break;
      }
    }

    final target = hitCell ?? nearestCell;
    final textComp = _cellTextComponent(target.$1, target.$2);
    final textBox = _cellTextBox(target.$1, target.$2);
    if (textComp != null && textBox != null && textBox.attached) {
      final textLocal = textBox.globalToLocal(globalOffset);
      final clamped = Offset(
        textLocal.dx.clamp(0.0, textBox.size.width),
        textLocal.dy.clamp(0.0, textBox.size.height),
      );
      final textPos = textComp.getPositionAtOffset(clamped);
      if (textPos is TextNodePosition) {
        return ObsidianTableCellPosition(row: target.$1, col: target.$2, textPosition: textPos);
      }
    }
    return ObsidianTableCellPosition(
      row: target.$1,
      col: target.$2,
      textPosition: TextNodePosition(offset: _table.rows[target.$1][target.$2].length),
    );
  }

  @override
  Offset getOffsetForPosition(NodePosition nodePosition) {
    final pos = _table.clampPosition(nodePosition as ObsidianTableCellPosition);
    final textComp = _cellTextComponent(pos.row, pos.col);
    if (textComp == null) {
      return Offset.zero;
    }
    return _cellTextOriginInSelf(pos.row, pos.col) + textComp.getOffsetForPosition(pos.textPosition);
  }

  @override
  Rect getRectForPosition(NodePosition nodePosition) {
    final pos = _table.clampPosition(nodePosition as ObsidianTableCellPosition);
    final textComp = _cellTextComponent(pos.row, pos.col);
    if (textComp == null) {
      return Rect.zero;
    }
    return textComp.getRectForPosition(pos.textPosition).shift(_cellTextOriginInSelf(pos.row, pos.col));
  }

  @override
  CaretGeometry getCaretForPosition(NodePosition nodePosition) {
    final rect = getRectForPosition(nodePosition);
    return CaretGeometry(x: rect.left, top: rect.top, bottom: rect.bottom);
  }

  @override
  Rect getEdgeForPosition(NodePosition nodePosition) => getRectForPosition(nodePosition);

  @override
  Rect getRectForSelection(NodePosition baseNodePosition, NodePosition extentNodePosition) {
    final start = _table.clampPosition(
      _table.selectUpstreamPosition(baseNodePosition, extentNodePosition) as ObsidianTableCellPosition,
    );
    final end = _table.clampPosition(
      _table.selectDownstreamPosition(baseNodePosition, extentNodePosition) as ObsidianTableCellPosition,
    );
    if (start.row == end.row && start.col == end.col) {
      final textComp = _cellTextComponent(start.row, start.col);
      if (textComp != null) {
        return textComp
            .getRectForSelection(start.textPosition, end.textPosition)
            .shift(_cellTextOriginInSelf(start.row, start.col));
      }
    }
    return getRectForPosition(start).expandToInclude(getRectForPosition(end));
  }

  @override
  NodeSelection getCollapsedSelectionAt(NodePosition nodePosition) =>
      ObsidianTableNodeSelection.collapsed(_table.clampPosition(nodePosition as ObsidianTableCellPosition));

  @override
  NodeSelection getSelectionBetween({required NodePosition basePosition, required NodePosition extentPosition}) =>
      ObsidianTableNodeSelection(
        base: _table.clampPosition(basePosition as ObsidianTableCellPosition),
        extent: _table.clampPosition(extentPosition as ObsidianTableCellPosition),
      );

  @override
  NodeSelection? getSelectionInRange(Offset localBaseOffset, Offset localExtentOffset) {
    final base = getPositionAtOffset(localBaseOffset);
    final extent = getPositionAtOffset(localExtentOffset);
    if (base == null || extent == null) {
      return null;
    }
    return getSelectionBetween(basePosition: base, extentPosition: extent);
  }

  @override
  NodeSelection getSelectionOfEverything() =>
      ObsidianTableNodeSelection(base: _table.beginningPosition, extent: _table.endPosition);

  @override
  NodePosition? movePositionLeft(NodePosition currentPosition, [MovementModifier? movementModifier]) {
    final pos = _table.clampPosition(currentPosition as ObsidianTableCellPosition);
    final moved = _cellTextComponent(pos.row, pos.col)?.movePositionLeft(pos.textPosition, movementModifier);
    if (moved is TextNodePosition) {
      return pos.copyWith(textPosition: moved);
    }
    if (movementModifier == MovementModifier.line || movementModifier == MovementModifier.paragraph) {
      return pos.offset > 0 ? pos.copyWith(textPosition: const TextNodePosition(offset: 0)) : null;
    }
    final flat = pos.row * _table.columnCount + pos.col;
    if (flat <= 0) {
      return null;
    }
    final prevFlat = flat - 1;
    final r = prevFlat ~/ _table.columnCount;
    final c = prevFlat % _table.columnCount;
    return ObsidianTableCellPosition(
      row: r,
      col: c,
      textPosition: TextNodePosition(offset: _table.rows[r][c].length),
    );
  }

  @override
  NodePosition? movePositionRight(NodePosition currentPosition, [MovementModifier? movementModifier]) {
    final pos = _table.clampPosition(currentPosition as ObsidianTableCellPosition);
    final moved = _cellTextComponent(pos.row, pos.col)?.movePositionRight(pos.textPosition, movementModifier);
    if (moved is TextNodePosition) {
      return pos.copyWith(textPosition: moved);
    }
    final cellLen = _table.rows[pos.row][pos.col].length;
    if (movementModifier == MovementModifier.line || movementModifier == MovementModifier.paragraph) {
      return pos.offset < cellLen ? pos.copyWith(textPosition: TextNodePosition(offset: cellLen)) : null;
    }
    final flat = pos.row * _table.columnCount + pos.col;
    if (flat + 1 >= _table.rowCount * _table.columnCount) {
      return null;
    }
    final nextFlat = flat + 1;
    return ObsidianTableCellPosition(row: nextFlat ~/ _table.columnCount, col: nextFlat % _table.columnCount);
  }

  @override
  NodePosition? movePositionUp(NodePosition currentPosition) {
    final pos = _table.clampPosition(currentPosition as ObsidianTableCellPosition);
    final moved = _cellTextComponent(pos.row, pos.col)?.movePositionUp(pos.textPosition);
    if (moved is TextNodePosition) {
      return pos.copyWith(textPosition: moved);
    }
    if (pos.row <= 0) {
      return null;
    }
    final targetRow = pos.row - 1;
    return ObsidianTableCellPosition(
      row: targetRow,
      col: pos.col,
      textPosition: TextNodePosition(offset: _table.rows[targetRow][pos.col].length),
    );
  }

  @override
  NodePosition? movePositionDown(NodePosition currentPosition) {
    final pos = _table.clampPosition(currentPosition as ObsidianTableCellPosition);
    final moved = _cellTextComponent(pos.row, pos.col)?.movePositionDown(pos.textPosition);
    if (moved is TextNodePosition) {
      return pos.copyWith(textPosition: moved);
    }
    if (pos.row + 1 >= _table.rowCount) {
      return null;
    }
    final targetRow = pos.row + 1;
    return ObsidianTableCellPosition(
      row: targetRow,
      col: pos.col,
      textPosition: TextNodePosition(offset: _table.rows[targetRow][pos.col].length),
    );
  }

  NodePosition? getPositionAtEndOfLine(NodePosition currentPosition) {
    final pos = _table.clampPosition(currentPosition as ObsidianTableCellPosition);
    return pos.copyWith(textPosition: TextNodePosition(offset: _table.rows[pos.row][pos.col].length));
  }

  NodePosition? getPositionAtStartOfLine(NodePosition currentPosition) {
    final pos = _table.clampPosition(currentPosition as ObsidianTableCellPosition);
    return pos.copyWith(textPosition: const TextNodePosition(offset: 0));
  }

  @override
  MouseCursor? getDesiredCursorAtOffset(Offset localOffset) {
    if (widget.isReadingView) {
      return null;
    }
    return SystemMouseCursors.text;
  }

  @override
  bool isVisualSelectionSupported() => true;

  // -------------------------------------------------------------------------
  // Table Context Menu (`S10`)
  // -------------------------------------------------------------------------

  void _showCellContextMenu(int row, int col, Offset globalPosition) {
    _dismissContextMenu();
    final overlayState = Overlay.maybeOf(context);
    final overlayBox = overlayState?.context.findRenderObject() as RenderBox?;
    if (overlayState == null || overlayBox == null) {
      return;
    }

    // Place caret in the right-clicked cell if not already focused there, matching Obsidian (`S10`).
    final activeNodeSel = widget.viewModel.selection?.nodeSelection;
    final activeCell = activeNodeSel is ObsidianTableNodeSelection ? activeNodeSel.extent : null;
    if (activeCell == null || activeCell.row != row || activeCell.col != col) {
      widget.editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: _table.id,
              nodePosition: ObsidianTableCellPosition(
                row: row,
                col: col,
                textPosition: TextNodePosition(offset: _table.rows[row][col].length),
              ),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
    }

    final localAnchor = overlayBox.globalToLocal(globalPosition);
    final cellHasSelection = activeNodeSel is ObsidianTableNodeSelection && !activeNodeSel.isCollapsed;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ObsidianTableContextMenuOverlay(
        anchor: localAnchor,
        overlaySize: overlayBox.size,
        theme: widget.theme,
        row: row,
        col: col,
        rowCount: _table.rowCount,
        columnCount: _table.columnCount,
        hasSelection: cellHasSelection,
        onDismiss: _dismissContextMenu,
        onAction: (action) {
          _dismissContextMenu();
          unawaited(_executeContextMenuAction(action, row, col));
        },
      ),
    );
    _contextMenuOverlay = entry;
    overlayState.insert(entry);
  }

  Future<void> _executeContextMenuAction(String action, int row, int col) async {
    switch (action) {
      case "cut":
        final cellText = _table.rows[row][col].toPlainText();
        await Clipboard.setData(ClipboardData(text: cellText));
        _replaceTable(
          _table.withCellText(row, col, AttributedText()),
          nextCaret: ObsidianTableCellPosition(row: row, col: col),
        );
      case "copy":
        await Clipboard.setData(ClipboardData(text: _table.rows[row][col].toPlainText()));
      case "paste":
      case "paste_plain":
        final data = await Clipboard.getData(Clipboard.kTextPlain);
        final text = data?.text;
        if (text != null && text.isNotEmpty) {
          final existing = _table.rows[row][col];
          _replaceTable(
            _table.withCellText(row, col, existing.insertString(textToInsert: text, startOffset: existing.length)),
            nextCaret: ObsidianTableCellPosition(
              row: row,
              col: col,
              textPosition: TextNodePosition(offset: existing.length + text.length),
            ),
          );
        }
      case "select_all":
        widget.editor.execute([
          ChangeSelectionRequest(
            DocumentSelection(
              base: DocumentPosition(nodeId: _table.id, nodePosition: _table.beginningPosition),
              extent: DocumentPosition(nodeId: _table.id, nodePosition: _table.endPosition),
            ),
            SelectionChangeType.expandSelection,
            SelectionReason.userInteraction,
          ),
        ]);
      case "row_before":
        _replaceTable(_table.withAddedRow(atIndex: row), nextCaret: ObsidianTableCellPosition(row: row, col: col));
      case "row_after":
        _replaceTable(_table.withAddedRow(atIndex: row + 1), nextCaret: ObsidianTableCellPosition(row: row + 1, col: col));
      case "row_up":
        _replaceTable(_table.withMovedRow(row, row - 1), nextCaret: ObsidianTableCellPosition(row: row - 1, col: col));
      case "row_down":
        _replaceTable(_table.withMovedRow(row, row + 1), nextCaret: ObsidianTableCellPosition(row: row + 1, col: col));
      case "row_dup":
        _replaceTable(_table.withDuplicatedRow(row), nextCaret: ObsidianTableCellPosition(row: row + 1, col: col));
      case "row_del":
        _replaceTable(
          _table.withDeletedRow(row),
          nextCaret: ObsidianTableCellPosition(row: (row - 1).clamp(1, _table.rowCount - 2), col: col),
        );
      case "col_before":
        _replaceTable(_table.withAddedColumn(atIndex: col), nextCaret: ObsidianTableCellPosition(row: row, col: col));
      case "col_after":
        _replaceTable(_table.withAddedColumn(atIndex: col + 1), nextCaret: ObsidianTableCellPosition(row: row, col: col + 1));
      case "col_left":
        _replaceTable(_table.withMovedColumn(col, col - 1), nextCaret: ObsidianTableCellPosition(row: row, col: col - 1));
      case "col_right":
        _replaceTable(_table.withMovedColumn(col, col + 1), nextCaret: ObsidianTableCellPosition(row: row, col: col + 1));
      case "align_left":
        _replaceTable(_table.withColumnAlignment(col, TextAlign.left));
      case "align_center":
        _replaceTable(_table.withColumnAlignment(col, TextAlign.center));
      case "align_right":
        _replaceTable(_table.withColumnAlignment(col, TextAlign.right));
      case "col_dup":
        _replaceTable(_table.withDuplicatedColumn(col), nextCaret: ObsidianTableCellPosition(row: row, col: col + 1));
      case "col_del":
        _replaceTable(
          _table.withDeletedColumn(col),
          nextCaret: ObsidianTableCellPosition(row: row, col: (col - 1).clamp(0, _table.columnCount - 2)),
        );
      case "sort_asc":
        final sorted = _table.withSortedByColumn(col, ascending: true);
        _replaceTable(
          sorted,
          nextCaret: ObsidianTableCellPosition(
            row: row,
            col: col,
            textPosition: TextNodePosition(offset: sorted.rows[row][col].length),
          ),
        );
      case "sort_desc":
        final sorted = _table.withSortedByColumn(col, ascending: false);
        _replaceTable(
          sorted,
          nextCaret: ObsidianTableCellPosition(
            row: row,
            col: col,
            textPosition: TextNodePosition(offset: sorted.rows[row][col].length),
          ),
        );
      case "copy_md":
        await Clipboard.setData(ClipboardData(text: _table.toMarkdown()));
    }
  }

  // -------------------------------------------------------------------------
  // Render Table with Obsidian Six-Dot Drag Handles (`S10`, `C01`)
  // -------------------------------------------------------------------------

  TextSelection? _textSelectionForCell(int row, int col) {
    final nodeSelection = widget.viewModel.selection?.nodeSelection;
    if (nodeSelection is! ObsidianTableNodeSelection) {
      return null;
    }
    final start = _table.clampPosition(
      _table.selectUpstreamPosition(nodeSelection.base, nodeSelection.extent) as ObsidianTableCellPosition,
    );
    final end = _table.clampPosition(
      _table.selectDownstreamPosition(nodeSelection.base, nodeSelection.extent) as ObsidianTableCellPosition,
    );
    if (start.row == end.row && start.col == end.col) {
      if (start.row == row && start.col == col) {
        return TextSelection(baseOffset: start.offset, extentOffset: end.offset);
      }
      return null;
    }
    final flat = row * _table.columnCount + col;
    final startFlat = start.row * _table.columnCount + start.col;
    final endFlat = end.row * _table.columnCount + end.col;
    if (flat < startFlat || flat > endFlat) {
      return null;
    }
    final len = _table.rows[row][col].length;
    if (flat == startFlat) {
      return TextSelection(baseOffset: start.offset, extentOffset: len);
    }
    if (flat == endFlat) {
      return TextSelection(baseOffset: 0, extentOffset: end.offset);
    }
    return TextSelection(baseOffset: 0, extentOffset: len);
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final activeNodeSel = widget.viewModel.selection?.nodeSelection;
    final activeCell = activeNodeSel is ObsidianTableNodeSelection ? activeNodeSel.extent : null;
    final gutterWidth = widget.isReadingView ? 0.0 : 20.0;

    final highlightedCol = _draggingColIndex ?? _selectedColIndex;
    final highlightedColRect = highlightedCol != null ? _columnRectInTableGrid(highlightedCol) : null;
    final dropColRect = (_draggingColIndex != null && _dropColTarget != null && _dropColTarget != _draggingColIndex)
        ? _columnRectInTableGrid(_dropColTarget!)
        : null;
    final dropColEdgeX = dropColRect == null
        ? null
        : (_dropColTarget! < _draggingColIndex! ? dropColRect.left - 1.25 : dropColRect.right - 1.25);

    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top horizontal six-dot column drag handles (`S10`, `C01`)
          if (!widget.isReadingView)
            Padding(
              padding: EdgeInsets.only(left: gutterWidth),
              child: SizedBox(
                height: 16,
                child: Row(
                  children: [
                    for (var c = 0; c < _table.columnCount; c++)
                      Expanded(
                        child: Center(
                          child: _buildColumnHandle(c, activeCell),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          // Grid with hit-testable left-edge vertical six-dot row handles & zero-jitter overlays
          Stack(
            key: _tableGridKey,
            clipBehavior: Clip.none,
            children: [
              Column(
                key: Key("obsidian_table_${_table.id}"),
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var r = 0; r < _table.rowCount; r++) _buildRow(r, activeCell, gutterWidth: gutterWidth),
                ],
              ),
              // Continuous rounded purple outline for selected / dragged column
              if (highlightedColRect != null)
                Positioned(
                  left: highlightedColRect.left,
                  top: 0,
                  width: highlightedColRect.width,
                  height: highlightedColRect.height,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: theme.accent, width: 1.5),
                      ),
                    ),
                  ),
                ),
              // Zero-jitter 2.5px purple vertical drop guide while dragging column
              if (dropColEdgeX != null)
                Positioned(
                  left: dropColEdgeX,
                  top: -2,
                  bottom: -2,
                  width: 2.5,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.accent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildColumnHandle(int col, ObsidianTableCellPosition? activeCell) {
    final theme = widget.theme;
    final isVisible = _draggingRowIndex == null &&
        _selectedRowIndex == null &&
        (_draggingColIndex == col ||
            _selectedColIndex == col ||
            (_draggingColIndex == null &&
                (_hoveredCell != null ? _hoveredCell!.$2 == col : activeCell?.col == col)));
    if (!isVisible) {
      return const SizedBox(height: 14, width: 24);
    }
    final isActive = _draggingColIndex == col || _selectedColIndex == col;
    return MouseRegion(
      cursor: isActive ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
      child: GestureDetector(
        key: Key("obsidian_table_col_handle_${_table.id}_$col"),
        onTap: () => setState(() {
          _selectedColIndex = _selectedColIndex == col ? null : col;
          _selectedRowIndex = null;
        }),
        onHorizontalDragStart: (_) => setState(() {
          _draggingColIndex = col;
          _dropColTarget = col;
          _selectedRowIndex = null;
        }),
        onHorizontalDragUpdate: (details) {
          final target = _colIndexForGlobalDx(details.globalPosition.dx, _dropColTarget ?? col);
          if (target != _dropColTarget) {
            setState(() => _dropColTarget = target);
          }
        },
        onHorizontalDragEnd: (_) {
          final from = _draggingColIndex;
          final to = _dropColTarget;
          setState(() {
            _draggingColIndex = null;
            _dropColTarget = null;
          });
          if (from != null && to != null && from != to) {
            _replaceTable(_table.withMovedColumn(from, to));
          }
        },
        onHorizontalDragCancel: () => setState(() {
          _draggingColIndex = null;
          _dropColTarget = null;
        }),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isActive ? theme.accent : theme.sidebarSurface,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: isActive ? theme.accent : theme.divider),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            child: Transform.rotate(
              angle: math.pi / 2,
              child: Icon(
                Icons.drag_indicator_rounded,
                size: 12,
                color: isActive ? Colors.white : theme.mutedText,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRow(int row, ObsidianTableCellPosition? activeCell, {required double gutterWidth}) {
    final theme = widget.theme;
    final isHeader = row == 0;
    final isLastRow = row == _table.rowCount - 1;
    final isRowHighlighted = _selectedRowIndex == row || _draggingRowIndex == row;
    final isDraggingRow = _draggingRowIndex != null && _dropRowTarget == row && _draggingRowIndex != row;
    final showDropLineTop = isDraggingRow && _dropRowTarget! < _draggingRowIndex!;
    final showDropLineBottom = isDraggingRow && _dropRowTarget! > _draggingRowIndex!;
    final showRowHandle = !widget.isReadingView &&
        !isHeader &&
        _draggingColIndex == null &&
        _selectedColIndex == null &&
        (_draggingRowIndex == row ||
            _selectedRowIndex == row ||
            (_draggingRowIndex == null &&
                (_hoveredCell != null ? _hoveredCell!.$1 == row : activeCell?.row == row)));

    return MouseRegion(
      onEnter: (_) {
        if (_hoveredCell?.$1 != row) {
          setState(() => _hoveredCell = (row, _hoveredCell?.$2 ?? 0));
        }
      },
      onExit: (_) {
        if (_hoveredCell?.$1 == row) {
          setState(() => _hoveredCell = null);
        }
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: EdgeInsets.only(left: gutterWidth),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isRowHighlighted ? theme.accentTableSelectionTint : Colors.transparent,
                border: Border(
                  top: BorderSide(color: theme.divider, width: 1),
                  left: BorderSide(color: theme.divider, width: 1),
                  right: BorderSide(color: theme.divider, width: 1),
                  bottom: isLastRow ? BorderSide(color: theme.divider, width: 1) : BorderSide.none,
                ),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var c = 0; c < _table.columnCount; c++)
                      Expanded(
                        child: _buildCell(row, c, isHeader: isHeader),
                      ),
                  ],
                ),
              ),
            ),
          ),
          // Hit-testable left-edge vertical six-dot row drag handle (`S10`)
          if (showRowHandle)
            Positioned(
              left: 2,
              top: 0,
              bottom: 0,
              child: Center(
                child: MouseRegion(
                  cursor: _draggingRowIndex == row ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
                  child: GestureDetector(
                    key: Key("obsidian_table_row_handle_${_table.id}_$row"),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() {
                      _selectedRowIndex = _selectedRowIndex == row ? null : row;
                      _selectedColIndex = null;
                    }),
                    onVerticalDragStart: (_) => setState(() {
                      _draggingRowIndex = row;
                      _dropRowTarget = row;
                      _selectedColIndex = null;
                    }),
                    onVerticalDragUpdate: (details) {
                      final target = _rowIndexForGlobalDy(details.globalPosition.dy, _dropRowTarget ?? row);
                      if (target != _dropRowTarget) {
                        setState(() => _dropRowTarget = target);
                      }
                    },
                    onVerticalDragEnd: (_) {
                      final from = _draggingRowIndex;
                      final to = _dropRowTarget;
                      setState(() {
                        _draggingRowIndex = null;
                        _dropRowTarget = null;
                      });
                      if (from != null && to != null && from != to) {
                        _replaceTable(_table.withMovedRow(from, to));
                      }
                    },
                    onVerticalDragCancel: () => setState(() {
                      _draggingRowIndex = null;
                      _dropRowTarget = null;
                    }),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: isRowHighlighted ? theme.accent : theme.sidebarSurface,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: isRowHighlighted ? theme.accent : theme.divider),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 5),
                        child: Icon(
                          Icons.drag_indicator_rounded,
                          size: 13,
                          color: isRowHighlighted ? Colors.white : theme.mutedText,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          // Continuous rounded purple outline for selected / dragged row (`S10`)
          if (isRowHighlighted)
            Positioned(
              left: gutterWidth,
              right: 0,
              top: 0,
              bottom: 0,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: theme.accent, width: 1.5),
                  ),
                ),
              ),
            ),
          // Zero-jitter 2.5px purple horizontal drop guide (`S10`)
          if (showDropLineTop)
            Positioned(
              left: gutterWidth - 2,
              right: -2,
              top: -1.5,
              height: 2.5,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          if (showDropLineBottom)
            Positioned(
              left: gutterWidth - 2,
              right: -2,
              bottom: -1.5,
              height: 2.5,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCell(int row, int col, {required bool isHeader}) {
    final theme = widget.theme;
    final align = _table.alignmentForColumn(col);
    final isColSelected = _selectedColIndex == col || _draggingColIndex == col;
    final cellText = _table.rows[row][col];

    return MouseRegion(
      onEnter: (_) => setState(() => _hoveredCell = (row, col)),
      onExit: (_) {
        if (_hoveredCell == (row, col)) {
          setState(() => _hoveredCell = null);
        }
      },
      child: GestureDetector(
        key: Key("obsidian_table_cell_${_table.id}_${row}_$col"),
        behavior: HitTestBehavior.translucent,
        onSecondaryTapUp: widget.isReadingView
            ? null
            : (details) => _showCellContextMenu(row, col, details.globalPosition),
        child: DecoratedBox(
          key: _cellBoxKey(row, col),
          decoration: BoxDecoration(
            color: isColSelected ? theme.accentTableSelectionTint : Colors.transparent,
            border: Border(
              left: col > 0 ? BorderSide(color: theme.divider, width: 1) : BorderSide.none,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: TextComponent(
              key: _cellTextKey(row, col),
              text: cellText,
              textAlign: align,
              textStyleBuilder: (attributions) {
                var style = TextStyle(
                  color: isHeader ? theme.headingInk : theme.bodyInk,
                  fontFamily: ObsidianThemeData.bodyFontFamily,
                  fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                  fontSize: 14.5,
                  height: 1.4,
                  fontWeight: isHeader ? FontWeight.w600 : FontWeight.w400,
                );
                if (attributions.contains(boldAttribution)) {
                  style = style.copyWith(fontWeight: FontWeight.w700);
                }
                if (attributions.contains(italicsAttribution)) {
                  style = style.copyWith(fontStyle: FontStyle.italic);
                }
                if (attributions.contains(codeAttribution)) {
                  style = style.copyWith(
                    fontFamily: ObsidianThemeData.codeFontFamily,
                    backgroundColor: theme.codeSurface,
                  );
                }
                return style;
              },
              textSelection: _textSelectionForCell(row, col),
              selectionColor: theme.selectionFill,
              highlightWhenEmpty: false,
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Obsidian Native Cascading Table Context Menu (`S10`)
// ---------------------------------------------------------------------------

enum _TableSubmenuKind { row, column }

class _TableMenuEntry {
  const _TableMenuEntry.item({
    required this.id,
    required this.label,
    this.enabled = true,
    this.submenu,
  }) : isDivider = false;

  const _TableMenuEntry.divider()
      : id = "",
        label = "",
        enabled = false,
        submenu = null,
        isDivider = true;

  final String id;
  final String label;
  final bool enabled;
  final _TableSubmenuKind? submenu;
  final bool isDivider;
}

class _ObsidianTableContextMenuOverlay extends StatefulWidget {
  const _ObsidianTableContextMenuOverlay({
    required this.anchor,
    required this.overlaySize,
    required this.theme,
    required this.row,
    required this.col,
    required this.rowCount,
    required this.columnCount,
    required this.hasSelection,
    required this.onDismiss,
    required this.onAction,
  });

  final Offset anchor;
  final Size overlaySize;
  final ObsidianThemeData theme;
  final int row;
  final int col;
  final int rowCount;
  final int columnCount;
  final bool hasSelection;
  final VoidCallback onDismiss;
  final ValueChanged<String> onAction;

  @override
  State<_ObsidianTableContextMenuOverlay> createState() => _ObsidianTableContextMenuOverlayState();
}

class _ObsidianTableContextMenuOverlayState extends State<_ObsidianTableContextMenuOverlay> {
  static const double _mainMenuWidth = 188;
  static const double _subMenuWidth = 158;
  static const double _rowHeight = 25;
  static const double _dividerHeight = 9;
  static const double _menuPadV = 5;

  String? _hoveredId;
  _TableSubmenuKind? _openSubmenu;

  List<_TableMenuEntry> get _mainEntries => [
        _TableMenuEntry.item(id: "cut", label: "Cut", enabled: widget.hasSelection),
        _TableMenuEntry.item(id: "copy", label: "Copy", enabled: widget.hasSelection),
        const _TableMenuEntry.item(id: "paste", label: "Paste"),
        const _TableMenuEntry.item(id: "paste_plain", label: "Paste as plain text"),
        const _TableMenuEntry.item(id: "select_all", label: "Select all"),
        const _TableMenuEntry.divider(),
        const _TableMenuEntry.item(id: "row", label: "Row", submenu: _TableSubmenuKind.row),
        const _TableMenuEntry.item(id: "column", label: "Column", submenu: _TableSubmenuKind.column),
        const _TableMenuEntry.divider(),
        const _TableMenuEntry.item(id: "sort_asc", label: "Sort by column (A to Z)"),
        const _TableMenuEntry.item(id: "sort_desc", label: "Sort by column (Z to A)"),
      ];

  List<_TableMenuEntry> _submenuEntries(_TableSubmenuKind kind) {
    if (kind == _TableSubmenuKind.row) {
      return [
        _TableMenuEntry.item(id: "row_before", label: "Add row before", enabled: widget.row > 0),
        const _TableMenuEntry.item(id: "row_after", label: "Add row after"),
        const _TableMenuEntry.divider(),
        _TableMenuEntry.item(id: "row_up", label: "Move row up", enabled: widget.row > 1),
        _TableMenuEntry.item(
          id: "row_down",
          label: "Move row down",
          enabled: widget.row > 0 && widget.row < widget.rowCount - 1,
        ),
        const _TableMenuEntry.divider(),
        _TableMenuEntry.item(id: "row_dup", label: "Duplicate row", enabled: widget.row > 0),
        _TableMenuEntry.item(
          id: "row_del",
          label: "Delete row",
          enabled: widget.row > 0 && widget.rowCount > 2,
        ),
      ];
    }
    return [
      const _TableMenuEntry.item(id: "col_before", label: "Add column before"),
      const _TableMenuEntry.item(id: "col_after", label: "Add column after"),
      const _TableMenuEntry.divider(),
      _TableMenuEntry.item(
        id: "col_right",
        label: "Move column right",
        enabled: widget.col < widget.columnCount - 1,
      ),
      _TableMenuEntry.item(id: "col_left", label: "Move column left", enabled: widget.col > 0),
      const _TableMenuEntry.divider(),
      const _TableMenuEntry.item(id: "align_left", label: "Align left"),
      const _TableMenuEntry.item(id: "align_center", label: "Align center"),
      const _TableMenuEntry.item(id: "align_right", label: "Align right"),
      const _TableMenuEntry.divider(),
      const _TableMenuEntry.item(id: "col_dup", label: "Duplicate column"),
      _TableMenuEntry.item(id: "col_del", label: "Delete column", enabled: widget.columnCount > 1),
    ];
  }

  double _measureHeight(List<_TableMenuEntry> entries) {
    var h = _menuPadV * 2 + 2;
    for (final e in entries) {
      h += e.isDivider ? _dividerHeight : _rowHeight;
    }
    return h;
  }

  double _entryOffsetY(List<_TableMenuEntry> entries, _TableSubmenuKind kind) {
    var y = _menuPadV;
    for (final e in entries) {
      if (e.submenu == kind) {
        return y;
      }
      y += e.isDivider ? _dividerHeight : _rowHeight;
    }
    return y;
  }

  @override
  Widget build(BuildContext context) {
    final mainEntries = _mainEntries;
    final mainH = _measureHeight(mainEntries);
    final maxMainLeft = math.max(8.0, widget.overlaySize.width - _mainMenuWidth - 8);
    final maxMainTop = math.max(8.0, widget.overlaySize.height - mainH - 8);
    final mainLeft = widget.anchor.dx.clamp(8.0, maxMainLeft);
    final mainTop = widget.anchor.dy.clamp(8.0, maxMainTop);

    Widget? subMenuPositioned;
    final activeSub = _openSubmenu;
    if (activeSub != null) {
      final subEntries = _submenuEntries(activeSub);
      final subH = _measureHeight(subEntries);
      final fitsRight = mainLeft + _mainMenuWidth + _subMenuWidth + 6 <= widget.overlaySize.width;
      final subLeft = fitsRight
          ? mainLeft + _mainMenuWidth - 2
          : math.max(8.0, mainLeft - _subMenuWidth + 2);
      final desiredSubTop = mainTop + _entryOffsetY(mainEntries, activeSub) - _menuPadV;
      final maxSubTop = math.max(8.0, widget.overlaySize.height - subH - 8);
      final subTop = desiredSubTop.clamp(8.0, maxSubTop);

      subMenuPositioned = Positioned(
        left: subLeft,
        top: subTop,
        width: _subMenuWidth,
        child: _buildMenuCard(subEntries, isSubmenu: true),
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: widget.onDismiss,
            onSecondaryTap: widget.onDismiss,
          ),
        ),
        Positioned(
          left: mainLeft,
          top: mainTop,
          width: _mainMenuWidth,
          child: _buildMenuCard(mainEntries, isSubmenu: false),
        ),
        ?subMenuPositioned,
      ],
    );
  }

  Widget _buildMenuCard(List<_TableMenuEntry> entries, {required bool isSubmenu}) {
    final theme = widget.theme;
    return Material(
      color: Colors.transparent,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.contextMenuSurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: theme.divider, width: 1),
          boxShadow: [
            BoxShadow(
              color: Color(theme.isDark ? 0x66000000 : 0x26000000),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: _menuPadV, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in entries)
                if (entry.isDivider)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                    child: Container(height: 1, color: theme.divider),
                  )
                else
                  _buildMenuRow(entry, isSubmenu: isSubmenu),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuRow(_TableMenuEntry entry, {required bool isSubmenu}) {
    final theme = widget.theme;
    final isHovered = _hoveredId == entry.id || (!isSubmenu && entry.submenu != null && _openSubmenu == entry.submenu);
    return MouseRegion(
      cursor: entry.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() {
        _hoveredId = entry.id;
        if (!isSubmenu) {
          _openSubmenu = entry.submenu;
        }
      }),
      onExit: (_) {
        if (_hoveredId == entry.id) {
          setState(() => _hoveredId = null);
        }
      },
      child: GestureDetector(
        key: Key("obsidian_table_menu_${entry.id}"),
        behavior: HitTestBehavior.opaque,
        onTap: !entry.enabled
            ? null
            : () {
                if (entry.submenu != null) {
                  setState(() => _openSubmenu = entry.submenu);
                  return;
                }
                widget.onAction(entry.id);
              },
        child: Container(
          height: _rowHeight,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: (entry.enabled && isHovered) ? theme.contextMenuHoverRow : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  entry.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: ObsidianThemeData.bodyFontFamily,
                    fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: entry.enabled ? theme.bodyInk : theme.faintText,
                  ),
                ),
              ),
              if (entry.submenu != null)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 14,
                  color: theme.mutedText,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
