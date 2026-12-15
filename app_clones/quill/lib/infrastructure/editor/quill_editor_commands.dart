import "package:feather/infrastructure/editor/document/quill_attributions.dart";
import "package:feather/infrastructure/editor/document/quill_nodes.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:super_editor/super_editor.dart";

/// Base class for Quill commands that can be dispatched directly to [Editor.execute].
abstract class QuillEditCommand extends EditCommand implements EditRequest {
  const QuillEditCommand();
}

/// Request handler that dispatches any [QuillEditCommand] directly to the [Editor].
EditCommand? quillEditRequestHandler(Editor editor, EditRequest request) {
  return request is QuillEditCommand ? request : null;
}

/// Toggle an inline boolean attribution (`bold`, `italic`, `underline`, `strike`,
/// `code`, `sub`, `super`) following Quill's exact selection/composer rules,
/// including mutual exclusion between `subscript` and `superscript`.
class QuillToggleInlineFormatCommand extends QuillEditCommand {
  const QuillToggleInlineFormatCommand(this.attribution);

  final Attribution attribution;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null) {
      return;
    }

    // Mutual exclusion for sub / super
    Attribution? exclusiveCounterpart;
    if (attribution == subscriptAttribution) {
      exclusiveCounterpart = superscriptAttribution;
    } else if (attribution == superscriptAttribution) {
      exclusiveCounterpart = subscriptAttribution;
    }

    if (selection.isCollapsed) {
      if (composer.preferences.currentAttributions.contains(attribution)) {
        composer.preferences.removeStyle(attribution);
      } else {
        if (exclusiveCounterpart != null) {
          composer.preferences.removeStyle(exclusiveCounterpart);
        }
        composer.preferences.addStyle(attribution);
      }
      return;
    }

    if (exclusiveCounterpart != null) {
      executor.executeCommand(
        RemoveTextAttributionsCommand(
          documentRange: selection,
          attributions: {exclusiveCounterpart},
        ),
      );
    }

    executor.executeCommand(
      ToggleTextAttributionsCommand(
        documentRange: selection,
        attributions: {attribution},
      ),
    );
  }
}

/// Replaces any existing attribution matching [predicate] with [replacement]
/// (or removes all matching attributions if [replacement] is `null`).
/// Used for exclusive Quill inline formats: `font`, `size`, `color`, `background`.
class QuillSetExclusiveInlineFormatCommand extends QuillEditCommand {
  const QuillSetExclusiveInlineFormatCommand({
    required this.predicate,
    this.replacement,
  });

  final bool Function(Attribution) predicate;
  final Attribution? replacement;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null) {
      return;
    }

    if (selection.isCollapsed) {
      composer.preferences.currentAttributions.where(predicate).toSet().forEach(composer.preferences.removeStyle);
      if (replacement != null) {
        composer.preferences.addStyle(replacement!);
      }
      return;
    }

    final range = _normalizeRange(document, selection);
    final nodes = document.getNodesInside(range.start, range.end);
    for (final node in nodes) {
      if (node is! TextNode || node.text.isEmpty) {
        continue;
      }
      final startOffset = node.id == range.start.nodeId && range.start.nodePosition is TextNodePosition
          ? (range.start.nodePosition as TextNodePosition).offset
          : 0;
      final endOffset = node.id == range.end.nodeId && range.end.nodePosition is TextNodePosition
          ? (range.end.nodePosition as TextNodePosition).offset
          : node.text.length;
      if (startOffset >= endOffset) {
        continue;
      }
      final existing = node.text
          .getAttributionSpansInRange(
            attributionFilter: predicate,
            range: SpanRange(startOffset, endOffset - 1),
          )
          .map((s) => s.attribution)
          .toSet();
      final nodeRange = DocumentRange(
        start: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: startOffset)),
        end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: endOffset)),
      );
      if (existing.isNotEmpty) {
        executor.executeCommand(
          RemoveTextAttributionsCommand(documentRange: nodeRange, attributions: existing),
        );
      }
      if (replacement != null) {
        executor.executeCommand(
          AddTextAttributionsCommand(documentRange: nodeRange, attributions: {replacement!}),
        );
      }
    }
  }
}

/// Applies or updates a hyperlink on the current selection (or updates the
/// link span enclosing a collapsed caret). Normalizes URLs / `mailto:`.
class QuillApplyLinkCommand extends QuillEditCommand {
  const QuillApplyLinkCommand(this.rawUrl);

  final String rawUrl;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null) {
      return;
    }

    final normalized = normalizeQuillLinkUrl(rawUrl);
    if (normalized.isEmpty) {
      executor.executeCommand(const QuillRemoveLinkCommand());
      return;
    }

    final newLink = LinkAttribution.fromUri(Uri.tryParse(normalized) ?? Uri.parse("https://quilljs.com"));

    if (selection.isCollapsed) {
      final node = document.getNodeById(selection.extent.nodeId);
      if (node is TextNode && selection.extent.nodePosition is TextNodePosition) {
        final offset = (selection.extent.nodePosition as TextNodePosition).offset;
        final existingSpan = _findLinkSpanAt(node, offset);
        if (existingSpan != null) {
          final spanRange = DocumentRange(
            start: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: existingSpan.start)),
            end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: existingSpan.end + 1)),
          );
          executor
            ..executeCommand(
              RemoveTextAttributionsCommand(
                documentRange: spanRange,
                attributions: {existingSpan.attribution},
              ),
            )
            ..executeCommand(
              AddTextAttributionsCommand(
                documentRange: spanRange,
                attributions: {newLink},
              ),
            );
          return;
        }
        // No existing link at collapsed caret: insert URL text as a link.
        executor.executeCommand(
          InsertTextCommand(
            documentPosition: selection.extent,
            textToInsert: normalized,
            attributions: {newLink},
          ),
        );
      }
      return;
    }

    executor.executeCommand(
      QuillSetExclusiveInlineFormatCommand(
        predicate: (a) => a is LinkAttribution,
        replacement: newLink,
      ),
    );
  }
}

/// Removes any hyperlink from the current selection or the link enclosing a collapsed caret.
class QuillRemoveLinkCommand extends QuillEditCommand {
  const QuillRemoveLinkCommand();

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null) {
      return;
    }

    if (selection.isCollapsed) {
      final node = document.getNodeById(selection.extent.nodeId);
      if (node is TextNode && selection.extent.nodePosition is TextNodePosition) {
        final offset = (selection.extent.nodePosition as TextNodePosition).offset;
        final existingSpan = _findLinkSpanAt(node, offset);
        if (existingSpan != null) {
          final spanRange = DocumentRange(
            start: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: existingSpan.start)),
            end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: existingSpan.end + 1)),
          );
          executor.executeCommand(
            RemoveTextAttributionsCommand(
              documentRange: spanRange,
              attributions: {existingSpan.attribution},
            ),
          );
        }
      }
      return;
    }

    executor.executeCommand(
      QuillSetExclusiveInlineFormatCommand(
        predicate: (a) => a is LinkAttribution,
      ),
    );
  }
}

/// Quill `clean` (`Tx`) command: clears composer inline styles on collapsed caret;
/// strips all inline styles and resets block formatting on expanded selection.
class QuillCleanFormattingCommand extends QuillEditCommand {
  const QuillCleanFormattingCommand();

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null) {
      return;
    }

    if (selection.isCollapsed) {
      composer.preferences.clearStyles();
      return;
    }

    final range = _normalizeRange(document, selection);
    final nodes = document.getNodesInside(range.start, range.end).toList();
    final changes = <EditEvent>[];
    for (final node in nodes) {
      if (node is! TextNode) {
        continue;
      }
      if (node.text.isNotEmpty) {
        final startOffset = node.id == range.start.nodeId && range.start.nodePosition is TextNodePosition
            ? (range.start.nodePosition as TextNodePosition).offset
            : 0;
        final endOffset = node.id == range.end.nodeId && range.end.nodePosition is TextNodePosition
            ? (range.end.nodePosition as TextNodePosition).offset
            : node.text.length;
        if (startOffset < endOffset) {
          final allAttrs = node.text
              .getAttributionSpansInRange(
                attributionFilter: (a) => a is! QuillFormulaAttribution,
                range: SpanRange(startOffset, endOffset - 1),
              )
              .map((s) => s.attribution)
              .toSet();
          if (allAttrs.isNotEmpty) {
            executor.executeCommand(
              RemoveTextAttributionsCommand(
                documentRange: DocumentRange(
                  start: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: startOffset)),
                  end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: endOffset)),
                ),
                attributions: allAttrs,
              ),
            );
          }
        }
      }
      // Reset block format back to plain LTR left-aligned paragraph.
      final freshNode = document.getNodeById(node.id);
      if (freshNode is TextNode) {
        document.replaceNodeById(
          freshNode.id,
          ParagraphNode(
            id: freshNode.id,
            text: freshNode.text.copyText(0),
            metadata: const {"blockType": paragraphAttribution},
          ),
        );
        changes.add(DocumentEdit(NodeChangeEvent(freshNode.id)));
      }
    }
    if (changes.isNotEmpty) {
      executor.logChanges(changes);
    }
    composer.preferences.clearStyles();
  }
}

/// Sets or toggles a heading level (`1..6`, or `null` for Normal paragraph)
/// across all selected lines.
class QuillSetHeaderCommand extends QuillEditCommand {
  const QuillSetHeaderCommand(this.level);

  final int? level;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null) {
      return;
    }

    final targetAttr = _headerAttributionFor(level);
    final nodes = _selectedNodes(document, selection);
    final allAlreadyTarget = nodes.isNotEmpty &&
        nodes.every((n) => n is ParagraphNode && n.getMetadataValue("blockType") == targetAttr);

    final effectiveAttr = (level != null && allAlreadyTarget) ? paragraphAttribution : targetAttr;
    final changes = <EditEvent>[];
    for (final node in nodes) {
      if (node is! TextNode) {
        continue;
      }
      final meta = _preservedAlignmentMeta(node)..["blockType"] = effectiveAttr;
      document.replaceNodeById(
        node.id,
        ParagraphNode(id: node.id, text: node.text.copyText(0), metadata: meta),
      );
      changes.add(DocumentEdit(NodeChangeEvent(node.id)));
    }
    if (changes.isNotEmpty) {
      executor.logChanges(changes);
    }
  }
}

/// Toggles single-line blockquote on all selected lines.
class QuillToggleBlockquoteCommand extends QuillEditCommand {
  const QuillToggleBlockquoteCommand();

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null) {
      return;
    }

    final nodes = _selectedNodes(document, selection);
    final allQuotes = nodes.isNotEmpty &&
        nodes.every((n) => n is ParagraphNode && n.getMetadataValue("blockType") == blockquoteAttribution);

    final changes = <EditEvent>[];
    for (final node in nodes) {
      if (node is! TextNode) {
        continue;
      }
      final meta = _preservedAlignmentMeta(node)
        ..["blockType"] = allQuotes ? paragraphAttribution : blockquoteAttribution;
      document.replaceNodeById(
        node.id,
        ParagraphNode(id: node.id, text: node.text.copyText(0), metadata: meta),
      );
      changes.add(DocumentEdit(NodeChangeEvent(node.id)));
    }
    if (changes.isNotEmpty) {
      executor.logChanges(changes);
    }
  }
}

/// Toggles line-oriented Quill v2 code block (`QuillCodeBlockLineNode`) on
/// selected lines only — splitting contiguous code blocks cleanly when toggled off.
class QuillToggleCodeBlockCommand extends QuillEditCommand {
  const QuillToggleCodeBlockCommand({this.language = "plain"});

  final String language;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null) {
      return;
    }

    final nodes = _selectedNodes(document, selection);
    final allCode = nodes.isNotEmpty && nodes.every((n) => n is QuillCodeBlockLineNode);

    final changes = <EditEvent>[];
    for (final node in nodes) {
      if (node is! TextNode) {
        continue;
      }
      if (allCode) {
        final meta = _preservedAlignmentMeta(node)..["blockType"] = paragraphAttribution;
        document.replaceNodeById(
          node.id,
          ParagraphNode(id: node.id, text: node.text.copyText(0), metadata: meta),
        );
      } else {
        document.replaceNodeById(
          node.id,
          QuillCodeBlockLineNode(
            id: node.id,
            text: AttributedText(node.text.toPlainText()),
            language: language,
          ),
        );
      }
      changes.add(DocumentEdit(NodeChangeEvent(node.id)));
    }
    if (changes.isNotEmpty) {
      executor.logChanges(changes);
    }
  }
}

/// Updates the syntax language for every contiguous [QuillCodeBlockLineNode]
/// sharing the same visual code block container as [anchorNodeId].
class QuillSetCodeBlockLanguageCommand extends QuillEditCommand {
  const QuillSetCodeBlockLanguageCommand({
    required this.anchorNodeId,
    required this.language,
  });

  final String anchorNodeId;
  final String language;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final anchorIndex = document.getNodeIndexById(anchorNodeId);
    if (anchorIndex < 0 || document.getNodeAt(anchorIndex) is! QuillCodeBlockLineNode) {
      return;
    }

    var start = anchorIndex;
    while (start > 0 && document.getNodeAt(start - 1) is QuillCodeBlockLineNode) {
      start--;
    }
    var end = anchorIndex;
    while (end < document.nodeCount - 1 && document.getNodeAt(end + 1) is QuillCodeBlockLineNode) {
      end++;
    }

    final changes = <EditEvent>[];
    for (var i = start; i <= end; i++) {
      final line = document.getNodeAt(i)! as QuillCodeBlockLineNode;
      document.replaceNodeById(line.id, line.copyWithLine(language: language));
      changes.add(DocumentEdit(NodeChangeEvent(line.id)));
    }
    if (changes.isNotEmpty) {
      executor.logChanges(changes);
    }
  }
}

/// Toggles ordered, bullet, or checklist list type on all selected lines.
class QuillToggleListCommand extends QuillEditCommand {
  const QuillToggleListCommand(this.listType);

  /// `'ordered'`, `'bullet'`, or `'check'`.
  final String listType;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null) {
      return;
    }

    final nodes = _selectedNodes(document, selection);
    final allTarget = nodes.isNotEmpty &&
        nodes.every((n) {
          if (listType == "ordered") {
            return n is ListItemNode && n.type == ListItemType.ordered;
          }
          if (listType == "bullet") {
            return n is ListItemNode && n.type == ListItemType.unordered;
          }
          return n is TaskNode;
        });

    final changes = <EditEvent>[];
    for (final node in nodes) {
      if (node is! TextNode) {
        continue;
      }
      final currentIndent = _nodeIndent(node);
      final meta = _preservedAlignmentMeta(node);
      if (allTarget) {
        meta["blockType"] = paragraphAttribution;
        if (currentIndent > 0) {
          meta[QuillMetadataKeys.indent] = currentIndent;
        }
        document.replaceNodeById(
          node.id,
          ParagraphNode(id: node.id, text: node.text.copyText(0), metadata: meta),
        );
      } else if (listType == "ordered") {
        document.replaceNodeById(
          node.id,
          ListItemNode(
            id: node.id,
            itemType: ListItemType.ordered,
            text: node.text.copyText(0),
            indent: currentIndent,
            metadata: meta,
          ),
        );
      } else if (listType == "bullet") {
        document.replaceNodeById(
          node.id,
          ListItemNode(
            id: node.id,
            itemType: ListItemType.unordered,
            text: node.text.copyText(0),
            indent: currentIndent,
            metadata: meta,
          ),
        );
      } else {
        document.replaceNodeById(
          node.id,
          TaskNode(
            id: node.id,
            text: node.text.copyText(0),
            isComplete: false,
            indent: currentIndent,
            metadata: meta,
          ),
        );
      }
      changes.add(DocumentEdit(NodeChangeEvent(node.id)));
    }
    if (changes.isNotEmpty) {
      executor.logChanges(changes);
    }
  }
}

/// Toggles checked/unchecked state on a [TaskNode] checklist item.
class QuillToggleChecklistItemCommand extends QuillEditCommand {
  const QuillToggleChecklistItemCommand(this.nodeId);

  final String nodeId;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final node = document.getNodeById(nodeId);
    if (node is! TaskNode) {
      return;
    }
    document.replaceNodeById(
      node.id,
      TaskNode(
        id: node.id,
        text: node.text.copyText(0),
        isComplete: !node.isComplete,
        indent: node.indent,
        metadata: node.copyMetadata(),
      ),
    );
    executor.logChanges([
      DocumentEdit(NodeChangeEvent(node.id)),
    ]);
  }
}

/// Adjusts indentation by [delta] (`+1` or `-1`), automatically inverting
/// direction under RTL when [fromToolbar] is true, clamped to `0..8`.
class QuillChangeIndentCommand extends QuillEditCommand {
  const QuillChangeIndentCommand(
    this.delta, {
    this.fromToolbar = true,
  });

  final int delta;
  final bool fromToolbar;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null) {
      return;
    }

    final changes = <EditEvent>[];
    for (final node in _selectedNodes(document, selection)) {
      if (node is QuillCodeBlockLineNode) {
        continue;
      }
      final isRtl = node.getMetadataValue(QuillMetadataKeys.direction) == "rtl";
      final effectiveDelta = (fromToolbar && isRtl) ? -delta : delta;
      final nextIndent = (_nodeIndent(node) + effectiveDelta).clamp(0, QuillMetrics.maxIndentLevel);

      if (node is ListItemNode) {
        document.replaceNodeById(
          node.id,
          ListItemNode(
            id: node.id,
            itemType: node.type,
            text: node.text.copyText(0),
            indent: nextIndent,
            metadata: node.copyMetadata(),
          ),
        );
        changes.add(DocumentEdit(NodeChangeEvent(node.id)));
      } else if (node is TaskNode) {
        document.replaceNodeById(
          node.id,
          TaskNode(
            id: node.id,
            text: node.text.copyText(0),
            isComplete: node.isComplete,
            indent: nextIndent,
            metadata: node.copyMetadata(),
          ),
        );
        changes.add(DocumentEdit(NodeChangeEvent(node.id)));
      } else if (node is ParagraphNode) {
        final meta = node.copyMetadata();
        if (nextIndent == 0) {
          meta.remove(QuillMetadataKeys.indent);
        } else {
          meta[QuillMetadataKeys.indent] = nextIndent;
        }
        document.replaceNodeById(
          node.id,
          ParagraphNode(id: node.id, text: node.text.copyText(0), metadata: meta),
        );
        changes.add(DocumentEdit(NodeChangeEvent(node.id)));
      }
    }
    if (changes.isNotEmpty) {
      executor.logChanges(changes);
    }
  }
}

/// Toggles LTR / RTL direction on selected blocks with Quill's exact
/// `direction: rtl` ↔ `align: right` automatic coupling (`toolbar.ts`).
class QuillToggleDirectionCommand extends QuillEditCommand {
  const QuillToggleDirectionCommand();

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null) {
      return;
    }

    final nodes = _selectedNodes(document, selection);
    final allRtl = nodes.isNotEmpty && nodes.every((n) => n.getMetadataValue(QuillMetadataKeys.direction) == "rtl");

    final changes = <EditEvent>[];
    for (final node in nodes) {
      final meta = node.copyMetadata();
      final align = meta[QuillMetadataKeys.textAlign];
      if (allRtl) {
        meta.remove(QuillMetadataKeys.direction);
        if (align == "right") {
          meta.remove(QuillMetadataKeys.textAlign);
        }
      } else {
        meta[QuillMetadataKeys.direction] = "rtl";
        if (align == null || align == "left") {
          meta[QuillMetadataKeys.textAlign] = "right";
        }
      }
      document.replaceNodeById(node.id, node.copyAndReplaceMetadata(meta));
      changes.add(DocumentEdit(NodeChangeEvent(node.id)));
    }
    if (changes.isNotEmpty) {
      executor.logChanges(changes);
    }
  }
}

/// Sets horizontal text/embed alignment (`left`, `center`, `right`, `justify`)
/// across all selected blocks including images and videos.
class QuillSetAlignmentCommand extends QuillEditCommand {
  const QuillSetAlignmentCommand(this.align);

  /// `'left'`, `'center'`, `'right'`, or `'justify'`.
  final String align;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    if (selection == null) {
      return;
    }

    final changes = <EditEvent>[];
    for (final node in _selectedNodes(document, selection)) {
      final meta = node.copyMetadata();
      if (align == "left") {
        meta.remove(QuillMetadataKeys.textAlign);
      } else {
        meta[QuillMetadataKeys.textAlign] = align;
      }
      document.replaceNodeById(node.id, node.copyAndReplaceMetadata(meta));
      changes.add(DocumentEdit(NodeChangeEvent(node.id)));
    }
    if (changes.isNotEmpty) {
      executor.logChanges(changes);
    }
  }
}

/// Inserts an atomic inline KaTeX formula placeholder followed by a trailing space.
class QuillInsertFormulaCommand extends QuillEditCommand {
  const QuillInsertFormulaCommand(this.expression);

  final String expression;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    final trimmed = expression.trim();
    if (selection == null || trimmed.isEmpty) {
      return;
    }
    if (!selection.isCollapsed) {
      executor.executeCommand(DeleteContentCommand(documentRange: selection));
    }
    executor
      ..executeCommand(
        InsertInlinePlaceholderAtCaretCommand(QuillFormulaPlaceholder(trimmed)),
      )
      ..executeCommand(
        InsertTextCommand(
          documentPosition: composer.selection!.extent,
          textToInsert: " ",
          attributions: const {},
        ),
      );
  }
}

/// Inserts a responsive [ImageNode] embed below the current node.
class QuillInsertImageCommand extends QuillEditCommand {
  const QuillInsertImageCommand(this.imageUrl);

  final String imageUrl;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final trimmed = imageUrl.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final insertIndex = composer.selection != null
        ? (document.getNodeIndexById(composer.selection!.extent.nodeId) + 1).clamp(0, document.nodeCount)
        : document.nodeCount;
    final imageId = Editor.createNodeId();
    final trailingId = Editor.createNodeId();
    document
      ..insertNodeAt(insertIndex, ImageNode(id: imageId, imageUrl: trimmed))
      ..insertNodeAt(insertIndex + 1, ParagraphNode(id: trailingId, text: AttributedText()));
    final oldSelection = composer.selection;
    final newSelection = DocumentSelection.collapsed(
      position: DocumentPosition(nodeId: trailingId, nodePosition: const TextNodePosition(offset: 0)),
    );
    composer.setSelectionWithReason(newSelection, SelectionReason.userInteraction);
    executor.logChanges([
      DocumentEdit(NodeInsertedEvent(imageId, insertIndex)),
      DocumentEdit(NodeInsertedEvent(trailingId, insertIndex + 1)),
      SelectionChangeEvent(
        oldSelection: oldSelection,
        newSelection: newSelection,
        changeType: SelectionChangeType.placeCaret,
        reason: SelectionReason.userInteraction,
      ),
    ]);
  }
}

/// Inserts a normalized [QuillVideoNode] embed below the current node.
class QuillInsertVideoCommand extends QuillEditCommand {
  const QuillInsertVideoCommand(this.rawUrl);

  final String rawUrl;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final normalized = normalizeQuillVideoUrl(rawUrl);
    if (normalized.isEmpty) {
      return;
    }
    final insertIndex = composer.selection != null
        ? (document.getNodeIndexById(composer.selection!.extent.nodeId) + 1).clamp(0, document.nodeCount)
        : document.nodeCount;
    final videoId = Editor.createNodeId();
    final trailingId = Editor.createNodeId();
    document
      ..insertNodeAt(insertIndex, QuillVideoNode(id: videoId, videoUrl: normalized))
      ..insertNodeAt(insertIndex + 1, ParagraphNode(id: trailingId, text: AttributedText()));
    final oldSelection = composer.selection;
    final newSelection = DocumentSelection.collapsed(
      position: DocumentPosition(nodeId: trailingId, nodePosition: const TextNodePosition(offset: 0)),
    );
    composer.setSelectionWithReason(newSelection, SelectionReason.userInteraction);
    executor.logChanges([
      DocumentEdit(NodeInsertedEvent(videoId, insertIndex)),
      DocumentEdit(NodeInsertedEvent(trailingId, insertIndex + 1)),
      SelectionChangeEvent(
        oldSelection: oldSelection,
        newSelection: newSelection,
        changeType: SelectionChangeType.placeCaret,
        reason: SelectionReason.userInteraction,
      ),
    ]);
  }
}

/// Headless Quill v2 Table API commands (`modules/table.ts`).
class QuillInsertTableCommand extends QuillEditCommand {
  const QuillInsertTableCommand({
    required this.rowCount,
    required this.columnCount,
  });

  final int rowCount;
  final int columnCount;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final insertIndex = composer.selection != null
        ? (document.getNodeIndexById(composer.selection!.extent.nodeId) + 1).clamp(0, document.nodeCount)
        : document.nodeCount;
    final rows = List.generate(
      rowCount,
      (_) => List.generate(
        columnCount,
        (_) => QuillTableCell(id: Editor.createNodeId(), text: AttributedText()),
      ),
    );
    final tableId = Editor.createNodeId();
    final trailingId = Editor.createNodeId();
    document
      ..insertNodeAt(insertIndex, QuillTableNode(id: tableId, rows: rows))
      ..insertNodeAt(insertIndex + 1, ParagraphNode(id: trailingId, text: AttributedText()));
    executor.logChanges([
      DocumentEdit(NodeInsertedEvent(tableId, insertIndex)),
      DocumentEdit(NodeInsertedEvent(trailingId, insertIndex + 1)),
    ]);
  }
}

enum QuillTableMutation {
  insertRowAbove,
  insertRowBelow,
  insertColumnLeft,
  insertColumnRight,
  deleteRow,
  deleteColumn,
  deleteTable,
}

class QuillMutateTableCommand extends QuillEditCommand {
  const QuillMutateTableCommand({
    required this.tableNodeId,
    required this.mutation,
    this.rowIndex = 0,
    this.columnIndex = 0,
  });

  final String tableNodeId;
  final QuillTableMutation mutation;
  final int rowIndex;
  final int columnIndex;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final node = document.getNodeById(tableNodeId);
    if (node is! QuillTableNode) {
      return;
    }

    if (mutation == QuillTableMutation.deleteTable) {
      document.deleteNode(tableNodeId);
      final changes = <EditEvent>[DocumentEdit(NodeRemovedEvent(tableNodeId, node))];
      if (document.nodeCount == 0) {
        final fallbackId = Editor.createNodeId();
        document.insertNodeAt(0, ParagraphNode(id: fallbackId, text: AttributedText()));
        changes.add(DocumentEdit(NodeInsertedEvent(fallbackId, 0)));
      }
      executor.logChanges(changes);
      return;
    }

    final rows = node.rows.map(List<QuillTableCell>.from).toList();
    final cols = node.columnCount;
    final rIdx = rowIndex.clamp(0, rows.length - 1);
    final cIdx = columnIndex.clamp(0, cols - 1);

    switch (mutation) {
      case QuillTableMutation.insertRowAbove:
        rows.insert(
          rIdx,
          List.generate(cols, (_) => QuillTableCell(id: Editor.createNodeId(), text: AttributedText())),
        );
      case QuillTableMutation.insertRowBelow:
        rows.insert(
          rIdx + 1,
          List.generate(cols, (_) => QuillTableCell(id: Editor.createNodeId(), text: AttributedText())),
        );
      case QuillTableMutation.insertColumnLeft:
        for (final row in rows) {
          row.insert(cIdx, QuillTableCell(id: Editor.createNodeId(), text: AttributedText()));
        }
      case QuillTableMutation.insertColumnRight:
        for (final row in rows) {
          row.insert(cIdx + 1, QuillTableCell(id: Editor.createNodeId(), text: AttributedText()));
        }
      case QuillTableMutation.deleteRow:
        if (rows.length <= 1) {
          document.deleteNode(tableNodeId);
          final changes = <EditEvent>[DocumentEdit(NodeRemovedEvent(tableNodeId, node))];
          if (document.nodeCount == 0) {
            final fallbackId = Editor.createNodeId();
            document.insertNodeAt(0, ParagraphNode(id: fallbackId, text: AttributedText()));
            changes.add(DocumentEdit(NodeInsertedEvent(fallbackId, 0)));
          }
          executor.logChanges(changes);
          return;
        }
        rows.removeAt(rIdx);
      case QuillTableMutation.deleteColumn:
        if (cols <= 1) {
          document.deleteNode(tableNodeId);
          final changes = <EditEvent>[DocumentEdit(NodeRemovedEvent(tableNodeId, node))];
          if (document.nodeCount == 0) {
            final fallbackId = Editor.createNodeId();
            document.insertNodeAt(0, ParagraphNode(id: fallbackId, text: AttributedText()));
            changes.add(DocumentEdit(NodeInsertedEvent(fallbackId, 0)));
          }
          executor.logChanges(changes);
          return;
        }
        for (final row in rows) {
          row.removeAt(cIdx);
        }
      case QuillTableMutation.deleteTable:
        break;
    }

    document.replaceNodeById(tableNodeId, node.copyWithRows(rows));
    executor.logChanges([
      DocumentEdit(NodeChangeEvent(tableNodeId)),
    ]);
  }
}

class QuillUpdateTableCellCommand extends QuillEditCommand {
  const QuillUpdateTableCellCommand({
    required this.tableNodeId,
    required this.rowIndex,
    required this.columnIndex,
    required this.text,
  });

  final String tableNodeId;
  final int rowIndex;
  final int columnIndex;
  final AttributedText text;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final node = document.getNodeById(tableNodeId);
    if (node is! QuillTableNode) {
      return;
    }
    if (rowIndex < 0 || rowIndex >= node.rowCount || columnIndex < 0 || columnIndex >= node.columnCount) {
      return;
    }
    final rows = node.rows.map(List<QuillTableCell>.from).toList();
    rows[rowIndex][columnIndex] = rows[rowIndex][columnIndex].copyWith(text: text);
    document.replaceNodeById(tableNodeId, node.copyWithRows(rows));
    executor.logChanges([
      DocumentEdit(NodeChangeEvent(tableNodeId)),
    ]);
  }
}

/// Replaces all document nodes atomically (used by [QuillUndoHistory]).
class QuillReplaceDocumentSnapshotCommand extends QuillEditCommand {
  const QuillReplaceDocumentSnapshotCommand({
    required this.nodes,
    this.selection,
  });

  final List<DocumentNode> nodes;
  final DocumentSelection? selection;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.find<MutableDocument>(Editor.documentKey);
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final changes = <EditEvent>[];
    final existing = [for (var i = 0; i < document.nodeCount; i++) document.getNodeAt(i)!];
    for (final existingNode in existing) {
      document.deleteNode(existingNode.id);
      changes.add(DocumentEdit(NodeRemovedEvent(existingNode.id, existingNode)));
    }
    for (var i = 0; i < nodes.length; i++) {
      final cloned = _cloneNode(nodes[i]);
      document.insertNodeAt(i, cloned);
      changes.add(DocumentEdit(NodeInsertedEvent(cloned.id, i)));
    }
    if (selection != null &&
        document.getNodeById(selection!.base.nodeId) != null &&
        document.getNodeById(selection!.extent.nodeId) != null) {
      final oldSelection = composer.selection;
      composer.setSelectionWithReason(selection, SelectionReason.contentChange);
      changes.add(
        SelectionChangeEvent(
          oldSelection: oldSelection,
          newSelection: selection,
          changeType: SelectionChangeType.placeCaret,
          reason: SelectionReason.contentChange,
        ),
      );
    }
    if (changes.isNotEmpty) {
      executor.logChanges(changes);
    }
  }
}

/// Headless Quill v2 Undo/Redo history stack (`modules/history.ts`: 1000ms
/// coalesce window, max 100 entries).
class QuillUndoHistory {
  QuillUndoHistory({
    this.maxStack = 100,
    this.coalesceDelay = const Duration(milliseconds: 1000),
  });

  final int maxStack;
  final Duration coalesceDelay;

  final List<_HistoryEntry> _undoStack = [];
  final List<_HistoryEntry> _redoStack = [];
  DateTime? _lastRecordedAt;
  var _isReplaying = false;

  bool get canUndo => _undoStack.length > 1;
  bool get canRedo => _redoStack.isNotEmpty;

  void reset(Document document, DocumentSelection? selection) {
    _undoStack
      ..clear()
      ..add(_capture(document, selection));
    _redoStack.clear();
    _lastRecordedAt = DateTime.now();
  }

  void record(Document document, DocumentSelection? selection, {bool forceNewEntry = false}) {
    if (_isReplaying) {
      return;
    }
    final now = DateTime.now();
    final entry = _capture(document, selection);
    if (_undoStack.isNotEmpty && _sameContent(_undoStack.last, entry)) {
      return;
    }
    final shouldCoalesce = !forceNewEntry &&
        _undoStack.length > 1 &&
        _lastRecordedAt != null &&
        now.difference(_lastRecordedAt!) < coalesceDelay;
    if (shouldCoalesce) {
      _undoStack[_undoStack.length - 1] = entry;
    } else {
      _undoStack.add(entry);
      if (_undoStack.length > maxStack) {
        _undoStack.removeAt(0);
      }
    }
    _redoStack.clear();
    _lastRecordedAt = now;
  }

  bool undo(Editor editor) {
    if (!canUndo) {
      return false;
    }
    _isReplaying = true;
    try {
      final current = _undoStack.removeLast();
      _redoStack.add(current);
      final target = _undoStack.last;
      editor.execute([
        QuillReplaceDocumentSnapshotCommand(nodes: target.nodes, selection: target.selection),
      ]);
      _lastRecordedAt = null;
      return true;
    } finally {
      _isReplaying = false;
    }
  }

  bool redo(Editor editor) {
    if (!canRedo) {
      return false;
    }
    _isReplaying = true;
    try {
      final target = _redoStack.removeLast();
      _undoStack.add(target);
      editor.execute([
        QuillReplaceDocumentSnapshotCommand(nodes: target.nodes, selection: target.selection),
      ]);
      _lastRecordedAt = null;
      return true;
    } finally {
      _isReplaying = false;
    }
  }

  _HistoryEntry _capture(Document document, DocumentSelection? selection) {
    return _HistoryEntry(
      nodes: [for (var i = 0; i < document.nodeCount; i++) _cloneNode(document.getNodeAt(i)!)],
      selection: selection,
    );
  }

  bool _sameContent(_HistoryEntry a, _HistoryEntry b) {
    if (a.nodes.length != b.nodes.length) {
      return false;
    }
    for (var i = 0; i < a.nodes.length; i++) {
      if (!a.nodes[i].hasEquivalentContent(b.nodes[i])) {
        return false;
      }
    }
    return true;
  }
}

class _HistoryEntry {
  const _HistoryEntry({required this.nodes, required this.selection});

  final List<DocumentNode> nodes;
  final DocumentSelection? selection;
}

DocumentNode _cloneNode(DocumentNode node) {
  if (node is QuillCodeBlockLineNode) {
    return node.copyWithLine();
  }
  if (node is ParagraphNode) {
    return ParagraphNode(id: node.id, text: node.text.copyText(0), metadata: node.copyMetadata());
  }
  if (node is ListItemNode) {
    return ListItemNode(
      id: node.id,
      itemType: node.type,
      text: node.text.copyText(0),
      indent: node.indent,
      metadata: node.copyMetadata(),
    );
  }
  if (node is TaskNode) {
    return TaskNode(
      id: node.id,
      text: node.text.copyText(0),
      isComplete: node.isComplete,
      indent: node.indent,
      metadata: node.copyMetadata(),
    );
  }
  if (node is ImageNode) {
    return ImageNode(id: node.id, imageUrl: node.imageUrl, metadata: node.copyMetadata());
  }
  if (node is QuillVideoNode) {
    return QuillVideoNode(id: node.id, videoUrl: node.videoUrl, metadata: node.copyMetadata());
  }
  if (node is QuillTableNode) {
    return QuillTableNode(
      id: node.id,
      rows: node.rows.map((r) => r.map((c) => c.copyWith()).toList()).toList(),
      metadata: node.copyMetadata(),
    );
  }
  return node;
}

DocumentRange _normalizeRange(Document document, DocumentSelection selection) {
  final baseIdx = document.getNodeIndexById(selection.base.nodeId);
  final extentIdx = document.getNodeIndexById(selection.extent.nodeId);
  if (baseIdx < extentIdx) {
    return DocumentRange(start: selection.base, end: selection.extent);
  }
  if (baseIdx > extentIdx) {
    return DocumentRange(start: selection.extent, end: selection.base);
  }
  final bPos = selection.base.nodePosition;
  final ePos = selection.extent.nodePosition;
  if (bPos is TextNodePosition && ePos is TextNodePosition && bPos.offset > ePos.offset) {
    return DocumentRange(start: selection.extent, end: selection.base);
  }
  return DocumentRange(start: selection.base, end: selection.extent);
}

List<DocumentNode> _selectedNodes(Document document, DocumentSelection selection) {
  final range = _normalizeRange(document, selection);
  return document.getNodesInside(range.start, range.end);
}

int _nodeIndent(DocumentNode node) {
  if (node is ListItemNode) {
    return node.indent;
  }
  if (node is TaskNode) {
    return node.indent;
  }
  final raw = node.getMetadataValue(QuillMetadataKeys.indent);
  return raw is int ? raw : 0;
}

Map<String, dynamic> _preservedAlignmentMeta(DocumentNode node) {
  final meta = <String, dynamic>{};
  final align = node.getMetadataValue(QuillMetadataKeys.textAlign);
  if (align != null) {
    meta[QuillMetadataKeys.textAlign] = align;
  }
  final dir = node.getMetadataValue(QuillMetadataKeys.direction);
  if (dir != null) {
    meta[QuillMetadataKeys.direction] = dir;
  }
  return meta;
}

Attribution _headerAttributionFor(int? level) {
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

AttributionSpan? _findLinkSpanAt(TextNode node, int offset) {
  if (node.text.isEmpty) {
    return null;
  }
  final probe = (offset > 0 ? offset - 1 : 0).clamp(0, node.text.length - 1);
  final spans = node.text.getAttributionSpansInRange(
    attributionFilter: (a) => a is LinkAttribution,
    range: SpanRange(probe, probe),
  );
  if (spans.isNotEmpty) {
    return spans.first;
  }
  if (offset < node.text.length) {
    final forward = node.text.getAttributionSpansInRange(
      attributionFilter: (a) => a is LinkAttribution,
      range: SpanRange(offset, offset),
    );
    if (forward.isNotEmpty) {
      return forward.first;
    }
  }
  return null;
}
