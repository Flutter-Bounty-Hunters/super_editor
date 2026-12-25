import "package:attributed_text/attributed_text.dart";
import "package:collection/collection.dart";
import "package:flutter/foundation.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/core/document_composer.dart";
import "package:super_editor/src/core/document_selection.dart";
import "package:super_editor/src/core/editor.dart";
import "package:super_editor/src/default_editor/super_editor.dart";
import "package:super_editor/src/default_editor/text.dart";
import "package:super_editor/src/default_editor/text_tokenizing/tags.dart";
import "package:super_editor/src/infrastructure/_logging.dart";

/// A [SuperEditorPlugin] that finds and attributes tags, based on patterns, in a document.
///
/// A pattern tag is a text token that begins with a trigger character, such as "#", and
/// is followed by characters that fit a given pattern. That pattern might be as simple as
/// "any character that isn't a space".
///
/// A [PatternTagPlugin] finds and attributes tags as the user types them into an [Editor].
/// Clients that wish to react to changes to pattern tags can use the [tagIndex] to query
/// existing tags.
///
/// To add pattern tag behaviors to a [SuperEditor] widget, provide a [PatternTagPlugin] in
/// the `plugins` property.
///
///   SuperEditor(
///     //...
///     plugins: {
///       patternTagPlugin,
///     },
///   );
///
/// To add pattern tag behaviors directly to an [Editor], without involving a [SuperEditor]
/// widget, call [attach] with the given [Editor]. When that [Editor] is no longer needed,
/// call [detach] to clean up all plugin references.
///
///   patternTagPlugin.attach(editor);
///
///
class PatternTagPlugin extends SuperEditorPlugin {
  /// The key used to access the [PatternTagIndex] in an attached [Editor].
  static const patternTagIndexKey = "patternTagIndex";

  PatternTagPlugin({
    TagRule? tagRule,
  })  : _tagRule = tagRule ?? hashTagRule,
        tagIndex = PatternTagIndex() {
    _patternTagReaction = PatternTagReaction(
      tagRule: _tagRule,
    );
  }

  void dispose() {
    tagIndex.dispose();
  }

  /// The rule for what this plugin considers to be a tag.
  late final TagRule _tagRule;

  /// Index of all pattern tags in the document.
  final PatternTagIndex tagIndex;

  /// An [EditReaction] that finds and attributes all pattern tags.
  late EditReaction _patternTagReaction;

  @override
  void attach(Editor editor) {
    _historyListener = FunctionalEditListener((changeList) => _onEditorEdit(editor, changeList));
    editor
      ..context.put(patternTagIndexKey, tagIndex)
      ..reactionPipeline.insert(0, _patternTagReaction)
      ..addListener(_historyListener!);

    _initializePatternTagIndex(editor);
  }

  EditListener? _historyListener;

  void _initializePatternTagIndex(Editor editor) {
    final document = editor.context.document;

    for (final node in document) {
      if (node is! TextNode) {
        continue;
      }

      tagIndex._setTagsInNode(node.id, _findTagsInNode(node));
    }
  }

  void _onEditorEdit(Editor editor, List<EditEvent> changeList) {
    if (!changeList.any((event) => event is HistoryEditEvent)) {
      return;
    }

    final document = editor.context.document;
    for (final event in changeList) {
      if (event is! DocumentEdit) {
        continue;
      }

      final change = event.change;
      if (change is! NodeDocumentChange) {
        continue;
      }

      if (change is NodeRemovedEvent) {
        tagIndex._clearNode(change.nodeId);
        continue;
      }

      final node = document.getNodeById(change.nodeId);
      if (node is! TextNode) {
        tagIndex._clearNode(change.nodeId);
        continue;
      }

      if (change is NodeInsertedEvent || change is NodeChangeEvent) {
        tagIndex._setTagsInNode(change.nodeId, _findTagsInNode(node));
      }
    }
  }

  Set<IndexedTag> _findTagsInNode(TextNode node) {
    if (node.text.isEmpty) {
      return {};
    }

    final tagSpans = node.text.getAttributionSpansInRange(
      attributionFilter: (a) => a is PatternTagAttribution,
      range: SpanRange(0, node.text.length - 1),
    );

    final tags = <IndexedTag>{};
    for (final tagSpan in tagSpans) {
      final parsedTag = _tagRule.parseTag(node.text.substring(tagSpan.start, tagSpan.end + 1));
      if (parsedTag != null) {
        tags.add(
          IndexedTag(
            parsedTag,
            node.id,
            tagSpan.start,
          ),
        );
      }
    }
    return tags;
  }

  @override
  void detach(Editor editor) {
    if (_historyListener != null) {
      editor.removeListener(_historyListener!);
      _historyListener = null;
    }
    editor
      ..context.remove(patternTagIndexKey, tagIndex)
      ..reactionPipeline.remove(_patternTagReaction);
  }
}

/// Default [TagRule] for hash tags.
///
/// Any rule can be used for pattern tags. This rule is provided as a convenience
/// due to the popularity of hash tags.
final hashTagRule = TagRule(trigger: "#", excludedCharacters: {" ", "."});

extension PatternTagIndexEditable on EditContext {
  /// Returns the [PatternTagIndex] that the [PatternTagPlugin] added to the attached [Editor].
  ///
  /// This accessor is provided as a convenience so that clients don't need to call `find()`
  /// on the [EditContext].
  PatternTagIndex get patternTagIndex => find<PatternTagIndex>(PatternTagPlugin.patternTagIndexKey);
}

/// Collects references to all pattern tags in a document for easy querying.
class PatternTagIndex with ChangeNotifier implements Editable {
  final _tags = <String, Set<IndexedTag>>{};

  Set<IndexedTag> getTagsInTextNode(String nodeId) => _tags[nodeId] ?? {};

  Set<IndexedTag> getAllTags() {
    final tags = <IndexedTag>{};
    _tags.values.forEach(tags.addAll);
    return tags;
  }

  void _setTagsInNode(String nodeId, Set<IndexedTag> tags) {
    if (const DeepCollectionEquality().equals(_tags[nodeId] ?? const <IndexedTag>{}, tags)) {
      return;
    }

    _tags[nodeId] = Set<IndexedTag>.of(tags);
    _onChange();
  }

  void _clearNode(String nodeId) {
    if (_tags[nodeId] == null || _tags[nodeId]!.isEmpty) {
      return;
    }

    _tags[nodeId]?.clear();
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

/// An [EditReaction] that creates, updates, and removes pattern tags.
///
/// A pattern tag is a token that begins with a trigger, such as "#", and is
/// followed by one or more characters. A pattern tag is terminated by a violating
/// character given the tag rule, the end of a text block, or another trigger ("#").
///
/// Examples of pattern tags, using the hash tag rule:
///
///     #flutter
///     #flutter #dart    (2 tags)
///     #flutter#dart     (2 tags)
///     I love #flutter.  (the period is excluded from the hash tag)
///
/// Examples of strings that aren't pattern tags, using the hash tag rule:
///
///     #
///     #.
///     ##
///
class PatternTagReaction extends EditReaction {
  PatternTagReaction({
    TagRule? tagRule,
  }) : _tagRule = tagRule ?? hashTagRule;

  late final TagRule _tagRule;

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    if (changeList.whereType<DocumentEdit>().isEmpty) {
      // If there are no document edits then there can't possibly be a change to
      // hash tags. This is a quick escape to avoid unnecessary logging and inspections.
      return;
    }

    editorPatternTagsLog
      ..info("Reacting to possible hash tagging")
      ..info("Incoming change list:");
    editorPatternTagsLog.info(changeList.map((event) => event.runtimeType).toList());
    editorPatternTagsLog.info(
        "Caret position: ${editorContext.find<MutableDocumentComposer>(Editor.composerKey).selection?.extent.nodePosition}");

    _adjustTagAttributionsAroundAlteredTags(editorContext, requestDispatcher, changeList);

    _findAndCreateNewTags(editorContext, requestDispatcher, changeList);

    _splitBackToBackTags(editorContext, requestDispatcher, changeList);

    _removeInvalidTags(editorContext, requestDispatcher, changeList);

    _updateTagIndex(editorContext, changeList);

    final tags = editorContext.patternTagIndex.getAllTags();
    editorPatternTagsLog.finer("At end of reaction, all pattern tags:");
    for (final tag in tags) {
      editorPatternTagsLog.finer(" - '${tag.tag.trigger}' -> '${tag.tag.token}'");
    }
  }

  /// Finds a pattern tag near the caret and adjusts the attribution bounds so that the
  /// tag content remains attributed.
  ///
  /// Examples:
  ///
  ///  - |#das|h      ->  |#dash|
  ///  - |#dash and|  ->  |#dash| and
  ///
  void _adjustTagAttributionsAroundAlteredTags(
    EditContext editContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList,
  ) {
    final document = editContext.document;

    final tag = _findTagAtCaret(editContext, (attributions) => attributions.contains(const PatternTagAttribution()));
    if (tag == null) {
      return;
    }

    final tagRange = SpanRange(tag.indexedTag.startOffset, tag.indexedTag.endOffset);
    final hasTagAttributionThroughout =
        tag.indexedTag.computeLeadingSpanForAttribution(document, const PatternTagAttribution()) == tagRange;
    if (hasTagAttributionThroughout) {
      // The tag is already fully attributed. No need to do anything.
      return;
    }

    // The token is only partially attributed. Expand the attribution around the token.
    requestDispatcher.execute([
      AddTextAttributionsRequest(
        documentRange: DocumentSelection(
          base: tag.indexedTag.start,
          extent: tag.indexedTag.end,
        ),
        attributions: {const PatternTagAttribution()},
      ),
    ]);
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

  /// Find any text near the caret that fits the tag pattern, and surround
  /// it with a hash tag attribution.
  void _findAndCreateNewTags(
    EditContext editContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList,
  ) {
    editorPatternTagsLog.fine("Looking for a pattern tag around the caret.");

    final composer = editContext.find<MutableDocumentComposer>(Editor.composerKey);
    if (composer.selection == null || !composer.selection!.isCollapsed) {
      // We only tag when the selection is collapsed. Our selection is null or expanded. Return.
      return;
    }

    final selectionPosition = composer.selection!.extent;
    final caretPosition = selectionPosition.nodePosition;
    if (caretPosition is! TextNodePosition) {
      // Tagging only happens in the middle of text. The selected content isn't text. Return.
      return;
    }

    final document = editContext.document;
    final selectedNode = document.getNodeById(selectionPosition.nodeId);
    if (selectedNode is! TextNode) {
      // Tagging only happens in the middle of text. The selected content isn't text. Return.
      return;
    }

    TagAroundPosition? tagAroundCaret = TagFinder.findTagAroundPosition(
      tagRule: _tagRule,
      nodeId: selectedNode.id,
      text: selectedNode.text,
      expansionPosition: caretPosition,
      isTokenCandidate: (tokenAttributions) =>
          !tokenAttributions.any((attribution) => attribution is PatternTagAttribution),
    );
    if (tagAroundCaret == null && caretPosition.offset < selectedNode.text.length) {
      // If the user just inserted a valid preceding character immediately before an existing
      // trigger (e.g., "hello|#flutter" -> "hello |#flutter"), check if a tag now starts at caret.
      final plainText = selectedNode.text.toPlainText();
      final triggerAfterCaret = _tagRule.extractTriggerFrom(plainText.substring(caretPosition.offset));
      if (triggerAfterCaret != null &&
          _tagRule.isValidPrecedingCharacter(TagFinder.precedingCharacterAt(plainText, caretPosition.offset))) {
        tagAroundCaret = TagFinder.findTagAroundPosition(
          tagRule: _tagRule,
          nodeId: selectedNode.id,
          text: selectedNode.text,
          expansionPosition: TextNodePosition(offset: caretPosition.offset + triggerAfterCaret.length),
          isTokenCandidate: (tokenAttributions) =>
              !tokenAttributions.any((attribution) => attribution is PatternTagAttribution),
        );
      }
    }
    if (tagAroundCaret == null) {
      // There's no tag around the caret.
      editorPatternTagsLog.fine("There's no tag around the caret, fizzling");
      return;
    }
    if (!_tagRule.doesTextStartWithTrigger(tagAroundCaret.indexedTag.tag.raw)) {
      // Tags must start with the trigger, e.g., "#", but the preceding word doesn't. Return.
      editorPatternTagsLog.fine("Token doesn't start with triggers (${_tagRule.triggers}), fizzling");
      return;
    }
    if (tagAroundCaret.indexedTag.tag.token.isEmpty) {
      // The token only contains the trigger, e.g., "#". We require at least one valid character after
      // the trigger to consider it a pattern tag.
      editorPatternTagsLog.fine("Token has no content after '${tagAroundCaret.indexedTag.tag.trigger}', fizzling");
      return;
    }

    editorPatternTagsLog.fine(
        "Found a pattern tag around caret: '${tagAroundCaret.indexedTag.tag}' - surrounding it with an attribution: ${tagAroundCaret.indexedTag.startOffset} -> ${tagAroundCaret.indexedTag.endOffset}");

    requestDispatcher.execute([
      // Remove the old pattern tag attribution(s).
      RemoveTextAttributionsRequest(
        documentRange: selectedNode.selectionBetween(
          tagAroundCaret.indexedTag.startOffset,
          tagAroundCaret.indexedTag.endOffset,
        ),
        attributions: {
          ...selectedNode.text
              .getAllAttributionsAt(tagAroundCaret.indexedTag.startOffset)
              .whereType<PatternTagAttribution>(),
        },
      ),
      // Add the new/updated pattern tag attribution.
      AddTextAttributionsRequest(
        documentRange: selectedNode.selectionBetween(
          tagAroundCaret.indexedTag.startOffset,
          tagAroundCaret.indexedTag.endOffset,
        ),
        attributions: {
          const PatternTagAttribution(),
        },
      ),
    ]);
  }

  /// Finds any attributed pattern tag that spans multiple pattern tags, and breaks them up.
  ///
  /// For example, it's possible that we've gotten into a situation where two back-to-back
  /// pattern tags are currently attributed as one:
  ///
  ///     [#flutter#dart]
  ///
  /// This method breaks that one attribution into two:
  ///
  ///     [#flutter][#dart]
  ///
  void _splitBackToBackTags(EditContext editContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final document = editContext.document;

    final textEdits = changeList
        .whereType<DocumentEdit>()
        .where((docEdit) => docEdit.change is NodeChangeEvent)
        .map((docEdit) => docEdit.change as NodeChangeEvent)
        .where((nodeChange) => document.getNodeById(nodeChange.nodeId) is TextNode)
        .toList(growable: false);
    if (textEdits.isEmpty) {
      return;
    }

    editorPatternTagsLog.info("Checking edited text nodes for back-to-back pattern tags that need to be split apart");
    for (final textEdit in textEdits) {
      final node = document.getNodeById(textEdit.nodeId)! as TextNode;
      _splitBackToBackTagsInTextNode(requestDispatcher, node);
    }
  }

  void _splitBackToBackTagsInTextNode(RequestDispatcher requestDispatcher, TextNode node) {
    final patternTags = node.text.getAttributionSpansByFilter(
      (attribution) => attribution is PatternTagAttribution,
    );
    if (patternTags.isEmpty) {
      return;
    }

    final plainText = node.text.toPlainText();
    final spanRemovals = <SpanRange>{};
    final spanCreations = <SpanRange>{};

    editorPatternTagsLog.finer("Found ${patternTags.length} pattern tag attributions in text node '${node.id}'");
    for (final patternTag in patternTags) {
      final tagContent = node.text.substring(patternTag.start, patternTag.end + 1);
      editorPatternTagsLog.finer("Inspecting '$tagContent' at ${patternTag.start} -> ${patternTag.end}");

      final tagTriggers = _tagRule.findAllTriggers(tagContent);
      if (tagTriggers.length == 1 &&
          tagTriggers.first.$1 == 0 &&
          tagContent.length > tagTriggers.first.$2.length &&
          _tagRule.isValidPrecedingCharacter(TagFinder.precedingCharacterAt(plainText, patternTag.start))) {
        // There's only one valid trigger at the beginning with non-empty content. No need
        // to split the tag.
        editorPatternTagsLog.finer("No need to split this tag. Moving to next one.");
        continue;
      }

      // This tag either has no trigger, has an invalid preceding character, or has multiple triggers
      // in it. We need to remove this tag, or split this tag into multiple pieces.
      editorPatternTagsLog.finer("There are zero triggers, or multiple triggers in this tag. Removing or splitting.");

      // Remove the existing attribution, which covers multiple pattern tags.
      spanRemovals.add(patternTag.range);
      editorPatternTagsLog.finer(
          "Removing multi-tag span: ${patternTag.start} -> ${patternTag.end}, '${node.text.substring(patternTag.start, patternTag.end + 1)}'");

      // Add a new attribution for each individual valid pattern tag.
      for (var i = 0; i < tagTriggers.length; i += 1) {
        final tagStart = tagTriggers[i].$1;
        final triggerLength = tagTriggers[i].$2.length;
        final tagEnd = i < tagTriggers.length - 1 ? tagTriggers[i + 1].$1 - 1 : tagContent.length - 1;
        final absoluteStart = patternTag.start + tagStart;

        if ((tagEnd - tagStart + 1) > triggerLength &&
            _tagRule.isValidPrecedingCharacter(TagFinder.precedingCharacterAt(plainText, absoluteStart))) {
          // There's a valid trigger followed by at least one non-trigger character. Therefore, this
          // is a legitimate pattern tag. Give it an attribution.
          editorPatternTagsLog.finer(
              "Adding a split tag span: $absoluteStart -> ${patternTag.start + tagEnd}, '${node.text.substring(absoluteStart, patternTag.start + tagEnd + 1)}'");
          spanCreations.add(SpanRange(
            absoluteStart,
            patternTag.start + tagEnd,
          ));
        }
      }
    }

    if (spanRemovals.isEmpty) {
      // We didn't find any tags to break up. No need to submit change requests.
      return;
    }

    // Execute the attribution removals and additions.
    requestDispatcher.execute([
      // Remove the original multi-tag attribution spans.
      for (final removal in spanRemovals)
        RemoveTextAttributionsRequest(
          documentRange: node.selectionBetween(
            removal.start,
            removal.end + 1,
          ),
          attributions: {const PatternTagAttribution()},
        ),

      // Add the new, narrowed attribution spans.
      for (final creation in spanCreations)
        AddTextAttributionsRequest(
          documentRange: node.selectionBetween(
            creation.start,
            creation.end + 1,
          ),
          attributions: {const PatternTagAttribution()},
          autoMerge: false,
        ),
    ]);
  }

  /// Removes pattern tags that have become invalid, e.g., a hash tag that had content but
  /// the content was deleted, and now it's just a dangling "#", or a tag whose preceding
  /// character no longer satisfies [TagRule.validPrecedingCharacters].
  void _removeInvalidTags(
    EditContext editContext,
    RequestDispatcher requestDispatcher,
    List<EditEvent> changeList,
  ) {
    editorPatternTagsLog.fine("Removing invalid tags.");
    final nodesToInspect = <String>{};
    for (final edit in changeList) {
      if (edit is! DocumentEdit) {
        continue;
      }
      final change = edit.change;
      if (change is TextDeletedEvent) {
        if (_tagRule.validPrecedingCharacters != null) {
          // Deleting text before a tag (e.g., removing a space) can invalidate the tag's
          // preceding character even when the deleted text itself wasn't attributed.
          nodesToInspect.add(change.nodeId);
          continue;
        }

        // Otherwise we only care about deleted text when the deleted text contains at least one tag.
        final tagsInDeletedText = change.deletedText.getAttributionSpansByFilter(
          (attribution) => attribution is PatternTagAttribution,
        );
        if (tagsInDeletedText.isEmpty) {
          continue;
        }

        nodesToInspect.add(change.nodeId);
      } else if (change is TextInsertionEvent && _tagRule.validPrecedingCharacters != null) {
        // Inserting text right before a tag can invalidate its preceding character.
        nodesToInspect.add(change.nodeId);
      }
    }
    editorPatternTagsLog.fine("Found ${nodesToInspect.length} impacted nodes with tags that might be invalid");

    // Inspect every TextNode where an edit may have invalidated a tag. If a tag no longer starts
    // with a trigger, only contains a trigger, or has an invalid preceding character, remove the attribution.
    final document = editContext.document;
    final removeTagRequests = <EditRequest>{};
    for (final nodeId in nodesToInspect) {
      final node = document.getNodeById(nodeId);
      if (node is! TextNode || node.text.isEmpty) {
        continue;
      }
      final plainText = node.text.toPlainText();
      final allTags = node.text.getAttributionSpansInRange(
        attributionFilter: (attribution) => attribution is PatternTagAttribution,
        range: SpanRange(0, node.text.length - 1),
      );

      for (final tag in allTags) {
        final tagText = node.text.substring(tag.start, tag.end + 1);
        final hasValidPreceding =
            _tagRule.isValidPrecedingCharacter(TagFinder.precedingCharacterAt(plainText, tag.start));
        if (!_tagRule.doesTextStartWithTrigger(tagText) || _tagRule.isTrigger(tagText) || !hasValidPreceding) {
          // Either this text has no trigger, is only a trigger with no value, or no longer has
          // a valid preceding character. Remove the tag attribution.
          editorPatternTagsLog.info("Removing tag with value: '$tagText'");
          removeTagRequests.add(
            RemoveTextAttributionsRequest(
              documentRange: node.selectionBetween(
                tag.start,
                tag.end + 1,
              ),
              attributions: {const PatternTagAttribution()},
            ),
          );
        }
      }
    }

    // Run all the tag attribution removal requests that we queued up.
    for (final request in removeTagRequests) {
      requestDispatcher.execute([request]);
    }
  }

  void _updateTagIndex(EditContext editContext, List<EditEvent> changeList) {
    final document = editContext.document;
    final index = editContext.patternTagIndex;
    for (final event in changeList) {
      if (event is! DocumentEdit) {
        continue;
      }

      final change = event.change;
      if (change is! NodeDocumentChange) {
        continue;
      }

      if (change is NodeRemovedEvent) {
        index._clearNode(change.nodeId);
        continue;
      }

      if (document.getNodeById(change.nodeId) is! TextNode) {
        index._clearNode(change.nodeId);
        continue;
      }

      if (change is NodeInsertedEvent || change is NodeChangeEvent) {
        index._setTagsInNode(
          change.nodeId,
          _findAllTagsInNode(document, change.nodeId),
        );
      }
    }
  }

  Set<IndexedTag> _findAllTagsInNode(Document document, String nodeId) {
    final textNode = document.getNodeById(nodeId)! as TextNode;
    if (textNode.text.isEmpty) {
      return {};
    }
    final allTags = <IndexedTag>{};
    for (final span in textNode.text.getAttributionSpansInRange(
      attributionFilter: (attribution) => attribution is PatternTagAttribution,
      range: SpanRange(0, textNode.text.length - 1),
    )) {
      final parsedTag = _tagRule.parseTag(textNode.text.substring(span.start, span.end + 1));
      if (parsedTag != null) {
        allTags.add(
          IndexedTag(
            parsedTag,
            textNode.id,
            span.start,
          ),
        );
      }
    }

    return allTags;
  }
}

/// An attribution for a pattern tag.
class PatternTagAttribution extends NamedAttribution {
  const PatternTagAttribution() : super("patternTag");

  @override
  bool canMergeWith(Attribution other) => other is PatternTagAttribution;

  @override
  String toString() {
    return "[PatternTagAttribution]";
  }
}
