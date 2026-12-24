import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/spindle/spindle_features_data.dart";
import "package:website/spindle/spindle_header.dart";
import "package:website/spindle/spindle_sections.dart";

/// Standalone responsive marketing showcase page for Spindle (`/spindle`).
class SpindlePage extends StatelessComponent {
  static const routeName = "/spindle";

  const SpindlePage({super.key});

  @override
  Component build(BuildContext context) {
    return Component.fragment([
      const Document.head(
        title: "Spindle — Where every team conversation moves in sync.",
        meta: {
          "description":
              "Spindle brings channels, threads, rich formatting, tables, and live link previews together in one fast workspace—built with Flutter and Super Editor.",
        },
        children: [
          link(
            id: "site-favicon",
            rel: "icon",
            type: "image/svg+xml",
            href: "/spindle_favicon.svg",
          ),
          link(rel: "stylesheet", href: "/styles/spindle.css"),
        ],
      ),
      div(classes: "sp-page", [
        const SpindleHeader(),
        main_(classes: "sp-main", [
          const SpindleHero(),
          const SpindleFeaturesIntro(),
          for (var i = 0; i < SpindleCatalog.chapters.length; i++)
            SpindleFeatureChapterSection(
              chapter: SpindleCatalog.chapters[i],
              chapterIndex: i,
            ),
          const SpindleHighlightsSection(),
          const SpindleSuperEditorSection(),
        ]),
        const SpindleFooter(),
      ]),
    ]);
  }
}
