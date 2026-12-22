import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/feather/feather_features_data.dart";
import "package:website/feather/feather_header.dart";
import "package:website/feather/feather_sections.dart";

/// Marketing showcase webpage for Feather ("Your feather-light rich text editor."),
/// a structured rich text editor built with Flutter and Super Editor.
class FeatherPage extends StatelessComponent {
  static const routeName = "/feather";

  const FeatherPage({super.key});

  @override
  Component build(BuildContext context) {
    return Component.fragment([
      const Document.head(
        title: "Feather — Your feather-light rich text editor.",
        meta: {
          "description":
              "A fast, structured rich text editor for prose, checklists, code, math, media, and tables—built with Flutter and Super Editor.",
        },
        children: [
          link(
            id: "site-favicon",
            rel: "icon",
            type: "image/svg+xml",
            href: "/feather_favicon.svg",
          ),
          link(rel: "stylesheet", href: "/styles/feather.css"),
        ],
      ),
      div(classes: "ft-page", [
        const FeatherHeader(),
        main_(classes: "ft-main", [
          const FeatherHero(),
          const FeatherFeaturesIntro(),
          for (var c = 0; c < FeatherCatalog.chapters.length; c++)
            FeatherChapterSection(
              chapter: FeatherCatalog.chapters[c],
              chapterIndex: c,
            ),
          const FeatherHighlightsSection(),
          const FeatherSuperEditorSection(),
        ]),
        const FeatherFooter(),
      ]),
    ]);
  }
}
