import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";
import "package:website/amber/amber_logo.dart";
import "package:website/amber/amber_theme.dart";

/// Minimal dark sticky navigation bar modeled after obsidian.md's top header.
class AmberHeader extends StatelessWidget {
  const AmberHeader({
    super.key,
    required this.isCompact,
    required this.isMenuOpen,
    required this.isScrolled,
    required this.onToggleMenu,
    required this.onLogoTap,
    required this.onFeaturesTap,
    required this.onHighlightsTap,
    required this.onSuperEditorTap,
  });

  final bool isCompact;
  final bool isMenuOpen;
  final bool isScrolled;
  final VoidCallback onToggleMenu;
  final VoidCallback onLogoTap;
  final VoidCallback onFeaturesTap;
  final VoidCallback onHighlightsTap;
  final VoidCallback onSuperEditorTap;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = AmberTheme.horizontalPadding(context);
    final isMobile = AmberTheme.isMobile(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: isScrolled || isMenuOpen ? AmberTheme.canvas : AmberTheme.canvas.withValues(alpha: 0.94),
        border: Border(
          bottom: BorderSide(
            color: isScrolled || isMenuOpen ? AmberTheme.hairlineBorder : Colors.transparent,
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AmberTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: isMobile ? 12 : 14,
            ),
            child: Row(
              children: [
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: onLogoTap,
                    child: AmberWordmark(
                      markSize: isMobile ? 28 : 30,
                      fontSize: isMobile ? 19 : 20,
                      textColor: AmberTheme.brightInk,
                    ),
                  ),
                ),
                if (!isCompact) ...[
                  const SizedBox(width: 28),
                  _HeaderNavLink(label: "Features", onTap: onFeaturesTap),
                  const SizedBox(width: 4),
                  _HeaderNavLink(label: "Why Amber", onTap: onHighlightsTap),
                  const SizedBox(width: 4),
                  _HeaderNavLink(label: "Community", onTap: onSuperEditorTap),
                  const Spacer(),
                  _HeaderNavLink(
                    label: "GitHub",
                    onTap: () => launchUrl(Uri.parse("https://github.com/superlistapp/super_editor")),
                  ),
                  const SizedBox(width: 14),
                  _HeaderCtaButton(
                    label: "Explore Amber",
                    onTap: onFeaturesTap,
                  ),
                ] else ...[
                  const Spacer(),
                  IconButton(
                    onPressed: onToggleMenu,
                    tooltip: isMenuOpen ? "Close menu" : "Open menu",
                    icon: Icon(
                      isMenuOpen ? Icons.close_rounded : Icons.menu_rounded,
                      color: AmberTheme.faintInk,
                      size: 24,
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

/// Dark slide-down mobile navigation drawer matching obsidian.md's mobile overlay.
class AmberMobileMenu extends StatelessWidget {
  const AmberMobileMenu({
    super.key,
    required this.onBackToHomeTap,
    required this.onFeaturesTap,
    required this.onHighlightsTap,
    required this.onSuperEditorTap,
  });

  final VoidCallback onBackToHomeTap;
  final VoidCallback onFeaturesTap;
  final VoidCallback onHighlightsTap;
  final VoidCallback onSuperEditorTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AmberTheme.canvas,
        border: Border(
          bottom: BorderSide(color: AmberTheme.hairlineBorder),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x88000000),
            blurRadius: 32,
            offset: Offset(0, 16),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MobileMenuTile(label: "Features", onTap: onFeaturesTap),
          _MobileMenuTile(label: "Why Amber", onTap: onHighlightsTap),
          _MobileMenuTile(label: "Community", onTap: onSuperEditorTap),
          _MobileMenuTile(
            label: "GitHub",
            onTap: () => launchUrl(Uri.parse("https://github.com/superlistapp/super_editor")),
          ),
          const Divider(height: 24, color: AmberTheme.hairlineBorder),
          _MobileMenuTile(
            label: "← Back to SuperEditor.dev",
            color: AmberTheme.faintInk,
            onTap: onBackToHomeTap,
          ),
          const SizedBox(height: 14),
          _HeaderCtaButton(
            label: "Explore Amber",
            fullWidth: true,
            onTap: onFeaturesTap,
          ),
        ],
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
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: _hovered ? const Color(0x0DFFFFFF) : Colors.transparent,
            borderRadius: BorderRadius.circular(AmberTheme.radiusButton),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontFamily: AmberTheme.fontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: _hovered ? AmberTheme.brightInk : AmberTheme.mutedInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderCtaButton extends StatefulWidget {
  const _HeaderCtaButton({
    required this.label,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_HeaderCtaButton> createState() => _HeaderCtaButtonState();
}

class _HeaderCtaButtonState extends State<_HeaderCtaButton> {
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
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: widget.fullWidth ? 13 : 9,
          ),
          decoration: BoxDecoration(
            color: _hovered ? AmberTheme.accentButtonHover : AmberTheme.accentButton,
            borderRadius: BorderRadius.circular(AmberTheme.radiusButton),
          ),
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AmberTheme.fontFamily,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: AmberTheme.brightInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileMenuTile extends StatelessWidget {
  const _MobileMenuTile({
    required this.label,
    required this.onTap,
    this.color = AmberTheme.bodyInk,
  });

  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AmberTheme.radiusButton),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AmberTheme.fontFamily,
            fontSize: 16.5,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ),
    );
  }
}
