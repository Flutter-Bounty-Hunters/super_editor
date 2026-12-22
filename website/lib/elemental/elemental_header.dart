import "package:material_ui/material_ui.dart";
import "package:website/elemental/elemental_logo.dart";
import "package:website/elemental/elemental_theme.dart";

/// Sticky top navigation bar mirroring `antigravity.google`'s crisp pure-white
/// header with obsidian full-pill primary action and 100% Elemental-focused nav.
class ElementalHeader extends StatelessWidget {
  const ElementalHeader({
    super.key,
    required this.isCompact,
    required this.isMenuOpen,
    required this.isScrolled,
    required this.onToggleMenu,
    required this.onLogoTap,
    required this.onFeaturesTap,
    required this.onHighlightsTap,
    required this.onCommunityTap,
  });

  final bool isCompact;
  final bool isMenuOpen;
  final bool isScrolled;
  final VoidCallback onToggleMenu;
  final VoidCallback onLogoTap;
  final VoidCallback onFeaturesTap;
  final VoidCallback onHighlightsTap;
  final VoidCallback onCommunityTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = ElementalTheme.isMobile(context);
    final hPad = ElementalTheme.horizontalPadding(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: ElementalTheme.canvas.withValues(alpha: 0.96),
        border: Border(
          bottom: BorderSide(
            color: isScrolled || isMenuOpen ? ElementalTheme.hairlineBorder : Colors.transparent,
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ElementalTheme.maxContentWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: hPad,
              vertical: isMobile ? 12 : 14,
            ),
            child: Row(
              children: [
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onLogoTap,
                    child: ElementalWordmark(
                      markSize: isMobile ? 22 : 25,
                      fontSize: isMobile ? 17.5 : 19,
                    ),
                  ),
                ),
                const Spacer(),
                if (!isCompact) ...[
                  _HeaderNavLink(label: "Features", onTap: onFeaturesTap),
                  const SizedBox(width: 8),
                  _HeaderNavLink(label: "Why Elemental", onTap: onHighlightsTap),
                  const SizedBox(width: 8),
                  _HeaderNavLink(label: "Community", onTap: onCommunityTap),
                  const SizedBox(width: 20),
                  _HeaderPrimaryButton(
                    label: "Explore Elemental",
                    onTap: onFeaturesTap,
                  ),
                ] else
                  Tooltip(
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
                            color: isMenuOpen ? ElementalTheme.primaryButton : ElementalTheme.surfaceContainerHigh,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isMenuOpen ? Icons.close_rounded : Icons.menu_rounded,
                            size: 20,
                            color: isMenuOpen ? Colors.white : ElementalTheme.primaryInk,
                          ),
                        ),
                      ),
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

/// Compact slide-down mobile navigation sheet shown over a dimmed scrim.
class ElementalMobileMenu extends StatelessWidget {
  const ElementalMobileMenu({
    super.key,
    required this.onBackToHomeTap,
    required this.onFeaturesTap,
    required this.onHighlightsTap,
    required this.onCommunityTap,
  });

  final VoidCallback onBackToHomeTap;
  final VoidCallback onFeaturesTap;
  final VoidCallback onHighlightsTap;
  final VoidCallback onCommunityTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ElementalTheme.canvas,
        border: const Border(
          bottom: BorderSide(color: ElementalTheme.hairlineBorder),
        ),
        boxShadow: [
          BoxShadow(
            color: ElementalTheme.primaryInk.withValues(alpha: 0.10),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _MobileMenuRow(label: "Features", onTap: onFeaturesTap),
          _MobileMenuRow(label: "Why Elemental", onTap: onHighlightsTap),
          _MobileMenuRow(label: "Community", onTap: onCommunityTap),
          const Divider(height: 20, color: ElementalTheme.hairlineBorder),
          _MobileMenuRow(
            label: "← Back to SuperEditor.dev",
            onTap: onBackToHomeTap,
            isMuted: true,
          ),
          const SizedBox(height: 12),
          _HeaderPrimaryButton(
            label: "Explore Elemental",
            onTap: onFeaturesTap,
            expand: true,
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
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: _hovered ? ElementalTheme.surfaceHover : Colors.transparent,
            borderRadius: BorderRadius.circular(ElementalTheme.pillRadius),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontFamily: ElementalTheme.fontFamily,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: _hovered ? ElementalTheme.primaryInk : ElementalTheme.secondaryInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderPrimaryButton extends StatefulWidget {
  const _HeaderPrimaryButton({
    required this.label,
    required this.onTap,
    this.expand = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool expand;

  @override
  State<_HeaderPrimaryButton> createState() => _HeaderPrimaryButtonState();
}

class _HeaderPrimaryButtonState extends State<_HeaderPrimaryButton> {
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
          width: widget.expand ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          decoration: BoxDecoration(
            color: _hovered ? ElementalTheme.primaryButtonHover : ElementalTheme.primaryButton,
            borderRadius: BorderRadius.circular(ElementalTheme.pillRadius),
          ),
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: ElementalTheme.fontFamily,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: Colors.white,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileMenuRow extends StatelessWidget {
  const _MobileMenuRow({
    required this.label,
    required this.onTap,
    this.isMuted = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: ElementalTheme.fontFamily,
            fontSize: 16,
            fontWeight: isMuted ? FontWeight.w500 : FontWeight.w600,
            color: isMuted ? ElementalTheme.mutedInk : ElementalTheme.primaryInk,
          ),
        ),
      ),
    );
  }
}
