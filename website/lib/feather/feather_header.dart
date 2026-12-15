import "package:material_ui/material_ui.dart";
import "package:website/feather/feather_logo.dart";
import "package:website/feather/feather_theme.dart";

/// Sticky top navigation bar for the Feather showcase webpage.
///
/// Mirrors the clean white sticky bar, `1 px` `#E2E0E0` bottom border, subtle
/// `#F0EFEA` inset link hover pills, and bold architectural action button of
/// modern structured editor sites—100% Feather-focused with zero SDK upsell.
class FeatherHeader extends StatelessWidget {
  const FeatherHeader({
    super.key,
    required this.isCompact,
    required this.isMenuOpen,
    required this.isScrolled,
    required this.onToggleMenu,
    required this.onLogoTap,
    required this.onFeaturesTap,
    required this.onWhyFeatherTap,
    required this.onCommunityTap,
  });

  final bool isCompact;
  final bool isMenuOpen;
  final bool isScrolled;
  final VoidCallback onToggleMenu;
  final VoidCallback onLogoTap;
  final VoidCallback onFeaturesTap;
  final VoidCallback onWhyFeatherTap;
  final VoidCallback onCommunityTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = FeatherTheme.isMobile(context);
    final hPad = FeatherTheme.horizontalPadding(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: FeatherTheme.canvas,
        border: Border(
          bottom: BorderSide(
            color: isScrolled ? FeatherTheme.hairline : FeatherTheme.headerBorder,
          ),
        ),
        boxShadow: isScrolled
            ? [
                BoxShadow(
                  color: FeatherTheme.navy.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: FeatherTheme.contentMaxWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: hPad,
              vertical: isMobile ? 11 : 14,
            ),
            child: Row(
              children: [
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onLogoTap,
                    child: FeatherLogo(
                      iconSize: isMobile ? 28 : 30,
                      fontSize: isMobile ? 19.5 : 21,
                      showVersionBadge: !isMobile,
                    ),
                  ),
                ),
                if (!isCompact) ...[
                  const SizedBox(width: 28),
                  _NavLink(label: "Features", onTap: onFeaturesTap),
                  const SizedBox(width: 6),
                  _NavLink(label: "Why Feather", onTap: onWhyFeatherTap),
                  const SizedBox(width: 6),
                  _NavLink(label: "Community", onTap: onCommunityTap),
                  const Spacer(),
                  _HeaderActionButton(
                    label: "EXPLORE FEATHER",
                    onTap: onFeaturesTap,
                  ),
                ] else ...[
                  const Spacer(),
                  Semantics(
                    button: true,
                    label: isMenuOpen ? "Close menu" : "Open menu",
                    child: Tooltip(
                      message: isMenuOpen ? "Close menu" : "Open menu",
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onToggleMenu,
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: isMenuOpen ? FeatherTheme.navInset : Colors.transparent,
                              borderRadius: BorderRadius.circular(FeatherTheme.badgeRadius),
                            ),
                            child: Icon(
                              isMenuOpen ? Icons.close_rounded : Icons.menu_rounded,
                              size: 24,
                              color: FeatherTheme.inkStrong,
                            ),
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

/// Slide-down compact navigation sheet displayed over a tap-to-dismiss dimmed scrim.
class FeatherMobileMenu extends StatelessWidget {
  const FeatherMobileMenu({
    super.key,
    required this.onFeaturesTap,
    required this.onWhyFeatherTap,
    required this.onCommunityTap,
    required this.onBackToHomeTap,
  });

  final VoidCallback onFeaturesTap;
  final VoidCallback onWhyFeatherTap;
  final VoidCallback onCommunityTap;
  final VoidCallback onBackToHomeTap;

  @override
  Widget build(BuildContext context) {
    final hPad = FeatherTheme.horizontalPadding(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: FeatherTheme.canvas,
        border: const Border(
          bottom: BorderSide(color: FeatherTheme.headerBorder),
        ),
        boxShadow: [
          BoxShadow(
            color: FeatherTheme.navy.withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _MobileNavRow(label: "Features", onTap: onFeaturesTap),
            _MobileNavRow(label: "Why Feather", onTap: onWhyFeatherTap),
            _MobileNavRow(label: "Community", onTap: onCommunityTap),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, color: FeatherTheme.hairlineLight),
            ),
            _MobileNavRow(
              label: "← Back to SuperEditor.dev",
              color: FeatherTheme.accentText,
              onTap: onBackToHomeTap,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: _HeaderActionButton(
                label: "EXPLORE FEATHER",
                onTap: onFeaturesTap,
                fullWidth: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavLink extends StatefulWidget {
  const _NavLink({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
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
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: _hovered ? FeatherTheme.navInset : Colors.transparent,
            borderRadius: BorderRadius.circular(FeatherTheme.badgeRadius),
          ),
          child: Text(
            widget.label,
            style: FeatherTheme.sansStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              height: 1.0,
              color: FeatherTheme.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderActionButton extends StatefulWidget {
  const _HeaderActionButton({
    required this.label,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_HeaderActionButton> createState() => _HeaderActionButtonState();
}

class _HeaderActionButtonState extends State<_HeaderActionButton> {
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
          alignment: widget.fullWidth ? Alignment.center : null,
          padding: EdgeInsets.symmetric(
            horizontal: 18,
            vertical: widget.fullWidth ? 13 : 10,
          ),
          decoration: BoxDecoration(
            color: _hovered ? FeatherTheme.navy : FeatherTheme.accent,
            borderRadius: BorderRadius.circular(FeatherTheme.actionRadius),
          ),
          child: Text(
            widget.label,
            style: FeatherTheme.sansStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
              height: 1.0,
              color: _hovered ? FeatherTheme.inkOnDark : FeatherTheme.navy,
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileNavRow extends StatelessWidget {
  const _MobileNavRow({
    required this.label,
    required this.onTap,
    this.color,
  });

  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          label,
          style: FeatherTheme.sansStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: color ?? FeatherTheme.inkStrong,
          ),
        ),
      ),
    );
  }
}
