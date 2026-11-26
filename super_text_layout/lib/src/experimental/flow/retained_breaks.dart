part of 'flow.dart';

/// Owner-free Flutter paragraphs used only to propose break positions. A hint
/// never rules out a later exact fit. Layout-specific padding remains outside
/// these painters, and the composer validates all proposals against it.
class _RetainedBreakHints {
  final _styles = _TextStyleKeys();
  final _entries = <_MeasuredSpanKey, ({TextPainter painter, int units})>{};
  int _units = 0;
  int get length => _entries.length;
  int get units => _units;

  int? lineEnd(InlineSpan span, int length, double width) {
    final key = _MeasuredSpanKey.from(span, _styles);
    if (key == null || length == 0 || length > 65536) return null;
    var entry = _entries.remove(key);
    if (entry == null) {
      while (_entries.isNotEmpty &&
          (_entries.length >= 64 || _units + length > 65536)) {
        final old = _entries.remove(_entries.keys.first)!;
        _units -= old.units;
        old.painter.dispose();
      }
      entry = (
        painter: TextPainter(
            text: key.toSpan(), textDirection: TextDirection.ltr, maxLines: 1),
        units: length
      );
      _units += length;
    }
    _entries[key] = entry;
    try {
      entry.painter.layout(maxWidth: math.max(0, width) + .01);
    } catch (_) {
      _entries.remove(key);
      _units -= entry.units;
      entry.painter.dispose();
      rethrow;
    }
    final line = entry.painter.getLineBoundary(const TextPosition(offset: 0));
    return line.start == 0 && line.end > 0 && line.end <= length
        ? line.end
        : null;
  }

  void clear() {
    for (final entry in _entries.values) {
      entry.painter.dispose();
    }
    _entries.clear();
    _styles.clear();
    _units = 0;
  }
}
