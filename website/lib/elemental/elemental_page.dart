import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/elemental/elemental_ancillary.dart";
import "package:website/elemental/elemental_feature_section.dart";
import "package:website/elemental/elemental_features_data.dart";
import "package:website/elemental/elemental_header.dart";
import "package:website/elemental/elemental_hero.dart";

/// Marketing showcase webpage for Elemental, an agentic coding workspace
/// built on Super Editor for Flutter.
class ElementalPage extends StatelessComponent {
  static const routeName = "/elemental";

  const ElementalPage({super.key});

  @override
  Component build(BuildContext context) {
    return div(id: "top", classes: "eg-page", [
      const Document.head(
        title: "Elemental — Master every element of agentic coding",
        meta: {
          "description":
              "Elemental unites an @-aware prompt composer, live Markdown artifacts, "
              "and inline diff reviews in one distraction-free desktop workspace built with Flutter and Super Editor.",
        },
        children: [
          link(
            id: "site-favicon",
            rel: "icon",
            type: "image/svg+xml",
            href: "/elemental_favicon.svg",
          ),
          link(rel: "stylesheet", href: "/styles/elemental.css"),
        ],
      ),
      const ElementalHeader(),
      main_([
        const ElementalHero(),
        const ElementalFeaturesIntro(),
        for (var c = 0; c < ElementalCatalog.chapters.length; c++)
          ElementalChapterSection(
            chapter: ElementalCatalog.chapters[c],
            chapterIndex: c,
          ),
        const ElementalHighlightsSection(),
        const ElementalSuperEditorSection(),
      ]),
      const ElementalFooter(),
    ]);
  }
}
