import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";

/// Responsive header and mobile slide-down navigation drawer for the Super Editor homepage.
@client
class HomeHeader extends StatefulComponent {
  const HomeHeader({super.key});

  @override
  State<HomeHeader> createState() => _HomeHeaderState();
}

class _HomeHeaderState extends State<HomeHeader> {
  static const _demoLinks = <({String route, String label})>[
    (route: "/elemental", label: "Elemental Demo"),
    (route: "/super-messenger", label: "Super Messenger Demo"),
    (route: "/spindle", label: "Spindle Demo"),
    (route: "/feather", label: "Feather Demo"),
    (route: "/super-docs", label: "Super Docs Demo"),
    (route: "/byline", label: "Byline Demo"),
    (route: "/amber", label: "Amber Demo"),
    (route: "/elephant", label: "Elephant Demo"),
  ];

  var _drawerOpen = false;

  void _toggleDrawer() {
    setState(() {
      _drawerOpen = !_drawerOpen;
    });
  }

  void _closeDrawer() {
    if (_drawerOpen) {
      setState(() {
        _drawerOpen = false;
      });
    }
  }

  @override
  Component build(BuildContext context) {
    return div(classes: "se-header-wrap", [
      header(classes: "se-header", [
        const a(href: "/", classes: "se-logo-link", [
          img(
            src: "/images/logo.gif",
            alt: "SuperEditor",
            classes: "se-logo-img",
            width: 188,
            height: 44,
          ),
        ]),
        nav(classes: "se-nav", attributes: const {"aria-label": "Main navigation"}, [
          ..._buildNavItems(closeOnTap: false),
        ]),
        button(
          type: ButtonType.button,
          classes: "se-menu-btn",
          attributes: {
            "aria-label": _drawerOpen ? "Close navigation menu" : "Open navigation menu",
            "aria-expanded": "$_drawerOpen",
          },
          onClick: _toggleDrawer,
          [
            RawText(
              _drawerOpen
                  ? '<svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M18 6L6 18M6 6l12 12"/></svg>'
                  : '<svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M4 7h16M4 12h16M4 17h16"/></svg>',
            ),
          ],
        ),
      ]),
      div(
        classes: _drawerOpen ? "se-drawer-backdrop open" : "se-drawer-backdrop",
        events: {"click": (_) => _closeDrawer()},
        const [],
      ),
      div(
        classes: _drawerOpen ? "se-drawer open" : "se-drawer",
        attributes: {"aria-hidden": "${!_drawerOpen}"},
        [
          div(classes: "se-drawer-top", [
            const a(href: "/", classes: "se-logo-link", [
              img(
                src: "/images/logo_light_bg.gif",
                alt: "SuperEditor",
                classes: "se-logo-img",
                width: 188,
                height: 44,
              ),
            ]),
            button(
              type: ButtonType.button,
              classes: "se-menu-btn",
              styles: const Styles(display: Display.inlineFlex),
              attributes: const {"aria-label": "Close navigation menu"},
              onClick: _closeDrawer,
              const [
                RawText(
                  '<svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M18 6L6 18M6 6l12 12"/></svg>',
                ),
              ],
            ),
          ]),
          nav(classes: "se-drawer-links", attributes: const {"aria-label": "Mobile navigation"}, [
            ..._buildNavItems(closeOnTap: true),
          ]),
        ],
      ),
    ]);
  }

  List<Component> _buildNavItems({required bool closeOnTap}) {
    return [
      for (final demo in _demoLinks)
        a(
          href: demo.route,
          classes: "se-nav-link",
          events: closeOnTap ? {"click": (_) => _closeDrawer()} : null,
          [Component.text(demo.label)],
        ),
      const a(
        href: "https://github.com/superlistapp/super_editor",
        target: Target.blank,
        classes: "se-nav-link",
        attributes: {"rel": "noopener noreferrer"},
        [Component.text("Github")],
      ),
      const a(
        href: "https://github.com/superlistapp/super_editor/wiki",
        target: Target.blank,
        classes: "se-nav-link",
        attributes: {"rel": "noopener noreferrer"},
        [Component.text("Docs")],
      ),
      const a(
        href: "https://pub.dev/packages/super_editor",
        target: Target.blank,
        classes: "se-download-btn",
        attributes: {"rel": "noopener noreferrer"},
        [Component.text("pub.dev")],
      ),
    ];
  }
}
