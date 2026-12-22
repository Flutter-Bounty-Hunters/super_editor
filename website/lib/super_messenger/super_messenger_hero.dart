import "package:material_ui/material_ui.dart";
import "package:website/super_messenger/super_messenger_feature_section.dart";
import "package:website/super_messenger/super_messenger_features_data.dart";
import "package:website/super_messenger/super_messenger_logo.dart";
import "package:website/super_messenger/super_messenger_theme.dart";

/// Hero section and 3-pillar value strip for Super Messenger.
///
/// Showcases Super Messenger exclusively as a mobile app: a poised 3-phone
/// mobile triptych on wider viewports (Inbox, Group Conversation, Luminous
/// Backdrop) and a clean, uncropped centered mobile phone screen on phones.
class SuperMessengerHero extends StatelessWidget {
  static const heroScreenshotKey = Key("super_messenger_hero_screenshot");
  static const heroInboxScreenshotKey = Key("super_messenger_hero_inbox_screenshot");
  static const heroBackdropScreenshotKey = Key("super_messenger_hero_backdrop_screenshot");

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
                  isMobile ? 34 : 60,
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
                        "Style words with motion, react with expressive badges, "
                        "run live group polls, and send full-screen celebrations—all in one mobile chat.",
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

          // 2. Genuine Mobile App Screenshots (3-phone triptych on desktop, centered phone on mobile)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            child: Center(
              child: isMobile
                  ? const _MobileSinglePhoneHero()
                  : ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1020),
                      child: const _DesktopMobileTriptych(),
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

class _DesktopMobileTriptych extends StatelessWidget {
  const _DesktopMobileTriptych();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final gap = (maxWidth * 0.032).clamp(16.0, 32.0);
        final centerWidth = ((maxWidth - gap * 2) * 0.365).clamp(180.0, 316.0);
        final sideWidth = ((maxWidth - gap * 2) * 0.317).clamp(156.0, 274.0);
        final sideDrop = (centerWidth * 0.11).clamp(16.0, 34.0);

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(top: sideDrop),
              child: SizedBox(
                width: sideWidth,
                child: const _MobileDeviceScreenshot(
                  assetPath: SuperMessengerCatalog.heroInboxImageAsset,
                  imageKey: SuperMessengerHero.heroInboxScreenshotKey,
                  isElevated: false,
                ),
              ),
            ),
            SizedBox(width: gap),
            SizedBox(
              width: centerWidth,
              child: const _MobileDeviceScreenshot(
                assetPath: SuperMessengerCatalog.heroConversationImageAsset,
                imageKey: SuperMessengerHero.heroScreenshotKey,
                isElevated: true,
              ),
            ),
            SizedBox(width: gap),
            Padding(
              padding: EdgeInsets.only(top: sideDrop),
              child: SizedBox(
                width: sideWidth,
                child: const _MobileDeviceScreenshot(
                  assetPath: SuperMessengerCatalog.heroBackdropImageAsset,
                  imageKey: SuperMessengerHero.heroBackdropScreenshotKey,
                  isElevated: false,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MobileSinglePhoneHero extends StatelessWidget {
  const _MobileSinglePhoneHero();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: const _MobileDeviceScreenshot(
        assetPath: SuperMessengerCatalog.heroConversationImageAsset,
        imageKey: SuperMessengerHero.heroScreenshotKey,
        isElevated: true,
      ),
    );
  }
}

class _MobileDeviceScreenshot extends StatelessWidget {
  const _MobileDeviceScreenshot({
    required this.assetPath,
    required this.imageKey,
    required this.isElevated,
  });

  final String assetPath;
  final Key imageKey;
  final bool isElevated;

  @override
  Widget build(BuildContext context) {
    final outerRadius = isElevated ? 38.0 : 34.0;
    final innerRadius = isElevated ? 30.0 : 27.0;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF1D1D1F),
        borderRadius: BorderRadius.circular(outerRadius),
        border: Border.all(
          color: const Color(0xFFD2D2D7),
          width: 1.4,
        ),
        boxShadow: isElevated ? SuperMessengerTheme.heroWindowShadows : SuperMessengerTheme.phoneFrameShadows,
      ),
      child: Padding(
        padding: EdgeInsets.all(isElevated ? 8 : 7),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(innerRadius),
          child: AspectRatio(
            aspectRatio: SuperMessengerCatalog.heroPhoneAspectRatio,
            child: Image.asset(
              assetPath,
              key: imageKey,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
      ),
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
