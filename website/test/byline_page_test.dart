import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:website/byline/byline_ancillary.dart";
import "package:website/byline/byline_features_data.dart";
import "package:website/byline/byline_header.dart";
import "package:website/byline/byline_hero.dart";
import "package:website/byline/byline_logo.dart";
import "package:website/byline/byline_page.dart";
import "package:website/byline/byline_theme.dart";

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  const snapshotDir = String.fromEnvironment("BYLINE_SNAPSHOT_DIR");

  testWidgets("BylinePage renders desktop showcase cleanly with strict copy hygiene", (tester) async {
    _setViewport(tester, const Size(1440, 960));

    await tester.pumpWidget(
      const MaterialApp(
        home: BylinePage(),
      ),
    );
    await tester.pumpAndSettle();

    // Hero headline, subtitle, and 2x full-window screenshot
    expect(find.text("Premium independent publishing."), findsOneWidget);
    expect(find.byKey(BylineHero.heroScreenshotKey), findsOneWidget);

    // Header must remain 100% Byline-focused with zero Super Editor upsell text
    expect(
      find.descendant(
        of: find.byType(BylineHeader),
        matching: find.textContaining("Super Editor"),
      ),
      findsNothing,
    );

    // All 17 feature titles render
    var totalFeatures = 0;
    for (final chapter in BylineCatalog.chapters) {
      expect(find.text(chapter.title), findsOneWidget);
      for (final feature in chapter.features) {
        totalFeatures++;
        expect(find.text(feature.title), findsAtLeastNWidgets(1));
      }
    }
    expect(totalFeatures, 17);

    // Why Byline highlights & dedicated bottom Super Editor spotlight
    expect(find.text("WHY BYLINE"), findsOneWidget);
    expect(find.byType(BylineHighlightsSection), findsOneWidget);
    expect(find.text("BUILT WITH SUPER EDITOR"), findsOneWidget);
    expect(find.text("Build a publishing editor like Byline."), findsOneWidget);
    expect(find.byType(BylineSuperEditorSection), findsOneWidget);

    // Exhaustive copy hygiene sweep: zero target-brand text, zero inaccurate claims, zero boilerplate
    for (final widget in tester.allWidgets) {
      String? text;
      if (widget is Text) {
        text = widget.data ?? widget.textSpan?.toPlainText();
      } else if (widget is SelectableText) {
        text = widget.data ?? widget.textSpan?.toPlainText();
      }
      if (text == null) {
        continue;
      }
      final lower = text.toLowerCase();
      expect(lower, isNot(contains("medium")), reason: "Target brand found in: $text");
      expect(lower, isNot(contains("pure dart")), reason: "Inaccurate Dart claim found in: $text");
      expect(lower, isNot(contains("100%")), reason: "Hyperbolic 100% claim found in: $text");
      expect(lower, isNot(contains("powered by")), reason: "Boilerplate 'powered by' found in: $text");
    }
  });

  testWidgets("BylinePage mobile layout uses left-bleed hero window and working drawer", (tester) async {
    _setViewport(tester, const Size(390, 844));

    await tester.pumpWidget(
      const MaterialApp(
        home: BylinePage(),
      ),
    );
    await tester.pumpAndSettle();

    // Hero uses enlarged left-bleed full-window screenshot
    final heroFinder = find.byKey(BylineHero.heroScreenshotKey);
    expect(heroFinder, findsOneWidget);
    final imageWidget = tester.widget<Image>(heroFinder);
    expect((imageWidget.image as AssetImage).assetName, "assets/images/byline_hero_window.png");

    final rect = tester.getRect(heroFinder);
    expect(rect.width, greaterThan(390));
    expect(-rect.left / rect.width, closeTo(0.175, 0.03));
    expect(rect.right, lessThan(390));

    // Mobile drawer opens and closes cleanly
    await tester.tap(find.bySemanticsLabel("Open menu"));
    await tester.pumpAndSettle();
    expect(find.byType(BylineMobileMenu), findsOneWidget);
    expect(find.text("← Back to SuperEditor.dev"), findsOneWidget);

    await tester.tap(find.bySemanticsLabel("Close menu"));
    await tester.pumpAndSettle();
    expect(find.byType(BylineMobileMenu), findsNothing);
  });

  testWidgets("BylinePage routes cleanly at /byline and navigates back to /", (tester) async {
    _setViewport(tester, const Size(1280, 900));

    await tester.pumpWidget(
      MaterialApp(
        initialRoute: BylinePage.routeName,
        routes: {
          "/": (_) => const Scaffold(body: Center(child: Text("SuperEditor Home"))),
          BylinePage.routeName: (_) => const BylinePage(),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BylinePage), findsOneWidget);

    await tester.ensureVisible(find.text("Explore Super Editor"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Explore Super Editor"));
    await tester.pumpAndSettle();

    expect(find.text("SuperEditor Home"), findsOneWidget);
  });

  testWidgets(
    "captures desktop and mobile visual QA snapshots for BylinePage",
    skip: snapshotDir.isEmpty,
    (tester) async {
      await tester.runAsync(_loadRealSnapshotFonts);

      final prevShadows = debugDisableShadows;
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = prevShadows);

      final outDir = Directory(snapshotDir)..createSync(recursive: true);

      Future<void> captureBoundary(GlobalKey key, String filename) async {
        await tester.pump();
        await tester.runAsync(() async {
          final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 1.5);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          File("${outDir.path}/$filename").writeAsBytesSync(data!.buffer.asUint8List());
        });
      }

      // 01. Logo close-up across 16px favicon, 32px header, and 64px display sizes
      final logoKey = GlobalKey();
      _setViewport(tester, const Size(640, 280));
      await tester.pumpWidget(
        RepaintBoundary(
          key: logoKey,
          child: const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              backgroundColor: BylineTheme.canvas,
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BylineWordmark(iconSize: 56, fontSize: 48),
                    SizedBox(height: 36),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        BylineLogoMark(size: 16),
                        SizedBox(width: 24),
                        BylineLogoMark(size: 32),
                        SizedBox(width: 24),
                        BylineLogoMark(size: 64),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await captureBoundary(logoKey, "01_logo.png");

      // Desktop 1440x1080 snapshots
      final desktopKey = GlobalKey();
      _setViewport(tester, const Size(1440, 1080));
      await tester.pumpWidget(
        RepaintBoundary(
          key: desktopKey,
          child: const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: BylinePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await captureBoundary(desktopKey, "02_hero.png");

      final scrollFinder = find.byType(SingleChildScrollView);
      final scrollWidget = tester.widget<SingleChildScrollView>(scrollFinder);
      final controller = scrollWidget.controller!;

      Future<void> jumpAndCapture(double offset, String name) async {
        controller.jumpTo(offset.clamp(0.0, controller.position.maxScrollExtent));
        await tester.pumpAndSettle();
        await captureBoundary(desktopKey, name);
      }

      await jumpAndCapture(1060, "03_pillars_and_intro.png");
      await jumpAndCapture(2140, "04_features.png");

      await tester.ensureVisible(find.byType(BylineHighlightsSection));
      await tester.pumpAndSettle();
      await captureBoundary(desktopKey, "05_highlights.png");

      await jumpAndCapture(controller.position.maxScrollExtent, "06_super_editor_and_footer.png");

      // Mobile 390x844 snapshots
      final mobileKey = GlobalKey();
      _setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        RepaintBoundary(
          key: mobileKey,
          child: const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: BylinePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await captureBoundary(mobileKey, "07_mobile_hero.png");

      final mScroll = tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView)).controller!;

      Future<void> mobileJumpAndCapture(double offset, String name) async {
        mScroll.jumpTo(offset.clamp(0.0, mScroll.position.maxScrollExtent));
        await tester.pumpAndSettle();
        await captureBoundary(mobileKey, name);
      }

      await mobileJumpAndCapture(1180, "08_mobile_intro_grid.png");
      await mobileJumpAndCapture(2040, "09_mobile_feature.png");

      await tester.ensureVisible(find.byType(BylineHighlightsSection));
      await tester.pumpAndSettle();
      await captureBoundary(mobileKey, "10_mobile_highlights.png");

      await tester.ensureVisible(find.byType(BylineSuperEditorSection));
      await tester.pumpAndSettle();
      await captureBoundary(mobileKey, "11_mobile_super_editor.png");

      await mobileJumpAndCapture(mScroll.position.maxScrollExtent, "12_mobile_footer.png");

      // Scroll back to top and open mobile menu
      mScroll.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel("Open menu"));
      await tester.pumpAndSettle();
      await captureBoundary(mobileKey, "13_mobile_menu.png");
    },
  );
}

Future<void> _loadRealSnapshotFonts() async {
  Future<void> loadFamily(String family, List<String> paths) async {
    final loader = FontLoader(family);
    var added = false;
    for (final path in paths) {
      final file = File(path);
      if (file.existsSync()) {
        final bytes = file.readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
        added = true;
      }
    }
    if (added) {
      await loader.load();
    }
  }

  final which = Process.runSync("which", ["flutter"]);
  final flutterRoot = which.exitCode == 0
      ? File((which.stdout as String).trim()).parent.parent.path
      : Platform.environment["FLUTTER_ROOT"] ?? "";
  final materialFonts = flutterRoot.isNotEmpty ? "$flutterRoot/bin/cache/artifacts/material_fonts" : "";

  final sansFonts = <String>[
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
    if (materialFonts.isNotEmpty) ...[
      "$materialFonts/Roboto-Regular.ttf",
      "$materialFonts/Roboto-Bold.ttf",
    ],
  ];

  final serifFonts = <String>[
    "/System/Library/Fonts/Supplemental/Georgia.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Bold.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Italic.ttf",
    ...sansFonts,
  ];

  await loadFamily("Aeonik", sansFonts);
  await loadFamily("Georgia", serifFonts);
  await loadFamily("Charter", serifFonts);
  if (materialFonts.isNotEmpty) {
    await loadFamily("MaterialIcons", ["$materialFonts/MaterialIcons-Regular.otf"]);
  }
}
