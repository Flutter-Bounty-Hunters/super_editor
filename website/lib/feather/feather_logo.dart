import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";

/// Crisp vector Feather emblem + geometric wordmark.
class FeatherLogo extends StatelessComponent {
  const FeatherLogo({
    super.key,
    this.iconSize = 30,
    this.onDark = false,
    this.showVersionBadge = false,
  });

  final int iconSize;
  final bool onDark;
  final bool showVersionBadge;

  @override
  Component build(BuildContext context) {
    return span(
      classes: onDark ? "ft-logo ft-logo-dark" : "ft-logo",
      [
        FeatherLogoMark(size: iconSize, onDark: onDark),
        const span(classes: "ft-logo-wordmark", [Component.text("Feather")]),
        if (showVersionBadge) const span(classes: "ft-logo-version", [Component.text("v2.0")]),
      ],
    );
  }
}

/// Standalone vector Feather plume mark matching `website/web/feather_favicon.svg`.
class FeatherLogoMark extends StatelessComponent {
  const FeatherLogoMark({
    super.key,
    this.size = 32,
    this.onDark = false,
  });

  final int size;
  final bool onDark;

  @override
  Component build(BuildContext context) {
    final tileFill = onDark ? "#26283E" : "#1D1E30";
    final tileStroke = onDark ? ' stroke="#343752" stroke-width="1.5"' : "";

    return span(
      classes: "ft-logo-mark",
      styles: Styles(raw: {"width": "${size}px", "height": "${size}px"}),
      [
        RawText(
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="$size" height="$size" aria-hidden="true"> '
          '<rect x="2" y="2" width="60" height="60" rx="14" fill="$tileFill"$tileStroke/> '
          '<path d="M50 13 C42 13 33 16 26 23 L31 25 L22.5 27.5 C17.5 33 15 40 15 47 L48 15 Z" fill="#2DD4BF"/> '
          '<path d="M50 13 C50 22 46.5 31.5 39 39 L35 36.5 L36 42 C30.5 46.5 23 48 15 47 L48 15 Z" fill="#0D9488"/> '
          '<line x1="13.5" y1="50.5" x2="44.5" y2="19.5" stroke="#FFFFFF" stroke-width="2.8" stroke-linecap="round"/> '
          "</svg>",
        ),
      ],
    );
  }
}

/// Renders a crisp inline SVG icon by semantic identifier for the Feather page.
Component featherIcon(String iconId, {int size = 21}) {
  final pathMarkup = switch (iconId) {
    "tune" =>
      '<line x1="4" y1="6" x2="20" y2="6"/><circle cx="9" cy="6" r="2" fill="currentColor"/> '
          '<line x1="4" y1="12" x2="20" y2="12"/><circle cx="15" cy="12" r="2" fill="currentColor"/> '
          '<line x1="4" y1="18" x2="20" y2="18"/><circle cx="10" cy="18" r="2" fill="currentColor"/>',
    "quilt" =>
      '<rect x="3" y="4" width="6" height="16" rx="1.5"/> '
          '<rect x="11" y="4" width="10" height="7" rx="1.5"/> '
          '<rect x="11" y="13" width="4.5" height="7" rx="1.5"/> '
          '<rect x="17.5" y="13" width="3.5" height="7" rx="1.5"/>',
    "layers" =>
      '<polygon points="12 3 3 8 12 13 21 8 12 3"/> '
          '<polyline points="3 13 12 18 21 13"/> '
          '<polyline points="3 17.5 12 22.5 21 17.5"/>',
    "dashboard" =>
      '<rect x="3" y="3" width="7.5" height="7.5" rx="1.5"/> '
          '<rect x="13.5" y="3" width="7.5" height="7.5" rx="1.5"/> '
          '<rect x="3" y="13.5" width="7.5" height="7.5" rx="1.5"/> '
          '<line x1="17.25" y1="13.5" x2="17.25" y2="21"/> '
          '<line x1="13.5" y1="17.25" x2="21" y2="17.25"/>',
    "keyboard" =>
      '<rect x="2.5" y="5.5" width="19" height="13" rx="2"/> '
          '<line x1="6.5" y1="9.5" x2="6.51" y2="9.5"/> '
          '<line x1="10" y1="9.5" x2="10.01" y2="9.5"/> '
          '<line x1="13.5" y1="9.5" x2="13.51" y2="9.5"/> '
          '<line x1="17" y1="9.5" x2="17.01" y2="9.5"/> '
          '<line x1="7.5" y1="14.5" x2="16.5" y2="14.5"/>',
    "translate" =>
      '<path d="M4 6h10"/><path d="M9 4v2"/><path d="M6 6c0 4 2.5 7 6 8.5"/> '
          '<path d="M12 6c-.5 3.5-3 6.8-7 8.5"/> '
          '<path d="M13 20l3.5-9 3.5 9"/><path d="M14.2 17.2h4.6"/>',
    "functions" => '<polyline points="18 5 7 5 14 12 7 19 18 19"/>',
    "data-object" =>
      '<path d="M8 4H6a2 2 0 0 0-2 2v3a2 2 0 0 1-2 2 2 2 0 0 1 2 2v5a2 2 0 0 0 2 2h2"/> '
          '<path d="M16 4h2a2 2 0 0 1 2 2v3a2 2 0 0 0 2 2 2 2 0 0 0-2 2v5a2 2 0 0 1-2 2h-2"/>',
    "bolt" => '<polygon points="13 2 4 14 11.5 14 10.5 22 20 10 12.5 10 13 2"/>',
    "code" => '<polyline points="8 7 3 12 8 17"/><polyline points="16 7 21 12 16 17"/>',
    "package" =>
      '<path d="M21 8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16Z"/> '
          '<polyline points="3.27 6.96 12 12.01 20.73 6.96"/><line x1="12" y1="22.08" x2="12" y2="12"/>',
    "forum" =>
      '<path d="M21 11.5a7.5 7.5 0 0 1-7.5 7.5H6l-3 2.5V11.5a7.5 7.5 0 0 1 7.5-7.5h3A7.5 7.5 0 0 1 21 11.5Z"/>',
    "south" => '<line x1="12" y1="5" x2="12" y2="19"/><polyline points="18 13 12 19 6 13"/>',
    "menu" =>
      '<line x1="4" y1="7" x2="20" y2="7"/><line x1="4" y1="12" x2="20" y2="12"/><line x1="4" y1="17" x2="20" y2="17"/>',
    "close" => '<line x1="6" y1="6" x2="18" y2="18"/><line x1="18" y1="6" x2="6" y2="18"/>',
    _ => '<circle cx="12" cy="12" r="4"/>',
  };

  return RawText(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="$size" height="$size" '
    'fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
    "$pathMarkup</svg>",
  );
}
