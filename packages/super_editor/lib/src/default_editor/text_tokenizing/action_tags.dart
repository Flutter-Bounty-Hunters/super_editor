import "package:attributed_text/attributed_text.dart";
import "package:collection/collection.dart";
import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/core/document_composer.dart";
import "package:super_editor/src/core/document_selection.dart";
import "package:super_editor/src/core/edit_context.dart";
import "package:super_editor/src/core/editor.dart";
import "package:super_editor/src/default_editor/document_hardware_keyboard/document_physical_keyboard.dart";
import "package:super_editor/src/default_editor/multi_node_editing.dart";
import "package:super_editor/src/default_editor/super_editor.dart";
import "package:super_editor/src/default_editor/text.dart";
import "package:super_editor/src/default_editor/text_tokenizing/tags.dart";
import "package:super_editor/src/infrastructure/_logging.dart";
import "package:super_editor/src/infrastructure/keyboard.dart";

/// A plugin that adds support for action tags, which are tags that represent
/// a user's desire for an action, and then disappear after entry.
///
/// Examples:
///
///   A user types "/task" to convert the current paragraph node to a task node, and
///   then the "/task" text disappears.
///
///   A user types "@john" to assign a task to the user "john", and then the "@john"
///   text disappears.
///
/// Typically, when the user initiates an action tag, the app displays a popover
/// with available actions. Then, the user selects an action from the popover.
/// This plugin doesn't include any popover behavior - that's left for each app
/// to handle as desired.
///
/// When an action tag is submitted, either by the user selecting a desired
/// action from the app's popover, or by some other app-specific means, the
/// tag text is deleted. This is because an action tag is a textual representation
/// of a user's desire to take an action. It's not a persistent reference, like
/// a user tag, or a hash tag.
class ActionTagsPlugin extends SuperEditorPlugin {
  static const defaultActionTagId = "composingActionTag";

  ActionTagsPlugin({
    TagRule? tagRule,
    this.actionTagId = defaultActionTagId,
    this.cancelOnLeadingSpace = false,
  }) : tagRule = tagRule ?? defaultActionTagRule {
    _requestHandlers = <EditRequestHandler>[
      (editor, request) => request is SubmitComposingActionTagRequest //
          ? SubmitComposingActionTagCommand(
              tagRule: this.tagRule,
              actionTagId: actionTagId,
            )
          : null,
      (editor, request) => request is CancelComposingActionTagRequest //
          ? CancelComposingActionTagCommand(request.tagRule)
          : null,
    ];

    _reactions = [
      ActionTagComposingReaction(
        tagRule: this.tagRule,
        actionTagId: actionTagId,
        cancelOnLeadingSpace: cancelOnLeadingSpace,
        onUpdateComposingActionTag: (composingTag) {
          composingActionTag.value = composingTag;
        },
      ),
    ];
  }

  void dispose() {
    composingActionTag.dispose();
  }

  /// The tag rule, which is used to identify when a user's input qualifies as an
  /// action tag.
  final TagRule tagRule;

  /// The ID which is used to register the [composingActionTag] with an [Editor]'s
  /// context, allowing anyone with the [Editor] to query the action tag.
  final String actionTagId;

  /// Whether inserting a space immediately after the trigger cancels composing.
  ///
  /// This is primarily useful when [tagRule] allows spaces within action tags
  /// (i.e., `" "` is not in [TagRule.excludedCharacters]), so that typing a trigger
  /// followed immediately by a space (e.g., `"/ "`) cancels the tag instead of
  /// continuing to compose.
  final bool cancelOnLeadingSpace;

  /// The action tag that the user is currently composing.
  final composingActionTag = ComposingActionTag();

  @override
  void attach(Editor editor) {
    _historyListener = FunctionalEditListener((changeList) => _onEditorEdit(editor, changeList));
    editor
      ..context.put(actionTagId, composingActionTag)
      ..requestHandlers.insertAll(0, _requestHandlers)
      ..reactionPipeline.insertAll(0, _reactions)
      ..addListener(_historyListener!);
  }

  @override
  void detach(Editor editor) {
    if (_historyListener != null) {
      editor.removeListener(_historyListener!);
      _historyListener = null;
    }
    editor
      ..context.remove(actionTagId, composingActionTag)
      ..requestHandlers.removeWhere((item) => _requestHandlers.contains(item))
      ..reactionPipeline.removeWhere((item) => _reactions.contains(item));
  }

  EditListener? _historyListener;

  void _onEditorEdit(Editor editor, List<EditEvent> changeList) {
    if (!changeList.any((event) => event is HistoryEditEvent)) {
      return;
    }

    final selection = editor.composer.selection;
    if (selection == null || !selection.isCollapsed) {
      composingActionTag.value = null;
      return;
    }

    final extentPosition = selection.extent.nodePosition;
    if (extentPosition is! TextNodePosition) {
      composingActionTag.value = null;
      return;
    }

    final node = editor.document.getNodeById(selection.extent.nodeId);
    if (node is! TextNode) {
      composingActionTag.value = null;
      return;
    }

    final tagAroundPosition = TagFinder.findTagUpstream(
      tagRule: tagRule,
      nodeId: node.id,
      text: node.text,
      caretPosition: extentPosition,
      isTokenCandidate: (attributions) =>
          attributions.contains(actionTagComposingAttribution) &&
          !attributions.contains(actionTagCancelledAttribution),
    );
    composingActionTag.value = tagAroundPosition?.indexedTag;
  }

  late final List<EditRequestHandler> _requestHandlers;

  late final List<EditReaction> _reactions;

  @override
  List<SuperEditorKeyboardAction> get keyboardActions => [_cancelOnEscape];
  ExecutionInstruction _cancelOnEscape({
    required SuperEditorContext editContext,
    required KeyEvent keyEvent,
  }) {
    if (keyEvent is KeyDownEvent || keyEvent is KeyRepeatEvent) {
      return ExecutionInstruction.continueExecution;
    }

    if (keyEvent.logicalKey != LogicalKeyboardKey.escape) {
      return ExecutionInstruction.continueExecution;
    }

    editContext.editor.execute([
      CancelComposingActionTagRequest(tagRule),
    ]);

    return ExecutionInstruction.haltExecution;
  }
}

final defaultActionTagRule = TagRule(trigger: "/", excludedCharacters: {" "});

class SubmitComposingActionTagRequest implements EditRequest {
  const SubmitComposingActionTagRequest();
}

class SubmitComposingActionTagCommand extends EditCommand {
  SubmitComposingActionTagCommand({
    TagRule? tagRule,
    this.actionTagId = ActionTagsPlugin.defaultActionTagId,
  }) : _tagRule = tagRule ?? defaultActionTagRule;

  final TagRule _tagRule;
  final String actionTagId;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.document;
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;

    if (selection == null) {
      return;
    }

    if (!selection.isCollapsed) {
      // Action tags are composed while the user is typing. Since the
      // selection is expanded, the user is not typing.
      return;
    }

    final extent = selection.extent;
    final extentPosition = extent.nodePosition;
    if (extentPosition is! TextNodePosition) {
      return;
    }

    final node = document.getNodeById(extent.nodeId);
    if (node is! TextNode) {
      return;
    }

    final tagAroundPosition = TagFinder.findTagUpstream(
      tagRule: _tagRule,
      nodeId: node.id,
      text: node.text,
      caretPosition: extentPosition,
      isTokenCandidate: (attributions) =>
          attributions.contains(actionTagComposingAttribution) &&
          !attributions.contains(actionTagCancelledAttribution),
    );

    if (tagAroundPosition == null) {
      return;
    }

    context.findMaybe<ComposingActionTag>(actionTagId)?.value = null;

    executor
      ..executeCommand(
        DeleteContentCommand(
          documentRange: DocumentSelection(
            base: tagAroundPosition.indexedTag.start,
            extent: tagAroundPosition.indexedTag.end,
          ),
        ),
      )
      ..executeCommand(
        ChangeSelectionCommand(
          DocumentSelection.collapsed(position: tagAroundPosition.indexedTag.start),
          SelectionChangeType.deleteContent,
          SelectionReason.userInteraction,
        ),
      );
  }
}

/// An [EditRequest] that cancels an on-going action tag composition near the user's selection.
///
/// When a user is in the process of composing an action tag, that tag is given an attribution
/// to identify it. After this request is processed, that attribution will be removed from
/// the text, which will also remove any related UI, such as a suggested user popover.
///
/// This request doesn't change the user's selection.
@immutable
class CancelComposingActionTagRequest implements EditRequest {
  const CancelComposingActionTagRequest(this.tagRule);

  final TagRule tagRule;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CancelComposingActionTagRequest && runtimeType == other.runtimeType && tagRule == other.tagRule;

  @override
  int get hashCode => tagRule.hashCode;
}

class CancelComposingActionTagCommand extends EditCommand {
  const CancelComposingActionTagCommand(this._tagRule);

  final TagRule _tagRule;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.document;
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);

    final selection = composer.selection;
    if (selection == null) {
      // There shouldn't be a composing action tag without a selection. Either way,
      // we can't find the desired composing action tag without a selection position
      // to guide us. Fizzle.
      editorActionTagsLog.warning("Tried to cancel a composing action tag, but there's no user selection.");
      return;
    }

    if (!selection.isCollapsed) {
      // Action tags are composed while the user is typing. Since the
      // selection is expanded, the user is not typing.
      return;
    }

    // Look for a composing tag at the extent.
    final extent = selection.extent;
    TagAroundPosition? composingToken;
    TextNode? textNode;

    if (extent.nodePosition is TextNodePosition) {
      final candidateNode = document.getNodeById(selection.extent.nodeId);
      if (candidateNode is TextNode) {
        textNode = candidateNode;
        composingToken = TagFinder.findTagUpstream(
          tagRule: _tagRule,
          nodeId: textNode.id,
          text: textNode.text,
          caretPosition: extent.nodePosition as TextNodePosition,
          isTokenCandidate: (tokenAttributions) => tokenAttributions.contains(actionTagComposingAttribution),
        );
      }
    }

    if (composingToken == null) {
      // There's no composing tag near either side of the user's selection. Fizzle.
      editorActionTagsLog.warning(
          "Tried to cancel a composing action tag, but there's no composing action tag near the user's selection.");
      return;
    }

    // Remove the composing attribution and mark the trigger as cancelled.
    executor
      ..executeCommand(
        RemoveTextAttributionsCommand(
          documentRange: textNode!.selectionBetween(
            composingToken.indexedTag.startOffset,
            composingToken.indexedTag.endOffset,
          ),
          attributions: {actionTagComposingAttribution},
        ),
      )
      ..executeCommand(
        AddTextAttributionsCommand(
          documentRange: textNode.selectionBetween(
            composingToken.indexedTag.startOffset,
            composingToken.indexedTag.startOffset + composingToken.indexedTag.tag.trigger.length,
          ),
          attributions: {actionTagCancelledAttribution},
        ),
      );
  }
}

class ActionTagComposingReaction extends EditReaction {
  ActionTagComposingReaction({
    required this._tagRule,
    required this._onUpdateComposingActionTag,
    this.actionTagId = ActionTagsPlugin.defaultActionTagId,
    this.cancelOnLeadingSpace = false,
  });

  final TagRule _tagRule;
  final String actionTagId;
  final bool cancelOnLeadingSpace;
  final OnUpdateComposingActionTag _onUpdateComposingActionTag;

  IndexedTag? _composingTag;

  bool get _allowsSpaces => !_tagRule.excludedCharacters.contains(" ");

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final document = editorContext.document;
    final composer = editorContext.find<MutableDocumentComposer>(Editor.composerKey);
    final composingActionTagEditable = editorContext.findMaybe<ComposingActionTag>(actionTagId);

    _composingTag = composingActionTagEditable?.value;

    _healCancelledTags(requestDispatcher, document, changeList);

    if (composer.selection?.isCollapsed != true) {
      // Action tags are composed while the user is typing. Since the
      // selection is either null or expanded, the user is not typing.
      _cancelComposingTag(requestDispatcher, document);
      composingActionTagEditable?.value = null;
      _onUpdateComposingActionTag(null);
      return;
    }

    final selection = composer.selection!;

    // Look for a composing tag at the extent.
    final extent = selection.extent;
    TagAroundPosition? tagAroundPosition;
    TextNode? textNode;

    if (extent.nodePosition is TextNodePosition) {
      final candidateNode = document.getNodeById(selection.extent.nodeId);
      if (candidateNode is TextNode) {
        textNode = candidateNode;
        tagAroundPosition = TagFinder.findTagUpstream(
          tagRule: _tagRule,
          nodeId: textNode.id,
          text: textNode.text,
          caretPosition: extent.nodePosition as TextNodePosition,
          isTokenCandidate: (attributions) => !attributions.contains(actionTagCancelledAttribution),
        );
      }
    }

    if (tagAroundPosition == null) {
      _cancelComposingTag(requestDispatcher, document);
      composingActionTagEditable?.value = null;
      _onUpdateComposingActionTag(null);
      return;
    }

    if (cancelOnLeadingSpace && tagAroundPosition.indexedTag.tag.token.startsWith(" ")) {
      _cancelComposingTag(requestDispatcher, document);
      composingActionTagEditable?.value = null;
      _onUpdateComposingActionTag(null);
      return;
    }

    final hasComposingTagAttribution = textNode!.text.isNotEmpty &&
        textNode.text
            .getAttributionSpansInRange(
              attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
              range: SpanRange(
                tagAroundPosition.indexedTag.startOffset,
                tagAroundPosition.indexedTag.endOffset - 1,
              ),
            )
            .isNotEmpty;

    if (changeList.none((event) => event is DocumentEdit) && !hasComposingTagAttribution) {
      // The user is neither typing nor moving the caret within an existing composing tag.
      return;
    }

    if (!hasComposingTagAttribution && _allowsSpaces) {
      // When spaces are allowed in action tags, only start a new composing tag when a
      // TextInsertionEvent overlaps the matched trigger so stray earlier triggers don't
      // retroactively swallow later typing.
      final triggerStart = tagAroundPosition.indexedTag.startOffset;
      final triggerEnd = triggerStart + tagAroundPosition.indexedTag.tag.trigger.length;
      final didInsertTrigger = changeList.any((event) {
        if (event is! DocumentEdit) {
          return false;
        }
        final change = event.change;
        if (change is! TextInsertionEvent || change.nodeId != textNode!.id) {
          return false;
        }
        final insertionStart = change.offset;
        final insertionEnd = change.offset + change.text.length;
        return triggerStart < insertionEnd && triggerEnd > insertionStart;
      });

      if (!didInsertTrigger) {
        _cancelComposingTag(requestDispatcher, document);
        composingActionTagEditable?.value = null;
        _onUpdateComposingActionTag(null);
        return;
      }
    }

    _updateComposingTag(requestDispatcher, document, tagAroundPosition.indexedTag);
    composingActionTagEditable?.value = tagAroundPosition.indexedTag;
    _onUpdateComposingActionTag(tagAroundPosition.indexedTag);
  }

  /// Finds all cancelled action tags across all changed text nodes in [changeList] and corrects
  /// any invalid attribution bounds that may have been introduced by edits.
  void _healCancelledTags(RequestDispatcher requestDispatcher, MutableDocument document, List<EditEvent> changeList) {
    final healChangeRequests = <EditRequest>[];

    for (final event in changeList) {
      if (event is! DocumentEdit) {
        continue;
      }

      final change = event.change;
      if (change is! NodeChangeEvent) {
        continue;
      }

      final node = document.getNodeById(change.nodeId);
      if (node is! TextNode) {
        continue;
      }

      // The content in a TextNode changed. Check for the existence of any
      // out-of-sync cancelled tags and fix them.
      healChangeRequests.addAll(
        _healCancelledTagsInTextNode(requestDispatcher, node),
      );
    }

    // Run all the requests to heal the various cancelled tags.
    if (healChangeRequests.isNotEmpty) {
      requestDispatcher.execute(healChangeRequests);
    }
  }

  List<EditRequest> _healCancelledTagsInTextNode(RequestDispatcher requestDispatcher, TextNode node) {
    if (node.text.isEmpty) {
      return const [];
    }

    final cancelledTagRanges = node.text.getAttributionSpansInRange(
      attributionFilter: (a) => a == actionTagCancelledAttribution,
      range: SpanRange(0, node.text.length - 1),
    );

    final changeRequests = <EditRequest>[];

    for (final range in cancelledTagRanges) {
      final cancelledText = node.text.substring(range.start, range.end + 1); // +1 because substring is exclusive
      if (_tagRule.isTrigger(cancelledText)) {
        // This is a legitimate cancellation attribution.
        continue;
      }

      DocumentSelection? addedRange;
      final foundTrigger = _tagRule.findNextTrigger(cancelledText);
      if (foundTrigger != null) {
        // This cancelled range includes more than just a trigger. Reduce it back
        // down to the trigger.
        addedRange = node.selectionBetween(
          range.start + foundTrigger.$1,
          range.start + foundTrigger.$1 + foundTrigger.$2.length,
        );
      }

      changeRequests.addAll([
        RemoveTextAttributionsRequest(
          documentRange: node.selectionBetween(range.start, range.end + 1),
          attributions: {actionTagCancelledAttribution},
        ),
        if (addedRange != null) //
          AddTextAttributionsRequest(
            documentRange: addedRange,
            attributions: {actionTagCancelledAttribution},
          ),
      ]);
    }

    return changeRequests;
  }

  void _updateComposingTag(RequestDispatcher requestDispatcher, Document document, IndexedTag newTag) {
    final oldComposingTag = _composingTag;
    _composingTag = newTag;

    final requests = <EditRequest>[];
    final nodesToClear = <String>{
      if (oldComposingTag != null) oldComposingTag.nodeId,
      newTag.nodeId,
    };

    for (final nodeId in nodesToClear) {
      final node = document.getNodeById(nodeId);
      if (node is! TextNode || node.text.isEmpty) {
        continue;
      }

      final existingSpans = node.text.getAttributionSpansInRange(
        attributionFilter: (a) => a == actionTagComposingAttribution,
        range: SpanRange(0, node.text.length - 1),
      );
      for (final span in existingSpans) {
        requests.add(
          RemoveTextAttributionsRequest(
            documentRange: node.selectionBetween(span.start, span.end + 1),
            attributions: {actionTagComposingAttribution},
          ),
        );
      }
    }

    requests.add(
      AddTextAttributionsRequest(
        documentRange: DocumentSelection(
          base: newTag.start,
          extent: newTag.end,
        ),
        attributions: {actionTagComposingAttribution},
      ),
    );

    requestDispatcher.execute(requests);
  }

  void _cancelComposingTag(RequestDispatcher requestDispatcher, Document document) {
    if (_composingTag == null) {
      return;
    }

    final composingTag = _composingTag!;
    _composingTag = null;

    final node = document.getNodeById(composingTag.nodeId);
    if (node is! TextNode || node.text.isEmpty) {
      return;
    }

    final requests = <EditRequest>[];
    final composingSpans = node.text.getAttributionSpansInRange(
      attributionFilter: (a) => a == actionTagComposingAttribution,
      range: SpanRange(0, node.text.length - 1),
    );

    for (final span in composingSpans) {
      requests.add(
        RemoveTextAttributionsRequest(
          documentRange: node.selectionBetween(span.start, span.end + 1),
          attributions: {actionTagComposingAttribution},
        ),
      );

      final spanText = node.text.substring(span.start, span.end + 1);
      final trigger = _tagRule.extractTriggerFrom(spanText);
      if (trigger != null) {
        requests.add(
          AddTextAttributionsRequest(
            documentRange: node.selectionBetween(span.start, span.start + trigger.length),
            attributions: {actionTagCancelledAttribution},
          ),
        );
      }
    }

    if (requests.isNotEmpty) {
      requestDispatcher.execute(requests);
    }
  }
}

extension ActionTagPluginDefaults on EditContext {
  ComposingActionTag get composingActionTag => find<ComposingActionTag>(ActionTagsPlugin.defaultActionTagId);

  ComposingActionTag? get maybeComposingActionTag => findMaybe<ComposingActionTag>(ActionTagsPlugin.defaultActionTagId);
}

class ComposingActionTag with ChangeNotifier implements Editable {
  IndexedTag? get value => _value;
  IndexedTag? _value;
  set value(IndexedTag? newValue) {
    if (newValue == value) {
      return;
    }

    _value = newValue;

    _onChange();
  }

  var _isInATransaction = false;
  var _didChange = false;

  @override
  void onTransactionStart() {
    _isInATransaction = true;
    _didChange = false;
  }

  void _onChange() {
    if (!_isInATransaction) {
      notifyListeners();
      return;
    }

    _didChange = true;
  }

  @override
  void onTransactionEnd(List<EditEvent> edits) {
    _isInATransaction = false;
    if (_didChange) {
      _didChange = false;
      notifyListeners();
    }
  }
}

typedef OnUpdateComposingActionTag = void Function(IndexedTag? composingActionTag);

/// An attribution for an action tag that's currently being composed.
const actionTagComposingAttribution = NamedAttribution("action-tag-composing");

/// An attribution for an action tag that was being composed and then was cancelled.
///
/// This attribution is used to prevent automatically converting a cancelled composition
/// back to a composing tag.
const actionTagCancelledAttribution = NamedAttribution("action-tag-cancelled");
