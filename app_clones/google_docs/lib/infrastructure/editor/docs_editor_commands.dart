import "dart:math" as math;

import "package:example_docs/infrastructure/editor/document/docs_attributions.dart";
import "package:example_docs/infrastructure/editor/document/docs_nodes.dart";
import "package:super_editor/super_editor.dart";

// =============================================================================
// Custom Edit Requests & Handler
// =============================================================================

/// Replaces a [DocsSmartChipPlaceholder] matching [chipId] anywhere in the document
/// (including inside [DocsTableNode] cells).
class UpdateSmartChipRequest implements EditRequest {
  const UpdateSmartChipRequest({
    required this.chipId,
    required this.updatedChip,
  });

  final String chipId;
  final DocsSmartChipPlaceholder updatedChip;
}

/// Inserts a block [DocumentNode] cleanly after the active caret node (or replaces empty paragraph)
/// and ensures a trailing editable paragraph exists below.
class InsertDocsBlockNodeRequest implements EditRequest {
  const InsertDocsBlockNodeRequest({
    required this.node,
    this.focusInsertedNode = false,
  });

  final DocumentNode node;
  final bool focusInsertedNode;
}

/// Replaces a [DocsTableNode] with an updated copy (cell edits, styling, row/col ops).
class ReplaceDocsTableRequest implements EditRequest {
  const ReplaceDocsTableRequest({
    required this.updatedTable,
    this.newSelection,
  });

  final DocsTableNode updatedTable;
  final DocumentSelection? newSelection;
}

/// Updates language of a [DocsCodeBlockNode].
class ChangeCodeBlockLanguageRequest implements EditRequest {
  const ChangeCodeBlockLanguageRequest({
    required this.nodeId,
    required this.language,
  });

  final String nodeId;
  final String language;
}

/// Replaces a [DocsImageNode] with updated dimensions, wrap mode, alignment, caption, or alt text.
class UpdateDocsImageRequest implements EditRequest {
  const UpdateDocsImageRequest({required this.updatedImage});

  final DocsImageNode updatedImage;
}

/// Updates paragraph metadata (indents, spacing, collapse state, checklist strikethrough)
/// across all nodes covered by the current selection (or a single [nodeId]).
class UpdateParagraphMetadataRequest implements EditRequest {
  const UpdateParagraphMetadataRequest({
    required this.updates,
    this.nodeId,
  });

  final Map<String, dynamic> updates;
  final String? nodeId;
}

/// Clears all inline formatting attributions from the active selection (or current composer prefs)
/// and resets block style to Normal text if requested.
class ClearDocsFormattingRequest implements EditRequest {
  const ClearDocsFormattingRequest();
}

/// Replaces all occurrences of [query] with [replacement] across the document.
class ReplaceTextOccurrencesRequest implements EditRequest {
  const ReplaceTextOccurrencesRequest({
    required this.query,
    required this.replacement,
    this.matchCase = false,
    this.replaceAll = true,
    this.targetNodeId,
    this.targetOffset,
  });

  final String query;
  final String replacement;
  final bool matchCase;
  final bool replaceAll;
  final String? targetNodeId;
  final int? targetOffset;
}

/// Commits (accepts) or reverts (rejects) a Suggesting mode edit by [suggestionId].
class ResolveSuggestionEditRequest implements EditRequest {
  const ResolveSuggestionEditRequest({
    required this.suggestionId,
    required this.accept,
  });

  final String suggestionId;
  final bool accept;
}

/// Request handler registered on the Google Docs [Editor].
EditCommand? docsEditorRequestHandler(Editor editor, EditRequest request) {
  if (request is UpdateSmartChipRequest) {
    return _UpdateSmartChipCommand(chipId: request.chipId, updatedChip: request.updatedChip);
  }
  if (request is InsertDocsBlockNodeRequest) {
    return _InsertDocsBlockNodeCommand(node: request.node, focusInsertedNode: request.focusInsertedNode);
  }
  if (request is ReplaceDocsTableRequest) {
    return _ReplaceDocsTableCommand(updatedTable: request.updatedTable, newSelection: request.newSelection);
  }
  if (request is ChangeCodeBlockLanguageRequest) {
    return _ChangeCodeBlockLanguageCommand(nodeId: request.nodeId, language: request.language);
  }
  if (request is UpdateDocsImageRequest) {
    return _UpdateDocsImageCommand(updatedImage: request.updatedImage);
  }
  if (request is UpdateParagraphMetadataRequest) {
    return _UpdateParagraphMetadataCommand(updates: request.updates, nodeId: request.nodeId);
  }
  if (request is ClearDocsFormattingRequest) {
    return const _ClearDocsFormattingCommand();
  }
  if (request is ReplaceTextOccurrencesRequest) {
    return _ReplaceTextOccurrencesCommand(request);
  }
  if (request is ResolveSuggestionEditRequest) {
    return _ResolveSuggestionEditCommand(suggestionId: request.suggestionId, accept: request.accept);
  }
  return null;
}

// =============================================================================
// Command Implementations
// =============================================================================

class _UpdateSmartChipCommand extends EditCommand {
  const _UpdateSmartChipCommand({
    required this.chipId,
    required this.updatedChip,
  });

  final String chipId;
  final DocsSmartChipPlaceholder updatedChip;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Update Smart Chip '$chipId'";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final doc = context.document;
    for (var i = 0; i < doc.nodeCount; i++) {
      final node = doc.getNodeAt(i);
      if (node is TextNode) {
        final updatedText = _replacePlaceholderInAttributedText(node.text, chipId, updatedChip);
        if (updatedText == null) {
          continue;
        }
        doc.replaceNodeById(node.id, node.copyTextNodeWith(text: updatedText));
        executor.logChanges([DocumentEdit(NodeChangeEvent(node.id))]);
        return;
      } else if (node is DocsTableNode) {
        var changed = false;
        final nextRows = <List<DocsTableCell>>[];
        for (final row in node.rows) {
          final nextRow = <DocsTableCell>[];
          for (final cell in row) {
            final updatedText = _replacePlaceholderInAttributedText(cell.text, chipId, updatedChip);
            if (updatedText != null) {
              changed = true;
              nextRow.add(cell.copyWith(text: updatedText));
            } else {
              nextRow.add(cell);
            }
          }
          nextRows.add(nextRow);
        }
        if (changed) {
          doc.replaceNodeById(node.id, node.copyTableWith(rows: nextRows));
          executor.logChanges([DocumentEdit(NodeChangeEvent(node.id))]);
          return;
        }
      }
    }
  }

  AttributedText? _replacePlaceholderInAttributedText(
    AttributedText source,
    String targetId,
    DocsSmartChipPlaceholder replacement,
  ) {
    for (final entry in source.placeholders.entries) {
      final value = entry.value;
      if (value is! DocsSmartChipPlaceholder || value.id != targetId) {
        continue;
      }
      final nextPlaceholders = Map<int, Object>.from(source.placeholders);
      nextPlaceholders[entry.key] = replacement;
      return AttributedText(
        source.toPlainText(includePlaceholders: false),
        source.spans,
        nextPlaceholders,
      );
    }
    return null;
  }
}

class _InsertDocsBlockNodeCommand extends EditCommand {
  const _InsertDocsBlockNodeCommand({
    required this.node,
    required this.focusInsertedNode,
  });

  final DocumentNode node;
  final bool focusInsertedNode;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Insert block node ${node.runtimeType}";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final doc = context.document;
    final selection = context.composer.selection;

    int insertIndex = doc.nodeCount;
    var replaceEmptyParagraph = false;
    String? replacedId;

    if (selection != null) {
      final extentIndex = doc.getNodeIndexById(selection.extent.nodeId);
      if (extentIndex >= 0) {
        final current = doc.getNodeAt(extentIndex);
        final currentBlockType = current?.getMetadataValue("blockType");
        if (current is ParagraphNode &&
            current.text.isEmpty &&
            (currentBlockType == null || currentBlockType == paragraphAttribution)) {
          insertIndex = extentIndex;
          replaceEmptyParagraph = true;
          replacedId = current.id;
        } else {
          insertIndex = extentIndex + 1;
        }
      }
    }

    if (replaceEmptyParagraph && replacedId != null) {
      doc.replaceNodeById(replacedId, node);
    } else {
      doc.insertNodeAt(insertIndex, node);
    }

    // Ensure an editable paragraph exists after the block node.
    final insertedIdx = doc.getNodeIndexById(node.id);
    String trailingParagraphId;
    if (insertedIdx == doc.nodeCount - 1 || doc.getNodeAt(insertedIdx + 1) is! TextNode) {
      trailingParagraphId = Editor.createNodeId();
      doc.insertNodeAt(
        insertedIdx + 1,
        ParagraphNode(id: trailingParagraphId, text: AttributedText()),
      );
    } else {
      trailingParagraphId = doc.getNodeAt(insertedIdx + 1)!.id;
    }

    final targetSelection = focusInsertedNode
        ? DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: node.id, nodePosition: node.beginningPosition),
          )
        : DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: trailingParagraphId, nodePosition: const TextNodePosition(offset: 0)),
          );

    executor
      ..executeCommand(
        ChangeSelectionCommand(
          targetSelection,
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      )
      ..logChanges([DocumentEdit(NodeInsertedEvent(node.id, insertedIdx))]);
  }
}

class _ReplaceDocsTableCommand extends EditCommand {
  const _ReplaceDocsTableCommand({
    required this.updatedTable,
    this.newSelection,
  });

  final DocsTableNode updatedTable;
  final DocumentSelection? newSelection;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Update DocsTableNode ${updatedTable.id}";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final doc = context.document;
    if (doc.getNodeById(updatedTable.id) == null) {
      return;
    }
    doc.replaceNodeById(updatedTable.id, updatedTable);
    if (newSelection != null) {
      executor.executeCommand(
        ChangeSelectionCommand(
          newSelection,
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      );
    }
    executor.logChanges([DocumentEdit(NodeChangeEvent(updatedTable.id))]);
  }
}

class _ChangeCodeBlockLanguageCommand extends EditCommand {
  const _ChangeCodeBlockLanguageCommand({
    required this.nodeId,
    required this.language,
  });

  final String nodeId;
  final String language;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Change code block language to $language";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final node = context.document.getNodeById(nodeId);
    if (node is! DocsCodeBlockNode) {
      return;
    }
    context.document.replaceNodeById(nodeId, node.copyCodeBlockWith(language: language));
    executor.logChanges([DocumentEdit(NodeChangeEvent(nodeId))]);
  }
}

class _UpdateDocsImageCommand extends EditCommand {
  const _UpdateDocsImageCommand({required this.updatedImage});

  final DocsImageNode updatedImage;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Update DocsImageNode ${updatedImage.id}";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final doc = context.document;
    if (doc.getNodeById(updatedImage.id) == null) {
      return;
    }
    doc.replaceNodeById(updatedImage.id, updatedImage);
    executor.logChanges([DocumentEdit(NodeChangeEvent(updatedImage.id))]);
  }
}

class _UpdateParagraphMetadataCommand extends EditCommand {
  const _UpdateParagraphMetadataCommand({
    required this.updates,
    this.nodeId,
  });

  final Map<String, dynamic> updates;
  final String? nodeId;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Update paragraph metadata $updates";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final doc = context.document;
    final targetIds = <String>[];

    if (nodeId != null) {
      targetIds.add(nodeId!);
    } else {
      final selection = context.composer.selection;
      if (selection == null) {
        return;
      }
      final nodes = doc.getNodesInside(selection.base, selection.extent);
      for (final n in nodes) {
        targetIds.add(n.id);
      }
    }

    final events = <EditEvent>[];
    for (final id in targetIds) {
      final node = doc.getNodeById(id);
      if (node == null) {
        continue;
      }
      final nextMeta = Map<String, dynamic>.from(node.metadata);
      for (final entry in updates.entries) {
        if (entry.value == null) {
          nextMeta.remove(entry.key);
        } else {
          nextMeta[entry.key] = entry.value;
        }
      }
      doc.replaceNodeById(id, node.copyAndReplaceMetadata(nextMeta));
      events.add(DocumentEdit(NodeChangeEvent(id)));
    }
    if (events.isNotEmpty) {
      executor.logChanges(events);
    }
  }
}

class _ClearDocsFormattingCommand extends EditCommand {
  const _ClearDocsFormattingCommand();

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Clear formatting";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final selection = context.composer.selection;
    if (selection == null) {
      return;
    }

    if (selection.isCollapsed) {
      context.composer.preferences.clearStyles();
      final node = context.document.getNodeById(selection.extent.nodeId);
      if (node is ParagraphNode) {
        final nextMeta = Map<String, dynamic>.from(node.metadata)
          ..["blockType"] = paragraphAttribution
          ..remove(DocsNodeMetadata.leftIndentPx)
          ..remove(DocsNodeMetadata.firstLineIndentPx)
          ..remove(DocsNodeMetadata.rightIndentPx)
          ..remove(DocsNodeMetadata.lineSpacing);
        context.document.replaceNodeById(node.id, node.copyAndReplaceMetadata(nextMeta));
        executor.logChanges([DocumentEdit(NodeChangeEvent(node.id))]);
      }
      return;
    }

    final doc = context.document;
    final nodes = doc.getNodesInside(selection.base, selection.extent);
    final removable = <Attribution>{};
    for (final node in nodes) {
      if (node is TextNode) {
        for (final marker in node.text.spans.markers) {
          final a = marker.attribution;
          if (a is! DocsCommentAttribution &&
              a is! DocsSuggestedInsertionAttribution &&
              a is! DocsSuggestedDeletionAttribution) {
            removable.add(a);
          }
        }
      }
    }

    if (removable.isNotEmpty) {
      executor.executeCommand(
        RemoveTextAttributionsCommand(
          documentRange: selection,
          attributions: removable,
        ),
      );
    }
    context.composer.preferences.clearStyles();
  }
}

class _ReplaceTextOccurrencesCommand extends EditCommand {
  const _ReplaceTextOccurrencesCommand(this.request);

  final ReplaceTextOccurrencesRequest request;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Replace '${request.query}' with '${request.replacement}'";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    if (request.query.isEmpty) {
      return;
    }
    final doc = context.document;
    final events = <EditEvent>[];
    final needle = request.matchCase ? request.query : request.query.toLowerCase();

    final replacedSpansByNode = <String, List<int>>{};

    for (var i = 0; i < doc.nodeCount; i++) {
      final node = doc.getNodeAt(i);
      if (node is! TextNode) {
        continue;
      }
      if (!request.replaceAll && request.targetNodeId != null && node.id != request.targetNodeId) {
        continue;
      }

      var text = node.text;
      final plain = text.toPlainText();
      final haystack = request.matchCase ? plain : plain.toLowerCase();

      if (!request.replaceAll) {
        final start = request.targetOffset != null
            ? haystack.indexOf(needle, math.max(0, request.targetOffset!))
            : haystack.indexOf(needle);
        if (start < 0) {
          continue;
        }
        final replaced = text.removeRegion(startOffset: start, endOffset: start + request.query.length);
        final inserted = replaced.insertString(
          textToInsert: request.replacement,
          startOffset: start,
          applyAttributions: text.getAllAttributionsAt(start),
        );
        doc.replaceNodeById(node.id, node.copyTextNodeWith(text: inserted));
        replacedSpansByNode[node.id] = [start];
        events.add(DocumentEdit(NodeChangeEvent(node.id)));
        break;
      } else {
        final matches = <int>[];
        var searchFrom = 0;
        while (true) {
          final idx = haystack.indexOf(needle, searchFrom);
          if (idx < 0) {
            break;
          }
          matches.add(idx);
          searchFrom = idx + needle.length;
        }
        if (matches.isEmpty) {
          continue;
        }
        // Replace from end to start so indices stay valid.
        for (final idx in matches.reversed) {
          final attrs = text.getAllAttributionsAt(idx);
          text = text.removeRegion(startOffset: idx, endOffset: idx + request.query.length);
          text = text.insertString(
            textToInsert: request.replacement,
            startOffset: idx,
            applyAttributions: attrs,
          );
        }
        doc.replaceNodeById(node.id, node.copyTextNodeWith(text: text));
        replacedSpansByNode[node.id] = matches;
        events.add(DocumentEdit(NodeChangeEvent(node.id)));
      }
    }

    if (events.isNotEmpty) {
      final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
      final currentSelection = composer.selection;
      if (currentSelection != null) {
        final queryLen = request.query.length;
        final replLen = request.replacement.length;
        final delta = replLen - queryLen;

        DocumentPosition adjustPos(DocumentPosition pos) {
          final n = doc.getNodeById(pos.nodeId);
          if (n is! TextNode || pos.nodePosition is! TextNodePosition) {
            return pos;
          }
          final tPos = pos.nodePosition as TextNodePosition;
          var offset = tPos.offset;
          final spans = replacedSpansByNode[pos.nodeId];
          if (spans != null) {
            var shift = 0;
            for (final start in spans) {
              final end = start + queryLen;
              if (tPos.offset >= end) {
                shift += delta;
              } else if (tPos.offset > start) {
                offset = start + shift + replLen;
                shift = 0;
                break;
              }
            }
            offset += shift;
          }
          final clamped = offset.clamp(0, n.text.length);
          if (clamped != tPos.offset) {
            return DocumentPosition(
              nodeId: pos.nodeId,
              nodePosition: TextNodePosition(offset: clamped, affinity: tPos.affinity),
            );
          }
          return pos;
        }

        final nextBase = adjustPos(currentSelection.base);
        final nextExtent = adjustPos(currentSelection.extent);
        if (nextBase != currentSelection.base || nextExtent != currentSelection.extent) {
          composer.setSelectionWithReason(
            DocumentSelection(base: nextBase, extent: nextExtent),
            SelectionReason.contentChange,
          );
        }
      }
      executor.logChanges(events);
    }
  }
}

class _ResolveSuggestionEditCommand extends EditCommand {
  const _ResolveSuggestionEditCommand({
    required this.suggestionId,
    required this.accept,
  });

  final String suggestionId;
  final bool accept;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "${accept ? 'Accept' : 'Reject'} suggestion $suggestionId";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final doc = context.document;
    final insAttr = DocsSuggestedInsertionAttribution(suggestionId);
    final delAttr = DocsSuggestedDeletionAttribution(suggestionId);
    final events = <EditEvent>[];

    for (var i = 0; i < doc.nodeCount; i++) {
      final node = doc.getNodeAt(i);
      if (node is! TextNode) {
        continue;
      }

      var text = node.text;
      var modified = false;

      // Collect spans to delete or unwrap from end to start.
      final insRanges = text.getAttributionSpansInRange(
        attributionFilter: (a) => a == insAttr,
        range: SpanRange(0, text.length),
      ).toList()
        ..sort((a, b) => b.start.compareTo(a.start));

      final delRanges = text.getAttributionSpansInRange(
        attributionFilter: (a) => a == delAttr,
        range: SpanRange(0, text.length),
      ).toList()
        ..sort((a, b) => b.start.compareTo(a.start));

      if (accept) {
        // Accept: keep inserted text (strip insertion attr), remove deleted text.
        for (final span in insRanges) {
          text = text.removeAttribution(insAttr, SpanRange(span.start, span.end));
          modified = true;
        }
        for (final span in delRanges) {
          text = text.removeRegion(startOffset: span.start, endOffset: span.end + 1);
          modified = true;
        }
      } else {
        // Reject: remove inserted text, keep deleted text (strip deletion attr).
        for (final span in delRanges) {
          text = text.removeAttribution(delAttr, SpanRange(span.start, span.end));
          modified = true;
        }
        for (final span in insRanges) {
          text = text.removeRegion(startOffset: span.start, endOffset: span.end + 1);
          modified = true;
        }
      }

      if (modified) {
        doc.replaceNodeById(node.id, node.copyTextNodeWith(text: text));
        events.add(DocumentEdit(NodeChangeEvent(node.id)));
        final sel = context.composer.selection;
        if (sel != null && (sel.base.nodeId == node.id || sel.extent.nodeId == node.id)) {
          final maxOffset = text.length;
          DocumentPosition clampPos(DocumentPosition pos) {
            if (pos.nodeId != node.id || pos.nodePosition is! TextNodePosition) {
              return pos;
            }
            final off = (pos.nodePosition as TextNodePosition).offset.clamp(0, maxOffset);
            return DocumentPosition(nodeId: pos.nodeId, nodePosition: TextNodePosition(offset: off));
          }

          final nextSel = DocumentSelection(
            base: clampPos(sel.base),
            extent: clampPos(sel.extent),
          );
          if (nextSel != sel) {
            context.find<MutableDocumentComposer>(Editor.composerKey).setSelectionWithReason(
              nextSel,
              SelectionReason.contentChange,
            );
          }
        }
      }
    }

    if (events.isNotEmpty) {
      executor.logChanges(events);
    }
  }
}
