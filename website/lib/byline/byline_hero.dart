import "package:material_ui/material_ui.dart";
import "package:website/byline/byline_feature_section.dart";
import "package:website/byline/byline_theme.dart";

/// Editorial broadsheet hero section for Byline.
///
/// Mirrors the high-contrast print aesthetic of Medium's homepage:
/// - Warm `#F7F4ED` newsprint canvas and `#242424` horizontal broadsheet rules
/// - Oversized Regular-weight book serif headline paired with a flat screenprint
///   editorial illustration on desktop
/// - Genuine 2x Retina full-window app screenshot (architectural frame on desktop;
///   left-bleed oversized window on mobile `< 600px` with zero backdrop)
/// - Ruled 3-column print pillars strip below the showcase
class BylineHero extends StatelessWidget {
  static const heroScreenshotKey = Key("byline_hero_window_screenshot");
  static const double _heroAspectRatio = 1200.0 / 760.0;

  const BylineHero({
    super.key,
    required this.onExploreFeaturesTap,
    required this.onSuperEditorTap,
  });

  final VoidCallback onExploreFeaturesTap;
  final VoidCallback onSuperEditorTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = BylineTheme.isMobile(context);
    final isCompact = BylineTheme.isCompact(context);
    final hPad = BylineTheme.horizontalPadding(context);

    return ColoredBox(
      color: BylineTheme.canvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Editorial Hero Headline + Screenprint Illustration
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: BylineTheme.maxContentWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  hPad,
                  isMobile ? 36 : (isCompact ? 48 : 56),
                  hPad,
                  isMobile ? 32 : 42,
                ),
                child: isCompact
                    ? _buildHeadlineColumn(
                        isMobile: isMobile,
                        isCompact: isCompact,
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            flex: 7,
                            child: _buildHeadlineColumn(
                              isMobile: false,
                              isCompact: false,
                            ),
                          ),
                          const SizedBox(width: 48),
                          const Expanded(
                            flex: 5,
                            child: _EditorialPrintIllustration(),
                          ),
                        ],
                      ),
              ),
            ),
          ),

          // 2. Full-Window App Showcase (2x Retina screenshot)
          if (isMobile)
            const Padding(
              padding: EdgeInsets.only(bottom: 44),
              child: _MobileLeftBleedHeroWindow(),
            )
          else
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: BylineTheme.maxContentWidth),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 72),
                  child: const _DesktopHeroWindowFrame(),
                ),
              ),
            ),

          // 3. Signature Editorial Pillars Band (ruled print newspaper columns)
          const _EditorialPillarsBand(),
        ],
      ),
    );
  }

  Widget _buildHeadlineColumn({
    required bool isMobile,
    required bool isCompact,
  }) {
    final headlineSize = isMobile ? 46.0 : (isCompact ? 62.0 : 76.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: BylineTheme.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              "INDEPENDENT STORY EDITOR",
              style: BylineTheme.sansStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
                color: BylineTheme.inkMuted,
              ),
            ),
          ],
        ),
        SizedBox(height: isMobile ? 16 : 20),
        BylineBalancedHeading(
          text: "Premium independent publishing.",
          style: BylineTheme.serifStyle(
            fontSize: headlineSize,
            fontWeight: FontWeight.w400,
            height: 1.04,
            letterSpacing: isMobile ? -1.5 : -2.4,
            color: BylineTheme.inkStrong,
          ),
        ),
        SizedBox(height: isMobile ? 18 : 22),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Text(
            "A quiet writing room for essays, journalism, and visual stories—where clear typography and effortless publishing stay front and center.",
            style: BylineTheme.sansStyle(
              fontSize: isMobile ? 17.5 : 20,
              height: 1.48,
              color: BylineTheme.ink,
            ),
          ),
        ),
        SizedBox(height: isMobile ? 26 : 32),
        if (isMobile) ...[
          _HeroPrimaryPill(
            label: "Start exploring",
            onTap: onExploreFeaturesTap,
            fullWidth: true,
          ),
          const SizedBox(height: 14),
          Center(
            child: _HeroSecondaryLink(
              label: "Built with Super Editor ↓",
              onTap: onSuperEditorTap,
            ),
          ),
        ] else
          Wrap(
            spacing: 24,
            runSpacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _HeroPrimaryPill(
                label: "Start exploring",
                onTap: onExploreFeaturesTap,
              ),
              _HeroSecondaryLink(
                label: "Built with Super Editor ↓",
                onTap: onSuperEditorTap,
              ),
            ],
          ),
      ],
    );
  }
}

class _HeroPrimaryPill extends StatefulWidget {
  const _HeroPrimaryPill({
    required this.label,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_HeroPrimaryPill> createState() => _HeroPrimaryPillState();
}

class _HeroPrimaryPillState extends State<_HeroPrimaryPill> {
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
          width: widget.fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 14),
          alignment: widget.fullWidth ? Alignment.center : null,
          decoration: BoxDecoration(
            color: _isHovered ? BylineTheme.inkHover : BylineTheme.inkStrong,
            borderRadius: BorderRadius.circular(BylineTheme.pillRadius),
          ),
          child: Text(
            widget.label,
            style: BylineTheme.sansStyle(
              fontSize: 16.5,
              color: BylineTheme.surfaceWhite,
              height: 1.2,
            ),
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
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            widget.label,
            style: BylineTheme.sansStyle(
              fontSize: 15,
              color: _isHovered ? BylineTheme.inkPure : BylineTheme.inkMuted,
            ).copyWith(
              decoration: TextDecoration.underline,
              decorationColor: _isHovered ? BylineTheme.inkPure : BylineTheme.hairlineStrong,
            ),
          ),
        ),
      ),
    );
  }
}

/// Crisp architectural frame for Byline's 2x Retina full-window app screenshot on desktop.
class _DesktopHeroWindowFrame extends StatelessWidget {
  const _DesktopHeroWindowFrame();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BylineTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(BylineTheme.frameRadius),
        border: Border.all(color: BylineTheme.rule, width: 1),
        boxShadow: BylineTheme.printElevation,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(BylineTheme.frameRadius - 0.5),
        child: AspectRatio(
          aspectRatio: BylineHero._heroAspectRatio,
          child: Image.asset(
            "assets/images/byline_hero_window.png",
            key: BylineHero.heroScreenshotKey,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );
  }
}

/// Mobile `< 600px` hero screenshot treatment: zero decorative backdrop, enlarged full
/// app window shifted off-screen left so the centered editorial column fills the phone screen.
class _MobileLeftBleedHeroWindow extends StatelessWidget {
  static const _offScreenFraction = 0.175;
  static const _rightMargin = 14.0;

  const _MobileLeftBleedHeroWindow();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.maxWidth;
        final visibleWidth = (viewportWidth - _rightMargin).clamp(240.0, double.infinity);
        final screenshotWidth = visibleWidth / (1.0 - _offScreenFraction);
        final screenshotHeight = screenshotWidth / BylineHero._heroAspectRatio;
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
                    color: BylineTheme.surfaceWhite,
                    borderRadius: BorderRadius.circular(BylineTheme.frameRadius),
                    border: Border.all(color: BylineTheme.rule, width: 1),
                    boxShadow: BylineTheme.printElevation,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(BylineTheme.frameRadius - 0.5),
                    child: Image.asset(
                      "assets/images/byline_hero_window.png",
                      key: BylineHero.heroScreenshotKey,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.medium,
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

/// Flat screenprint editorial illustration echoing Medium's green-and-ink print artwork.
///
/// Zero gradients or bubbly blobs—uses crisp ink hairlines, warm parchment sheets,
/// botanical editorial green blocks, and typographic folio geometry.
class _EditorialPrintIllustration extends StatelessWidget {
  const _EditorialPrintIllustration();

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: CustomPaint(
        painter: _EditorialPrintPainter(),
      ),
    );
  }
}

class _EditorialPrintPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 400.0;
    final sy = size.height / 300.0;
    canvas
      ..save()
      ..scale(sx, sy);

    final inkStroke = Paint()
      ..color = BylineTheme.rule
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Back editorial green print plate
    canvas
      ..drawRect(
        const Rect.fromLTWH(138, 22, 232, 204),
        Paint()..color = BylineTheme.accent,
      )
      ..drawRect(
        const Rect.fromLTWH(138, 22, 232, 204),
        inkStroke,
      );

    // Subtle botanical / sun-horizon geometric block inside the green plate
    final darkLeaf = Path()
      ..moveTo(234, 226)
      ..cubicTo(242, 148, 294, 96, 370, 92)
      ..lineTo(370, 226)
      ..close();
    canvas
      ..drawPath(darkLeaf, Paint()..color = const Color(0xFF136911))
      ..drawCircle(
        const Offset(320, 74),
        22,
        Paint()..color = BylineTheme.canvas,
      )
      ..drawCircle(const Offset(320, 74), 22, inkStroke);

    // Foreground folded broadsheet page
    const sheetRect = Rect.fromLTWH(34, 52, 236, 218);
    canvas
      ..drawRect(
        sheetRect.shift(const Offset(6, 6)),
        Paint()..color = BylineTheme.inkStrong,
      )
      ..drawRect(sheetRect, Paint()..color = BylineTheme.surfaceWhite)
      ..drawRect(sheetRect, inkStroke)
      // Broadsheet masthead rule + kicker
      ..drawLine(const Offset(56, 76), const Offset(248, 76), inkStroke)
      ..drawRect(
        const Rect.fromLTWH(56, 86, 62, 6),
        Paint()..color = BylineTheme.accent,
      )
      // Oversized headline bars
      ..drawRect(
        const Rect.fromLTWH(56, 104, 174, 14),
        Paint()..color = BylineTheme.inkStrong,
      )
      ..drawRect(
        const Rect.fromLTWH(56, 126, 134, 14),
        Paint()..color = BylineTheme.inkStrong,
      )
      // Drop cap square + body prose rules
      ..drawRect(
        const Rect.fromLTWH(56, 158, 34, 34),
        Paint()..color = BylineTheme.canvas,
      )
      ..drawRect(const Rect.fromLTWH(56, 158, 34, 34), inkStroke);

    final proseBar = Paint()..color = BylineTheme.inkMuted.withValues(alpha: 0.45);
    canvas
      ..drawRect(const Rect.fromLTWH(100, 160, 148, 5), proseBar)
      ..drawRect(const Rect.fromLTWH(100, 173, 142, 5), proseBar)
      ..drawRect(const Rect.fromLTWH(100, 186, 124, 5), proseBar)
      ..drawRect(const Rect.fromLTWH(56, 206, 192, 5), proseBar)
      ..drawRect(const Rect.fromLTWH(56, 219, 176, 5), proseBar);

    // Three-dot editorial divider at bottom of broadsheet
    final dotPaint = Paint()..color = BylineTheme.inkStrong;
    for (final dx in const [138.0, 152.0, 166.0]) {
      canvas.drawCircle(Offset(dx, 244), 2.2, dotPaint);
    }

    // Floating editorial pill stamp ("Published")
    final pillRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(226, 224, 124, 34),
      const Radius.circular(17),
    );
    canvas
      ..drawRRect(pillRect, Paint()..color = BylineTheme.inkStrong)
      ..drawCircle(const Offset(246, 241), 5, Paint()..color = BylineTheme.accentRule)
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(260, 238, 72, 6),
          const Radius.circular(3),
        ),
        Paint()..color = BylineTheme.canvas,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(covariant _EditorialPrintPainter oldDelegate) => false;
}

class _EditorialPillarsBand extends StatelessWidget {
  static const List<({String num, String title, String body})> _pillars = [
    (
      num: "01",
      title: "Unhurried craft",
      body: "Formatting tools stay completely out of sight until you highlight text or open a fresh line.",
    ),
    (
      num: "02",
      title: "Broadsheet typography",
      body: "Positional kickers, drop caps, pull quotes, and breakout photography work together by default.",
    ),
    (
      num: "03",
      title: "Built to go to press",
      body: "Draft with newsroom TK reminders and margin notes, then verify your story preview before publishing.",
    ),
  ];

  const _EditorialPillarsBand();

  @override
  Widget build(BuildContext context) {
    final isCompact = BylineTheme.isCompact(context);
    final hPad = BylineTheme.horizontalPadding(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: BylineTheme.surfaceWhite,
        border: Border(
          top: BorderSide(color: BylineTheme.rule, width: 1),
          bottom: BorderSide(color: BylineTheme.rule, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: BylineTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: hPad,
              vertical: isCompact ? 32 : 44,
            ),
            child: isCompact
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < _pillars.length; i++) ...[
                        if (i > 0)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Divider(height: 1, color: BylineTheme.hairline),
                          ),
                        _PillarColumn(
                          number: _pillars[i].num,
                          title: _pillars[i].title,
                          body: _pillars[i].body,
                        ),
                      ],
                    ],
                  )
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < _pillars.length; i++) ...[
                          if (i > 0)
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 28),
                              child: VerticalDivider(width: 1, color: BylineTheme.hairline),
                            ),
                          Expanded(
                            child: _PillarColumn(
                              number: _pillars[i].num,
                              title: _pillars[i].title,
                              body: _pillars[i].body,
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

class _PillarColumn extends StatelessWidget {
  const _PillarColumn({
    required this.number,
    required this.title,
    required this.body,
  });

  final String number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          number,
          style: BylineTheme.sansStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: BylineTheme.accent,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          title,
          style: BylineTheme.serifStyle(
            fontSize: 23,
            fontWeight: FontWeight.w400,
            height: 1.2,
            letterSpacing: -0.4,
            color: BylineTheme.inkStrong,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          body,
          style: BylineTheme.sansStyle(
            fontSize: 15,
            height: 1.55,
            color: BylineTheme.inkMuted,
          ),
        ),
      ],
    );
  }
}
