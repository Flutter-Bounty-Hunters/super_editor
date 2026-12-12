import "package:bear/infrastructure/editor/bear_find_bar.dart";
import "package:bear/infrastructure/editor/document/bear_attributions.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Underlay layer painting Bear's rounded inline pills behind:
/// - `==highlight==` (`#FAF1A0`, 4px radius)
/// - `` `inline code` `` (`#F3F5F7`, 4px radius, subtle border)
/// - `#tag` (`#E4E5E6`, 12px radius)
class BearInlinePillUnderlayBuilder implements SuperEditorLayerBuilder {
  const BearInlinePillUnderlayBuilder({
    required this.theme,
    this.hiddenNodeIds = const {},
  });

  final BearThemeData theme;
  final Set<String> hiddenNodeIds;

  @override
  ContentLayerWidget build(
    BuildContext context,
    SuperEditorContext editContext,
  ) {
    return _BearInlinePillUnderlay(
      document: editContext.document,
      layout: editContext.documentLayout,
      theme: theme,
      hiddenNodeIds: hiddenNodeIds,
    );
  }
}

class _BearInlinePillUnderlay extends ContentLayerStatefulWidget<List<_BearPillRect>> {
  const _BearInlinePillUnderlay({
    required this.document,
    required this.layout,
    required this.theme,
    required this.hiddenNodeIds,
  });

  final Document document;
  final DocumentLayout layout;
  final BearThemeData theme;
  final Set<String> hiddenNodeIds;

  @override
  ContentLayerState<_BearInlinePillUnderlay, List<_BearPillRect>> createState() =>
      _BearInlinePillUnderlayState();
}

class _BearInlinePillUnderlayState
    extends ContentLayerState<_BearInlinePillUnderlay, List<_BearPillRect>> {
  @override
  void initState() {
    super.initState();
    widget.document.addListener(_onDocumentChange);
  }

  @override
  void didUpdateWidget(_BearInlinePillUnderlay oldWidget) {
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
  List<_BearPillRect>? computeLayoutData(Element? contentElement, RenderObject? contentLayout) {
    final rects = <_BearPillRect>[];

    for (final node in widget.document) {
      if (node is! TextNode || node.text.isEmpty || widget.hiddenNodeIds.contains(node.id)) {
        continue;
      }
      // Don't paint inline-code pills inside fenced code blocks.
      final isCodeBlock = node is ParagraphNode &&
          node.getMetadataValue(NodeMetadata.blockType) == codeAttribution;

      final spans = node.text.getAttributionSpansInRange(
        attributionFilter: (a) =>
            a == bearHighlightAttribution ||
            a == bearTagAttribution ||
            (!isCodeBlock && a == codeAttribution),
        range: SpanRange(0, node.text.length - 1),
      );

      for (final span in spans) {
        final kind = switch (span.attribution) {
          final a when a == bearHighlightAttribution => _BearPillKind.highlight,
          final a when a == bearTagAttribution => _BearPillKind.tag,
          _ => _BearPillKind.inlineCode,
        };
        final lineRects = _computeLineRectsForSpan(node.id, span.start, span.end);
        for (final rect in lineRects) {
          rects.add(_BearPillRect(kind: kind, rect: rect));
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

    // Fast path: single-line span.
    if (firstRect != null && lastRect != null && (firstRect.top - lastRect.top).abs() < 4.0) {
      final full = widget.layout.getRectForSelection(startPos, endPos);
      if (full != null && !full.isEmpty) {
        return [full];
      }
      return const [];
    }

    // Multi-line wrapped span: emit one snug pill rect per visual line segment.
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
  Widget doBuild(BuildContext context, List<_BearPillRect>? layoutData) {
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

  Widget _buildPill(_BearPillRect item, BearThemeData theme) {
    final (Rect paddedRect, Color bg, Border? border, double radius) = switch (item.kind) {
      _BearPillKind.highlight => (
          Rect.fromLTRB(
            item.rect.left - 2,
            item.rect.top + 1,
            item.rect.right + 2,
            item.rect.bottom - 1,
          ),
          theme.highlightBackground,
          null,
          4.0,
        ),
      _BearPillKind.tag => (
          Rect.fromLTRB(
            item.rect.left - 5,
            item.rect.top,
            item.rect.right + 5,
            item.rect.bottom,
          ),
          theme.inlineTagPillBackground,
          null,
          BearThemeData.tagPillRadius,
        ),
      _BearPillKind.inlineCode => (
          Rect.fromLTRB(
            item.rect.left - 3,
            item.rect.top + 1,
            item.rect.right + 3,
            item.rect.bottom - 1,
          ),
          theme.codeBlockBackground,
          Border.all(color: theme.cardBorder, width: 0.75),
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

enum _BearPillKind { highlight, tag, inlineCode }

class _BearPillRect {
  const _BearPillRect({required this.kind, required this.rect});
  final _BearPillKind kind;
  final Rect rect;
}

/// Underlay layer painting Bear's Find & Replace match highlights (`13_find_and_replace_bar.jpg`):
/// active match in yellow (`#FFEE58`) and all other matches in soft blue (`#D2E3FC`).
class BearFindHighlightUnderlayBuilder implements SuperEditorLayerBuilder {
  const BearFindHighlightUnderlayBuilder({
    required this.theme,
    required this.matches,
    required this.activeMatchIndex,
    this.hiddenNodeIds = const {},
  });

  final BearThemeData theme;
  final List<BearFindMatch> matches;
  final int activeMatchIndex;
  final Set<String> hiddenNodeIds;

  @override
  ContentLayerWidget build(
    BuildContext context,
    SuperEditorContext editContext,
  ) {
    return _BearFindHighlightUnderlay(
      document: editContext.document,
      layout: editContext.documentLayout,
      theme: theme,
      matches: matches,
      activeMatchIndex: activeMatchIndex,
      hiddenNodeIds: hiddenNodeIds,
    );
  }
}

class _BearFindHighlightUnderlay extends ContentLayerStatefulWidget<List<_FindMatchRect>> {
  const _BearFindHighlightUnderlay({
    required this.document,
    required this.layout,
    required this.theme,
    required this.matches,
    required this.activeMatchIndex,
    required this.hiddenNodeIds,
  });

  final Document document;
  final DocumentLayout layout;
  final BearThemeData theme;
  final List<BearFindMatch> matches;
  final int activeMatchIndex;
  final Set<String> hiddenNodeIds;

  @override
  ContentLayerState<_BearFindHighlightUnderlay, List<_FindMatchRect>> createState() =>
      _BearFindHighlightUnderlayState();
}

class _BearFindHighlightUnderlayState
    extends ContentLayerState<_BearFindHighlightUnderlay, List<_FindMatchRect>> {
  @override
  void initState() {
    super.initState();
    widget.document.addListener(_onDocumentChange);
  }

  @override
  void didUpdateWidget(_BearFindHighlightUnderlay oldWidget) {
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
  List<_FindMatchRect>? computeLayoutData(Element? contentElement, RenderObject? contentLayout) {
    if (widget.matches.isEmpty) {
      return const [];
    }

    final rects = <_FindMatchRect>[];
    for (var i = 0; i < widget.matches.length; i++) {
      final match = widget.matches[i];
      if (widget.hiddenNodeIds.contains(match.nodeId)) {
        continue;
      }
      final node = widget.document.getNodeById(match.nodeId);
      if (node is! TextNode || match.start < 0 || match.end > node.text.length) {
        continue;
      }
      final rect = widget.layout.getRectForSelection(
        DocumentPosition(nodeId: match.nodeId, nodePosition: TextNodePosition(offset: match.start)),
        DocumentPosition(nodeId: match.nodeId, nodePosition: TextNodePosition(offset: match.end)),
      );
      if (rect == null || rect.isEmpty) {
        continue;
      }
      rects.add(_FindMatchRect(rect: rect, isActive: i == widget.activeMatchIndex));
    }
    return rects;
  }

  @override
  Widget doBuild(BuildContext context, List<_FindMatchRect>? layoutData) {
    if (layoutData == null || layoutData.isEmpty) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final item in layoutData)
            Positioned.fromRect(
              rect: Rect.fromLTRB(
                item.rect.left - 1.5,
                item.rect.top + 0.5,
                item.rect.right + 1.5,
                item.rect.bottom - 0.5,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: item.isActive
                      ? widget.theme.findActiveMatchBackground
                      : widget.theme.findInactiveMatchBackground,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FindMatchRect {
  const _FindMatchRect({required this.rect, required this.isActive});
  final Rect rect;
  final bool isActive;
}

typedef BearInlineLinkPencilHit = ({
  String nodeId,
  int start,
  int end,
  Rect endRect,
});

/// Overlay layer painting Bear's subtle trailing red edit pencil `✎` next to inline links (`S01`, `S16`, `S19`).
class BearLinkPencilOverlayBuilder implements SuperEditorLayerBuilder {
  const BearLinkPencilOverlayBuilder({
    required this.theme,
    this.hiddenNodeIds = const {},
    this.onTapLinkPencil,
  });

  final BearThemeData theme;
  final Set<String> hiddenNodeIds;
  final void Function(String nodeId, int start, int end)? onTapLinkPencil;

  @override
  ContentLayerStatefulWidget<List<BearInlineLinkPencilHit>> build(
    BuildContext context,
    SuperEditorContext editContext,
  ) {
    return _BearLinkPencilOverlay(
      document: editContext.document,
      layout: editContext.documentLayout,
      theme: theme,
      hiddenNodeIds: hiddenNodeIds,
      onTapLinkPencil: onTapLinkPencil,
    );
  }
}

class _BearLinkPencilOverlay extends ContentLayerStatefulWidget<List<BearInlineLinkPencilHit>> {
  const _BearLinkPencilOverlay({
    required this.document,
    required this.layout,
    required this.theme,
    required this.hiddenNodeIds,
    this.onTapLinkPencil,
  });

  final Document document;
  final DocumentLayout layout;
  final BearThemeData theme;
  final Set<String> hiddenNodeIds;
  final void Function(String nodeId, int start, int end)? onTapLinkPencil;

  @override
  ContentLayerState<_BearLinkPencilOverlay, List<BearInlineLinkPencilHit>> createState() =>
      _BearLinkPencilOverlayState();
}

class _BearLinkPencilOverlayState extends ContentLayerState<_BearLinkPencilOverlay, List<BearInlineLinkPencilHit>> {
  @override
  void initState() {
    super.initState();
    widget.document.addListener(_onDocumentChange);
  }

  @override
  void didUpdateWidget(_BearLinkPencilOverlay oldWidget) {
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
  List<BearInlineLinkPencilHit>? computeLayoutData(Element? contentElement, RenderObject? contentLayout) {
    final hits = <BearInlineLinkPencilHit>[];
    for (final node in widget.document) {
      if (node is! TextNode || node.text.isEmpty || widget.hiddenNodeIds.contains(node.id)) {
        continue;
      }
      final spans = node.text.getAttributionSpansInRange(
        attributionFilter: (a) => a is LinkAttribution,
        range: SpanRange(0, node.text.length - 1),
      );
      for (final span in spans) {
        final endOffset = span.end + 1;
        final endRect = widget.layout.getRectForPosition(
          DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: endOffset)),
        );
        if (endRect == null) {
          continue;
        }
        // Skip the floating overlay pencil when non-whitespace text immediately follows
        // on the same visual line, so the icon never overlaps adjacent prose.
        if (endOffset < node.text.length) {
          final nextRect = widget.layout.getRectForPosition(
            DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: endOffset + 1)),
          );
          if (nextRect != null && (nextRect.top - endRect.top).abs() < 4.0) {
            continue;
          }
        }
        hits.add((nodeId: node.id, start: span.start, end: span.end, endRect: endRect));
      }
    }
    return hits;
  }

  @override
  Widget doBuild(BuildContext context, List<BearInlineLinkPencilHit>? layoutData) {
    if (layoutData == null || layoutData.isEmpty) {
      return const SizedBox.shrink();
    }

    final onTap = widget.onTapLinkPencil;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final hit in layoutData)
          Positioned(
            left: hit.endRect.right + 4,
            top: hit.endRect.top + (hit.endRect.height - 16) / 2,
            child: onTap == null
                ? IgnorePointer(
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(
                        Icons.edit_outlined,
                        size: 11,
                        color: widget.theme.accent.withValues(alpha: 0.78),
                      ),
                    ),
                  )
                : MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      key: Key("bear_inline_link_edit_${hit.nodeId}_${hit.start}"),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(hit.nodeId, hit.start, hit.end),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.edit_outlined,
                          size: 11,
                          color: widget.theme.accent.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                  ),
          ),
      ],
    );
  }
}
