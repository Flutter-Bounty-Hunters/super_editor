import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/feather/feather_logo.dart";

/// Sticky top navigation bar and compact mobile slide-down menu for Feather.
@client
class FeatherHeader extends StatefulComponent {
  const FeatherHeader({super.key});

  @override
  State<FeatherHeader> createState() => _FeatherHeaderState();
}

class _FeatherHeaderState extends State<FeatherHeader> {
  var _isMenuOpen = false;

  void _toggleMenu() {
    setState(() => _isMenuOpen = !_isMenuOpen);
  }

  void _closeMenu() {
    if (!_isMenuOpen) {
      return;
    }
    setState(() => _isMenuOpen = false);
  }

  @override
  Component build(BuildContext context) {
    return Component.fragment([
      header(
        classes: _isMenuOpen ? "ft-header ft-header-menu-open" : "ft-header",
        [
          div(classes: "ft-container ft-header-inner", [
            a(
              href: "#top",
              classes: "ft-header-logo-link",
              onClick: _closeMenu,
              const [
                FeatherLogo(iconSize: 30, showVersionBadge: true),
              ],
            ),
            const nav(
              classes: "ft-header-nav",
              attributes: {"aria-label": "Primary navigation"},
              [
                a(href: "#features", classes: "ft-nav-link", [Component.text("Features")]),
                a(href: "#why-feather", classes: "ft-nav-link", [Component.text("Why Feather")]),
                a(href: "#community", classes: "ft-nav-link", [Component.text("Community")]),
              ],
            ),
            const div(classes: "ft-header-actions", [
              a(
                href: "#features",
                classes: "ft-header-cta",
                [Component.text("EXPLORE FEATHER")],
              ),
            ]),
            button(
              type: ButtonType.button,
              classes: _isMenuOpen ? "ft-menu-toggle ft-menu-toggle-open" : "ft-menu-toggle",
              onClick: _toggleMenu,
              attributes: {
                "aria-label": _isMenuOpen ? "Close menu" : "Open menu",
                "aria-expanded": _isMenuOpen ? "true" : "false",
              },
              [
                featherIcon(_isMenuOpen ? "close" : "menu", size: 24),
              ],
            ),
          ]),
        ],
      ),
      if (_isMenuOpen) ...[
        div(
          classes: "ft-mobile-scrim",
          events: {"click": (_) => _closeMenu()},
          const [],
        ),
        nav(
          classes: "ft-mobile-menu",
          attributes: const {"aria-label": "Mobile navigation"},
          [
            div(classes: "ft-container ft-mobile-menu-inner", [
              a(
                href: "#features",
                classes: "ft-mobile-nav-link",
                onClick: _closeMenu,
                const [Component.text("Features")],
              ),
              a(
                href: "#why-feather",
                classes: "ft-mobile-nav-link",
                onClick: _closeMenu,
                const [Component.text("Why Feather")],
              ),
              a(
                href: "#community",
                classes: "ft-mobile-nav-link",
                onClick: _closeMenu,
                const [Component.text("Community")],
              ),
              const div(classes: "ft-mobile-menu-divider", []),
              a(
                href: "/",
                classes: "ft-mobile-nav-link ft-mobile-nav-link-accent",
                onClick: _closeMenu,
                const [Component.text("← Back to SuperEditor.dev")],
              ),
              a(
                href: "#features",
                classes: "ft-header-cta ft-header-cta-full",
                onClick: _closeMenu,
                const [Component.text("EXPLORE FEATHER")],
              ),
            ]),
          ],
        ),
      ],
    ]);
  }
}
