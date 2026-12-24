import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";

/// Renders a seamlessly looping, muted, autoplaying HTML5 MP4 feature demo.
class LoopingFeatureVideo extends StatelessComponent {
  const LoopingFeatureVideo({
    super.key,
    required this.videoUrl,
    required this.aspectRatio,
    required this.semanticLabel,
    this.borderRadius = 12,
    this.maxHeight,
    this.backgroundColor,
    this.objectFit = "contain",
    this.classes,
  });

  final String videoUrl;
  final double aspectRatio;
  final String semanticLabel;
  final double borderRadius;
  final double? maxHeight;
  final String? backgroundColor;
  final String objectFit;
  final String? classes;

  @override
  Component build(BuildContext context) {
    final normalizedUrl = videoUrl.startsWith("/") ? videoUrl : "/$videoUrl";

    final frameStyle = <String, String>{
      "aspect-ratio": aspectRatio.toStringAsFixed(4),
      "border-radius": "${borderRadius}px",
      "max-height": ?maxHeight == null ? null : "${maxHeight}px",
      "background": ?backgroundColor,
    };

    return div(
      classes: classes == null ? "looping-video-frame" : "looping-video-frame $classes",
      styles: Styles(raw: frameStyle),
      [
        video(
          autoplay: true,
          loop: true,
          muted: true,
          preload: Preload.auto,
          styles: Styles(raw: {"object-fit": objectFit}),
          attributes: {
            "playsinline": "",
            "aria-label": semanticLabel,
          },
          [
            source(src: normalizedUrl, type: "video/mp4"),
          ],
        ),
      ],
    );
  }
}
