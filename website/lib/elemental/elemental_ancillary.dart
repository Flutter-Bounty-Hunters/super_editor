import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/elemental/elemental_features_data.dart";
import "package:website/elemental/elemental_logo.dart";

/// 6-card "Why Elemental" capability grid (3-column on desktop; compact
/// horizontal icon-left rows on mobile).
class ElementalHighlightsSection extends StatelessComponent {
  const ElementalHighlightsSection({super.key});

  @override
  Component build(BuildContext context) {
    return section(id: "why-elemental", classes: "eg-highlights", [
      div(classes: "eg-container eg-highlights-inner", [
        const p(classes: "eg-eyebrow", [Component.text("WHY ELEMENTAL")]),
        const h2(classes: "eg-highlights-title", [
          Component.text("Built for clarity—from prompt to merge."),
        ]),
        div(classes: "eg-highlights-grid", [
          for (final highlight in ElementalCatalog.highlights)
            article(classes: "eg-highlight-card", [
              div(classes: "eg-highlight-icon", [RawText(highlight.iconSvg)]),
              div(classes: "eg-highlight-body", [
                h3(classes: "eg-highlight-title", [Component.text(highlight.title)]),
                p(classes: "eg-highlight-desc", [Component.text(highlight.description)]),
              ]),
            ]),
        ]),
      ]),
    ]);
  }
}

/// Dedicated bottom Super Editor spotlight featuring a rounded-28px dark
/// closing banner, crisp white primary pill, dark translucent secondary pill,
/// and 3 community resource cards.
class ElementalSuperEditorSection extends StatelessComponent {
  static const _codeIconSvg =
      '<svg viewBox="0 0 24 24" width="19" height="19" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
      '<path d="M8.5 7L3.5 12l5 5M15.5 7l5 5-5 5"/> '
      "</svg>";

  static const _packageIconSvg =
      '<svg viewBox="0 0 24 24" width="19" height="19" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
      '<rect x="3" y="4" width="18" height="4" rx="1"/> '
      '<path d="M5 8v10a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8"/> '
      '<path d="M10 12h4"/> '
      "</svg>";

  static const _discordIconSvg =
      '<svg viewBox="0 0 24 24" width="19" height="19" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
      '<path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/> '
      "</svg>";

  const ElementalSuperEditorSection({super.key});

  @override
  Component build(BuildContext context) {
    return const section(id: "super-editor", classes: "eg-spotlight-section", [
      div(classes: "eg-container eg-spotlight-wrap", [
        div(classes: "eg-spotlight-card", [
          p(classes: "eg-spotlight-eyebrow", [
            Component.text("BUILT WITH SUPER EDITOR"),
          ]),
          h2(classes: "eg-spotlight-title", [
            Component.text("Build an editor like Elemental."),
          ]),
          p(classes: "eg-spotlight-subtitle", [
            Component.text(
              "Elemental's prompt composer, live Markdown artifacts, and inline review "
              "experiences are built on Super Editor—the open-source document editing toolkit for Flutter.",
            ),
          ]),
          div(classes: "eg-spotlight-actions", [
            a(
              href: "https://github.com/superlistapp/super_editor",
              target: Target.blank,
              classes: "eg-inverse-pill-primary",
              attributes: {"rel": "noopener noreferrer"},
              [Component.text("Explore Super Editor")],
            ),
            a(
              href: "/",
              classes: "eg-inverse-pill-secondary",
              [Component.text("Visit SuperEditor.dev")],
            ),
          ]),
          div(classes: "eg-resource-grid", [
            _ResourceCard(
              iconSvg: _codeIconSvg,
              title: "Star on GitHub",
              subtitle: "Browse the open-source editor engine and examples.",
              url: "https://github.com/superlistapp/super_editor",
            ),
            _ResourceCard(
              iconSvg: _packageIconSvg,
              title: "Install from pub.dev",
              subtitle: "Add super_editor directly to your Flutter project.",
              url: "https://pub.dev/packages/super_editor",
            ),
            _ResourceCard(
              iconSvg: _discordIconSvg,
              title: "Join us on Discord",
              subtitle: "Connect with Flutter developers building custom editors.",
              url: "https://discord.gg/8hna2VD32s",
            ),
          ]),
        ]),
      ]),
    ]);
  }
}

class _ResourceCard extends StatelessComponent {
  const _ResourceCard({
    required this.iconSvg,
    required this.title,
    required this.subtitle,
    required this.url,
  });

  final String iconSvg;
  final String title;
  final String subtitle;
  final String url;

  @override
  Component build(BuildContext context) {
    return a(
      href: url,
      target: Target.blank,
      classes: "eg-resource-card",
      attributes: const {"rel": "noopener noreferrer"},
      [
        div(classes: "eg-resource-card-top", [
          span(classes: "eg-resource-card-icon", [RawText(iconSvg)]),
          const span(classes: "eg-resource-card-arrow", [
            RawText(ElementalCatalog.arrowOutwardIconSvg),
          ]),
        ]),
        h3(classes: "eg-resource-card-title", [Component.text(title)]),
        p(classes: "eg-resource-card-desc", [Component.text(subtitle)]),
      ],
    );
  }
}

/// Clean pure-white footer with verified links (2-column balanced layout on mobile).
class ElementalFooter extends StatelessComponent {
  const ElementalFooter({super.key});

  @override
  Component build(BuildContext context) {
    return const footer(classes: "eg-footer", [
      div(classes: "eg-container eg-footer-inner", [
        div(classes: "eg-footer-top", [
          div(classes: "eg-footer-brand", [
            ElementalWordmark(markSize: 24, fontSize: 19),
            p(classes: "eg-footer-tagline", [
              Component.text(
                "An agentic coding workspace showcase built with Flutter and Super Editor.",
              ),
            ]),
          ]),
          div(classes: "eg-footer-columns", [
            div(classes: "eg-footer-col", [
              h3(classes: "eg-footer-col-title", [Component.text("Elemental")]),
              ul(classes: "eg-footer-links", [
                li([
                  a(href: "#features", classes: "eg-footer-link", [Component.text("Features")]),
                ]),
                li([
                  a(
                    href: "#why-elemental",
                    classes: "eg-footer-link",
                    [Component.text("Why Elemental")],
                  ),
                ]),
                li([
                  a(href: "#super-editor", classes: "eg-footer-link", [Component.text("Community")]),
                ]),
              ]),
            ]),
            div(classes: "eg-footer-col", [
              h3(classes: "eg-footer-col-title", [Component.text("Super Editor")]),
              ul(classes: "eg-footer-links", [
                li([
                  a(href: "/", classes: "eg-footer-link", [Component.text("SuperEditor.dev")]),
                ]),
                li([
                  a(
                    href: "https://github.com/superlistapp/super_editor",
                    target: Target.blank,
                    classes: "eg-footer-link",
                    attributes: {"rel": "noopener noreferrer"},
                    [Component.text("GitHub")],
                  ),
                ]),
                li([
                  a(
                    href: "https://pub.dev/packages/super_editor",
                    target: Target.blank,
                    classes: "eg-footer-link",
                    attributes: {"rel": "noopener noreferrer"},
                    [Component.text("pub.dev")],
                  ),
                ]),
                li([
                  a(
                    href: "https://discord.gg/8hna2VD32s",
                    target: Target.blank,
                    classes: "eg-footer-link",
                    attributes: {"rel": "noopener noreferrer"},
                    [Component.text("Discord")],
                  ),
                ]),
              ]),
            ]),
          ]),
        ]),
        div(classes: "eg-footer-divider", []),
        p(classes: "eg-footer-note", [
          Component.text("Showcase built with Super Editor for Flutter."),
        ]),
      ]),
    ]);
  }
}
