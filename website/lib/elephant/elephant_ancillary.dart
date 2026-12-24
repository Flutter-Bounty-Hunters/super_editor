import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/elephant/elephant_features_data.dart";
import "package:website/elephant/elephant_logo.dart";

/// "And so much more—built with Flutter." 6-card developer architecture grid.
class ElephantUnderTheHoodSection extends StatelessComponent {
  const ElephantUnderTheHoodSection({super.key});

  @override
  Component build(BuildContext context) {
    return section(id: "under-the-hood", classes: "el-under-hood", [
      div(classes: "el-container el-under-hood-inner", [
        const div(classes: "el-section-eyebrow", [Component.text("UNDER THE HOOD")]),
        const h2(classes: "el-section-title", [
          Component.text("And so much more—"),
          br(classes: "el-mobile-only"),
          Component.text("built with Flutter."),
        ]),
        const p(classes: "el-section-subtitle", [
          Component.text(
            "Super Editor isn’t a rigid black-box widget. It’s a modular document editing "
            "toolkit engineered so you can craft flagship experiences like Elephant from the ground up.",
          ),
        ]),
        div(classes: "el-cap-grid", [
          for (final card in ElephantCatalog.underTheHoodCards)
            article(classes: "el-cap-card", [
              div(classes: "el-cap-icon el-pastel-${card.backdropStyle.cssModifier}", [
                RawText(card.icon.svg(size: 24)),
              ]),
              div(classes: "el-cap-body", [
                h3(classes: "el-cap-title", [Component.text(card.title)]),
                p(classes: "el-cap-desc", [Component.text(card.description)]),
              ]),
            ]),
        ]),
      ]),
    ]);
  }
}

/// Final dark CTA banner inviting developers to try Super Editor.
class ElephantWhySuperEditorSection extends StatelessComponent {
  const ElephantWhySuperEditorSection({super.key});

  @override
  Component build(BuildContext context) {
    return const section(id: "why-super-editor", classes: "el-cta-section", [
      div(classes: "el-container", [
        div(classes: "el-cta-banner", [
          div(classes: "el-cta-inner", [
            ElephantLogoMark(
              size: 46,
              color: "#DD4C4F",
              eyeColor: "#FFFFFF",
              classes: "el-cta-mark",
            ),
            h2(classes: "el-cta-title", [
              Component.text("Ready to build your own unforgettable editor?"),
            ]),
            p(classes: "el-cta-subtitle", [
              Component.text(
                "Add super_editor to your pubspec.yaml and start composing rich, "
                "native-feeling Flutter writing experiences today.",
              ),
            ]),
            div(classes: "el-cta-actions", [
              a(
                href: "https://pub.dev/packages/super_editor",
                target: Target.blank,
                classes: "el-cta-btn el-cta-btn--primary",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("Get Super Editor on pub.dev")],
              ),
              a(
                href: "https://github.com/superlistapp/super_editor",
                target: Target.blank,
                classes: "el-cta-btn el-cta-btn--ghost",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("Star on GitHub")],
              ),
              a(
                href: "/",
                classes: "el-cta-btn el-cta-btn--ghost",
                [Component.text("Explore SuperEditor.dev")],
              ),
            ]),
          ]),
        ]),
      ]),
    ]);
  }
}

/// Clean multi-column footer echoing classic minimalist note-app websites.
class ElephantFooter extends StatelessComponent {
  const ElephantFooter({super.key});

  @override
  Component build(BuildContext context) {
    return const footer(classes: "el-footer", [
      div(classes: "el-container", [
        div(classes: "el-footer-top", [
          div(classes: "el-footer-brand", [
            ElephantWordmark(markSize: 30, classes: "el-footer-wordmark"),
            p(classes: "el-footer-blurb", [
              Component.text(
                "A minimalist Markdown notes showcase built with Flutter "
                "to demonstrate the depth and craftsmanship of Super Editor.",
              ),
            ]),
          ]),
          div(classes: "el-footer-columns", [
            div(classes: "el-footer-col", [
              div(classes: "el-footer-col-title", [Component.text("Elephant Demo")]),
              ul(classes: "el-footer-links", [
                li([a(href: "#features", classes: "el-footer-link", [Component.text("All 16 Features")])]),
                li([a(href: "#under-the-hood", classes: "el-footer-link", [Component.text("Under the Hood")])]),
                li([a(href: "/", classes: "el-footer-link", [Component.text("SuperEditor.dev")])]),
              ]),
            ]),
            div(classes: "el-footer-col-group", [
              div(classes: "el-footer-col", [
                div(classes: "el-footer-col-title", [Component.text("Super Editor")]),
                ul(classes: "el-footer-links", [
                  li([
                    a(
                      href: "https://pub.dev/packages/super_editor",
                      target: Target.blank,
                      classes: "el-footer-link",
                      attributes: {"rel": "noopener noreferrer"},
                      [Component.text("pub.dev Package")],
                    ),
                  ]),
                  li([
                    a(
                      href: "https://github.com/superlistapp/super_editor",
                      target: Target.blank,
                      classes: "el-footer-link",
                      attributes: {"rel": "noopener noreferrer"},
                      [Component.text("GitHub Repository")],
                    ),
                  ]),
                ]),
              ]),
              div(classes: "el-footer-col", [
                div(classes: "el-footer-col-title", [Component.text("Community")]),
                ul(classes: "el-footer-links", [
                  li([
                    a(
                      href: "https://flutterbountyhunters.com",
                      target: Target.blank,
                      classes: "el-footer-link",
                      attributes: {"rel": "noopener noreferrer"},
                      [Component.text("Flutter Bounty Hunters")],
                    ),
                  ]),
                ]),
              ]),
            ]),
          ]),
        ]),
        div(classes: "el-footer-divider", []),
        p(classes: "el-footer-legal", [
          Component.text(
            "Elephant is an open-source showcase built with Super Editor for Flutter. "
            "Because an elephant never forgets.",
          ),
        ]),
      ]),
    ]);
  }
}
