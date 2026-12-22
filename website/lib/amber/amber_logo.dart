import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";

/// Sculpted asymmetric Baltic amber resin-crystal brand mark drawn with crisp inline SVG.
class AmberLogoMark extends StatelessComponent {
  const AmberLogoMark({
    super.key,
    this.size = 36,
    this.idPrefix = "amber",
    this.classes,
  });

  final double size;
  final String idPrefix;
  final String? classes;

  @override
  Component build(BuildContext context) {
    final p = idPrefix;
    final svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="$size" height="$size" fill="none" aria-hidden="true">
  <defs>
    <clipPath id="$p-silhouette">
      <path d="M53 6 C37 18 20 38 18 59 C16.5 75 30 89 48 94 C68 88 83.5 73 82 55 C81 44 79.5 36 77 30 C71 18 62 11 53 6 Z"/>
    </clipPath>
    <linearGradient id="$p-base" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#F59E0B"/>
      <stop offset="50%" stop-color="#C2550A"/>
      <stop offset="100%" stop-color="#6B2204"/>
    </linearGradient>
    <linearGradient id="$p-ul" x1="42.5" y1="4" x2="26" y2="66" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FEF3C7"/>
      <stop offset="46%" stop-color="#FBBF24"/>
      <stop offset="100%" stop-color="#E5820B"/>
    </linearGradient>
    <linearGradient id="$p-ur" x1="54" y1="6" x2="84" y2="41" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#EB8A0A"/>
      <stop offset="54%" stop-color="#C85D07"/>
      <stop offset="100%" stop-color="#9C3D06"/>
    </linearGradient>
    <linearGradient id="$p-ll" x1="39" y1="54" x2="26" y2="97" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#B34708"/>
      <stop offset="50%" stop-color="#812B06"/>
      <stop offset="100%" stop-color="#4B1504"/>
    </linearGradient>
    <linearGradient id="$p-lr" x1="46" y1="43" x2="87" y2="89" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FCD34D"/>
      <stop offset="44%" stop-color="#E67B09"/>
      <stop offset="100%" stop-color="#8A2E06"/>
    </linearGradient>
    <radialGradient id="$p-core" cx="53" cy="52" r="28" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FEF3C7" stop-opacity="0.19"/>
      <stop offset="48%" stop-color="#F59E0B" stop-opacity="0.08"/>
      <stop offset="100%" stop-color="#F59E0B" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="$p-crest" x1="54" y1="6" x2="42" y2="57" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FEF9C3" stop-opacity="0.3"/>
      <stop offset="50%" stop-color="#FEF3C7" stop-opacity="0.54"/>
      <stop offset="100%" stop-color="#FDE68A" stop-opacity="0.1"/>
    </linearGradient>
  </defs>
  <g clip-path="url(#$p-silhouette)">
    <path d="M53 6 C37 18 20 38 18 59 C16.5 75 30 89 48 94 C68 88 83.5 73 82 55 C81 44 79.5 36 77 30 C71 18 62 11 53 6 Z" fill="url(#$p-base)"/>
    <path d="M53 6 C37 18 20 38 18 59 C27 57 35 55.5 43 54 C46 48 52 44 54 35 C56 26 55.5 15 53 6 Z" fill="url(#$p-ul)"/>
    <path d="M53 6 C55.5 15 56 26 54 35 C62 33.5 70 31.8 77 30 C71 18 62 11 53 6 Z" fill="url(#$p-ur)"/>
    <path d="M18 59 C16.5 75 30 89 48 94 C41 79 39 62 43 54 C35 55.5 27 57 18 59 Z" fill="url(#$p-ll)"/>
    <path d="M54 35 C52 44 46 48 43 54 C39 62 41 79 48 94 C68 88 83.5 73 82 55 C81 44 79.5 36 77 30 C70 31.8 62 33.5 54 35 Z" fill="url(#$p-lr)"/>
    <circle cx="53" cy="52" r="28" fill="url(#$p-core)"/>
    <path d="M53.1 6.8 C55.5 15 56 26 54 35 C52 44 46 48 43 54" stroke="url(#$p-crest)" stroke-width="1.05" stroke-linecap="round"/>
  </g>
</svg>''';

    return span(
      classes: classes == null ? "am-logo-mark" : "am-logo-mark $classes",
      [RawText(svg)],
    );
  }
}

/// Horizontal lockup pairing [AmberLogoMark] with the refined Amber wordmark.
class AmberWordmark extends StatelessComponent {
  const AmberWordmark({
    super.key,
    this.markSize = 30,
    this.idPrefix = "amber",
    this.classes,
  });

  final double markSize;
  final String idPrefix;
  final String? classes;

  @override
  Component build(BuildContext context) {
    return span(
      classes: classes == null ? "am-wordmark" : "am-wordmark $classes",
      [
        AmberLogoMark(size: markSize, idPrefix: idPrefix),
        const span(classes: "am-wordmark-text", [Component.text("Amber")]),
      ],
    );
  }
}
