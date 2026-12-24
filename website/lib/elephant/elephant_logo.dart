import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";

/// Minimalist geometric Elephant mascot mark drawn with crisp inline SVG paths.
class ElephantLogoMark extends StatelessComponent {
  const ElephantLogoMark({
    super.key,
    this.size = 36,
    this.color = "#DD4C4F",
    this.eyeColor = "#FFFFFF",
    this.classes,
  });

  final double size;
  final String color;
  final String eyeColor;
  final String? classes;

  @override
  Component build(BuildContext context) {
    final svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="$size" height="$size" aria-hidden="true">
  <path fill="$color" d="M31 22 C15 14, 3 25, 5 44 C7 61, 18 70, 31 63 Z"/>
  <path fill="$color" d="M69 22 C85 14, 97 25, 95 44 C93 61, 82 70, 69 63 Z"/>
  <path fill="$eyeColor" fill-opacity="0.22" d="M27 30 C18 27, 13 35, 14 46 C15 55, 22 58, 27 54 Z"/>
  <path fill="$eyeColor" fill-opacity="0.22" d="M73 30 C82 27, 87 35, 86 46 C85 55, 78 58, 73 54 Z"/>
  <path fill="$color" d="M50 14 C68 14, 77 26, 75 45 C74 57, 68 65, 59 67 C58 75, 60 79, 66 79 C71 79, 73 74, 71 70 C70 67, 74 65, 77 68 C82 74, 79 87, 67 89 C52 91, 44 82, 43 68 C32 65, 26 57, 25 45 C23 26, 32 14, 50 14 Z"/>
  <path fill="$eyeColor" d="M39 58 C34 62, 31 67, 33 72 C36 71, 40 66, 42 61 Z"/>
  <path fill="$eyeColor" d="M61 58 C66 62, 69 67, 67 72 C64 71, 60 66, 58 61 Z"/>
  <circle cx="39.5" cy="43" r="3.6" fill="$eyeColor"/>
  <circle cx="60.5" cy="43" r="3.6" fill="$eyeColor"/>
</svg>''';

    return span(
      classes: classes == null ? "el-logo-mark" : "el-logo-mark $classes",
      [RawText(svg)],
    );
  }
}

/// Horizontal lockup pairing [ElephantLogoMark] with the bold Elephant wordmark.
class ElephantWordmark extends StatelessComponent {
  const ElephantWordmark({
    super.key,
    this.markSize = 32,
    this.classes,
  });

  final double markSize;
  final String? classes;

  @override
  Component build(BuildContext context) {
    return span(
      classes: classes == null ? "el-wordmark" : "el-wordmark $classes",
      [
        ElephantLogoMark(size: markSize),
        const span(classes: "el-wordmark-text", [Component.text("Elephant")]),
      ],
    );
  }
}
