import "package:meta/meta.dart";

/// A range of characters in a string of text, based on Flutter's `TextRange`.
///
/// This was copied from Flutter so that attributed_text could be distributed
/// as a Dart package, instead of a Flutter package.
///
/// Whether the character at [end] is part of the range depends on the API that
/// receives or returns the range. Most attributed_text APIs, such as
/// `AttributedText.addAttribution()`, treat [end] as inclusive. APIs that copy
/// text, such as `AttributedText.copyTextInRange()` and
/// `AttributedText.substringInRange()`, as well as [isCollapsed], [textAfter],
/// and [textInside], treat [end] as exclusive. Check the documentation of the API
/// that you're using.
@immutable
class SpanRange {
  /// A span range that contains nothing and is not in the text.
  static const empty = SpanRange(-1, -1);

  /// Creates a span range.
  ///
  /// The [start] and [end] arguments must not be null. Both the [start] and
  /// [end] must either be greater than or equal to zero or both exactly -1.
  ///
  /// Instead of creating an empty span range, consider using the [empty]
  /// constant.
  const SpanRange(
    this.start,
    this.end,
  )   : assert(start >= -1, "SpanRange start must be >= -1, but it was $start"),
        assert(end >= -1, "SpanRange end must be >= -1, but it was $end");

  /// A span range that starts and ends at offset.
  ///
  /// The [offset] argument must be non-null and greater than or equal to -1.
  const SpanRange.collapsed(int offset)
      : assert(offset >= -1, "SpanRange offset must be >= -1, but it was $offset"),
        start = offset,
        end = offset;

  /// The index of the first character in the range.
  ///
  /// If [start] and [end] are both -1, the text range is empty.
  final int start;

  /// The index of the last character in the range, or the next index after the
  /// range, depending on the API that uses this range. See [SpanRange] for details.
  ///
  /// If [start] and [end] are both -1, the text range is empty.
  final int end;

  /// Whether this range represents a valid position in the text.
  bool get isValid => start >= 0 && end >= 0;

  /// Whether this range is empty (but still potentially placed inside the text).
  bool get isCollapsed => start == end;

  /// Whether the start of this range precedes the end.
  bool get isNormalized => end >= start;

  /// The text before this range.
  String textBefore(String text) {
    assert(isNormalized, "SpanRange must be normalized (end >= start), but it was $this");
    return text.substring(0, start);
  }

  /// The text after this range.
  String textAfter(String text) {
    assert(isNormalized, "SpanRange must be normalized (end >= start), but it was $this");
    return text.substring(end);
  }

  /// The text inside this range.
  String textInside(String text) {
    assert(isNormalized, "SpanRange must be normalized (end >= start), but it was $this");
    return text.substring(start, end);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SpanRange && other.start == start && other.end == end;
  }

  @override
  int get hashCode => start.hashCode ^ end.hashCode;

  @override
  String toString() => "SpanRange(start: $start, end: $end)";
}
