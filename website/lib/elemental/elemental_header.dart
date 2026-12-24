import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/elemental/elemental_logo.dart";

/// Sticky top navigation bar and compact mobile drawer for Elemental.
@client
class ElementalHeader extends StatefulComponent {
  const ElementalHeader({super.key});

  @override
  State<ElementalHeader> createState() => _ElementalHeaderState();
}

class _ElementalHeaderState extends State<ElementalHeader> {
  var _menuOpen = false;

  void _toggleMenu() {
    setState(() {
      _menuOpen = !_menuOpen;
    });
  }

  void _closeMenu() {
    if (_menuOpen) {
      setState(() {
        _menuOpen = false;
      });
    }
  }

  @override
  Component build(BuildContext context) {
    return div(classes: "eg-header-wrap", [
      header(classes: _menuOpen ? "eg-header is-open" : "eg-header", [
        div(classes: "eg-header-inner", [
          a(
            href: "#top",
            classes: "eg-logo-link",
            events: {"click": (_) => _closeMenu()},
            const [
              ElementalWordmark(markSize: 25, fontSize: 19),
            ],
          ),
          const nav(classes: "eg-nav", attributes: {"aria-label": "Main navigation"}, [
            a(href: "#features", classes: "eg-nav-link", [Component.text("Features")]),
            a(href: "#why-elemental", classes: "eg-nav-link", [Component.text("Why Elemental")]),
            a(href: "#super-editor", classes: "eg-nav-link", [Component.text("Community")]),
            a(href: "#features", classes: "eg-header-cta", [Component.text("Explore Elemental")]),
          ]),
          button(
            type: ButtonType.button,
            classes: _menuOpen ? "eg-menu-btn is-open" : "eg-menu-btn",
            attributes: {
              "aria-label": _menuOpen ? "Close menu" : "Open menu",
              "aria-expanded": "$_menuOpen",
            },
            onClick: _toggleMenu,
            [
              RawText(
                _menuOpen
                    ? '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" aria-hidden="true"><path d="M18 6L6 18M6 6l12 12"/></svg>'
                    : '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" aria-hidden="true"><path d="M4 7h16M4 12h16M4 17h16"/></svg>',
              ),
            ],
          ),
        ]),
      ]),
      div(
        classes: _menuOpen ? "eg-mobile-backdrop open" : "eg-mobile-backdrop",
        events: {"click": (_) => _closeMenu()},
        const [],
      ),
      div(
        classes: _menuOpen ? "eg-mobile-menu open" : "eg-mobile-menu",
        attributes: {"aria-hidden": "${!_menuOpen}"},
        [
          nav(classes: "eg-mobile-menu-inner", attributes: const {"aria-label": "Mobile navigation"}, [
            a(
              href: "#features",
              classes: "eg-mobile-nav-link",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Features")],
            ),
            a(
              href: "#why-elemental",
              classes: "eg-mobile-nav-link",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Why Elemental")],
            ),
            a(
              href: "#super-editor",
              classes: "eg-mobile-nav-link",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Community")],
            ),
            const div(classes: "eg-mobile-divider", []),
            a(
              href: "/",
              classes: "eg-mobile-nav-link is-muted",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("← Back to SuperEditor.dev")],
            ),
            a(
              href: "#features",
              classes: "eg-header-cta eg-header-cta-full",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Explore Elemental")],
            ),
          ]),
        ],
      ),
    ]);
  }
}
