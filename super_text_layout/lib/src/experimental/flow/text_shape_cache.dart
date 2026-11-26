part of 'flow.dart';

/// A glyph resource has no participant, range, origin, or decoration ownership.
/// All painter inputs except the span are fixed. Accepted glyphs may be retained
/// across widths; font changes clear the cache without invalidating snapshots.
class _GlyphResource {
  _GlyphResource(this.painter);
  final TextPainter painter;
  int _references = 1;
  late final metrics = painter.computeLineMetrics();
  void retain() {
    assert(_references > 0);
    _references++;
  }

  void release() {
    assert(_references > 0);
    if (--_references == 0) painter.dispose();
  }
}

class _TextShape {
  _TextShape(TextPainter painter, {this.onDispose, this.onUse})
      : _resource = _GlyphResource(painter);
  _TextShape.retained(this._resource, {this.onDispose}) : onUse = null {
    _resource.retain();
  }
  final _GlyphResource _resource;
  TextPainter get painter => _resource.painter;
  final void Function(_TextShape)? onDispose;
  final void Function(_TextShape)? onUse;
  bool _used = false;
  int _references = 1;
  List<ui.LineMetrics> get metrics {
    if (!_used) {
      _used = true;
      onUse?.call(this);
    }
    return _resource.metrics;
  }

  static _TextShape build(InlineSpan span,
      {void Function(_TextShape)? onDispose,
      void Function(_TextShape)? onUse}) {
    final painter =
        TextPainter(text: span, textDirection: TextDirection.ltr, maxLines: 1);
    try {
      painter.layout();
    } catch (_) {
      painter.dispose();
      rethrow;
    }
    return _TextShape(painter, onDispose: onDispose, onUse: onUse);
  }

  void retain() {
    assert(_references > 0);
    _references++;
  }

  void release() {
    assert(_references > 0);
    if (--_references == 0) {
      _resource.release();
      onDispose?.call(this);
    }
  }

  void abort() {
    assert(_references > 0);
    _references = 0;
    _resource.release();
    onDispose?.call(this);
  }
}

/// Only accepted chunks retain glyphs. Width-rejected proposals retain scalar
/// measurements instead. Snapshot handles and the cache own independent leases.
class _RetainedGlyphs {
  final _styles = _TextStyleKeys();
  final _entries = <_MeasuredSpanKey, ({_GlyphResource resource, int units})>{};
  int _units = 0;
  int get length => _entries.length;
  int get units => _units;
  _MeasuredSpanKey? key(InlineSpan span) =>
      _MeasuredSpanKey.from(span, _styles);
  _GlyphResource? lookup(_MeasuredSpanKey key) {
    final entry = _entries.remove(key);
    if (entry == null) return null;
    _entries[key] = entry;
    return entry.resource;
  }

  void remember(_MeasuredSpanKey key, int units, _GlyphResource resource) {
    units = math.max(1, units);
    if (units > 65536 || _entries.containsKey(key)) return;
    while (_entries.isNotEmpty &&
        (_entries.length >= 128 || _units + units > 65536)) {
      final old = _entries.remove(_entries.keys.first)!;
      _units -= old.units;
      old.resource.release();
    }
    resource.retain();
    _entries[key] = (resource: resource, units: units);
    _units += units;
  }

  void clear() {
    for (final entry in _entries.values) {
      entry.resource.release();
    }
    _entries.clear();
    _styles.clear();
    _units = 0;
  }
}

class _TextShapeCache {
  _TextShapeCache({this.retainedWidths, this.breakHints, this.retainedGlyphs});
  // Width-independent, owner-free measurements can outlive this layout's
  // glyph resources. Only accepted ranges need new paint/caret artifacts.
  final _TextWidthCache? retainedWidths;
  final _RetainedBreakHints? breakHints;
  final _RetainedGlyphs? retainedGlyphs;
  final _entries = <Object, ({_TextShape shape, int weight})>{};
  final _active = <_TextShape>{};
  int _units = 0;
  bool _closed = false;
  int debugBuilds = 0, debugHits = 0, debugPeakEntries = 0;

  _TextShape acquire(InlineSpan span, int units,
      {bool allowCache = true, Object? cacheKey}) {
    assert(!_closed);
    final shareable = allowCache && _canShare(span);
    final key = cacheKey ?? span;
    if (shareable) {
      final cached = _entries.remove(key);
      if (cached != null) {
        _entries[key] = cached;
        cached.shape.retain();
        assert(() {
          debugHits++;
          return true;
        }());
        return cached.shape;
      }
    }
    final retainedKey = retainedGlyphs?.key(span);
    final resource =
        retainedKey == null ? null : retainedGlyphs!.lookup(retainedKey);
    final shape = resource == null
        ? _TextShape.build(retainedKey?.toSpan() ?? span,
            onDispose: _active.remove,
            onUse: retainedKey == null
                ? null
                : (shape) => retainedGlyphs!
                    .remember(retainedKey, units, shape._resource))
        : _TextShape.retained(resource, onDispose: _active.remove);
    _active.add(shape);
    assert(() {
      if (resource == null) {
        debugBuilds++;
      } else {
        debugHits++;
      }
      return true;
    }());
    final weight = math.max(1, units);
    if (!shareable || weight > 65536) {
      return shape; // Caller owns the initial lease.
    }
    while (_entries.isNotEmpty &&
        (_entries.length >= 256 || _units + weight > 65536)) {
      final evicted = _entries.remove(_entries.keys.first)!;
      _units -= evicted.weight;
      evicted.shape.release(); // Committed users retain their own leases.
    }
    _entries[key] = (shape: shape, weight: weight);
    _units += weight;
    assert(() {
      debugPeakEntries = math.max(debugPeakEntries, _entries.length);
      return true;
    }());
    shape.retain(); // One cache lease and one caller lease.
    return shape;
  }

  // Paint is explicitly mutable; identity equality cannot snapshot its state.
  // Such text retains the uncached path and all existing paint capabilities.
  bool _canShare(InlineSpan span) {
    if (span is! TextSpan ||
        span.style?.foreground != null ||
        span.style?.background != null) {
      return false;
    }
    return span.children?.every(_canShare) ?? true;
  }

  void close() {
    if (_closed) return;
    _closed = true;
    for (final entry in _entries.values) {
      entry.shape.release();
    }
    _entries.clear();
    _units = 0;
  }

  void abort() {
    if (_closed) return;
    _closed = true;
    // Only called before any snapshot is published. Discarded proposal leases
    // cannot escape the failed composition; previous snapshots use other pools.
    for (final shape in _active.toList()) {
      shape.abort();
    }
    _entries.clear();
    _units = 0;
  }
}
