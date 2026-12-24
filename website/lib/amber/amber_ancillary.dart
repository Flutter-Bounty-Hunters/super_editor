import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/amber/amber_features_data.dart";
import "package:website/amber/amber_logo.dart";

/// "Everything in its place—for years to come." 3-column amber-icon product highlights grid.
class AmberHighlightsSection extends StatelessComponent {
  const AmberHighlightsSection({super.key});

  @override
  Component build(BuildContext context) {
    return section(id: "why-amber", classes: "am-highlights-section", [
      div(classes: "am-container", [
        div(classes: "am-highlights-inner", [
          const div(classes: "am-highlights-header", [
            div(classes: "am-eyebrow", [Component.text("WHY AMBER")]),
            h2(classes: "am-section-title", [
              Component.text("Everything in its place—"),
              br(),
              Component.text("for years to come."),
            ]),
            p(classes: "am-highlights-subtitle", [
              Component.text(
                "Thoughtful details across the entire workspace keep your notes effortless to capture, link, and revisit.",
              ),
            ]),
          ]),
          div(classes: "am-highlights-grid", [
            for (final card in AmberCatalog.highlightCards)
              article(classes: "am-highlight-item", [
                div(classes: "am-highlight-icon", [RawText(card.icon.svg(size: 28))]),
                div(classes: "am-highlight-body", [
                  h3(classes: "am-highlight-title", [Component.text(card.title)]),
                  p(classes: "am-highlight-desc", [Component.text(card.description)]),
                ]),
              ]),
          ]),
        ]),
      ]),
    ]);
  }
}

/// Dedicated Super Editor section near the bottom of the Amber showcase:
/// introduces Super Editor with CTAs and 3 `#1F1F1F` hairline-ringed resource cards.
class AmberSuperEditorSection extends StatelessComponent {
  const AmberSuperEditorSection({super.key});

  @override
  Component build(BuildContext context) {
    return const section(id: "super-editor", classes: "am-super-editor-section", [
      div(classes: "am-container", [
        div(classes: "am-super-editor-inner", [
          div(classes: "am-super-editor-header", [
            div(classes: "am-eyebrow", [Component.text("BUILT WITH SUPER EDITOR")]),
            h2(classes: "am-section-title", [Component.text("Build an editor like Amber.")]),
            p(classes: "am-super-editor-subtitle", [
              Component.text(
                "Amber is crafted in Flutter with Super Editor—the open-source document editing toolkit for custom blocks, live Markdown reactions, and complete layout control.",
              ),
            ]),
            div(classes: "am-super-editor-actions", [
              a(
                href: "https://pub.dev/packages/super_editor",
                target: Target.blank,
                classes: "am-btn-primary am-btn-closing",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("Explore Super Editor")],
              ),
              a(
                href: "/",
                classes: "am-btn-neutral am-btn-closing",
                [Component.text("Visit SuperEditor.dev")],
              ),
            ]),
          ]),
          div(classes: "am-resource-grid", [
            _CommunityResourceCard(
              title: "Explore on GitHub",
              description:
                  "Browse the Super Editor repository, inspect Amber’s custom nodes and edit reactions, and follow releases.",
              url: "https://github.com/superlistapp/super_editor",
            ),
            _CommunityResourceCard(
              title: "Packages on pub.dev",
              description:
                  "Install super_editor in your Flutter app, read the API docs, and start composing rich document experiences.",
              url: "https://pub.dev/packages/super_editor",
            ),
            _CommunityResourceCard(
              title: "Join us on Discord",
              description:
                  "Ask architecture questions, share what you’re building, and connect with other Flutter editor teams.",
              url: "https://discord.gg/8hna2VD32s",
            ),
          ]),
        ]),
      ]),
    ]);
  }
}

class _CommunityResourceCard extends StatelessComponent {
  const _CommunityResourceCard({
    required this.title,
    required this.description,
    required this.url,
  });

  final String title;
  final String description;
  final String url;

  @override
  Component build(BuildContext context) {
    return a(
      href: url,
      target: Target.blank,
      classes: "am-resource-card",
      attributes: const {"rel": "noopener noreferrer"},
      [
        h3(classes: "am-resource-title", [Component.text(title)]),
        p(classes: "am-resource-desc", [Component.text(description)]),
      ],
    );
  }
}

/// Minimal dark multi-column footer modeled directly after obsidian.md's footer.
class AmberFooter extends StatelessComponent {
  const AmberFooter({super.key});

  @override
  Component build(BuildContext context) {
    return const footer(classes: "am-footer", [
      div(classes: "am-container", [
        div(classes: "am-footer-grid", [
          div(classes: "am-footer-brand", [
            AmberWordmark(markSize: 28, idPrefix: "ftr", classes: "am-footer-wordmark"),
            p(classes: "am-footer-blurb", [
              Component.text(
                "Store your brain in crystal-clear Markdown—capturing fleeting thoughts and keeping them intact for the long haul.",
              ),
            ]),
            p(classes: "am-footer-credit", [
              Component.text("Built with Flutter & Super Editor"),
            ]),
          ]),
          div(classes: "am-footer-columns", [
            div(classes: "am-footer-col", [
              div(classes: "am-footer-col-title", [Component.text("Amber")]),
              ul(classes: "am-footer-links", [
                li([a(href: "#features", classes: "am-footer-link", [Component.text("Features")])]),
                li([a(href: "#why-amber", classes: "am-footer-link", [Component.text("Why Amber")])]),
                li([a(href: "#super-editor", classes: "am-footer-link", [Component.text("Built with Super Editor")])]),
              ]),
            ]),
            div(classes: "am-footer-col-group", [
              div(classes: "am-footer-col", [
                div(classes: "am-footer-col-title", [Component.text("Super Editor")]),
                ul(classes: "am-footer-links", [
                  li([a(href: "/", classes: "am-footer-link", [Component.text("SuperEditor.dev")])]),
                  li([
                    a(
                      href: "https://github.com/superlistapp/super_editor",
                      target: Target.blank,
                      classes: "am-footer-link",
                      attributes: {"rel": "noopener noreferrer"},
                      [Component.text("GitHub Repository")],
                    ),
                  ]),
                  li([
                    a(
                      href: "https://pub.dev/packages/super_editor",
                      target: Target.blank,
                      classes: "am-footer-link",
                      attributes: {"rel": "noopener noreferrer"},
                      [Component.text("pub.dev Package")],
                    ),
                  ]),
                ]),
              ]),
              div(classes: "am-footer-col", [
                div(classes: "am-footer-col-title", [Component.text("Community")]),
                ul(classes: "am-footer-links", [
                  li([
                    a(
                      href: "https://discord.gg/8hna2VD32s",
                      target: Target.blank,
                      classes: "am-footer-link",
                      attributes: {"rel": "noopener noreferrer"},
                      [Component.text("Discord")],
                    ),
                  ]),
                  li([
                    a(
                      href: "https://twitter.com/SuprDeclarative",
                      target: Target.blank,
                      classes: "am-footer-link",
                      attributes: {"rel": "noopener noreferrer"},
                      [Component.text("X / Twitter")],
                    ),
                  ]),
                ]),
              ]),
            ]),
          ]),
        ]),
      ]),
    ]);
  }
}
