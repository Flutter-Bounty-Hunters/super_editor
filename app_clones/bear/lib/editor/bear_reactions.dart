import "package:bear/editor/bear_attributions.dart";
import "package:bear/editor/bear_rich_nodes.dart";
import "package:super_editor/super_editor.dart";

/// Wraps an [EditReaction] so it never fires while editing inside a fenced code block
/// (`ParagraphNode` with `NodeMetadata.blockType == codeAttribution`).
///
/// Prevents typing Python comments (`# comment`), CLI flags (`--flag`), arrows (`> `),
/// list markers (`- `, `1. `), or Markdown delimiters (`**bold**`) inside code blocks
/// from mutating or converting the code block.
class BearIgnoreInCodeBlockReaction extends EditReaction {
  const BearIgnoreInCodeBlockReaction(this.inner);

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

/// Converts a Markdown pipe table header row (`| A | B | `) into an editable [BearTableNode].
class BearPipeTableConversionReaction extends ParagraphPrefixConversionReaction {
  static final _pipeRowPattern = RegExp(r"^\|([^|\n]+\|){2,}\s+$");

  const BearPipeTableConversionReaction();

  @override
  RegExp get pattern => _pipeRowPattern;

  @override
  void onPrefixMatched(
    EditContext editContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList,
    ParagraphNode paragraph,
    String match,
  ) {
    final trimmed = paragraph.text.toPlainText().trim();
    final rawHeaders = trimmed.split("|").map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    if (rawHeaders.length < 2) {
      return;
    }

    final tableId = paragraph.id;
    final afterId = Editor.createNodeId();
    final table = BearTableNode(
      id: tableId,
      rows: [
        [for (final h in rawHeaders) AttributedText(h)],
        [for (var i = 0; i < rawHeaders.length; i++) AttributedText()],
        [for (var i = 0; i < rawHeaders.length; i++) AttributedText()],
      ],
    );

    requestDispatcher.execute([
      ReplaceNodeRequest(existingNodeId: tableId, newNode: table),
      InsertNodeAfterNodeRequest(
        existingNodeId: tableId,
        newNode: ParagraphNode(id: afterId, text: AttributedText()),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: tableId, nodePosition: const BearTableCellPosition(row: 1, col: 0)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// Converts `- [ ] ` or `- [x] ` (or `* [ ] `) into a [TaskNode], supporting both
/// single-shot insertion on a [ParagraphNode] and character-by-character typing
/// (where `- ` first converts the paragraph into an unordered [ListItemNode], and
/// typing `[ ] ` then upgrades it to a [TaskNode]).
class BearTodoConversionReaction extends EditReaction {
  static final _paragraphTodoPattern = RegExp(r"^\s*[-*]\s+\[([ xX])\]\s+");
  static final _listItemTodoPattern = RegExp(r"^\[([ xX])\]\s+");

  const BearTodoConversionReaction();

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
          text: node.text.copy().removeRegion(
                startOffset: 0,
                endOffset: matchLength,
              ),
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

/// Converts ```` ``` ```` or ```` ```lang ```` followed by space at paragraph start into a code block.
class BearCodeBlockConversionReaction extends ParagraphPrefixConversionReaction {
  static final _codeFencePattern = RegExp(r"^```([A-Za-z0-9_+#.-]*)\s+$");

  const BearCodeBlockConversionReaction();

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
            if (language.isNotEmpty) bearCodeLanguageMetadataKey: language,
          },
        ),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: paragraph.id,
            nodePosition: const TextNodePosition(offset: 0),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// Automatically applies [bearTagAttribution] to `#tag` and `#multi word#` spans as the user edits.
class BearTagReaction extends EditReaction {
  const BearTagReaction();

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
      final desiredRanges = <SpanRange>[
        for (final match in bearInlineTagRegExp.allMatches(plain))
          if (match.end > match.start) SpanRange(match.start, match.end - 1),
      ];

      final currentRanges = node.text.isEmpty
          ? <SpanRange>[]
          : node.text
              .getAttributionSpansInRange(
                attributionFilter: (a) => a == bearTagAttribution,
                range: SpanRange(0, node.text.length - 1),
              )
              .map((s) => SpanRange(s.start, s.end))
              .toList();

      if (_sameRanges(desiredRanges, currentRanges)) {
        continue;
      }

      if (node.text.isNotEmpty) {
        requests.add(
          RemoveTextAttributionsRequest(
            documentRange: DocumentSelection(
              base: DocumentPosition(nodeId: nodeId, nodePosition: const TextNodePosition(offset: 0)),
              extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: node.text.length)),
            ),
            attributions: {bearTagAttribution},
          ),
        );
      }

      for (final range in desiredRanges) {
        requests.add(
          AddTextAttributionsRequest(
            documentRange: DocumentSelection(
              base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: range.start)),
              extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: range.end + 1)),
            ),
            attributions: {bearTagAttribution},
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

/// Automatically styles manually typed `[[Note Title]]` and `[[Note Title/Heading]]`
/// wikilinks with muted brackets ([bearWikiBracketAttribution]) and Bear Red link text
/// ([BearWikiLinkAttribution]).
class BearWikiLinkReaction extends EditReaction {
  static final _wikiLinkRegExp = RegExp(r"\[\[([^\]\n]+)\]\]");

  const BearWikiLinkReaction();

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
      if (node is! TextNode || node.text.isEmpty) {
        continue;
      }
      if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
        continue;
      }

      final plain = node.text.toPlainText();
      final matches = _wikiLinkRegExp.allMatches(plain).toList();
      final existingWikiSpans = node.text
          .getAttributionSpansInRange(
            attributionFilter: (a) => a is BearWikiLinkAttribution || a == bearWikiBracketAttribution,
            range: SpanRange(0, node.text.length - 1),
          )
          .toList();

      if (matches.isEmpty && existingWikiSpans.isEmpty) {
        continue;
      }

      // Check if existing attributions already match every regex match cleanly.
      var alreadySynced = matches.length * 3 == existingWikiSpans.length;
      if (alreadySynced) {
        for (final match in matches) {
          final innerStart = match.start + 2;
          final innerEnd = match.end - 3;
          if (innerEnd < innerStart) {
            alreadySynced = false;
            break;
          }
          final attrs = node.text.getAllAttributionsAt(innerStart);
          if (attrs.any((a) => a is BearWikiLinkAttribution)) {
            continue;
          }
          alreadySynced = false;
          break;
        }
      }
      if (alreadySynced) {
        continue;
      }

      // Clear stale wiki attributions on this node.
      final staleAttrs = existingWikiSpans.map((s) => s.attribution).toSet();
      if (staleAttrs.isNotEmpty) {
        requests.add(
          RemoveTextAttributionsRequest(
            documentRange: DocumentSelection(
              base: DocumentPosition(nodeId: nodeId, nodePosition: const TextNodePosition(offset: 0)),
              extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: node.text.length)),
            ),
            attributions: staleAttrs,
          ),
        );
      }

      // Apply fresh bracket + BearWikiLinkAttribution spans.
      for (final match in matches) {
        final rawInner = (match.group(1) ?? "").trim();
        if (rawInner.isEmpty) {
          continue;
        }
        final parts = rawInner.split("/");
        final noteTitle = parts.first.trim();
        final heading = parts.length > 1 ? parts.sublist(1).join("/").trim() : null;
        final wikiAttr = BearWikiLinkAttribution(
          targetNoteTitle: noteTitle,
          heading: (heading != null && heading.isNotEmpty) ? heading : null,
        );

        requests
          // Opening `[[`
          ..add(
            AddTextAttributionsRequest(
              documentRange: DocumentSelection(
                base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.start)),
                extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.start + 2)),
              ),
              attributions: {bearWikiBracketAttribution},
            ),
          )
          // Inner target text
          ..add(
            AddTextAttributionsRequest(
              documentRange: DocumentSelection(
                base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.start + 2)),
                extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.end - 2)),
              ),
              attributions: {wikiAttr},
            ),
          )
          // Closing `]]`
          ..add(
            AddTextAttributionsRequest(
              documentRange: DocumentSelection(
                base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.end - 2)),
                extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: match.end)),
              ),
              attributions: {bearWikiBracketAttribution},
            ),
          );
      }
    }

    if (requests.isNotEmpty) {
      requestDispatcher.execute(requests);
    }
  }
}

/// Live upstream Markdown parser matching Bear's exact inline dialect:
/// - `**bold**` -> [boldAttribution]
/// - `_italic_` or `*italic*` -> [italicsAttribution]
/// - `~underline~` -> [bearUnderlineAttribution] (Bear Red underline)
/// - `~~strikethrough~~` -> [strikethroughAttribution]
/// - `==highlight==` -> [bearHighlightAttribution]
/// - `` `code` `` -> [codeAttribution]
/// - `[title](url)` -> [LinkAttribution]
class BearInlineMarkdownReaction extends EditReaction {
  static final _patterns = <_InlinePatternSpec>[
    _InlinePatternSpec(
      delimiter: "**",
      attribution: boldAttribution,
      regex: RegExp(r"(?<!\*)\*\*([^\*\n]+?)\*\*$"),
    ),
    _InlinePatternSpec(
      delimiter: "~~",
      attribution: strikethroughAttribution,
      regex: RegExp(r"(?<!~)~~([^~\n]+?)~~$"),
    ),
    _InlinePatternSpec(
      delimiter: "==",
      attribution: bearHighlightAttribution,
      regex: RegExp(r"(?<!=)==([^=\n]+?)==$"),
    ),
    _InlinePatternSpec(
      delimiter: "_",
      attribution: italicsAttribution,
      regex: RegExp(r"(?<!_)_([^_\n]+?)_$"),
    ),
    _InlinePatternSpec(
      delimiter: "*",
      attribution: italicsAttribution,
      regex: RegExp(r"(?<!\*)\*([^\*\n]+?)\*$"),
    ),
    _InlinePatternSpec(
      delimiter: "~",
      attribution: bearUnderlineAttribution,
      regex: RegExp(r"(?<!~)~([^~\n]+?)~$"),
    ),
    _InlinePatternSpec(
      delimiter: "`",
      attribution: codeAttribution,
      regex: RegExp(r"(?<!`)`([^`\n]+?)`$"),
    ),
  ];

  static final _linkRegex = RegExp(r"\[([^\[\]\n]+)\]\(([^\s\)\n]+)\)$");
  static final _footnoteRefRegex = RegExp(r"\[\^(\d+)\]$");

  const BearInlineMarkdownReaction();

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

    final nodeId = selection.extent.nodeId;
    final node = document.getNodeById(nodeId);
    if (node is! TextNode) {
      return;
    }
    if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
      return;
    }
    if (selection.extent.nodePosition is! TextNodePosition) {
      return;
    }

    final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;
    if (caretOffset < 3 || caretOffset > node.text.length) {
      return;
    }

    // Do not trigger if the character right before caret is already a revealed syntax token.
    if (node.text.getAllAttributionsAt(caretOffset - 1).any((a) => a is BearMarkdownSyntaxAttribution)) {
      return;
    }

    final prefix = node.text.toPlainText().substring(0, caretOffset);

    // 0. Check Markdown footnote reference `[^1]` (outside footnote definitions)
    if (node is! BearFootnoteDefinitionNode) {
      final fnMatch = _footnoteRefRegex.firstMatch(prefix);
      if (fnMatch != null) {
        final number = int.tryParse(fnMatch.group(1)!) ?? 1;
        final sup = bearSuperscriptNumber(number);
        final refAttr = BearFootnoteRefAttribution(number: number);
        final matchStart = fnMatch.start;
        final matchEnd = fnMatch.end;

        final replacement = AttributedText(
          sup,
          AttributedSpans(
            attributions: [
              SpanMarker(attribution: refAttr, offset: 0, markerType: SpanMarkerType.start),
              SpanMarker(attribution: refAttr, offset: sup.length - 1, markerType: SpanMarkerType.end),
            ],
          ),
        );

        final existingDef = document.whereType<BearFootnoteDefinitionNode>().where((d) => d.number == number).firstOrNull;
        final requests = <EditRequest>[
          DeleteContentRequest(
            documentRange: DocumentSelection(
              base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: matchStart)),
              extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: matchEnd)),
            ),
          ),
          InsertAttributedTextRequest(
            DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: matchStart)),
            replacement,
          ),
        ];

        if (existingDef == null) {
          final defId = Editor.createNodeId();
          final lastNode = document.lastOrNull;
          final defNode = BearFootnoteDefinitionNode(
            id: defId,
            number: number,
            text: AttributedText(),
          );
          if (lastNode != null) {
            requests.add(InsertNodeAfterNodeRequest(existingNodeId: lastNode.id, newNode: defNode));
          } else {
            requests.add(InsertNodeAtIndexRequest(nodeIndex: 0, newNode: defNode));
          }
          requests.add(
            ChangeSelectionRequest(
              DocumentSelection.collapsed(
                position: DocumentPosition(nodeId: defId, nodePosition: const TextNodePosition(offset: 0)),
              ),
              SelectionChangeType.placeCaret,
              SelectionReason.contentChange,
            ),
          );
        } else {
          requests.add(
            ChangeSelectionRequest(
              DocumentSelection.collapsed(
                position: DocumentPosition(
                  nodeId: nodeId,
                  nodePosition: TextNodePosition(offset: matchStart + sup.length),
                ),
              ),
              SelectionChangeType.placeCaret,
              SelectionReason.contentChange,
            ),
          );
        }

        requestDispatcher.execute(requests);
        return;
      }
    }

    // 1. Check Markdown link `[Title](url)`
    final linkMatch = _linkRegex.firstMatch(prefix);
    if (linkMatch != null) {
      final title = linkMatch.group(1)!;
      final url = linkMatch.group(2)!;
      final uri = Uri.tryParse(url.contains("://") ? url : "https://$url");
      final linkAttr = uri != null ? LinkAttribution.fromUri(uri) : LinkAttribution(url);
      final matchStart = linkMatch.start;
      final matchEnd = linkMatch.end;

      final replacement = AttributedText(
        title,
        AttributedSpans(
          attributions: [
            SpanMarker(attribution: linkAttr, offset: 0, markerType: SpanMarkerType.start),
            SpanMarker(attribution: linkAttr, offset: title.length - 1, markerType: SpanMarkerType.end),
          ],
        ),
      );

      requestDispatcher.execute([
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: matchStart)),
            extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: matchEnd)),
          ),
        ),
        InsertAttributedTextRequest(
          DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: matchStart)),
          replacement,
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: nodeId,
              nodePosition: TextNodePosition(offset: matchStart + title.length),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.contentChange,
        ),
      ]);
      return;
    }

    // 2. Check inline style delimiters
    for (final spec in _patterns) {
      final match = spec.regex.firstMatch(prefix);
      if (match == null) {
        continue;
      }

      final innerText = match.group(1)!;
      if (innerText.trim().isEmpty) {
        continue;
      }

      final matchStart = match.start;
      final matchEnd = match.end;
      final delimLen = spec.delimiter.length;

      // Preserve any existing nested attributions on the inner text.
      final styledInner = node.text.copyText(matchStart + delimLen, matchEnd - delimLen)
        ..addAttribution(spec.attribution, SpanRange(0, innerText.length - 1));

      requestDispatcher.execute([
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: matchStart)),
            extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: matchEnd)),
          ),
        ),
        InsertAttributedTextRequest(
          DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: matchStart)),
          styledInner,
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: nodeId,
              nodePosition: TextNodePosition(offset: matchStart + innerText.length),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.contentChange,
        ),
        RemoveComposerPreferenceStylesRequest({spec.attribution}),
      ]);
      return;
    }
  }
}

class _InlinePatternSpec {
  const _InlinePatternSpec({
    required this.delimiter,
    required this.attribution,
    required this.regex,
  });

  final String delimiter;
  final Attribution attribution;
  final RegExp regex;
}

/// Bear's signature **"Hide Markdown" live reveal/collapse controller** (`S01`, `C01`).
///
/// Whenever the collapsed caret enters or touches an attributed inline span
/// (`**bold**`, `_italic_`, `~underline~`, `~~strikethrough~~`, `==highlight==`, `` `code` ``),
/// this controller reveals muted gray (`#B5B5B5`) syntax delimiters around that span.
/// When the caret exits the span (or moves to another node), the delimiters cleanly collapse.
class BearMarkdownRevealController {
  static const _revealSpecs = <_RevealStyleSpec>[
    _RevealStyleSpec(attribution: boldAttribution, delimiter: "**"),
    _RevealStyleSpec(attribution: italicsAttribution, delimiter: "_"),
    _RevealStyleSpec(attribution: bearUnderlineAttribution, delimiter: "~"),
    _RevealStyleSpec(attribution: strikethroughAttribution, delimiter: "~~"),
    _RevealStyleSpec(attribution: bearHighlightAttribution, delimiter: "=="),
    _RevealStyleSpec(attribution: codeAttribution, delimiter: "`"),
  ];

  BearMarkdownRevealController({required this.editor}) {
    editor.composer.selectionNotifier.addListener(_onSelectionChanged);
  }

  final Editor editor;
  var _isUpdating = false;
  String? _revealedNodeId;

  /// Whether this controller is currently inserting or stripping transient Markdown
  /// syntax markers (as opposed to a user content edit).
  bool get isUpdating => _isUpdating;

  void dispose() {
    editor.composer.selectionNotifier.removeListener(_onSelectionChanged);
  }

  /// Collapses any currently revealed syntax markers in the document (e.g., before switching notes).
  void collapseAll() {
    if (_isUpdating) {
      return;
    }
    _isUpdating = true;
    try {
      _stripAllSyntaxMarkers(preserveSelection: false);
      _revealedNodeId = null;
    } finally {
      _isUpdating = false;
    }
  }

  void _onSelectionChanged() {
    if (_isUpdating) {
      return;
    }
    _isUpdating = true;
    try {
      final selection = editor.composer.selection;

      // Collapse on empty/expanded selection.
      if (selection == null || !selection.isCollapsed) {
        if (_revealedNodeId != null) {
          _stripAllSyntaxMarkers(preserveSelection: true);
          _revealedNodeId = null;
        }
        return;
      }

      final nodeId = selection.extent.nodeId;
      final node = editor.document.getNodeById(nodeId);
      if (node is! TextNode || selection.extent.nodePosition is! TextNodePosition) {
        if (_revealedNodeId != null) {
          _stripAllSyntaxMarkers(preserveSelection: true);
          _revealedNodeId = null;
        }
        return;
      }

      if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
        if (_revealedNodeId != null) {
          _stripAllSyntaxMarkers(preserveSelection: true);
          _revealedNodeId = null;
        }
        return;
      }

      final caretOffset = (selection.extent.nodePosition as TextNodePosition).offset;

      // If we moved into a different node, strip markers from the previous node first.
      if (_revealedNodeId != null && _revealedNodeId != nodeId) {
        _stripSyntaxMarkersInNode(_revealedNodeId!, caretNodeId: nodeId, caretOffset: caretOffset);
        _revealedNodeId = null;
      }

      // Check if caret is still inside an already-revealed region in this node.
      final currentNode = editor.document.getNodeById(nodeId) as TextNode?;
      if (currentNode == null) {
        return;
      }

      if (_hasAnySyntaxMarkers(currentNode.text)) {
        if (_isCaretInsideRevealedRegion(currentNode.text, caretOffset)) {
          _revealedNodeId = nodeId;
          return;
        }
        // Caret left the revealed span -> strip old markers and re-evaluate at the adjusted caret offset.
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

  int? _headingLevelForNode(DocumentNode node) {
    if (node is! ParagraphNode) {
      return null;
    }
    final blockType = node.getMetadataValue(NodeMetadata.blockType);
    if (blockType == header1Attribution) return 1;
    if (blockType == header2Attribution) return 2;
    if (blockType == header3Attribution) return 3;
    if (blockType == header4Attribution) return 4;
    if (blockType == header5Attribution) return 5;
    if (blockType == header6Attribution) return 6;
    return null;
  }

  void _tryRevealAt(String nodeId, int caretOffset) {
    final node = editor.document.getNodeById(nodeId);
    if (node is! TextNode || node.text.isEmpty) {
      return;
    }

    // 1. Heading Markdown prefix (`# `–`###### `) when caret is placed at offset 0.
    final headingLevel = _headingLevelForNode(node);
    if (headingLevel != null && caretOffset == 0) {
      final prefix = "${'#' * headingLevel} ";
      final prefixText = _createSyntaxText(prefix, "heading", isOpening: true);
      editor.execute([
        InsertAttributedTextRequest(
          DocumentPosition(nodeId: nodeId, nodePosition: const TextNodePosition(offset: 0)),
          prefixText,
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: nodeId,
              nodePosition: TextNodePosition(offset: prefix.length),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.contentChange,
        ),
      ]);
      _revealedNodeId = nodeId;
      return;
    }

    // 2. Find all revealable inline style spans touching caretOffset (inside or adjacent).
    final matching = <(_RevealStyleSpec, AttributionSpan)>[];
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

    // Reveal the primary (widest/outermost, then inner) matching style spans.
    // To keep marker ordering deterministic and clean, reveal the innermost style span
    // (or multiple matching spans with identical bounds, like italic+underline).
    matching.sort((a, b) => (a.$2.end - a.$2.start).compareTo(b.$2.end - b.$2.start));
    final primarySpan = matching.first.$2;
    final specsToReveal = matching
        .where((m) => m.$2.start == primarySpan.start && m.$2.end == primarySpan.end)
        .map((m) => m.$1)
        .toList();

    final openPrefix = specsToReveal.map((s) => s.delimiter).join();
    final closeSuffix = specsToReveal.reversed.map((s) => s.delimiter).join();

    final openText = _createSyntaxText(openPrefix, specsToReveal.first.attribution.id, isOpening: true);
    final closeText = _createSyntaxText(closeSuffix, specsToReveal.first.attribution.id, isOpening: false);

    final insertEndPos = primarySpan.end + 1;
    final insertStartPos = primarySpan.start;

    // Position caret: if user tapped at the right edge of the span, place caret right after
    // the closing delimiter (matching Bear S01: `my new **3D printer**|`). Otherwise shift
    // right by `openPrefix.length` so it remains on the exact same character.
    final newCaretOffset = caretOffset == insertEndPos
        ? caretOffset + openPrefix.length + closeSuffix.length
        : caretOffset + openPrefix.length;

    editor.execute([
      InsertAttributedTextRequest(
        DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: insertEndPos)),
        closeText,
      ),
      InsertAttributedTextRequest(
        DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: insertStartPos)),
        openText,
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: nodeId,
            nodePosition: TextNodePosition(offset: newCaretOffset),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);

    _revealedNodeId = nodeId;
  }

  AttributedText _createSyntaxText(String delim, String styleId, {required bool isOpening}) {
    final attr = BearMarkdownSyntaxAttribution(forStyleId: styleId, isOpening: isOpening);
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
          attributionFilter: (a) => a is BearMarkdownSyntaxAttribution,
          range: SpanRange(0, text.length - 1),
        )
        .isNotEmpty;
  }

  bool _isCaretInsideRevealedRegion(AttributedText text, int caretOffset) {
    final syntaxSpans = text
        .getAttributionSpansInRange(
          attributionFilter: (a) => a is BearMarkdownSyntaxAttribution,
          range: SpanRange(0, text.length - 1),
        )
        .toList();
    if (syntaxSpans.isEmpty) {
      return false;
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
        _stripSyntaxMarkersInNode(
          node.id,
          caretNodeId: caretNodeId,
          caretOffset: caretOffset,
        );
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
          attributionFilter: (a) => a is BearMarkdownSyntaxAttribution,
          range: SpanRange(0, node.text.length - 1),
        )
        .toList()
      ..sort((a, b) => b.start.compareTo(a.start)); // Delete right-to-left to preserve indices.

    if (spans.isEmpty) {
      return caretOffset;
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
              position: DocumentPosition(
                nodeId: caretNodeId,
                nodePosition: TextNodePosition(offset: clamped),
              ),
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

class _RevealStyleSpec {
  const _RevealStyleSpec({
    required this.attribution,
    required this.delimiter,
  });

  final Attribution attribution;
  final String delimiter;
}
