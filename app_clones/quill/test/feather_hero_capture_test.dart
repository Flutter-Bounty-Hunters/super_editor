import "dart:io";
import "dart:ui" as ui;

import "package:feather/features/editor/quill_editor_view.dart";
import "package:feather/infrastructure/editor/document/quill_attributions.dart";
import "package:feather/infrastructure/editor/document/quill_nodes.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:flutter/foundation.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

const _kHeroOut = String.fromEnvironment("FEATHER_HERO_OUT");

/// Captures a crisp 2× Retina full-window showcase screenshot (`2400×1520` px)
/// of the Feather rich text editor populated with original showcase content.
///
/// Run with:
/// `flutter test --no-pub --dart-define=FEATHER_HERO_OUT=../../website/assets/images/feather_hero_window.png test/feather_hero_capture_test.dart`
void main() {
  testWidgets(
    "captures Feather 2x hero window screenshot",
    skip: _kHeroOut.isEmpty,
    (tester) async {
      await tester.runAsync(_loadRealFeatherFonts);

      debugDisableShadows = false;
      final previousPlatform = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = previousPlatform);
      addTearDown(() => debugDisableShadows = true);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const stageSize = Size(1040, 580);
      await tester.binding.setSurfaceSize(stageSize);
      tester.view.devicePixelRatio = 1.0;

      final boundaryKey = GlobalKey();
      late QuillCloneController controller;

      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              useMaterial3: true,
              fontFamily: QuillTypography.sansSerifFamily,
              scaffoldBackgroundColor: QuillColors.pageBackground,
              colorScheme: const ColorScheme.light(
                primary: QuillColors.activeBlue,
                surface: QuillColors.pageBackground,
                onSurface: QuillColors.textPrimary,
              ),
            ),
            home: Scaffold(
              backgroundColor: Colors.white,
              body: QuillEditorView(
                themeMode: QuillThemeMode.snowFull,
                initialDocument: _createFeatherHeroDocument(),
                onControllerReady: (c) => controller = c,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Place caret cleanly at the end of the closing line so the editor looks live and ready.
      final closingNode = controller.document.getNodeById("closing")! as TextNode;
      controller.composer.setSelectionWithReason(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: closingNode.id,
            nodePosition: TextNodePosition(offset: closingNode.text.length),
          ),
        ),
        SelectionReason.userInteraction,
      );
      controller.focusEditor();
      await tester.pump(const Duration(milliseconds: 50));

      final bytes = await tester.runAsync(() async {
        final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        return byteData!.buffer.asUint8List();
      });

      final outFile = File(_kHeroOut);
      outFile.parent.createSync(recursive: true);
      outFile.writeAsBytesSync(bytes!);
    },
  );
}

MutableDocument _createFeatherHeroDocument() {
  final introText = AttributedText(
    "Feather is a lightweight rich text editor built for crisp prose and structured thinking. "
    "Move effortlessly between expressive typography, inline formulas, and clean block layout, without fighting your tools.",
  )
      .addAttribution(boldAttribution, const SpanRange(0, 6))
      .addAttribution(
        LinkAttribution.fromUri(Uri.parse("https://supereditor.dev/feather")),
        const SpanRange(25, 40),
      )
      .addAttribution(
        const BackgroundColorAttribution(Color(0xFFCFFAFE)),
        const SpanRange(52, 62),
      )
      .addAttribution(
        const ColorAttribution(Color(0xFF0F766E)),
        const SpanRange(52, 62),
      )
      .addAttribution(
        const QuillFontAttribution("serif"),
        const SpanRange(115, 134),
      )
      .addAttribution(
        italicsAttribution,
        const SpanRange(115, 134),
      )
      .addAttribution(
        codeAttribution,
        const SpanRange(158, 175),
      );

  final quoteText = AttributedText(
    "Good tools disappear beneath your fingers, leaving only the rhythm of the words and the structure of the page.",
  ).addAttribution(const QuillFontAttribution("serif"), const SpanRange(0, 109));

  final formulaText = AttributedText("Render clean inline math like ")
      .insert(
        textToInsert: AttributedText("", null, const {0: QuillFormulaPlaceholder(r"E = \frac{h c}{\lambda}")}),
        startOffset: 30,
      )
      .insertString(
        textToInsert: " alongside syntax-highlighted code and structured tables.",
        startOffset: 31,
      );

  final closingText = AttributedText("Ready to draft your next specification, guide, or field note?")
      .addAttribution(italicsAttribution, const SpanRange(0, 60));

  List<List<QuillTableCell>> tableRows(List<List<String>> grid) {
    return [
      for (var r = 0; r < grid.length; r++)
        [
          for (var c = 0; c < grid[r].length; c++)
            QuillTableCell(
              id: "cell-$r-$c",
              text: r == 0
                  ? AttributedText(grid[r][c]).addAttribution(boldAttribution, SpanRange(0, grid[r][c].length - 1))
                  : AttributedText(grid[r][c]),
            ),
        ],
    ];
  }

  return MutableDocument(
    nodes: [
      ParagraphNode(
        id: "title",
        text: AttributedText("Feather Field Notes"),
        metadata: const {
          "blockType": header1Attribution,
          QuillMetadataKeys.textAlign: "center",
        },
      ),
      ParagraphNode(id: "spacer-1", text: AttributedText()),
      ParagraphNode(
        id: "intro",
        text: introText,
      ),
      ParagraphNode(
        id: "quote",
        text: quoteText,
        metadata: const {"blockType": blockquoteAttribution},
      ),
      ParagraphNode(
        id: "section-checklist",
        text: AttributedText("Release Highlights"),
        metadata: const {"blockType": header2Attribution},
      ),
      TaskNode(
        id: "check-1",
        text: AttributedText("Inline formatting, WYSIWYG font pickers, and 35-swatch color palettes"),
        isComplete: true,
      ),
      TaskNode(
        id: "check-2",
        text: AttributedText("Nested ordered lists, interactive checklists, and bidirectional RTL alignment"),
        isComplete: true,
      ),
      TaskNode(
        id: "check-3",
        text: AttributedText("Syntax-highlighted code blocks, inline TeX formulas, media embeds, and tables"),
        isComplete: false,
      ),
      QuillCodeBlockLineNode(
        id: "code-1",
        text: AttributedText("const editor = new Feather('#workspace', {"),
        language: "javascript",
      ),
      QuillCodeBlockLineNode(
        id: "code-2",
        text: AttributedText("  modules: { syntax: true, formula: true, table: true },"),
        language: "javascript",
      ),
      QuillCodeBlockLineNode(
        id: "code-3",
        text: AttributedText("  theme: 'snow'"),
        language: "javascript",
      ),
      QuillCodeBlockLineNode(
        id: "code-4",
        text: AttributedText("});"),
        language: "javascript",
      ),
      ParagraphNode(
        id: "formula-line",
        text: formulaText,
      ),
      QuillTableNode(
        id: "hero-table",
        rows: tableRows([
          ["Module", "Interaction", "Status"],
          ["Formatting & Pickers", "Toolbar + Cmd+B / I / U", "Ready"],
          ["Inline Formulas", "TeX Popover + Live Render", "Ready"],
          ["Structured Tables", "Tab / Shift+Tab / Arrows", "Ready"],
        ]),
      ),
      ParagraphNode(id: "spacer-2", text: AttributedText()),
      ParagraphNode(
        id: "closing",
        text: closingText,
      ),
    ],
  );
}

Future<void> _loadRealFeatherFonts() async {
  Future<void> loadFamily(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.syncValue(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await loadFamily(QuillTypography.sansSerifFamily, [
    "assets/fonts/Open_Sans/static/OpenSans-Regular.ttf",
    "assets/fonts/Open_Sans/static/OpenSans-Italic.ttf",
    "assets/fonts/Open_Sans/static/OpenSans-Medium.ttf",
    "assets/fonts/Open_Sans/static/OpenSans-Bold.ttf",
    "assets/fonts/Open_Sans/static/OpenSans-BoldItalic.ttf",
  ]);
  await loadFamily(QuillTypography.serifFamily, [
    "assets/fonts/EB_Garamond/static/EBGaramond-Regular.ttf",
    "assets/fonts/EB_Garamond/static/EBGaramond-Italic.ttf",
    "assets/fonts/EB_Garamond/static/EBGaramond-Bold.ttf",
    "assets/fonts/EB_Garamond/static/EBGaramond-BoldItalic.ttf",
  ]);
  await loadFamily(QuillTypography.monospaceFamily, [
    "assets/fonts/Fira_Mono/FiraMono-Regular.ttf",
    "assets/fonts/Fira_Mono/FiraMono-Bold.ttf",
  ]);
}
