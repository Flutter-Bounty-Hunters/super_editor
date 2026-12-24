import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/super_messenger/super_messenger_ancillary.dart";
import "package:website/super_messenger/super_messenger_feature_section.dart";
import "package:website/super_messenger/super_messenger_features_data.dart";
import "package:website/super_messenger/super_messenger_header.dart";
import "package:website/super_messenger/super_messenger_hero.dart";

/// Marketing showcase webpage for Super Messenger ("Conversations that feel alive."),
/// an expressive messaging experience built with Flutter and Super Editor.
class SuperMessengerPage extends StatelessComponent {
  static const routeName = "/super-messenger";

  const SuperMessengerPage({super.key});

  @override
  Component build(BuildContext context) {
    return div(id: "top", classes: "sm-page", [
      const Document.head(
        title: "Super Messenger — Conversations that feel alive.",
        meta: {
          "description":
              "Style words with motion, react with expressive badges, run live group polls, "
              "and send full-screen celebrations—all in one mobile chat built with Flutter and Super Editor.",
        },
        children: [
          link(
            id: "site-favicon",
            rel: "icon",
            type: "image/svg+xml",
            href: "/super_messenger_favicon.svg",
          ),
          link(rel: "stylesheet", href: "/styles/super_messenger.css"),
        ],
      ),
      const SuperMessengerHeader(),
      main_([
        const SuperMessengerHero(),
        const SuperMessengerFeaturesIntro(),
        for (var c = 0; c < SuperMessengerCatalog.chapters.length; c++)
          SuperMessengerChapterSection(
            chapter: SuperMessengerCatalog.chapters[c],
            chapterIndex: c,
          ),
        const SuperMessengerHighlightsSection(),
        const SuperMessengerSuperEditorSection(),
      ]),
      const SuperMessengerFooter(),
    ]);
  }
}
