import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";

/// Traditional vector identity mark and horizontal wordmark for Spindle.
class SpindleLogo extends StatelessComponent {
  const SpindleLogo({
    super.key,
    this.iconSize = 32,
    this.onDark = false,
  });

  final int iconSize;
  final bool onDark;

  @override
  Component build(BuildContext context) {
    return span(
      classes: onDark ? "sp-logo sp-logo-dark" : "sp-logo",
      [
        SpindleLogoMark(size: iconSize, onDark: onDark),
        const span(classes: "sp-logo-wordmark", [Component.text("Spindle")]),
      ],
    );
  }
}

/// Standalone geometric emblem matching `website/web/spindle_favicon.svg`.
class SpindleLogoMark extends StatelessComponent {
  const SpindleLogoMark({
    super.key,
    this.size = 32,
    this.onDark = false,
  });

  final int size;
  final bool onDark;

  @override
  Component build(BuildContext context) {
    final bgColor = onDark ? "#4F46E5" : "#1F1B54";

    return span(
      classes: "sp-logo-mark",
      styles: Styles(raw: {"width": "${size}px", "height": "${size}px"}),
      [
        RawText(
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="$size" height="$size" aria-hidden="true"> '
          '<rect x="2" y="2" width="60" height="60" rx="15" fill="$bgColor"/> '
          '<path d="M28.5 32L36.5 32A7.25 7.25 0 0 1 36.5 46.5L22.5 46.5" stroke="#2EE6A6" stroke-width="7.5" stroke-linecap="round" stroke-linejoin="round" fill="none"/> '
          '<path d="M27.5 32L34.5 32" stroke="$bgColor" stroke-width="11.2" stroke-linecap="round" fill="none"/> '
          '<path d="M41.5 17.5L27.5 17.5A7.25 7.25 0 0 0 27.5 32L34.5 32" stroke="#FFFFFF" stroke-width="7.5" stroke-linecap="round" stroke-linejoin="round" fill="none"/> '
          "</svg>",
        ),
      ],
    );
  }
}

/// Renders a crisp inline SVG icon by semantic identifier for the Spindle page.
Component spindleIcon(String iconId, {int size = 21}) {
  final pathMarkup = switch (iconId) {
    "bolt" => '<polygon points="13 2 4 14 11.5 14 10.5 22 20 10 12.5 10 13 2"/>',
    "hub" =>
      '<circle cx="12" cy="12" r="3"/><circle cx="19" cy="5" r="2"/><circle cx="5" cy="6" r="2"/> '
          '<circle cx="19" cy="19" r="2"/><circle cx="5" cy="18" r="2"/> '
          '<line x1="14.2" y1="9.8" x2="17.5" y2="6.5"/> '
          '<line x1="9.6" y1="10.2" x2="6.7" y2="7.5"/> '
          '<line x1="14.2" y1="14.2" x2="17.5" y2="17.5"/> '
          '<line x1="9.6" y1="13.8" x2="6.7" y2="16.5"/>',
    "forum" =>
      '<path d="M21 11.5a7.5 7.5 0 0 1-7.5 7.5H6l-3 2.5V11.5a7.5 7.5 0 0 1 7.5-7.5h3A7.5 7.5 0 0 1 21 11.5Z"/>',
    "sparkles" =>
      '<path d="M12 3l1.8 4.2L18 9l-4.2 1.8L12 15l-1.8-4.2L6 9l4.2-1.8L12 3Z"/> '
          '<path d="M5 17l.9 2.1L8 20l-2.1.9L5 23l-.9-2.1L2 20l2.1-.9L5 17Z"/> '
          '<path d="M19 15l.7 1.6L21.3 17.3l-1.6.7L19 19.6l-.7-1.6-1.6-.7 1.6-.7L19 15Z"/>',
    "table" =>
      '<rect x="3" y="4" width="18" height="16" rx="2"/> '
          '<line x1="3" y1="9.5" x2="21" y2="9.5"/> '
          '<line x1="9" y1="9.5" x2="9" y2="20"/> '
          '<line x1="15" y1="9.5" x2="15" y2="20"/>',
    "at" =>
      '<circle cx="12" cy="12" r="4"/> '
          '<path d="M16 8v5a3 3 0 0 0 6 0v-1a10 10 0 1 0-3.92 7.94"/>',
    "link" =>
      '<path d="M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71"/> '
          '<path d="M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71"/>',
    "edit-note" =>
      '<path d="M4 6h12"/><path d="M4 11h12"/><path d="M4 16h7"/> '
          '<path d="M16.5 14.5l3 3-5.5 5.5H11v-3l5.5-5.5Z"/>',
    "layers" =>
      '<polygon points="12 3 3 8 12 13 21 8 12 3"/> '
          '<polyline points="3 13 12 18 21 13"/> '
          '<polyline points="3 17.5 12 22.5 21 17.5"/>',
    "code" => '<polyline points="8 7 3 12 8 17"/><polyline points="16 7 21 12 16 17"/>',
    "package" =>
      '<path d="M21 8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16Z"/> '
          '<polyline points="3.27 6.96 12 12.01 20.73 6.96"/><line x1="12" y1="22.08" x2="12" y2="12"/>',
    "check" => '<polyline points="20 6 9 17 4 12"/>',
    "arrow-down" => '<line x1="12" y1="5" x2="12" y2="19"/><polyline points="18 13 12 19 6 13"/>',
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
