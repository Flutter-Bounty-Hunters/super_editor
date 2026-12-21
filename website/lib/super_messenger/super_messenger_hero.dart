import "package:material_ui/material_ui.dart";
import "package:website/super_messenger/super_messenger_feature_section.dart";
import "package:website/super_messenger/super_messenger_features_data.dart";
import "package:website/super_messenger/super_messenger_logo.dart";
import "package:website/super_messenger/super_messenger_theme.dart";

/// Hero section and 3-pillar value strip for Super Messenger.
///
/// Features centered high-contrast display typography, clean pill CTAs, the
/// genuine 2× split-window hero screenshot (`super_messenger_hero_window.png`)
/// on desktop, and a mobile left-bleed frame that reveals the active
/// conversation cleanly on narrow screens.
class SuperMessengerHero extends StatelessWidget {
  static const heroScreenshotKey = Key("super_messenger_hero_screenshot");
  static const _mobileOffScreenFraction = 0.29;
  static const _mobileRightMargin = 16.0;

  const SuperMessengerHero({
    super.key,
    required this.onExploreFeaturesTap,
    required this.onSuperEditorTap,
  });

  final VoidCallback onExploreFeaturesTap;
  final VoidCallback onSuperEditorTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = SuperMessengerTheme.isMobile(context);
    final isCompact = SuperMessengerTheme.isCompact(context);
    final hPad = SuperMessengerTheme.horizontalPadding(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.45, 1.0],
          colors: [
            Color(0xFFF7F9FC),
            SuperMessengerTheme.canvas,
            SuperMessengerTheme.canvas,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Centered Product Hero Lockup
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: SuperMessengerTheme.narrowMaxWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  hPad,
                  isMobile ? 34 : 64,
                  hPad,
                  isMobile ? 28 : 44,
                ),
                child: Column(
                  children: [
                    // Subtle brand badge pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        color: SuperMessengerTheme.surfaceBento,
                        borderRadius: BorderRadius.circular(SuperMessengerTheme.pillRadius),
                        border: Border.all(color: SuperMessengerTheme.hairline),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SuperMessengerLogoMark(size: 18),
                          const SizedBox(width: 8),
                          Text(
                            "Super Messenger",
                            style: SuperMessengerTheme.sansStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: SuperMessengerTheme.inkStrong,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isMobile ? 20 : 24),

                    // Tight-tracked display headline
                    SuperMessengerBalancedHeading(
                      text: "Conversations that feel alive.",
                      textAlign: TextAlign.center,
                      style: SuperMessengerTheme.sansStyle(
                        fontSize: isMobile
                            ? 38
                            : isCompact
                                ? 52
                                : 64,
                        fontWeight: FontWeight.w700,
                        height: 1.05,
                        letterSpacing: isMobile ? -1.2 : -2.0,
                        color: SuperMessengerTheme.inkStrong,
                      ),
                    ),
                    SizedBox(height: isMobile ? 16 : 20),

                    // Concise product subtitle
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 660),
                      child: Text(
                        "Style single words with motion, react with expressive badges, "
                        "run live group polls, and send full-screen celebrations—all inside one fluid chat.",
                        textAlign: TextAlign.center,
                        style: SuperMessengerTheme.sansStyle(
                          fontSize: isMobile ? 16.5 : 19.5,
                          fontWeight: FontWeight.w400,
                          height: 1.5,
                          color: SuperMessengerTheme.inkMuted,
                        ),
                      ),
                    ),
                    SizedBox(height: isMobile ? 24 : 32),

                    // Primary blue pill CTA + understated secondary link
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 14,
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

          // 2. Full-Window App Screenshot (Desktop framed bento stage vs. Mobile left-bleed)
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
              constraints: const BoxConstraints(maxWidth: SuperMessengerTheme.contentMaxWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  hPad,
                  isMobile ? 44 : 68,
                  hPad,
                  isMobile ? 44 : 72,
                ),
                child: _SuperMessengerPillarStrip(isCompact: isCompact),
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
        color: SuperMessengerTheme.surfaceBento,
        borderRadius: BorderRadius.circular(SuperMessengerTheme.bentoRadius),
        border: Border.all(color: SuperMessengerTheme.hairline),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: SuperMessengerTheme.canvas,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: SuperMessengerTheme.hairlineStrong),
          boxShadow: SuperMessengerTheme.heroWindowShadows,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: AspectRatio(
            aspectRatio: SuperMessengerCatalog.heroAspectRatio,
            child: Image.asset(
              SuperMessengerCatalog.heroImageAsset,
              key: SuperMessengerHero.heroScreenshotKey,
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
        final visibleWidth = (viewportWidth - SuperMessengerHero._mobileRightMargin).clamp(240.0, double.infinity);
        final screenshotWidth = visibleWidth / (1.0 - SuperMessengerHero._mobileOffScreenFraction);
        final screenshotHeight = screenshotWidth / SuperMessengerCatalog.heroAspectRatio;
        final leftOffset = -screenshotWidth * SuperMessengerHero._mobileOffScreenFraction;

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
                    color: SuperMessengerTheme.canvas,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: SuperMessengerTheme.hairlineStrong),
                    boxShadow: SuperMessengerTheme.heroWindowShadows,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: Image.asset(
                      SuperMessengerCatalog.heroImageAsset,
                      key: SuperMessengerHero.heroScreenshotKey,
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

class _SuperMessengerPillarStrip extends StatelessWidget {
  const _SuperMessengerPillarStrip({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < SuperMessengerCatalog.pillars.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            _PillarCard(pillar: SuperMessengerCatalog.pillars[i]),
          ],
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < SuperMessengerCatalog.pillars.length; i++) ...[
            if (i > 0) const SizedBox(width: 24),
            Expanded(
              child: _PillarCard(pillar: SuperMessengerCatalog.pillars[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _PillarCard extends StatelessWidget {
  const _PillarCard({required this.pillar});

  final SuperMessengerPillar pillar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: SuperMessengerTheme.surfaceBento,
        borderRadius: BorderRadius.circular(SuperMessengerTheme.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: SuperMessengerTheme.accentSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              pillar.icon,
              size: 22,
              color: SuperMessengerTheme.accent,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            pillar.title,
            style: SuperMessengerTheme.sansStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              height: 1.22,
              letterSpacing: -0.35,
              color: SuperMessengerTheme.inkStrong,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            pillar.description,
            style: SuperMessengerTheme.sansStyle(
              fontSize: 15,
              height: 1.55,
              color: SuperMessengerTheme.inkMuted,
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
            color: _hovered ? SuperMessengerTheme.accentHover : SuperMessengerTheme.accent,
            borderRadius: BorderRadius.circular(SuperMessengerTheme.pillRadius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: SuperMessengerTheme.sansStyle(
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
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          decoration: BoxDecoration(
            color: _hovered ? SuperMessengerTheme.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(SuperMessengerTheme.pillRadius),
            border: Border.all(
              color: _hovered ? SuperMessengerTheme.accent : SuperMessengerTheme.hairlineStrong,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  widget.label,
                  overflow: TextOverflow.ellipsis,
                  style: SuperMessengerTheme.sansStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: SuperMessengerTheme.accent,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.south_rounded,
                size: 16,
                color: SuperMessengerTheme.accent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
