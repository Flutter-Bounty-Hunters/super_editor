import "package:material_ui/material_ui.dart";
import "package:website/super_messenger/super_messenger_theme.dart";

/// Deterministic VM-test placeholder matching [SuperMessengerFeatureVideo]'s exact
/// aspect ratio, canvas color, and corner geometry.
class SuperMessengerFeatureVideo extends StatelessWidget {
  const SuperMessengerFeatureVideo({
    super.key,
    required this.videoUrl,
    required this.aspectRatio,
    this.semanticLabel,
    this.borderRadius = SuperMessengerTheme.frameRadius,
    this.canvasColor = SuperMessengerTheme.videoCanvas,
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
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: SuperMessengerTheme.surfaceBento,
                borderRadius: BorderRadius.circular(SuperMessengerTheme.pillRadius),
                border: Border.all(color: SuperMessengerTheme.hairline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.play_circle_outline_rounded,
                    size: 18,
                    color: SuperMessengerTheme.accent,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      semanticLabel ?? "Feature demo",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SuperMessengerTheme.sansStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: SuperMessengerTheme.inkMuted,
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
