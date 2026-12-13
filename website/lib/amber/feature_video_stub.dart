import "package:material_ui/material_ui.dart";
import "package:website/amber/amber_theme.dart";

/// Non-web stub for [AmberFeatureVideo] used by VM tests and static analysis.
class AmberFeatureVideo extends StatelessWidget {
  const AmberFeatureVideo({
    super.key,
    required this.videoUrl,
    required this.aspectRatio,
    this.semanticLabel,
    this.borderRadius = 16,
  });

  final String videoUrl;
  final double aspectRatio;
  final String? semanticLabel;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: ColoredBox(
          color: AmberTheme.videoCanvas,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.play_circle_outline_rounded,
                    size: 36,
                    color: AmberTheme.accentText,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    semanticLabel ?? videoUrl,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AmberTheme.faintInk,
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
