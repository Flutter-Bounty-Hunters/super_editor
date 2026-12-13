import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";
import "package:website/amber/amber_feature_section.dart";
import "package:website/amber/amber_features_data.dart";
import "package:website/amber/amber_logo.dart";
import "package:website/amber/amber_theme.dart";

/// "Everything in its place." 3-column amber-icon product highlights grid
/// modeled after obsidian.md's Lucide icon capability grid.
class AmberHighlightsSection extends StatelessWidget {
  const AmberHighlightsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = AmberTheme.horizontalPadding(context);
    final isMobile = AmberTheme.isMobile(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AmberTheme.maxContentWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            isMobile ? 56 : 96,
            horizontalPadding,
            isMobile ? 36 : 56,
          ),
          child: Container(
            padding: EdgeInsets.only(top: isMobile ? 40 : 64),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AmberTheme.hairlineBorder),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("WHY AMBER", style: AmberTheme.eyebrow),
                      const SizedBox(height: 12),
                      AmberBalancedHeading(
                        "Everything in its place—\nfor years to come.",
                        style: AmberTheme.sectionTitle(context),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        "Thoughtful details across the entire workspace keep your notes effortless to capture, link, and revisit.",
                        style: TextStyle(
                          fontFamily: AmberTheme.fontFamily,
                          fontSize: isMobile ? 16.5 : 20,
                          height: 1.5,
                          color: AmberTheme.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isMobile ? 32 : 52),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth < 600
                        ? 1
                        : constraints.maxWidth < 960
                            ? 2
                            : 3;

                    if (columns == 1) {
                      return Column(
                        children: [
                          for (var i = 0; i < AmberCatalog.highlightCards.length; i++) ...[
                            if (i > 0) const SizedBox(height: 22),
                            _CapabilityItem(
                              card: AmberCatalog.highlightCards[i],
                              horizontal: true,
                            ),
                          ],
                        ],
                      );
                    }

                    const spacing = 40.0;
                    final itemWidth = (constraints.maxWidth - spacing * (columns - 1)) / columns;

                    return Wrap(
                      spacing: spacing,
                      runSpacing: 40,
                      children: [
                        for (final card in AmberCatalog.highlightCards)
                          SizedBox(
                            width: itemWidth,
                            child: _CapabilityItem(
                              card: card,
                              horizontal: false,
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

class _CapabilityItem extends StatelessWidget {
  const _CapabilityItem({
    required this.card,
    required this.horizontal,
  });

  final AmberCapabilityCard card;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final iconWidget = Icon(
      card.icon,
      size: 28,
      color: AmberTheme.accentText,
    );

    if (horizontal) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: iconWidget,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  card.title,
                  style: const TextStyle(
                    fontFamily: AmberTheme.fontFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AmberTheme.headingInk,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  card.description,
                  style: AmberTheme.body(context, fontSize: 15),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        iconWidget,
        const SizedBox(height: 14),
        Text(
          card.title,
          style: const TextStyle(
            fontFamily: AmberTheme.fontFamily,
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: AmberTheme.headingInk,
            letterSpacing: -0.25,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          card.description,
          style: AmberTheme.body(context, fontSize: 15.5),
        ),
      ],
    );
  }
}

/// Dedicated Super Editor section near the bottom of the Amber showcase:
/// introduces Super Editor as the open-source Flutter toolkit behind Amber,
/// with CTAs and 3 `#1F1F1F` hairline-ringed resource cards.
class AmberSuperEditorSection extends StatelessWidget {
  const AmberSuperEditorSection({
    super.key,
    required this.onBackToHome,
  });

  final VoidCallback onBackToHome;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = AmberTheme.horizontalPadding(context);
    final isMobile = AmberTheme.isMobile(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AmberTheme.maxContentWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            isMobile ? 56 : 108,
            horizontalPadding,
            isMobile ? 52 : 96,
          ),
          child: Container(
            padding: EdgeInsets.only(top: isMobile ? 44 : 76),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AmberTheme.hairlineBorder),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Centered Super Editor spotlight headline & CTA buttons
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 740),
                    child: Column(
                      children: [
                        const Text("BUILT WITH SUPER EDITOR", style: AmberTheme.eyebrow),
                        const SizedBox(height: 14),
                        AmberBalancedHeading(
                          "Build an editor like Amber.",
                          textAlign: TextAlign.center,
                          style: AmberTheme.sectionTitle(context),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          "Amber is crafted in Flutter with Super Editor—the open-source document editing toolkit for custom blocks, live Markdown reactions, and complete layout control.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AmberTheme.fontFamily,
                            fontSize: isMobile ? 16.5 : 19,
                            height: 1.5,
                            color: AmberTheme.mutedInk,
                          ),
                        ),
                        SizedBox(height: isMobile ? 28 : 36),
                        if (isMobile)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _ClosingPrimaryButton(
                                label: "Explore Super Editor",
                                fullWidth: true,
                                onTap: () => launchUrl(Uri.parse("https://pub.dev/packages/super_editor")),
                              ),
                              const SizedBox(height: 10),
                              _ClosingNeutralButton(
                                label: "Visit SuperEditor.dev",
                                fullWidth: true,
                                onTap: onBackToHome,
                              ),
                            ],
                          )
                        else
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 14,
                            runSpacing: 12,
                            children: [
                              _ClosingPrimaryButton(
                                label: "Explore Super Editor",
                                onTap: () => launchUrl(Uri.parse("https://pub.dev/packages/super_editor")),
                              ),
                              _ClosingNeutralButton(
                                label: "Visit SuperEditor.dev",
                                onTap: onBackToHome,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: isMobile ? 44 : 76),

                // 3 obsidian.md-style dark shimmer resource cards
                LayoutBuilder(
                  builder: (context, constraints) {
                    const cards = [
                      _CommunityResourceCard(
                        title: "Explore on GitHub",
                        description:
                            "Browse the Super Editor repository, inspect Amber’s custom nodes and edit reactions, and follow releases.",
                        url: "https://github.com/superlistapp/super_editor",
                      ),
                      _CommunityResourceCard(
                        title: "Packages on pub.dev",
                        description:
                            "Install super_editor in your Flutter app, read the API docs, and start composing rich document experiences.",
                        url: "https://pub.dev/packages/super_editor",
                      ),
                      _CommunityResourceCard(
                        title: "Join us on Discord",
                        description:
                            "Ask architecture questions, share what you’re building, and connect with other Flutter editor teams.",
                        url: "https://discord.gg/8hna2VD32s",
                      ),
                    ];

                    if (constraints.maxWidth < 760) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < cards.length; i++) ...[
                            if (i > 0) const SizedBox(height: 14),
                            cards[i],
                          ],
                        ],
                      );
                    }

                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: cards[0]),
                          const SizedBox(width: 20),
                          Expanded(child: cards[1]),
                          const SizedBox(width: 20),
                          Expanded(child: cards[2]),
                        ],
                      ),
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

class _CommunityResourceCard extends StatefulWidget {
  const _CommunityResourceCard({
    required this.title,
    required this.description,
    required this.url,
  });

  final String title;
  final String description;
  final String url;

  @override
  State<_CommunityResourceCard> createState() => _CommunityResourceCardState();
}

class _CommunityResourceCardState extends State<_CommunityResourceCard> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: () => launchUrl(Uri.parse(widget.url)),
        child: AnimatedScale(
          scale: _hovered ? 1.012 : 1.0,
          duration: const Duration(milliseconds: 150),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _hovered ? AmberTheme.surfaceHover : AmberTheme.surface,
              borderRadius: BorderRadius.circular(AmberTheme.radiusCard),
              border: Border.all(
                color: _hovered ? AmberTheme.cardRingHover : AmberTheme.cardRing,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    fontFamily: AmberTheme.fontFamily,
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: AmberTheme.headingInk,
                    letterSpacing: -0.25,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  widget.description,
                  style: AmberTheme.body(context, fontSize: 15.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Minimal dark multi-column footer modeled directly after obsidian.md's footer.
class AmberFooter extends StatelessWidget {
  const AmberFooter({
    super.key,
    required this.onBackToHome,
    required this.onFeaturesTap,
    required this.onHighlightsTap,
    required this.onSuperEditorTap,
  });

  final VoidCallback onBackToHome;
  final VoidCallback onFeaturesTap;
  final VoidCallback onHighlightsTap;
  final VoidCallback onSuperEditorTap;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = AmberTheme.horizontalPadding(context);
    final isMobile = AmberTheme.isMobile(context);

    final brandColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AmberWordmark(
          markSize: 28,
          fontSize: 19,
          textColor: AmberTheme.brightInk,
        ),
        const SizedBox(height: 16),
        Text(
          "Store your brain in crystal-clear Markdown—capturing fleeting thoughts and keeping them intact for the long haul.",
          style: AmberTheme.body(context, fontSize: 14, color: AmberTheme.faintInk),
        ),
        const SizedBox(height: 18),
        const Text(
          "Built with Flutter & Super Editor",
          style: TextStyle(
            fontFamily: AmberTheme.fontFamily,
            fontSize: 13,
            color: AmberTheme.faintInk,
          ),
        ),
      ],
    );

    final demoColumn = _FooterColumn(
      title: "Amber",
      links: [
        _FooterLink(label: "Features", onTap: onFeaturesTap),
        _FooterLink(label: "Why Amber", onTap: onHighlightsTap),
        _FooterLink(label: "Built with Super Editor", onTap: onSuperEditorTap),
      ],
    );

    final superEditorColumn = _FooterColumn(
      title: "Super Editor",
      links: [
        _FooterLink(label: "SuperEditor.dev", onTap: onBackToHome),
        _FooterLink(
          label: "GitHub Repository",
          onTap: () => launchUrl(Uri.parse("https://github.com/superlistapp/super_editor")),
        ),
        _FooterLink(
          label: "pub.dev Package",
          onTap: () => launchUrl(Uri.parse("https://pub.dev/packages/super_editor")),
        ),
      ],
    );

    final communityColumn = _FooterColumn(
      title: "Community",
      links: [
        _FooterLink(
          label: "Discord",
          onTap: () => launchUrl(Uri.parse("https://discord.gg/8hna2VD32s")),
        ),
        _FooterLink(
          label: "X / Twitter",
          onTap: () => launchUrl(Uri.parse("https://twitter.com/SuprDeclarative")),
        ),
      ],
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AmberTheme.canvas,
        border: Border(
          top: BorderSide(color: AmberTheme.hairlineBorder),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AmberTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              isMobile ? 40 : 60,
              horizontalPadding,
              isMobile ? 40 : 64,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 760) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      brandColumn,
                      const SizedBox(height: 32),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: demoColumn),
                          const SizedBox(width: 24),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                superEditorColumn,
                                const SizedBox(height: 24),
                                communityColumn,
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 4, child: brandColumn),
                    const SizedBox(width: 48),
                    Expanded(flex: 2, child: demoColumn),
                    const SizedBox(width: 28),
                    Expanded(flex: 2, child: superEditorColumn),
                    const SizedBox(width: 28),
                    Expanded(flex: 2, child: communityColumn),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _FooterColumn extends StatelessWidget {
  const _FooterColumn({
    required this.title,
    required this.links,
  });

  final String title;
  final List<_FooterLink> links;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: AmberTheme.fontFamily,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: AmberTheme.faintInk,
          ),
        ),
        const SizedBox(height: 12),
        for (final link in links) link,
      ],
    );
  }
}

class _FooterLink extends StatefulWidget {
  const _FooterLink({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_FooterLink> createState() => _FooterLinkState();
}

class _FooterLinkState extends State<_FooterLink> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isMobile = AmberTheme.isMobile(context);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: isMobile ? 8 : 5),
          child: Text(
            widget.label,
            style: TextStyle(
              fontFamily: AmberTheme.fontFamily,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: _hovered ? AmberTheme.accentText : AmberTheme.bodyInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _ClosingPrimaryButton extends StatefulWidget {
  const _ClosingPrimaryButton({
    required this.label,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_ClosingPrimaryButton> createState() => _ClosingPrimaryButtonState();
}

class _ClosingPrimaryButtonState extends State<_ClosingPrimaryButton> {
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
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 15),
          decoration: BoxDecoration(
            color: _hovered ? AmberTheme.accentButtonHover : AmberTheme.accentButton,
            borderRadius: BorderRadius.circular(AmberTheme.radiusButton),
          ),
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AmberTheme.fontFamily,
              fontSize: 16.5,
              fontWeight: FontWeight.w600,
              color: AmberTheme.brightInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _ClosingNeutralButton extends StatefulWidget {
  const _ClosingNeutralButton({
    required this.label,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_ClosingNeutralButton> createState() => _ClosingNeutralButtonState();
}

class _ClosingNeutralButtonState extends State<_ClosingNeutralButton> {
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
            color: _hovered ? AmberTheme.neutralButtonHover : AmberTheme.neutralButton,
            borderRadius: BorderRadius.circular(AmberTheme.radiusButton),
          ),
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AmberTheme.fontFamily,
              fontSize: 16.5,
              fontWeight: FontWeight.w600,
              color: AmberTheme.brightInk,
            ),
          ),
        ),
      ),
    );
  }
}
