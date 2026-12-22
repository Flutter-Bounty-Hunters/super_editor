import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/homepage/attributed_text_embed.dart";
import "package:website/homepage/featured_editor_embed.dart";
import "package:website/homepage/home_header.dart";
import "package:website/homepage/selectable_text_embed.dart";
import "package:website/homepage/super_text_field_embed.dart";

/// Main Super Editor marketing homepage, faithfully rebuilt with Jaspr and
/// live embedded Flutter Super Editor demos.
class HomePage extends StatelessComponent {
  static const routeName = "/";

  const HomePage({super.key});

  @override
  Component build(BuildContext context) {
    return div(classes: "se-home", [
      const Document.head(
        title: "SuperEditor - A supercharged rich text editor for Flutter",
        meta: {
          "description": "A supercharged rich text editor for Flutter",
        },
        children: [
          link(
            id: "site-favicon",
            rel: "icon",
            type: "image/png",
            href: "/favicon.png",
          ),
          link(rel: "stylesheet", href: "/styles/home.css"),
          script(src: "/flutter_bootstrap.js", async: true),
        ],
      ),
      const HomeHeader(),
      main_([
        const div(classes: "se-hero-editor-wrap", [
          div(classes: "se-hero-editor-card", [
            FeaturedEditorEmbed(),
          ]),
        ]),
        div(classes: "se-main-band", [
          _buildFeatures(),
          _buildVideoShowcase(),
          _buildInsideTheToolbox(),
        ]),
        _buildCallToAction(),
      ]),
      _buildFooter(),
    ]);
  }

  Component _buildFeatures() {
    return section(classes: "se-features-section", [
      div(classes: "se-features-grid", [
        _buildFeatureCard(
          imageSrc: "/images/ic_ready_to_go.png",
          imageAlt: "Ready to go icon",
          imageClass: "se-feature-icon-48",
          title: "Ready to go!",
          description: "Want a typical editor experience? Drop in the default editor and go!",
        ),
        _buildFeatureCard(
          imageSrc: "/images/ic_customize.png",
          imageAlt: "Customizable icon",
          imageClass: "se-feature-icon-48",
          title: "Customizable",
          description: "Your styles. Your interactions. Your editor. Compose it your way.",
        ),
        _buildFeatureCard(
          imageSrc: "/images/dart_logo.png",
          imageAlt: "Dart logo",
          imageClass: "se-feature-icon-64",
          title: "Pure Dart",
          description:
              "No plugins. No platform code. Anywhere you can take Flutter and Dart, you can take Super Editor",
        ),
      ]),
    ]);
  }

  Component _buildFeatureCard({
    required String imageSrc,
    required String imageAlt,
    required String imageClass,
    required String title,
    required String description,
  }) {
    return article(classes: "se-feature-card", [
      div(classes: "se-feature-icon-box", [
        img(src: imageSrc, alt: imageAlt, classes: imageClass),
      ]),
      h2(classes: "se-feature-title", [Component.text(title)]),
      p(classes: "se-feature-desc", [Component.text(description)]),
    ]);
  }

  Component _buildVideoShowcase() {
    return const section(classes: "se-video-section", [
      h2(classes: "se-section-heading", [Component.text("See it in action")]),
      div(classes: "se-video-frame", [
        iframe(
          src: "https://www.youtube.com/embed/nZ9pWg_QOwM",
          attributes: {
            "title": "YouTube video player",
            "allowfullscreen": "",
          },
          [],
        ),
      ]),
    ]);
  }

  Component _buildInsideTheToolbox() {
    return section(classes: "se-toolbox-section", [
      const h2(classes: "se-section-heading", [Component.text("Inside the toolbox")]),
      const p(classes: "se-toolbox-intro", [
        Component.text("Super Editor is more than just one big editor. It's a full toolbox!"),
      ]),
      _buildToolBlock(
        title: "SuperTextField",
        paragraphs: const [
          "SuperTextField is a custom implementation of a text field based on the same philosophy as Super Editor.",
        ],
        demo: const SuperTextFieldDemoEmbed(),
      ),
      _buildToolBlock(
        title: "SelectableText",
        paragraphs: const [
          "Super Editor includes a SelectableText widget built from the ground up. Instead of building gesture detection into SelectableText, we provide all the painting abilities, and you hook up whatever gestures you'd like. This makes Super Editor's SelectableText fundamentally different and more composable than Flutter's SelectableText.",
          "Super Editor's text editor and SuperTextField are both based on this implementation of SelectableText",
          "In this example, we paint text with a selection, but no gestures are hooked up at all. If you can select text with code then you can select text any way you choose.",
        ],
        demo: const SelectableTextDemoEmbed(),
      ),
      _buildToolBlock(
        title: "AttributedText",
        paragraphs: const [
          'At the heart of everything in Super Editor is AttributedText, a representation of text along with any number of "attributions". These attributions can represent styles, like bold and italics, or more complicated things like links.',
          "The closest thing that Flutter offers to Super Editor's AttributedText is TextSpans, which are used for applying partial styles to text. But TextSpans include rendering-specific references, and they don't support overlapping spans. AttributedText has nothing to do with rendering, and it allows you to have as many overlapping spans as you'd like.",
        ],
        demo: const AttributedTextDemoEmbed(),
      ),
    ]);
  }

  Component _buildToolBlock({
    required String title,
    required List<String> paragraphs,
    required Component demo,
  }) {
    return article(classes: "se-tool-block", [
      h3(classes: "se-tool-title", [Component.text(title)]),
      for (final copy in paragraphs) p(classes: "se-tool-desc", [Component.text(copy)]),
      div(classes: "se-tool-demo-wrap", [demo]),
    ]);
  }

  Component _buildCallToAction() {
    return const section(classes: "se-cta-section", [
      h2(classes: "se-cta-heading", [Component.text("Get started with SuperEditor")]),
      a(
        href: "https://github.com/Flutter-Bounty-Hunters/super_editor/blob/main/packages/super_editor/README.md",
        target: Target.blank,
        classes: "se-cta-btn",
        attributes: {"rel": "noopener noreferrer"},
        [Component.text("Documentation")],
      ),
    ]);
  }

  Component _buildFooter() {
    return const footer(classes: "se-footer", [
      div(classes: "se-footer-left", [
        p(classes: "se-footer-heading", [Component.text("Sponsored by the Superlist Team")]),
        p(classes: "se-footer-copy", [
          Component.text(
            "Superlist is building a new task manager for individuals and teams and we're doing it all in Flutter. ",
          ),
          a(
            href: "https://superlist.recruitee.com",
            target: Target.blank,
            classes: "se-footer-join-link",
            attributes: {"rel": "noopener noreferrer"},
            [Component.text("Join us")],
          ),
        ]),
      ]),
      div(classes: "se-footer-right", [
        p(classes: "se-footer-right-heading", [Component.text("Keep up to date:")]),
        a(
          href: "https://superlist.com",
          target: Target.blank,
          classes: "se-footer-link",
          attributes: {"rel": "noopener noreferrer"},
          [Component.text("Superlist.com")],
        ),
        a(
          href: "https://twitter.com/SuperlistHQ",
          target: Target.blank,
          classes: "se-footer-link",
          attributes: {"rel": "noopener noreferrer"},
          [Component.text("Twitter")],
        ),
      ]),
    ]);
  }
}
