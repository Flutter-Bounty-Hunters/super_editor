import "package:material_ui/material_ui.dart";
import "package:website/super_messenger/feature_video.dart";
import "package:website/super_messenger/super_messenger_features_data.dart";
import "package:website/super_messenger/super_messenger_theme.dart";

/// Renders a display heading with optically balanced line lengths so multi-line
/// headings never leave awkward single-word widow lines.
class SuperMessengerBalancedHeading extends StatelessWidget {
  const SuperMessengerBalancedHeading({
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
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        if (!maxWidth.isFinite || maxWidth <= 0) {
          return Text(text, style: style, textAlign: textAlign);
        }

        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textAlign: textAlign,
          textDirection: direction,
          textScaler: scaler,
        )..layout(maxWidth: maxWidth);

        final lineCount = painter.computeLineMetrics().length;
        if (lineCount <= 1) {
          return Text(text, style: style, textAlign: textAlign);
        }

        var lo = maxWidth * 0.48;
        var hi = maxWidth;
        for (var i = 0; i < 12; i++) {
          final mid = (lo + hi) / 2;
          painter.layout(maxWidth: mid);
          if (painter.computeLineMetrics().length <= lineCount) {
            hi = mid;
          } else {
            lo = mid;
          }
        }

        return SizedBox(
          width: textAlign == TextAlign.center ? maxWidth : null,
          child: Align(
            alignment: textAlign == TextAlign.center ? Alignment.center : Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: hi + 1.5),
              child: Text(
                text,
                style: style,
                textAlign: textAlign,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Intro banner and chapter jump strip opening the feature showcase gallery.
class SuperMessengerFeaturesIntro extends StatelessWidget {
  const SuperMessengerFeaturesIntro({
    super.key,
    required this.onChapterTap,
  });

  final ValueChanged<String> onChapterTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = SuperMessengerTheme.isMobile(context);
    final hPad = SuperMessengerTheme.horizontalPadding(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: SuperMessengerTheme.canvas,
        border: Border(
          top: BorderSide(color: SuperMessengerTheme.hairline),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SuperMessengerTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 48 : 80,
              hPad,
              isMobile ? 28 : 44,
            ),
            child: Column(
              children: [
                Text(
                  "EXPLORE SUPER MESSENGER",
                  textAlign: TextAlign.center,
                  style: SuperMessengerTheme.sansStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: SuperMessengerTheme.accent,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 740),
                  child: SuperMessengerBalancedHeading(
                    text: "Every message, elevated.",
                    textAlign: TextAlign.center,
                    style: SuperMessengerTheme.sansStyle(
                      fontSize: isMobile ? 32 : 46,
                      fontWeight: FontWeight.w700,
                      height: 1.08,
                      letterSpacing: isMobile ? -0.9 : -1.5,
                      color: SuperMessengerTheme.inkStrong,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Text(
                    "Fourteen focused demos showcasing expressive text, inline replies, "
                    "celebrations, polls, voice notes, and living backdrops.",
                    textAlign: TextAlign.center,
                    style: SuperMessengerTheme.sansStyle(
                      fontSize: isMobile ? 16 : 18,
                      height: 1.55,
                      color: SuperMessengerTheme.inkMuted,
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
                      for (final chapter in SuperMessengerCatalog.chapters)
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

/// Renders one narrative chapter of Super Messenger feature demos in a crisp
/// light bento grid tailored specifically to portrait phone demo clips.
///
/// - 3-clip chapters (`01`, `03`) lead with a full-width horizontal featured
///   bento card followed by a two-column pair of vertical bento cards.
/// - 4-clip chapters (`02`, `04`) present two balanced two-column rows (`2×2`).
/// - Compact/mobile viewports stack every bento card cleanly in a single column.
class SuperMessengerChapterSection extends StatelessWidget {
  const SuperMessengerChapterSection({
    super.key,
    required this.chapter,
    required this.chapterIndex,
  });

  final SuperMessengerChapter chapter;
  final int chapterIndex;

  @override
  Widget build(BuildContext context) {
    final isMobile = SuperMessengerTheme.isMobile(context);
    final isCompact = SuperMessengerTheme.isCompact(context);
    final hPad = SuperMessengerTheme.horizontalPadding(context);

    return ColoredBox(
      color: SuperMessengerTheme.canvas,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SuperMessengerTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 44 : 68,
              hPad,
              isMobile ? 20 : 32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Chapter header
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 740),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: SuperMessengerTheme.accentSoft,
                            borderRadius: BorderRadius.circular(SuperMessengerTheme.pillRadius),
                          ),
                          child: Text(
                            "CHAPTER ${chapter.number}",
                            style: SuperMessengerTheme.sansStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: SuperMessengerTheme.accentInk,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SuperMessengerBalancedHeading(
                          text: chapter.title,
                          textAlign: TextAlign.center,
                          style: SuperMessengerTheme.sansStyle(
                            fontSize: isMobile ? 28 : 40,
                            fontWeight: FontWeight.w700,
                            height: 1.1,
                            letterSpacing: isMobile ? -0.7 : -1.2,
                            color: SuperMessengerTheme.inkStrong,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          chapter.subtitle,
                          textAlign: TextAlign.center,
                          style: SuperMessengerTheme.sansStyle(
                            fontSize: isMobile ? 15.5 : 17.5,
                            height: 1.55,
                            color: SuperMessengerTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 26 : 40),

                // Bento grid of portrait feature demos
                if (isCompact)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < chapter.features.length; i++) ...[
                        if (i > 0) SizedBox(height: isMobile ? 18 : 24),
                        _VerticalBentoCard(
                          feature: chapter.features[i],
                          isMobile: isMobile,
                        ),
                      ],
                    ],
                  )
                else
                  _DesktopBentoChapterGrid(
                    features: chapter.features,
                    chapterIndex: chapterIndex,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopBentoChapterGrid extends StatelessWidget {
  const _DesktopBentoChapterGrid({
    required this.features,
    required this.chapterIndex,
  });

  final List<SuperMessengerFeature> features;
  final int chapterIndex;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    var index = 0;

    if (features.length.isOdd) {
      rows.add(
        _FeaturedHorizontalBentoCard(
          feature: features[0],
          mediaOnLeft: chapterIndex.isOdd,
        ),
      );
      index = 1;
    }

    while (index < features.length) {
      if (rows.isNotEmpty) {
        rows.add(const SizedBox(height: 24));
      }
      if (index + 1 < features.length) {
        rows.add(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _VerticalBentoCard(
                    feature: features[index],
                    isMobile: false,
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: _VerticalBentoCard(
                    feature: features[index + 1],
                    isMobile: false,
                  ),
                ),
              ],
            ),
          ),
        );
        index += 2;
      } else {
        rows.add(
          _FeaturedHorizontalBentoCard(
            feature: features[index],
            mediaOnLeft: false,
          ),
        );
        index += 1;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _FeaturedHorizontalBentoCard extends StatelessWidget {
  const _FeaturedHorizontalBentoCard({
    required this.feature,
    required this.mediaOnLeft,
  });

  final SuperMessengerFeature feature;
  final bool mediaOnLeft;

  @override
  Widget build(BuildContext context) {
    final copy = Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: _FeatureCopyBlock(
          feature: feature,
          isFeatured: true,
          isMobile: false,
        ),
      ),
    );

    final media = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: _PhoneDemoFrame(feature: feature),
    );

    return Container(
      padding: const EdgeInsets.all(38),
      decoration: BoxDecoration(
        color: SuperMessengerTheme.surfaceBento,
        borderRadius: BorderRadius.circular(SuperMessengerTheme.bentoRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: mediaOnLeft
            ? [
                media,
                const SizedBox(width: 48),
                copy,
              ]
            : [
                copy,
                const SizedBox(width: 48),
                media,
              ],
      ),
    );
  }
}

class _VerticalBentoCard extends StatelessWidget {
  const _VerticalBentoCard({
    required this.feature,
    required this.isMobile,
  });

  final SuperMessengerFeature feature;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 20 : 32),
      decoration: BoxDecoration(
        color: SuperMessengerTheme.surfaceBento,
        borderRadius: BorderRadius.circular(
          isMobile ? SuperMessengerTheme.cardRadius : SuperMessengerTheme.bentoRadius,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _FeatureCopyBlock(
            feature: feature,
            isFeatured: false,
            isMobile: isMobile,
          ),
          SizedBox(height: isMobile ? 20 : 28),
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isMobile ? double.infinity : 340,
              ),
              child: _PhoneDemoFrame(feature: feature),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureCopyBlock extends StatelessWidget {
  const _FeatureCopyBlock({
    required this.feature,
    required this.isFeatured,
    required this.isMobile,
  });

  final SuperMessengerFeature feature;
  final bool isFeatured;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          feature.title,
          style: SuperMessengerTheme.sansStyle(
            fontSize: isFeatured
                ? 30
                : isMobile
                    ? 22
                    : 24,
            fontWeight: FontWeight.w700,
            height: 1.15,
            letterSpacing: isFeatured ? -0.8 : -0.5,
            color: SuperMessengerTheme.inkStrong,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          feature.description,
          style: SuperMessengerTheme.sansStyle(
            fontSize: isFeatured
                ? 16.5
                : isMobile
                    ? 15
                    : 15.5,
            height: 1.55,
            color: SuperMessengerTheme.inkMuted,
          ),
        ),
        if (feature.bullets.isNotEmpty) ...[
          const SizedBox(height: 16),
          for (var i = 0; i < feature.bullets.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 3),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: SuperMessengerTheme.accent,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    feature.bullets[i],
                    style: SuperMessengerTheme.sansStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: SuperMessengerTheme.ink,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

class _PhoneDemoFrame extends StatelessWidget {
  const _PhoneDemoFrame({required this.feature});

  final SuperMessengerFeature feature;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: SuperMessengerTheme.canvas,
        borderRadius: BorderRadius.circular(SuperMessengerTheme.frameRadius + 4),
        border: Border.all(color: SuperMessengerTheme.hairlineStrong),
        boxShadow: SuperMessengerTheme.phoneFrameShadows,
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: SuperMessengerFeatureVideo(
          videoUrl: feature.videoUrl,
          aspectRatio: feature.aspectRatio,
          semanticLabel: feature.title,
          borderRadius: SuperMessengerTheme.frameRadius - 2,
          canvasColor: SuperMessengerTheme.videoCanvas,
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

  final SuperMessengerChapter chapter;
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
            color: _hovered ? SuperMessengerTheme.accentSoft : SuperMessengerTheme.surfaceBento,
            borderRadius: BorderRadius.circular(SuperMessengerTheme.pillRadius),
            border: Border.all(
              color: _hovered ? SuperMessengerTheme.accent : SuperMessengerTheme.hairline,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.chapter.number,
                style: SuperMessengerTheme.sansStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: SuperMessengerTheme.accent,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.chapter.shortLabel,
                style: SuperMessengerTheme.sansStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: SuperMessengerTheme.inkStrong,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                "· ${widget.chapter.features.length} demos",
                style: SuperMessengerTheme.sansStyle(
                  fontSize: 13,
                  color: SuperMessengerTheme.inkMuted,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.arrow_downward_rounded,
                size: 14,
                color: SuperMessengerTheme.inkMuted,
              ),
            ],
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
    const chapters = SuperMessengerCatalog.chapters;
    final rows = <Widget>[];
    for (var i = 0; i < chapters.length; i += 2) {
      if (i > 0) {
        rows.add(const SizedBox(height: 10));
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _MobileChapterCard(
                  chapter: chapters[i],
                  onTap: () => onChapterTap(chapters[i].id),
                ),
              ),
              const SizedBox(width: 10),
              if (i + 1 < chapters.length)
                Expanded(
                  child: _MobileChapterCard(
                    chapter: chapters[i + 1],
                    onTap: () => onChapterTap(chapters[i + 1].id),
                  ),
                )
              else
                const Expanded(child: SizedBox.shrink()),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _MobileChapterCard extends StatelessWidget {
  const _MobileChapterCard({
    required this.chapter,
    required this.onTap,
  });

  final SuperMessengerChapter chapter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: SuperMessengerTheme.surfaceBento,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: SuperMessengerTheme.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  chapter.number,
                  style: SuperMessengerTheme.sansStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: SuperMessengerTheme.accent,
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.arrow_downward_rounded,
                  size: 14,
                  color: SuperMessengerTheme.inkFaint,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              chapter.shortLabel,
              style: SuperMessengerTheme.sansStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: SuperMessengerTheme.inkStrong,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              "${chapter.features.length} demos",
              style: SuperMessengerTheme.sansStyle(
                fontSize: 12.5,
                color: SuperMessengerTheme.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
