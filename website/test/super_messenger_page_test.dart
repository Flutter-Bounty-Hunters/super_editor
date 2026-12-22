import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:website/super_messenger/super_messenger_ancillary.dart";
import "package:website/super_messenger/super_messenger_features_data.dart";
import "package:website/super_messenger/super_messenger_header.dart";
import "package:website/super_messenger/super_messenger_hero.dart";
import "package:website/super_messenger/super_messenger_logo.dart";
import "package:website/super_messenger/super_messenger_page.dart";
import "package:website/super_messenger/super_messenger_theme.dart";

void _setViewport(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  const snapshotDir = String.fromEnvironment("SUPER_MESSENGER_SNAPSHOT_DIR");

  testWidgets("SuperMessengerPage renders desktop showcase cleanly with strict copy hygiene", (tester) async {
    _setViewport(tester, const Size(1440, 960));

    await tester.pumpWidget(
      const MaterialApp(
        home: SuperMessengerPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Hero headline and 3 genuine 2x mobile phone screenshots
    expect(find.text("Conversations that feel alive."), findsOneWidget);
    expect(find.byKey(SuperMessengerHero.heroInboxScreenshotKey), findsOneWidget);
    expect(find.byKey(SuperMessengerHero.heroScreenshotKey), findsOneWidget);
    expect(find.byKey(SuperMessengerHero.heroBackdropScreenshotKey), findsOneWidget);

    // Header must remain 100% Super Messenger-focused with zero Super Editor upsell text
    expect(
      find.descendant(
        of: find.byType(SuperMessengerHeader),
        matching: find.textContaining("Super Editor"),
      ),
      findsNothing,
    );

    // All 14 feature titles render across 4 chapters
    var totalFeatures = 0;
    for (final chapter in SuperMessengerCatalog.chapters) {
      expect(find.text(chapter.title), findsOneWidget);
      for (final feature in chapter.features) {
        totalFeatures++;
        expect(find.text(feature.title), findsAtLeastNWidgets(1));
      }
    }
    expect(totalFeatures, 14);

    // Why Super Messenger highlights & dedicated bottom Super Editor spotlight
    expect(find.text("WHY SUPER MESSENGER"), findsOneWidget);
    expect(find.byType(SuperMessengerHighlightsSection), findsOneWidget);
    expect(find.text("BUILT WITH SUPER EDITOR"), findsOneWidget);
    expect(find.text("Build an editor like Super Messenger."), findsOneWidget);
    expect(find.byType(SuperMessengerSuperEditorSection), findsOneWidget);

    // Exhaustive copy hygiene sweep: zero target-brand text, zero inaccurate claims, zero boilerplate
    const forbiddenTerms = <String>[
      "apple",
      "ios",
      "iphone",
      "ipad",
      "imessage",
      "facetime",
      "siri",
      "pure dart",
      "100%",
      "powered by",
    ];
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
      for (final term in forbiddenTerms) {
        expect(lower, isNot(contains(term)), reason: "Forbidden term '$term' found in: $text");
      }
    }
  });

  testWidgets("SuperMessengerPage mobile layout shows centered uncropped mobile phone screenshot and working drawer",
      (tester) async {
    _setViewport(tester, const Size(390, 844));

    await tester.pumpWidget(
      const MaterialApp(
        home: SuperMessengerPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Hero shows a clean, uncropped portrait mobile phone screenshot centered in the viewport
    final heroFinder = find.byKey(SuperMessengerHero.heroScreenshotKey);
    expect(heroFinder, findsOneWidget);
    expect(find.byKey(SuperMessengerHero.heroInboxScreenshotKey), findsNothing);
    expect(find.byKey(SuperMessengerHero.heroBackdropScreenshotKey), findsNothing);

    final imageWidget = tester.widget<Image>(heroFinder);
    expect((imageWidget.image as AssetImage).assetName, SuperMessengerCatalog.heroConversationImageAsset);

    final rect = tester.getRect(heroFinder);
    expect(rect.left, greaterThan(0));
    expect(rect.right, lessThan(390));
    expect(rect.height, greaterThan(rect.width));

    // Mobile drawer opens and closes cleanly
    await tester.tap(find.bySemanticsLabel("Open menu"));
    await tester.pumpAndSettle();
    expect(find.byType(SuperMessengerMobileMenu), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SuperMessengerMobileMenu),
        matching: find.text("← Back to SuperEditor.dev"),
      ),
      findsOneWidget,
    );

    await tester.tap(find.bySemanticsLabel("Close menu"));
    await tester.pumpAndSettle();
    expect(find.byType(SuperMessengerMobileMenu), findsNothing);
  });

  testWidgets("SuperMessengerPage routes cleanly at /super-messenger and navigates back to /", (tester) async {
    _setViewport(tester, const Size(1280, 900));

    await tester.pumpWidget(
      MaterialApp(
        initialRoute: SuperMessengerPage.routeName,
        routes: {
          "/": (_) => const Scaffold(body: Center(child: Text("SuperEditor Home"))),
          SuperMessengerPage.routeName: (_) => const SuperMessengerPage(),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SuperMessengerPage), findsOneWidget);

    await tester.ensureVisible(find.text("Explore Super Editor"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Explore Super Editor"));
    await tester.pumpAndSettle();

    expect(find.text("SuperEditor Home"), findsOneWidget);
  });

  testWidgets(
    "captures desktop and mobile visual QA snapshots for SuperMessengerPage",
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
              backgroundColor: SuperMessengerTheme.canvas,
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SuperMessengerWordmark(markSize: 52, fontSize: 40),
                    SizedBox(height: 36),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SuperMessengerLogoMark(size: 16),
                        SizedBox(width: 24),
                        SuperMessengerLogoMark(size: 32),
                        SizedBox(width: 24),
                        SuperMessengerLogoMark(size: 64),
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
            home: SuperMessengerPage(),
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

      await tester.ensureVisible(find.byType(SuperMessengerHighlightsSection));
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
            home: SuperMessengerPage(),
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

      await tester.ensureVisible(find.text("EXPLORE SUPER MESSENGER"));
      await tester.pumpAndSettle();
      await captureBoundary(mobileKey, "08_mobile_intro_grid.png");

      await tester.ensureVisible(find.text("Inline formatting sheet").first);
      await tester.pumpAndSettle();
      await captureBoundary(mobileKey, "09_mobile_feature.png");

      await tester.ensureVisible(find.text("WHY SUPER MESSENGER"));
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
