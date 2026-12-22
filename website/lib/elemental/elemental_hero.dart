import "dart:math" as math;

import "package:material_ui/material_ui.dart";
import "package:website/elemental/elemental_features_data.dart";
import "package:website/elemental/elemental_logo.dart";
import "package:website/elemental/elemental_theme.dart";

/// Hero section closely mirroring `antigravity.google`:
/// - Crisp pure-white canvas with a restrained orbital micro-particle field
/// - Centered brand lockup above a large high-clarity display headline
/// - Dual full-pill CTAs (obsidian primary + mist tonal secondary)
/// - Full-window 2x Retina dark app screenshot (centered on desktop;
///   oversized left-bleed on mobile with zero decorative backdrop)
/// - Architectural 3-card value-proposition strip below.
class ElementalHero extends StatelessWidget {
  static const _heroAsset = "assets/images/elemental_hero_window.png";
  static const double _heroAspectRatio = 1200.0 / 760.0;
  static const _mobileOffScreenFraction = 0.28;
  static const _mobileRightMargin = 16.0;

  const ElementalHero({
    super.key,
    required this.onExploreFeaturesTap,
    required this.onSuperEditorTap,
  });

  final VoidCallback onExploreFeaturesTap;
  final VoidCallback onSuperEditorTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = ElementalTheme.isMobile(context);
    final isCompact = ElementalTheme.isCompact(context);
    final hPad = ElementalTheme.horizontalPadding(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero copy + subtle orbital particle backdrop (pure white canvas)
        Stack(
          children: [
            if (!isMobile)
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _OrbitalParticlesPainter(),
                  ),
                ),
              ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: ElementalTheme.maxHeroTextWidth),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    hPad,
                    isMobile ? 40 : 72,
                    hPad,
                    isMobile ? 36 : 56,
                  ),
                  child: Column(
                    children: [
                      ElementalWordmark(
                        markSize: isMobile ? 22 : 26,
                        fontSize: isMobile ? 18 : 21,
                      ),
                      SizedBox(height: isMobile ? 20 : 26),
                      ElementalBalancedHeading(
                        "Master every element of agentic coding.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: ElementalTheme.fontFamily,
                          fontSize: isMobile ? 38 : (isCompact ? 54 : 66),
                          fontWeight: FontWeight.w500,
                          letterSpacing: isMobile ? -1.4 : -2.2,
                          height: 1.06,
                          color: ElementalTheme.primaryInk,
                        ),
                      ),
                      SizedBox(height: isMobile ? 16 : 22),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: Text(
                          "Elemental unites an @-aware prompt composer, live Markdown artifacts, and inline diff reviews in one distraction-free desktop workspace.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: ElementalTheme.fontFamily,
                            fontSize: isMobile ? 16 : 19,
                            height: 1.5,
                            color: ElementalTheme.secondaryInk,
                          ),
                        ),
                      ),
                      SizedBox(height: isMobile ? 26 : 34),
                      if (isMobile)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _HeroPillButton(
                              label: "Explore features",
                              isPrimary: true,
                              expand: true,
                              onTap: onExploreFeaturesTap,
                            ),
                            const SizedBox(height: 10),
                            _HeroPillButton(
                              label: "Built with Super Editor",
                              isPrimary: false,
                              expand: true,
                              onTap: onSuperEditorTap,
                            ),
                          ],
                        )
                      else
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _HeroPillButton(
                              label: "Explore features",
                              isPrimary: true,
                              onTap: onExploreFeaturesTap,
                            ),
                            const SizedBox(width: 12),
                            _HeroPillButton(
                              label: "Built with Super Editor",
                              isPrimary: false,
                              onTap: onSuperEditorTap,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

        // Full-window 2x Retina app screenshot
        if (isMobile)
          _buildMobileLeftBleedShowcase()
        else
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: hPad),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: ElementalTheme.inverseSurface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: ElementalTheme.primaryInk.withValues(alpha: 0.12),
                    ),
                    boxShadow: ElementalTheme.heroWindowShadow,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: AspectRatio(
                      aspectRatio: _heroAspectRatio,
                      child: Image.asset(
                        _heroAsset,
                        key: const Key("elemental_hero_window_screenshot"),
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

        // Signature 3-card value-proposition strip ("Built for every builder" cadence)
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: ElementalTheme.maxContentWidth),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                hPad,
                isMobile ? 48 : 84,
                hPad,
                isMobile ? 28 : 48,
              ),
              child: _ElementalPillarsGrid(isCompact: isCompact, isMobile: isMobile),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLeftBleedShowcase() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.maxWidth;
        final visibleWidth = (viewportWidth - _mobileRightMargin).clamp(240.0, double.infinity);
        final screenshotWidth = visibleWidth / (1.0 - _mobileOffScreenFraction);
        final screenshotHeight = screenshotWidth / _heroAspectRatio;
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
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: ElementalTheme.inverseSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: ElementalTheme.primaryInk.withValues(alpha: 0.14),
                    ),
                    boxShadow: ElementalTheme.heroWindowShadow,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Image.asset(
                      _heroAsset,
                      key: const Key("elemental_hero_window_screenshot"),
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

class _ElementalPillarsGrid extends StatelessWidget {
  const _ElementalPillarsGrid({
    required this.isCompact,
    required this.isMobile,
  });

  final bool isCompact;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    if (isMobile || isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < ElementalCatalog.pillars.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            _PillarCard(pillar: ElementalCatalog.pillars[i], isMobile: isMobile),
          ],
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < ElementalCatalog.pillars.length; i++) ...[
            if (i > 0) const SizedBox(width: 20),
            Expanded(
              child: _PillarCard(pillar: ElementalCatalog.pillars[i], isMobile: false),
            ),
          ],
        ],
      ),
    );
  }
}

class _PillarCard extends StatelessWidget {
  const _PillarCard({
    required this.pillar,
    required this.isMobile,
  });

  final ElementalPillar pillar;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 20 : 28),
      decoration: BoxDecoration(
        color: ElementalTheme.surfaceContainer,
        borderRadius: BorderRadius.circular(ElementalTheme.cardRadius),
        border: Border.all(color: ElementalTheme.hairlineBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: ElementalTheme.accentTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ElementalTheme.accentBorder),
            ),
            child: Icon(
              pillar.icon,
              size: 20,
              color: ElementalTheme.accentDeep,
            ),
          ),
          SizedBox(height: isMobile ? 14 : 20),
          Text(
            pillar.title,
            style: TextStyle(
              fontFamily: ElementalTheme.fontFamily,
              fontSize: isMobile ? 18 : 20,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
              color: ElementalTheme.primaryInk,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            pillar.description,
            style: TextStyle(
              fontFamily: ElementalTheme.fontFamily,
              fontSize: isMobile ? 14.5 : 15.5,
              height: 1.5,
              color: ElementalTheme.secondaryInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPillButton extends StatefulWidget {
  const _HeroPillButton({
    required this.label,
    required this.isPrimary,
    required this.onTap,
    this.expand = false,
  });

  final String label;
  final bool isPrimary;
  final VoidCallback onTap;
  final bool expand;

  @override
  State<_HeroPillButton> createState() => _HeroPillButtonState();
}

class _HeroPillButtonState extends State<_HeroPillButton> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isPrimary
        ? (_hovered ? ElementalTheme.primaryButtonHover : ElementalTheme.primaryButton)
        : (_hovered ? ElementalTheme.tonalButtonHover : ElementalTheme.tonalButton);
    final fg = widget.isPrimary ? Colors.white : ElementalTheme.primaryInk;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: widget.expand ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 15),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(ElementalTheme.pillRadius),
          ),
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: ElementalTheme.fontFamily,
              fontSize: 15.5,
              fontWeight: FontWeight.w500,
              color: fg,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}

/// Restrained scattered orbital micro-dashes flanking the hero copy, echoing
/// `antigravity.google`'s signature subtle particle aura in Elemental hues.
class _OrbitalParticlesPainter extends CustomPainter {
  static const List<Color> _colors = [
    ElementalTheme.accentPrimary,
    ElementalTheme.accentBright,
    ElementalTheme.accentCyan,
    Color(0xFF6366F1),
    Color(0xFFF59E0B),
  ];

  const _OrbitalParticlesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height * 0.48;
    const count = 42;

    for (var i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 2 + (i.isEven ? 0.08 : -0.05);
      final ring = 0.56 + (i % 5) * 0.11;
      final rx = (size.width * 0.44) * ring;
      final ry = (size.height * 0.62) * ring;
      final x = centerX + math.cos(angle) * rx;
      final y = centerY + math.sin(angle) * ry;

      // Keep the center typography area completely clear.
      final dxNorm = (x - centerX).abs() / (size.width * 0.30);
      final dyNorm = (y - centerY).abs() / (size.height * 0.36);
      if (dxNorm < 1.0 && dyNorm < 1.0) {
        continue;
      }

      final paint = Paint()
        ..color = _colors[i % _colors.length].withValues(alpha: 0.42 - (i % 3) * 0.08)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = i % 4 == 0 ? 2.6 : 2.0;

      final len = 4.5 + (i % 3) * 2.2;
      final tangent = angle + math.pi * 0.32;
      canvas.drawLine(
        Offset(x - math.cos(tangent) * len * 0.5, y - math.sin(tangent) * len * 0.5),
        Offset(x + math.cos(tangent) * len * 0.5, y + math.sin(tangent) * len * 0.5),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
