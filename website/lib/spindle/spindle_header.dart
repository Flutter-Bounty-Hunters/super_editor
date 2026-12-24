import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/spindle/spindle_logo.dart";

/// Sticky top navigation bar and compact mobile slide-down menu for Spindle.
@client
class SpindleHeader extends StatefulComponent {
  const SpindleHeader({super.key});

  @override
  State<SpindleHeader> createState() => _SpindleHeaderState();
}

class _SpindleHeaderState extends State<SpindleHeader> {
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
        classes: _isMenuOpen ? "sp-header sp-header-menu-open" : "sp-header",
        [
          div(classes: "sp-container sp-header-inner", [
            a(
              href: "#top",
              classes: "sp-header-logo-link",
              onClick: _closeMenu,
              const [
                SpindleLogo(iconSize: 32),
              ],
            ),
            const nav(
              classes: "sp-header-nav",
              attributes: {"aria-label": "Primary navigation"},
              [
                a(href: "#features", classes: "sp-nav-link", [Component.text("Features")]),
                a(href: "#why-spindle", classes: "sp-nav-link", [Component.text("Why Spindle")]),
                a(href: "#community", classes: "sp-nav-link", [Component.text("Community")]),
              ],
            ),
            const div(classes: "sp-header-actions", [
              a(
                href: "#features",
                classes: "sp-header-cta",
                [Component.text("EXPLORE SPINDLE")],
              ),
            ]),
            button(
              type: ButtonType.button,
              classes: _isMenuOpen ? "sp-menu-toggle sp-menu-toggle-open" : "sp-menu-toggle",
              onClick: _toggleMenu,
              attributes: {
                "aria-label": _isMenuOpen ? "Close menu" : "Open menu",
                "aria-expanded": _isMenuOpen ? "true" : "false",
              },
              [
                spindleIcon(_isMenuOpen ? "close" : "menu", size: 22),
              ],
            ),
          ]),
        ],
      ),
      if (_isMenuOpen) ...[
        div(
          classes: "sp-mobile-scrim",
          events: {"click": (_) => _closeMenu()},
          const [],
        ),
        nav(
          classes: "sp-mobile-menu",
          attributes: const {"aria-label": "Mobile navigation"},
          [
            div(classes: "sp-mobile-menu-inner", [
              a(
                href: "#features",
                classes: "sp-mobile-nav-link",
                onClick: _closeMenu,
                const [Component.text("Features")],
              ),
              a(
                href: "#why-spindle",
                classes: "sp-mobile-nav-link",
                onClick: _closeMenu,
                const [Component.text("Why Spindle")],
              ),
              a(
                href: "#community",
                classes: "sp-mobile-nav-link",
                onClick: _closeMenu,
                const [Component.text("Community")],
              ),
              const div(classes: "sp-mobile-menu-divider", []),
              a(
                href: "/",
                classes: "sp-mobile-nav-link sp-mobile-nav-link-muted",
                onClick: _closeMenu,
                const [Component.text("← Back to SuperEditor.dev")],
              ),
              a(
                href: "#features",
                classes: "sp-header-cta sp-header-cta-full",
                onClick: _closeMenu,
                const [Component.text("EXPLORE SPINDLE")],
              ),
            ]),
          ],
        ),
      ],
    ]);
  }
}
