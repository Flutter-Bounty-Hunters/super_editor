import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:medium/features/editor/medium_editor_screen.dart";
import "package:medium/infrastructure/editor/document/medium_attributions.dart";
import "package:medium/infrastructure/editor/document/medium_nodes.dart";
import "package:medium/infrastructure/theme/medium_theme.dart";
import "package:super_editor/super_editor.dart";

/// Opt-in 2x Retina hero screenshot capture for the Byline showcase webpage.
///
/// Run:
///   flutter test test/byline_hero_capture_test.dart \
///     --dart-define=BYLINE_HERO_OUT=../../website/assets/images/byline_hero_window.png
void main() {
  const outPath = String.fromEnvironment("BYLINE_HERO_OUT");

  testWidgets(
    "captures 2x Retina full-window hero screenshot for Byline",
    skip: outPath.isEmpty,
    (tester) async {
      await tester.runAsync(_loadRealFonts);

      final prevShadows = debugDisableShadows;
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = prevShadows);

      const logicalSize = Size(1200, 760);
      await tester.binding.setSurfaceSize(logicalSize);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final boundaryKey = GlobalKey();
      final screenKey = GlobalKey<MediumEditorScreenState>();

      final doc = MutableDocument(
        nodes: [
          ParagraphNode(
            id: "kicker",
            text: AttributedText("INDEPENDENT PRESS · ISSUE 14"),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
          ParagraphNode(
            id: "title",
            text: AttributedText("The quiet craft of publishing"),
            metadata: const {NodeMetadata.blockType: header1Attribution},
          ),
          ParagraphNode(
            id: "subtitle",
            text: AttributedText(
              "Why essays endure when every distraction recedes.",
            ),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
          MediumImageNode(
            id: "hero_image",
            scene: MediumArtworkScene.pacificCoast,
            placement: MediumImagePlacement.columnWidth,
            aspectRatio: 2.55,
            intrinsicWidth: 1600,
            isFeatured: true,
            altText: "Morning coastal cliffs catching warm dawn light.",
            caption: "Morning light along the headland — photographed on 120mm film.",
          ),
          ParagraphNode(
            id: "lead",
            text: AttributedText(
              "When a page respects the reader’s attention, the interface fades completely. Generous margins breathe, serif letterforms settle into an unhurried rhythm, and an independent essay carries the weight of a printed broadsheet.",
            ),
            metadata: const {
              MediumMetadataKeys.dropCap: true,
              MediumMetadataKeys.privateNote: "Verify print pull-quote before publishing.",
            },
          ),
        ],
      );

      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              useMaterial3: true,
              fontFamily: MediumThemeData.sansFontFamily,
              fontFamilyFallback: MediumThemeData.sansFontFallback,
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF1A8917),
                brightness: Brightness.light,
              ),
              scaffoldBackgroundColor: MediumThemeData.light.canvasBackground,
            ),
            home: MediumEditorScreen(
              key: screenKey,
              brandName: "Byline",
              authorName: "Clara Vance",
              initialDocument: doc,
              topCanvasPadding: 28,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      // Place selection cleanly out of the way so the hero showcases a crisp finished draft.
      screenKey.currentState!.editor.execute([const ClearSelectionRequest()]);
      await tester.pump();
      await tester.pump();

      await tester.runAsync(() async {
        final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final file = File(outPath);
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(byteData!.buffer.asUint8List());
      });

      expect(File(outPath).existsSync(), isTrue);
    },
  );
}

Future<void> _loadRealFonts() async {
  Future<void> loadFamily(String family, List<String> paths) async {
    final loader = FontLoader(family);
    var added = false;
    for (final path in paths) {
      final file = File(path);
      if (file.existsSync()) {
        final bytes = file.readAsBytesSync();
        loader.addFont(Future.syncValue(ByteData.sublistView(bytes)));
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
    if (materialFonts.isNotEmpty) ...[
      "$materialFonts/Roboto-Regular.ttf",
      "$materialFonts/Roboto-Medium.ttf",
      "$materialFonts/Roboto-Bold.ttf",
      "$materialFonts/Roboto-Italic.ttf",
      "$materialFonts/Roboto-BoldItalic.ttf",
    ],
    "/System/Library/Fonts/SFNS.ttf",
  ];

  final serifFonts = <String>[
    "/System/Library/Fonts/Supplemental/Georgia.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Italic.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Bold.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Bold Italic.ttf",
    ...sansFonts,
  ];

  await loadFamily(".AppleSystemUIFont", sansFonts);
  await loadFamily("Roboto", sansFonts);
  await loadFamily("Georgia", serifFonts);
  await loadFamily("Charter", serifFonts);
  await loadFamily("Menlo", ["/System/Library/Fonts/SFNSMono.ttf"]);
  if (materialFonts.isNotEmpty) {
    await loadFamily("MaterialIcons", ["$materialFonts/MaterialIcons-Regular.otf"]);
  }
}
