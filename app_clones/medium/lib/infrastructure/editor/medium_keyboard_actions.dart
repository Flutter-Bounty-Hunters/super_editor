import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:medium/infrastructure/editor/document/medium_attributions.dart";
import "package:medium/infrastructure/editor/medium_editor_commands.dart";
import "package:super_editor/super_editor.dart";

/// Builds Medium Web Story Editor's complete keyboard shortcut table (`ux_behaviors.md` §3, Help `214672207`).
List<SuperEditorKeyboardAction> buildMediumKeyboardActions({
  required VoidCallback onOpenLinkInput,
  required VoidCallback onToggleShortcutsBar,
  required String? Function() getSelectedImageNodeId,
  required VoidCallback onOpenImageLinkInput,
  required VoidCallback onDeleteSelectedImage,
}) {
  return [
    // Selected image actions: Cmd/Ctrl+K (link), Shift+F (featured), Delete/Backspace (delete)
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      final imageNodeId = getSelectedImageNodeId();
      if (imageNodeId == null) {
        return ExecutionInstruction.continueExecution;
      }
      final isPrimary = _isPrimaryModifierPressed();
      final isShift = HardwareKeyboard.instance.isShiftPressed;

      if (isPrimary && keyEvent.logicalKey == LogicalKeyboardKey.keyK) {
        onOpenImageLinkInput();
        return ExecutionInstruction.haltExecution;
      }
      if (isShift && !isPrimary && keyEvent.logicalKey == LogicalKeyboardKey.keyF) {
        MediumEditorCommands.setFeaturedImage(editContext.editor, imageNodeId);
        return ExecutionInstruction.haltExecution;
      }
      if (keyEvent.logicalKey == LogicalKeyboardKey.backspace || keyEvent.logicalKey == LogicalKeyboardKey.delete) {
        onDeleteSelectedImage();
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },

    // Cmd/Ctrl + ? (Cmd + Shift + /) -> Toggle Keyboard Shortcuts Help Bar
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (_isPrimaryModifierPressed() &&
          (keyEvent.logicalKey == LogicalKeyboardKey.question ||
              (HardwareKeyboard.instance.isShiftPressed && keyEvent.logicalKey == LogicalKeyboardKey.slash))) {
        onToggleShortcutsBar();
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },

    // Cmd/Ctrl + B -> Bold (enforces Medium's disabled rule on headings & pull quotes)
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (_isPrimaryModifierPressed() &&
          !HardwareKeyboard.instance.isAltPressed &&
          !HardwareKeyboard.instance.isShiftPressed &&
          keyEvent.logicalKey == LogicalKeyboardKey.keyB) {
        MediumEditorCommands.toggleBold(editContext.editor);
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },

    // Cmd/Ctrl + I -> Italic (disabled on headings & pull quotes; inverts inside blockquotes)
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (_isPrimaryModifierPressed() &&
          !HardwareKeyboard.instance.isAltPressed &&
          !HardwareKeyboard.instance.isShiftPressed &&
          keyEvent.logicalKey == LogicalKeyboardKey.keyI) {
        MediumEditorCommands.toggleItalic(editContext.editor);
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },

    // Cmd/Ctrl + K -> Open inline link editor in dark floating toolbar
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (_isPrimaryModifierPressed() && keyEvent.logicalKey == LogicalKeyboardKey.keyK) {
        final selection = editContext.composer.selection;
        if (selection != null && !selection.isCollapsed) {
          onOpenLinkInput();
          return ExecutionInstruction.haltExecution;
        }
      }
      return ExecutionInstruction.continueExecution;
    },

    // Cmd/Ctrl + Opt/Alt + 1/2/5/6 -> Header, Subheader, Quote cycle, Code block
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (!_isPrimaryModifierPressed() || !HardwareKeyboard.instance.isAltPressed) {
        return ExecutionInstruction.continueExecution;
      }
      if (keyEvent.logicalKey == LogicalKeyboardKey.digit1) {
        MediumEditorCommands.toggleHeader(editContext.editor);
        return ExecutionInstruction.haltExecution;
      }
      if (keyEvent.logicalKey == LogicalKeyboardKey.digit2) {
        MediumEditorCommands.toggleSubheader(editContext.editor);
        return ExecutionInstruction.haltExecution;
      }
      if (keyEvent.logicalKey == LogicalKeyboardKey.digit5) {
        MediumEditorCommands.cycleQuote(editContext.editor);
        return ExecutionInstruction.haltExecution;
      }
      if (keyEvent.logicalKey == LogicalKeyboardKey.digit6) {
        MediumEditorCommands.insertCodeBlock(editContext.editor);
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },

    // Cmd/Ctrl + Enter -> Insert Section Separator (or exit code block below)
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (!_isPrimaryModifierPressed() ||
          (keyEvent.logicalKey != LogicalKeyboardKey.enter && keyEvent.logicalKey != LogicalKeyboardKey.numpadEnter)) {
        return ExecutionInstruction.continueExecution;
      }
      final selection = editContext.composer.selection;
      final node = selection != null ? editContext.document.getNodeById(selection.extent.nodeId) : null;
      if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == mediumCodeBlockAttribution) {
        final nextId = Editor.createNodeId();
        editContext.editor.execute([
          InsertNodeAfterNodeRequest(
            existingNodeId: node.id,
            newNode: ParagraphNode(id: nextId, text: AttributedText()),
          ),
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: nextId, nodePosition: const TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
        return ExecutionInstruction.haltExecution;
      }
      MediumEditorCommands.insertSectionDivider(editContext.editor);
      return ExecutionInstruction.haltExecution;
    },

    // Shift + Enter -> Single-spaced soft line break inside same paragraph
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (HardwareKeyboard.instance.isShiftPressed &&
          !_isPrimaryModifierPressed() &&
          (keyEvent.logicalKey == LogicalKeyboardKey.enter || keyEvent.logicalKey == LogicalKeyboardKey.numpadEnter)) {
        final selection = editContext.composer.selection;
        if (selection == null) {
          return ExecutionInstruction.continueExecution;
        }
        final node = editContext.document.getNodeById(selection.extent.nodeId);
        if (node is TextNode) {
          editContext.editor.execute([
            const InsertPlainTextAtCaretRequest("\n"),
          ]);
          return ExecutionInstruction.haltExecution;
        }
      }
      return ExecutionInstruction.continueExecution;
    },

    // Backtick ` with expanded text selection -> Wrap selection in inline code pill
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (keyEvent.logicalKey == LogicalKeyboardKey.backquote &&
          !HardwareKeyboard.instance.isShiftPressed &&
          !_isPrimaryModifierPressed()) {
        final selection = editContext.composer.selection;
        if (selection != null && !selection.isCollapsed) {
          if (MediumEditorCommands.wrapSelectionInInlineCode(editContext.editor)) {
            return ExecutionInstruction.haltExecution;
          }
        }
      }
      return ExecutionInstruction.continueExecution;
    },

    // Enter handling inside Code Blocks, Bare URL paragraphs (auto-embed), and Empty List Items
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (keyEvent.logicalKey != LogicalKeyboardKey.enter &&
          keyEvent.logicalKey != LogicalKeyboardKey.numpadEnter) {
        return ExecutionInstruction.continueExecution;
      }
      if (_isPrimaryModifierPressed() || HardwareKeyboard.instance.isShiftPressed) {
        return ExecutionInstruction.continueExecution;
      }

      final selection = editContext.composer.selection;
      if (selection == null || !selection.isCollapsed) {
        return ExecutionInstruction.continueExecution;
      }
      final node = editContext.document.getNodeById(selection.extent.nodeId);

      // 1. Inside Code Block -> insert newline inside same block (Enter x2 at empty trailing line exits).
      if (node is ParagraphNode &&
          node.getMetadataValue(NodeMetadata.blockType) == mediumCodeBlockAttribution) {
        final plain = node.text.toPlainText();
        final pos = selection.extent.nodePosition;
        if (pos is TextNodePosition && pos.offset == plain.length && plain.endsWith("\n\n")) {
          // Clean exit on trailing empty line: trim trailing blank newline and insert paragraph below.
          final nextId = Editor.createNodeId();
          editContext.editor.execute([
            DeleteContentRequest(
              documentRange: DocumentSelection(
                base: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: plain.length - 2)),
                extent: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: plain.length)),
              ),
            ),
            InsertNodeAfterNodeRequest(
              existingNodeId: node.id,
              newNode: ParagraphNode(id: nextId, text: AttributedText()),
            ),
            ChangeSelectionRequest(
              DocumentSelection.collapsed(
                position: DocumentPosition(nodeId: nextId, nodePosition: const TextNodePosition(offset: 0)),
              ),
              SelectionChangeType.placeCaret,
              SelectionReason.userInteraction,
            ),
          ]);
          return ExecutionInstruction.haltExecution;
        }
        editContext.editor.execute([const InsertPlainTextAtCaretRequest("\n")]);
        return ExecutionInstruction.haltExecution;
      }

      // 2. Bare URL on a standalone paragraph -> auto-convert to Video Embed or Link Preview Card (`S10`).
      if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == paragraphAttribution) {
        final trimmed = node.text.toPlainText().trim();
        if ((trimmed.startsWith("https://") || trimmed.startsWith("http://")) && !trimmed.contains(" ")) {
          final isVideo = trimmed.contains("youtube.com") ||
              trimmed.contains("youtu.be") ||
              trimmed.contains("vimeo.com");
          // Replace the URL text node with the embed + fresh paragraph below.
          editContext.editor.execute([
            DeleteContentRequest(
              documentRange: DocumentSelection(
                base: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
                extent: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: node.text.length)),
              ),
            ),
          ]);
          if (isVideo) {
            MediumEditorCommands.insertVideoEmbed(editContext.editor, trimmed);
          } else {
            MediumEditorCommands.insertLinkPreview(editContext.editor, trimmed);
          }
          return ExecutionInstruction.haltExecution;
        }
      }

      // 3. Pressing Enter at index 0 of Title inserts a plain paragraph ABOVE Title
      //    so Title temporarily demotes to Header (`C01` frames 1-3)!
      if (node is ParagraphNode &&
          MediumDocumentSemantics.resolveRole(editContext.document, node) == MediumPositionalRole.title &&
          selection.extent.nodePosition is TextNodePosition &&
          (selection.extent.nodePosition as TextNodePosition).offset == 0 &&
          node.text.isNotEmpty) {
        final newTopId = Editor.createNodeId();
        editContext.editor.execute([
          InsertNodeBeforeNodeRequest(
            existingNodeId: node.id,
            newNode: ParagraphNode(id: newTopId, text: AttributedText()),
          ),
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: newTopId, nodePosition: const TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
        return ExecutionInstruction.haltExecution;
      }

      // 4. Pressing Enter at end of Title/Subtitle/Header/Subheader/Quote moves into an
      //    existing empty paragraph below (e.g. blank draft "Tell your story...") or inserts a new one.
      if (node is ParagraphNode) {
        final blockType = node.getMetadataValue(NodeMetadata.blockType);
        final pos = selection.extent.nodePosition;
        if (blockType != paragraphAttribution &&
            pos is TextNodePosition &&
            pos.offset == node.text.length) {
          final currentIndex = editContext.document.getNodeIndexById(node.id);
          final nextNode = currentIndex >= 0 && currentIndex + 1 < editContext.document.nodeCount
              ? editContext.document.getNodeAt(currentIndex + 1)
              : null;
          if (nextNode is ParagraphNode &&
              nextNode.getMetadataValue(NodeMetadata.blockType) == paragraphAttribution &&
              nextNode.text.isEmpty) {
            editContext.editor.execute([
              ChangeSelectionRequest(
                DocumentSelection.collapsed(
                  position: DocumentPosition(nodeId: nextNode.id, nodePosition: const TextNodePosition(offset: 0)),
                ),
                SelectionChangeType.placeCaret,
                SelectionReason.userInteraction,
              ),
            ]);
            return ExecutionInstruction.haltExecution;
          }

          final nextId = Editor.createNodeId();
          editContext.editor.execute([
            InsertNodeAfterNodeRequest(
              existingNodeId: node.id,
              newNode: ParagraphNode(id: nextId, text: AttributedText()),
            ),
            ChangeSelectionRequest(
              DocumentSelection.collapsed(
                position: DocumentPosition(nodeId: nextId, nodePosition: const TextNodePosition(offset: 0)),
              ),
              SelectionChangeType.placeCaret,
              SelectionReason.userInteraction,
            ),
          ]);
          return ExecutionInstruction.haltExecution;
        }
      }

      return ExecutionInstruction.continueExecution;
    },

    // Block Tab indentation on ListItemNode (Medium strictly enforces single-level lists only!)
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent || keyEvent.logicalKey != LogicalKeyboardKey.tab) {
        return ExecutionInstruction.continueExecution;
      }
      final selection = editContext.composer.selection;
      if (selection == null) {
        return ExecutionInstruction.continueExecution;
      }
      final node = editContext.document.getNodeById(selection.extent.nodeId);
      if (node is ListItemNode) {
        return ExecutionInstruction.haltExecution;
      }
      if (node is ParagraphNode &&
          node.getMetadataValue(NodeMetadata.blockType) == mediumCodeBlockAttribution) {
        editContext.editor.execute([const InsertPlainTextAtCaretRequest("  ")]);
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },
  ];
}

bool _isPrimaryModifierPressed() {
  if (defaultTargetPlatform == TargetPlatform.macOS) {
    return HardwareKeyboard.instance.isMetaPressed;
  }
  return HardwareKeyboard.instance.isControlPressed;
}
