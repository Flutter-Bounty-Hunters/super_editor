import "package:material_ui/material_ui.dart";
import "package:website/elephant/elephant_features_data.dart";
import "package:website/elephant/elephant_logo.dart";
import "package:website/elephant/elephant_theme.dart";
import "package:website/elephant/feature_video.dart";

/// Centered intro header + chapter quick-jump pills introducing the 16 feature demos.
class ElephantFeaturesIntro extends StatelessWidget {
  const ElephantFeaturesIntro({
    super.key,
    required this.onChapterTap,
  });

  final void Function(String chapterId) onChapterTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = ElephantTheme.isMobile(context);
    final horizontalPadding = ElephantTheme.horizontalPadding(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: ElephantTheme.subtleSurface,
        border: Border.symmetric(
          horizontal: BorderSide(color: ElephantTheme.divider),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: isMobile ? 40 : 68,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: ElephantTheme.maxEditorialWidth),
            child: Column(
              children: [
                ElephantLogoMark(size: isMobile ? 34 : 38),
                SizedBox(height: isMobile ? 14 : 18),
                ElephantBalancedHeading(
                  text: "Because an elephant never forgets.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: "Aeonik",
                    fontSize: isMobile ? 28 : 42,
                    fontWeight: FontWeight.w700,
                    height: 1.12,
                    letterSpacing: isMobile ? -0.8 : -1.1,
                    color: ElephantTheme.headingInk,
                  ),
                ),
                SizedBox(height: isMobile ? 10 : 14),
                SelectableText(
                  "Explore all 16 live feature demos below—each recorded straight from our Flutter "
                  "workspace to show what’s possible when you build on Super Editor.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: "Aeonik",
                    fontSize: isMobile ? 15.5 : 18,
                    height: 1.55,
                    color: ElephantTheme.bodyInk,
                  ),
                ),
                SizedBox(height: isMobile ? 22 : 28),
                if (isMobile)
                  _MobileChapterGrid(onChapterTap: onChapterTap)
                else
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final chapter in ElephantCatalog.chapters)
                        _ChapterJumpPill(
                          label: chapter.label,
                          count: chapter.features.length,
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

/// Editorial chapter banner dividing the alternating feature sections into thematic groups.
class ElephantChapterHeader extends StatelessWidget {
  const ElephantChapterHeader({
    super.key,
    required this.chapter,
    required this.chapterIndex,
  });

  final ElephantFeatureChapter chapter;
  final int chapterIndex;

  @override
  Widget build(BuildContext context) {
    final isMobile = ElephantTheme.isMobile(context);
    final horizontalPadding = ElephantTheme.horizontalPadding(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        isMobile ? 44 : 88,
        horizontalPadding,
        isMobile ? 12 : 32,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ElephantTheme.maxEditorialWidth),
          child: Column(
            children: [
              Text(
                "CHAPTER 0${chapterIndex + 1} · ${chapter.label.toUpperCase()}",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: "Aeonik",
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: ElephantTheme.accent,
                ),
              ),
              const SizedBox(height: 8),
              ElephantBalancedHeading(
                text: chapter.title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: "Aeonik",
                  fontSize: isMobile ? 26 : 38,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  letterSpacing: isMobile ? -0.7 : -0.9,
                  color: ElephantTheme.headingInk,
                ),
              ),
              const SizedBox(height: 10),
              SelectableText(
                chapter.subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: "Aeonik",
                  fontSize: isMobile ? 15 : 18,
                  height: 1.55,
                  color: ElephantTheme.secondaryInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Alternating two-column feature showcase pairing editorial copy with a pastel-backed
/// looping demo video card.
class ElephantFeatureRow extends StatelessWidget {
  const ElephantFeatureRow({
    super.key,
    required this.feature,
    required this.videoOnLeft,
  });

  final ElephantFeatureItem feature;
  final bool videoOnLeft;

  @override
  Widget build(BuildContext context) {
    final isCompact = ElephantTheme.isCompact(context);
    final isMobile = ElephantTheme.isMobile(context);
    final horizontalPadding = ElephantTheme.horizontalPadding(context);

    final copyColumn = _FeatureCopyColumn(
      feature: feature,
      isMobile: isMobile,
    );
    final videoStage = _FeatureVideoStage(
      feature: feature,
      isMobile: isMobile,
    );

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: isMobile ? 28 : 56,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ElephantTheme.maxPageWidth),
          child: isCompact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    copyColumn,
                    SizedBox(height: isMobile ? 20 : 28),
                    videoStage,
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: videoOnLeft
                      ? [
                          Expanded(flex: 6, child: videoStage),
                          const SizedBox(width: 64),
                          Expanded(flex: 5, child: copyColumn),
                        ]
                      : [
                          Expanded(flex: 5, child: copyColumn),
                          const SizedBox(width: 64),
                          Expanded(flex: 6, child: videoStage),
                        ],
                ),
        ),
      ),
    );
  }
}

class _FeatureCopyColumn extends StatelessWidget {
  const _FeatureCopyColumn({
    required this.feature,
    required this.isMobile,
  });

  final ElephantFeatureItem feature;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Numbered eyebrow pill
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: feature.backdropStyle.fillColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                child: Text(
                  feature.number,
                  style: TextStyle(
                    fontFamily: "Aeonik",
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: feature.backdropStyle.accentColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                feature.eyebrow,
                style: const TextStyle(
                  fontFamily: "Aeonik",
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: ElephantTheme.secondaryInk,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: isMobile ? 10 : 14),

        // Feature title with balanced line breaking
        ElephantBalancedHeading(
          text: feature.title,
          textAlign: TextAlign.left,
          style: TextStyle(
            fontFamily: "Aeonik",
            fontSize: isMobile ? 24 : 32,
            fontWeight: FontWeight.w700,
            height: 1.18,
            letterSpacing: isMobile ? -0.5 : -0.7,
            color: ElephantTheme.headingInk,
          ),
        ),
        SizedBox(height: isMobile ? 10 : 14),

        // Concise editorial description
        SelectableText(
          feature.description,
          style: TextStyle(
            fontFamily: "Aeonik",
            fontSize: isMobile ? 15.5 : 17,
            height: 1.56,
            color: ElephantTheme.bodyInk,
          ),
        ),
        SizedBox(height: isMobile ? 14 : 20),

        // Scannable bullet list
        for (final bullet in feature.bullets)
          Padding(
            padding: EdgeInsets.only(bottom: isMobile ? 9 : 11),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: isMobile ? 7 : 8),
                  child: SizedBox(
                    width: 6.5,
                    height: 6.5,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: feature.backdropStyle.accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SelectableText(
                    bullet,
                    style: TextStyle(
                      fontFamily: "Aeonik",
                      fontSize: isMobile ? 14.5 : 15,
                      height: 1.52,
                      color: ElephantTheme.bodyInk,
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

/// Renders a [SelectableText] heading with balanced multi-line wrapping
/// (analogous to CSS `text-wrap: balance`), finding the tightest width that
/// preserves the unconstrained line count so headings never leave orphan words.
class ElephantBalancedHeading extends StatelessWidget {
  static double _computeBalancedWidth({
    required String text,
    required TextStyle style,
    required double maxWidth,
    required TextDirection textDirection,
    required TextScaler textScaler,
    required TextAlign textAlign,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: textDirection,
      textScaler: textScaler,
      textAlign: textAlign,
    )..layout(maxWidth: maxWidth);

    final targetLines = painter.computeLineMetrics().length;
    if (targetLines <= 1) {
      painter.dispose();
      return maxWidth;
    }

    // Binary search for the narrowest width that still fits in [targetLines].
    var low = 0.0;
    var high = maxWidth;
    for (var i = 0; i < 14; i++) {
      final mid = (low + high) / 2;
      painter.layout(maxWidth: mid);
      if (painter.computeLineMetrics().length <= targetLines) {
        high = mid;
      } else {
        low = mid;
      }
    }

    painter.dispose();
    // Add a small epsilon so sub-pixel font rounding never adds an extra wrap.
    return (high + 2.0).clamp(0.0, maxWidth);
  }

  const ElephantBalancedHeading({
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
    final effectiveStyle = DefaultTextStyle.of(context).style.merge(style);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        if (!maxWidth.isFinite || maxWidth <= 0) {
          return SelectionArea(
            child: Text(
              text,
              textAlign: textAlign,
              style: effectiveStyle,
            ),
          );
        }

        final balancedWidth = _computeBalancedWidth(
          text: text,
          style: effectiveStyle,
          maxWidth: maxWidth,
          textDirection: textDirection,
          textScaler: textScaler,
          textAlign: textAlign,
        );

        final alignment = textAlign == TextAlign.center
            ? Alignment.center
            : AlignmentDirectional.centerStart;

        return Align(
          alignment: alignment,
          widthFactor: textAlign == TextAlign.center ? null : 1.0,
          child: SizedBox(
            width: balancedWidth,
            child: SelectionArea(
              child: Text(
                text,
                textAlign: textAlign,
                style: effectiveStyle,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FeatureVideoStage extends StatelessWidget {
  const _FeatureVideoStage({
    required this.feature,
    required this.isMobile,
  });

  final ElephantFeatureItem feature;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    // Keep tall portrait-ish demos (like PDF preview) comfortable within the viewport.
    final maxVideoHeight = isMobile ? 360.0 : 440.0;

    if (isMobile) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: feature.backdropStyle.fillColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: ElephantTheme.canvas,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ElephantTheme.cardBorder),
              boxShadow: ElephantTheme.subtleCardShadow,
            ),
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxVideoHeight),
                child: LoopingFeatureVideo(
                  videoUrl: feature.videoUrl,
                  aspectRatio: feature.aspectRatio,
                  semanticLabel: "${feature.title} demo video",
                  borderRadius: 10,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(26),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            top: -24,
            bottom: -24,
            left: -28,
            right: -28,
            child: CustomPaint(
              painter: _PastelOrganicBackdropPainter(
                fillColor: feature.backdropStyle.fillColor,
                accentColor: feature.backdropStyle.accentColor,
                variant: feature.shapeVariant,
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: ElephantTheme.canvas,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: ElephantTheme.cardBorder),
              boxShadow: ElephantTheme.videoCardShadow,
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxVideoHeight),
                child: LoopingFeatureVideo(
                  videoUrl: feature.videoUrl,
                  aspectRatio: feature.aspectRatio,
                  semanticLabel: "${feature.title} demo video",
                  borderRadius: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints playful, calm organic pastel shapes behind each video card, echoing the
/// signature color-coded feature illustrations of minimalist Markdown app websites.
class _PastelOrganicBackdropPainter extends CustomPainter {
  const _PastelOrganicBackdropPainter({
    required this.fillColor,
    required this.accentColor,
    required this.variant,
  });

  final Color fillColor;
  final Color accentColor;
  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final dotPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final w = size.width;
    final h = size.height;

    switch (variant % 5) {
      case 0:
        // Sweeping organic pillow tilted slightly left-to-right
        final path = Path()
          ..moveTo(w * 0.10, h * 0.08)
          ..cubicTo(w * 0.36, -h * 0.02, w * 0.78, h * 0.04, w * 0.94, h * 0.22)
          ..cubicTo(w * 1.03, h * 0.42, w * 0.98, h * 0.78, w * 0.84, h * 0.92)
          ..cubicTo(w * 0.62, h * 1.04, w * 0.22, h * 0.98, w * 0.06, h * 0.82)
          ..cubicTo(-w * 0.02, h * 0.62, -w * 0.01, h * 0.24, w * 0.10, h * 0.08)
          ..close();
        canvas
          ..drawPath(path, fillPaint)
          ..drawCircle(Offset(w * 0.93, h * 0.12), h * 0.075, dotPaint);
      case 1:
        // Rounded geometric card offset + floating corner orb
        canvas
          ..drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(w * 0.02, h * 0.04, w * 0.92, h * 0.92),
              const Radius.circular(44),
            ),
            fillPaint,
          )
          ..drawCircle(Offset(w * 0.08, h * 0.90), h * 0.09, dotPaint);
      case 2:
        // Soft cloud-arch silhouette
        final path = Path()
          ..moveTo(w * 0.18, h * 0.05)
          ..cubicTo(w * 0.48, h * 0.00, w * 0.86, h * 0.06, w * 0.96, h * 0.34)
          ..cubicTo(w * 1.02, h * 0.60, w * 0.90, h * 0.92, w * 0.66, h * 0.97)
          ..cubicTo(w * 0.38, h * 1.02, w * 0.08, h * 0.92, w * 0.03, h * 0.66)
          ..cubicTo(-w * 0.02, h * 0.38, w * 0.02, h * 0.10, w * 0.18, h * 0.05)
          ..close();
        canvas
          ..drawPath(path, fillPaint)
          ..drawCircle(Offset(w * 0.92, h * 0.86), h * 0.08, dotPaint);
      case 3:
        // Offset layered duo-pill
        canvas
          ..drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(w * 0.06, h * 0.02, w * 0.92, h * 0.88),
              const Radius.circular(48),
            ),
            fillPaint,
          )
          ..drawCircle(Offset(w * 0.10, h * 0.12), h * 0.085, dotPaint);
      default:
        // Soft asymmetric pebble
        final path = Path()
          ..moveTo(w * 0.12, h * 0.14)
          ..cubicTo(w * 0.34, -h * 0.01, w * 0.72, h * 0.01, w * 0.92, h * 0.16)
          ..cubicTo(w * 1.02, h * 0.36, w * 0.96, h * 0.74, w * 0.80, h * 0.94)
          ..cubicTo(w * 0.56, h * 1.03, w * 0.18, h * 0.96, w * 0.05, h * 0.76)
          ..cubicTo(-w * 0.03, h * 0.54, w * 0.00, h * 0.24, w * 0.12, h * 0.14)
          ..close();
        canvas
          ..drawPath(path, fillPaint)
          ..drawCircle(Offset(w * 0.90, h * 0.15), h * 0.075, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_PastelOrganicBackdropPainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.variant != variant;
  }
}

class _ChapterJumpPill extends StatefulWidget {
  const _ChapterJumpPill({
    required this.label,
    required this.count,
    required this.onTap,
  });

  final String label;
  final int count;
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
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: _isHovered ? ElephantTheme.accentSoft : ElephantTheme.canvas,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _isHovered ? ElephantTheme.accentBorder : ElephantTheme.cardBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    fontFamily: "Aeonik",
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _isHovered ? ElephantTheme.accent : ElephantTheme.headingInk,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: _isHovered ? ElephantTheme.accent : ElephantTheme.subtleSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  child: Text(
                    "${widget.count}",
                    style: TextStyle(
                      fontFamily: "Aeonik",
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _isHovered ? Colors.white : ElephantTheme.secondaryInk,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Clean 2-column chapter quick-jump grid tailored for mobile screens so chapter
/// links sit in balanced symmetric rows instead of wrapping awkwardly.
class _MobileChapterGrid extends StatelessWidget {
  const _MobileChapterGrid({required this.onChapterTap});

  final void Function(String chapterId) onChapterTap;

  @override
  Widget build(BuildContext context) {
    const chapters = ElephantCatalog.chapters;
    final rows = <Widget>[];

    for (var i = 0; i < chapters.length; i += 2) {
      final left = chapters[i];
      final right = i + 1 < chapters.length ? chapters[i + 1] : null;

      if (rows.isNotEmpty) {
        rows.add(const SizedBox(height: 10));
      }

      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _MobileChapterTile(
                  chapterIndex: i,
                  label: left.label,
                  count: left.features.length,
                  onTap: () => onChapterTap(left.id),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: right != null
                    ? _MobileChapterTile(
                        chapterIndex: i + 1,
                        label: right.label,
                        count: right.features.length,
                        onTap: () => onChapterTap(right.id),
                      )
                    : const SizedBox.shrink(),
              ),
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

class _MobileChapterTile extends StatelessWidget {
  const _MobileChapterTile({
    required this.chapterIndex,
    required this.label,
    required this.count,
    required this.onTap,
  });

  final int chapterIndex;
  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ElephantTheme.canvas,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ElephantTheme.cardBorder),
          boxShadow: ElephantTheme.subtleCardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "0${chapterIndex + 1}",
                style: const TextStyle(
                  fontFamily: "Aeonik",
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: ElephantTheme.accent,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: "Aeonik",
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  color: ElephantTheme.headingInk,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "$count demos ↓",
                style: const TextStyle(
                  fontFamily: "Aeonik",
                  fontSize: 12,
                  color: ElephantTheme.secondaryInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
