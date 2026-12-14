import "package:example_docs/infrastructure/editor/docs_editor_commands.dart";
import "package:example_docs/infrastructure/editor/document/docs_attributions.dart";
import "package:example_docs/infrastructure/editor/document/docs_nodes.dart";
import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:super_editor/super_editor.dart";

/// Callbacks invoked by Google Docs keyboard shortcuts (`ux_behaviors.md` Section 3).
class DocsShortcutCallbacks {
  const DocsShortcutCallbacks({
    required this.onOpenLinkPopover,
    required this.onAddComment,
    required this.onOpenFind,
    required this.onOpenFindAndReplace,
    required this.onOpenWordCount,
    required this.onOpenToolFinder,
    required this.onToggleNonPrintingChars,
    required this.onInsertFootnote,
    required this.onAdjustIndent,
    required this.onToggleList,
    required this.onToggleChecklist,
    required this.onApplyHeadingLevel,
    required this.onAlign,
    required this.onAdjustFontSize,
    required this.onUndo,
    required this.onRedo,
    required this.isSuggestingMode,
    required this.onSuggestDelete,
    this.isAtMenuOpen,
    this.onAtMenuMoveSelection,
    this.onAtMenuConfirm,
    this.onAtMenuDismiss,
  });

  final VoidCallback onOpenLinkPopover;
  final VoidCallback onAddComment;
  final VoidCallback onOpenFind;
  final VoidCallback onOpenFindAndReplace;
  final VoidCallback onOpenWordCount;
  final VoidCallback onOpenToolFinder;
  final VoidCallback onToggleNonPrintingChars;
  final VoidCallback onInsertFootnote;
  final void Function(bool increase) onAdjustIndent;
  final void Function(ListItemType type) onToggleList;
  final VoidCallback onToggleChecklist;
  final void Function(int level) onApplyHeadingLevel;
  final void Function(TextAlign align) onAlign;
  final void Function(int deltaPt) onAdjustFontSize;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final bool Function() isSuggestingMode;
  final bool Function() onSuggestDelete;
  final bool Function()? isAtMenuOpen;
  final void Function(int delta)? onAtMenuMoveSelection;
  final VoidCallback? onAtMenuConfirm;
  final VoidCallback? onAtMenuDismiss;
}

/// Builds Google Docs desktop keyboard actions to prepend before [defaultKeyboardActions].
List<SuperEditorKeyboardAction> createDocsKeyboardActions(DocsShortcutCallbacks cb) {
  return <SuperEditorKeyboardAction>[
    // Inline `@` Search Menu keyboard navigation (`ArrowDown`, `ArrowUp`, `Enter`, `Escape`)
    ({required editContext, required keyEvent}) {
      if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (cb.isAtMenuOpen?.call() != true) {
        return ExecutionInstruction.continueExecution;
      }
      final key = keyEvent.logicalKey;
      if (key == LogicalKeyboardKey.arrowDown) {
        cb.onAtMenuMoveSelection?.call(1);
        return ExecutionInstruction.haltExecution;
      }
      if (key == LogicalKeyboardKey.arrowUp) {
        cb.onAtMenuMoveSelection?.call(-1);
        return ExecutionInstruction.haltExecution;
      }
      if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
        cb.onAtMenuConfirm?.call();
        return ExecutionInstruction.haltExecution;
      }
      if (key == LogicalKeyboardKey.escape) {
        cb.onAtMenuDismiss?.call();
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },

    // Undo / Redo (Cmd+Z / Cmd+Shift+Z / Ctrl+Z / Ctrl+Y)
    ({required editContext, required keyEvent}) {
      if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (!_isPrimaryModifierPressed()) {
        return ExecutionInstruction.continueExecution;
      }

      final shift = HardwareKeyboard.instance.isShiftPressed;
      if (keyEvent.logicalKey == LogicalKeyboardKey.keyZ) {
        if (shift) {
          cb.onRedo();
        } else {
          cb.onUndo();
        }
        return ExecutionInstruction.haltExecution;
      }
      if (keyEvent.logicalKey == LogicalKeyboardKey.keyY && !shift) {
        cb.onRedo();
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },

    // Suggesting Mode Backspace interception -> marks deletion in green strikethrough (`S05`)
    ({required editContext, required keyEvent}) {
      if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (keyEvent.logicalKey == LogicalKeyboardKey.backspace && cb.isSuggestingMode()) {
        if (cb.onSuggestDelete()) {
          return ExecutionInstruction.haltExecution;
        }
      }
      return ExecutionInstruction.continueExecution;
    },

    // Tool Finder: Option+/ (macOS) or Alt+/ (Win/Linux)
    ({required editContext, required keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (HardwareKeyboard.instance.isAltPressed &&
          !_isPrimaryModifierPressed() &&
          keyEvent.logicalKey == LogicalKeyboardKey.slash) {
        cb.onOpenToolFinder();
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.continueExecution;
    },

    // Primary modifier shortcuts (Cmd on macOS, Ctrl on Win/Linux)
    ({required editContext, required keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (!_isPrimaryModifierPressed()) {
        return ExecutionInstruction.continueExecution;
      }

      final shift = HardwareKeyboard.instance.isShiftPressed;
      final alt = HardwareKeyboard.instance.isAltPressed;
      final key = keyEvent.logicalKey;

      // Cmd+Option+0..6 -> Normal text / Heading 1..6
      if (alt && !shift) {
        final level = switch (key) {
          LogicalKeyboardKey.digit0 => 0,
          LogicalKeyboardKey.digit1 => 1,
          LogicalKeyboardKey.digit2 => 2,
          LogicalKeyboardKey.digit3 => 3,
          LogicalKeyboardKey.digit4 => 4,
          LogicalKeyboardKey.digit5 => 5,
          LogicalKeyboardKey.digit6 => 6,
          _ => null,
        };
        if (level != null) {
          cb.onApplyHeadingLevel(level);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.keyM) {
          cb.onAddComment();
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.keyF) {
          cb.onInsertFootnote();
          return ExecutionInstruction.haltExecution;
        }
      }

      // Cmd+Shift shortcuts
      if (shift && !alt) {
        if (key == LogicalKeyboardKey.keyX) {
          _toggleInline(editContext, strikethroughAttribution);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.keyH) {
          cb.onOpenFindAndReplace();
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.keyC) {
          cb.onOpenWordCount();
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.keyP) {
          cb.onToggleNonPrintingChars();
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.digit7) {
          cb.onToggleList(ListItemType.ordered);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.digit8) {
          cb.onToggleList(ListItemType.unordered);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.digit9) {
          cb.onToggleChecklist();
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.keyL) {
          cb.onAlign(TextAlign.left);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.keyE) {
          cb.onAlign(TextAlign.center);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.keyR) {
          cb.onAlign(TextAlign.right);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.keyJ) {
          cb.onAlign(TextAlign.justify);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.period) {
          cb.onAdjustFontSize(1);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.comma) {
          cb.onAdjustFontSize(-1);
          return ExecutionInstruction.haltExecution;
        }
      }

      // Plain Cmd/Ctrl shortcuts (no Shift, no Alt)
      if (!shift && !alt) {
        if (key == LogicalKeyboardKey.keyK) {
          cb.onOpenLinkPopover();
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.keyF) {
          cb.onOpenFind();
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.backslash) {
          editContext.editor.execute([const ClearDocsFormattingRequest()]);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.bracketRight) {
          cb.onAdjustIndent(true);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.bracketLeft) {
          cb.onAdjustIndent(false);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.period) {
          _toggleInline(editContext, superscriptAttribution);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.comma) {
          _toggleInline(editContext, subscriptAttribution);
          return ExecutionInstruction.haltExecution;
        }
        if (key == LogicalKeyboardKey.enter) {
          editContext.editor.execute([
            InsertDocsBlockNodeRequest(
              node: DocsBreakNode(id: Editor.createNodeId(), kind: DocsBreakKind.page),
            ),
          ]);
          return ExecutionInstruction.haltExecution;
        }
      }

      return ExecutionInstruction.continueExecution;
    },

    // Enter inside DocsCodeBlockNode (inserts newline) & ```[lang] + Enter fence trigger (`S11`)
    ({required editContext, required keyEvent}) {
      if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (keyEvent.logicalKey != LogicalKeyboardKey.enter &&
          keyEvent.logicalKey != LogicalKeyboardKey.numpadEnter) {
        return ExecutionInstruction.continueExecution;
      }
      if (_isPrimaryModifierPressed() || HardwareKeyboard.instance.isAltPressed) {
        return ExecutionInstruction.continueExecution;
      }

      final selection = editContext.composer.selection;
      if (selection == null || !selection.isCollapsed) {
        return ExecutionInstruction.continueExecution;
      }
      final node = editContext.document.getNodeById(selection.extent.nodeId);

      if (node is DocsCodeBlockNode) {
        editContext.editor.execute([const InsertPlainTextAtCaretRequest("\n")]);
        return ExecutionInstruction.haltExecution;
      }

      if (node is ParagraphNode && selection.extent.nodePosition is TextNodePosition) {
        final offset = (selection.extent.nodePosition as TextNodePosition).offset;
        final text = node.text.toPlainText();
        if (offset == text.length) {
          final match = RegExp(r"^```([a-zA-Z0-9+#/]*)$").firstMatch(text);
          if (match != null) {
            final rawLang = match.group(1) ?? "";
            final matchedLang = rawLang.isEmpty
                ? "Unset"
                : DocsCodeBlockNode.supportedLanguages.firstWhere(
                    (l) => l.toLowerCase() == rawLang.toLowerCase(),
                    orElse: () => "Unset",
                  );
            final codeId = Editor.createNodeId();
            final trailingId = Editor.createNodeId();
            editContext.editor.execute([
              ReplaceNodeRequest(
                existingNodeId: node.id,
                newNode: DocsCodeBlockNode(id: codeId, text: AttributedText(), language: matchedLang),
              ),
              InsertNodeAfterNodeRequest(
                existingNodeId: codeId,
                newNode: ParagraphNode(id: trailingId, text: AttributedText()),
              ),
              ChangeSelectionRequest(
                DocumentSelection.collapsed(
                  position: DocumentPosition(nodeId: codeId, nodePosition: const TextNodePosition(offset: 0)),
                ),
                SelectionChangeType.placeCaret,
                SelectionReason.userInteraction,
              ),
            ]);
            return ExecutionInstruction.haltExecution;
          }
        }
      }

      return ExecutionInstruction.continueExecution;
    },

    // Tab / Shift+Tab inside tasks or code blocks
    ({required editContext, required keyEvent}) {
      if (keyEvent is! KeyDownEvent) {
        return ExecutionInstruction.continueExecution;
      }
      if (keyEvent.logicalKey != LogicalKeyboardKey.tab) {
        return ExecutionInstruction.continueExecution;
      }
      if (_isPrimaryModifierPressed() || HardwareKeyboard.instance.isAltPressed) {
        return ExecutionInstruction.continueExecution;
      }

      final selection = editContext.composer.selection;
      if (selection == null) {
        return ExecutionInstruction.continueExecution;
      }
      final node = editContext.document.getNodeById(selection.extent.nodeId);

      if (node is TaskNode) {
        final shift = HardwareKeyboard.instance.isShiftPressed;
        final currentIndent = (node.metadata[DocsNodeMetadata.leftIndentPx] as num?)?.toDouble() ?? 0.0;
        final nextIndent = shift ? (currentIndent - 36.0).clamp(0.0, 216.0) : (currentIndent + 36.0).clamp(0.0, 216.0);
        editContext.editor.execute([
          UpdateParagraphMetadataRequest(
            nodeId: node.id,
            updates: {DocsNodeMetadata.leftIndentPx: nextIndent},
          ),
        ]);
        return ExecutionInstruction.haltExecution;
      }

      if (node is DocsCodeBlockNode) {
        editContext.editor.execute([const InsertPlainTextAtCaretRequest("  ")]);
        return ExecutionInstruction.haltExecution;
      }

      return ExecutionInstruction.continueExecution;
    },
  ];
}

void _toggleInline(SuperEditorContext ctx, Attribution attribution) {
  final selection = ctx.composer.selection;
  if (selection == null) {
    return;
  }
  if (selection.isCollapsed) {
    ctx.composer.preferences.toggleStyle(attribution);
  } else {
    ctx.editor.execute([
      ToggleTextAttributionsRequest(documentRange: selection, attributions: {attribution}),
    ]);
  }
}

bool _isPrimaryModifierPressed() {
  final isApple = defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.iOS;
  return isApple ? HardwareKeyboard.instance.isMetaPressed : HardwareKeyboard.instance.isControlPressed;
}
