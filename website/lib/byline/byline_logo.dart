import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";

/// Traditional architectural print-colophon brand mark for Byline.
///
/// Exact vector parity with `website/web/byline_favicon.svg`:
/// - Crisp solid ink colophon tile (`#191919`, `rx = 12` on a `64x64` grid)
/// - High-contrast newsprint cream (`#F7F4ED`) architectural "B" stem & bowls
/// - Signature editorial green (`#1A8917`) baseline byline rule
String bylineLogoMarkSvg({int size = 30}) {
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="$size" height="$size" aria-hidden="true"> '
      '<rect x="2" y="2" width="60" height="60" rx="12" fill="#191919"/> '
      '<rect x="16" y="14" width="8.5" height="36" rx="1.5" fill="#F7F4ED"/> '
      '<path d="M24.5 14 H36.5 C43.2 14 47.5 17.6 47.5 22.8 C47.5 26.8 44.8 29.6 40.4 30.8 C45.8 31.8 49 35.4 49 40.6 C49 46.4 44.2 50 36.8 50 H24.5 V42.2 H35.6 C38.9 42.2 40.6 40.8 40.6 38.6 C40.6 36.3 38.8 34.9 35.4 34.9 H24.5 V27.6 H34.6 C37.8 27.6 39.4 26.3 39.4 24.3 C39.4 22.2 37.8 21.1 34.6 21.1 H24.5 Z" fill="#F7F4ED"/> '
      '<rect x="16" y="53.5" width="32" height="3.5" rx="1.75" fill="#1A8917"/> '
      "</svg>";
}

/// Editorial wordmark pairing the Byline colophon emblem with Byline's serif masthead.
class BylineWordmark extends StatelessComponent {
  const BylineWordmark({
    super.key,
    this.iconSize = 30,
    this.classes,
  });

  final int iconSize;
  final String? classes;

  @override
  Component build(BuildContext context) {
    return span(
      classes: classes == null ? "by-wordmark" : "by-wordmark $classes",
      [
        span(classes: "by-wordmark-mark", [RawText(bylineLogoMarkSvg(size: iconSize))]),
        const span(classes: "by-wordmark-text", [Component.text("Byline")]),
      ],
    );
  }
}
