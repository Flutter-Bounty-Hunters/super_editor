import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/amber/amber_ancillary.dart";
import "package:website/amber/amber_feature_section.dart";
import "package:website/amber/amber_features_data.dart";
import "package:website/amber/amber_header.dart";
import "package:website/amber/amber_hero.dart";

/// Marketing showcase webpage for Amber, a connected Markdown knowledge base
/// built on Super Editor for Flutter.
class AmberPage extends StatelessComponent {
  static const routeName = "/amber";

  const AmberPage({super.key});

  @override
  Component build(BuildContext context) {
    return Component.fragment([
      const Document.head(
        title: "Amber — Store your brain",
        meta: {
          "description":
              "Capture fleeting thoughts and connected ideas in Amber—a dark-mode Markdown knowledge base built with Flutter and Super Editor.",
        },
        children: [
          link(
            id: "site-favicon",
            rel: "icon",
            type: "image/svg+xml",
            href: "/amber_favicon.svg",
          ),
          link(
            rel: "stylesheet",
            href: "/styles/amber.css",
          ),
        ],
      ),
      div(id: "top", classes: "am-page", [
        const AmberHeader(),
        main_(classes: "am-main", [
          const AmberHero(),
          const AmberFeaturesIntro(),
          for (var c = 0; c < AmberCatalog.chapters.length; c++)
            AmberChapterSection(
              chapter: AmberCatalog.chapters[c],
              chapterIndex: c,
            ),
          const AmberHighlightsSection(),
          const AmberSuperEditorSection(),
        ]),
        const AmberFooter(),
      ]),
    ]);
  }
}
