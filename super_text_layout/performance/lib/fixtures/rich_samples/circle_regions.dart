import 'dart:math' as math;
import 'package:flutter/painting.dart';
import 'package:super_text_layout/experimental_flow.dart';

/// Adapted from the pinned Pretext editorial circleIntervalForBand helper.
/// The full vertical line band participates, so glyphs cannot enter the circle.
class SampleCircleRegions extends FlowRegionProvider {
  const SampleCircleRegions(this.center,
      {this.radius = 44, this.horizontalPadding = 8, this.verticalPadding = 4});
  final Offset center;
  final double radius, horizontalPadding, verticalPadding;
  @override
  FlowLineSpace spaceFor(
      {required double top, required double height, required double width}) {
    final a = top - verticalPadding, b = top + height + verticalPadding;
    if (a >= center.dy + radius || b <= center.dy - radius) {
      return FlowLineSpace([Rect.fromLTWH(0, top, width, height)]);
    }
    final dy = center.dy >= a && center.dy <= b
        ? 0.0
        : center.dy < a
            ? a - center.dy
            : center.dy - b;
    final dx = math.sqrt(math.max(0, radius * radius - dy * dy));
    final left = (center.dx - dx - horizontalPadding).clamp(0.0, width);
    final right = (center.dx + dx + horizontalPadding).clamp(0.0, width);
    return FlowLineSpace([
      if (left > 0) Rect.fromLTRB(0, top, left, top + height),
      if (right < width) Rect.fromLTRB(right, top, width, top + height),
    ], nextTop: center.dy + radius + verticalPadding);
  }
}
