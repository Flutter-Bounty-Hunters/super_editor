import "dart:io";
import "dart:ui" as ui;

import "package:feather/app.dart";
import "package:feather/features/editor/quill_bubble_toolbar.dart";
import "package:feather/features/editor/quill_default_documents.dart";
import "package:feather/features/editor/quill_editor_view.dart";
import "package:feather/features/editor/quill_snow_toolbar.dart";
import "package:feather/infrastructure/editor/components/quill_formula_widget.dart";
import "package:feather/infrastructure/editor/components/quill_text_components.dart";
import "package:feather/infrastructure/editor/document/quill_attributions.dart";
import "package:feather/infrastructure/editor/document/quill_delta_serializers.dart";
import "package:feather/infrastructure/editor/document/quill_nodes.dart";
import "package:feather/infrastructure/editor/quill_editor_commands.dart";
import "package:feather/infrastructure/editor/quill_reactions.dart";
import "package:feather/infrastructure/editor/quill_selection_state.dart";
import "package:feather/infrastructure/overlays/quill_snow_tooltip.dart";
import "package:feather/infrastructure/theme/quill_icons.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

const _kCaptureVisuals = bool.fromEnvironment("CAPTURE_QUILL_VISUALS");
const _kVisualOutDir = String.fromEnvironment(
  "QUILL_VISUAL_OUT_DIR",
  defaultValue: "/tmp/quill_visual_qa",
);

({MutableDocument document, MutableDocumentComposer composer, Editor editor}) _createHeadlessEditor(
  List<DocumentNode> nodes, {
  DocumentSelection? selection,
}) {
  final document = MutableDocument(nodes: nodes);
  final composer = MutableDocumentComposer(initialSelection: selection);
  final editor = createDefaultDocumentEditor(document: document, composer: composer);
  editor.requestHandlers.add(quillEditRequestHandler);
  editor.reactionPipeline.add(const QuillListAutofillReaction());
  return (document: document, composer: composer, editor: editor);
}

void main() {
  group("Quill v2.0.3 Engine & Commands", () {
    test("inline formats toggle and sub/super are mutually exclusive", () {
      final env = _createHeadlessEditor(
        [ParagraphNode(id: "p1", text: AttributedText("Hello Quill"))],
        selection: const DocumentSelection(
          base: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 0)),
          extent: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 5)),
        ),
      );

      env.editor.execute([
        const QuillToggleInlineFormatCommand(boldAttribution),
        const QuillToggleInlineFormatCommand(italicsAttribution),
        const QuillToggleInlineFormatCommand(codeAttribution),
        const QuillToggleInlineFormatCommand(subscriptAttribution),
      ]);

      final p1 = env.document.getNodeById("p1")! as ParagraphNode;
      final attrsAt0 = p1.text.getAllAttributionsAt(0);
      expect(attrsAt0, containsAll([boldAttribution, italicsAttribution, codeAttribution, subscriptAttribution]));

      // Switching to superscript must strip subscript automatically.
      env.editor.execute([const QuillToggleInlineFormatCommand(superscriptAttribution)]);
      final afterSuper = (env.document.getNodeById("p1")! as ParagraphNode).text.getAllAttributionsAt(0);
      expect(afterSuper, contains(superscriptAttribution));
      expect(afterSuper, isNot(contains(subscriptAttribution)));
    });

    test("exclusive font, size, color, and background replace prior values", () {
      final env = _createHeadlessEditor(
        [ParagraphNode(id: "p1", text: AttributedText("Styled"))],
        selection: const DocumentSelection(
          base: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 0)),
          extent: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 6)),
        ),
      );

      env.editor.execute([
        QuillSetExclusiveInlineFormatCommand(
          predicate: (a) => a is QuillFontAttribution,
          replacement: const QuillFontAttribution("serif"),
        ),
        QuillSetExclusiveInlineFormatCommand(
          predicate: (a) => a is QuillFontAttribution,
          replacement: const QuillFontAttribution("monospace"),
        ),
        QuillSetExclusiveInlineFormatCommand(
          predicate: (a) => a is QuillSizeAttribution,
          replacement: const QuillSizeAttribution("large"),
        ),
        QuillSetExclusiveInlineFormatCommand(
          predicate: (a) => a is ColorAttribution,
          replacement: const ColorAttribution(Color(0xFFE60000)),
        ),
        QuillSetExclusiveInlineFormatCommand(
          predicate: (a) => a is BackgroundColorAttribution,
          replacement: const BackgroundColorAttribution(Color(0xFFFFFF00)),
        ),
      ]);

      final formats = QuillActiveFormats.compute(document: env.document, composer: env.composer);
      expect(formats.font, "monospace");
      expect(formats.size, "large");
      expect(formats.textColor, const Color(0xFFE60000));
      expect(formats.backgroundColor, const Color(0xFFFFFF00));
    });

    test("RTL toggle couples align:right and inverts toolbar indent", () {
      final env = _createHeadlessEditor(
        [ParagraphNode(id: "p1", text: AttributedText("مرحبا"))],
        selection: const DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 0)),
        ),
      );

      env.editor.execute([const QuillToggleDirectionCommand()]);
      var p1 = env.document.getNodeById("p1")! as ParagraphNode;
      expect(p1.getMetadataValue(QuillMetadataKeys.direction), "rtl");
      expect(p1.getMetadataValue(QuillMetadataKeys.textAlign), "right");

      // Toolbar outdent (-1) under RTL increments logical indent (+1).
      env.editor.execute([const QuillChangeIndentCommand(-1)]);
      p1 = env.document.getNodeById("p1")! as ParagraphNode;
      expect(p1.getMetadataValue(QuillMetadataKeys.indent), 1);

      // Toggling RTL off clears both direction and coupled align:right.
      env.editor.execute([const QuillToggleDirectionCommand()]);
      p1 = env.document.getNodeById("p1")! as ParagraphNode;
      expect(p1.getMetadataValue(QuillMetadataKeys.direction), isNull);
      expect(p1.getMetadataValue(QuillMetadataKeys.textAlign), isNull);
    });

    test("line-oriented code block splits cleanly and propagates language across contiguous lines", () {
      final env = _createHeadlessEditor(
        [
          QuillCodeBlockLineNode(id: "c1", text: AttributedText("line 1"), language: "javascript"),
          QuillCodeBlockLineNode(id: "c2", text: AttributedText("line 2"), language: "javascript"),
          QuillCodeBlockLineNode(id: "c3", text: AttributedText("line 3"), language: "javascript"),
        ],
        selection: const DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "c2", nodePosition: TextNodePosition(offset: 0)),
        ),
      );

      // Change language on block -> all 3 contiguous lines update.
      env.editor.execute([const QuillSetCodeBlockLanguageCommand(anchorNodeId: "c1", language: "python")]);
      for (var i = 0; i < 3; i++) {
        expect((env.document.getNodeAt(i)! as QuillCodeBlockLineNode).language, "python");
      }

      // Toggle middle line off -> splits cleanly into code, paragraph, code.
      env.editor.execute([const QuillToggleCodeBlockCommand()]);
      expect(env.document.getNodeAt(0), isA<QuillCodeBlockLineNode>());
      expect(env.document.getNodeAt(1), isA<ParagraphNode>());
      expect(env.document.getNodeAt(2), isA<QuillCodeBlockLineNode>());
    });

    test("link normalization, video normalization, clean formatting, and list autofill", () {
      expect(normalizeQuillLinkUrl("hello@quilljs.com"), "mailto:hello@quilljs.com");
      expect(normalizeQuillLinkUrl("quilljs.com"), "https://quilljs.com");
      expect(
        normalizeQuillVideoUrl("https://www.youtube.com/watch?v=dQw4w9WgXcQ"),
        "https://www.youtube.com/embed/dQw4w9WgXcQ?showinfo=0",
      );
      expect(
        normalizeQuillVideoUrl("https://vimeo.com/123456789"),
        "https://player.vimeo.com/video/123456789",
      );

      final env = _createHeadlessEditor(
        [ParagraphNode(id: "p1", text: AttributedText("-"))],
        selection: const DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 1)),
        ),
      );

      // Typing space after '-' converts paragraph to bullet list via QuillListAutofillReaction.
      env.editor.execute([
        InsertTextRequest(
          documentPosition: const DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 1)),
          textToInsert: " ",
          attributions: const {},
        ),
      ]);
      expect(env.document.getNodeAt(0), isA<ListItemNode>());
      expect((env.document.getNodeAt(0)! as ListItemNode).type, ListItemType.unordered);
    });

    test("headless Quill v2 Table API mutations and Undo/Redo history", () {
      final env = _createHeadlessEditor(
        [ParagraphNode(id: "p1", text: AttributedText("Before table"))],
        selection: const DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 0)),
        ),
      );
      final history = QuillUndoHistory(coalesceDelay: Duration.zero)..reset(env.document, env.composer.selection);

      env.editor.execute([const QuillInsertTableCommand(rowCount: 2, columnCount: 2)]);
      history.record(env.document, env.composer.selection, forceNewEntry: true);

      final table = env.document.getNodeAt(1)! as QuillTableNode;
      expect(table.rowCount, 2);
      expect(table.columnCount, 2);

      env.editor.execute([
        QuillMutateTableCommand(
          tableNodeId: table.id,
          mutation: QuillTableMutation.insertRowBelow,
          rowIndex: 1,
        ),
        QuillMutateTableCommand(
          tableNodeId: table.id,
          mutation: QuillTableMutation.insertColumnRight,
          columnIndex: 1,
        ),
        QuillUpdateTableCellCommand(
          tableNodeId: table.id,
          rowIndex: 0,
          columnIndex: 0,
          text: AttributedText("Cell A1"),
        ),
      ]);
      history.record(env.document, env.composer.selection, forceNewEntry: true);

      final mutated = env.document.getNodeById(table.id)! as QuillTableNode;
      expect(mutated.rowCount, 3);
      expect(mutated.columnCount, 3);
      expect(mutated.rows[0][0].text.toPlainText(), "Cell A1");

      // Undo reverts to 2x2 table.
      expect(history.undo(env.editor), isTrue);
      final afterUndo = env.document.getNodeById(table.id)! as QuillTableNode;
      expect(afterUndo.rowCount, 2);
      expect(afterUndo.columnCount, 2);

      // Redo restores 3x3 table with Cell A1.
      expect(history.redo(env.editor), isTrue);
      final afterRedo = env.document.getNodeById(table.id)! as QuillTableNode;
      expect(afterRedo.rowCount, 3);
      expect(afterRedo.rows[0][0].text.toPlainText(), "Cell A1");
    });

    test("bidirectional Quill Delta v2 serialization round-trips full showcase document", () {
      final original = createQuillStandaloneDocument();
      final delta = documentToQuillDelta(original);
      final jsonOps = delta.toJson();

      // Verify key Quill v2 Delta attributes exist.
      final encoded = jsonOps.toString();
      expect(encoded, contains("header: 1"));
      expect(encoded, contains("align: center"));
      expect(encoded, contains("code: true"));
      expect(encoded, contains("blockquote: true"));
      expect(encoded, contains("list: checked"));
      expect(encoded, contains("list: unchecked"));
      expect(encoded, contains("code-block: javascript"));
      expect(encoded, contains("formula: e=mc^2"));

      // Round-trip back into a Super Editor MutableDocument.
      final restored = quillDeltaToDocument(delta);
      expect(restored.nodeCount, original.nodeCount);
      expect((restored.getNodeAt(0)! as ParagraphNode).text.toPlainText(), "Quill Rich Text Editor");
      expect((restored.getNodeAt(5)! as TaskNode).isComplete, isTrue);
      expect((restored.getNodeAt(7)! as TaskNode).indent, 1);
      expect((restored.getNodeAt(8)! as QuillCodeBlockLineNode).language, "javascript");
    });
  });

  group("Quill v2.0.3 Widget Fidelity & Zero Invented Chrome", () {
    testWidgets("default QuillApp renders authentic Snow Full editor with zero invented chrome", (tester) async {
      tester.view.physicalSize = const Size(1000, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const QuillApp());
      await tester.pumpAndSettle();

      // Authentic Snow Full toolbar & standalone content present.
      expect(find.byType(QuillSnowToolbar), findsOneWidget);
      expect(find.byType(QuillSvgIcon), findsWidgets);
      expect(find.text("Sans Serif"), findsOneWidget);
      expect(find.text("Normal"), findsOneWidget);
      expect(find.text("JavaScript"), findsOneWidget);

      // Strictly ZERO invented outer chrome.
      expect(find.byType(AppBar), findsNothing);
      expect(find.text("Snow Full"), findsNothing);
      expect(find.text("Snow Compact"), findsNothing);
      expect(find.text("Bubble"), findsNothing);
      expect(find.text("Delta"), findsNothing);
      expect(find.text("Samples"), findsNothing);
    });

    testWidgets("blank document displays italic Compose an epic... placeholder", (tester) async {
      tester.view.physicalSize = const Size(900, 500);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        QuillApp(initialDocument: createQuillEmptyDocument()),
      );
      await tester.pumpAndSettle();

      expect(find.text("Compose an epic..."), findsOneWidget);
    });

    testWidgets("Snow link preview tooltip opens when caret enters a hyperlink and transitions to Edit/Remove", (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late QuillCloneController controller;
      await tester.pumpWidget(
        QuillApp(onControllerReady: (c) => controller = c),
      );
      await tester.pumpAndSettle();

      // Place collapsed caret inside "open source" link in node 'intro' (offsets 17..27).
      controller.composer.setSelectionWithReason(
        const DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "intro", nodePosition: TextNodePosition(offset: 20)),
        ),
        SelectionReason.userInteraction,
      );
      await tester.pumpAndSettle();

      expect(find.byType(QuillSnowTooltip), findsOneWidget);
      expect(find.text("Visit URL:"), findsOneWidget);
      expect(find.text("https://quilljs.com"), findsOneWidget);
      expect(find.text("Edit"), findsOneWidget);
      expect(find.text("Remove"), findsOneWidget);

      // Click Edit -> enters Enter link: + Save mode.
      await tester.tap(find.text("Edit"));
      await tester.pumpAndSettle();
      expect(find.text("Enter link:"), findsOneWidget);
      expect(find.text("Save"), findsOneWidget);

      // Save updated URL.
      await tester.enterText(find.byType(TextField), "https://quilljs.com/docs");
      await tester.tap(find.text("Save"));
      await tester.pumpAndSettle();

      final intro = controller.document.getNodeById("intro")! as ParagraphNode;
      final link = intro.text.getAllAttributionsAt(20).whereType<LinkAttribution>().firstOrNull;
      expect(link?.plainTextUri, "https://quilljs.com/docs");
    });

    testWidgets("Bubble theme hides top toolbar and reveals floating dark pill on non-empty selection", (tester) async {
      tester.view.physicalSize = const Size(900, 420);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late QuillCloneController controller;
      await tester.pumpWidget(
        QuillApp(
          themeMode: QuillThemeMode.bubble,
          initialDocument: createQuillBubbleDocument(),
          showBubbleBorder: true,
          onControllerReady: (c) => controller = c,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(QuillSnowToolbar), findsNothing);
      expect(find.byType(QuillBubbleToolbar), findsNothing);

      // Expand selection over "formatted inline text" -> Bubble dark pill appears.
      controller.composer.setSelectionWithReason(
        const DocumentSelection(
          base: DocumentPosition(nodeId: "bubble-body", nodePosition: TextNodePosition(offset: 23)),
          extent: DocumentPosition(nodeId: "bubble-body", nodePosition: TextNodePosition(offset: 44)),
        ),
        SelectionReason.userInteraction,
      );
      await tester.pumpAndSettle();

      expect(find.byType(QuillBubbleToolbar), findsOneWidget);

      // Tap Link icon in Bubble pill -> switches to inline link editor with × close button.
      final linkIcon = find.byWidgetPredicate(
        (w) => w is QuillSvgIcon && w.icon == QuillIconType.link,
      );
      await tester.tap(linkIcon);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text("\u00D7"), findsOneWidget);
    });

    testWidgets("Snow Compact theme renders exact 4-group compact toolbar", (tester) async {
      tester.view.physicalSize = const Size(900, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        QuillApp(
          themeMode: QuillThemeMode.snowCompact,
          initialDocument: createQuillEmptyDocument(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Normal"), findsOneWidget);
      expect(find.text("Sans Serif"), findsNothing);
      expect(find.text("Compose an epic..."), findsOneWidget);
    });

    testWidgets("Tapping checklist checkbox immediately repaints checked state without selection changes",
        (tester) async {
      tester.view.physicalSize = const Size(900, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late QuillCloneController controller;
      await tester.pumpWidget(
        QuillApp(
          themeMode: QuillThemeMode.snowFull,
          initialDocument: MutableDocument(
            nodes: [
              TaskNode(id: "t1", text: AttributedText("Audit toolbar icons"), isComplete: false),
            ],
          ),
          onControllerReady: (c) => controller = c,
        ),
      );
      await tester.pumpAndSettle();

      var block = tester.widget<QuillTextBlockComponent>(find.byType(QuillTextBlockComponent));
      expect(block.viewModel.isChecked, isFalse);

      // Tap the checkbox box directly without setting any editor selection.
      final checkboxFinder = find.descendant(
        of: find.byType(QuillTextBlockComponent),
        matching: find.byType(CustomPaint),
      );
      await tester.tap(checkboxFinder.first);
      await tester.pumpAndSettle();

      expect((controller.document.getNodeById("t1")! as TaskNode).isComplete, isTrue);
      block = tester.widget<QuillTextBlockComponent>(find.byType(QuillTextBlockComponent));
      expect(block.viewModel.isChecked, isTrue);
    });

    testWidgets("Typing inside a QuillCodeBlockLineNode preserves node type and language", (tester) async {
      tester.view.physicalSize = const Size(900, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late QuillCloneController controller;
      await tester.pumpWidget(
        QuillApp(
          themeMode: QuillThemeMode.snowFull,
          initialDocument: MutableDocument(
            nodes: [
              QuillCodeBlockLineNode(id: "c1", text: AttributedText(), language: "javascript"),
            ],
          ),
          onControllerReady: (c) => controller = c,
        ),
      );
      await tester.pumpAndSettle();

      controller.composer.setSelectionWithReason(
        const DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "c1", nodePosition: TextNodePosition(offset: 0)),
        ),
        SelectionReason.userInteraction,
      );
      controller.editor.execute([const InsertPlainTextAtCaretRequest("const x = 1;")]);
      await tester.pumpAndSettle();

      final node = controller.document.getNodeById("c1");
      expect(node, isA<QuillCodeBlockLineNode>());
      final codeNode = node! as QuillCodeBlockLineNode;
      expect(codeNode.language, "javascript");
      expect(codeNode.text.toPlainText(), "const x = 1;");
    });

    testWidgets("Inserting a formula renders QuillFormulaWidget inline and round-trips through Delta",
        (tester) async {
      tester.view.physicalSize = const Size(900, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late QuillCloneController controller;
      await tester.pumpWidget(
        QuillApp(
          themeMode: QuillThemeMode.snowFull,
          initialDocument: createQuillEmptyDocument(),
          onControllerReady: (c) => controller = c,
        ),
      );
      await tester.pumpAndSettle();

      final firstNode = controller.document.first;
      controller.composer.setSelectionWithReason(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: firstNode.id, nodePosition: const TextNodePosition(offset: 0)),
        ),
        SelectionReason.userInteraction,
      );
      controller.editor.execute([const QuillInsertFormulaCommand(r"e^{i\pi} + 1 = 0")]);
      await tester.pumpAndSettle();

      expect(find.byType(QuillFormulaWidget), findsOneWidget);
      final delta = documentToQuillDelta(controller.document);
      final ops = delta.toJson();
      expect(
        ops.any(
          (op) => op["insert"] is Map && (op["insert"] as Map)["formula"] == r"e^{i\pi} + 1 = 0",
        ),
        isTrue,
      );

      final roundTripped = quillDeltaToDocument(delta);
      final rtParagraph = roundTripped.first as ParagraphNode;
      expect(
        rtParagraph.text.placeholders.values.any(
          (p) => p is QuillFormulaPlaceholder && p.expression == r"e^{i\pi} + 1 = 0",
        ),
        isTrue,
      );
    });
  });

  if (_kCaptureVisuals) {
    testWidgets("Visual QA capture of authentic Quill v2.0.3 views with real fonts", (tester) async {
      await _loadRealQuillFonts();
      final outDir = Directory(_kVisualOutDir);
      if (!outDir.existsSync()) {
        outDir.createSync(recursive: true);
      }

      Future<void> capturePng(GlobalKey boundaryKey, String filename) async {
        final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 2.0));
        final byteData = await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.png));
        final file = File("${outDir.path}/$filename");
        await tester.runAsync(() => file.writeAsBytes(byteData!.buffer.asUint8List()));
      }

      // 1. Snow Full standalone idle (matching S03: 1000x600)
      tester.view.physicalSize = const Size(1000, 600);
      tester.view.devicePixelRatio = 1.0;
      final key1 = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key1, child: const QuillApp()));
      await tester.pumpAndSettle();
      await capturePng(key1, "clone_01_snow_full_idle.png");

      // 2. Snow Empty placeholder (S04)
      tester.view.physicalSize = const Size(1000, 320);
      final key2 = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key2,
          child: QuillApp(initialDocument: createQuillEmptyDocument()),
        ),
      );
      await tester.pumpAndSettle();
      await capturePng(key2, "clone_02_snow_empty_placeholder.png");

      // 3. Snow Link Preview tooltip (S07)
      tester.view.physicalSize = const Size(1000, 360);
      late QuillCloneController linkCtrl;
      final key3 = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key3,
          child: QuillApp(onControllerReady: (c) => linkCtrl = c),
        ),
      );
      await tester.pumpAndSettle();
      linkCtrl.composer.setSelectionWithReason(
        const DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "intro", nodePosition: TextNodePosition(offset: 20)),
        ),
        SelectionReason.userInteraction,
      );
      await tester.pumpAndSettle();
      await capturePng(key3, "clone_03_snow_link_tooltip.png");

      // 4. Snow Color Picker expanded (S06)
      tester.view.physicalSize = const Size(1000, 360);
      final key4 = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key4,
          child: QuillApp(initialDocument: createQuillEmptyDocument()),
        ),
      );
      await tester.pumpAndSettle();
      final colorIcon = find.byWidgetPredicate((w) => w is QuillSvgIcon && w.icon == QuillIconType.color);
      await tester.tap(colorIcon);
      await tester.pumpAndSettle();
      await capturePng(key4, "clone_04_snow_color_picker.png");

      // 5. Bubble theme selection pill (S14)
      tester.view.physicalSize = const Size(920, 260);
      late QuillCloneController bubbleCtrl;
      final key5 = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key5,
          child: QuillApp(
            themeMode: QuillThemeMode.bubble,
            initialDocument: createQuillBubbleDocument(),
            showBubbleBorder: true,
            onControllerReady: (c) => bubbleCtrl = c,
          ),
        ),
      );
      await tester.pumpAndSettle();
      bubbleCtrl.composer.setSelectionWithReason(
        const DocumentSelection(
          base: DocumentPosition(nodeId: "bubble-body", nodePosition: TextNodePosition(offset: 23)),
          extent: DocumentPosition(nodeId: "bubble-body", nodePosition: TextNodePosition(offset: 44)),
        ),
        SelectionReason.userInteraction,
      );
      await tester.pumpAndSettle();
      await capturePng(key5, "clone_05_bubble_selection_pill.png");

      // 6. Snow Compact theme (S15)
      tester.view.physicalSize = const Size(920, 240);
      final key6 = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key6,
          child: QuillApp(
            themeMode: QuillThemeMode.snowCompact,
            initialDocument: createQuillEmptyDocument(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await capturePng(key6, "clone_06_snow_compact.png");

      tester.view.resetPhysicalSize();
    });
  }
}

Future<void> _loadRealQuillFonts() async {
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
