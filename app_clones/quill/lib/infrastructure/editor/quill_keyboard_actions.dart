import "package:feather/infrastructure/editor/document/quill_nodes.dart";
import "package:feather/infrastructure/editor/quill_editor_commands.dart";
import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:super_editor/super_editor.dart";

/// Builds Quill v2.0.3 keyboard handlers (`modules/keyboard.ts` + `snow.ts` + `history.ts`).
List<SuperEditorKeyboardAction> buildQuillKeyboardActions({
  required QuillUndoHistory undoHistory,
  required VoidCallback onRequestLinkTooltip,
}) {
  return [
    // Cmd/Ctrl+K -> Link tooltip
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (!_isPrimaryModifierPressed() || keyEvent.logicalKey != LogicalKeyboardKey.keyK) {
        return ExecutionInstruction.continueExecution;
      }
      onRequestLinkTooltip();
      return ExecutionInstruction.haltExecution;
    },

    // Cmd/Ctrl+Z and Cmd/Ctrl+Shift+Z / Ctrl+Y -> Undo / Redo
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (!_isPrimaryModifierPressed()) {
        return ExecutionInstruction.continueExecution;
      }
      final isShift = HardwareKeyboard.instance.isShiftPressed;
      if (keyEvent.logicalKey == LogicalKeyboardKey.keyZ) {
        if (isShift) {
          undoHistory.redo(editContext.editor);
        } else {
          undoHistory.undo(editContext.editor);
        }
        return ExecutionInstruction.haltExecution;
      }
      if (keyEvent.logicalKey == LogicalKeyboardKey.keyY && !isShift) {
        undoHistory.redo(editContext.editor);
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },

    // Tab / Shift+Tab -> Code block 2-space indent/outdent OR list/paragraph indent
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent || keyEvent.logicalKey != LogicalKeyboardKey.tab) {
        return ExecutionInstruction.continueExecution;
      }
      final selection = editContext.composer.selection;
      if (selection == null) {
        return ExecutionInstruction.continueExecution;
      }
      final node = editContext.document.getNodeById(selection.extent.nodeId);
      final isShift = HardwareKeyboard.instance.isShiftPressed;

      if (node is QuillCodeBlockLineNode && selection.extent.nodePosition is TextNodePosition) {
        final pos = selection.extent.nodePosition as TextNodePosition;
        if (isShift) {
          final raw = node.text.toPlainText();
          final spacesToRemove = raw.startsWith("  ") ? 2 : (raw.startsWith(" ") ? 1 : 0);
          if (spacesToRemove > 0) {
            editContext.editor.execute([
              DeleteContentRequest(
                documentRange: DocumentRange(
                  start: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
                  end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: spacesToRemove)),
                ),
              ),
            ]);
          }
        } else {
          editContext.editor.execute([
            InsertTextRequest(
              documentPosition: DocumentPosition(nodeId: node.id, nodePosition: pos),
              textToInsert: "  ",
              attributions: const {},
            ),
          ]);
        }
        return ExecutionInstruction.haltExecution;
      }

      if (node is ListItemNode || node is TaskNode) {
        editContext.editor.execute([
          QuillChangeIndentCommand(isShift ? -1 : 1, fromToolbar: false),
        ]);
        return ExecutionInstruction.haltExecution;
      }

      return ExecutionInstruction.continueExecution;
    },

    // Enter -> Heading exit to Normal, empty blockquote/list exit, checked->unchecked task, double-Enter code-block exit
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent || keyEvent.logicalKey != LogicalKeyboardKey.enter) {
        return ExecutionInstruction.continueExecution;
      }
      final selection = editContext.composer.selection;
      if (selection == null || !selection.isCollapsed) {
        return ExecutionInstruction.continueExecution;
      }
      final node = editContext.document.getNodeById(selection.extent.nodeId);
      final pos = selection.extent.nodePosition;
      if (node is! TextNode || pos is! TextNodePosition) {
        return ExecutionInstruction.continueExecution;
      }

      // Code block: split into new code line, OR exit on 2 consecutive empty lines
      if (node is QuillCodeBlockLineNode) {
        final idx = editContext.document.getNodeIndexById(node.id);
        final prev = idx > 0 ? editContext.document.getNodeAt(idx - 1) : null;
        if (node.text.isEmpty && prev is QuillCodeBlockLineNode && prev.text.isEmpty) {
          editContext.editor.execute([
            QuillExitCodeBlockCommand(emptyLineId: node.id, priorEmptyLineId: prev.id),
          ]);
          return ExecutionInstruction.haltExecution;
        }
        editContext.editor.execute([
          QuillSplitCodeLineCommand(nodeId: node.id, splitOffset: pos.offset),
        ]);
        return ExecutionInstruction.haltExecution;
      }

      // Empty blockquote -> exit to normal paragraph
      if (node is ParagraphNode &&
          node.getMetadataValue("blockType") == blockquoteAttribution &&
          node.text.isEmpty) {
        editContext.editor.execute([const QuillToggleBlockquoteCommand()]);
        return ExecutionInstruction.haltExecution;
      }

      // Heading at end of line -> insert Normal paragraph below
      if (node is ParagraphNode &&
          _isHeadingBlockType(node.getMetadataValue("blockType")) &&
          pos.offset == node.text.length) {
        final newId = Editor.createNodeId();
        final idx = editContext.document.getNodeIndexById(node.id);
        editContext.editor.execute([
          InsertNodeAtIndexRequest(
            nodeIndex: idx + 1,
            newNode: ParagraphNode(id: newId, text: AttributedText()),
          ),
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: newId, nodePosition: const TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
        return ExecutionInstruction.haltExecution;
      }

      // Checklist item -> Enter on empty exits to paragraph; Enter on non-empty creates unchecked item
      if (node is! TaskNode) {
        return ExecutionInstruction.continueExecution;
      }
      if (node.text.isEmpty) {
        editContext.editor.execute([const QuillToggleListCommand("check")]);
        return ExecutionInstruction.haltExecution;
      }
      editContext.editor.execute([
        QuillSplitChecklistItemCommand(nodeId: node.id, splitOffset: pos.offset),
      ]);
      return ExecutionInstruction.haltExecution;
    },

    // Backspace at offset 0 -> exit blockquote / heading / list / outdent
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent || keyEvent.logicalKey != LogicalKeyboardKey.backspace) {
        return ExecutionInstruction.continueExecution;
      }
      final selection = editContext.composer.selection;
      if (selection == null || !selection.isCollapsed) {
        return ExecutionInstruction.continueExecution;
      }
      final pos = selection.extent.nodePosition;
      if (pos is! TextNodePosition || pos.offset != 0) {
        return ExecutionInstruction.continueExecution;
      }
      final node = editContext.document.getNodeById(selection.extent.nodeId);
      if (node is ListItemNode) {
        if (node.indent > 0) {
          editContext.editor.execute([const QuillChangeIndentCommand(-1, fromToolbar: false)]);
        } else {
          editContext.editor.execute([
            QuillToggleListCommand(node.type == ListItemType.ordered ? "ordered" : "bullet"),
          ]);
        }
        return ExecutionInstruction.haltExecution;
      }
      if (node is TaskNode) {
        if (node.indent > 0) {
          editContext.editor.execute([const QuillChangeIndentCommand(-1, fromToolbar: false)]);
        } else {
          editContext.editor.execute([const QuillToggleListCommand("check")]);
        }
        return ExecutionInstruction.haltExecution;
      }
      if (node is ParagraphNode && node.getMetadataValue("blockType") == blockquoteAttribution) {
        editContext.editor.execute([const QuillToggleBlockquoteCommand()]);
        return ExecutionInstruction.haltExecution;
      }
      if (node is ParagraphNode && _isHeadingBlockType(node.getMetadataValue("blockType"))) {
        editContext.editor.execute([const QuillSetHeaderCommand(null)]);
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },

    ...defaultKeyboardActions,
  ];
}

class QuillSplitCodeLineCommand extends QuillEditCommand {
  const QuillSplitCodeLineCommand({
    required this.nodeId,
    required this.splitOffset,
  });

  final String nodeId;
  final int splitOffset;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final node = document.getNodeById(nodeId);
    if (node is! QuillCodeBlockLineNode) {
      return;
    }
    final idx = document.getNodeIndexById(nodeId);
    final raw = node.text.toPlainText();
    final safe = splitOffset.clamp(0, raw.length);
    final before = raw.substring(0, safe);
    final after = raw.substring(safe);
    final newId = Editor.createNodeId();
    document
      ..replaceNodeById(nodeId, node.copyWithLine(text: AttributedText(before)))
      ..insertNodeAt(
        idx + 1,
        QuillCodeBlockLineNode(
          id: newId,
          text: AttributedText(after),
          language: node.language,
        ),
      );
    final oldSelection = composer.selection;
    final newSelection = DocumentSelection.collapsed(
      position: DocumentPosition(nodeId: newId, nodePosition: const TextNodePosition(offset: 0)),
    );
    composer.setSelectionWithReason(newSelection, SelectionReason.userInteraction);
    executor.logChanges([
      DocumentEdit(NodeChangeEvent(nodeId)),
      DocumentEdit(NodeInsertedEvent(newId, idx + 1)),
      SelectionChangeEvent(
        oldSelection: oldSelection,
        newSelection: newSelection,
        changeType: SelectionChangeType.pushCaret,
        reason: SelectionReason.userInteraction,
      ),
    ]);
  }
}

class QuillExitCodeBlockCommand extends QuillEditCommand {
  const QuillExitCodeBlockCommand({
    required this.emptyLineId,
    required this.priorEmptyLineId,
  });

  final String emptyLineId;
  final String priorEmptyLineId;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final priorNode = document.getNodeById(priorEmptyLineId);
    document
      ..deleteNode(priorEmptyLineId)
      ..replaceNodeById(
        emptyLineId,
        ParagraphNode(id: emptyLineId, text: AttributedText()),
      );
    final oldSelection = composer.selection;
    final newSelection = DocumentSelection.collapsed(
      position: DocumentPosition(nodeId: emptyLineId, nodePosition: const TextNodePosition(offset: 0)),
    );
    composer.setSelectionWithReason(newSelection, SelectionReason.userInteraction);
    executor.logChanges([
      if (priorNode != null) DocumentEdit(NodeRemovedEvent(priorEmptyLineId, priorNode)),
      DocumentEdit(NodeChangeEvent(emptyLineId)),
      SelectionChangeEvent(
        oldSelection: oldSelection,
        newSelection: newSelection,
        changeType: SelectionChangeType.pushCaret,
        reason: SelectionReason.userInteraction,
      ),
    ]);
  }
}

class QuillSplitChecklistItemCommand extends QuillEditCommand {
  const QuillSplitChecklistItemCommand({
    required this.nodeId,
    required this.splitOffset,
  });

  final String nodeId;
  final int splitOffset;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final node = document.getNodeById(nodeId);
    if (node is! TaskNode) {
      return;
    }
    final idx = document.getNodeIndexById(nodeId);
    final safe = splitOffset.clamp(0, node.text.length);
    final before = node.text.copyText(0, safe);
    final after = node.text.copyText(safe);
    final newId = Editor.createNodeId();
    document
      ..replaceNodeById(
        nodeId,
        TaskNode(
          id: nodeId,
          text: before,
          isComplete: node.isComplete,
          indent: node.indent,
          metadata: node.copyMetadata(),
        ),
      )
      ..insertNodeAt(
        idx + 1,
        TaskNode(
          id: newId,
          text: after,
          isComplete: false,
          indent: node.indent,
          metadata: node.copyMetadata(),
        ),
      );
    final oldSelection = composer.selection;
    final newSelection = DocumentSelection.collapsed(
      position: DocumentPosition(nodeId: newId, nodePosition: const TextNodePosition(offset: 0)),
    );
    composer.setSelectionWithReason(newSelection, SelectionReason.userInteraction);
    executor.logChanges([
      DocumentEdit(NodeChangeEvent(nodeId)),
      DocumentEdit(NodeInsertedEvent(newId, idx + 1)),
      SelectionChangeEvent(
        oldSelection: oldSelection,
        newSelection: newSelection,
        changeType: SelectionChangeType.pushCaret,
        reason: SelectionReason.userInteraction,
      ),
    ]);
  }
}

bool _isPrimaryModifierPressed() {
  if (defaultTargetPlatform == TargetPlatform.macOS) {
    return HardwareKeyboard.instance.isMetaPressed;
  }
  return HardwareKeyboard.instance.isControlPressed;
}

bool _isHeadingBlockType(Object? blockType) {
  return blockType == header1Attribution ||
      blockType == header2Attribution ||
      blockType == header3Attribution ||
      blockType == header4Attribution ||
      blockType == header5Attribution ||
      blockType == header6Attribution;
}
