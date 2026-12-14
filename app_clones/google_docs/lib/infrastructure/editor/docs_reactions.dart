import "package:example_docs/infrastructure/editor/docs_editor_commands.dart";
import "package:example_docs/infrastructure/editor/document/docs_attributions.dart";
import "package:example_docs/infrastructure/editor/document/docs_nodes.dart";
import "package:super_editor/super_editor.dart";

/// Google Docs immediate WYSIWYG Markdown auto-detection reaction (`ux_behaviors.md` Section 2).
///
/// Matches official `Tools > Preferences > Automatically detect Markdown`:
/// - `# `..`###### ` -> Heading 1..6 (prefix consumed immediately)
/// - `- ` / `* ` -> Bulleted list
/// - `1. ` -> Numbered list
/// - `[] ` -> Interactive Checklist ([TaskNode])
/// - `--- ` -> Horizontal line
/// - ```` ``` ```` + space -> Code block ([DocsCodeBlockNode])
/// - `**bold**`, `*italic*`, `~~strike~~`, `[text](url)`, `` `code` `` -> immediate inline style
/// - `https://... ` -> auto-hyperlink
/// - Pressing Enter at the end of a Heading/Title/Subtitle resets the new line to Normal text
class DocsMarkdownAutoDetectReaction extends EditReaction {
  static final _boldRegex = RegExp(r"\*\*([^\s*][^*]*?)\*\*$");
  static final _italicRegex = RegExp(r"(?<!\*)\*([^\s*][^*]*?)\*$");
  static final _strikeRegex = RegExp(r"~~([^\s~][^~]*?)~~$");
  static final _codeRegex = RegExp(r"`([^`]+)`$");
  static final _mdLinkRegex = RegExp(r"\[([^\]]+)\]\((https?://[^\s)]+)\)$");
  static final _autoUrlRegex = RegExp(r"(https?://[^\s]+)\s$");

  const DocsMarkdownAutoDetectReaction({
    required this.isEnabled,
    required this.isMarkdownMode,
    this.onUrlAutoLinked,
  });

  final bool Function() isEnabled;
  final bool Function() isMarkdownMode;
  final void Function(String url, String nodeId, int start, int end)? onUrlAutoLinked;

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    if (!isEnabled()) {
      return;
    }

    // 1. If a heading/title/subtitle was split by Enter, reset the new empty paragraph to Normal text.
    final didSplit = changeList.any((e) => e is SplitParagraphIntention);
    if (didSplit) {
      final headingResetRequests = <EditRequest>[];
      for (final event in changeList) {
        if (event is DocumentEdit && event.change is NodeInsertedEvent) {
          final inserted = event.change as NodeInsertedEvent;
          final newNode = editorContext.document.getNodeById(inserted.nodeId);
          if (newNode is ParagraphNode && newNode.text.isEmpty) {
            final bt = newNode.getMetadataValue("blockType");
            if (bt != null && bt != paragraphAttribution) {
              headingResetRequests.add(
                ChangeParagraphBlockTypeRequest(
                  nodeId: newNode.id,
                  blockType: paragraphAttribution,
                ),
              );
            }
          }
        }
      }
      if (headingResetRequests.isNotEmpty) {
        requestDispatcher.execute(headingResetRequests);
      }
    }

    // 1b. If a new empty TaskNode was inserted right after an indented TaskNode (via Enter),
    // preserve the parent sub-task indentation level like real Google Docs checklists (`S15`).
    final taskIndentRequests = <EditRequest>[];
    for (final event in changeList) {
      if (event is DocumentEdit && event.change is NodeInsertedEvent) {
        final inserted = event.change as NodeInsertedEvent;
        final newNode = editorContext.document.getNodeById(inserted.nodeId);
        if (newNode is TaskNode && newNode.text.isEmpty) {
          final existingIndent = (newNode.metadata[DocsNodeMetadata.leftIndentPx] as num?)?.toDouble() ?? 0.0;
          if (existingIndent == 0.0) {
            final prev = editorContext.document.getNodeBeforeById(newNode.id);
            if (prev is TaskNode) {
              final prevIndent = (prev.metadata[DocsNodeMetadata.leftIndentPx] as num?)?.toDouble() ?? 0.0;
              if (prevIndent > 0) {
                taskIndentRequests.add(
                  UpdateParagraphMetadataRequest(
                    nodeId: newNode.id,
                    updates: {DocsNodeMetadata.leftIndentPx: prevIndent},
                  ),
                );
              }
            }
          }
        }
      }
    }
    if (taskIndentRequests.isNotEmpty) {
      requestDispatcher.execute(taskIndentRequests);
    }

    // Only run text trigger checks on plain text insertion.
    final didInsertText = changeList.any(
      (e) => e is DocumentEdit && e.change is TextInsertionEvent,
    );
    if (!didInsertText) {
      return;
    }

    final selection = editorContext.composer.selection;
    if (selection == null || !selection.isCollapsed) {
      return;
    }
    final nodePos = selection.extent.nodePosition;
    if (nodePos is! TextNodePosition) {
      return;
    }

    final node = editorContext.document.getNodeById(selection.extent.nodeId);
    if (node is! TextNode || node is DocsCodeBlockNode) {
      return;
    }

    final plain = node.text.toPlainText();
    final caretOffset = nodePos.offset.clamp(0, plain.length);
    final beforeCaret = plain.substring(0, caretOffset);

    // 2. Block-level triggers on Paragraphs
    if (node is ParagraphNode) {
      // Headings: `# ` through `###### `
      final headingMatch = RegExp(r"^(#{1,6}) $").firstMatch(beforeCaret);
      if (headingMatch != null) {
        final level = headingMatch.group(1)!.length;
        final attr = switch (level) {
          1 => header1Attribution,
          2 => header2Attribution,
          3 => header3Attribution,
          4 => header4Attribution,
          5 => header5Attribution,
          _ => header6Attribution,
        };
        requestDispatcher.execute([
          DeleteContentRequest(
            documentRange: DocumentRange(
              start: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
              end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: caretOffset)),
            ),
          ),
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.contentChange,
          ),
          ChangeParagraphBlockTypeRequest(nodeId: node.id, blockType: attr),
        ]);
        return;
      }

      // Unordered list: `- ` or `* `
      if (beforeCaret == "- " || beforeCaret == "* ") {
        requestDispatcher.execute([
          DeleteContentRequest(
            documentRange: DocumentRange(
              start: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
              end: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 2)),
            ),
          ),
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.contentChange,
          ),
          ConvertParagraphToListItemRequest(nodeId: node.id, type: ListItemType.unordered),
        ]);
        return;
      }

      // Ordered list: `1. `
      if (beforeCaret == "1. ") {
        requestDispatcher.execute([
          DeleteContentRequest(
            documentRange: DocumentRange(
              start: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
              end: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 3)),
            ),
          ),
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.contentChange,
          ),
          ConvertParagraphToListItemRequest(nodeId: node.id, type: ListItemType.ordered),
        ]);
        return;
      }

      // Interactive Checklist: `[] ` or `[ ] `
      if (beforeCaret == "[] " || beforeCaret == "[ ] ") {
        requestDispatcher.execute([
          DeleteContentRequest(
            documentRange: DocumentRange(
              start: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
              end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: beforeCaret.length)),
            ),
          ),
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.contentChange,
          ),
          ConvertParagraphToTaskRequest(nodeId: node.id),
        ]);
        return;
      }

      // Horizontal rule: `--- `
      if (beforeCaret == "--- ") {
        final hrId = Editor.createNodeId();
        final nextParaId = Editor.createNodeId();
        requestDispatcher.execute([
          DeleteContentRequest(
            documentRange: DocumentRange(
              start: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
              end: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 4)),
            ),
          ),
          ReplaceNodeRequest(
            existingNodeId: node.id,
            newNode: HorizontalRuleNode(id: hrId),
          ),
          InsertNodeAfterNodeRequest(
            existingNodeId: hrId,
            newNode: ParagraphNode(id: nextParaId, text: AttributedText()),
          ),
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: nextParaId, nodePosition: const TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
        return;
      }

      // Code block: ``` + space (optional language like ```dart )
      final codeBlockMatch = RegExp(r"^```([a-zA-Z0-9+#/]*) $").firstMatch(beforeCaret);
      if (codeBlockMatch != null) {
        final rawLang = codeBlockMatch.group(1) ?? "";
        final matchedLang = rawLang.isEmpty
            ? "Unset"
            : DocsCodeBlockNode.supportedLanguages.firstWhere(
                (l) => l.toLowerCase() == rawLang.toLowerCase(),
                orElse: () => "Unset",
              );
        final codeId = Editor.createNodeId();
        final trailingId = Editor.createNodeId();
        requestDispatcher.execute([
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
        return;
      }
    }

    // 3. Inline Markdown triggers (consumed immediately into WYSIWYG spans)
    if (_tryApplyDelimitedStyle(
      regex: _boldRegex,
      delimiterLen: 2,
      attribution: boldAttribution,
      beforeCaret: beforeCaret,
      node: node,
      requestDispatcher: requestDispatcher,
    )) {
      return;
    }

    if (_tryApplyDelimitedStyle(
      regex: _italicRegex,
      delimiterLen: 1,
      attribution: italicsAttribution,
      beforeCaret: beforeCaret,
      node: node,
      requestDispatcher: requestDispatcher,
    )) {
      return;
    }

    if (_tryApplyDelimitedStyle(
      regex: _strikeRegex,
      delimiterLen: 2,
      attribution: strikethroughAttribution,
      beforeCaret: beforeCaret,
      node: node,
      requestDispatcher: requestDispatcher,
    )) {
      return;
    }

    if (_tryApplyDelimitedStyle(
      regex: _codeRegex,
      delimiterLen: 1,
      attribution: docsInlineCodeAttribution,
      beforeCaret: beforeCaret,
      node: node,
      requestDispatcher: requestDispatcher,
    )) {
      return;
    }

    // Markdown link: [label](https://...)
    final mdLink = _mdLinkRegex.firstMatch(beforeCaret);
    if (mdLink != null) {
      final label = mdLink.group(1)!;
      final url = mdLink.group(2)!;
      final start = mdLink.start;
      final end = mdLink.end;
      final uri = Uri.tryParse(url);
      if (uri != null) {
        final range = DocumentRange(
          start: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: start)),
          end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: end)),
        );
        final linkAttr = LinkAttribution.fromUri(uri);
        requestDispatcher.execute([
          DeleteContentRequest(documentRange: range),
          InsertTextRequest(
            documentPosition: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: start)),
            textToInsert: label,
            attributions: {linkAttr},
          ),
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: start + label.length)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.contentChange,
          ),
          RemoveComposerPreferenceStylesRequest({linkAttr}),
        ]);
        return;
      }
    }

    // Auto-link raw URL followed by space
    final autoUrl = _autoUrlRegex.firstMatch(beforeCaret);
    if (autoUrl != null) {
      final url = autoUrl.group(1)!;
      final start = autoUrl.start;
      final end = start + url.length;
      final existingLinks = node.text.getAttributionSpansInRange(
        attributionFilter: (a) => a is LinkAttribution,
        range: SpanRange(start, end - 1),
      );
      if (existingLinks.isEmpty) {
        final uri = Uri.tryParse(url);
        if (uri != null) {
          requestDispatcher.execute([
            AddTextAttributionsRequest(
              documentRange: DocumentRange(
                start: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: start)),
                end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: end)),
              ),
              attributions: {LinkAttribution.fromUri(uri)},
            ),
          ]);
          onUrlAutoLinked?.call(url, node.id, start, end);
        }
      }
    }
  }

  bool _tryApplyDelimitedStyle({
    required RegExp regex,
    required int delimiterLen,
    required Attribution attribution,
    required String beforeCaret,
    required TextNode node,
    required RequestDispatcher requestDispatcher,
  }) {
    final match = regex.firstMatch(beforeCaret);
    if (match == null) {
      return false;
    }

    final innerText = match.group(1)!;
    final start = match.start;
    final end = match.end;

    requestDispatcher.execute([
      DeleteContentRequest(
        documentRange: DocumentRange(
          start: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: start)),
          end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: end)),
        ),
      ),
      InsertTextRequest(
        documentPosition: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: start)),
        textToInsert: innerText,
        attributions: {attribution},
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: start + innerText.length)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
      RemoveComposerPreferenceStylesRequest({attribution}),
    ]);
    return true;
  }
}

/// Tracks newly inserted text in Suggesting mode (`#006F21` green, `S05`).
///
/// Coalesces consecutive insertions and adjacent deletions into a single
/// tracked suggestion ID so typing `"Enhanced "` next to deleted `"improved "`
/// produces one unified `Replace` suggestion card just like Google Docs.
class DocsSuggestingModeReaction extends EditReaction {
  const DocsSuggestingModeReaction({
    required this.isSuggestingMode,
    required this.onRecordSuggestionInsertion,
    this.onSyncSuggestionSummary,
  });

  final bool Function() isSuggestingMode;
  final String Function(String nodeId, String insertedText, {String? existingSuggestionId})
      onRecordSuggestionInsertion;
  final void Function(String nodeId, String suggestionId)? onSyncSuggestionSummary;

  String? _findAdjacentSuggestionId(AttributedText text, int startOffset, int endOffset) {
    // 1. Check current inserted span first (SuperEditor may inherit attribution from left neighbor).
    if (startOffset >= 0 && startOffset < text.length) {
      final attrs = text.getAllAttributionsAt(startOffset);
      for (final a in attrs) {
        if (a is DocsSuggestedInsertionAttribution) {
          return a.suggestionId;
        }
      }
    }
    // 2. Check left neighbor for an ongoing suggested insertion.
    if (startOffset > 0 && startOffset - 1 < text.length) {
      for (final a in text.getAllAttributionsAt(startOffset - 1)) {
        if (a is DocsSuggestedInsertionAttribution) {
          return a.suggestionId;
        }
      }
    }
    // 3. Check right neighbor for a suggested insertion or deletion (e.g. Replace after Backspace).
    if (endOffset >= 0 && endOffset < text.length) {
      for (final a in text.getAllAttributionsAt(endOffset)) {
        if (a is DocsSuggestedInsertionAttribution) {
          return a.suggestionId;
        }
        if (a is DocsSuggestedDeletionAttribution) {
          return a.suggestionId;
        }
      }
    }
    // 4. Check left neighbor for a suggested deletion.
    if (startOffset > 0 && startOffset - 1 < text.length) {
      for (final a in text.getAllAttributionsAt(startOffset - 1)) {
        if (a is DocsSuggestedDeletionAttribution) {
          return a.suggestionId;
        }
      }
    }
    return null;
  }

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    if (!isSuggestingMode()) {
      return;
    }

    final snapshot = List<EditEvent>.of(changeList);
    for (final event in snapshot) {
      if (event is! DocumentEdit || event.change is! TextInsertionEvent) {
        continue;
      }
      final ins = event.change as TextInsertionEvent;
      final text = ins.text.toPlainText();
      if (text.isEmpty) {
        continue;
      }
      final node = editorContext.document.getNodeById(ins.nodeId);
      if (node is! TextNode || node is DocsCodeBlockNode) {
        continue;
      }

      final endOffset = (ins.offset + text.length).clamp(0, node.text.length);
      if (endOffset <= ins.offset) {
        continue;
      }

      final adjacentId = _findAdjacentSuggestionId(node.text, ins.offset, endOffset);
      final existingAttrs = node.text.getAllAttributionsAt(ins.offset);
      final alreadyAttributed =
          adjacentId != null && existingAttrs.contains(DocsSuggestedInsertionAttribution(adjacentId));

      final suggestionId = onRecordSuggestionInsertion(
        ins.nodeId,
        text,
        existingSuggestionId: adjacentId,
      );

      final needsAttr = !alreadyAttributed ||
          existingAttrs.any((a) => a is DocsSuggestedDeletionAttribution);
      if (needsAttr) {
        final delAttrs = existingAttrs.whereType<DocsSuggestedDeletionAttribution>().toSet();
        requestDispatcher.execute([
          if (delAttrs.isNotEmpty)
            RemoveTextAttributionsRequest(
              documentRange: DocumentRange(
                start: DocumentPosition(nodeId: ins.nodeId, nodePosition: TextNodePosition(offset: ins.offset)),
                end: DocumentPosition(nodeId: ins.nodeId, nodePosition: TextNodePosition(offset: endOffset)),
              ),
              attributions: delAttrs,
            ),
          AddTextAttributionsRequest(
            documentRange: DocumentRange(
              start: DocumentPosition(nodeId: ins.nodeId, nodePosition: TextNodePosition(offset: ins.offset)),
              end: DocumentPosition(nodeId: ins.nodeId, nodePosition: TextNodePosition(offset: endOffset)),
            ),
            attributions: {DocsSuggestedInsertionAttribution(suggestionId)},
          ),
        ]);
      }
      onSyncSuggestionSummary?.call(ins.nodeId, suggestionId);
    }
  }
}
