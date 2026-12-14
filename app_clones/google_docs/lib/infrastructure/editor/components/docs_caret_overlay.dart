import "package:flutter/foundation.dart";
import "package:flutter/scheduler.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Google Docs Web caret overlay builder.
///
/// Matches Google Docs desktop caret policies:
/// - Hides the blinking caret whenever a non-collapsed range selection is active
///   (`displayCaretWithExpandedSelection: false`).
/// - Sizes and vertically aligns the caret to the governing glyph's tight em-box
///   (`ascent + descent`), avoiding Flutter's `getOffsetForCaret` +
///   `getFullHeightForCaret` mismatch when inline font sizes (e.g., `18pt Georgia`)
///   differ from the paragraph's base block style (`11pt Arial`).
/// - Works uniformly across paragraphs, headings, checklists, code blocks, and
///   proxied list items via public [TextComposable] + [DocumentLayout] APIs.
class DocsCaretOverlayBuilder implements SuperEditorLayerBuilder {
  const DocsCaretOverlayBuilder({
    this.caretStyle = const CaretStyle(
      width: 1.5,
      color: Colors.black,
    ),
    this.platformOverride,
    this.displayOnAllPlatforms = false,
    this.displayCaretWithExpandedSelection = false,
    this.blinkTimingMode = BlinkTimingMode.timer,
  });

  final CaretStyle caretStyle;
  final TargetPlatform? platformOverride;
  final bool displayOnAllPlatforms;
  final bool displayCaretWithExpandedSelection;
  final BlinkTimingMode blinkTimingMode;

  @override
  ContentLayerWidget build(BuildContext context, SuperEditorContext editContext) {
    return _DocsCaretDocumentOverlay(
      composer: editContext.composer,
      documentLayoutResolver: () => editContext.documentLayout,
      caretStyle: caretStyle,
      platformOverride: platformOverride,
      displayOnAllPlatforms: displayOnAllPlatforms,
      displayCaretWithExpandedSelection: displayCaretWithExpandedSelection,
      blinkTimingMode: blinkTimingMode,
    );
  }
}

class _DocsCaretDocumentOverlay extends DocumentLayoutLayerStatefulWidget {
  const _DocsCaretDocumentOverlay({
    required this.composer,
    required this.documentLayoutResolver,
    required this.caretStyle,
    this.platformOverride,
    this.displayOnAllPlatforms = false,
    this.displayCaretWithExpandedSelection = false,
    this.blinkTimingMode = BlinkTimingMode.timer,
  });

  final DocumentComposer composer;
  final DocumentLayout Function() documentLayoutResolver;
  final CaretStyle caretStyle;
  final TargetPlatform? platformOverride;
  final bool displayOnAllPlatforms;
  final bool displayCaretWithExpandedSelection;
  final BlinkTimingMode blinkTimingMode;

  @override
  DocumentLayoutLayerState<_DocsCaretDocumentOverlay, Rect?> createState() => _DocsCaretDocumentOverlayState();
}

class _DocsCaretDocumentOverlayState extends DocumentLayoutLayerState<_DocsCaretDocumentOverlay, Rect?>
    with SingleTickerProviderStateMixin {
  late BlinkController _blinkController;

  @override
  void initState() {
    super.initState();
    _blinkController = _createBlinkController();
    widget.composer.selectionNotifier.addListener(_onSelectionChange);
    _startOrStopBlinking();
  }

  @override
  void didUpdateWidget(_DocsCaretDocumentOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.blinkTimingMode != oldWidget.blinkTimingMode) {
      _blinkController.dispose();
      _blinkController = _createBlinkController();
    }

    if (widget.composer != oldWidget.composer) {
      oldWidget.composer.selectionNotifier.removeListener(_onSelectionChange);
      widget.composer.selectionNotifier.addListener(_onSelectionChange);
      _startOrStopBlinking();
    }
  }

  @override
  void dispose() {
    widget.composer.selectionNotifier.removeListener(_onSelectionChange);
    _blinkController.dispose();
    super.dispose();
  }

  BlinkController _createBlinkController() {
    return switch (widget.blinkTimingMode) {
      BlinkTimingMode.ticker => BlinkController(tickerProvider: this),
      BlinkTimingMode.timer => BlinkController.withTimer(),
    };
  }

  bool get _shouldHideCaretForExpandedSelection =>
      !widget.displayCaretWithExpandedSelection && widget.composer.selection?.isCollapsed == false;

  void _onSelectionChange() {
    final documentSelection = widget.composer.selection;
    if (documentSelection == null) {
      _blinkController.stopBlinking();
    } else {
      _blinkController.jumpToOpaque();
      _startOrStopBlinking();
    }

    if (SchedulerBinding.instance.schedulerPhase != SchedulerPhase.persistentCallbacks) {
      setState(() {});
    }
  }

  void _startOrStopBlinking() {
    final platform = widget.platformOverride ?? defaultTargetPlatform;
    final isDesktop = switch (platform) {
      TargetPlatform.iOS => false,
      TargetPlatform.android => false,
      TargetPlatform.linux => true,
      TargetPlatform.macOS => true,
      TargetPlatform.windows => true,
      TargetPlatform.fuchsia => true,
    };

    final wantsToBlink = widget.composer.selection != null &&
        !_shouldHideCaretForExpandedSelection &&
        (widget.displayOnAllPlatforms || isDesktop);
    if (wantsToBlink == _blinkController.isBlinking) {
      return;
    }

    if (wantsToBlink) {
      _blinkController.startBlinking();
    } else {
      _blinkController.stopBlinking();
    }
  }

  @override
  Rect? computeLayoutDataWithDocumentLayout(
    BuildContext contentLayersContext,
    BuildContext documentContext,
    DocumentLayout documentLayout,
  ) {
    final documentSelection = widget.composer.selection;
    if (documentSelection == null || _shouldHideCaretForExpandedSelection) {
      return null;
    }

    final extent = documentSelection.extent;
    final component = documentLayout.getComponentByNodeId(extent.nodeId);
    if (component == null) {
      return null;
    }

    final fallbackEdge = documentLayout.getEdgeForPosition(extent);
    if (fallbackEdge == null) {
      return null;
    }

    Rect caretEdge = fallbackEdge;

    if (component is TextComposable && extent.nodePosition is TextNodePosition) {
      final textPos = extent.nodePosition as TextNodePosition;
      final plainText = (component as TextComposable).getAllText();
      if (plainText.isNotEmpty) {
        final glyphRect = _resolveGoverningGlyphRect(
          documentLayout: documentLayout,
          nodeId: extent.nodeId,
          plainText: plainText,
          offset: textPos.offset,
          fallbackCaretX: fallbackEdge.left,
        );
        if (glyphRect != null && glyphRect.height > 0) {
          caretEdge = Rect.fromLTWH(
            fallbackEdge.left,
            glyphRect.top,
            0,
            glyphRect.height,
          );
        }
      }
    }

    var caretRect = caretEdge.translate(-widget.caretStyle.width / 2, 0.0);

    final overlayBox = context.findRenderObject() as RenderBox?;
    if (overlayBox != null && overlayBox.hasSize && caretRect.left + widget.caretStyle.width >= overlayBox.size.width) {
      caretRect = Rect.fromLTWH(
        overlayBox.size.width - widget.caretStyle.width,
        caretRect.top,
        caretRect.width,
        caretRect.height,
      );
    }

    return caretRect;
  }

  Rect? _resolveGoverningGlyphRect({
    required DocumentLayout documentLayout,
    required String nodeId,
    required String plainText,
    required int offset,
    required double fallbackCaretX,
  }) {
    final textLength = plainText.length;

    Rect? rectForRange(int start, int end) {
      if (start < 0 || end <= start || end > textLength) {
        return null;
      }
      if (plainText.substring(start, end).contains("\n")) {
        return null;
      }
      final rect = documentLayout.getRectForSelection(
        DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: start)),
        DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: end)),
      );
      if (rect == null || rect.isEmpty || rect.height <= 0) {
        return null;
      }
      return rect;
    }

    int prevStartFor(int pos) {
      final prevEnd = pos.clamp(1, textLength);
      if (prevEnd >= 2 && _isLowSurrogate(plainText.codeUnitAt(prevEnd - 1))) {
        return prevEnd - 2;
      }
      return prevEnd - 1;
    }

    int nextEndFor(int pos) {
      final nextStart = pos.clamp(0, textLength - 1);
      if (nextStart + 1 < textLength && _isHighSurrogate(plainText.codeUnitAt(nextStart))) {
        return nextStart + 2;
      }
      return nextStart + 1;
    }

    if (offset <= 0) {
      return rectForRange(0, nextEndFor(0));
    }

    final prevEnd = offset.clamp(1, textLength);
    final prevRect = rectForRange(prevStartFor(prevEnd), prevEnd);

    if (offset >= textLength) {
      return prevRect;
    }

    final nextRect = rectForRange(offset, nextEndFor(offset));

    if (prevRect != null) {
      final sameLineAsPrev =
          (prevRect.right - fallbackCaretX).abs() <= 4.0 || (prevRect.left - fallbackCaretX).abs() <= 4.0;
      if (sameLineAsPrev || nextRect == null) {
        return prevRect;
      }
      return nextRect;
    }

    return nextRect;
  }

  bool _isHighSurrogate(int codeUnit) => codeUnit >= 0xD800 && codeUnit <= 0xDBFF;

  bool _isLowSurrogate(int codeUnit) => codeUnit >= 0xDC00 && codeUnit <= 0xDFFF;

  @override
  Widget doBuild(BuildContext context, Rect? caret) {
    final platform = widget.platformOverride ?? defaultTargetPlatform;
    if (!widget.displayOnAllPlatforms && (platform == TargetPlatform.android || platform == TargetPlatform.iOS)) {
      return const SizedBox.shrink();
    }

    if (_shouldHideCaretForExpandedSelection || caret == null) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: caret.top,
            left: caret.left,
            height: caret.height,
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _blinkController,
                builder: (context, child) {
                  return Container(
                    key: DocumentKeys.caret,
                    width: widget.caretStyle.width,
                    decoration: BoxDecoration(
                      color: widget.caretStyle.color.withValues(alpha: _blinkController.opacity),
                      borderRadius: widget.caretStyle.borderRadius,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
