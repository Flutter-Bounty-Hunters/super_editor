import "package:material_ui/material_ui.dart";
import "package:website/super_docs/super_docs_feature_section.dart";
import "package:website/super_docs/super_docs_features_data.dart";
import "package:website/super_docs/super_docs_logo.dart";
import "package:website/super_docs/super_docs_theme.dart";

/// Hero section + 3-pillar value strip for Super Docs.
///
/// Mirrors the spacious, centered Material Design 3 light showcase cadence of
/// modern cloud document suites, paired with the genuine 2× full-window
/// screenshot (`super_docs_hero_window.png`) on desktop and a crisp left-bleed
/// oversized window on mobile (`< 600 px`).
class SuperDocsHero extends StatelessWidget {
  static const heroScreenshotKey = Key("super_docs_hero_screenshot");
  static const _mobileOffScreenFraction = 0.24;
  static const _mobileRightMargin = 16.0;

  const SuperDocsHero({
    super.key,
    required this.onExploreFeaturesTap,
    required this.onSuperEditorTap,
  });

  final VoidCallback onExploreFeaturesTap;
  final VoidCallback onSuperEditorTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = SuperDocsTheme.isMobile(context);
    final isCompact = SuperDocsTheme.isCompact(context);
    final hPad = SuperDocsTheme.horizontalPadding(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.52, 1.0],
          colors: [
            Color(0xFFF6F9FE),
            SuperDocsTheme.canvas,
            SuperDocsTheme.canvas,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Centered Display Hero Lockup
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: SuperDocsTheme.narrowMaxWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  hPad,
                  isMobile ? 36 : 64,
                  hPad,
                  isMobile ? 28 : 44,
                ),
                child: Column(
                  children: [
                    // Tonal M3 brand badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: SuperDocsTheme.accentSurface,
                        borderRadius: BorderRadius.circular(SuperDocsTheme.pillRadius),
                        border: Border.all(
                          color: SuperDocsTheme.accentContainer,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SuperDocsLogoMark(size: 18),
                          const SizedBox(width: 8),
                          Text(
                            "Super Docs",
                            style: SuperDocsTheme.sansStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: SuperDocsTheme.accentContainerInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isMobile ? 20 : 24),

                    // Display Headline
                    SuperDocsBalancedHeading(
                      text: "Documents built to think together.",
                      textAlign: TextAlign.center,
                      style: SuperDocsTheme.sansStyle(
                        fontSize: isMobile
                            ? 38
                            : isCompact
                                ? 50
                                : 60,
                        fontWeight: FontWeight.w500,
                        height: 1.08,
                        letterSpacing: isMobile ? -1.1 : -1.8,
                        color: SuperDocsTheme.inkStrong,
                      ),
                    ),
                    SizedBox(height: isMobile ? 16 : 20),

                    // Concise Product Subtitle
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 660),
                      child: Text(
                        "Draft effortlessly with live Markdown, Smart Chips, multi-tab outlines, "
                        "tracked suggestions, and inline review—all inside one fluid workspace.",
                        textAlign: TextAlign.center,
                        style: SuperDocsTheme.sansStyle(
                          fontSize: isMobile ? 16.5 : 19,
                          fontWeight: FontWeight.w400,
                          height: 1.55,
                          color: SuperDocsTheme.inkMuted,
                        ),
                      ),
                    ),
                    SizedBox(height: isMobile ? 24 : 32),

                    // Primary M3 Pill CTA + understated secondary link
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 16,
                      runSpacing: 12,
                      children: [
                        _HeroPrimaryButton(
                          label: "Explore features",
                          onTap: onExploreFeaturesTap,
                        ),
                        _HeroSecondaryLink(
                          label: "Built with Super Editor",
                          onTap: onSuperEditorTap,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. Full-Window App Screenshot (Desktop framed M3 stage vs. Mobile left-bleed)
          if (isMobile)
            const _MobileLeftBleedHeroWindow()
          else
            Padding(
              padding: EdgeInsets.symmetric(horizontal: hPad),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: const _DesktopFramedHeroWindow(),
                ),
              ),
            ),

          // 3. Signature 3-Pillar Product Value Strip
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: SuperDocsTheme.contentMaxWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  hPad,
                  isMobile ? 44 : 68,
                  hPad,
                  isMobile ? 44 : 72,
                ),
                child: _SuperDocsPillarStrip(isCompact: isCompact),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopFramedHeroWindow extends StatelessWidget {
  const _DesktopFramedHeroWindow();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SuperDocsTheme.surfaceBlueTint,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: SuperDocsTheme.hairline),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: SuperDocsTheme.canvas,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SuperDocsTheme.hairlineStrong),
          boxShadow: SuperDocsTheme.heroWindowShadows,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: AspectRatio(
            aspectRatio: SuperDocsCatalog.heroAspectRatio,
            child: Image.asset(
              SuperDocsCatalog.heroImageAsset,
              key: SuperDocsHero.heroScreenshotKey,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileLeftBleedHeroWindow extends StatelessWidget {
  const _MobileLeftBleedHeroWindow();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.maxWidth;
        final visibleWidth = (viewportWidth - SuperDocsHero._mobileRightMargin).clamp(240.0, double.infinity);
        final screenshotWidth = visibleWidth / (1.0 - SuperDocsHero._mobileOffScreenFraction);
        final screenshotHeight = screenshotWidth / SuperDocsCatalog.heroAspectRatio;
        final leftOffset = -screenshotWidth * SuperDocsHero._mobileOffScreenFraction;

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
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: SuperDocsTheme.canvas,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: SuperDocsTheme.hairlineStrong),
                    boxShadow: SuperDocsTheme.heroWindowShadows,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Image.asset(
                      SuperDocsCatalog.heroImageAsset,
                      key: SuperDocsHero.heroScreenshotKey,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SuperDocsPillarStrip extends StatelessWidget {
  const _SuperDocsPillarStrip({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < SuperDocsCatalog.pillars.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            _PillarCard(pillar: SuperDocsCatalog.pillars[i]),
          ],
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < SuperDocsCatalog.pillars.length; i++) ...[
            if (i > 0) const SizedBox(width: 24),
            Expanded(
              child: _PillarCard(pillar: SuperDocsCatalog.pillars[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _PillarCard extends StatelessWidget {
  const _PillarCard({required this.pillar});

  final SuperDocsPillar pillar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: SuperDocsTheme.surfaceTint,
        borderRadius: BorderRadius.circular(SuperDocsTheme.cardRadius),
        border: Border.all(color: SuperDocsTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: SuperDocsTheme.accentSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              pillar.icon,
              size: 22,
              color: SuperDocsTheme.accent,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            pillar.title,
            style: SuperDocsTheme.sansStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              height: 1.25,
              letterSpacing: -0.2,
              color: SuperDocsTheme.inkStrong,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            pillar.description,
            style: SuperDocsTheme.sansStyle(
              fontSize: 14.5,
              height: 1.55,
              color: SuperDocsTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPrimaryButton extends StatefulWidget {
  const _HeroPrimaryButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_HeroPrimaryButton> createState() => _HeroPrimaryButtonState();
}

class _HeroPrimaryButtonState extends State<_HeroPrimaryButton> {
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
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
          decoration: BoxDecoration(
            color: _hovered ? SuperDocsTheme.accentHover : SuperDocsTheme.accent,
            borderRadius: BorderRadius.circular(SuperDocsTheme.pillRadius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: SuperDocsTheme.sansStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_downward_rounded,
                size: 17,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroSecondaryLink extends StatefulWidget {
  const _HeroSecondaryLink({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_HeroSecondaryLink> createState() => _HeroSecondaryLinkState();
}

class _HeroSecondaryLinkState extends State<_HeroSecondaryLink> {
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: _hovered ? SuperDocsTheme.accentSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(SuperDocsTheme.pillRadius),
            border: Border.all(
              color: _hovered ? SuperDocsTheme.accentContainer : SuperDocsTheme.hairlineStrong,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  widget.label,
                  overflow: TextOverflow.ellipsis,
                  style: SuperDocsTheme.sansStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: SuperDocsTheme.accent,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.south_rounded,
                size: 16,
                color: SuperDocsTheme.accent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
