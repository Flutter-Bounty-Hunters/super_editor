import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";
import "package:website/feather/feather_feature_section.dart";
import "package:website/feather/feather_features_data.dart";
import "package:website/feather/feather_logo.dart";
import "package:website/feather/feather_theme.dart";

/// "Why Feather" 6-card user-facing highlights section:
/// 3-column architectural grid on desktop → compact horizontal icon-left rows on mobile.
class FeatherHighlightsSection extends StatelessWidget {
  const FeatherHighlightsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = FeatherTheme.isMobile(context);
    final isCompact = FeatherTheme.isCompact(context);
    final hPad = FeatherTheme.horizontalPadding(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: FeatherTheme.canvas,
        border: Border(
          top: BorderSide(color: FeatherTheme.hairlineLight),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: FeatherTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: hPad,
              vertical: isMobile ? 52 : 80,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  "WHY FEATHER",
                  textAlign: TextAlign.center,
                  style: FeatherTheme.sansStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.0,
                    color: FeatherTheme.accentText,
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 740),
                    child: FeatherBalancedHeading(
                      text: "Lightweight on the surface—\nstructured underneath.",
                      textAlign: TextAlign.center,
                      style: FeatherTheme.sansStyle(
                        fontSize: isMobile ? 28 : 40,
                        fontWeight: FontWeight.w500,
                        height: 1.15,
                        letterSpacing: -0.8,
                        color: FeatherTheme.inkStrong,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Text(
                      "Designed for writers, engineers, and product teams who want rich text editing "
                      "that feels immediate, predictable, and uncluttered.",
                      textAlign: TextAlign.center,
                      style: FeatherTheme.sansStyle(
                        fontSize: isMobile ? 15.5 : 17,
                        height: 1.55,
                        color: FeatherTheme.inkMuted,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 30 : 48),
                if (isMobile)
                  Column(
                    children: [
                      for (var i = 0; i < FeatherCatalog.highlights.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        _MobileHighlightRow(highlight: FeatherCatalog.highlights[i]),
                      ],
                    ],
                  )
                else
                  _DesktopHighlightsGrid(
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

class _DesktopHighlightsGrid extends StatelessWidget {
  const _DesktopHighlightsGrid({required this.columns});

  final int columns;

  @override
  Widget build(BuildContext context) {
    const items = FeatherCatalog.highlights;
    final rows = (items.length / columns).ceil();

    return Column(
      children: [
        for (var r = 0; r < rows; r++) ...[
          if (r > 0) const SizedBox(height: 20),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < columns; c++) ...[
                  if (c > 0) const SizedBox(width: 20),
                  if (r * columns + c < items.length)
                    Expanded(
                      child: _DesktopHighlightCard(
                        highlight: items[r * columns + c],
                      ),
                    )
                  else
                    const Expanded(child: SizedBox.shrink()),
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

  final FeatherHighlight highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: FeatherTheme.surfaceRecessed,
        borderRadius: BorderRadius.circular(FeatherTheme.cardRadius),
        border: Border.all(color: FeatherTheme.hairlineLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: FeatherTheme.accentSurface,
              borderRadius: BorderRadius.circular(FeatherTheme.badgeRadius),
              border: Border.all(color: FeatherTheme.accentBorder),
            ),
            child: Icon(
              highlight.icon,
              size: 21,
              color: FeatherTheme.accentText,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            highlight.title,
            style: FeatherTheme.sansStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.25,
              color: FeatherTheme.inkStrong,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            highlight.description,
            style: FeatherTheme.sansStyle(
              fontSize: 14.5,
              height: 1.58,
              color: FeatherTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileHighlightRow extends StatelessWidget {
  const _MobileHighlightRow({required this.highlight});

  final FeatherHighlight highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: FeatherTheme.surfaceRecessed,
        borderRadius: BorderRadius.circular(FeatherTheme.cardRadius),
        border: Border.all(color: FeatherTheme.hairlineLight),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: FeatherTheme.accentSurface,
              borderRadius: BorderRadius.circular(FeatherTheme.badgeRadius),
              border: Border.all(color: FeatherTheme.accentBorder),
            ),
            child: Icon(
              highlight.icon,
              size: 20,
              color: FeatherTheme.accentText,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  highlight.title,
                  style: FeatherTheme.sansStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    color: FeatherTheme.inkStrong,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  highlight.description,
                  style: FeatherTheme.sansStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: FeatherTheme.inkMuted,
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

/// Dedicated bottom Super Editor spotlight rendered in Feather's signature deep
/// ink-navy (`#1D1E30`) closing band with crisp tracked action buttons and resource cards.
class FeatherSuperEditorSection extends StatelessWidget {
  const FeatherSuperEditorSection({
    super.key,
    required this.onBackToHome,
  });

  final VoidCallback onBackToHome;

  @override
  Widget build(BuildContext context) {
    final isMobile = FeatherTheme.isMobile(context);
    final isCompact = FeatherTheme.isCompact(context);
    final hPad = FeatherTheme.horizontalPadding(context);

    return ColoredBox(
      color: FeatherTheme.navy,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: FeatherTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: hPad,
              vertical: isMobile ? 56 : 88,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const FeatherLogoMark(size: 52, onDark: true),
                const SizedBox(height: 22),
                Text(
                  "BUILT WITH SUPER EDITOR",
                  style: FeatherTheme.sansStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.2,
                    color: FeatherTheme.accent,
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: FeatherBalancedHeading(
                    text: "Build an editor like Feather.",
                    textAlign: TextAlign.center,
                    style: FeatherTheme.sansStyle(
                      fontSize: isMobile ? 32 : 48,
                      fontWeight: FontWeight.w400,
                      height: 1.12,
                      letterSpacing: isMobile ? -0.4 : 0.4,
                      color: FeatherTheme.inkOnDark,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Text(
                    "Feather is crafted with Flutter and Super Editor—an open-source document editing "
                    "toolkit for building tailored, responsive writing surfaces with zero WebViews.",
                    textAlign: TextAlign.center,
                    style: FeatherTheme.sansStyle(
                      fontSize: isMobile ? 15.5 : 17.5,
                      height: 1.6,
                      color: FeatherTheme.inkMutedOnDark,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 28 : 38),

                // Signature paired dark-band action buttons (solid accent + outlined accent)
                if (isMobile)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _DarkBandActionButton(
                        label: "EXPLORE SUPER EDITOR",
                        filled: true,
                        fullWidth: true,
                        onTap: onBackToHome,
                      ),
                      const SizedBox(height: 12),
                      _DarkBandActionButton(
                        label: "VISIT SUPEREDITOR.DEV",
                        filled: false,
                        fullWidth: true,
                        onTap: () => launchUrl(Uri.parse("https://supereditor.dev")),
                      ),
                    ],
                  )
                else
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 18,
                    runSpacing: 14,
                    children: [
                      _DarkBandActionButton(
                        label: "EXPLORE SUPER EDITOR",
                        filled: true,
                        onTap: onBackToHome,
                      ),
                      _DarkBandActionButton(
                        label: "VISIT SUPEREDITOR.DEV",
                        filled: false,
                        onTap: () => launchUrl(Uri.parse("https://supereditor.dev")),
                      ),
                    ],
                  ),
                SizedBox(height: isMobile ? 38 : 54),

                // Verified Community & Developer Resource Cards
                if (isCompact)
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _CommunityCard(
                        icon: Icons.code_rounded,
                        title: "GitHub",
                        subtitle: "Explore the Super Editor source code, examples, and release history.",
                        ctaLabel: "View repository →",
                        url: "https://github.com/superlistapp/super_editor",
                      ),
                      SizedBox(height: 14),
                      _CommunityCard(
                        icon: Icons.inventory_2_outlined,
                        title: "pub.dev",
                        subtitle: "Install super_editor in your Flutter workspace and read API references.",
                        ctaLabel: "Open package →",
                        url: "https://pub.dev/packages/super_editor",
                      ),
                      SizedBox(height: 14),
                      _CommunityCard(
                        icon: Icons.forum_outlined,
                        title: "Discord",
                        subtitle: "Join Flutter engineers building rich editors, notes apps, and publishing tools.",
                        ctaLabel: "Join community →",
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
                          child: _CommunityCard(
                            icon: Icons.code_rounded,
                            title: "GitHub",
                            subtitle: "Explore the Super Editor source code, examples, and release history.",
                            ctaLabel: "View repository →",
                            url: "https://github.com/superlistapp/super_editor",
                          ),
                        ),
                        SizedBox(width: 18),
                        Expanded(
                          child: _CommunityCard(
                            icon: Icons.inventory_2_outlined,
                            title: "pub.dev",
                            subtitle: "Install super_editor in your Flutter workspace and read API references.",
                            ctaLabel: "Open package →",
                            url: "https://pub.dev/packages/super_editor",
                          ),
                        ),
                        SizedBox(width: 18),
                        Expanded(
                          child: _CommunityCard(
                            icon: Icons.forum_outlined,
                            title: "Discord",
                            subtitle: "Join Flutter engineers building rich editors, notes apps, and publishing tools.",
                            ctaLabel: "Join community →",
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

class _DarkBandActionButton extends StatefulWidget {
  const _DarkBandActionButton({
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
  State<_DarkBandActionButton> createState() => _DarkBandActionButtonState();
}

class _DarkBandActionButtonState extends State<_DarkBandActionButton> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bgColor = _hovered
        ? Colors.white
        : widget.filled
            ? FeatherTheme.accent
            : FeatherTheme.navy;
    final borderColor = _hovered ? Colors.white : FeatherTheme.accent;
    final fgColor = _hovered
        ? FeatherTheme.navy
        : widget.filled
            ? FeatherTheme.navy
            : FeatherTheme.accent;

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
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(FeatherTheme.actionRadius),
            border: Border.all(color: borderColor, width: 2),
          ),
          child: Text(
            widget.label,
            style: FeatherTheme.sansStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.8,
              height: 1.0,
              color: fgColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _CommunityCard extends StatefulWidget {
  const _CommunityCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.url,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String ctaLabel;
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
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: FeatherTheme.navyElevated,
            borderRadius: BorderRadius.circular(FeatherTheme.cardRadius),
            border: Border.all(
              color: _hovered ? FeatherTheme.accent : FeatherTheme.darkHairline,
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
                    color: FeatherTheme.accent,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    widget.title,
                    style: FeatherTheme.sansStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: FeatherTheme.inkOnDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                widget.subtitle,
                style: FeatherTheme.sansStyle(
                  fontSize: 14,
                  height: 1.55,
                  color: FeatherTheme.inkMutedOnDark,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                widget.ctaLabel,
                style: FeatherTheme.sansStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: FeatherTheme.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Clean deep-navy footer bar with Feather brand mark and verified links
/// (balanced 2-column grid on mobile).
class FeatherFooter extends StatelessWidget {
  const FeatherFooter({
    super.key,
    required this.onBackToHome,
    required this.onFeaturesTap,
    required this.onWhyFeatherTap,
    required this.onCommunityTap,
  });

  final VoidCallback onBackToHome;
  final VoidCallback onFeaturesTap;
  final VoidCallback onWhyFeatherTap;
  final VoidCallback onCommunityTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = FeatherTheme.isMobile(context);
    final hPad = FeatherTheme.horizontalPadding(context);

    final featherLinks = _FooterColumn(
      title: "Feather",
      links: [
        _FooterLink(label: "Feature Tour", onTap: onFeaturesTap),
        _FooterLink(label: "Why Feather", onTap: onWhyFeatherTap),
        _FooterLink(label: "Community", onTap: onCommunityTap),
      ],
    );

    final superEditorLinks = _FooterColumn(
      title: "Super Editor",
      links: [
        _FooterLink(label: "SuperEditor.dev", onTap: onBackToHome),
        _FooterLink(
          label: "GitHub",
          onTap: () => launchUrl(Uri.parse("https://github.com/superlistapp/super_editor")),
        ),
        _FooterLink(
          label: "pub.dev",
          onTap: () => launchUrl(Uri.parse("https://pub.dev/packages/super_editor")),
        ),
        _FooterLink(
          label: "Discord",
          onTap: () => launchUrl(Uri.parse("https://discord.gg/8hna2VD32s")),
        ),
      ],
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: FeatherTheme.navyDeep,
        border: Border(
          top: BorderSide(color: FeatherTheme.darkHairline),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: FeatherTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: hPad,
              vertical: isMobile ? 36 : 48,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isMobile) ...[
                  const FeatherLogo(iconSize: 28, fontSize: 19, onDark: true),
                  const SizedBox(height: 10),
                  Text(
                    "Your feather-light rich text editor, built with Flutter and Super Editor.",
                    style: FeatherTheme.sansStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: FeatherTheme.inkMutedOnDark,
                    ),
                  ),
                  const SizedBox(height: 26),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: featherLinks),
                      const SizedBox(width: 24),
                      Expanded(child: superEditorLinks),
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
                            const FeatherLogo(iconSize: 28, fontSize: 20, onDark: true),
                            const SizedBox(height: 12),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 340),
                              child: Text(
                                "Your feather-light rich text editor—a showcase crafted with Flutter and Super Editor.",
                                style: FeatherTheme.sansStyle(
                                  fontSize: 14,
                                  height: 1.55,
                                  color: FeatherTheme.inkMutedOnDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 32),
                      Expanded(flex: 3, child: featherLinks),
                      const SizedBox(width: 24),
                      Expanded(flex: 3, child: superEditorLinks),
                    ],
                  ),
                const SizedBox(height: 30),
                const Divider(height: 1, color: FeatherTheme.darkHairline),
                const SizedBox(height: 18),
                Text(
                  "Feather Showcase • Built with Flutter & Super Editor",
                  textAlign: isMobile ? TextAlign.start : TextAlign.center,
                  style: FeatherTheme.sansStyle(
                    fontSize: 12.5,
                    color: FeatherTheme.inkFaint,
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
          title.toUpperCase(),
          style: FeatherTheme.sansStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.6,
            color: FeatherTheme.accent,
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
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            widget.label,
            style: FeatherTheme.sansStyle(
              fontSize: 14.5,
              color: _hovered ? FeatherTheme.inkOnDark : FeatherTheme.inkMutedOnDark,
              decoration: _hovered ? TextDecoration.underline : TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}
