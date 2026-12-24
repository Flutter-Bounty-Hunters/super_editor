import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";

/// Super Docs twin-sheet geometric document emblem matching
/// `website/web/super_docs_favicon.svg` 1:1 on a 64x64 grid.
String superDocsLogoMarkSvg({int size = 30}) {
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="$size" height="$size" aria-hidden="true"> '
      '<rect x="6" y="10" width="40" height="50" rx="7" fill="#A8C7FA"/> '
      '<path d="M 23 4 L 44 4 L 58 18 L 58 49 Q 58 56 51 56 L 23 56 Q 16 56 16 49 L 16 11 Q 16 4 23 4 Z" fill="#1B6EF3"/> '
      '<path d="M 44 4 L 58 18 L 48 18 Q 44 18 44 14 Z" fill="#0B47B0"/> '
      '<line x1="24" y1="28" x2="50" y2="28" stroke="#FFFFFF" stroke-width="4.2" stroke-linecap="round"/> '
      '<line x1="24" y1="37" x2="50" y2="37" stroke="#FFFFFF" stroke-width="4.2" stroke-linecap="round"/> '
      '<line x1="24" y1="46" x2="41" y2="46" stroke="#FFFFFF" stroke-width="4.2" stroke-linecap="round"/> '
      "</svg>";
}

/// Super Docs emblem paired with its clean geometric wordmark.
class SuperDocsWordmark extends StatelessComponent {
  const SuperDocsWordmark({
    super.key,
    this.markSize = 30,
    this.classes,
  });

  final int markSize;
  final String? classes;

  @override
  Component build(BuildContext context) {
    return span(
      classes: classes == null ? "sd-wordmark" : "sd-wordmark $classes",
      [
        span(classes: "sd-wordmark-mark", [RawText(superDocsLogoMarkSvg(size: markSize))]),
        const span(classes: "sd-wordmark-text", [Component.text("Super Docs")]),
      ],
    );
  }
}
