import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";
import "package:website/spindle/spindle_feature_section.dart";
import "package:website/spindle/spindle_features_data.dart";
import "package:website/spindle/spindle_logo.dart";
import "package:website/spindle/spindle_theme.dart";

/// User-facing `WHY SPINDLE` highlights grid (3-column desktop cards -> compact horizontal mobile rows).
class SpindleHighlightsSection extends StatelessWidget {
  const SpindleHighlightsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = SpindleTheme.isMobile(context);
    final isCompact = SpindleTheme.isCompact(context);
    final horizontalPadding = SpindleTheme.horizontalPadding(context);

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: SpindleTheme.surfaceWarm,
        border: Border(
          top: BorderSide(color: SpindleTheme.borderWarm),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SpindleTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: isMobile ? 56 : 84,
            ),
            child: Column(
              children: [
                const Text(
                  "WHY SPINDLE",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: SpindleTheme.fontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                    color: SpindleTheme.accent,
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: SpindleBalancedHeading(
                    text: isMobile
                        ? "And so much more—\nbuilt for fast teams."
                        : "And so much more—built for fast teams.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: SpindleTheme.fontFamily,
                      fontSize: isMobile ? 30 : 40,
                      fontWeight: FontWeight.w700,
                      letterSpacing: isMobile ? -0.7 : -1.1,
                      height: 1.14,
                      color: SpindleTheme.inkPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 580),
                  child: Text(
                    "Every detail of the composer, message feed, and thread side panel is crafted for real daily team communication.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: SpindleTheme.fontFamily,
                      fontSize: isMobile ? 15.5 : 17,
                      height: 1.55,
                      color: SpindleTheme.inkSecondary,
                    ),
                  ),
                ),
                SizedBox(height: isMobile ? 32 : 48),
                if (isMobile)
                  Column(
                    children: [
                      for (var i = 0; i < SpindleCatalog.highlights.length; i++) ...[
                        if (i > 0) const SizedBox(height: 14),
                        _HighlightCard(
                          item: SpindleCatalog.highlights[i],
                          horizontal: true,
                        ),
                      ],
                    ],
                  )
                else
                  _buildDesktopGrid(columns: isCompact ? 2 : 3),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopGrid({required int columns}) {
    const items = SpindleCatalog.highlights;
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += columns) {
      final rowItems = items.sublist(i, (i + columns).clamp(0, items.length));
      if (rows.isNotEmpty) {
        rows.add(const SizedBox(height: 20));
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = 0; j < columns; j++) ...[
                if (j > 0) const SizedBox(width: 20),
                Expanded(
                  child: j < rowItems.length
                      ? _HighlightCard(item: rowItems[j], horizontal: false)
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({
    required this.item,
    required this.horizontal,
  });

  final SpindleHighlight item;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final iconBadge = Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: SpindleTheme.surfaceTint,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SpindleTheme.accentBorder),
      ),
      child: Icon(
        item.icon,
        size: 21,
        color: SpindleTheme.accent,
      ),
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          item.title,
          style: const TextStyle(
            fontFamily: SpindleTheme.fontFamily,
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            height: 1.25,
            color: SpindleTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          item.description,
          style: const TextStyle(
            fontFamily: SpindleTheme.fontFamily,
            fontSize: 14.5,
            height: 1.5,
            color: SpindleTheme.inkSecondary,
          ),
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(horizontal ? 16 : 24),
      decoration: BoxDecoration(
        color: SpindleTheme.canvas,
        borderRadius: BorderRadius.circular(SpindleTheme.cardRadius),
        border: Border.all(color: SpindleTheme.borderWarm),
        boxShadow: SpindleTheme.cardShadow,
      ),
      child: horizontal
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                iconBadge,
                const SizedBox(width: 14),
                Expanded(child: content),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                iconBadge,
                const SizedBox(height: 16),
                content,
              ],
            ),
    );
  }
}

/// Dedicated bottom Super Editor spotlight framed in a signature curved Deep Indigo band
/// mirroring the iconic closing architecture of team-messaging marketing websites.
class SpindleSuperEditorSection extends StatelessWidget {
  const SpindleSuperEditorSection({
    super.key,
    required this.onExploreSuperEditor,
  });

  final VoidCallback onExploreSuperEditor;

  @override
  Widget build(BuildContext context) {
    final isMobile = SpindleTheme.isMobile(context);
    final isCompact = SpindleTheme.isCompact(context);
    final horizontalPadding = SpindleTheme.horizontalPadding(context);

    return ColoredBox(
      color: SpindleTheme.canvas,
      child: ClipPath(
        clipper: _CurvedBottomBandClipper(curveDepth: isMobile ? 28 : 52),
        child: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                SpindleTheme.brandDeep,
                Color(0xFF171342),
              ],
            ),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: SpindleTheme.maxContentWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  isMobile ? 60 : 88,
                  horizontalPadding,
                  isMobile ? 84 : 118,
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(SpindleTheme.pillRadius),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                      ),
                      child: const Text(
                        "BUILT WITH SUPER EDITOR",
                        style: TextStyle(
                          fontFamily: SpindleTheme.fontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          color: SpindleTheme.emeraldBright,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 740),
                      child: SpindleBalancedHeading(
                        text: "Build team chat like Spindle.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: SpindleTheme.fontFamily,
                          fontSize: isMobile ? 34 : 48,
                          fontWeight: FontWeight.w700,
                          letterSpacing: isMobile ? -0.9 : -1.4,
                          height: 1.1,
                          color: SpindleTheme.inkOnDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: Text(
                        "Spindle's live formatting composer, mentions, native tables, hex swatches, and threaded editors are built with Super Editor—the open-source rich text editing toolkit for Flutter.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: SpindleTheme.fontFamily,
                          fontSize: isMobile ? 16 : 18,
                          height: 1.55,
                          color: SpindleTheme.inkOnDarkMuted,
                        ),
                      ),
                    ),
                    SizedBox(height: isMobile ? 28 : 36),
                    if (isMobile)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _DarkBandButton(
                            label: "EXPLORE SUPER EDITOR",
                            solidWhite: true,
                            fullWidth: true,
                            onTap: onExploreSuperEditor,
                          ),
                          const SizedBox(height: 12),
                          _DarkBandButton(
                            label: "VISIT SUPEREDITOR.DEV",
                            solidWhite: false,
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
                          _DarkBandButton(
                            label: "EXPLORE SUPER EDITOR",
                            solidWhite: true,
                            onTap: onExploreSuperEditor,
                          ),
                          _DarkBandButton(
                            label: "VISIT SUPEREDITOR.DEV",
                            solidWhite: false,
                            onTap: () => launchUrl(Uri.parse("https://supereditor.dev")),
                          ),
                        ],
                      ),
                    SizedBox(height: isMobile ? 36 : 52),
                    if (isCompact)
                      Column(
                        children: [
                          _CommunityResourceCard(
                            icon: Icons.code_rounded,
                            title: "GitHub Repository",
                            subtitle: "Inspect the open-source editor engine, reactions, and sample apps.",
                            cta: "View source →",
                            onTap: () => launchUrl(Uri.parse("https://github.com/superlistapp/super_editor")),
                          ),
                          const SizedBox(height: 14),
                          _CommunityResourceCard(
                            icon: Icons.inventory_2_outlined,
                            title: "pub.dev Package",
                            subtitle: "Add Super Editor to any Flutter desktop, web, or mobile project.",
                            cta: "Install package →",
                            onTap: () => launchUrl(Uri.parse("https://pub.dev/packages/super_editor")),
                          ),
                          const SizedBox(height: 14),
                          _CommunityResourceCard(
                            icon: Icons.forum_outlined,
                            title: "Community Discord",
                            subtitle: "Chat with the maintainers and other teams shipping custom editors.",
                            cta: "Join community →",
                            onTap: () => launchUrl(Uri.parse("https://discord.gg/8hna2VD32s")),
                          ),
                        ],
                      )
                    else
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _CommunityResourceCard(
                                icon: Icons.code_rounded,
                                title: "GitHub Repository",
                                subtitle: "Inspect the open-source editor engine, reactions, and sample apps.",
                                cta: "View source →",
                                onTap: () => launchUrl(Uri.parse("https://github.com/superlistapp/super_editor")),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: _CommunityResourceCard(
                                icon: Icons.inventory_2_outlined,
                                title: "pub.dev Package",
                                subtitle: "Add Super Editor to any Flutter desktop, web, or mobile project.",
                                cta: "Install package →",
                                onTap: () => launchUrl(Uri.parse("https://pub.dev/packages/super_editor")),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: _CommunityResourceCard(
                                icon: Icons.forum_outlined,
                                title: "Community Discord",
                                subtitle: "Chat with the maintainers and other teams shipping custom editors.",
                                cta: "Join community →",
                                onTap: () => launchUrl(Uri.parse("https://discord.gg/8hna2VD32s")),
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
        ),
      ),
    );
  }
}

class _CurvedBottomBandClipper extends CustomClipper<Path> {
  const _CurvedBottomBandClipper({required this.curveDepth});

  final double curveDepth;

  @override
  Path getClip(Size size) {
    final path = Path()
      ..lineTo(0, size.height - curveDepth)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height + curveDepth * 0.85,
        size.width,
        size.height - curveDepth,
      )
      ..lineTo(size.width, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(_CurvedBottomBandClipper oldClipper) => oldClipper.curveDepth != curveDepth;
}

class _DarkBandButton extends StatefulWidget {
  const _DarkBandButton({
    required this.label,
    required this.solidWhite,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final bool solidWhite;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_DarkBandButton> createState() => _DarkBandButtonState();
}

class _DarkBandButtonState extends State<_DarkBandButton> {
  var _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.solidWhite
        ? (_isHovered ? const Color(0xFFF3F2FF) : Colors.white)
        : (_isHovered ? Colors.white.withValues(alpha: 0.14) : Colors.transparent);
    final fg = widget.solidWhite ? SpindleTheme.brandDeep : Colors.white;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: widget.fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(SpindleTheme.buttonRadius),
            border: Border.all(
              color: Colors.white.withValues(alpha: widget.solidWhite ? 1.0 : 0.72),
              width: 1.5,
            ),
          ),
          alignment: widget.fullWidth ? Alignment.center : null,
          child: Text(
            widget.label,
            style: TextStyle(
              fontFamily: SpindleTheme.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.75,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

class _CommunityResourceCard extends StatefulWidget {
  const _CommunityResourceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String cta;
  final VoidCallback onTap;

  @override
  State<_CommunityResourceCard> createState() => _CommunityResourceCardState();
}

class _CommunityResourceCardState extends State<_CommunityResourceCard> {
  var _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: _isHovered
                ? SpindleTheme.brandDeepElevated
                : Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(SpindleTheme.cardRadius),
            border: Border.all(
              color: _isHovered
                  ? Colors.white.withValues(alpha: 0.34)
                  : SpindleTheme.brandDeepBorder,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                widget.icon,
                size: 24,
                color: SpindleTheme.emeraldBright,
              ),
              const SizedBox(height: 14),
              Text(
                widget.title,
                style: const TextStyle(
                  fontFamily: SpindleTheme.fontFamily,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: SpindleTheme.inkOnDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.subtitle,
                style: const TextStyle(
                  fontFamily: SpindleTheme.fontFamily,
                  fontSize: 14,
                  height: 1.48,
                  color: SpindleTheme.inkOnDarkMuted,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                widget.cta,
                style: const TextStyle(
                  fontFamily: SpindleTheme.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Clean light multi-column footer with verified links only (2-column balanced layout on mobile).
class SpindleFooter extends StatelessWidget {
  const SpindleFooter({
    super.key,
    required this.onJumpToChapter,
    required this.onJumpToHighlights,
    required this.onExploreSuperEditor,
  });

  final ValueChanged<String> onJumpToChapter;
  final VoidCallback onJumpToHighlights;
  final VoidCallback onExploreSuperEditor;

  @override
  Widget build(BuildContext context) {
    final isMobile = SpindleTheme.isMobile(context);
    final horizontalPadding = SpindleTheme.horizontalPadding(context);

    final productColumn = _FooterColumn(
      heading: "SPINDLE",
      isMobile: isMobile,
      links: [
        _FooterLinkItem(label: "Formatting", onTap: () => onJumpToChapter("formatting")),
        _FooterLinkItem(label: "Code & Tables", onTap: () => onJumpToChapter("structured")),
        _FooterLinkItem(label: "Mentions & /", onTap: () => onJumpToChapter("mentions")),
        _FooterLinkItem(label: "Threads & Modes", onTap: () => onJumpToChapter("workflows")),
        _FooterLinkItem(label: "Why Spindle", onTap: onJumpToHighlights),
      ],
    );

    final superEditorColumn = _FooterColumn(
      heading: "SUPER EDITOR",
      isMobile: isMobile,
      links: [
        _FooterLinkItem(label: "SuperEditor.dev", onTap: onExploreSuperEditor),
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
        _FooterLinkItem(
          label: "X / Twitter",
          onTap: () => launchUrl(Uri.parse("https://x.com/SuprDeclarative")),
        ),
      ],
    );

    return ColoredBox(
      color: SpindleTheme.canvas,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SpindleTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              isMobile ? 40 : 56,
              horizontalPadding,
              isMobile ? 44 : 56,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isMobile) ...[
                  const SpindleLogo(iconSize: 28, fontSize: 20),
                  const SizedBox(height: 12),
                  const Text(
                    "Fast, structured team messaging built with Flutter and Super Editor.",
                    style: TextStyle(
                      fontFamily: SpindleTheme.fontFamily,
                      fontSize: 14.5,
                      height: 1.5,
                      color: SpindleTheme.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: productColumn),
                      const SizedBox(width: 24),
                      Expanded(child: superEditorColumn),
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
                            const SpindleLogo(iconSize: 30, fontSize: 21),
                            const SizedBox(height: 14),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: const Text(
                                "Fast, structured team messaging built with Flutter and Super Editor.",
                                style: TextStyle(
                                  fontFamily: SpindleTheme.fontFamily,
                                  fontSize: 14.5,
                                  height: 1.55,
                                  color: SpindleTheme.inkMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 40),
                      Expanded(flex: 3, child: productColumn),
                      const SizedBox(width: 32),
                      Expanded(flex: 3, child: superEditorColumn),
                    ],
                  ),
                const SizedBox(height: 36),
                const Divider(height: 1, color: SpindleTheme.border),
                const SizedBox(height: 20),
                const Text(
                  "Spindle is a showcase workspace built with the open-source Super Editor package for Flutter.",
                  style: TextStyle(
                    fontFamily: SpindleTheme.fontFamily,
                    fontSize: 13,
                    height: 1.45,
                    color: SpindleTheme.inkMuted,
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
          style: const TextStyle(
            fontFamily: SpindleTheme.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: SpindleTheme.inkPrimary,
          ),
        ),
        const SizedBox(height: 12),
        for (final link in links)
          _FooterLinkButton(
            label: link.label,
            onTap: link.onTap,
            isMobile: isMobile,
          ),
      ],
    );
  }
}

class _FooterLinkButton extends StatefulWidget {
  const _FooterLinkButton({
    required this.label,
    required this.onTap,
    required this.isMobile,
  });

  final String label;
  final VoidCallback onTap;
  final bool isMobile;

  @override
  State<_FooterLinkButton> createState() => _FooterLinkButtonState();
}

class _FooterLinkButtonState extends State<_FooterLinkButton> {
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
          padding: EdgeInsets.symmetric(vertical: widget.isMobile ? 9 : 6),
          child: Text(
            widget.label,
            style: TextStyle(
              fontFamily: SpindleTheme.fontFamily,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: _isHovered ? SpindleTheme.accent : SpindleTheme.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
