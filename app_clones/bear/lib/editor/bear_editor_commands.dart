import "dart:ui";

import "package:bear/editor/bear_attributions.dart";
import "package:bear/editor/bear_autocomplete_popovers.dart";
import "package:bear/editor/bear_callout_component.dart";
import "package:bear/editor/bear_emoji_autocomplete.dart";
import "package:bear/editor/bear_find_bar.dart";
import "package:bear/editor/bear_rich_nodes.dart";
import "package:super_editor/super_editor.dart";

/// Shared editing commands invoked by Bear's bottom Formatting Bar, Heading Gutter Menu,
/// and macOS Keyboard Shortcuts.
abstract final class BearEditorCommands {
  static Attribution headerAttributionForLevel(int level) {
    return switch (level) {
      1 => header1Attribution,
      2 => header2Attribution,
      3 => header3Attribution,
      4 => header4Attribution,
      5 => header5Attribution,
      6 => header6Attribution,
      _ => paragraphAttribution,
    };
  }

  static int? headingLevelForNode(DocumentNode node) {
    if (node is! ParagraphNode) {
      return null;
    }
    final blockType = node.getMetadataValue(NodeMetadata.blockType);
    if (blockType == header1Attribution) {
      return 1;
    }
    if (blockType == header2Attribution) {
      return 2;
    }
    if (blockType == header3Attribution) {
      return 3;
    }
    if (blockType == header4Attribution) {
      return 4;
    }
    if (blockType == header5Attribution) {
      return 5;
    }
    if (blockType == header6Attribution) {
      return 6;
    }
    return null;
  }

  /// Toggles an inline style attribution (Bold, Italic, Bear Red Underline,
  /// Strikethrough, Highlight, Inline Code) on the current selection or composer styles.
  static void toggleInlineAttribution(Editor editor, Attribution attribution) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }

    if (selection.isCollapsed) {
      editor.composer.preferences.toggleStyles({attribution});
      return;
    }

    editor.execute([
      ToggleTextAttributionsRequest(
        documentRange: selection,
        attributions: {attribution},
      ),
    ]);
  }

  /// Returns `true` if [attribution] is active at the current selection or caret.
  static bool isInlineAttributionActive(Editor editor, Attribution attribution) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return false;
    }

    if (selection.isCollapsed) {
      if (editor.composer.preferences.currentAttributions.contains(attribution)) {
        return true;
      }
      final node = editor.document.getNodeById(selection.extent.nodeId);
      if (node is TextNode && selection.extent.nodePosition is TextNodePosition) {
        final offset = (selection.extent.nodePosition as TextNodePosition).offset;
        if (offset > 0 && offset <= node.text.length) {
          return node.text.getAllAttributionsAt(offset - 1).contains(attribution);
        }
        if (offset < node.text.length) {
          return node.text.getAllAttributionsAt(offset).contains(attribution);
        }
      }
      return false;
    }

    if (editor.document.getNodeById(selection.base.nodeId) == null ||
        editor.document.getNodeById(selection.extent.nodeId) == null) {
      return false;
    }

    final normalized = selection.normalize(editor.document);
    final node = editor.document.getNodeById(normalized.start.nodeId);
    if (node is TextNode && normalized.start.nodePosition is TextNodePosition) {
      final offset = (normalized.start.nodePosition as TextNodePosition).offset;
      if (offset < node.text.length) {
        return node.text.getAllAttributionsAt(offset).contains(attribution);
      }
    }
    return false;
  }

  /// Sets or toggles Heading level (1–6) on the focused node (or a specific [nodeId]).
  /// If the node is already at [level], toggles back to a regular paragraph.
  static void setHeadingLevel(Editor editor, int level, {String? nodeId}) {
    final targetId = nodeId ?? editor.composer.selection?.extent.nodeId;
    if (targetId == null) {
      return;
    }

    final node = editor.document.getNodeById(targetId);
    if (node == null) {
      return;
    }

    final desiredBlockType = headerAttributionForLevel(level);

    if (node is ParagraphNode) {
      final currentBlockType = node.getMetadataValue(NodeMetadata.blockType);
      final nextBlockType = currentBlockType == desiredBlockType ? paragraphAttribution : desiredBlockType;
      final headingPrefixSpans = node.text.isEmpty
          ? const <AttributionSpan>[]
          : node.text
              .getAttributionSpansInRange(
                attributionFilter: (a) => a is BearMarkdownSyntaxAttribution && a.forStyleId == "heading",
                range: SpanRange(0, node.text.length - 1),
              )
              .toList()
            ..sort((a, b) => b.start.compareTo(a.start));

      final requests = <EditRequest>[
        for (final span in headingPrefixSpans)
          DeleteContentRequest(
            documentRange: DocumentSelection(
              base: DocumentPosition(nodeId: targetId, nodePosition: TextNodePosition(offset: span.start)),
              extent: DocumentPosition(nodeId: targetId, nodePosition: TextNodePosition(offset: span.end + 1)),
            ),
          ),
        ChangeParagraphBlockTypeRequest(
          nodeId: targetId,
          blockType: nextBlockType,
        ),
        if (headingPrefixSpans.isNotEmpty)
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: targetId, nodePosition: const TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
      ];
      editor.execute(requests);
      return;
    }

    if (node is TextNode) {
      editor.execute([
        ConvertTextNodeToParagraphRequest(
          nodeId: targetId,
          newMetadata: {
            NodeMetadata.blockType: desiredBlockType,
          },
        ),
      ]);
    }
  }

  /// Converts the focused node to a regular paragraph.
  static void convertToParagraph(Editor editor, {String? nodeId}) {
    final targetId = nodeId ?? editor.composer.selection?.extent.nodeId;
    if (targetId == null) {
      return;
    }
    final node = editor.document.getNodeById(targetId);
    if (node is ParagraphNode) {
      final headingPrefixSpans = node.text.isEmpty
          ? const <AttributionSpan>[]
          : node.text
              .getAttributionSpansInRange(
                attributionFilter: (a) => a is BearMarkdownSyntaxAttribution && a.forStyleId == "heading",
                range: SpanRange(0, node.text.length - 1),
              )
              .toList()
            ..sort((a, b) => b.start.compareTo(a.start));
      editor.execute([
        for (final span in headingPrefixSpans)
          DeleteContentRequest(
            documentRange: DocumentSelection(
              base: DocumentPosition(nodeId: targetId, nodePosition: TextNodePosition(offset: span.start)),
              extent: DocumentPosition(nodeId: targetId, nodePosition: TextNodePosition(offset: span.end + 1)),
            ),
          ),
        ChangeParagraphBlockTypeRequest(
          nodeId: targetId,
          blockType: paragraphAttribution,
        ),
      ]);
    } else if (node is ListItemNode) {
      editor.execute([
        ConvertListItemToParagraphRequest(nodeId: targetId),
      ]);
    } else if (node is TaskNode) {
      editor.execute([
        ConvertTaskToParagraphRequest(nodeId: targetId),
      ]);
    }
  }

  /// Toggles an unordered or ordered list item on the focused block.
  static void toggleList(Editor editor, ListItemType type) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }
    final nodeId = selection.extent.nodeId;
    final node = editor.document.getNodeById(nodeId);
    if (node == null) {
      return;
    }

    if (node is ListItemNode) {
      if (node.type == type) {
        editor.execute([
          ConvertListItemToParagraphRequest(nodeId: nodeId),
        ]);
      } else {
        editor.execute([
          ChangeListItemTypeRequest(nodeId: nodeId, newType: type),
        ]);
      }
      return;
    }

    if (node is ParagraphNode) {
      editor.execute([
        ConvertParagraphToListItemRequest(nodeId: nodeId, type: type),
      ]);
      return;
    }

    if (node is TaskNode) {
      editor.execute([
        ReplaceNodeRequest(
          existingNodeId: nodeId,
          newNode: ListItemNode(
            id: nodeId,
            itemType: type,
            indent: node.indent,
            text: node.text,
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

  /// Creates or toggles a Todo ([TaskNode]) on the focused block (`⌘T` or Formatting Bar `[✓]`).
  static void toggleTodoBlock(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }
    final nodeId = selection.extent.nodeId;
    final node = editor.document.getNodeById(nodeId);
    if (node == null) {
      return;
    }

    if (node is TaskNode) {
      editor.execute([
        ConvertTaskToParagraphRequest(nodeId: nodeId),
      ]);
      return;
    }

    if (node is ParagraphNode) {
      editor.execute([
        ConvertParagraphToTaskRequest(nodeId: nodeId),
      ]);
      return;
    }

    if (node is ListItemNode) {
      editor.execute([
        ReplaceNodeRequest(
          existingNodeId: nodeId,
          newNode: TaskNode(
            id: nodeId,
            text: node.text,
            isComplete: false,
            indent: node.indent,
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

  /// Toggles completion on the focused [TaskNode] (`⌘.`).
  static void toggleTaskCompletion(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }
    final node = editor.document.getNodeById(selection.extent.nodeId);
    if (node is TaskNode) {
      editor.execute([
        ChangeTaskCompletionRequest(
          nodeId: node.id,
          isComplete: !node.isComplete,
        ),
      ]);
    }
  }

  /// Toggles Blockquote (`⇧⌘T`).
  static void toggleBlockquote(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }
    final nodeId = selection.extent.nodeId;
    final node = editor.document.getNodeById(nodeId);
    if (node is ParagraphNode) {
      final isQuote = node.getMetadataValue(NodeMetadata.blockType) == blockquoteAttribution;
      editor.execute([
        ChangeParagraphBlockTypeRequest(
          nodeId: nodeId,
          blockType: isQuote ? paragraphAttribution : blockquoteAttribution,
        ),
      ]);
    } else if (node is TextNode) {
      editor.execute([
        ConvertTextNodeToParagraphRequest(
          nodeId: nodeId,
          newMetadata: const {NodeMetadata.blockType: blockquoteAttribution},
        ),
      ]);
    }
  }

  /// Toggles Fenced Code Block (`^⌘C`).
  static void toggleCodeBlock(Editor editor, {String language = ""}) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }
    final nodeId = selection.extent.nodeId;
    final node = editor.document.getNodeById(nodeId);
    if (node is ParagraphNode) {
      final isCode = node.getMetadataValue(NodeMetadata.blockType) == codeAttribution;
      if (isCode) {
        editor.execute([
          ChangeParagraphBlockTypeRequest(
            nodeId: nodeId,
            blockType: paragraphAttribution,
          ),
        ]);
      } else {
        editor.execute([
          ReplaceNodeRequest(
            existingNodeId: nodeId,
            newNode: ParagraphNode(
              id: nodeId,
              text: node.text,
              metadata: {
                NodeMetadata.blockType: codeAttribution,
                if (language.isNotEmpty) bearCodeLanguageMetadataKey: language,
              },
            ),
          ),
          ChangeSelectionRequest(
            selection,
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
      }
    } else if (node is TextNode) {
      editor.execute([
        ConvertTextNodeToParagraphRequest(
          nodeId: nodeId,
          newMetadata: {
            NodeMetadata.blockType: codeAttribution,
            if (language.isNotEmpty) bearCodeLanguageMetadataKey: language,
          },
        ),
      ]);
    }
  }

  /// Inserts a Horizontal Line Separator (`⌥⌘S` or `---`) after the focused node.
  static void insertHorizontalRule(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }
    final hrId = Editor.createNodeId();
    final nextParagraphId = Editor.createNodeId();
    editor.execute([
      InsertNodeAfterNodeRequest(
        existingNodeId: selection.extent.nodeId,
        newNode: HorizontalRuleNode(id: hrId),
      ),
      InsertNodeAfterNodeRequest(
        existingNodeId: hrId,
        newNode: ParagraphNode(
          id: nextParagraphId,
          text: AttributedText(),
        ),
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

  /// Applies a [LinkAttribution] to the current selection (or inserts a titled link at the caret).
  static void applyLink(
    Editor editor, {
    required String title,
    required String url,
  }) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }

    final trimmedUrl = url.trim();
    final trimmedTitle = title.trim();

    // Clearing URL unlinks the selected range back to plain text (per Bear UX spec).
    if (trimmedUrl.isEmpty) {
      if (!selection.isCollapsed) {
        final node = editor.document.getNodeById(selection.extent.nodeId);
        if (node is TextNode) {
          final normalized = selection.normalize(editor.document);
          final start = (normalized.start.nodePosition as TextNodePosition).offset;
          final end = (normalized.end.nodePosition as TextNodePosition).offset;
          final existingLinks = node.text
              .getAttributionSpansInRange(
                attributionFilter: (a) => a is LinkAttribution,
                range: SpanRange(start, (end - 1).clamp(start, node.text.length - 1)),
              )
              .map((s) => s.attribution)
              .toSet();
          if (existingLinks.isNotEmpty) {
            editor.execute([
              RemoveTextAttributionsRequest(
                documentRange: selection,
                attributions: existingLinks,
              ),
            ]);
          }
        }
      }
      return;
    }

    final uri = Uri.tryParse(trimmedUrl.contains("://") ? trimmedUrl : "https://$trimmedUrl");
    final linkAttr = uri != null ? LinkAttribution.fromUri(uri) : LinkAttribution(trimmedUrl);
    final label = trimmedTitle.isNotEmpty ? trimmedTitle : trimmedUrl;

    if (selection.isCollapsed) {
      final styled = AttributedText(
        label,
        AttributedSpans(
          attributions: [
            SpanMarker(attribution: linkAttr, offset: 0, markerType: SpanMarkerType.start),
            SpanMarker(attribution: linkAttr, offset: label.length - 1, markerType: SpanMarkerType.end),
          ],
        ),
      );
      editor.execute([
        InsertStyledTextAtCaretRequest(styled),
      ]);
      return;
    }

    final normalized = selection.normalize(editor.document);
    final startNode = editor.document.getNodeById(normalized.start.nodeId);
    if (startNode is! TextNode || normalized.start.nodeId != normalized.end.nodeId) {
      editor.execute([
        AddTextAttributionsRequest(
          documentRange: selection,
          attributions: {linkAttr},
        ),
      ]);
      return;
    }

    final startOffset = (normalized.start.nodePosition as TextNodePosition).offset;
    final endOffset = (normalized.end.nodePosition as TextNodePosition).offset;
    final currentText = startNode.text.toPlainText().substring(startOffset, endOffset);

    if (currentText == label) {
      editor.execute([
        AddTextAttributionsRequest(
          documentRange: selection,
          attributions: {linkAttr},
        ),
      ]);
    } else {
      final styled = AttributedText(
        label,
        AttributedSpans(
          attributions: [
            SpanMarker(attribution: linkAttr, offset: 0, markerType: SpanMarkerType.start),
            SpanMarker(attribution: linkAttr, offset: label.length - 1, markerType: SpanMarkerType.end),
          ],
        ),
      );
      editor.execute([
        DeleteContentRequest(documentRange: selection),
        InsertStyledTextAtCaretRequest(styled),
      ]);
    }
  }

  /// Inserts an editable [BearTableNode] after the focused node (`⌥⌘T` or Formatting Bar Grid icon).
  static String insertTable(
    Editor editor, {
    int rows = 3,
    int columns = 3,
    List<String>? headers,
  }) {
    final tableId = Editor.createNodeId();
    final headerCells = List<AttributedText>.generate(
      columns,
      (c) => AttributedText(headers != null && c < headers.length ? headers[c] : "Column ${c + 1}"),
    );
    final bodyRows = List<List<AttributedText>>.generate(
      (rows - 1).clamp(1, 20),
      (_) => List<AttributedText>.generate(columns, (_) => AttributedText()),
    );
    final tableNode = BearTableNode(
      id: tableId,
      rows: [headerCells, ...bodyRows],
      columnAlignments: List<TextAlign>.filled(columns, TextAlign.left),
    );
    _insertBlockAfterCaret(editor, tableNode);
    editor.execute([
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: tableId,
            nodePosition: BearTableCellPosition(
              row: 0,
              col: 0,
              textPosition: TextNodePosition(offset: headerCells[0].length),
            ),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
    return tableId;
  }

  /// Inserts a rich [BearLinkPreviewNode] card (`S16` right).
  static String insertLinkPreview(
    Editor editor, {
    required String title,
    required String url,
    String thumbnailKey = "bear_web",
  }) {
    final normalizedUrl = url.trim().contains("://") ? url.trim() : "https://${url.trim()}";
    final resolvedTitle = title.trim().isNotEmpty ? title.trim() : normalizedUrl;
    final previewId = Editor.createNodeId();
    _insertBlockAfterCaret(
      editor,
      BearLinkPreviewNode(
        id: previewId,
        title: resolvedTitle,
        url: normalizedUrl,
        thumbnailKey: thumbnailKey,
      ),
    );
    return previewId;
  }

  /// Updates an existing [BearLinkPreviewNode] in place.
  static void updateLinkPreview(
    Editor editor, {
    required String nodeId,
    required String title,
    required String url,
  }) {
    final existing = editor.document.getNodeById(nodeId);
    if (existing is! BearLinkPreviewNode) {
      return;
    }
    final normalizedUrl = url.trim().contains("://") ? url.trim() : "https://${url.trim()}";
    final resolvedTitle = title.trim().isNotEmpty ? title.trim() : normalizedUrl;
    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: nodeId,
        newNode: existing.copyWith(title: resolvedTitle, url: normalizedUrl),
      ),
    ]);
  }

  /// Reverts a [BearLinkPreviewNode] back into an inline Bear link paragraph (`Hide Preview`).
  static void convertLinkPreviewToInlineLink(
    Editor editor, {
    required String nodeId,
    required String title,
    required String url,
  }) {
    final trimmedUrl = url.trim();
    final trimmedTitle = title.trim();
    final label = trimmedTitle.isNotEmpty ? trimmedTitle : trimmedUrl;
    final uri = Uri.tryParse(trimmedUrl.contains("://") ? trimmedUrl : "https://$trimmedUrl");
    final linkAttr = uri != null ? LinkAttribution.fromUri(uri) : LinkAttribution(trimmedUrl);

    final text = trimmedUrl.isEmpty
        ? AttributedText(label)
        : AttributedText(
            label,
            AttributedSpans(
              attributions: [
                if (label.isNotEmpty) ...[
                  SpanMarker(attribution: linkAttr, offset: 0, markerType: SpanMarkerType.start),
                  SpanMarker(attribution: linkAttr, offset: label.length - 1, markerType: SpanMarkerType.end),
                ],
              ],
            ),
          );

    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: nodeId,
        newNode: ParagraphNode(id: nodeId, text: text),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: label.length)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  /// Replaces a standalone inline-link [TextNode] in place with a rich [BearLinkPreviewNode] (`Show Preview`).
  static void replaceNodeWithLinkPreview(
    Editor editor, {
    required String nodeId,
    required String title,
    required String url,
    String thumbnailKey = "bear_web",
  }) {
    final existing = editor.document.getNodeById(nodeId);
    if (existing == null) {
      return;
    }
    final normalizedUrl = url.trim().contains("://") ? url.trim() : "https://${url.trim()}";
    final resolvedTitle = title.trim().isNotEmpty ? title.trim() : normalizedUrl;
    editor.execute([
      const ClearSelectionRequest(),
      ReplaceNodeRequest(
        existingNodeId: nodeId,
        newNode: BearLinkPreviewNode(
          id: nodeId,
          title: resolvedTitle,
          url: normalizedUrl,
          thumbnailKey: thumbnailKey,
        ),
      ),
    ]);
  }

  /// Inserts a resizable [BearMediaNode] (static image or click-to-play GIF) (`S17`).
  static String insertMedia(
    Editor editor, {
    required String caption,
    required String artworkKey,
    double displayWidth = 440.0,
    bool isGif = false,
  }) {
    final mediaId = Editor.createNodeId();
    _insertBlockAfterCaret(
      editor,
      BearMediaNode(
        id: mediaId,
        caption: caption,
        artworkKey: artworkKey,
        displayWidth: displayWidth,
        isGif: isGif,
      ),
    );
    return mediaId;
  }

  /// Updates the display width of a [BearMediaNode] after drag-resizing (`S17`).
  static void updateMediaWidth(
    Editor editor, {
    required String nodeId,
    required double width,
  }) {
    final existing = editor.document.getNodeById(nodeId);
    if (existing is! BearMediaNode) {
      return;
    }
    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: nodeId,
        newNode: existing.copyWith(displayWidth: width),
      ),
    ]);
  }

  /// Inserts a toggleable [BearPdfAttachmentNode] (`S17` right).
  static String insertPdfAttachment(
    Editor editor, {
    String fileName = "Security Information",
    String fileSize = "1.4 MB",
    String dateLabel = "26 Sep 2025",
    String previewSummary = "Important park safety guidelines and trail emergency checklists.",
    List<String> previewBullets = const [
      "Always stay on designated trails and carry sufficient water.",
      "Keep a safe distance from wildlife and pack weather layers.",
    ],
    bool isExpandedPreview = false,
  }) {
    final pdfId = Editor.createNodeId();
    _insertBlockAfterCaret(
      editor,
      BearPdfAttachmentNode(
        id: pdfId,
        fileName: fileName,
        fileSize: fileSize,
        dateLabel: dateLabel,
        previewSummary: previewSummary,
        previewBullets: previewBullets,
        isExpandedPreview: isExpandedPreview,
      ),
    );
    return pdfId;
  }

  /// Toggles a [BearPdfAttachmentNode] between Compact Chip and Full-Page Preview (`S17`).
  static void togglePdfPreview(Editor editor, String nodeId) {
    final existing = editor.document.getNodeById(nodeId);
    if (existing is! BearPdfAttachmentNode) {
      return;
    }
    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: nodeId,
        newNode: existing.copyWith(isExpandedPreview: !existing.isExpandedPreview),
      ),
    ]);
  }

  /// Inserts an auto-incremented Bear Footnote (`⇧⌘E`, `S19`):
  /// places a red superscript reference numeral at the caret, appends a matching
  /// [BearFootnoteDefinitionNode] at the bottom of the note, and moves focus there.
  static int insertFootnote(Editor editor) {
    var maxNum = 0;
    for (final node in editor.document) {
      if (node is BearFootnoteDefinitionNode && node.number > maxNum) {
        maxNum = node.number;
      }
      if (node is TextNode && node.text.isNotEmpty) {
        final spans = node.text.getAttributionSpansInRange(
          attributionFilter: (a) => a is BearFootnoteRefAttribution,
          range: SpanRange(0, node.text.length - 1),
        );
        for (final span in spans) {
          final num = (span.attribution as BearFootnoteRefAttribution).number;
          if (num > maxNum) {
            maxNum = num;
          }
        }
      }
    }
    final nextNumber = maxNum + 1;
    final sup = bearSuperscriptNumber(nextNumber);
    final refAttr = BearFootnoteRefAttribution(number: nextNumber);
    final styledRef = AttributedText(
      sup,
      AttributedSpans(
        attributions: [
          SpanMarker(attribution: refAttr, offset: 0, markerType: SpanMarkerType.start),
          SpanMarker(attribution: refAttr, offset: sup.length - 1, markerType: SpanMarkerType.end),
        ],
      ),
    );

    final defId = Editor.createNodeId();
    final defNode = BearFootnoteDefinitionNode(
      id: defId,
      number: nextNumber,
      text: AttributedText(),
    );

    final requests = <EditRequest>[];
    final selection = editor.composer.selection;
    if (selection != null && editor.document.getNodeById(selection.extent.nodeId) is TextNode) {
      requests.add(InsertStyledTextAtCaretRequest(styledRef));
    }

    final lastNode = editor.document.lastOrNull;
    if (lastNode != null) {
      requests.add(
        InsertNodeAfterNodeRequest(existingNodeId: lastNode.id, newNode: defNode),
      );
    } else {
      requests.add(InsertNodeAtIndexRequest(nodeIndex: 0, newNode: defNode));
    }

    requests.add(
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: defId, nodePosition: const TextNodePosition(offset: 0)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    );

    editor.execute(requests);
    return nextNumber;
  }

  /// Moves caret to the [BearFootnoteDefinitionNode] matching [number].
  static void jumpToFootnoteDefinition(Editor editor, int number) {
    for (final node in editor.document) {
      if (node is BearFootnoteDefinitionNode && node.number == number) {
        editor.execute([
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(
                nodeId: node.id,
                nodePosition: TextNodePosition(offset: node.text.length),
              ),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
        return;
      }
    }
  }

  /// Moves caret back to the inline [BearFootnoteRefAttribution] matching [number].
  static void jumpToFootnoteReference(Editor editor, int number) {
    for (final node in editor.document) {
      if (node is! TextNode || node is BearFootnoteDefinitionNode || node.text.isEmpty) {
        continue;
      }
      final span = node.text
          .getAttributionSpansInRange(
            attributionFilter: (a) => a is BearFootnoteRefAttribution && a.number == number,
            range: SpanRange(0, node.text.length - 1),
          )
          .firstOrNull;
      if (span != null) {
        editor.execute([
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(
                nodeId: node.id,
                nodePosition: TextNodePosition(offset: span.end + 1),
              ),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
        return;
      }
    }
  }

  /// Replaces an active `:query` emoji trigger with the selected emoji glyph (`S20`).
  static void replaceEmojiTrigger(Editor editor, BearEmojiTrigger trigger, BearEmojiEntry entry) {
    final colonPosition = DocumentPosition(
      nodeId: trigger.nodeId,
      nodePosition: TextNodePosition(offset: trigger.colonOffset),
    );
    final range = DocumentSelection(
      base: colonPosition,
      extent: DocumentPosition(
        nodeId: trigger.nodeId,
        nodePosition: TextNodePosition(offset: trigger.endOffset),
      ),
    );
    editor.execute([
      DeleteContentRequest(documentRange: range),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(position: colonPosition),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
      InsertPlainTextAtCaretRequest(entry.emoji),
    ]);
  }

  /// Inserts a Bear 3.0.7 Callout block (`07_callouts_all_5.png`) of [type] and focuses it.
  static String insertCallout(
    Editor editor,
    BearCalloutType type, {
    String initialText = "",
  }) {
    final selection = editor.composer.selection;
    final currentNode = selection != null ? editor.document.getNodeById(selection.extent.nodeId) : null;

    if (currentNode is ParagraphNode &&
        currentNode.text.isEmpty &&
        currentNode.getMetadataValue(NodeMetadata.blockType) != header1Attribution) {
      final callout = BearCalloutNode(
        id: currentNode.id,
        calloutType: type,
        text: AttributedText(initialText),
      );
      editor.execute([
        ReplaceNodeRequest(existingNodeId: currentNode.id, newNode: callout),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: callout.id,
              nodePosition: TextNodePosition(offset: initialText.length),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      return callout.id;
    }

    final calloutId = Editor.createNodeId();
    final callout = BearCalloutNode(
      id: calloutId,
      calloutType: type,
      text: AttributedText(initialText),
    );
    final anchorId = selection?.extent.nodeId ?? editor.document.lastOrNull?.id;
    final trailingParagraphId = Editor.createNodeId();

    if (anchorId == null) {
      editor.execute([
        InsertNodeAtIndexRequest(nodeIndex: 0, newNode: callout),
        InsertNodeAtIndexRequest(
          nodeIndex: 1,
          newNode: ParagraphNode(id: trailingParagraphId, text: AttributedText()),
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: calloutId,
              nodePosition: TextNodePosition(offset: initialText.length),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      return calloutId;
    }

    editor.execute([
      InsertNodeAfterNodeRequest(existingNodeId: anchorId, newNode: callout),
      InsertNodeAfterNodeRequest(
        existingNodeId: calloutId,
        newNode: ParagraphNode(id: trailingParagraphId, text: AttributedText()),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: calloutId,
            nodePosition: TextNodePosition(offset: initialText.length),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
    return calloutId;
  }

  /// Replaces an active `#query` tag trigger with a styled Bear inline `#tag` or `#multi word#` (`S12`).
  static void replaceTagTrigger(Editor editor, BearTagTrigger trigger, String tag) {
    final formatted = tag.contains(" ") ? "#$tag#" : "#$tag";
    final fullText = "$formatted ";
    final styled = AttributedText(
      fullText,
      AttributedSpans(
        attributions: [
          const SpanMarker(attribution: bearTagAttribution, offset: 0, markerType: SpanMarkerType.start),
          SpanMarker(
            attribution: bearTagAttribution,
            offset: formatted.length - 1,
            markerType: SpanMarkerType.end,
          ),
        ],
      ),
    );

    final hashPosition = DocumentPosition(
      nodeId: trigger.nodeId,
      nodePosition: TextNodePosition(offset: trigger.hashOffset),
    );
    final range = DocumentSelection(
      base: hashPosition,
      extent: DocumentPosition(
        nodeId: trigger.nodeId,
        nodePosition: TextNodePosition(offset: trigger.endOffset),
      ),
    );
    editor.execute([
      DeleteContentRequest(documentRange: range),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(position: hashPosition),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
      InsertStyledTextAtCaretRequest(styled),
    ]);
  }

  /// Replaces an active `[[query` wikilink trigger with a styled `[[Target]]` Bear wikilink (`S12`).
  static void replaceWikiLinkTrigger(
    Editor editor,
    BearWikiLinkTrigger trigger,
    BearWikiLinkCandidate candidate,
  ) {
    final inner = candidate.fullTarget;
    final fullText = "[[$inner]]";
    final wikiAttr = BearWikiLinkAttribution(
      targetNoteTitle: candidate.noteTitle,
      heading: candidate.heading,
    );
    final styled = AttributedText(
      fullText,
      AttributedSpans(
        attributions: [
          const SpanMarker(attribution: bearWikiBracketAttribution, offset: 0, markerType: SpanMarkerType.start),
          const SpanMarker(attribution: bearWikiBracketAttribution, offset: 1, markerType: SpanMarkerType.end),
          SpanMarker(attribution: wikiAttr, offset: 2, markerType: SpanMarkerType.start),
          SpanMarker(attribution: wikiAttr, offset: 2 + inner.length - 1, markerType: SpanMarkerType.end),
          SpanMarker(
            attribution: bearWikiBracketAttribution,
            offset: fullText.length - 2,
            markerType: SpanMarkerType.start,
          ),
          SpanMarker(
            attribution: bearWikiBracketAttribution,
            offset: fullText.length - 1,
            markerType: SpanMarkerType.end,
          ),
        ],
      ),
    );

    final openPosition = DocumentPosition(
      nodeId: trigger.nodeId,
      nodePosition: TextNodePosition(offset: trigger.openOffset),
    );
    final range = DocumentSelection(
      base: openPosition,
      extent: DocumentPosition(
        nodeId: trigger.nodeId,
        nodePosition: TextNodePosition(offset: trigger.endOffset),
      ),
    );
    editor.execute([
      DeleteContentRequest(documentRange: range),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(position: openPosition),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
      InsertStyledTextAtCaretRequest(styled),
    ]);
  }

  /// Replaces a single [BearFindMatch] range with [replacement] (`13_find_and_replace_bar.jpg`).
  static void replaceFindMatch(Editor editor, BearFindMatch match, String replacement) {
    final node = editor.document.getNodeById(match.nodeId);
    if (node is! TextNode || match.start < 0 || match.end > node.text.length) {
      return;
    }
    final startPos = DocumentPosition(
      nodeId: match.nodeId,
      nodePosition: TextNodePosition(offset: match.start),
    );
    final endPos = DocumentPosition(
      nodeId: match.nodeId,
      nodePosition: TextNodePosition(offset: match.end),
    );
    editor.execute([
      DeleteContentRequest(documentRange: DocumentSelection(base: startPos, extent: endPos)),
      if (replacement.isNotEmpty)
        InsertTextRequest(
          documentPosition: startPos,
          textToInsert: replacement,
          attributions: const {},
        ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: match.nodeId,
            nodePosition: TextNodePosition(offset: match.start + replacement.length),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  /// Replaces all [matches] across the document with [replacement] in a single atomic transaction.
  static void replaceAllFindMatches(Editor editor, List<BearFindMatch> matches, String replacement) {
    if (matches.isEmpty) {
      return;
    }

    // Group matches by node and replace right-to-left within each node so offsets stay valid.
    final byNode = <String, List<BearFindMatch>>{};
    for (final m in matches) {
      byNode.putIfAbsent(m.nodeId, () => <BearFindMatch>[]).add(m);
    }

    final requests = <EditRequest>[];
    for (final entry in byNode.entries) {
      final node = editor.document.getNodeById(entry.key);
      if (node is! TextNode) {
        continue;
      }
      final sorted = entry.value.toList()..sort((a, b) => b.start.compareTo(a.start));
      for (final match in sorted) {
        if (match.start < 0 || match.end > node.text.length) {
          continue;
        }
        final startPos = DocumentPosition(
          nodeId: match.nodeId,
          nodePosition: TextNodePosition(offset: match.start),
        );
        final endPos = DocumentPosition(
          nodeId: match.nodeId,
          nodePosition: TextNodePosition(offset: match.end),
        );
        requests.add(DeleteContentRequest(documentRange: DocumentSelection(base: startPos, extent: endPos)));
        if (replacement.isNotEmpty) {
          requests.add(
            InsertTextRequest(
              documentPosition: startPos,
              textToInsert: replacement,
              attributions: const {},
            ),
          );
        }
      }
    }

    if (requests.isNotEmpty) {
      requests.add(const ClearSelectionRequest());
      editor.execute(requests);
    }
  }

  /// Shared helper to insert a block node cleanly after the focused node (or before footnotes).
  static void _insertBlockAfterCaret(Editor editor, DocumentNode blockNode) {
    final selection = editor.composer.selection;
    final anchorId = selection?.extent.nodeId ?? editor.document.lastOrNull?.id;
    final trailingParagraphId = Editor.createNodeId();

    if (anchorId == null) {
      editor.execute([
        InsertNodeAtIndexRequest(nodeIndex: 0, newNode: blockNode),
        InsertNodeAtIndexRequest(
          nodeIndex: 1,
          newNode: ParagraphNode(id: trailingParagraphId, text: AttributedText()),
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: trailingParagraphId,
              nodePosition: const TextNodePosition(offset: 0),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      return;
    }

    editor.execute([
      InsertNodeAfterNodeRequest(existingNodeId: anchorId, newNode: blockNode),
      InsertNodeAfterNodeRequest(
        existingNodeId: blockNode.id,
        newNode: ParagraphNode(id: trailingParagraphId, text: AttributedText()),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: trailingParagraphId,
            nodePosition: const TextNodePosition(offset: 0),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }
}
