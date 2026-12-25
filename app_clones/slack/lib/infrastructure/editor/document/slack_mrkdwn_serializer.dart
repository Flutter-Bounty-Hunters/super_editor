import "package:slack/domain/slack_models.dart";
import "package:slack/infrastructure/editor/document/slack_attributions.dart";
import "package:super_editor/super_editor.dart";

/// Common emoji shortcodes supported by `:shortcode:` expansion & autocomplete (`S11`).
const slackEmojiCatalog = <SlackEmojiItem>[
  // Frequently Used / Smileys
  SlackEmojiItem(emoji: "👍", shortcode: "thumbsup", category: "Smileys", keywords: ["+1", "yes", "ok", "approve"]),
  SlackEmojiItem(emoji: "🎉", shortcode: "tada", category: "Activities", keywords: ["party", "celebrate", "launch"]),
  SlackEmojiItem(emoji: "🚀", shortcode: "rocket", category: "Travel", keywords: ["ship", "launch", "deploy"]),
  SlackEmojiItem(emoji: "✅", shortcode: "white_check_mark", category: "Symbols", keywords: ["check", "done", "pass"]),
  SlackEmojiItem(emoji: "👀", shortcode: "eyes", category: "Smileys", keywords: ["look", "review", "watching"]),
  SlackEmojiItem(emoji: "🔥", shortcode: "fire", category: "Nature", keywords: ["hot", "lit", "flame"]),
  SlackEmojiItem(emoji: "❤️", shortcode: "heart", category: "Symbols", keywords: ["love", "red"]),
  SlackEmojiItem(emoji: "💜", shortcode: "purple_heart", category: "Symbols", keywords: ["love", "aubergine", "slack"]),
  SlackEmojiItem(emoji: "😎", shortcode: "sunglasses", category: "Smileys", keywords: ["cool", "awesome"]),
  SlackEmojiItem(emoji: "😄", shortcode: "smile", category: "Smileys", keywords: ["happy", "grin"]),
  SlackEmojiItem(emoji: "😊", shortcode: "blush", category: "Smileys", keywords: ["happy", "warm"]),
  SlackEmojiItem(emoji: "🙌", shortcode: "raised_hands", category: "Smileys", keywords: ["hooray", "praise"]),
  SlackEmojiItem(emoji: "👏", shortcode: "clap", category: "Smileys", keywords: ["applause", "bravo"]),
  SlackEmojiItem(emoji: "🤔", shortcode: "thinking_face", category: "Smileys", keywords: ["hmm", "wonder"]),
  SlackEmojiItem(emoji: "😅", shortcode: "sweat_smile", category: "Smileys", keywords: ["phew", "relief"]),
  SlackEmojiItem(emoji: "😂", shortcode: "joy", category: "Smileys", keywords: ["laugh", "lol"]),
  SlackEmojiItem(emoji: "🥳", shortcode: "partying_face", category: "Smileys", keywords: ["party", "celebrate"]),
  SlackEmojiItem(emoji: "🙏", shortcode: "pray", category: "Smileys", keywords: ["thanks", "please"]),
  SlackEmojiItem(emoji: "💯", shortcode: "100", category: "Symbols", keywords: ["perfect", "score"]),
  SlackEmojiItem(emoji: "⚡", shortcode: "zap", category: "Nature", keywords: ["fast", "lightning"]),
  SlackEmojiItem(emoji: "✨", shortcode: "sparkles", category: "Nature", keywords: ["shiny", "magic", "new"]),
  SlackEmojiItem(emoji: "📋", shortcode: "clipboard", category: "Objects", keywords: ["checklist", "notes"]),
  SlackEmojiItem(emoji: "🐛", shortcode: "bug", category: "Nature", keywords: ["issue", "defect"]),
  SlackEmojiItem(emoji: "🛠️", shortcode: "hammer_and_wrench", category: "Objects", keywords: ["build", "fix", "tools"]),
  SlackEmojiItem(emoji: "📦", shortcode: "package", category: "Objects", keywords: ["release", "box", "ship"]),
  SlackEmojiItem(emoji: "🧪", shortcode: "test_tube", category: "Objects", keywords: ["qa", "experiment"]),
  SlackEmojiItem(emoji: "🎨", shortcode: "art", category: "Activities", keywords: ["design", "palette", "color"]),
  SlackEmojiItem(emoji: "☕", shortcode: "coffee", category: "Food", keywords: ["morning", "break"]),
  SlackEmojiItem(emoji: "🍕", shortcode: "pizza", category: "Food", keywords: ["lunch", "food"]),
  SlackEmojiItem(emoji: "🌮", shortcode: "taco", category: "Food", keywords: ["tuesday", "food"]),
  SlackEmojiItem(emoji: "🚢", shortcode: "ship", category: "Travel", keywords: ["deploy", "release"]),
  SlackEmojiItem(emoji: "🚩", shortcode: "triangular_flag_on_post", category: "Symbols", keywords: ["flag", "alert"]),
  SlackEmojiItem(emoji: "⚠️", shortcode: "warning", category: "Symbols", keywords: ["caution", "alert"]),
  SlackEmojiItem(emoji: "💡", shortcode: "bulb", category: "Objects", keywords: ["idea", "tip"]),
  SlackEmojiItem(emoji: "📌", shortcode: "pushpin", category: "Objects", keywords: ["pin", "important"]),
  SlackEmojiItem(emoji: "🧵", shortcode: "thread", category: "Objects", keywords: ["reply", "discussion"]),
];

/// Finds an emoji glyph by its exact `:shortcode:` (without colons).
String? slackEmojiForShortcode(String shortcode) {
  final normalized = shortcode.toLowerCase();
  if (normalized == "+1") {
    return "👍";
  }
  for (final item in slackEmojiCatalog) {
    if (item.shortcode == normalized) {
      return item.emoji;
    }
  }
  return null;
}

/// Returns `true` if [document] has no meaningful text or block content.
bool isSlackDocumentEmpty(Document document) {
  if (document.isEmpty) {
    return true;
  }
  for (var i = 0; i < document.nodeCount; i++) {
    final node = document.getNodeAt(i);
    if (node is HorizontalRuleNode) {
      return false;
    }
    if (node is TextNode && node.text.toPlainText().trim().isNotEmpty) {
      return false;
    }
  }
  return true;
}

/// Deep-clones a [Document] into an independent [MutableDocument].
MutableDocument cloneSlackDocument(Document source) {
  final nodes = <DocumentNode>[];
  for (var i = 0; i < source.nodeCount; i++) {
    final node = source.getNodeAt(i);
    if (node is ParagraphNode) {
      nodes.add(
        ParagraphNode(
          id: Editor.createNodeId(),
          text: node.text,
          metadata: Map<String, dynamic>.from(node.metadata),
        ),
      );
    } else if (node is ListItemNode) {
      nodes.add(
        ListItemNode(
          id: Editor.createNodeId(),
          itemType: node.type,
          indent: node.indent,
          text: node.text,
          metadata: Map<String, dynamic>.from(node.metadata),
        ),
      );
    } else if (node is TaskNode) {
      nodes.add(
        TaskNode(
          id: Editor.createNodeId(),
          isComplete: node.isComplete,
          indent: node.indent,
          text: node.text,
        ),
      );
    } else if (node is HorizontalRuleNode) {
      nodes.add(HorizontalRuleNode(id: Editor.createNodeId()));
    }
  }
  if (nodes.isEmpty) {
    nodes.add(ParagraphNode(id: Editor.createNodeId(), text: AttributedText()));
  }
  return MutableDocument(nodes: nodes);
}

/// Extracts plain text preview from [document] for drafts, notifications, and clipboard copy.
String slackDocumentToPlainText(Document document) {
  final buffer = StringBuffer();
  for (var i = 0; i < document.nodeCount; i++) {
    if (i > 0) {
      buffer.writeln();
    }
    final node = document.getNodeAt(i);
    if (node is HorizontalRuleNode) {
      buffer.write("---");
    } else if (node is TextNode) {
      buffer.write(node.text.toPlainText());
    }
  }
  return buffer.toString();
}

/// Parses Slack `mrkdwn` / Markdown text into a rich [MutableDocument].
///
/// Supports headings (`# `, `## `, `### `), fenced code blocks (` ``` `), blockquotes (`> `),
/// nested unordered/ordered lists (`* `, `- `, `1. `), task checklists (`- [ ] `, `- [x] `),
/// horizontal dividers (`---`), `*bold*`, `**bold**`, `_italic_`, `~strike~`, `` `code` ``,
/// `[label](url)`, bare `https://...` links, `@mentions`, `#channels`, `#RRGGBB` hex colors,
/// and `:shortcode:` emojis.
MutableDocument parseSlackMrkdwn(
  String input, {
  Map<String, SlackUser> usersByHandle = const {},
  Map<String, SlackChannel> channelsByName = const {},
  String? currentUserId,
}) {
  final normalized = input.replaceAll("\r\n", "\n");
  final lines = normalized.split("\n");
  final nodes = <DocumentNode>[];

  var i = 0;
  while (i < lines.length) {
    final line = lines[i];

    // 1. Fenced code block: ```lang
    final fenceMatch = RegExp(r"^```([A-Za-z0-9_+\-#]*)\s*$").firstMatch(line.trimRight());
    if (fenceMatch != null) {
      final language = (fenceMatch.group(1) ?? "").trim();
      final codeLines = <String>[];
      i++;
      while (i < lines.length && lines[i].trim() != "```") {
        codeLines.add(lines[i]);
        i++;
      }
      if (i < lines.length && lines[i].trim() == "```") {
        i++;
      }
      nodes.add(
        ParagraphNode(
          id: Editor.createNodeId(),
          text: AttributedText(codeLines.join("\n")),
          metadata: {
            NodeMetadata.blockType: codeAttribution,
            if (language.isNotEmpty) slackCodeLanguageMetadataKey: language,
          },
        ),
      );
      continue;
    }

    // 2. Horizontal divider: --- or ***
    if (RegExp(r"^\s*(?:---+|___+|\*\*\*+)\s*$").hasMatch(line)) {
      nodes.add(HorizontalRuleNode(id: Editor.createNodeId()));
      i++;
      continue;
    }

    // 3. Task checklist: - [ ] or - [x]
    final taskMatch = RegExp(r"^(\s*)[-*]\s+\[([ xX])\]\s+(.*)$").firstMatch(line);
    if (taskMatch != null) {
      final indent = (taskMatch.group(1)!.length ~/ 2).clamp(0, 4);
      final isComplete = taskMatch.group(2)!.toLowerCase() == "x";
      nodes.add(
        TaskNode(
          id: Editor.createNodeId(),
          isComplete: isComplete,
          indent: indent,
          text: parseSlackInlineMrkdwn(
            taskMatch.group(3)!,
            usersByHandle: usersByHandle,
            channelsByName: channelsByName,
            currentUserId: currentUserId,
          ),
        ),
      );
      i++;
      continue;
    }

    // 4. Bulleted list: * item or - item
    final bulletMatch = RegExp(r"^(\s*)[*-]\s+(.*)$").firstMatch(line);
    if (bulletMatch != null) {
      final indent = (bulletMatch.group(1)!.length ~/ 2).clamp(0, 4);
      nodes.add(
        ListItemNode.unordered(
          id: Editor.createNodeId(),
          indent: indent,
          text: parseSlackInlineMrkdwn(
            bulletMatch.group(2)!,
            usersByHandle: usersByHandle,
            channelsByName: channelsByName,
            currentUserId: currentUserId,
          ),
        ),
      );
      i++;
      continue;
    }

    // 5. Ordered list: 1. item
    final orderedMatch = RegExp(r"^(\s*)\d+\.\s+(.*)$").firstMatch(line);
    if (orderedMatch != null) {
      final indent = (orderedMatch.group(1)!.length ~/ 2).clamp(0, 4);
      nodes.add(
        ListItemNode.ordered(
          id: Editor.createNodeId(),
          indent: indent,
          text: parseSlackInlineMrkdwn(
            orderedMatch.group(2)!,
            usersByHandle: usersByHandle,
            channelsByName: channelsByName,
            currentUserId: currentUserId,
          ),
        ),
      );
      i++;
      continue;
    }

    // 6. Blockquote: > text
    final quoteMatch = RegExp(r"^>\s?(.*)$").firstMatch(line);
    if (quoteMatch != null) {
      nodes.add(
        ParagraphNode(
          id: Editor.createNodeId(),
          text: parseSlackInlineMrkdwn(
            quoteMatch.group(1)!,
            usersByHandle: usersByHandle,
            channelsByName: channelsByName,
            currentUserId: currentUserId,
          ),
          metadata: const {
            NodeMetadata.blockType: blockquoteAttribution,
          },
        ),
      );
      i++;
      continue;
    }

    // 7. Headings: # / ## / ###
    final headingMatch = RegExp(r"^(#{1,3})\s+(.*)$").firstMatch(line);
    if (headingMatch != null) {
      final hashes = headingMatch.group(1)!.length;
      final blockAttr = switch (hashes) {
        1 => header1Attribution,
        2 => header2Attribution,
        _ => header3Attribution,
      };
      nodes.add(
        ParagraphNode(
          id: Editor.createNodeId(),
          text: parseSlackInlineMrkdwn(
            headingMatch.group(2)!,
            usersByHandle: usersByHandle,
            channelsByName: channelsByName,
            currentUserId: currentUserId,
          ),
          metadata: {NodeMetadata.blockType: blockAttr},
        ),
      );
      i++;
      continue;
    }

    // 8. Normal paragraph
    nodes.add(
      ParagraphNode(
        id: Editor.createNodeId(),
        text: parseSlackInlineMrkdwn(
          line,
          usersByHandle: usersByHandle,
          channelsByName: channelsByName,
          currentUserId: currentUserId,
        ),
      ),
    );
    i++;
  }

  if (nodes.isEmpty) {
    nodes.add(ParagraphNode(id: Editor.createNodeId(), text: AttributedText()));
  }
  return MutableDocument(nodes: nodes);
}

/// Parses inline Slack `mrkdwn` syntax into a styled [AttributedText].
AttributedText parseSlackInlineMrkdwn(
  String raw, {
  Map<String, SlackUser> usersByHandle = const {},
  Map<String, SlackChannel> channelsByName = const {},
  String? currentUserId,
}) {
  if (raw.isEmpty) {
    return AttributedText();
  }

  final out = StringBuffer();
  final markers = <SpanMarker>[];

  void addSpan(int start, int endExclusive, Attribution attr) {
    if (endExclusive <= start) {
      return;
    }
    markers
      ..add(SpanMarker(attribution: attr, offset: start, markerType: SpanMarkerType.start))
      ..add(SpanMarker(attribution: attr, offset: endExclusive - 1, markerType: SpanMarkerType.end));
  }

  final tokenPattern = RegExp(
    r"`([^`\n]+)`" // 1: inline code
    r"|\[([^\]\n]+)\]\((https?://[^\s)]+)\)" // 2, 3: markdown link
    r"|\*\*([^*\n]+)\*\*" // 4: **bold**
    r"|\*([^*\n]+)\*" // 5: *bold*
    r"|_([^_\n]+)_" // 6: _italic_
    r"|~~([^~\n]+)~~" // 7: ~~strike~~ (on paste/parse)
    r"|~([^~\n]+)~" // 8: ~strike~
    r"|:([a-z0-9_+\-]+):", // 9: :emoji:
  );

  var cursor = 0;
  for (final match in tokenPattern.allMatches(raw)) {
    if (match.start > cursor) {
      out.write(raw.substring(cursor, match.start));
    }

    final startOffset = out.length;
    if (match.group(1) != null) {
      final text = match.group(1)!;
      out.write(text);
      addSpan(startOffset, out.length, codeAttribution);
    } else if (match.group(2) != null && match.group(3) != null) {
      final label = match.group(2)!;
      final url = match.group(3)!;
      out.write(label);
      addSpan(startOffset, out.length, LinkAttribution.fromUri(Uri.parse(url)));
    } else if (match.group(4) != null) {
      final text = match.group(4)!;
      out.write(text);
      addSpan(startOffset, out.length, boldAttribution);
    } else if (match.group(5) != null) {
      final text = match.group(5)!;
      out.write(text);
      addSpan(startOffset, out.length, boldAttribution);
    } else if (match.group(6) != null) {
      final text = match.group(6)!;
      out.write(text);
      addSpan(startOffset, out.length, italicsAttribution);
    } else if (match.group(7) != null) {
      final text = match.group(7)!;
      out.write(text);
      addSpan(startOffset, out.length, strikethroughAttribution);
    } else if (match.group(8) != null) {
      final text = match.group(8)!;
      out.write(text);
      addSpan(startOffset, out.length, strikethroughAttribution);
    } else if (match.group(9) != null) {
      final code = match.group(9)!;
      final glyph = slackEmojiForShortcode(code);
      out.write(glyph ?? match.group(0)!);
    }
    cursor = match.end;
  }

  if (cursor < raw.length) {
    out.write(raw.substring(cursor));
  }

  final plain = out.toString();

  // Secondary passes for bare URLs, @mentions, #channels, and #RRGGBB hex colors
  // (only outside code spans).
  final baseText = AttributedText(plain, AttributedSpans(attributions: markers));
  bool isInCode(int offset) => baseText.hasAttributionAt(offset, attribution: codeAttribution);

  // Bare URLs
  for (final m in slackUrlRegExp.allMatches(plain)) {
    if (isInCode(m.start)) {
      continue;
    }
    final alreadyLinked = baseText.getAllAttributionsAt(m.start).any((a) => a is LinkAttribution);
    if (!alreadyLinked) {
      final uri = Uri.tryParse(m.group(0)!);
      if (uri != null) {
        addSpan(m.start, m.end, LinkAttribution.fromUri(uri));
      }
    }
  }

  // @mentions (supports @handle or broadcast @channel / @here / @everyone)
  final mentionRegExp = RegExp(r"(?:^|(?<=\s|\())@([A-Za-z0-9._\-]+(?:\s[A-Z][a-z]+)?)");
  for (final m in mentionRegExp.allMatches(plain)) {
    if (isInCode(m.start)) {
      continue;
    }
    final token = m.group(1)!;
    final lower = token.toLowerCase();
    if (lower == "channel" || lower == "here" || lower == "everyone") {
      addSpan(
        m.start,
        m.end,
        SlackMentionAttribution(targetId: lower, label: "@$lower", isBroadcast: true),
      );
      continue;
    }
    // Check handle or display name match
    SlackUser? matchedUser = usersByHandle[lower];
    if (matchedUser == null) {
      for (final u in usersByHandle.values) {
        if (u.displayName.toLowerCase() != lower && u.handle.toLowerCase() != lower) {
          continue;
        }
        matchedUser = u;
        break;
      }
    }
    if (matchedUser != null) {
      addSpan(
        m.start,
        m.end,
        SlackMentionAttribution(
          targetId: matchedUser.id,
          label: "@${matchedUser.displayName}",
          isSelf: matchedUser.id == currentUserId,
        ),
      );
    } else if (!token.contains(" ")) {
      addSpan(
        m.start,
        m.end,
        SlackMentionAttribution(targetId: lower, label: "@$token"),
      );
    }
  }

  // #RRGGBB hex color swatches
  for (final m in slackHexColorRegExp.allMatches(plain)) {
    if (isInCode(m.start)) {
      continue;
    }
    final color = tryParseHexColor(m.group(1)!);
    if (color != null) {
      addSpan(m.start, m.end, SlackHexColorAttribution(color));
    }
  }

  // #channel-name mentions (skip hex colors)
  final channelRegExp = RegExp(r"(?:^|(?<=\s|\())#([a-z0-9][a-z0-9\-_]+)");
  for (final m in channelRegExp.allMatches(plain)) {
    if (isInCode(m.start)) {
      continue;
    }
    final name = m.group(1)!;
    if (RegExp(r"^[0-9a-fA-F]{6}$").hasMatch(name)) {
      continue;
    }
    final matched = channelsByName[name.toLowerCase()];
    if (matched != null) {
      addSpan(
        m.start,
        m.end,
        SlackChannelAttribution(channelId: matched.id, channelName: matched.name),
      );
    }
  }

  return AttributedText(plain, AttributedSpans(attributions: markers));
}

/// Serializes a [Document] back into canonical Slack `mrkdwn` syntax.
String serializeSlackMrkdwn(Document document) {
  final lines = <String>[];
  var orderedCounter = 0;

  for (var i = 0; i < document.nodeCount; i++) {
    final node = document.getNodeAt(i);
    if (node is! ListItemNode || node.type != ListItemType.ordered) {
      orderedCounter = 0;
    }

    if (node is HorizontalRuleNode) {
      lines.add("---");
      continue;
    }
    if (node is TaskNode) {
      final pad = "  " * node.indent;
      final mark = node.isComplete ? "x" : " ";
      lines.add("$pad- [$mark] ${_serializeInline(node.text)}");
      continue;
    }
    if (node is ListItemNode) {
      final pad = "  " * node.indent;
      if (node.type == ListItemType.ordered) {
        orderedCounter++;
        lines.add("$pad$orderedCounter. ${_serializeInline(node.text)}");
      } else {
        lines.add("$pad- ${_serializeInline(node.text)}");
      }
      continue;
    }
    if (node is! ParagraphNode) {
      continue;
    }
    final blockType = node.getMetadataValue(NodeMetadata.blockType);
    if (blockType == codeAttribution) {
      final lang = (node.getMetadataValue(slackCodeLanguageMetadataKey) as String?) ?? "";
      lines.add("```$lang\n${node.text.toPlainText()}\n```");
      continue;
    }
    if (blockType == blockquoteAttribution) {
      lines.add("> ${_serializeInline(node.text)}");
      continue;
    }
    if (blockType == header1Attribution) {
      lines.add("# ${_serializeInline(node.text)}");
      continue;
    }
    if (blockType == header2Attribution) {
      lines.add("## ${_serializeInline(node.text)}");
      continue;
    }
    if (blockType == header3Attribution) {
      lines.add("### ${_serializeInline(node.text)}");
      continue;
    }
    lines.add(_serializeInline(node.text));
  }

  return lines.join("\n");
}

String _serializeInline(AttributedText text) {
  final plain = text.toPlainText();
  if (plain.isEmpty) {
    return "";
  }
  final buf = StringBuffer();
  var i = 0;
  while (i < plain.length) {
    final attrs = text.getAllAttributionsAt(i);
    var end = i + 1;
    while (end < plain.length && _sameAttrSet(attrs, text.getAllAttributionsAt(end))) {
      end++;
    }
    var segment = plain.substring(i, end);

    LinkAttribution? link;
    for (final a in attrs) {
      if (a is! LinkAttribution) {
        continue;
      }
      link = a;
      break;
    }

    if (attrs.contains(codeAttribution)) {
      segment = "`$segment`";
    } else {
      if (link != null && segment != link.plainTextUri) {
        segment = "[$segment](${link.plainTextUri})";
      }
      if (attrs.contains(strikethroughAttribution)) {
        segment = "~$segment~";
      }
      if (attrs.contains(italicsAttribution)) {
        segment = "_${segment}_";
      }
      if (attrs.contains(boldAttribution)) {
        segment = "*$segment*";
      }
    }

    buf.write(segment);
    i = end;
  }
  return buf.toString();
}

bool _sameAttrSet(Set<Attribution> a, Set<Attribution> b) {
  if (a.length != b.length) {
    return false;
  }
  for (final item in a) {
    if (!b.contains(item)) {
      return false;
    }
  }
  return true;
}

/// Parses a Markdown pipe table or tab-separated spreadsheet snippet into [SlackTableData] (`S13`).
SlackTableData? tryParseSlackTable(String raw) {
  final lines = raw
      .replaceAll("\r\n", "\n")
      .split("\n")
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  if (lines.length < 2) {
    return null;
  }

  // Case 1: Markdown pipe table (`| Col1 | Col2 |` + separator `| --- | --- |`)
  if (lines.first.contains("|") && lines[1].contains("|") && RegExp(r"^[\|\s:\-]+$").hasMatch(lines[1])) {
    List<String> splitPipeRow(String row) {
      var trimmed = row.trim();
      if (trimmed.startsWith("|")) {
        trimmed = trimmed.substring(1);
      }
      if (trimmed.endsWith("|")) {
        trimmed = trimmed.substring(0, trimmed.length - 1);
      }
      return trimmed.split("|").map((c) => c.trim()).toList();
    }

    final headers = splitPipeRow(lines.first);
    if (headers.length < 2) {
      return null;
    }
    final bodyRows = <List<String>>[];
    for (var i = 2; i < lines.length; i++) {
      if (!lines[i].contains("|")) {
        continue;
      }
      final cells = splitPipeRow(lines[i]);
      while (cells.length < headers.length) {
        cells.add("");
      }
      bodyRows.add(cells.take(headers.length).toList());
    }
    return SlackTableData(headers: headers, rows: bodyRows);
  }

  // Case 2: Tab-separated spreadsheet rows (TSV)
  if (!lines.every((l) => l.contains("\t"))) {
    return null;
  }
  final headers = lines.first.split("\t").map((c) => c.trim()).toList();
  if (headers.length < 2) {
    return null;
  }
  final bodyRows = <List<String>>[];
  for (var i = 1; i < lines.length; i++) {
    final cells = lines[i].split("\t").map((c) => c.trim()).toList();
    while (cells.length < headers.length) {
      cells.add("");
    }
    bodyRows.add(cells.take(headers.length).toList());
  }
  return SlackTableData(headers: headers, rows: bodyRows);
}

/// Auto-linkifies any unattributed bare `http(s)://` URLs outside code blocks/spans
/// so messages sent immediately after typing a URL render clickable blue Slack links.
void autoLinkUrlsInSlackDocument(MutableDocument document) {
  for (var i = 0; i < document.nodeCount; i++) {
    final node = document.getNodeAt(i);
    if (node is! TextNode) {
      continue;
    }
    if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
      continue;
    }
    final plain = node.text.toPlainText();
    if (plain.isEmpty) {
      continue;
    }
    var updatedText = node.text;
    for (final m in slackUrlRegExp.allMatches(plain)) {
      if (updatedText.hasAttributionAt(m.start, attribution: codeAttribution)) {
        continue;
      }
      final alreadyLinked = updatedText.getAllAttributionsAt(m.start).any((a) => a is LinkAttribution);
      if (alreadyLinked) {
        continue;
      }
      final uri = Uri.tryParse(m.group(0)!);
      if (uri != null && m.end > m.start) {
        updatedText = updatedText.addAttribution(
          LinkAttribution.fromUri(uri),
          SpanRange(m.start, m.end - 1),
        );
      }
    }
    if (updatedText != node.text) {
      document.replaceNodeById(node.id, node.copyTextNodeWith(text: updatedText));
    }
  }
}

/// Synchronizes [SlackHexColorAttribution] spans across [document] (outside code blocks/spans)
/// so sent and edited messages always paint accurate inline `12×12` color swatches (`S14`).
void refreshHexColorsInSlackDocument(MutableDocument document) {
  for (var i = 0; i < document.nodeCount; i++) {
    final node = document.getNodeAt(i);
    if (node is! TextNode) {
      continue;
    }
    final plain = node.text.toPlainText();
    if (plain.isEmpty) {
      continue;
    }
    var updatedText = node.text;
    final existing = updatedText
        .getAttributionSpansInRange(
          attributionFilter: (a) => a is SlackHexColorAttribution,
          range: SpanRange(0, plain.length - 1),
        )
        .toList();
    for (final span in existing) {
      updatedText = updatedText.removeAttribution(span.attribution, SpanRange(span.start, span.end));
    }
    if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
      if (updatedText != node.text) {
        document.replaceNodeById(node.id, node.copyTextNodeWith(text: updatedText));
      }
      continue;
    }
    for (final m in slackHexColorRegExp.allMatches(plain)) {
      if (updatedText.hasAttributionAt(m.start, attribution: codeAttribution)) {
        continue;
      }
      final color = tryParseHexColor(m.group(1)!);
      if (color != null && m.end > m.start) {
        updatedText = updatedText.addAttribution(
          SlackHexColorAttribution(color),
          SpanRange(m.start, m.end - 1),
        );
      }
    }
    if (updatedText != node.text) {
      document.replaceNodeById(node.id, node.copyTextNodeWith(text: updatedText));
    }
  }
}

/// Extracts unique `http(s)` URLs from [document] (outside code blocks and inline code)
/// so they can be asynchronously unfurled via OpenGraph metadata (`S12`).
List<String> extractUrlsFromDocument(Document document) {
  final seen = <String>{};
  final urls = <String>[];

  for (var i = 0; i < document.nodeCount; i++) {
    final node = document.getNodeAt(i);
    if (node is! TextNode) {
      continue;
    }
    if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
      continue;
    }
    final plain = node.text.toPlainText();
    if (plain.isEmpty) {
      continue;
    }
    for (final m in slackUrlRegExp.allMatches(plain)) {
      if (node.text.hasAttributionAt(m.start, attribution: codeAttribution)) {
        continue;
      }
      final url = m.group(0)!;
      if (seen.add(url)) {
        urls.add(url);
      }
    }
    for (final span in node.text.getAttributionSpansInRange(
      attributionFilter: (a) => a is LinkAttribution,
      range: SpanRange(0, plain.length - 1),
    )) {
      if (node.text.hasAttributionAt(span.start, attribution: codeAttribution)) {
        continue;
      }
      final url = (span.attribution as LinkAttribution).plainTextUri;
      final uri = Uri.tryParse(url);
      if (uri != null && (uri.scheme == "http" || uri.scheme == "https") && seen.add(url)) {
        urls.add(url);
      }
    }
  }
  return urls;
}
