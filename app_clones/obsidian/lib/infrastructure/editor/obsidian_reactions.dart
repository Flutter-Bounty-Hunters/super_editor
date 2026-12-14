import "dart:ui";

import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_callout_node.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";

/// Guards an [EditReaction] so it never fires while editing inside a fenced code block.
class ObsidianIgnoreInCodeBlockReaction extends EditReaction {
  const ObsidianIgnoreInCodeBlockReaction(this.inner);

  final EditReaction inner;

  bool _isCodeBlock(Document document, String nodeId) {
    final node = document.getNodeById(nodeId);
    return node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution;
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

/// Converts typing `---` on line 1 of a note (when the note has no Properties block yet)
/// into the structured YAML Properties editor, mirroring Obsidian 1.4+ Live Preview (`S04`).
class ObsidianFrontmatterTriggerReaction extends EditReaction {
  const ObsidianFrontmatterTriggerReaction({
    required this.canTriggerFrontmatter,
    required this.onTriggerFrontmatter,
  });

  final bool Function() canTriggerFrontmatter;
  final VoidCallback onTriggerFrontmatter;

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    if (!canTriggerFrontmatter()) {
      return;
    }

    final hasTextInsert = changeList.any((e) => e is DocumentEdit && e.change is TextInsertionEvent);
    if (!hasTextInsert) {
      return;
    }

    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return;
    }

    final node = document.getNodeById(selection.extent.nodeId);
    if (node is! ParagraphNode || node is ObsidianCalloutNode) {
      return;
    }
    if (node.getMetadataValue(NodeMetadata.blockType) != paragraphAttribution) {
      return;
    }
    if (document.getNodeIndexById(node.id) != 0) {
      return;
    }

    final plain = node.text.toPlainText();
    final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;
    if (plain != "---" || caretOffset != 3) {
      return;
    }

    if (document.nodeCount > 1) {
      requestDispatcher.execute([
        DeleteNodeRequest(nodeId: node.id),
        const ClearSelectionRequest(),
      ]);
    } else {
      requestDispatcher.execute([
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 3)),
          ),
        ),
        const ClearSelectionRequest(),
      ]);
    }

    onTriggerFrontmatter();
  }
}

/// Converts `> [!type] `, `> [!type]+ `, or `> [!type]- ` (or `[!type] ` inside an existing blockquote)
/// into an [ObsidianCalloutNode] supporting all 13 native types and aliases (`S11`).
class ObsidianCalloutConversionReaction extends EditReaction {
  static final _paragraphCalloutPattern = RegExp(r"^>\s*\[!([A-Za-z]+)\]([+-])?\s+(.*)$");
  static final _blockquoteCalloutPattern = RegExp(r"^\[!([A-Za-z]+)\]([+-])?\s+(.*)$");

  const ObsidianCalloutConversionReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final hasTextInsert = changeList.any((e) => e is DocumentEdit && e.change is TextInsertionEvent);
    if (!hasTextInsert) {
      return;
    }

    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed) {
      return;
    }

    final node = document.getNodeById(selection.extent.nodeId);
    if (node is! ParagraphNode || node is ObsidianCalloutNode) {
      return;
    }

    final blockType = node.getMetadataValue(NodeMetadata.blockType);
    if (blockType == codeAttribution) {
      return;
    }

    final plain = node.text.toPlainText();
    final match = blockType == blockquoteAttribution
        ? _blockquoteCalloutPattern.firstMatch(plain)
        : _paragraphCalloutPattern.firstMatch(plain);
    if (match == null) {
      return;
    }

    final rawType = match.group(1) ?? "note";
    final foldMarker = match.group(2);
    final remainder = (match.group(3) ?? "").trim();
    final calloutType = ObsidianCalloutType.fromIdentifier(rawType);

    requestDispatcher.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ObsidianCalloutNode(
          id: node.id,
          calloutType: calloutType,
          isFoldable: foldMarker != null,
          isCollapsed: foldMarker == "-",
          text: AttributedText(remainder),
        ),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: node.id,
            nodePosition: TextNodePosition(offset: remainder.length),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// Converts a Markdown pipe table once both header row (`| A | B |`) and separator row
/// (`| --- | --- |`, with optional `:---` / `:---:` / `---:` alignment colons) are typed (`S10`).
class ObsidianPipeTableConversionReaction extends EditReaction {
  static final _separatorCellPattern = RegExp(r"^:?\-{2,}:?$");

  static List<String>? _parsePipeCells(String line, {required bool requireClosingPipeIfLeading}) {
    final trimmed = line.trim();
    if (!trimmed.contains("|")) {
      return null;
    }
    final hasLeading = trimmed.startsWith("|");
    final hasTrailing = trimmed.endsWith("|");
    if (requireClosingPipeIfLeading && hasLeading && !hasTrailing) {
      return null;
    }
    var inner = trimmed;
    if (hasLeading) {
      inner = inner.substring(1);
    }
    if (hasTrailing && inner.isNotEmpty) {
      inner = inner.substring(0, inner.length - 1);
    }
    final cells = inner.split("|").map((c) => c.trim()).toList();
    if (cells.length < 2) {
      return null;
    }
    return cells;
  }

  const ObsidianPipeTableConversionReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final hasTextInsert = changeList.any((e) => e is DocumentEdit && e.change is TextInsertionEvent);
    if (!hasTextInsert) {
      return;
    }

    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed) {
      return;
    }

    final sepNode = document.getNodeById(selection.extent.nodeId);
    if (sepNode is! ParagraphNode || sepNode is ObsidianCalloutNode) {
      return;
    }
    if (sepNode.getMetadataValue(NodeMetadata.blockType) != paragraphAttribution) {
      return;
    }

    final sepIndex = document.getNodeIndexById(sepNode.id);
    if (sepIndex <= 0) {
      return;
    }
    final headerNode = document.getNodeAt(sepIndex - 1);
    if (headerNode is! ParagraphNode || headerNode is ObsidianCalloutNode) {
      return;
    }
    if (headerNode.getMetadataValue(NodeMetadata.blockType) != paragraphAttribution) {
      return;
    }

    final sepCells = _parsePipeCells(sepNode.text.toPlainText(), requireClosingPipeIfLeading: true);
    if (sepCells == null || !sepCells.every(_separatorCellPattern.hasMatch)) {
      return;
    }

    final headerCells = _parsePipeCells(headerNode.text.toPlainText(), requireClosingPipeIfLeading: false);
    if (headerCells == null || headerCells.length != sepCells.length || headerCells.every((c) => c.isEmpty)) {
      return;
    }

    final alignments = <TextAlign>[
      for (final sep in sepCells)
        if (sep.startsWith(":") && sep.endsWith(":"))
          TextAlign.center
        else if (sep.endsWith(":"))
          TextAlign.right
        else
          TextAlign.left,
    ];

    final tableId = headerNode.id;
    final hasFollowingNode = sepIndex + 1 < document.nodeCount;
    final afterId = Editor.createNodeId();
    final table = ObsidianTableNode(
      id: tableId,
      rows: [
        [for (final h in headerCells) AttributedText(h)],
        [for (var i = 0; i < headerCells.length; i++) AttributedText()],
      ],
      columnAlignments: alignments,
    );

    requestDispatcher.execute([
      DeleteNodeRequest(nodeId: sepNode.id),
      ReplaceNodeRequest(existingNodeId: tableId, newNode: table),
      if (!hasFollowingNode)
        InsertNodeAfterNodeRequest(
          existingNodeId: tableId,
          newNode: ParagraphNode(id: afterId, text: AttributedText()),
        ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: tableId,
            nodePosition: const ObsidianTableCellPosition(row: 1, col: 0),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// Converts `- [ ] ` / `- [x] ` (from either a ParagraphNode or an unordered ListItemNode) into a [TaskNode].
class ObsidianTodoConversionReaction extends EditReaction {
  static final _paragraphTodoPattern = RegExp(r"^\s*[-*+]\s+\[([ xX])\]\s+");
  static final _listItemTodoPattern = RegExp(r"^\[([ xX])\]\s+");

  const ObsidianTodoConversionReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final hasTextInsert = changeList.any((e) => e is DocumentEdit && e.change is TextInsertionEvent);
    if (!hasTextInsert) {
      return;
    }

    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed) {
      return;
    }

    final node = document.getNodeById(selection.extent.nodeId);
    RegExpMatch? regexMatch;
    var indent = 0;

    if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) != codeAttribution) {
      regexMatch = _paragraphTodoPattern.firstMatch(node.text.toPlainText());
    } else if (node is ListItemNode && node.type == ListItemType.unordered) {
      regexMatch = _listItemTodoPattern.firstMatch(node.text.toPlainText());
      indent = node.indent;
    }

    if (regexMatch == null || node is! TextNode) {
      return;
    }

    final isComplete = (regexMatch.group(1) ?? " ").toLowerCase() == "x";
    final matchLength = regexMatch.end;

    requestDispatcher.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: TaskNode(
          id: node.id,
          isComplete: isComplete,
          indent: indent,
          text: node.text.copy().removeRegion(startOffset: 0, endOffset: matchLength),
        ),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// Converts ```` ``` ```` or ```` ```lang ```` followed by space at line start into a fenced code block.
class ObsidianCodeBlockConversionReaction extends ParagraphPrefixConversionReaction {
  static final _codeFencePattern = RegExp(r"^```([A-Za-z0-9_+#.-]*)\s+$");

  const ObsidianCodeBlockConversionReaction();

  @override
  RegExp get pattern => _codeFencePattern;

  @override
  void onPrefixMatched(
    EditContext editContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList,
    ParagraphNode paragraph,
    String match,
  ) {
    final regexMatch = _codeFencePattern.firstMatch(paragraph.text.toPlainText());
    final language = (regexMatch?.group(1) ?? "").trim();

    requestDispatcher.execute([
      ReplaceNodeRequest(
        existingNodeId: paragraph.id,
        newNode: ParagraphNode(
          id: paragraph.id,
          text: AttributedText(),
          metadata: {
            NodeMetadata.blockType: codeAttribution,
            if (language.isNotEmpty) obsidianCodeLanguageMetadataKey: language,
          },
        ),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: paragraph.id, nodePosition: const TextNodePosition(offset: 0)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// Live Preview inline Markdown reaction converting:
/// - `**bold**` / `__bold__`
/// - `*italic*` / `_italic_`
/// - `~~strikethrough~~`
/// - `` `inline code` ``
/// - `==highlight==` and v1.14 6-color `==🔴..🟣highlight==`
/// - `%%comment%%`
class ObsidianInlineMarkdownReaction extends EditReaction {
  static final _patterns = <_InlineMarkdownRule>[
    _InlineMarkdownRule(
      regex: RegExp(r"==(🔴|🟠|🟡|🟢|🔵|🟣)?([^=\n]+)==", unicode: true),
      buildAttribution: (match) {
        final emoji = match.group(1);
        final color = emoji != null
            ? (ObsidianHighlightColor.fromEmoji(emoji) ?? ObsidianHighlightColor.defaultYellow)
            : ObsidianHighlightColor.defaultYellow;
        return ObsidianHighlightAttribution(color);
      },
      contentGroup: 2,
    ),
    _InlineMarkdownRule(
      regex: RegExp(r"\*\*([^*\n]+)\*\*"),
      buildAttribution: (_) => boldAttribution,
      contentGroup: 1,
    ),
    _InlineMarkdownRule(
      regex: RegExp(r"(?<!\*)\*([^*\n]+)\*(?!\*)"),
      buildAttribution: (_) => italicsAttribution,
      contentGroup: 1,
    ),
    _InlineMarkdownRule(
      regex: RegExp(r"~~([^~\n]+)~~"),
      buildAttribution: (_) => strikethroughAttribution,
      contentGroup: 1,
    ),
    _InlineMarkdownRule(
      regex: RegExp(r"`([^`\n]+)`"),
      buildAttribution: (_) => codeAttribution,
      contentGroup: 1,
    ),
    _InlineMarkdownRule(
      regex: RegExp(r"%%([^%\n]+)%%"),
      buildAttribution: (_) => obsidianCommentAttribution,
      contentGroup: 1,
      preserveDelimiters: true,
    ),
  ];

  const ObsidianInlineMarkdownReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final hasTextInsert = changeList.any((e) => e is DocumentEdit && e.change is TextInsertionEvent);
    if (!hasTextInsert) {
      return;
    }

    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return;
    }

    final nodeId = selection.extent.nodeId;
    final node = document.getNodeById(nodeId);
    if (node is! TextNode) {
      return;
    }

    // Do not auto-convert while temporary inline syntax reveal delimiters exist in the node
    // (block prefixes like `# ` and `> ` still allow inline Markdown formatting on the same line).
    if (node.text.isNotEmpty &&
        node.text
            .getAttributionSpansInRange(
              attributionFilter: (a) =>
                  a is ObsidianMarkdownSyntaxAttribution &&
                  a.forStyleId != "heading" &&
                  a.forStyleId != "blockquote",
              range: SpanRange(0, node.text.length - 1),
            )
            .isNotEmpty) {
      return;
    }

    final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;
    final plain = node.text.toPlainText();

    for (final rule in _patterns) {
      for (final match in rule.regex.allMatches(plain)) {
        if (match.end != caretOffset) {
          continue;
        }
        final content = match.group(rule.contentGroup) ?? "";
        if (content.isEmpty) {
          continue;
        }
        final attr = rule.buildAttribution(match);
        if (rule.preserveDelimiters) {
          requestDispatcher.execute([
            AddTextAttributionsRequest(
              documentRange: DocumentSelection(
                base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.start)),
                extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.end)),
              ),
              attributions: {attr},
            ),
          ]);
          return;
        }

        final styled = AttributedText(
          content,
          AttributedSpans(
            attributions: [
              SpanMarker(attribution: attr, offset: 0, markerType: SpanMarkerType.start),
              SpanMarker(attribution: attr, offset: content.length - 1, markerType: SpanMarkerType.end),
            ],
          ),
        );

        final newCaretOffset = match.start + content.length;
        requestDispatcher.execute([
          DeleteContentRequest(
            documentRange: DocumentSelection(
              base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.start)),
              extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.end)),
            ),
          ),
          InsertAttributedTextRequest(
            DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.start)),
            styled,
          ),
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: newCaretOffset)),
            ),
            SelectionChangeType.insertContent,
            SelectionReason.contentChange,
          ),
        ]);
        composer.preferences.removeStyle(attr);
        return;
      }
    }
  }
}

class _InlineMarkdownRule {
  const _InlineMarkdownRule({
    required this.regex,
    required this.buildAttribution,
    required this.contentGroup,
    this.preserveDelimiters = false,
  });

  final RegExp regex;
  final Attribution Function(RegExpMatch match) buildAttribution;
  final int contentGroup;
  final bool preserveDelimiters;
}

/// Automatically applies [obsidianTagAttribution] to `#tag` and `#parent/child` spans.
class ObsidianTagReaction extends EditReaction {
  const ObsidianTagReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final editedNodeIds = <String>{};
    for (final event in changeList) {
      if (event is DocumentEdit && event.change is NodeDocumentChange) {
        editedNodeIds.add((event.change as NodeDocumentChange).nodeId);
      }
    }
    if (editedNodeIds.isEmpty) {
      return;
    }

    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final requests = <EditRequest>[];

    for (final nodeId in editedNodeIds) {
      final node = document.getNodeById(nodeId);
      if (node is! TextNode) {
        continue;
      }
      if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
        continue;
      }
      final plain = node.text.toPlainText();
      final desired = <SpanRange>[
        for (final m in obsidianInlineTagRegExp.allMatches(plain))
          if (m.end > m.start) SpanRange(m.start, m.end - 1),
      ];
      final current = node.text.isEmpty
          ? <SpanRange>[]
          : node.text
              .getAttributionSpansInRange(
                attributionFilter: (a) => a == obsidianTagAttribution,
                range: SpanRange(0, node.text.length - 1),
              )
              .map((s) => SpanRange(s.start, s.end))
              .toList();

      if (_sameRanges(desired, current)) {
        continue;
      }

      if (node.text.isNotEmpty) {
        requests.add(
          RemoveTextAttributionsRequest(
            documentRange: DocumentSelection(
              base: DocumentPosition(nodeId: nodeId, nodePosition: const TextNodePosition(offset: 0)),
              extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: node.text.length)),
            ),
            attributions: {obsidianTagAttribution},
          ),
        );
      }
      for (final range in desired) {
        requests.add(
          AddTextAttributionsRequest(
            documentRange: DocumentSelection(
              base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: range.start)),
              extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: range.end + 1)),
            ),
            attributions: {obsidianTagAttribution},
          ),
        );
      }
    }

    if (requests.isNotEmpty) {
      requestDispatcher.execute(requests);
    }
  }

  bool _sameRanges(List<SpanRange> a, List<SpanRange> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i].start != b[i].start || a[i].end != b[i].end) {
        return false;
      }
    }
    return true;
  }
}

/// Converts completed `![[file.png]]`, `![[file.png|360]]`, or `![caption|360](url.png)`
/// on a standalone paragraph into a live resizable [ObsidianImageNode] (`S15`).
class ObsidianImageEmbedReaction extends EditReaction {
  const ObsidianImageEmbedReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final hasTextInsert = changeList.any((e) => e is DocumentEdit && e.change is TextInsertionEvent);
    if (!hasTextInsert) {
      return;
    }

    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return;
    }

    final node = document.getNodeById(selection.extent.nodeId);
    if (node is! ParagraphNode || node is ObsidianCalloutNode) {
      return;
    }
    if (node.getMetadataValue(NodeMetadata.blockType) != paragraphAttribution) {
      return;
    }

    final plain = node.text.toPlainText();
    final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;
    if (caretOffset != plain.length) {
      return;
    }

    final parsed = ObsidianImageNode.parseMarkdownSyntax(plain);
    if (parsed == null) {
      return;
    }

    final width = (parsed.width ?? ObsidianImageNode.defaultEmbedWidth)
        .clamp(ObsidianImageNode.minWidth, ObsidianImageNode.maxWidth);
    final aspectRatio = (parsed.width != null && parsed.height != null && parsed.height! > 20)
        ? (parsed.width! / parsed.height!).clamp(0.5, 3.0)
        : 16 / 10;

    final imageNode = ObsidianImageNode(
      id: node.id,
      fileName: parsed.fileName,
      artworkKey: ObsidianImageNode.inferArtworkKey(parsed.fileName),
      caption: parsed.caption,
      width: width,
      defaultWidth: ObsidianImageNode.defaultEmbedWidth,
      aspectRatio: aspectRatio,
    );

    final nodeIndex = document.getNodeIndexById(node.id);
    final nextNode = nodeIndex + 1 < document.nodeCount ? document.getNodeAt(nodeIndex + 1) : null;
    final trailingId = nextNode is ParagraphNode ? nextNode.id : Editor.createNodeId();

    requestDispatcher.execute([
      ReplaceNodeRequest(existingNodeId: node.id, newNode: imageNode),
      if (nextNode is! ParagraphNode)
        InsertNodeAfterNodeRequest(
          existingNodeId: node.id,
          newNode: ParagraphNode(id: trailingId, text: AttributedText()),
        ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: trailingId,
            nodePosition: const TextNodePosition(offset: 0),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// Converts completed `![[Note]]`, `![[Note#Heading]]`, or `![[Note#^block]]`
/// on a standalone paragraph into a live rendered [ObsidianTransclusionNode] (`S16`).
class ObsidianTransclusionReaction extends EditReaction {
  const ObsidianTransclusionReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final hasTextInsert = changeList.any((e) => e is DocumentEdit && e.change is TextInsertionEvent);
    if (!hasTextInsert) {
      return;
    }

    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return;
    }

    final node = document.getNodeById(selection.extent.nodeId);
    if (node is! ParagraphNode || node is ObsidianCalloutNode) {
      return;
    }
    if (node.getMetadataValue(NodeMetadata.blockType) != paragraphAttribution) {
      return;
    }

    final plain = node.text.toPlainText();
    final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;
    if (caretOffset != plain.length) {
      return;
    }

    final parsed = ObsidianTransclusionNode.parseMarkdownSyntax(plain);
    if (parsed == null) {
      return;
    }

    final transclusionNode = ObsidianTransclusionNode(
      id: node.id,
      targetNoteTitle: parsed.targetNoteTitle,
      headingFragment: parsed.headingFragment,
      blockId: parsed.blockId,
    );

    final nodeIndex = document.getNodeIndexById(node.id);
    final nextNode = nodeIndex + 1 < document.nodeCount ? document.getNodeAt(nodeIndex + 1) : null;
    final trailingId = nextNode is ParagraphNode ? nextNode.id : Editor.createNodeId();

    requestDispatcher.execute([
      ReplaceNodeRequest(existingNodeId: node.id, newNode: transclusionNode),
      if (nextNode is! ParagraphNode)
        InsertNodeAfterNodeRequest(
          existingNodeId: node.id,
          newNode: ParagraphNode(id: trailingId, text: AttributedText()),
        ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: trailingId,
            nodePosition: const TextNodePosition(offset: 0),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// Converts completed `[[Note]]`, `[[Note|Alias]]`, `[[Note#Heading]]`, `[[Note#^block]]`
/// into Live Preview styled [ObsidianWikiLinkAttribution] spans.
class ObsidianWikiLinkReaction extends EditReaction {
  static final _wikiPattern = RegExp(r"(?<!!)\[\[([^\]\n]+)\]\]");

  /// Parses the inner text of `[[inner]]` into its display label and [ObsidianWikiLinkAttribution].
  static ({String display, ObsidianWikiLinkAttribution attribution}) parseWikiLinkInner(
    String rawInner, {
    required bool Function(String title) noteTitleExists,
  }) {
    final inner = rawInner.trim();
    final pipeIdx = inner.indexOf("|");
    final targetPart = (pipeIdx >= 0 ? inner.substring(0, pipeIdx) : inner).trim();
    final aliasPart = pipeIdx >= 0 ? inner.substring(pipeIdx + 1).trim() : null;

    var noteTitle = targetPart;
    String? headingFragment;
    String? blockId;

    final hashIdx = targetPart.indexOf("#");
    if (hashIdx >= 0) {
      noteTitle = targetPart.substring(0, hashIdx).trim();
      final frag = targetPart.substring(hashIdx + 1).trim();
      if (frag.startsWith("^")) {
        blockId = frag.substring(1);
      } else if (frag.isNotEmpty) {
        headingFragment = frag;
      }
    }

    final display = (aliasPart != null && aliasPart.isNotEmpty)
        ? aliasPart
        : (headingFragment != null
            ? (noteTitle.isEmpty ? headingFragment : "$noteTitle > $headingFragment")
            : (blockId != null
                ? (noteTitle.isEmpty ? "^$blockId" : "$noteTitle > ^$blockId")
                : noteTitle));

    final resolved = noteTitle.isEmpty || noteTitleExists(noteTitle);
    final attr = ObsidianWikiLinkAttribution(
      targetNoteTitle: noteTitle,
      headingFragment: headingFragment,
      blockId: blockId,
      alias: aliasPart,
      isResolved: resolved,
    );
    return (display: display, attribution: attr);
  }

  const ObsidianWikiLinkReaction({required this.noteTitleExists});

  final bool Function(String title) noteTitleExists;

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final hasTextInsert = changeList.any((e) => e is DocumentEdit && e.change is TextInsertionEvent);
    if (!hasTextInsert) {
      return;
    }

    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return;
    }

    final nodeId = selection.extent.nodeId;
    final node = document.getNodeById(nodeId);
    if (node is! TextNode) {
      return;
    }

    // Do not auto-convert while Live Preview is revealing temporary wikilink syntax delimiters.
    if (node.text.isNotEmpty &&
        node.text
            .getAttributionSpansInRange(
              attributionFilter: (a) =>
                  a is ObsidianMarkdownSyntaxAttribution && a.forStyleId.startsWith("obsidian_wikilink_"),
              range: SpanRange(0, node.text.length - 1),
            )
            .isNotEmpty) {
      return;
    }

    final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;
    final plain = node.text.toPlainText();

    for (final match in _wikiPattern.allMatches(plain)) {
      if (match.end != caretOffset) {
        continue;
      }
      final inner = (match.group(1) ?? "").trim();
      if (inner.isEmpty) {
        continue;
      }

      final parsed = parseWikiLinkInner(inner, noteTitleExists: noteTitleExists);
      final display = parsed.display;
      if (display.isEmpty) {
        continue;
      }
      final attr = parsed.attribution;

      final styled = AttributedText(
        display,
        AttributedSpans(
          attributions: [
            SpanMarker(attribution: attr, offset: 0, markerType: SpanMarkerType.start),
            SpanMarker(attribution: attr, offset: display.length - 1, markerType: SpanMarkerType.end),
          ],
        ),
      );

      final nextCaret = match.start + display.length;
      requestDispatcher.execute([
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.start)),
            extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.end)),
          ),
        ),
        InsertAttributedTextRequest(
          DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.start)),
          styled,
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: nextCaret)),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.contentChange,
        ),
      ]);
      composer.preferences.removeStyle(attr);
      return;
    }
  }
}

/// Converts completed `[Label](https://...)` into [ObsidianExternalLinkAttribution].
class ObsidianExternalLinkReaction extends EditReaction {
  static final _externalLinkPattern = RegExp(r"\[([^\]\n]+)\]\((https?://[^\s)\n]+)\)");

  const ObsidianExternalLinkReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final hasTextInsert = changeList.any((e) => e is DocumentEdit && e.change is TextInsertionEvent);
    if (!hasTextInsert) {
      return;
    }

    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return;
    }

    final nodeId = selection.extent.nodeId;
    final node = document.getNodeById(nodeId);
    if (node is! TextNode) {
      return;
    }

    final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;
    final plain = node.text.toPlainText();

    for (final match in _externalLinkPattern.allMatches(plain)) {
      if (match.end != caretOffset) {
        continue;
      }
      final label = match.group(1) ?? "";
      final url = match.group(2) ?? "";
      if (label.isEmpty || url.isEmpty) {
        continue;
      }
      final attr = ObsidianExternalLinkAttribution(url);
      final styled = AttributedText(
        label,
        AttributedSpans(
          attributions: [
            SpanMarker(attribution: attr, offset: 0, markerType: SpanMarkerType.start),
            SpanMarker(attribution: attr, offset: label.length - 1, markerType: SpanMarkerType.end),
          ],
        ),
      );
      final nextCaret = match.start + label.length;
      requestDispatcher.execute([
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.start)),
            extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.end)),
          ),
        ),
        InsertAttributedTextRequest(
          DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.start)),
          styled,
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: nextCaret)),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.contentChange,
        ),
      ]);
      composer.preferences.removeStyle(attr);
      return;
    }
  }
}

/// Converts completed inline `[^1]` / `[^note]` footnote references (not at line start
/// where a `[^1]: ` definition may be typed) into Live Preview [ObsidianFootnoteRefAttribution] spans.
class ObsidianFootnoteRefReaction extends EditReaction {
  static final _footnoteRefPattern = RegExp(r"\[\^([A-Za-z0-9_-]+)\]");

  const ObsidianFootnoteRefReaction();

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final hasTextInsert = changeList.any((e) => e is DocumentEdit && e.change is TextInsertionEvent);
    if (!hasTextInsert) {
      return;
    }

    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return;
    }

    final nodeId = selection.extent.nodeId;
    final node = document.getNodeById(nodeId);
    if (node is! TextNode || node is ObsidianFootnoteDefinitionNode) {
      return;
    }

    if (node.text.isNotEmpty &&
        node.text
            .getAttributionSpansInRange(
              attributionFilter: (a) =>
                  a is ObsidianMarkdownSyntaxAttribution &&
                  a.forStyleId != "heading" &&
                  a.forStyleId != "blockquote",
              range: SpanRange(0, node.text.length - 1),
            )
            .isNotEmpty) {
      return;
    }

    final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;
    final plain = node.text.toPlainText();

    for (final match in _footnoteRefPattern.allMatches(plain)) {
      if (match.end != caretOffset) {
        continue;
      }
      // Leave `[^1]` at column 0 unconverted so typing `[^1]: ` can trigger a footnote definition.
      if (match.start == 0) {
        continue;
      }
      final label = match.group(1) ?? "";
      if (label.isEmpty) {
        continue;
      }
      final display = "[$label]";
      final attr = ObsidianFootnoteRefAttribution(label);
      final styled = AttributedText(
        display,
        AttributedSpans(
          attributions: [
            SpanMarker(attribution: attr, offset: 0, markerType: SpanMarkerType.start),
            SpanMarker(attribution: attr, offset: display.length - 1, markerType: SpanMarkerType.end),
          ],
        ),
      );
      final nextCaret = match.start + display.length;
      requestDispatcher.execute([
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.start)),
            extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.end)),
          ),
        ),
        InsertAttributedTextRequest(
          DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.start)),
          styled,
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: nextCaret)),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.contentChange,
        ),
      ]);
      composer.preferences.removeStyle(attr);
      return;
    }
  }
}

/// Converts `[^1]: ` at line start into an [ObsidianFootnoteDefinitionNode].
class ObsidianFootnoteDefinitionConversionReaction extends ParagraphPrefixConversionReaction {
  static final _footnoteDefPattern = RegExp(r"^\[\^([A-Za-z0-9_-]+)\]:\s+$");

  const ObsidianFootnoteDefinitionConversionReaction();

  @override
  RegExp get pattern => _footnoteDefPattern;

  @override
  void onPrefixMatched(
    EditContext editContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList,
    ParagraphNode paragraph,
    String match,
  ) {
    if (paragraph is ObsidianFootnoteDefinitionNode) {
      return;
    }
    final regexMatch = _footnoteDefPattern.firstMatch(paragraph.text.toPlainText());
    final label = (regexMatch?.group(1) ?? "").trim();
    if (label.isEmpty) {
      return;
    }

    requestDispatcher.execute([
      ReplaceNodeRequest(
        existingNodeId: paragraph.id,
        newNode: ObsidianFootnoteDefinitionNode(
          id: paragraph.id,
          label: label,
          text: AttributedText(),
        ),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: paragraph.id, nodePosition: const TextNodePosition(offset: 0)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// Manages Obsidian Live Preview token hide/reveal when the caret enters or leaves formatted spans,
/// including the **v1.15 Initial Caret Rule** (do not expand raw syntax on initial note open until
/// the user explicitly moves the caret or types).
class ObsidianLivePreviewRevealController {
  static const _revealSpecs = <_RevealSpec>[
    _RevealSpec(attribution: boldAttribution, delimiter: "**"),
    _RevealSpec(attribution: italicsAttribution, delimiter: "*"),
    _RevealSpec(attribution: strikethroughAttribution, delimiter: "~~"),
    _RevealSpec(attribution: codeAttribution, delimiter: "`"),
  ];

  static final _calloutHeaderPattern = RegExp(r"^\[!([A-Za-z]+)\]([+-])?(?:\s+(.*))?$");

  ObsidianLivePreviewRevealController({
    required this.editor,
    this.isEnabled = true,
    this.noteTitleExists,
  }) {
    editor.composer.selectionNotifier.addListener(_onSelectionChanged);
  }

  final Editor editor;
  bool isEnabled;
  final bool Function(String title)? noteTitleExists;

  var _isUpdating = false;
  var _suppressInitialCaret = true;
  String? _revealedNodeId;
  var _revealedBlockquoteIds = <String>{};

  bool get isUpdating => _isUpdating;

  /// Marks that the user has interacted (moved caret or typed), ending the v1.15 initial-caret suppression.
  void notifyUserInteraction() {
    _suppressInitialCaret = false;
  }

  /// Resets v1.15 initial-caret suppression when opening a note.
  void resetForNoteOpen() {
    collapseAll();
    _suppressInitialCaret = true;
  }

  void collapseAll() {
    if (_isUpdating) {
      return;
    }
    _isUpdating = true;
    try {
      _stripAllSyntaxMarkers(preserveSelection: false);
      _revealedNodeId = null;
      _revealedBlockquoteIds = <String>{};
    } finally {
      _isUpdating = false;
    }
  }

  /// Strips temporary revealed syntax markers while preserving selection, runs [mutation],
  /// and re-evaluates Live Preview syntax reveal at the current caret so edits like v1.14
  /// highlight recoloring immediately update revealed `==🔴` delimiters.
  void runWithCleanReveal(VoidCallback mutation) {
    if (_isUpdating) {
      mutation();
      return;
    }
    _isUpdating = true;
    try {
      _stripAllSyntaxMarkers(preserveSelection: true);
      _revealedNodeId = null;
      _revealedBlockquoteIds = <String>{};
      mutation();
    } finally {
      _isUpdating = false;
    }
    _onSelectionChanged();
  }

  /// Ensures a freshly converted heading (`# `, `## `, ...) or blockquote (`> `) immediately
  /// shows its muted prefix on the same frame as the converting space, without re-revealing
  /// freshly closed inline formatting spans like `**bold**` or `==highlight==`.
  void refreshHeadingPrefix() {
    if (_isUpdating || !isEnabled) {
      return;
    }
    final selection = editor.composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return;
    }
    final nodeId = selection.extent.nodeId;
    final node = editor.document.getNodeById(nodeId);
    if (node is! TextNode) {
      return;
    }

    final isHeading = obsidianHeadingLevelForNode(node) != null;
    final isBlockquote = _isPlainBlockquote(node);
    if (!isHeading && !isBlockquote) {
      return;
    }
    if (_hasAnySyntaxMarkers(node.text)) {
      _clearSyntaxComposerStyles();
      return;
    }
    _isUpdating = true;
    try {
      final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;
      if (isBlockquote) {
        _revealBlockquoteGroup(
          _contiguousBlockquoteIdsFor(nodeId),
          caretNodeId: nodeId,
          caretOffset: caretOffset,
        );
      } else {
        _tryRevealAt(nodeId, caretOffset);
      }
    } finally {
      _isUpdating = false;
    }
  }

  void dispose() {
    editor.composer.selectionNotifier.removeListener(_onSelectionChanged);
  }

  bool _isPlainBlockquote(DocumentNode? node) {
    return node is ParagraphNode &&
        node is! ObsidianCalloutNode &&
        node.getMetadataValue(NodeMetadata.blockType) == blockquoteAttribution;
  }

  List<String> _contiguousBlockquoteIdsFor(String nodeId) {
    final idx = editor.document.getNodeIndexById(nodeId);
    if (idx < 0 || !_isPlainBlockquote(editor.document.getNodeAt(idx))) {
      return const [];
    }
    var start = idx;
    while (start > 0 && _isPlainBlockquote(editor.document.getNodeAt(start - 1))) {
      start--;
    }
    var end = idx;
    while (end + 1 < editor.document.nodeCount && _isPlainBlockquote(editor.document.getNodeAt(end + 1))) {
      end++;
    }
    return [
      for (var i = start; i <= end; i++) editor.document.getNodeAt(i)!.id,
    ];
  }

  void _revealBlockquoteGroup(
    List<String> groupIds, {
    required String caretNodeId,
    required int caretOffset,
  }) {
    if (groupIds.isEmpty) {
      return;
    }
    var updatedCaretOffset = caretOffset;
    final requests = <EditRequest>[];
    for (final id in groupIds) {
      final node = editor.document.getNodeById(id);
      if (node is! TextNode || _hasBlockquoteSyntaxMarker(node.text)) {
        continue;
      }
      final prefixText = _createSyntaxText("> ", "blockquote", isOpening: true);
      requests.add(
        InsertAttributedTextRequest(
          DocumentPosition(nodeId: id, nodePosition: const TextNodePosition(offset: 0)),
          prefixText,
        ),
      );
      if (id == caretNodeId) {
        updatedCaretOffset = (updatedCaretOffset.clamp(0, node.text.length)) + 2;
      }
    }
    if (requests.isNotEmpty) {
      requests.add(
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: caretNodeId,
              nodePosition: TextNodePosition(offset: updatedCaretOffset),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.contentChange,
        ),
      );
      editor.execute(requests);
    }
    _clearSyntaxComposerStyles();
    _revealedBlockquoteIds = groupIds.toSet();
    _revealedNodeId = caretNodeId;
  }

  void _collapseBlockquoteGroup(
    Set<String> previousIds, {
    required String? caretNodeId,
    required int caretOffset,
    required bool convertCalloutIfMatched,
  }) {
    // Collect surviving plain blockquote nodes in document order.
    final surviving = <ParagraphNode>[];
    for (var i = 0; i < editor.document.nodeCount; i++) {
      final node = editor.document.getNodeAt(i);
      if (node != null && previousIds.contains(node.id) && _isPlainBlockquote(node)) {
        surviving.add(node as ParagraphNode);
      }
    }
    if (surviving.isEmpty) {
      return;
    }

    // Strip temporary `> ` syntax markers from every line in the group.
    for (final node in surviving) {
      if (_hasAnySyntaxMarkers(node.text)) {
        _stripSyntaxMarkersInNode(node.id, caretNodeId: caretNodeId, caretOffset: caretOffset);
      }
    }

    if (!convertCalloutIfMatched) {
      return;
    }

    // Re-read the contiguous blockquote group starting from the first surviving node.
    final groupIds = _contiguousBlockquoteIdsFor(surviving.first.id);
    if (groupIds.isEmpty) {
      return;
    }
    final groupNodes = <ParagraphNode>[
      for (final id in groupIds)
        if (editor.document.getNodeById(id) is ParagraphNode) editor.document.getNodeById(id)! as ParagraphNode,
    ];
    if (groupNodes.isEmpty) {
      return;
    }

    final firstPlain = groupNodes.first.text.toPlainText().trimRight();
    final match = _calloutHeaderPattern.firstMatch(firstPlain);
    if (match == null) {
      return;
    }

    final rawType = match.group(1) ?? "note";
    final foldMarker = match.group(2);
    final rawTitle = (match.group(3) ?? "").trim();
    final calloutType = ObsidianCalloutType.fromIdentifier(rawType);

    // Join subsequent blockquote lines into the callout body, preserving all inline attributions.
    var bodyText = AttributedText();
    for (var i = 1; i < groupNodes.length; i++) {
      if (i > 1) {
        bodyText = bodyText.copyAndAppend(AttributedText("\n"));
      }
      bodyText = bodyText.copyAndAppend(groupNodes[i].text.copy());
    }

    final requests = <EditRequest>[
      ReplaceNodeRequest(
        existingNodeId: groupNodes.first.id,
        newNode: ObsidianCalloutNode(
          id: groupNodes.first.id,
          calloutType: calloutType,
          customTitle: rawTitle.isEmpty ? null : rawTitle,
          isFoldable: foldMarker != null,
          isCollapsed: foldMarker == "-",
          text: bodyText,
        ),
      ),
      for (var i = 1; i < groupNodes.length; i++) DeleteNodeRequest(nodeId: groupNodes[i].id),
    ];

    if (caretNodeId != null && !groupIds.contains(caretNodeId)) {
      final targetNode = editor.document.getNodeById(caretNodeId);
      if (targetNode is TextNode) {
        final clamped = caretOffset.clamp(0, targetNode.text.length);
        requests.add(
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: caretNodeId, nodePosition: TextNodePosition(offset: clamped)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.contentChange,
          ),
        );
      }
    }

    editor.execute(requests);
  }

  bool _hasBlockquoteSyntaxMarker(AttributedText text) {
    if (text.isEmpty) {
      return false;
    }
    return text
        .getAttributionSpansInRange(
          attributionFilter: (a) => a is ObsidianMarkdownSyntaxAttribution && a.forStyleId == "blockquote",
          range: SpanRange(0, text.length - 1),
        )
        .isNotEmpty;
  }

  void _onSelectionChanged() {
    if (_isUpdating) {
      return;
    }
    if (!isEnabled) {
      if (_revealedNodeId != null || _revealedBlockquoteIds.isNotEmpty) {
        collapseAll();
      }
      return;
    }
    // v1.15 Initial Caret Rule: first selection placed when opening a note stays cleanly rendered.
    if (_suppressInitialCaret) {
      _suppressInitialCaret = false;
      return;
    }

    _isUpdating = true;
    try {
      final selection = editor.composer.selection;
      if (selection == null || !selection.isCollapsed) {
        if (_revealedNodeId != null || _revealedBlockquoteIds.isNotEmpty) {
          _stripAllSyntaxMarkers(preserveSelection: true);
          _revealedNodeId = null;
          _revealedBlockquoteIds = <String>{};
        }
        return;
      }

      final nodeId = selection.extent.nodeId;
      final node = editor.document.getNodeById(nodeId);
      if (node is! TextNode || selection.extent.nodePosition is! TextNodePosition) {
        if (_revealedBlockquoteIds.isNotEmpty) {
          final prevGroup = _revealedBlockquoteIds;
          _revealedBlockquoteIds = <String>{};
          _collapseBlockquoteGroup(
            prevGroup,
            caretNodeId: null,
            caretOffset: 0,
            convertCalloutIfMatched: true,
          );
        }
        if (_revealedNodeId != null) {
          _stripAllSyntaxMarkers(preserveSelection: true);
          _revealedNodeId = null;
        }
        return;
      }
      if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
        if (_revealedBlockquoteIds.isNotEmpty) {
          final prevGroup = _revealedBlockquoteIds;
          _revealedBlockquoteIds = <String>{};
          _collapseBlockquoteGroup(
            prevGroup,
            caretNodeId: nodeId,
            caretOffset: (selection.extent.nodePosition as TextNodePosition).offset,
            convertCalloutIfMatched: true,
          );
        }
        if (_revealedNodeId != null) {
          _stripAllSyntaxMarkers(preserveSelection: true);
          _revealedNodeId = null;
        }
        return;
      }

      final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;

      // Handle entering / staying in / leaving a contiguous blockquote (or callout draft) block.
      if (_isPlainBlockquote(node)) {
        final activeGroup = _contiguousBlockquoteIdsFor(nodeId);
        final activeSet = activeGroup.toSet();
        if (_revealedBlockquoteIds.isNotEmpty && _revealedBlockquoteIds.intersection(activeSet).isEmpty) {
          final prevGroup = _revealedBlockquoteIds;
          _revealedBlockquoteIds = <String>{};
          _collapseBlockquoteGroup(
            prevGroup,
            caretNodeId: nodeId,
            caretOffset: caretOffset,
            convertCalloutIfMatched: true,
          );
        }
        if (_revealedNodeId != null && !activeSet.contains(_revealedNodeId)) {
          _stripSyntaxMarkersInNode(_revealedNodeId!, caretNodeId: nodeId, caretOffset: caretOffset);
          _revealedNodeId = null;
        }
        _revealBlockquoteGroup(activeGroup, caretNodeId: nodeId, caretOffset: caretOffset);
        return;
      }

      if (_revealedBlockquoteIds.isNotEmpty) {
        final prevGroup = _revealedBlockquoteIds;
        _revealedBlockquoteIds = <String>{};
        _collapseBlockquoteGroup(
          prevGroup,
          caretNodeId: nodeId,
          caretOffset: caretOffset,
          convertCalloutIfMatched: true,
        );
        if (_revealedNodeId != null && prevGroup.contains(_revealedNodeId)) {
          _revealedNodeId = null;
        }
      }

      if (_revealedNodeId != null && _revealedNodeId != nodeId) {
        _stripSyntaxMarkersInNode(_revealedNodeId!, caretNodeId: nodeId, caretOffset: caretOffset);
        _revealedNodeId = null;
      }

      final currentNode = editor.document.getNodeById(nodeId) as TextNode?;
      if (currentNode == null) {
        return;
      }

      if (_hasAnySyntaxMarkers(currentNode.text)) {
        if (_isCaretInsideRevealedRegion(currentNode.text, caretOffset)) {
          _clearSyntaxComposerStyles();
          _revealedNodeId = nodeId;
          return;
        }
        final adjustedOffset = _stripSyntaxMarkersInNode(
          nodeId,
          caretNodeId: nodeId,
          caretOffset: caretOffset,
        );
        _revealedNodeId = null;
        _tryRevealAt(nodeId, adjustedOffset);
        return;
      }

      _tryRevealAt(nodeId, caretOffset);
    } finally {
      _isUpdating = false;
    }
  }

  void _clearSyntaxComposerStyles() {
    final syntaxStyles = editor.composer.preferences.currentAttributions
        .whereType<ObsidianMarkdownSyntaxAttribution>()
        .toSet();
    if (syntaxStyles.isNotEmpty) {
      editor.composer.preferences.removeStyles(syntaxStyles);
    }
  }

  void _tryRevealAt(String nodeId, int caretOffset) {
    final node = editor.document.getNodeById(nodeId);
    if (node is! TextNode) {
      return;
    }

    // 1. Heading `# ` prefix — in Obsidian Live Preview, `# ` stays visible in heading size
    //    whenever the caret is anywhere on the heading line (including right after typing `# `),
    //    and collapses as soon as the caret moves to another line.
    final headingLevel = obsidianHeadingLevelForNode(node);
    if (headingLevel != null) {
      final prefix = "${'#' * headingLevel} ";
      final prefixText = _createSyntaxText(prefix, "heading", isOpening: true);
      final clampedOffset = caretOffset.clamp(0, node.text.length);
      editor.execute([
        InsertAttributedTextRequest(
          DocumentPosition(nodeId: nodeId, nodePosition: const TextNodePosition(offset: 0)),
          prefixText,
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: nodeId,
              nodePosition: TextNodePosition(offset: clampedOffset + prefix.length),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.contentChange,
        ),
      ]);
      _clearSyntaxComposerStyles();
      _revealedNodeId = nodeId;
      return;
    }

    if (node.text.isEmpty) {
      return;
    }

    // 2. Highlight span (`==text==` or v1.14 `==🔴text==`).
    final highlightSpans = node.text.getAttributionSpansInRange(
      attributionFilter: (a) => a is ObsidianHighlightAttribution,
      range: SpanRange(0, node.text.length - 1),
    );
    for (final span in highlightSpans) {
      if (caretOffset < span.start || caretOffset > span.end + 1) {
        continue;
      }
      final attr = span.attribution as ObsidianHighlightAttribution;
      final openPrefix = "==${attr.color.emoji}";
      const closeSuffix = "==";
      _insertPairDelimiters(
        nodeId: nodeId,
        spanStart: span.start,
        spanEndInclusive: span.end,
        openPrefix: openPrefix,
        closeSuffix: closeSuffix,
        styleId: attr.id,
        caretOffset: caretOffset,
      );
      return;
    }

    // 3. Footnote reference (`[1]` reveals raw `[^1]` when caret enters).
    final footnoteSpans = node.text.getAttributionSpansInRange(
      attributionFilter: (a) => a is ObsidianFootnoteRefAttribution,
      range: SpanRange(0, node.text.length - 1),
    );
    for (final span in footnoteSpans) {
      if (caretOffset < span.start || caretOffset > span.end + 1) {
        continue;
      }
      final spanPlain = node.text.toPlainText().substring(span.start, span.end + 1);
      if (spanPlain.startsWith("[") && !spanPlain.startsWith("[^")) {
        final caretSyntax = _createSyntaxText("^", "footnote", isOpening: true);
        final insertAt = span.start + 1;
        final newCaretOffset = caretOffset > span.start ? caretOffset + 1 : caretOffset;
        editor.execute([
          InsertAttributedTextRequest(
            DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: insertAt)),
            caretSyntax,
          ),
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: newCaretOffset)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.contentChange,
          ),
        ]);
        _clearSyntaxComposerStyles();
        _revealedNodeId = nodeId;
      }
      return;
    }

    // 4. Internal wikilinks (`[[Note]]`, `[[Note#Heading]]`, `[[Note#^block]]`, `[[Note|Alias]]`).
    // Only reveal when the caret is placed within the link text (`span.start..span.end`) so a
    // freshly confirmed autocomplete link with the caret sitting right after it stays rendered.
    final wikiSpans = node.text.getAttributionSpansInRange(
      attributionFilter: (a) => a is ObsidianWikiLinkAttribution,
      range: SpanRange(0, node.text.length - 1),
    );
    for (final span in wikiSpans) {
      if (caretOffset < span.start || caretOffset > span.end) {
        continue;
      }
      final attr = span.attribution as ObsidianWikiLinkAttribution;
      final rawInner = attr.rawLinkSyntax;
      final currentPlain = node.text.toPlainText().substring(span.start, span.end + 1);
      if (currentPlain == rawInner) {
        _insertPairDelimiters(
          nodeId: nodeId,
          spanStart: span.start,
          spanEndInclusive: span.end,
          openPrefix: "[[",
          closeSuffix: "]]",
          styleId: attr.id,
          caretOffset: caretOffset,
        );
        _clearSyntaxComposerStyles();
        return;
      }

      final openText = _createSyntaxText("[[", attr.id, isOpening: true);
      final innerText = AttributedText(
        rawInner,
        AttributedSpans(
          attributions: [
            if (rawInner.isNotEmpty) ...[
              SpanMarker(attribution: attr, offset: 0, markerType: SpanMarkerType.start),
              SpanMarker(attribution: attr, offset: rawInner.length - 1, markerType: SpanMarkerType.end),
            ],
          ],
        ),
      );
      final closeText = _createSyntaxText("]]", attr.id, isOpening: false);
      final combined = openText.copyAndAppend(innerText).copyAndAppend(closeText);
      final rel = (caretOffset - span.start).clamp(0, rawInner.length);
      final newCaretOffset = span.start + 2 + rel;

      editor.execute([
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: span.start)),
            extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: span.end + 1)),
          ),
        ),
        InsertAttributedTextRequest(
          DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: span.start)),
          combined,
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: newCaretOffset)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.contentChange,
        ),
      ]);
      _clearSyntaxComposerStyles();
      _revealedNodeId = nodeId;
      return;
    }

    // 5. Standard inline formatting spans (`**`, `*`, `~~`, `` ` ``).
    final matching = <(_RevealSpec, AttributionSpan)>[];
    for (final spec in _revealSpecs) {
      final spans = node.text.getAttributionSpansInRange(
        attributionFilter: (a) => a == spec.attribution,
        range: SpanRange(0, node.text.length - 1),
      );
      for (final span in spans) {
        if (caretOffset < span.start || caretOffset > span.end + 1) {
          continue;
        }
        matching.add((spec, span));
        break;
      }
    }
    if (matching.isEmpty) {
      return;
    }

    matching.sort((a, b) => (a.$2.end - a.$2.start).compareTo(b.$2.end - b.$2.start));
    final primarySpan = matching.first.$2;
    final specsToReveal = matching
        .where((m) => m.$2.start == primarySpan.start && m.$2.end == primarySpan.end)
        .map((m) => m.$1)
        .toList();

    final openPrefix = specsToReveal.map((s) => s.delimiter).join();
    final closeSuffix = specsToReveal.reversed.map((s) => s.delimiter).join();
    _insertPairDelimiters(
      nodeId: nodeId,
      spanStart: primarySpan.start,
      spanEndInclusive: primarySpan.end,
      openPrefix: openPrefix,
      closeSuffix: closeSuffix,
      styleId: specsToReveal.first.attribution.id,
      caretOffset: caretOffset,
    );
  }

  void _insertPairDelimiters({
    required String nodeId,
    required int spanStart,
    required int spanEndInclusive,
    required String openPrefix,
    required String closeSuffix,
    required String styleId,
    required int caretOffset,
  }) {
    final openText = _createSyntaxText(openPrefix, styleId, isOpening: true);
    final closeText = _createSyntaxText(closeSuffix, styleId, isOpening: false);
    final insertEndPos = spanEndInclusive + 1;
    final newCaretOffset = caretOffset == insertEndPos
        ? caretOffset + openPrefix.length + closeSuffix.length
        : caretOffset + openPrefix.length;

    editor.execute([
      InsertAttributedTextRequest(
        DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: insertEndPos)),
        closeText,
      ),
      InsertAttributedTextRequest(
        DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: spanStart)),
        openText,
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: newCaretOffset)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);
    _revealedNodeId = nodeId;
  }

  AttributedText _createSyntaxText(String delim, String styleId, {required bool isOpening}) {
    final attr = ObsidianMarkdownSyntaxAttribution(forStyleId: styleId, isOpening: isOpening);
    return AttributedText(
      delim,
      AttributedSpans(
        attributions: [
          SpanMarker(attribution: attr, offset: 0, markerType: SpanMarkerType.start),
          SpanMarker(attribution: attr, offset: delim.length - 1, markerType: SpanMarkerType.end),
        ],
      ),
    );
  }

  bool _hasAnySyntaxMarkers(AttributedText text) {
    if (text.isEmpty) {
      return false;
    }
    return text
        .getAttributionSpansInRange(
          attributionFilter: (a) => a is ObsidianMarkdownSyntaxAttribution,
          range: SpanRange(0, text.length - 1),
        )
        .isNotEmpty;
  }

  bool _isCaretInsideRevealedRegion(AttributedText text, int caretOffset) {
    final syntaxSpans = text
        .getAttributionSpansInRange(
          attributionFilter: (a) => a is ObsidianMarkdownSyntaxAttribution,
          range: SpanRange(0, text.length - 1),
        )
        .toList();
    if (syntaxSpans.isEmpty) {
      return false;
    }
    final isHeadingReveal = syntaxSpans.any(
      (s) => (s.attribution as ObsidianMarkdownSyntaxAttribution).forStyleId == "heading",
    );
    if (isHeadingReveal) {
      return caretOffset >= 0 && caretOffset <= text.length;
    }
    final isFootnoteReveal = syntaxSpans.any(
      (s) => (s.attribution as ObsidianMarkdownSyntaxAttribution).forStyleId == "footnote",
    );
    if (isFootnoteReveal) {
      final refSpans = text
          .getAttributionSpansInRange(
            attributionFilter: (a) => a is ObsidianFootnoteRefAttribution,
            range: SpanRange(0, text.length - 1),
          )
          .toList();
      if (refSpans.isNotEmpty) {
        final s = syntaxSpans.first;
        var minStart = s.start;
        var maxEnd = s.end;
        for (final ref in refSpans) {
          if (ref.end == s.start - 1 && ref.start < minStart) {
            minStart = ref.start;
          }
          if (ref.start == s.end + 1 && ref.end > maxEnd) {
            maxEnd = ref.end;
          }
        }
        return caretOffset >= minStart && caretOffset <= maxEnd + 1;
      }
    }
    final minStart = syntaxSpans.map((s) => s.start).reduce((a, b) => a < b ? a : b);
    final maxEnd = syntaxSpans.map((s) => s.end).reduce((a, b) => a > b ? a : b);
    return caretOffset >= minStart && caretOffset <= maxEnd + 1;
  }

  void _stripAllSyntaxMarkers({required bool preserveSelection}) {
    final selection = editor.composer.selection;
    final caretNodeId = preserveSelection && selection != null ? selection.extent.nodeId : null;
    final caretOffset = preserveSelection && selection != null && selection.extent.nodePosition is TextNodePosition
        ? (selection.extent.nodePosition as TextNodePosition).offset
        : 0;

    for (final node in editor.document) {
      if (node is TextNode && _hasAnySyntaxMarkers(node.text)) {
        _stripSyntaxMarkersInNode(node.id, caretNodeId: caretNodeId, caretOffset: caretOffset);
      }
    }
  }

  int _stripSyntaxMarkersInNode(
    String nodeId, {
    required String? caretNodeId,
    required int caretOffset,
  }) {
    final node = editor.document.getNodeById(nodeId);
    if (node is! TextNode || node.text.isEmpty) {
      return caretOffset;
    }
    final spans = node.text
        .getAttributionSpansInRange(
          attributionFilter: (a) => a is ObsidianMarkdownSyntaxAttribution,
          range: SpanRange(0, node.text.length - 1),
        )
        .toList()
      ..sort((a, b) => b.start.compareTo(a.start));
    if (spans.isEmpty) {
      return caretOffset;
    }

    // Re-render revealed internal wikilink spans (`[[Note#Heading]]`, `[[Note|Alias]]`, etc.)
    // back to their clean Live Preview display text when the caret exits.
    AttributionSpan? wikiOpen;
    AttributionSpan? wikiClose;
    for (final span in spans) {
      final attr = span.attribution as ObsidianMarkdownSyntaxAttribution;
      if (!attr.forStyleId.startsWith("obsidian_wikilink_")) {
        continue;
      }
      if (attr.isOpening) {
        wikiOpen = span;
      } else {
        wikiClose = span;
      }
    }
    if (wikiOpen != null && wikiClose != null && wikiOpen.end < wikiClose.start) {
      final rawInner = node.text.toPlainText().substring(wikiOpen.end + 1, wikiClose.start);
      final existingWiki = wikiOpen.end + 1 < wikiClose.start
          ? node.text
              .getAttributionSpansInRange(
                attributionFilter: (a) => a is ObsidianWikiLinkAttribution,
                range: SpanRange(wikiOpen.end + 1, wikiClose.start - 1),
              )
              .map((s) => s.attribution as ObsidianWikiLinkAttribution)
              .firstOrNull
          : null;
      final parsed = ObsidianWikiLinkReaction.parseWikiLinkInner(
        rawInner,
        noteTitleExists: noteTitleExists ?? (_) => existingWiki?.isResolved ?? true,
      );
      if (parsed.display.isNotEmpty) {
        final display = parsed.display;
        final attr = parsed.attribution;
        final styled = AttributedText(
          display,
          AttributedSpans(
            attributions: [
              SpanMarker(attribution: attr, offset: 0, markerType: SpanMarkerType.start),
              SpanMarker(attribution: attr, offset: display.length - 1, markerType: SpanMarkerType.end),
            ],
          ),
        );
        final oldRangeLen = (wikiClose.end + 1) - wikiOpen.start;
        final delta = display.length - oldRangeLen;
        var adjustedOffset = caretOffset;
        if (caretNodeId == nodeId) {
          if (adjustedOffset > wikiClose.end + 1) {
            adjustedOffset += delta;
          } else if (adjustedOffset > wikiOpen.start) {
            adjustedOffset = wikiOpen.start + display.length;
          }
        }
        final requests = <EditRequest>[
          DeleteContentRequest(
            documentRange: DocumentSelection(
              base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: wikiOpen.start)),
              extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: wikiClose.end + 1)),
            ),
          ),
          InsertAttributedTextRequest(
            DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: wikiOpen.start)),
            styled,
          ),
        ];
        if (caretNodeId != null) {
          final targetNode = editor.document.getNodeById(caretNodeId);
          if (targetNode is TextNode) {
            final maxLen = caretNodeId == nodeId
                ? (node.text.length + delta).clamp(0, node.text.length + display.length)
                : targetNode.text.length;
            final clamped = adjustedOffset.clamp(0, maxLen);
            requests.add(
              ChangeSelectionRequest(
                DocumentSelection.collapsed(
                  position: DocumentPosition(nodeId: caretNodeId, nodePosition: TextNodePosition(offset: clamped)),
                ),
                SelectionChangeType.placeCaret,
                SelectionReason.contentChange,
              ),
            );
            adjustedOffset = clamped;
          }
        }
        editor.execute(requests);
        return adjustedOffset;
      }
    }

    var adjustedOffset = caretOffset;
    final requests = <EditRequest>[];
    for (final span in spans) {
      final length = span.end - span.start + 1;
      requests.add(
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: span.start)),
            extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: span.end + 1)),
          ),
        ),
      );
      if (caretNodeId != nodeId) {
        continue;
      }
      if (adjustedOffset > span.end + 1) {
        adjustedOffset -= length;
      } else if (adjustedOffset > span.start) {
        adjustedOffset = span.start;
      }
    }

    if (caretNodeId != null) {
      final targetNode = editor.document.getNodeById(caretNodeId);
      if (targetNode is TextNode) {
        final maxLen = caretNodeId == nodeId
            ? (node.text.length - spans.fold<int>(0, (acc, s) => acc + (s.end - s.start + 1))).clamp(0, node.text.length)
            : targetNode.text.length;
        final clamped = adjustedOffset.clamp(0, maxLen);
        requests.add(
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: caretNodeId, nodePosition: TextNodePosition(offset: clamped)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.contentChange,
          ),
        );
        adjustedOffset = clamped;
      }
    }

    editor.execute(requests);
    return adjustedOffset;
  }
}

class _RevealSpec {
  const _RevealSpec({required this.attribution, required this.delimiter});

  final Attribution attribution;
  final String delimiter;
}
