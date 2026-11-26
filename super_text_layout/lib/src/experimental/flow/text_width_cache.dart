part of 'flow.dart';

/// Exact widths of immutable spans shaped with the text measurement implementation's fixed LTR,
/// single-line, unconstrained TextPainter configuration. No native resources,
/// participant references or placement geometry are retained. Source-local range
/// keys reuse exact widths without rebuilding their styled spans.
class _TextWidthCache {
  final _styles = _TextStyleKeys();
  _MeasuredSpanKey? spanKey(InlineSpan span) =>
      _MeasuredSpanKey.from(span, _styles);
  final _sources = <_MeasuredRunKey, ({Object token, int units})>{};
  int _sourceUnits = 0;
  Object? sourceToken(_MeasuredRunKey key, int units) {
    if (units > 262144) return null;
    final old = _sources.remove(key);
    if (old != null) {
      _sources[key] = old;
      return old.token;
    }
    while (_sources.isNotEmpty &&
        (_sources.length >= 64 || _sourceUnits + units > 262144)) {
      _sourceUnits -= _sources.remove(_sources.keys.first)!.units;
    }
    final token = Object();
    _sources[key] = (token: token, units: units);
    _sourceUnits += units;
    return token;
  }

  final _entries = <Object, ({double width, int units})>{};
  int _units = 0;
  int debugHits = 0;
  int debugEvictions = 0;

  double? lookup(Object key) {
    final value = _entries.remove(key);
    if (value == null) return null;
    _entries[key] = value;
    assert(() {
      debugHits++;
      return true;
    }());
    return value.width;
  }

  void remember(Object key, int length, double width) {
    final units = math.max(1, length);
    if (units > 2097152) return;
    final previous = _entries.remove(key);
    if (previous != null) _units -= previous.units;
    while (_entries.isNotEmpty &&
        (_entries.length >= 4096 || _units + units > 2097152)) {
      _units -= _entries.remove(_entries.keys.first)!.units;
      assert(() {
        debugEvictions++;
        return true;
      }());
    }
    _entries[key] = (width: width, units: units);
    _units += units;
  }

  void clear() {
    _styles.clear();
    _sources.clear();
    _sourceUnits = 0;
    _entries.clear();
    _units = 0;
  }
}
