import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";

/// Minimal geometric prism monogram for Elemental — 3 restrained tonal planes
/// forming a clean architectural "E" silhouette legible down to 16 px favicon scale.
///
/// Kept in exact vector parity with `website/web/elemental_favicon.svg`.
class ElementalLogoMark extends StatelessComponent {
  const ElementalLogoMark({
    super.key,
    this.size = 28,
  });

  final double size;

  @override
  Component build(BuildContext context) {
    final dim = size.toStringAsFixed(size.truncateToDouble() == size ? 0 : 1);
    return span(
      classes: "eg-logo-mark",
      styles: Styles(raw: {"width": "${dim}px", "height": "${dim}px"}),
      [
        RawText(
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="$dim" height="$dim" fill="none" aria-hidden="true"> '
          '<path d="M14 16 L25 10 L25 42 L52 42 L46 54 L14 54 Z" fill="#0F766E"/> '
          '<path d="M28 10 L52 10 L46 21 L28 21 Z" fill="#14B8A6"/> '
          '<path d="M28 26.5 L46 26.5 L41 36.5 L28 36.5 Z" fill="#38BDF8"/> '
          "</svg>",
        ),
      ],
    );
  }
}

/// Brand mark + wordmark lockup for Elemental.
class ElementalWordmark extends StatelessComponent {
  const ElementalWordmark({
    super.key,
    this.markSize = 26,
    this.fontSize = 19,
  });

  final double markSize;
  final double fontSize;

  @override
  Component build(BuildContext context) {
    final gap = (markSize * 0.34).toStringAsFixed(1);
    return span(
      classes: "eg-wordmark",
      styles: Styles(raw: {"gap": "${gap}px"}),
      [
        ElementalLogoMark(size: markSize),
        span(
          classes: "eg-wordmark-text",
          styles: Styles(raw: {"font-size": "${fontSize}px"}),
          const [Component.text("Elemental")],
        ),
      ],
    );
  }
}
