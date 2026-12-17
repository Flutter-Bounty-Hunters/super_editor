import "package:flutter/services.dart";
import "package:ios_messenger/editor/messages_attributions.dart";
import "package:ios_messenger/theme/messages_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Builds the [Stylesheet] for Apple Messages' `SuperEditor` composer and inline message editor.
Stylesheet buildMessagesEditorStylesheet(
  MessagesPalette palette, {
  bool isInlineEdit = false,
  Color? overrideTextColor,
  String? fontFamily,
  bool hideAnimatedEffectGlyphs = false,
}) {
  final textColor = overrideTextColor ?? palette.primaryText;

  return Stylesheet(
    inlineTextStyler: (Set<Attribution> attributions, TextStyle baseStyle) {
      return messagesInlineTextStyler(
        attributions: attributions,
        baseStyle: baseStyle,
        palette: palette,
        isComposer: true,
        hideAnimatedEffectGlyphs: hideAnimatedEffectGlyphs,
      );
    },
    rules: [
      StyleRule(
        BlockSelector.all,
        (doc, docNode) => {
          Styles.maxWidth: double.infinity,
          Styles.padding: const CascadingPadding.all(0),
          Styles.textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: MessagesTypography.bodySize,
            height: MessagesTypography.bodyLineHeight,
            color: textColor,
            fontFamilyFallback: MessagesTypography.fontFallback,
          ),
        },
      ),
    ],
  );
}

/// Applies Apple Messages inline attributions (Bold, Italic, Underline, Strikethrough,
/// `@mention`, data detectors, and visual styling cues for Text Effects) to [baseStyle].
TextStyle messagesInlineTextStyler({
  required Set<Attribution> attributions,
  required TextStyle baseStyle,
  required MessagesPalette palette,
  bool isComposer = false,
  bool isOnDarkBubble = false,
  bool hideAnimatedEffectGlyphs = false,
}) {
  var style = baseStyle;
  final decorations = <TextDecoration>[];
  var hasAnimatedEffect = false;

  for (final attribution in attributions) {
    if (attribution == boldAttribution) {
      style = style.copyWith(fontWeight: FontWeight.w700);
    } else if (attribution == italicsAttribution) {
      style = style.copyWith(fontStyle: FontStyle.italic);
    } else if (attribution == underlineAttribution) {
      decorations.add(TextDecoration.underline);
    } else if (attribution == strikethroughAttribution) {
      decorations.add(TextDecoration.lineThrough);
    } else if (attribution is MessagesMentionAttribution) {
      style = style.copyWith(
        fontWeight: FontWeight.w700,
        color: isComposer
            ? palette.actionLinkBlue
            : (isOnDarkBubble ? Colors.white : style.color),
      );
    } else if (attribution is MessagesDataDetectorAttribution) {
      decorations.add(TextDecoration.underline);
    } else if (attribution is MessagesTextEffectAttribution) {
      hasAnimatedEffect = true;
      // In real iOS 18/26 Messages, all 8 Text Effects (including Big and Small)
      // rest at normal body size and animate dynamically rather than permanently
      // altering static font size.
    }
  }

  if (decorations.isNotEmpty) {
    style = style.copyWith(
      decoration: TextDecoration.combine(decorations),
      decorationColor: style.color,
    );
  }

  if (hideAnimatedEffectGlyphs && hasAnimatedEffect) {
    style = style.copyWith(
      color: Colors.transparent,
      decorationColor: Colors.transparent,
    );
  }

  return style;
}

/// Applies or toggles a mutually-exclusive [MessagesTextEffect] on the active selection,
/// the word under the collapsed caret, or composer typing preferences (`S04`).
void applyMessagesTextEffect({
  required Editor editor,
  required MutableDocumentComposer composer,
  required MessagesTextEffect effect,
}) {
  final targetAttr = MessagesTextEffectAttribution(effect);
  final selection = composer.selection;

  if (selection == null) {
    _toggleComposerEffectPreference(composer, targetAttr);
    return;
  }

  if (!selection.isCollapsed) {
    final doc = editor.document;
    final hasEffect = _selectionHasAttribution(doc, selection, targetAttr);

    // Always clear any conflicting Text Effect on the selected range first.
    editor.execute([
      RemoveTextAttributionsRequest(
        documentRange: selection,
        attributions: Set<Attribution>.from(allMessagesTextEffectAttributions),
      ),
      if (!hasEffect)
        AddTextAttributionsRequest(
          documentRange: selection,
          attributions: {targetAttr},
        ),
    ]);
    return;
  }

  // Collapsed caret: if inside a non-whitespace word, apply to that word (just like iOS Messages);
  // otherwise toggle composer typing preferences so upcoming characters inherit the effect.
  final node = editor.document.getNodeById(selection.extent.nodeId);
  if (node is TextNode && selection.extent.nodePosition is TextNodePosition) {
    final offset = (selection.extent.nodePosition as TextNodePosition).offset;
    final wordRange = _findWordRangeAroundOffset(node.text.toPlainText(), offset);
    if (wordRange != null) {
      final docRange = DocumentRange(
        start: DocumentPosition(
          nodeId: node.id,
          nodePosition: TextNodePosition(offset: wordRange.start),
        ),
        end: DocumentPosition(
          nodeId: node.id,
          nodePosition: TextNodePosition(offset: wordRange.end),
        ),
      );
      final hasEffect = _selectionHasAttribution(editor.document, docRange, targetAttr);
      editor.execute([
        RemoveTextAttributionsRequest(
          documentRange: docRange,
          attributions: Set<Attribution>.from(allMessagesTextEffectAttributions),
        ),
        if (!hasEffect)
          AddTextAttributionsRequest(
            documentRange: docRange,
            attributions: {targetAttr},
          ),
      ]);
      composer.preferences.removeStyles(Set<Attribution>.from(allMessagesTextEffectAttributions));
      if (!hasEffect) {
        composer.preferences.addStyle(targetAttr);
      }
      return;
    }
  }

  _toggleComposerEffectPreference(composer, targetAttr);
}

void _toggleComposerEffectPreference(
  MutableDocumentComposer composer,
  MessagesTextEffectAttribution targetAttr,
) {
  final alreadyActive = composer.preferences.currentAttributions.contains(targetAttr);
  composer.preferences.removeStyles(Set<Attribution>.from(allMessagesTextEffectAttributions));
  if (!alreadyActive) {
    composer.preferences.addStyle(targetAttr);
  }
}

/// Toggles an inline style (`boldAttribution`, `italicsAttribution`, `underlineAttribution`,
/// or `strikethroughAttribution`) on the current selection or composer preferences (`S04`).
void toggleMessagesInlineStyle({
  required Editor editor,
  required DocumentComposer composer,
  required Attribution attribution,
}) {
  final selection = composer.selection;
  if (selection == null || selection.isCollapsed) {
    composer.preferences.toggleStyle(attribution);
    return;
  }

  editor.execute([
    ToggleTextAttributionsRequest(
      documentRange: selection,
      attributions: {attribution},
    ),
  ]);
}

/// Inspects active attributions at the composer selection or caret for highlighting
/// the `B`, `I`, `U`, `S` and 8 Text Effects buttons (`S04`).
Set<Attribution> inspectActiveComposerAttributions({
  required Document document,
  required DocumentComposer composer,
}) {
  final selection = composer.selection;
  if (selection == null) {
    return Set<Attribution>.from(composer.preferences.currentAttributions);
  }

  if (selection.isCollapsed) {
    // SuperEditor's UpdateComposerTextStylesReaction keeps composer.preferences
    // synchronized with inline styles (B/I/U/S) on caret movement while still
    // letting users toggle a style OFF at the end of a styled span.
    final active = Set<Attribution>.from(composer.preferences.currentAttributions);
    final hasEffectPref = active.any((a) => a is MessagesTextEffectAttribution);
    if (!hasEffectPref) {
      final node = document.getNodeById(selection.extent.nodeId);
      if (node is TextNode && selection.extent.nodePosition is TextNodePosition) {
        final offset = (selection.extent.nodePosition as TextNodePosition).offset;
        final wordRange = _findWordRangeAroundOffset(node.text.toPlainText(), offset);
        if (wordRange != null && wordRange.start < node.text.length) {
          for (final attr in node.text.getAllAttributionsAt(wordRange.start)) {
            if (attr is MessagesTextEffectAttribution) {
              active.add(attr);
            }
          }
        }
      }
    }
    return active;
  }

  final active = <Attribution>{};
  for (final attr in <Attribution>[
    boldAttribution,
    italicsAttribution,
    underlineAttribution,
    strikethroughAttribution,
    ...allMessagesTextEffectAttributions,
  ]) {
    if (_selectionHasAttribution(document, selection, attr)) {
      active.add(attr);
    }
  }
  return active;
}

bool _selectionHasAttribution(
  Document document,
  DocumentRange range,
  Attribution attribution,
) {
  final normalized = range.normalize(document);
  final node = document.getNodeById(normalized.start.nodeId);
  if (node is! TextNode) {
    return false;
  }
  final startPos = normalized.start.nodePosition;
  final endPos = normalized.end.nodePosition;
  if (startPos is! TextNodePosition || endPos is! TextNodePosition) {
    return false;
  }
  final start = startPos.offset;
  final end = normalized.start.nodeId == normalized.end.nodeId
      ? endPos.offset
      : node.text.length;
  if (end <= start) {
    return false;
  }
  for (var i = start; i < end; i++) {
    if (!node.text.hasAttributionAt(i, attribution: attribution)) {
      return false;
    }
  }
  return true;
}

({int start, int end})? _findWordRangeAroundOffset(String text, int offset) {
  if (text.isEmpty) {
    return null;
  }
  var probe = offset;
  if (probe == text.length || (probe < text.length && _isWhitespace(text.codeUnitAt(probe)))) {
    if (probe > 0 && !_isWhitespace(text.codeUnitAt(probe - 1))) {
      probe -= 1;
    } else {
      return null;
    }
  }
  if (_isWhitespace(text.codeUnitAt(probe))) {
    return null;
  }
  var start = probe;
  while (start > 0 && !_isWhitespace(text.codeUnitAt(start - 1))) {
    start--;
  }
  int end = probe + 1;
  while (end < text.length && !_isWhitespace(text.codeUnitAt(end))) {
    end++;
  }
  return (start: start, end: end);
}

bool _isWhitespace(int codeUnit) =>
    codeUnit == 32 || codeUnit == 10 || codeUnit == 9 || codeUnit == 13;

/// Active `@mention` query discovered immediately before the collapsed caret.
@immutable
class ActiveMentionQuery {
  const ActiveMentionQuery({
    required this.nodeId,
    required this.atOffset,
    required this.caretOffset,
    required this.query,
  });

  final String nodeId;
  final int atOffset;
  final int caretOffset;
  final String query;
}

/// Detects if the caret is currently typing an `@mention` token in a group conversation (`S07`).
ActiveMentionQuery? detectActiveMentionQuery({
  required Document document,
  required DocumentComposer composer,
}) {
  final selection = composer.selection;
  if (selection == null || !selection.isCollapsed) {
    return null;
  }
  final node = document.getNodeById(selection.extent.nodeId);
  if (node is! TextNode || selection.extent.nodePosition is! TextNodePosition) {
    return null;
  }
  final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;
  final plain = node.text.toPlainText();
  if (caretOffset == 0 || caretOffset > plain.length) {
    return null;
  }

  int idx = caretOffset - 1;
  while (idx >= 0 && !_isWhitespace(plain.codeUnitAt(idx))) {
    if (plain[idx] == "@") {
      // Ensure `@` is either at start of line or preceded by whitespace.
      if (idx == 0 || _isWhitespace(plain.codeUnitAt(idx - 1))) {
        final query = plain.substring(idx + 1, caretOffset);
        return ActiveMentionQuery(
          nodeId: node.id,
          atOffset: idx,
          caretOffset: caretOffset,
          query: query,
        );
      }
      return null;
    }
    idx--;
  }
  return null;
}

/// Replaces [query] in the `SuperEditor` document with an attributed mention span (`S07`).
void insertMessagesMention({
  required Editor editor,
  DocumentComposer? composer,
  required ActiveMentionQuery query,
  required String participantId,
  required String displayName,
}) {
  final deleteRange = DocumentSelection(
    base: DocumentPosition(
      nodeId: query.nodeId,
      nodePosition: TextNodePosition(offset: query.atOffset),
    ),
    extent: DocumentPosition(
      nodeId: query.nodeId,
      nodePosition: TextNodePosition(offset: query.caretOffset),
    ),
  );

  final mentionAttribution = MessagesMentionAttribution(
    participantId: participantId,
    displayName: displayName,
  );
  // Append an explicit unattributed trailing space so `UpdateComposerTextStylesReaction`
  // clears the mention attribution and subsequent typed characters stay plain text.
  final mentionWithSpace = AttributedText(
    "$displayName ",
    AttributedSpans(
      attributions: [
        SpanMarker(
          attribution: mentionAttribution,
          offset: 0,
          markerType: SpanMarkerType.start,
        ),
        SpanMarker(
          attribution: mentionAttribution,
          offset: displayName.length - 1,
          markerType: SpanMarkerType.end,
        ),
      ],
    ),
  );

  final insertPosition = DocumentPosition(
    nodeId: query.nodeId,
    nodePosition: TextNodePosition(offset: query.atOffset),
  );

  final afterSpacePosition = DocumentPosition(
    nodeId: query.nodeId,
    nodePosition: TextNodePosition(offset: query.atOffset + displayName.length + 1),
  );

  editor.execute([
    ChangeSelectionRequest(
      deleteRange,
      SelectionChangeType.expandSelection,
      SelectionReason.userInteraction,
    ),
    DeleteContentRequest(documentRange: deleteRange),
    ChangeSelectionRequest(
      DocumentSelection.collapsed(position: insertPosition),
      SelectionChangeType.collapseSelection,
      SelectionReason.userInteraction,
    ),
    InsertAttributedTextRequest(insertPosition, mentionWithSpace),
    ChangeSelectionRequest(
      DocumentSelection.collapsed(position: afterSpacePosition),
      SelectionChangeType.placeCaret,
      SelectionReason.userInteraction,
    ),
  ]);

  if (composer != null) {
    final mentionPrefs = composer.preferences.currentAttributions
        .whereType<MessagesMentionAttribution>()
        .toSet();
    if (mentionPrefs.isNotEmpty) {
      composer.preferences.removeStyles(mentionPrefs);
    }
  }
}

/// Hardware keyboard actions for Apple Messages (`Enter` sends, `Shift+Enter` inserts newline,
/// `Cmd+B/I/U/Shift+X` toggle rich text styles, `Escape` dismisses active sheet).
List<SuperEditorKeyboardAction> buildMessagesKeyboardActions({
  required VoidCallback onSubmit,
  required VoidCallback onEscape,
  required bool allowRichFormatting,
}) {
  return [
    ({required SuperEditorContext editContext, required KeyEvent keyEvent}) {
      if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
        return ExecutionInstruction.continueExecution;
      }

      if (keyEvent.logicalKey == LogicalKeyboardKey.escape) {
        onEscape();
        return ExecutionInstruction.haltExecution;
      }

      if (keyEvent.logicalKey == LogicalKeyboardKey.enter ||
          keyEvent.logicalKey == LogicalKeyboardKey.numpadEnter) {
        final isShift = HardwareKeyboard.instance.isShiftPressed ||
            HardwareKeyboard.instance.isAltPressed;
        if (!isShift) {
          onSubmit();
          return ExecutionInstruction.haltExecution;
        }
      }

      if (allowRichFormatting) {
        final isMeta = HardwareKeyboard.instance.isMetaPressed ||
            HardwareKeyboard.instance.isControlPressed;
        if (isMeta) {
          if (keyEvent.logicalKey == LogicalKeyboardKey.keyB) {
            toggleMessagesInlineStyle(
              editor: editContext.editor,
              composer: editContext.composer,
              attribution: boldAttribution,
            );
            return ExecutionInstruction.haltExecution;
          }
          if (keyEvent.logicalKey == LogicalKeyboardKey.keyI) {
            toggleMessagesInlineStyle(
              editor: editContext.editor,
              composer: editContext.composer,
              attribution: italicsAttribution,
            );
            return ExecutionInstruction.haltExecution;
          }
          if (keyEvent.logicalKey == LogicalKeyboardKey.keyU) {
            toggleMessagesInlineStyle(
              editor: editContext.editor,
              composer: editContext.composer,
              attribution: underlineAttribution,
            );
            return ExecutionInstruction.haltExecution;
          }
          if (keyEvent.logicalKey == LogicalKeyboardKey.keyX &&
              HardwareKeyboard.instance.isShiftPressed) {
            toggleMessagesInlineStyle(
              editor: editContext.editor,
              composer: editContext.composer,
              attribution: strikethroughAttribution,
            );
            return ExecutionInstruction.haltExecution;
          }
        }
      }

      return ExecutionInstruction.continueExecution;
    },
    ...defaultKeyboardActions,
  ];
}
