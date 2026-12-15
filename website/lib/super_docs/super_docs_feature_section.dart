import "package:material_ui/material_ui.dart";
import "package:website/super_docs/feature_video.dart";
import "package:website/super_docs/super_docs_features_data.dart";
import "package:website/super_docs/super_docs_theme.dart";

/// Deterministically balances multi-line headings (replicating CSS `text-wrap: balance`)
/// using `TextPainter` binary search so titles never leave awkward single-word orphans.
class SuperDocsBalancedHeading extends StatelessWidget {
  const SuperDocsBalancedHeading({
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
    final textDirection = Directionality.of(context);
    final textScaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        if (!maxWidth.isFinite || maxWidth <= 0) {
          return Text(text, textAlign: textAlign, style: style);
        }

        int lineCountFor(double width) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: textDirection,
            textScaler: textScaler,
          )..layout(maxWidth: width);
          return painter.computeLineMetrics().length;
        }

        final targetLines = lineCountFor(maxWidth);
        if (targetLines <= 1) {
          return Text(text, textAlign: textAlign, style: style);
        }

        var low = maxWidth * 0.45;
        var high = maxWidth;
        for (var i = 0; i < 12; i++) {
          final mid = (low + high) / 2;
          if (lineCountFor(mid) <= targetLines) {
            high = mid;
          } else {
            low = mid;
          }
        }

        return SizedBox(
          width: high.ceilToDouble().clamp(0.0, maxWidth),
          child: Text(
            text,
            textAlign: textAlign,
            style: style,
          ),
        );
      },
    );
  }
}

/// Intro banner + chapter quick-jump strip above the 4 Super Docs feature chapters.
///
/// Renders clean M3 tonal pills on desktop and a balanced 2×2 equal-width grid
/// on mobile (`< 600 px`).
class SuperDocsFeaturesIntro extends StatelessWidget {
  const SuperDocsFeaturesIntro({
    super.key,
    required this.onChapterTap,
  });

  final ValueChanged<String> onChapterTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = SuperDocsTheme.isMobile(context);
    final hPad = SuperDocsTheme.horizontalPadding(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: SuperDocsTheme.surfaceTint,
        border: Border(
          top: BorderSide(color: SuperDocsTheme.hairline),
          bottom: BorderSide(color: SuperDocsTheme.hairline),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SuperDocsTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 44 : 64,
              hPad,
              isMobile ? 44 : 64,
            ),
            child: Column(
              children: [
                Text(
                  "EXPLORE SUPER DOCS",
                  style: SuperDocsTheme.sansStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1,
                    color: SuperDocsTheme.accent,
                  ),
                ),
                const SizedBox(height: 12),
                SuperDocsBalancedHeading(
                  text: "Every tool your team reaches for, right in the page.",
                  textAlign: TextAlign.center,
                  style: SuperDocsTheme.sansStyle(
                    fontSize: isMobile ? 28 : 40,
                    fontWeight: FontWeight.w500,
                    height: 1.14,
                    letterSpacing: isMobile ? -0.7 : -1.1,
                    color: SuperDocsTheme.inkStrong,
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Text(
                    "Jump straight to any workflow below to watch real interactions in action—from "
                    "live Markdown and draggable rulers to Smart Chips, tables, and Suggesting mode.",
                    textAlign: TextAlign.center,
                    style: SuperDocsTheme.sansStyle(
                      fontSize: isMobile ? 15 : 17,
                      height: 1.55,
                      color: SuperDocsTheme.inkMuted,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 24 : 32),
                if (isMobile)
                  _MobileChapterGrid(onChapterTap: onChapterTap)
                else
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final chapter in SuperDocsCatalog.chapters)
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
    const chapters = SuperDocsCatalog.chapters;
    return Column(
      children: [
        for (var row = 0; row < chapters.length; row += 2) ...[
          if (row > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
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

  final SuperDocsFeatureChapter chapter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SuperDocsTheme.canvas,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SuperDocsTheme.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    chapter.number,
                    style: SuperDocsTheme.sansStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SuperDocsTheme.accent,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.arrow_downward_rounded,
                    size: 14,
                    color: SuperDocsTheme.inkFaint,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                chapter.shortLabel,
                style: SuperDocsTheme.sansStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                  color: SuperDocsTheme.inkStrong,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                "${chapter.features.length} demos",
                style: SuperDocsTheme.sansStyle(
                  fontSize: 12,
                  color: SuperDocsTheme.inkMuted,
                ),
              ),
            ],
          ),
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

  final SuperDocsFeatureChapter chapter;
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
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(
            color: _hovered ? SuperDocsTheme.accentSurface : SuperDocsTheme.canvas,
            borderRadius: BorderRadius.circular(SuperDocsTheme.pillRadius),
            border: Border.all(
              color: _hovered ? SuperDocsTheme.accentContainer : SuperDocsTheme.hairlineStrong,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.chapter.number,
                style: SuperDocsTheme.sansStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: SuperDocsTheme.accent,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.chapter.shortLabel,
                style: SuperDocsTheme.sansStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: SuperDocsTheme.inkStrong,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.south_rounded,
                size: 14,
                color: SuperDocsTheme.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders one narrative chapter and all of its looping MP4 feature showcases
/// in alternating light/soft-tint Material 3 bands.
class SuperDocsChapterSection extends StatelessWidget {
  const SuperDocsChapterSection({
    super.key,
    required this.chapter,
    required this.chapterIndex,
  });

  final SuperDocsFeatureChapter chapter;
  final int chapterIndex;

  @override
  Widget build(BuildContext context) {
    final isMobile = SuperDocsTheme.isMobile(context);
    final isCompact = SuperDocsTheme.isCompact(context);
    final hPad = SuperDocsTheme.horizontalPadding(context);
    final isTintedBand = chapterIndex.isOdd;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isTintedBand ? SuperDocsTheme.surfaceTint : SuperDocsTheme.canvas,
        border: const Border(
          bottom: BorderSide(color: SuperDocsTheme.hairline),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SuperDocsTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 48 : 80,
              hPad,
              isMobile ? 48 : 84,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Chapter header block
                Align(
                  alignment: isMobile ? Alignment.centerLeft : Alignment.center,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: isMobile ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: SuperDocsTheme.accentSurface,
                            borderRadius: BorderRadius.circular(SuperDocsTheme.pillRadius),
                          ),
                          child: Text(
                            chapter.eyebrow,
                            style: SuperDocsTheme.sansStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.9,
                              color: SuperDocsTheme.accentDeep,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SuperDocsBalancedHeading(
                          text: chapter.title,
                          textAlign: isMobile ? TextAlign.start : TextAlign.center,
                          style: SuperDocsTheme.sansStyle(
                            fontSize: isMobile ? 28 : 38,
                            fontWeight: FontWeight.w500,
                            height: 1.14,
                            letterSpacing: isMobile ? -0.6 : -1.0,
                            color: SuperDocsTheme.inkStrong,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          chapter.subtitle,
                          textAlign: isMobile ? TextAlign.start : TextAlign.center,
                          style: SuperDocsTheme.sansStyle(
                            fontSize: isMobile ? 15 : 17,
                            height: 1.55,
                            color: SuperDocsTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 36 : 60),

                // Feature rows
                for (var i = 0; i < chapter.features.length; i++) ...[
                  if (i > 0) SizedBox(height: isMobile ? 44 : 72),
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

  final SuperDocsFeatureDemo feature;
  final bool videoOnRight;
  final bool isCompact;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final copyBlock = _FeatureCopyColumn(
      feature: feature,
      isMobile: isMobile,
    );
    final videoBlock = _FeatureVideoStage(
      feature: feature,
      isMobile: isMobile,
    );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          copyBlock,
          SizedBox(height: isMobile ? 20 : 24),
          videoBlock,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: videoOnRight
          ? [
              Expanded(flex: 5, child: copyBlock),
              const SizedBox(width: 48),
              Expanded(flex: 7, child: videoBlock),
            ]
          : [
              Expanded(flex: 7, child: videoBlock),
              const SizedBox(width: 48),
              Expanded(flex: 5, child: copyBlock),
            ],
    );
  }
}

class _FeatureCopyColumn extends StatelessWidget {
  const _FeatureCopyColumn({
    required this.feature,
    required this.isMobile,
  });

  final SuperDocsFeatureDemo feature;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SuperDocsBalancedHeading(
          text: feature.title,
          style: SuperDocsTheme.sansStyle(
            fontSize: isMobile ? 22 : 28,
            fontWeight: FontWeight.w500,
            height: 1.2,
            letterSpacing: -0.5,
            color: SuperDocsTheme.inkStrong,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          feature.description,
          style: SuperDocsTheme.sansStyle(
            fontSize: isMobile ? 15 : 16,
            height: 1.58,
            color: SuperDocsTheme.inkMuted,
          ),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < feature.bullets.length; i++) ...[
          if (i > 0) const SizedBox(height: 9),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 3),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 17,
                  color: SuperDocsTheme.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  feature.bullets[i],
                  style: SuperDocsTheme.sansStyle(
                    fontSize: 14.5,
                    height: 1.45,
                    color: SuperDocsTheme.ink,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _FeatureVideoStage extends StatelessWidget {
  const _FeatureVideoStage({
    required this.feature,
    required this.isMobile,
  });

  final SuperDocsFeatureDemo feature;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 6 : 10),
      decoration: BoxDecoration(
        color: SuperDocsTheme.videoStageFrame,
        borderRadius: BorderRadius.circular(isMobile ? 14 : 18),
        border: Border.all(color: SuperDocsTheme.hairline),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: SuperDocsTheme.videoCanvas,
          borderRadius: BorderRadius.circular(isMobile ? 10 : 12),
          border: Border.all(color: SuperDocsTheme.hairlineStrong),
          boxShadow: SuperDocsTheme.videoCardShadows,
        ),
        child: SuperDocsFeatureVideo(
          videoUrl: feature.videoUrl,
          aspectRatio: feature.aspectRatio,
          semanticLabel: feature.title,
          borderRadius: isMobile ? 9 : 11,
          canvasColor: SuperDocsTheme.videoCanvas,
        ),
      ),
    );
  }
}
