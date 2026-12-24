import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/amber/amber_logo.dart";

/// Full obsidian.md-inspired Hero + Signature Pillars & Glossy App Icon section.
class AmberHero extends StatelessComponent {
  const AmberHero({super.key});

  @override
  Component build(BuildContext context) {
    return const section(classes: "am-hero", [
      div(classes: "am-hero-glow", []),
      div(classes: "am-container am-hero-intro", [
        div(classes: "am-hero-text", [
          h1(classes: "am-hero-title", [Component.text("Store your brain.")]),
          p(classes: "am-hero-subtitle", [
            Component.text("Capture fleeting thoughts and connected ideas in Amber."),
          ]),
        ]),
        div(classes: "am-hero-actions", [
          a(href: "#features", classes: "am-btn-primary", [
            Component.text("Explore features"),
          ]),
          a(href: "#super-editor", classes: "am-accent-link", [
            Component.text("Built with Super Editor"),
          ]),
        ]),
      ]),
      div(classes: "am-hero-window-outer", [
        div(classes: "am-hero-window", [
          img(
            src: "/images/amber_hero_window.png",
            alt: "Full Amber desktop app window showing connected Markdown notes and workspace built with Super Editor",
            classes: "am-hero-window-img",
          ),
        ]),
      ]),
      div(classes: "am-container am-pillars-section", [
        div(classes: "am-pillars-grid", [
          div(classes: "am-pillars-list", [
            _PillarRow(
              title: "Capture thoughts intact.",
              description:
                  "Fleeting ideas disappear fast. Catch them in live Markdown before they slip away—with a fast, responsive editor that stays out of your way on every keystroke.",
              isFirst: true,
            ),
            _PillarRow(
              title: "Keep every specimen clear.",
              description:
                  "From 13 themed callouts and visual tables to wikilinks, footnotes, and typed YAML properties—every detail stays structured and visible at a glance.",
              isFirst: false,
            ),
            _PillarRow(
              title: "Preserved for the long haul.",
              description:
                  "Real amber keeps what it holds for millennia. Plain Markdown and portable YAML sit beneath every rich block so your notes never rot or lock you in.",
              isFirst: false,
            ),
          ]),
          div(classes: "am-logo-showcase", [
            a(href: "#features", classes: "am-glossy-tile", attributes: {"aria-label": "Explore Amber features"}, [
              div(classes: "am-glossy-tile-glow", []),
              AmberLogoMark(size: 153, idPrefix: "hero", classes: "am-glossy-mark"),
            ]),
            div(classes: "am-logo-showcase-name", [Component.text("Amber")]),
            div(classes: "am-logo-showcase-tagline", [Component.text("Preserve what matters.")]),
            a(href: "#features", classes: "am-accent-link am-accent-link--lg", [
              Component.text("Explore features"),
            ]),
          ]),
        ]),
      ]),
    ]);
  }
}

class _PillarRow extends StatelessComponent {
  const _PillarRow({
    required this.title,
    required this.description,
    required this.isFirst,
  });

  final String title;
  final String description;
  final bool isFirst;

  @override
  Component build(BuildContext context) {
    return div(
      classes: isFirst ? "am-pillar-row am-pillar-row--first" : "am-pillar-row",
      [
        h2(classes: "am-pillar-title", [Component.text(title)]),
        p(classes: "am-pillar-desc", [Component.text(description)]),
      ],
    );
  }
}
