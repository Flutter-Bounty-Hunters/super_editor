import "package:material_ui/material_ui.dart";
import "package:website/amber/amber_logo.dart";
import "package:website/amber/amber_theme.dart";

/// Full obsidian.md-inspired Hero + Signature Pillars & Glossy App Icon section.
class AmberHero extends StatelessWidget {
  const AmberHero({
    super.key,
    required this.onExploreDemosTap,
    required this.onSuperEditorTap,
  });

  final VoidCallback onExploreDemosTap;
  final VoidCallback onSuperEditorTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = AmberTheme.isMobile(context);
    final horizontalPadding = AmberTheme.horizontalPadding(context);

    return Stack(
      children: [
        // Subtle basalt ambient warm-amber radial sheen on desktop
        if (!isMobile)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _BasaltAmberGlowPainter(),
              ),
            ),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Hero headline, subtitle & primary CTA (left-aligned on desktop, centered on mobile)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AmberTheme.maxContentWidth),
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      isMobile ? 40 : 88,
                      horizontalPadding,
                      isMobile ? 36 : 56,
                    ),
                    child: Column(
                      crossAxisAlignment: isMobile ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: AmberTheme.maxHeroTextWidth),
                          child: Column(
                            crossAxisAlignment: isMobile ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Store your brain.",
                                textAlign: isMobile ? TextAlign.center : TextAlign.start,
                                style: AmberTheme.displayTitle(context),
                              ),
                              SizedBox(height: isMobile ? 16 : 24),
                              Text(
                                "Capture fleeting thoughts and connected ideas in Amber.",
                                textAlign: isMobile ? TextAlign.center : TextAlign.start,
                                style: TextStyle(
                                  fontFamily: AmberTheme.fontFamily,
                                  fontSize: isMobile ? 21 : 30,
                                  fontWeight: FontWeight.w400,
                                  height: 1.32,
                                  letterSpacing: -0.4,
                                  color: AmberTheme.mutedInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: isMobile ? 28 : 34),
                        if (isMobile)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _AmberHeroPrimaryButton(
                                label: "Explore features",
                                fullWidth: true,
                                onTap: onExploreDemosTap,
                              ),
                              const SizedBox(height: 14),
                              Center(
                                child: _AmberAccentTextLink(
                                  label: "Built with Super Editor",
                                  onTap: onSuperEditorTap,
                                ),
                              ),
                            ],
                          )
                        else
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _AmberHeroPrimaryButton(
                                label: "Explore features",
                                onTap: onExploreDemosTap,
                              ),
                              const SizedBox(width: 24),
                              _AmberAccentTextLink(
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
            ),

            // 2. Full-window 2x Retina app screenshot
            //    - Desktop: centered dark elevated bezel with ring-white/18 & subtle amber halo
            //    - Mobile: zero decorative backdrop; enlarged & shifted 25% off-screen left
            if (isMobile)
              const _AmberMobileHeroWindow()
            else
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AmberTheme.maxContentWidth),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                    child: const _AmberDesktopHeroWindow(),
                  ),
                ),
              ),

            // 3. Signature obsidian.md 2-column divided pillars + glossy dark squircle logo tile
            SizedBox(height: isMobile ? 56 : 112),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AmberTheme.maxContentWidth),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  child: _AmberPillarsAndIconShowcase(
                    onExploreDemosTap: onExploreDemosTap,
                  ),
                ),
              ),
            ),
            SizedBox(height: isMobile ? 32 : 56),
          ],
        ),
      ],
    );
  }
}

class _AmberDesktopHeroWindow extends StatelessWidget {
  const _AmberDesktopHeroWindow();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AmberTheme.radiusWindow),
        border: Border.all(color: AmberTheme.windowRing),
        boxShadow: AmberTheme.heroWindowShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AmberTheme.radiusWindow - 1),
        child: Image.asset(
          "assets/images/amber_hero_window.png",
          key: const Key("amber_hero_window_screenshot"),
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}

class _AmberMobileHeroWindow extends StatelessWidget {
  static const double _screenshotAspectRatio = 2400.0 / 1520.0;
  static const _offScreenFraction = 0.25;
  static const _rightMargin = 16.0;

  const _AmberMobileHeroWindow();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.maxWidth;
        final visibleWidth = (viewportWidth - _rightMargin).clamp(240.0, double.infinity);
        final screenshotWidth = visibleWidth / (1.0 - _offScreenFraction);
        final screenshotHeight = screenshotWidth / _screenshotAspectRatio;
        final leftOffset = -screenshotWidth * _offScreenFraction;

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
                    borderRadius: BorderRadius.circular(AmberTheme.radiusWindow),
                    border: Border.all(color: AmberTheme.windowRing),
                    boxShadow: AmberTheme.heroWindowShadow,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AmberTheme.radiusWindow - 1),
                    child: Image.asset(
                      "assets/images/amber_hero_window.png",
                      key: const Key("amber_hero_window_screenshot"),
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

/// Mirrors obsidian.md's iconic 2-column section: 3 hairline-divided editorial
/// pillars on the left, paired with a glossy dark squircle app icon card on the right.
class _AmberPillarsAndIconShowcase extends StatelessWidget {
  const _AmberPillarsAndIconShowcase({
    required this.onExploreDemosTap,
  });

  final VoidCallback onExploreDemosTap;

  @override
  Widget build(BuildContext context) {
    final isCompact = AmberTheme.isCompact(context);

    const pillars = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PillarRow(
          title: "Capture thoughts intact.",
          description:
              "Fleeting ideas disappear fast. Catch them in live Markdown before they slip away—with a fast, responsive editor that stays out of your way on every keystroke.",
          showTopDivider: false,
        ),
        _PillarRow(
          title: "Keep every specimen clear.",
          description:
              "From 13 themed callouts and visual tables to wikilinks, footnotes, and typed YAML properties—every detail stays structured and visible at a glance.",
          showTopDivider: true,
        ),
        _PillarRow(
          title: "Preserved for the long haul.",
          description:
              "Real amber keeps what it holds for millennia. Plain Markdown and portable YAML sit beneath every rich block so your notes never rot or lock you in.",
          showTopDivider: true,
        ),
      ],
    );

    final iconShowcase = _GlossyLogoTileShowcase(
      onExploreTap: onExploreDemosTap,
    );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          pillars,
          const SizedBox(height: 52),
          Center(child: iconShowcase),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Expanded(flex: 6, child: pillars),
        const SizedBox(width: 64),
        Expanded(
          flex: 5,
          child: Center(child: iconShowcase),
        ),
      ],
    );
  }
}

class _PillarRow extends StatelessWidget {
  const _PillarRow({
    required this.title,
    required this.description,
    required this.showTopDivider,
  });

  final String title;
  final String description;
  final bool showTopDivider;

  @override
  Widget build(BuildContext context) {
    final isMobile = AmberTheme.isMobile(context);

    return Container(
      padding: EdgeInsets.only(
        top: showTopDivider ? (isMobile ? 18 : 22) : 0,
        bottom: isMobile ? 18 : 22,
      ),
      decoration: showTopDivider
          ? const BoxDecoration(
              border: Border(
                top: BorderSide(color: AmberTheme.hairlineBorder),
              ),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: AmberTheme.fontFamily,
              fontSize: isMobile ? 19 : 23,
              fontWeight: FontWeight.w500,
              height: 1.3,
              letterSpacing: -0.3,
              color: AmberTheme.headingInk,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: TextStyle(
              fontFamily: AmberTheme.fontFamily,
              fontSize: isMobile ? 16 : 19,
              fontWeight: FontWeight.w400,
              height: 1.5,
              color: AmberTheme.mutedInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlossyLogoTileShowcase extends StatefulWidget {
  const _GlossyLogoTileShowcase({
    required this.onExploreTap,
  });

  final VoidCallback onExploreTap;

  @override
  State<_GlossyLogoTileShowcase> createState() => _GlossyLogoTileShowcaseState();
}

class _GlossyLogoTileShowcaseState extends State<_GlossyLogoTileShowcase> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isMobile = AmberTheme.isMobile(context);
    final tileSize = isMobile ? 176.0 : 232.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTap: widget.onExploreTap,
            child: AnimatedScale(
              scale: _hovered ? 1.02 : 1.0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: Container(
                width: tileSize,
                height: tileSize,
                decoration: BoxDecoration(
                  color: AmberTheme.surface,
                  borderRadius: BorderRadius.circular(tileSize * 0.21),
                  border: Border.all(
                    color: _hovered ? AmberTheme.cardRingHover : AmberTheme.cardRing,
                  ),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF282420),
                      Color(0xFF1D1D1D),
                      Color(0xFF181818),
                    ],
                  ),
                  boxShadow: AmberTheme.logoTileShadow,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Soft warm amber underside glow inside tile
                    Container(
                      width: tileSize * 0.62,
                      height: tileSize * 0.62,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AmberTheme.accentGlow.withValues(alpha: _hovered ? 0.28 : 0.18),
                            blurRadius: 42,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                    ),
                    AmberLogoMark(size: tileSize * 0.66),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        Text(
          "Amber",
          style: TextStyle(
            fontFamily: AmberTheme.fontFamily,
            fontSize: isMobile ? 30 : 34,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.9,
            color: AmberTheme.brightInk,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          "Preserve what matters.",
          style: TextStyle(
            fontFamily: AmberTheme.fontFamily,
            fontSize: isMobile ? 18 : 21,
            fontWeight: FontWeight.w500,
            color: AmberTheme.bodyInk,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 4),
        _AmberAccentTextLink(
          label: "Explore features",
          fontSize: isMobile ? 18 : 21,
          onTap: widget.onExploreTap,
        ),
      ],
    );
  }
}

class _AmberHeroPrimaryButton extends StatefulWidget {
  const _AmberHeroPrimaryButton({
    required this.label,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_AmberHeroPrimaryButton> createState() => _AmberHeroPrimaryButtonState();
}

class _AmberHeroPrimaryButtonState extends State<_AmberHeroPrimaryButton> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: widget.fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          decoration: BoxDecoration(
            color: _hovered ? AmberTheme.accentButtonHover : AmberTheme.accentButton,
            borderRadius: BorderRadius.circular(AmberTheme.radiusButton),
          ),
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AmberTheme.fontFamily,
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: AmberTheme.brightInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _AmberAccentTextLink extends StatefulWidget {
  const _AmberAccentTextLink({
    required this.label,
    required this.onTap,
    this.fontSize = 17,
  });

  final String label;
  final VoidCallback onTap;
  final double fontSize;

  @override
  State<_AmberAccentTextLink> createState() => _AmberAccentTextLinkState();
}

class _AmberAccentTextLinkState extends State<_AmberAccentTextLink> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            widget.label,
            style: TextStyle(
              fontFamily: AmberTheme.fontFamily,
              fontSize: widget.fontSize,
              fontWeight: FontWeight.w500,
              color: _hovered ? AmberTheme.accentTextHover : AmberTheme.accentText,
            ),
          ),
        ),
      ),
    );
  }
}

/// Restrained basalt-style ambient warm amber radial wash behind the hero window.
class _BasaltAmberGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final topRightGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.55, -0.35),
        radius: 0.72,
        colors: [
          AmberTheme.accentGlow.withValues(alpha: 0.08),
          AmberTheme.accentDark.withValues(alpha: 0.03),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Offset.zero & size);

    final bottomLeftGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.65, 0.42),
        radius: 0.65,
        colors: [
          AmberTheme.accent.withValues(alpha: 0.06),
          Colors.transparent,
        ],
        stops: const [0.0, 1.0],
      ).createShader(Offset.zero & size);

    canvas
      ..drawRect(Offset.zero & size, topRightGlow)
      ..drawRect(Offset.zero & size, bottomLeftGlow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
