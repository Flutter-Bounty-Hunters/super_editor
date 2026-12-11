import "package:material_ui/material_ui.dart";
import "package:url_launcher/url_launcher.dart";
import "package:website/elephant/elephant_logo.dart";
import "package:website/elephant/elephant_theme.dart";

/// Minimalist light-mode navigation bar inspired by classic editorial note-app websites.
class ElephantHeader extends StatelessWidget {
  const ElephantHeader({
    super.key,
    required this.isCompact,
    required this.isMenuOpen,
    required this.isScrolled,
    required this.onToggleMenu,
    required this.onLogoTap,
    required this.onFeaturesTap,
    required this.onUnderTheHoodTap,
    required this.onWhySuperEditorTap,
  });

  final bool isCompact;
  final bool isMenuOpen;
  final bool isScrolled;
  final VoidCallback onToggleMenu;
  final VoidCallback onLogoTap;
  final VoidCallback onFeaturesTap;
  final VoidCallback onUnderTheHoodTap;
  final VoidCallback onWhySuperEditorTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = ElephantTheme.isMobile(context);
    final horizontalPadding = ElephantTheme.horizontalPadding(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: ElephantTheme.canvas.withValues(alpha: isScrolled ? 0.96 : 1.0),
        border: Border(
          bottom: BorderSide(
            color: isScrolled || isMenuOpen ? ElephantTheme.divider : Colors.transparent,
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ElephantTheme.maxPageWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: isMobile ? 10 : 16,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onLogoTap,
                    child: ElephantWordmark(
                      markSize: isMobile ? 28 : 32,
                      fontSize: isMobile ? 19 : 21,
                    ),
                  ),
                ),
                if (isCompact)
                  IconButton(
                    icon: Icon(
                      isMenuOpen ? Icons.close_rounded : Icons.menu_rounded,
                      color: ElephantTheme.headingInk,
                    ),
                    tooltip: isMenuOpen ? "Close menu" : "Open menu",
                    onPressed: onToggleMenu,
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _NavLink(label: "Features", onTap: onFeaturesTap),
                      const SizedBox(width: 2),
                      _NavLink(label: "Under the Hood", onTap: onUnderTheHoodTap),
                      const SizedBox(width: 2),
                      _NavLink(label: "Why Super Editor", onTap: onWhySuperEditorTap),
                      const SizedBox(width: 2),
                      _NavLink(
                        label: "GitHub",
                        onTap: () => launchUrl(
                          Uri.parse("https://github.com/superlistapp/super_editor"),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const _TrySuperEditorButton(),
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

/// Mobile dropdown navigation drawer for compact screens.
class ElephantMobileMenu extends StatelessWidget {
  const ElephantMobileMenu({
    super.key,
    required this.onSuperEditorTap,
    required this.onFeaturesTap,
    required this.onUnderTheHoodTap,
    required this.onWhySuperEditorTap,
  });

  final VoidCallback onSuperEditorTap;
  final VoidCallback onFeaturesTap;
  final VoidCallback onUnderTheHoodTap;
  final VoidCallback onWhySuperEditorTap;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = ElephantTheme.horizontalPadding(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: ElephantTheme.canvas,
        border: Border(
          bottom: BorderSide(color: ElephantTheme.divider),
        ),
        boxShadow: ElephantTheme.videoCardShadow,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(horizontalPadding, 10, horizontalPadding, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _MobileNavRow(label: "Features", onTap: onFeaturesTap),
            _MobileNavRow(label: "Under the Hood", onTap: onUnderTheHoodTap),
            _MobileNavRow(label: "Why Super Editor", onTap: onWhySuperEditorTap),
            _MobileNavRow(
              label: "GitHub",
              onTap: () => launchUrl(
                Uri.parse("https://github.com/superlistapp/super_editor"),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(color: ElephantTheme.divider, height: 1),
            ),
            _MobileNavRow(
              label: "← Back to SuperEditor.dev",
              onTap: onSuperEditorTap,
              isSecondary: true,
            ),
            const SizedBox(height: 14),
            const _TrySuperEditorButton(fullWidth: true),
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
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          child: Text(
            widget.label,
            style: TextStyle(
              fontFamily: "Aeonik",
              fontSize: 15,
              fontWeight: FontWeight.w400,
              color: _isHovered ? ElephantTheme.accent : ElephantTheme.bodyInk,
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
    this.isSecondary = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isSecondary;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 13),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: "Aeonik",
            fontSize: isSecondary ? 15 : 16,
            fontWeight: FontWeight.w400,
            color: isSecondary ? ElephantTheme.secondaryInk : ElephantTheme.headingInk,
          ),
        ),
      ),
    );
  }
}

class _TrySuperEditorButton extends StatefulWidget {
  const _TrySuperEditorButton({this.fullWidth = false});

  final bool fullWidth;

  @override
  State<_TrySuperEditorButton> createState() => _TrySuperEditorButtonState();
}

class _TrySuperEditorButtonState extends State<_TrySuperEditorButton> {
  var _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: () => launchUrl(
          Uri.parse("https://pub.dev/packages/super_editor"),
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: widget.fullWidth ? double.infinity : null,
          padding: EdgeInsets.symmetric(
            horizontal: 20,
            vertical: widget.fullWidth ? 13 : 10,
          ),
          decoration: BoxDecoration(
            color: _isHovered ? ElephantTheme.accentDark : ElephantTheme.accent,
            borderRadius: BorderRadius.circular(24),
          ),
          alignment: Alignment.center,
          child: const Text(
            "Try Super Editor",
            style: TextStyle(
              fontFamily: "Aeonik",
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
