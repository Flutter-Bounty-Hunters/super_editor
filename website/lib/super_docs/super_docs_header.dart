import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/super_docs/super_docs_logo.dart";

/// Sticky Material Design 3 top navigation bar and mobile slide-down menu
/// for the Super Docs showcase page.
@client
class SuperDocsHeader extends StatefulComponent {
  const SuperDocsHeader({super.key});

  @override
  State<SuperDocsHeader> createState() => _SuperDocsHeaderState();
}

class _SuperDocsHeaderState extends State<SuperDocsHeader> {
  static const _menuIconSvg =
      '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M4 7h16M4 12h16M4 17h16"/></svg>';

  static const _closeIconSvg =
      '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M18 6L6 18M6 6l12 12"/></svg>';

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
    return div(classes: "sd-header-wrap", [
      header(classes: _menuOpen ? "sd-header menu-open" : "sd-header", [
        div(classes: "sd-header-inner", [
          a(
            href: "#top",
            classes: "sd-header-brand",
            events: {"click": (_) => _closeMenu()},
            const [
              SuperDocsWordmark(markSize: 30, classes: "sd-header-wordmark"),
            ],
          ),
          const nav(
            classes: "sd-nav",
            attributes: {"aria-label": "Super Docs navigation"},
            [
              a(href: "#features", classes: "sd-nav-link", [Component.text("Features")]),
              a(href: "#why-super-docs", classes: "sd-nav-link", [Component.text("Why Super Docs")]),
              a(href: "#super-editor", classes: "sd-nav-link", [Component.text("Community")]),
              a(href: "#features", classes: "sd-header-cta", [Component.text("Explore Super Docs")]),
            ],
          ),
          button(
            type: ButtonType.button,
            classes: "sd-menu-toggle",
            attributes: {
              "aria-label": _menuOpen ? "Close menu" : "Open menu",
              "aria-expanded": "$_menuOpen",
            },
            onClick: _toggleMenu,
            [
              RawText(_menuOpen ? _closeIconSvg : _menuIconSvg),
            ],
          ),
        ]),
      ]),
      div(
        classes: _menuOpen ? "sd-mobile-scrim open" : "sd-mobile-scrim",
        events: {"click": (_) => _closeMenu()},
        const [],
      ),
      nav(
        classes: _menuOpen ? "sd-mobile-menu open" : "sd-mobile-menu",
        attributes: {
          "aria-label": "Mobile navigation",
          "aria-hidden": "${!_menuOpen}",
        },
        [
          div(classes: "sd-mobile-menu-inner", [
            a(
              href: "#features",
              classes: "sd-mobile-menu-item",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Features")],
            ),
            a(
              href: "#why-super-docs",
              classes: "sd-mobile-menu-item",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Why Super Docs")],
            ),
            a(
              href: "#super-editor",
              classes: "sd-mobile-menu-item",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Community")],
            ),
            const div(classes: "sd-mobile-menu-divider", []),
            a(
              href: "/",
              classes: "sd-mobile-menu-item sd-mobile-menu-item--muted",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("← Back to SuperEditor.dev")],
            ),
            a(
              href: "#features",
              classes: "sd-header-cta sd-mobile-menu-cta",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Explore Super Docs")],
            ),
          ]),
        ],
      ),
    ]);
  }
}
