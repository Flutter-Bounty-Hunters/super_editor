import "dart:async";

import "package:bear/infrastructure/editor/document/bear_attributions.dart";
import "package:bear/infrastructure/editor/document/bear_rich_nodes.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:cupertino_ui/cupertino_ui.dart" show CupertinoIcons;
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Builds Bear 3.0.7's editable Markdown Table component (`S08`, `S18`):
/// - `6 px` rounded border (`#DFDFE2`), shaded bold header (`#F3F5F7`), alternating body fill
/// - Per-column Left / Center / Right alignment
/// - Pure Super Editor [DocumentComponent] backed by one [TextComponent] per cell (zero `TextField`s)
/// - Native Super Editor caret, click/drag selection, arrow navigation, `Tab`/`Shift+Tab` cell traversal
/// - Hover/active cell `⋮` menu: Add/Delete Row & Column, Align Column, Copy Markdown/CSV
class BearTableComponentBuilder implements ComponentBuilder {
  const BearTableComponentBuilder({
    required this.editor,
    required this.theme,
  });

  final Editor editor;
  final BearThemeData theme;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! BearTableNode) {
      return null;
    }

    return BearTableComponentViewModel(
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
    if (componentViewModel is! BearTableComponentViewModel) {
      return null;
    }

    return _BearTableComponent(
      key: componentContext.componentKey,
      viewModel: componentViewModel,
      editor: editor,
      theme: theme,
    );
  }
}

class BearTableComponentViewModel extends SingleColumnLayoutComponentViewModel with SelectionAwareViewModelMixin {
  BearTableComponentViewModel({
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

  final BearTableNode tableNode;
  final Color caretColor;

  @override
  BearTableComponentViewModel copy() {
    return BearTableComponentViewModel(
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
          other is BearTableComponentViewModel &&
          tableNode == other.tableNode &&
          selection == other.selection &&
          selectionColor == other.selectionColor &&
          caretColor == other.caretColor;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(super.hashCode, tableNode, selection, selectionColor, caretColor);
}

// ---------------------------------------------------------------------------
// Super Editor Request Handler & Commands for BearTableNode
// ---------------------------------------------------------------------------

/// Prepended ahead of `defaultRequestHandlers` so text insertion and `Enter`
/// inside a [BearTableNode] operate directly on table cells through Super Editor's
/// standard command/history pipeline.
EditCommand? bearTableRequestHandler(Editor editor, EditRequest request) {
  final selection = editor.composer.selection;
  if (selection == null) {
    return null;
  }

  final baseNode = editor.document.getNodeById(selection.base.nodeId);
  final extentNode = editor.document.getNodeById(selection.extent.nodeId);
  if (baseNode is! BearTableNode || extentNode is! BearTableNode || baseNode.id != extentNode.id) {
    return null;
  }

  if (request is InsertPlainTextAtCaretRequest) {
    return InsertTextInBearTableCommand(
      text: request.plainText,
      attributions: editor.composer.preferences.currentAttributions,
    );
  }

  if (request is InsertNewlineAtCaretRequest) {
    return InsertNewlineInBearTableCommand(newNodeId: request.newNodeId);
  }

  return null;
}

class InsertTextInBearTableCommand extends EditCommand {
  const InsertTextInBearTableCommand({
    required this.text,
    this.attributions = const {},
  });

  final String text;
  final Set<Attribution> attributions;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Insert text in BearTableNode: '$text'";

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
    if (node is! BearTableNode || caret.nodePosition is! BearTableCellPosition) {
      return;
    }

    final pos = node.clampPosition(caret.nodePosition as BearTableCellPosition);
    final cell = node.rows[pos.row][pos.col];
    final updatedCell = cell.insertString(
      textToInsert: text,
      startOffset: pos.offset,
      applyAttributions: attributions,
    );
    final updatedTable = node.withCellText(pos.row, pos.col, updatedCell);
    final nextPos = BearTableCellPosition(
      row: pos.row,
      col: pos.col,
      textPosition: TextNodePosition(offset: pos.offset + text.length),
    );

    executor
      ..executeCommand(ReplaceNodeCommand(existingNodeId: node.id, newNode: updatedTable))
      ..executeCommand(
        ChangeSelectionCommand(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: node.id, nodePosition: nextPos),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.userInteraction,
        ),
      );
  }
}

class InsertNewlineInBearTableCommand extends EditCommand {
  const InsertNewlineInBearTableCommand({required this.newNodeId});

  final String newNodeId;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final selection = context.composer.selection;
    if (selection == null) {
      return;
    }

    final caret = selection.extent;
    final node = context.document.getNodeById(caret.nodeId);
    if (node is! BearTableNode || caret.nodePosition is! BearTableCellPosition) {
      return;
    }

    final pos = node.clampPosition(caret.nodePosition as BearTableCellPosition);
    if (pos.row + 1 < node.rowCount) {
      // Move caret down to the next row in the same column.
      final nextRow = pos.row + 1;
      final nextPos = BearTableCellPosition(
        row: nextRow,
        col: pos.col,
        textPosition: TextNodePosition(offset: node.rows[nextRow][pos.col].length),
      );
      executor.executeCommand(
        ChangeSelectionCommand(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: node.id, nodePosition: nextPos),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      );
      return;
    }

    // On the last row: exit into the node below, inserting an empty paragraph if needed.
    final nextNode = context.document.getNodeAfterById(node.id);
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

// ---------------------------------------------------------------------------
// Keyboard Actions for BearTableNode (Tab, Shift+Tab, Row/Col shortcuts)
// ---------------------------------------------------------------------------

/// Handles `Tab` / `Shift+Tab` cell traversal (including auto-appending a row past
/// the final cell) and Bear's `^⌘` table row/column shortcuts when the caret sits
/// inside a [BearTableNode].
ExecutionInstruction bearTableKeyboardAction({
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
  if (node is! BearTableNode || selection.extent.nodePosition is! BearTableCellPosition) {
    return ExecutionInstruction.continueExecution;
  }

  final pos = node.clampPosition(selection.extent.nodePosition as BearTableCellPosition);
  final kb = HardwareKeyboard.instance;
  final key = keyEvent.logicalKey;

  // Tab / Shift+Tab -> move between cells, auto-adding a row past the final cell.
  if (key == LogicalKeyboardKey.tab && !kb.isMetaPressed && !kb.isControlPressed && !kb.isAltPressed) {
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
              nodePosition: BearTableCellPosition(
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
      // Shift+Tab at cell (0, 0): consume without losing focus.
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
            nodePosition: BearTableCellPosition(
              row: newRow,
              col: 0,
              textPosition: const TextNodePosition(offset: 0),
            ),
          ),
        ),
        SelectionChangeType.insertContent,
        SelectionReason.userInteraction,
      ),
    ]);
    return ExecutionInstruction.haltExecution;
  }

  // ^⌘↓ Add Row, ^⌘→ Add Column, ^⌘⌫ Delete Row, ^⇧⌘⌫ Delete Column
  if (kb.isControlPressed && kb.isMetaPressed && !kb.isAltPressed) {
    if (key == LogicalKeyboardKey.arrowDown) {
      final nextTable = node.withAddedRow(afterRow: pos.row);
      final targetRow = (pos.row + 1).clamp(0, nextTable.rowCount - 1);
      editContext.editor.execute([
        ReplaceNodeRequest(existingNodeId: node.id, newNode: nextTable),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: node.id,
              nodePosition: BearTableCellPosition(row: targetRow, col: pos.col),
            ),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.userInteraction,
        ),
      ]);
      return ExecutionInstruction.haltExecution;
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      final nextTable = node.withAddedColumn(afterCol: pos.col);
      final targetCol = (pos.col + 1).clamp(0, nextTable.columnCount - 1);
      editContext.editor.execute([
        ReplaceNodeRequest(existingNodeId: node.id, newNode: nextTable),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: node.id,
              nodePosition: BearTableCellPosition(
                row: pos.row,
                col: targetCol,
                textPosition: TextNodePosition(offset: nextTable.rows[pos.row][targetCol].length),
              ),
            ),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.userInteraction,
        ),
      ]);
      return ExecutionInstruction.haltExecution;
    }

    if (key == LogicalKeyboardKey.backspace) {
      final nextTable = kb.isShiftPressed ? node.withDeletedColumn(pos.col) : node.withDeletedRow(pos.row);
      final nextPos = nextTable.clampPosition(pos);
      editContext.editor.execute([
        ReplaceNodeRequest(existingNodeId: node.id, newNode: nextTable),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: node.id, nodePosition: nextPos),
          ),
          SelectionChangeType.deleteContent,
          SelectionReason.userInteraction,
        ),
      ]);
      return ExecutionInstruction.haltExecution;
    }
  }

  return ExecutionInstruction.continueExecution;
}

// ---------------------------------------------------------------------------
// DocumentComponent Implementation (Pure TextComponent cells, ZERO TextFields)
// ---------------------------------------------------------------------------

class _BearTableComponent extends StatefulWidget {
  const _BearTableComponent({
    super.key,
    required this.viewModel,
    required this.editor,
    required this.theme,
  });

  final BearTableComponentViewModel viewModel;
  final Editor editor;
  final BearThemeData theme;

  @override
  State<_BearTableComponent> createState() => _BearTableComponentState();
}

class _BearTableComponentState extends State<_BearTableComponent> with DocumentComponent {
  final Map<(int, int), GlobalKey> _cellBoxKeys = {};
  final Map<(int, int), GlobalKey> _cellTextKeys = {};

  (int, int)? _hoveredCell;
  (int, int)? _openMenuCell;

  BearTableNode get _table => widget.viewModel.tableNode;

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
  void didUpdateWidget(covariant _BearTableComponent oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Prune keys for deleted rows/columns.
    _cellBoxKeys.removeWhere((k, _) => k.$1 >= _table.rowCount || k.$2 >= _table.columnCount);
    _cellTextKeys.removeWhere((k, _) => k.$1 >= _table.rowCount || k.$2 >= _table.columnCount);
  }

  // -------------------------------------------------------------------------
  // DocumentComponent geometry & selection methods
  // -------------------------------------------------------------------------

  @override
  NodePosition getBeginningPosition() => _table.beginningPosition;

  @override
  NodePosition getBeginningPositionNearX(double x) => _positionInRowNearX(0, x, preferTop: true);

  @override
  NodePosition getEndPosition() => _table.endPosition;

  @override
  NodePosition getEndPositionNearX(double x) => _positionInRowNearX(_table.rowCount - 1, x, preferTop: false);

  BearTableCellPosition _positionInRowNearX(int row, double x, {required bool preferTop}) {
    if (_table.rowCount == 0 || _table.columnCount == 0) {
      return const BearTableCellPosition(row: 0, col: 0);
    }
    final clampedRow = row.clamp(0, _table.rowCount - 1);
    final selfBox = context.findRenderObject() as RenderBox?;
    if (selfBox == null || !selfBox.attached) {
      return BearTableCellPosition(row: clampedRow, col: 0);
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
      return BearTableCellPosition(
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
    return BearTableCellPosition(row: clampedRow, col: bestCol, textPosition: textPos);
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
        final clampedX = cellLocal.dx.clamp(0.0, w);
        final clampedY = cellLocal.dy.clamp(0.0, h);
        final dx = cellLocal.dx - clampedX;
        final dy = cellLocal.dy - clampedY;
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
        return BearTableCellPosition(row: target.$1, col: target.$2, textPosition: textPos);
      }
    }

    return BearTableCellPosition(
      row: target.$1,
      col: target.$2,
      textPosition: TextNodePosition(offset: _table.rows[target.$1][target.$2].length),
    );
  }

  @override
  Offset getOffsetForPosition(NodePosition nodePosition) {
    final pos = _table.clampPosition(nodePosition as BearTableCellPosition);
    final textComp = _cellTextComponent(pos.row, pos.col);
    if (textComp == null) {
      return Offset.zero;
    }
    return _cellTextOriginInSelf(pos.row, pos.col) + textComp.getOffsetForPosition(pos.textPosition);
  }

  @override
  Rect getRectForPosition(NodePosition nodePosition) {
    final pos = _table.clampPosition(nodePosition as BearTableCellPosition);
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
      _table.selectUpstreamPosition(baseNodePosition, extentNodePosition) as BearTableCellPosition,
    );
    final end = _table.clampPosition(
      _table.selectDownstreamPosition(baseNodePosition, extentNodePosition) as BearTableCellPosition,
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
  NodeSelection getCollapsedSelectionAt(NodePosition nodePosition) {
    return BearTableNodeSelection.collapsed(_table.clampPosition(nodePosition as BearTableCellPosition));
  }

  @override
  NodeSelection getSelectionBetween({required NodePosition basePosition, required NodePosition extentPosition}) {
    return BearTableNodeSelection(
      base: _table.clampPosition(basePosition as BearTableCellPosition),
      extent: _table.clampPosition(extentPosition as BearTableCellPosition),
    );
  }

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
  NodeSelection getSelectionOfEverything() {
    return BearTableNodeSelection(
      base: _table.beginningPosition,
      extent: _table.endPosition,
    );
  }

  @override
  NodePosition? movePositionLeft(NodePosition currentPosition, [MovementModifier? movementModifier]) {
    final pos = _table.clampPosition(currentPosition as BearTableCellPosition);
    final textComp = _cellTextComponent(pos.row, pos.col);
    final moved = textComp?.movePositionLeft(pos.textPosition, movementModifier);
    if (moved is TextNodePosition) {
      return pos.copyWith(textPosition: moved);
    }
    // Line/paragraph modifier stays at start of current cell.
    if (movementModifier == MovementModifier.line || movementModifier == MovementModifier.paragraph) {
      return pos.offset > 0 ? pos.copyWith(textPosition: const TextNodePosition(offset: 0)) : null;
    }
    // Step into end of previous cell.
    final flat = pos.row * _table.columnCount + pos.col;
    if (flat <= 0) {
      return null;
    }
    final prevFlat = flat - 1;
    final r = prevFlat ~/ _table.columnCount;
    final c = prevFlat % _table.columnCount;
    return BearTableCellPosition(
      row: r,
      col: c,
      textPosition: TextNodePosition(offset: _table.rows[r][c].length),
    );
  }

  @override
  NodePosition? movePositionRight(NodePosition currentPosition, [MovementModifier? movementModifier]) {
    final pos = _table.clampPosition(currentPosition as BearTableCellPosition);
    final textComp = _cellTextComponent(pos.row, pos.col);
    final moved = textComp?.movePositionRight(pos.textPosition, movementModifier);
    if (moved is TextNodePosition) {
      return pos.copyWith(textPosition: moved);
    }
    final cellLen = _table.rows[pos.row][pos.col].length;
    if (movementModifier == MovementModifier.line || movementModifier == MovementModifier.paragraph) {
      return pos.offset < cellLen ? pos.copyWith(textPosition: TextNodePosition(offset: cellLen)) : null;
    }
    // Step into start of next cell.
    final flat = pos.row * _table.columnCount + pos.col;
    final total = _table.rowCount * _table.columnCount;
    if (flat + 1 >= total) {
      return null;
    }
    final nextFlat = flat + 1;
    final r = nextFlat ~/ _table.columnCount;
    final c = nextFlat % _table.columnCount;
    return BearTableCellPosition(row: r, col: c);
  }

  @override
  NodePosition? movePositionUp(NodePosition currentPosition) {
    final pos = _table.clampPosition(currentPosition as BearTableCellPosition);
    final textComp = _cellTextComponent(pos.row, pos.col);
    final moved = textComp?.movePositionUp(pos.textPosition);
    if (moved is TextNodePosition) {
      return pos.copyWith(textPosition: moved);
    }
    if (pos.row <= 0) {
      return null;
    }
    final caretX = getRectForPosition(pos).left;
    final targetRow = pos.row - 1;
    final targetTextComp = _cellTextComponent(targetRow, pos.col);
    final targetTextBox = _cellTextBox(targetRow, pos.col);
    if (targetTextComp == null || targetTextBox == null || !targetTextBox.attached) {
      return BearTableCellPosition(
        row: targetRow,
        col: pos.col,
        textPosition: TextNodePosition(offset: _table.rows[targetRow][pos.col].length),
      );
    }
    final origin = _cellTextOriginInSelf(targetRow, pos.col);
    final localX = (caretX - origin.dx).clamp(0.0, targetTextBox.size.width);
    final textPos = targetTextComp.getEndPositionNearX(localX) as TextNodePosition;
    return BearTableCellPosition(row: targetRow, col: pos.col, textPosition: textPos);
  }

  @override
  NodePosition? movePositionDown(NodePosition currentPosition) {
    final pos = _table.clampPosition(currentPosition as BearTableCellPosition);
    final textComp = _cellTextComponent(pos.row, pos.col);
    final moved = textComp?.movePositionDown(pos.textPosition);
    if (moved is TextNodePosition) {
      return pos.copyWith(textPosition: moved);
    }
    if (pos.row + 1 >= _table.rowCount) {
      return null;
    }
    final caretX = getRectForPosition(pos).left;
    final targetRow = pos.row + 1;
    final targetTextComp = _cellTextComponent(targetRow, pos.col);
    final targetTextBox = _cellTextBox(targetRow, pos.col);
    if (targetTextComp == null || targetTextBox == null || !targetTextBox.attached) {
      return BearTableCellPosition(row: targetRow, col: pos.col);
    }
    final origin = _cellTextOriginInSelf(targetRow, pos.col);
    final localX = (caretX - origin.dx).clamp(0.0, targetTextBox.size.width);
    final textPos = targetTextComp.getBeginningPositionNearX(localX) as TextNodePosition;
    return BearTableCellPosition(row: targetRow, col: pos.col, textPosition: textPos);
  }

  @override
  MouseCursor? getDesiredCursorAtOffset(Offset localOffset) => SystemMouseCursors.text;

  // -------------------------------------------------------------------------
  // Helpers for per-cell selection slices & structural actions
  // -------------------------------------------------------------------------

  BearTableNodeSelection? get _tableSelection {
    final sel = widget.viewModel.selection?.nodeSelection;
    return sel is BearTableNodeSelection ? sel : null;
  }

  (int, int)? get _activeCell {
    final sel = _tableSelection;
    if (sel == null) {
      return null;
    }
    return (sel.extent.row, sel.extent.col);
  }

  TextSelection? _textSelectionForCell(int row, int col) {
    final sel = _tableSelection;
    if (sel == null || sel.isCollapsed) {
      return null;
    }
    final start = _table.clampPosition(_table.selectUpstreamPosition(sel.base, sel.extent) as BearTableCellPosition);
    final end = _table.clampPosition(_table.selectDownstreamPosition(sel.base, sel.extent) as BearTableCellPosition);
    final startFlat = start.row * _table.columnCount + start.col;
    final endFlat = end.row * _table.columnCount + end.col;
    final flat = row * _table.columnCount + col;

    if (flat < startFlat || flat > endFlat) {
      return null;
    }

    final cellLen = _table.rows[row][col].length;
    final baseOffset = flat == startFlat ? start.offset : 0;
    final extentOffset = flat == endFlat ? end.offset : cellLen;
    return TextSelection(baseOffset: baseOffset, extentOffset: extentOffset);
  }

  bool _isWholeTableSelected() {
    final sel = _tableSelection;
    if (sel == null || sel.isCollapsed) {
      return false;
    }
    final start = _table.selectUpstreamPosition(sel.base, sel.extent);
    final end = _table.selectDownstreamPosition(sel.base, sel.extent);
    return start == _table.beginningPosition && end == _table.endPosition;
  }

  void _applyTableUpdate(
    BearTableNode next, {
    BearTableCellPosition? nextCaret,
    BearTableNodeSelection? nextSelection,
  }) {
    final currentSel = widget.editor.composer.selection;
    final DocumentSelection? targetSelection;
    if (nextSelection != null) {
      targetSelection = DocumentSelection(
        base: DocumentPosition(
          nodeId: widget.viewModel.nodeId,
          nodePosition: next.clampPosition(nextSelection.base),
        ),
        extent: DocumentPosition(
          nodeId: widget.viewModel.nodeId,
          nodePosition: next.clampPosition(nextSelection.extent),
        ),
      );
    } else {
      final targetCaret = nextCaret != null
          ? next.clampPosition(nextCaret)
          : (currentSel != null &&
                  currentSel.extent.nodeId == widget.viewModel.nodeId &&
                  currentSel.extent.nodePosition is BearTableCellPosition)
              ? next.clampPosition(currentSel.extent.nodePosition as BearTableCellPosition)
              : null;
      targetSelection = targetCaret != null
          ? DocumentSelection.collapsed(
              position: DocumentPosition(
                nodeId: widget.viewModel.nodeId,
                nodePosition: targetCaret,
              ),
            )
          : null;
    }

    widget.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: widget.viewModel.nodeId,
        newNode: next,
      ),
      if (targetSelection != null)
        ChangeSelectionRequest(
          targetSelection,
          targetSelection.isCollapsed ? SelectionChangeType.placeCaret : SelectionChangeType.expandSelection,
          SelectionReason.contentChange,
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final table = _table;
    final isWholeSelected = _isWholeTableSelected();

    return Opacity(
      opacity: widget.viewModel.opacity,
      child: Stack(
        key: Key("bear_table_${table.id}"),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(BearThemeData.tableRadius - 0.5),
            child: Table(
              border: TableBorder.symmetric(
                inside: BorderSide(color: theme.paneDivider, width: 1),
              ),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                for (var r = 0; r < table.rowCount; r++)
                  TableRow(
                    decoration: BoxDecoration(
                      color: r == 0
                          ? theme.tableHeaderBackground
                          : r.isEven
                              ? theme.tableAltRowBackground
                              : theme.editorBackground,
                    ),
                    children: [
                      for (var c = 0; c < table.columnCount; c++)
                        _buildCell(
                          table: table,
                          row: r,
                          col: c,
                          theme: theme,
                        ),
                    ],
                  ),
              ],
            ),
          ),
          // Outer rounded border painted without absorbing pointer events so
          // taps & drags reach SuperEditor's gesture interactor cleanly.
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(BearThemeData.tableRadius),
                  border: Border.all(
                    color: isWholeSelected ? theme.accent : theme.cardBorder,
                    width: isWholeSelected ? 1.5 : 1.0,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCell({
    required BearTableNode table,
    required int row,
    required int col,
    required BearThemeData theme,
  }) {
    final isHeader = row == 0;
    final isActive = _activeCell == (row, col);
    final isHovered = _hoveredCell == (row, col);
    final align = table.alignmentForColumn(col);
    final cellText = table.rows[row][col];
    final cellSelection = _textSelectionForCell(row, col);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        MouseRegion(
          opaque: false,
          cursor: SystemMouseCursors.text,
          onEnter: (_) => setState(() => _hoveredCell = (row, col)),
          onExit: (_) {
            if (_hoveredCell == (row, col)) {
              setState(() => _hoveredCell = null);
            }
          },
          child: IgnorePointer(
            child: KeyedSubtree(
              key: _cellBoxKey(row, col),
              child: Container(
                key: Key("bear_table_cell_${table.id}_${row}_$col"),
                constraints: const BoxConstraints(minHeight: 40),
                padding: switch (align) {
                  TextAlign.center => const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                  TextAlign.right => const EdgeInsets.fromLTRB(14, 10, 24, 10),
                  _ => const EdgeInsets.fromLTRB(14, 10, 22, 10),
                },
                alignment: switch (align) {
                  TextAlign.center => Alignment.center,
                  TextAlign.right => Alignment.centerRight,
                  _ => Alignment.centerLeft,
                },
                child: SizedBox(
                  width: double.infinity,
                  child: TextComponent(
                    key: _cellTextKey(row, col),
                    text: cellText,
                    textAlign: align,
                    textStyleBuilder: (attrs) => _bearTableCellTextStyle(
                      theme,
                      isHeader: isHeader,
                      attributions: attrs,
                    ),
                    textSelection: cellSelection,
                    selectionColor: widget.viewModel.selectionColor,
                    highlightWhenEmpty: cellSelection != null && !cellSelection.isCollapsed,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (isHovered || isActive || _openMenuCell == (row, col))
          Positioned(
            right: 2,
            top: 0,
            bottom: 0,
            child: Center(
              child: MouseRegion(
                onEnter: (_) => setState(() => _hoveredCell = (row, col)),
                onExit: (_) {
                  if (_hoveredCell == (row, col)) {
                    setState(() => _hoveredCell = null);
                  }
                },
                child: _CellActionsButton(
                  key: Key("bear_table_cell_menu_${row}_$col"),
                  row: row,
                  col: col,
                  table: table,
                  theme: theme,
                  onMenuOpened: () => setState(() => _openMenuCell = (row, col)),
                  onMenuClosed: () {
                    if (mounted && _openMenuCell == (row, col)) {
                      setState(() => _openMenuCell = null);
                    }
                  },
                  onUpdateTable: (next, {nextCaret, nextSelection}) {
                    setState(() => _openMenuCell = null);
                    _applyTableUpdate(next, nextCaret: nextCaret, nextSelection: nextSelection);
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }
}

TextStyle _bearTableCellTextStyle(
  BearThemeData theme, {
  required bool isHeader,
  Set<Attribution> attributions = const {},
}) {
  var style = TextStyle(
    fontFamily: BearThemeData.bodyFontFamily,
    fontFamilyFallback: BearThemeData.bodyFontFallback,
    fontSize: 14,
    fontWeight: isHeader ? FontWeight.w700 : FontWeight.w400,
    color: isHeader ? theme.headingText : theme.bodyText,
    height: 1.35,
    letterSpacing: 0,
    textBaseline: TextBaseline.alphabetic,
    leadingDistribution: TextLeadingDistribution.even,
  );

  if (attributions.contains(boldAttribution)) {
    style = style.copyWith(fontWeight: FontWeight.w700);
  }
  if (attributions.contains(italicsAttribution)) {
    style = style.copyWith(fontStyle: FontStyle.italic);
  }
  if (attributions.contains(bearUnderlineAttribution)) {
    style = style.copyWith(
      decoration: TextDecoration.underline,
      decorationColor: theme.accent,
      decorationThickness: 1.6,
    );
  }
  if (attributions.contains(strikethroughAttribution)) {
    style = style.copyWith(
      decoration: TextDecoration.lineThrough,
      decorationColor: theme.secondaryText,
    );
  }
  if (attributions.contains(bearHighlightAttribution)) {
    style = style.copyWith(backgroundColor: theme.highlightBackground);
  }
  if (attributions.contains(codeAttribution)) {
    style = style.copyWith(
      fontFamily: BearThemeData.codeFontFamily,
      fontFamilyFallback: BearThemeData.codeFontFallback,
      fontSize: 12.5,
      backgroundColor: theme.codeBlockBackground,
    );
  }
  if (attributions.any((a) => a is LinkAttribution || a is BearWikiLinkAttribution)) {
    style = style.copyWith(color: theme.accent);
  }

  return style;
}

class _CellActionsButton extends StatelessWidget {
  const _CellActionsButton({
    super.key,
    required this.row,
    required this.col,
    required this.table,
    required this.theme,
    required this.onMenuOpened,
    required this.onMenuClosed,
    required this.onUpdateTable,
  });

  final int row;
  final int col;
  final BearTableNode table;
  final BearThemeData theme;
  final VoidCallback onMenuOpened;
  final VoidCallback onMenuClosed;
  final void Function(
    BearTableNode next, {
    BearTableCellPosition? nextCaret,
    BearTableNodeSelection? nextSelection,
  }) onUpdateTable;

  @override
  Widget build(BuildContext context) {
    final currentAlign = table.alignmentForColumn(col);

    return PopupMenuButton<String>(
      tooltip: "Table Cell Actions",
      padding: EdgeInsets.zero,
      color: theme.popoverBackground,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: theme.cardBorder),
      ),
      onOpened: onMenuOpened,
      onCanceled: onMenuClosed,
      onSelected: (value) {
        onMenuClosed();
        switch (value) {
          case "add_row":
            final next = table.withAddedRow(afterRow: row);
            onUpdateTable(
              next,
              nextCaret: BearTableCellPosition(row: (row + 1).clamp(0, next.rowCount - 1), col: col),
            );
          case "add_col":
            final next = table.withAddedColumn(afterCol: col);
            final newCol = (col + 1).clamp(0, next.columnCount - 1);
            onUpdateTable(
              next,
              nextSelection: BearTableNodeSelection(
                base: BearTableCellPosition(row: 0, col: newCol),
                extent: BearTableCellPosition(
                  row: 0,
                  col: newCol,
                  textPosition: TextNodePosition(offset: next.rows[0][newCol].length),
                ),
              ),
            );
          case "del_row":
            onUpdateTable(table.withDeletedRow(row));
          case "del_col":
            onUpdateTable(table.withDeletedColumn(col));
          case "align_left":
            onUpdateTable(table.withColumnAlignment(col, TextAlign.left));
          case "align_center":
            onUpdateTable(table.withColumnAlignment(col, TextAlign.center));
          case "align_right":
            onUpdateTable(table.withColumnAlignment(col, TextAlign.right));
          case "copy_md":
            unawaited(Clipboard.setData(ClipboardData(text: table.toMarkdown())));
          case "copy_csv":
            unawaited(Clipboard.setData(ClipboardData(text: table.toCsv())));
        }
      },
      itemBuilder: (context) => [
        _item("add_row", "Add Row", Icons.table_rows_outlined),
        _item("add_col", "Add Column", Icons.view_column_outlined),
        if (row > 0 && table.rowCount > 2) _item("del_row", "Delete Row", Icons.delete_outline, destructive: true),
        if (table.columnCount > 1) _item("del_col", "Delete Column", Icons.delete_outline, destructive: true),
        const PopupMenuDivider(height: 6),
        _alignItem("align_left", "Align Left", Icons.format_align_left, currentAlign == TextAlign.left),
        _alignItem("align_center", "Align Center", Icons.format_align_center, currentAlign == TextAlign.center),
        _alignItem("align_right", "Align Right", Icons.format_align_right, currentAlign == TextAlign.right),
        const PopupMenuDivider(height: 6),
        _item("copy_md", "Copy as Markdown", Icons.copy_outlined),
        _item("copy_csv", "Copy as CSV", Icons.grid_on_outlined),
      ],
      child: Container(
        width: 18,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: theme.codeBlockBackground.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(
          CupertinoIcons.ellipsis_vertical,
          size: 12,
          color: theme.secondaryText,
        ),
      ),
    );
  }

  PopupMenuItem<String> _item(String value, String label, IconData icon, {bool destructive = false}) {
    final color = destructive ? theme.accent : theme.bodyText;
    return PopupMenuItem<String>(
      value: value,
      height: 28,
      child: Row(
        children: [
          Icon(icon, size: 14, color: destructive ? theme.accent : theme.secondaryText),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 12.5, color: color)),
        ],
      ),
    );
  }

  PopupMenuItem<String> _alignItem(String value, String label, IconData icon, bool active) {
    return PopupMenuItem<String>(
      value: value,
      height: 26,
      child: Row(
        children: [
          Icon(icon, size: 14, color: active ? theme.accent : theme.secondaryText),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: active ? theme.accent : theme.bodyText,
            ),
          ),
        ],
      ),
    );
  }
}
