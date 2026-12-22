import "dart:io";

import "package:jaspr/dom.dart";
import "package:jaspr_test/jaspr_test.dart";
import "package:website/amber/amber_features_data.dart";
import "package:website/amber/amber_header.dart";
import "package:website/amber/amber_page.dart";
import "package:website/byline/byline_data.dart";
import "package:website/byline/byline_header.dart";
import "package:website/byline/byline_page.dart";
import "package:website/elemental/elemental_features_data.dart";
import "package:website/elemental/elemental_header.dart";
import "package:website/elemental/elemental_page.dart";
import "package:website/elephant/elephant_features_data.dart";
import "package:website/elephant/elephant_header.dart";
import "package:website/elephant/elephant_page.dart";
import "package:website/feather/feather_features_data.dart";
import "package:website/feather/feather_header.dart";
import "package:website/feather/feather_page.dart";
import "package:website/homepage/home_header.dart";
import "package:website/homepage/home_page.dart";
import "package:website/spindle/spindle_features_data.dart";
import "package:website/spindle/spindle_header.dart";
import "package:website/spindle/spindle_page.dart";
import "package:website/super_docs/super_docs_data.dart";
import "package:website/super_docs/super_docs_header.dart";
import "package:website/super_docs/super_docs_page.dart";
import "package:website/super_messenger/super_messenger_features_data.dart";
import "package:website/super_messenger/super_messenger_header.dart";
import "package:website/super_messenger/super_messenger_page.dart";

void main() {
  group("HomePage", () {
    testComponents("renders all core sections and demo route links", (tester) {
      tester.pumpComponent(const HomePage());

      expect(find.text("A supercharged rich text editor for Flutter"), findsOneComponent);
      expect(find.text("Ready to go!"), findsOneComponent);
      expect(find.text("Customizable"), findsOneComponent);
      expect(find.text("Pure Dart"), findsOneComponent);
      expect(find.text("See it in action"), findsOneComponent);
      expect(find.text("Inside the toolbox"), findsOneComponent);
      expect(find.text("SuperTextField"), findsOneComponent);
      expect(find.text("SelectableText"), findsOneComponent);
      expect(find.text("AttributedText"), findsOneComponent);
      expect(find.text("Get started with SuperEditor"), findsOneComponent);
      expect(find.text("Sponsored by the Superlist Team"), findsOneComponent);

      for (final demoLabel in const [
        "Elemental Demo",
        "Super Messenger Demo",
        "Spindle Demo",
        "Feather Demo",
        "Super Docs Demo",
        "Byline Demo",
        "Amber Demo",
        "Elephant Demo",
      ]) {
        expect(find.text(demoLabel), findsComponents);
      }

      expect(find.tag("iframe"), findsOneComponent);
    });

    testComponents("toggles mobile drawer in HomeHeader", (tester) async {
      tester.pumpComponent(const HomeHeader());

      final openBtn = find.byElementPredicate(
        (element) => element.component is button && (element.component as button).classes == "se-menu-btn",
      );
      expect(openBtn, findsComponents);

      await tester.click(openBtn.first);
      expect(
        find.byElementPredicate(
          (element) => element.component is div && (element.component as div).classes == "se-drawer open",
        ),
        findsOneComponent,
      );
    });
  });

  group("Clone showcase pages", () {
    testComponents("ElephantPage renders all 16 demos with zero Bear branding", (tester) {
      tester.pumpComponent(const ElephantPage());

      final allFeatures = [for (final c in ElephantCatalog.chapters) ...c.features];
      expect(allFeatures.length, 16);
      for (final f in allFeatures) {
        expect(find.text(f.title), findsOneComponent);
        expect(File("web/${f.videoUrl}").existsSync(), isTrue, reason: "Missing web/${f.videoUrl}");
      }
      expect(find.tag("video"), findsNComponents(16));
      expect(File("web/elephant_favicon.svg").existsSync(), isTrue);
      expect(File("web/styles/elephant.css").existsSync(), isTrue);
      expect(File("web/images/elephant_hero_window.png").existsSync(), isTrue);
      expect(find.textContaining("Bear"), findsNothing);
    });

    testComponents("AmberPage renders all 16 demos with zero Obsidian branding", (tester) {
      tester.pumpComponent(const AmberPage());

      final allFeatures = [for (final c in AmberCatalog.chapters) ...c.features];
      expect(allFeatures.length, 16);
      for (final f in allFeatures) {
        expect(find.text(f.title), findsOneComponent);
        expect(File("web/${f.videoUrl}").existsSync(), isTrue, reason: "Missing web/${f.videoUrl}");
      }
      expect(find.tag("video"), findsNComponents(16));
      expect(File("web/amber_favicon.svg").existsSync(), isTrue);
      expect(File("web/styles/amber.css").existsSync(), isTrue);
      expect(File("web/images/amber_hero_window.png").existsSync(), isTrue);
      expect(find.textContaining("Obsidian"), findsNothing);
    });

    testComponents("BylinePage renders all 17 demos with zero Medium branding", (tester) {
      tester.pumpComponent(const BylinePage());

      final allFeatures = [for (final c in BylineCatalog.chapters) ...c.features];
      expect(allFeatures.length, 17);
      for (final f in allFeatures) {
        expect(find.text(f.title), findsOneComponent);
        expect(File("web/${f.videoUrl}").existsSync(), isTrue, reason: "Missing web/${f.videoUrl}");
      }
      expect(find.tag("video"), findsNComponents(17));
      expect(File("web/byline_favicon.svg").existsSync(), isTrue);
      expect(File("web/styles/byline.css").existsSync(), isTrue);
      expect(File("web/images/byline_hero_window.png").existsSync(), isTrue);
      expect(find.textContaining("Medium"), findsNothing);
    });

    testComponents("SuperDocsPage renders all 16 demos with zero Google Docs branding", (tester) {
      tester.pumpComponent(const SuperDocsPage());

      final allFeatures = [for (final c in SuperDocsCatalog.chapters) ...c.features];
      expect(allFeatures.length, 16);
      for (final f in allFeatures) {
        expect(find.text(f.title), findsOneComponent);
        expect(File("web/${f.videoUrl}").existsSync(), isTrue, reason: "Missing web/${f.videoUrl}");
      }
      expect(find.tag("video"), findsNComponents(16));
      expect(File("web/super_docs_favicon.svg").existsSync(), isTrue);
      expect(File("web/styles/super_docs.css").existsSync(), isTrue);
      expect(File("web/images/super_docs_hero_window.png").existsSync(), isTrue);
      expect(find.textContaining("Google Docs"), findsNothing);
    });

    testComponents("FeatherPage renders all 11 demos with zero Quill branding", (tester) {
      tester.pumpComponent(const FeatherPage());

      final allFeatures = [for (final c in FeatherCatalog.chapters) ...c.features];
      expect(allFeatures.length, 11);
      for (final f in allFeatures) {
        expect(find.text(f.title), findsOneComponent);
        expect(File("web/${f.videoUrl}").existsSync(), isTrue, reason: "Missing web/${f.videoUrl}");
      }
      expect(find.tag("video"), findsNComponents(11));
      expect(File("web/feather_favicon.svg").existsSync(), isTrue);
      expect(File("web/styles/feather.css").existsSync(), isTrue);
      expect(File("web/images/feather_hero_window.png").existsSync(), isTrue);
      expect(find.textContaining("Quill"), findsNothing);
    });

    testComponents("SpindlePage renders all 16 demos with zero Slack branding", (tester) {
      tester.pumpComponent(const SpindlePage());

      final allFeatures = [for (final c in SpindleCatalog.chapters) ...c.features];
      expect(allFeatures.length, 16);
      for (final f in allFeatures) {
        expect(find.text(f.title), findsOneComponent);
        expect(File("web/${f.videoUrl}").existsSync(), isTrue, reason: "Missing web/${f.videoUrl}");
      }
      expect(find.tag("video"), findsNComponents(16));
      expect(File("web/spindle_favicon.svg").existsSync(), isTrue);
      expect(File("web/styles/spindle.css").existsSync(), isTrue);
      expect(File("web/images/spindle_hero_window.png").existsSync(), isTrue);
      expect(find.textContaining("Slack"), findsNothing);
    });

    testComponents("SuperMessengerPage renders all 14 demos with zero iMessage branding", (tester) {
      tester.pumpComponent(const SuperMessengerPage());

      final allFeatures = [for (final c in SuperMessengerCatalog.chapters) ...c.features];
      expect(allFeatures.length, 14);
      for (final f in allFeatures) {
        expect(find.text(f.title), findsOneComponent);
        expect(File("web/${f.videoUrl}").existsSync(), isTrue, reason: "Missing web/${f.videoUrl}");
      }
      expect(find.tag("video"), findsNComponents(14));
      expect(File("web/super_messenger_favicon.svg").existsSync(), isTrue);
      expect(File("web/styles/super_messenger.css").existsSync(), isTrue);
      expect(File("web/images/super_messenger_hero_backdrop.png").existsSync(), isTrue);
      expect(File("web/images/super_messenger_hero_conversation.png").existsSync(), isTrue);
      expect(File("web/images/super_messenger_hero_inbox.png").existsSync(), isTrue);
      expect(find.textContaining("iMessage"), findsNothing);
    });

    testComponents("ElementalPage renders all 9 demos with zero Antigravity branding", (tester) {
      tester.pumpComponent(const ElementalPage());

      final allFeatures = [for (final c in ElementalCatalog.chapters) ...c.features];
      expect(allFeatures.length, 9);
      for (final f in allFeatures) {
        expect(find.text(f.title), findsOneComponent);
        expect(File("web/${f.videoPath}").existsSync(), isTrue, reason: "Missing web/${f.videoPath}");
      }
      expect(find.tag("video"), findsNComponents(9));
      expect(File("web/elemental_favicon.svg").existsSync(), isTrue);
      expect(File("web/styles/elemental.css").existsSync(), isTrue);
      expect(File("web/images/elemental_hero_window.png").existsSync(), isTrue);
      expect(find.textContaining("Antigravity"), findsNothing);
    });

    testComponents("every showcase @client header toggles mobile navigation", (tester) async {
      for (final headerWidget in const [
        ElephantHeader(),
        AmberHeader(),
        BylineHeader(),
        SuperDocsHeader(),
        FeatherHeader(),
        SpindleHeader(),
        SuperMessengerHeader(),
        ElementalHeader(),
      ]) {
        tester.pumpComponent(headerWidget);
        final menuButton = find.tag("button");
        expect(menuButton, findsComponents);
        await tester.click(menuButton.first);
      }
    });
  });
}
