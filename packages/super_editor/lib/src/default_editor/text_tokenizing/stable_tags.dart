import "package:attributed_text/attributed_text.dart";
import "package:collection/collection.dart";
import "package:cupertino_ui/cupertino_ui.dart";
import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/core/document_composer.dart";
import "package:super_editor/src/core/document_selection.dart";
import "package:super_editor/src/core/edit_context.dart";
import "package:super_editor/src/core/editor.dart";
import "package:super_editor/src/default_editor/document_hardware_keyboard/document_input_keyboard.dart";
import "package:super_editor/src/default_editor/multi_node_editing.dart";
import "package:super_editor/src/default_editor/super_editor.dart";
import "package:super_editor/src/default_editor/text.dart";
import "package:super_editor/src/default_editor/text_tokenizing/tags.dart";
import "package:super_editor/src/infrastructure/_logging.dart";
import "package:super_editor/src/infrastructure/keyboard.dart";

/// Controls what happens to a composing stable tag when the user exits composition
/// (for example, by moving the caret outside the tag, inserting an excluded character,
/// or clearing the selection) without explicitly committing or cancelling the tag.
enum StableTagExitBehavior {
  /// Automatically converts the composing tag into a committed, uneditable tag
  /// with a [CommittedStableTagAttribution].
  ///
  /// This is the default behavior.
  commit,

  /// Cancels the composing tag, removing [stableTagComposingAttribution] and
  /// marking its trigger with [stableTagCancelledAttribution] so the text remains
  /// editable plain text and won't automatically re-enter composition.
  cancel,

  /// Converts a non-empty composing tag into an unbound tag by applying
  /// [stableTagUnboundAttribution].
  ///
  /// Unlike a committed tag, an unbound tag remains freely editable and
  /// re-enters composition when the user places a collapsed caret inside it.
  /// If the composing tag has an empty token (only the trigger was typed), it is
  /// cancelled instead of marked unbound.
  markUnbound,
}

/// A [SuperEditor] plugin that adds the ability to create stable tags, such as
/// persistent user references, e.g., "@dash".
///
/// Stable tagging includes four modes:
///  * Composing: a stable tag is being assembled, i.e., typed.
///  * Committed: a stable tag is done being assembled - it's now uneditable.
///  * Unbound: (when [exitBehavior] is [StableTagExitBehavior.markUnbound]) a stable
///    tag was exited without being committed to a known value - it remains editable
///    and re-enters composition when the caret enters it.
///  * Cancelled: a stable tag was being composed, but the composition was cancelled.
///
/// ## Composing Tags
/// The user initiates tag composition by typing the trigger symbol, e.g., "@". A
/// [stableTagComposingAttribution] is applied to the trigger symbol. As the user types,
/// the attribution expands with the new text content, surrounding the entire tag.
///
/// Eventually, the composing tag will be committed, marked unbound, or cancelled,
/// depending on user actions and [exitBehavior].
///
///     "@da|"    ->  "@das|"     - still composing
///     "@ds|"    ->  "@d|s"      -> "@da|s" - still composing
///     "@dash|"  ->  "@dash |"   - committed (with default exitBehavior)
///     "@|dash"  ->  "|@dash"    - committed (with default exitBehavior)
///     "@da|ash" ->  "@dash"     - committed (with default exitBehavior)
///
/// ## Committed Tags
/// Once a stable tag is finished being composed, it's committed. A tag can be committed
/// explicitly (e.g., via [FillInComposingStableTagRequest]), or automatically when the
/// user's selection moves outside the tag (when [exitBehavior] is
/// [StableTagExitBehavior.commit]).
///
/// A committed tag is non-editable. The user's selection is prevented from entering the
/// tag. If the user's selection is collapsed, the caret will be placed on one side of the
/// tag, or the other. If the user's selection is expanded, then the user will either select
/// the entire tag, or none of the tag.
///
/// ## Cancelled Tags
/// When the user presses ESCAPE while composing a tag, the composing [stableTagComposingAttribution]
/// is replaced with a [stableTagCancelledAttribution]. This ends the current composing behavior,
/// and also prevents composing from starting again, whenever the user happens to place the caret
/// in the given text.
class StableTagPlugin extends SuperEditorPlugin {
  /// The key used to access the [StableTagIndex] in an attached [Editor].
  static const stableTagIndexKey = "stableTagIndex";

  StableTagPlugin({
    TagRule? tagRule,
    this.exitBehavior = StableTagExitBehavior.commit,
    this.cancelOnLeadingSpace = false,
  })  : _tagRule = tagRule ?? userTagRule,
        tagIndex = StableTagIndex() {
    _requestHandlers = <EditRequestHandler>[
      (editor, request) => request is FillInComposingStableTagRequest
          ? FillInComposingUserTagCommand(
              request.tag,
              request.tagRule,
              attribution: request.attribution,
              insertTrailingSpace: request.insertTrailingSpace,
            )
          : null,
      (editor, request) => request is CancelComposingStableTagRequest //
          ? CancelComposingStableTagCommand(request.tagRule)
          : null,
    ];

    _reactions = [
      TagUserReaction(
        tagRule: _tagRule,
        exitBehavior: exitBehavior,
        cancelOnLeadingSpace: cancelOnLeadingSpace,
        onUpdateComposingStableTag: tagIndex._onComposingStableTagFound,
      ),
      AdjustSelectionAroundTagReaction(_tagRule),
    ];
  }

  void dispose() {
    tagIndex.dispose();
  }

  late final TagRule _tagRule;

  /// The [TagRule] used to detect and parse stable tags.
  TagRule get tagRule => _tagRule;

  /// What happens to a composing stable tag when the user exits composition
  /// without explicitly committing or cancelling it.
  final StableTagExitBehavior exitBehavior;

  /// Whether inserting a space immediately after the trigger cancels composing.
  ///
  /// This is primarily useful when [tagRule] allows spaces within composing tags
  /// (i.e., `" "` is not in [TagRule.excludedCharacters]), so that typing `"@ "`
  /// cancels the tag instead of continuing to compose.
  final bool cancelOnLeadingSpace;

  /// Index of all stable tags in the document, which changes as the user adds and removes tags.
  final StableTagIndex tagIndex;

  @override
  void attach(Editor editor) {
    _historyListener = FunctionalEditListener((changeList) => _onEditorEdit(editor, changeList));
    editor
      ..context.put(StableTagPlugin.stableTagIndexKey, tagIndex)
      ..requestHandlers.insertAll(0, _requestHandlers)
      ..reactionPipeline.insertAll(0, _reactions)
      ..addListener(_historyListener!);

    _initializeTagIndex(editor);
  }

  @override
  void detach(Editor editor) {
    if (_historyListener != null) {
      editor.removeListener(_historyListener!);
      _historyListener = null;
    }
    editor
      ..context.remove(StableTagPlugin.stableTagIndexKey, tagIndex)
      ..requestHandlers.removeWhere((item) => _requestHandlers.contains(item))
      ..reactionPipeline.removeWhere((item) => _reactions.contains(item));
  }

  EditListener? _historyListener;

  void _onEditorEdit(Editor editor, List<EditEvent> changeList) {
    if (!changeList.any((event) => event is HistoryEditEvent)) {
      return;
    }

    final document = editor.document;
    for (final event in changeList) {
      if (event is! DocumentEdit) {
        continue;
      }

      final change = event.change;
      if (change is! NodeDocumentChange) {
        continue;
      }

      if (change is NodeRemovedEvent) {
        tagIndex
          .._clearCommittedTagsInNode(change.nodeId)
          .._clearCancelledTagsInNode(change.nodeId)
          .._clearUnboundTagsInNode(change.nodeId);
        continue;
      }

      final node = document.getNodeById(change.nodeId);
      if (node is! TextNode) {
        tagIndex
          .._clearCommittedTagsInNode(change.nodeId)
          .._clearCancelledTagsInNode(change.nodeId)
          .._clearUnboundTagsInNode(change.nodeId);
        continue;
      }

      if (change is NodeInsertedEvent || change is NodeChangeEvent) {
        tagIndex
          .._setCommittedTagsInNode(
            change.nodeId,
            _findAttributedTagsInTextNode(node, _tagRule, (a) => a is CommittedStableTagAttribution),
          )
          .._setCancelledTagsInNode(
            change.nodeId,
            _findAttributedTagsInTextNode(node, _tagRule, (a) => a == stableTagCancelledAttribution),
          )
          .._setUnboundTagsInNode(
            change.nodeId,
            _findAttributedTagsInTextNode(node, _tagRule, (a) => a == stableTagUnboundAttribution),
          );
      }
    }

    // Recompute active composing stable tag based on the restored selection and document.
    tagIndex._onComposingStableTagFound(_findComposingStableTagAtSelection(editor));
  }

  ComposingStableTag? _findComposingStableTagAtSelection(Editor editor) {
    final selection = editor.composer.selection;
    if (selection == null || !selection.isCollapsed) {
      return null;
    }

    final caretPosition = selection.extent.nodePosition;
    if (caretPosition is! TextNodePosition) {
      return null;
    }

    final node = editor.document.getNodeById(selection.extent.nodeId);
    if (node is! TextNode || node.text.isEmpty) {
      return null;
    }

    final composingSpans = node.text.getAttributionSpansInRange(
      attributionFilter: (attribution) => attribution == stableTagComposingAttribution,
      range: SpanRange(0, node.text.length - 1),
    );
    for (final span in composingSpans) {
      if (caretPosition.offset < span.start + 1 || caretPosition.offset > span.end + 1) {
        continue;
      }

      final raw = node.text.substring(span.start, span.end + 1);
      final parsed = _tagRule.parseTag(raw) ?? Tag.fromRaw(raw);
      return ComposingStableTag(
        node.rangeBetween(span.start + parsed.trigger.length, span.end + 1),
        parsed.trigger,
        parsed.token,
      );
    }

    return null;
  }

  void _initializeTagIndex(Editor editor) {
    for (final node in editor.document) {
      if (node is! TextNode || node.text.isEmpty) {
        continue;
      }

      tagIndex
        .._setCommittedTagsInNode(
          node.id,
          _findAttributedTagsInTextNode(node, _tagRule, (a) => a is CommittedStableTagAttribution),
        )
        .._setCancelledTagsInNode(
          node.id,
          _findAttributedTagsInTextNode(node, _tagRule, (a) => a == stableTagCancelledAttribution),
        )
        .._setUnboundTagsInNode(
          node.id,
          _findAttributedTagsInTextNode(node, _tagRule, (a) => a == stableTagUnboundAttribution),
        );
    }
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
      CancelComposingStableTagRequest(_tagRule),
    ]);

    return ExecutionInstruction.haltExecution;
  }
}

/// [TagRule] for user tags.
///
/// Stable tags can use any [TagRule]. This rule is provided as a convenience due to
/// the popularity of user tagging.
final userTagRule = TagRule(trigger: "@", excludedCharacters: {" ", "."});

/// An [EditRequest] that replaces a composing stable tag with the given [tag]
/// and commits it.
///
/// For example, the user types "@da|", and then selects "dash" from a list of
/// matching users. This request replaces "@da|" with "@dash |" and converts the tag
/// from a composing user tag to a committed user tag.
///
/// Optionally, pass a custom [CommittedStableTagAttribution] subclass via [attribution]
/// to attach domain-specific metadata (such as a user ID, channel ID, or entity type)
/// while retaining full stable-tag protections and indexing. Set [insertTrailingSpace]
/// to `false` to omit the trailing space after the committed tag.
///
/// For this request to have an effect, the user's selection must sit somewhere within
/// the composing user tag.
@immutable
class FillInComposingStableTagRequest implements EditRequest {
  const FillInComposingStableTagRequest(
    this.tag,
    this.tagRule, {
    this.attribution,
    this.insertTrailingSpace = true,
  });

  final String tag;
  final TagRule tagRule;

  /// Optional custom [CommittedStableTagAttribution] (or subclass) to apply to the
  /// committed tag. If `null`, defaults to `CommittedStableTagAttribution(tag)`.
  final CommittedStableTagAttribution? attribution;

  /// Whether to insert a trailing space after the committed tag. Defaults to `true`.
  final bool insertTrailingSpace;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FillInComposingStableTagRequest &&
          runtimeType == other.runtimeType &&
          tag == other.tag &&
          tagRule == other.tagRule &&
          attribution == other.attribution &&
          insertTrailingSpace == other.insertTrailingSpace;

  @override
  int get hashCode => tag.hashCode ^ tagRule.hashCode ^ attribution.hashCode ^ insertTrailingSpace.hashCode;
}

class FillInComposingUserTagCommand extends EditCommand {
  const FillInComposingUserTagCommand(
    this._tag,
    this._tagRule, {
    this.attribution,
    this.insertTrailingSpace = true,
  });

  final String _tag;
  final TagRule _tagRule;
  final CommittedStableTagAttribution? attribution;
  final bool insertTrailingSpace;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.document;
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);

    final selection = composer.selection;
    if (selection == null) {
      // There shouldn't be a composing stable tag without a selection. Either way,
      // we can't find the desired composing stable tag without a selection position
      // to guide us. Fizzle.
      editorStableTagsLog.warning("Tried to fill in a composing stable tag, but there's no user selection.");
      return;
    }

    // Look for a composing tag span at base or extent.
    final found = _findComposingTagNearSelection(document, selection, _tagRule);
    if (found == null) {
      // There's no composing tag near either side of the user's selection. Fizzle.
      editorStableTagsLog.warning(
          "Tried to fill in a composing stable tag, but there's no composing stable tag near the user's selection.");
      return;
    }

    final (textNode, composingTag) = found;
    final stableTagAttribution = attribution ?? CommittedStableTagAttribution(_tag);
    final committedTagText = "${composingTag.tag.trigger}$_tag";
    final insertedText = insertTrailingSpace ? "$committedTagText " : committedTagText;

    // Delete the composing stable tag text.
    executor
      ..executeCommand(
        DeleteContentCommand(
          documentRange: textNode.selectionBetween(
            composingTag.startOffset,
            composingTag.endOffset,
          ),
        ),
      )
      // Insert a committed stable tag.
      ..executeCommand(
        InsertAttributedTextCommand(
          documentPosition: textNode.positionAt(composingTag.startOffset),
          textToInsert: AttributedText(
            insertedText,
            AttributedSpans(
              attributions: [
                SpanMarker(attribution: stableTagAttribution, offset: 0, markerType: SpanMarkerType.start),
                SpanMarker(
                  attribution: stableTagAttribution,
                  offset: committedTagText.length - 1,
                  markerType: SpanMarkerType.end,
                ),
              ],
            ),
          ),
        ),
      )
      // Place the caret at the end of the inserted text.
      ..executeCommand(
        ChangeSelectionCommand(
          textNode.selectionAt(composingTag.startOffset + insertedText.length),
          SelectionChangeType.placeCaret,
          SelectionReason.contentChange,
        ),
      );
  }
}

/// An [EditRequest] that cancels an on-going stable tag composition near the user's selection.
///
/// When a user is in the process of composing a stable tag, that tag is given an attribution
/// to identify it. After this request is processed, that attribution will be removed from
/// the text, which will also remove any related UI, such as a suggested-value popover.
///
/// This request doesn't change the user's selection.
@immutable
class CancelComposingStableTagRequest implements EditRequest {
  const CancelComposingStableTagRequest(this.tagRule);

  final TagRule tagRule;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CancelComposingStableTagRequest && runtimeType == other.runtimeType && tagRule == other.tagRule;

  @override
  int get hashCode => tagRule.hashCode;
}

class CancelComposingStableTagCommand extends EditCommand {
  const CancelComposingStableTagCommand(this._tagRule);

  final TagRule _tagRule;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.document;
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);

    final selection = composer.selection;
    if (selection == null) {
      // There shouldn't be a composing stable tag without a selection. Either way,
      // we can't find the desired composing user tag without a selection position
      // to guide us. Fizzle.
      editorStableTagsLog.warning("Tried to cancel a composing stable tag, but there's no user selection.");
      return;
    }

    // Look for a composing tag span at base or extent.
    final found = _findComposingTagNearSelection(document, selection, _tagRule);
    if (found == null) {
      // There's no composing tag near either side of the user's selection. Fizzle.
      editorStableTagsLog.warning(
          "Tried to cancel a composing stable tag, but there's no composing stable tag near the user's selection.");
      return;
    }

    final (textNode, composingTag) = found;

    // Remove the composing attribution and mark the trigger as cancelled.
    executor
      ..executeCommand(
        RemoveTextAttributionsCommand(
          documentRange: textNode.selectionBetween(
            composingTag.startOffset,
            composingTag.endOffset,
          ),
          attributions: {stableTagComposingAttribution},
        ),
      )
      ..executeCommand(
        AddTextAttributionsCommand(
          documentRange: textNode.selectionBetween(
            composingTag.startOffset,
            composingTag.startOffset + composingTag.tag.trigger.length,
          ),
          attributions: {stableTagCancelledAttribution},
        ),
      );
  }
}

/// Finds an active composing stable tag span touching either [selection.base] or
/// [selection.extent], returning the containing [TextNode] and [IndexedTag].
(TextNode, IndexedTag)? _findComposingTagNearSelection(
  Document document,
  DocumentSelection selection,
  TagRule tagRule,
) {
  for (final position in [selection.base, selection.extent]) {
    if (position.nodePosition is! TextNodePosition) {
      continue;
    }

    final node = document.getNodeById(position.nodeId);
    if (node is! TextNode || node.text.isEmpty) {
      continue;
    }

    final offset = (position.nodePosition as TextNodePosition).offset;
    final composingSpans = node.text.getAttributionSpansInRange(
      attributionFilter: (a) => a == stableTagComposingAttribution,
      range: SpanRange(0, node.text.length - 1),
    );
    for (final span in composingSpans) {
      if (offset < span.start || offset > span.end + 1) {
        continue;
      }

      final tagText = node.text.substring(span.start, span.end + 1);
      final tag = tagRule.parseTag(tagText);
      if (tag != null) {
        return (node, IndexedTag(tag, node.id, span.start));
      }
    }
  }

  return null;
}

extension StableTagIndexEditable on EditContext {
  /// Returns the [StableTagIndex] that the [StableTagPlugin] added to the attached [Editor].
  ///
  /// This accessor is provided as a convenience so that clients don't need to call `find()`
  /// on the [EditContext].
  StableTagIndex get stableTagIndex => find<StableTagIndex>(StableTagPlugin.stableTagIndexKey);
}

/// An [EditReaction] that creates, updates, and removes composing stable tags, and exits those
/// composing tags according to [_exitBehavior] when the user leaves them.
class TagUserReaction extends EditReaction {
  const TagUserReaction({
    required this._tagRule,
    this.exitBehavior = StableTagExitBehavior.commit,
    this.cancelOnLeadingSpace = false,
    this.onUpdateComposingStableTag,
  });

  final TagRule _tagRule;

  final StableTagExitBehavior exitBehavior;

  final bool cancelOnLeadingSpace;

  final OnUpdateComposingStableTag? onUpdateComposingStableTag;

  bool get _allowsSpaces => !_tagRule.excludedCharacters.contains(" ");

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    editorStableTagsLog
      ..info("Reacting to possible stable tagging")
      ..info("Incoming change list:");
    editorStableTagsLog.info(changeList.map((event) => event.runtimeType).toList());
    editorStableTagsLog.info(
        "Caret position: ${editorContext.find<MutableDocumentComposer>(Editor.composerKey).selection?.extent.nodePosition}");

    final document = editorContext.document;
    _healCancelledTags(requestDispatcher, document, changeList);

    _adjustTagAttributionsAroundAlteredTags(editorContext, requestDispatcher, changeList);

    _removeInvalidTags(editorContext, requestDispatcher, changeList);

    final activeComposingTag = _createOrUpdateComposingTag(editorContext, requestDispatcher, changeList);

    // Run tag exits after updating tags, above, so that we don't exit an in-progress
    // tag when a new character is added to the end of the tag.
    _exitCompletedComposingTags(
      editorContext,
      requestDispatcher,
      changeList,
      hasActiveComposingTag: activeComposingTag != null,
    );

    _updateTagIndex(editorContext, changeList);
  }

  /// Finds all cancelled stable tags across all changed text nodes in [changeList] and corrects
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
      attributionFilter: (a) => a == stableTagCancelledAttribution,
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
          attributions: {stableTagCancelledAttribution},
        ),
        if (addedRange != null) //
          AddTextAttributionsRequest(
            documentRange: addedRange,
            attributions: {stableTagCancelledAttribution},
          ),
      ]);
    }

    return changeRequests;
  }

  /// Finds a composing stable tag near the caret and adjusts the attribution bounds so that
  /// the tag content remains attributed.
  ///
  /// Examples:
  ///
  ///  - |@joh|n      ->  |@john|
  ///  - |@john and|  ->  |@john| and
  void _adjustTagAttributionsAroundAlteredTags(
    EditContext editContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList,
  ) {
    final document = editContext.document;

    if (!_allowsSpaces) {
      final composingToken = _findComposingTagAtCaret(editContext);
      if (composingToken == null) {
        return;
      }

      final tagRange = SpanRange(composingToken.indexedTag.startOffset, composingToken.indexedTag.endOffset);
      final hasComposingThroughout =
          composingToken.indexedTag.computeLeadingSpanForAttribution(document, stableTagComposingAttribution) ==
              tagRange;

      if (hasComposingThroughout) {
        return;
      }

      // The token is only partially attributed. Expand the attribution around the token.
      requestDispatcher.execute([
        AddTextAttributionsRequest(
          documentRange: DocumentSelection(
            base: composingToken.indexedTag.start,
            extent: composingToken.indexedTag.end,
          ),
          attributions: {stableTagComposingAttribution},
        ),
      ]);
      return;
    }

    // Space-allowing mode: extend or bridge existing composing spans when text is
    // inserted inside or immediately at the end of a composing span, without swallowing
    // unrelated downstream text.
    final requests = <EditRequest>[];
    for (final event in changeList) {
      if (event is! DocumentEdit) {
        continue;
      }
      final change = event.change;
      if (change is! TextInsertionEvent || change.text.isEmpty) {
        continue;
      }

      final node = document.getNodeById(change.nodeId);
      if (node is! TextNode || node.text.isEmpty) {
        continue;
      }

      final insertionOffset = change.offset;
      if (insertionOffset <= 0 || insertionOffset > node.text.length) {
        continue;
      }

      // Check whether the character immediately before the insertion belongs to a composing span.
      if (!node.text.hasAttributionAt(insertionOffset - 1, attribution: stableTagComposingAttribution)) {
        continue;
      }

      final leftSpan = node.text.getAttributedRange({stableTagComposingAttribution}, insertionOffset - 1);
      final plainText = node.text.toPlainText();
      final leftText = plainText.substring(leftSpan.start, leftSpan.end + 1);
      final leftTrigger = _tagRule.extractTriggerFrom(leftText);
      if (leftTrigger == null) {
        continue;
      }

      // If the newly inserted text starts a brand-new valid trigger (not merely extending an
      // overlapping trigger at leftSpan.start), leave it unattributed so Phase 4 can start a
      // new composing tag and Phase 5 can exit the previous one.
      final insertedEnd = (insertionOffset + change.text.length).clamp(0, plainText.length);
      final newTriggerAtInsertion = _tagRule.extractTriggerFrom(plainText.substring(insertionOffset));
      if (newTriggerAtInsertion != null &&
          insertionOffset > leftSpan.start + leftTrigger.length &&
          _tagRule.isValidPrecedingCharacter(TagFinder.precedingCharacterAt(plainText, insertionOffset))) {
        continue;
      }

      // Attribute the leading portion of the inserted text up to the first excluded character.
      var validLength = 0;
      for (final char in plainText.substring(insertionOffset, insertedEnd).characters) {
        if (_tagRule.excludedCharacters.contains(char)) {
          break;
        }
        validLength += char.length;
      }

      if (validLength > 0) {
        var attributionEnd = insertionOffset + validLength;
        // If this insertion split an existing composing span into left and right halves
        // without introducing an excluded character, span across the right half too so
        // AttributedSpans merges them into a single contiguous composing span (since
        // AttributedSpans.addAttribution only auto-merges with an adjacent upstream span).
        if (validLength == insertedEnd - insertionOffset &&
            attributionEnd < plainText.length &&
            node.text.hasAttributionAt(attributionEnd, attribution: stableTagComposingAttribution)) {
          final rightSpan = node.text.getAttributedRange({stableTagComposingAttribution}, attributionEnd);
          attributionEnd = rightSpan.end + 1;
        }

        requests.add(
          AddTextAttributionsRequest(
            documentRange: node.selectionBetween(leftSpan.start, attributionEnd),
            attributions: {stableTagComposingAttribution},
          ),
        );
      }
    }

    if (requests.isNotEmpty) {
      requestDispatcher.execute(requests);
    }
  }

  /// Removes composing, unbound, or committed stable tag attributions from any tag that
  /// no longer matches the pattern of a stable tag.
  ///
  /// Example:
  ///
  ///  - |@john|  ->  |john|  -> john
  void _removeInvalidTags(
    EditContext editContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList,
  ) {
    editorStableTagsLog.info("Removing invalid tags.");
    final document = editContext.document;
    final nodesForEditableTagValidation = <String>{};
    final nodesForCommittedTagDeletion = <String>{};

    for (final edit in changeList) {
      if (edit is! DocumentEdit) {
        continue;
      }
      final change = edit.change;
      if (change is TextInsertionEvent) {
        if (document.getNodeById(change.nodeId) is TextNode) {
          nodesForEditableTagValidation.add(change.nodeId);
        }
        continue;
      }
      if (change is! TextDeletedEvent) {
        continue;
      }
      if (document.getNodeById(change.nodeId) is! TextNode) {
        // This node was deleted sometime later. No need to consider it.
        continue;
      }

      nodesForEditableTagValidation.add(change.nodeId);

      // We only inspect committed tags for atomic deletion when deleted text contained a committed tag.
      final committedTagsInDeletedText = change.deletedText.getAttributionSpansByFilter(
        (attribution) => attribution is CommittedStableTagAttribution,
      );
      if (committedTagsInDeletedText.isNotEmpty) {
        nodesForCommittedTagDeletion.add(change.nodeId);
      }
    }
    editorStableTagsLog.fine(
      "Found ${nodesForEditableTagValidation.length} impacted nodes for editable tag validation and "
      "${nodesForCommittedTagDeletion.length} for committed tag validation",
    );

    final removeTagRequests = <EditRequest>[];
    final deleteTagRequests = <EditRequest>[];

    // 1. Validate composing and unbound tags on any node with text insertions or deletions.
    for (final nodeId in nodesForEditableTagValidation) {
      final textNode = document.getNodeById(nodeId);
      if (textNode is! TextNode || textNode.text.isEmpty) {
        continue;
      }
      final plainText = textNode.text.toPlainText();

      // Validate composing spans.
      final allComposingTags = textNode.text.getAttributionSpansInRange(
        attributionFilter: (attribution) => attribution == stableTagComposingAttribution,
        range: SpanRange(0, textNode.text.length - 1),
      );

      for (final tag in allComposingTags) {
        final tagText = textNode.text.substring(tag.start, tag.end + 1);
        final matchedTrigger = _tagRule.extractTriggerFrom(tagText);
        final hasValidPreceding =
            _tagRule.isValidPrecedingCharacter(TagFinder.precedingCharacterAt(plainText, tag.start));

        if (matchedTrigger == null || !hasValidPreceding) {
          editorStableTagsLog.info("Removing invalid composing tag with value: '$tagText'");
          onUpdateComposingStableTag?.call(null);
          removeTagRequests.add(
            RemoveTextAttributionsRequest(
              documentRange: textNode.selectionBetween(tag.start, tag.end + 1),
              attributions: {stableTagComposingAttribution},
            ),
          );
          continue;
        }

        final token = tagText.substring(matchedTrigger.length);
        if (cancelOnLeadingSpace && token.startsWith(" ")) {
          editorStableTagsLog.info("Cancelling composing tag due to leading space: '$tagText'");
          onUpdateComposingStableTag?.call(null);
          removeTagRequests.addAll([
            RemoveTextAttributionsRequest(
              documentRange: textNode.selectionBetween(tag.start, tag.end + 1),
              attributions: {stableTagComposingAttribution},
            ),
            AddTextAttributionsRequest(
              documentRange: textNode.selectionBetween(tag.start, tag.start + matchedTrigger.length),
              attributions: {stableTagCancelledAttribution},
            ),
          ]);
          continue;
        }

        final excludedOffset = _findFirstExcludedCharOffset(token);
        if (excludedOffset != null) {
          final trimStart = tag.start + matchedTrigger.length + excludedOffset;
          removeTagRequests.add(
            RemoveTextAttributionsRequest(
              documentRange: textNode.selectionBetween(trimStart, tag.end + 1),
              attributions: {stableTagComposingAttribution},
            ),
          );
        }
      }

      // Validate unbound spans.
      final allUnboundTags = textNode.text.getAttributionSpansInRange(
        attributionFilter: (attribution) => attribution == stableTagUnboundAttribution,
        range: SpanRange(0, textNode.text.length - 1),
      );

      for (final tag in allUnboundTags) {
        final tagText = textNode.text.substring(tag.start, tag.end + 1);
        final matchedTrigger = _tagRule.extractTriggerFrom(tagText);
        final hasValidPreceding =
            _tagRule.isValidPrecedingCharacter(TagFinder.precedingCharacterAt(plainText, tag.start));

        if (matchedTrigger == null || !hasValidPreceding || tagText.length == matchedTrigger.length) {
          removeTagRequests.add(
            RemoveTextAttributionsRequest(
              documentRange: textNode.selectionBetween(tag.start, tag.end + 1),
              attributions: {stableTagUnboundAttribution},
            ),
          );
          continue;
        }

        final token = tagText.substring(matchedTrigger.length);
        final excludedOffset = _findFirstExcludedCharOffset(token);
        if (excludedOffset != null) {
          final trimStart = excludedOffset == 0 ? tag.start : tag.start + matchedTrigger.length + excludedOffset;
          removeTagRequests.add(
            RemoveTextAttributionsRequest(
              documentRange: textNode.selectionBetween(trimStart, tag.end + 1),
              attributions: {stableTagUnboundAttribution},
            ),
          );
        }
      }
    }

    // 2. Validate committed tags on nodes where a deletion touched a committed tag.
    // If a committed tag's content no longer matches its attribution value, assume
    // that the user tried to delete part of it and delete the whole thing.
    for (final nodeId in nodesForCommittedTagDeletion) {
      final textNode = document.getNodeById(nodeId);
      if (textNode is! TextNode || textNode.text.isEmpty) {
        continue;
      }

      // Sort descending by start offset so deleting later tags won't shift earlier offsets.
      final allStableTags = textNode.text
          .getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution is CommittedStableTagAttribution,
            range: SpanRange(0, textNode.text.length - 1),
          )
          .sorted((tag1, tag2) => tag2.start - tag1.start);

      final composer = editContext.find<MutableDocumentComposer>(Editor.composerKey);
      final selection = composer.selection;

      final baseBeforeDeletions = selection?.base;
      int baseOffsetAfterDeletions = baseBeforeDeletions != null &&
              baseBeforeDeletions.nodeId == textNode.id &&
              baseBeforeDeletions.nodePosition is TextNodePosition
          ? (baseBeforeDeletions.nodePosition as TextNodePosition).offset
          : -1;

      final extentBeforeDeletions = selection?.extent;
      int extentOffsetAfterDeletions = extentBeforeDeletions != null &&
              extentBeforeDeletions.nodeId == textNode.id &&
              extentBeforeDeletions.nodePosition is TextNodePosition
          ? (extentBeforeDeletions.nodePosition as TextNodePosition).offset
          : -1;

      final nodeDeleteRequests = <EditRequest>[];
      for (final tag in allStableTags) {
        final tagText = textNode.text.substring(tag.start, tag.end + 1);
        final attribution = tag.attribution as CommittedStableTagAttribution;
        final matchedTrigger = _tagRule.extractTriggerFrom(tagText);

        if (matchedTrigger != null && tagText.substring(matchedTrigger.length) == attribution.tagValue) {
          continue;
        }

        // The tag was partially deleted. Delete the whole thing.
        final deleteFrom = tag.start;
        final deleteTo = tag.end + 1; // +1 because SpanRange is inclusive and text position is exclusive
        editorStableTagsLog.info("Deleting partial tag '$tagText': $deleteFrom -> $deleteTo");

        if (baseOffsetAfterDeletions >= 0) {
          if (baseOffsetAfterDeletions >= deleteTo) {
            baseOffsetAfterDeletions -= deleteTo - deleteFrom;
          } else if (baseOffsetAfterDeletions > deleteFrom) {
            baseOffsetAfterDeletions = deleteFrom;
          }
        }

        if (extentOffsetAfterDeletions >= 0) {
          if (extentOffsetAfterDeletions >= deleteTo) {
            extentOffsetAfterDeletions -= deleteTo - deleteFrom;
          } else if (extentOffsetAfterDeletions > deleteFrom) {
            extentOffsetAfterDeletions = deleteFrom;
          }
        }

        nodeDeleteRequests.add(
          DeleteContentRequest(
            documentRange: textNode.selectionBetween(deleteFrom, deleteTo),
          ),
        );
      }

      if (nodeDeleteRequests.isNotEmpty) {
        deleteTagRequests.addAll(nodeDeleteRequests);
        if (selection != null) {
          deleteTagRequests.add(
            ChangeSelectionRequest(
              DocumentSelection(
                base: baseOffsetAfterDeletions >= 0
                    ? textNode.positionAt(baseOffsetAfterDeletions)
                    : baseBeforeDeletions!,
                extent: extentOffsetAfterDeletions >= 0
                    ? textNode.positionAt(extentOffsetAfterDeletions)
                    : extentBeforeDeletions!,
              ),
              SelectionChangeType.placeCaret,
              SelectionReason.contentChange,
            ),
          );
        }
      }
    }

    // Run all the tag attribution removal requests and tag deletion requests.
    if (removeTagRequests.isNotEmpty || deleteTagRequests.isNotEmpty) {
      requestDispatcher.execute([
        ...removeTagRequests,
        ...deleteTagRequests,
      ]);
    }
  }

  /// Returns the UTF-16 offset of the first character in [token] that appears in
  /// [_tagRule.excludedCharacters], or `null` if none is found.
  int? _findFirstExcludedCharOffset(String token) {
    if (_tagRule.excludedCharacters.isEmpty || token.isEmpty) {
      return null;
    }

    var offset = 0;
    for (final char in token.characters) {
      if (_tagRule.excludedCharacters.contains(char)) {
        return offset;
      }
      offset += char.length;
    }

    return null;
  }

  /// Finds any active composing tag, re-activates an unbound tag if the caret entered it,
  /// or converts newly entered trigger text around the caret into a composing tag.
  ///
  /// Returns the active [ComposingStableTag], or `null` if none is active at the caret.
  ComposingStableTag? _createOrUpdateComposingTag(
    EditContext editContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList,
  ) {
    editorStableTagsLog.fine("Looking for a tag around the caret.");
    final composer = editContext.find<MutableDocumentComposer>(Editor.composerKey);
    if (composer.selection == null || !composer.selection!.isCollapsed) {
      // We only start/update composing when the selection is collapsed.
      return null;
    }
    final selectionPosition = composer.selection!.extent;
    final caretPosition = selectionPosition.nodePosition;
    if (caretPosition is! TextNodePosition) {
      // Tagging only happens in the middle of text. The selected content isn't text. Return.
      return null;
    }

    final document = editContext.document;
    final selectedNode = document.getNodeById(selectionPosition.nodeId);
    if (selectedNode is! TextNode) {
      // Tagging only happens in the middle of text. The selected content isn't text. Return.
      return null;
    }

    // 1. Check if the caret is already inside an existing composing tag span.
    final existingComposingTag = _findAttributedTagSpanAtCaret(
      selectedNode,
      caretPosition,
      (attribution) => attribution == stableTagComposingAttribution,
    );
    if (existingComposingTag != null) {
      final composingStableTag = ComposingStableTag(
        selectedNode.rangeBetween(
          existingComposingTag.startOffset + existingComposingTag.tag.trigger.length,
          existingComposingTag.endOffset,
        ),
        existingComposingTag.tag.trigger,
        existingComposingTag.tag.token,
      );
      onUpdateComposingStableTag?.call(composingStableTag);
      return composingStableTag;
    }

    // 2. Check if the caret entered an existing unbound tag span; if so, re-enter composing.
    final existingUnboundTag = _findAttributedTagSpanAtCaret(
      selectedNode,
      caretPosition,
      (attribution) => attribution == stableTagUnboundAttribution,
    );
    if (existingUnboundTag != null) {
      final composingStableTag = ComposingStableTag(
        selectedNode.rangeBetween(
          existingUnboundTag.startOffset + existingUnboundTag.tag.trigger.length,
          existingUnboundTag.endOffset,
        ),
        existingUnboundTag.tag.trigger,
        existingUnboundTag.tag.token,
      );
      onUpdateComposingStableTag?.call(composingStableTag);

      final range = selectedNode.selectionBetween(
        existingUnboundTag.startOffset,
        existingUnboundTag.endOffset,
      );
      requestDispatcher.execute([
        RemoveTextAttributionsRequest(
          documentRange: range,
          attributions: {stableTagUnboundAttribution},
        ),
        AddTextAttributionsRequest(
          documentRange: range,
          attributions: {stableTagComposingAttribution},
        ),
      ]);
      return composingStableTag;
    }

    // 3. Look for a newly created unattributed tag around/upstream of the caret.
    bool isUnattributedTagCandidate(Set<Attribution> tokenAttributions) {
      return !tokenAttributions.contains(stableTagComposingAttribution) &&
          !tokenAttributions.contains(stableTagCancelledAttribution) &&
          !tokenAttributions.contains(stableTagUnboundAttribution) &&
          !tokenAttributions.any((attribution) => attribution is CommittedStableTagAttribution);
    }

    TagAroundPosition? nonAttributedTagAroundCaret;
    if (_allowsSpaces) {
      // In space-allowing mode, only start a new composing tag on a TextInsertionEvent
      // whose range overlaps the matched trigger, and only scan upstream of the caret
      // so existing downstream text is never swallowed.
      final candidate = TagFinder.findTagUpstream(
        tagRule: _tagRule,
        nodeId: selectedNode.id,
        text: selectedNode.text,
        caretPosition: caretPosition,
        isTokenCandidate: isUnattributedTagCandidate,
      );

      if (candidate != null) {
        final triggerStart = candidate.indexedTag.startOffset;
        final triggerEnd = triggerStart + candidate.indexedTag.tag.trigger.length;
        final didInsertTrigger = changeList.any((event) {
          if (event is! DocumentEdit) {
            return false;
          }
          final change = event.change;
          if (change is! TextInsertionEvent || change.nodeId != selectedNode.id) {
            return false;
          }
          final insertionStart = change.offset;
          final insertionEnd = change.offset + change.text.length;
          return triggerStart < insertionEnd && triggerEnd > insertionStart;
        });

        if (didInsertTrigger && !(cancelOnLeadingSpace && candidate.indexedTag.tag.token.startsWith(" "))) {
          nonAttributedTagAroundCaret = candidate;
        }
      }
    } else {
      final candidate = TagFinder.findTagAroundPosition(
        tagRule: _tagRule,
        nodeId: selectedNode.id,
        text: selectedNode.text,
        expansionPosition: caretPosition,
        isTokenCandidate: isUnattributedTagCandidate,
      );

      if (candidate != null &&
          caretPosition.offset >= candidate.indexedTag.startOffset + candidate.indexedTag.tag.trigger.length) {
        nonAttributedTagAroundCaret = candidate;
      }
    }

    if (nonAttributedTagAroundCaret == null) {
      // There's no tag around the caret.
      editorStableTagsLog.fine("There's no tag around the caret, fizzling");
      onUpdateComposingStableTag?.call(null);
      return null;
    }

    // We found a non-attributed stable tag near the caret. If another composing tag
    // ends immediately before this new tag (e.g., typing a second trigger in space-allowing
    // mode), exit that previous tag first so the two composing spans don't merge.
    final indexedTag = nonAttributedTagAroundCaret.indexedTag;
    if (indexedTag.startOffset > 0 &&
        selectedNode.text.hasAttributionAt(
          indexedTag.startOffset - 1,
          attribution: stableTagComposingAttribution,
        )) {
      final previousSpan = selectedNode.text.getAttributedRange(
        {stableTagComposingAttribution},
        indexedTag.startOffset - 1,
      );
      final previousRaw = selectedNode.text.substring(previousSpan.start, previousSpan.end + 1);
      final previousTag = _tagRule.parseTag(previousRaw);
      if (previousTag != null) {
        _exitComposingTag(
          requestDispatcher,
          selectedNode,
          IndexedTag(previousTag, selectedNode.id, previousSpan.start),
          clearActiveComposingTag: false,
        );
      }
    }

    editorImeLog.fine("Found a stable token around caret: ${indexedTag.tag}");
    final composingStableTag = ComposingStableTag(
      selectedNode.rangeBetween(
        indexedTag.startOffset + indexedTag.tag.trigger.length,
        indexedTag.endOffset,
      ),
      indexedTag.tag.trigger,
      indexedTag.tag.token,
    );
    onUpdateComposingStableTag?.call(composingStableTag);

    requestDispatcher.execute([
      AddTextAttributionsRequest(
        documentRange: selectedNode.selectionBetween(
          indexedTag.startOffset,
          indexedTag.endOffset,
        ),
        attributions: {
          stableTagComposingAttribution,
        },
      ),
    ]);

    return composingStableTag;
  }

  /// Finds an attributed tag span in [node] matching [attributionFilter] where [caretPosition]
  /// sits after the trigger and at or before the end of the span.
  IndexedTag? _findAttributedTagSpanAtCaret(
    TextNode node,
    TextNodePosition caretPosition,
    AttributionFilter attributionFilter,
  ) {
    if (node.text.isEmpty) {
      return null;
    }

    final spans = node.text.getAttributionSpansInRange(
      attributionFilter: attributionFilter,
      range: SpanRange(0, node.text.length - 1),
    );

    for (final span in spans) {
      final tagText = node.text.substring(span.start, span.end + 1);
      final tag = _tagRule.parseTag(tagText);
      if (tag == null) {
        continue;
      }

      if (caretPosition.offset >= span.start + tag.trigger.length && caretPosition.offset <= span.end + 1) {
        return IndexedTag(tag, node.id, span.start);
      }
    }

    return null;
  }

  /// Find any composing tag that's no longer being composed, and exit it according
  /// to [exitBehavior].
  void _exitCompletedComposingTags(
    EditContext editContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList, {
    required bool hasActiveComposingTag,
  }) {
    editorStableTagsLog.fine("Looking for completed tags to exit.");
    final document = editContext.document;
    final composingTagNodeCandidates = <String>{};
    for (final edit in changeList) {
      if (edit is DocumentEdit && (edit.change is TextInsertionEvent || edit.change is TextDeletedEvent)) {
        composingTagNodeCandidates.add((edit.change as NodeChangeEvent).nodeId);
      } else if (edit is SelectionChangeEvent) {
        final oldSelection = edit.oldSelection;
        if (oldSelection == null) {
          continue;
        }

        if (oldSelection.base.nodePosition is TextNodePosition) {
          final nodeId = oldSelection.base.nodeId;
          if (document.getNodeById(nodeId) is TextNode) {
            composingTagNodeCandidates.add(nodeId);
          }
        }
        if (oldSelection.extent.nodePosition is TextNodePosition) {
          final nodeId = oldSelection.extent.nodeId;
          if (document.getNodeById(nodeId) is TextNode) {
            composingTagNodeCandidates.add(nodeId);
          }
        }
      } else if (edit is DocumentEdit && edit.change is NodeRemovedEvent) {
        final change = edit.change as NodeRemovedEvent;
        composingTagNodeCandidates.remove(change.nodeId);
      }
    }
    if (composingTagNodeCandidates.isEmpty) {
      return;
    }

    final composer = editContext.find<MutableDocumentComposer>(Editor.composerKey);
    final selection = composer.selection;
    for (final textNodeId in composingTagNodeCandidates) {
      editorStableTagsLog.fine("Checking node $textNodeId for composing tags to exit");
      final node = document.getNodeById(textNodeId);
      if (node is! TextNode || node.text.isEmpty) {
        continue;
      }

      final composingTags = _findAttributedTagsInTextNode(
        node,
        _tagRule,
        (attribution) => attribution == stableTagComposingAttribution,
      );
      editorStableTagsLog.fine("Composing tags in node: $composingTags");

      for (final composingTag in composingTags) {
        if (selection == null || selection.extent.nodeId != textNodeId || selection.base.nodeId != textNodeId) {
          editorStableTagsLog
              .info("Exiting tag because selection is null, or selection moved to different node: '$composingTag'");
          _exitComposingTag(
            requestDispatcher,
            node,
            composingTag,
            clearActiveComposingTag: !hasActiveComposingTag,
          );
          continue;
        }

        final extentPosition = selection.extent.nodePosition as TextNodePosition;
        if (selection.isCollapsed &&
            (extentPosition.offset < composingTag.startOffset + composingTag.tag.trigger.length ||
                extentPosition.offset > composingTag.endOffset)) {
          editorStableTagsLog
              .info("Exiting tag because the caret is out of range: '$composingTag', extent: $extentPosition");
          _exitComposingTag(
            requestDispatcher,
            node,
            composingTag,
            clearActiveComposingTag: !hasActiveComposingTag,
          );
          continue;
        }

        editorStableTagsLog.fine("Allowing tag '$composingTag' to continue composing without exiting it.");
      }
    }
  }

  void _exitComposingTag(
    RequestDispatcher requestDispatcher,
    TextNode textNode,
    IndexedTag tag, {
    required bool clearActiveComposingTag,
  }) {
    if (clearActiveComposingTag) {
      onUpdateComposingStableTag?.call(null);
    }

    final tagSelection = textNode.selectionBetween(tag.startOffset, tag.endOffset);
    final triggerSelection = textNode.selectionBetween(
      tag.startOffset,
      tag.startOffset + tag.tag.trigger.length,
    );

    final requests = <EditRequest>[
      RemoveTextAttributionsRequest(
        documentRange: tagSelection,
        attributions: {stableTagComposingAttribution},
      ),
    ];

    switch (exitBehavior) {
      case StableTagExitBehavior.commit:
        requests.add(
          AddTextAttributionsRequest(
            documentRange: tagSelection,
            attributions: {
              CommittedStableTagAttribution(tag.tag.token),
            },
          ),
        );
      case StableTagExitBehavior.cancel:
        requests.add(
          AddTextAttributionsRequest(
            documentRange: triggerSelection,
            attributions: {stableTagCancelledAttribution},
          ),
        );
      case StableTagExitBehavior.markUnbound:
        if (tag.tag.token.isEmpty) {
          requests.add(
            AddTextAttributionsRequest(
              documentRange: triggerSelection,
              attributions: {stableTagCancelledAttribution},
            ),
          );
        } else {
          requests.add(
            AddTextAttributionsRequest(
              documentRange: tagSelection,
              attributions: {stableTagUnboundAttribution},
            ),
          );
        }
    }

    requestDispatcher.execute(requests);
  }

  TagAroundPosition? _findComposingTagAtCaret(EditContext editContext) {
    return _findTagAtCaret(editContext, (attributions) => attributions.contains(stableTagComposingAttribution));
  }

  TagAroundPosition? _findTagAtCaret(
    EditContext editContext,
    bool Function(Set<Attribution> attributions) tagSelector,
  ) {
    final composer = editContext.find<MutableDocumentComposer>(Editor.composerKey);
    if (composer.selection == null || !composer.selection!.isCollapsed) {
      // We only tag when the selection is collapsed. Our selection is null or expanded. Return.
      return null;
    }
    final selectionPosition = composer.selection!.extent;
    final caretPosition = selectionPosition.nodePosition;
    if (caretPosition is! TextNodePosition) {
      // Tagging only happens in the middle of text. The selected content isn't text. Return.
      return null;
    }

    final document = editContext.document;
    final selectedNode = document.getNodeById(selectionPosition.nodeId);
    if (selectedNode is! TextNode) {
      // Tagging only happens in the middle of text. The selected content isn't text. Return.
      return null;
    }

    return TagFinder.findTagAroundPosition(
      tagRule: _tagRule,
      nodeId: selectedNode.id,
      text: selectedNode.text,
      expansionPosition: caretPosition,
      isTokenCandidate: tagSelector,
    );
  }

  void _updateTagIndex(EditContext editContext, List<EditEvent> changeList) {
    final document = editContext.document;
    final index = editContext.stableTagIndex;
    for (final event in changeList) {
      if (event is! DocumentEdit) {
        continue;
      }

      final change = event.change;
      if (change is! NodeDocumentChange) {
        continue;
      }

      if (change is NodeRemovedEvent) {
        index
          .._clearCommittedTagsInNode(change.nodeId)
          .._clearCancelledTagsInNode(change.nodeId)
          .._clearUnboundTagsInNode(change.nodeId);
        continue;
      }

      final node = document.getNodeById(change.nodeId);
      if (node is! TextNode) {
        continue;
      }

      if (change is NodeInsertedEvent || change is NodeChangeEvent) {
        index
          .._setCommittedTagsInNode(
            change.nodeId,
            _findAttributedTagsInTextNode(node, _tagRule, (attribution) => attribution is CommittedStableTagAttribution),
          )
          .._setCancelledTagsInNode(
            change.nodeId,
            _findAttributedTagsInTextNode(node, _tagRule, (attribution) => attribution == stableTagCancelledAttribution),
          )
          .._setUnboundTagsInNode(
            change.nodeId,
            _findAttributedTagsInTextNode(node, _tagRule, (attribution) => attribution == stableTagUnboundAttribution),
          );
      }
    }
  }
}

Set<IndexedTag> _findAttributedTagsInTextNode(
  TextNode textNode,
  TagRule tagRule,
  AttributionFilter attributionFilter,
) {
  if (textNode.text.isEmpty) {
    return {};
  }

  return textNode.text
      .getAttributionSpansInRange(
        attributionFilter: attributionFilter,
        range: SpanRange(0, textNode.text.length - 1),
      )
      .map((span) {
        final raw = textNode.text.substring(span.start, span.end + 1);
        final tag = tagRule.parseTag(raw) ?? Tag.fromRaw(raw);
        return IndexedTag(tag, textNode.id, span.start);
      })
      .toSet();
}

typedef OnUpdateComposingStableTag = void Function(ComposingStableTag? composingStableTag);

/// Collects references to all stable tags in a document for easy querying.
class StableTagIndex with ChangeNotifier implements Editable {
  /// Returns the active [ComposingStableTag], if the user is currently composing a stable tag,
  /// or `null` if no stable tag is currently being composed.
  ValueListenable<ComposingStableTag?> get composingStableTag => _composingStableTag;
  final _composingStableTag = ValueNotifier<ComposingStableTag?>(null);

  void _onComposingStableTagFound(ComposingStableTag? tag) {
    _composingStableTag.value = tag;
  }

  final _committedTags = <String, Set<IndexedTag>>{};

  Set<IndexedTag> getCommittedTagsInTextNode(String nodeId) => _committedTags[nodeId] ?? {};

  Set<IndexedTag> getAllCommittedTags() {
    final tags = <IndexedTag>{};
    _committedTags.values.forEach(tags.addAll);
    return tags;
  }

  void _setCommittedTagsInNode(String nodeId, Set<IndexedTag> tags) {
    _committedTags[nodeId] ??= <IndexedTag>{};

    if (const DeepCollectionEquality().equals(_committedTags[nodeId], tags)) {
      return;
    }

    _committedTags[nodeId]!
      ..clear()
      ..addAll(tags);
    _onChange();
  }

  void _clearCommittedTagsInNode(String nodeId) {
    if (_committedTags[nodeId] == null || _committedTags[nodeId]!.isEmpty) {
      return;
    }

    _committedTags[nodeId]?.clear();
    _onChange();
  }

  final _cancelledTags = <String, Set<IndexedTag>>{};

  Set<IndexedTag> getCancelledTagsInTextNode(String nodeId) => _cancelledTags[nodeId] ?? {};

  Set<IndexedTag> getAllCancelledTags() {
    final tags = <IndexedTag>{};
    _cancelledTags.values.forEach(tags.addAll);
    return tags;
  }

  void _setCancelledTagsInNode(String nodeId, Set<IndexedTag> tags) {
    _cancelledTags[nodeId] ??= <IndexedTag>{};

    if (const DeepCollectionEquality().equals(_cancelledTags[nodeId], tags)) {
      return;
    }

    _cancelledTags[nodeId]!
      ..clear()
      ..addAll(tags);
    _onChange();
  }

  void _clearCancelledTagsInNode(String nodeId) {
    if (_cancelledTags[nodeId] == null || _cancelledTags[nodeId]!.isEmpty) {
      return;
    }

    _cancelledTags[nodeId]?.clear();
    _onChange();
  }

  final _unboundTags = <String, Set<IndexedTag>>{};

  /// Returns all unbound stable tags in the [TextNode] with the given [nodeId].
  Set<IndexedTag> getUnboundTagsInTextNode(String nodeId) => _unboundTags[nodeId] ?? {};

  /// Returns all unbound stable tags across the entire document.
  Set<IndexedTag> getAllUnboundTags() {
    final tags = <IndexedTag>{};
    _unboundTags.values.forEach(tags.addAll);
    return tags;
  }

  void _setUnboundTagsInNode(String nodeId, Set<IndexedTag> tags) {
    _unboundTags[nodeId] ??= <IndexedTag>{};

    if (const DeepCollectionEquality().equals(_unboundTags[nodeId], tags)) {
      return;
    }

    _unboundTags[nodeId]!
      ..clear()
      ..addAll(tags);
    _onChange();
  }

  void _clearUnboundTagsInNode(String nodeId) {
    if (_unboundTags[nodeId] == null || _unboundTags[nodeId]!.isEmpty) {
      return;
    }

    _unboundTags[nodeId]?.clear();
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

@immutable
class ComposingStableTag {
  const ComposingStableTag(this.contentBounds, this.trigger, this.token);

  /// The [DocumentRange] of the tag's [token] (excluding the [trigger]).
  final DocumentRange contentBounds;
  final String trigger;
  final String token;

  /// The full [DocumentRange] of the composing tag, including its [trigger] and [token].
  DocumentRange get tagBounds {
    final contentStart = contentBounds.start.nodePosition as TextNodePosition;
    return DocumentRange(
      start: DocumentPosition(
        nodeId: contentBounds.start.nodeId,
        nodePosition: TextNodePosition(offset: contentStart.offset - trigger.length),
      ),
      end: contentBounds.end,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ComposingStableTag &&
          runtimeType == other.runtimeType &&
          contentBounds == other.contentBounds &&
          trigger == other.trigger &&
          token == other.token;

  @override
  int get hashCode => contentBounds.hashCode ^ trigger.hashCode ^ token.hashCode;

  @override
  String toString() => "[ComposingStableTag] - '$trigger', '$token', bounds: $contentBounds";
}

/// An [EditReaction] that prevents partial selection of a committed stable tag.
class AdjustSelectionAroundTagReaction extends EditReaction {
  const AdjustSelectionAroundTagReaction([this.tagRule]);

  final TagRule? tagRule;

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    editorStableTagsLog.info("KeepCaretOutOfTagReaction - react()");

    SelectionChangeEvent? selectionChangeEvent;
    var hasNonSelectionOrComposingRegionChange = false;

    if (changeList.length == 2) {
      // Check if we have any event that isn't a selection or composing region change.
      hasNonSelectionOrComposingRegionChange =
          changeList.any((e) => e is! SelectionChangeEvent && e is! ComposingRegionChangeEvent);
      selectionChangeEvent = changeList.firstWhereOrNull((e) => e is SelectionChangeEvent) as SelectionChangeEvent?;
    } else if (changeList.length == 1 && changeList.first is SelectionChangeEvent) {
      selectionChangeEvent = changeList.first as SelectionChangeEvent;
    }

    if (hasNonSelectionOrComposingRegionChange || selectionChangeEvent == null) {
      // We only want to move the caret when we're confident about what changed. Therefore,
      // we only react to changes that are solely a selection or composing region change,
      // i.e., we ignore situations like text entry, text deletion, etc.
      editorStableTagsLog.info(" - change list isn't just a single SelectionChangeEvent: $changeList");
      return;
    }

    editorStableTagsLog.info(" - we received just one selection change event. Checking for user tag.");

    final document = editorContext.document;

    final newCaret = selectionChangeEvent.newSelection?.extent;
    if (newCaret == null) {
      editorStableTagsLog.fine(" - there's no caret/extent. Fizzling.");
      return;
    }

    if (selectionChangeEvent.newSelection!.isCollapsed) {
      final textNode = document.getNodeById(newCaret.nodeId);
      if (textNode == null || textNode is! TextNode) {
        // The selected content isn't text. We don't need to worry about it.
        editorStableTagsLog.fine(" - selected content isn't text. Fizzling.");
        return;
      }

      _adjustCaretPosition(
        editContext: editorContext,
        requestDispatcher: requestDispatcher,
        textNode: textNode,
        selectionChangeEvent: selectionChangeEvent,
        newCaret: newCaret,
      );
    } else {
      _adjustExpandedSelection(
        editContext: editorContext,
        requestDispatcher: requestDispatcher,
        selectionChangeEvent: selectionChangeEvent,
        newCaret: newCaret,
      );
    }
  }

  void _adjustCaretPosition({
    required EditContext editContext,
    required RequestDispatcher requestDispatcher,
    required TextNode textNode,
    required SelectionChangeEvent selectionChangeEvent,
    required DocumentPosition newCaret,
  }) {
    editorStableTagsLog.fine("Adjusting the caret position to avoid stable tags.");

    final caretPosition = newCaret.nodePosition as TextNodePosition;
    final tagSpan = _findCommittedTagSpanContaining(textNode.text, caretPosition);
    if (tagSpan == null) {
      // The caret isn't inside a committed tag. We don't need to adjust anything.
      editorStableTagsLog
          .fine(" - the caret isn't in a tag. Fizzling. Selection:\n${selectionChangeEvent.newSelection}");
      return;
    }
    editorStableTagsLog
      ..fine("Found committed tag around caret - $tagSpan")
      // The new caret position sits inside of a tag. We need to move it outside the tag.
      ..fine("Selection change type: ${selectionChangeEvent.changeType}");
    switch (selectionChangeEvent.changeType) {
      case SelectionChangeType.insertContent:
        // It's not obvious how this would happen when inserting content. We'll play it
        // safe and do nothing in this case.
        return;
      case SelectionChangeType.placeCaret:
      case SelectionChangeType.collapseSelection:
      case SelectionChangeType.alteredContent:
      case SelectionChangeType.deleteContent:
      case SelectionChangeType.placeExtent:
      case SelectionChangeType.expandSelection:
        // Move the caret to the nearest edge of the tag.
        _moveCaretToNearestTagEdge(
          requestDispatcher,
          selectionChangeEvent,
          textNode.id,
          caretPosition.offset,
          tagSpan,
        );
      case SelectionChangeType.pushCaret:
      case SelectionChangeType.pushExtent:
        // Move the caret to the side of the tag in the direction of push motion.
        _pushCaretToOppositeTagEdge(
          editContext,
          requestDispatcher,
          selectionChangeEvent,
          textNode.id,
          caretPosition.offset,
          tagSpan,
        );
      case SelectionChangeType.clearSelection:
        editorStableTagsLog.warning("Expected a collapsed selection but received clearSelection.");
        return;
    }
  }

  void _adjustExpandedSelection({
    required EditContext editContext,
    required RequestDispatcher requestDispatcher,
    required SelectionChangeEvent selectionChangeEvent,
    required DocumentPosition newCaret,
  }) {
    editorStableTagsLog.fine("Adjusting an expanded selection to avoid a partial stable tag selection.");

    final document = editContext.document;
    final extentCandidate = document.getNodeById(newCaret.nodeId);
    final extentNode = extentCandidate is TextNode ? extentCandidate : null;

    if (selectionChangeEvent.changeType == SelectionChangeType.expandSelection) {
      TextNode? baseNode;
      final basePosition = selectionChangeEvent.newSelection!.base;
      if (basePosition.nodePosition is TextNodePosition) {
        final baseCandidate = document.getNodeById(basePosition.nodeId);
        if (baseCandidate is TextNode) {
          baseNode = baseCandidate;
        }
      }

      _pushExpandedSelectionAroundTags(
        editContext,
        requestDispatcher,
        selectionChangeEvent,
        baseNode: baseNode,
        extentNode: extentNode,
      );
      return;
    }

    if (extentNode == null || newCaret.nodePosition is! TextNodePosition) {
      // The extent isn't sitting in text. Fizzle.
      return;
    }

    final extentPosition = newCaret.nodePosition as TextNodePosition;
    final tagSpan = _findCommittedTagSpanContaining(extentNode.text, extentPosition);
    if (tagSpan == null) {
      return;
    }

    // The new extent sits inside of a committed tag. Move it outside the tag.
    editorStableTagsLog.fine("Selection change type: ${selectionChangeEvent.changeType}");
    switch (selectionChangeEvent.changeType) {
      case SelectionChangeType.insertContent:
        return;
      case SelectionChangeType.placeExtent:
      case SelectionChangeType.alteredContent:
      case SelectionChangeType.deleteContent:
      case SelectionChangeType.placeCaret:
      case SelectionChangeType.collapseSelection:
        // Move the extent to the nearest edge of the tag, preserving base.
        _moveCaretToNearestTagEdge(
          requestDispatcher,
          selectionChangeEvent,
          extentNode.id,
          extentPosition.offset,
          tagSpan,
          expand: true,
        );
      case SelectionChangeType.pushExtent:
      case SelectionChangeType.pushCaret:
        // Expand the selection by pushing the extent to the side of the tag in the direction of push motion.
        _pushCaretToOppositeTagEdge(
          editContext,
          requestDispatcher,
          selectionChangeEvent,
          extentNode.id,
          extentPosition.offset,
          tagSpan,
          expand: true,
        );
      case SelectionChangeType.expandSelection:
        // Handled above.
        return;
      case SelectionChangeType.clearSelection:
        editorStableTagsLog.warning("Expected an expanded selection but received clearSelection.");
        return;
    }
  }

  /// Finds the `[start, end)` (exclusive end) text range of a [CommittedStableTagAttribution]
  /// span that strictly contains [position], or `null` if [position] is outside or on the edge
  /// of all committed tags.
  SpanRange? _findCommittedTagSpanContaining(
    AttributedText paragraphText,
    TextNodePosition position,
  ) {
    if (paragraphText.isEmpty) {
      return null;
    }

    final committedSpans = paragraphText.getAttributionSpansInRange(
      attributionFilter: (attribution) => attribution is CommittedStableTagAttribution,
      range: SpanRange(0, paragraphText.length - 1),
    );

    for (final span in committedSpans) {
      // span.start is inclusive, span.end is inclusive.
      // Offsets strictly inside the tag satisfy: span.start < offset <= span.end.
      // Offsets at span.start ("|@tag") or span.end + 1 ("@tag|") are outside the tag.
      if (position.offset > span.start && position.offset <= span.end) {
        return SpanRange(span.start, span.end + 1);
      }
    }

    return null;
  }

  void _moveCaretToNearestTagEdge(
    RequestDispatcher requestDispatcher,
    SelectionChangeEvent selectionChangeEvent,
    String textNodeId,
    int caretOffset,
    SpanRange tagSpan, {
    bool expand = false,
  }) {
    editorStableTagsLog.info("Moving selection edge to nearest boundary of committed tag $tagSpan.");
    final targetOffset =
        (caretOffset - tagSpan.start).abs() < (caretOffset - tagSpan.end).abs() ? tagSpan.start : tagSpan.end;

    final targetPosition = DocumentPosition(
      nodeId: textNodeId,
      nodePosition: TextNodePosition(offset: targetOffset),
    );

    final newSelection = expand
        ? DocumentSelection(
            base: selectionChangeEvent.newSelection!.base,
            extent: targetPosition,
          )
        : DocumentSelection.collapsed(position: targetPosition);

    requestDispatcher.execute([
      ChangeSelectionRequest(
        newSelection,
        newSelection.isCollapsed ? SelectionChangeType.placeCaret : SelectionChangeType.placeExtent,
        SelectionReason.contentChange,
      ),
    ]);
  }

  void _pushCaretToOppositeTagEdge(
    EditContext editContext,
    RequestDispatcher requestDispatcher,
    SelectionChangeEvent selectionChangeEvent,
    String textNodeId,
    int caretOffset,
    SpanRange tagSpan, {
    bool expand = false,
  }) {
    if (selectionChangeEvent.oldSelection == null) {
      _moveCaretToNearestTagEdge(
        requestDispatcher,
        selectionChangeEvent,
        textNodeId,
        caretOffset,
        tagSpan,
        expand: expand,
      );
      return;
    }

    editorStableTagsLog.info("Pushing caret to other side of committed tag $tagSpan");
    final Document document = editContext.document;

    final pushDirection = document.getAffinityBetween(
      base: selectionChangeEvent.oldSelection!.extent,
      extent: selectionChangeEvent.newSelection!.extent,
    );

    late int textOffset;
    switch (pushDirection) {
      case TextAffinity.upstream:
        // Move to starting edge.
        textOffset = tagSpan.start;
      case TextAffinity.downstream:
        // Move to ending edge.
        textOffset = tagSpan.end;
    }

    final newSelection = expand
        ? DocumentSelection(
            base: selectionChangeEvent.newSelection!.base,
            extent: DocumentPosition(
              nodeId: selectionChangeEvent.newSelection!.extent.nodeId,
              nodePosition: TextNodePosition(
                offset: textOffset,
              ),
            ),
          )
        : DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: selectionChangeEvent.newSelection!.extent.nodeId,
              nodePosition: TextNodePosition(
                offset: textOffset,
              ),
            ),
          );

    requestDispatcher.execute([
      ChangeSelectionRequest(
        newSelection,
        newSelection.isCollapsed ? SelectionChangeType.pushCaret : SelectionChangeType.pushExtent,
        SelectionReason.contentChange,
      ),
    ]);
  }

  void _pushExpandedSelectionAroundTags(
    EditContext editContext,
    RequestDispatcher requestDispatcher,
    SelectionChangeEvent selectionChangeEvent, {
    required TextNode? baseNode,
    required TextNode? extentNode,
  }) {
    editorStableTagsLog.info("Pushing expanded selection to other side(s) of token(s)");

    final document = editContext.document;
    final selection = selectionChangeEvent.newSelection!;
    final selectionAffinity = document.getAffinityForSelection(selection);

    final tagAroundBase = baseNode != null
        ? _findCommittedTagSpanContaining(
            baseNode.text,
            selection.base.nodePosition as TextNodePosition,
          )
        : null;

    DocumentPosition? newBasePosition;
    if (tagAroundBase != null) {
      newBasePosition = DocumentPosition(
        nodeId: selection.base.nodeId,
        nodePosition: selectionAffinity == TextAffinity.downstream //
            ? TextNodePosition(offset: tagAroundBase.start)
            : TextNodePosition(offset: tagAroundBase.end),
      );
    }

    final tagAroundExtent = extentNode != null && selection.extent.nodePosition is TextNodePosition
        ? _findCommittedTagSpanContaining(
            extentNode.text,
            selection.extent.nodePosition as TextNodePosition,
          )
        : null;

    DocumentPosition? newExtentPosition;
    if (tagAroundExtent != null) {
      newExtentPosition = DocumentPosition(
        nodeId: selection.extent.nodeId,
        nodePosition: selectionAffinity == TextAffinity.downstream //
            ? TextNodePosition(offset: tagAroundExtent.end)
            : TextNodePosition(offset: tagAroundExtent.start),
      );
    }

    if (newBasePosition == null && newExtentPosition == null) {
      // No adjustment is needed.
      editorStableTagsLog.info("No selection adjustment is needed.");
      return;
    }

    requestDispatcher.execute([
      ChangeSelectionRequest(
        DocumentSelection(
          base: newBasePosition ?? selection.base,
          extent: newExtentPosition ?? selection.extent,
        ),
        SelectionChangeType.expandSelection,
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// An attribution for a stable tag that's currently being composed.
const stableTagComposingAttribution = NamedAttribution("stable-tag-composing");

/// An attribution for a stable tag that was being composed and then was cancelled.
///
/// This attribution is used to prevent automatically converting a cancelled composition
/// back to a composing tag.
const stableTagCancelledAttribution = NamedAttribution("stable-tag-cancelled");

/// An attribution for a stable tag that was composed and exited without being committed
/// (when [StableTagPlugin.exitBehavior] is [StableTagExitBehavior.markUnbound]).
///
/// Unlike a committed tag, an unbound tag remains freely editable and re-enters
/// composition when the user places a collapsed caret inside it.
const stableTagUnboundAttribution = NamedAttribution("stable-tag-unbound");

/// An attribution for a committed tag, i.e., a stable tag that's done being composed and
/// shouldn't be partially selectable or editable.
@immutable
class CommittedStableTagAttribution implements Attribution {
  const CommittedStableTagAttribution(this.tagValue);

  @override
  String get id => tagValue;

  final String tagValue;

  @override
  bool canMergeWith(Attribution other) {
    return this == other;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CommittedStableTagAttribution && runtimeType == other.runtimeType && tagValue == other.tagValue;

  @override
  int get hashCode => tagValue.hashCode;

  @override
  String toString() {
    return "[CommittedStableTagAttribution]: $tagValue";
  }
}
