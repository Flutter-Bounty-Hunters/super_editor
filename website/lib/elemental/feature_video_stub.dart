import "package:material_ui/material_ui.dart";
import "package:website/elemental/elemental_theme.dart";

/// Deterministic VM/test placeholder matching the web video player's aspect ratio and styling.
class ElementalFeatureVideo extends StatelessWidget {
  const ElementalFeatureVideo({
    super.key,
    required this.videoUrl,
    required this.aspectRatio,
    this.semanticLabel,
    this.borderRadius = ElementalTheme.videoRadius,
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
        child: DecoratedBox(
          decoration: const BoxDecoration(color: ElementalTheme.videoCanvas),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: ElementalTheme.inverseCard,
                    shape: BoxShape.circle,
                    border: Border.all(color: ElementalTheme.inverseOutline),
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: ElementalTheme.accentBright,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 10),
                Semantics(
                  label: semanticLabel ?? "Feature preview",
                  child: const Text(
                    "Looping feature demo",
                    style: TextStyle(
                      fontFamily: ElementalTheme.fontFamily,
                      fontSize: 13,
                      color: ElementalTheme.inverseMutedInk,
                    ),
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
