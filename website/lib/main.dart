import "package:flutter_web_plugins/flutter_web_plugins.dart";
import "package:material_ui/material_ui.dart";
import "package:website/amber/amber_page.dart";
import "package:website/byline/byline_page.dart";
import "package:website/elemental/elemental_page.dart";
import "package:website/elephant/elephant_page.dart";
import "package:website/feather/feather_page.dart";
import "package:website/homepage/home_page.dart";
import "package:website/spindle/spindle_page.dart";
import "package:website/super_docs/super_docs_page.dart";
import "package:website/super_messenger/super_messenger_page.dart";

void main() {
  setUrlStrategy(PathUrlStrategy());
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "SuperEditor - A supercharged rich text editor for Flutter",
      theme: ThemeData(primarySwatch: Colors.blue, fontFamily: "Aeonik"),
      onGenerateInitialRoutes: (initialRoute) => [
        _buildRoute(RouteSettings(name: initialRoute)),
      ],
      onGenerateRoute: _buildRoute,
    );
  }

  Route<void> _buildRoute(RouteSettings settings) {
    final normalizedPath = (settings.name ?? "/").replaceAll(RegExp(r"/+$"), "");
    if (normalizedPath == ElephantPage.routeName) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ElephantPage(),
      );
    }
    if (normalizedPath == AmberPage.routeName) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AmberPage(),
      );
    }
    if (normalizedPath == BylinePage.routeName) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BylinePage(),
      );
    }
    if (normalizedPath == SuperDocsPage.routeName) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SuperDocsPage(),
      );
    }
    if (normalizedPath == FeatherPage.routeName) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FeatherPage(),
      );
    }
    if (normalizedPath == SpindlePage.routeName) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SpindlePage(),
      );
    }
    if (normalizedPath == SuperMessengerPage.routeName) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SuperMessengerPage(),
      );
    }
    if (normalizedPath == ElementalPage.routeName) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ElementalPage(),
      );
    }

    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => const HomePage(),
    );
  }
}
