import "dart:math" as math;

import "package:material_ui/material_ui.dart";
import "package:website/byline/byline_features_data.dart";
import "package:website/byline/byline_theme.dart";
import "package:website/byline/feature_video.dart";

/// Deterministic CSS `text-wrap: balance` heading widget using `TextPainter` binary search.
///
/// Prevents awkward single-word orphans on the final line of display and feature headings
/// without ever splitting individual words mid-character.
class BylineBalancedHeading extends StatelessWidget {
  const BylineBalancedHeading({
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

        TextPainter measure(double width) {
          return TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: textDirection,
            textAlign: textAlign,
            textScaler: textScaler,
          )..layout(maxWidth: width);
        }

        final fullPainter = measure(maxWidth);
        final targetLineCount = fullPainter.computeLineMetrics().length;
        if (targetLineCount <= 1) {
          return Text(text, style: style, textAlign: textAlign);
        }

        // Never allow the balanced box to become narrower than the widest single word.
        var widestWord = 0.0;
        for (final word in text.split(RegExp(r"\s+"))) {
          if (word.isEmpty) {
            continue;
          }
          final wordPainter = TextPainter(
            text: TextSpan(text: word, style: style),
            textDirection: textDirection,
            textScaler: textScaler,
          )..layout();
          widestWord = math.max(widestWord, wordPainter.width);
        }

        var low = math.max(maxWidth * 0.45, widestWord + 6.0);
        if (low >= maxWidth) {
          return Text(text, style: style, textAlign: textAlign);
        }

        var high = maxWidth;
        for (var i = 0; i < 12; i++) {
          final mid = (low + high) / 2;
          final lines = measure(mid).computeLineMetrics().length;
          if (lines <= targetLineCount) {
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
          widthFactor: 1.0,
          child: SizedBox(
            width: math.min(maxWidth, high.ceilToDouble()),
            child: Text(text, style: style, textAlign: textAlign),
          ),
        );
      },
    );
  }
}

/// Editorial features intro band with chapter quick-jump navigation.
///
/// Desktop renders a crisp broadsheet pill strip; mobile `< 600px` renders a balanced 2x2 grid.
class BylineFeaturesIntro extends StatelessWidget {
  const BylineFeaturesIntro({
    super.key,
    required this.onChapterTap,
  });

  final ValueChanged<String> onChapterTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = BylineTheme.isMobile(context);
    final hPad = BylineTheme.horizontalPadding(context);

    return ColoredBox(
      color: BylineTheme.canvas,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: BylineTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 52 : 84,
              hPad,
              isMobile ? 28 : 44,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "INSIDE THE EDITOR",
                  style: BylineTheme.sansStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: BylineTheme.accent,
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 740),
                  child: BylineBalancedHeading(
                    text: "Every detail tuned for long-form writing.",
                    style: BylineTheme.serifStyle(
                      fontSize: isMobile ? 34 : 50,
                      fontWeight: FontWeight.w400,
                      height: 1.08,
                      letterSpacing: isMobile ? -1.0 : -1.6,
                      color: BylineTheme.inkStrong,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Text(
                    "Explore live recordings of Byline in motion—from positional story headers and pull quotes to breakout photography, copy-desk safeguards, and publishing.",
                    style: BylineTheme.sansStyle(
                      fontSize: isMobile ? 16 : 18,
                      height: 1.55,
                      color: BylineTheme.inkMuted,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 26 : 34),
                if (isMobile)
                  _MobileChapterGrid(onChapterTap: onChapterTap)
                else
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final chapter in BylineCatalog.chapters)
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
    const chapters = BylineCatalog.chapters;
    return Column(
      children: [
        for (var row = 0; row < chapters.length; row += 2) ...[
          if (row > 0) const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MobileChapterCell(
                  chapter: chapters[row],
                  onTap: () => onChapterTap(chapters[row].id),
                ),
              ),
              const SizedBox(width: 10),
              if (row + 1 < chapters.length)
                Expanded(
                  child: _MobileChapterCell(
                    chapter: chapters[row + 1],
                    onTap: () => onChapterTap(chapters[row + 1].id),
                  ),
                )
              else
                const Expanded(child: SizedBox.shrink()),
            ],
          ),
        ],
      ],
    );
  }
}

class _MobileChapterCell extends StatelessWidget {
  const _MobileChapterCell({
    required this.chapter,
    required this.onTap,
  });

  final BylineChapter chapter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final demoLabel = chapter.features.length == 1 ? "1 demo" : "${chapter.features.length} demos";
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: BylineTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(BylineTheme.cardRadius),
            border: Border.all(color: BylineTheme.hairlineStrong, width: 1),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      chapter.number,
                      style: BylineTheme.sansStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: BylineTheme.accent,
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.south_rounded, size: 13, color: BylineTheme.inkMuted),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  chapter.shortTitle,
                  style: BylineTheme.sansStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    color: BylineTheme.inkStrong,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  demoLabel,
                  style: BylineTheme.sansStyle(
                    fontSize: 12,
                    color: BylineTheme.inkMuted,
                    height: 1.2,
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

class _ChapterJumpPill extends StatefulWidget {
  const _ChapterJumpPill({
    required this.chapter,
    required this.onTap,
  });

  final BylineChapter chapter;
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
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: _isHovered ? BylineTheme.inkStrong : BylineTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(BylineTheme.pillRadius),
            border: Border.all(
              color: _isHovered ? BylineTheme.inkStrong : BylineTheme.rule,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.chapter.number,
                style: BylineTheme.sansStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _isHovered ? BylineTheme.accentRule : BylineTheme.accent,
                  height: 1.2,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.chapter.shortTitle,
                style: BylineTheme.sansStyle(
                  fontSize: 14,
                  color: _isHovered ? BylineTheme.surfaceWhite : BylineTheme.inkStrong,
                  height: 1.2,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.south_rounded,
                size: 14,
                color: _isHovered ? BylineTheme.darkBandMuted : BylineTheme.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders one complete editorial chapter with its ruled header and alternating feature spreads.
class BylineChapterSection extends StatelessWidget {
  const BylineChapterSection({
    super.key,
    required this.chapter,
    required this.chapterIndex,
  });

  final BylineChapter chapter;
  final int chapterIndex;

  @override
  Widget build(BuildContext context) {
    final isMobile = BylineTheme.isMobile(context);
    final hPad = BylineTheme.horizontalPadding(context);
    final isWhiteBand = chapterIndex.isOdd;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isWhiteBand ? BylineTheme.surfaceWhite : BylineTheme.canvas,
        border: const Border(
          top: BorderSide(color: BylineTheme.hairline, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: BylineTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 48 : 76,
              hPad,
              isMobile ? 56 : 88,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Broadsheet chapter folio bar
                Row(
                  children: [
                    Text(
                      "CHAPTER ${chapter.number}",
                      style: BylineTheme.sansStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.6,
                        color: BylineTheme.accent,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Divider(height: 1, color: BylineTheme.rule),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: BylineBalancedHeading(
                    text: chapter.title,
                    style: BylineTheme.serifStyle(
                      fontSize: isMobile ? 30 : 42,
                      fontWeight: FontWeight.w400,
                      height: 1.1,
                      letterSpacing: isMobile ? -0.8 : -1.3,
                      color: BylineTheme.inkStrong,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Text(
                    chapter.subtitle,
                    style: BylineTheme.sansStyle(
                      fontSize: isMobile ? 15.5 : 17.5,
                      height: 1.55,
                      color: BylineTheme.inkMuted,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 36 : 56),
                for (var i = 0; i < chapter.features.length; i++) ...[
                  if (i > 0) ...[
                    SizedBox(height: isMobile ? 28 : 44),
                    const Divider(height: 1, color: BylineTheme.hairline),
                    SizedBox(height: isMobile ? 28 : 44),
                  ],
                  _BylineFeatureRow(
                    feature: chapter.features[i],
                    reverseOnDesktop: (chapterIndex + i).isOdd,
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

class _BylineFeatureRow extends StatelessWidget {
  const _BylineFeatureRow({
    required this.feature,
    required this.reverseOnDesktop,
  });

  final BylineFeature feature;
  final bool reverseOnDesktop;

  @override
  Widget build(BuildContext context) {
    final isMobile = BylineTheme.isMobile(context);
    final isCompact = BylineTheme.isCompact(context);

    final copyBlock = _buildCopyColumn(isMobile: isMobile);
    final videoStage = _buildVideoStage();

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          copyBlock,
          SizedBox(height: isMobile ? 20 : 28),
          videoStage,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: reverseOnDesktop
          ? [
              Expanded(flex: 6, child: videoStage),
              const SizedBox(width: 52),
              Expanded(flex: 5, child: copyBlock),
            ]
          : [
              Expanded(flex: 5, child: copyBlock),
              const SizedBox(width: 52),
              Expanded(flex: 6, child: videoStage),
            ],
    );
  }

  Widget _buildCopyColumn({required bool isMobile}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          feature.eyebrow,
          style: BylineTheme.sansStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: BylineTheme.inkFaint,
          ),
        ),
        const SizedBox(height: 10),
        BylineBalancedHeading(
          text: feature.title,
          style: BylineTheme.serifStyle(
            fontSize: isMobile ? 25 : 30,
            fontWeight: FontWeight.w400,
            height: 1.15,
            letterSpacing: -0.6,
            color: BylineTheme.inkStrong,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          feature.description,
          style: BylineTheme.sansStyle(
            fontSize: isMobile ? 15.5 : 16.5,
            height: 1.58,
            color: BylineTheme.inkMuted,
          ),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < feature.bullets.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 7),
                child: SizedBox(
                  width: 6,
                  height: 6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: BylineTheme.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  feature.bullets[i],
                  style: BylineTheme.sansStyle(
                    fontSize: 14.5,
                    height: 1.45,
                    color: BylineTheme.ink,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildVideoStage() {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: feature.canvasColor,
        borderRadius: BorderRadius.circular(BylineTheme.frameRadius),
        border: Border.all(color: BylineTheme.hairlineStrong, width: 1),
        boxShadow: BylineTheme.printElevation,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(BylineTheme.frameRadius - 0.5),
        child: BylineFeatureVideo(
          videoUrl: feature.videoUrl,
          aspectRatio: feature.aspectRatio,
          semanticLabel: feature.title,
          borderRadius: 0,
          canvasColor: feature.canvasColor,
        ),
      ),
    );
  }
}
