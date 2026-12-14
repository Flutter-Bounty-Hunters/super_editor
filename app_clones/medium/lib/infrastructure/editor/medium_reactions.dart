import "package:medium/infrastructure/editor/document/medium_attributions.dart";
import "package:medium/infrastructure/editor/document/medium_nodes.dart";
import "package:super_editor/super_editor.dart";

/// Guards an [EditReaction] so WYSIWYG prose shortcuts never fire inside a code block.
class MediumIgnoreInCodeBlockReaction extends EditReaction {
  const MediumIgnoreInCodeBlockReaction(this.inner);

  final EditReaction inner;

  bool _isCodeBlock(Document document, String nodeId) {
    final node = document.getNodeById(nodeId);
    return node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == mediumCodeBlockAttribution;
  }

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection != null && _isCodeBlock(document, selection.extent.nodeId)) {
      return;
    }

    for (final event in changeList) {
      if (event is! DocumentEdit || event.change is! NodeDocumentChange) {
        continue;
      }
      if (_isCodeBlock(document, (event.change as NodeDocumentChange).nodeId)) {
        return;
      }
    }

    inner.react(editorContext, requestDispatcher, changeList);
  }
}

/// Converts `* ` or `- ` at the start of a paragraph into a single-level unordered list,
/// and `1. ` into a single-level ordered list (`ux_behaviors.md` §1.5 & §2).
class MediumListConversionReaction extends EditReaction {
  const MediumListConversionReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    if (!_hasTextInsertion(changeList)) {
      return;
    }
    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return;
    }

    final node = document.getNodeById(selection.extent.nodeId);
    if (node is! ParagraphNode || node.getMetadataValue(NodeMetadata.blockType) != paragraphAttribution) {
      return;
    }

    final plain = node.text.toPlainText();
    final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;

    ListItemType? targetType;
    var prefixLength = 0;

    if ((plain.startsWith("* ") || plain.startsWith("- ")) && caretOffset == 2) {
      targetType = ListItemType.unordered;
      prefixLength = 2;
    } else if (plain.startsWith("1. ") && caretOffset == 3) {
      targetType = ListItemType.ordered;
      prefixLength = 3;
    }

    if (targetType == null) {
      return;
    }

    final remaining = node.text.copyText(prefixLength);
    requestDispatcher.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ListItemNode(
          id: node.id,
          itemType: targetType,
          text: remaining,
        ),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: node.id,
            nodePosition: const TextNodePosition(offset: 0),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }
}

/// Converts typing triple backticks (```` ``` ````) at the start of an empty paragraph
/// into a Medium syntax-highlighted code block (`S09`, `C02`, Help Center `35756844492439`).
class MediumCodeBlockTriggerReaction extends EditReaction {
  const MediumCodeBlockTriggerReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    if (!_hasTextInsertion(changeList)) {
      return;
    }
    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return;
    }

    final node = document.getNodeById(selection.extent.nodeId);
    if (node is! ParagraphNode || node.getMetadataValue(NodeMetadata.blockType) != paragraphAttribution) {
      return;
    }

    final plain = node.text.toPlainText();
    final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;
    if (plain != "```" || caretOffset != 3) {
      return;
    }

    requestDispatcher.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(
          id: node.id,
          text: AttributedText(),
          metadata: const {
            NodeMetadata.blockType: mediumCodeBlockAttribution,
            MediumMetadataKeys.codeLanguage: MediumCodeLanguages.autoValue,
          },
        ),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: node.id,
            nodePosition: const TextNodePosition(offset: 0),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }
}

/// Converts backtick-delimited inline code (`` `let` ``) when the opening backtick
/// follows whitespace or line-start (`ux_behaviors.md` §2, `C02`).
class MediumInlineCodeReaction extends EditReaction {
  static final _inlineCodePattern = RegExp(r"(^|\s)`([^`\n]+)`$");

  const MediumInlineCodeReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    if (!_hasTextInsertion(changeList)) {
      return;
    }
    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return;
    }

    final node = document.getNodeById(selection.extent.nodeId);
    if (node is! TextNode) {
      return;
    }

    final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;
    final prefix = node.text.toPlainText().substring(0, caretOffset);
    final match = _inlineCodePattern.firstMatch(prefix);
    if (match == null) {
      return;
    }

    final leadingSpace = match.group(1)!;
    final codeContent = match.group(2)!;
    final openBacktickIndex = match.start + leadingSpace.length;
    final closeBacktickIndex = caretOffset - 1;

    requestDispatcher.execute([
      // Delete closing backtick first so indices stay valid.
      DeleteContentRequest(
        documentRange: DocumentSelection(
          base: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: closeBacktickIndex)),
          extent: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: closeBacktickIndex + 1)),
        ),
      ),
      // Delete opening backtick.
      DeleteContentRequest(
        documentRange: DocumentSelection(
          base: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: openBacktickIndex)),
          extent: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: openBacktickIndex + 1)),
        ),
      ),
      // Attribute the enclosed code text.
      AddTextAttributionsRequest(
        documentRange: DocumentSelection(
          base: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: openBacktickIndex)),
          extent: DocumentPosition(
            nodeId: node.id,
            nodePosition: TextNodePosition(offset: openBacktickIndex + codeContent.length),
          ),
        ),
        attributions: {codeAttribution},
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: node.id,
            nodePosition: TextNodePosition(offset: openBacktickIndex + codeContent.length),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
    composer.preferences.removeStyle(codeAttribution);
  }
}

/// Immediately converts typing two hyphens (`--`) into an editorial em-dash (`—`) (`ux_behaviors.md` §1.6).
class MediumEmDashReaction extends EditReaction {
  const MediumEmDashReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    if (!_hasTextInsertion(changeList)) {
      return;
    }
    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return;
    }

    final node = document.getNodeById(selection.extent.nodeId);
    if (node is! TextNode) {
      return;
    }
    final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;
    if (caretOffset < 2) {
      return;
    }

    final plain = node.text.toPlainText();
    if (plain.substring(caretOffset - 2, caretOffset) != "--") {
      return;
    }

    final replaceStart = caretOffset - 2;
    requestDispatcher.execute([
      DeleteContentRequest(
        documentRange: DocumentSelection(
          base: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: replaceStart)),
          extent: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: caretOffset)),
        ),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: replaceStart)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
      const InsertPlainTextAtCaretRequest("—"),
    ]);
  }
}

/// Immediately converts `^` followed by a digit (`6^7`, `word^5`) into Medium's numeric superscript (`6⁷`, `word⁵`),
/// and continues converting subsequent digits while directly following a superscript digit (`ux_behaviors.md` §1.6).
class MediumNumericSuperscriptReaction extends EditReaction {
  static const _superscriptDigits = <String, String>{
    "0": "⁰",
    "1": "¹",
    "2": "²",
    "3": "³",
    "4": "⁴",
    "5": "⁵",
    "6": "⁶",
    "7": "⁷",
    "8": "⁸",
    "9": "⁹",
  };
  static const _superscriptChars = "⁰¹²³⁴⁵⁶⁷⁸⁹";

  const MediumNumericSuperscriptReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    if (!_hasTextInsertion(changeList)) {
      return;
    }
    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return;
    }

    final node = document.getNodeById(selection.extent.nodeId);
    if (node is! TextNode) {
      return;
    }
    final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;
    if (caretOffset < 2) {
      return;
    }

    final plain = node.text.toPlainText();
    final lastChar = plain.substring(caretOffset - 1, caretOffset);
    final superscriptDigit = _superscriptDigits[lastChar];
    if (superscriptDigit == null) {
      return;
    }

    final prevChar = plain.substring(caretOffset - 2, caretOffset - 1);
    if (prevChar == "^") {
      final replaceStart = caretOffset - 2;
      requestDispatcher.execute([
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: replaceStart)),
            extent: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: caretOffset)),
          ),
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: replaceStart)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
        InsertPlainTextAtCaretRequest(superscriptDigit),
      ]);
      return;
    }

    if (_superscriptChars.contains(prevChar)) {
      final replaceStart = caretOffset - 1;
      requestDispatcher.execute([
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: replaceStart)),
            extent: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: caretOffset)),
          ),
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: replaceStart)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
        InsertPlainTextAtCaretRequest(superscriptDigit),
      ]);
    }
  }
}

bool _hasTextInsertion(List<EditEvent> changeList) {
  return changeList.any((e) => e is DocumentEdit && e.change is TextInsertionEvent);
}
