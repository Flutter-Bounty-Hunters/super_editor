import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/elephant/elephant_ancillary.dart";
import "package:website/elephant/elephant_feature_section.dart";
import "package:website/elephant/elephant_features_data.dart";
import "package:website/elephant/elephant_header.dart";
import "package:website/elephant/elephant_hero.dart";

/// Marketing showcase webpage for the Elephant Markdown notes clone,
/// built on Super Editor for Flutter.
class ElephantPage extends StatelessComponent {
  static const routeName = "/elephant";

  const ElephantPage({super.key});

  @override
  Component build(BuildContext context) {
    var globalFeatureIndex = 0;

    return Component.fragment([
      const Document.head(
        title: "Elephant — Markdown Notes Built with Super Editor",
        meta: {
          "description":
              "Elephant is a serene, native-feeling Markdown notes editor built with Flutter and Super Editor—featuring live syntax reveal, tables, callouts, folding, and inline previews.",
        },
        children: [
          link(
            id: "site-favicon",
            rel: "icon",
            type: "image/svg+xml",
            href: "/elephant_favicon.svg",
          ),
          link(
            rel: "stylesheet",
            href: "/styles/elephant.css",
          ),
        ],
      ),
      div(id: "top", classes: "el-page", [
        const ElephantHeader(),
        main_(classes: "el-main", [
          const ElephantHero(),
          const ElephantFeaturesIntro(),
          for (var c = 0; c < ElephantCatalog.chapters.length; c++) ...[
            ElephantChapterHeader(
              chapter: ElephantCatalog.chapters[c],
              chapterIndex: c,
            ),
            for (final feature in ElephantCatalog.chapters[c].features)
              ElephantFeatureRow(
                feature: feature,
                videoOnLeft: (globalFeatureIndex++).isOdd,
              ),
          ],
          const div(classes: "el-pre-hood-spacer", []),
          const ElephantUnderTheHoodSection(),
          const ElephantWhySuperEditorSection(),
        ]),
        const ElephantFooter(),
      ]),
    ]);
  }
}
