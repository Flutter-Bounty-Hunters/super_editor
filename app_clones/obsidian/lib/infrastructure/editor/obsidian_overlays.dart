import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_callout_node.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";

/// Native `SuperEditor` underlay layer painting Obsidian's rounded inline pills behind:
/// - `` `inline code` `` (`--code-background`, `--code-radius: 4 px`, no border, `S14`)
/// - `#tag` (full-capsule `12 px` radius purple pill, `S01`/`S08`)
/// - `==highlight==` & v1.14 6-color highlights (`3.5 px` per-line rounded pills, `S12`)
class ObsidianInlinePillUnderlayBuilder implements SuperEditorLayerBuilder {
  const ObsidianInlinePillUnderlayBuilder({
    required this.theme,
    this.hiddenNodeIds = const {},
  });

  final ObsidianThemeData theme;
  final Set<String> hiddenNodeIds;

  @override
  ContentLayerWidget build(
    BuildContext context,
    SuperEditorContext editContext,
  ) {
    return _ObsidianInlinePillUnderlay(
      document: editContext.document,
      layout: editContext.documentLayout,
      theme: theme,
      hiddenNodeIds: hiddenNodeIds,
    );
  }
}

class _ObsidianInlinePillUnderlay extends ContentLayerStatefulWidget<List<_ObsidianPillRect>> {
  const _ObsidianInlinePillUnderlay({
    required this.document,
    required this.layout,
    required this.theme,
    required this.hiddenNodeIds,
  });

  final Document document;
  final DocumentLayout layout;
  final ObsidianThemeData theme;
  final Set<String> hiddenNodeIds;

  @override
  ContentLayerState<_ObsidianInlinePillUnderlay, List<_ObsidianPillRect>> createState() =>
      _ObsidianInlinePillUnderlayState();
}

class _ObsidianInlinePillUnderlayState
    extends ContentLayerState<_ObsidianInlinePillUnderlay, List<_ObsidianPillRect>> {
  @override
  void initState() {
    super.initState();
    widget.document.addListener(_onDocumentChange);
  }

  @override
  void didUpdateWidget(_ObsidianInlinePillUnderlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.document != oldWidget.document) {
      oldWidget.document.removeListener(_onDocumentChange);
      widget.document.addListener(_onDocumentChange);
    }
  }

  @override
  void dispose() {
    widget.document.removeListener(_onDocumentChange);
    super.dispose();
  }

  void _onDocumentChange(DocumentChangeLog changeLog) {
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  @override
  List<_ObsidianPillRect>? computeLayoutData(Element? contentElement, RenderObject? contentLayout) {
    final rects = <_ObsidianPillRect>[];

    for (final node in widget.document) {
      if (node is! TextNode ||
          node is ObsidianCalloutNode ||
          node.text.isEmpty ||
          widget.hiddenNodeIds.contains(node.id)) {
        continue;
      }
      final isCodeBlock =
          node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution;

      final spans = node.text.getAttributionSpansInRange(
        attributionFilter: (a) =>
            a is ObsidianHighlightAttribution ||
            a == obsidianTagAttribution ||
            (!isCodeBlock && a == codeAttribution),
        range: SpanRange(0, node.text.length - 1),
      );

      for (final span in spans) {
        final (kind, highlightColor) = switch (span.attribution) {
          ObsidianHighlightAttribution(:final color) => (_ObsidianPillKind.highlight, color),
          final a when a == obsidianTagAttribution => (_ObsidianPillKind.tag, null),
          _ => (_ObsidianPillKind.inlineCode, null),
        };
        final lineRects = _computeLineRectsForSpan(node.id, span.start, span.end);
        for (final rect in lineRects) {
          rects.add(_ObsidianPillRect(kind: kind, rect: rect, highlightColor: highlightColor));
        }
      }
    }

    return rects;
  }

  List<Rect> _computeLineRectsForSpan(String nodeId, int start, int end) {
    final startPos = DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: start));
    final endPos = DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: end + 1));
    final firstRect = widget.layout.getRectForPosition(startPos);
    final lastRect = widget.layout.getRectForPosition(
      DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: end)),
    );

    if (firstRect != null && lastRect != null && (firstRect.top - lastRect.top).abs() < 4.0) {
      final full = widget.layout.getRectForSelection(startPos, endPos);
      if (full != null && !full.isEmpty) {
        return [full];
      }
      return const [];
    }

    final result = <Rect>[];
    Rect? currentLine;
    for (var i = start; i <= end; i++) {
      final charRect = widget.layout.getRectForSelection(
        DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: i)),
        DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: i + 1)),
      );
      if (charRect == null || charRect.isEmpty) {
        continue;
      }
      if (currentLine == null) {
        currentLine = charRect;
      } else if ((charRect.top - currentLine.top).abs() < 4.0) {
        currentLine = currentLine.expandToInclude(charRect);
      } else {
        result.add(currentLine);
        currentLine = charRect;
      }
    }
    if (currentLine != null) {
      result.add(currentLine);
    }
    return result;
  }

  @override
  Widget doBuild(BuildContext context, List<_ObsidianPillRect>? layoutData) {
    if (layoutData == null || layoutData.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = widget.theme;
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final item in layoutData) _buildPill(item, theme),
        ],
      ),
    );
  }

  Widget _buildPill(_ObsidianPillRect item, ObsidianThemeData theme) {
    final (Rect paddedRect, Color bg, Border? border, double radius) = switch (item.kind) {
      _ObsidianPillKind.highlight => (
          Rect.fromLTRB(
            item.rect.left - 2,
            item.rect.top + 1,
            item.rect.right + 2,
            item.rect.bottom - 1,
          ),
          theme.highlightFill(item.highlightColor ?? ObsidianHighlightColor.defaultYellow),
          null,
          3.5,
        ),
      _ObsidianPillKind.tag => (
          Rect.fromLTRB(
            item.rect.left - 3.5,
            item.rect.top + 0.5,
            item.rect.right + 3.5,
            item.rect.bottom - 0.5,
          ),
          theme.tagPillBackground,
          null,
          12.0,
        ),
      _ObsidianPillKind.inlineCode => (
          Rect.fromLTRB(
            item.rect.left - 2.5,
            item.rect.top + 1,
            item.rect.right + 2.5,
            item.rect.bottom - 1,
          ),
          theme.codeSurface,
          null,
          4.0,
        ),
    };

    return Positioned.fromRect(
      rect: paddedRect,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          border: border,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

enum _ObsidianPillKind { highlight, tag, inlineCode }

class _ObsidianPillRect {
  const _ObsidianPillRect({
    required this.kind,
    required this.rect,
    this.highlightColor,
  });

  final _ObsidianPillKind kind;
  final Rect rect;
  final ObsidianHighlightColor? highlightColor;
}
