import "package:material_ui/material_ui.dart";
import "package:website/elemental/elemental_features_data.dart";
import "package:website/elemental/elemental_theme.dart";
import "package:website/elemental/feature_video.dart";

/// Section intro & chapter quick-jump bar above the 9 looping feature demos.
class ElementalFeaturesIntro extends StatelessWidget {
  const ElementalFeaturesIntro({
    super.key,
    required this.onChapterTap,
  });

  final ValueChanged<String> onChapterTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = ElementalTheme.isMobile(context);
    final hPad = ElementalTheme.horizontalPadding(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: ElementalTheme.maxContentWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            hPad,
            isMobile ? 40 : 64,
            hPad,
            isMobile ? 28 : 40,
          ),
          child: Column(
            children: [
              const Text(
                "INSIDE ELEMENTAL",
                style: TextStyle(
                  fontFamily: ElementalTheme.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                  color: ElementalTheme.accentDeep,
                ),
              ),
              const SizedBox(height: 12),
              ElementalBalancedHeading(
                "Every surface built for real engineering flow.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: ElementalTheme.fontFamily,
                  fontSize: isMobile ? 30 : 44,
                  fontWeight: FontWeight.w500,
                  letterSpacing: isMobile ? -0.9 : -1.4,
                  height: 1.1,
                  color: ElementalTheme.primaryInk,
                ),
              ),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Text(
                  "Watch how Elemental handles rich prompting, session controls, live Markdown plans, and inline diff review.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: ElementalTheme.fontFamily,
                    fontSize: isMobile ? 15.5 : 17.5,
                    height: 1.5,
                    color: ElementalTheme.secondaryInk,
                  ),
                ),
              ),
              SizedBox(height: isMobile ? 24 : 30),
              if (isMobile)
                Row(
                  children: [
                    for (var i = 0; i < ElementalCatalog.chapters.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _ChapterJumpChip(
                          chapter: ElementalCatalog.chapters[i],
                          compact: true,
                          onTap: () => onChapterTap(ElementalCatalog.chapters[i].id),
                        ),
                      ),
                    ],
                  ],
                )
              else
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    for (final chapter in ElementalCatalog.chapters)
                      _ChapterJumpChip(
                        chapter: chapter,
                        compact: false,
                        onTap: () => onChapterTap(chapter.id),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders one narrative chapter and its 3 looping dark-canvas demo cards.
class ElementalChapterSection extends StatelessWidget {
  const ElementalChapterSection({
    super.key,
    required this.chapter,
    required this.chapterIndex,
  });

  final ElementalChapter chapter;
  final int chapterIndex;

  @override
  Widget build(BuildContext context) {
    final isMobile = ElementalTheme.isMobile(context);
    final isCompact = ElementalTheme.isCompact(context);
    final hPad = ElementalTheme.horizontalPadding(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: ElementalTheme.maxContentWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            hPad,
            isMobile ? 28 : 44,
            hPad,
            isMobile ? 24 : 44,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Chapter heading bar with crisp top divider
              Container(
                padding: EdgeInsets.only(top: isMobile ? 20 : 28),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: ElementalTheme.hairlineBorder),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: ElementalTheme.accentTint,
                        borderRadius: BorderRadius.circular(ElementalTheme.pillRadius),
                        border: Border.all(color: ElementalTheme.accentBorder),
                      ),
                      child: Text(
                        "CHAPTER ${chapter.number}",
                        style: const TextStyle(
                          fontFamily: ElementalTheme.fontFamily,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.1,
                          color: ElementalTheme.accentDeep,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElementalBalancedHeading(
                      chapter.title,
                      style: TextStyle(
                        fontFamily: ElementalTheme.fontFamily,
                        fontSize: isMobile ? 25 : 34,
                        fontWeight: FontWeight.w500,
                        letterSpacing: isMobile ? -0.7 : -1.0,
                        height: 1.15,
                        color: ElementalTheme.primaryInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: Text(
                        chapter.subtitle,
                        style: TextStyle(
                          fontFamily: ElementalTheme.fontFamily,
                          fontSize: isMobile ? 15 : 16.5,
                          height: 1.5,
                          color: ElementalTheme.secondaryInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: isMobile ? 20 : 28),
              for (var i = 0; i < chapter.features.length; i++) ...[
                if (i > 0) SizedBox(height: isMobile ? 18 : 24),
                _ElementalFeatureCard(
                  feature: chapter.features[i],
                  mediaOnLeft: !isCompact && (chapterIndex + i).isOdd,
                  isMobile: isMobile,
                  isCompact: isCompact,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ElementalFeatureCard extends StatelessWidget {
  const _ElementalFeatureCard({
    required this.feature,
    required this.mediaOnLeft,
    required this.isMobile,
    required this.isCompact,
  });

  final ElementalFeature feature;
  final bool mediaOnLeft;
  final bool isMobile;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final media = DecoratedBox(
      decoration: BoxDecoration(
        color: ElementalTheme.videoCanvas,
        borderRadius: BorderRadius.circular(ElementalTheme.videoRadius + 1),
        border: Border.all(
          color: ElementalTheme.primaryInk.withValues(alpha: 0.14),
        ),
        boxShadow: [
          BoxShadow(
            color: ElementalTheme.primaryInk.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(1),
        child: ElementalFeatureVideo(
          videoUrl: feature.videoPath,
          aspectRatio: feature.aspectRatio,
          semanticLabel: feature.title,
          borderRadius: ElementalTheme.videoRadius,
        ),
      ),
    );

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ElementalBalancedHeading(
          feature.title,
          style: TextStyle(
            fontFamily: ElementalTheme.fontFamily,
            fontSize: isMobile ? 21 : 26,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.6,
            height: 1.18,
            color: ElementalTheme.primaryInk,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          feature.description,
          style: TextStyle(
            fontFamily: ElementalTheme.fontFamily,
            fontSize: isMobile ? 14.5 : 16,
            height: 1.55,
            color: ElementalTheme.secondaryInk,
          ),
        ),
        const SizedBox(height: 16),
        for (final bullet in feature.bullets) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 5),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: ElementalTheme.accentPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    bullet,
                    style: TextStyle(
                      fontFamily: ElementalTheme.fontFamily,
                      fontSize: isMobile ? 14 : 14.5,
                      height: 1.45,
                      color: ElementalTheme.primaryInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );

    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      decoration: BoxDecoration(
        color: ElementalTheme.surfaceContainer,
        borderRadius: BorderRadius.circular(ElementalTheme.cardRadius),
        border: Border.all(color: ElementalTheme.hairlineBorder),
      ),
      child: isCompact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                media,
                SizedBox(height: isMobile ? 18 : 24),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: isMobile ? 4 : 6),
                  child: copy,
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: mediaOnLeft
                  ? [
                      Expanded(flex: 12, child: media),
                      const SizedBox(width: 36),
                      Expanded(flex: 9, child: copy),
                    ]
                  : [
                      Expanded(flex: 9, child: copy),
                      const SizedBox(width: 36),
                      Expanded(flex: 12, child: media),
                    ],
            ),
    );
  }
}

class _ChapterJumpChip extends StatefulWidget {
  const _ChapterJumpChip({
    required this.chapter,
    required this.compact,
    required this.onTap,
  });

  final ElementalChapter chapter;
  final bool compact;
  final VoidCallback onTap;

  @override
  State<_ChapterJumpChip> createState() => _ChapterJumpChipState();
}

class _ChapterJumpChipState extends State<_ChapterJumpChip> {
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
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 10 : 18,
            vertical: widget.compact ? 11 : 11,
          ),
          decoration: BoxDecoration(
            color: _hovered ? ElementalTheme.surfaceContainerHigh : ElementalTheme.surfaceContainer,
            borderRadius: BorderRadius.circular(widget.compact ? 14 : ElementalTheme.pillRadius),
            border: Border.all(
              color: _hovered ? ElementalTheme.accentBorder : ElementalTheme.hairlineBorder,
            ),
          ),
          child: widget.compact
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.chapter.number,
                      style: const TextStyle(
                        fontFamily: ElementalTheme.fontFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: ElementalTheme.accentDeep,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.chapter.shortTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: ElementalTheme.fontFamily,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: ElementalTheme.primaryInk,
                      ),
                    ),
                  ],
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.chapter.number,
                      style: const TextStyle(
                        fontFamily: ElementalTheme.fontFamily,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: ElementalTheme.accentDeep,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.chapter.shortTitle,
                      style: const TextStyle(
                        fontFamily: ElementalTheme.fontFamily,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: ElementalTheme.primaryInk,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      "· ${widget.chapter.features.length} demos",
                      style: const TextStyle(
                        fontFamily: ElementalTheme.fontFamily,
                        fontSize: 13,
                        color: ElementalTheme.mutedInk,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.arrow_downward_rounded,
                      size: 14,
                      color: ElementalTheme.mutedInk,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
