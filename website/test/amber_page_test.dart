import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:website/amber/amber_features_data.dart";
import "package:website/amber/amber_header.dart";
import "package:website/amber/amber_logo.dart";
import "package:website/amber/amber_page.dart";
import "package:website/amber/amber_theme.dart";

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

  testWidgets("renders AmberPage cleanly on desktop with all 16 features and zero Obsidian branding", (tester) async {
    setViewport(tester, const Size(1440, 960));

    await tester.pumpWidget(
      const MaterialApp(
        home: AmberPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Hero headline, Amber-first header CTA & full workspace window screenshot
    expect(find.text("Amber"), findsWidgets);
    expect(find.text("Store your brain."), findsOneWidget);
    expect(find.text("Capture fleeting thoughts and connected ideas in Amber."), findsOneWidget);
    expect(find.text("Explore Amber"), findsOneWidget);
    expect(find.byKey(const Key("amber_hero_window_screenshot")), findsOneWidget);

    // Verify obsidian.md-style pillars & glossy icon showcase copy
    expect(find.text("Capture thoughts intact."), findsOneWidget);
    expect(find.text("Keep every specimen clear."), findsOneWidget);
    expect(find.text("Preserved for the long haul."), findsOneWidget);

    // Verify top header stays Amber-focused without Super Editor upsell badges
    expect(
      find.descendant(
        of: find.byType(AmberHeader),
        matching: find.textContaining("Super Editor"),
      ),
      findsNothing,
    );

    // Verify all 16 recorded feature titles are present in the tree
    var totalFeatures = 0;
    for (final chapter in AmberCatalog.chapters) {
      for (final feature in chapter.features) {
        totalFeatures++;
        expect(find.text(feature.title), findsOneWidget);
      }
    }
    expect(totalFeatures, 16);

    // Verify Amber highlights, dedicated bottom Super Editor section & resource cards
    expect(find.text("Everything in its place—\nfor years to come."), findsOneWidget);
    expect(find.text("BUILT WITH SUPER EDITOR"), findsOneWidget);
    expect(find.text("Build an editor like Amber."), findsOneWidget);
    expect(find.text("Join us on Discord"), findsOneWidget);

    // Verify zero mentions of "obsidian", "bear", "pure dart", "100%", or "powered by" anywhere on the page
    final textWidgets = tester.widgetList<Text>(find.byType(Text));
    for (final widget in textWidgets) {
      final text = (widget.data ?? widget.textSpan?.toPlainText() ?? "").toLowerCase();
      expect(text, isNot(contains("obsidian")));
      expect(text, isNot(contains("bear")));
      expect(text, isNot(contains("pure dart")));
      expect(text, isNot(contains("100%")));
      expect(text, isNot(contains("powered by")));
    }
    final selectableWidgets = tester.widgetList<SelectableText>(find.byType(SelectableText));
    for (final widget in selectableWidgets) {
      final text = (widget.data ?? widget.textSpan?.toPlainText() ?? "").toLowerCase();
      expect(text, isNot(contains("obsidian")));
      expect(text, isNot(contains("bear")));
      expect(text, isNot(contains("pure dart")));
      expect(text, isNot(contains("100%")));
      expect(text, isNot(contains("powered by")));
    }
  });

  testWidgets("renders AmberPage cleanly on mobile with left-bleed hero and toggles mobile menu", (tester) async {
    setViewport(tester, const Size(390, 844));

    await tester.pumpWidget(
      const MaterialApp(
        home: AmberPage(),
      ),
    );
    await tester.pumpAndSettle();

    final heroFinder = find.byKey(const Key("amber_hero_window_screenshot"));
    final heroImage = tester.widget<Image>(heroFinder);
    expect((heroImage.image as AssetImage).assetName, "assets/images/amber_hero_window.png");
    final heroRect = tester.getRect(heroFinder);
    expect(heroRect.width, greaterThan(390));
    expect(-heroRect.left / heroRect.width, closeTo(0.25, 0.02));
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

  testWidgets("navigates to /amber route and back to /", (tester) async {
    setViewport(tester, const Size(1280, 900));

    await tester.pumpWidget(
      MaterialApp(
        initialRoute: AmberPage.routeName,
        routes: {
          "/": (_) => const Scaffold(body: Center(child: Text("SuperEditor Home"))),
          AmberPage.routeName: (_) => const AmberPage(),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AmberPage), findsOneWidget);
    expect(find.text("Preserve every idea."), findsOneWidget);

    // Scroll to and tap "Visit SuperEditor.dev" in the dedicated Super Editor section
    final exploreHomeFinder = find.text("Visit SuperEditor.dev");
    await tester.ensureVisible(exploreHomeFinder);
    await tester.pumpAndSettle();
    await tester.tap(exploreHomeFinder);
    await tester.pumpAndSettle();
    expect(find.text("SuperEditor Home"), findsOneWidget);
  });

  const captureDir = String.fromEnvironment("AMBER_SNAPSHOT_DIR");
  testWidgets(
    "captures visual review PNGs when AMBER_SNAPSHOT_DIR is set",
    skip: captureDir.isEmpty,
    (tester) async {
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = true);
      final outDir = Directory(captureDir)..createSync(recursive: true);

      // 1. Close-up of the Amber gemstone logo mark & wordmark on dark #0F0F0F canvas
      setViewport(tester, const Size(520, 220));
      final logoKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: AmberTheme.canvas,
            body: RepaintBoundary(
              key: logoKey,
              child: const ColoredBox(
                color: AmberTheme.canvas,
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AmberLogoMark(size: 110),
                      SizedBox(width: 28),
                      AmberWordmark(markSize: 48, fontSize: 38),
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

      // 2. Desktop 1440x1080 Hero + Pillars/Icon + Bento Features + Highlights + Super Editor + Footer
      setViewport(tester, const Size(1440, 1080));
      final pageKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: "Aeonik"),
          home: RepaintBoundary(
            key: pageKey,
            child: const AmberPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/02_hero.png");

      final scrollable = find.byType(SingleChildScrollView);
      // Scroll down to show signature pillars + glossy logo tile + Preserve every idea intro
      final controller = tester.widget<SingleChildScrollView>(scrollable).controller!..jumpTo(1060);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/03_pillars_and_intro.png");

      // Scroll down to show 2-column dark Bento feature cards
      await tester.ensureVisible(find.text("Markdown that sets as you type"));
      await tester.pumpAndSettle();
      controller.jumpTo((controller.offset - 120).clamp(0, controller.position.maxScrollExtent));
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/04_bento_features.png");

      // Scroll down to Why Amber highlights + dedicated Super Editor section + Footer
      controller.jumpTo(controller.position.maxScrollExtent - 1180);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/05_under_the_hood.png");

      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/06_cta_and_footer.png");

      // 3. Mobile 390x844 full section audit
      setViewport(tester, const Size(390, 844));
      await tester.pumpAndSettle();
      controller.jumpTo(0);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/07_mobile_hero.png");

      await tester.ensureVisible(find.text("Preserve every idea."));
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/08_mobile_intro.png");

      await tester.ensureVisible(find.text("Markdown that sets as you type"));
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/09_mobile_feature.png");

      await tester.ensureVisible(find.text("WHY AMBER"));
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/10_mobile_under_the_hood.png");

      controller.jumpTo(controller.position.maxScrollExtent - 700);
      await tester.pumpAndSettle();
      await _savePng(tester, pageKey, "${outDir.path}/11_mobile_cta.png");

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

  final flutterRoot = _findFlutterSdkRoot();
  if (flutterRoot != null) {
    final materialIconsFile = File("$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf");
    if (materialIconsFile.existsSync()) {
      final iconLoader = FontLoader("MaterialIcons")
        ..addFont(Future.value(ByteData.sublistView(materialIconsFile.readAsBytesSync())));
      await iconLoader.load();
    }
  }
}

String? _findFlutterSdkRoot() {
  final envRoot = Platform.environment["FLUTTER_ROOT"];
  if (envRoot != null && Directory(envRoot).existsSync()) {
    return envRoot;
  }
  final which = Process.runSync("which", ["flutter"]);
  if (which.exitCode == 0) {
    final flutterBin = (which.stdout as String).trim();
    if (flutterBin.isNotEmpty) {
      return File(flutterBin).parent.parent.path;
    }
  }
  return null;
}

Future<void> _savePng(WidgetTester tester, GlobalKey boundaryKey, String path) async {
  await tester.runAsync(() async {
    final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.5);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(byteData!.buffer.asUint8List());
  });
}
