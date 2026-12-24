import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/byline/byline_logo.dart";

/// Sticky editorial masthead header and mobile slide-down menu for Byline.
///
/// Mirrors Medium's `#F7F4ED` warm newsprint bar with a crisp `1px` ink bottom rule,
/// monochrome links, and a solid `#191919` pill CTA.
@client
class BylineHeader extends StatefulComponent {
  const BylineHeader({super.key});

  @override
  State<BylineHeader> createState() => _BylineHeaderState();
}

class _BylineHeaderState extends State<BylineHeader> {
  static const _menuIconSvg =
      '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M4 7h16M4 12h16M4 17h16"/></svg>';

  static const _closeIconSvg =
      '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><path d="M18 6L6 18M6 6l12 12"/></svg>';

  static const _arrowForwardSvg =
      '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12h14M13 6l6 6-6 6"/></svg>';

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
    return div(classes: "by-header-wrap", [
      header(classes: "by-header", [
        div(classes: "by-header-inner", [
          a(
            href: "#top",
            classes: "by-header-brand",
            events: {"click": (_) => _closeMenu()},
            const [
              BylineWordmark(iconSize: 30, classes: "by-header-wordmark"),
            ],
          ),
          const nav(
            classes: "by-nav",
            attributes: {"aria-label": "Byline navigation"},
            [
              a(href: "#features", classes: "by-nav-link", [Component.text("Features")]),
              a(href: "#publishing", classes: "by-nav-link", [Component.text("Publishing")]),
              a(href: "#why-byline", classes: "by-nav-link", [Component.text("Why Byline")]),
              a(href: "#features", classes: "by-header-cta", [Component.text("Explore features")]),
            ],
          ),
          button(
            type: ButtonType.button,
            classes: _menuOpen ? "by-menu-toggle open" : "by-menu-toggle",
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
        classes: _menuOpen ? "by-mobile-scrim open" : "by-mobile-scrim",
        events: {"click": (_) => _closeMenu()},
        const [],
      ),
      nav(
        classes: _menuOpen ? "by-mobile-menu open" : "by-mobile-menu",
        attributes: {
          "aria-label": "Mobile navigation",
          "aria-hidden": "${!_menuOpen}",
        },
        [
          div(classes: "by-mobile-menu-inner", [
            _buildMobileMenuItem(href: "#features", label: "Features"),
            const div(classes: "by-mobile-menu-divider", []),
            _buildMobileMenuItem(href: "#publishing", label: "Publishing"),
            const div(classes: "by-mobile-menu-divider", []),
            _buildMobileMenuItem(href: "#why-byline", label: "Why Byline"),
            const div(classes: "by-mobile-menu-divider", []),
            _buildMobileMenuItem(href: "#super-editor", label: "Built with Super Editor"),
            a(
              href: "#features",
              classes: "by-header-cta by-mobile-menu-cta",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Explore features")],
            ),
            div(classes: "by-mobile-menu-back-wrap", [
              a(
                href: "/",
                classes: "by-mobile-menu-back",
                events: {"click": (_) => _closeMenu()},
                const [Component.text("← Back to SuperEditor.dev")],
              ),
            ]),
          ]),
        ],
      ),
    ]);
  }

  Component _buildMobileMenuItem({
    required String href,
    required String label,
  }) {
    return a(
      href: href,
      classes: "by-mobile-menu-item",
      events: {"click": (_) => _closeMenu()},
      [
        span(classes: "by-mobile-menu-label", [Component.text(label)]),
        const span(classes: "by-mobile-menu-arrow", [RawText(_arrowForwardSvg)]),
      ],
    );
  }
}
