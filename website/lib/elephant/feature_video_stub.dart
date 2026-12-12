import "package:material_ui/material_ui.dart";
import "package:website/elephant/elephant_theme.dart";

/// Non-web stub for [LoopingFeatureVideo] used by VM tests and static analysis.
class LoopingFeatureVideo extends StatelessWidget {
  const LoopingFeatureVideo({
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
          color: ElephantTheme.canvas,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.play_circle_outline_rounded,
                  size: 36,
                  color: ElephantTheme.accent,
                ),
                const SizedBox(height: 8),
                Text(
                  semanticLabel ?? videoUrl,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: ElephantTheme.secondaryInk,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
