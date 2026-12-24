import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";

/// Sculptural dual speech-bubble emblem for Super Messenger, synchronized
/// path-for-path with `website/web/super_messenger_favicon.svg`.
class SuperMessengerLogoMark extends StatelessComponent {
  const SuperMessengerLogoMark({
    super.key,
    this.size = 32,
    this.gradientId = "sm-logo-bg",
  });

  final double size;
  final String gradientId;

  @override
  Component build(BuildContext context) {
    final dim = size.toStringAsFixed(size.truncateToDouble() == size ? 0 : 1);
    return span(
      classes: "sm-logo-mark",
      styles: Styles(raw: {"width": "${dim}px", "height": "${dim}px"}),
      [
        RawText(
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="$dim" height="$dim" aria-hidden="true"> '
          "<defs> "
          '<linearGradient id="$gradientId" x1="0%" y1="0%" x2="100%" y2="100%"> '
          '<stop offset="0%" stop-color="#34A8FF"/> '
          '<stop offset="100%" stop-color="#0071E3"/> '
          "</linearGradient> "
          "</defs> "
          '<rect x="2" y="2" width="60" height="60" rx="15" fill="url(#$gradientId)"/> '
          '<rect x="2.6" y="2.6" width="58.8" height="58.8" rx="14.4" fill="none" stroke="#FFFFFF" stroke-opacity="0.24" stroke-width="1.2"/> '
          '<rect x="26" y="13" width="25" height="19" rx="9.5" fill="#FFFFFF" fill-opacity="0.36"/> '
          '<path d="M23.5 22 H39.5 C46.4 22 51 26.7 51 33.2 C51 39.7 46.4 44.4 39.5 44.4 H24.5 C20.6 44.4 17.8 47.0 14.0 49.4 C13.0 50.0 11.9 49.0 12.6 47.9 C14.4 45.2 15.1 42.9 14.8 40.9 C13.0 38.9 12 36.2 12 33.2 C12 26.7 16.6 22 23.5 22 Z" fill="#FFFFFF"/> '
          "</svg>",
        ),
      ],
    );
  }
}

/// Brand wordmark pairing [SuperMessengerLogoMark] with tight-tracked display text.
class SuperMessengerWordmark extends StatelessComponent {
  const SuperMessengerWordmark({
    super.key,
    this.markSize = 28,
    this.fontSize = 18,
    this.gradientId = "sm-wordmark-bg",
  });

  final double markSize;
  final double fontSize;
  final String gradientId;

  @override
  Component build(BuildContext context) {
    final gap = (markSize * 0.34).toStringAsFixed(1);
    return span(
      classes: "sm-wordmark",
      styles: Styles(raw: {"gap": "${gap}px"}),
      [
        SuperMessengerLogoMark(size: markSize, gradientId: gradientId),
        span(
          classes: "sm-wordmark-text",
          styles: Styles(raw: {"font-size": "${fontSize}px"}),
          const [Component.text("Super Messenger")],
        ),
      ],
    );
  }
}
