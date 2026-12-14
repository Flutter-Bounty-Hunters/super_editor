import "package:example_docs/features/workspace/docs_models.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Paints Google Docs-style live Find & Replace highlights behind matching text spans.
///
/// Renders via [SuperEditor.documentUnderlayBuilders] so highlights appear cleanly
/// underneath text without mutating document attributions or undo history:
/// - All passive matches paint in soft green ([DocsThemeData.findMatchHighlight]).
/// - The active match paints in vivid green ([DocsThemeData.findActiveMatchHighlight]).
class DocsFindHighlightsUnderlayBuilder implements SuperEditorLayerBuilder {
  const DocsFindHighlightsUnderlayBuilder({
    required this.matches,
    required this.activeIndex,
    this.passiveColor = DocsThemeData.findMatchHighlight,
    this.activeColor = DocsThemeData.findActiveMatchHighlight,
  });

  final List<DocsFindMatch> matches;
  final int activeIndex;
  final Color passiveColor;
  final Color activeColor;

  @override
  ContentLayerWidget build(BuildContext context, SuperEditorContext editContext) {
    return _DocsFindHighlightsLayer(
      key: const Key("docs_find_highlights_underlay"),
      matches: matches,
      activeIndex: activeIndex,
      passiveColor: passiveColor,
      activeColor: activeColor,
    );
  }
}

class _DocsFindHighlightsLayer extends DocumentLayoutLayerStatelessWidget {
  const _DocsFindHighlightsLayer({
    super.key,
    required this.matches,
    required this.activeIndex,
    required this.passiveColor,
    required this.activeColor,
  });

  final List<DocsFindMatch> matches;
  final int activeIndex;
  final Color passiveColor;
  final Color activeColor;

  @override
  Widget buildWithDocumentLayout(BuildContext context, DocumentLayout documentLayout) {
    if (matches.isEmpty) {
      return const SizedBox.shrink();
    }

    final passiveRects = <Rect>[];
    final activeRects = <Rect>[];

    for (var i = 0; i < matches.length; i++) {
      final match = matches[i];
      final component = documentLayout.getComponentByNodeId(match.nodeId);
      if (component is! TextComposable) {
        continue;
      }

      final plainText = (component! as TextComposable).getAllText();
      if (plainText.isEmpty) {
        continue;
      }

      final start = match.start.clamp(0, plainText.length);
      final end = match.end.clamp(0, plainText.length);
      if (end <= start) {
        continue;
      }

      final rects = _computeLineRectsForMatch(
        documentLayout: documentLayout,
        nodeId: match.nodeId,
        start: start,
        end: end,
      );
      if (i == activeIndex) {
        activeRects.addAll(rects);
      } else {
        passiveRects.addAll(rects);
      }
    }

    if (passiveRects.isEmpty && activeRects.isEmpty) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: CustomPaint(
        painter: _DocsFindHighlightsPainter(
          passiveRects: passiveRects,
          activeRects: activeRects,
          passiveColor: passiveColor,
          activeColor: activeColor,
        ),
        size: Size.infinite,
      ),
    );
  }

  List<Rect> _computeLineRectsForMatch({
    required DocumentLayout documentLayout,
    required String nodeId,
    required int start,
    required int end,
  }) {
    final fullRect = documentLayout.getRectForSelection(
      DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: start)),
      DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: end)),
    );
    if (fullRect == null || fullRect.isEmpty) {
      return const <Rect>[];
    }

    // Fast path: single-line match (compare against first character box height).
    final firstCharRect = documentLayout.getRectForSelection(
      DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: start)),
      DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: start + 1)),
    );
    if (firstCharRect == null || firstCharRect.height <= 0 || fullRect.height <= firstCharRect.height * 1.55) {
      return <Rect>[fullRect];
    }

    // Multi-line wrapped match: group consecutive characters on the same visual line.
    final lineRects = <Rect>[];
    Rect? currentLine;
    for (var offset = start; offset < end; offset++) {
      final charRect = documentLayout.getRectForSelection(
        DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: offset)),
        DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: offset + 1)),
      );
      if (charRect == null || charRect.isEmpty) {
        continue;
      }
      if (currentLine == null) {
        currentLine = charRect;
      } else if ((charRect.top - currentLine.top).abs() <= 2.5) {
        currentLine = currentLine.expandToInclude(charRect);
      } else {
        lineRects.add(currentLine);
        currentLine = charRect;
      }
    }
    if (currentLine != null) {
      lineRects.add(currentLine);
    }
    return lineRects;
  }
}

class _DocsFindHighlightsPainter extends CustomPainter {
  static bool _rectListsEqual(List<Rect> a, List<Rect> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }

  const _DocsFindHighlightsPainter({
    required this.passiveRects,
    required this.activeRects,
    required this.passiveColor,
    required this.activeColor,
  });

  final List<Rect> passiveRects;
  final List<Rect> activeRects;
  final Color passiveColor;
  final Color activeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final passivePaint = Paint()..color = passiveColor;
    for (final rect in passiveRects) {
      final padded = Rect.fromLTRB(rect.left - 1.0, rect.top, rect.right + 1.0, rect.bottom);
      canvas.drawRRect(RRect.fromRectAndRadius(padded, const Radius.circular(2.0)), passivePaint);
    }

    final activePaint = Paint()..color = activeColor;
    for (final rect in activeRects) {
      final padded = Rect.fromLTRB(rect.left - 1.0, rect.top, rect.right + 1.0, rect.bottom);
      canvas.drawRRect(RRect.fromRectAndRadius(padded, const Radius.circular(2.0)), activePaint);
    }
  }

  @override
  bool shouldRepaint(_DocsFindHighlightsPainter oldDelegate) {
    return oldDelegate.passiveColor != passiveColor ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.passiveRects.length != passiveRects.length ||
        oldDelegate.activeRects.length != activeRects.length ||
        !_rectListsEqual(oldDelegate.passiveRects, passiveRects) ||
        !_rectListsEqual(oldDelegate.activeRects, activeRects);
  }
}
