import "package:material_ui/material_ui.dart";
import "package:website/super_docs/super_docs_theme.dart";

/// Non-web stub for [SuperDocsFeatureVideo] used in VM widget tests.
class SuperDocsFeatureVideo extends StatelessWidget {
  const SuperDocsFeatureVideo({
    super.key,
    required this.videoUrl,
    required this.aspectRatio,
    this.semanticLabel,
    this.borderRadius = SuperDocsTheme.frameRadius,
    this.canvasColor = SuperDocsTheme.videoCanvas,
  });

  final String videoUrl;
  final double aspectRatio;
  final String? semanticLabel;
  final double borderRadius;
  final Color canvasColor;

  @override
  Widget build(BuildContext context) {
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
                      color: SuperDocsTheme.accentSurface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: SuperDocsTheme.accentContainer,
                      ),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      size: 26,
                      color: SuperDocsTheme.accent,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      semanticLabel ?? videoUrl,
                      textAlign: TextAlign.center,
                      style: SuperDocsTheme.sansStyle(
                        fontSize: 13,
                        color: SuperDocsTheme.inkMuted,
                      ),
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
