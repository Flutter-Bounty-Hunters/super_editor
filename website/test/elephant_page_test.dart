import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:website/elephant/elephant_features_data.dart";
import "package:website/elephant/elephant_header.dart";
import "package:website/elephant/elephant_logo.dart";
import "package:website/elephant/elephant_page.dart";
import "package:website/elephant/elephant_theme.dart";

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadSnapshotFonts();
  });

  void setViewport(WidgetTester tester, Size size) {
    tester.view
      ..devicePixelRatio = 1.0
      ..physicalSize = size;
    addTearDown(tester.view.reset);
  }

  testWidgets("renders ElephantPage cleanly on desktop with all 16 features and no Bear branding", (tester) async {
    setViewport(tester, const Size(1440, 960));

    await tester.pumpWidget(
      const MaterialApp(
        home: ElephantPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Hero headline, desktop nav links & full clone app window screenshot
    expect(find.text("Elephant"), findsWidgets);
    expect(find.text("Try Super Editor"), findsOneWidget);
    expect(find.byKey(const Key("elephant_hero_window_screenshot")), findsOneWidget);

    // Verify removed hero buttons, badges, toolbar chip, and comparison header stay absent
    expect(find.text("Explore All 16 Features ↓"), findsNothing);
    expect(find.text("16 Native-Feel Demos"), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ElephantHeader),
        matching: find.text("Super Editor"),
      ),
      findsNothing,
    );
    expect(find.text("Start simple. Scale without ceilings."), findsNothing);
    expect(find.text("Documentation Wiki"), findsNothing);
    expect(find.text("File an Issue"), findsNothing);
    expect(find.text("Superlist"), findsNothing);

    // Verify all 16 recorded feature titles are present in the tree
    var totalFeatures = 0;
    for (final chapter in ElephantCatalog.chapters) {
      for (final feature in chapter.features) {
        totalFeatures++;
        expect(find.text(feature.title), findsOneWidget);
      }
    }
    expect(totalFeatures, 16);

    // Verify ancillary sections & dark CTA banner
    expect(find.text("And so much more—built with Flutter."), findsOneWidget);
    expect(find.text("Ready to build your own unforgettable editor?"), findsOneWidget);

    // Verify zero mentions of "bear", "pure dart", "100%", or "powered by" anywhere on the page
    final textWidgets = tester.widgetList<Text>(find.byType(Text));
    for (final widget in textWidgets) {
      final text = (widget.data ?? widget.textSpan?.toPlainText() ?? "").toLowerCase();
      expect(text, isNot(contains("bear")));
      expect(text, isNot(contains("pure dart")));
      expect(text, isNot(contains("100%")));
      expect(text, isNot(contains("powered by")));
    }
    final selectableWidgets = tester.widgetList<SelectableText>(find.byType(SelectableText));
    for (final widget in selectableWidgets) {
      final text = (widget.data ?? widget.textSpan?.toPlainText() ?? "").toLowerCase();
      expect(text, isNot(contains("bear")));
      expect(text, isNot(contains("pure dart")));
      expect(text, isNot(contains("100%")));
      expect(text, isNot(contains("powered by")));
    }
  });

  testWidgets("renders ElephantPage cleanly on mobile and toggles mobile menu", (tester) async {
    setViewport(tester, const Size(390, 844));

    await tester.pumpWidget(
      const MaterialApp(
        home: ElephantPage(),
      ),
    );
    await tester.pumpAndSettle();

    final heroFinder = find.byKey(const Key("elephant_hero_window_screenshot"));
    final heroImage = tester.widget<Image>(heroFinder);
    expect((heroImage.image as AssetImage).assetName, "assets/images/elephant_hero_window.png");
    final heroRect = tester.getRect(heroFinder);
    expect(heroRect.width, greaterThan(390));
    expect(-heroRect.left / heroRect.width, closeTo(0.30, 0.02));
    expect(heroRect.right, lessThan(390));

    // Open mobile navigation menu
    await tester.tap(find.byTooltip("Open menu"));
    await tester.pumpAndSettle();
    expect(find.text("← Back to SuperEditor.dev"), findsOneWidget);

    // Close menu
    await tester.tap(find.byTooltip("Close menu"));
    await tester.pumpAndSettle();
    expect(find.text("← Back to SuperEditor.dev"), findsNothing);
  });

  testWidgets("navigates to /elephant route and back to /", (tester) async {
    setViewport(tester, const Size(1280, 900));

    await tester.pumpWidget(
      MaterialApp(
        initialRoute: ElephantPage.routeName,
        routes: {
          "/": (_) => const Scaffold(body: Center(child: Text("SuperEditor Home"))),
          ElephantPage.routeName: (_) => const ElephantPage(),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ElephantPage), findsOneWidget);
    expect(find.text("Because an elephant never forgets."), findsOneWidget);

    // Scroll to and tap "Explore SuperEditor.dev" in the dark CTA banner
    final exploreHomeFinder = find.text("Explore SuperEditor.dev");
    await tester.ensureVisible(exploreHomeFinder);
    await tester.pumpAndSettle();
    await tester.tap(exploreHomeFinder);
    await tester.pumpAndSettle();
    expect(find.text("SuperEditor Home"), findsOneWidget);
  });

  const captureDir = String.fromEnvironment("ELEPHANT_SNAPSHOT_DIR");
  testWidgets(
    "captures visual review PNGs when ELEPHANT_SNAPSHOT_DIR is set",
    skip: captureDir.isEmpty,
    (tester) async {
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = true);
      final outDir = Directory(captureDir)..createSync(recursive: true);

      // 1. Close-up of the Elephant logo mark & wordmark
      setViewport(tester, const Size(520, 220));
      final logoKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: ElephantTheme.canvas,
            body: RepaintBoundary(
              key: logoKey,
              child: const Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElephantLogoMark(size: 110),
                    SizedBox(width: 28),
                    ElephantWordmark(markSize: 48, fontSize: 38),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _savePng(tester, logoKey, "${outDir.path}/01_logo.png");

      // 2. Desktop 1440x1080 Hero + Alternating Features + Ancillary + Footer
      setViewport(tester, const Size(1440, 1080));
      final pageKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: "Aeonik"),
          home: RepaintBoundary(
            key: pageKey,
            child: const ElephantPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/02_hero.png");

      // Scroll down to show alternating left/right feature sections
      final scrollable = find.byType(SingleChildScrollView);
      final controller = tester.widget<SingleChildScrollView>(scrollable).controller!..jumpTo(1650);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/03_features.png");

      // Scroll down to Under the Hood & Comparison
      controller.jumpTo(controller.position.maxScrollExtent - 1550);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/04_ancillary.png");

      // Scroll to bottom CTA & Footer
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/05_footer.png");

      // 3. Mobile 390x844 full section audit
      setViewport(tester, const Size(390, 844));
      await tester.pumpAndSettle();
      controller.jumpTo(0);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/06_mobile_hero.png");

      await tester.ensureVisible(find.text("Because an elephant never forgets."));
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/07_mobile_intro.png");

      await tester.ensureVisible(find.text("Syntax that hides until you need it"));
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/08_mobile_feature.png");

      await tester.ensureVisible(find.text("UNDER THE HOOD"));
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/09_mobile_under_the_hood.png");

      controller.jumpTo(controller.position.maxScrollExtent - 650);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/10_mobile_cta.png");

      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/11_mobile_footer.png");

      controller.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip("Open menu"));
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/12_mobile_menu.png");
    },
  );
}

Future<void> _loadSnapshotFonts() async {
  final loader = FontLoader("Aeonik");
  const candidates = [
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
  ];
  for (final path in candidates) {
    final file = File(path);
    if (file.existsSync()) {
      final bytes = file.readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
  }
  await loader.load();
}

Future<void> _savePng(WidgetTester tester, GlobalKey boundaryKey, String path) async {
  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.5);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(byteData!.buffer.asUint8List());
  });
}
