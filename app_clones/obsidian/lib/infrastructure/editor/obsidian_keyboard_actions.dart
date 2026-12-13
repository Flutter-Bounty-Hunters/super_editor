import "package:flutter/services.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_editor_commands.dart";

/// Builds the ordered keyboard actions list for Obsidian 1.15.1 inside [SuperEditor]:
/// - `⌘B` Bold, `⌘I` Italic, `⌘L` Cycle bullet/checkbox, `⌘⇧K` Delete line
/// - v1.15 Smart Lists (`Tab`, `Shift+Tab`, `Enter` on parent with unfolded children)
/// - v1.13 Selected Image keyboard workflow (`+`/`-` resize, `0` reset, `Enter` toggle raw Markdown)
/// - Visual Table `Tab` / `Shift+Tab` traversal + auto-append row
List<SuperEditorKeyboardAction> buildObsidianKeyboardActions({
  required SuperEditorKeyboardAction tableKeyboardAction,
  required Set<String> Function() getFoldedNodeIds,
  required VoidCallback onUserInteraction,
  ExecutionInstruction Function(KeyEvent keyEvent)? onPopoverKeyEvent,
  VoidCallback? onAddProperty,
}) {
  return [
    // Always note explicit keyboard interaction so v1.15 initial-caret suppression ends.
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is KeyDownEvent) {
        onUserInteraction();
      }
      return ExecutionInstruction.continueExecution;
    },
    if (onPopoverKeyEvent != null)
      ({required SuperEditorContext editContext, required KeyEvent keyEvent}) => onPopoverKeyEvent(keyEvent),
    tableKeyboardAction,
    _obsidianImageKeyboardAction,
    _obsidianTransclusionKeyboardAction,
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) => _obsidianEditorShortcutAction(
          editContext: editContext,
          keyEvent: keyEvent,
          getFoldedNodeIds: getFoldedNodeIds,
          onAddProperty: onAddProperty,
        ),
    ...defaultKeyboardActions,
  ];
}

ExecutionInstruction _obsidianImageKeyboardAction({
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
  if (node is! ObsidianImageNode) {
    return ExecutionInstruction.continueExecution;
  }

  final key = keyEvent.logicalKey;
  if (key == LogicalKeyboardKey.equal || key == LogicalKeyboardKey.add || key == LogicalKeyboardKey.numpadAdd) {
    editContext.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: node.copyWithImage(width: node.width + 40),
      ),
    ]);
    return ExecutionInstruction.haltExecution;
  }
  if (key == LogicalKeyboardKey.minus || key == LogicalKeyboardKey.numpadSubtract) {
    editContext.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: node.copyWithImage(width: node.width - 40),
      ),
    ]);
    return ExecutionInstruction.haltExecution;
  }
  if (key == LogicalKeyboardKey.digit0 || key == LogicalKeyboardKey.numpad0) {
    editContext.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: node.copyWithImage(width: node.defaultWidth),
      ),
    ]);
    return ExecutionInstruction.haltExecution;
  }
  if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
    editContext.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: node.copyWithImage(showRawMarkdown: !node.showRawMarkdown),
      ),
    ]);
    return ExecutionInstruction.haltExecution;
  }
  if (key == LogicalKeyboardKey.escape) {
    if (node.showRawMarkdown) {
      editContext.editor.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: node.copyWithImage(showRawMarkdown: false),
        ),
      ]);
    } else {
      editContext.editor.execute([const ClearSelectionRequest()]);
    }
    return ExecutionInstruction.haltExecution;
  }
  if (key != LogicalKeyboardKey.backspace && key != LogicalKeyboardKey.delete) {
    return ExecutionInstruction.continueExecution;
  }

  final doc = editContext.document;
  if (doc.nodeCount <= 1) {
    editContext.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(id: node.id, text: AttributedText()),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
        ),
        SelectionChangeType.deleteContent,
        SelectionReason.userInteraction,
      ),
    ]);
  } else {
    final idx = doc.getNodeIndexById(node.id);
    final target = idx > 0 ? doc.getNodeAt(idx - 1) : doc.getNodeAt(idx + 1);
    final targetPos = target != null
        ? DocumentPosition(
            nodeId: target.id,
            nodePosition: idx > 0 ? target.endPosition : target.beginningPosition,
          )
        : null;
    editContext.editor.execute([
      DeleteNodeRequest(nodeId: node.id),
      if (targetPos != null)
        ChangeSelectionRequest(
          DocumentSelection.collapsed(position: targetPos),
          SelectionChangeType.deleteContent,
          SelectionReason.userInteraction,
        ),
    ]);
  }
  return ExecutionInstruction.haltExecution;
}

ExecutionInstruction _obsidianTransclusionKeyboardAction({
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
  if (node is! ObsidianTransclusionNode) {
    return ExecutionInstruction.continueExecution;
  }

  final key = keyEvent.logicalKey;
  if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
    editContext.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: node.copyWithTransclusion(showRawMarkdown: !node.showRawMarkdown),
      ),
    ]);
    return ExecutionInstruction.haltExecution;
  }
  if (key == LogicalKeyboardKey.escape) {
    if (node.showRawMarkdown) {
      editContext.editor.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: node.copyWithTransclusion(showRawMarkdown: false),
        ),
      ]);
    } else {
      editContext.editor.execute([const ClearSelectionRequest()]);
    }
    return ExecutionInstruction.haltExecution;
  }
  if (key != LogicalKeyboardKey.backspace && key != LogicalKeyboardKey.delete) {
    return ExecutionInstruction.continueExecution;
  }

  final doc = editContext.document;
  if (doc.nodeCount <= 1) {
    editContext.editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(id: node.id, text: AttributedText()),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
        ),
        SelectionChangeType.deleteContent,
        SelectionReason.userInteraction,
      ),
    ]);
  } else {
    final idx = doc.getNodeIndexById(node.id);
    final target = idx > 0 ? doc.getNodeAt(idx - 1) : doc.getNodeAt(idx + 1);
    final targetPos = target != null
        ? DocumentPosition(
            nodeId: target.id,
            nodePosition: idx > 0 ? target.endPosition : target.beginningPosition,
          )
        : null;
    editContext.editor.execute([
      DeleteNodeRequest(nodeId: node.id),
      if (targetPos != null)
        ChangeSelectionRequest(
          DocumentSelection.collapsed(position: targetPos),
          SelectionChangeType.deleteContent,
          SelectionReason.userInteraction,
        ),
    ]);
  }
  return ExecutionInstruction.haltExecution;
}

ExecutionInstruction _obsidianEditorShortcutAction({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
  required Set<String> Function() getFoldedNodeIds,
  VoidCallback? onAddProperty,
}) {
  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }

  final kb = HardwareKeyboard.instance;
  final key = keyEvent.logicalKey;
  final isPrimary = kb.isMetaPressed || kb.isControlPressed;

  // ⌘; Add file property
  if (onAddProperty != null &&
      isPrimary &&
      !kb.isAltPressed &&
      !kb.isShiftPressed &&
      key == LogicalKeyboardKey.semicolon) {
    onAddProperty();
    return ExecutionInstruction.haltExecution;
  }

  // ⌘B Bold
  if (isPrimary && !kb.isAltPressed && !kb.isShiftPressed && key == LogicalKeyboardKey.keyB) {
    ObsidianEditorCommands.toggleInlineAttribution(editContext.editor, boldAttribution);
    return ExecutionInstruction.haltExecution;
  }

  // ⌘I Italic
  if (isPrimary && !kb.isAltPressed && !kb.isShiftPressed && key == LogicalKeyboardKey.keyI) {
    ObsidianEditorCommands.toggleInlineAttribution(editContext.editor, italicsAttribution);
    return ExecutionInstruction.haltExecution;
  }

  // ⌘L Cycle bullet / checkbox
  if (isPrimary && !kb.isAltPressed && !kb.isShiftPressed && key == LogicalKeyboardKey.keyL) {
    ObsidianEditorCommands.cycleBulletOrCheckbox(editContext.editor);
    return ExecutionInstruction.haltExecution;
  }

  // ⌘⇧K Delete current line
  if (isPrimary && kb.isShiftPressed && !kb.isAltPressed && key == LogicalKeyboardKey.keyK) {
    ObsidianEditorCommands.deleteCurrentLine(editContext.editor);
    return ExecutionInstruction.haltExecution;
  }

  // Tab / Shift+Tab -> v1.15 Smart Lists indent/outdent subtree, or 2-space indent in code blocks
  if (key == LogicalKeyboardKey.tab && !isPrimary && !kb.isAltPressed) {
    final handled = ObsidianEditorCommands.adjustSmartListIndent(
          editContext.editor,
          delta: kb.isShiftPressed ? -1 : 1,
        ) ||
        (!kb.isShiftPressed && ObsidianEditorCommands.handleCodeBlockTab(editContext.editor));
    if (handled) {
      return ExecutionInstruction.haltExecution;
    }
  }

  // Enter -> v1.15 Smart Lists, Blockquote/Callout, Fenced Code Block & Footnote Enter behavior
  if ((key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) &&
      !isPrimary &&
      !kb.isAltPressed &&
      !kb.isShiftPressed) {
    final handled = ObsidianEditorCommands.handleSmartListEnter(
          editContext.editor,
          foldedNodeIds: getFoldedNodeIds(),
        ) ||
        ObsidianEditorCommands.handleBlockquoteEnter(editContext.editor) ||
        ObsidianEditorCommands.handleCodeBlockEnter(editContext.editor) ||
        ObsidianEditorCommands.handleFootnoteDefinitionEnter(editContext.editor);
    if (handled) {
      return ExecutionInstruction.haltExecution;
    }
  }

  // ArrowDown on the last line of a fenced code block -> exit past closing fence
  if (key == LogicalKeyboardKey.arrowDown && !isPrimary && !kb.isAltPressed && !kb.isShiftPressed) {
    if (ObsidianEditorCommands.handleCodeBlockArrowDown(editContext.editor)) {
      return ExecutionInstruction.haltExecution;
    }
  }

  return ExecutionInstruction.continueExecution;
}
