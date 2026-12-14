import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:medium/app.dart";
import "package:medium/features/editor/medium_editor_screen.dart";
import "package:super_editor/super_editor.dart";

/// On-demand visual verification capture test (`1440×900`) using real macOS serif/sans/mono fonts.
///
/// Run with:
///   flutter test test/medium_visual_capture_test.dart --dart-define=MEDIUM_CAPTURE_DIR=/tmp/medium_preview
void main() {
  const captureDir = String.fromEnvironment("MEDIUM_CAPTURE_DIR");

  testWidgets(
    "captures Medium Web Story Editor visual reference states at 1440x900",
    skip: captureDir.isEmpty,
    (tester) async {
      await tester.runAsync(_loadRealTestFonts);

      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final outDir = Directory(captureDir)..createSync(recursive: true);
      final GlobalKey boundaryKey = GlobalKey();

      Future<void> capture(String filename) async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final pngBytes = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1.0);
          final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          return byteData!.buffer.asUint8List();
        });
        File("${outDir.path}/$filename").writeAsBytesSync(pngBytes!);
      }

      // 1. Light default showcase (Header, Title, Subtitle, Drop Cap lead, Outset featured photo)
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: const MediumCloneApp(),
        ),
      );
      await capture("01_medium_light_hero.png");

      final state = tester.state<MediumEditorScreenState>(find.byType(MediumEditorScreen));

      // 2. Mid-paragraph selection -> Live word count in header + dark floating selection toolbar (NO Drop Cap)
      final leadText = (state.document.getNodeById("lead_dropcap")! as ParagraphNode).text.toPlainText();
      final boldStart = leadText.indexOf("ribbon of forty buttons");
      state.editor.execute([
        ChangeSelectionRequest(
          DocumentSelection(
            base: DocumentPosition(nodeId: "lead_dropcap", nodePosition: TextNodePosition(offset: boldStart)),
            extent: DocumentPosition(
              nodeId: "lead_dropcap",
              nodePosition: TextNodePosition(offset: boldStart + "ribbon of forty buttons".length),
            ),
          ),
          SelectionChangeType.expandSelection,
          SelectionReason.userInteraction,
        ),
      ]);
      await capture("02_medium_selection_toolbar_body.png");

      // 3. Paragraph-start selection -> Contextual Drop Cap button visible & active (`#B5E5A4`)
      state.editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection(
            base: DocumentPosition(nodeId: "lead_dropcap", nodePosition: TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: "lead_dropcap", nodePosition: TextNodePosition(offset: 28)),
          ),
          SelectionChangeType.expandSelection,
          SelectionReason.userInteraction,
        ),
      ]);
      await capture("03_medium_selection_toolbar_dropcap.png");

      // 4. Image selected -> `#0F730D` green ring + Dark Floating Image Toolbar (`S08`)
      state.scrollController.jumpTo(260);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("medium_image_hero_photo")));
      await capture("04_medium_image_selected_toolbar.png");

      // 5. Scroll to Section Header -> select text to verify disabled `B`/`i` (`#616160`) + active Large `T` (`S03`)
      state.scrollController.jumpTo(780);
      await tester.pumpAndSettle();
      state.editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection(
            base: DocumentPosition(nodeId: "section_header_1", nodePosition: TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: "section_header_1", nodePosition: TextNodePosition(offset: 20)),
          ),
          SelectionChangeType.expandSelection,
          SelectionReason.userInteraction,
        ),
      ]);
      await capture("05_medium_header_toolbar_disabled_bi.png");

      // 6. Scroll to Blockquote, amber `TK` gutter badge + Private Note, Pull Quote & Code Block + Language Popover (`S07`, `S09`, `C02`)
      state.editor.execute([const ClearSelectionRequest()]);
      state.scrollController.jumpTo(1280);
      await tester.pumpAndSettle();
      state.editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "code_block_1", nodePosition: TextNodePosition(offset: 12)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("medium_code_lang_button_code_block_1")));
      await capture("06_medium_tk_quotes_codeblock_popover.png");

      // Close language popover & scroll to bottom (Divider, Photo Grid, Link Preview, List, Expanded `+` 6-icon menu `S06`)
      await tester.tapAt(const Offset(50, 200));
      await tester.pumpAndSettle();
      state.scrollController.jumpTo(state.scrollController.position.maxScrollExtent);
      await tester.pumpAndSettle();
      state.editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "trailing_empty", nodePosition: TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pumpAndSettle();
      state.setPlusMenuExpanded(expanded: true);
      await capture("07_medium_embeds_and_plus_menu.png");

      // 8. Top `...` Overflow Menu (`S12`) + Bottom Keyboard Shortcuts Bar (`⌘+?`)
      state
        ..setPlusMenuExpanded(expanded: false)
        ..scrollController.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("medium_overflow_button")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("medium_menu_shortcuts")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("medium_overflow_button")));
      await capture("08_medium_overflow_and_shortcuts.png");

      // Close overflow menu & open 2-column Story Preview Publish modal (`S13`) via TK alert
      await tester.tapAt(const Offset(50, 200));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("medium_publish_button")));
      await tester.pumpAndSettle();
      await capture("09_medium_tk_publish_warning.png");

      await tester.tap(find.byKey(const Key("medium_tk_dialog_continue")));
      await capture("10_medium_publish_modal.png");

      // 11. Dark Mode (2026 refresh, `#171717` canvas, `#D6D6D6` ink)
      await tester.tap(find.byKey(const Key("medium_publish_modal_close")));
      await tester.pumpAndSettle();
      state.setDarkMode(enabled: true);
      await capture("11_medium_dark_mode.png");

      // 12. Positional Kicker / Title / Subtitle left-gutter guides (`S02`, `C01`)
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: MediumCloneApp(
            key: const ValueKey("kicker_capture"),
            initialDocument: MutableDocument(
              nodes: [
                ParagraphNode(
                  id: "k1",
                  text: AttributedText("FIELD NOTES ON PUBLISHING"),
                  metadata: const {NodeMetadata.blockType: header2Attribution},
                ),
                ParagraphNode(
                  id: "t1",
                  text: AttributedText("Designing Calm Writing Interfaces"),
                  metadata: const {NodeMetadata.blockType: header1Attribution},
                ),
                ParagraphNode(
                  id: "s1",
                  text: AttributedText("How invisible chrome elevates longform editorial craft"),
                  metadata: const {NodeMetadata.blockType: header2Attribution},
                ),
                ParagraphNode(
                  id: "p1",
                  text: AttributedText(),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final kState = tester.state<MediumEditorScreenState>(find.byType(MediumEditorScreen));
      kState.editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "t1", nodePosition: TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await capture("12_medium_kicker_title_subtitle_guides.png");
    },
  );
}

Future<void> _loadRealTestFonts() async {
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

  final flutterRoot = _findFlutterSdkRoot();
  final materialFonts = flutterRoot != null ? "$flutterRoot/bin/cache/artifacts/material_fonts" : "";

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
