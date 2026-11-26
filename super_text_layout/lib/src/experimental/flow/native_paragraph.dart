part of 'flow.dart';

/// Retains Flutter's paragraph across width changes. This is the only text
/// layout cache on the native route; no candidate fitting/model is prepared.
class _RetainedNativePainter {
  final painter = TextPainter(textDirection: TextDirection.ltr);
  int _references = 1;
  void retain() {
    assert(_references > 0);
    _references++;
  }

  void release() {
    assert(_references > 0);
    if (--_references == 0) painter.dispose();
  }
}

class _NativeParagraphCache {
  final _retained = _RetainedNativePainter();
  TextPainter get painter => _retained.painter;

  static bool eligible(List<FlowContent> entries, FlowRegionProvider regions) {
    // A subclass can override its geometry. Only the known constant rectangle
    // implementation establishes that a single native width is sufficient.
    if (regions.runtimeType != RectangularFlowRegions ||
        (regions as RectangularFlowRegions).obstacles.isNotEmpty ||
        entries.isEmpty) {
      return false;
    }
    for (final entry in entries) {
      if (entry is! FlowTextContent ||
          entry.owner is! RenderFlowText ||
          entry.decorations.isNotEmpty) {
        return false;
      }
      for (final rune in entry.text.runes) {
        final property = _Lb.values[_unicodeBreakProperty(rune) & 63];
        // Retain the established flow semantics for required/blank lines,
        // discretionary hyphens and ranges that must overflow rather than
        // emergency-break. Ordinary Unicode text is not restricted by script.
        if (rune == 9 ||
            rune == 0xad ||
            const {
              _Lb.bk,
              _Lb.cr,
              _Lb.lf,
              _Lb.nl,
              _Lb.gl,
              _Lb.wj,
            }.contains(property)) {
          return false;
        }
      }
    }
    return true;
  }

  FlowLayoutSnapshot layout(List<FlowContent> entries, TextStyle style,
      double width, Stopwatch watch) {
    painter
      ..text = TextSpan(style: style, children: [
        for (final entry in entries)
          TextSpan(
              text: entry.textContribution!.text,
              style: entry.textContribution!.style),
      ])
      ..strutStyle = StrutStyle.fromTextStyle(style);
    // Mutable Paint values can change without TextStyle equality changing.
    // Rebuild the native paragraph for those values, just as the flow route
    // avoids retaining shapes that contain a mutable Paint.
    if (style.foreground != null ||
        style.background != null ||
        entries.any((e) =>
            e.textContribution!.style.foreground != null ||
            e.textContribution!.style.background != null)) {
      painter.markNeedsLayout();
    }
    painter.layout(maxWidth: width);
    final native = _NativeParagraphLayout(_retained, entries, width);
    watch.stop();
    return FlowLayoutSnapshot._(
        List.unmodifiable(native.fragments),
        List.unmodifiable(native.lines),
        const [],
        entries,
        Size(width, native.height),
        watch.elapsed,
        0,
        nativeLayout: native);
  }

  void dispose() => _retained.release();
}

/// Geometry is derived from the same complete Flutter paragraph that paints.
/// Logical UTF-16 offsets are mapped back to the original participant ranges.
class _NativeParagraphLayout {
  _NativeParagraphLayout(this._retained, this.entries, this.width) {
    var offset = 0;
    for (final entry in entries) {
      starts.add(offset);
      offset += entry.length;
    }
    length = offset;
    final metrics = painter.computeLineMetrics();
    height = painter.height;
    if (metrics.isEmpty) {
      lines.add(FlowLine(
          0,
          height,
          painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
          [Rect.fromLTWH(0, 0, width, height)]));
      ranges.add(const TextRange(start: 0, end: 0));
    } else {
      for (final metric in metrics) {
        final top = metric.baseline - metric.ascent;
        lines.add(FlowLine(top, metric.height, metric.baseline,
            [Rect.fromLTWH(0, top, width, metric.height)]));
        final position =
            painter.getPositionForOffset(Offset(0, top + metric.height / 2));
        ranges.add(painter.getLineBoundary(position));
      }
    }
    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i], start = starts[i], end = start + entry.length;
      for (var line = 0; line < lines.length; line++) {
        final from = math.max(start, ranges[line].start);
        final to = math.min(end, ranges[line].end);
        if (to < from || (to == from && entry.length != 0)) continue;
        final boxes = boxesForRange(from, to);
        if (boxes.isEmpty) {
          final caret = caretAt(from, TextAffinity.downstream);
          fragments.add(FlowFragment(
              participant: entry.owner.identity,
              range: TextRange(
                  start: entry.start + from - start,
                  end: entry.start + to - start),
              bounds: Rect.fromLTWH(
                  caret.left, lines[line].top, 0, lines[line].height),
              line: line,
              baseline: lines[line].baseline));
        } else {
          for (final box in boxes) {
            fragments.add(FlowFragment(
                participant: entry.owner.identity,
                range: TextRange(
                    start: entry.start + from - start,
                    end: entry.start + to - start),
                bounds: box,
                line: line,
                baseline: lines[line].baseline));
          }
        }
      }
    }
    // The snapshot keeps the old painter valid through font invalidation or
    // detachment until that snapshot is replaced/disposed.
    _retained.retain();
  }
  final _RetainedNativePainter _retained;
  TextPainter get painter => _retained.painter;
  void dispose() => _retained.release();
  final List<FlowContent> entries;
  final double width;
  final starts = <int>[];
  late final int length;
  late final double height;
  final lines = <FlowLine>[];
  final ranges = <TextRange>[];
  final fragments = <FlowFragment>[];

  List<Rect> boxesForRange(int start, int end) => painter
      .getBoxesForSelection(TextSelection(baseOffset: start, extentOffset: end))
      .map((box) => box.toRect())
      .toList();

  Rect caretAt(int offset, TextAffinity affinity) {
    final position = TextPosition(offset: offset, affinity: affinity);
    final prototype = Rect.fromLTWH(0, 0, 1, painter.preferredLineHeight);
    final origin = painter.getOffsetForCaret(position, prototype);
    return origin & Size(1, painter.getFullHeightForCaret(position, prototype));
  }

  FlowPosition positionAt(Offset point) {
    final position = painter.getPositionForOffset(point);
    final offset = position.offset.clamp(0, length);
    // Affinity distinguishes the two visual sides of a soft line boundary.
    // It also selects the matching participant at an adjacent-owner boundary.
    final indices = position.affinity == TextAffinity.upstream
        ? List.generate(entries.length, (i) => entries.length - i - 1)
        : List.generate(entries.length, (i) => i);
    for (final i in indices) {
      final entry = entries[i];
      final local = offset - starts[i];
      if (local < 0 || local > entry.length) continue;
      if (position.affinity == TextAffinity.upstream &&
          local == 0 &&
          offset > 0) {
        continue;
      }
      if (position.affinity == TextAffinity.downstream &&
          local == entry.length &&
          offset < length) {
        continue;
      }
      return FlowPosition(entry.owner.identity, entry.start + local,
          affinity: position.affinity);
    }
    final last = entries.last;
    return FlowPosition(last.owner.identity, last.end,
        affinity: position.affinity);
  }
}
