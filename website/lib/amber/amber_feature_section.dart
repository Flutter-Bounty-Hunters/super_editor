import "package:material_ui/material_ui.dart";
import "package:website/amber/amber_features_data.dart";
import "package:website/amber/amber_theme.dart";
import "package:website/amber/feature_video.dart";

/// Renders a multi-line heading with balanced line widths (replicating CSS
/// `text-wrap: balance`) so titles avoid single-word orphan lines.
class AmberBalancedHeading extends StatelessWidget {
  const AmberBalancedHeading(
    this.text, {
    super.key,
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

        final basePainter = TextPainter(
          text: TextSpan(text: text, style: style),
          textAlign: textAlign,
          textDirection: textDirection,
          textScaler: textScaler,
        )..layout(maxWidth: maxWidth);

        final lineCount = basePainter.computeLineMetrics().length;
        if (lineCount <= 1) {
          return Text(text, textAlign: textAlign, style: style);
        }

        var low = maxWidth * 0.45;
        var high = maxWidth;
        for (var i = 0; i < 12; i++) {
          final mid = (low + high) / 2;
          final probe = TextPainter(
            text: TextSpan(text: text, style: style),
            textAlign: textAlign,
            textDirection: textDirection,
            textScaler: textScaler,
          )..layout(maxWidth: mid);

          if (probe.computeLineMetrics().length <= lineCount) {
            high = mid;
          } else {
            low = mid;
          }
        }

        return SizedBox(
          width: high.ceilToDouble().clamp(0, maxWidth),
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

/// Intro banner and chapter quick-jump bar modeled after obsidian.md's
/// "Spark ideas." section header.
class AmberFeaturesIntro extends StatelessWidget {
  const AmberFeaturesIntro({
    super.key,
    required this.onChapterTap,
  });

  final ValueChanged<String> onChapterTap;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = AmberTheme.horizontalPadding(context);
    final isMobile = AmberTheme.isMobile(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AmberTheme.maxContentWidth),
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              isMobile ? 44 : 84,
              horizontalPadding,
              isMobile ? 20 : 32,
            ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AmberBalancedHeading(
                      "Preserve every idea.",
                      style: AmberTheme.sectionTitle(context),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Catch rough sparks, seal structured details, and connect your archive across tabs—everything you need to capture and revisit your best thinking.",
                      style: TextStyle(
                        fontFamily: AmberTheme.fontFamily,
                        fontSize: isMobile ? 17 : 21,
                        fontWeight: FontWeight.w400,
                        height: 1.48,
                        color: AmberTheme.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: isMobile ? 24 : 32),
              if (isMobile)
                Column(
                  children: [
                    for (var row = 0; row < AmberCatalog.chapters.length; row += 2) ...[
                      if (row > 0) const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _ChapterJumpCard(
                              index: row + 1,
                              label: AmberCatalog.chapters[row].label,
                              count: AmberCatalog.chapters[row].features.length,
                              onTap: () => onChapterTap(AmberCatalog.chapters[row].id),
                            ),
                          ),
                          const SizedBox(width: 10),
                          if (row + 1 < AmberCatalog.chapters.length)
                            Expanded(
                              child: _ChapterJumpCard(
                                index: row + 2,
                                label: AmberCatalog.chapters[row + 1].label,
                                count: AmberCatalog.chapters[row + 1].features.length,
                                onTap: () => onChapterTap(AmberCatalog.chapters[row + 1].id),
                              ),
                            )
                          else
                            const Expanded(child: SizedBox.shrink()),
                        ],
                      ),
                    ],
                  ],
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < AmberCatalog.chapters.length; i++)
                      _ChapterJumpPill(
                        index: i + 1,
                        label: AmberCatalog.chapters[i].label,
                        onTap: () => onChapterTap(AmberCatalog.chapters[i].id),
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

/// Chapter section containing an obsidian.md-styled header and dark `#1F1F1F`
/// hairline-ringed bento feature cards (2-column on desktop, full-width wide
/// card for any trailing odd item, single-column full-width on mobile).
class AmberChapterSection extends StatelessWidget {
  const AmberChapterSection({
    super.key,
    required this.chapter,
    required this.chapterIndex,
  });

  final AmberFeatureChapter chapter;
  final int chapterIndex;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = AmberTheme.horizontalPadding(context);
    final isMobile = AmberTheme.isMobile(context);
    final isCompact = AmberTheme.isCompact(context);
    final chapterNumber = (chapterIndex + 1).toString().padLeft(2, "0");
    final features = chapter.features;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AmberTheme.maxContentWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            isMobile ? 40 : 64,
            horizontalPadding,
            isMobile ? 8 : 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Subtle obsidian.md section divider + left-aligned chapter heading
              Container(
                padding: EdgeInsets.only(top: isMobile ? 28 : 40),
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: AmberTheme.hairlineBorder),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "$chapterNumber · ${chapter.label.toUpperCase()}",
                      style: AmberTheme.eyebrow,
                    ),
                    const SizedBox(height: 10),
                    AmberBalancedHeading(
                      chapter.title,
                      style: AmberTheme.chapterTitle(context),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 660),
                      child: Text(
                        chapter.subtitle,
                        style: AmberTheme.body(context, fontSize: isMobile ? 15.5 : 17.5),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: isMobile ? 22 : 30),

              // Bento grid of dark #1F1F1F hairline-ringed feature cards
              if (isCompact)
                Column(
                  children: [
                    for (var i = 0; i < features.length; i++) ...[
                      if (i > 0) SizedBox(height: isMobile ? 16 : 22),
                      _AmberBentoCard(feature: features[i]),
                    ],
                  ],
                )
              else
                _DesktopBentoGrid(features: features),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopBentoGrid extends StatelessWidget {
  const _DesktopBentoGrid({
    required this.features,
  });

  final List<AmberFeatureItem> features;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    var i = 0;

    while (i < features.length) {
      if (rows.isNotEmpty) {
        rows.add(const SizedBox(height: 24));
      }
      final remaining = features.length - i;
      if (remaining == 1) {
        rows.add(_AmberWideBentoCard(feature: features[i]));
        i += 1;
      } else {
        rows.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _AmberBentoCard(feature: features[i])),
              const SizedBox(width: 24),
              Expanded(child: _AmberBentoCard(feature: features[i + 1])),
            ],
          ),
        );
        i += 2;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

/// Obsidian-style `bg-secondary rounded-xl ring-1 ring-inset ring-white/5` card:
/// header copy above, embedded dark `#151515` video stage below.
class _AmberBentoCard extends StatefulWidget {
  const _AmberBentoCard({
    required this.feature,
  });

  final AmberFeatureItem feature;

  @override
  State<_AmberBentoCard> createState() => _AmberBentoCardState();
}

class _AmberBentoCardState extends State<_AmberBentoCard> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isMobile = AmberTheme.isMobile(context);
    final feature = widget.feature;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: AmberTheme.surface,
          borderRadius: BorderRadius.circular(AmberTheme.radiusCard),
          border: Border.all(
            color: _hovered ? AmberTheme.cardRingHover : AmberTheme.cardRing,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                isMobile ? 18 : 24,
                isMobile ? 18 : 24,
                isMobile ? 18 : 24,
                isMobile ? 16 : 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "${feature.number} · ${feature.eyebrow}",
                    style: AmberTheme.eyebrow,
                  ),
                  const SizedBox(height: 8),
                  AmberBalancedHeading(
                    feature.title,
                    style: AmberTheme.featureTitle(context),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    feature.description,
                    style: AmberTheme.body(context, fontSize: isMobile ? 15 : 15.5),
                  ),
                  if (feature.bullets.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    for (final bullet in feature.bullets)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 7, right: 9),
                              child: SizedBox(
                                width: 4,
                                height: 4,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: AmberTheme.accentText,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                bullet,
                                style: AmberTheme.body(
                                  context,
                                  fontSize: isMobile ? 13.5 : 14,
                                  color: AmberTheme.faintInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
            // Recessed dark video stage at bottom of bento card
            Container(
              decoration: const BoxDecoration(
                color: AmberTheme.videoStage,
                border: Border(
                  top: BorderSide(color: AmberTheme.hairlineBorder),
                ),
              ),
              padding: EdgeInsets.all(isMobile ? 10 : 14),
              child: _DarkVideoFrame(feature: feature),
            ),
          ],
        ),
      ),
    );
  }
}

/// Wide full-span horizontal bento card used for trailing odd-count features on
/// desktop so every chapter finishes on a flush balanced row.
class _AmberWideBentoCard extends StatefulWidget {
  const _AmberWideBentoCard({
    required this.feature,
  });

  final AmberFeatureItem feature;

  @override
  State<_AmberWideBentoCard> createState() => _AmberWideBentoCardState();
}

class _AmberWideBentoCardState extends State<_AmberWideBentoCard> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final feature = widget.feature;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: AmberTheme.surface,
          borderRadius: BorderRadius.circular(AmberTheme.radiusCard),
          border: Border.all(
            color: _hovered ? AmberTheme.cardRingHover : AmberTheme.cardRing,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "${feature.number} · ${feature.eyebrow}",
                      style: AmberTheme.eyebrow,
                    ),
                    const SizedBox(height: 10),
                    AmberBalancedHeading(
                      feature.title,
                      style: AmberTheme.featureTitle(context).copyWith(fontSize: 25),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      feature.description,
                      style: AmberTheme.body(context, fontSize: 16),
                    ),
                    if (feature.bullets.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      for (final bullet in feature.bullets)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 8, right: 10),
                                child: SizedBox(
                                  width: 4.5,
                                  height: 4.5,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: AmberTheme.accentText,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  bullet,
                                  style: AmberTheme.body(
                                    context,
                                    fontSize: 14.5,
                                    color: AmberTheme.faintInk,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 6,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Container(
                  decoration: BoxDecoration(
                    color: AmberTheme.videoStage,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AmberTheme.hairlineBorder),
                  ),
                  padding: const EdgeInsets.all(12),
                  alignment: Alignment.center,
                  child: _DarkVideoFrame(feature: feature),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DarkVideoFrame extends StatelessWidget {
  const _DarkVideoFrame({
    required this.feature,
  });

  final AmberFeatureItem feature;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AmberTheme.videoCanvas,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AmberTheme.cardRing),
        boxShadow: AmberTheme.videoFrameShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: AmberFeatureVideo(
        videoUrl: feature.videoUrl,
        aspectRatio: feature.aspectRatio,
        semanticLabel: "${feature.title} demo",
        borderRadius: 7,
      ),
    );
  }
}

class _ChapterJumpPill extends StatefulWidget {
  const _ChapterJumpPill({
    required this.index,
    required this.label,
    required this.onTap,
  });

  final int index;
  final String label;
  final VoidCallback onTap;

  @override
  State<_ChapterJumpPill> createState() => _ChapterJumpPillState();
}

class _ChapterJumpPillState extends State<_ChapterJumpPill> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final idx = widget.index.toString().padLeft(2, "0");

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: _hovered ? AmberTheme.surfaceHover : AmberTheme.surface,
            borderRadius: BorderRadius.circular(AmberTheme.radiusButton),
            border: Border.all(
              color: _hovered ? AmberTheme.cardRingHover : AmberTheme.cardRing,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                idx,
                style: const TextStyle(
                  fontFamily: AmberTheme.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AmberTheme.accentText,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.label,
                style: const TextStyle(
                  fontFamily: AmberTheme.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AmberTheme.bodyInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Equal-width dark card for the mobile 2×2 chapter quick-jump grid.
class _ChapterJumpCard extends StatelessWidget {
  const _ChapterJumpCard({
    required this.index,
    required this.label,
    required this.count,
    required this.onTap,
  });

  final int index;
  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final idx = index.toString().padLeft(2, "0");

    return Material(
      color: AmberTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AmberTheme.radiusCard),
        side: const BorderSide(color: AmberTheme.cardRing),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AmberTheme.radiusCard),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    idx,
                    style: const TextStyle(
                      fontFamily: AmberTheme.fontFamily,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AmberTheme.accentText,
                    ),
                  ),
                  const Icon(
                    Icons.arrow_downward_rounded,
                    size: 13,
                    color: AmberTheme.faintInk,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AmberTheme.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AmberTheme.headingInk,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "$count demos",
                style: const TextStyle(
                  fontFamily: AmberTheme.fontFamily,
                  fontSize: 12,
                  color: AmberTheme.faintInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
