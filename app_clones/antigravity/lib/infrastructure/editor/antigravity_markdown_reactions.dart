import "package:antigravity/infrastructure/editor/antigravity_attributions.dart";
import "package:super_editor/super_editor.dart";

/// Live Markdown edit reactions for Antigravity's `SuperEditor` Artifact Viewer/Editor:
/// - Inline syntax: `**bold**`, `*italic*`, `` `code` ``, `~~strike~~`
/// - Callout alerts: `> [!NOTE] `, `> [!TIP] `, `> [!IMPORTANT] `, `> [!WARNING] `
/// - Fenced code blocks: ```` ```lang ```` + `Enter`
/// - Task checklist items: `- [ ] ` / `- [x] `
final List<EditReaction> antigravityArtifactMarkdownReactions = List.unmodifiable([
  const AntigravityInlineMarkdownReaction(),
  const AntigravityCalloutConversionReaction(),
  const AntigravityFencedCodeBlockReaction(),
  const AntigravityTaskConversionReaction(),
]);

/// Converts inline Markdown delimiters (`**bold**`, `*italic*`, `` `code` ``, `~~strike~~`)
/// into styled `SuperEditor` attributions as soon as the closing delimiter is typed, and clears
/// the attribution from composer preferences so subsequent typing cleanly exits the styled span.
class AntigravityInlineMarkdownReaction extends EditReaction {
  static final _boldPattern = RegExp(r"\*\*([^*\n]+)\*\*$");
  static final _codePattern = RegExp(r"`([^`\n]+)`$");
  static final _strikePattern = RegExp(r"~~([^~\n]+)~~$");
  static final _italicPattern = RegExp(r"(?<!\*)\*([^*\n]+)\*$");

  const AntigravityInlineMarkdownReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    TextInsertionEvent? lastInsert;
    for (final event in changeList.reversed) {
      if (event is! DocumentEdit || event.change is! TextInsertionEvent) {
        continue;
      }
      lastInsert = event.change as TextInsertionEvent;
      break;
    }
    if (lastInsert == null) {
      return;
    }

    final inserted = lastInsert.text.toPlainText();
    if (inserted != "*" && inserted != "`" && inserted != "~") {
      return;
    }

    final document = editorContext.document;
    final node = document.getNodeById(lastInsert.nodeId);
    if (node is! TextNode) {
      return;
    }
    if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
      return;
    }

    final caretOffset = lastInsert.offset + lastInsert.text.length;
    final plain = node.text.toPlainText();
    if (caretOffset > plain.length) {
      return;
    }

    final prefix = plain.substring(0, caretOffset);

    RegExpMatch? match;
    Attribution? attribution;
    var delimiterLen = 0;

    if (inserted == "*") {
      match = _boldPattern.firstMatch(prefix);
      if (match != null) {
        attribution = boldAttribution;
        delimiterLen = 2;
      } else {
        match = _italicPattern.firstMatch(prefix);
        if (match != null) {
          attribution = italicsAttribution;
          delimiterLen = 1;
        }
      }
    } else if (inserted == "`") {
      match = _codePattern.firstMatch(prefix);
      if (match != null) {
        attribution = codeAttribution;
        delimiterLen = 1;
      }
    } else if (inserted == "~") {
      match = _strikePattern.firstMatch(prefix);
      if (match != null) {
        attribution = strikethroughAttribution;
        delimiterLen = 2;
      }
    }

    if (match == null || attribution == null) {
      return;
    }

    final matchStart = match.start;
    final matchEnd = match.end;
    final innerStart = matchStart + delimiterLen;
    final innerEnd = matchEnd - delimiterLen;
    if (innerEnd <= innerStart) {
      return;
    }

    // Delete closing delimiter first, then opening delimiter, then apply attribution to inner text.
    final contentLen = innerEnd - innerStart;
    final attributedEnd = matchStart + contentLen;

    requestDispatcher.execute([
      DeleteContentRequest(
        documentRange: DocumentRange(
          start: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: innerEnd)),
          end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: matchEnd)),
        ),
      ),
      DeleteContentRequest(
        documentRange: DocumentRange(
          start: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: matchStart)),
          end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: innerStart)),
        ),
      ),
      AddTextAttributionsRequest(
        documentRange: DocumentRange(
          start: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: matchStart)),
          end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: attributedEnd)),
        ),
        attributions: {attribution},
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: node.id,
            nodePosition: TextNodePosition(offset: attributedEnd),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
      RemoveComposerPreferenceStylesRequest({attribution}),
    ]);
  }
}

/// Converts a blockquote paragraph whose text is `[!NOTE] `, `[!TIP] `, `[!IMPORTANT] `,
/// `[!WARNING] `, or `[!CAUTION] ` into a styled GitHub-style Callout Alert block (`S14`).
class AntigravityCalloutConversionReaction extends EditReaction {
  static final _calloutInBlockquotePattern = RegExp(
    r"^\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]\s$",
    caseSensitive: false,
  );
  static final _calloutDirectPattern = RegExp(
    r"^>\s*\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]\s$",
    caseSensitive: false,
  );

  const AntigravityCalloutConversionReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    TextInsertionEvent? lastInsert;
    for (final event in changeList.reversed) {
      if (event is! DocumentEdit || event.change is! TextInsertionEvent) {
        continue;
      }
      lastInsert = event.change as TextInsertionEvent;
      break;
    }
    if (lastInsert == null || lastInsert.text.toPlainText() != " ") {
      return;
    }

    final node = editorContext.document.getNodeById(lastInsert.nodeId);
    if (node is! ParagraphNode) {
      return;
    }
    final plain = node.text.toPlainText();
    final blockType = node.getMetadataValue(NodeMetadata.blockType);

    final match = blockType == blockquoteAttribution
        ? _calloutInBlockquotePattern.firstMatch(plain)
        : _calloutDirectPattern.firstMatch(plain);
    if (match == null) {
      return;
    }

    final kind = match.group(1)!.toUpperCase();
    requestDispatcher.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(
          id: node.id,
          text: AttributedText(),
          metadata: {
            NodeMetadata.blockType: calloutBlockAttribution,
            AntigravityNodeMetadata.calloutKind: kind,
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
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// Converts a fenced code prefix line (e.g. ```` ```js ````, ```` ```diff ````, ```` ``` ````)
/// into a styled Antigravity fenced code block when the user presses `Enter`.
class AntigravityFencedCodeBlockReaction extends EditReaction {
  static final _fencePattern = RegExp(r"^```([a-zA-Z0-9_+-]*)$");

  const AntigravityFencedCodeBlockReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    NodeInsertedEvent? inserted;
    for (final event in changeList.reversed) {
      if (event is! DocumentEdit || event.change is! NodeInsertedEvent) {
        continue;
      }
      inserted = event.change as NodeInsertedEvent;
      break;
    }
    if (inserted == null) {
      return;
    }

    final document = editorContext.document;
    final newNode = document.getNodeById(inserted.nodeId);
    if (newNode is! ParagraphNode || newNode.text.isNotEmpty) {
      return;
    }

    final prevNode = document.getNodeBeforeById(newNode.id);
    if (prevNode is! ParagraphNode) {
      return;
    }
    if (prevNode.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
      return;
    }

    final match = _fencePattern.firstMatch(prevNode.text.toPlainText().trim());
    if (match == null) {
      return;
    }

    final lang = (match.group(1) ?? "").trim();
    requestDispatcher.execute([
      DeleteNodeRequest(nodeId: newNode.id),
      ReplaceNodeRequest(
        existingNodeId: prevNode.id,
        newNode: ParagraphNode(
          id: prevNode.id,
          text: AttributedText(),
          metadata: {
            NodeMetadata.blockType: codeAttribution,
            AntigravityNodeMetadata.codeLanguage: lang.isEmpty ? "text" : lang,
          },
        ),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: prevNode.id,
            nodePosition: const TextNodePosition(offset: 0),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// Converts `- [ ] ` or `- [x] ` (after `- ` has converted the line to a list item) into a [TaskNode].
class AntigravityTaskConversionReaction extends EditReaction {
  static final _taskPrefixPattern = RegExp(r"^\[([ xX])\]\s$");

  const AntigravityTaskConversionReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    TextInsertionEvent? lastInsert;
    for (final event in changeList.reversed) {
      if (event is! DocumentEdit || event.change is! TextInsertionEvent) {
        continue;
      }
      lastInsert = event.change as TextInsertionEvent;
      break;
    }
    if (lastInsert == null || lastInsert.text.toPlainText() != " ") {
      return;
    }

    final node = editorContext.document.getNodeById(lastInsert.nodeId);
    if (node is! ListItemNode || node.type != ListItemType.unordered) {
      return;
    }

    final match = _taskPrefixPattern.firstMatch(node.text.toPlainText());
    if (match == null) {
      return;
    }

    final isComplete = match.group(1)!.toLowerCase() == "x";
    requestDispatcher.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: TaskNode(
          id: node.id,
          text: AttributedText(),
          isComplete: isComplete,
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
        SelectionReason.contentChange,
      ),
    ]);
  }
}
