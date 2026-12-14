import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";
import "package:website/byline/byline_feature_section.dart";
import "package:website/byline/byline_features_data.dart";
import "package:website/byline/byline_logo.dart";
import "package:website/byline/byline_theme.dart";

/// Six-card "Why Byline" editorial highlights grid.
///
/// Desktop renders a 3-column ruled editorial grid; mobile `< 600px` switches to
/// compact horizontal icon-left rows for brisk thumb scanning.
class BylineHighlightsSection extends StatelessWidget {
  const BylineHighlightsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = BylineTheme.isMobile(context);
    final isCompact = BylineTheme.isCompact(context);
    final hPad = BylineTheme.horizontalPadding(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: BylineTheme.canvas,
        border: Border(
          top: BorderSide(color: BylineTheme.rule, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: BylineTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 52 : 84,
              hPad,
              isMobile ? 56 : 88,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "WHY BYLINE",
                  style: BylineTheme.sansStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                    color: BylineTheme.accent,
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: BylineBalancedHeading(
                    text: "Designed for writers who care how every page reads.",
                    style: BylineTheme.serifStyle(
                      fontSize: isMobile ? 32 : 46,
                      fontWeight: FontWeight.w400,
                      height: 1.08,
                      letterSpacing: isMobile ? -0.9 : -1.5,
                      color: BylineTheme.inkStrong,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 28 : 48),
                if (isMobile)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < BylineCatalog.highlights.length; i++) ...[
                        if (i > 0)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Divider(height: 1, color: BylineTheme.hairline),
                          ),
                        _MobileHighlightRow(item: BylineCatalog.highlights[i]),
                      ],
                    ],
                  )
                else
                  _DesktopHighlightsGrid(
                    columns: isCompact ? 2 : 3,
                    items: BylineCatalog.highlights,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopHighlightsGrid extends StatelessWidget {
  const _DesktopHighlightsGrid({
    required this.columns,
    required this.items,
  });

  final int columns;
  final List<BylineHighlight> items;

  @override
  Widget build(BuildContext context) {
    final rows = <List<BylineHighlight>>[];
    for (var i = 0; i < items.length; i += columns) {
      rows.add(items.sublist(i, (i + columns).clamp(0, items.length)));
    }

    return Column(
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) const SizedBox(height: 22),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < columns; c++) ...[
                  if (c > 0) const SizedBox(width: 22),
                  Expanded(
                    child: c < rows[r].length
                        ? _DesktopHighlightCard(item: rows[r][c])
                        : const SizedBox.shrink(),
                  ),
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
  const _DesktopHighlightCard({required this.item});

  final BylineHighlight item;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BylineTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(BylineTheme.cardRadius),
        border: Border.all(color: BylineTheme.hairline, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: BylineTheme.canvas,
                borderRadius: BorderRadius.circular(BylineTheme.cardRadius),
                border: Border.all(color: BylineTheme.hairlineStrong, width: 1),
              ),
              child: Icon(item.icon, size: 20, color: BylineTheme.inkStrong),
            ),
            const SizedBox(height: 18),
            Text(
              item.title,
              style: BylineTheme.serifStyle(
                fontSize: 21,
                fontWeight: FontWeight.w400,
                height: 1.22,
                letterSpacing: -0.35,
                color: BylineTheme.inkStrong,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              item.body,
              style: BylineTheme.sansStyle(
                fontSize: 15,
                height: 1.56,
                color: BylineTheme.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileHighlightRow extends StatelessWidget {
  const _MobileHighlightRow({required this.item});

  final BylineHighlight item;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          margin: const EdgeInsets.only(top: 2),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: BylineTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(BylineTheme.cardRadius),
            border: Border.all(color: BylineTheme.hairlineStrong, width: 1),
          ),
          child: Icon(item.icon, size: 19, color: BylineTheme.inkStrong),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: BylineTheme.serifStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w400,
                  height: 1.22,
                  letterSpacing: -0.25,
                  color: BylineTheme.inkStrong,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                item.body,
                style: BylineTheme.sansStyle(
                  fontSize: 14.5,
                  height: 1.5,
                  color: BylineTheme.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Dedicated bottom spotlight section celebrating Super Editor in a stark high-contrast
/// editorial ink band (`#191919` background, warm newsprint `#F7F4ED` serif display type).
class BylineSuperEditorSection extends StatelessWidget {
  const BylineSuperEditorSection({
    super.key,
    required this.onBackToHome,
  });

  final VoidCallback onBackToHome;

  @override
  Widget build(BuildContext context) {
    final isMobile = BylineTheme.isMobile(context);
    final hPad = BylineTheme.horizontalPadding(context);

    return ColoredBox(
      color: BylineTheme.darkBand,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: BylineTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 56 : 92,
              hPad,
              isMobile ? 60 : 96,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "BUILT WITH SUPER EDITOR",
                  style: BylineTheme.sansStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                    color: BylineTheme.accentRule,
                  ),
                ),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 740),
                  child: BylineBalancedHeading(
                    text: "Build a publishing editor like Byline.",
                    style: BylineTheme.serifStyle(
                      fontSize: isMobile ? 36 : 56,
                      fontWeight: FontWeight.w400,
                      height: 1.06,
                      letterSpacing: isMobile ? -1.1 : -1.8,
                      color: BylineTheme.darkBandInk,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Text(
                    "Every positional heading, drop cap, breakout photograph, TK gutter reminder, and dark-mode transition in Byline was built with Flutter and Super Editor—custom document layout with zero WebViews.",
                    style: BylineTheme.sansStyle(
                      fontSize: isMobile ? 16 : 18.5,
                      height: 1.56,
                      color: BylineTheme.darkBandMuted,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 28 : 36),
                if (isMobile) ...[
                  _DarkBandCtaButton(
                    label: "Explore Super Editor",
                    filled: true,
                    fullWidth: true,
                    onTap: onBackToHome,
                  ),
                  const SizedBox(height: 12),
                  _DarkBandCtaButton(
                    label: "Visit SuperEditor.dev",
                    filled: false,
                    fullWidth: true,
                    onTap: () => launchUrl(Uri.parse("https://supereditor.dev")),
                  ),
                ] else
                  Wrap(
                    spacing: 14,
                    runSpacing: 12,
                    children: [
                      _DarkBandCtaButton(
                        label: "Explore Super Editor",
                        filled: true,
                        onTap: onBackToHome,
                      ),
                      _DarkBandCtaButton(
                        label: "Visit SuperEditor.dev",
                        filled: false,
                        onTap: () => launchUrl(Uri.parse("https://supereditor.dev")),
                      ),
                    ],
                  ),
                SizedBox(height: isMobile ? 36 : 56),
                const Divider(height: 1, color: BylineTheme.darkHairline),
                SizedBox(height: isMobile ? 28 : 40),
                LayoutBuilder(
                  builder: (context, constraints) {
                    const cards = [
                      _DeveloperResourceCard(
                        title: "Explore on GitHub",
                        description:
                            "Inspect the Super Editor source, custom document nodes, edit reactions, and complete clone implementations.",
                        url: "https://github.com/superlistapp/super_editor",
                      ),
                      _DeveloperResourceCard(
                        title: "Install from pub.dev",
                        description:
                            "Add super_editor to your Flutter workspace and compose rich, bespoke writing experiences.",
                        url: "https://pub.dev/packages/super_editor",
                      ),
                      _DeveloperResourceCard(
                        title: "Join the Discord",
                        description:
                            "Trade architecture notes, ask layout questions, and connect with teams building Flutter editors.",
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

class _DarkBandCtaButton extends StatefulWidget {
  const _DarkBandCtaButton({
    required this.label,
    required this.filled,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final bool filled;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_DarkBandCtaButton> createState() => _DarkBandCtaButtonState();
}

class _DarkBandCtaButtonState extends State<_DarkBandCtaButton> {
  var _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.filled
        ? (_isHovered ? BylineTheme.surfaceWhite : BylineTheme.canvas)
        : (_isHovered ? BylineTheme.darkCard : Colors.transparent);
    final fg = widget.filled ? BylineTheme.inkStrong : BylineTheme.darkBandInk;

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
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          alignment: widget.fullWidth ? Alignment.center : null,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(BylineTheme.pillRadius),
            border: Border.all(
              color: widget.filled ? bg : BylineTheme.darkBandMuted.withValues(alpha: 0.45),
              width: 1,
            ),
          ),
          child: Text(
            widget.label,
            style: BylineTheme.sansStyle(
              fontSize: 15.5,
              color: fg,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _DeveloperResourceCard extends StatefulWidget {
  const _DeveloperResourceCard({
    required this.title,
    required this.description,
    required this.url,
  });

  final String title;
  final String description;
  final String url;

  @override
  State<_DeveloperResourceCard> createState() => _DeveloperResourceCardState();
}

class _DeveloperResourceCardState extends State<_DeveloperResourceCard> {
  var _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => launchUrl(Uri.parse(widget.url)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _isHovered ? const Color(0xFF282828) : BylineTheme.darkCard,
            borderRadius: BorderRadius.circular(BylineTheme.cardRadius),
            border: Border.all(
              color: _isHovered ? BylineTheme.darkBandMuted.withValues(alpha: 0.45) : BylineTheme.darkHairline,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: BylineTheme.serifStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w400,
                        height: 1.2,
                        letterSpacing: -0.3,
                        color: BylineTheme.darkBandInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.north_east_rounded,
                    size: 16,
                    color: _isHovered ? BylineTheme.darkBandInk : BylineTheme.darkBandMuted,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                widget.description,
                style: BylineTheme.sansStyle(
                  fontSize: 14.5,
                  height: 1.55,
                  color: BylineTheme.darkBandMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Minimal newsprint broadsheet footer matching Byline's warm cream & ink palette.
///
/// Desktop renders a balanced multi-column row; mobile `< 600px` renders the brand block
/// above a balanced 2-column link grid with generous vertical tap targets.
class BylineFooter extends StatelessWidget {
  const BylineFooter({
    super.key,
    required this.onBackToHome,
    required this.onFeaturesTap,
    required this.onPublishingTap,
    required this.onWhyBylineTap,
    required this.onSuperEditorTap,
  });

  final VoidCallback onBackToHome;
  final VoidCallback onFeaturesTap;
  final VoidCallback onPublishingTap;
  final VoidCallback onWhyBylineTap;
  final VoidCallback onSuperEditorTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = BylineTheme.isMobile(context);
    final hPad = BylineTheme.horizontalPadding(context);

    final brandBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BylineWordmark(iconSize: 28, fontSize: 24),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            "Premium independent publishing—quiet writing tools, broadsheet typography, and seamless story previews.",
            style: BylineTheme.sansStyle(
              fontSize: 14,
              height: 1.55,
              color: BylineTheme.inkMuted,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          "An interactive showcase built with Super Editor.",
          style: BylineTheme.sansStyle(
            fontSize: 12.5,
            color: BylineTheme.inkFaint,
          ),
        ),
      ],
    );

    final productLinks = _FooterLinkColumn(
      heading: "Byline",
      links: [
        _FooterLinkEntry(label: "Features", onTap: onFeaturesTap),
        _FooterLinkEntry(label: "Publishing", onTap: onPublishingTap),
        _FooterLinkEntry(label: "Why Byline", onTap: onWhyBylineTap),
        _FooterLinkEntry(label: "Super Editor", onTap: onSuperEditorTap),
      ],
    );

    final developerLinks = _FooterLinkColumn(
      heading: "Resources",
      links: [
        _FooterLinkEntry(label: "SuperEditor.dev", onTap: onBackToHome),
        _FooterLinkEntry(
          label: "GitHub",
          onTap: () => launchUrl(Uri.parse("https://github.com/superlistapp/super_editor")),
        ),
        _FooterLinkEntry(
          label: "pub.dev",
          onTap: () => launchUrl(Uri.parse("https://pub.dev/packages/super_editor")),
        ),
        _FooterLinkEntry(
          label: "Discord",
          onTap: () => launchUrl(Uri.parse("https://discord.gg/8hna2VD32s")),
        ),
      ],
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: BylineTheme.canvas,
        border: Border(
          top: BorderSide(color: BylineTheme.rule, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: BylineTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 40 : 56,
              hPad,
              isMobile ? 44 : 56,
            ),
            child: isMobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      brandBlock,
                      const SizedBox(height: 32),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: productLinks),
                          const SizedBox(width: 24),
                          Expanded(child: developerLinks),
                        ],
                      ),
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: brandBlock),
                      const SizedBox(width: 48),
                      Expanded(flex: 2, child: productLinks),
                      const SizedBox(width: 32),
                      Expanded(flex: 2, child: developerLinks),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _FooterLinkEntry {
  const _FooterLinkEntry({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;
}

class _FooterLinkColumn extends StatelessWidget {
  const _FooterLinkColumn({
    required this.heading,
    required this.links,
  });

  final String heading;
  final List<_FooterLinkEntry> links;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading.toUpperCase(),
          style: BylineTheme.sansStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: BylineTheme.inkFaint,
          ),
        ),
        const SizedBox(height: 12),
        for (final link in links)
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: link.onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  link.label,
                  style: BylineTheme.sansStyle(
                    fontSize: 14.5,
                    color: BylineTheme.ink,
                    height: 1.2,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
