import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_pretext/flutter_pretext.dart' as fp;
import 'package:pretext_flutter/pretext_flutter.dart' as pf;
// Only cache reset uses the pinned core's non-exported helper. Layout and
// measurement use the Flutter package's public APIs without source changes.
// ignore: implementation_imports
import 'package:dart_pretext/src/measurement.dart' as fp_cache;
import 'package:super_text_layout/experimental_flow.dart';
import 'fixtures.dart';

void clearComparisonWidths(ComparisonEngine engine) {
  if (engine.usesPretextFlutter) {
    pf.clearCache();
  } else {
    fp_cache.clearMeasurementCaches();
  }
}

/// A style interval in the original text. This is adapter preparation data;
/// package cursors still choose every line break across style boundaries.
@immutable
class PretextStyledRun {
  const PretextStyledRun(this.text, this.style);
  final String text;
  final TextStyle style;
  @override
  bool operator ==(Object other) =>
      other is PretextStyledRun && text == other.text && style == other.style;
  @override
  int get hashCode => Object.hash(text, style);
}

class PretextParagraph extends LeafRenderObjectWidget {
  const PretextParagraph(
      {super.key,
      required this.engine,
      required this.text,
      required this.style,
      this.obstacles = const [],
      this.regions,
      this.styledRuns});
  final ComparisonEngine engine;
  final String text;
  final TextStyle style;
  final List<Rect> obstacles;
  final FlowRegionProvider? regions;
  final List<PretextStyledRun>? styledRuns;
  @override
  RenderPretextParagraph createRenderObject(BuildContext context) =>
      RenderPretextParagraph(
          engine, text, style, obstacles, regions, styledRuns);
  @override
  void updateRenderObject(
          BuildContext context, RenderPretextParagraph renderObject) =>
      renderObject.update(text, style, obstacles, regions, styledRuns);
}

class RenderPretextParagraph extends RenderBox {
  RenderPretextParagraph(this.engine, this._text, this._style, this._obstacles,
      [this._regions, this._styledRuns]);
  final ComparisonEngine engine;
  String _text;
  TextStyle _style;
  List<Rect> _obstacles;
  FlowRegionProvider? _regions;
  List<PretextStyledRun>? _styledRuns;
  List<PretextStyledRun>? get styledRuns => _styledRuns;
  final _segmentStarts = <int>[];
  Object? _prepared;
  bool _hasPrepared = false;
  final _painters = <(TextPainter, Offset)>[];
  int elapsedUs = 0, prepareUs = 0, breakUs = 0, artifactUs = 0, calls = 0;
  int lines = 0, extraWrappedLines = 0, overflowingFragments = 0;
  int get fragments => _painters.length;
  List<Rect> get paintedLineBounds =>
      [for (final item in _painters) item.$2 & item.$1.size];
  final lineTexts = <String>[];

  void update(String text, TextStyle style, List<Rect> obstacles,
      [FlowRegionProvider? regions, List<PretextStyledRun>? styledRuns]) {
    if (text == _text &&
        style == _style &&
        listEqualsRects(obstacles, _obstacles) &&
        identical(regions, _regions) &&
        listEquals(styledRuns, _styledRuns)) {
      return;
    }
    if (text != _text ||
        style != _style ||
        !listEquals(styledRuns, _styledRuns)) {
      _prepared = null;
    }
    _styledRuns = styledRuns;
    _text = text;
    _style = style;
    _obstacles = obstacles;
    _regions = regions;
    markNeedsLayout();
  }

  TextSpan spanForRange(int start, int end) {
    if (_styledRuns == null) {
      return TextSpan(text: _text.substring(start, end), style: _style);
    }
    var offset = 0;
    final spans = <TextSpan>[];
    for (final run in _styledRuns!) {
      final runEnd = offset + run.text.length;
      final from = start > offset ? start - offset : 0;
      final to = end < runEnd ? end - offset : run.text.length;
      if (to > from) {
        spans.add(
            TextSpan(text: run.text.substring(from, to), style: run.style));
      }
      offset = runEnd;
      if (offset >= end) break;
    }
    return TextSpan(style: _style, children: spans);
  }

  double _measureRange(int start, int end) {
    final painter = TextPainter(
        text: spanForRange(start, end), textDirection: TextDirection.ltr)
      ..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  /// Keep native segmentation and break classifications. Replace the widths
  /// in this fresh prepared handle with measurements of the actual styled
  /// text. These public arrays are per handle, not package/global caches.
  void _prepareStyles() {
    final runs = _styledRuns!;
    if (runs.map((r) => r.text).join() != _text) {
      throw StateError('Styled runs must exactly cover the source text');
    }
    final fpText =
        engine.usesPretextFlutter ? null : _prepared! as fp.PreparedText;
    final pfText = engine.usesPretextFlutter
        ? _prepared! as pf.PreparedTextWithSegments
        : null;
    final segments = fpText?.segments ?? pfText!.segments;
    final widths = fpText?.widths ?? pfText!.core.widths;
    final graphemes = fpText?.breakableWidths ?? pfText!.core.breakableWidths;
    final prefixes =
        fpText?.breakablePrefixWidths ?? pfText!.core.breakablePrefixWidths;
    _segmentStarts.clear();
    var start = 0;
    for (var i = 0; i < segments.length; i++) {
      final text = segments[i];
      _segmentStarts.add(start);
      final end = start + text.length;
      final kind = fpText?.kinds[i].name ?? pfText!.core.kinds[i].name;
      if (!['hardBreak', 'tab', 'softHyphen', 'zeroWidthBreak']
          .contains(kind)) {
        final old = widths[i];
        final measured = _measureRange(start, end);
        widths[i] = measured;
        if (pfText != null) {
          // Preserve whether trailing whitespace participates in line fit/paint.
          if (!['space', 'preservedSpace'].contains(kind)) {
            pfText.core.lineEndFitAdvances[i] = measured;
          }
          if (kind != 'space') pfText.core.lineEndPaintAdvances[i] = measured;
        }
        if (graphemes[i] != null) {
          var local = start;
          final advances = <double>[];
          final cumulative = <double>[];
          for (final grapheme in text.characters) {
            final next = local + grapheme.length;
            advances.add(_measureRange(local, next));
            cumulative.add(_measureRange(start, next));
            local = next;
          }
          graphemes[i] = advances;
          if (prefixes[i] != null) prefixes[i] = cumulative;
        }
        assert(old.isFinite);
      }
      start = end;
    }
    _segmentStarts.add(start);
    if (start != _text.length || segments.join() != _text) {
      throw StateError('Package preparation changed source offsets');
    }
  }

  int _sourceOffset(int segment, int grapheme) {
    final start = _segmentStarts[segment];
    if (grapheme == 0) return start;
    final segments = engine.usesPretextFlutter
        ? (_prepared! as pf.PreparedTextWithSegments).segments
        : (_prepared! as fp.PreparedText).segments;
    return start +
        segments[segment].characters.take(grapheme).toString().length;
  }

  void _disposePainters() {
    for (final item in _painters) {
      item.$1.dispose();
    }
    _painters.clear();
  }

  @override
  void performLayout() {
    final total = Stopwatch()..start();
    final stage = Stopwatch();
    try {
      _disposePainters();
      lineTexts.clear();
      lines = 0;
      prepareUs = 0;
      breakUs = 0;
      artifactUs = 0;
      extraWrappedLines = 0;
      overflowingFragments = 0;
      if (_prepared == null) {
        stage
          ..reset()
          ..start();
        if (engine.coldWidths && !_hasPrepared) clearComparisonWidths(engine);
        _prepared = engine.usesPretextFlutter
            ? pf.prepareWithSegments(_text, _style,
                whiteSpace: pf.WhiteSpaceMode.preWrap)
            : fp.prepare(_text, fp.TextStyleFont(_style),
                whiteSpace: fp.WhiteSpaceMode.preWrap);
        if (_styledRuns != null) _prepareStyles();
        _hasPrepared = true;
        prepareUs = stage.elapsedMicroseconds;
      }
      final metricsPainter = TextPainter(
          text: TextSpan(text: 'M', style: _style),
          textDirection: TextDirection.ltr)
        ..layout();
      final metrics = metricsPainter.computeLineMetrics().first;
      final lineHeight = metrics.ascent + metrics.descent;
      metricsPainter.dispose();
      final regions = _regions ?? RectangularFlowRegions(obstacles: _obstacles);
      var fpCursor = fp.LayoutCursor(segmentIndex: 0, graphemeIndex: 0);
      var pfCursor = const pf.LayoutCursor(segmentIndex: 0, graphemeIndex: 0);
      var y = 0.0;
      var done = false;
      var attempts = 0;
      while (!done) {
        if (++attempts > _text.length * 2 + 100) {
          throw StateError('Pretext cursor did not finish');
        }
        stage
          ..reset()
          ..start();
        final space = regions.spaceFor(
            top: y, height: lineHeight, width: constraints.maxWidth);
        breakUs += stage.elapsedMicroseconds;
        if (space.segments.isEmpty) {
          if (space.nextTop == null || space.nextTop! <= y) {
            throw StateError('No flow-space progress');
          }
          y = space.nextTop!;
          continue;
        }
        var placed = false;
        for (final segment in space.segments) {
          stage
            ..reset()
            ..start();
          String? text;
          TextSpan? styledSpan;
          if (engine.usesPretextFlutter) {
            final line = pf.layoutNextLine(
                _prepared! as pf.PreparedTextWithSegments,
                pfCursor,
                segment.width);
            if (line != null) {
              if (line.end == pfCursor) {
                throw StateError('pretext_flutter cursor stalled');
              }
              text = line.text;
              if (_styledRuns != null) {
                final start = _sourceOffset(
                    line.start.segmentIndex, line.start.graphemeIndex);
                var end = _sourceOffset(
                    line.end.segmentIndex, line.end.graphemeIndex);
                while (end > start && ['\n', '\r'].contains(_text[end - 1])) {
                  end--;
                }
                styledSpan = spanForRange(start, end);
                if (styledSpan.toPlainText() != text) {
                  throw StateError(
                      'Styled line differs from the package cursor text');
                }
              }
              pfCursor = line.end;
            }
          } else {
            final line = fp.layoutNextLine(
                _prepared! as fp.PreparedText, fpCursor, segment.width);
            if (line != null) {
              if (line.end.segmentIndex == fpCursor.segmentIndex &&
                  line.end.graphemeIndex == fpCursor.graphemeIndex) {
                throw StateError('flutter_pretext cursor stalled');
              }
              text = line.text;
              if (_styledRuns != null) {
                final start = _sourceOffset(
                    line.start.segmentIndex, line.start.graphemeIndex);
                var end = _sourceOffset(
                    line.end.segmentIndex, line.end.graphemeIndex);
                while (end > start && ['\n', '\r'].contains(_text[end - 1])) {
                  end--;
                }
                styledSpan = spanForRange(start, end);
                if (styledSpan.toPlainText() != text) {
                  throw StateError(
                      'Styled line differs from the package cursor text');
                }
              }
              fpCursor = line.end;
            }
          }
          breakUs += stage.elapsedMicroseconds;
          if (text == null) {
            done = true;
            break;
          }
          stage
            ..reset()
            ..start();
          final painter = TextPainter(
              text: styledSpan ?? TextSpan(text: text, style: _style),
              textDirection: TextDirection.ltr)
            ..layout(maxWidth: segment.width);
          final actualLines = painter.computeLineMetrics();
          extraWrappedLines +=
              actualLines.length > 1 ? actualLines.length - 1 : 0;
          // Trailing spaces can hang; compare visible line width, not intrinsic width.
          if (actualLines.any((line) => line.width > segment.width + .01)) {
            overflowingFragments++;
          }
          _painters.add((painter, Offset(segment.left, y)));
          lineTexts.add(text);
          placed = true;
          artifactUs += stage.elapsedMicroseconds;
        }
        if (placed) {
          lines++;
          y += lineHeight;
        }
      }
      size = constraints.constrain(Size(constraints.maxWidth, y));
    } finally {
      elapsedUs = total.elapsedMicroseconds;
      calls++;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final item in _painters) {
      item.$1.paint(context.canvas, offset + item.$2);
    }
  }

  @override
  void dispose() {
    _disposePainters();
    super.dispose();
  }
}

bool listEqualsRects(List<Rect> a, List<Rect> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
