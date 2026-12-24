import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/super_messenger/super_messenger_logo.dart";

/// Sticky top navigation bar and compact mobile drawer for the Super Messenger showcase page.
@client
class SuperMessengerHeader extends StatefulComponent {
  const SuperMessengerHeader({super.key});

  @override
  State<SuperMessengerHeader> createState() => _SuperMessengerHeaderState();
}

class _SuperMessengerHeaderState extends State<SuperMessengerHeader> {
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
    return div(classes: "sm-header-wrap", [
      header(classes: _menuOpen ? "sm-header is-open" : "sm-header", [
        div(classes: "sm-header-inner", [
          a(
            href: "#top",
            classes: "sm-logo-link",
            events: {"click": (_) => _closeMenu()},
            const [
              SuperMessengerWordmark(
                markSize: 28,
                fontSize: 18,
                gradientId: "sm-header-logo",
              ),
            ],
          ),
          const nav(classes: "sm-nav", attributes: {"aria-label": "Main navigation"}, [
            a(href: "#features", classes: "sm-nav-link", [Component.text("Features")]),
            a(href: "#why-super-messenger", classes: "sm-nav-link", [Component.text("Highlights")]),
            a(href: "#super-editor", classes: "sm-nav-link", [Component.text("Community")]),
            a(href: "#features", classes: "sm-header-cta", [Component.text("Explore features")]),
          ]),
          button(
            type: ButtonType.button,
            classes: _menuOpen ? "sm-menu-btn is-open" : "sm-menu-btn",
            attributes: {
              "aria-label": _menuOpen ? "Close menu" : "Open menu",
              "aria-expanded": "$_menuOpen",
            },
            onClick: _toggleMenu,
            [
              RawText(
                _menuOpen
                    ? '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" aria-hidden="true"><path d="M18 6L6 18M6 6l12 12"/></svg>'
                    : '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" aria-hidden="true"><path d="M4 7h16M4 12h16M4 17h16"/></svg>',
              ),
            ],
          ),
        ]),
      ]),
      div(
        classes: _menuOpen ? "sm-mobile-backdrop open" : "sm-mobile-backdrop",
        events: {"click": (_) => _closeMenu()},
        const [],
      ),
      div(
        classes: _menuOpen ? "sm-mobile-menu open" : "sm-mobile-menu",
        attributes: {"aria-hidden": "${!_menuOpen}"},
        [
          nav(classes: "sm-mobile-menu-inner", attributes: const {"aria-label": "Mobile navigation"}, [
            a(
              href: "#features",
              classes: "sm-mobile-nav-link",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Features")],
            ),
            a(
              href: "#why-super-messenger",
              classes: "sm-mobile-nav-link",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Why Super Messenger")],
            ),
            a(
              href: "#super-editor",
              classes: "sm-mobile-nav-link",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Community")],
            ),
            const div(classes: "sm-mobile-divider", []),
            a(
              href: "/",
              classes: "sm-mobile-nav-link is-muted",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("← Back to SuperEditor.dev")],
            ),
            a(
              href: "#features",
              classes: "sm-header-cta sm-header-cta-full",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Explore features")],
            ),
          ]),
        ],
      ),
    ]);
  }
}
