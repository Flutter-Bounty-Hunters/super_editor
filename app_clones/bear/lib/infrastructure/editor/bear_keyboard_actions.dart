import "package:bear/infrastructure/editor/bear_editor_commands.dart";
import "package:bear/infrastructure/editor/components/bear_table_component.dart";
import "package:bear/infrastructure/editor/document/bear_attributions.dart";
import "package:bear/infrastructure/notes/bear_note.dart";
import "package:flutter/services.dart";
import "package:super_editor/super_editor.dart";

/// Builds Bear 3.0.7's macOS keyboard action list placed **before** [defaultKeyboardActions]
/// so every Bear shortcut executes prior to `sendKeyEventToMacOs`.
List<SuperEditorKeyboardAction> buildBearKeyboardActions({
  required VoidCallback onNewNote,
  required VoidCallback onOpenLinkDialog,
  required ValueChanged<BearPaneMode> onChangePaneMode,
  bool Function(KeyDownEvent event)? onAutocompletePopoverKeyEvent,
  VoidCallback? onToggleFold,
  VoidCallback? onOpenFind,
  VoidCallback? onOpenFindReplace,
  VoidCallback? onToggleTypewriterMode,
}) {
  return [
    // Active :emoji / #tag / [[wikilink]] autocomplete popover intercepts Up / Down / Enter / Tab / Escape
    if (onAutocompletePopoverKeyEvent != null)
      ({required editContext, required keyEvent}) {
        if (keyEvent is KeyDownEvent && onAutocompletePopoverKeyEvent(keyEvent)) {
          return ExecutionInstruction.haltExecution;
        }
        return ExecutionInstruction.continueExecution;
      },

    // Pane focus modes: ^1, ^2, ^3
    ({required editContext, required keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      final kb = HardwareKeyboard.instance;
      if (!kb.isControlPressed || kb.isMetaPressed || kb.isAltPressed || kb.isShiftPressed) {
        return ExecutionInstruction.continueExecution;
      }
      if (keyEvent.logicalKey == LogicalKeyboardKey.digit1) {
        onChangePaneMode(BearPaneMode.editorOnly);
        return ExecutionInstruction.haltExecution;
      }
      if (keyEvent.logicalKey == LogicalKeyboardKey.digit2) {
        onChangePaneMode(BearPaneMode.listAndEditor);
        return ExecutionInstruction.haltExecution;
      }
      if (keyEvent.logicalKey == LogicalKeyboardKey.digit3) {
        onChangePaneMode(BearPaneMode.allThree);
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },

    // Editable Bear table cell navigation & structural shortcuts (Tab / Shift+Tab / ⌃⌘↓/→/⌫/⇧⌫)
    bearTableKeyboardAction,

    // Tab / Shift+Tab list & task indentation (explicitly above sendKeyEventToMacOs)
    tabToIndentListItem,
    shiftTabToUnIndentListItem,
    tabToIndentTask,
    shiftTabToUnIndentTask,

    // All Bear ⌘-based document formatting & power writing shortcuts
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
      final ctrl = kb.isControlPressed;
      final meta = kb.isMetaPressed;
      final editor = editContext.editor;

      // ⌘N -> New Note
      if (key == LogicalKeyboardKey.keyN && !shift && !alt && !ctrl) {
        onNewNote();
        return ExecutionInstruction.haltExecution;
      }

      // ⌘' -> Fold / Unfold current section or parent list item
      if (key == LogicalKeyboardKey.quoteSingle && !shift && !alt && !ctrl && onToggleFold != null) {
        onToggleFold();
        return ExecutionInstruction.haltExecution;
      }

      // ⌘F -> Find in Note; ⌥⌘F -> Find & Replace
      if (key == LogicalKeyboardKey.keyF && !shift && !ctrl) {
        if (alt && onOpenFindReplace != null) {
          onOpenFindReplace();
          return ExecutionInstruction.haltExecution;
        }
        if (!alt && onOpenFind != null) {
          onOpenFind();
          return ExecutionInstruction.haltExecution;
        }
      }

      // ⌃⌘T -> Toggle Typewriter Mode
      if (key == LogicalKeyboardKey.keyT && ctrl && meta && !alt && !shift && onToggleTypewriterMode != null) {
        onToggleTypewriterMode();
        return ExecutionInstruction.haltExecution;
      }

      // ⌘1 – ⌘6 -> Headings 1..6
      if (!shift && !alt && !ctrl) {
        final headingLevel = switch (key) {
          LogicalKeyboardKey.digit1 => 1,
          LogicalKeyboardKey.digit2 => 2,
          LogicalKeyboardKey.digit3 => 3,
          LogicalKeyboardKey.digit4 => 4,
          LogicalKeyboardKey.digit5 => 5,
          LogicalKeyboardKey.digit6 => 6,
          _ => null,
        };
        if (headingLevel != null) {
          BearEditorCommands.setHeadingLevel(editor, headingLevel);
          return ExecutionInstruction.haltExecution;
        }
      }

      // ⌘U -> Bear Red Underline (~text~); ⇧⌘U -> Strikethrough (~~text~~)
      if (key == LogicalKeyboardKey.keyU && !alt && !ctrl) {
        BearEditorCommands.toggleInlineAttribution(
          editor,
          shift ? strikethroughAttribution : bearUnderlineAttribution,
        );
        return ExecutionInstruction.haltExecution;
      }

      // ⇧⌘M -> Highlighter (==text==)
      if (key == LogicalKeyboardKey.keyM && shift && !alt && !ctrl) {
        BearEditorCommands.toggleInlineAttribution(editor, bearHighlightAttribution);
        return ExecutionInstruction.haltExecution;
      }

      // ⌥⌘C -> Inline Code (`code`); ^⌘C -> Code Block (```)
      if (key == LogicalKeyboardKey.keyC && !shift) {
        if (alt && !ctrl) {
          BearEditorCommands.toggleInlineAttribution(editor, codeAttribution);
          return ExecutionInstruction.haltExecution;
        }
        if (ctrl && meta && !alt) {
          BearEditorCommands.toggleCodeBlock(editor);
          return ExecutionInstruction.haltExecution;
        }
      }

      // ⌘L -> Unordered List; ⇧⌘L -> Ordered List
      if (key == LogicalKeyboardKey.keyL && !alt && !ctrl) {
        BearEditorCommands.toggleList(
          editor,
          shift ? ListItemType.ordered : ListItemType.unordered,
        );
        return ExecutionInstruction.haltExecution;
      }

      // ⌥⌘T -> Insert Table; ⌘T -> Todo; ⇧⌘T -> Blockquote
      if (key == LogicalKeyboardKey.keyT && !ctrl) {
        if (alt && !shift) {
          BearEditorCommands.insertTable(editor);
          return ExecutionInstruction.haltExecution;
        }
        if (!alt) {
          if (shift) {
            BearEditorCommands.toggleBlockquote(editor);
          } else {
            BearEditorCommands.toggleTodoBlock(editor);
          }
          return ExecutionInstruction.haltExecution;
        }
      }

      // ⇧⌘E -> Insert Footnote (`[^1]`)
      if (key == LogicalKeyboardKey.keyE && shift && !alt && !ctrl) {
        BearEditorCommands.insertFootnote(editor);
        return ExecutionInstruction.haltExecution;
      }

      // ⇧⌘V -> Insert Sample Image
      if (key == LogicalKeyboardKey.keyV && shift && !alt && !ctrl) {
        BearEditorCommands.insertMedia(
          editor,
          caption: "Grand Canyon National Park",
          artworkKey: "grand_canyon",
        );
        return ExecutionInstruction.haltExecution;
      }

      // ⌘. -> Toggle Todo completion
      if (key == LogicalKeyboardKey.period && !shift && !alt && !ctrl) {
        BearEditorCommands.toggleTaskCompletion(editor);
        return ExecutionInstruction.haltExecution;
      }

      // ⌥⌘S -> Line Separator (---)
      if (key == LogicalKeyboardKey.keyS && alt && !shift && !ctrl) {
        BearEditorCommands.insertHorizontalRule(editor);
        return ExecutionInstruction.haltExecution;
      }

      // ⌘K -> Insert / Edit Link
      if (key == LogicalKeyboardKey.keyK && !shift && !alt && !ctrl) {
        onOpenLinkDialog();
        return ExecutionInstruction.haltExecution;
      }

      return ExecutionInstruction.continueExecution;
    },

    ...defaultKeyboardActions,
  ];
}
