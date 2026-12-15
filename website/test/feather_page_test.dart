import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:website/feather/feather_ancillary.dart";
import "package:website/feather/feather_features_data.dart";
import "package:website/feather/feather_header.dart";
import "package:website/feather/feather_hero.dart";
import "package:website/feather/feather_logo.dart";
import "package:website/feather/feather_page.dart";
import "package:website/feather/feather_theme.dart";

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  const snapshotDir = String.fromEnvironment("FEATHER_SNAPSHOT_DIR");

  testWidgets("FeatherPage renders desktop showcase cleanly with strict copy hygiene", (tester) async {
    _setViewport(tester, const Size(1440, 960));

    await tester.pumpWidget(
      const MaterialApp(
        home: FeatherPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Hero headline and 2x full-window screenshot
    expect(find.text("Your feather-light rich text editor."), findsOneWidget);
    expect(find.byKey(FeatherHero.heroScreenshotKey), findsOneWidget);

    // Header must remain 100% Feather-focused with zero Super Editor upsell text
    expect(
      find.descendant(
        of: find.byType(FeatherHeader),
        matching: find.textContaining("Super Editor"),
      ),
      findsNothing,
    );

    // All 11 feature titles render across 4 chapters
    var totalFeatures = 0;
    for (final chapter in FeatherCatalog.chapters) {
      expect(find.text(chapter.title), findsOneWidget);
      for (final feature in chapter.features) {
        totalFeatures++;
        expect(find.text(feature.title), findsAtLeastNWidgets(1));
      }
    }
    expect(totalFeatures, 11);

    // Why Feather highlights & dedicated bottom Super Editor spotlight
    expect(find.text("WHY FEATHER"), findsOneWidget);
    expect(find.byType(FeatherHighlightsSection), findsOneWidget);
    expect(find.text("BUILT WITH SUPER EDITOR"), findsOneWidget);
    expect(find.text("Build an editor like Feather."), findsOneWidget);
    expect(find.byType(FeatherSuperEditorSection), findsOneWidget);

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
      expect(lower, isNot(contains("quill")), reason: "Target brand found in: $text");
      expect(lower, isNot(contains("pure dart")), reason: "Inaccurate Dart claim found in: $text");
      expect(lower, isNot(contains("100%")), reason: "Hyperbolic 100% claim found in: $text");
      expect(lower, isNot(contains("powered by")), reason: "Boilerplate 'powered by' found in: $text");
    }
  });

  testWidgets("FeatherPage mobile layout uses left-bleed hero window and working drawer", (tester) async {
    _setViewport(tester, const Size(390, 844));

    await tester.pumpWidget(
      const MaterialApp(
        home: FeatherPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Hero uses enlarged left-bleed full-window screenshot
    final heroFinder = find.byKey(FeatherHero.heroScreenshotKey);
    expect(heroFinder, findsOneWidget);
    final imageWidget = tester.widget<Image>(heroFinder);
    expect((imageWidget.image as AssetImage).assetName, "assets/images/feather_hero_window.png");

    final rect = tester.getRect(heroFinder);
    expect(rect.width, greaterThan(390));
    expect(-rect.left / rect.width, closeTo(0.25, 0.03));
    expect(rect.right, lessThan(390));

    // Mobile drawer opens and closes cleanly
    await tester.tap(find.bySemanticsLabel("Open menu"));
    await tester.pumpAndSettle();
    expect(find.byType(FeatherMobileMenu), findsOneWidget);
    expect(find.text("← Back to SuperEditor.dev"), findsOneWidget);

    await tester.tap(find.bySemanticsLabel("Close menu"));
    await tester.pumpAndSettle();
    expect(find.byType(FeatherMobileMenu), findsNothing);
  });

  testWidgets("FeatherPage routes cleanly at /feather and navigates back to /", (tester) async {
    _setViewport(tester, const Size(1280, 900));

    await tester.pumpWidget(
      MaterialApp(
        initialRoute: FeatherPage.routeName,
        routes: {
          "/": (_) => const Scaffold(body: Center(child: Text("SuperEditor Home"))),
          FeatherPage.routeName: (_) => const FeatherPage(),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FeatherPage), findsOneWidget);

    await tester.ensureVisible(find.text("EXPLORE SUPER EDITOR"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("EXPLORE SUPER EDITOR"));
    await tester.pumpAndSettle();

    expect(find.text("SuperEditor Home"), findsOneWidget);
  });

  testWidgets(
    "captures desktop and mobile visual QA snapshots for FeatherPage",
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

      // 01. Logo close-up on light and dark canvases across 16px, 32px, and 64px sizes
      final logoKey = GlobalKey();
      _setViewport(tester, const Size(680, 320));
      await tester.pumpWidget(
        RepaintBoundary(
          key: logoKey,
          child: const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              backgroundColor: FeatherTheme.canvas,
              body: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FeatherLogo(iconSize: 48, fontSize: 36, showVersionBadge: true),
                          SizedBox(width: 36),
                          FeatherLogoMark(size: 32),
                          SizedBox(width: 18),
                          FeatherLogoMark(size: 16),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ColoredBox(
                      color: FeatherTheme.navy,
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FeatherLogo(iconSize: 48, fontSize: 36, onDark: true),
                            SizedBox(width: 36),
                            FeatherLogoMark(size: 32, onDark: true),
                            SizedBox(width: 18),
                            FeatherLogoMark(size: 16, onDark: true),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await captureBoundary(logoKey, "01_logo.png");

      // Desktop snapshots (1440x1080)
      final desktopKey = GlobalKey();
      _setViewport(tester, const Size(1440, 1080));
      await tester.pumpWidget(
        RepaintBoundary(
          key: desktopKey,
          child: const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: FeatherPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await captureBoundary(desktopKey, "02_hero.png");

      final desktopScroll = tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView)).controller!;
      Future<void> scrollDesktopTo(double offset, String filename) async {
        desktopScroll.jumpTo(offset.clamp(0.0, desktopScroll.position.maxScrollExtent));
        await tester.pumpAndSettle();
        await captureBoundary(desktopKey, filename);
      }

      await scrollDesktopTo(980, "03_pillars_and_intro.png");
      await scrollDesktopTo(1750, "04_features.png");
      await tester.ensureVisible(find.text("WHY FEATHER"));
      await tester.pumpAndSettle();
      await scrollDesktopTo(desktopScroll.offset - 80, "05_highlights.png");
      await scrollDesktopTo(desktopScroll.position.maxScrollExtent, "06_super_editor_and_footer.png");

      // Mobile snapshots (390x844)
      final mobileKey = GlobalKey();
      _setViewport(tester, const Size(390, 844));
      await tester.pumpWidget(
        RepaintBoundary(
          key: mobileKey,
          child: const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: FeatherPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await captureBoundary(mobileKey, "07_mobile_hero.png");

      final mobileScroll = tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView)).controller!;
      Future<void> scrollMobileTo(double offset, String filename) async {
        mobileScroll.jumpTo(offset.clamp(0.0, mobileScroll.position.maxScrollExtent));
        await tester.pumpAndSettle();
        await captureBoundary(mobileKey, filename);
      }

      await tester.ensureVisible(find.text("FEATURE TOUR"));
      await tester.pumpAndSettle();
      await scrollMobileTo(mobileScroll.offset - 60, "08_mobile_intro_and_grid.png");

      await tester.ensureVisible(find.text("Inline Styles & Quick Clean"));
      await tester.pumpAndSettle();
      await scrollMobileTo(mobileScroll.offset - 220, "09_mobile_feature_card.png");

      await tester.ensureVisible(find.text("WHY FEATHER"));
      await tester.pumpAndSettle();
      await scrollMobileTo(mobileScroll.offset - 40, "10_mobile_highlights.png");

      await tester.ensureVisible(find.text("BUILT WITH SUPER EDITOR"));
      await tester.pumpAndSettle();
      await scrollMobileTo(mobileScroll.offset - 80, "11_mobile_super_editor_cta.png");

      await scrollMobileTo(mobileScroll.position.maxScrollExtent, "12_mobile_footer.png");

      // Open mobile menu at top
      mobileScroll.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel("Open menu"));
      await tester.pumpAndSettle();
      await captureBoundary(mobileKey, "13_mobile_menu.png");
    },
  );
}

Future<void> _loadRealSnapshotFonts() async {
  final loader = FontLoader("Aeonik");
  const candidatePaths = [
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
  ];
  var loadedAny = false;
  for (final path in candidatePaths) {
    final file = File(path);
    if (file.existsSync()) {
      final bytes = file.readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
      loadedAny = true;
    }
  }
  if (loadedAny) {
    await loader.load();
  }

  // Load MaterialIcons from the active Flutter SDK so visual QA PNGs render real icons.
  final flutterBin = Process.runSync("which", ["flutter"]).stdout.toString().trim();
  if (flutterBin.isNotEmpty) {
    final sdkRoot = File(flutterBin).resolveSymbolicLinksSync();
    final binDir = File(sdkRoot).parent.parent.path;
    final iconsFont = File("$binDir/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf");
    if (iconsFont.existsSync()) {
      final bytes = iconsFont.readAsBytesSync();
      final iconLoader = FontLoader("MaterialIcons")..addFont(Future.value(ByteData.sublistView(bytes)));
      await iconLoader.load();
    }
  }
}
