import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/super_messenger/super_messenger_features_data.dart";
import "package:website/super_messenger/super_messenger_logo.dart";

/// User-facing "Why Super Messenger" bento highlights grid.
class SuperMessengerHighlightsSection extends StatelessComponent {
  const SuperMessengerHighlightsSection({super.key});

  @override
  Component build(BuildContext context) {
    return section(id: "why-super-messenger", classes: "sm-highlights", [
      div(classes: "sm-container sm-highlights-inner", [
        const p(classes: "sm-eyebrow", [Component.text("WHY SUPER MESSENGER")]),
        const h2(classes: "sm-section-title", [
          Component.text("Crafted for effortless conversation."),
        ]),
        const p(classes: "sm-section-subtitle", [
          Component.text(
            "Every detail—from tactile selection handles to frosted backdrops—feels natural, "
            "responsive, and joyful to use every day.",
          ),
        ]),
        div(classes: "sm-highlights-grid", [
          for (final highlight in SuperMessengerCatalog.highlights)
            article(classes: "sm-highlight-card", [
              div(classes: "sm-highlight-icon", [RawText(highlight.iconSvg)]),
              div(classes: "sm-highlight-body", [
                h3(classes: "sm-highlight-title", [Component.text(highlight.title)]),
                p(classes: "sm-highlight-desc", [Component.text(highlight.description)]),
              ]),
            ]),
        ]),
      ]),
    ]);
  }
}

/// High-contrast dark closing spotlight introducing Super Editor.
class SuperMessengerSuperEditorSection extends StatelessComponent {
  static const _codeIconSvg =
      '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
      '<path d="M8.5 7L3.5 12l5 5M15.5 7l5 5-5 5"/> '
      "</svg>";

  static const _packageIconSvg =
      '<svg viewBox="0 0 24 24" width="20" height="20" fill="currentColor" aria-hidden="true"> '
      '<path d="M20 2H4c-1 0-2 .9-2 2v3.01c0 .72.43 1.34 1 1.69V20c0 1.1 1.1 2 2 2h14c.9 0 2-.9 2-2V8.7c.57-.35 1-.97 1-1.69V4c0-1.1-1-2-2-2zm-5 12H9v-2h6v2zm5-7H4V4h16v3z"/> '
      "</svg>";

  static const _discordIconSvg =
      '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
      '<path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/> '
      "</svg>";

  const SuperMessengerSuperEditorSection({super.key});

  @override
  Component build(BuildContext context) {
    return const section(id: "super-editor", classes: "sm-spotlight", [
      div(classes: "sm-container sm-spotlight-inner", [
        span(classes: "sm-spotlight-badge", [
          Component.text("BUILT WITH SUPER EDITOR"),
        ]),
        h2(classes: "sm-spotlight-title", [
          Component.text("Build an editor like Super Messenger."),
        ]),
        p(classes: "sm-spotlight-subtitle", [
          Component.text(
            "Super Messenger is an open-source showcase built with Flutter and Super Editor. "
            "Use Super Editor to craft rich inline composers, custom attributions, smart mentions, "
            "and animated text experiences in your own apps.",
          ),
        ]),
        div(classes: "sm-spotlight-actions", [
          a(href: "/", classes: "sm-spotlight-primary", [
            Component.text("Explore Super Editor"),
          ]),
          a(
            href: "https://supereditor.dev",
            target: Target.blank,
            classes: "sm-spotlight-secondary",
            attributes: {"rel": "noopener noreferrer"},
            [
              span([Component.text("Visit SuperEditor.dev")]),
              RawText(SuperMessengerCatalog.arrowUpRightIconSvg),
            ],
          ),
        ]),
        div(classes: "sm-community-grid", [
          _CommunityCard(
            iconSvg: _codeIconSvg,
            title: "GitHub",
            description:
                "Browse the open-source codebase, file issues, and inspect the Super Messenger app.",
            url: "https://github.com/superlistapp/super_editor",
          ),
          _CommunityCard(
            iconSvg: _packageIconSvg,
            title: "pub.dev",
            description:
                "Install the latest super_editor package and explore API guides for Flutter.",
            url: "https://pub.dev/packages/super_editor",
          ),
          _CommunityCard(
            iconSvg: _discordIconSvg,
            title: "Discord",
            description:
                "Join Flutter engineers building rich documents, notes, and messaging editors.",
            url: "https://discord.gg/8hna2VD32s",
          ),
        ]),
      ]),
    ]);
  }
}

class _CommunityCard extends StatelessComponent {
  const _CommunityCard({
    required this.iconSvg,
    required this.title,
    required this.description,
    required this.url,
  });

  final String iconSvg;
  final String title;
  final String description;
  final String url;

  @override
  Component build(BuildContext context) {
    return a(
      href: url,
      target: Target.blank,
      classes: "sm-community-card",
      attributes: const {"rel": "noopener noreferrer"},
      [
        div(classes: "sm-community-card-top", [
          span(classes: "sm-community-card-icon", [RawText(iconSvg)]),
          span(classes: "sm-community-card-title", [Component.text(title)]),
          const span(classes: "sm-community-card-arrow", [
            RawText(SuperMessengerCatalog.arrowUpRightIconSvg),
          ]),
        ]),
        p(classes: "sm-community-card-desc", [Component.text(description)]),
      ],
    );
  }
}

/// Clean Apple-style light footer with balanced link columns.
class SuperMessengerFooter extends StatelessComponent {
  const SuperMessengerFooter({super.key});

  @override
  Component build(BuildContext context) {
    return const footer(classes: "sm-footer", [
      div(classes: "sm-container sm-footer-inner", [
        div(classes: "sm-footer-top", [
          div(classes: "sm-footer-brand", [
            SuperMessengerWordmark(
              markSize: 26,
              fontSize: 17.5,
              gradientId: "sm-footer-logo",
            ),
            p(classes: "sm-footer-tagline", [
              Component.text(
                "An expressive messaging showcase built with Flutter and Super Editor.",
              ),
            ]),
          ]),
          div(classes: "sm-footer-columns", [
            div(classes: "sm-footer-col", [
              h3(classes: "sm-footer-col-title", [Component.text("Super Messenger")]),
              ul(classes: "sm-footer-links", [
                li([
                  a(href: "#features", classes: "sm-footer-link", [Component.text("Features")]),
                ]),
                li([
                  a(
                    href: "#why-super-messenger",
                    classes: "sm-footer-link",
                    [Component.text("Why Super Messenger")],
                  ),
                ]),
                li([
                  a(href: "#super-editor", classes: "sm-footer-link", [Component.text("Community")]),
                ]),
              ]),
            ]),
            div(classes: "sm-footer-col", [
              h3(classes: "sm-footer-col-title", [Component.text("Super Editor")]),
              ul(classes: "sm-footer-links", [
                li([
                  a(
                    href: "https://supereditor.dev",
                    target: Target.blank,
                    classes: "sm-footer-link",
                    attributes: {"rel": "noopener noreferrer"},
                    [Component.text("SuperEditor.dev")],
                  ),
                ]),
                li([
                  a(
                    href: "https://github.com/superlistapp/super_editor",
                    target: Target.blank,
                    classes: "sm-footer-link",
                    attributes: {"rel": "noopener noreferrer"},
                    [Component.text("GitHub")],
                  ),
                ]),
                li([
                  a(
                    href: "https://pub.dev/packages/super_editor",
                    target: Target.blank,
                    classes: "sm-footer-link",
                    attributes: {"rel": "noopener noreferrer"},
                    [Component.text("pub.dev")],
                  ),
                ]),
                li([
                  a(
                    href: "https://discord.gg/8hna2VD32s",
                    target: Target.blank,
                    classes: "sm-footer-link",
                    attributes: {"rel": "noopener noreferrer"},
                    [Component.text("Discord")],
                  ),
                ]),
              ]),
            ]),
          ]),
        ]),
        div(classes: "sm-footer-divider", []),
        div(classes: "sm-footer-bottom", [
          p(classes: "sm-footer-note", [
            Component.text("Super Messenger · Open-source showcase by the Super Editor team"),
          ]),
          a(href: "/", classes: "sm-footer-back-link", [
            Component.text("← Back to SuperEditor.dev"),
          ]),
        ]),
      ]),
    ]);
  }
}
