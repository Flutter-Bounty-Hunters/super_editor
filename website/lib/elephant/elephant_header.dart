import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/elephant/elephant_logo.dart";

/// Minimalist light-mode sticky navigation bar and mobile dropdown drawer for Elephant.
@client
class ElephantHeader extends StatefulComponent {
  const ElephantHeader({super.key});

  @override
  State<ElephantHeader> createState() => _ElephantHeaderState();
}

class _ElephantHeaderState extends State<ElephantHeader> {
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
    return div(classes: _menuOpen ? "el-header-wrap el-menu-open" : "el-header-wrap", [
      header(classes: "el-header", [
        div(classes: "el-header-inner", [
          a(
            href: "#top",
            classes: "el-brand-link",
            events: {"click": (_) => _closeMenu()},
            const [
              ElephantWordmark(markSize: 32, classes: "el-header-wordmark"),
            ],
          ),
          const nav(classes: "el-nav-desktop", attributes: {"aria-label": "Elephant navigation"}, [
            a(href: "#features", classes: "el-nav-link", [Component.text("Features")]),
            a(href: "#under-the-hood", classes: "el-nav-link", [Component.text("Under the Hood")]),
            a(href: "#why-super-editor", classes: "el-nav-link", [Component.text("Why Super Editor")]),
            a(
              href: "https://github.com/superlistapp/super_editor",
              target: Target.blank,
              classes: "el-nav-link",
              attributes: {"rel": "noopener noreferrer"},
              [Component.text("GitHub")],
            ),
            a(
              href: "https://pub.dev/packages/super_editor",
              target: Target.blank,
              classes: "el-header-cta",
              attributes: {"rel": "noopener noreferrer"},
              [Component.text("Try Super Editor")],
            ),
          ]),
          button(
            type: ButtonType.button,
            classes: "el-menu-btn",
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
        classes: _menuOpen ? "el-mobile-backdrop open" : "el-mobile-backdrop",
        events: {"click": (_) => _closeMenu()},
        const [],
      ),
      div(
        classes: _menuOpen ? "el-mobile-menu open" : "el-mobile-menu",
        attributes: {"aria-hidden": "${!_menuOpen}"},
        [
          nav(classes: "el-mobile-menu-inner", attributes: const {"aria-label": "Mobile navigation"}, [
            a(
              href: "#features",
              classes: "el-mobile-nav-link",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Features")],
            ),
            a(
              href: "#under-the-hood",
              classes: "el-mobile-nav-link",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Under the Hood")],
            ),
            a(
              href: "#why-super-editor",
              classes: "el-mobile-nav-link",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Why Super Editor")],
            ),
            a(
              href: "https://github.com/superlistapp/super_editor",
              target: Target.blank,
              classes: "el-mobile-nav-link",
              attributes: const {"rel": "noopener noreferrer"},
              events: {"click": (_) => _closeMenu()},
              const [Component.text("GitHub")],
            ),
            const div(classes: "el-mobile-divider", []),
            a(
              href: "/",
              classes: "el-mobile-nav-link el-mobile-nav-link--secondary",
              events: {"click": (_) => _closeMenu()},
              const [Component.text("← Back to SuperEditor.dev")],
            ),
            a(
              href: "https://pub.dev/packages/super_editor",
              target: Target.blank,
              classes: "el-header-cta el-header-cta--full",
              attributes: const {"rel": "noopener noreferrer"},
              events: {"click": (_) => _closeMenu()},
              const [Component.text("Try Super Editor")],
            ),
          ]),
        ],
      ),
    ]);
  }
}
