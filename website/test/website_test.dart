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
import "package:website/homepage/home_data.dart";
import "package:website/homepage/home_header.dart";
import "package:website/homepage/home_hero_showcase.dart";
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
    testComponents("renders all revamped sections, 8 clones, and verified media", (tester) {
      tester.pumpComponent(const HomePage());

      expect(find.text("Flutter Document Editing Toolkit"), findsOneComponent);
      expect(find.text("Build any editor or composer in Flutter."), findsOneComponent);
      expect(
        find.text(
          "From desktop editors and AI composers, to mobile readers and chat—ship great rich text experiences with Flutter, across desktop, tablet, and phone.",
        ),
        findsOneComponent,
      );
      expect(find.text("Created by"), findsOneComponent);
      expect(find.text("Matt Carroll (SuperDeclarative!)"), findsOneComponent);
      expect(
        find.byElementPredicate(
          (element) =>
              element.component is a &&
              (element.component as a).href == "https://superdeclarative.com" &&
              (element.component as a).classes == "se-hero-byline-link",
        ),
        findsOneComponent,
      );
      expect(
        find.byElementPredicate(
          (element) =>
              element.component is img &&
              (element.component as img).src == "/images/matt_carroll_avatar.png" &&
              (element.component as img).classes == "se-hero-byline-avatar",
        ),
        findsOneComponent,
      );
      expect(File("web/images/matt_carroll_avatar.png").existsSync(), isTrue);
      expect(find.text("See the clones"), findsNothing);
      expect(find.text("Read the docs"), findsNothing);
      expect(find.text("Pure Flutter"), findsOneComponent);
      expect(find.text("All Platforms"), findsOneComponent);
      expect(find.text("All Use-Cases"), findsOneComponent);
      expect(find.text("Production Ready"), findsOneComponent);
      expect(find.text("Used by companies that ship"), findsOneComponent);
      expect(find.text("THE PROOF IS IN THE CLONE"), findsOneComponent);
      expect(find.text("Build how your designers speak."), findsOneComponent);
      expect(
        find.text(
          "Have you ever noticed how Product Managers design composers? They never start from scratch.",
        ),
        findsOneComponent,
      );
      expect(
        find.text(
          'Product Managers say things like "I want rich text styles like Slack, with the toolbar from Discord, and a bottom sheet like Antigravity".',
        ),
        findsOneComponent,
      );
      expect(
        find.text(
          "We built clones of popular rich text apps so that you know Super Editor can do what your designers request - match pieces of popular apps.",
        ),
        findsOneComponent,
      );
      expect(
        find.byElementPredicate(
          (element) => element.component is article && (element.component as article).classes == "se-flagship-row",
        ),
        findsNComponents(2),
      );
      expect(
        find.byElementPredicate(
          (element) =>
              element.component is article &&
              (element.component as article).classes == "se-flagship-row se-flagship-row-reverse",
        ),
        findsNComponents(2),
      );
      expect(find.text("YOUR BEST OPTION"), findsOneComponent);
      expect(find.text("Why Super Editor? Why not some other package?"), findsOneComponent);
      expect(
        find.text(
          "Super Editor is the most versatile and complete solution on Pub for building custom document editors, readers, and chat composers.",
        ),
        findsOneComponent,
      );
      expect(
        find.text(
          "Other packages will force you into their UI, or provide just a single tool, or worst of all, inject a WebView into your beautiful Flutter app.",
        ),
        findsOneComponent,
      );
      expect(find.text("Portable Editor"), findsOneComponent);
      expect(
        find.text("The editor exists on its own. Bring any controls and frame you want."),
        findsOneComponent,
      );
      expect(find.text("Desktop, Tablet & Phone"), findsOneComponent);
      expect(
        find.text("Automatic adjustments for desktop vs mobile, and Android vs iOS."),
        findsOneComponent,
      );
      expect(find.text("Pure Flutter. No WebViews."), findsOneComponent);
      expect(find.text("Your App UI"), findsOneComponent);
      expect(find.text("SuperEditor"), findsComponents);
      expect(find.text("Flutter"), findsOneComponent);
      expect(find.textContaining("Pure Dart"), findsNothing);
      expect(find.textContaining("pure-Dart"), findsNothing);
      expect(find.text("PROVEN IN PRODUCTION"), findsOneComponent);
      expect(find.text("Trusted by great Flutter teams."), findsOneComponent);
      expect(find.text("ClickUp"), findsOneComponent);
      expect(find.text("Superlist"), findsOneComponent);
      expect(find.text("Clearful"), findsOneComponent);
      expect(find.text("50+"), findsOneComponent);
      expect(find.text("GitHub Contributors"), findsOneComponent);
      expect(find.text("1.9k+"), findsOneComponent);
      expect(find.text("GitHub Stars"), findsOneComponent);
      expect(find.text("16.9k+"), findsOneComponent);
      expect(find.text("Monthly Pub Downloads"), findsOneComponent);
      expect(find.text("Simple to drop in. Ready when requirements grow."), findsNothing);
      expect(find.textContaining("first adopter"), findsOneComponent);
      expect(find.text("First Adopter"), findsNothing);
      expect(find.text("Mobile Writing"), findsNothing);
      expect(find.text("Production Flutter Scale"), findsNothing);
      expect(find.text("Quill Delta Interop"), findsNothing);
      expect(find.text("Mobile IME Hardening"), findsNothing);
      expect(find.textContaining("initiated"), findsNothing);
      expect(find.textContaining("Original Creator"), findsNothing);
      expect(find.textContaining("Funder"), findsNothing);
      expect(find.textContaining("Funded"), findsNothing);
      expect(find.textContaining("funded"), findsNothing);
      expect(find.textContaining("Sponsored"), findsNothing);
      expect(File("web${HomeCatalog.featuredCompany.logoSrc}").existsSync(), isTrue);
      for (final company in HomeCatalog.partnerCompanies) {
        expect(File("web${company.logoSrc}").existsSync(), isTrue, reason: "Missing web${company.logoSrc}");
      }
      for (final avatar in HomeCatalog.contributorAvatars) {
        expect(File("web${avatar.src}").existsSync(), isTrue, reason: "Missing web${avatar.src}");
      }
      expect(find.text("Well engineered, with zero ceiling."), findsNothing);
      expect(find.text("GITHUB SPONSORS"), findsOneComponent);
      expect(find.text("Sponsor Super Editor on GitHub."), findsOneComponent);
      expect(
        find.text(
          "Super Editor is free and MIT-licensed. Support me on GitHub so I can continue to bring modern text editing to Flutter apps.",
        ),
        findsOneComponent,
      );
      expect(find.text("Matt Carroll"), findsOneComponent);
      expect(find.text("@matthew-carroll"), findsOneComponent);
      expect(find.text("Sponsor on GitHub"), findsOneComponent);
      expect(find.textContaining("If Super Editor powers"), findsNothing);
      expect(find.textContaining("render objects"), findsNothing);
      expect(find.textContaining("cross-layer overlays"), findsNothing);
      expect(
        find.byElementPredicate(
          (element) =>
              element.component is a &&
              (element.component as a).href == "https://github.com/matthew-carroll" &&
              (element.component as a).classes == "se-sponsor-handle",
        ),
        findsOneComponent,
      );
      expect(
        find.byElementPredicate(
          (element) =>
              element.component is a &&
              (element.component as a).href == "https://github.com/sponsors/matthew-carroll" &&
              (element.component as a).classes == "se-btn se-btn-sponsor",
        ),
        findsOneComponent,
      );
      expect(find.text("Flutter & Platform Compatibility"), findsNothing);
      expect(find.text("Bug Fixes & IME Reliability"), findsNothing);
      expect(find.text("Active Maintenance"), findsNothing);
      for (final tier in HomeCatalog.sponsorTiers) {
        expect(find.text(tier.label), findsOneComponent);
      }
      expect(find.text("Add in seconds. Free forever."), findsOneComponent);

      for (final clone in HomeCatalog.flagshipClones) {
        expect(find.text(clone.displayTitle), findsOneComponent);
        expect(File("web/${clone.videoUrl}").existsSync(), isTrue, reason: "Missing web/${clone.videoUrl}");
      }
      for (final clone in HomeCatalog.secondaryClones) {
        expect(find.text(clone.displayTitle), findsOneComponent);
        expect(File("web${clone.imageSrc}").existsSync(), isTrue, reason: "Missing web${clone.imageSrc}");
      }

      expect(find.text("Other clones of popular apps"), findsOneComponent);
      expect(find.text("Same Flutter core. Completely different products."), findsNothing);
      expect(find.text("Clone"), findsNothing);
      expect(find.text("Issues & Discussions"), findsNothing);
      expect(find.tag("video"), findsNComponents(4));
      expect(File("web/super_editor_favicon.svg").existsSync(), isTrue);
      expect(File("web/styles/home.css").existsSync(), isTrue);
    });

    testComponents("renders unified hero paper composition without selectable tabs", (tester) {
      tester.pumpComponent(const HomeHeroShowcase());

      expect(find.tag("button"), findsNothing);
      expect(find.text("Autumn Launch Brief"), findsOneComponent);
      expect(find.text("AI Composer"), findsOneComponent);
      expect(find.text("Chat Composer"), findsOneComponent);
      expect(find.text("Mobile Chat"), findsOneComponent);
      expect(find.text("Document Viewer"), findsNothing);
    });

    testComponents("toggles mobile drawer in HomeHeader", (tester) async {
      tester.pumpComponent(const HomeHeader());

      expect(find.text("Proven Ability"), findsComponents);
      expect(find.text("Clones"), findsNothing);
      expect(find.text("Why Super Editor?"), findsComponents);
      expect(find.text("Capabilities"), findsNothing);
      expect(find.text("Trusted By"), findsComponents);
      expect(find.text("Sponsor"), findsComponents);
      expect(find.text("Get Started"), findsNComponents(2));
      expect(find.text("Pub"), findsComponents);
      expect(find.text("Docs"), findsComponents);
      expect(find.text("Architecture"), findsNothing);
      expect(
        find.byElementPredicate(
          (element) =>
              element.component is a &&
              (element.component as a).href == "https://pub.dev/packages/super_editor" &&
              (element.component as a).classes == "se-header-cta",
        ),
        findsOneComponent,
      );
      expect(
        find.byElementPredicate(
          (element) =>
              element.component is a &&
              (element.component as a).href == "#get-started" &&
              (element.component as a).classes == "se-nav-link",
        ),
        findsNComponents(2),
      );
      expect(
        find.byElementPredicate(
          (element) =>
              element.component is a &&
              (element.component as a).href == "https://pub.dev/documentation/super_editor/latest/" &&
              (element.component as a).classes == "se-ghost-link",
        ),
        findsOneComponent,
      );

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
