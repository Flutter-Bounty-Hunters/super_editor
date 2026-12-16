import "package:material_ui/material_ui.dart";
import "package:website/spindle/spindle_logo.dart";
import "package:website/spindle/spindle_theme.dart";

/// Sticky top navigation bar styled for Spindle's flagship product site.
///
/// Remains 100% Spindle-focused with zero Super Editor upsell chips or buttons in
/// the desktop header, collapsing into a compact hamburger toggle on narrow viewports.
class SpindleHeader extends StatelessWidget {
  const SpindleHeader({
    super.key,
    required this.isScrolled,
    required this.isMobileMenuOpen,
    required this.onLogoTap,
    required this.onFeaturesTap,
    required this.onHighlightsTap,
    required this.onCommunityTap,
    required this.onToggleMobileMenu,
  });

  final bool isScrolled;
  final bool isMobileMenuOpen;
  final VoidCallback onLogoTap;
  final VoidCallback onFeaturesTap;
  final VoidCallback onHighlightsTap;
  final VoidCallback onCommunityTap;
  final VoidCallback onToggleMobileMenu;

  @override
  Widget build(BuildContext context) {
    final isMobile = SpindleTheme.isMobile(context);
    final isCompact = SpindleTheme.isCompactHeader(context);
    final horizontalPadding = SpindleTheme.horizontalPadding(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: isScrolled || isMobileMenuOpen
            ? SpindleTheme.canvas.withValues(alpha: 0.96)
            : SpindleTheme.canvas,
        border: Border(
          bottom: BorderSide(
            color: isScrolled || isMobileMenuOpen ? SpindleTheme.border : Colors.transparent,
          ),
        ),
        boxShadow: isScrolled
            ? const [
                BoxShadow(
                  color: Color(0x0A1F1B54),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ]
            : const [],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: SpindleTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: isMobile ? 12 : 16,
            ),
            child: Row(
              children: [
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onLogoTap,
                    child: SpindleLogo(
                      iconSize: isMobile ? 28 : 32,
                      fontSize: isMobile ? 20 : 22,
                    ),
                  ),
                ),
                if (!isCompact) ...[
                  const SizedBox(width: 36),
                  _HeaderNavLink(label: "Features", onTap: onFeaturesTap),
                  const SizedBox(width: 8),
                  _HeaderNavLink(label: "Why Spindle", onTap: onHighlightsTap),
                  const SizedBox(width: 8),
                  _HeaderNavLink(label: "Community", onTap: onCommunityTap),
                  const Spacer(),
                  _HeaderPrimaryCta(
                    label: "EXPLORE SPINDLE",
                    onTap: onFeaturesTap,
                  ),
                ] else ...[
                  const Spacer(),
                  Semantics(
                    button: true,
                    label: isMobileMenuOpen ? "Close menu" : "Open menu",
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onToggleMobileMenu,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isMobileMenuOpen ? SpindleTheme.surfaceTint : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isMobileMenuOpen ? SpindleTheme.accentBorder : SpindleTheme.border,
                            ),
                          ),
                          child: Icon(
                            isMobileMenuOpen ? Icons.close_rounded : Icons.menu_rounded,
                            size: 22,
                            color: SpindleTheme.inkPrimary,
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

/// Slide-down mobile navigation menu presented over a dimmed tap-to-dismiss scrim.
class SpindleMobileMenu extends StatelessWidget {
  const SpindleMobileMenu({
    super.key,
    required this.onFeaturesTap,
    required this.onHighlightsTap,
    required this.onCommunityTap,
    required this.onBackToSuperEditor,
    required this.onClose,
  });

  final VoidCallback onFeaturesTap;
  final VoidCallback onHighlightsTap;
  final VoidCallback onCommunityTap;
  final VoidCallback onBackToSuperEditor;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: SpindleTheme.canvas,
        border: Border(
          bottom: BorderSide(color: SpindleTheme.border),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x1F1F1B54),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _MobileMenuItem(
              label: "Features",
              onTap: () {
                onClose();
                onFeaturesTap();
              },
            ),
            _MobileMenuItem(
              label: "Why Spindle",
              onTap: () {
                onClose();
                onHighlightsTap();
              },
            ),
            _MobileMenuItem(
              label: "Community",
              onTap: () {
                onClose();
                onCommunityTap();
              },
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, color: SpindleTheme.border),
            ),
            _MobileMenuItem(
              label: "← Back to SuperEditor.dev",
              muted: true,
              onTap: () {
                onClose();
                onBackToSuperEditor();
              },
            ),
            const SizedBox(height: 14),
            _HeaderPrimaryCta(
              label: "EXPLORE SPINDLE",
              fullWidth: true,
              onTap: () {
                onClose();
                onFeaturesTap();
              },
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: _isHovered ? SpindleTheme.surfaceTint : Colors.transparent,
            borderRadius: BorderRadius.circular(SpindleTheme.buttonRadius),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontFamily: SpindleTheme.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _isHovered ? SpindleTheme.accent : SpindleTheme.inkPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderPrimaryCta extends StatefulWidget {
  const _HeaderPrimaryCta({
    required this.label,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_HeaderPrimaryCta> createState() => _HeaderPrimaryCtaState();
}

class _HeaderPrimaryCtaState extends State<_HeaderPrimaryCta> {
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
          duration: const Duration(milliseconds: 140),
          width: widget.fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: _isHovered ? SpindleTheme.accentHover : SpindleTheme.accent,
            borderRadius: BorderRadius.circular(SpindleTheme.buttonRadius),
          ),
          alignment: widget.fullWidth ? Alignment.center : null,
          child: Text(
            widget.label,
            style: const TextStyle(
              fontFamily: SpindleTheme.fontFamily,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: Colors.white,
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
    this.muted = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: SpindleTheme.fontFamily,
              fontSize: 16,
              fontWeight: muted ? FontWeight.w500 : FontWeight.w700,
              color: muted ? SpindleTheme.inkMuted : SpindleTheme.inkPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
