import "package:material_ui/material_ui.dart";
import "package:website/elephant/elephant_logo.dart";
import "package:website/elephant/elephant_theme.dart";

/// Editorial hero section featuring the Elephant mascot, headline,
/// a full-window screenshot of the Elephant clone app, and a highlights strip.
class ElephantHero extends StatelessWidget {
  const ElephantHero({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = ElephantTheme.isMobile(context);
    final isCompact = ElephantTheme.isCompact(context);
    final horizontalPadding = ElephantTheme.horizontalPadding(context);

    return Padding(
      padding: EdgeInsets.only(
        top: isMobile ? 24 : 56,
        bottom: isMobile ? 40 : 72,
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: ElephantTheme.maxPageWidth),
                child: Column(
                  children: [
                    // Subtle eyebrow badge
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: ElephantTheme.accentSoft,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: ElephantTheme.accentBorder),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 12 : 14,
                          vertical: isMobile ? 6 : 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ElephantLogoMark(size: isMobile ? 15 : 16),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                "Built with Flutter & Super Editor",
                                style: TextStyle(
                                  fontFamily: "Aeonik",
                                  fontSize: isMobile ? 12.5 : 13,
                                  fontWeight: FontWeight.w700,
                                  color: ElephantTheme.accent,
                                  letterSpacing: 0.1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: isMobile ? 18 : 28),

                    // Editorial headline
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 780),
                      child: SelectableText.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: isMobile ? "Markdown notes\nyou’ll " : "Markdown notes you’ll\n"),
                            const TextSpan(
                              text: "never forget.",
                              style: TextStyle(color: ElephantTheme.accent),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: "Aeonik",
                          fontSize: isMobile ? 34 : (isCompact ? 48 : 60),
                          fontWeight: FontWeight.w700,
                          height: 1.08,
                          letterSpacing: isMobile ? -1.1 : -1.8,
                          color: ElephantTheme.headingInk,
                        ),
                      ),
                    ),
                    SizedBox(height: isMobile ? 14 : 20),

                    // Subtitle
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: SelectableText(
                        "Elephant is a serene, native-feeling Markdown notes editor—complete with live syntax "
                        "hide & reveal, editable tables, callouts, folding, and inline previews. "
                        "Every single interaction is built with Flutter and Super Editor.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: "Aeonik",
                          fontSize: isMobile ? 15.5 : 20,
                          fontWeight: FontWeight.w400,
                          height: 1.55,
                          color: ElephantTheme.bodyInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Generous breathing room between the editorial intro and app showcase
          SizedBox(height: isMobile ? 36 : 84),

          // App showcase: oversized left-bleed window on mobile, centered window on desktop
          _HeroAppWindowShowcase(
            isMobile: isMobile,
            horizontalPadding: horizontalPadding,
          ),
          SizedBox(height: isMobile ? 36 : 72),

          // Highlights strip
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: ElephantTheme.maxPageWidth),
                child: _HighlightsStrip(isMobile: isMobile),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroAppWindowShowcase extends StatelessWidget {
  static const double _desktopAspectRatio = 1200 / 760;
  static const _mobileOffScreenFraction = 0.30;
  static const _mobileRightMargin = 16.0;

  const _HeroAppWindowShowcase({
    required this.isMobile,
    required this.horizontalPadding,
  });

  final bool isMobile;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    if (isMobile) {
      // On narrow mobile screens, remove decorative backdrops, enlarge the full app
      // window screenshot, and shift ~30% off-screen to the left so the editor pane
      // fills the available viewport width legibly.
      return LayoutBuilder(
        builder: (context, constraints) {
          final viewportWidth = constraints.maxWidth;
          final visibleWidth = (viewportWidth - _mobileRightMargin).clamp(240.0, double.infinity);
          final screenshotWidth = visibleWidth / (1.0 - _mobileOffScreenFraction);
          final screenshotHeight = screenshotWidth / _desktopAspectRatio;
          final leftOffset = -screenshotWidth * _mobileOffScreenFraction;
          const radius = 16.0;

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
                      color: ElephantTheme.canvas,
                      borderRadius: BorderRadius.circular(radius),
                      border: Border.all(
                        color: ElephantTheme.cardBorder,
                        width: 1.0,
                      ),
                      boxShadow: ElephantTheme.heroWindowShadow,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(radius - 1),
                      child: Image.asset(
                        "assets/images/elephant_hero_window.png",
                        key: const Key("elephant_hero_window_screenshot"),
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.medium,
                        semanticLabel:
                            "Elephant app window showing the note list and Markdown editor built with Super Editor",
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

    const radius = 20.0;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1020),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Soft pastel geometric backdrop behind the desktop app window
              const Positioned.fill(
                top: 22,
                bottom: -24,
                left: -32,
                right: -32,
                child: CustomPaint(
                  painter: _HeroBackdropPainter(),
                ),
              ),

              // Elevated full-window screenshot of the Elephant desktop clone
              DecoratedBox(
                decoration: BoxDecoration(
                  color: ElephantTheme.canvas,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: ElephantTheme.cardBorder,
                    width: 1.2,
                  ),
                  boxShadow: ElephantTheme.heroWindowShadow,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(radius - 1),
                  child: AspectRatio(
                    aspectRatio: _desktopAspectRatio,
                    child: Image.asset(
                      "assets/images/elephant_hero_window.png",
                      key: const Key("elephant_hero_window_screenshot"),
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.medium,
                      semanticLabel:
                          "Full Elephant desktop app window showing the sidebar, note list, and Markdown editor built with Super Editor",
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

class _HeroBackdropPainter extends CustomPainter {
  const _HeroBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bluePaint = Paint()..color = ElephantTheme.pastelBlue;
    final blushPaint = Paint()..color = ElephantTheme.pastelBlush;
    final butterPaint = Paint()..color = ElephantTheme.pastelButter;
    final mintPaint = Paint()..color = ElephantTheme.pastelMint;

    // Large soft rounded sky-blue pill on top-left
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width * 0.56, size.height * 0.72),
          const Radius.circular(46),
        ),
        bluePaint,
      )
      // Warm butter rounded organic accent on bottom-right
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            size.width * 0.44,
            size.height * 0.28,
            size.width * 0.56,
            size.height * 0.72,
          ),
          const Radius.circular(46),
        ),
        butterPaint,
      )
      // Playful soft blush circle top-right
      ..drawCircle(
        Offset(size.width * 0.95, size.height * 0.13),
        size.height * 0.13,
        blushPaint,
      )
      // Playful mint circle bottom-left
      ..drawCircle(
        Offset(size.width * 0.05, size.height * 0.89),
        size.height * 0.12,
        mintPaint,
      );
  }

  @override
  bool shouldRepaint(_HeroBackdropPainter oldDelegate) => false;
}

class _HighlightsStrip extends StatelessWidget {
  const _HighlightsStrip({required this.isMobile});

  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    if (isMobile) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: ElephantTheme.subtleSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: ElephantTheme.cardBorder),
        ),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HighlightBadge(
                icon: Icons.layers_outlined,
                title: "Built with Flutter",
                subtitle: "Custom document layout—no WebViews",
              ),
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(color: ElephantTheme.divider, height: 1),
              ),
              _HighlightBadge(
                icon: Icons.code_rounded,
                title: "Open Source Clone",
                subtitle: "Built with Super Editor",
              ),
            ],
          ),
        ),
      );
    }

    return const Wrap(
      spacing: 44,
      runSpacing: 20,
      alignment: WrapAlignment.center,
      children: [
        _HighlightBadge(
          icon: Icons.layers_outlined,
          title: "Built with Flutter",
          subtitle: "Custom document layout—no WebViews",
        ),
        _HighlightBadge(
          icon: Icons.code_rounded,
          title: "Open Source Clone",
          subtitle: "Built with Super Editor",
        ),
      ],
    );
  }
}

class _HighlightBadge extends StatelessWidget {
  const _HighlightBadge({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: const BoxDecoration(
            color: ElephantTheme.accentSoft,
            shape: BoxShape.circle,
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(
              icon,
              size: 20,
              color: ElephantTheme.accent,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: "Aeonik",
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: ElephantTheme.headingInk,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: "Aeonik",
                  fontSize: 13,
                  color: ElephantTheme.secondaryInk,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
