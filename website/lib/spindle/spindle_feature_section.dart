import "package:material_ui/material_ui.dart";
import "package:website/spindle/feature_video.dart";
import "package:website/spindle/spindle_features_data.dart";
import "package:website/spindle/spindle_theme.dart";

/// Deterministic balanced line-wrapping heading widget mirroring CSS `text-wrap: balance`.
class SpindleBalancedHeading extends StatelessWidget {
  const SpindleBalancedHeading({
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
          return Text(text, style: style, textAlign: textAlign);
        }

        int lineCountFor(double width) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: textDirection,
            textAlign: textAlign,
            textScaler: textScaler,
          )..layout(maxWidth: width);
          return painter.computeLineMetrics().length;
        }

        final naturalLines = lineCountFor(maxWidth);
        if (naturalLines <= 1) {
          return Text(text, style: style, textAlign: textAlign);
        }

        var low = maxWidth * 0.45;
        var high = maxWidth;
        for (var i = 0; i < 12; i++) {
          final mid = (low + high) / 2;
          if (lineCountFor(mid) <= naturalLines) {
            high = mid;
          } else {
            low = mid;
          }
        }

        final alignment = switch (textAlign) {
          TextAlign.center => Alignment.center,
          TextAlign.right || TextAlign.end => Alignment.centerRight,
          _ => Alignment.centerLeft,
        };

        return Align(
          alignment: alignment,
          widthFactor: textAlign == TextAlign.center ? null : 1.0,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: high.ceilToDouble() + 1),
            child: Text(
              text,
              style: style,
              textAlign: textAlign,
            ),
          ),
        );
      },
    );
  }
}

/// Features showcase intro banner with chapter quick-jump pills (desktop) / 2x2 grid (mobile).
class SpindleFeaturesIntro extends StatelessWidget {
  const SpindleFeaturesIntro({
    super.key,
    required this.onJumpToChapter,
  });

  final ValueChanged<String> onJumpToChapter;

  @override
  Widget build(BuildContext context) {
    final isMobile = SpindleTheme.isMobile(context);
    final horizontalPadding = SpindleTheme.horizontalPadding(context);

    return ColoredBox(
      color: SpindleTheme.canvas,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SpindleTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              isMobile ? 56 : 84,
              horizontalPadding,
              isMobile ? 28 : 40,
            ),
            child: Column(
              children: [
                const Text(
                  "INSIDE THE COMPOSER",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: SpindleTheme.fontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: SpindleTheme.accent,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 740),
                  child: SpindleBalancedHeading(
                    text: "Everything teams reach for, built straight into chat.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: SpindleTheme.fontFamily,
                      fontSize: isMobile ? 30 : 42,
                      fontWeight: FontWeight.w700,
                      letterSpacing: isMobile ? -0.7 : -1.2,
                      height: 1.12,
                      color: SpindleTheme.inkPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Text(
                    "Explore every composer workflow in action—from live inline formatting and native tables to mentions, link unfurls, and threads.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: SpindleTheme.fontFamily,
                      fontSize: isMobile ? 15.5 : 17.5,
                      height: 1.55,
                      color: SpindleTheme.inkSecondary,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 26 : 34),
                if (isMobile) _buildMobileChapterGrid() else _buildDesktopChapterStrip(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopChapterStrip() {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 10,
      children: [
        for (final chapter in SpindleCatalog.chapters)
          _ChapterJumpPill(
            chapter: chapter,
            onTap: () => onJumpToChapter(chapter.id),
          ),
      ],
    );
  }

  Widget _buildMobileChapterGrid() {
    const chapters = SpindleCatalog.chapters;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MobileChapterTile(
                chapter: chapters[0],
                onTap: () => onJumpToChapter(chapters[0].id),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MobileChapterTile(
                chapter: chapters[1],
                onTap: () => onJumpToChapter(chapters[1].id),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MobileChapterTile(
                chapter: chapters[2],
                onTap: () => onJumpToChapter(chapters[2].id),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MobileChapterTile(
                chapter: chapters[3],
                onTap: () => onJumpToChapter(chapters[3].id),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Renders one narrative chapter and all of its alternating split-row feature demos.
class SpindleFeatureChapterSection extends StatelessWidget {
  const SpindleFeatureChapterSection({
    super.key,
    required this.chapter,
    required this.chapterIndex,
  });

  final SpindleFeatureChapter chapter;
  final int chapterIndex;

  @override
  Widget build(BuildContext context) {
    final isMobile = SpindleTheme.isMobile(context);
    final horizontalPadding = SpindleTheme.horizontalPadding(context);
    final isTintedBand = chapterIndex.isOdd;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isTintedBand ? SpindleTheme.surfaceTint.withValues(alpha: 0.55) : SpindleTheme.canvas,
        border: isTintedBand
            ? const Border.symmetric(
                horizontal: BorderSide(color: SpindleTheme.border),
              )
            : null,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SpindleTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: isMobile ? 48 : 76,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Chapter Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isTintedBand ? SpindleTheme.canvas : SpindleTheme.surfaceTint,
                    borderRadius: BorderRadius.circular(SpindleTheme.buttonRadius),
                    border: Border.all(color: SpindleTheme.accentBorder),
                  ),
                  child: Text(
                    chapter.eyebrow,
                    style: const TextStyle(
                      fontFamily: SpindleTheme.fontFamily,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: SpindleTheme.accent,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: SpindleBalancedHeading(
                    text: chapter.title,
                    style: TextStyle(
                      fontFamily: SpindleTheme.fontFamily,
                      fontSize: isMobile ? 28 : 36,
                      fontWeight: FontWeight.w700,
                      letterSpacing: isMobile ? -0.6 : -1.0,
                      height: 1.15,
                      color: SpindleTheme.inkPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Text(
                    chapter.subtitle,
                    style: TextStyle(
                      fontFamily: SpindleTheme.fontFamily,
                      fontSize: isMobile ? 15.5 : 17,
                      height: 1.55,
                      color: SpindleTheme.inkSecondary,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 36 : 56),

                // Feature rows
                for (var i = 0; i < chapter.features.length; i++) ...[
                  if (i > 0) SizedBox(height: isMobile ? 44 : 76),
                  _SpindleFeatureRow(
                    feature: chapter.features[i],
                    reverseOnDesktop: (chapterIndex + i).isOdd,
                    onTintedBand: isTintedBand,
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

class _SpindleFeatureRow extends StatelessWidget {
  const _SpindleFeatureRow({
    required this.feature,
    required this.reverseOnDesktop,
    required this.onTintedBand,
  });

  final SpindleFeatureDemo feature;
  final bool reverseOnDesktop;
  final bool onTintedBand;

  @override
  Widget build(BuildContext context) {
    final isMobile = SpindleTheme.isMobile(context);
    final isCompact = SpindleTheme.isCompact(context);

    final prose = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        SpindleBalancedHeading(
          text: feature.title,
          style: TextStyle(
            fontFamily: SpindleTheme.fontFamily,
            fontSize: isMobile ? 23 : 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            height: 1.2,
            color: SpindleTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          feature.description,
          style: TextStyle(
            fontFamily: SpindleTheme.fontFamily,
            fontSize: isMobile ? 15 : 16,
            height: 1.58,
            color: SpindleTheme.inkSecondary,
          ),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < feature.bullets.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 3),
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: SpindleTheme.emeraldSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 13,
                  color: SpindleTheme.emerald,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  feature.bullets[i],
                  style: const TextStyle(
                    fontFamily: SpindleTheme.fontFamily,
                    fontSize: 14.5,
                    height: 1.45,
                    color: SpindleTheme.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );

    final videoStage = Container(
      padding: EdgeInsets.all(isMobile ? 8 : 12),
      decoration: BoxDecoration(
        color: onTintedBand ? SpindleTheme.canvas : SpindleTheme.surfaceSubtle,
        borderRadius: BorderRadius.circular(SpindleTheme.frameRadius + 4),
        border: Border.all(color: SpindleTheme.border),
        boxShadow: SpindleTheme.videoStageShadow,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: SpindleTheme.videoCanvas,
          borderRadius: BorderRadius.circular(SpindleTheme.frameRadius),
          border: Border.all(color: SpindleTheme.border.withValues(alpha: 0.7)),
        ),
        child: SpindleFeatureVideo(
          videoUrl: feature.videoUrl,
          aspectRatio: feature.aspectRatio,
          semanticLabel: feature.title,
        ),
      ),
    );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          videoStage,
          SizedBox(height: isMobile ? 20 : 28),
          prose,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: reverseOnDesktop
          ? [
              Expanded(flex: 11, child: videoStage),
              const SizedBox(width: 52),
              Expanded(flex: 9, child: prose),
            ]
          : [
              Expanded(flex: 9, child: prose),
              const SizedBox(width: 52),
              Expanded(flex: 11, child: videoStage),
            ],
    );
  }
}

class _ChapterJumpPill extends StatefulWidget {
  const _ChapterJumpPill({
    required this.chapter,
    required this.onTap,
  });

  final SpindleFeatureChapter chapter;
  final VoidCallback onTap;

  @override
  State<_ChapterJumpPill> createState() => _ChapterJumpPillState();
}

class _ChapterJumpPillState extends State<_ChapterJumpPill> {
  var _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: _isHovered ? SpindleTheme.accent : SpindleTheme.surfaceTint,
            borderRadius: BorderRadius.circular(SpindleTheme.pillRadius),
            border: Border.all(
              color: _isHovered ? SpindleTheme.accent : SpindleTheme.accentBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.chapter.number,
                style: TextStyle(
                  fontFamily: SpindleTheme.fontFamily,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _isHovered ? Colors.white.withValues(alpha: 0.85) : SpindleTheme.accent,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.chapter.shortLabel,
                style: TextStyle(
                  fontFamily: SpindleTheme.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _isHovered ? Colors.white : SpindleTheme.inkPrimary,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                "· ${widget.chapter.features.length}",
                style: TextStyle(
                  fontFamily: SpindleTheme.fontFamily,
                  fontSize: 13,
                  color: _isHovered ? Colors.white.withValues(alpha: 0.85) : SpindleTheme.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileChapterTile extends StatelessWidget {
  const _MobileChapterTile({
    required this.chapter,
    required this.onTap,
  });

  final SpindleFeatureChapter chapter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: SpindleTheme.surfaceTint,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: SpindleTheme.accentBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    chapter.number,
                    style: const TextStyle(
                      fontFamily: SpindleTheme.fontFamily,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: SpindleTheme.accent,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.arrow_downward_rounded,
                    size: 14,
                    color: SpindleTheme.accent,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                chapter.shortLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: SpindleTheme.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: SpindleTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "${chapter.features.length} demos",
                style: const TextStyle(
                  fontFamily: SpindleTheme.fontFamily,
                  fontSize: 12,
                  color: SpindleTheme.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
