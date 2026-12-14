import "package:material_ui/material_ui.dart";
import "package:website/byline/byline_logo.dart";
import "package:website/byline/byline_theme.dart";

/// Sticky editorial masthead header for the Byline showcase page.
///
/// Mirrors Medium's `#F7F4ED` warm newsprint bar with a crisp `1px` ink bottom rule,
/// monochrome links, and a solid `#191919` pill CTA. Keeps navigation 100% Byline-focused.
class BylineHeader extends StatelessWidget {
  const BylineHeader({
    super.key,
    required this.isCompact,
    required this.isMenuOpen,
    required this.isScrolled,
    required this.onToggleMenu,
    required this.onLogoTap,
    required this.onFeaturesTap,
    required this.onWhyBylineTap,
    required this.onPublishingTap,
  });

  final bool isCompact;
  final bool isMenuOpen;
  final bool isScrolled;
  final VoidCallback onToggleMenu;
  final VoidCallback onLogoTap;
  final VoidCallback onFeaturesTap;
  final VoidCallback onWhyBylineTap;
  final VoidCallback onPublishingTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = BylineTheme.isMobile(context);
    final hPad = BylineTheme.horizontalPadding(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isScrolled ? BylineTheme.surfaceWhite : BylineTheme.canvas,
        border: const Border(
          bottom: BorderSide(color: BylineTheme.rule, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: BylineTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: hPad,
              vertical: isMobile ? 12 : 16,
            ),
            child: Row(
              children: [
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onLogoTap,
                    child: BylineWordmark(
                      iconSize: isMobile ? 26 : 30,
                      fontSize: isMobile ? 23 : 27,
                    ),
                  ),
                ),
                const Spacer(),
                if (!isCompact) ...[
                  _HeaderNavLink(label: "Features", onTap: onFeaturesTap),
                  const SizedBox(width: 28),
                  _HeaderNavLink(label: "Publishing", onTap: onPublishingTap),
                  const SizedBox(width: 28),
                  _HeaderNavLink(label: "Why Byline", onTap: onWhyBylineTap),
                  const SizedBox(width: 28),
                  _HeaderPillCta(label: "Explore features", onTap: onFeaturesTap),
                ] else ...[
                  Semantics(
                    button: true,
                    label: isMenuOpen ? "Close menu" : "Open menu",
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onToggleMenu,
                        child: Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isMenuOpen ? BylineTheme.inkStrong : Colors.transparent,
                            borderRadius: BorderRadius.circular(BylineTheme.pillRadius),
                            border: Border.all(color: BylineTheme.rule, width: 1),
                          ),
                          child: Icon(
                            isMenuOpen ? Icons.close_rounded : Icons.menu_rounded,
                            size: 20,
                            color: isMenuOpen ? BylineTheme.canvas : BylineTheme.inkStrong,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Slide-down mobile navigation menu for Byline rendered above a dimmed scrim.
class BylineMobileMenu extends StatelessWidget {
  const BylineMobileMenu({
    super.key,
    required this.onFeaturesTap,
    required this.onPublishingTap,
    required this.onWhyBylineTap,
    required this.onSuperEditorTap,
    required this.onBackToHomeTap,
  });

  final VoidCallback onFeaturesTap;
  final VoidCallback onPublishingTap;
  final VoidCallback onWhyBylineTap;
  final VoidCallback onSuperEditorTap;
  final VoidCallback onBackToHomeTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: BylineTheme.canvas,
        border: Border(
          bottom: BorderSide(color: BylineTheme.rule, width: 1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _MobileMenuItem(label: "Features", onTap: onFeaturesTap),
            const Divider(height: 1, color: BylineTheme.hairline),
            _MobileMenuItem(label: "Publishing", onTap: onPublishingTap),
            const Divider(height: 1, color: BylineTheme.hairline),
            _MobileMenuItem(label: "Why Byline", onTap: onWhyBylineTap),
            const Divider(height: 1, color: BylineTheme.hairline),
            _MobileMenuItem(label: "Built with Super Editor", onTap: onSuperEditorTap),
            const SizedBox(height: 16),
            _HeaderPillCta(
              label: "Explore features",
              onTap: onFeaturesTap,
              fullWidth: true,
            ),
            const SizedBox(height: 12),
            Center(
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onBackToHomeTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    child: Text(
                      "← Back to SuperEditor.dev",
                      style: BylineTheme.sansStyle(
                        fontSize: 13.5,
                        color: BylineTheme.inkMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderNavLink extends StatefulWidget {
  const _HeaderNavLink({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_HeaderNavLink> createState() => _HeaderNavLinkState();
}

class _HeaderNavLinkState extends State<_HeaderNavLink> {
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
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            widget.label,
            style: BylineTheme.sansStyle(
              fontSize: 14.5,
              color: _isHovered ? BylineTheme.inkPure : BylineTheme.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderPillCta extends StatefulWidget {
  const _HeaderPillCta({
    required this.label,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_HeaderPillCta> createState() => _HeaderPillCtaState();
}

class _HeaderPillCtaState extends State<_HeaderPillCta> {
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: widget.fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          alignment: widget.fullWidth ? Alignment.center : null,
          decoration: BoxDecoration(
            color: _isHovered ? BylineTheme.inkHover : BylineTheme.inkStrong,
            borderRadius: BorderRadius.circular(BylineTheme.pillRadius),
          ),
          child: Text(
            widget.label,
            style: BylineTheme.sansStyle(
              fontSize: 14,
              color: BylineTheme.surfaceWhite,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileMenuItem extends StatelessWidget {
  const _MobileMenuItem({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: BylineTheme.sansStyle(
                    fontSize: 16,
                    color: BylineTheme.ink,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.arrow_forward_rounded, size: 17, color: BylineTheme.inkMuted),
            ],
          ),
        ),
      ),
    );
  }
}
