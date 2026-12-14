import "package:material_ui/material_ui.dart";
import "package:website/byline/byline_theme.dart";

/// Non-web stub for [BylineFeatureVideo] used in VM widget tests.
class BylineFeatureVideo extends StatelessWidget {
  const BylineFeatureVideo({
    super.key,
    required this.videoUrl,
    required this.aspectRatio,
    this.semanticLabel,
    this.borderRadius = BylineTheme.frameRadius,
    this.canvasColor = BylineTheme.videoCanvas,
  });

  final String videoUrl;
  final double aspectRatio;
  final String? semanticLabel;
  final double borderRadius;
  final Color canvasColor;

  @override
  Widget build(BuildContext context) {
    final isDark = canvasColor.computeLuminance() < 0.2;
    return Semantics(
      label: semanticLabel ?? "Feature demo video",
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: ColoredBox(
            color: canvasColor,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF2A2A2A) : BylineTheme.canvas,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? BylineTheme.darkHairline : BylineTheme.hairlineStrong,
                      ),
                    ),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      size: 26,
                      color: isDark ? BylineTheme.darkBandInk : BylineTheme.inkStrong,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    semanticLabel ?? videoUrl,
                    textAlign: TextAlign.center,
                    style: BylineTheme.sansStyle(
                      fontSize: 13,
                      color: isDark ? BylineTheme.darkBandMuted : BylineTheme.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
