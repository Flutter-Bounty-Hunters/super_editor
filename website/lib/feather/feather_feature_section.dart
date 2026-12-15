import "package:material_ui/material_ui.dart";
import "package:website/feather/feather_features_data.dart";
import "package:website/feather/feather_theme.dart";
import "package:website/feather/feature_video.dart";

/// Replicates CSS `text-wrap: balance` deterministically in Flutter so display,
/// chapter, and feature headings avoid awkward single-word orphan lines.
class FeatherBalancedHeading extends StatelessWidget {
  const FeatherBalancedHeading({
    super.key,
    required this.text,
    required this.style,
    this.textAlign = TextAlign.start,
  });

  final String text;
  final TextStyle style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        if (!maxWidth.isFinite || maxWidth <= 0 || text.contains("\n")) {
          return Text(text, style: style, textAlign: textAlign);
        }

        final singleLinePainter = TextPainter(
          text: TextSpan(text: text, style: style),
          textAlign: textAlign,
          textDirection: textDirection,
          textScaler: textScaler,
        )..layout();

        if (singleLinePainter.width <= maxWidth) {
          return Text(text, style: style, textAlign: textAlign);
        }

        final fullPainter = TextPainter(
          text: TextSpan(text: text, style: style),
          textAlign: textAlign,
          textDirection: textDirection,
          textScaler: textScaler,
        )..layout(maxWidth: maxWidth);

        final targetLines = fullPainter.computeLineMetrics().length;
        if (targetLines <= 1) {
          return Text(text, style: style, textAlign: textAlign);
        }

        var low = maxWidth * 0.45;
        var high = maxWidth;
        for (var i = 0; i < 12; i++) {
          final mid = (low + high) * 0.5;
          final probe = TextPainter(
            text: TextSpan(text: text, style: style),
            textAlign: textAlign,
            textDirection: textDirection,
            textScaler: textScaler,
          )..layout(maxWidth: mid);

          if (probe.computeLineMetrics().length <= targetLines) {
            high = mid;
          } else {
            low = mid;
          }
        }

        final align = switch (textAlign) {
          TextAlign.center => Alignment.center,
          TextAlign.right || TextAlign.end => Alignment.centerRight,
          _ => Alignment.centerLeft,
        };

        return Align(
          alignment: align,
          widthFactor: 1.0,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: high.ceilToDouble()),
            child: Text(text, style: style, textAlign: textAlign),
          ),
        );
      },
    );
  }
}

/// Feature showcase introduction header paired with quick-jump chapter pills
/// on desktop and a balanced 2×2 chapter grid on mobile (`< 600 px`).
class FeatherFeaturesIntro extends StatelessWidget {
  const FeatherFeaturesIntro({
    super.key,
    required this.onChapterTap,
  });

  final ValueChanged<String> onChapterTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = FeatherTheme.isMobile(context);
    final hPad = FeatherTheme.horizontalPadding(context);

    return ColoredBox(
      color: FeatherTheme.canvas,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: FeatherTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 48 : 76,
              hPad,
              isMobile ? 24 : 36,
            ),
            child: Column(
              children: [
                Text(
                  "FEATURE TOUR",
                  style: FeatherTheme.sansStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.0,
                    color: FeatherTheme.accentText,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 740),
                  child: FeatherBalancedHeading(
                    text: "Every editing craft, demonstrated live.",
                    textAlign: TextAlign.center,
                    style: FeatherTheme.sansStyle(
                      fontSize: isMobile ? 30 : 42,
                      fontWeight: FontWeight.w500,
                      height: 1.14,
                      letterSpacing: isMobile ? -0.6 : -1.0,
                      color: FeatherTheme.inkStrong,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Text(
                    "Explore how Feather handles typography, color palettes, lists, checklists, "
                    "RTL layout, syntax-highlighted code, inline TeX math, media embeds, and editable tables.",
                    textAlign: TextAlign.center,
                    style: FeatherTheme.sansStyle(
                      fontSize: isMobile ? 15.5 : 17.5,
                      height: 1.55,
                      color: FeatherTheme.inkMuted,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 24 : 34),
                if (isMobile)
                  _MobileChapterGrid(onChapterTap: onChapterTap)
                else
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final chapter in FeatherCatalog.chapters)
                        _ChapterJumpPill(
                          chapter: chapter,
                          onTap: () => onChapterTap(chapter.id),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileChapterGrid extends StatelessWidget {
  const _MobileChapterGrid({required this.onChapterTap});

  final ValueChanged<String> onChapterTap;

  @override
  Widget build(BuildContext context) {
    const chapters = FeatherCatalog.chapters;
    return Column(
      children: [
        for (var row = 0; row < chapters.length; row += 2) ...[
          if (row > 0) const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MobileChapterTile(
                  chapter: chapters[row],
                  onTap: () => onChapterTap(chapters[row].id),
                ),
              ),
              const SizedBox(width: 10),
              if (row + 1 < chapters.length)
                Expanded(
                  child: _MobileChapterTile(
                    chapter: chapters[row + 1],
                    onTap: () => onChapterTap(chapters[row + 1].id),
                  ),
                )
              else
                const Spacer(),
            ],
          ),
        ],
      ],
    );
  }
}

class _MobileChapterTile extends StatelessWidget {
  const _MobileChapterTile({
    required this.chapter,
    required this.onTap,
  });

  final FeatherChapter chapter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: FeatherTheme.surfaceRecessed,
          borderRadius: BorderRadius.circular(FeatherTheme.badgeRadius),
          border: Border.all(color: FeatherTheme.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  chapter.number,
                  style: FeatherTheme.sansStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: FeatherTheme.accentText,
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.south_rounded,
                  size: 14,
                  color: FeatherTheme.inkFaint,
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              chapter.shortTitle,
              style: FeatherTheme.sansStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                height: 1.2,
                color: FeatherTheme.inkStrong,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              "${chapter.features.length} demos",
              style: FeatherTheme.sansStyle(
                fontSize: 12,
                color: FeatherTheme.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChapterJumpPill extends StatefulWidget {
  const _ChapterJumpPill({
    required this.chapter,
    required this.onTap,
  });

  final FeatherChapter chapter;
  final VoidCallback onTap;

  @override
  State<_ChapterJumpPill> createState() => _ChapterJumpPillState();
}

class _ChapterJumpPillState extends State<_ChapterJumpPill> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: _hovered ? FeatherTheme.navy : FeatherTheme.surfaceRecessed,
            borderRadius: BorderRadius.circular(FeatherTheme.actionRadius),
            border: Border.all(
              color: _hovered ? FeatherTheme.navy : FeatherTheme.hairline,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.chapter.number,
                style: FeatherTheme.sansStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: _hovered ? FeatherTheme.accent : FeatherTheme.accentText,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.chapter.shortTitle,
                style: FeatherTheme.sansStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _hovered ? FeatherTheme.inkOnDark : FeatherTheme.inkStrong,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                "· ${widget.chapter.features.length}",
                style: FeatherTheme.sansStyle(
                  fontSize: 13,
                  color: _hovered ? FeatherTheme.inkMutedOnDark : FeatherTheme.inkFaint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders one narrative chapter of Feather feature demonstrations with
/// alternating architectural split rows on desktop and full-width video cards on mobile.
class FeatherChapterSection extends StatelessWidget {
  const FeatherChapterSection({
    super.key,
    required this.chapter,
    required this.chapterIndex,
  });

  final FeatherChapter chapter;
  final int chapterIndex;

  @override
  Widget build(BuildContext context) {
    final isMobile = FeatherTheme.isMobile(context);
    final isCompact = FeatherTheme.isCompact(context);
    final hPad = FeatherTheme.horizontalPadding(context);
    final isTintedBand = chapterIndex.isOdd;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isTintedBand ? FeatherTheme.heroStudio : FeatherTheme.canvas,
        border: const Border(
          top: BorderSide(color: FeatherTheme.hairlineLight),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: FeatherTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: hPad,
              vertical: isMobile ? 44 : 68,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Chapter Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: FeatherTheme.navy,
                        borderRadius: BorderRadius.circular(FeatherTheme.actionRadius),
                      ),
                      child: Text(
                        "CHAPTER ${chapter.number}",
                        style: FeatherTheme.sansStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          height: 1.0,
                          color: FeatherTheme.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Divider(height: 1, color: FeatherTheme.hairline),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                FeatherBalancedHeading(
                  text: chapter.title,
                  style: FeatherTheme.sansStyle(
                    fontSize: isMobile ? 26 : 34,
                    fontWeight: FontWeight.w600,
                    height: 1.16,
                    letterSpacing: -0.6,
                    color: FeatherTheme.inkStrong,
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Text(
                    chapter.subtitle,
                    style: FeatherTheme.sansStyle(
                      fontSize: isMobile ? 15 : 16.5,
                      height: 1.55,
                      color: FeatherTheme.inkMuted,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 28 : 44),

                // Feature Showcase Rows
                for (var i = 0; i < chapter.features.length; i++) ...[
                  if (i > 0) SizedBox(height: isMobile ? 36 : 56),
                  _FeatureShowcaseRow(
                    feature: chapter.features[i],
                    videoOnRight: (chapterIndex + i).isEven,
                    isCompact: isCompact,
                    isMobile: isMobile,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureShowcaseRow extends StatelessWidget {
  const _FeatureShowcaseRow({
    required this.feature,
    required this.videoOnRight,
    required this.isCompact,
    required this.isMobile,
  });

  final FeatherFeature feature;
  final bool videoOnRight;
  final bool isCompact;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final videoStage = _FeatureVideoFrame(
      feature: feature,
      isCompact: isCompact,
    );
    final copyBlock = _FeatureCopyBlock(
      feature: feature,
      isMobile: isMobile,
    );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          videoStage,
          SizedBox(height: isMobile ? 18 : 24),
          copyBlock,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: videoOnRight
          ? [
              Expanded(flex: 5, child: copyBlock),
              const SizedBox(width: 44),
              Expanded(flex: 7, child: videoStage),
            ]
          : [
              Expanded(flex: 7, child: videoStage),
              const SizedBox(width: 44),
              Expanded(flex: 5, child: copyBlock),
            ],
    );
  }
}

class _FeatureVideoFrame extends StatelessWidget {
  const _FeatureVideoFrame({
    required this.feature,
    required this.isCompact,
  });

  final FeatherFeature feature;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    // Keep taller media-embed clips comfortably proportioned on wide screens.
    final isTallClip = feature.aspectRatio < 1.5;

    final frame = Container(
      decoration: BoxDecoration(
        color: FeatherTheme.videoCanvas,
        borderRadius: BorderRadius.circular(FeatherTheme.cardRadius),
        border: Border.all(color: FeatherTheme.hairline),
        boxShadow: FeatherTheme.videoCardShadows,
      ),
      padding: const EdgeInsets.all(6),
      child: FeatherFeatureVideo(
        videoUrl: feature.videoUrl,
        aspectRatio: feature.aspectRatio,
        semanticLabel: "${feature.title} demo",
        borderRadius: FeatherTheme.frameRadius,
        canvasColor: FeatherTheme.videoCanvas,
      ),
    );

    if (isTallClip && !isCompact) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: frame,
        ),
      );
    }
    return frame;
  }
}

class _FeatureCopyBlock extends StatelessWidget {
  const _FeatureCopyBlock({
    required this.feature,
    required this.isMobile,
  });

  final FeatherFeature feature;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "DEMO ${feature.number}",
          style: FeatherTheme.sansStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.8,
            color: FeatherTheme.accentText,
          ),
        ),
        const SizedBox(height: 8),
        FeatherBalancedHeading(
          text: feature.title,
          style: FeatherTheme.sansStyle(
            fontSize: isMobile ? 22 : 26,
            fontWeight: FontWeight.w600,
            height: 1.2,
            letterSpacing: -0.4,
            color: FeatherTheme.inkStrong,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          feature.description,
          style: FeatherTheme.sansStyle(
            fontSize: isMobile ? 15 : 16,
            height: 1.6,
            color: FeatherTheme.inkMuted,
          ),
        ),
        const SizedBox(height: 16),
        for (final bullet in feature.bullets)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: FeatherTheme.accentDeep,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    bullet,
                    style: FeatherTheme.sansStyle(
                      fontSize: 14.5,
                      height: 1.5,
                      color: FeatherTheme.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
