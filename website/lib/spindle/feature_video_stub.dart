import "package:material_ui/material_ui.dart";
import "package:website/spindle/spindle_theme.dart";

/// Deterministic VM-test stub for [SpindleFeatureVideo].
class SpindleFeatureVideo extends StatelessWidget {
  const SpindleFeatureVideo({
    super.key,
    required this.videoUrl,
    required this.aspectRatio,
    this.semanticLabel,
    this.borderRadius = SpindleTheme.frameRadius,
    this.canvasColor = SpindleTheme.videoCanvas,
  });

  final String videoUrl;
  final double aspectRatio;
  final String? semanticLabel;
  final double borderRadius;
  final Color canvasColor;

  @override
  Widget build(BuildContext context) {
    final filename = videoUrl.split("/").last;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: ColoredBox(
          color: canvasColor,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFFFFF),
                  Color(0xFFF6F6FC),
                ],
              ),
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: SpindleTheme.accentSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: SpindleTheme.accent,
                        size: 26,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      semanticLabel ?? filename,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: SpindleTheme.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SpindleTheme.inkPrimary,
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
