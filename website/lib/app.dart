import "package:jaspr/jaspr.dart";
import "package:jaspr_router/jaspr_router.dart";
import "package:website/amber/amber_page.dart";
import "package:website/byline/byline_page.dart";
import "package:website/elemental/elemental_page.dart";
import "package:website/elephant/elephant_page.dart";
import "package:website/feather/feather_page.dart";
import "package:website/homepage/home_page.dart";
import "package:website/spindle/spindle_page.dart";
import "package:website/super_docs/super_docs_page.dart";
import "package:website/super_messenger/super_messenger_page.dart";

/// Root Jaspr router wiring the Super Editor homepage and all 8 clone showcase pages.
class App extends StatelessComponent {
  const App({super.key});

  @override
  Component build(BuildContext context) {
    return Router(
      routes: [
        Route(
          path: HomePage.routeName,
          title: "SuperEditor - A supercharged rich text editor for Flutter",
          builder: (context, state) => const HomePage(),
        ),
        Route(
          path: ElephantPage.routeName,
          title: "Elephant — Markdown Notes Built with Super Editor",
          builder: (context, state) => const ElephantPage(),
        ),
        Route(
          path: AmberPage.routeName,
          title: "Amber — Store your brain",
          builder: (context, state) => const AmberPage(),
        ),
        Route(
          path: BylinePage.routeName,
          title: "Byline — Premium independent publishing",
          builder: (context, state) => const BylinePage(),
        ),
        Route(
          path: SuperDocsPage.routeName,
          title: "Super Docs — Documents built to think together.",
          builder: (context, state) => const SuperDocsPage(),
        ),
        Route(
          path: FeatherPage.routeName,
          title: "Feather — Your feather-light rich text editor.",
          builder: (context, state) => const FeatherPage(),
        ),
        Route(
          path: SpindlePage.routeName,
          title: "Spindle — Where every team conversation moves in sync.",
          builder: (context, state) => const SpindlePage(),
        ),
        Route(
          path: SuperMessengerPage.routeName,
          title: "Super Messenger — Conversations that feel alive.",
          builder: (context, state) => const SuperMessengerPage(),
        ),
        Route(
          path: ElementalPage.routeName,
          title: "Elemental — Master every element of agentic coding",
          builder: (context, state) => const ElementalPage(),
        ),
      ],
    );
  }
}
