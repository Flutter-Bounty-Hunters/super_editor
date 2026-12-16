import "package:slack/domain/slack_models.dart";
import "package:slack/infrastructure/editor/document/slack_attributions.dart";
import "package:slack/infrastructure/editor/document/slack_mrkdwn_serializer.dart";
import "package:super_editor/super_editor.dart";

/// Snapshot of active formatting toggles at the current composer selection (`S03`, `S05`).
class SlackActiveFormats {
  factory SlackActiveFormats.compute({
    required Document document,
    required DocumentComposer composer,
  }) {
    final selection = composer.selection;
    if (selection == null) {
      return const SlackActiveFormats();
    }

    final node = document.getNodeById(selection.extent.nodeId);
    final attrs = <Attribution>{};

    if (selection.isCollapsed) {
      attrs.addAll(composer.preferences.currentAttributions);
      if (attrs.isEmpty &&
          node is TextNode &&
          selection.extent.nodePosition is TextNodePosition) {
        final offset = (selection.extent.nodePosition as TextNodePosition).offset;
        final plainLen = node.text.length;
        if (plainLen > 0 && offset > 0 && offset < plainLen) {
          // Only infer span from text when caret sits strictly inside an existing span
          // (so clicking inside a word lights up its toolbar toggle, while cleared preferences
          // at the end of a freshly converted span stay off).
          final leftAttrs = node.text.getAllAttributionsAt(offset - 1);
          final rightAttrs = node.text.getAllAttributionsAt(offset);
          attrs.addAll(leftAttrs.intersection(rightAttrs));
        }
      }
    } else if (node is TextNode &&
        selection.base.nodeId == selection.extent.nodeId &&
        selection.base.nodePosition is TextNodePosition &&
        selection.extent.nodePosition is TextNodePosition) {
      final a = (selection.base.nodePosition as TextNodePosition).offset;
      final b = (selection.extent.nodePosition as TextNodePosition).offset;
      final start = a < b ? a : b;
      final end = a < b ? b : a;
      if (end > start && node.text.isNotEmpty) {
        final clampedStart = start.clamp(0, node.text.length - 1);
        final clampedEnd = (end - 1).clamp(clampedStart, node.text.length - 1);
        var common = node.text.getAllAttributionsAt(clampedStart).toSet();
        for (var i = clampedStart + 1; i <= clampedEnd && common.isNotEmpty; i++) {
          common = common.intersection(node.text.getAllAttributionsAt(i));
        }
        attrs.addAll(common);
      }
    }

    final headingLevel = node != null ? slackHeadingLevelForNode(node) : SlackHeadingLevel.normal;
    final isBlockquote = node is ParagraphNode &&
        node.getMetadataValue(NodeMetadata.blockType) == blockquoteAttribution;
    final isCodeBlock = node is ParagraphNode &&
        node.getMetadataValue(NodeMetadata.blockType) == codeAttribution;
    final isBulletList = node is ListItemNode && node.type == ListItemType.unordered;
    final isOrderedList = node is ListItemNode && node.type == ListItemType.ordered;
    final hasLink = attrs.any((a) => a is LinkAttribution);

    return SlackActiveFormats(
      isBold: attrs.contains(boldAttribution),
      isItalic: attrs.contains(italicsAttribution),
      isUnderline: attrs.contains(underlineAttribution),
      isStrikethrough: attrs.contains(strikethroughAttribution),
      isInlineCode: attrs.contains(codeAttribution),
      hasLink: hasLink,
      headingLevel: headingLevel,
      isBlockquote: isBlockquote,
      isCodeBlock: isCodeBlock,
      isBulletList: isBulletList,
      isOrderedList: isOrderedList,
    );
  }

  const SlackActiveFormats({
    this.isBold = false,
    this.isItalic = false,
    this.isUnderline = false,
    this.isStrikethrough = false,
    this.isInlineCode = false,
    this.hasLink = false,
    this.headingLevel = SlackHeadingLevel.normal,
    this.isBlockquote = false,
    this.isCodeBlock = false,
    this.isBulletList = false,
    this.isOrderedList = false,
  });

  final bool isBold;
  final bool isItalic;
  final bool isUnderline;
  final bool isStrikethrough;
  final bool isInlineCode;
  final bool hasLink;
  final SlackHeadingLevel headingLevel;
  final bool isBlockquote;
  final bool isCodeBlock;
  final bool isBulletList;
  final bool isOrderedList;
}

/// High-level Slack editor formatting helpers executed via `Editor.execute(...)`.
abstract final class SlackEditorCommands {
  /// Toggles an inline attribution (`bold`, `italics`, `underline`, `strikethrough`, `code`).
  static void toggleInlineAttribution(
    Editor editor,
    DocumentComposer composer,
    Attribution attribution,
  ) {
    final selection = composer.selection;
    if (selection == null) {
      return;
    }
    if (selection.isCollapsed) {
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

  /// Sets the current paragraph or list block to a Slack heading tier (`Normal`, `Big`, `Medium`, `Small`).
  static void setHeadingLevel(
    Editor editor,
    Document document,
    DocumentComposer composer,
    SlackHeadingLevel level,
  ) {
    final selection = composer.selection;
    if (selection == null) {
      return;
    }
    final node = document.getNodeById(selection.extent.nodeId);
    if (node == null) {
      return;
    }
    final targetBlockAttr = slackBlockAttributionForHeading(level);
    if (node is ParagraphNode) {
      editor.execute([
        ChangeParagraphBlockTypeRequest(
          nodeId: node.id,
          blockType: targetBlockAttr,
        ),
      ]);
      return;
    }
    if (node is ListItemNode) {
      editor.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: ParagraphNode(
            id: node.id,
            text: node.text.copy(),
            metadata: {NodeMetadata.blockType: targetBlockAttr},
          ),
        ),
        ChangeSelectionRequest(
          selection,
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
    }
  }

  /// Toggles blockquote (`⌘⇧9`, `S05`) on the current block.
  static void toggleBlockquote(
    Editor editor,
    Document document,
    DocumentComposer composer,
  ) {
    final selection = composer.selection;
    if (selection == null) {
      return;
    }
    final node = document.getNodeById(selection.extent.nodeId);
    if (node is ParagraphNode) {
      final isQuote = node.getMetadataValue(NodeMetadata.blockType) == blockquoteAttribution;
      editor.execute([
        ChangeParagraphBlockTypeRequest(
          nodeId: node.id,
          blockType: isQuote ? paragraphAttribution : blockquoteAttribution,
        ),
      ]);
      return;
    }
    if (node is ListItemNode) {
      editor.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: ParagraphNode(
            id: node.id,
            text: node.text.copy(),
            metadata: const {NodeMetadata.blockType: blockquoteAttribution},
          ),
        ),
        ChangeSelectionRequest(
          selection,
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
    }
  }

  /// Toggles fenced code block (`⌘⌥⇧C`, `S05`) on the current block.
  static void toggleCodeBlock(
    Editor editor,
    Document document,
    DocumentComposer composer,
  ) {
    final selection = composer.selection;
    if (selection == null) {
      return;
    }
    final node = document.getNodeById(selection.extent.nodeId);
    if (node is ParagraphNode) {
      final isCode = node.getMetadataValue(NodeMetadata.blockType) == codeAttribution;
      editor.execute([
        ChangeParagraphBlockTypeRequest(
          nodeId: node.id,
          blockType: isCode ? paragraphAttribution : codeAttribution,
        ),
      ]);
      return;
    }
    if (node is ListItemNode) {
      editor.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: ParagraphNode(
            id: node.id,
            text: node.text.copy(),
            metadata: const {NodeMetadata.blockType: codeAttribution},
          ),
        ),
        ChangeSelectionRequest(
          selection,
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
    }
  }

  /// Toggles a bulleted (`⌘⇧8`) or ordered (`⌘⇧7`) list item on the current block.
  static void toggleList(
    Editor editor,
    Document document,
    DocumentComposer composer, {
    required ListItemType type,
  }) {
    final selection = composer.selection;
    if (selection == null) {
      return;
    }
    final node = document.getNodeById(selection.extent.nodeId);
    if (node is ListItemNode) {
      if (node.type == type) {
        editor.execute([
          ConvertListItemToParagraphRequest(
            nodeId: node.id,
            paragraphMetadata: const {NodeMetadata.blockType: paragraphAttribution},
          ),
        ]);
      } else {
        editor.execute([
          ChangeListItemTypeRequest(nodeId: node.id, newType: type),
        ]);
      }
      return;
    }
    if (node is ParagraphNode) {
      editor.execute([
        ConvertParagraphToListItemRequest(nodeId: node.id, type: type),
      ]);
    }
  }

  /// Inserts a horizontal divider (`=̲`, `S03`, `S05`) after the current block.
  static void insertHorizontalDivider(
    Editor editor,
    Document document,
    DocumentComposer composer,
  ) {
    final selection = composer.selection;
    final anchorId = selection?.extent.nodeId ?? document.last.id;
    final hrId = Editor.createNodeId();
    final nextParagraphId = Editor.createNodeId();
    editor.execute([
      InsertNodeAfterNodeRequest(
        existingNodeId: anchorId,
        newNode: HorizontalRuleNode(id: hrId),
      ),
      InsertNodeAfterNodeRequest(
        existingNodeId: hrId,
        newNode: ParagraphNode(id: nextParagraphId, text: AttributedText()),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: nextParagraphId,
            nodePosition: const TextNodePosition(offset: 0),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  /// Inserts or applies a hyperlink (`⌘⇧U` modal or `⌘V` URL over selection, `S05`).
  static void applyLink(
    Editor editor,
    Document document,
    DocumentComposer composer, {
    required String url,
    String? text,
  }) {
    final normalizedUrl = url.startsWith("http://") || url.startsWith("https://")
        ? url
        : "https://$url";
    final uri = Uri.tryParse(normalizedUrl);
    if (uri == null) {
      return;
    }
    final linkAttr = LinkAttribution.fromUri(uri);
    final selection = composer.selection;

    if (selection == null) {
      final last = document.last;
      if (last is TextNode) {
        final label = (text != null && text.isNotEmpty) ? text : normalizedUrl;
        final start = last.text.length;
        editor.execute([
          InsertTextRequest(
            documentPosition: DocumentPosition(
              nodeId: last.id,
              nodePosition: TextNodePosition(offset: start),
            ),
            textToInsert: label,
            attributions: {linkAttr},
          ),
        ]);
      }
      return;
    }

    if (!selection.isCollapsed && (text == null || text.isEmpty)) {
      editor.execute([
        AddTextAttributionsRequest(
          documentRange: selection,
          attributions: {linkAttr},
        ),
      ]);
      return;
    }

    final normalized = selection.normalize(document);
    final targetNodeId = normalized.start.nodeId;
    final targetOffset = normalized.start.nodePosition is TextNodePosition
        ? (normalized.start.nodePosition as TextNodePosition).offset
        : 0;
    final label = (text != null && text.isNotEmpty) ? text : normalizedUrl;

    var appendTrailingSpace = true;
    final targetNode = document.getNodeById(targetNodeId);
    if (targetNode is TextNode &&
        normalized.end.nodeId == targetNodeId &&
        normalized.end.nodePosition is TextNodePosition) {
      final endOffset = (normalized.end.nodePosition as TextNodePosition).offset;
      final plain = targetNode.text.toPlainText();
      if (endOffset < plain.length) {
        final nextChar = plain[endOffset];
        if (RegExp(r"""[\s.,!?;:)\]]""").hasMatch(nextChar)) {
          appendTrailingSpace = false;
        }
      }
    }

    final cleanRequests = <EditRequest>[
      if (!selection.isCollapsed) DeleteContentRequest(documentRange: selection),
      InsertTextRequest(
        documentPosition: DocumentPosition(
          nodeId: targetNodeId,
          nodePosition: TextNodePosition(offset: targetOffset),
        ),
        textToInsert: label,
        attributions: {linkAttr},
      ),
      if (appendTrailingSpace)
        InsertTextRequest(
          documentPosition: DocumentPosition(
            nodeId: targetNodeId,
            nodePosition: TextNodePosition(offset: targetOffset + label.length),
          ),
          textToInsert: " ",
          attributions: const {},
        ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: targetNodeId,
            nodePosition: TextNodePosition(
              offset: targetOffset + label.length + (appendTrailingSpace ? 1 : 0),
            ),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ];
    editor.execute(cleanRequests);
    composer.preferences.clearStyles();
  }

  /// Replaces an active trigger token (e.g., `@al`, `#eng`, `:roc`) with an atomic styled chip or emoji.
  static void replaceTriggerRange({
    required Editor editor,
    required String nodeId,
    required int startOffset,
    required int endOffset,
    required String insertionText,
    Set<Attribution> attributions = const {},
    bool appendSpace = true,
  }) {
    final range = DocumentRange(
      start: DocumentPosition(
        nodeId: nodeId,
        nodePosition: TextNodePosition(offset: startOffset),
      ),
      end: DocumentPosition(
        nodeId: nodeId,
        nodePosition: TextNodePosition(offset: endOffset),
      ),
    );
    final afterTokenOffset = startOffset + insertionText.length;
    editor.execute([
      DeleteContentRequest(documentRange: range),
      InsertTextRequest(
        documentPosition: DocumentPosition(
          nodeId: nodeId,
          nodePosition: TextNodePosition(offset: startOffset),
        ),
        textToInsert: insertionText,
        attributions: attributions,
      ),
      if (appendSpace)
        InsertTextRequest(
          documentPosition: DocumentPosition(
            nodeId: nodeId,
            nodePosition: TextNodePosition(offset: afterTokenOffset),
          ),
          textToInsert: " ",
          attributions: const {},
        ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: nodeId,
            nodePosition: TextNodePosition(
              offset: appendSpace ? afterTokenOffset + 1 : afterTokenOffset,
            ),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  /// Returns currently selected plain text (within a single text node), or `""`.
  static String selectedPlainText(Document document, DocumentComposer composer) {
    final selection = composer.selection;
    if (selection == null || selection.isCollapsed) {
      return "";
    }
    final normalized = selection.normalize(document);
    if (normalized.start.nodeId != normalized.end.nodeId) {
      return "";
    }
    final node = document.getNodeById(normalized.start.nodeId);
    if (node is! TextNode) {
      return "";
    }
    final startPos = normalized.start.nodePosition;
    final endPos = normalized.end.nodePosition;
    if (startPos is! TextNodePosition || endPos is! TextNodePosition) {
      return "";
    }
    return node.text.toPlainText().substring(startPos.offset, endPos.offset);
  }

  /// Applies Slack's `⌘⇧F` "Apply Markdown formatting" command to the current document
  /// (converting raw `[label](url)`, `*bold*`, `_italic_`, `~strike~`, `` `code` `` in place).
  static void applyMarkdownFormattingInPlace({
    required Editor editor,
    required Document document,
    required DocumentComposer composer,
    required Map<String, SlackUser> usersByHandle,
    required Map<String, SlackChannel> channelsByName,
    String? currentUserId,
  }) {
    final raw = serializeSlackMrkdwn(document);
    final parsed = parseSlackMrkdwn(
      raw,
      usersByHandle: usersByHandle,
      channelsByName: channelsByName,
      currentUserId: currentUserId,
    );
    final requests = <EditRequest>[
      for (var i = document.nodeCount - 1; i >= 0; i--)
        DeleteNodeRequest(nodeId: document.getNodeAt(i)!.id),
    ];
    for (var i = 0; i < parsed.nodeCount; i++) {
      requests.add(InsertNodeAtIndexRequest(nodeIndex: i, newNode: parsed.getNodeAt(i)!));
    }
    final lastNode = parsed.last;
    final endOffset = lastNode is TextNode ? lastNode.text.length : 0;
    requests.add(
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: lastNode.id,
            nodePosition: TextNodePosition(offset: endOffset),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    );
    editor.execute(requests);
  }
}
