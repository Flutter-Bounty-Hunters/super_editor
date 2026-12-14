import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:material_ui/material_ui.dart";

/// Interactive 22px Google Docs Horizontal Ruler (`S02`, `S10`) with shaded margins,
/// inch ticks, and draggable `#3D7DEE` First-Line, Left, and Right indent handles.
class DocsHorizontalRuler extends StatefulWidget {
  const DocsHorizontalRuler({
    super.key,
    required this.pageWidthPx,
    required this.marginHorizontalPx,
    this.marginRightPx,
    required this.firstLineIndentPx,
    required this.leftIndentPx,
    required this.rightIndentPx,
    required this.zoomFactor,
    required this.onFirstLineIndentChanged,
    required this.onLeftIndentChanged,
    required this.onRightIndentChanged,
    this.onActiveGuideXChanged,
    this.onDragEnded,
    this.rightInsetPx = 0,
  });

  final double pageWidthPx;
  final double marginHorizontalPx;
  final double? marginRightPx;
  final double firstLineIndentPx;
  final double leftIndentPx;
  final double rightIndentPx;
  final double zoomFactor;
  final ValueChanged<double> onFirstLineIndentChanged;
  final ValueChanged<double> onLeftIndentChanged;
  final ValueChanged<double> onRightIndentChanged;

  /// Reports the active handle's X position relative to the left edge of the
  /// scaled page sheet (`0..pageWidthPx * zoomFactor`) while dragging, or `null`
  /// when no handle is being dragged.
  final ValueChanged<double?>? onActiveGuideXChanged;

  /// Called when a drag gesture on any ruler handle finishes.
  final VoidCallback? onDragEnded;

  final double rightInsetPx;

  @override
  State<DocsHorizontalRuler> createState() => _DocsHorizontalRulerState();
}

enum _RulerDragTarget { none, firstLine, left, right }

class _DocsHorizontalRulerState extends State<DocsHorizontalRuler> {
  _RulerDragTarget _dragTarget = _RulerDragTarget.none;
  double _dragStartLocalX = 0;
  double _dragStartValue = 0;
  double? _lastEmittedValue;

  double get _scaledWidth => widget.pageWidthPx * widget.zoomFactor;
  double get _scaledMarginLeft => widget.marginHorizontalPx * widget.zoomFactor;
  double get _scaledMarginRight => (widget.marginRightPx ?? widget.marginHorizontalPx) * widget.zoomFactor;
  double get _contentWidthPx =>
      (widget.pageWidthPx - widget.marginHorizontalPx - (widget.marginRightPx ?? widget.marginHorizontalPx))
          .clamp(160.0, 1200.0);

  double _guideXFor(_RulerDragTarget target, double value) {
    return switch (target) {
      _RulerDragTarget.firstLine => _scaledMarginLeft + (widget.leftIndentPx + value) * widget.zoomFactor,
      _RulerDragTarget.left => _scaledMarginLeft + value * widget.zoomFactor,
      _RulerDragTarget.right => _scaledWidth - _scaledMarginRight - value * widget.zoomFactor,
      _RulerDragTarget.none => _scaledMarginLeft,
    };
  }

  void _beginDrag(_RulerDragTarget target, double globalX, double initialValue) {
    setState(() {
      _dragTarget = target;
      _dragStartLocalX = globalX;
      _dragStartValue = initialValue;
      _lastEmittedValue = initialValue;
    });
    widget.onActiveGuideXChanged?.call(_guideXFor(target, initialValue));
  }

  void _updateDrag(double globalX) {
    if (_dragTarget == _RulerDragTarget.none) {
      return;
    }
    final deltaPx = (globalX - _dragStartLocalX) / widget.zoomFactor;
    final maxIndent = (_contentWidthPx - 96).clamp(48.0, 480.0);

    switch (_dragTarget) {
      case _RulerDragTarget.firstLine:
        final clamped = (_dragStartValue + deltaPx).clamp(0.0, maxIndent);
        final snapped = _snapToEighthInch(clamped);
        widget.onActiveGuideXChanged?.call(_guideXFor(_RulerDragTarget.firstLine, snapped));
        if (_lastEmittedValue == null || (snapped - _lastEmittedValue!).abs() >= 0.5) {
          _lastEmittedValue = snapped;
          widget.onFirstLineIndentChanged(snapped);
        }
      case _RulerDragTarget.left:
        final clamped = (_dragStartValue + deltaPx).clamp(0.0, maxIndent);
        final snapped = _snapToEighthInch(clamped);
        widget.onActiveGuideXChanged?.call(_guideXFor(_RulerDragTarget.left, snapped));
        if (_lastEmittedValue == null || (snapped - _lastEmittedValue!).abs() >= 0.5) {
          _lastEmittedValue = snapped;
          widget.onLeftIndentChanged(snapped);
        }
      case _RulerDragTarget.right:
        final clamped = (_dragStartValue - deltaPx).clamp(0.0, maxIndent);
        final snapped = _snapToEighthInch(clamped);
        widget.onActiveGuideXChanged?.call(_guideXFor(_RulerDragTarget.right, snapped));
        if (_lastEmittedValue == null || (snapped - _lastEmittedValue!).abs() >= 0.5) {
          _lastEmittedValue = snapped;
          widget.onRightIndentChanged(snapped);
        }
      case _RulerDragTarget.none:
        break;
    }
  }

  void _endDrag() {
    if (_dragTarget != _RulerDragTarget.none) {
      setState(() {
        _dragTarget = _RulerDragTarget.none;
        _lastEmittedValue = null;
      });
      widget.onActiveGuideXChanged?.call(null);
      widget.onDragEnded?.call();
    }
  }

  double _snapToEighthInch(double px) {
    const step = DocsThemeData.pixelsPerInch / 8; // 12px = 0.125"
    return (px / step).round() * step;
  }

  @override
  Widget build(BuildContext context) {
    final ppi = DocsThemeData.pixelsPerInch * widget.zoomFactor;
    final leftHandleX = _scaledMarginLeft + widget.leftIndentPx * widget.zoomFactor;
    final firstLineX = _scaledMarginLeft + (widget.leftIndentPx + widget.firstLineIndentPx) * widget.zoomFactor;
    final rightHandleX = _scaledWidth - _scaledMarginRight - widget.rightIndentPx * widget.zoomFactor;

    return Container(
      key: const Key("docs_horizontal_ruler"),
      height: DocsThemeData.rulerThickness,
      padding: EdgeInsets.only(right: widget.rightInsetPx),
      decoration: const BoxDecoration(
        color: DocsThemeData.rulerSurface,
        border: Border(
          bottom: BorderSide(color: DocsThemeData.rulerBottomDivider, width: 1),
        ),
      ),
      alignment: Alignment.center,
      child: ClipRect(
        child: SizedBox(
          width: _scaledWidth,
          height: DocsThemeData.rulerThickness,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Painted ticks + shaded margin tracks
              Positioned.fill(
                child: CustomPaint(
                  painter: _HorizontalRulerPainter(
                    marginLeftPx: _scaledMarginLeft,
                    marginRightPx: _scaledMarginRight,
                    pixelsPerInch: ppi,
                  ),
                ),
              ),

              // First-line indent blue bar (`#3D7DEE`)
              Positioned(
                left: firstLineX - 6,
                top: 2,
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeLeftRight,
                  child: GestureDetector(
                    key: const Key("docs_ruler_first_line_handle"),
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragDown: (d) =>
                        _beginDrag(_RulerDragTarget.firstLine, d.globalPosition.dx, widget.firstLineIndentPx),
                    onHorizontalDragUpdate: (d) => _updateDrag(d.globalPosition.dx),
                    onHorizontalDragEnd: (_) => _endDrag(),
                    onHorizontalDragCancel: _endDrag,
                    child: Tooltip(
                      waitDuration: const Duration(milliseconds: 900),
                      exitDuration: Duration.zero,
                      message: _dragTarget == _RulerDragTarget.none
                          ? 'First line indent (${(widget.firstLineIndentPx / DocsThemeData.pixelsPerInch).toStringAsFixed(2)}")'
                          : "",
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
                        child: Container(
                          width: 10,
                          height: 3.5,
                          color: DocsThemeData.rulerIndentBlue,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Left indent downward triangle (`#3D7DEE`)
              Positioned(
                left: leftHandleX - 6,
                top: 8,
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeLeftRight,
                  child: GestureDetector(
                    key: const Key("docs_ruler_left_handle"),
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragDown: (d) =>
                        _beginDrag(_RulerDragTarget.left, d.globalPosition.dx, widget.leftIndentPx),
                    onHorizontalDragUpdate: (d) => _updateDrag(d.globalPosition.dx),
                    onHorizontalDragEnd: (_) => _endDrag(),
                    onHorizontalDragCancel: _endDrag,
                    child: Tooltip(
                      waitDuration: const Duration(milliseconds: 900),
                      exitDuration: Duration.zero,
                      message: _dragTarget == _RulerDragTarget.none
                          ? 'Left indent (${(widget.leftIndentPx / DocsThemeData.pixelsPerInch).toStringAsFixed(2)}")'
                          : "",
                      child: const CustomPaint(
                        size: Size(12, 10),
                        painter: _TriangleHandlePainter(),
                      ),
                    ),
                  ),
                ),
              ),

              // Right indent downward triangle (`#3D7DEE`)
              Positioned(
                left: rightHandleX - 6,
                top: 8,
                child: MouseRegion(
                  cursor: SystemMouseCursors.resizeLeftRight,
                  child: GestureDetector(
                    key: const Key("docs_ruler_right_handle"),
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragDown: (d) =>
                        _beginDrag(_RulerDragTarget.right, d.globalPosition.dx, widget.rightIndentPx),
                    onHorizontalDragUpdate: (d) => _updateDrag(d.globalPosition.dx),
                    onHorizontalDragEnd: (_) => _endDrag(),
                    onHorizontalDragCancel: _endDrag,
                    child: Tooltip(
                      waitDuration: const Duration(milliseconds: 900),
                      exitDuration: Duration.zero,
                      message: _dragTarget == _RulerDragTarget.none
                          ? 'Right indent (${(widget.rightIndentPx / DocsThemeData.pixelsPerInch).toStringAsFixed(2)}")'
                          : "",
                      child: const CustomPaint(
                        size: Size(12, 10),
                        painter: _TriangleHandlePainter(),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HorizontalRulerPainter extends CustomPainter {
  const _HorizontalRulerPainter({
    required this.marginLeftPx,
    required this.marginRightPx,
    required this.pixelsPerInch,
  });

  final double marginLeftPx;
  final double marginRightPx;
  final double pixelsPerInch;

  @override
  void paint(Canvas canvas, Size size) {
    final shadePaint = Paint()..color = DocsThemeData.rulerMarginShade;
    // Left and right shaded margin tracks
    canvas
      ..drawRect(Rect.fromLTWH(0, 0, marginLeftPx, size.height), shadePaint)
      ..drawRect(Rect.fromLTWH(size.width - marginRightPx, 0, marginRightPx, size.height), shadePaint);

    final tickPaint = Paint()
      ..color = const Color(0xFF9AA0A6)
      ..strokeWidth = 1;
    final halfInchPaint = Paint()
      ..color = const Color(0xFF80868B)
      ..strokeWidth = 1;

    final step = pixelsPerInch / 8; // 1/8 inch ticks
    if (step < 3) {
      return;
    }

    // Paint subtle ticks inside the left shaded margin (matching S10)
    final leftEighths = (marginLeftPx / step).floor();
    for (var i = 1; i <= leftEighths; i++) {
      final x = marginLeftPx - i * step;
      if (x <= 2) {
        break;
      }
      final tickH = (i % 4 == 0) ? 7.0 : 3.5;
      final top = (size.height - tickH) / 2;
      canvas.drawLine(Offset(x, top), Offset(x, top + tickH), i % 4 == 0 ? halfInchPaint : tickPaint);
    }

    // Paint white active track ticks + inch numerals
    final contentWidth = size.width - marginLeftPx - marginRightPx;
    final totalEighths = (contentWidth / step).floor();

    for (var i = 0; i <= totalEighths; i++) {
      final x = marginLeftPx + i * step;
      if (i % 8 == 0 && i > 0) {
        final inchNumber = i ~/ 8;
        final tp = TextPainter(
          text: TextSpan(
            text: "$inchNumber",
            style: const TextStyle(
              fontFamily: DocsThemeData.uiFontFamily,
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF5F6368),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x - tp.width / 2, (size.height - tp.height) / 2 - 0.5));
      } else if (i > 0) {
        final isHalf = i % 4 == 0;
        final tickH = isHalf ? 7.0 : 3.5;
        final top = (size.height - tickH) / 2;
        canvas.drawLine(Offset(x, top), Offset(x, top + tickH), isHalf ? halfInchPaint : tickPaint);
      }
    }

    // Paint subtle ticks inside the right shaded margin (matching S10)
    final rightStart = size.width - marginRightPx;
    final rightEighths = (marginRightPx / step).floor();
    for (var i = 1; i <= rightEighths; i++) {
      final x = rightStart + i * step;
      if (x >= size.width - 2) {
        break;
      }
      final tickH = (i % 4 == 0) ? 7.0 : 3.5;
      final top = (size.height - tickH) / 2;
      canvas.drawLine(Offset(x, top), Offset(x, top + tickH), i % 4 == 0 ? halfInchPaint : tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HorizontalRulerPainter oldDelegate) {
    return oldDelegate.marginLeftPx != marginLeftPx ||
        oldDelegate.marginRightPx != marginRightPx ||
        oldDelegate.pixelsPerInch != pixelsPerInch;
  }
}

class _TriangleHandlePainter extends CustomPainter {
  const _TriangleHandlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(1, 1.5)
      ..lineTo(size.width - 1, 1.5)
      ..lineTo(size.width / 2, size.height - 2)
      ..close();
    canvas.drawPath(path, Paint()..color = DocsThemeData.rulerIndentBlue);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Optional 22px Vertical Ruler shown along the left edge in Paged mode (`S10`).
class DocsVerticalRuler extends StatelessWidget {
  const DocsVerticalRuler({
    super.key,
    required this.marginTopPx,
  });

  final double marginTopPx;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: DocsThemeData.rulerThickness,
      decoration: const BoxDecoration(
        color: DocsThemeData.rulerSurface,
        border: Border(
          right: BorderSide(color: DocsThemeData.sidebarDivider, width: 1),
        ),
      ),
      child: CustomPaint(
        painter: _VerticalRulerPainter(marginTopPx: marginTopPx),
      ),
    );
  }
}

class _VerticalRulerPainter extends CustomPainter {
  const _VerticalRulerPainter({required this.marginTopPx});

  final double marginTopPx;

  @override
  void paint(Canvas canvas, Size size) {
    final shadePaint = Paint()..color = DocsThemeData.rulerMarginShade;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, marginTopPx.clamp(0, size.height)), shadePaint);

    final tickPaint = Paint()
      ..color = const Color(0xFF80868B)
      ..strokeWidth = 1;
    const ppi = DocsThemeData.pixelsPerInch;
    const step = ppi / 8;

    for (double y = marginTopPx; y < size.height; y += step) {
      final index = ((y - marginTopPx) / step).round();
      if (index > 0 && index % 8 == 0) {
        final inch = index ~/ 8;
        final tp = TextPainter(
          text: TextSpan(
            text: "$inch",
            style: const TextStyle(
              fontFamily: DocsThemeData.uiFontFamily,
              fontSize: 9,
              color: Color(0xFF5F6368),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset((size.width - tp.width) / 2, y - tp.height / 2));
      } else {
        final w = (index % 4 == 0) ? 7.0 : 3.5;
        canvas.drawLine(Offset((size.width - w) / 2, y), Offset((size.width + w) / 2, y), tickPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _VerticalRulerPainter oldDelegate) =>
      oldDelegate.marginTopPx != marginTopPx;
}
