part of 'flow.dart';

class _TextStyleKey {
  _TextStyleKey(TextStyle value)
      : style = value.copyWith(
            fontFamilyFallback: value.fontFamilyFallback == null
                ? null
                : List.unmodifiable(value.fontFamilyFallback!),
            fontFeatures: value.fontFeatures == null
                ? null
                : List.unmodifiable(value.fontFeatures!),
            fontVariations: value.fontVariations == null
                ? null
                : List.unmodifiable(value.fontVariations!),
            shadows: value.shadows == null
                ? null
                : List.unmodifiable(value.shadows!)) {
    _hash = style.hashCode;
  }
  final TextStyle style;
  // Immutable encoded styles can be reused without retaining glyph resources.
  late final ui.ParagraphStyle paragraphStyle = style.getParagraphStyle(
      textAlign: TextAlign.start, textDirection: TextDirection.ltr);
  late final ui.TextStyle textStyle = style.getTextStyle();
  late final int _hash;
  @override
  int get hashCode => _hash;
  @override
  bool operator ==(Object other) =>
      other is _TextStyleKey && style == other.style;
}

/// Bounded, owner-free style snapshots. Stored map keys never retain mutable lists.
class _TextStyleKeys {
  final _entries = <TextStyle, _TextStyleKey>{};

  _TextStyleKey key(TextStyle style) {
    final cached = _entries[style];
    if (cached != null) return cached;
    if (_entries.length >= 64) _entries.remove(_entries.keys.first);
    final key = _TextStyleKey(style);
    _entries[key.style] = key;
    return key;
  }

  void clear() => _entries.clear();
}

// More complex/custom styles keep their existing structural cache keys. This
// fast path never snapshots mutable Paint or caller-owned lists during layout.
bool _fastTextStyle(TextStyle style) =>
    style.runtimeType == TextStyle &&
    style.foreground == null &&
    style.background == null &&
    style.fontFamilyFallback == null &&
    style.fontFeatures == null &&
    style.fontVariations == null &&
    style.shadows == null;

/// Snapshots just the immutable shaping inputs, excluding owners and placement.
/// Copying style lists prevents caller mutation from corrupting retained keys.
class _MeasuredSpanKey {
  _MeasuredSpanKey(this.text, this.style, this.children, this.locale)
      : _hash = Object.hash(text, style, Object.hashAll(children), locale);
  final String? text;
  final _TextStyleKey? style;
  final List<_MeasuredSpanKey> children;
  final ui.Locale? locale;
  final int _hash;
  static _MeasuredSpanKey? from(InlineSpan span, _TextStyleKeys styles) {
    if (span is! TextSpan ||
        span.runtimeType != TextSpan ||
        (span.style != null && span.style.runtimeType != TextStyle) ||
        span.style?.foreground != null ||
        span.style?.background != null) {
      return null;
    }
    final children = <_MeasuredSpanKey>[];
    for (final child in span.children ?? const <InlineSpan>[]) {
      final key = from(child, styles);
      if (key == null) return null;
      children.add(key);
    }
    return _MeasuredSpanKey(
        span.text,
        span.style == null ? null : styles.key(span.style!),
        children,
        span.locale);
  }

  TextSpan toSpan() => TextSpan(
      text: text,
      style: style?.style,
      locale: locale,
      children:
          children.isEmpty ? null : children.map((c) => c.toSpan()).toList());
  @override
  int get hashCode => _hash;
  @override
  bool operator ==(Object other) {
    if (other is! _MeasuredSpanKey ||
        text != other.text ||
        style != other.style ||
        locale != other.locale ||
        children.length != other.children.length) {
      return false;
    }
    for (var i = 0; i < children.length; i++) {
      if (children[i] != other.children[i]) return false;
    }
    return true;
  }
}

/// Decoration topology is local to a text group: identities distinguish shared
/// padding within that group without retaining a render participant across frames.
class _MeasuredRunKey {
  _MeasuredRunKey(this.span, this.padding)
      : _hash = Object.hash(span, Object.hashAll(padding));
  final _MeasuredSpanKey span;
  final List<Object> padding;
  final int _hash;
  @override
  int get hashCode => _hash;
  @override
  bool operator ==(Object other) {
    if (other is! _MeasuredRunKey ||
        span != other.span ||
        padding.length != other.padding.length) {
      return false;
    }
    for (var i = 0; i < padding.length; i++) {
      if (padding[i] != other.padding[i]) return false;
    }
    return true;
  }
}
