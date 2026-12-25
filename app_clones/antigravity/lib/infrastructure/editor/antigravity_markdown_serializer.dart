import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/infrastructure/editor/antigravity_attributions.dart";
import "package:super_editor/super_editor.dart";

/// Lossless Markdown <-> `SuperEditor` [MutableDocument] serializer for Antigravity artifacts,
/// agent replies, and composer drafts.
///
/// Supports:
/// - Headings (`#`, `##`, `###`) with nested inline code pills
/// - Bold (`**...**`), italic (`*...*`), strikethrough (`~~...~~`), inline code (`` `...` ``)
/// - Web links (`[label](https://...)`), file links (`[bookmarks.js](file://...)`), artifact links (`[plan](artifact://...)`)
/// - Unordered lists (with indentation nesting), ordered lists, and task checklists (`- [ ]` / `- [x]`)
/// - Blockquotes (`>`) and GitHub-style alerts (`> [!NOTE]`, `> [!TIP]`, `> [!IMPORTANT]`, `> [!WARNING]`)
/// - Fenced code and diff blocks (` ```diff `)
/// - GFM Markdown pipe tables
/// - Horizontal dividers (`---`)
/// - Embedded images with captions (`![Caption](uri)`)
abstract final class AntigravityMarkdownSerializer {
  static MutableDocument deserialize(
    String markdown, {
    List<InlineReviewComment> inlineComments = const [],
    String? findQuery,
    bool findMatchCase = false,
  }) {
    final nodes = <DocumentNode>[];
    final lines = markdown.replaceAll("\r\n", "\n").split("\n");
    var i = 0;
    var nodeIdx = 0;

    String nextId(String prefix) => "${prefix}_${nodeIdx++}";

    while (i < lines.length) {
      final line = lines[i];
      final trimmed = line.trim();

      if (trimmed.isEmpty) {
        i++;
        continue;
      }

      // Fenced code / diff block
      if (trimmed.startsWith("```")) {
        final lang = trimmed.substring(3).trim();
        final codeLines = <String>[];
        i++;
        while (i < lines.length && !lines[i].trim().startsWith("```")) {
          codeLines.add(lines[i]);
          i++;
        }
        if (i < lines.length) {
          i++; // skip closing ```
        }
        nodes.add(
          ParagraphNode(
            id: nextId("code"),
            text: AttributedText(codeLines.join("\n")),
            metadata: {
              NodeMetadata.blockType: codeAttribution,
              AntigravityNodeMetadata.codeLanguage: lang.isEmpty ? "text" : lang,
            },
          ),
        );
        continue;
      }

      // Horizontal divider
      if (RegExp(r"^(\-{3,}|\*{3,}|_{3,})$").hasMatch(trimmed)) {
        nodes.add(HorizontalRuleNode(id: nextId("hr")));
        i++;
        continue;
      }

      // Embedded image ![caption](uri)
      final imageMatch = RegExp(r"^!\[([^\]]*)\]\(([^)]+)\)$").firstMatch(trimmed);
      if (imageMatch != null) {
        nodes.add(
          AntigravityEmbeddedImageNode(
            id: nextId("img"),
            caption: imageMatch.group(1) ?? "",
            sourceUri: imageMatch.group(2) ?? "",
          ),
        );
        i++;
        continue;
      }

      // GFM pipe table
      if (trimmed.startsWith("|") &&
          i + 1 < lines.length &&
          RegExp(r"^\|[\s:\-\|]+\|$").hasMatch(lines[i + 1].trim())) {
        final headers = _parsePipeRow(trimmed);
        i += 2; // skip header + separator
        final rows = <List<String>>[];
        while (i < lines.length && lines[i].trim().startsWith("|")) {
          rows.add(_parsePipeRow(lines[i].trim()));
          i++;
        }
        nodes.add(
          AntigravityTableNode(
            id: nextId("table"),
            headers: headers,
            rows: rows,
          ),
        );
        continue;
      }

      // Headings H1 / H2 / H3
      final headingMatch = RegExp(r"^(#{1,3})\s+(.*)$").firstMatch(trimmed);
      if (headingMatch != null) {
        final level = headingMatch.group(1)!.length;
        final text = parseInlineMarkdown(headingMatch.group(2)!);
        final blockType = switch (level) {
          1 => header1Attribution,
          2 => header2Attribution,
          _ => header3Attribution,
        };
        nodes.add(
          ParagraphNode(
            id: nextId("h$level"),
            text: text,
            metadata: {NodeMetadata.blockType: blockType},
          ),
        );
        i++;
        continue;
      }

      // Callout alert or blockquote
      if (trimmed.startsWith(">")) {
        final alertMatch = RegExp(r"^>\s*\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]\s*$").firstMatch(trimmed);
        if (alertMatch != null) {
          final kind = alertMatch.group(1)!;
          final bodyLines = <String>[];
          i++;
          while (i < lines.length && lines[i].trim().startsWith(">")) {
            bodyLines.add(lines[i].trim().replaceFirst(RegExp(r"^>\s?"), ""));
            i++;
          }
          nodes.add(
            ParagraphNode(
              id: nextId("callout"),
              text: parseInlineMarkdown(bodyLines.join("\n")),
              metadata: {
                NodeMetadata.blockType: calloutBlockAttribution,
                AntigravityNodeMetadata.calloutKind: kind,
              },
            ),
          );
          continue;
        }

        final quoteLines = <String>[];
        while (i < lines.length && lines[i].trim().startsWith(">")) {
          quoteLines.add(lines[i].trim().replaceFirst(RegExp(r"^>\s?"), ""));
          i++;
        }
        nodes.add(
          ParagraphNode(
            id: nextId("quote"),
            text: parseInlineMarkdown(quoteLines.join("\n")),
            metadata: const {NodeMetadata.blockType: blockquoteAttribution},
          ),
        );
        continue;
      }

      // Task list item (- [ ] / - [x])
      final taskMatch = RegExp(r"^(\s*)[-*]\s+\[([ xX])\]\s+(.*)$").firstMatch(line);
      if (taskMatch != null) {
        final isDone = taskMatch.group(2)!.toLowerCase() == "x";
        nodes.add(
          TaskNode(
            id: nextId("task"),
            isComplete: isDone,
            text: parseInlineMarkdown(taskMatch.group(3)!),
          ),
        );
        i++;
        continue;
      }

      // Unordered list item (supports indentation nesting)
      final bulletMatch = RegExp(r"^(\s*)[-*]\s+(.*)$").firstMatch(line);
      if (bulletMatch != null) {
        final spaces = bulletMatch.group(1)!.length;
        final indent = (spaces ~/ 2).clamp(0, 4);
        nodes.add(
          ListItemNode.unordered(
            id: nextId("ul"),
            text: parseInlineMarkdown(bulletMatch.group(2)!),
            indent: indent,
          ),
        );
        i++;
        continue;
      }

      // Ordered list item
      final orderedMatch = RegExp(r"^(\s*)\d+\.\s+(.*)$").firstMatch(line);
      if (orderedMatch != null) {
        final spaces = orderedMatch.group(1)!.length;
        final indent = (spaces ~/ 2).clamp(0, 4);
        nodes.add(
          ListItemNode.ordered(
            id: nextId("ol"),
            text: parseInlineMarkdown(orderedMatch.group(2)!),
            indent: indent,
          ),
        );
        i++;
        continue;
      }

      // Regular paragraph (merge consecutive plain lines)
      final paraLines = <String>[trimmed];
      i++;
      while (i < lines.length) {
        final peek = lines[i].trim();
        if (peek.isEmpty ||
            peek.startsWith("#") ||
            peek.startsWith("```") ||
            peek.startsWith(">") ||
            peek.startsWith("- ") ||
            peek.startsWith("* ") ||
            peek.startsWith("|") ||
            peek.startsWith("![") ||
            RegExp(r"^\d+\.\s+").hasMatch(peek) ||
            RegExp(r"^(\-{3,}|\*{3,}|_{3,})$").hasMatch(peek)) {
          break;
        }
        paraLines.add(peek);
        i++;
      }
      nodes.add(
        ParagraphNode(
          id: nextId("p"),
          text: parseInlineMarkdown(paraLines.join(" ")),
        ),
      );
    }

    if (nodes.isEmpty) {
      nodes.add(ParagraphNode(id: "p_0", text: AttributedText()));
    }

    // Apply anchored inline comment highlights and find-query highlights onto text nodes.
    for (var n = 0; n < nodes.length; n++) {
      final node = nodes[n];
      if (node is! TextNode) {
        continue;
      }
      var text = node.text;
      final plain = text.toPlainText();

      for (final comment in inlineComments) {
        if (comment.anchorNodeId == node.id &&
            comment.startOffset >= 0 &&
            comment.endOffset > comment.startOffset &&
            comment.endOffset <= plain.length) {
          text = text.addAttribution(
            InlineCommentHighlightAttribution(comment.id),
            SpanRange(comment.startOffset, comment.endOffset - 1),
          );
        }
      }

      if (findQuery != null && findQuery.isNotEmpty) {
        final haystack = findMatchCase ? plain : plain.toLowerCase();
        final needle = findMatchCase ? findQuery : findQuery.toLowerCase();
        var start = 0;
        while (true) {
          final found = haystack.indexOf(needle, start);
          if (found == -1) {
            break;
          }
          text = text.addAttribution(
            findMatchAttribution,
            SpanRange(found, found + needle.length - 1),
          );
          start = found + needle.length;
        }
      }

      if (!identical(text, node.text)) {
        nodes[n] = node.copyTextNodeWith(text: text);
      }
    }

    return MutableDocument(nodes: nodes);
  }

  /// Serialize a `SuperEditor` [Document] back to clean Markdown.
  static String serialize(Document document) {
    final blocks = <String>[];
    var orderedCounter = 0;

    for (var i = 0; i < document.nodeCount; i++) {
      final node = document.getNodeAt(i);
      if (node is! ListItemNode || node.type != ListItemType.ordered) {
        orderedCounter = 0;
      }

      if (node is HorizontalRuleNode) {
        blocks.add("---");
        continue;
      }

      if (node is AntigravityEmbeddedImageNode) {
        blocks.add("![${node.caption}](${node.sourceUri})");
        continue;
      }

      if (node is AntigravityTableNode) {
        final buf = StringBuffer()
          ..writeln("| ${node.headers.join(' | ')} |")
          ..writeln("| ${node.headers.map((_) => ':---').join(' | ')} |");
        for (final row in node.rows) {
          buf.writeln("| ${row.join(' | ')} |");
        }
        blocks.add(buf.toString().trimRight());
        continue;
      }

      if (node is TaskNode) {
        final mark = node.isComplete ? "x" : " ";
        blocks.add("- [$mark] ${_serializeInline(node.text)}");
        continue;
      }

      if (node is ListItemNode) {
        final indentStr = "  " * node.indent;
        if (node.type == ListItemType.ordered) {
          orderedCounter++;
          blocks.add("$indentStr$orderedCounter. ${_serializeInline(node.text)}");
        } else {
          blocks.add("$indentStr- ${_serializeInline(node.text)}");
        }
        continue;
      }

      if (node is! ParagraphNode) {
        continue;
      }
      final blockType = node.getMetadataValue(NodeMetadata.blockType);
      if (blockType == codeAttribution) {
        final lang = (node.getMetadataValue(AntigravityNodeMetadata.codeLanguage) as String?) ?? "";
        blocks.add("```$lang\n${node.text.toPlainText()}\n```");
      } else if (blockType == calloutBlockAttribution) {
        final kind = (node.getMetadataValue(AntigravityNodeMetadata.calloutKind) as String?) ?? "NOTE";
        final body = _serializeInline(node.text)
            .split("\n")
            .map((l) => "> $l")
            .join("\n");
        blocks.add("> [!$kind]\n$body");
      } else if (blockType == blockquoteAttribution) {
        final body = _serializeInline(node.text)
            .split("\n")
            .map((l) => "> $l")
            .join("\n");
        blocks.add(body);
      } else if (blockType == header1Attribution) {
        blocks.add("# ${_serializeInline(node.text)}");
      } else if (blockType == header2Attribution) {
        blocks.add("## ${_serializeInline(node.text)}");
      } else if (blockType == header3Attribution) {
        blocks.add("### ${_serializeInline(node.text)}");
      } else {
        blocks.add(_serializeInline(node.text));
      }
    }

    return blocks.join("\n\n");
  }

  /// Parse inline Markdown syntax (`**bold**`, `*italic*`, `~~strike~~`, `` `code` ``,
  /// `[label](url|file://|artifact://)`, bare `https://...`) into an [AttributedText].
  static AttributedText parseInlineMarkdown(String input) {
    final buffer = StringBuffer();
    final spans = <({int start, int end, Attribution attribution})>[];

    final tokenRegex = RegExp(
      "`([^`]+)`"
      r"|\[([^\]]+)\]\(([^)]+)\)"
      r"|\*\*([^*]+)\*\*"
      "|~~([^~]+)~~"
      r"|\*([^*]+)\*"
      r"|(https?://[^\s)]+)",
    );

    var cursor = 0;
    for (final match in tokenRegex.allMatches(input)) {
      if (match.start > cursor) {
        buffer.write(input.substring(cursor, match.start));
      }

      final startOffset = buffer.length;
      if (match.group(1) != null) {
        // Inline code
        final content = match.group(1)!;
        buffer.write(content);
        spans.add((start: startOffset, end: buffer.length - 1, attribution: codeAttribution));
      } else if (match.group(2) != null && match.group(3) != null) {
        // Link / File ref / Artifact ref
        final label = match.group(2)!;
        final href = match.group(3)!;
        buffer.write(label);
        if (href.startsWith("file://")) {
          spans.add(
            (
              start: startOffset,
              end: buffer.length - 1,
              attribution: FileReferenceAttribution(
                target: href.substring("file://".length),
                isArtifact: false,
              ),
            ),
          );
        } else if (href.startsWith("artifact://")) {
          spans.add(
            (
              start: startOffset,
              end: buffer.length - 1,
              attribution: FileReferenceAttribution(
                target: href.substring("artifact://".length),
                isArtifact: true,
              ),
            ),
          );
        } else {
          spans.add(
            (
              start: startOffset,
              end: buffer.length - 1,
              attribution: LinkAttribution(href),
            ),
          );
        }
      } else if (match.group(4) != null) {
        // Bold
        final content = match.group(4)!;
        buffer.write(content);
        spans.add((start: startOffset, end: buffer.length - 1, attribution: boldAttribution));
      } else if (match.group(5) != null) {
        // Strikethrough
        final content = match.group(5)!;
        buffer.write(content);
        spans.add((start: startOffset, end: buffer.length - 1, attribution: strikethroughAttribution));
      } else if (match.group(6) != null) {
        // Italic
        final content = match.group(6)!;
        buffer.write(content);
        spans.add((start: startOffset, end: buffer.length - 1, attribution: italicsAttribution));
      } else if (match.group(7) != null) {
        // Bare URL
        final url = match.group(7)!;
        buffer.write(url);
        spans.add((start: startOffset, end: buffer.length - 1, attribution: LinkAttribution(url)));
      }

      cursor = match.end;
    }

    if (cursor < input.length) {
      buffer.write(input.substring(cursor));
    }

    var result = AttributedText(buffer.toString());
    for (final span in spans) {
      if (span.end >= span.start) {
        result = result.addAttribution(span.attribution, SpanRange(span.start, span.end));
      }
    }
    return result;
  }

  static String _serializeInline(AttributedText text) {
    final plain = text.toPlainText();
    if (plain.isEmpty) {
      return "";
    }

    final buf = StringBuffer();
    final spans = text.getAttributionSpansInRange(
      attributionFilter: (_) => true,
      range: SpanRange(0, plain.length - 1),
    );
    if (spans.isEmpty) {
      return plain;
    }

    // Simple character-by-character boundary emission for reliable round-trips.
    var i = 0;
    while (i < plain.length) {
      final attrs = text.getAllAttributionsAt(i);
      var j = i + 1;
      while (j < plain.length && _sameAttrSet(attrs, text.getAllAttributionsAt(j))) {
        j++;
      }
      final chunk = plain.substring(i, j);
      FileReferenceAttribution? fileRef;
      LinkAttribution? link;
      for (final a in attrs) {
        if (a is FileReferenceAttribution) {
          fileRef = a;
        } else if (a is LinkAttribution) {
          link = a;
        }
      }

      if (fileRef != null) {
        final scheme = fileRef.isArtifact ? "artifact://" : "file://";
        buf.write("[$chunk]($scheme${fileRef.target})");
      } else if (link != null) {
        buf.write("[$chunk](${link.plainTextUri})");
      } else if (attrs.contains(codeAttribution)) {
        buf.write("`$chunk`");
      } else {
        var wrapped = chunk;
        if (attrs.contains(boldAttribution)) {
          wrapped = "**$wrapped**";
        }
        if (attrs.contains(italicsAttribution)) {
          wrapped = "*$wrapped*";
        }
        if (attrs.contains(strikethroughAttribution)) {
          wrapped = "~~$wrapped~~";
        }
        buf.write(wrapped);
      }
      i = j;
    }

    return buf.toString();
  }

  static bool _sameAttrSet(Set<Attribution> a, Set<Attribution> b) {
    if (a.length != b.length) {
      return false;
    }
    return a.containsAll(b);
  }

  static List<String> _parsePipeRow(String line) {
    var inner = line.trim();
    if (inner.startsWith("|")) {
      inner = inner.substring(1);
    }
    if (inner.endsWith("|")) {
      inner = inner.substring(0, inner.length - 1);
    }
    return inner.split("|").map((c) => c.trim()).toList(growable: false);
  }
}
