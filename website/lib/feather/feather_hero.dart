import "package:material_ui/material_ui.dart";
import "package:website/feather/feather_feature_section.dart";
import "package:website/feather/feather_features_data.dart";
import "package:website/feather/feather_theme.dart";

/// Hero showcase + signature architectural 3-pillar strip for Feather.
///
/// Mirrors the cool studio-gray `#F4F5F5` hero backdrop, top announcement badge,
/// centered editorial headline, dark-bezel laptop showcase frame on desktop,
/// clean left-bleed oversized window on mobile (`< 600 px`), and hairline-divided
/// value-proposition row on the white canvas below.
class FeatherHero extends StatelessWidget {
  static const heroScreenshotKey = Key("feather_hero_screenshot");
  static const _mobileOffScreenFraction = 0.25;
  static const _mobileRightMargin = 16.0;

  const FeatherHero({
    super.key,
    required this.onExploreFeaturesTap,
    required this.onSuperEditorTap,
  });

  final VoidCallback onExploreFeaturesTap;
  final VoidCallback onSuperEditorTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = FeatherTheme.isMobile(context);
    final isCompact = FeatherTheme.isCompact(context);
    final hPad = FeatherTheme.horizontalPadding(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Studio-Gray Hero Stage (#F4F5F5 fading cleanly into #FFFFFF beneath the showcase window)
        ColoredBox(
          color: FeatherTheme.heroStudio,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: FeatherTheme.narrowMaxWidth),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      hPad,
                      isMobile ? 28 : 48,
                      hPad,
                      isMobile ? 24 : 36,
                    ),
                    child: Column(
                      children: [
                        // Signature release announcement pill
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: FeatherTheme.accent,
                            borderRadius: BorderRadius.circular(FeatherTheme.badgeRadius),
                          ),
                          child: Text(
                            isMobile
                                ? "Feather 2.0  •  Rich text, code, math & tables"
                                : "Feather 2.0  •  Inline math, code blocks, checklists, media & tables",
                            textAlign: TextAlign.center,
                            style: FeatherTheme.sansStyle(
                              fontSize: isMobile ? 12.5 : 13.5,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                              color: FeatherTheme.navy,
                            ),
                          ),
                        ),
                        SizedBox(height: isMobile ? 20 : 26),

                        // Centered Display Headline
                        FeatherBalancedHeading(
                          text: "Your feather-light rich text editor.",
                          textAlign: TextAlign.center,
                          style: FeatherTheme.sansStyle(
                            fontSize: isMobile
                                ? 36
                                : isCompact
                                    ? 48
                                    : 58,
                            fontWeight: FontWeight.w500,
                            height: 1.08,
                            letterSpacing: isMobile ? -0.9 : -1.5,
                            color: FeatherTheme.inkStrong,
                          ),
                        ),
                        SizedBox(height: isMobile ? 14 : 18),

                        // Product Subtitle
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 660),
                          child: Text(
                            "A fast, structured editing surface for prose, checklists, code, math, "
                            "media, and tables—effortless to write in and clean by design.",
                            textAlign: TextAlign.center,
                            style: FeatherTheme.sansStyle(
                              fontSize: isMobile ? 16 : 18.5,
                              fontWeight: FontWeight.w400,
                              height: 1.55,
                              color: FeatherTheme.inkMuted,
                            ),
                          ),
                        ),
                        SizedBox(height: isMobile ? 22 : 28),

                        // Sharp Architectural CTA + subtle Super Editor anchor link
                        if (isMobile)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _HeroPrimaryActionButton(
                                label: "EXPLORE FEATURES",
                                onTap: onExploreFeaturesTap,
                                fullWidth: true,
                              ),
                              const SizedBox(height: 12),
                              Center(
                                child: _SubtleHeroLink(
                                  label: "Built with Super Editor ↓",
                                  onTap: onSuperEditorTap,
                                ),
                              ),
                            ],
                          )
                        else
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 22,
                            runSpacing: 12,
                            children: [
                              _HeroPrimaryActionButton(
                                label: "EXPLORE FEATURES",
                                onTap: onExploreFeaturesTap,
                              ),
                              _SubtleHeroLink(
                                label: "Built with Super Editor ↓",
                                onTap: onSuperEditorTap,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              // 2. Hero Window Showcase — Desktop Dark-Bezel Frame vs. Mobile Left-Bleed Oversized Window
              if (isMobile)
                Padding(
                  padding: const EdgeInsets.only(bottom: 28),
                  child: _MobileLeftBleedHeroWindow(),
                )
              else
                _DesktopLaptopHeroWindow(horizontalPadding: hPad),
            ],
          ),
        ),

        // 3. Signature Detail & 3-Pillar Hairline-Divided Band (#FFFFFF)
        DecoratedBox(
          decoration: const BoxDecoration(
            color: FeatherTheme.canvas,
            border: Border(
              top: BorderSide(color: FeatherTheme.hairlineLight),
              bottom: BorderSide(color: FeatherTheme.hairlineLight),
            ),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: FeatherTheme.contentMaxWidth),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: hPad,
                  vertical: isMobile ? 48 : 72,
                ),
                child: Column(
                  children: [
                    FeatherBalancedHeading(
                      text: "Structured. Effortless. Ready for Anything.",
                      textAlign: TextAlign.center,
                      style: FeatherTheme.sansStyle(
                        fontSize: isMobile ? 27 : 36,
                        fontWeight: FontWeight.w400,
                        height: 1.2,
                        letterSpacing: isMobile ? -0.3 : 0.4,
                        color: FeatherTheme.inkStrong,
                      ),
                    ),
                    SizedBox(height: isMobile ? 28 : 44),
                    if (isCompact)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < FeatherCatalog.pillars.length; i++) ...[
                            if (i > 0) const SizedBox(height: 16),
                            _PillarCard(
                              pillar: FeatherCatalog.pillars[i],
                              isCompact: true,
                            ),
                          ],
                        ],
                      )
                    else
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < FeatherCatalog.pillars.length; i++) ...[
                              if (i > 0)
                                const VerticalDivider(
                                  width: 1,
                                  thickness: 1,
                                  color: FeatherTheme.hairline,
                                ),
                              Expanded(
                                child: _PillarCard(
                                  pillar: FeatherCatalog.pillars[i],
                                  isCompact: false,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DesktopLaptopHeroWindow extends StatelessWidget {
  const _DesktopLaptopHeroWindow({required this.horizontalPadding});

  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1060),
        child: Padding(
          padding: EdgeInsets.fromLTRB(horizontalPadding, 6, horizontalPadding, 0),
          child: Container(
            decoration: BoxDecoration(
              color: FeatherTheme.laptopBezel,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(FeatherTheme.laptopRadius),
              ),
              border: const Border(
                top: BorderSide(color: FeatherTheme.laptopRim, width: 3),
                left: BorderSide(color: FeatherTheme.laptopRim, width: 3),
                right: BorderSide(color: FeatherTheme.laptopRim, width: 3),
              ),
              boxShadow: FeatherTheme.heroWindowShadows,
            ),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Subtle camera cluster matching quilljs.com's laptop frame
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _cameraDot(active: false),
                    const SizedBox(width: 8),
                    _cameraDot(active: true),
                    const SizedBox(width: 8),
                    _cameraDot(active: false),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                  child: AspectRatio(
                    aspectRatio: FeatherCatalog.heroAspectRatio,
                    child: Image.asset(
                      FeatherCatalog.heroImageAsset,
                      key: FeatherHero.heroScreenshotKey,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.medium,
                      semanticLabel: "Feather rich text editor desktop window showing formatted notes, checklist, code block, formula, and table",
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cameraDot({required bool active}) {
    return Container(
      width: active ? 8 : 5,
      height: active ? 8 : 5,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? const Color(0xFF393E4F) : const Color(0xFF282B36),
        border: Border.all(
          color: active ? FeatherTheme.accent.withValues(alpha: 0.45) : Colors.transparent,
          width: 1,
        ),
      ),
    );
  }
}

class _MobileLeftBleedHeroWindow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.maxWidth;
        final visibleWidth = (viewportWidth - FeatherHero._mobileRightMargin).clamp(240.0, double.infinity);
        final screenshotWidth = visibleWidth / (1.0 - FeatherHero._mobileOffScreenFraction);
        final screenshotHeight = screenshotWidth / FeatherCatalog.heroAspectRatio;
        final leftOffset = -screenshotWidth * FeatherHero._mobileOffScreenFraction;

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
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: FeatherTheme.hairline),
                    boxShadow: FeatherTheme.heroWindowShadows,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      FeatherCatalog.heroImageAsset,
                      key: FeatherHero.heroScreenshotKey,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.medium,
                      semanticLabel: "Feather rich text editor window showing toolbar, formatted prose, code block, formula, and table",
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

class _PillarCard extends StatelessWidget {
  const _PillarCard({
    required this.pillar,
    required this.isCompact,
  });

  final FeatherPillar pillar;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: isCompact ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: FeatherTheme.accentSurface,
            borderRadius: BorderRadius.circular(FeatherTheme.badgeRadius),
            border: Border.all(color: FeatherTheme.accentBorder),
          ),
          child: Icon(
            pillar.icon,
            size: 22,
            color: FeatherTheme.accentText,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          pillar.title,
          textAlign: isCompact ? TextAlign.start : TextAlign.center,
          style: FeatherTheme.sansStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            height: 1.25,
            color: FeatherTheme.inkStrong,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          pillar.description,
          textAlign: isCompact ? TextAlign.start : TextAlign.center,
          style: FeatherTheme.sansStyle(
            fontSize: 15,
            fontWeight: FontWeight.w400,
            height: 1.6,
            color: FeatherTheme.inkMuted,
          ),
        ),
      ],
    );

    if (isCompact) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: FeatherTheme.surfaceRecessed,
          borderRadius: BorderRadius.circular(FeatherTheme.cardRadius),
          border: Border.all(color: FeatherTheme.hairlineLight),
        ),
        child: content,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 8),
      child: content,
    );
  }
}

class _HeroPrimaryActionButton extends StatefulWidget {
  const _HeroPrimaryActionButton({
    required this.label,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_HeroPrimaryActionButton> createState() => _HeroPrimaryActionButtonState();
}

class _HeroPrimaryActionButtonState extends State<_HeroPrimaryActionButton> {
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
          alignment: widget.fullWidth ? Alignment.center : null,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          decoration: BoxDecoration(
            color: _hovered ? FeatherTheme.navy : FeatherTheme.accent,
            borderRadius: BorderRadius.circular(FeatherTheme.actionRadius),
            border: Border.all(
              color: _hovered ? FeatherTheme.navy : FeatherTheme.accent,
              width: 2,
            ),
          ),
          child: Text(
            widget.label,
            style: FeatherTheme.sansStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.8,
              height: 1.0,
              color: _hovered ? FeatherTheme.inkOnDark : FeatherTheme.navy,
            ),
          ),
        ),
      ),
    );
  }
}

class _SubtleHeroLink extends StatefulWidget {
  const _SubtleHeroLink({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_SubtleHeroLink> createState() => _SubtleHeroLinkState();
}

class _SubtleHeroLinkState extends State<_SubtleHeroLink> {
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Text(
            widget.label,
            style: FeatherTheme.sansStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: _hovered ? FeatherTheme.inkStrong : FeatherTheme.accentText,
              decoration: _hovered ? TextDecoration.underline : TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}
