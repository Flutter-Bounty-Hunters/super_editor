import "package:material_ui/material_ui.dart";
import "package:website/spindle/spindle_feature_section.dart";
import "package:website/spindle/spindle_features_data.dart";
import "package:website/spindle/spindle_theme.dart";

/// Centered, product-led hero mirroring modern team-messaging marketing sites,
/// paired with the real 2x Retina Spindle full-window screenshot and a warm-cream pillar band.
class SpindleHero extends StatelessWidget {
  static const heroScreenshotKey = ValueKey<String>("spindle_hero_window_screenshot");
  static const double _heroWindowAspectRatio = 1200.0 / 760.0;
  static const _mobileOffScreenFraction = 0.26;
  static const _mobileRightMargin = 16.0;

  const SpindleHero({
    super.key,
    required this.onExploreFeatures,
    required this.onJumpToSuperEditor,
  });

  final VoidCallback onExploreFeatures;
  final VoidCallback onJumpToSuperEditor;

  @override
  Widget build(BuildContext context) {
    final isMobile = SpindleTheme.isMobile(context);
    final isCompact = SpindleTheme.isCompact(context);
    final horizontalPadding = SpindleTheme.horizontalPadding(context);

    return Column(
      children: [
        // Hero Header & Elevated Full-Window Screenshot on pure white canvas
        ColoredBox(
          color: SpindleTheme.canvas,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Subtle desktop-only atmospheric edge washes behind the product window
              if (!isMobile) ...[
                Positioned(
                  left: -140,
                  top: 260,
                  child: IgnorePointer(
                    child: Container(
                      width: 440,
                      height: 440,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            SpindleTheme.accent.withValues(alpha: 0.11),
                            SpindleTheme.accent.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -120,
                  top: 300,
                  child: IgnorePointer(
                    child: Container(
                      width: 420,
                      height: 420,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            SpindleTheme.emerald.withValues(alpha: 0.09),
                            SpindleTheme.emerald.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              Column(
                children: [
                  SizedBox(height: isMobile ? 36 : 64),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: SpindleTheme.maxContentWidth),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                        child: Column(
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 820),
                              child: SpindleBalancedHeading(
                                text: "Where every team conversation moves in sync.",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: SpindleTheme.fontFamily,
                                  fontSize: isMobile ? 36 : (isCompact ? 48 : 60),
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: isMobile ? -1.0 : -1.8,
                                  height: 1.08,
                                  color: SpindleTheme.inkPrimary,
                                ),
                              ),
                            ),
                            SizedBox(height: isMobile ? 16 : 20),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 640),
                              child: Text(
                                "Spindle brings channels, threads, rich formatting, tables, and live link previews together in one fast workspace.",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: SpindleTheme.fontFamily,
                                  fontSize: isMobile ? 16.5 : 19,
                                  fontWeight: FontWeight.w400,
                                  height: 1.5,
                                  color: SpindleTheme.inkSecondary,
                                ),
                              ),
                            ),
                            SizedBox(height: isMobile ? 26 : 32),
                            if (isMobile)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _HeroButton(
                                    label: "EXPLORE FEATURES",
                                    filled: true,
                                    fullWidth: true,
                                    onTap: onExploreFeatures,
                                  ),
                                  const SizedBox(height: 12),
                                  _HeroButton(
                                    label: "BUILT WITH SUPER EDITOR",
                                    filled: false,
                                    fullWidth: true,
                                    onTap: onJumpToSuperEditor,
                                  ),
                                ],
                              )
                            else
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 14,
                                runSpacing: 12,
                                children: [
                                  _HeroButton(
                                    label: "EXPLORE FEATURES",
                                    filled: true,
                                    onTap: onExploreFeatures,
                                  ),
                                  _HeroButton(
                                    label: "BUILT WITH SUPER EDITOR",
                                    filled: false,
                                    onTap: onJumpToSuperEditor,
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: isMobile ? 34 : 52),
                  // Full-window hero screenshot: centered framed on desktop, left-bleed on mobile
                  if (isMobile)
                    _buildMobileLeftBleedWindow()
                  else
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: SpindleTheme.maxHeroWindowWidth),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                          child: _buildHeroWindowFrame(borderRadius: SpindleTheme.heroWindowRadius),
                        ),
                      ),
                    ),
                  SizedBox(height: isMobile ? 44 : 76),
                ],
              ),
            ],
          ),
        ),

        // Signature Warm-Cream Proof & Pillars Band (`#F4EFE6`)
        const SpindlePillarsBand(),
      ],
    );
  }

  Widget _buildMobileLeftBleedWindow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.maxWidth;
        final visibleWidth = (viewportWidth - _mobileRightMargin).clamp(240.0, double.infinity);
        final screenshotWidth = visibleWidth / (1.0 - _mobileOffScreenFraction);
        final screenshotHeight = screenshotWidth / _heroWindowAspectRatio;
        final leftOffset = -screenshotWidth * _mobileOffScreenFraction;

        return SizedBox(
          width: viewportWidth,
          height: screenshotHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: leftOffset,
                top: 0,
                width: screenshotWidth,
                height: screenshotHeight,
                child: _buildHeroWindowFrame(borderRadius: 10),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeroWindowFrame({required double borderRadius}) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: SpindleTheme.brandDeep,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: SpindleTheme.borderStrong.withValues(alpha: 0.7)),
        boxShadow: SpindleTheme.heroWindowShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: AspectRatio(
          aspectRatio: _heroWindowAspectRatio,
          child: Image.asset(
            "assets/images/spindle_hero_window.png",
            key: heroScreenshotKey,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
            semanticLabel: "Spindle desktop team workspace showing channels, formatted messages, native table, hex color swatches, code block, and active composer",
          ),
        ),
      ),
    );
  }
}

/// Warm-cream three-pillar value-proposition strip directly beneath the hero.
class SpindlePillarsBand extends StatelessWidget {
  const SpindlePillarsBand({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = SpindleTheme.isMobile(context);
    final isCompact = SpindleTheme.isCompact(context);
    final horizontalPadding = SpindleTheme.horizontalPadding(context);

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: SpindleTheme.surfaceWarm,
        border: Border.symmetric(
          horizontal: BorderSide(color: SpindleTheme.borderWarm),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SpindleTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: isMobile ? 44 : 64,
            ),
            child: isCompact
                ? Column(
                    children: [
                      for (var i = 0; i < SpindleCatalog.pillars.length; i++) ...[
                        if (i > 0) const SizedBox(height: 16),
                        _PillarCard(
                          pillar: SpindleCatalog.pillars[i],
                          horizontal: isMobile,
                        ),
                      ],
                    ],
                  )
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < SpindleCatalog.pillars.length; i++) ...[
                          if (i > 0) const SizedBox(width: 24),
                          Expanded(
                            child: _PillarCard(
                              pillar: SpindleCatalog.pillars[i],
                              horizontal: false,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _PillarCard extends StatelessWidget {
  const _PillarCard({
    required this.pillar,
    required this.horizontal,
  });

  final SpindlePillar pillar;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final iconBox = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: SpindleTheme.accentSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        pillar.icon,
        size: 22,
        color: SpindleTheme.accent,
      ),
    );

    final textBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          pillar.title,
          style: const TextStyle(
            fontFamily: SpindleTheme.fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            height: 1.25,
            color: SpindleTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          pillar.description,
          style: const TextStyle(
            fontFamily: SpindleTheme.fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w400,
            height: 1.5,
            color: SpindleTheme.inkSecondary,
          ),
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(horizontal ? 18 : 26),
      decoration: BoxDecoration(
        color: SpindleTheme.canvas,
        borderRadius: BorderRadius.circular(SpindleTheme.cardRadius),
        border: Border.all(color: SpindleTheme.borderWarm),
        boxShadow: SpindleTheme.cardShadow,
      ),
      child: horizontal
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                iconBox,
                const SizedBox(width: 14),
                Expanded(child: textBlock),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                iconBox,
                const SizedBox(height: 18),
                textBlock,
              ],
            ),
    );
  }
}

class _HeroButton extends StatefulWidget {
  const _HeroButton({
    required this.label,
    required this.filled,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final bool filled;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_HeroButton> createState() => _HeroButtonState();
}

class _HeroButtonState extends State<_HeroButton> {
  var _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.filled
        ? (_isHovered ? SpindleTheme.accentHover : SpindleTheme.accent)
        : (_isHovered ? SpindleTheme.surfaceTint : SpindleTheme.canvas);
    final fg = widget.filled ? Colors.white : SpindleTheme.accent;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: widget.fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(SpindleTheme.buttonRadius),
            border: Border.all(
              color: widget.filled ? bg : SpindleTheme.accent,
              width: 1.5,
            ),
          ),
          alignment: widget.fullWidth ? Alignment.center : null,
          child: Text(
            widget.label,
            style: TextStyle(
              fontFamily: SpindleTheme.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.75,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}
