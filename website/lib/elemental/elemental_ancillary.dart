import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";
import "package:website/elemental/elemental_features_data.dart";
import "package:website/elemental/elemental_logo.dart";
import "package:website/elemental/elemental_theme.dart";

/// 6-card "Why Elemental" capability grid (3-column on desktop; compact
/// horizontal icon-left rows on mobile).
class ElementalHighlightsSection extends StatelessWidget {
  const ElementalHighlightsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = ElementalTheme.isMobile(context);
    final isCompact = ElementalTheme.isCompact(context);
    final hPad = ElementalTheme.horizontalPadding(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: ElementalTheme.maxContentWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            hPad,
            isMobile ? 44 : 76,
            hPad,
            isMobile ? 44 : 76,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "WHY ELEMENTAL",
                style: TextStyle(
                  fontFamily: ElementalTheme.fontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                  color: ElementalTheme.accentDeep,
                ),
              ),
              const SizedBox(height: 12),
              ElementalBalancedHeading(
                isMobile
                    ? "Built for clarity—\nfrom prompt to merge."
                    : "Built for clarity—from prompt to merge.",
                style: TextStyle(
                  fontFamily: ElementalTheme.fontFamily,
                  fontSize: isMobile ? 28 : 42,
                  fontWeight: FontWeight.w500,
                  letterSpacing: isMobile ? -0.9 : -1.3,
                  height: 1.12,
                  color: ElementalTheme.primaryInk,
                ),
              ),
              SizedBox(height: isMobile ? 24 : 36),
              if (isMobile)
                Column(
                  children: [
                    for (var i = 0; i < ElementalCatalog.highlights.length; i++) ...[
                      if (i > 0) const SizedBox(height: 14),
                      _MobileHighlightRow(highlight: ElementalCatalog.highlights[i]),
                    ],
                  ],
                )
              else
                _DesktopHighlightsGrid(columns: isCompact ? 2 : 3),
            ],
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
    const items = ElementalCatalog.highlights;
    final rows = <Widget>[];

    for (var i = 0; i < items.length; i += columns) {
      final slice = items.sublist(i, (i + columns).clamp(0, items.length));
      if (rows.isNotEmpty) {
        rows.add(const SizedBox(height: 20));
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = 0; j < slice.length; j++) ...[
                if (j > 0) const SizedBox(width: 20),
                Expanded(child: _DesktopHighlightCard(highlight: slice[j])),
              ],
            ],
          ),
        ),
      );
    }

    return Column(children: rows);
  }
}

class _DesktopHighlightCard extends StatelessWidget {
  const _DesktopHighlightCard({required this.highlight});

  final ElementalHighlight highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: ElementalTheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ElementalTheme.hairlineBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: ElementalTheme.canvas,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: ElementalTheme.hairlineBorder),
            ),
            child: Icon(
              highlight.icon,
              size: 19,
              color: ElementalTheme.accentDeep,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            highlight.title,
            style: const TextStyle(
              fontFamily: ElementalTheme.fontFamily,
              fontSize: 18,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.35,
              color: ElementalTheme.primaryInk,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            highlight.description,
            style: const TextStyle(
              fontFamily: ElementalTheme.fontFamily,
              fontSize: 15,
              height: 1.5,
              color: ElementalTheme.secondaryInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileHighlightRow extends StatelessWidget {
  const _MobileHighlightRow({required this.highlight});

  final ElementalHighlight highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ElementalTheme.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ElementalTheme.hairlineBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: ElementalTheme.canvas,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: ElementalTheme.hairlineBorder),
            ),
            child: Icon(
              highlight.icon,
              size: 18,
              color: ElementalTheme.accentDeep,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  highlight.title,
                  style: const TextStyle(
                    fontFamily: ElementalTheme.fontFamily,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                    color: ElementalTheme.primaryInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  highlight.description,
                  style: const TextStyle(
                    fontFamily: ElementalTheme.fontFamily,
                    fontSize: 14.5,
                    height: 1.48,
                    color: ElementalTheme.secondaryInk,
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

/// Dedicated bottom Super Editor spotlight mirroring `antigravity.google`'s
/// signature dark rounded-28px closing banner (`#121317` surface, crisp white
/// primary pill, dark translucent secondary pill, and 3 community cards).
class ElementalSuperEditorSection extends StatelessWidget {
  const ElementalSuperEditorSection({
    super.key,
    required this.onBackToHome,
  });

  final VoidCallback onBackToHome;

  @override
  Widget build(BuildContext context) {
    final isMobile = ElementalTheme.isMobile(context);
    final isCompact = ElementalTheme.isCompact(context);
    final hPad = ElementalTheme.horizontalPadding(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: ElementalTheme.maxContentWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            hPad,
            isMobile ? 12 : 24,
            hPad,
            isMobile ? 48 : 72,
          ),
          child: Container(
            padding: EdgeInsets.all(isMobile ? 26 : 56),
            decoration: BoxDecoration(
              color: ElementalTheme.inverseSurface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: ElementalTheme.inverseOutline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  "BUILT WITH SUPER EDITOR",
                  style: TextStyle(
                    fontFamily: ElementalTheme.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                    color: ElementalTheme.accentBright,
                  ),
                ),
                const SizedBox(height: 14),
                ElementalBalancedHeading(
                  "Build an editor like Elemental.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: ElementalTheme.fontFamily,
                    fontSize: isMobile ? 30 : 48,
                    fontWeight: FontWeight.w500,
                    letterSpacing: isMobile ? -0.9 : -1.5,
                    height: 1.08,
                    color: ElementalTheme.inverseInk,
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Text(
                    "Elemental's prompt composer, live Markdown artifacts, and inline review experiences are built on Super Editor—the open-source document editing toolkit for Flutter.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: ElementalTheme.fontFamily,
                      fontSize: isMobile ? 15.5 : 17.5,
                      height: 1.5,
                      color: ElementalTheme.inverseMutedInk,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 24 : 32),
                if (isMobile)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _InversePillButton(
                        label: "Explore Super Editor",
                        isPrimary: true,
                        expand: true,
                        onTap: () => launchUrl(Uri.parse("https://github.com/superlistapp/super_editor")),
                      ),
                      const SizedBox(height: 10),
                      _InversePillButton(
                        label: "Visit SuperEditor.dev",
                        isPrimary: false,
                        expand: true,
                        onTap: onBackToHome,
                      ),
                    ],
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _InversePillButton(
                        label: "Explore Super Editor",
                        isPrimary: true,
                        onTap: () => launchUrl(Uri.parse("https://github.com/superlistapp/super_editor")),
                      ),
                      const SizedBox(width: 12),
                      _InversePillButton(
                        label: "Visit SuperEditor.dev",
                        isPrimary: false,
                        onTap: onBackToHome,
                      ),
                    ],
                  ),
                SizedBox(height: isMobile ? 28 : 42),
                if (isCompact)
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ResourceCard(
                        icon: Icons.code_rounded,
                        title: "Star on GitHub",
                        subtitle: "Browse the open-source editor engine and examples.",
                        url: "https://github.com/superlistapp/super_editor",
                      ),
                      SizedBox(height: 12),
                      _ResourceCard(
                        icon: Icons.inventory_2_outlined,
                        title: "Install from pub.dev",
                        subtitle: "Add super_editor directly to your Flutter project.",
                        url: "https://pub.dev/packages/super_editor",
                      ),
                      SizedBox(height: 12),
                      _ResourceCard(
                        icon: Icons.forum_outlined,
                        title: "Join us on Discord",
                        subtitle: "Connect with Flutter developers building custom editors.",
                        url: "https://discord.gg/8hna2VD32s",
                      ),
                    ],
                  )
                else
                  const IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _ResourceCard(
                            icon: Icons.code_rounded,
                            title: "Star on GitHub",
                            subtitle: "Browse the open-source editor engine and examples.",
                            url: "https://github.com/superlistapp/super_editor",
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: _ResourceCard(
                            icon: Icons.inventory_2_outlined,
                            title: "Install from pub.dev",
                            subtitle: "Add super_editor directly to your Flutter project.",
                            url: "https://pub.dev/packages/super_editor",
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: _ResourceCard(
                            icon: Icons.forum_outlined,
                            title: "Join us on Discord",
                            subtitle: "Connect with Flutter developers building custom editors.",
                            url: "https://discord.gg/8hna2VD32s",
                          ),
                        ),
                      ],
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

/// Clean pure-white footer with verified links (2-column balanced layout on mobile).
class ElementalFooter extends StatelessWidget {
  const ElementalFooter({
    super.key,
    required this.onBackToHome,
    required this.onFeaturesTap,
    required this.onHighlightsTap,
    required this.onCommunityTap,
  });

  final VoidCallback onBackToHome;
  final VoidCallback onFeaturesTap;
  final VoidCallback onHighlightsTap;
  final VoidCallback onCommunityTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = ElementalTheme.isMobile(context);
    final hPad = ElementalTheme.horizontalPadding(context);

    final productColumn = _FooterColumn(
      heading: "Elemental",
      links: [
        _FooterLinkItem(label: "Features", onTap: onFeaturesTap),
        _FooterLinkItem(label: "Why Elemental", onTap: onHighlightsTap),
        _FooterLinkItem(label: "Community", onTap: onCommunityTap),
      ],
    );

    final toolkitColumn = _FooterColumn(
      heading: "Super Editor",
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

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: ElementalTheme.canvas,
        border: Border(
          top: BorderSide(color: ElementalTheme.hairlineBorder),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ElementalTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 36 : 52,
              hPad,
              isMobile ? 40 : 56,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isMobile) ...[
                  const ElementalWordmark(markSize: 22, fontSize: 18),
                  const SizedBox(height: 10),
                  const Text(
                    "An agentic coding workspace showcase built with Flutter and Super Editor.",
                    style: TextStyle(
                      fontFamily: ElementalTheme.fontFamily,
                      fontSize: 14,
                      height: 1.5,
                      color: ElementalTheme.mutedInk,
                    ),
                  ),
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
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const ElementalWordmark(markSize: 24, fontSize: 19),
                            const SizedBox(height: 12),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: const Text(
                                "An agentic coding workspace showcase built with Flutter and Super Editor.",
                                style: TextStyle(
                                  fontFamily: ElementalTheme.fontFamily,
                                  fontSize: 14.5,
                                  height: 1.55,
                                  color: ElementalTheme.mutedInk,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 40),
                      Expanded(flex: 2, child: productColumn),
                      const SizedBox(width: 24),
                      Expanded(flex: 2, child: toolkitColumn),
                    ],
                  ),
                const SizedBox(height: 36),
                const Divider(height: 1, color: ElementalTheme.hairlineBorder),
                const SizedBox(height: 20),
                const Text(
                  "Showcase built with Super Editor for Flutter.",
                  style: TextStyle(
                    fontFamily: ElementalTheme.fontFamily,
                    fontSize: 13,
                    color: ElementalTheme.mutedInk,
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

class _InversePillButton extends StatefulWidget {
  const _InversePillButton({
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
  State<_InversePillButton> createState() => _InversePillButtonState();
}

class _InversePillButtonState extends State<_InversePillButton> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isPrimary
        ? (_hovered ? ElementalTheme.surfaceContainerHigh : Colors.white)
        : (_hovered ? ElementalTheme.inverseCardHover : ElementalTheme.inverseCard);
    final fg = widget.isPrimary ? ElementalTheme.primaryInk : ElementalTheme.inverseInk;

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
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(ElementalTheme.pillRadius),
            border: widget.isPrimary ? null : Border.all(color: ElementalTheme.inverseOutline),
          ),
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: ElementalTheme.fontFamily,
              fontSize: 15,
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

class _ResourceCard extends StatefulWidget {
  const _ResourceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.url,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String url;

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
        onTap: () => launchUrl(Uri.parse(widget.url)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _hovered ? ElementalTheme.inverseCardHover : ElementalTheme.inverseCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _hovered
                  ? ElementalTheme.accentBright.withValues(alpha: 0.45)
                  : ElementalTheme.inverseOutline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(widget.icon, size: 19, color: ElementalTheme.accentBright),
                  const Spacer(),
                  const Icon(
                    Icons.arrow_outward_rounded,
                    size: 16,
                    color: ElementalTheme.inverseMutedInk,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                widget.title,
                style: const TextStyle(
                  fontFamily: ElementalTheme.fontFamily,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w600,
                  color: ElementalTheme.inverseInk,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.subtitle,
                style: const TextStyle(
                  fontFamily: ElementalTheme.fontFamily,
                  fontSize: 14,
                  height: 1.45,
                  color: ElementalTheme.inverseMutedInk,
                ),
              ),
            ],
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
  });

  final String heading;
  final List<_FooterLinkItem> links;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: const TextStyle(
            fontFamily: ElementalTheme.fontFamily,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: ElementalTheme.primaryInk,
          ),
        ),
        const SizedBox(height: 12),
        for (final item in links)
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: item.onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  item.label,
                  style: const TextStyle(
                    fontFamily: ElementalTheme.fontFamily,
                    fontSize: 14.5,
                    color: ElementalTheme.secondaryInk,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
