import "package:slack/infrastructure/editor/document/slack_attributions.dart";
import "package:slack/infrastructure/editor/document/slack_mrkdwn_serializer.dart";
import "package:super_editor/super_editor.dart";

/// Builds Slack's live WYSIWYG [EditReaction] pipeline (`ux_behaviors.md` §2).
///
/// Automatically disabled when [isMarkupMode] returns `true` or while the caret
/// is inside a fenced code block (`ParagraphNode` with `blockType == codeAttribution`).
List<EditReaction> buildSlackEditReactions({
  required bool Function() isMarkupMode,
}) {
  return [
    _SlackGuardedReaction(
      isMarkupMode: isMarkupMode,
      inner: const _SlackBlockPrefixReaction(),
    ),
    _SlackGuardedReaction(
      isMarkupMode: isMarkupMode,
      inner: const _SlackInlineSyntaxReaction(),
    ),
    _SlackGuardedReaction(
      isMarkupMode: isMarkupMode,
      inner: const _SlackEmojiShortcodeReaction(),
    ),
    _SlackGuardedReaction(
      isMarkupMode: isMarkupMode,
      inner: const _SlackHexColorReaction(),
    ),
  ];
}

class _SlackGuardedReaction extends EditReaction {
  const _SlackGuardedReaction({
    required this.isMarkupMode,
    required this.inner,
  });

  final bool Function() isMarkupMode;
  final EditReaction inner;

  bool _isCodeBlock(Document document, String nodeId) {
    final node = document.getNodeById(nodeId);
    return node is ParagraphNode &&
        node.getMetadataValue(NodeMetadata.blockType) == codeAttribution;
  }

  @override
  void react(
    EditContext editorContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList,
  ) {
    if (isMarkupMode()) {
      return;
    }
    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection != null && _isCodeBlock(document, selection.extent.nodeId)) {
      return;
    }
    inner.react(editorContext, requestDispatcher, changeList);
  }
}

/// Live block-prefix triggers:
/// - `> ` -> Blockquote
/// - `* ` or `- ` -> Bulleted list
/// - `1. ` -> Ordered list
/// - `# `, `## `, `### ` -> Big / Medium / Small headings
/// - ```` ``` ```` + space -> Fenced code block
class _SlackBlockPrefixReaction extends EditReaction {
  static final _codeFencePrefix = RegExp(r"^```([A-Za-z0-9_+\-#]*)\s$");
  static final _blockquotePrefix = RegExp(r"^>\s$");
  static final _bulletPrefix = RegExp(r"^[-*]\s$");
  static final _orderedPrefix = RegExp(r"^1\.\s$");
  static final _headingPrefix = RegExp(r"^(#{1,3})\s$");

  const _SlackBlockPrefixReaction();

  @override
  void react(
    EditContext editorContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList,
  ) {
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
    if (node is! ParagraphNode) {
      return;
    }
    final blockType = node.getMetadataValue(NodeMetadata.blockType);
    if (blockType != null && blockType != paragraphAttribution) {
      return;
    }

    final plain = node.text.toPlainText();
    final pos = selection.extent.nodePosition;
    if (pos is! TextNodePosition || pos.offset > plain.length) {
      return;
    }
    final prefix = plain.substring(0, pos.offset);

    // 1. Code fence ```
    final fenceMatch = _codeFencePrefix.firstMatch(prefix);
    if (fenceMatch != null) {
      final lang = (fenceMatch.group(1) ?? "").trim();
      final remainder = node.text.copy().removeRegion(startOffset: 0, endOffset: pos.offset);
      requestDispatcher.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: ParagraphNode(
            id: node.id,
            text: remainder,
            metadata: {
              NodeMetadata.blockType: codeAttribution,
              if (lang.isNotEmpty) slackCodeLanguageMetadataKey: lang,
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
      return;
    }

    // 2. Blockquote >
    if (_blockquotePrefix.hasMatch(prefix)) {
      final remainder = node.text.copy().removeRegion(startOffset: 0, endOffset: pos.offset);
      requestDispatcher.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: ParagraphNode(
            id: node.id,
            text: remainder,
            metadata: const {NodeMetadata.blockType: blockquoteAttribution},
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
      return;
    }

    // 3. Bulleted list (*  or - )
    if (_bulletPrefix.hasMatch(prefix)) {
      final remainder = node.text.copy().removeRegion(startOffset: 0, endOffset: pos.offset);
      requestDispatcher.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: ListItemNode.unordered(id: node.id, text: remainder),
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
      return;
    }

    // 4. Ordered list (1. )
    if (_orderedPrefix.hasMatch(prefix)) {
      final remainder = node.text.copy().removeRegion(startOffset: 0, endOffset: pos.offset);
      requestDispatcher.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: ListItemNode.ordered(id: node.id, text: remainder),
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
      return;
    }

    // 5. Headings (# / ## / ### )
    final headingMatch = _headingPrefix.firstMatch(prefix);
    if (headingMatch != null) {
      final level = headingMatch.group(1)!.length;
      final blockAttr = switch (level) {
        1 => header1Attribution,
        2 => header2Attribution,
        _ => header3Attribution,
      };
      final remainder = node.text.copy().removeRegion(startOffset: 0, endOffset: pos.offset);
      requestDispatcher.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: ParagraphNode(
            id: node.id,
            text: remainder,
            metadata: {NodeMetadata.blockType: blockAttr},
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
}

/// Live WYSIWYG inline delimiter triggers (`ux_behaviors.md` §2):
/// - `**text**` or `*text*` -> Bold
/// - `_text_` -> Italic
/// - `~text~` -> Strikethrough (note: `~~text~~` stays literal on typing per Slack behavior!)
/// - `` `text` `` -> Inline Code
/// - Bare `https://... ` -> Auto-linked URL
class _SlackInlineSyntaxReaction extends EditReaction {
  static final _doubleBold = RegExp(r"(?:^|(?<=\s))\*\*([^*\n]+)\*\*$");
  static final _singleBold = RegExp(r"(?:^|(?<=\s))\*([^*\n]+)\*$");
  static final _italic = RegExp(r"(?:^|(?<=\s))_([^_\n]+)_$");
  static final _singleStrike = RegExp(r"(?:^|(?<=\s))~([^~\n]+)~$");
  static final _inlineCode = RegExp(r"`([^`\n]+)`$");
  static final _trailingUrl = RegExp(r"(https?://[^\s<>()]+)\s$");

  const _SlackInlineSyntaxReaction();

  @override
  void react(
    EditContext editorContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList,
  ) {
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
    if (node is! TextNode) {
      return;
    }
    final pos = selection.extent.nodePosition;
    if (pos is! TextNodePosition || pos.offset <= 1 || pos.offset > node.text.length) {
      return;
    }

    final beforeCaret = node.text.toPlainText().substring(0, pos.offset);

    // 1. Bare URL followed by space -> auto-hyperlink
    final urlMatch = _trailingUrl.firstMatch(beforeCaret);
    if (urlMatch != null) {
      final url = urlMatch.group(1)!;
      final urlStart = urlMatch.start;
      final urlEnd = urlStart + url.length;
      final alreadyLinked =
          node.text.getAllAttributionsAt(urlStart).any((a) => a is LinkAttribution);
      if (!alreadyLinked) {
        final uri = Uri.tryParse(url);
        if (uri != null) {
          requestDispatcher.execute([
            AddTextAttributionsRequest(
              documentRange: DocumentRange(
                start: DocumentPosition(
                  nodeId: node.id,
                  nodePosition: TextNodePosition(offset: urlStart),
                ),
                end: DocumentPosition(
                  nodeId: node.id,
                  nodePosition: TextNodePosition(offset: urlEnd),
                ),
              ),
              attributions: {LinkAttribution.fromUri(uri)},
            ),
          ]);
          composer.preferences.clearStyles();
          return;
        }
      }
    }

    // 2. Inline delimiters: `code`, **bold**, *bold*, _italic_, ~strike~
    final matchers = <(RegExp, Attribution, int)>[
      (_inlineCode, codeAttribution, 1),
      (_doubleBold, boldAttribution, 2),
      (_singleBold, boldAttribution, 1),
      (_italic, italicsAttribution, 1),
      (_singleStrike, strikethroughAttribution, 1),
    ];

    for (final (pattern, attribution, delimLen) in matchers) {
      final match = pattern.firstMatch(beforeCaret);
      if (match == null) {
        continue;
      }
      final innerText = match.group(1)!;
      if (innerText.trim().isEmpty) {
        continue;
      }
      // Slack rule: single-tilde `~text~` converts, double-tilde `~~text~~` stays literal on typing!
      if (attribution == strikethroughAttribution &&
          match.start > 0 &&
          beforeCaret[match.start - 1] == "~") {
        continue;
      }
      // Don't double-trigger single `*` if preceded by `*`
      if (attribution == boldAttribution &&
          delimLen == 1 &&
          match.start > 0 &&
          beforeCaret[match.start - 1] == "*") {
        continue;
      }

      final startOffset = match.start;
      final endOffset = match.end;
      final newCaretOffset = startOffset + innerText.length;

      requestDispatcher.execute([
        DeleteContentRequest(
          documentRange: DocumentRange(
            start: DocumentPosition(
              nodeId: node.id,
              nodePosition: TextNodePosition(offset: startOffset),
            ),
            end: DocumentPosition(
              nodeId: node.id,
              nodePosition: TextNodePosition(offset: endOffset),
            ),
          ),
        ),
        InsertTextRequest(
          documentPosition: DocumentPosition(
            nodeId: node.id,
            nodePosition: TextNodePosition(offset: startOffset),
          ),
          textToInsert: innerText,
          attributions: {attribution},
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: node.id,
              nodePosition: TextNodePosition(offset: newCaretOffset),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.contentChange,
        ),
      ]);
      composer.preferences.clearStyles();
      return;
    }
  }
}

/// Converts typed `:shortcode:` immediately into its Unicode emoji glyph (`S11`).
class _SlackEmojiShortcodeReaction extends EditReaction {
  static final _shortcodePattern = RegExp(r":([a-z0-9_+\-]{2,}):$");

  const _SlackEmojiShortcodeReaction();

  @override
  void react(
    EditContext editorContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList,
  ) {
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
    if (node is! TextNode) {
      return;
    }
    final pos = selection.extent.nodePosition;
    if (pos is! TextNodePosition || pos.offset < 4 || pos.offset > node.text.length) {
      return;
    }

    final before = node.text.toPlainText().substring(0, pos.offset);
    final match = _shortcodePattern.firstMatch(before);
    if (match == null) {
      return;
    }
    final emoji = slackEmojiForShortcode(match.group(1)!);
    if (emoji == null) {
      return;
    }

    final startOffset = match.start;
    final endOffset = match.end;
    requestDispatcher.execute([
      DeleteContentRequest(
        documentRange: DocumentRange(
          start: DocumentPosition(
            nodeId: node.id,
            nodePosition: TextNodePosition(offset: startOffset),
          ),
          end: DocumentPosition(
            nodeId: node.id,
            nodePosition: TextNodePosition(offset: endOffset),
          ),
        ),
      ),
      InsertTextRequest(
        documentPosition: DocumentPosition(
          nodeId: node.id,
          nodePosition: TextNodePosition(offset: startOffset),
        ),
        textToInsert: emoji,
        attributions: const {},
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: node.id,
            nodePosition: TextNodePosition(offset: startOffset + emoji.length),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// Tags valid `#RRGGBB` hex tokens with [SlackHexColorAttribution] for inline swatch rendering (`S14`),
/// removing stale spans on edits and preventing the attribution from leaking onto subsequent typed text.
class _SlackHexColorReaction extends EditReaction {
  const _SlackHexColorReaction();

  @override
  void react(
    EditContext editorContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList,
  ) {
    final hasTextEdit = changeList.any(
      (e) => e is DocumentEdit && (e.change is TextInsertionEvent || e.change is TextDeletedEvent),
    );
    if (!hasTextEdit) {
      return;
    }
    final document = editorContext.find<MutableDocument>(Editor.documentKey);
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null || !selection.isCollapsed) {
      return;
    }
    final node = document.getNodeById(selection.extent.nodeId);
    if (node is! TextNode) {
      return;
    }
    if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
      return;
    }

    final plain = node.text.toPlainText();
    final requests = <EditRequest>[];

    // Remove any existing hex attributions on this node that no longer match a valid `#RRGGBB` span.
    final desiredRanges = <(int, int, SlackHexColorAttribution)>[];
    for (final m in slackHexColorRegExp.allMatches(plain)) {
      if (node.text.hasAttributionAt(m.start, attribution: codeAttribution)) {
        continue;
      }
      final color = tryParseHexColor(m.group(1)!);
      if (color == null) {
        continue;
      }
      desiredRanges.add((m.start, m.end, SlackHexColorAttribution(color)));
    }

    if (plain.isNotEmpty) {
      final existingSpans = node.text.getAttributionSpansInRange(
        attributionFilter: (a) => a is SlackHexColorAttribution,
        range: SpanRange(0, plain.length - 1),
      );
      for (final span in existingSpans) {
        final stillValid = desiredRanges.any(
          (d) => d.$1 == span.start && d.$2 == span.end + 1 && d.$3 == span.attribution,
        );
        if (!stillValid) {
          requests.add(
            RemoveTextAttributionsRequest(
              documentRange: DocumentRange(
                start: DocumentPosition(
                  nodeId: node.id,
                  nodePosition: TextNodePosition(offset: span.start),
                ),
                end: DocumentPosition(
                  nodeId: node.id,
                  nodePosition: TextNodePosition(offset: span.end + 1),
                ),
              ),
              attributions: {span.attribution},
            ),
          );
        }
      }
    }

    for (final (start, end, attr) in desiredRanges) {
      final exactMatch = node.text
          .getAttributionSpansInRange(
            attributionFilter: (a) => a == attr,
            range: SpanRange(start, end - 1),
          )
          .any((s) => s.start == start && s.end == end - 1);
      if (!exactMatch) {
        requests.add(
          AddTextAttributionsRequest(
            documentRange: DocumentRange(
              start: DocumentPosition(
                nodeId: node.id,
                nodePosition: TextNodePosition(offset: start),
              ),
              end: DocumentPosition(
                nodeId: node.id,
                nodePosition: TextNodePosition(offset: end),
              ),
            ),
            attributions: {attr},
          ),
        );
      }
    }

    if (requests.isNotEmpty) {
      requestDispatcher.execute(requests);
    }

    // Never let SlackHexColorAttribution bleed into composer preferences for subsequent typed text.
    final hexPrefs = composer.preferences.currentAttributions
        .whereType<SlackHexColorAttribution>()
        .toSet();
    if (hexPrefs.isNotEmpty) {
      composer.preferences.removeStyles(hexPrefs);
    }
  }
}
