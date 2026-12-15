import "package:material_ui/material_ui.dart";
import "package:website/feather/feather_theme.dart";

/// Non-web / Dart VM widget-test placeholder matching the exact aspect ratio
/// and visual framing of [FeatherFeatureVideo] on Flutter Web.
class FeatherFeatureVideo extends StatelessWidget {
  const FeatherFeatureVideo({
    super.key,
    required this.videoUrl,
    required this.aspectRatio,
    this.semanticLabel,
    this.borderRadius = FeatherTheme.frameRadius,
    this.canvasColor = FeatherTheme.videoCanvas,
  });

  final String videoUrl;
  final double aspectRatio;
  final String? semanticLabel;
  final double borderRadius;
  final Color canvasColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: ColoredBox(
          color: canvasColor,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: FeatherTheme.accentSurface,
                        borderRadius: BorderRadius.circular(FeatherTheme.badgeRadius),
                        border: Border.all(color: FeatherTheme.accentBorder),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        size: 22,
                        color: FeatherTheme.accentText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      semanticLabel ?? "Feature demo preview",
                      textAlign: TextAlign.center,
                      style: FeatherTheme.sansStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: FeatherTheme.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
