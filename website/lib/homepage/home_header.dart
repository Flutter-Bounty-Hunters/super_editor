import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";

/// Sticky light-theme navigation bar and mobile drawer for the Super Editor homepage.
@client
class HomeHeader extends StatefulComponent {
  const HomeHeader({super.key});

  @override
  State<HomeHeader> createState() => _HomeHeaderState();
}

class _HomeHeaderState extends State<HomeHeader> {
  static const _brandMarkSvg = '''
<svg width="26" height="26" viewBox="0 0 64 64" fill="none" aria-hidden="true">
  <rect width="64" height="64" rx="14" fill="#0D4A5A"/>
  <rect x="15" y="13" width="34" height="38" rx="6" fill="#FFFFFF"/>
  <rect x="22" y="22" width="16" height="3.5" rx="1.75" fill="#0D4A5A"/>
  <rect x="22" y="30" width="20" height="3.5" rx="1.75" fill="#94A3B8"/>
  <rect x="22" y="38" width="11" height="3.5" rx="1.75" fill="#94A3B8"/>
  <rect x="35.5" y="36" width="2.5" height="8" rx="1.25" fill="#0D4A5A"/>
</svg>''';

  static const _docsUrl = "https://pub.dev/documentation/super_editor/latest/";

  static const _navLinks = <({String href, String label})>[
    (href: "#clones", label: "Proven Ability"),
    (href: "#capabilities", label: "Why Super Editor?"),
    (href: "#trusted-by", label: "Trusted By"),
    (href: "#sponsor", label: "Sponsor"),
    (href: "#get-started", label: "Get Started"),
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
        div(classes: "se-header-inner", [
          const a(href: "/", classes: "se-brand-link", [
            RawText(_brandMarkSvg),
            span(classes: "se-brand-name", [Component.text("Super Editor")]),
          ]),
          nav(classes: "se-nav", attributes: const {"aria-label": "Primary navigation"}, [
            for (final item in _navLinks) _buildNavLink(item, closeOnTap: false),
          ]),
          const div(classes: "se-header-actions", [
            a(
              href: _docsUrl,
              target: Target.blank,
              classes: "se-ghost-link",
              attributes: {"rel": "noopener noreferrer"},
              [Component.text("Docs")],
            ),
            a(
              href: "https://github.com/superlistapp/super_editor",
              target: Target.blank,
              classes: "se-ghost-link",
              attributes: {"rel": "noopener noreferrer"},
              [Component.text("GitHub")],
            ),
            a(
              href: "https://pub.dev/packages/super_editor",
              target: Target.blank,
              classes: "se-header-cta",
              attributes: {"rel": "noopener noreferrer"},
              [Component.text("Pub")],
            ),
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
                    ? '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M18 6L6 18M6 6l12 12"/></svg>'
                    : '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M4 7h16M4 12h16M4 17h16"/></svg>',
              ),
            ],
          ),
        ]),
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
            const a(href: "/", classes: "se-brand-link", [
              RawText(_brandMarkSvg),
              span(classes: "se-brand-name", [Component.text("Super Editor")]),
            ]),
            button(
              type: ButtonType.button,
              classes: "se-menu-btn se-drawer-close",
              attributes: const {"aria-label": "Close navigation menu"},
              onClick: _closeDrawer,
              const [
                RawText(
                  '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M18 6L6 18M6 6l12 12"/></svg>',
                ),
              ],
            ),
          ]),
          nav(classes: "se-drawer-links", attributes: const {"aria-label": "Mobile navigation"}, [
            for (final item in _navLinks) _buildNavLink(item, closeOnTap: true),
            const a(
              href: _docsUrl,
              target: Target.blank,
              classes: "se-nav-link",
              attributes: {"rel": "noopener noreferrer"},
              [Component.text("Docs")],
            ),
            const a(
              href: "https://github.com/superlistapp/super_editor",
              target: Target.blank,
              classes: "se-nav-link",
              attributes: {"rel": "noopener noreferrer"},
              [Component.text("GitHub")],
            ),
            const a(
              href: "https://pub.dev/packages/super_editor",
              target: Target.blank,
              classes: "se-header-cta se-drawer-cta",
              attributes: {"rel": "noopener noreferrer"},
              [Component.text("Pub")],
            ),
          ]),
        ],
      ),
    ]);
  }

  Component _buildNavLink(
    ({String href, String label}) item, {
    required bool closeOnTap,
  }) {
    return a(
      href: item.href,
      classes: "se-nav-link",
      events: closeOnTap ? {"click": (_) => _closeDrawer()} : null,
      [Component.text(item.label)],
    );
  }
}
