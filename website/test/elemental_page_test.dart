import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:website/elemental/elemental_features_data.dart";
import "package:website/elemental/elemental_header.dart";
import "package:website/elemental/elemental_logo.dart";
import "package:website/elemental/elemental_page.dart";
import "package:website/elemental/elemental_theme.dart";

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

  testWidgets("renders ElementalPage cleanly on desktop with all 9 features and zero target branding", (tester) async {
    setViewport(tester, const Size(1440, 960));

    await tester.pumpWidget(
      const MaterialApp(
        home: ElementalPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Hero headline, Elemental-first header CTA & full workspace window screenshot
    expect(find.text("Elemental"), findsWidgets);
    expect(find.text("Master every element of agentic coding."), findsOneWidget);
    expect(find.text("Explore Elemental"), findsOneWidget);
    expect(find.byKey(const Key("elemental_hero_window_screenshot")), findsOneWidget);

    // Verify top-level product pillars
    expect(find.text("Context-first prompting"), findsOneWidget);
    expect(find.text("Editable living plans"), findsOneWidget);
    expect(find.text("Verifiable diff reviews"), findsOneWidget);

    // Verify top header stays 100% Elemental-focused without Super Editor upsell badges
    expect(
      find.descendant(
        of: find.byType(ElementalHeader),
        matching: find.textContaining("Super Editor"),
      ),
      findsNothing,
    );

    // Verify all 9 recorded feature titles are present in the tree
    var totalFeatures = 0;
    for (final chapter in ElementalCatalog.chapters) {
      for (final feature in chapter.features) {
        totalFeatures++;
        expect(find.text(feature.title), findsOneWidget);
      }
    }
    expect(totalFeatures, 9);

    // Verify highlights, dedicated bottom Super Editor spotlight & community cards
    expect(find.text("WHY ELEMENTAL"), findsOneWidget);
    expect(find.text("BUILT WITH SUPER EDITOR"), findsOneWidget);
    expect(find.text("Build an editor like Elemental."), findsOneWidget);
    expect(find.text("Join us on Discord"), findsOneWidget);

    // Verify zero mentions of target-app trademarks or forbidden marketing claims anywhere on the page
    final textWidgets = tester.widgetList<Text>(find.byType(Text));
    for (final widget in textWidgets) {
      final text = (widget.data ?? widget.textSpan?.toPlainText() ?? "").toLowerCase();
      expect(text, isNot(contains("antigravity")));
      expect(text, isNot(contains("google")));
      expect(text, isNot(contains("gemini")));
      expect(text, isNot(contains("pure dart")));
      expect(text, isNot(contains("100%")));
      expect(text, isNot(contains("powered by")));
    }
    final selectableWidgets = tester.widgetList<SelectableText>(find.byType(SelectableText));
    for (final widget in selectableWidgets) {
      final text = (widget.data ?? widget.textSpan?.toPlainText() ?? "").toLowerCase();
      expect(text, isNot(contains("antigravity")));
      expect(text, isNot(contains("google")));
      expect(text, isNot(contains("gemini")));
      expect(text, isNot(contains("pure dart")));
      expect(text, isNot(contains("100%")));
      expect(text, isNot(contains("powered by")));
    }
  });

  testWidgets("renders ElementalPage cleanly on mobile with left-bleed hero and toggles mobile menu", (tester) async {
    setViewport(tester, const Size(390, 844));

    await tester.pumpWidget(
      const MaterialApp(
        home: ElementalPage(),
      ),
    );
    await tester.pumpAndSettle();

    final heroFinder = find.byKey(const Key("elemental_hero_window_screenshot"));
    final heroImage = tester.widget<Image>(heroFinder);
    expect((heroImage.image as AssetImage).assetName, "assets/images/elemental_hero_window.png");
    final heroRect = tester.getRect(heroFinder);
    expect(heroRect.width, greaterThan(390));
    expect(-heroRect.left / heroRect.width, closeTo(0.28, 0.03));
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

  testWidgets("navigates to /elemental route and back to /", (tester) async {
    setViewport(tester, const Size(1280, 900));

    await tester.pumpWidget(
      MaterialApp(
        initialRoute: ElementalPage.routeName,
        routes: {
          "/": (_) => const Scaffold(body: Center(child: Text("SuperEditor Home"))),
          ElementalPage.routeName: (_) => const ElementalPage(),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ElementalPage), findsOneWidget);
    expect(find.text("Every surface built for real engineering flow."), findsOneWidget);

    final visitHomeFinder = find.text("Visit SuperEditor.dev");
    await tester.ensureVisible(visitHomeFinder);
    await tester.pumpAndSettle();
    await tester.tap(visitHomeFinder);
    await tester.pumpAndSettle();
    expect(find.text("SuperEditor Home"), findsOneWidget);
  });

  const captureDir = String.fromEnvironment("ELEMENTAL_SNAPSHOT_DIR");
  testWidgets(
    "captures visual review PNGs when ELEMENTAL_SNAPSHOT_DIR is set",
    skip: captureDir.isEmpty,
    (tester) async {
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = true);
      final outDir = Directory(captureDir)..createSync(recursive: true);

      // 1. Close-up of Elemental prism mark & wordmark on crisp light canvas
      setViewport(tester, const Size(560, 220));
      final logoKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: ElementalTheme.canvas,
            body: RepaintBoundary(
              key: logoKey,
              child: const ColoredBox(
                color: ElementalTheme.canvas,
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ElementalLogoMark(size: 16),
                      SizedBox(width: 24),
                      ElementalLogoMark(size: 84),
                      SizedBox(width: 28),
                      ElementalWordmark(markSize: 44, fontSize: 36),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _savePng(tester, logoKey, "${outDir.path}/01_logo.png");

      // 2. Desktop 1440x1080 full section audit
      setViewport(tester, const Size(1440, 1080));
      final pageKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: "Aeonik"),
          home: RepaintBoundary(
            key: pageKey,
            child: const ElementalPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/02_hero.png");

      final scrollable = find.byType(SingleChildScrollView);
      final controller = tester.widget<SingleChildScrollView>(scrollable).controller!..jumpTo(980);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/03_pillars_and_intro.png");

      await tester.ensureVisible(find.text("Inline @ mentions and context chips"));
      await tester.pumpAndSettle();
      controller.jumpTo((controller.offset - 120).clamp(0, controller.position.maxScrollExtent));
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/04_features.png");

      await tester.ensureVisible(find.text("WHY ELEMENTAL"));
      await tester.pumpAndSettle();
      controller.jumpTo((controller.offset - 80).clamp(0, controller.position.maxScrollExtent));
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/05_highlights.png");

      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/06_super_editor_and_footer.png");

      // 3. Mobile 390x844 full section audit
      setViewport(tester, const Size(390, 844));
      await tester.pumpAndSettle();
      controller.jumpTo(0);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/07_mobile_hero.png");

      await tester.ensureVisible(find.text("Every surface built for real engineering flow."));
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/08_mobile_intro.png");

      await tester.ensureVisible(find.text("Inline @ mentions and context chips"));
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/09_mobile_feature.png");

      await tester.ensureVisible(find.text("WHY ELEMENTAL"));
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/10_mobile_highlights.png");

      controller.jumpTo(controller.position.maxScrollExtent - 660);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/11_mobile_super_editor.png");

      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/12_mobile_footer.png");

      controller.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip("Open menu"));
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/13_mobile_menu.png");
    },
  );
}

Future<void> _savePng(WidgetTester tester, GlobalKey boundaryKey, String path) async {
  final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = boundary.toImageSync(pixelRatio: 1.5);
  await tester.runAsync(() async {
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(path).writeAsBytes(byteData!.buffer.asUint8List(), flush: true);
    } finally {
      image.dispose();
    }
  });
}

Future<void> _loadSnapshotFonts() async {
  Future<void> loadFont(String family, List<String> paths) async {
    final loader = FontLoader(family);
    var loadedAny = false;
    for (final path in paths) {
      final file = File(path);
      if (file.existsSync()) {
        final bytes = await file.readAsBytes();
        loader.addFont(Future.value(ByteData.view(bytes.buffer)));
        loadedAny = true;
      }
    }
    if (loadedAny) {
      await loader.load();
    }
  }

  await loadFont("Aeonik", [
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
  ]);
  final which = Process.runSync("which", ["flutter"]);
  if (which.exitCode == 0) {
    final flutterRoot = File((which.stdout as String).trim()).resolveSymbolicLinksSync();
    final rootDir = File(flutterRoot).parent.parent.path;
    await loadFont("MaterialIcons", [
      "$rootDir/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf",
    ]);
  }
}
