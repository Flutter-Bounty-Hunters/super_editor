import "package:flutter/foundation.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_callout_node.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";

/// The 7 structured YAML frontmatter property types supported by Obsidian 1.15.1 (`S04`).
enum ObsidianPropertyType {
  text("Text"),
  list("List"),
  tags("Tags"),
  number("Number"),
  checkbox("Checkbox"),
  date("Date"),
  dateTime("Date & time");

  const ObsidianPropertyType(this.label);

  final String label;
}

/// A single structured YAML frontmatter property row displayed in the Properties editor (`S04`).
@immutable
class ObsidianProperty {
  const ObsidianProperty({
    required this.key,
    required this.type,
    this.textValue = "",
    this.listValues = const [],
    this.boolValue = false,
  });

  final String key;
  final ObsidianPropertyType type;
  final String textValue;
  final List<String> listValues;
  final bool boolValue;

  ObsidianProperty copyWith({
    String? key,
    ObsidianPropertyType? type,
    String? textValue,
    List<String>? listValues,
    bool? boolValue,
  }) {
    return ObsidianProperty(
      key: key ?? this.key,
      type: type ?? this.type,
      textValue: textValue ?? this.textValue,
      listValues: listValues ?? this.listValues,
      boolValue: boolValue ?? this.boolValue,
    );
  }

  String toYamlLine() {
    return switch (type) {
      ObsidianPropertyType.checkbox => "$key: $boolValue",
      ObsidianPropertyType.list || ObsidianPropertyType.tags =>
        "$key: [${listValues.join(", ")}]",
      _ => "$key: $textValue",
    };
  }
}

/// Heading outline entry for the Right Sidebar Outline panel and `[[#heading]]` autocomplete.
@immutable
class ObsidianHeadingItem {
  const ObsidianHeadingItem({
    required this.nodeId,
    required this.level,
    required this.title,
  });

  final String nodeId;
  final int level;
  final String title;
}

/// A backlink mention from [sourceNote] linking into a target note.
@immutable
class ObsidianBacklink {
  const ObsidianBacklink({
    required this.sourceNoteId,
    required this.sourceTitle,
    required this.sourceFolder,
    required this.excerpt,
  });

  final String sourceNoteId;
  final String sourceTitle;
  final String sourceFolder;
  final String excerpt;
}

/// Live note statistics rendered in the floating bottom-right Status Bar (`S01`–`S06`).
@immutable
class ObsidianNoteStats {
  const ObsidianNoteStats({
    required this.words,
    required this.characters,
    required this.propertiesCount,
    required this.backlinksCount,
  });

  final int words;
  final int characters;
  final int propertiesCount;
  final int backlinksCount;
}

/// An in-memory Obsidian vault Markdown note.
class ObsidianNote {
  ObsidianNote({
    required this.id,
    required this.title,
    this.folder = "",
    required this.document,
    List<ObsidianProperty> properties = const [],
    this.isBookmarked = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : properties = List<ObsidianProperty>.from(properties),
        createdAt = createdAt ?? DateTime(2026, 12, 11, 9, 0),
        updatedAt = updatedAt ?? DateTime(2026, 12, 11, 9, 0);

  final String id;
  String title;
  String folder;
  final MutableDocument document;
  final List<ObsidianProperty> properties;
  bool isBookmarked;
  final DateTime createdAt;
  DateTime updatedAt;

  String get vaultPath => folder.isEmpty ? title : "$folder/$title";

  /// Extracts all headings (`H1`–`H6`) in document order.
  List<ObsidianHeadingItem> extractHeadings() {
    final result = <ObsidianHeadingItem>[];
    for (var i = 0; i < document.nodeCount; i++) {
      final node = document.getNodeAt(i);
      if (node is! ParagraphNode) {
        continue;
      }
      final level = obsidianHeadingLevelForNode(node);
      if (level != null) {
        final headingText = node.text.toPlainText().trim();
        if (headingText.isNotEmpty) {
          result.add(ObsidianHeadingItem(nodeId: node.id, level: level, title: headingText));
        }
      }
    }
    return result;
  }

  /// Extracts all inline `#tags` and `tags` YAML property values (normalized without leading `#`).
  Set<String> extractAllTags() {
    final tags = <String>{};
    for (final prop in properties) {
      if (prop.type == ObsidianPropertyType.tags || prop.key.toLowerCase() == "tags") {
        for (final value in prop.listValues) {
          final cleaned = value.trim().replaceFirst(RegExp("^#"), "");
          if (cleaned.isNotEmpty) {
            tags.add(cleaned);
          }
        }
      }
    }
    for (var i = 0; i < document.nodeCount; i++) {
      final node = document.getNodeAt(i);
      if (node is! TextNode) {
        continue;
      }
      if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
        continue;
      }
      for (final match in obsidianInlineTagRegExp.allMatches(node.text.toPlainText())) {
        final raw = match.group(0) ?? "";
        final cleaned = raw.replaceFirst(RegExp("^#"), "").trim();
        if (cleaned.isNotEmpty) {
          tags.add(cleaned);
        }
      }
    }
    return tags;
  }

  /// Extracts all outgoing internal link targets (lowercased titles) referenced from properties or document body.
  Set<String> extractOutgoingLinkTargets() {
    final targets = <String>{};
    final wikiRegex = RegExp(r"\[\[([^\]|#]+)(?:[|#][^\]]*)?\]\]");

    for (final prop in properties) {
      for (final match in wikiRegex.allMatches(prop.textValue)) {
        final t = match.group(1)?.trim();
        if (t != null && t.isNotEmpty) {
          targets.add(t.toLowerCase());
        }
      }
      for (final item in prop.listValues) {
        for (final match in wikiRegex.allMatches(item)) {
          final t = match.group(1)?.trim();
          if (t != null && t.isNotEmpty) {
            targets.add(t.toLowerCase());
          }
        }
      }
    }

    for (var i = 0; i < document.nodeCount; i++) {
      final node = document.getNodeAt(i);
      if (node is ObsidianTransclusionNode) {
        targets.add(node.targetNoteTitle.trim().toLowerCase());
        continue;
      }
      if (node is! TextNode) {
        continue;
      }
      if (node.text.isNotEmpty) {
        final spans = node.text.getAttributionSpansInRange(
          attributionFilter: (a) => a is ObsidianWikiLinkAttribution,
          range: SpanRange(0, node.text.length - 1),
        );
        for (final span in spans) {
          final attr = span.attribution as ObsidianWikiLinkAttribution;
          targets.add(attr.targetNoteTitle.trim().toLowerCase());
        }
      }
      for (final match in wikiRegex.allMatches(node.text.toPlainText())) {
        final t = match.group(1)?.trim();
        if (t != null && t.isNotEmpty) {
          targets.add(t.toLowerCase());
        }
      }
    }

    return targets;
  }

  /// Extracts all plain text paragraphs with optional block IDs for `[[^block]]` autocomplete.
  List<(String nodeId, String preview)> extractLinkableBlocks() {
    final blocks = <(String, String)>[];
    for (var i = 0; i < document.nodeCount; i++) {
      final node = document.getNodeAt(i);
      if (node is TextNode) {
        final plain = node.text.toPlainText().trim();
        if (plain.isNotEmpty) {
          blocks.add((node.id, plain));
        }
      }
    }
    return blocks;
  }

  /// Computes live word/character/property/backlink statistics.
  ObsidianNoteStats computeStats({required int backlinksCount}) {
    var words = 0;
    var characters = 0;
    final wordRegex = RegExp(r"\S+");

    for (var i = 0; i < document.nodeCount; i++) {
      final node = document.getNodeAt(i);
      if (node is TextNode) {
        final plain = node.text.toPlainText();
        characters += plain.length;
        words += wordRegex.allMatches(plain).length;
      } else if (node is ObsidianTableNode) {
        for (final row in node.rows) {
          for (final cell in row) {
            final plain = cell.toPlainText();
            characters += plain.length;
            words += wordRegex.allMatches(plain).length;
          }
        }
      }
    }

    return ObsidianNoteStats(
      words: words,
      characters: characters,
      propertiesCount: properties.length,
      backlinksCount: backlinksCount,
    );
  }

  /// Renders a plain Markdown representation for Obsidian's **Source Mode** (`S04`, `S14`).
  String serializeToMarkdown() {
    final buf = StringBuffer();
    if (properties.isNotEmpty) {
      buf.writeln("---");
      for (final prop in properties) {
        buf.writeln(prop.toYamlLine());
      }
      buf
        ..writeln("---")
        ..writeln();
    }

    for (var i = 0; i < document.nodeCount; i++) {
      final node = document.getNodeAt(i);
      if (node == null) {
        continue;
      }
      if (node is ObsidianCalloutNode) {
        final fold = node.isFoldable ? (node.isCollapsed ? "-" : "+") : "";
        final titlePart = node.customTitle != null ? " ${node.customTitle}" : "";
        buf
          ..writeln("> [!${node.calloutType.identifier}]$fold$titlePart")
          ..writeln("> ${_serializeAttributedText(node.text)}");
      } else if (node is ObsidianTableNode) {
        buf.writeln(node.toMarkdown());
      } else if (node is ObsidianImageNode) {
        buf.writeln(node.markdownSyntax);
      } else if (node is ObsidianTransclusionNode) {
        buf.writeln(node.syntax);
      } else if (node is ObsidianFootnoteDefinitionNode) {
        buf.writeln("[^${node.label}]: ${_serializeAttributedText(node.text)}");
      } else if (node is HorizontalRuleNode) {
        buf.writeln("---");
      } else if (node is TaskNode) {
        final indent = "  " * node.indent;
        final box = node.isComplete ? "[x]" : "[ ]";
        buf.writeln("$indent- $box ${_serializeAttributedText(node.text)}");
      } else if (node is ListItemNode) {
        final indent = "  " * node.indent;
        final marker = node.type == ListItemType.ordered ? "1." : "-";
        buf.writeln("$indent$marker ${_serializeAttributedText(node.text)}");
      } else if (node is ParagraphNode) {
        final blockType = node.getMetadataValue(NodeMetadata.blockType);
        final level = obsidianHeadingLevelForNode(node);
        if (level != null) {
          buf.writeln("${"#" * level} ${_serializeAttributedText(node.text)}");
        } else if (blockType == blockquoteAttribution) {
          buf.writeln("> ${_serializeAttributedText(node.text)}");
        } else if (blockType == codeAttribution) {
          final lang = (node.getMetadataValue(obsidianCodeLanguageMetadataKey) as String?) ?? "";
          buf
            ..writeln("```$lang")
            ..writeln(node.text.toPlainText())
            ..writeln("```");
        } else {
          buf.writeln(_serializeAttributedText(node.text));
        }
      }
      if (i < document.nodeCount - 1) {
        buf.writeln();
      }
    }

    return buf.toString().trimRight();
  }

  String _serializeAttributedText(AttributedText text) {
    final plain = text.toPlainText();
    if (plain.isEmpty) {
      return "";
    }
    final buf = StringBuffer();
    var i = 0;
    while (i < plain.length) {
      final attrs = text.getAllAttributionsAt(i);
      var j = i + 1;
      while (j < plain.length && setEquals(text.getAllAttributionsAt(j), attrs)) {
        j++;
      }
      var segment = plain.substring(i, j);
      final wiki = attrs.whereType<ObsidianWikiLinkAttribution>().firstOrNull;
      final ext = attrs.whereType<ObsidianExternalLinkAttribution>().firstOrNull;
      final footnoteRef = attrs.whereType<ObsidianFootnoteRefAttribution>().firstOrNull;
      final highlight = attrs.whereType<ObsidianHighlightAttribution>().firstOrNull;

      if (wiki != null) {
        segment = "[[${wiki.rawLinkSyntax}]]";
      } else if (ext != null) {
        segment = "[$segment](${ext.url})";
      } else if (footnoteRef != null) {
        segment = "[^${footnoteRef.label}]";
      } else {
        if (attrs.contains(codeAttribution)) {
          segment = "`$segment`";
        }
        if (attrs.contains(boldAttribution)) {
          segment = "**$segment**";
        }
        if (attrs.contains(italicsAttribution)) {
          segment = "*$segment*";
        }
        if (attrs.contains(strikethroughAttribution)) {
          segment = "~~$segment~~";
        }
        if (highlight != null) {
          segment = "==${highlight.color.emoji}$segment==";
        }
        if (attrs.contains(obsidianCommentAttribution)) {
          if (!segment.startsWith("%%") || !segment.endsWith("%%") || segment.length < 4) {
            segment = "%%$segment%%";
          }
        }
      }
      buf.write(segment);
      i = j;
    }
    return buf.toString();
  }
}

/// Computes all backlinks pointing to [targetNote] across [allNotes].
List<ObsidianBacklink> computeBacklinksForNote(ObsidianNote targetNote, List<ObsidianNote> allNotes) {
  final targetLower = targetNote.title.trim().toLowerCase();
  final backlinks = <ObsidianBacklink>[];
  for (final note in allNotes) {
    if (note.id == targetNote.id) {
      continue;
    }
    final outgoing = note.extractOutgoingLinkTargets();
    if (!outgoing.contains(targetLower)) {
      continue;
    }
    var excerpt = "Links to [[${targetNote.title}]]";
    for (var i = 0; i < note.document.nodeCount; i++) {
      final node = note.document.getNodeAt(i);
      if (node is! TextNode) {
        continue;
      }
      final plain = node.text.toPlainText();
      if (!plain.toLowerCase().contains(targetLower)) {
        continue;
      }
      excerpt = plain.length > 110 ? "${plain.substring(0, 107)}..." : plain;
      break;
    }
    backlinks.add(
      ObsidianBacklink(
        sourceNoteId: note.id,
        sourceTitle: note.title,
        sourceFolder: note.folder,
        excerpt: excerpt,
      ),
    );
  }
  return backlinks;
}
