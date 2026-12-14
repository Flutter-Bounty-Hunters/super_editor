import "package:material_ui/material_ui.dart";
import "package:website/super_docs/super_docs_logo.dart";
import "package:website/super_docs/super_docs_theme.dart";

/// Sticky Material Design 3 top navigation bar for Super Docs.
///
/// Intentionally 100% Super Docs-focused (zero Super Editor upsell badges or
/// developer CTAs in the header) so the showcase reads like an authentic
/// flagship collaborative document product.
class SuperDocsHeader extends StatelessWidget {
  const SuperDocsHeader({
    super.key,
    required this.isCompact,
    required this.isMenuOpen,
    required this.isScrolled,
    required this.onToggleMenu,
    required this.onLogoTap,
    required this.onFeaturesTap,
    required this.onWhySuperDocsTap,
    required this.onCommunityTap,
  });

  final bool isCompact;
  final bool isMenuOpen;
  final bool isScrolled;
  final VoidCallback onToggleMenu;
  final VoidCallback onLogoTap;
  final VoidCallback onFeaturesTap;
  final VoidCallback onWhySuperDocsTap;
  final VoidCallback onCommunityTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = SuperDocsTheme.isMobile(context);
    final hPad = SuperDocsTheme.horizontalPadding(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: SuperDocsTheme.canvas,
        border: Border(
          bottom: BorderSide(
            color: isScrolled || isMenuOpen ? SuperDocsTheme.hairline : Colors.transparent,
          ),
        ),
        boxShadow: isScrolled && !isMenuOpen
            ? [
                BoxShadow(
                  color: const Color(0xFF0B2545).withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ]
            : const [],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: hPad,
              vertical: isMobile ? 10 : 14,
            ),
            child: Row(
              children: [
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onLogoTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: SuperDocsWordmark(
                        markSize: isMobile ? 26 : 30,
                        fontSize: isMobile ? 18 : 20,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                if (!isCompact) ...[
                  _HeaderNavLink(
                    label: "Features",
                    onTap: onFeaturesTap,
                  ),
                  const SizedBox(width: 4),
                  _HeaderNavLink(
                    label: "Why Super Docs",
                    onTap: onWhySuperDocsTap,
                  ),
                  const SizedBox(width: 4),
                  _HeaderNavLink(
                    label: "Community",
                    onTap: onCommunityTap,
                  ),
                  const SizedBox(width: 14),
                  _HeaderPrimaryCta(
                    label: "Explore Super Docs",
                    onTap: onFeaturesTap,
                  ),
                ] else
                  Semantics(
                    button: true,
                    label: isMenuOpen ? "Close menu" : "Open menu",
                    child: IconButton(
                      tooltip: isMenuOpen ? "Close menu" : "Open menu",
                      onPressed: onToggleMenu,
                      icon: Icon(
                        isMenuOpen ? Icons.close_rounded : Icons.menu_rounded,
                        color: SuperDocsTheme.inkStrong,
                        size: 24,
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

/// Slide-down mobile navigation menu rendered above a tap-to-dismiss scrim.
class SuperDocsMobileMenu extends StatelessWidget {
  const SuperDocsMobileMenu({
    super.key,
    required this.onFeaturesTap,
    required this.onWhySuperDocsTap,
    required this.onCommunityTap,
    required this.onBackToHomeTap,
  });

  final VoidCallback onFeaturesTap;
  final VoidCallback onWhySuperDocsTap;
  final VoidCallback onCommunityTap;
  final VoidCallback onBackToHomeTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SuperDocsTheme.canvas,
      elevation: 10,
      shadowColor: const Color(0xFF0B2545).withValues(alpha: 0.14),
      child: Container(
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: SuperDocsTheme.hairline),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _MobileMenuItem(
              label: "Features",
              onTap: onFeaturesTap,
            ),
            _MobileMenuItem(
              label: "Why Super Docs",
              onTap: onWhySuperDocsTap,
            ),
            _MobileMenuItem(
              label: "Community",
              onTap: onCommunityTap,
            ),
            const Divider(
              height: 22,
              thickness: 1,
              color: SuperDocsTheme.hairline,
            ),
            _MobileMenuItem(
              label: "← Back to SuperEditor.dev",
              color: SuperDocsTheme.inkMuted,
              onTap: onBackToHomeTap,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: _HeaderPrimaryCta(
                label: "Explore Super Docs",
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: _hovered ? SuperDocsTheme.surfaceBlueTint : Colors.transparent,
            borderRadius: BorderRadius.circular(SuperDocsTheme.pillRadius),
          ),
          child: Text(
            widget.label,
            style: SuperDocsTheme.sansStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: _hovered ? SuperDocsTheme.inkStrong : SuperDocsTheme.ink,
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          decoration: BoxDecoration(
            color: _hovered ? SuperDocsTheme.accentHover : SuperDocsTheme.accent,
            borderRadius: BorderRadius.circular(SuperDocsTheme.pillRadius),
          ),
          child: Text(
            widget.label,
            style: SuperDocsTheme.sansStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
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
    this.color = SuperDocsTheme.inkStrong,
  });

  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
        child: Text(
          label,
          style: SuperDocsTheme.sansStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ),
    );
  }
}
