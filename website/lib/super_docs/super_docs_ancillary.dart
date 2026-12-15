import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";
import "package:website/super_docs/super_docs_feature_section.dart";
import "package:website/super_docs/super_docs_features_data.dart";
import "package:website/super_docs/super_docs_logo.dart";
import "package:website/super_docs/super_docs_theme.dart";

/// "Why Super Docs" user-facing capabilities grid.
///
/// Renders a 3-column Material Design 3 card grid on desktop and compact
/// horizontal icon-left rows on mobile (`< 600 px`).
class SuperDocsHighlightsSection extends StatelessWidget {
  const SuperDocsHighlightsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = SuperDocsTheme.isMobile(context);
    final isCompact = SuperDocsTheme.isCompact(context);
    final hPad = SuperDocsTheme.horizontalPadding(context);

    return ColoredBox(
      color: SuperDocsTheme.canvas,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SuperDocsTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 52 : 84,
              hPad,
              isMobile ? 52 : 88,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: isMobile ? Alignment.centerLeft : Alignment.center,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 700),
                    child: Column(
                      crossAxisAlignment: isMobile ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                      children: [
                        Text(
                          "WHY SUPER DOCS",
                          style: SuperDocsTheme.sansStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.1,
                            color: SuperDocsTheme.accent,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SuperDocsBalancedHeading(
                          text: isMobile
                              ? "Thoughtful details—\nbuilt for real work."
                              : "Thoughtful details—built for real work.",
                          textAlign: isMobile ? TextAlign.start : TextAlign.center,
                          style: SuperDocsTheme.sansStyle(
                            fontSize: isMobile ? 28 : 40,
                            fontWeight: FontWeight.w500,
                            height: 1.14,
                            letterSpacing: isMobile ? -0.6 : -1.1,
                            color: SuperDocsTheme.inkStrong,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "Designed for teams who live inside long-form specs, meeting notes, and living project plans every day.",
                          textAlign: isMobile ? TextAlign.start : TextAlign.center,
                          style: SuperDocsTheme.sansStyle(
                            fontSize: isMobile ? 15 : 17,
                            height: 1.55,
                            color: SuperDocsTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 28 : 48),
                if (isMobile)
                  Column(
                    children: [
                      for (var i = 0; i < SuperDocsCatalog.highlights.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        _MobileHighlightRow(highlight: SuperDocsCatalog.highlights[i]),
                      ],
                    ],
                  )
                else
                  _DesktopHighlightsGrid(columns: isCompact ? 2 : 3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopHighlightsGrid extends StatelessWidget {
  const _DesktopHighlightsGrid({required this.columns});

  final int columns;

  @override
  Widget build(BuildContext context) {
    const items = SuperDocsCatalog.highlights;
    return Column(
      children: [
        for (var row = 0; row < items.length; row += columns) ...[
          if (row > 0) const SizedBox(height: 20),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var col = 0; col < columns; col++) ...[
                  if (col > 0) const SizedBox(width: 20),
                  if (row + col < items.length)
                    Expanded(
                      child: _DesktopHighlightCard(highlight: items[row + col]),
                    )
                  else
                    const Spacer(),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _DesktopHighlightCard extends StatelessWidget {
  const _DesktopHighlightCard({required this.highlight});

  final SuperDocsHighlight highlight;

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
              highlight.icon,
              size: 22,
              color: SuperDocsTheme.accent,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            highlight.title,
            style: SuperDocsTheme.sansStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              height: 1.25,
              color: SuperDocsTheme.inkStrong,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            highlight.description,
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

class _MobileHighlightRow extends StatelessWidget {
  const _MobileHighlightRow({required this.highlight});

  final SuperDocsHighlight highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SuperDocsTheme.surfaceTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SuperDocsTheme.hairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: SuperDocsTheme.accentSurface,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              highlight.icon,
              size: 20,
              color: SuperDocsTheme.accent,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  highlight.title,
                  style: SuperDocsTheme.sansStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                    color: SuperDocsTheme.inkStrong,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  highlight.description,
                  style: SuperDocsTheme.sansStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: SuperDocsTheme.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dedicated bottom Super Editor spotlight & open-source community cards.
class SuperDocsSuperEditorSection extends StatelessWidget {
  const SuperDocsSuperEditorSection({
    super.key,
    required this.onBackToHome,
  });

  final VoidCallback onBackToHome;

  @override
  Widget build(BuildContext context) {
    final isMobile = SuperDocsTheme.isMobile(context);
    final isCompact = SuperDocsTheme.isCompact(context);
    final hPad = SuperDocsTheme.horizontalPadding(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: SuperDocsTheme.surfaceBlueTint,
        border: Border(
          top: BorderSide(color: SuperDocsTheme.hairline),
          bottom: BorderSide(color: SuperDocsTheme.hairline),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SuperDocsTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 52 : 84,
              hPad,
              isMobile ? 52 : 84,
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: SuperDocsTheme.accentContainer,
                    borderRadius: BorderRadius.circular(SuperDocsTheme.pillRadius),
                  ),
                  child: Text(
                    "BUILT WITH SUPER EDITOR",
                    style: SuperDocsTheme.sansStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                      color: SuperDocsTheme.accentContainerInk,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: SuperDocsBalancedHeading(
                    text: "Build an editor like Super Docs.",
                    textAlign: TextAlign.center,
                    style: SuperDocsTheme.sansStyle(
                      fontSize: isMobile ? 32 : 46,
                      fontWeight: FontWeight.w500,
                      height: 1.12,
                      letterSpacing: isMobile ? -0.8 : -1.3,
                      color: SuperDocsTheme.inkStrong,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Text(
                    "Super Docs is built with Super Editor—the open-source rich text and document "
                    "editing toolkit for Flutter. Create custom inline chips, rulers, tables, "
                    "comments, and collaborative workspaces with full layout control.",
                    textAlign: TextAlign.center,
                    style: SuperDocsTheme.sansStyle(
                      fontSize: isMobile ? 15.5 : 17.5,
                      height: 1.55,
                      color: SuperDocsTheme.inkMuted,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 24 : 32),

                // Primary + Secondary CTAs (full-width stacked on mobile)
                if (isMobile)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SpotlightButton(
                        label: "Explore Super Editor",
                        primary: true,
                        fullWidth: true,
                        onTap: onBackToHome,
                      ),
                      const SizedBox(height: 10),
                      _SpotlightButton(
                        label: "Visit SuperEditor.dev",
                        primary: false,
                        fullWidth: true,
                        onTap: () => launchUrl(Uri.parse("https://supereditor.dev")),
                      ),
                    ],
                  )
                else
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 14,
                    runSpacing: 12,
                    children: [
                      _SpotlightButton(
                        label: "Explore Super Editor",
                        primary: true,
                        onTap: onBackToHome,
                      ),
                      _SpotlightButton(
                        label: "Visit SuperEditor.dev",
                        primary: false,
                        onTap: () => launchUrl(Uri.parse("https://supereditor.dev")),
                      ),
                    ],
                  ),

                SizedBox(height: isMobile ? 32 : 48),

                // Community & Open-Source Resource Cards
                _CommunityResourceCards(isCompact: isCompact),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CommunityResourceCards extends StatelessWidget {
  static const _cards = <({IconData icon, String title, String description, String cta, String url})>[
    (
      icon: Icons.code_rounded,
      title: "GitHub Repository",
      description: "Browse the Super Editor source, app clone examples, and release notes.",
      cta: "View on GitHub",
      url: "https://github.com/superlistapp/super_editor",
    ),
    (
      icon: Icons.inventory_2_outlined,
      title: "pub.dev Package",
      description: "Install super_editor in your Flutter desktop, web, or mobile project.",
      cta: "Open pub.dev",
      url: "https://pub.dev/packages/super_editor",
    ),
    (
      icon: Icons.forum_outlined,
      title: "Discord Community",
      description: "Ask questions, share custom editor blocks, and connect with contributors.",
      cta: "Join Discord",
      url: "https://discord.gg/8hna2VD32s",
    ),
  ];

  const _CommunityResourceCards({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < _cards.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _ResourceCard(card: _cards[i]),
          ],
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < _cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 20),
            Expanded(child: _ResourceCard(card: _cards[i])),
          ],
        ],
      ),
    );
  }
}

class _ResourceCard extends StatefulWidget {
  const _ResourceCard({required this.card});

  final ({IconData icon, String title, String description, String cta, String url}) card;

  @override
  State<_ResourceCard> createState() => _ResourceCardState();
}

class _ResourceCardState extends State<_ResourceCard> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => launchUrl(Uri.parse(widget.card.url)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: SuperDocsTheme.canvas,
            borderRadius: BorderRadius.circular(SuperDocsTheme.cardRadius),
            border: Border.all(
              color: _hovered ? SuperDocsTheme.accent : SuperDocsTheme.hairline,
            ),
            boxShadow: _hovered ? SuperDocsTheme.videoCardShadows : const [],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: SuperDocsTheme.accentSurface,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  widget.card.icon,
                  size: 20,
                  color: SuperDocsTheme.accent,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                widget.card.title,
                style: SuperDocsTheme.sansStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: SuperDocsTheme.inkStrong,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.card.description,
                style: SuperDocsTheme.sansStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: SuperDocsTheme.inkMuted,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.card.cta,
                    style: SuperDocsTheme.sansStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: SuperDocsTheme.accent,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 15,
                    color: SuperDocsTheme.accent,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpotlightButton extends StatefulWidget {
  const _SpotlightButton({
    required this.label,
    required this.primary,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final bool primary;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_SpotlightButton> createState() => _SpotlightButtonState();
}

class _SpotlightButtonState extends State<_SpotlightButton> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.primary
        ? (_hovered ? SuperDocsTheme.accentHover : SuperDocsTheme.accent)
        : (_hovered ? SuperDocsTheme.accentSurface : SuperDocsTheme.canvas);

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
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(SuperDocsTheme.pillRadius),
            border: widget.primary
                ? null
                : Border.all(
                    color: _hovered ? SuperDocsTheme.accent : SuperDocsTheme.hairlineStrong,
                  ),
          ),
          child: Text(
            widget.label,
            style: SuperDocsTheme.sansStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: widget.primary ? Colors.white : SuperDocsTheme.accent,
            ),
          ),
        ),
      ),
    );
  }
}

/// Clean light Material Design 3 footer with verified links only.
///
/// Renders a multi-column layout on desktop and a balanced 2-column grid on
/// mobile (`< 600 px`).
class SuperDocsFooter extends StatelessWidget {
  const SuperDocsFooter({
    super.key,
    required this.onBackToHome,
    required this.onFeaturesTap,
    required this.onWhySuperDocsTap,
    required this.onCommunityTap,
  });

  final VoidCallback onBackToHome;
  final VoidCallback onFeaturesTap;
  final VoidCallback onWhySuperDocsTap;
  final VoidCallback onCommunityTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = SuperDocsTheme.isMobile(context);
    final hPad = SuperDocsTheme.horizontalPadding(context);

    final productColumn = _FooterColumn(
      heading: "Super Docs",
      isMobile: isMobile,
      links: [
        _FooterLinkItem(label: "Features", onTap: onFeaturesTap),
        _FooterLinkItem(label: "Why Super Docs", onTap: onWhySuperDocsTap),
        _FooterLinkItem(label: "Community", onTap: onCommunityTap),
      ],
    );

    final toolkitColumn = _FooterColumn(
      heading: "Super Editor",
      isMobile: isMobile,
      links: [
        _FooterLinkItem(label: "SuperEditor.dev", onTap: onBackToHome),
        _FooterLinkItem(
          label: "GitHub",
          onTap: () => launchUrl(Uri.parse("https://github.com/superlistapp/super_editor")),
        ),
        _FooterLinkItem(
          label: "pub.dev",
          onTap: () => launchUrl(Uri.parse("https://pub.dev/packages/super_editor")),
        ),
        _FooterLinkItem(
          label: "Discord",
          onTap: () => launchUrl(Uri.parse("https://discord.gg/8hna2VD32s")),
        ),
      ],
    );

    final brandBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SuperDocsWordmark(markSize: 26, fontSize: 18),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            "A collaborative document showcase built with Flutter and Super Editor.",
            style: SuperDocsTheme.sansStyle(
              fontSize: 14,
              height: 1.55,
              color: SuperDocsTheme.inkMuted,
            ),
          ),
        ),
      ],
    );

    return ColoredBox(
      color: SuperDocsTheme.canvas,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SuperDocsTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 40 : 56,
              hPad,
              isMobile ? 40 : 52,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isMobile) ...[
                  brandBlock,
                  const SizedBox(height: 28),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: productColumn),
                      const SizedBox(width: 24),
                      Expanded(child: toolkitColumn),
                    ],
                  ),
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: brandBlock),
                      const SizedBox(width: 40),
                      Expanded(flex: 3, child: productColumn),
                      const SizedBox(width: 32),
                      Expanded(flex: 3, child: toolkitColumn),
                    ],
                  ),
                const SizedBox(height: 36),
                const Divider(height: 1, thickness: 1, color: SuperDocsTheme.hairline),
                const SizedBox(height: 20),
                Text(
                  "Super Docs — Showcase built with Super Editor for Flutter.",
                  style: SuperDocsTheme.sansStyle(
                    fontSize: 13,
                    color: SuperDocsTheme.inkFaint,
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

class _FooterLinkItem {
  const _FooterLinkItem({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;
}

class _FooterColumn extends StatelessWidget {
  const _FooterColumn({
    required this.heading,
    required this.links,
    required this.isMobile,
  });

  final String heading;
  final List<_FooterLinkItem> links;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: SuperDocsTheme.sansStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: SuperDocsTheme.inkStrong,
          ),
        ),
        const SizedBox(height: 10),
        for (final link in links)
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: link.onTap,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: isMobile ? 10 : 6),
                child: Text(
                  link.label,
                  style: SuperDocsTheme.sansStyle(
                    fontSize: 14,
                    color: SuperDocsTheme.inkMuted,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
