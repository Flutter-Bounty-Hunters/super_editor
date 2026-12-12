import "dart:async";

import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";
import "package:website/elephant/elephant_feature_section.dart";
import "package:website/elephant/elephant_features_data.dart";
import "package:website/elephant/elephant_logo.dart";
import "package:website/elephant/elephant_theme.dart";

/// "And so much more under the hood" 6-card developer architecture grid.
class ElephantUnderTheHoodSection extends StatelessWidget {
  const ElephantUnderTheHoodSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = ElephantTheme.isMobile(context);
    final horizontalPadding = ElephantTheme.horizontalPadding(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: ElephantTheme.subtleSurface,
        border: Border.symmetric(
          horizontal: BorderSide(color: ElephantTheme.divider),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: isMobile ? 44 : 88,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: ElephantTheme.maxPageWidth),
            child: Column(
              children: [
                const Text(
                  "UNDER THE HOOD",
                  style: TextStyle(
                    fontFamily: "Aeonik",
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: ElephantTheme.accent,
                  ),
                ),
                const SizedBox(height: 10),
                ElephantBalancedHeading(
                  text: isMobile
                      ? "And so much more—\nbuilt with Flutter."
                      : "And so much more—built with Flutter.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: "Aeonik",
                    fontSize: isMobile ? 26 : 40,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    letterSpacing: isMobile ? -0.7 : -1.0,
                    color: ElephantTheme.headingInk,
                  ),
                ),
                SizedBox(height: isMobile ? 10 : 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: SelectableText(
                    "Super Editor isn’t a rigid black-box widget. It’s a modular document editing "
                    "toolkit engineered so you can craft flagship experiences like Elephant from the ground up.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: "Aeonik",
                      fontSize: isMobile ? 15.5 : 18,
                      height: 1.58,
                      color: ElephantTheme.bodyInk,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 28 : 52),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final spacing = isMobile ? 14.0 : 24.0;
                    final columns = constraints.maxWidth >= 900
                        ? 3
                        : (constraints.maxWidth >= 560 ? 2 : 1);
                    final cardWidth = (constraints.maxWidth - spacing * (columns - 1)) / columns;

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        for (final card in ElephantCatalog.underTheHoodCards)
                          SizedBox(
                            width: cardWidth,
                            child: _CapabilityCard(
                              card: card,
                              isMobile: isMobile,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Final dark CTA section inviting developers to try Super Editor.
class ElephantWhySuperEditorSection extends StatelessWidget {
  const ElephantWhySuperEditorSection({
    super.key,
    required this.onBackToHome,
  });

  final VoidCallback onBackToHome;

  @override
  Widget build(BuildContext context) {
    final isMobile = ElephantTheme.isMobile(context);
    final horizontalPadding = ElephantTheme.horizontalPadding(context);

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: isMobile ? 40 : 88,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ElephantTheme.maxPageWidth),
          child: _FinalCtaBanner(
            isMobile: isMobile,
            onBackToHome: onBackToHome,
          ),
        ),
      ),
    );
  }
}

/// Clean multi-column footer echoing classic minimalist note-app websites.
class ElephantFooter extends StatelessWidget {
  const ElephantFooter({
    super.key,
    required this.onBackToHome,
    required this.onFeaturesTap,
    required this.onUnderTheHoodTap,
  });

  final VoidCallback onBackToHome;
  final VoidCallback onFeaturesTap;
  final VoidCallback onUnderTheHoodTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = ElephantTheme.isMobile(context);
    final isCompact = ElephantTheme.isCompact(context);
    final horizontalPadding = ElephantTheme.horizontalPadding(context);

    final elephantDemoColumn = _FooterColumn(
      title: "Elephant Demo",
      isMobile: isMobile,
      links: [
        _FooterLinkItem("All 16 Features", onTap: onFeaturesTap),
        _FooterLinkItem("Under the Hood", onTap: onUnderTheHoodTap),
        _FooterLinkItem("SuperEditor.dev", onTap: onBackToHome),
      ],
    );

    final superEditorColumn = _FooterColumn(
      title: "Super Editor",
      isMobile: isMobile,
      links: const [
        _FooterLinkItem(
          "pub.dev Package",
          url: "https://pub.dev/packages/super_editor",
        ),
        _FooterLinkItem(
          "GitHub Repository",
          url: "https://github.com/superlistapp/super_editor",
        ),
      ],
    );

    final communityColumn = _FooterColumn(
      title: "Community",
      isMobile: isMobile,
      links: const [
        _FooterLinkItem(
          "Flutter Bounty Hunters",
          url: "https://flutterbountyhunters.com",
        ),
      ],
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: ElephantTheme.subtleSurface,
        border: Border(
          top: BorderSide(color: ElephantTheme.divider),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: isMobile ? 36 : 52,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: ElephantTheme.maxPageWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isMobile)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _FooterBrandBlurb(),
                      const SizedBox(height: 28),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: elephantDemoColumn),
                          const SizedBox(width: 24),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                superEditorColumn,
                                const SizedBox(height: 20),
                                communityColumn,
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                else if (isCompact)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _FooterBrandBlurb(),
                      const SizedBox(height: 36),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: elephantDemoColumn),
                          const SizedBox(width: 32),
                          Expanded(child: superEditorColumn),
                          const SizedBox(width: 32),
                          Expanded(child: communityColumn),
                        ],
                      ),
                    ],
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(flex: 4, child: _FooterBrandBlurb()),
                      const SizedBox(width: 48),
                      Expanded(flex: 2, child: elephantDemoColumn),
                      Expanded(flex: 2, child: superEditorColumn),
                      Expanded(flex: 2, child: communityColumn),
                    ],
                  ),
                SizedBox(height: isMobile ? 28 : 40),
                const Divider(color: ElephantTheme.divider, height: 1),
                SizedBox(height: isMobile ? 16 : 22),
                const Text(
                  "Elephant is an open-source showcase built with Super Editor for Flutter. "
                  "Because an elephant never forgets.",
                  style: TextStyle(
                    fontFamily: "Aeonik",
                    fontSize: 13,
                    height: 1.5,
                    color: ElephantTheme.mutedInk,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CapabilityCard extends StatelessWidget {
  const _CapabilityCard({
    required this.card,
    required this.isMobile,
  });

  final ElephantCapabilityCard card;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final iconBadge = DecoratedBox(
      decoration: BoxDecoration(
        color: card.backdropStyle.fillColor,
        borderRadius: BorderRadius.circular(isMobile ? 12 : 14),
      ),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 10 : 12),
        child: Icon(
          card.icon,
          size: isMobile ? 21 : 24,
          color: card.backdropStyle.accentColor,
        ),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: ElephantTheme.canvas,
        borderRadius: BorderRadius.circular(isMobile ? 16 : 18),
        border: Border.all(color: ElephantTheme.cardBorder),
        boxShadow: ElephantTheme.subtleCardShadow,
      ),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 18 : 26),
        child: isMobile
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  iconBadge,
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText(
                          card.title,
                          style: const TextStyle(
                            fontFamily: "Aeonik",
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.25,
                            color: ElephantTheme.headingInk,
                          ),
                        ),
                        const SizedBox(height: 5),
                        SelectableText(
                          card.description,
                          style: const TextStyle(
                            fontFamily: "Aeonik",
                            fontSize: 14.5,
                            height: 1.52,
                            color: ElephantTheme.bodyInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  iconBadge,
                  const SizedBox(height: 18),
                  SelectableText(
                    card.title,
                    style: const TextStyle(
                      fontFamily: "Aeonik",
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: ElephantTheme.headingInk,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    card.description,
                    style: const TextStyle(
                      fontFamily: "Aeonik",
                      fontSize: 15,
                      height: 1.58,
                      color: ElephantTheme.bodyInk,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _FinalCtaBanner extends StatelessWidget {
  const _FinalCtaBanner({
    required this.isMobile,
    required this.onBackToHome,
  });

  final bool isMobile;
  final VoidCallback onBackToHome;

  @override
  Widget build(BuildContext context) {
    final ctaButtons = [
      _CtaButton(
        label: "Get Super Editor on pub.dev",
        isPrimary: true,
        fullWidth: isMobile,
        onTap: () => launchUrl(
          Uri.parse("https://pub.dev/packages/super_editor"),
        ),
      ),
      _CtaButton(
        label: "Star on GitHub",
        isPrimary: false,
        fullWidth: isMobile,
        onTap: () => launchUrl(
          Uri.parse("https://github.com/superlistapp/super_editor"),
        ),
      ),
      _CtaButton(
        label: "Explore SuperEditor.dev",
        isPrimary: false,
        fullWidth: isMobile,
        onTap: onBackToHome,
      ),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: ElephantTheme.headingInk,
        borderRadius: BorderRadius.circular(isMobile ? 22 : 26),
        boxShadow: ElephantTheme.heroWindowShadow,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 20 : 56,
          vertical: isMobile ? 32 : 56,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                ElephantLogoMark(
                  size: isMobile ? 38 : 46,
                  color: ElephantTheme.accent,
                  eyeColor: Colors.white,
                ),
                SizedBox(height: isMobile ? 16 : 20),
                ElephantBalancedHeading(
                  text: "Ready to build your own unforgettable editor?",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: "Aeonik",
                    fontSize: isMobile ? 26 : 38,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    letterSpacing: isMobile ? -0.6 : -0.9,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: isMobile ? 10 : 14),
                SelectableText(
                  "Add super_editor to your pubspec.yaml and start composing rich, "
                  "native-feeling Flutter writing experiences today.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: "Aeonik",
                    fontSize: isMobile ? 15 : 17,
                    height: 1.55,
                    color: const Color(0xFFD0D4DC),
                  ),
                ),
                SizedBox(height: isMobile ? 24 : 28),
                if (isMobile)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ctaButtons[0],
                      const SizedBox(height: 10),
                      ctaButtons[1],
                      const SizedBox(height: 10),
                      ctaButtons[2],
                    ],
                  )
                else
                  Wrap(
                    spacing: 14,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: ctaButtons,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CtaButton extends StatefulWidget {
  const _CtaButton({
    required this.label,
    required this.isPrimary,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final bool isPrimary;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_CtaButton> createState() => _CtaButtonState();
}

class _CtaButtonState extends State<_CtaButton> {
  var _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = widget.isPrimary
        ? (_isHovered ? ElephantTheme.accentDark : ElephantTheme.accent)
        : (_isHovered ? Colors.white.withValues(alpha: 0.14) : Colors.transparent);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: widget.fullWidth ? double.infinity : null,
          alignment: widget.fullWidth ? Alignment.center : null,
          padding: EdgeInsets.symmetric(
            horizontal: 22,
            vertical: widget.fullWidth ? 14 : 13,
          ),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(28),
            border: widget.isPrimary
                ? null
                : Border.all(color: Colors.white.withValues(alpha: 0.28)),
          ),
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: "Aeonik",
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _FooterBrandBlurb extends StatelessWidget {
  const _FooterBrandBlurb();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ElephantWordmark(markSize: 30, fontSize: 20),
          SizedBox(height: 12),
          Text(
            "A minimalist Markdown notes showcase built with Flutter "
            "to demonstrate the depth and craftsmanship of Super Editor.",
            style: TextStyle(
              fontFamily: "Aeonik",
              fontSize: 14,
              height: 1.6,
              color: ElephantTheme.secondaryInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterLinkItem {
  const _FooterLinkItem(
    this.label, {
    this.url,
    this.onTap,
  });

  final String label;
  final String? url;
  final VoidCallback? onTap;
}

class _FooterColumn extends StatelessWidget {
  const _FooterColumn({
    required this.title,
    required this.links,
    this.isMobile = false,
  });

  final String title;
  final List<_FooterLinkItem> links;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: "Aeonik",
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: ElephantTheme.headingInk,
          ),
        ),
        SizedBox(height: isMobile ? 8 : 12),
        for (final link in links)
          Padding(
            padding: EdgeInsets.only(bottom: isMobile ? 4 : 9),
            child: _FooterLink(
              item: link,
              isMobile: isMobile,
            ),
          ),
      ],
    );
  }
}

class _FooterLink extends StatefulWidget {
  const _FooterLink({
    required this.item,
    this.isMobile = false,
  });

  final _FooterLinkItem item;
  final bool isMobile;

  @override
  State<_FooterLink> createState() => _FooterLinkState();
}

class _FooterLinkState extends State<_FooterLink> {
  var _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (widget.item.onTap != null) {
            widget.item.onTap!();
          } else if (widget.item.url != null) {
            unawaited(launchUrl(Uri.parse(widget.item.url!)));
          }
        },
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: widget.isMobile ? 4 : 0),
          child: Text(
            widget.item.label,
            style: TextStyle(
              fontFamily: "Aeonik",
              fontSize: 14,
              color: _isHovered ? ElephantTheme.accent : ElephantTheme.secondaryInk,
            ),
          ),
        ),
      ),
    );
  }
}
