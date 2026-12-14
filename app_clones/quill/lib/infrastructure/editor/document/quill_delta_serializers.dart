import "package:dart_quill_delta/dart_quill_delta.dart";
import "package:feather/infrastructure/editor/document/quill_attributions.dart";
import "package:feather/infrastructure/editor/document/quill_nodes.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:super_editor/super_editor.dart";

/// Serializes a [Document] into an authentic Quill v2 [Delta].
Delta documentToQuillDelta(Document document) {
  final delta = Delta();
  for (var i = 0; i < document.nodeCount; i++) {
    final node = document.getNodeAt(i);
    if (node == null) {
      continue;
    }

    if (node is QuillCodeBlockLineNode) {
      _appendAttributedText(delta, node.text);
      delta.insert("\n", _blockAttrs(node, {"code-block": node.language}));
    } else if (node is ParagraphNode) {
      _appendAttributedText(delta, node.text);
      final attrs = <String, dynamic>{};
      final blockType = node.getMetadataValue("blockType");
      if (blockType == header1Attribution) {
        attrs["header"] = 1;
      } else if (blockType == header2Attribution) {
        attrs["header"] = 2;
      } else if (blockType == header3Attribution) {
        attrs["header"] = 3;
      } else if (blockType == header4Attribution) {
        attrs["header"] = 4;
      } else if (blockType == header5Attribution) {
        attrs["header"] = 5;
      } else if (blockType == header6Attribution) {
        attrs["header"] = 6;
      } else if (blockType == blockquoteAttribution) {
        attrs["blockquote"] = true;
      }
      final merged = _blockAttrs(node, attrs);
      delta.insert("\n", merged.isEmpty ? null : merged);
    } else if (node is ListItemNode) {
      _appendAttributedText(delta, node.text);
      final attrs = <String, dynamic>{
        "list": node.type == ListItemType.ordered ? "ordered" : "bullet",
      };
      if (node.indent > 0) {
        attrs["indent"] = node.indent;
      }
      delta.insert("\n", _blockAttrs(node, attrs));
    } else if (node is TaskNode) {
      _appendAttributedText(delta, node.text);
      final attrs = <String, dynamic>{
        "list": node.isComplete ? "checked" : "unchecked",
      };
      if (node.indent > 0) {
        attrs["indent"] = node.indent;
      }
      delta.insert("\n", _blockAttrs(node, attrs));
    } else if (node is ImageNode) {
      delta.insert({"image": node.imageUrl});
      final merged = _blockAttrs(node, const {});
      delta.insert("\n", merged.isEmpty ? null : merged);
    } else if (node is QuillVideoNode) {
      delta.insert({"video": node.videoUrl});
      final merged = _blockAttrs(node, const {});
      delta.insert("\n", merged.isEmpty ? null : merged);
    } else if (node is QuillTableNode) {
      for (var r = 0; r < node.rows.length; r++) {
        final rowId = "row-${r + 1}";
        for (final cell in node.rows[r]) {
          _appendAttributedText(delta, cell.text);
          delta.insert("\n", {"table": rowId});
        }
      }
    }
  }
  return delta;
}

Map<String, dynamic> _blockAttrs(DocumentNode node, Map<String, dynamic> base) {
  final result = Map<String, dynamic>.from(base);
  final align = node.getMetadataValue(QuillMetadataKeys.textAlign);
  if (align is String && align.isNotEmpty && align != "left") {
    result["align"] = align;
  }
  final direction = node.getMetadataValue(QuillMetadataKeys.direction);
  if (direction == "rtl") {
    result["direction"] = "rtl";
  }
  final indent = node.getMetadataValue(QuillMetadataKeys.indent);
  if (!result.containsKey("indent") && indent is int && indent > 0) {
    result["indent"] = indent;
  }
  return result;
}

void _appendAttributedText(Delta delta, AttributedText text) {
  if (text.isEmpty) {
    return;
  }
  final spans = text.getAttributionSpansInRange(
    attributionFilter: (_) => true,
    range: SpanRange(0, text.length - 1),
  );
  // Collect all boundary offsets so each contiguous run emits exact Quill inline attributes.
  final boundaries = <int>{0, text.length};
  for (final span in spans) {
    boundaries
      ..add(span.start.clamp(0, text.length))
      ..add((span.end + 1).clamp(0, text.length));
  }
  final sorted = boundaries.toList()..sort();
  final raw = text.toPlainText();
  for (var i = 0; i < sorted.length - 1; i++) {
    final start = sorted[i];
    final end = sorted[i + 1];
    if (start >= end) {
      continue;
    }
    final attributions = text.getAllAttributionsAt(start);
    final formulaAttr = attributions.whereType<QuillFormulaAttribution>().firstOrNull;
    if (formulaAttr != null) {
      delta.insert({"formula": formulaAttr.expression});
      continue;
    }
    final attrs = <String, dynamic>{};
    for (final attr in attributions) {
      if (attr == boldAttribution) {
        attrs["bold"] = true;
      } else if (attr == italicsAttribution) {
        attrs["italic"] = true;
      } else if (attr == underlineAttribution) {
        attrs["underline"] = true;
      } else if (attr == strikethroughAttribution) {
        attrs["strike"] = true;
      } else if (attr == codeAttribution) {
        attrs["code"] = true;
      } else if (attr == subscriptAttribution) {
        attrs["script"] = "sub";
      } else if (attr == superscriptAttribution) {
        attrs["script"] = "super";
      } else if (attr is QuillFontAttribution) {
        attrs["font"] = attr.font;
      } else if (attr is QuillSizeAttribution) {
        attrs["size"] = attr.size;
      } else if (attr is ColorAttribution) {
        attrs["color"] = QuillColors.toHex(attr.color);
      } else if (attr is BackgroundColorAttribution) {
        attrs["background"] = QuillColors.toHex(attr.color);
      } else if (attr is LinkAttribution) {
        attrs["link"] = attr.plainTextUri;
      }
    }
    delta.insert(raw.substring(start, end), attrs.isEmpty ? null : attrs);
  }
}

/// Parses a Quill v2 [Delta] back into a [MutableDocument].
MutableDocument quillDeltaToDocument(Delta delta) {
  final nodes = <DocumentNode>[];
  var currentText = AttributedText();
  Object? pendingEmbed;
  final pendingTableRows = <String, List<QuillTableCell>>{};

  void flushTableIfAny() {
    if (pendingTableRows.isEmpty) {
      return;
    }
    nodes.add(
      QuillTableNode(
        id: Editor.createNodeId(),
        rows: pendingTableRows.values.toList(),
      ),
    );
    pendingTableRows.clear();
  }

  void commitLine(Map<String, dynamic>? attrs) {
    final tableRow = attrs?["table"];
    if (tableRow is String) {
      pendingTableRows.putIfAbsent(tableRow, () => <QuillTableCell>[]).add(
            QuillTableCell(
              id: Editor.createNodeId(),
              text: currentText,
            ),
          );
      currentText = AttributedText();
      pendingEmbed = null;
      return;
    }
    flushTableIfAny();

    final meta = <String, dynamic>{};
    if (attrs?["align"] is String) {
      meta[QuillMetadataKeys.textAlign] = attrs!["align"];
    }
    if (attrs?["direction"] == "rtl") {
      meta[QuillMetadataKeys.direction] = "rtl";
    }
    final indent = attrs?["indent"] is int ? attrs!["indent"] as int : 0;

    if (pendingEmbed is Map) {
      final map = pendingEmbed! as Map;
      if (map["image"] is String) {
        nodes.add(
          ImageNode(
            id: Editor.createNodeId(),
            imageUrl: map["image"] as String,
            metadata: meta,
          ),
        );
      } else if (map["video"] is String) {
        nodes.add(
          QuillVideoNode(
            id: Editor.createNodeId(),
            videoUrl: map["video"] as String,
            metadata: meta,
          ),
        );
      }
      pendingEmbed = null;
      currentText = AttributedText();
      return;
    }

    if (attrs?["code-block"] != null) {
      final lang = attrs!["code-block"] is String ? attrs["code-block"] as String : "plain";
      nodes.add(
        QuillCodeBlockLineNode(
          id: Editor.createNodeId(),
          text: currentText,
          language: lang,
          metadata: meta,
        ),
      );
    } else if (attrs?["list"] == "ordered" || attrs?["list"] == "bullet") {
      nodes.add(
        ListItemNode(
          id: Editor.createNodeId(),
          itemType: attrs!["list"] == "ordered" ? ListItemType.ordered : ListItemType.unordered,
          text: currentText,
          indent: indent,
          metadata: meta,
        ),
      );
    } else if (attrs?["list"] == "checked" || attrs?["list"] == "unchecked") {
      nodes.add(
        TaskNode(
          id: Editor.createNodeId(),
          text: currentText,
          isComplete: attrs!["list"] == "checked",
          indent: indent,
          metadata: meta,
        ),
      );
    } else {
      final header = attrs?["header"];
      if (header == 1) {
        meta["blockType"] = header1Attribution;
      } else if (header == 2) {
        meta["blockType"] = header2Attribution;
      } else if (header == 3) {
        meta["blockType"] = header3Attribution;
      } else if (header == 4) {
        meta["blockType"] = header4Attribution;
      } else if (header == 5) {
        meta["blockType"] = header5Attribution;
      } else if (header == 6) {
        meta["blockType"] = header6Attribution;
      } else if (attrs?["blockquote"] == true) {
        meta["blockType"] = blockquoteAttribution;
      } else {
        meta["blockType"] = paragraphAttribution;
      }
      if (indent > 0) {
        meta[QuillMetadataKeys.indent] = indent;
      }
      nodes.add(
        ParagraphNode(
          id: Editor.createNodeId(),
          text: currentText,
          metadata: meta,
        ),
      );
    }
    currentText = AttributedText();
  }

  for (final op in delta.toList()) {
    if (!op.isInsert) {
      continue;
    }
    final data = op.data;
    final attrs = op.attributes;
    if (data is Map) {
      if (data["formula"] is String) {
        final expr = data["formula"] as String;
        final span = AttributedText(
          expr,
          AttributedSpans(
            attributions: [
              SpanMarker(
                attribution: QuillFormulaAttribution(expr),
                offset: 0,
                markerType: SpanMarkerType.start,
              ),
              SpanMarker(
                attribution: QuillFormulaAttribution(expr),
                offset: expr.length - 1,
                markerType: SpanMarkerType.end,
              ),
            ],
          ),
        );
        currentText = currentText.copyAndAppend(span);
      } else if (data["image"] is String || data["video"] is String) {
        pendingEmbed = data;
      }
      continue;
    }

    if (data is String) {
      final parts = data.split("\n");
      for (var i = 0; i < parts.length; i++) {
        final segment = parts[i];
        if (segment.isNotEmpty) {
          final run = _attributedRun(segment, attrs);
          currentText = currentText.copyAndAppend(run);
        }
        if (i < parts.length - 1) {
          commitLine(attrs);
        }
      }
    }
  }

  flushTableIfAny();
  if (currentText.isNotEmpty || nodes.isEmpty) {
    nodes.add(
      ParagraphNode(
        id: Editor.createNodeId(),
        text: currentText,
      ),
    );
  }
  return MutableDocument(nodes: nodes);
}

AttributedText _attributedRun(String segment, Map<String, dynamic>? attrs) {
  if (attrs == null || attrs.isEmpty || segment.isEmpty) {
    return AttributedText(segment);
  }
  final attributions = <Attribution>{};
  if (attrs["bold"] == true) {
    attributions.add(boldAttribution);
  }
  if (attrs["italic"] == true) {
    attributions.add(italicsAttribution);
  }
  if (attrs["underline"] == true) {
    attributions.add(underlineAttribution);
  }
  if (attrs["strike"] == true) {
    attributions.add(strikethroughAttribution);
  }
  if (attrs["code"] == true) {
    attributions.add(codeAttribution);
  }
  if (attrs["script"] == "sub") {
    attributions.add(subscriptAttribution);
  } else if (attrs["script"] == "super") {
    attributions.add(superscriptAttribution);
  }
  if (attrs["font"] is String) {
    attributions.add(QuillFontAttribution(attrs["font"] as String));
  }
  if (attrs["size"] is String) {
    attributions.add(QuillSizeAttribution(attrs["size"] as String));
  }
  if (attrs["color"] is String) {
    final c = QuillColors.tryParseHex(attrs["color"] as String);
    if (c != null) {
      attributions.add(ColorAttribution(c));
    }
  }
  if (attrs["background"] is String) {
    final c = QuillColors.tryParseHex(attrs["background"] as String);
    if (c != null) {
      attributions.add(BackgroundColorAttribution(c));
    }
  }
  if (attrs["link"] is String) {
    attributions.add(LinkAttribution.fromUri(Uri.tryParse(attrs["link"] as String) ?? Uri()));
  }

  final markers = <SpanMarker>[];
  for (final a in attributions) {
    markers
      ..add(SpanMarker(attribution: a, offset: 0, markerType: SpanMarkerType.start))
      ..add(SpanMarker(attribution: a, offset: segment.length - 1, markerType: SpanMarkerType.end));
  }
  return AttributedText(segment, AttributedSpans(attributions: markers));
}
