import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:website/super_docs/super_docs_ancillary.dart";
import "package:website/super_docs/super_docs_features_data.dart";
import "package:website/super_docs/super_docs_header.dart";
import "package:website/super_docs/super_docs_hero.dart";
import "package:website/super_docs/super_docs_logo.dart";
import "package:website/super_docs/super_docs_page.dart";
import "package:website/super_docs/super_docs_theme.dart";

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  const snapshotDir = String.fromEnvironment("SUPER_DOCS_SNAPSHOT_DIR");

  testWidgets("SuperDocsPage renders desktop showcase cleanly with strict copy hygiene", (tester) async {
    _setViewport(tester, const Size(1440, 960));

    await tester.pumpWidget(
      const MaterialApp(
        home: SuperDocsPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Hero headline and 2x full-window screenshot
    expect(find.text("Documents built to think together."), findsOneWidget);
    expect(find.byKey(SuperDocsHero.heroScreenshotKey), findsOneWidget);

    // Header must remain 100% Super Docs-focused with zero Super Editor upsell text
    expect(
      find.descendant(
        of: find.byType(SuperDocsHeader),
        matching: find.textContaining("Super Editor"),
      ),
      findsNothing,
    );

    // All 16 feature titles render across 4 chapters
    var totalFeatures = 0;
    for (final chapter in SuperDocsCatalog.chapters) {
      expect(find.text(chapter.title), findsOneWidget);
      for (final feature in chapter.features) {
        totalFeatures++;
        expect(find.text(feature.title), findsAtLeastNWidgets(1));
      }
    }
    expect(totalFeatures, 16);

    // Why Super Docs highlights & dedicated bottom Super Editor spotlight
    expect(find.text("WHY SUPER DOCS"), findsOneWidget);
    expect(find.byType(SuperDocsHighlightsSection), findsOneWidget);
    expect(find.text("BUILT WITH SUPER EDITOR"), findsOneWidget);
    expect(find.text("Build an editor like Super Docs."), findsOneWidget);
    expect(find.byType(SuperDocsSuperEditorSection), findsOneWidget);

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
      expect(lower, isNot(contains("google")), reason: "Target brand found in: $text");
      expect(lower, isNot(contains("pure dart")), reason: "Inaccurate Dart claim found in: $text");
      expect(lower, isNot(contains("100%")), reason: "Hyperbolic 100% claim found in: $text");
      expect(lower, isNot(contains("powered by")), reason: "Boilerplate 'powered by' found in: $text");
    }
  });

  testWidgets("SuperDocsPage mobile layout uses left-bleed hero window and working drawer", (tester) async {
    _setViewport(tester, const Size(390, 844));

    await tester.pumpWidget(
      const MaterialApp(
        home: SuperDocsPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Hero uses enlarged left-bleed full-window screenshot
    final heroFinder = find.byKey(SuperDocsHero.heroScreenshotKey);
    expect(heroFinder, findsOneWidget);
    final imageWidget = tester.widget<Image>(heroFinder);
    expect((imageWidget.image as AssetImage).assetName, "assets/images/super_docs_hero_window.png");

    final rect = tester.getRect(heroFinder);
    expect(rect.width, greaterThan(390));
    expect(-rect.left / rect.width, closeTo(0.24, 0.03));
    expect(rect.right, lessThan(390));

    // Mobile drawer opens and closes cleanly
    await tester.tap(find.bySemanticsLabel("Open menu"));
    await tester.pumpAndSettle();
    expect(find.byType(SuperDocsMobileMenu), findsOneWidget);
    expect(find.text("← Back to SuperEditor.dev"), findsOneWidget);

    await tester.tap(find.bySemanticsLabel("Close menu"));
    await tester.pumpAndSettle();
    expect(find.byType(SuperDocsMobileMenu), findsNothing);
  });

  testWidgets("SuperDocsPage routes cleanly at /super-docs and navigates back to /", (tester) async {
    _setViewport(tester, const Size(1280, 900));

    await tester.pumpWidget(
      MaterialApp(
        initialRoute: SuperDocsPage.routeName,
        routes: {
          "/": (_) => const Scaffold(body: Center(child: Text("SuperEditor Home"))),
          SuperDocsPage.routeName: (_) => const SuperDocsPage(),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SuperDocsPage), findsOneWidget);

    await tester.ensureVisible(find.text("Explore Super Editor"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Explore Super Editor"));
    await tester.pumpAndSettle();

    expect(find.text("SuperEditor Home"), findsOneWidget);
  });

  testWidgets(
    "captures desktop and mobile visual QA snapshots for SuperDocsPage",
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
              backgroundColor: SuperDocsTheme.canvas,
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SuperDocsWordmark(markSize: 52, fontSize: 40),
                    SizedBox(height: 36),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SuperDocsLogoMark(size: 16),
                        SizedBox(width: 24),
                        SuperDocsLogoMark(size: 32),
                        SizedBox(width: 24),
                        SuperDocsLogoMark(size: 64),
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
            home: SuperDocsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await captureBoundary(desktopKey, "02_hero.png");

      final controller = tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView)).controller!;

      Future<void> jumpAndCapture(double offset, String name) async {
        controller.jumpTo(offset.clamp(0.0, controller.position.maxScrollExtent));
        await tester.pumpAndSettle();
        await captureBoundary(desktopKey, name);
      }

      await jumpAndCapture(980, "03_pillars_and_intro.png");
      await jumpAndCapture(1920, "04_features.png");

      await tester.ensureVisible(find.byType(SuperDocsHighlightsSection));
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
            home: SuperDocsPage(),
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

      await tester.ensureVisible(find.text("EXPLORE SUPER DOCS"));
      await tester.pumpAndSettle();
      await captureBoundary(mobileKey, "08_mobile_intro_grid.png");

      await tester.ensureVisible(find.text("Live Markdown inline formatting").first);
      await tester.pumpAndSettle();
      await captureBoundary(mobileKey, "09_mobile_feature.png");

      await tester.ensureVisible(find.text("WHY SUPER DOCS"));
      await tester.pumpAndSettle();
      await captureBoundary(mobileKey, "10_mobile_highlights.png");

      await tester.ensureVisible(find.text("BUILT WITH SUPER EDITOR"));
      await tester.pumpAndSettle();
      await captureBoundary(mobileKey, "11_mobile_super_editor.png");

      await mobileJumpAndCapture(mScroll.position.maxScrollExtent, "12_mobile_footer.png");

      await mobileJumpAndCapture(0, "07_mobile_hero.png");
      await tester.tap(find.bySemanticsLabel("Open menu"));
      await tester.pumpAndSettle();
      await captureBoundary(mobileKey, "13_mobile_menu.png");
    },
  );
}

Future<void> _loadRealSnapshotFonts() async {
  Future<void> loadFamily(String family, List<String> paths) async {
    final loader = FontLoader(family);
    var loadedAny = false;
    for (final path in paths) {
      final file = File(path);
      if (file.existsSync()) {
        final bytes = file.readAsBytesSync();
        loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
        loadedAny = true;
      }
    }
    if (loadedAny) {
      await loader.load();
    }
  }

  const sansPaths = <String>[
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
    "/System/Library/Fonts/Supplemental/Arial Italic.ttf",
  ];
  await loadFamily("Aeonik", sansPaths);
  await loadFamily("Roboto", sansPaths);

  final flutterRoot = _findFlutterSdkRoot();
  if (flutterRoot != null) {
    final materialIcons = "$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf";
    await loadFamily("MaterialIcons", [materialIcons]);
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
