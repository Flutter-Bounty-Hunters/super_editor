import "dart:async";

import "package:flutter/services.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/infrastructure/editor/document/slack_mrkdwn_serializer.dart";
import "package:slack/infrastructure/editor/slack_editor_commands.dart";
import "package:super_editor/super_editor.dart";

/// Builds Slack Desktop's macOS keyboard action list placed **before** [defaultKeyboardActions]
/// (`ux_behaviors.md` §1 & §3).
List<SuperEditorKeyboardAction> buildSlackKeyboardActions({
  required VoidCallback onSendMessage,
  required VoidCallback onOpenLinkModal,
  required VoidCallback onConvertToCodeSnippet,
  required VoidCallback onApplyMarkdownFormatting,
  required bool Function(KeyDownEvent event) onAutocompleteKeyEvent,
  required ValueChanged<SlackTableData> onPastedTable,
  VoidCallback? onEditLastMessage,
  VoidCallback? onCancelInlineEdit,
  VoidCallback? onOpenQuickSwitcher,
  VoidCallback? onOpenShortcutsModal,
  VoidCallback? onFocusChannelSearch,
}) {
  return [
    // 1. Active @mention / #channel / :emoji: / /slash autocomplete popover intercepts navigation keys.
    ({required editContext, required keyEvent}) {
      if (keyEvent is KeyDownEvent && onAutocompleteKeyEvent(keyEvent)) {
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },

    // 2. Escape cancels inline edit when editing an existing message.
    ({required editContext, required keyEvent}) {
      if (keyEvent is! KeyDownEvent || keyEvent.logicalKey != LogicalKeyboardKey.escape) {
        return ExecutionInstruction.continueExecution;
      }
      if (onCancelInlineEdit != null) {
        onCancelInlineEdit();
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },

    // 3. Up Arrow in an empty composer enters inline edit on the user's last sent message (`ux_behaviors.md`).
    ({required editContext, required keyEvent}) {
      if (keyEvent is! KeyDownEvent || keyEvent.logicalKey != LogicalKeyboardKey.arrowUp) {
        return ExecutionInstruction.continueExecution;
      }
      final kb = HardwareKeyboard.instance;
      if (kb.isMetaPressed || kb.isControlPressed || kb.isAltPressed || kb.isShiftPressed) {
        return ExecutionInstruction.continueExecution;
      }
      if (onEditLastMessage != null && isSlackDocumentEmpty(editContext.document)) {
        onEditLastMessage();
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },

    // 4. Tab / Shift+Tab list nesting (`S05`, `S06`).
    tabToIndentListItem,
    shiftTabToUnIndentListItem,

    // 5. Enter vs. Shift+Enter sending & block continuation model (`ux_behaviors.md` §1).
    ({required editContext, required keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      final isEnter = keyEvent.logicalKey == LogicalKeyboardKey.enter ||
          keyEvent.logicalKey == LogicalKeyboardKey.numpadEnter;
      if (!isEnter) {
        return ExecutionInstruction.continueExecution;
      }

      final kb = HardwareKeyboard.instance;
      final isPrimary = kb.isMetaPressed || kb.isControlPressed;
      final shift = kb.isShiftPressed;

      // ⌘⇧Enter -> Convert composer text to Code Snippet modal (`ux_behaviors.md` §3)
      if (isPrimary && shift) {
        onConvertToCodeSnippet();
        return ExecutionInstruction.haltExecution;
      }

      // ⌘Enter -> Always send (even inside code blocks)
      if (isPrimary && !shift) {
        onSendMessage();
        return ExecutionInstruction.haltExecution;
      }

      // Shift+Enter -> Insert newline inside composer without sending
      if (shift) {
        final selection = editContext.composer.selection;
        if (selection == null) {
          return ExecutionInstruction.haltExecution;
        }
        final node = editContext.document.getNodeById(selection.extent.nodeId);
        if (node is ParagraphNode &&
            node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
          editContext.editor.execute([const InsertPlainTextAtCaretRequest("\n")]);
          return ExecutionInstruction.haltExecution;
        }
        editContext.editor.execute([InsertNewlineAtCaretRequest()]);
        return ExecutionInstruction.haltExecution;
      }

      // Plain Enter: check current block context
      final selection = editContext.composer.selection;
      if (selection != null) {
        final node = editContext.document.getNodeById(selection.extent.nodeId);

        // Inside a fenced code block: Enter inserts a newline inside the code block.
        if (node is ParagraphNode &&
            node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
          final plain = node.text.toPlainText();
          // Pressing Enter after two trailing empty lines exits code block cleanly
          if (plain.endsWith("\n\n")) {
            final newParagraphId = Editor.createNodeId();
            editContext.editor.execute([
              DeleteContentRequest(
                documentRange: DocumentRange(
                  start: DocumentPosition(
                    nodeId: node.id,
                    nodePosition: TextNodePosition(offset: plain.length - 2),
                  ),
                  end: DocumentPosition(
                    nodeId: node.id,
                    nodePosition: TextNodePosition(offset: plain.length),
                  ),
                ),
              ),
              InsertNodeAfterNodeRequest(
                existingNodeId: node.id,
                newNode: ParagraphNode(id: newParagraphId, text: AttributedText()),
              ),
              ChangeSelectionRequest(
                DocumentSelection.collapsed(
                  position: DocumentPosition(
                    nodeId: newParagraphId,
                    nodePosition: const TextNodePosition(offset: 0),
                  ),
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

        // Inside a list item: empty item unindents/exits list; non-empty creates next list item (`S05`)
        if (node is ListItemNode) {
          if (node.text.isEmpty) {
            if (node.indent > 0) {
              editContext.commonOps.unindentListItem();
            } else {
              editContext.editor.execute([
                ConvertListItemToParagraphRequest(
                  nodeId: node.id,
                  paragraphMetadata: const {NodeMetadata.blockType: paragraphAttribution},
                ),
              ]);
            }
            return ExecutionInstruction.haltExecution;
          }
          final pos = selection.extent.nodePosition;
          final splitPos = pos is TextNodePosition ? pos : TextNodePosition(offset: node.text.length);
          final newNodeId = Editor.createNodeId();
          editContext.editor.execute([
            SplitListItemRequest(
              nodeId: node.id,
              splitPosition: splitPos,
              newNodeId: newNodeId,
            ),
            ChangeSelectionRequest(
              DocumentSelection.collapsed(
                position: DocumentPosition(
                  nodeId: newNodeId,
                  nodePosition: const TextNodePosition(offset: 0),
                ),
              ),
              SelectionChangeType.insertContent,
              SelectionReason.userInteraction,
            ),
          ]);
          return ExecutionInstruction.haltExecution;
        }

        // Inside a blockquote: empty quote exits to normal paragraph; non-empty continues quote
        if (node is ParagraphNode &&
            node.getMetadataValue(NodeMetadata.blockType) == blockquoteAttribution) {
          if (node.text.isEmpty) {
            editContext.editor.execute([
              ChangeParagraphBlockTypeRequest(
                nodeId: node.id,
                blockType: paragraphAttribution,
              ),
            ]);
            return ExecutionInstruction.haltExecution;
          }
          final nextId = Editor.createNodeId();
          final pos = selection.extent.nodePosition;
          final offset = pos is TextNodePosition ? pos.offset : node.text.length;
          final trailing = node.text.copyText(offset);
          editContext.editor.execute([
            if (offset < node.text.length)
              DeleteContentRequest(
                documentRange: DocumentRange(
                  start: DocumentPosition(
                    nodeId: node.id,
                    nodePosition: TextNodePosition(offset: offset),
                  ),
                  end: DocumentPosition(
                    nodeId: node.id,
                    nodePosition: TextNodePosition(offset: node.text.length),
                  ),
                ),
              ),
            InsertNodeAfterNodeRequest(
              existingNodeId: node.id,
              newNode: ParagraphNode(
                id: nextId,
                text: trailing,
                metadata: const {NodeMetadata.blockType: blockquoteAttribution},
              ),
            ),
            ChangeSelectionRequest(
              DocumentSelection.collapsed(
                position: DocumentPosition(
                  nodeId: nextId,
                  nodePosition: const TextNodePosition(offset: 0),
                ),
              ),
              SelectionChangeType.placeCaret,
              SelectionReason.userInteraction,
            ),
          ]);
          return ExecutionInstruction.haltExecution;
        }
      }

      // Default plain Enter in paragraph/heading -> Send message!
      onSendMessage();
      return ExecutionInstruction.haltExecution;
    },

    // 6. Backspace at start of empty code block / blockquote / heading / list reverts to paragraph.
    ({required editContext, required keyEvent}) {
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
      if (node is ParagraphNode) {
        final blockType = node.getMetadataValue(NodeMetadata.blockType);
        if (blockType == codeAttribution ||
            blockType == blockquoteAttribution ||
            blockType == header1Attribution ||
            blockType == header2Attribution ||
            blockType == header3Attribution) {
          editContext.editor.execute([
            ChangeParagraphBlockTypeRequest(
              nodeId: node.id,
              blockType: paragraphAttribution,
            ),
          ]);
          return ExecutionInstruction.haltExecution;
        }
      }
      return ExecutionInstruction.continueExecution;
    },

    // 7. All macOS Slack formatting & workspace shortcuts (`ux_behaviors.md` §3).
    ({required editContext, required keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      final kb = HardwareKeyboard.instance;
      final isPrimary = kb.isMetaPressed || kb.isControlPressed;
      if (!isPrimary) {
        return ExecutionInstruction.continueExecution;
      }

      final key = keyEvent.logicalKey;
      final shift = kb.isShiftPressed;
      final alt = kb.isAltPressed;
      final editor = editContext.editor;
      final document = editContext.document;
      final composer = editContext.composer;

      // ⌘K or ⌘G -> Quick Switcher
      if ((key == LogicalKeyboardKey.keyK || key == LogicalKeyboardKey.keyG) &&
          !shift &&
          !alt &&
          onOpenQuickSwitcher != null) {
        onOpenQuickSwitcher();
        return ExecutionInstruction.haltExecution;
      }

      // ⌘F -> Search in current channel
      if (key == LogicalKeyboardKey.keyF && !shift && !alt && onFocusChannelSearch != null) {
        onFocusChannelSearch();
        return ExecutionInstruction.haltExecution;
      }

      // ⌘/ -> Keyboard shortcuts reference
      if (key == LogicalKeyboardKey.slash && !shift && !alt && onOpenShortcutsModal != null) {
        onOpenShortcutsModal();
        return ExecutionInstruction.haltExecution;
      }

      // ⌘B -> Bold
      if (key == LogicalKeyboardKey.keyB && !shift && !alt) {
        SlackEditorCommands.toggleInlineAttribution(editor, composer, boldAttribution);
        return ExecutionInstruction.haltExecution;
      }

      // ⌘I -> Italic
      if (key == LogicalKeyboardKey.keyI && !shift && !alt) {
        SlackEditorCommands.toggleInlineAttribution(editor, composer, italicsAttribution);
        return ExecutionInstruction.haltExecution;
      }

      // ⌘U -> Underline; ⌘⇧U -> Add link modal
      if (key == LogicalKeyboardKey.keyU && !alt) {
        if (shift) {
          onOpenLinkModal();
        } else {
          SlackEditorCommands.toggleInlineAttribution(editor, composer, underlineAttribution);
        }
        return ExecutionInstruction.haltExecution;
      }

      // ⌘⇧X -> Strikethrough
      if (key == LogicalKeyboardKey.keyX && shift && !alt) {
        SlackEditorCommands.toggleInlineAttribution(editor, composer, strikethroughAttribution);
        return ExecutionInstruction.haltExecution;
      }

      // ⌘⇧C -> Inline code; ⌘⌥⇧C -> Code block
      if (key == LogicalKeyboardKey.keyC && shift) {
        if (alt) {
          SlackEditorCommands.toggleCodeBlock(editor, document, composer);
        } else {
          SlackEditorCommands.toggleInlineAttribution(editor, composer, codeAttribution);
        }
        return ExecutionInstruction.haltExecution;
      }

      // ⌘⇧9 -> Blockquote
      if (key == LogicalKeyboardKey.digit9 && shift && !alt) {
        SlackEditorCommands.toggleBlockquote(editor, document, composer);
        return ExecutionInstruction.haltExecution;
      }

      // ⌘⇧7 -> Ordered list
      if (key == LogicalKeyboardKey.digit7 && shift && !alt) {
        SlackEditorCommands.toggleList(editor, document, composer, type: ListItemType.ordered);
        return ExecutionInstruction.haltExecution;
      }

      // ⌘⇧8 -> Bulleted list
      if (key == LogicalKeyboardKey.digit8 && shift && !alt) {
        SlackEditorCommands.toggleList(editor, document, composer, type: ListItemType.unordered);
        return ExecutionInstruction.haltExecution;
      }

      // ⌘⇧F -> Apply Markdown formatting
      if (key == LogicalKeyboardKey.keyF && shift && !alt) {
        onApplyMarkdownFormatting();
        return ExecutionInstruction.haltExecution;
      }

      // ⌘V -> Smart paste: URL over selection hyperlinks directly; Markdown pipe / TSV table creates Table chip!
      if (key == LogicalKeyboardKey.keyV && !shift && !alt) {
        unawaited(
          _handleSmartPaste(
            editor: editor,
            document: document,
            composer: composer,
            onPastedTable: onPastedTable,
          ),
        );
        return ExecutionInstruction.haltExecution;
      }

      return ExecutionInstruction.continueExecution;
    },
  ];
}

Future<void> _handleSmartPaste({
  required Editor editor,
  required Document document,
  required DocumentComposer composer,
  required ValueChanged<SlackTableData> onPastedTable,
}) async {
  final clipData = await Clipboard.getData(Clipboard.kTextPlain);
  final raw = clipData?.text;
  if (raw == null || raw.isEmpty) {
    return;
  }

  final trimmed = raw.trim();

  // 1. Pasting a URL over selected text hyperlinks the selection directly (`ux_behaviors.md` §1.6)
  final selection = composer.selection;
  if (selection != null &&
      !selection.isCollapsed &&
      RegExp(r"^https?://\S+$").hasMatch(trimmed)) {
    SlackEditorCommands.applyLink(editor, document, composer, url: trimmed);
    return;
  }

  // 2. Pasting a Markdown pipe table or TSV creates a native Slack Table chip (`S13`)
  final parsedTable = tryParseSlackTable(raw);
  if (parsedTable != null) {
    onPastedTable(parsedTable);
    return;
  }

  // 3. Default plain text paste at caret
  editor.execute([InsertPlainTextAtCaretRequest(raw)]);
}
