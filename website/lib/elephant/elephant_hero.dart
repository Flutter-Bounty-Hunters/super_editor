import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/elephant/elephant_features_data.dart";
import "package:website/elephant/elephant_logo.dart";

/// Editorial hero section featuring the Elephant mascot, headline,
/// a full-window screenshot of the Elephant clone app, and a highlights strip.
class ElephantHero extends StatelessComponent {
  static const _heroBackdropSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 660" preserveAspectRatio="none" aria-hidden="true">
  <rect x="0" y="0" width="560" height="475" rx="46" ry="46" fill="#DEF0FF"/>
  <rect x="440" y="185" width="560" height="475" rx="46" ry="46" fill="#FEF3CE"/>
  <circle cx="950" cy="86" r="86" fill="#FCE8E8"/>
  <circle cx="50" cy="587" r="79" fill="#DDF5E8"/>
</svg>''';

  const ElephantHero({super.key});

  @override
  Component build(BuildContext context) {
    return const section(classes: "el-hero", [
      div(classes: "el-container el-hero-intro", [
        div(classes: "el-eyebrow-badge", [
          ElephantLogoMark(size: 16, classes: "el-eyebrow-mark"),
          span(classes: "el-eyebrow-badge-text", [
            Component.text("Built with Flutter & Super Editor"),
          ]),
        ]),
        h1(classes: "el-hero-title", [
          Component.text("Markdown notes"),
          br(classes: "el-mobile-only"),
          Component.text(" you’ll"),
          br(classes: "el-desktop-only"),
          Component.text(" "),
          span(classes: "el-accent", [Component.text("never forget.")]),
        ]),
        p(classes: "el-hero-subtitle", [
          Component.text(
            "Elephant is a serene, native-feeling Markdown notes editor—complete with live syntax "
            "hide & reveal, editable tables, callouts, folding, and inline previews. "
            "Every single interaction is built with Flutter and Super Editor.",
          ),
        ]),
      ]),
      div(classes: "el-hero-showcase-outer", [
        div(classes: "el-hero-showcase", [
          div(classes: "el-hero-backdrop", [RawText(_heroBackdropSvg)]),
          div(classes: "el-hero-window", [
            img(
              src: "/images/elephant_hero_window.png",
              alt:
                  "Full Elephant desktop app window showing the sidebar, note list, and Markdown editor built with Super Editor",
              classes: "el-hero-window-img",
            ),
          ]),
        ]),
      ]),
      div(classes: "el-container", [
        div(classes: "el-highlights-strip", [
          _HighlightBadge(
            icon: ElephantIcon.layers,
            title: "Built with Flutter",
            subtitle: "Custom document layout—no WebViews",
          ),
          div(classes: "el-highlights-divider", []),
          _HighlightBadge(
            icon: ElephantIcon.code,
            title: "Open Source Clone",
            subtitle: "Built with Super Editor",
          ),
        ]),
      ]),
    ]);
  }
}

class _HighlightBadge extends StatelessComponent {
  const _HighlightBadge({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final ElephantIcon icon;
  final String title;
  final String subtitle;

  @override
  Component build(BuildContext context) {
    return div(classes: "el-highlight-badge", [
      div(classes: "el-highlight-icon", [RawText(icon.svg(size: 20))]),
      div(classes: "el-highlight-copy", [
        div(classes: "el-highlight-title", [Component.text(title)]),
        div(classes: "el-highlight-subtitle", [Component.text(subtitle)]),
      ]),
    ]);
  }
}
