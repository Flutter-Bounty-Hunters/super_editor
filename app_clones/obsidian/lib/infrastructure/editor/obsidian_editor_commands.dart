import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_callout_node.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";

/// High-level editor commands for Obsidian 1.15.1 formatting, block conversion,
/// v1.14 colored highlights, and v1.15 Smart Lists subtree manipulation.
abstract final class ObsidianEditorCommands {
  static final _openingCodeFencePattern = RegExp(r"^```([A-Za-z0-9_+#.-]*)$");

  static void toggleInlineAttribution(Editor editor, Attribution attribution) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }
    if (selection.isCollapsed) {
      editor.composer.preferences.toggleStyle(attribution);
      return;
    }
    editor.execute([
      ToggleTextAttributionsRequest(
        documentRange: selection,
        attributions: {attribution},
      ),
    ]);
  }

  /// Applies or replaces an Obsidian v1.14 highlight color on the current selection or enclosing highlight span.
  static void applyHighlightColor(Editor editor, ObsidianHighlightColor? color) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }

    DocumentSelection? targetRange = selection.isCollapsed ? null : selection;
    if (targetRange == null && selection.extent.nodePosition is TextNodePosition) {
      final node = editor.document.getNodeById(selection.extent.nodeId);
      if (node is TextNode && node.text.isNotEmpty) {
        final caret = (selection.extent.nodePosition as TextNodePosition).offset;
        final spans = node.text.getAttributionSpansInRange(
          attributionFilter: (a) => a is ObsidianHighlightAttribution,
          range: SpanRange(0, node.text.length - 1),
        );
        for (final span in spans) {
          if (caret < span.start || caret > span.end + 1) {
            continue;
          }
          targetRange = DocumentSelection(
            base: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: span.start)),
            extent: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: span.end + 1)),
          );
          break;
        }
      }
    }

    if (targetRange == null) {
      // No selection and not inside an existing highlight -> toggle composer preference.
      for (final c in ObsidianHighlightColor.values) {
        editor.composer.preferences.removeStyle(ObsidianHighlightAttribution(c));
      }
      if (color != null) {
        editor.composer.preferences.addStyle(ObsidianHighlightAttribution(color));
      }
      return;
    }

    final allHighlightAttrs = <Attribution>{
      for (final c in ObsidianHighlightColor.values) ObsidianHighlightAttribution(c),
    };
    final requests = <EditRequest>[
      RemoveTextAttributionsRequest(documentRange: targetRange, attributions: allHighlightAttrs),
      if (color != null)
        AddTextAttributionsRequest(
          documentRange: targetRange,
          attributions: {ObsidianHighlightAttribution(color)},
        ),
    ];
    editor.execute(requests);
  }

  /// Returns the active [ObsidianHighlightAttribution] at the caret, if any (for v1.14 inline swatch).
  static ObsidianHighlightAttribution? activeHighlightAtCaret(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return null;
    }
    final node = editor.document.getNodeById(selection.extent.nodeId);
    if (node is! TextNode || node.text.isEmpty) {
      return null;
    }
    final offset = (selection.extent.nodePosition as TextNodePosition).offset;
    final probe = (offset >= node.text.length ? offset - 1 : offset).clamp(0, node.text.length - 1);
    final attrs = node.text.getAllAttributionsAt(probe);
    final found = attrs.whereType<ObsidianHighlightAttribution>().firstOrNull;
    if (found != null) {
      return found;
    }
    if (offset > 0) {
      final prevProbe = (offset - 1).clamp(0, node.text.length - 1);
      return node.text.getAllAttributionsAt(prevProbe).whereType<ObsidianHighlightAttribution>().firstOrNull;
    }
    return null;
  }

  static void clearFormatting(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null || selection.isCollapsed) {
      return;
    }
    final toRemove = <Attribution>{
      boldAttribution,
      italicsAttribution,
      strikethroughAttribution,
      codeAttribution,
      obsidianCommentAttribution,
      for (final c in ObsidianHighlightColor.values) ObsidianHighlightAttribution(c),
    };
    editor.execute([
      RemoveTextAttributionsRequest(documentRange: selection, attributions: toRemove),
    ]);
  }

  /// Cycles Paragraph → Unordered Bullet → Unchecked Task → Checked Task → Unchecked Task (`⌘L`).
  static void cycleBulletOrCheckbox(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }
    final node = editor.document.getNodeById(selection.extent.nodeId);
    if (node == null) {
      return;
    }

    if (node is TaskNode) {
      editor.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: TaskNode(
            id: node.id,
            text: node.text.copy(),
            isComplete: !node.isComplete,
            indent: node.indent,
          ),
        ),
      ]);
      return;
    }

    if (node is ListItemNode) {
      editor.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: TaskNode(
            id: node.id,
            text: node.text.copy(),
            isComplete: false,
            indent: node.indent,
          ),
        ),
      ]);
      return;
    }

    if (node is ParagraphNode && node is! ObsidianCalloutNode) {
      editor.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: TaskNode(
            id: node.id,
            text: node.text.copy(),
            isComplete: false,
          ),
        ),
      ]);
    }
  }

  static void setHeadingLevel(Editor editor, int level) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }
    final node = editor.document.getNodeById(selection.extent.nodeId);
    if (node is! TextNode) {
      return;
    }
    final attr = obsidianHeaderAttributionForLevel(level);
    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(
          id: node.id,
          text: node.text.copy(),
          metadata: {NodeMetadata.blockType: attr},
        ),
      ),
    ]);
  }

  static void convertToParagraph(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }
    final node = editor.document.getNodeById(selection.extent.nodeId);
    if (node is! TextNode) {
      return;
    }
    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(id: node.id, text: node.text.copy()),
      ),
    ]);
  }

  static void toggleBlockquote(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }
    final node = editor.document.getNodeById(selection.extent.nodeId);
    if (node is! TextNode) {
      return;
    }
    final isQuote = node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == blockquoteAttribution;
    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(
          id: node.id,
          text: node.text.copy(),
          metadata: isQuote ? const {} : const {NodeMetadata.blockType: blockquoteAttribution},
        ),
      ),
    ]);
  }

  static void toggleList(Editor editor, {required ListItemType type}) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }
    final node = editor.document.getNodeById(selection.extent.nodeId);
    if (node is! TextNode) {
      return;
    }
    if (node is ListItemNode && node.type == type) {
      convertToParagraph(editor);
      return;
    }
    final indent = node is ListItemNode ? node.indent : (node is TaskNode ? node.indent : 0);
    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ListItemNode(id: node.id, itemType: type, indent: indent, text: node.text.copy()),
      ),
    ]);
  }

  static void insertCallout(
    Editor editor, {
    ObsidianCalloutType type = ObsidianCalloutType.note,
    bool isFoldable = false,
  }) {
    final targetId = _currentOrLastNodeId(editor);
    final replaceEmpty = _isEmptyPlainParagraph(editor.document, targetId);
    final calloutId = replaceEmpty ? targetId! : Editor.createNodeId();
    final callout = ObsidianCalloutNode(
      id: calloutId,
      calloutType: type,
      isFoldable: isFoldable,
      text: AttributedText(),
    );
    if (replaceEmpty) {
      editor.execute([
        ReplaceNodeRequest(existingNodeId: targetId!, newNode: callout),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: calloutId, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.userInteraction,
        ),
      ]);
      return;
    }
    _insertAfterOrAppend(editor, targetId, callout, focusTextOffset: 0);
  }

  static void insertTable(Editor editor) {
    final targetId = _currentOrLastNodeId(editor);
    final replaceEmpty = _isEmptyPlainParagraph(editor.document, targetId);
    final tableId = replaceEmpty ? targetId! : Editor.createNodeId();
    final afterId = Editor.createNodeId();
    final table = ObsidianTableNode(
      id: tableId,
      rows: [
        [AttributedText(), AttributedText()],
        [AttributedText(), AttributedText()],
      ],
    );
    final requests = <EditRequest>[
      if (replaceEmpty)
        ReplaceNodeRequest(existingNodeId: targetId!, newNode: table)
      else if (targetId != null)
        InsertNodeAfterNodeRequest(existingNodeId: targetId, newNode: table)
      else
        InsertNodeAtIndexRequest(nodeIndex: editor.document.nodeCount, newNode: table),
      InsertNodeAfterNodeRequest(
        existingNodeId: tableId,
        newNode: ParagraphNode(id: afterId, text: AttributedText()),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: tableId, nodePosition: const ObsidianTableCellPosition(row: 0, col: 0)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ];
    editor.execute(requests);
  }

  static void insertHorizontalRule(Editor editor) {
    final targetId = _currentOrLastNodeId(editor);
    final replaceEmpty = _isEmptyPlainParagraph(editor.document, targetId);
    final hrId = replaceEmpty ? targetId! : Editor.createNodeId();
    final afterId = Editor.createNodeId();
    editor.execute([
      if (replaceEmpty)
        ReplaceNodeRequest(existingNodeId: targetId!, newNode: HorizontalRuleNode(id: hrId))
      else if (targetId != null)
        InsertNodeAfterNodeRequest(existingNodeId: targetId, newNode: HorizontalRuleNode(id: hrId))
      else
        InsertNodeAtIndexRequest(nodeIndex: editor.document.nodeCount, newNode: HorizontalRuleNode(id: hrId)),
      InsertNodeAfterNodeRequest(
        existingNodeId: hrId,
        newNode: ParagraphNode(id: afterId, text: AttributedText()),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: afterId, nodePosition: const TextNodePosition(offset: 0)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  static void insertCodeBlock(Editor editor, {String language = "dart"}) {
    final targetId = _currentOrLastNodeId(editor);
    final replaceEmpty = _isEmptyPlainParagraph(editor.document, targetId);
    final codeId = replaceEmpty ? targetId! : Editor.createNodeId();
    final node = ParagraphNode(
      id: codeId,
      text: AttributedText(),
      metadata: {
        NodeMetadata.blockType: codeAttribution,
        if (language.isNotEmpty) obsidianCodeLanguageMetadataKey: language,
      },
    );
    if (replaceEmpty) {
      editor.execute([
        ReplaceNodeRequest(existingNodeId: targetId!, newNode: node),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: codeId, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.userInteraction,
        ),
      ]);
      return;
    }
    _insertAfterOrAppend(editor, targetId, node, focusTextOffset: 0);
  }

  static void insertFootnote(Editor editor) {
    var maxNum = 0;
    for (var i = 0; i < editor.document.nodeCount; i++) {
      final node = editor.document.getNodeAt(i);
      if (node is ObsidianFootnoteDefinitionNode) {
        final parsed = int.tryParse(node.label);
        if (parsed != null && parsed > maxNum) {
          maxNum = parsed;
        }
      }
    }
    final nextLabel = "${maxNum + 1}";
    final selection = editor.composer.selection;
    final requests = <EditRequest>[];
    if (selection != null && selection.isCollapsed && selection.extent.nodePosition is TextNodePosition) {
      final refText = AttributedText(
        "[$nextLabel]",
        AttributedSpans(
          attributions: [
            SpanMarker(
              attribution: ObsidianFootnoteRefAttribution(nextLabel),
              offset: 0,
              markerType: SpanMarkerType.start,
            ),
            SpanMarker(
              attribution: ObsidianFootnoteRefAttribution(nextLabel),
              offset: nextLabel.length + 1,
              markerType: SpanMarkerType.end,
            ),
          ],
        ),
      );
      requests.add(InsertAttributedTextRequest(selection.extent, refText));
    }
    final defId = Editor.createNodeId();
    requests
      ..add(
        InsertNodeAtIndexRequest(
          nodeIndex: editor.document.nodeCount,
          newNode: ObsidianFootnoteDefinitionNode(
            id: defId,
            label: nextLabel,
            text: AttributedText(),
          ),
        ),
      )
      ..add(
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: defId, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      );
    editor.execute(requests);
  }

  /// Deletes the current line/node when no range is selected (`⌘⇧K`).
  static void deleteCurrentLine(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null) {
      return;
    }
    final nodeId = selection.extent.nodeId;
    final idx = editor.document.getNodeIndexById(nodeId);
    if (idx < 0) {
      return;
    }
    if (editor.document.nodeCount <= 1) {
      editor.execute([
        ReplaceNodeRequest(
          existingNodeId: nodeId,
          newNode: ParagraphNode(id: nodeId, text: AttributedText()),
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: nodeId, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.deleteContent,
          SelectionReason.userInteraction,
        ),
      ]);
      return;
    }

    final nextNode = idx + 1 < editor.document.nodeCount
        ? editor.document.getNodeAt(idx + 1)
        : editor.document.getNodeAt(idx - 1);
    editor.execute([
      DeleteNodeRequest(nodeId: nodeId),
      if (nextNode != null)
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: nextNode.id, nodePosition: nextNode.beginningPosition),
          ),
          SelectionChangeType.deleteContent,
          SelectionReason.userInteraction,
        ),
    ]);
  }

  /// **v1.15 Smart Lists**: Indents or outdents a list/task item AND all of its nested children together.
  static bool adjustSmartListIndent(Editor editor, {required int delta}) {
    final selection = editor.composer.selection;
    if (selection == null || !selection.isCollapsed) {
      return false;
    }
    final nodeId = selection.extent.nodeId;
    final idx = editor.document.getNodeIndexById(nodeId);
    if (idx < 0) {
      return false;
    }
    final root = editor.document.getNodeAt(idx);
    final rootIndent = _indentOf(root);
    if (rootIndent == null) {
      return false;
    }

    final targetRootIndent = (rootIndent + delta).clamp(0, 6);
    final actualDelta = targetRootIndent - rootIndent;
    if (actualDelta == 0) {
      return true;
    }

    final requests = <EditRequest>[
      ReplaceNodeRequest(existingNodeId: root!.id, newNode: _withIndent(root, targetRootIndent)),
    ];

    // Move every nested child beneath this parent together (Obsidian 1.15 Smart Lists).
    for (var i = idx + 1; i < editor.document.nodeCount; i++) {
      final child = editor.document.getNodeAt(i);
      final childIndent = _indentOf(child);
      if (childIndent == null || childIndent <= rootIndent) {
        break;
      }
      final nextIndent = (childIndent + actualDelta).clamp(0, 6);
      requests.add(ReplaceNodeRequest(existingNodeId: child!.id, newNode: _withIndent(child, nextIndent)));
    }

    editor.execute(requests);
    return true;
  }

  /// **v1.15 Smart Lists Enter**:
  /// - At end of a parent list item with **unfolded children**, inserts a new **first child** at `indent + 1`.
  /// - On an empty list item at `indent > 0`, outdents one level; at `indent == 0`, converts to paragraph.
  static bool handleSmartListEnter(Editor editor, {required Set<String> foldedNodeIds}) {
    final selection = editor.composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return false;
    }
    final nodeId = selection.extent.nodeId;
    final idx = editor.document.getNodeIndexById(nodeId);
    if (idx < 0) {
      return false;
    }
    final node = editor.document.getNodeAt(idx);
    final indent = _indentOf(node);
    if (indent == null || node is! TextNode) {
      return false;
    }

    final offset = (selection.extent.nodePosition as TextNodePosition).offset;

    // Empty list item -> outdent or exit list.
    if (node.text.isEmpty) {
      if (indent > 0) {
        adjustSmartListIndent(editor, delta: -1);
      } else {
        convertToParagraph(editor);
      }
      return true;
    }

    // Caret at end of a parent list item with nested children (Obsidian 1.15 Smart Lists):
    // - Unfolded children -> insert a new first child at `indent + 1`.
    // - Folded children -> insert a new sibling at `indent` below the entire folded subtree.
    if (offset == node.text.length && idx + 1 < editor.document.nodeCount) {
      final next = editor.document.getNodeAt(idx + 1);
      final nextIndent = _indentOf(next);
      if (nextIndent != null && nextIndent > indent) {
        if (foldedNodeIds.contains(node.id)) {
          var lastDescendant = next!;
          for (var i = idx + 2; i < editor.document.nodeCount; i++) {
            final candidate = editor.document.getNodeAt(i);
            final candidateIndent = _indentOf(candidate);
            if (candidate == null || candidateIndent == null || candidateIndent <= indent) {
              break;
            }
            lastDescendant = candidate;
          }
          final newId = Editor.createNodeId();
          final newSibling = _emptyListLike(node, newId, indent);
          editor.execute([
            InsertNodeAfterNodeRequest(existingNodeId: lastDescendant.id, newNode: newSibling),
            ChangeSelectionRequest(
              DocumentSelection.collapsed(
                position: DocumentPosition(nodeId: newId, nodePosition: const TextNodePosition(offset: 0)),
              ),
              SelectionChangeType.insertContent,
              SelectionReason.userInteraction,
            ),
          ]);
          return true;
        }

        final newId = Editor.createNodeId();
        final newChild = _emptyListLike(node, newId, indent + 1);
        editor.execute([
          InsertNodeAfterNodeRequest(existingNodeId: node.id, newNode: newChild),
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: newId, nodePosition: const TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.insertContent,
            SelectionReason.userInteraction,
          ),
        ]);
        return true;
      }
    }

    // Standard list/task split: preserve the current node's indent level (Obsidian Smart Lists).
    final beforeText = node.text.copyText(0, offset);
    final afterText = node.text.copyText(offset);
    final newId = Editor.createNodeId();
    final updatedNode = _withText(node, beforeText);
    final newNode = _listLikeWithText(node, newId, indent, afterText);
    editor.execute([
      ReplaceNodeRequest(existingNodeId: node.id, newNode: updatedNode),
      InsertNodeAfterNodeRequest(existingNodeId: node.id, newNode: newNode),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: newId, nodePosition: const TextNodePosition(offset: 0)),
        ),
        SelectionChangeType.insertContent,
        SelectionReason.userInteraction,
      ),
    ]);
    return true;
  }

  /// Obsidian Live Preview blockquote & callout-draft `Enter` behavior:
  /// - Non-empty blockquote line -> splits and continues with a new blockquote line (`> `) below.
  /// - Empty blockquote line -> removes the empty `> ` prefix and converts it into a normal
  ///   paragraph below (which also causes Live Preview to render any preceding `> [!type]` block
  ///   into a styled [ObsidianCalloutNode]).
  static bool handleBlockquoteEnter(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return false;
    }
    final node = editor.document.getNodeById(selection.extent.nodeId);
    if (node is! ParagraphNode || node is ObsidianCalloutNode) {
      return false;
    }
    if (node.getMetadataValue(NodeMetadata.blockType) != blockquoteAttribution) {
      return false;
    }

    var contentStart = 0;
    if (node.text.isNotEmpty) {
      final syntaxSpans = node.text.getAttributionSpansInRange(
        attributionFilter: (a) => a is ObsidianMarkdownSyntaxAttribution && a.forStyleId == "blockquote",
        range: SpanRange(0, node.text.length - 1),
      );
      for (final span in syntaxSpans) {
        if (span.start == 0 && span.end + 1 > contentStart) {
          contentStart = span.end + 1;
        }
      }
    }

    final rawOffset = (selection.extent.nodePosition as TextNodePosition).offset;
    final cleanText = contentStart > 0 ? node.text.copyText(contentStart) : node.text.copy();
    final cleanOffset = (rawOffset - contentStart).clamp(0, cleanText.length);

    // Pressing Enter on an empty `> ` line exits the blockquote to a plain paragraph.
    if (cleanText.isEmpty) {
      editor.execute([
        ReplaceNodeRequest(
          existingNodeId: node.id,
          newNode: ParagraphNode(id: node.id, text: AttributedText()),
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      return true;
    }

    // Non-empty blockquote line -> continue blockquote on the next line.
    final beforeText = cleanText.copyText(0, cleanOffset);
    final afterText = cleanText.copyText(cleanOffset);
    final newId = Editor.createNodeId();
    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(
          id: node.id,
          text: beforeText,
          metadata: const {NodeMetadata.blockType: blockquoteAttribution},
        ),
      ),
      InsertNodeAfterNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(
          id: newId,
          text: afterText,
          metadata: const {NodeMetadata.blockType: blockquoteAttribution},
        ),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: newId, nodePosition: const TextNodePosition(offset: 0)),
        ),
        SelectionChangeType.insertContent,
        SelectionReason.userInteraction,
      ),
    ]);
    return true;
  }

  /// Inserts two spaces when pressing `Tab` inside a fenced code block.
  static bool handleCodeBlockTab(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return false;
    }
    final node = editor.document.getNodeById(selection.extent.nodeId);
    if (node is! ParagraphNode || node.getMetadataValue(NodeMetadata.blockType) != codeAttribution) {
      return false;
    }
    final offset = (selection.extent.nodePosition as TextNodePosition).offset;
    editor.execute([
      InsertTextRequest(
        documentPosition: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: offset)),
        textToInsert: "  ",
        attributions: const {},
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: offset + 2)),
        ),
        SelectionChangeType.insertContent,
        SelectionReason.userInteraction,
      ),
    ]);
    return true;
  }

  /// Pressing `ArrowDown` on the last line of a fenced code block exits cleanly past the
  /// closing fence into the next node (creating a fresh paragraph below if it's the last node).
  static bool handleCodeBlockArrowDown(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return false;
    }
    final node = editor.document.getNodeById(selection.extent.nodeId);
    if (node is! ParagraphNode || node.getMetadataValue(NodeMetadata.blockType) != codeAttribution) {
      return false;
    }
    final plain = node.text.toPlainText();
    final offset = (selection.extent.nodePosition as TextNodePosition).offset.clamp(0, plain.length);
    final lastNewline = plain.lastIndexOf("\n");
    if (lastNewline >= 0 && offset <= lastNewline) {
      return false;
    }

    final idx = editor.document.getNodeIndexById(node.id);
    if (idx >= 0 && idx + 1 < editor.document.nodeCount) {
      final nextNode = editor.document.getNodeAt(idx + 1)!;
      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: nextNode.id, nodePosition: nextNode.beginningPosition),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      return true;
    }

    final newId = Editor.createNodeId();
    editor.execute([
      InsertNodeAfterNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(id: newId, text: AttributedText()),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: newId, nodePosition: const TextNodePosition(offset: 0)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
    return true;
  }

  /// Obsidian Live Preview fenced code block `Enter` behavior:
  /// - On a plain paragraph matching ```` ```lang ```` -> converts to a fenced code block.
  /// - Inside a code block when the current line is a closing fence ```` ``` ```` -> strips
  ///   the closing fence line and exits to a plain paragraph below.
  /// - Otherwise inside a code block -> inserts a literal `\n` inside the same code block node.
  static bool handleCodeBlockEnter(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return false;
    }
    final node = editor.document.getNodeById(selection.extent.nodeId);
    if (node is! ParagraphNode || node is ObsidianCalloutNode || node is ObsidianFootnoteDefinitionNode) {
      return false;
    }

    final offset = (selection.extent.nodePosition as TextNodePosition).offset;
    final blockType = node.getMetadataValue(NodeMetadata.blockType);

    // 1. Plain paragraph with opening fence ```` ```lang ```` + Enter -> convert to fenced code block.
    if (blockType == null || blockType == paragraphAttribution) {
      final plain = node.text.toPlainText();
      if (offset == plain.length) {
        final match = _openingCodeFencePattern.firstMatch(plain);
        if (match != null) {
          final language = (match.group(1) ?? "").trim();
          editor.execute([
            ReplaceNodeRequest(
              existingNodeId: node.id,
              newNode: ParagraphNode(
                id: node.id,
                text: AttributedText(),
                metadata: {
                  NodeMetadata.blockType: codeAttribution,
                  if (language.isNotEmpty) obsidianCodeLanguageMetadataKey: language,
                },
              ),
            ),
            ChangeSelectionRequest(
              DocumentSelection.collapsed(
                position: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
              ),
              SelectionChangeType.placeCaret,
              SelectionReason.userInteraction,
            ),
          ]);
          return true;
        }
      }
      return false;
    }

    if (blockType != codeAttribution) {
      return false;
    }

    // 2. Inside a code block: check if current line is closing fence ```` ``` ````.
    final plain = node.text.toPlainText();
    final clampedOffset = offset.clamp(0, plain.length);
    final lineStart = plain.lastIndexOf("\n", clampedOffset > 0 ? clampedOffset - 1 : 0);
    final currentLineStart = lineStart < 0 ? 0 : lineStart + 1;
    final nextNewline = plain.indexOf("\n", clampedOffset);
    final currentLineEnd = nextNewline < 0 ? plain.length : nextNewline;
    final currentLine = plain.substring(currentLineStart, currentLineEnd).trim();

    if (currentLine == "```" && currentLineEnd == plain.length) {
      final deleteStart = lineStart >= 0 ? lineStart : 0;
      final newParagraphId = Editor.createNodeId();
      editor.execute([
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: deleteStart)),
            extent: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: plain.length)),
          ),
        ),
        InsertNodeAfterNodeRequest(
          existingNodeId: node.id,
          newNode: ParagraphNode(id: newParagraphId, text: AttributedText()),
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: newParagraphId, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.userInteraction,
        ),
      ]);
      return true;
    }

    // 3. Regular newline inside the same code block node.
    editor.execute([
      InsertTextRequest(
        documentPosition: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: clampedOffset)),
        textToInsert: "\n",
        attributions: const {},
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: clampedOffset + 1)),
        ),
        SelectionChangeType.insertContent,
        SelectionReason.userInteraction,
      ),
    ]);
    return true;
  }

  /// Pressing `Enter` inside a footnote definition creates a fresh plain paragraph below
  /// rather than duplicating the footnote definition label.
  static bool handleFootnoteDefinitionEnter(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      return false;
    }
    final node = editor.document.getNodeById(selection.extent.nodeId);
    if (node is! ObsidianFootnoteDefinitionNode) {
      return false;
    }
    final offset = (selection.extent.nodePosition as TextNodePosition).offset.clamp(0, node.text.length);
    final beforeText = node.text.copyText(0, offset);
    final afterText = node.text.copyText(offset);
    final newId = Editor.createNodeId();
    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: ObsidianFootnoteDefinitionNode(
          id: node.id,
          label: node.label,
          text: beforeText,
        ),
      ),
      InsertNodeAfterNodeRequest(
        existingNodeId: node.id,
        newNode: ParagraphNode(id: newId, text: afterText),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: newId, nodePosition: const TextNodePosition(offset: 0)),
        ),
        SelectionChangeType.insertContent,
        SelectionReason.userInteraction,
      ),
    ]);
    return true;
  }

  /// Moves the caret to the inline [ObsidianFootnoteRefAttribution] matching [label].
  static bool jumpToFootnoteReference(Editor editor, String label) {
    for (var i = 0; i < editor.document.nodeCount; i++) {
      final node = editor.document.getNodeAt(i);
      if (node is! TextNode || node is ObsidianFootnoteDefinitionNode || node.text.isEmpty) {
        continue;
      }
      final spans = node.text.getAttributionSpansInRange(
        attributionFilter: (a) => a is ObsidianFootnoteRefAttribution && a.label == label,
        range: SpanRange(0, node.text.length - 1),
      );
      if (spans.isEmpty) {
        continue;
      }
      final span = spans.first;
      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: span.end + 1)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      return true;
    }
    return false;
  }

  /// Moves the caret to the [ObsidianFootnoteDefinitionNode] matching [label].
  static bool jumpToFootnoteDefinition(Editor editor, String label) {
    for (var i = 0; i < editor.document.nodeCount; i++) {
      final node = editor.document.getNodeAt(i);
      if (node is ObsidianFootnoteDefinitionNode && node.label == label) {
        editor.execute([
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: node.text.length)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
        return true;
      }
    }
    return false;
  }

  static DocumentNode _withText(DocumentNode node, AttributedText text) {
    if (node is ListItemNode) {
      return ListItemNode(id: node.id, itemType: node.type, indent: node.indent, text: text);
    }
    if (node is TaskNode) {
      return TaskNode(id: node.id, isComplete: node.isComplete, indent: node.indent, text: text);
    }
    return node;
  }

  static DocumentNode _listLikeWithText(DocumentNode template, String newId, int indent, AttributedText text) {
    if (template is TaskNode) {
      return TaskNode(id: newId, isComplete: false, indent: indent, text: text);
    }
    final type = template is ListItemNode ? template.type : ListItemType.unordered;
    return ListItemNode(id: newId, itemType: type, indent: indent, text: text);
  }

  static int? _indentOf(DocumentNode? node) {
    if (node is ListItemNode) {
      return node.indent;
    }
    if (node is TaskNode) {
      return node.indent;
    }
    return null;
  }

  static DocumentNode _withIndent(DocumentNode node, int indent) {
    if (node is ListItemNode) {
      return ListItemNode(id: node.id, itemType: node.type, indent: indent, text: node.text.copy());
    }
    if (node is TaskNode) {
      return TaskNode(id: node.id, isComplete: node.isComplete, indent: indent, text: node.text.copy());
    }
    return node;
  }

  static DocumentNode _emptyListLike(DocumentNode template, String newId, int indent) {
    if (template is TaskNode) {
      return TaskNode(id: newId, isComplete: false, indent: indent, text: AttributedText());
    }
    final type = template is ListItemNode ? template.type : ListItemType.unordered;
    return ListItemNode(id: newId, itemType: type, indent: indent, text: AttributedText());
  }

  static bool _isEmptyPlainParagraph(Document document, String? nodeId) {
    if (nodeId == null) {
      return false;
    }
    final node = document.getNodeById(nodeId);
    if (node is! ParagraphNode || node is ObsidianCalloutNode || node is ObsidianFootnoteDefinitionNode) {
      return false;
    }
    final blockType = node.getMetadataValue(NodeMetadata.blockType);
    return (blockType == null || blockType == paragraphAttribution) && node.text.isEmpty;
  }

  static String? _currentOrLastNodeId(Editor editor) {
    final selId = editor.composer.selection?.extent.nodeId;
    if (selId != null && editor.document.getNodeById(selId) != null) {
      return selId;
    }
    if (editor.document.nodeCount == 0) {
      return null;
    }
    return editor.document.getNodeAt(editor.document.nodeCount - 1)?.id;
  }

  static void _insertAfterOrAppend(
    Editor editor,
    String? afterNodeId,
    DocumentNode newNode, {
    required int focusTextOffset,
  }) {
    editor.execute([
      if (afterNodeId != null)
        InsertNodeAfterNodeRequest(existingNodeId: afterNodeId, newNode: newNode)
      else
        InsertNodeAtIndexRequest(nodeIndex: editor.document.nodeCount, newNode: newNode),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: newNode.id, nodePosition: TextNodePosition(offset: focusTextOffset)),
        ),
        SelectionChangeType.insertContent,
        SelectionReason.userInteraction,
      ),
    ]);
  }
}

/// Request handler so [InsertNewlineAtCaretRequest] (whether from hardware `Enter` or IME
/// newline) handles Obsidian fenced code blocks (```` ```lang ```` open, in-block `\n`,
/// closing ```` ``` ```` exit) and footnote definitions cleanly.
EditCommand? obsidianCodeAndFootnoteNewlineRequestHandler(Editor editor, EditRequest request) {
  if (request is! InsertNewlineAtCaretRequest) {
    return null;
  }
  final selection = editor.composer.selection;
  if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
    return null;
  }
  final node = editor.document.getNodeById(selection.extent.nodeId);
  final offset = (selection.extent.nodePosition as TextNodePosition).offset;

  if (node is ObsidianFootnoteDefinitionNode) {
    return _ExitFootnoteDefinitionCommand(
      footnoteId: node.id,
      offset: offset,
      newNodeId: request.newNodeId,
    );
  }
  if (node is! ParagraphNode || node is ObsidianCalloutNode) {
    return null;
  }

  final blockType = node.getMetadataValue(NodeMetadata.blockType);
  if (blockType == codeAttribution) {
    return _CodeBlockNewlineOrExitCommand(
      codeNodeId: node.id,
      offset: offset,
      newNodeId: request.newNodeId,
    );
  }
  if (blockType == null || blockType == paragraphAttribution) {
    final plain = node.text.toPlainText();
    if (offset == plain.length) {
      final match = RegExp(r"^```([A-Za-z0-9_+#.-]*)$").firstMatch(plain);
      if (match != null) {
        return _ConvertToCodeBlockCommand(
          paragraphId: node.id,
          language: (match.group(1) ?? "").trim(),
        );
      }
    }
  }
  return null;
}

class _ConvertToCodeBlockCommand extends EditCommand {
  const _ConvertToCodeBlockCommand({
    required this.paragraphId,
    required this.language,
  });

  final String paragraphId;
  final String language;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Convert opening fence to Obsidian fenced code block";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    executor
      ..executeCommand(
        ReplaceNodeCommand(
          existingNodeId: paragraphId,
          newNode: ParagraphNode(
            id: paragraphId,
            text: AttributedText(),
            metadata: {
              NodeMetadata.blockType: codeAttribution,
              if (language.isNotEmpty) obsidianCodeLanguageMetadataKey: language,
            },
          ),
        ),
      )
      ..executeCommand(
        ChangeSelectionCommand(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: paragraphId, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      );
  }
}

class _CodeBlockNewlineOrExitCommand extends EditCommand {
  const _CodeBlockNewlineOrExitCommand({
    required this.codeNodeId,
    required this.offset,
    required this.newNodeId,
  });

  final String codeNodeId;
  final int offset;
  final String newNodeId;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Insert newline or exit Obsidian fenced code block";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final node = document.getNodeById(codeNodeId);
    if (node is! ParagraphNode) {
      return;
    }

    final plain = node.text.toPlainText();
    final clampedOffset = offset.clamp(0, plain.length);
    final lineStart = plain.lastIndexOf("\n", clampedOffset > 0 ? clampedOffset - 1 : 0);
    final currentLineStart = lineStart < 0 ? 0 : lineStart + 1;
    final nextNewline = plain.indexOf("\n", clampedOffset);
    final currentLineEnd = nextNewline < 0 ? plain.length : nextNewline;
    final currentLine = plain.substring(currentLineStart, currentLineEnd).trim();

    if (currentLine == "```" && currentLineEnd == plain.length) {
      final deleteStart = lineStart >= 0 ? lineStart : 0;
      executor
        ..executeCommand(
          DeleteContentCommand(
            documentRange: DocumentSelection(
              base: DocumentPosition(nodeId: codeNodeId, nodePosition: TextNodePosition(offset: deleteStart)),
              extent: DocumentPosition(nodeId: codeNodeId, nodePosition: TextNodePosition(offset: plain.length)),
            ),
          ),
        )
        ..executeCommand(
          InsertNodeAfterNodeCommand(
            existingNodeId: codeNodeId,
            newNode: ParagraphNode(id: newNodeId, text: AttributedText()),
          ),
        )
        ..executeCommand(
          ChangeSelectionCommand(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: newNodeId, nodePosition: const TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.insertContent,
            SelectionReason.userInteraction,
          ),
        );
      return;
    }

    executor
      ..executeCommand(
        InsertAttributedTextCommand(
          documentPosition: DocumentPosition(nodeId: codeNodeId, nodePosition: TextNodePosition(offset: clampedOffset)),
          textToInsert: AttributedText("\n"),
        ),
      )
      ..executeCommand(
        ChangeSelectionCommand(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: codeNodeId, nodePosition: TextNodePosition(offset: clampedOffset + 1)),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.userInteraction,
        ),
      );
  }
}

class _ExitFootnoteDefinitionCommand extends EditCommand {
  const _ExitFootnoteDefinitionCommand({
    required this.footnoteId,
    required this.offset,
    required this.newNodeId,
  });

  final String footnoteId;
  final int offset;
  final String newNodeId;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Exit ObsidianFootnoteDefinitionNode to paragraph";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final node = document.getNodeById(footnoteId);
    if (node is! ObsidianFootnoteDefinitionNode) {
      return;
    }
    final clamped = offset.clamp(0, node.text.length);
    final beforeText = node.text.copyText(0, clamped);
    final afterText = node.text.copyText(clamped);
    executor
      ..executeCommand(
        ReplaceNodeCommand(
          existingNodeId: node.id,
          newNode: ObsidianFootnoteDefinitionNode(
            id: node.id,
            label: node.label,
            text: beforeText,
          ),
        ),
      )
      ..executeCommand(
        InsertNodeAfterNodeCommand(
          existingNodeId: node.id,
          newNode: ParagraphNode(id: newNodeId, text: afterText),
        ),
      )
      ..executeCommand(
        ChangeSelectionCommand(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: newNodeId, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.userInteraction,
        ),
      );
  }
}
