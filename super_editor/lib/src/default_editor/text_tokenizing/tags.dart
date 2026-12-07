import "dart:math";

import "package:attributed_text/attributed_text.dart";
import "package:characters/characters.dart";
import "package:flutter/foundation.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/core/document_selection.dart";
import "package:super_editor/src/default_editor/text.dart";

/// Common whitespace characters suitable for [TagRule.validPrecedingCharacters]
/// when a tag trigger should only activate at the start of a text node or after whitespace.
const whitespaceCharacters = {" ", "\t", "\n", "\u00A0"};

/// A set of tools for finding tags within document text.
abstract final class TagFinder {
  /// Finds a tag that touches the given [expansionPosition] and returns that tag,
  /// indexed within the document, along with the [expansionPosition].
  static TagAroundPosition? findTagAroundPosition({
    required TagRule tagRule,
    required String nodeId,
    required AttributedText text,
    required TextNodePosition expansionPosition,
    required bool Function(Set<Attribution> tokenAttributions) isTokenCandidate,
  }) {
    final rawText = text.toPlainText();
    if (rawText.isEmpty) {
      return null;
    }

    int splitIndex = min(expansionPosition.offset, rawText.length);
    splitIndex = max(splitIndex, 0);

    final upstreamMatch = _findTriggerUpstream(
      rawText: rawText,
      splitIndex: splitIndex,
      tagRule: tagRule,
      allowTriggerCrossingSplitIndex: true,
    );
    if (upstreamMatch == null) {
      return null;
    }

    final (tokenStartOffset, matchedTrigger) = upstreamMatch;

    // Move downstream from the caret (or right after the trigger, if the caret sits inside
    // a multi-character trigger) until we find an excluded character or reach the end of text.
    final downstreamStart = max(splitIndex, tokenStartOffset + matchedTrigger.length);
    final charactersAfter = rawText.substring(downstreamStart).characters;
    final iteratorDownstream = charactersAfter.iterator;
    while (iteratorDownstream.moveNext()) {
      final current = iteratorDownstream.current;
      if (tagRule.excludedCharacters.contains(current)) {
        break;
      }
    }

    final tokenEndOffset = downstreamStart + iteratorDownstream.stringBeforeLength;
    final tokenRange = SpanRange(tokenStartOffset, tokenEndOffset);
    final tagText = text.substringInRange(tokenRange);
    if (!tagText.startsWith(matchedTrigger)) {
      return null;
    }

    final tokenAttributions = text.getAttributionSpansInRange(attributionFilter: (a) => true, range: tokenRange);
    if (!isTokenCandidate(tokenAttributions.map((span) => span.attribution).toSet())) {
      return null;
    }

    return TagAroundPosition(
      indexedTag: IndexedTag(
        Tag(matchedTrigger, tagText.substring(matchedTrigger.length)),
        nodeId,
        tokenStartOffset,
      ),
      searchOffset: expansionPosition.offset,
    );
  }

  /// Finds a tag that starts upstream of [caretPosition] and ends at [caretPosition].
  ///
  /// Unlike [findTagAroundPosition], this method does not scan downstream of [caretPosition].
  /// For example, considering the following text, where '|' represents the caret:
  ///
  ///   "hello/wo|rld"
  ///
  /// This method extracts "/wo" as the tag.
  static TagAroundPosition? findTagUpstream({
    required TagRule tagRule,
    required String nodeId,
    required AttributedText text,
    required TextNodePosition caretPosition,
    required bool Function(Set<Attribution> tokenAttributions) isTokenCandidate,
  }) {
    final rawText = text.toPlainText();
    if (rawText.isEmpty) {
      return null;
    }

    int splitIndex = min(caretPosition.offset, rawText.length);
    splitIndex = max(splitIndex, 0);

    final upstreamMatch = _findTriggerUpstream(
      rawText: rawText,
      splitIndex: splitIndex,
      tagRule: tagRule,
      allowTriggerCrossingSplitIndex: false,
    );
    if (upstreamMatch == null) {
      return null;
    }

    final (tokenStartOffset, matchedTrigger) = upstreamMatch;
    final tokenRange = SpanRange(tokenStartOffset, splitIndex);
    final tagText = text.substringInRange(tokenRange);
    if (!tagText.startsWith(matchedTrigger)) {
      return null;
    }

    final tokenAttributions = text.getAttributionSpansInRange(attributionFilter: (a) => true, range: tokenRange);
    if (!isTokenCandidate(tokenAttributions.map((span) => span.attribution).toSet())) {
      return null;
    }

    return TagAroundPosition(
      indexedTag: IndexedTag(
        Tag(matchedTrigger, tagText.substring(matchedTrigger.length)),
        nodeId,
        tokenStartOffset,
      ),
      searchOffset: caretPosition.offset,
    );
  }

  /// Walks upstream from [splitIndex] in [rawText] to locate the nearest valid trigger
  /// according to [tagRule], returning `(startOffset, trigger)` or `null`.
  static (int startOffset, String trigger)? _findTriggerUpstream({
    required String rawText,
    required int splitIndex,
    required TagRule tagRule,
    required bool allowTriggerCrossingSplitIndex,
  }) {
    final searchBoundary = allowTriggerCrossingSplitIndex ? rawText.length : splitIndex;

    // If splitIndex is at 0, check only if a trigger starts at 0 (when downstream scanning is allowed).
    if (splitIndex == 0) {
      if (!allowTriggerCrossingSplitIndex) {
        return null;
      }
      final trigger = tagRule.extractTriggerFrom(rawText);
      if (trigger != null && tagRule.isValidPrecedingCharacter(null)) {
        return (0, trigger);
      }
      return null;
    }

    final charactersBefore = rawText.substring(0, splitIndex).characters;
    final iteratorUpstream = charactersBefore.iteratorAtEnd;

    // Quick check: if the character right before splitIndex is excluded and isn't part of a trigger
    // ending at/crossing splitIndex, then no tag touches splitIndex.
    final lastChar = charactersBefore.last;
    if (tagRule.excludedCharacters.contains(lastChar)) {
      final endingTrigger = _findLongestTriggerCovering(
        rawText: rawText,
        coverOffset: splitIndex - lastChar.length,
        searchBoundary: searchBoundary,
        tagRule: tagRule,
      );
      if (endingTrigger == null) {
        return null;
      }
      final (triggerStart, trigger) = endingTrigger;
      if (!tagRule.isValidPrecedingCharacter(precedingCharacterAt(rawText, triggerStart))) {
        return null;
      }
      return (triggerStart, trigger);
    }

    // Walk upstream character-by-character until we find a trigger or an excluded character.
    while (iteratorUpstream.moveBack()) {
      final currentStart = iteratorUpstream.stringBeforeLength;
      final currentCharacter = iteratorUpstream.current;

      // Check if a trigger starts at (or overlaps and covers) currentStart.
      final triggerMatch = _findLongestTriggerCovering(
        rawText: rawText,
        coverOffset: currentStart,
        searchBoundary: searchBoundary,
        tagRule: tagRule,
      );
      if (triggerMatch != null) {
        final (triggerStart, trigger) = triggerMatch;
        if (!tagRule.isValidPrecedingCharacter(precedingCharacterAt(rawText, triggerStart))) {
          return null;
        }
        return (triggerStart, trigger);
      }

      if (tagRule.excludedCharacters.contains(currentCharacter)) {
        // The upstream character isn't allowed to appear in a tag. End the search.
        return null;
      }
    }

    return null;
  }

  /// Checks whether any trigger in [tagRule] starts at [coverOffset] or starts earlier
  /// (within `maxTriggerLength - 1` code units) and covers [coverOffset], without
  /// extending past [searchBoundary]. Prefers the longest matching trigger.
  static (int startOffset, String trigger)? _findLongestTriggerCovering({
    required String rawText,
    required int coverOffset,
    required int searchBoundary,
    required TagRule tagRule,
  }) {
    final maxTriggerLen = tagRule.maxTriggerLength;
    final earliestStart = max(0, coverOffset - (maxTriggerLen - 1));

    (int startOffset, String trigger)? bestMatch;
    for (var candidateStart = earliestStart; candidateStart <= coverOffset; candidateStart += 1) {
      if (candidateStart >= searchBoundary) {
        break;
      }
      final trigger = tagRule.extractTriggerFrom(rawText.substring(candidateStart, searchBoundary));
      if (trigger == null) {
        continue;
      }
      if (candidateStart + trigger.length <= coverOffset) {
        // This trigger ends before coverOffset; it doesn't cover coverOffset.
        continue;
      }
      if (bestMatch == null || trigger.length > bestMatch.$2.length) {
        bestMatch = (candidateStart, trigger);
      }
    }

    return bestMatch;
  }

  /// Returns the grapheme cluster immediately preceding [offset] in [text], or `null`
  /// if [offset] is `0`.
  static String? precedingCharacterAt(String text, int offset) {
    if (offset <= 0) {
      return null;
    }
    return text.substring(0, min(offset, text.length)).characters.last;
  }

  /// Finds and returns all tags in the given [textNode], which meet the given [rule].
  static Set<IndexedTag> findAllTagsInTextNode(TextNode textNode, TagRule rule) {
    final plainText = textNode.text.toPlainText();
    final tags = <IndexedTag>{};

    var offset = 0;
    int? tagStartIndex;
    String? activeTrigger;
    late StringBuffer tagBuffer;

    while (offset < plainText.length) {
      final remaining = plainText.substring(offset);
      final trigger = rule.extractTriggerFrom(remaining);

      if (trigger != null && rule.isValidPrecedingCharacter(precedingCharacterAt(plainText, offset))) {
        if (tagStartIndex != null && activeTrigger != null) {
          // We found a new valid trigger while still accumulating an earlier tag.
          tags.add(IndexedTag(
            Tag(activeTrigger, tagBuffer.toString()),
            textNode.id,
            tagStartIndex,
          ));
        }

        tagStartIndex = offset;
        activeTrigger = trigger;
        tagBuffer = StringBuffer();
        offset += trigger.length;
        continue;
      }

      final character = remaining.characters.first;
      if (tagStartIndex != null && activeTrigger != null) {
        if (rule.excludedCharacters.contains(character) ||
            (trigger != null && !rule.isValidPrecedingCharacter(precedingCharacterAt(plainText, offset)))) {
          tags.add(IndexedTag(
            Tag(activeTrigger, tagBuffer.toString()),
            textNode.id,
            tagStartIndex,
          ));

          tagStartIndex = null;
          activeTrigger = null;
        } else {
          tagBuffer.write(character);
        }
      }

      offset += character.length;
    }

    if (tagStartIndex != null && activeTrigger != null) {
      // We were assembling a tag and it went to the end of the text. End the tag.
      tags.add(IndexedTag(
        Tag(activeTrigger, tagBuffer.toString()),
        textNode.id,
        tagStartIndex,
      ));
    }

    return tags;
  }
}

/// An [IndexedTag], along with a text position about which the tag was found.
///
/// This data structure is useful for inspecting active typing into a token.
@immutable
class TagAroundPosition {
  const TagAroundPosition({
    required this.indexedTag,
    required this.searchOffset,
  });

  /// The [IndexedTag] that surrounds the caret.
  final IndexedTag indexedTag;

  /// The text offset of the tag search position, from the start of the [TextNode] that
  /// contains the [indexedTag].
  final int searchOffset;

  /// The text offset of the tag search position from the start of the [indexedTag].
  int get searchOffsetInToken => searchOffset - indexedTag.startOffset;

  @override
  String toString() => "[TagAroundPosition] - indexedTag: '$indexedTag', search offset in tag: $searchOffsetInToken";

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TagAroundPosition &&
          runtimeType == other.runtimeType &&
          indexedTag == other.indexedTag &&
          searchOffset == other.searchOffset;

  @override
  int get hashCode => indexedTag.hashCode ^ searchOffset.hashCode;
}

/// A rule for matching a text token to a tag.
///
/// A tag begins with one of [triggers] (which may be one or more characters long),
/// and is then followed by characters other than [excludedCharacters].
///
/// Optionally, [validPrecedingCharacters] restricts which characters may appear
/// immediately before a trigger (the start of a text node is always allowed).
class TagRule {
  TagRule.multiple(
    this.triggers, {
    this.excludedCharacters = const {},
    this.validPrecedingCharacters,
  }) : assert(triggers.isNotEmpty, "At least one trigger must be provided") {
    for (final trigger in triggers) {
      assert(trigger.isNotEmpty, "Triggers must not be empty");
    }
    _initSortedTriggers();
  }

  TagRule({
    required String trigger,
    this.excludedCharacters = const {},
    this.validPrecedingCharacters,
  }) : assert(trigger.isNotEmpty, "Trigger must not be empty") {
    triggers = {trigger};
    _initSortedTriggers();
  }

  void _initSortedTriggers() {
    _triggersByDescendingLength = triggers.toList()..sort((a, b) => b.length.compareTo(a.length));
    maxTriggerLength = _triggersByDescendingLength.first.length;
  }

  /// The set of `String`s that constitute the start of a "tag", within the context
  /// of this rule.
  late final Set<String> triggers;

  late final List<String> _triggersByDescendingLength;

  /// The length (in UTF-16 code units) of the longest trigger in [triggers].
  late final int maxTriggerLength;

  /// Characters that are allowed to appear immediately before a trigger, or `null`
  /// if any character may precede a trigger.
  ///
  /// The start of a text node (no preceding character) is always considered valid.
  ///
  /// For example, pass [whitespaceCharacters] (or `{" "}`) to prevent triggers
  /// from activating in the middle of words or email addresses like `user@example.com`.
  final Set<String>? validPrecedingCharacters;

  /// Returns `true` if [precedingCharacter] is allowed immediately before a trigger.
  ///
  /// A `null` [precedingCharacter] (meaning the trigger is at the start of a text node)
  /// is always valid.
  bool isValidPrecedingCharacter(String? precedingCharacter) {
    if (validPrecedingCharacters == null || precedingCharacter == null) {
      return true;
    }
    return validPrecedingCharacters!.contains(precedingCharacter);
  }

  /// Returns `true` if the given [text] matches any one of this rule's [triggers].
  bool isTrigger(String text) => triggers.contains(text);

  /// Returns `true` if the given [text] starts with any one of this rule's [triggers].
  bool doesTextStartWithTrigger(String text) => extractTriggerFrom(text) != null;

  /// Returns `true` if the given [text] contains any [triggers] anywhere within the
  /// text, or `false` if it doesn't.
  bool doesTextContainTriggers(String text) {
    for (final trigger in _triggersByDescendingLength) {
      if (text.contains(trigger)) {
        return true;
      }
    }
    return false;
  }

  /// Searches [candidate] for triggers, starting from the beginning, to the end, and
  /// returns a list with every trigger and that trigger's index in [candidate].
  List<(int index, String trigger)> findAllTriggers(String candidate) {
    final foundTriggers = <(int index, String trigger)>[];
    var searchIndex = 0;
    while (searchIndex < candidate.length) {
      final nextTrigger = findNextTrigger(candidate, searchIndex);
      if (nextTrigger == null) {
        break;
      }

      foundTriggers.add(nextTrigger);
      searchIndex = nextTrigger.$1 + nextTrigger.$2.length;
    }

    return foundTriggers;
  }

  /// Inspects text in [candidate], beginning at [start], and returns the index and trigger
  /// for the first trigger found at or after [start], or `null` if no trigger is found in
  /// the remaining text.
  (int index, String trigger)? findNextTrigger(String candidate, [int start = 0]) {
    var index = start;
    while (index < candidate.length) {
      final trigger = extractTriggerFrom(candidate.substring(index));
      if (trigger != null) {
        return (index, trigger);
      }

      index += 1;
    }

    return null;
  }

  /// Extracts the longest trigger in [triggers] that [candidate] starts with,
  /// or returns `null` if [candidate] does not start with any trigger.
  String? extractTriggerFrom(String candidate) {
    for (final trigger in _triggersByDescendingLength) {
      if (candidate.startsWith(trigger)) {
        return trigger;
      }
    }
    return null;
  }

  /// Parses [raw] into a [Tag] using this rule's [triggers], or returns `null`
  /// if [raw] does not start with any trigger in [triggers].
  Tag? parseTag(String raw) {
    final trigger = extractTriggerFrom(raw);
    if (trigger == null) {
      return null;
    }
    return Tag(trigger, raw.substring(trigger.length));
  }

  @Deprecated("Use 'triggers' and 'hasTrigger' instead - plugin now supports multiple triggers")
  String get trigger {
    assert(triggers.length == 1,
        "The deprecated 'trigger' getter only works with exactly one trigger, but there are ${triggers.length}");

    return triggers.first;
  }

  final Set<String> excludedCharacters;

  /// Returns `true` if the entire [candidate] complies with this [TagRule].
  ///
  /// For example, assume "#" is the trigger and that "." is an excluded character.
  ///
  ///     "#flutter" returns `true`.
  ///
  ///     "#flut.ter" returns `false`.
  ///
  ///     "flutter" returns `false`.
  ///
  bool isTag(String candidate) {
    final trigger = extractTriggerFrom(candidate);
    if (trigger == null) {
      return false;
    }

    final token = candidate.substring(trigger.length);
    for (final excludedCharacter in excludedCharacters) {
      if (token.contains(excludedCharacter)) {
        return false;
      }
    }

    return true;
  }

  /// Extracts and returns a compliant tag from the beginning of the given [candidate], or `null` if
  /// the [candidate] doesn't begin with a compliant tag.
  ///
  ///     "#flutter" -> "#flutter"
  ///     "#flut.ter" -> "#flut"
  ///     "#flutter dash" -> "#flutter"
  ///     "#.flutter" -> `null`
  ///     "flutter" -> `null`
  ///
  String? findTagAtBeginning(String candidate) {
    final trigger = extractTriggerFrom(candidate);
    if (trigger == null) {
      return null;
    }

    final buffer = StringBuffer(trigger);
    for (final character in candidate.substring(trigger.length).characters) {
      if (excludedCharacters.contains(character)) {
        break;
      }

      buffer.write(character);
    }

    if (buffer.length == trigger.length) {
      // We didn't find any non-excluded characters after the trigger.
      return null;
    }

    return buffer.toString();
  }
}

/// A [Tag] and its position within a [Document].
///
/// A tag is a segment of text, which usually fits some kind of pattern, such "#flutter", which begins
/// with a "#" and is followed by some number of non-whitespace characters.
///
/// A tag may be attributed, but there's no requirement that the [tag] in a [IndexedTag] have any
/// particular attributions applied to it. Moreover, if an attribution is applied, it's possible
/// that the attribution is currently out of sync with the tag text bounds. It's the client's
/// responsibility to monitor the attribution bounds and keep them in sync with the content.
/// The [IndexedTag] data structure is a tool that makes such management easier.
@immutable
class IndexedTag {
  const IndexedTag(this.tag, this.nodeId, this.startOffset);

  /// The plain-text tag value.
  final Tag tag;

  /// The node ID of the [TextNode] that contains this tag.
  final String nodeId;

  /// The text offset of the trigger symbol for this tag within the given [TextNode].
  final int startOffset;

  /// The fully-specified [DocumentPosition] associated with the tag's [startOffset].
  DocumentPosition get start => DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: startOffset));

  /// The text offset immediately after the final character in this tag, within the given [TextNode].
  int get endOffset => startOffset + tag.raw.length;

  /// The fully-specified [DocumentPosition] associated with the tag's [endOffset].
  DocumentPosition get end => DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: endOffset));

  /// The [DocumentRange] from [start] to [end].
  DocumentRange get range => DocumentRange(start: start, end: end);

  /// The length of the [tag]'s text.
  int get length => tag.raw.length;

  /// Collects and returns all attributions in this tag's [TextNode], between the
  /// [start] of the tag and the [end] of the tag.
  AttributedSpans computeTagSpans(Document document) =>
      (document.getNodeById(nodeId)! as TextNode).text.copyText(startOffset, endOffset - 1).spans;

  /// Assuming that this tag begins with the given [attribution], this method returns
  /// the [SpanRange] for the given [attribution], beginning at the [start] of this tag.
  ///
  /// This is useful to determine whether a tag attribution fully spans the tag.
  SpanRange computeLeadingSpanForAttribution(Document document, Attribution attribution) {
    final text = (document.getNodeById(nodeId)! as TextNode).text;
    if (!text.hasAttributionAt(startOffset, attribution: attribution)) {
      return SpanRange.empty;
    }

    return text.getAttributedRange({attribution}, startOffset);
  }

  @override
  String toString() => "[IndexedToken] - '${tag.raw}', $startOffset -> $endOffset, node: $nodeId";

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IndexedTag &&
          runtimeType == other.runtimeType &&
          tag == other.tag &&
          nodeId == other.nodeId &&
          startOffset == other.startOffset &&
          endOffset == other.endOffset;

  @override
  int get hashCode => tag.hashCode ^ nodeId.hashCode ^ startOffset.hashCode ^ endOffset.hashCode;
}

/// A text tag, e.g., "@dash", "#flutter".
@immutable
class Tag {
  factory Tag.fromRaw(String tag) => Tag(tag[0], tag.substring(1));

  const Tag(this.trigger, this.token);

  /// The character that triggered the tag, e.g., "@".
  final String trigger;

  /// The token within the tag, e.g., returns "dash" from the tag "@dash"
  final String token;

  /// The full trigger + token, e.g., "@dash".
  String get raw => "$trigger$token";

  @override
  String toString() => "[Tag] - '$raw'";

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Tag && runtimeType == other.runtimeType && trigger == other.trigger && token == other.token;

  @override
  int get hashCode => trigger.hashCode ^ token.hashCode;
}
