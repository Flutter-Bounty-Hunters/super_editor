import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";
import "package:website/super_messenger/super_messenger_feature_section.dart";
import "package:website/super_messenger/super_messenger_features_data.dart";
import "package:website/super_messenger/super_messenger_logo.dart";
import "package:website/super_messenger/super_messenger_theme.dart";

/// User-facing `Why Super Messenger` bento highlights grid.
class SuperMessengerHighlightsSection extends StatelessWidget {
  const SuperMessengerHighlightsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = SuperMessengerTheme.isMobile(context);
    final isCompact = SuperMessengerTheme.isCompact(context);
    final hPad = SuperMessengerTheme.horizontalPadding(context);

    return Container(
      margin: EdgeInsets.only(top: isMobile ? 28 : 44),
      decoration: const BoxDecoration(
        color: SuperMessengerTheme.canvas,
        border: Border(
          top: BorderSide(color: SuperMessengerTheme.hairline),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SuperMessengerTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 52 : 84,
              hPad,
              isMobile ? 52 : 88,
            ),
            child: Column(
              children: [
                Text(
                  "WHY SUPER MESSENGER",
                  textAlign: TextAlign.center,
                  style: SuperMessengerTheme.sansStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: SuperMessengerTheme.accent,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 740),
                  child: SuperMessengerBalancedHeading(
                    text: "Crafted for effortless conversation.",
                    textAlign: TextAlign.center,
                    style: SuperMessengerTheme.sansStyle(
                      fontSize: isMobile ? 30 : 44,
                      fontWeight: FontWeight.w700,
                      height: 1.08,
                      letterSpacing: isMobile ? -0.8 : -1.4,
                      color: SuperMessengerTheme.inkStrong,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Text(
                    "Every detail—from tactile selection handles to frosted backdrops—feels natural, "
                    "responsive, and joyful to use every day.",
                    textAlign: TextAlign.center,
                    style: SuperMessengerTheme.sansStyle(
                      fontSize: isMobile ? 15.5 : 17.5,
                      height: 1.55,
                      color: SuperMessengerTheme.inkMuted,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 28 : 44),
                if (isMobile)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < SuperMessengerCatalog.highlights.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        _MobileHighlightRow(highlight: SuperMessengerCatalog.highlights[i]),
                      ],
                    ],
                  )
                else
                  _HighlightGrid(
                    columns: isCompact ? 2 : 3,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// High-contrast dark closing spotlight introducing Super Editor.
class SuperMessengerSuperEditorSection extends StatelessWidget {
  const SuperMessengerSuperEditorSection({
    super.key,
    required this.onBackToHome,
  });

  final VoidCallback onBackToHome;

  @override
  Widget build(BuildContext context) {
    final isMobile = SuperMessengerTheme.isMobile(context);
    final isCompact = SuperMessengerTheme.isCompact(context);
    final hPad = SuperMessengerTheme.horizontalPadding(context);

    return ColoredBox(
      color: SuperMessengerTheme.surfaceDark,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SuperMessengerTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 56 : 88,
              hPad,
              isMobile ? 56 : 88,
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                  decoration: BoxDecoration(
                    color: SuperMessengerTheme.accentBright.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(SuperMessengerTheme.pillRadius),
                    border: Border.all(
                      color: SuperMessengerTheme.accentBright.withValues(alpha: 0.34),
                    ),
                  ),
                  child: Text(
                    "BUILT WITH SUPER EDITOR",
                    style: SuperMessengerTheme.sansStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                      color: const Color(0xFF66B2FF),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 780),
                  child: SuperMessengerBalancedHeading(
                    text: "Build an editor like Super Messenger.",
                    textAlign: TextAlign.center,
                    style: SuperMessengerTheme.sansStyle(
                      fontSize: isMobile ? 32 : 48,
                      fontWeight: FontWeight.w700,
                      height: 1.08,
                      letterSpacing: isMobile ? -0.9 : -1.6,
                      color: SuperMessengerTheme.inkOnDark,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 660),
                  child: Text(
                    "Super Messenger is an open-source showcase built with Flutter and Super Editor. "
                    "Use Super Editor to craft rich inline composers, custom attributions, smart mentions, "
                    "and animated text experiences in your own apps.",
                    textAlign: TextAlign.center,
                    style: SuperMessengerTheme.sansStyle(
                      fontSize: isMobile ? 16 : 18,
                      height: 1.55,
                      color: SuperMessengerTheme.inkOnDarkMuted,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 28 : 34),
                if (isMobile)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SpotlightPrimaryButton(
                        label: "Explore Super Editor",
                        isFullWidth: true,
                        onTap: onBackToHome,
                      ),
                      const SizedBox(height: 12),
                      _SpotlightSecondaryButton(
                        label: "Visit SuperEditor.dev",
                        isFullWidth: true,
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
                      _SpotlightPrimaryButton(
                        label: "Explore Super Editor",
                        onTap: onBackToHome,
                      ),
                      _SpotlightSecondaryButton(
                        label: "Visit SuperEditor.dev",
                        onTap: () => launchUrl(Uri.parse("https://supereditor.dev")),
                      ),
                    ],
                  ),
                SizedBox(height: isMobile ? 36 : 52),
                _CommunityCards(isCompact: isCompact),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Clean Apple-style light footer with balanced link columns.
class SuperMessengerFooter extends StatelessWidget {
  const SuperMessengerFooter({
    super.key,
    required this.onBackToHome,
    required this.onFeaturesTap,
    required this.onWhySuperMessengerTap,
    required this.onCommunityTap,
  });

  final VoidCallback onBackToHome;
  final VoidCallback onFeaturesTap;
  final VoidCallback onWhySuperMessengerTap;
  final VoidCallback onCommunityTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = SuperMessengerTheme.isMobile(context);
    final hPad = SuperMessengerTheme.horizontalPadding(context);

    final productColumn = _FooterLinkColumn(
      title: "Super Messenger",
      links: [
        _FooterLinkItem(label: "Features", onTap: onFeaturesTap),
        _FooterLinkItem(label: "Why Super Messenger", onTap: onWhySuperMessengerTap),
        _FooterLinkItem(label: "Community", onTap: onCommunityTap),
      ],
    );

    final ecosystemColumn = _FooterLinkColumn(
      title: "Super Editor",
      links: [
        _FooterLinkItem(
          label: "SuperEditor.dev",
          onTap: () => launchUrl(Uri.parse("https://supereditor.dev")),
        ),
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
        color: SuperMessengerTheme.surfaceBento,
        border: Border(
          top: BorderSide(color: SuperMessengerTheme.hairline),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SuperMessengerTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              hPad,
              isMobile ? 36 : 52,
              hPad,
              isMobile ? 36 : 48,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isMobile) ...[
                  const SuperMessengerWordmark(markSize: 24, fontSize: 16.5),
                  const SizedBox(height: 10),
                  Text(
                    "An expressive messaging showcase built with Flutter and Super Editor.",
                    style: SuperMessengerTheme.sansStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: SuperMessengerTheme.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: productColumn),
                      const SizedBox(width: 24),
                      Expanded(child: ecosystemColumn),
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
                            const SuperMessengerWordmark(markSize: 26, fontSize: 17.5),
                            const SizedBox(height: 12),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: Text(
                                "An expressive messaging showcase built with Flutter and Super Editor.",
                                style: SuperMessengerTheme.sansStyle(
                                  fontSize: 14.5,
                                  height: 1.55,
                                  color: SuperMessengerTheme.inkMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 40),
                      Expanded(flex: 3, child: productColumn),
                      const SizedBox(width: 24),
                      Expanded(flex: 3, child: ecosystemColumn),
                    ],
                  ),
                const SizedBox(height: 32),
                const Divider(height: 1, color: SuperMessengerTheme.hairline),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 10,
                  children: [
                    Text(
                      "Super Messenger · Open-source showcase by the Super Editor team",
                      style: SuperMessengerTheme.sansStyle(
                        fontSize: 13,
                        color: SuperMessengerTheme.inkFaint,
                      ),
                    ),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onBackToHome,
                        child: Text(
                          "← Back to SuperEditor.dev",
                          style: SuperMessengerTheme.sansStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: SuperMessengerTheme.accent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HighlightGrid extends StatelessWidget {
  const _HighlightGrid({required this.columns});

  final int columns;

  @override
  Widget build(BuildContext context) {
    const items = SuperMessengerCatalog.highlights;
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += columns) {
      if (i > 0) {
        rows.add(const SizedBox(height: 20));
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var c = 0; c < columns; c++) ...[
                if (c > 0) const SizedBox(width: 20),
                Expanded(
                  child: i + c < items.length
                      ? _HighlightCard(highlight: items[i + c])
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({required this.highlight});

  final SuperMessengerHighlight highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: SuperMessengerTheme.surfaceBento,
        borderRadius: BorderRadius.circular(SuperMessengerTheme.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: SuperMessengerTheme.canvas,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SuperMessengerTheme.hairline),
            ),
            child: Icon(
              highlight.icon,
              size: 20,
              color: SuperMessengerTheme.accent,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            highlight.title,
            style: SuperMessengerTheme.sansStyle(
              fontSize: 17.5,
              fontWeight: FontWeight.w700,
              height: 1.25,
              letterSpacing: -0.25,
              color: SuperMessengerTheme.inkStrong,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            highlight.description,
            style: SuperMessengerTheme.sansStyle(
              fontSize: 14.5,
              height: 1.55,
              color: SuperMessengerTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileHighlightRow extends StatelessWidget {
  const _MobileHighlightRow({required this.highlight});

  final SuperMessengerHighlight highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SuperMessengerTheme.surfaceBento,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: SuperMessengerTheme.canvas,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: SuperMessengerTheme.hairline),
            ),
            child: Icon(
              highlight.icon,
              size: 19,
              color: SuperMessengerTheme.accent,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  highlight.title,
                  style: SuperMessengerTheme.sansStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    color: SuperMessengerTheme.inkStrong,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  highlight.description,
                  style: SuperMessengerTheme.sansStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: SuperMessengerTheme.inkMuted,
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

class _CommunityCards extends StatelessWidget {
  const _CommunityCards({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    const cards = <Widget>[
      _CommunityCard(
        icon: Icons.code_rounded,
        title: "GitHub",
        description: "Browse the open-source codebase, file issues, and inspect the Super Messenger app.",
        url: "https://github.com/superlistapp/super_editor",
      ),
      _CommunityCard(
        icon: Icons.inventory_2_rounded,
        title: "pub.dev",
        description: "Install the latest super_editor package and explore API guides for Flutter.",
        url: "https://pub.dev/packages/super_editor",
      ),
      _CommunityCard(
        icon: Icons.forum_outlined,
        title: "Discord",
        description: "Join Flutter engineers building rich documents, notes, and messaging editors.",
        url: "https://discord.gg/8hna2VD32s",
      ),
    ];

    if (isCompact) {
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
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 20),
            Expanded(child: cards[i]),
          ],
        ],
      ),
    );
  }
}

class _CommunityCard extends StatefulWidget {
  const _CommunityCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.url,
  });

  final IconData icon;
  final String title;
  final String description;
  final String url;

  @override
  State<_CommunityCard> createState() => _CommunityCardState();
}

class _CommunityCardState extends State<_CommunityCard> {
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
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: _hovered ? const Color(0xFF2B2B2E) : SuperMessengerTheme.surfaceDarkCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _hovered ? SuperMessengerTheme.accentBright : SuperMessengerTheme.darkHairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    widget.icon,
                    size: 20,
                    color: const Color(0xFF66B2FF),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    widget.title,
                    style: SuperMessengerTheme.sansStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: SuperMessengerTheme.inkOnDark,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.north_east_rounded,
                    size: 16,
                    color: _hovered ? SuperMessengerTheme.inkOnDark : SuperMessengerTheme.inkOnDarkMuted,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                widget.description,
                style: SuperMessengerTheme.sansStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: SuperMessengerTheme.inkOnDarkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpotlightPrimaryButton extends StatefulWidget {
  const _SpotlightPrimaryButton({
    required this.label,
    required this.onTap,
    this.isFullWidth = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isFullWidth;

  @override
  State<_SpotlightPrimaryButton> createState() => _SpotlightPrimaryButtonState();
}

class _SpotlightPrimaryButtonState extends State<_SpotlightPrimaryButton> {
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
          width: widget.isFullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
          decoration: BoxDecoration(
            color: _hovered ? SuperMessengerTheme.accentBright : SuperMessengerTheme.accent,
            borderRadius: BorderRadius.circular(SuperMessengerTheme.pillRadius),
          ),
          alignment: widget.isFullWidth ? Alignment.center : null,
          child: Text(
            widget.label,
            style: SuperMessengerTheme.sansStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpotlightSecondaryButton extends StatefulWidget {
  const _SpotlightSecondaryButton({
    required this.label,
    required this.onTap,
    this.isFullWidth = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isFullWidth;

  @override
  State<_SpotlightSecondaryButton> createState() => _SpotlightSecondaryButtonState();
}

class _SpotlightSecondaryButtonState extends State<_SpotlightSecondaryButton> {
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
          width: widget.isFullWidth ? double.infinity : null,
          padding: EdgeInsets.symmetric(
            horizontal: widget.isFullWidth ? 18 : 24,
            vertical: 13,
          ),
          decoration: BoxDecoration(
            color: _hovered ? SuperMessengerTheme.surfaceDarkCard : Colors.transparent,
            borderRadius: BorderRadius.circular(SuperMessengerTheme.pillRadius),
            border: Border.all(
              color: _hovered ? SuperMessengerTheme.inkOnDarkMuted : SuperMessengerTheme.darkHairline,
            ),
          ),
          alignment: widget.isFullWidth ? Alignment.center : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SuperMessengerTheme.sansStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: SuperMessengerTheme.inkOnDark,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.north_east_rounded,
                size: 16,
                color: SuperMessengerTheme.inkOnDarkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FooterLinkColumn extends StatelessWidget {
  const _FooterLinkColumn({
    required this.title,
    required this.links,
  });

  final String title;
  final List<_FooterLinkItem> links;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: SuperMessengerTheme.sansStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: SuperMessengerTheme.inkStrong,
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < links.length; i++) ...[
          if (i > 0) const SizedBox(height: 9),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: links[i].onTap,
              child: Text(
                links[i].label,
                style: SuperMessengerTheme.sansStyle(
                  fontSize: 13.5,
                  color: SuperMessengerTheme.inkMuted,
                ),
              ),
            ),
          ),
        ],
      ],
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
