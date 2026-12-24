import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/amber/amber_logo.dart";

/// Minimal dark sticky navigation bar and mobile drawer modeled after obsidian.md's top header.
@client
class AmberHeader extends StatefulComponent {
  const AmberHeader({super.key});

  @override
  State<AmberHeader> createState() => _AmberHeaderState();
}

class _AmberHeaderState extends State<AmberHeader> {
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
    return div(classes: _menuOpen ? "am-header-wrap am-menu-open" : "am-header-wrap", [
      header(classes: "am-header", [
        div(classes: "am-header-inner", [
          a(
            href: "#top",
            classes: "am-brand-link",
            events: {"click": (_) => _closeMenu()},
            const [
              AmberWordmark(markSize: 30, idPrefix: "hdr", classes: "am-header-wordmark"),
            ],
          ),
          const nav(classes: "am-nav-left", attributes: {"aria-label": "Amber navigation"}, [
            a(href: "#features", classes: "am-nav-link", [Component.text("Features")]),
            a(href: "#why-amber", classes: "am-nav-link", [Component.text("Why Amber")]),
            a(href: "#super-editor", classes: "am-nav-link", [Component.text("Community")]),
          ]),
          const div(classes: "am-nav-right", [
            a(
              href: "https://github.com/superlistapp/super_editor",
              target: Target.blank,
              classes: "am-nav-link",
              attributes: {"rel": "noopener noreferrer"},
              [Component.text("GitHub")],
            ),
            a(
              href: "#features",
              classes: "am-header-cta",
              [Component.text("Explore Amber")],
            ),
          ]),
          button(
            type: ButtonType.button,
            classes: "am-menu-btn",
            attributes: {
              "aria-label": _menuOpen ? "Close menu" : "Open menu",
              "aria-expanded": "$_menuOpen",
            },
            onClick: _toggleMenu,
            [
              RawText(
                _menuOpen
                    ? '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M18 6L6 18M6 6l12 12"/></svg>'
                    : '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M4 7h16M4 12h16M4 17h16"/></svg>',
              ),
            ],
          ),
        ]),
      ]),
      div(
        classes: _menuOpen ? "am-mobile-backdrop open" : "am-mobile-backdrop",
        events: {"click": (_) => _closeMenu()},
        const [],
      ),
      div(
        classes: _menuOpen ? "am-mobile-menu open" : "am-mobile-menu",
        attributes: {"aria-hidden": "${!_menuOpen}"},
        [
          nav(classes: "am-mobile-menu-inner", attributes: const {"aria-label": "Mobile navigation"}, [
            a(
              href: "#features",
              classes: "am-mobile-nav-link",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Features")],
            ),
            a(
              href: "#why-amber",
              classes: "am-mobile-nav-link",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Why Amber")],
            ),
            a(
              href: "#super-editor",
              classes: "am-mobile-nav-link",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Community")],
            ),
            a(
              href: "https://github.com/superlistapp/super_editor",
              target: Target.blank,
              classes: "am-mobile-nav-link",
              attributes: const {"rel": "noopener noreferrer"},
              events: {"click": (_) => _closeMenu()},
              const [Component.text("GitHub")],
            ),
            const div(classes: "am-mobile-divider", []),
            a(
              href: "/",
              classes: "am-mobile-nav-link am-mobile-nav-link--faint",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("← Back to SuperEditor.dev")],
            ),
            a(
              href: "#features",
              classes: "am-header-cta am-header-cta--full",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Explore Amber")],
            ),
          ]),
        ],
      ),
    ]);
  }
}
