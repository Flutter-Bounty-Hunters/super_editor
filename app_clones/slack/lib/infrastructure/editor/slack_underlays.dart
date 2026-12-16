import "package:flutter/foundation.dart";
import "package:material_ui/material_ui.dart";
import "package:slack/infrastructure/editor/document/slack_attributions.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";
import "package:super_editor/super_editor.dart";

/// Underlay layer painting Slack's rounded inline pills inside the `SuperEditor` composer:
/// - `` `inline code` `` (`#F6F6F6` fill, `1 px` `#DADADA` border, `3 px` radius — `S05`, `S06`)
/// - `@mention` / `#channel` pills (`#E5F7FD` or `#FFFAE0` self/broadcast fill, `3 px` radius — `S01`, `S06`, `S14`)
class SlackComposerInlinePillUnderlayBuilder implements SuperEditorLayerBuilder {
  const SlackComposerInlinePillUnderlayBuilder({
    required this.palette,
    this.isMarkupMode = false,
  });

  final SlackPalette palette;
  final bool isMarkupMode;

  @override
  ContentLayerWidget build(
    BuildContext context,
    SuperEditorContext editContext,
  ) {
    return _SlackComposerInlinePillUnderlay(
      document: editContext.document,
      layout: editContext.documentLayout,
      palette: palette,
      isMarkupMode: isMarkupMode,
    );
  }
}

class _SlackComposerInlinePillUnderlay extends ContentLayerStatefulWidget<List<_SlackPillRect>> {
  const _SlackComposerInlinePillUnderlay({
    required this.document,
    required this.layout,
    required this.palette,
    required this.isMarkupMode,
  });

  final Document document;
  final DocumentLayout layout;
  final SlackPalette palette;
  final bool isMarkupMode;

  @override
  ContentLayerState<_SlackComposerInlinePillUnderlay, List<_SlackPillRect>> createState() =>
      _SlackComposerInlinePillUnderlayState();
}

class _SlackComposerInlinePillUnderlayState
    extends ContentLayerState<_SlackComposerInlinePillUnderlay, List<_SlackPillRect>> {
  @override
  void initState() {
    super.initState();
    widget.document.addListener(_onDocumentChange);
  }

  @override
  void didUpdateWidget(_SlackComposerInlinePillUnderlay oldWidget) {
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
  List<_SlackPillRect>? computeLayoutData(Element? contentElement, RenderObject? contentLayout) {
    if (widget.isMarkupMode) {
      return const [];
    }

    final rects = <_SlackPillRect>[];

    for (final node in widget.document) {
      if (node is! TextNode || node.text.isEmpty) {
        continue;
      }
      final isCodeBlock = node is ParagraphNode &&
          node.getMetadataValue(NodeMetadata.blockType) == codeAttribution;
      if (isCodeBlock) {
        continue;
      }

      final spans = node.text.getAttributionSpansInRange(
        attributionFilter: (a) =>
            a == codeAttribution || a is SlackMentionAttribution || a is SlackChannelAttribution,
        range: SpanRange(0, node.text.length - 1),
      );

      for (final span in spans) {
        final kind = switch (span.attribution) {
          final a when a == codeAttribution => _SlackPillKind.inlineCode,
          final SlackMentionAttribution m when m.isSelf || m.isBroadcast =>
            _SlackPillKind.selfMention,
          _ => _SlackPillKind.mentionOrChannel,
        };
        final lineRects = _computeLineRectsForSpan(node.id, span.start, span.end);
        for (final rect in lineRects) {
          rects.add(_SlackPillRect(kind: kind, rect: rect));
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
    }

    // Multi-line span: split by line top coordinate.
    final lineRects = <Rect>[];
    var lineStart = start;
    var currentLineTop = firstRect?.top;
    for (var offset = start + 1; offset <= end; offset++) {
      final rect = widget.layout.getRectForPosition(
        DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: offset)),
      );
      if (rect != null && currentLineTop != null && (rect.top - currentLineTop).abs() >= 4.0) {
        final segment = widget.layout.getRectForSelection(
          DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: lineStart)),
          DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: offset)),
        );
        if (segment != null && !segment.isEmpty) {
          lineRects.add(segment);
        }
        lineStart = offset;
        currentLineTop = rect.top;
      }
    }
    final tail = widget.layout.getRectForSelection(
      DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: lineStart)),
      endPos,
    );
    if (tail != null && !tail.isEmpty) {
      lineRects.add(tail);
    }
    return lineRects;
  }

  @override
  Widget doBuild(BuildContext context, List<_SlackPillRect>? layoutData) {
    if (layoutData == null || layoutData.isEmpty) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: CustomPaint(
        painter: _SlackPillPainter(rects: layoutData, palette: widget.palette),
      ),
    );
  }
}

enum _SlackPillKind {
  inlineCode,
  mentionOrChannel,
  selfMention,
}

class _SlackPillRect {
  const _SlackPillRect({required this.kind, required this.rect});

  final _SlackPillKind kind;
  final Rect rect;
}

class _SlackPillPainter extends CustomPainter {
  const _SlackPillPainter({required this.rects, required this.palette});

  final List<_SlackPillRect> rects;
  final SlackPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    for (final item in rects) {
      switch (item.kind) {
        case _SlackPillKind.inlineCode:
          final padded = Rect.fromLTRB(
            item.rect.left - 1.8,
            item.rect.top + 1,
            item.rect.right + 1.8,
            item.rect.bottom - 1,
          );
          final rrect = RRect.fromRectAndRadius(
            padded,
            const Radius.circular(SlackLayout.inlineCodeRadius),
          );
          canvas
            ..drawRRect(rrect, Paint()..color = palette.inlineCodeBg)
            ..drawRRect(
              rrect,
              Paint()
                ..color = palette.inlineCodeBorder
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.0,
            );
        case _SlackPillKind.mentionOrChannel:
          final padded = Rect.fromLTRB(
            item.rect.left - 2.5,
            item.rect.top + 1,
            item.rect.right + 2.5,
            item.rect.bottom - 1,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(padded, const Radius.circular(3)),
            Paint()..color = palette.mentionChipBg,
          );
        case _SlackPillKind.selfMention:
          final padded = Rect.fromLTRB(
            item.rect.left - 2.5,
            item.rect.top + 1,
            item.rect.right + 2.5,
            item.rect.bottom - 1,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(padded, const Radius.circular(3)),
            Paint()..color = palette.selfMentionChipBg,
          );
      }
    }
  }

  @override
  bool shouldRepaint(_SlackPillPainter oldDelegate) =>
      oldDelegate.palette != palette || !listEquals(oldDelegate.rects, rects);
}
