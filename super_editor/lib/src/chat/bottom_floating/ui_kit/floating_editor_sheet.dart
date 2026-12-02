import 'dart:math';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:super_editor/super_editor.dart';

/// A superellipse sheet which has a [banner] at the top and an [editorSheet] below that.
///
/// This widget paints a superellipse background around the [banner] and the [editorSheet], but
/// it then cuts out another superellipse around the [editorSheet]. The final effect is as if the
/// [banner] is popping up from behind the [editorSheet], but in such a way that the [editorSheet]
/// can be translucent, showing what's behind it.
class FloatingShadowSheet extends SlottedMultiChildRenderObjectWidget<ShadowSheetSlot, RenderBox> {
  const FloatingShadowSheet({
    super.key,
    this.banner,
    required this.editorSheet,
    this.style = const FloatingShadowSheetStyle(),
    this.editorSheetClipBehavior = Clip.hardEdge,
  });

  /// The banner that's displayed within the shadow sheet, just above the [editorSheet].
  final Widget? banner;

  /// A floating editor sheet that sits on top of this shadow sheet, aligned a the bottom.
  final Widget editorSheet;

  /// The visual style of this shadow sheet.
  final FloatingShadowSheetStyle style;

  /// How the [editorSheet] is clipped to the sheet's superellipse.
  ///
  /// Defaults to [Clip.hardEdge], which cuts off anything the [editorSheet] paints
  /// outside its own bounds.
  ///
  /// Use [Clip.none] for an [editorSheet] that intentionally paints outside its bounds,
  /// for example a glass effect with an outline just outside its shape. With [Clip.none],
  /// the [editorSheet] is responsible for keeping its own content inside the superellipse.
  ///
  /// This only affects the [editorSheet]. The [banner] is always clipped to the
  /// superellipse around the whole sheet.
  final Clip editorSheetClipBehavior;

  @override
  Iterable<ShadowSheetSlot> get slots => ShadowSheetSlot.values;

  @override
  Widget? childForSlot(ShadowSheetSlot slot) {
    switch (slot) {
      case ShadowSheetSlot.banner:
        return banner;
      case ShadowSheetSlot.editorSheet:
        return editorSheet;
    }
  }

  @override
  RenderShadowSheet createRenderObject(BuildContext context) {
    return RenderShadowSheet(style: style, editorSheetClipBehavior: editorSheetClipBehavior);
  }

  @override
  void updateRenderObject(BuildContext context, RenderShadowSheet renderObject) {
    renderObject.style = style;
    renderObject.editorSheetClipBehavior = editorSheetClipBehavior;
  }
}

class FloatingShadowSheetStyle {
  const FloatingShadowSheetStyle({
    this.background = Colors.grey,
    this.padding = const EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 8),
    this.borderRadius = const Radius.circular(28),
    this.shadow = const FloatingEditorShadow(),
  });

  final Color background;
  final EdgeInsets padding;
  final Radius borderRadius;
  final FloatingEditorShadow shadow;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FloatingShadowSheetStyle &&
          runtimeType == other.runtimeType &&
          background == other.background &&
          padding == other.padding &&
          borderRadius == other.borderRadius &&
          shadow == other.shadow;

  @override
  int get hashCode => background.hashCode ^ padding.hashCode ^ borderRadius.hashCode ^ shadow.hashCode;
}

/// Shadow configuration for a [BottomFloatingChatSheet].
///
/// This configuration is a custom selection of properties because with the way that
/// the bottom sheet is clipped, a shadow with any y-offset will look buggy. Therefore,
/// we can't allow for a typical `BoxShadow` or other shadow configuration. We can only
/// support a color and a blur amount.
class FloatingEditorShadow {
  const FloatingEditorShadow({
    this.color = const Color(0x33000000),
    this.blur = 12,
  });

  final Color color;
  final double blur;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FloatingEditorShadow && runtimeType == other.runtimeType && color == other.color && blur == other.blur;

  @override
  int get hashCode => color.hashCode ^ blur.hashCode;
}

enum ShadowSheetSlot {
  banner,
  editorSheet;
}

class RenderShadowSheet extends RenderBox with SlottedContainerRenderObjectMixin<ShadowSheetSlot, RenderBox> {
  RenderShadowSheet({
    required FloatingShadowSheetStyle style,
    Clip editorSheetClipBehavior = Clip.hardEdge,
  })  : _style = style,
        _editorSheetClipBehavior = editorSheetClipBehavior;

  Clip _editorSheetClipBehavior;
  set editorSheetClipBehavior(Clip value) {
    if (value == _editorSheetClipBehavior) {
      return;
    }

    _editorSheetClipBehavior = value;
    markNeedsPaint();
  }

  FloatingShadowSheetStyle _style;
  set style(FloatingShadowSheetStyle newStyle) {
    if (newStyle == _style) {
      return;
    }

    _style = newStyle;
    markNeedsLayout();
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final editorSheet = childForSlot(ShadowSheetSlot.editorSheet)!;
    final editorSheetSize = editorSheet.computeDryLayout(constraints);

    final banner = childForSlot(ShadowSheetSlot.banner);
    // We force the banner to be the same width as the editor sheet.
    final bannerContentWidth = editorSheetSize.width - _style.padding.horizontal;
    final bannerSize = banner?.computeDryLayout(
          constraints.copyWith(minWidth: bannerContentWidth, maxWidth: bannerContentWidth),
        ) ??
        Size.zero;
    final bannerAndPadding = banner != null
        ? Size(bannerSize.width + _style.padding.horizontal, bannerSize.height + _style.padding.vertical)
        : Size.zero;

    return Size(editorSheetSize.width, bannerAndPadding.height + editorSheetSize.height);
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    final banner = childForSlot(ShadowSheetSlot.banner);
    final bannerHeight = banner != null
        ? banner.getMaxIntrinsicHeight(width - _style.padding.horizontal) + _style.padding.vertical
        : 0.0;
    final result = bannerHeight + (childForSlot(ShadowSheetSlot.editorSheet)?.getMaxIntrinsicHeight(width) ?? 0.0);
    return result;
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    final banner = childForSlot(ShadowSheetSlot.banner);
    final bannerHeight = banner != null
        ? banner.getMinIntrinsicHeight(width - _style.padding.horizontal) + _style.padding.vertical
        : 0.0;
    final result = bannerHeight + (childForSlot(ShadowSheetSlot.editorSheet)?.getMinIntrinsicHeight(width) ?? 0.0);
    return result;
  }

  @override
  bool hitTestSelf(Offset position) => false;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final slot in ShadowSheetSlot.values) {
      final child = childForSlot(slot);
      if (child == null) {
        continue;
      }

      final childParentData = child.parentData as BoxParentData;
      final isHit = result.addWithPaintOffset(
        offset: childParentData.offset,
        position: position,
        hitTest: (BoxHitTestResult result, Offset transformed) {
          return child.hitTest(result, position: transformed);
        },
      );

      if (isHit) {
        return true; // stop if a child was hit
      }
    }

    return false;
  }

  @override
  void performLayout() {
    final editorSheet = childForSlot(ShadowSheetSlot.editorSheet)!;
    editorSheet.layout(constraints, parentUsesSize: true);
    var editorSheetSize = editorSheet.size;

    final banner = childForSlot(ShadowSheetSlot.banner);
    // We force the banner to be the same width as the editor sheet.
    final bannerContentWidth = editorSheetSize.width - _style.padding.horizontal;
    banner?.layout(
      constraints.copyWith(
        minWidth: bannerContentWidth,
        maxWidth: bannerContentWidth,
        // Even if our incoming constraints are tight, we don't want to apply
        // a strict height to our banner. We'll let the child content figure
        // out how to expand to the strict height.
        minHeight: 0,
      ),
      parentUsesSize: true,
    );
    final bannerSize = banner?.size ?? Size.zero;
    final bannerAndPaddingHeight = banner != null ? bannerSize.height + _style.padding.vertical : 0.0;

    // If the banner + editor ended up being taller than allowed, re-layout the
    // editor, forcing it to be shorter.
    if (bannerAndPaddingHeight + editorSheetSize.height > constraints.maxHeight) {
      editorSheet.layout(
        constraints.copyWith(
          maxHeight: constraints.maxHeight - bannerAndPaddingHeight,
          minHeight: max(constraints.minHeight - bannerAndPaddingHeight, 0),
        ),
        parentUsesSize: true,
      );
      editorSheetSize = editorSheet.size;
    }

    // Show the banner at the top, with the editor sheet below it.
    banner?.parentData = BoxParentData()..offset = Offset(_style.padding.left, _style.padding.top);
    editorSheet.parentData = BoxParentData()..offset = Offset(0, bannerAndPaddingHeight);

    // The editor sheet determines our width - we don't want to expand the editor
    // sheet to fit a wide banner width.
    size = Size(editorSheetSize.width, bannerAndPaddingHeight + editorSheetSize.height);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final banner = childForSlot(ShadowSheetSlot.banner);
    final editorSheet = childForSlot(ShadowSheetSlot.editorSheet)!;

    final editorSheetOffset = offset + (editorSheet.parentData as BoxParentData).offset;
    final editorSheetBoundary = Path()
      ..addRSuperellipse(
        RSuperellipse.fromLTRBR(
          editorSheetOffset.dx,
          editorSheetOffset.dy,
          editorSheetOffset.dx + size.width,
          editorSheetOffset.dy + editorSheet.size.height,
          _style.borderRadius,
        ),
      );

    // Shadow sheet includes the banner and the editor sheet.
    final shadowSheetBoundary = RSuperellipse.fromLTRBR(
      offset.dx,
      offset.dy,
      offset.dx + size.width,
      offset.dy + size.height,
      _style.borderRadius,
    );
    final shadowSheetBoundaryPath = Path()..addRSuperellipse(shadowSheetBoundary);

    final shadowPaint = Paint()
      ..color = _style.shadow.color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, _style.shadow.blur);

    // 1. Push an offscreen buffer to isolate the shadow and knockout operations
    context.canvas.saveLayer(null, Paint());

    context.canvas
      ..save()
      ..drawPath(shadowSheetBoundaryPath, shadowPaint)
      ..restore(); // Pop the save() state, but keep the saveLayer() active

    // 2. Cut the sheet out of the shadow WHILE STILL IN THE OFFSCREEN BUFFER.
    // This ensures we only punch a hole in the shadow, not the UI behind it.
    final clearPaint = Paint()..blendMode = BlendMode.dstOut;
    context.canvas.drawPath(shadowSheetBoundaryPath, clearPaint);

    // 3. Composite the offscreen buffer (the shadow with the hole in it) onto the main canvas.
    context.canvas.restore();

    // Paint the shadow sheet and the banner at the top of the shadow sheet.
    if (banner != null) {
      final hollowShadowSheet = Path.combine(PathOperation.xor, shadowSheetBoundaryPath, editorSheetBoundary);
      context.canvas.drawPath(hollowShadowSheet, Paint()..color = _style.background);

      final bannerOffset = offset + (banner.parentData as BoxParentData).offset;

      // Paint the banner, clipping it to the superellipse path.
      //
      // We paint with `context.paintChild()` instead of a direct `banner.paint()`
      // because `context.paintChild()` lets the `banner` invalidate its parent,
      // causing a repaint. This is important, for example, when a `banner`
      // loads an icon. It needs to repaint when the icon finishes loading.
      context.canvas
        ..save()
        ..clipPath(shadowSheetBoundaryPath);

      context.paintChild(banner, bannerOffset);

      context.canvas.restore();
    }

    if (_editorSheetClipBehavior == Clip.none) {
      // The editor sheet is allowed to paint outside its bounds. Don't keep a
      // clip layer around, so a later switch back to a clip starts from a clean layer.
      layer = null;
      context.paintChild(editorSheet, editorSheetOffset);
      return;
    }

    // Clip any part of the editor sheet outside the expected superellipse shape.
    final clipLayer = (layer as ClipPathLayer? ?? ClipPathLayer())
      ..clipPath = editorSheetBoundary
      ..clipBehavior = _editorSheetClipBehavior;
    layer = clipLayer;

    context.pushLayer(clipLayer, (clippedContext, clippedOffset) {
      // Paint the editor sheet.
      // editorSheet.paint(clippedContext, clippedOffset);
      clippedContext.paintChild(editorSheet, clippedOffset);
    }, editorSheetOffset);
  }
}

/// A super ellipse sheet, which contains a drag handle, editor, and toolbar.
class FloatingEditorSheet extends StatefulWidget {
  const FloatingEditorSheet({
    super.key,
    this.sheetKey,
    required this.messagePageController,
    required this.editor,
    this.style = const EditorSheetStyle(),
  });

  /// A [GlobalKey] that's attached to the outermost boundary of the sheet that
  /// contains this [FloatingEditorSheet].
  ///
  /// In the typical case, [FloatingEditorSheet] is the outermost boundary, in which case
  /// no key needs to be provided. This widget will create a key internally.
  ///
  /// However, if additional content is added above or below this [FloatingEditorSheet] then
  /// we need to be able to account for the global offset of that content. To make layout
  /// decisions based on the entire sheet, clients must wrap the whole sheet with a [GlobalKey]
  /// and provide that key as [sheetKey].
  final GlobalKey? sheetKey;

  final MessagePageController messagePageController;

  final Widget editor;

  final EditorSheetStyle style;

  @override
  State<FloatingEditorSheet> createState() => _FloatingEditorSheetState();
}

class _FloatingEditorSheetState extends State<FloatingEditorSheet> {
  // final _dragIndicatorKey = GlobalKey();

  final _scrollController = ScrollController();

  final _editorFocusNode = FocusNode();
  late GlobalKey _sheetKey;
  final _editorSheetKey = GlobalKey(debugLabel: "editor-sheet-within-bigger-sheet");
  // late final Editor _editor;
  // late final SoftwareKeyboardController _softwareKeyboardController;

  // final _hasSelection = ValueNotifier(false);

  bool _isUserPressingDown = false;

  @override
  void initState() {
    super.initState();

    // _softwareKeyboardController = SoftwareKeyboardController();

    _sheetKey = widget.sheetKey ?? GlobalKey();

    // _editor = createDefaultDocumentEditor(
    //   document: MutableDocument.empty(),
    //   composer: MutableDocumentComposer(),
    // );
    // _editor.composer.selectionNotifier.addListener(_onSelectionChange);
  }

  @override
  void didUpdateWidget(FloatingEditorSheet oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.sheetKey != _sheetKey) {
      _sheetKey = widget.sheetKey ?? GlobalKey();
    }
  }

  @override
  void dispose() {
    // _editor.composer.selectionNotifier.removeListener(_onSelectionChange);
    // _editor.dispose();

    _editorFocusNode.dispose();

    _scrollController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      // If we're provided with a [widget.sheetKey] it means the full sheet boundary
      // expands beyond this widget, and that key is attached to that outer boundary.
      // If we're not provided with a [widget.sheetKey], it's because we are the outer
      // boundary, so we need to key our subtree for layout calculations.
      key: widget.sheetKey == null ? _sheetKey : _editorSheetKey,
      child: Listener(
        onPointerDown: (_) => setState(() {
          _isUserPressingDown = true;
        }),
        onPointerUp: (_) => setState(() {
          _isUserPressingDown = false;
        }),
        onPointerCancel: (_) => setState(() {
          _isUserPressingDown = false;
        }),
        child: ClipRSuperellipse(
          borderRadius: BorderRadius.all(widget.style.borderRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4, tileMode: TileMode.decal),
            child: Container(
              decoration: ShapeDecoration(
                color: widget.style.background.withValues(alpha: _isUserPressingDown ? 1.0 : 0.8),
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.all(widget.style.borderRadius),
                ),
              ),
              child: KeyboardScaffoldSafeArea(
                child: widget.editor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EditorSheetStyle {
  const EditorSheetStyle({
    this.background = Colors.white,
    this.borderRadius = const Radius.circular(28),
  });

  final Color background;
  final Radius borderRadius;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EditorSheetStyle &&
          runtimeType == other.runtimeType &&
          background == other.background &&
          borderRadius == other.borderRadius;

  @override
  int get hashCode => background.hashCode ^ borderRadius.hashCode;
}
