import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:website/spindle/spindle_ancillary.dart";
import "package:website/spindle/spindle_features_data.dart";
import "package:website/spindle/spindle_header.dart";
import "package:website/spindle/spindle_hero.dart";
import "package:website/spindle/spindle_logo.dart";
import "package:website/spindle/spindle_page.dart";
import "package:website/spindle/spindle_theme.dart";

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  const snapshotDir = String.fromEnvironment("SPINDLE_SNAPSHOT_DIR");

  testWidgets("SpindlePage renders desktop showcase cleanly with strict copy hygiene", (tester) async {
    _setViewport(tester, const Size(1440, 960));

    await tester.pumpWidget(
      const MaterialApp(
        home: SpindlePage(),
      ),
    );
    await tester.pumpAndSettle();

    // Hero headline and 2x full-window screenshot
    expect(find.text("Where every team conversation moves in sync."), findsOneWidget);
    expect(find.byKey(SpindleHero.heroScreenshotKey), findsOneWidget);

    // Header must remain 100% Spindle-focused with zero Super Editor upsell text
    expect(
      find.descendant(
        of: find.byType(SpindleHeader),
        matching: find.textContaining("Super Editor"),
      ),
      findsNothing,
    );

    // All 16 feature titles render across 4 chapters
    var totalFeatures = 0;
    for (final chapter in SpindleCatalog.chapters) {
      expect(find.text(chapter.title), findsOneWidget);
      for (final feature in chapter.features) {
        totalFeatures++;
        expect(find.text(feature.title), findsAtLeastNWidgets(1));
      }
    }
    expect(totalFeatures, 16);

    // Why Spindle highlights & dedicated bottom Super Editor spotlight
    expect(find.text("WHY SPINDLE"), findsOneWidget);
    expect(find.byType(SpindleHighlightsSection), findsOneWidget);
    expect(find.text("BUILT WITH SUPER EDITOR"), findsAtLeastNWidgets(1));
    expect(find.text("Build team chat like Spindle."), findsOneWidget);
    expect(find.byType(SpindleSuperEditorSection), findsOneWidget);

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
      expect(lower, isNot(contains("slack")), reason: "Target brand found in: $text");
      expect(lower, isNot(contains("relay")), reason: "Old brand found in: $text");
      expect(lower, isNot(contains("pure dart")), reason: "Inaccurate Dart claim found in: $text");
      expect(lower, isNot(contains("100%")), reason: "Hyperbolic 100% claim found in: $text");
      expect(lower, isNot(contains("powered by")), reason: "Boilerplate 'powered by' found in: $text");
    }
  });

  testWidgets("SpindlePage mobile layout uses left-bleed hero window and working drawer", (tester) async {
    _setViewport(tester, const Size(390, 844));

    await tester.pumpWidget(
      const MaterialApp(
        home: SpindlePage(),
      ),
    );
    await tester.pumpAndSettle();

    // Hero uses enlarged left-bleed full-window screenshot
    final heroFinder = find.byKey(SpindleHero.heroScreenshotKey);
    expect(heroFinder, findsOneWidget);
    final imageWidget = tester.widget<Image>(heroFinder);
    expect((imageWidget.image as AssetImage).assetName, "assets/images/spindle_hero_window.png");

    final rect = tester.getRect(heroFinder);
    expect(rect.width, greaterThan(390));
    expect(-rect.left / rect.width, closeTo(0.26, 0.03));
    expect(rect.right, lessThan(390));

    // Mobile drawer opens and closes cleanly
    await tester.tap(find.bySemanticsLabel("Open menu"));
    await tester.pumpAndSettle();
    expect(find.byType(SpindleMobileMenu), findsOneWidget);
    expect(find.text("← Back to SuperEditor.dev"), findsOneWidget);

    await tester.tap(find.bySemanticsLabel("Close menu"));
    await tester.pumpAndSettle();
    expect(find.byType(SpindleMobileMenu), findsNothing);
  });

  testWidgets("SpindlePage routes cleanly at /spindle and navigates back to /", (tester) async {
    _setViewport(tester, const Size(1280, 900));

    await tester.pumpWidget(
      MaterialApp(
        initialRoute: SpindlePage.routeName,
        routes: {
          "/": (_) => const Scaffold(body: Center(child: Text("SuperEditor Home"))),
          SpindlePage.routeName: (_) => const SpindlePage(),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SpindlePage), findsOneWidget);

    await tester.ensureVisible(find.text("EXPLORE SUPER EDITOR"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("EXPLORE SUPER EDITOR"));
    await tester.pumpAndSettle();

    expect(find.text("SuperEditor Home"), findsOneWidget);
  });

  testWidgets(
    "captures desktop and mobile visual QA snapshots for SpindlePage",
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

      // 01. Logo close-up on light and dark canvases across 16px, 32px, and 48px sizes
      final logoKey = GlobalKey();
      _setViewport(tester, const Size(680, 320));
      await tester.pumpWidget(
        RepaintBoundary(
          key: logoKey,
          child: const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              backgroundColor: SpindleTheme.canvas,
              body: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SpindleLogo(iconSize: 48, fontSize: 36),
                          SizedBox(width: 36),
                          SpindleLogoMark(size: 32),
                          SizedBox(width: 18),
                          SpindleLogoMark(size: 16),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ColoredBox(
                      color: SpindleTheme.brandDeep,
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SpindleLogo(iconSize: 48, fontSize: 36, onDark: true),
                            SizedBox(width: 36),
                            SpindleLogoMark(size: 32, onDark: true),
                            SizedBox(width: 18),
                            SpindleLogoMark(size: 16, onDark: true),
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
            home: SpindlePage(),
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

      await scrollDesktopTo(960, "03_pillars_and_intro.png");
      await scrollDesktopTo(1750, "04_features.png");
      await tester.ensureVisible(find.text("WHY SPINDLE"));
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
            home: SpindlePage(),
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

      await tester.ensureVisible(find.text("INSIDE THE COMPOSER"));
      await tester.pumpAndSettle();
      await scrollMobileTo(mobileScroll.offset - 40, "08_mobile_intro_and_grid.png");

      await tester.ensureVisible(find.text("Live inline formatting & toolbar sync").first);
      await tester.pumpAndSettle();
      await scrollMobileTo(mobileScroll.offset - 220, "09_mobile_feature.png");

      await tester.ensureVisible(find.text("WHY SPINDLE"));
      await tester.pumpAndSettle();
      await scrollMobileTo(mobileScroll.offset - 40, "10_mobile_highlights.png");

      await tester.ensureVisible(find.text("Build team chat like Spindle."));
      await tester.pumpAndSettle();
      await scrollMobileTo(mobileScroll.offset - 70, "11_mobile_super_editor.png");

      await scrollMobileTo(mobileScroll.position.maxScrollExtent, "12_mobile_footer.png");

      // Mobile open drawer over dimmed scrim
      mobileScroll.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel("Open menu"));
      await tester.pumpAndSettle();
      await captureBoundary(mobileKey, "13_mobile_menu.png");
    },
  );
}

Future<void> _loadRealSnapshotFonts() async {
  Future<void> loadFamily(String family, List<String> paths) async {
    final existing = paths.where((p) => File(p).existsSync()).toList();
    if (existing.isEmpty) {
      return;
    }
    final loader = FontLoader(family);
    for (final path in existing) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await loadFamily(SpindleTheme.fontFamily, [
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
  ]);
  await loadFamily("Roboto", [
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
  ]);

  final materialFont = _findMaterialIconsFont();
  if (materialFont != null) {
    await loadFamily("MaterialIcons", [materialFont.path]);
  }
}

File? _findMaterialIconsFont() {
  final envRoot = Platform.environment["FLUTTER_ROOT"];
  if (envRoot != null && envRoot.isNotEmpty) {
    final candidate = File("$envRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf");
    if (candidate.existsSync()) {
      return candidate;
    }
  }
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++) {
    final candidate = File("${dir.path}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf");
    if (candidate.existsSync()) {
      return candidate;
    }
    final sibling = File("${dir.path}/material_fonts/MaterialIcons-Regular.otf");
    if (sibling.existsSync()) {
      return sibling;
    }
    final parent = dir.parent;
    if (parent.path == dir.path) {
      break;
    }
    dir = parent;
  }
  return null;
}
