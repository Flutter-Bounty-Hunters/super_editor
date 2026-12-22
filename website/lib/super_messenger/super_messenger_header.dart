import "package:material_ui/material_ui.dart";
import "package:website/super_messenger/super_messenger_logo.dart";
import "package:website/super_messenger/super_messenger_theme.dart";

/// Sticky top navigation bar for the Super Messenger showcase page.
///
/// Stays 100% focused on the Super Messenger product experience, with zero
/// framework branding in the header bar.
class SuperMessengerHeader extends StatelessWidget {
  const SuperMessengerHeader({
    super.key,
    required this.isCompact,
    required this.isMenuOpen,
    required this.isScrolled,
    required this.onToggleMenu,
    required this.onLogoTap,
    required this.onFeaturesTap,
    required this.onWhySuperMessengerTap,
    required this.onCommunityTap,
  });

  final bool isCompact;
  final bool isMenuOpen;
  final bool isScrolled;
  final VoidCallback onToggleMenu;
  final VoidCallback onLogoTap;
  final VoidCallback onFeaturesTap;
  final VoidCallback onWhySuperMessengerTap;
  final VoidCallback onCommunityTap;

  @override
  Widget build(BuildContext context) {
    final hPad = SuperMessengerTheme.horizontalPadding(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: isScrolled ? SuperMessengerTheme.canvas.withValues(alpha: 0.96) : SuperMessengerTheme.canvas,
        border: Border(
          bottom: BorderSide(
            color: isScrolled ? SuperMessengerTheme.hairline : Colors.transparent,
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: SuperMessengerTheme.contentMaxWidth),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onLogoTap,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: SuperMessengerWordmark(
                              markSize: isCompact ? 26 : 28,
                              fontSize: isCompact ? 17 : 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (isCompact)
                    _MobileMenuButton(
                      isOpen: isMenuOpen,
                      onTap: onToggleMenu,
                    )
                  else
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _HeaderNavLink(
                                label: "Features",
                                onTap: onFeaturesTap,
                              ),
                              const SizedBox(width: 6),
                              _HeaderNavLink(
                                label: "Highlights",
                                onTap: onWhySuperMessengerTap,
                              ),
                              const SizedBox(width: 6),
                              _HeaderNavLink(
                                label: "Community",
                                onTap: onCommunityTap,
                              ),
                              const SizedBox(width: 14),
                              _HeaderPrimaryPill(
                                label: "Explore features",
                                onTap: onFeaturesTap,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Slide-down compact navigation drawer for narrow viewports.
class SuperMessengerMobileMenu extends StatelessWidget {
  const SuperMessengerMobileMenu({
    super.key,
    required this.onFeaturesTap,
    required this.onWhySuperMessengerTap,
    required this.onCommunityTap,
    required this.onBackToHomeTap,
  });

  final VoidCallback onFeaturesTap;
  final VoidCallback onWhySuperMessengerTap;
  final VoidCallback onCommunityTap;
  final VoidCallback onBackToHomeTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SuperMessengerTheme.canvas,
      elevation: 0,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: SuperMessengerTheme.canvas,
          border: Border(
            bottom: BorderSide(color: SuperMessengerTheme.hairline),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x18000000),
              blurRadius: 24,
              offset: Offset(0, 12),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _MobileNavRow(
              label: "Features",
              onTap: onFeaturesTap,
            ),
            _MobileNavRow(
              label: "Why Super Messenger",
              onTap: onWhySuperMessengerTap,
            ),
            _MobileNavRow(
              label: "Community",
              onTap: onCommunityTap,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(
                height: 1,
                color: SuperMessengerTheme.hairline,
              ),
            ),
            _MobileNavRow(
              label: "← Back to SuperEditor.dev",
              isMuted: true,
              onTap: onBackToHomeTap,
            ),
            const SizedBox(height: 14),
            _HeaderPrimaryPill(
              label: "Explore features",
              isFullWidth: true,
              onTap: onFeaturesTap,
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _hovered ? SuperMessengerTheme.surfaceBento : Colors.transparent,
            borderRadius: BorderRadius.circular(SuperMessengerTheme.pillRadius),
          ),
          child: Text(
            widget.label,
            style: SuperMessengerTheme.sansStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: _hovered ? SuperMessengerTheme.inkStrong : SuperMessengerTheme.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderPrimaryPill extends StatefulWidget {
  const _HeaderPrimaryPill({
    required this.label,
    required this.onTap,
    this.isFullWidth = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isFullWidth;

  @override
  State<_HeaderPrimaryPill> createState() => _HeaderPrimaryPillState();
}

class _HeaderPrimaryPillState extends State<_HeaderPrimaryPill> {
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
            horizontal: 18,
            vertical: widget.isFullWidth ? 13 : 9,
          ),
          decoration: BoxDecoration(
            color: _hovered ? SuperMessengerTheme.accentHover : SuperMessengerTheme.accent,
            borderRadius: BorderRadius.circular(SuperMessengerTheme.pillRadius),
          ),
          alignment: widget.isFullWidth ? Alignment.center : null,
          child: Text(
            widget.label,
            style: SuperMessengerTheme.sansStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileMenuButton extends StatelessWidget {
  const _MobileMenuButton({
    required this.isOpen,
    required this.onTap,
  });

  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: isOpen ? "Close menu" : "Open menu",
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isOpen ? SuperMessengerTheme.surfaceBento : Colors.transparent,
              borderRadius: BorderRadius.circular(SuperMessengerTheme.pillRadius),
            ),
            child: Icon(
              isOpen ? Icons.close_rounded : Icons.menu_rounded,
              size: 24,
              color: SuperMessengerTheme.inkStrong,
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
    this.isMuted = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Text(
          label,
          style: SuperMessengerTheme.sansStyle(
            fontSize: isMuted ? 14.5 : 16,
            fontWeight: isMuted ? FontWeight.w500 : FontWeight.w600,
            color: isMuted ? SuperMessengerTheme.inkMuted : SuperMessengerTheme.inkStrong,
          ),
        ),
      ),
    );
  }
}
