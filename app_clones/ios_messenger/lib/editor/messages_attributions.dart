import "package:flutter/foundation.dart";
import "package:super_editor/super_editor.dart";

/// All 8 animated Text Effects introduced in iOS 18 and carried into iOS 26 Messages (`S04`).
enum MessagesTextEffect {
  big("Big"),
  small("Small"),
  shake("Shake"),
  nod("Nod"),
  explode("Explode"),
  ripple("Ripple"),
  bloom("Bloom"),
  jitter("Jitter");

  const MessagesTextEffect(this.label);
  final String label;
}

/// Mutually-exclusive per-character animated Text Effect attribution inside `SuperEditor` (`S04`).
@immutable
class MessagesTextEffectAttribution implements Attribution {
  const MessagesTextEffectAttribution(this.effect);

  final MessagesTextEffect effect;

  @override
  String get id => "messages_text_effect_${effect.name}";

  @override
  bool canMergeWith(Attribution other) =>
      other is MessagesTextEffectAttribution && other.effect == effect;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessagesTextEffectAttribution && other.effect == effect;

  @override
  int get hashCode => effect.hashCode;

  @override
  String toString() => "MessagesTextEffectAttribution(${effect.name})";
}

/// Group `@mention` attribution (blue while composing, bold in sent bubbles, `S07`).
@immutable
class MessagesMentionAttribution implements Attribution {
  const MessagesMentionAttribution({
    required this.participantId,
    required this.displayName,
  });

  final String participantId;
  final String displayName;

  @override
  String get id => "messages_mention";

  @override
  bool canMergeWith(Attribution other) => this == other;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessagesMentionAttribution &&
          participantId == other.participantId &&
          displayName == other.displayName;

  @override
  int get hashCode => Object.hash(participantId, displayName);
}

/// Auto-detected interactive date/time or URL span attribution (`S10`).
@immutable
class MessagesDataDetectorAttribution implements Attribution {
  const MessagesDataDetectorAttribution({
    required this.kind,
    required this.value,
  });

  final MessagesDataDetectorKind kind;
  final String value;

  @override
  String get id => "messages_detector_${kind.name}";

  @override
  bool canMergeWith(Attribution other) => this == other;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessagesDataDetectorAttribution &&
          kind == other.kind &&
          value == other.value;

  @override
  int get hashCode => Object.hash(kind, value);
}

enum MessagesDataDetectorKind {
  url,
  dateTime,
}

/// All 8 [MessagesTextEffectAttribution] constants for quick lookup.
const allMessagesTextEffectAttributions = [
  MessagesTextEffectAttribution(MessagesTextEffect.big),
  MessagesTextEffectAttribution(MessagesTextEffect.small),
  MessagesTextEffectAttribution(MessagesTextEffect.shake),
  MessagesTextEffectAttribution(MessagesTextEffect.nod),
  MessagesTextEffectAttribution(MessagesTextEffect.explode),
  MessagesTextEffectAttribution(MessagesTextEffect.ripple),
  MessagesTextEffectAttribution(MessagesTextEffect.bloom),
  MessagesTextEffectAttribution(MessagesTextEffect.jitter),
];

/// Returns the active [MessagesTextEffect] in [attributions], if any.
MessagesTextEffect? extractTextEffect(Set<Attribution> attributions) {
  for (final attribution in attributions) {
    if (attribution is MessagesTextEffectAttribution) {
      return attribution.effect;
    }
  }
  return null;
}

/// Deeply clones an [AttributedText] so sent messages are completely immutable snapshots
/// independent of subsequent composer mutations.
AttributedText cloneAttributedText(AttributedText source) {
  return source.copyText(0, source.length);
}

/// Joins all paragraph nodes of a `SuperEditor` composer [Document] into a single
/// multi-line [AttributedText] preserving every inline attribution and Text Effect.
AttributedText extractComposerAttributedText(Document document) {
  final paragraphs = <AttributedText>[];
  for (var i = 0; i < document.nodeCount; i++) {
    final node = document.getNodeAt(i);
    if (node is TextNode) {
      paragraphs.add(node.text);
    }
  }
  if (paragraphs.isEmpty) {
    return AttributedText();
  }
  AttributedText combined = cloneAttributedText(paragraphs.first);
  for (var i = 1; i < paragraphs.length; i++) {
    combined = combined.copyAndAppend(AttributedText("\n"));
    combined = combined.copyAndAppend(cloneAttributedText(paragraphs[i]));
  }
  return combined;
}

/// Builds paragraph [DocumentNode]s from a possibly multi-line [AttributedText]
/// (used when loading an existing message into the inline edit `SuperEditor`).
List<DocumentNode> buildParagraphNodesFromAttributedText(AttributedText text) {
  final raw = text.toPlainText();
  if (raw.isEmpty) {
    return [ParagraphNode(id: Editor.createNodeId(), text: AttributedText())];
  }

  final nodes = <DocumentNode>[];
  var start = 0;
  for (var i = 0; i <= raw.length; i++) {
    if (i == raw.length || raw.codeUnitAt(i) == 10) {
      final slice = i > start ? text.copyText(start, i) : AttributedText();
      nodes.add(ParagraphNode(id: Editor.createNodeId(), text: slice));
      start = i + 1;
    }
  }
  return nodes;
}

/// Applies automatic URL and date/time data-detector attributions (`S10`) to a copy
/// of [source] without overwriting existing rich styles.
AttributedText applyDataDetectors(AttributedText source) {
  var copy = cloneAttributedText(source);
  final plain = copy.toPlainText();
  if (plain.isEmpty) {
    return copy;
  }

  for (final match in _urlRegExp.allMatches(plain)) {
    copy = copy.addAttribution(
      MessagesDataDetectorAttribution(
        kind: MessagesDataDetectorKind.url,
        value: match.group(0)!,
      ),
      SpanRange(match.start, match.end - 1),
    );
  }

  for (final match in _dateTimeRegExp.allMatches(plain)) {
    copy = copy.addAttribution(
      MessagesDataDetectorAttribution(
        kind: MessagesDataDetectorKind.dateTime,
        value: match.group(0)!,
      ),
      SpanRange(match.start, match.end - 1),
    );
  }

  return copy;
}

/// Extracts the first URL from [plainText], if any (for automatic Link Preview cards).
String? extractFirstUrl(String plainText) {
  final match = _urlRegExp.firstMatch(plainText);
  return match?.group(0);
}

final _urlRegExp = RegExp(r"https?://[^\s<>()]+", caseSensitive: false);

final _dateTimeRegExp = RegExp(
  r"\b(?:\d{1,2}(?::\d{2})?\s?(?:am|pm)(?:\s+on\s+(?:January|February|March|April|May|June|July|August|September|October|November|December)\s+\d{1,2}(?:st|nd|rd|th)?)?|(?:Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday)\s+at\s+\d{1,2}(?::\d{2})?\s?(?:am|pm)|tomorrow\s+at\s+\d{1,2}(?::\d{2})?\s?(?:am|pm))\b",
  caseSensitive: false,
);

/// Returns `true` when [text] consists strictly of 1–3 standalone emojis (and optional
/// whitespace), which Apple Messages renders at `46 pt` without a bubble (`S04`).
bool isStandaloneEmojiMessage(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) {
    return false;
  }

  final compact = trimmed.replaceAll(RegExp(r"\s+"), "");
  if (compact.isEmpty) {
    return false;
  }

  // Count extended grapheme-like emoji clusters while rejecting ASCII/letters/digits.
  final matches = _emojiClusterRegExp.allMatches(compact).toList();
  if (matches.isEmpty || matches.length > 3) {
    return false;
  }
  final matchedLength = matches.fold<int>(0, (sum, m) => sum + (m.end - m.start));
  return matchedLength == compact.length;
}

final _emojiClusterRegExp = RegExp(
  r"(?:[\u{1F1E6}-\u{1F1FF}]{2}|[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}](?:\u{FE0F}|\u{1F3FB}|\u{1F3FC}|\u{1F3FD}|\u{1F3FE}|\u{1F3FF})?(?:\u{200D}[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}](?:\u{FE0F}|\u{1F3FB}|\u{1F3FC}|\u{1F3FD}|\u{1F3FE}|\u{1F3FF})?)*)",
  unicode: true,
);
