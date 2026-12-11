import "dart:async";
import "dart:io";
import "dart:math" as math;
import "dart:ui" as ui;

import "package:bear/features/note_editor/bear_editor_pane.dart";
import "package:bear/infrastructure/editor/bear_editor_commands.dart";
import "package:bear/infrastructure/editor/document/bear_rich_nodes.dart";
import "package:bear/infrastructure/notes/bear_note.dart";
import "package:bear/infrastructure/notes/sample_notes.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:flutter/foundation.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Generates focused, size-optimized marketing MP4 feature demo videos into `doc/demos/`.
///
/// Each clip focuses tightly on a single Bear editor component or feature (`700×440`
/// logical canvas @ 1.5× -> `1050×660` crisp H.264 `.mp4`, 24fps, `+faststart`, silent).
///
/// Run with:
///   flutter test test/bear_demo_videos_test.dart --dart-define=BEAR_RECORD_DEMOS=true
void main() {
  const recordDemos = bool.fromEnvironment("BEAR_RECORD_DEMOS");
  const outDirPath = String.fromEnvironment("BEAR_DEMOS_DIR", defaultValue: "doc/demos");
  const demoFilter = String.fromEnvironment("BEAR_DEMO_FILTER");
  const logicalSize = Size(700, 440);
  const fps = 24;

  bool shouldRecord(String clipPrefix) => demoFilter.isEmpty || clipPrefix.startsWith(demoFilter);

  testWidgets(
    "records focused Bear 3.0.7 marketing feature demo MP4 videos",
    skip: !recordDemos,
    timeout: const Timeout(Duration(minutes: 6)),
    (tester) async {
      await tester.runAsync(_loadRealTestFonts);
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = true);
      await tester.binding.setSurfaceSize(logicalSize);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final outDir = Directory(outDirPath)..createSync(recursive: true);

      // ---------------------------------------------------------------------
      // 1. Live Markdown Auto-Conversion & Caret Hide/Reveal (Macro Style)
      // ---------------------------------------------------------------------
      if (shouldRecord("01")) {
        // Stage width 364 = 56px left + 252px text column + 56px right.
        // Camera crop 300×132 @ 3.0× = 900×396: text occupies ~84% width × ~70% height
        // with balanced ~20–24px margins on all four sides and zero editor chrome.
        const stageSize = Size(364, 280);
        const cropRect = Rect.fromLTWH(32, 40, 300, 132);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/01_live_markdown_and_reveal.mp4",
          logicalSize: stageSize,
          pixelRatio: 3.0,
          cropRect: cropRect,
          initialTopToolbarVisible: false,
          fps: fps,
          note: _makeNote(
            "demo-markdown",
            [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            final editor = stage.editor;
            stage.placeCaret("p1", 0);
            await stage.hold(420);

            // Act 1: Live inline Markdown auto-conversion at a calm, readable typing pace
            await stage.typeText("Write with ", framesPerChar: 2);
            await stage.typeText("**bold**", framesPerChar: 3);
            await stage.hold(340);
            await stage.typeText(", ", framesPerChar: 2);
            await stage.typeText("_italic_", framesPerChar: 3);
            await stage.hold(340);
            await stage.typeText(", ", framesPerChar: 2);
            await stage.typeText("~underline~", framesPerChar: 2);
            await stage.hold(340);
            await stage.typeText(", ", framesPerChar: 2);
            await stage.typeText("==highlight==", framesPerChar: 2);
            await stage.hold(340);
            await stage.typeText(", and ", framesPerChar: 2);
            await stage.typeText("`code`", framesPerChar: 3);
            await stage.typeText(".", framesPerChar: 2);
            await stage.hold(360);

            await stage.pressEnter();
            await stage.typeText("Even ", framesPerChar: 2);
            await stage.typeText("~~strike~~", framesPerChar: 2);
            await stage.hold(320);
            await stage.typeText(" and ", framesPerChar: 2);
            await stage.typeText("[links](bear.app)", framesPerChar: 2);
            await stage.hold(340);
            await stage.typeText(" style live.", framesPerChar: 2);
            await stage.hold(650);

            // Act 2: Deliberately glide cursor into formatted spans to reveal Bear's muted syntax
            final p1 = editor.document.getNodeById("p1")! as ParagraphNode;
            final boldIdx = p1.text.toPlainText().indexOf("bold");
            if (boldIdx >= 0) {
              await stage.glideAndTapTextOffset(
                "p1",
                boldIdx + 2,
                startFrom: const Offset(345, 185), // enter smoothly from off-frame
                steps: 18,
              );
              await stage.hold(950);
            }

            final p1AfterBold = editor.document.getNodeById("p1")! as ParagraphNode;
            final hlIdx = p1AfterBold.text.toPlainText().indexOf("highlight");
            if (hlIdx >= 0) {
              await stage.glideAndTapTextOffset(
                "p1",
                hlIdx + 4,
                steps: 18,
              );
              await stage.hold(950);
            }

            // Click at the end of line 2 so syntax collapses cleanly, then glide cursor out of sight
            final p2 = editor.document.getNodeAt(1);
            if (p2 is ParagraphNode) {
              await stage.glideAndTapTextOffset(
                p2.id,
                p2.text.length,
                steps: 18,
              );
            }
            await stage.glideMouseTo(
              const Offset(352, 192), // smoothly exit past crop bottom-right (332, 172)
              steps: 16,
              dispatchPointer: false,
            );
            stage.hideCursor();

            // Hold finished result for ~2.4s before resetting for a seamless loop
            await stage.hold(2400);

            // Select all and delete so the final frame matches the opening empty caret frame
            final firstNode = editor.document.first;
            final lastNode = editor.document.last;
            if (firstNode is TextNode && lastNode is TextNode) {
              final allRange = DocumentSelection(
                base: DocumentPosition(nodeId: firstNode.id, nodePosition: const TextNodePosition(offset: 0)),
                extent: DocumentPosition(
                  nodeId: lastNode.id,
                  nodePosition: TextNodePosition(offset: lastNode.text.length),
                ),
              );
              editor.execute([
                ChangeSelectionRequest(
                  allRange,
                  SelectionChangeType.expandSelection,
                  SelectionReason.userInteraction,
                ),
              ]);
              await stage.hold(550);

              editor.execute([
                DeleteContentRequest(documentRange: allRange),
              ]);
              await tester.pump(const Duration(milliseconds: 20));
              stage.placeCaret(editor.document.first.id, 0);
              await tester.pump(const Duration(milliseconds: 520));
              await stage.hold(420);
            }
          },
        );
      }

      // ---------------------------------------------------------------------
      // 2. Headings (Live Creation, Caret Markdown & Gutter Level Menu)
      // ---------------------------------------------------------------------
      if (shouldRecord("02")) {
        // 420×306 @ 2.5× supersampled to canonical 900px width -> 900×656.
        // Height accommodates the full 9-item Heading gutter menu without clipping,
        // while keeping the exact same 900px canonical width and zero unrelated chrome.
        const stageSize = Size(420, 306);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/02_headings.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.5,
          outputWidth: 900,
          initialTopToolbarVisible: false,
          fps: fps,
          note: _makeNote(
            "demo-headings",
            [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            final editor = stage.editor;
            stage.placeCaret("p1", 0);
            await stage.hold(420);

            // 1. Live `# `, `## `, and `### ` heading creation as you type
            await stage.typeText("# ", framesPerChar: 3);
            await stage.typeText("Design Principles", framesPerChar: 2);
            await stage.hold(420);
            await stage.pressEnter();

            await stage.typeText("## ", framesPerChar: 3);
            await stage.typeText("Clean Typography", framesPerChar: 2);
            await stage.hold(420);
            await stage.pressEnter();

            await stage.typeText("### ", framesPerChar: 3);
            await stage.typeText("Visual Hierarchy", framesPerChar: 2);
            await stage.hold(420);
            await stage.pressEnter();
            await stage.hold(480);

            // 2. Click start of H1 -> reveals muted `# ` Markdown + left-gutter `≡₁` icon
            final h1Node = editor.document.getNodeAt(0)!;
            await stage.glideAndTapTextOffset(
              h1Node.id,
              0,
              startFrom: const Offset(438, 220),
              steps: 18,
            );
            await stage.hold(900);

            // 3. Click start of H2 -> hides H1 syntax, reveals muted `## ` + left-gutter `≡₂`
            final h2Node = editor.document.getNodeAt(1)!;
            await stage.glideAndTapTextOffset(
              h2Node.id,
              0,
              steps: 18,
            );
            await stage.hold(900);

            // 4. Open left-gutter `≡₂` menu and change Heading 2 -> Heading 3
            await stage.glideAndTap(
              find.byTooltip("Heading 2"),
              steps: 18,
              dispatchPointer: false,
            );
            await stage.hold(700);
            await stage.glideAndTap(
              find.text("Heading 3"),
              steps: 18,
              dispatchPointer: false,
            );
            await stage.hold(950);

            // 5. Click onto empty line below so `### ` and `≡₃` cleanly hide, then exit cursor
            final trailingNode = editor.document.last;
            await stage.glideAndTapTextOffset(
              trailingNode.id,
              0,
              steps: 18,
            );
            await stage.glideMouseTo(
              const Offset(440, 324),
              steps: 16,
              dispatchPointer: false,
            );
            stage.hideCursor();

            // Hold clean finished headings for ~2.2s, then select all & delete to loop seamlessly
            await stage.hold(2200);
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 3. Interactive Todos (Live `- [ ] `, Subtask Indent & Check-Off)
      // ---------------------------------------------------------------------
      if (shouldRecord("03")) {
        // Same canonical stage & crop as Clip 01: 300×132 @ 3.0× -> 900×396.
        // Pure macro framing focused solely on Bear's interactive Todo list editor capability.
        const stageSize = Size(364, 280);
        const cropRect = Rect.fromLTWH(32, 32, 300, 132);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/03_todos.mp4",
          logicalSize: stageSize,
          pixelRatio: 3.0,
          cropRect: cropRect,
          initialTopToolbarVisible: false,
          fps: fps,
          note: _makeNote(
            "demo-todos",
            [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            final editor = stage.editor;
            stage.placeCaret("p1", 0);
            await stage.hold(420);

            // 1. Live `- [ ] ` Markdown auto-conversion into a Bear Todo checkbox
            await stage.typeText("- [ ] ", framesPerChar: 3);
            await stage.hold(280);
            await stage.typeText("Plan weekend trip", framesPerChar: 2);
            await stage.hold(380);

            // 2. Press Enter (auto-continues Todo) & Tab-indent into a subtask
            await stage.pressEnter();
            await stage.hold(200);
            final sub1Id = editor.composer.selection!.extent.nodeId;
            editor.execute([IndentTaskRequest(sub1Id)]);
            await stage.recordAnimation(180);
            await stage.typeText("Book train tickets", framesPerChar: 2);
            await stage.hold(360);

            // 3. Press Enter for a third top-level todo item
            await stage.pressEnter();
            await stage.typeText("Pack camera gear", framesPerChar: 2);
            await stage.hold(520);

            // 4. Smoothly glide cursor in to check off completed todos (dims text without strikethrough)
            final checkboxes = find.byType(AnimatedContainer);
            await stage.glideMouseTo(
              tester.getCenter(checkboxes.at(1)),
              startFrom: const Offset(348, 174),
              steps: 18,
              dispatchPointer: false,
            );
            await stage.glideAndTap(
              checkboxes.at(1),
              steps: 2,
              dispatchPointer: false,
            );
            await stage.hold(540);

            await stage.glideAndTap(
              checkboxes.at(2),
              steps: 16,
              dispatchPointer: false,
            );
            await stage.hold(420);

            // 5. Glide cursor off-frame out of sight, hold clean finished result, then loop reset
            await stage.glideMouseTo(
              const Offset(352, 182),
              steps: 16,
              dispatchPointer: false,
            );
            stage.hideCursor();

            await stage.hold(2300);
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 4. Nested Bulleted Lists (Live `- `, 4-Level Cyclic Red Bullets, Tab/Shift+Tab)
      // ---------------------------------------------------------------------
      if (shouldRecord("04")) {
        // Canonical 300px logical width @ 3.0× -> 900px wide (exact same typography
        // magnification as Clips 01 & 03), 192px logical height -> 900×576 to comfortably
        // frame all 5 nested lines with symmetric ~20px top/bottom margins.
        const stageSize = Size(364, 300);
        const cropRect = Rect.fromLTWH(32, 36, 300, 192);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/04_bulleted_lists.mp4",
          logicalSize: stageSize,
          pixelRatio: 3.0,
          cropRect: cropRect,
          initialTopToolbarVisible: false,
          fps: fps,
          note: _makeNote(
            "demo-bulleted-lists",
            [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            final editor = stage.editor;
            stage.placeCaret("p1", 0);
            await stage.hold(420);

            // Level 0: Live `- ` conversion -> filled red circle ●
            await stage.typeText("- ", framesPerChar: 3);
            await stage.hold(260);
            await stage.typeText("Europe", framesPerChar: 2);
            await stage.hold(340);

            // Level 1: Enter + Tab -> hollow red circle ○
            await stage.pressEnter();
            await stage.hold(200);
            editor.execute([IndentListItemRequest(nodeId: editor.composer.selection!.extent.nodeId)]);
            await stage.recordAnimation(220);
            await stage.typeText("France", framesPerChar: 2);
            await stage.hold(340);

            // Level 2: Enter + Tab -> filled red diamond ◆
            await stage.pressEnter();
            await stage.hold(200);
            editor.execute([IndentListItemRequest(nodeId: editor.composer.selection!.extent.nodeId)]);
            await stage.recordAnimation(220);
            await stage.typeText("Paris", framesPerChar: 2);
            await stage.hold(340);

            // Level 3: Enter + Tab -> hollow red diamond ◇
            await stage.pressEnter();
            await stage.hold(200);
            editor.execute([IndentListItemRequest(nodeId: editor.composer.selection!.extent.nodeId)]);
            await stage.recordAnimation(220);
            await stage.typeText("The Louvre Museum", framesPerChar: 2);
            await stage.hold(420);

            // Outdent back two levels (Shift+Tab × 2: ◇ -> ◆ -> ○) for sibling item
            await stage.pressEnter();
            await stage.hold(240);
            editor.execute([UnIndentListItemRequest(nodeId: editor.composer.selection!.extent.nodeId)]);
            await stage.recordAnimation(260);
            editor.execute([UnIndentListItemRequest(nodeId: editor.composer.selection!.extent.nodeId)]);
            await stage.recordAnimation(260);
            await stage.typeText("Italy", framesPerChar: 2);

            await stage.hold(2300);
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 5. Section & List Folding (Hover Chevrons, Collapse to `···` Pill, Unfold)
      // ---------------------------------------------------------------------
      if (shouldRecord("05")) {
        // Canonical 300px logical width @ 3.0× -> 900px wide, 212px logical height -> 900×636.
        // Stage is 460px wide so the top-right toolbar stays far right of our 16..316 crop
        // (zero toolbar shadow bleed even while dispatching real hover events), and top/bottom
        // margins are symmetrically balanced around the 6 lines.
        const stageSize = Size(460, 340);
        const cropRect = Rect.fromLTWH(16, 42, 300, 212);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/05_folding.mp4",
          logicalSize: stageSize,
          pixelRatio: 3.0,
          cropRect: cropRect,
          initialTopToolbarVisible: false,
          fps: fps,
          note: _makeNote(
            "demo-folding",
            [
              ParagraphNode(
                id: "h2_europe",
                text: AttributedText("Europe"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ListItemNode.unordered(id: "l_france", text: AttributedText("France"), indent: 0),
              ListItemNode.unordered(id: "l_paris", text: AttributedText("Paris"), indent: 1),
              ListItemNode.unordered(id: "l_louvre", text: AttributedText("The Louvre Museum"), indent: 2),
              ListItemNode.unordered(id: "l_italy", text: AttributedText("Italy"), indent: 0),
              ListItemNode.unordered(id: "l_rome", text: AttributedText("Rome"), indent: 1),
            ],
          ),
          script: (stage) async {
            // Frame 0: clean expanded hierarchy, no cursor or selection (loops seamlessly)
            await stage.hold(650);

            // 1. Hover over "Paris" to reveal its fold chevron, then click it to fold its child
            final parisText = stage.globalOffsetForTextPosition("l_paris", 2);
            await stage.glideMouseTo(
              parisText ?? const Offset(130, 158),
              startFrom: const Offset(334, 240),
              steps: 18,
            );
            await stage.hold(320);
            await stage.glideAndTap(
              find.byKey(const Key("bear_fold_chevron_l_paris")),
              steps: 10,
            );
            await stage.hold(650);

            // 2. Hover over "Italy" to reveal its fold chevron, then click it to fold "Rome"
            final italyText = stage.globalOffsetForTextPosition("l_italy", 2);
            await stage.glideMouseTo(
              italyText ?? const Offset(110, 188),
              steps: 16,
            );
            await stage.hold(300);
            await stage.glideAndTap(
              find.byKey(const Key("bear_fold_chevron_l_italy")),
              steps: 10,
            );
            await stage.hold(720);

            // 3. Hover over the "Europe" heading to reveal its gutter chevron, then fold the whole section
            final europeText = stage.globalOffsetForTextPosition("h2_europe", 2);
            await stage.glideMouseTo(
              europeText ?? const Offset(90, 92),
              steps: 18,
            );
            await stage.hold(320);
            await stage.glideAndTap(
              find.byKey(const Key("bear_fold_chevron_h2_europe")),
              steps: 10,
            );
            // Pull cursor gently down into open whitespace so `> Europe ···` reads unobstructed
            await stage.glideMouseTo(
              const Offset(185, 138),
              steps: 12,
            );
            await stage.hold(900);

            // 4. Click the inline `···` pill beside "Europe" to unfold the heading
            //    (nested list items preserve their folded `···` state!)
            await stage.glideAndTap(
              find.byKey(const Key("bear_folded_pill_h2_europe")),
              steps: 14,
            );
            await stage.hold(720);

            // 5. Click the inline `···` pill beside "Italy" to unfold "Rome"
            await stage.glideAndTap(
              find.byKey(const Key("bear_folded_pill_l_italy")),
              steps: 16,
            );
            await stage.hold(600);

            // 6. Click the inline `···` pill beside "Paris" to unfold "The Louvre Museum"
            await stage.glideAndTap(
              find.byKey(const Key("bear_folded_pill_l_paris")),
              steps: 16,
            );
            await stage.hold(320);

            // 7. Glide cursor cleanly off-frame (clears hover state) and hold clean frame matching Frame 0
            await stage.glideMouseTo(
              const Offset(346, 250),
              steps: 18,
            );
            stage.hideCursor();
            await stage.hold(1100);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 6. Callouts (Live `> [!TYPE] ` Markdown Convert & Interactive Style Menu)
      // ---------------------------------------------------------------------
      if (shouldRecord("06")) {
        // Canonical 450px logical width @ 2.0× -> 900×572 (same width as Clip 02 and
        // height matching Clip 04 so both callout cards and the 5-style dropdown menu
        // fit comfortably with balanced vertical framing and zero app chrome).
        const stageSize = Size(450, 340);
        const cropRect = Rect.fromLTWH(0, 28, 450, 286);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/06_callouts.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          cropRect: cropRect,
          initialTopToolbarVisible: false,
          fps: fps,
          note: _makeNote(
            "demo-callouts",
            [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p1", 0);
            await stage.hold(420);

            // 1. Live `> [!NOTE] ` Markdown conversion into a Bear Note callout card
            await stage.typeText("> [!NOTE] ", framesPerChar: 3);
            await stage.hold(320);
            await stage.typeText("Useful context worth noticing.", framesPerChar: 2);
            await stage.hold(540);

            // 2. Glide cursor in from off-frame to open the Callout style menu (all 5 Bear styles)
            await stage.glideMouseTo(
              tester.getCenter(find.text("Note").first),
              startFrom: const Offset(432, 260),
              steps: 18,
              dispatchPointer: false,
            );
            await stage.glideAndTap(
              find.text("Note").first,
              steps: 2,
              dispatchPointer: false,
            );
            await stage.hold(520);

            // Switch Note -> Tip (green)
            await stage.glideAndTap(
              find.text("Tip").last,
              steps: 14,
              dispatchPointer: false,
            );
            await stage.hold(580);

            // Re-open menu and switch Tip -> Important (purple)
            await stage.glideAndTap(
              find.text("Tip").first,
              steps: 14,
              dispatchPointer: false,
            );
            await stage.hold(360);
            await stage.glideAndTap(
              find.text("Important").last,
              steps: 14,
              dispatchPointer: false,
            );
            await stage.hold(520);

            // Glide cursor off-frame & hide before typing a second Callout below
            await stage.glideMouseTo(
              const Offset(436, 280),
              steps: 16,
              dispatchPointer: false,
            );
            stage.hideCursor();

            // 3. Press Return twice at the end of the trailing callout to exit into
            //    a new empty paragraph beneath it, then create a second Callout via `> [!WARNING] `.
            await stage.typeText("\n", framesPerChar: 1);
            await stage.hold(260);
            await stage.typeText("\n", framesPerChar: 1);
            await stage.hold(300);

            await stage.typeText("> [!WARNING] ", framesPerChar: 3);
            await stage.hold(300);
            await stage.typeText("Alerts that help you avoid big mistakes.", framesPerChar: 2);

            // Hold clean finished two-callout result, then Select All + Delete to loop seamlessly
            await stage.hold(2300);
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 7. Editable Tables (Live Pipe Markdown, Tab Row Auto-Add, Columns & Alignment)
      // ---------------------------------------------------------------------
      if (shouldRecord("07")) {
        // Canonical 450px logical width @ 2.0× -> 900×544.
        // The final 4×3 table spans y = 56..216 (160 logical px), giving exact equal
        // 56 logical px (112 physical px) margins above, below, left, and right while
        // keeping the entire cell `⋮` popup menu (~246px) unclipped inside the frame.
        const stageSize = Size(450, 272);

        final prevPlatform = debugDefaultTargetPlatformOverride;
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        try {
          await _recordStageDemo(
            tester: tester,
            outputPath: "${outDir.path}/07_tables.mp4",
            logicalSize: stageSize,
            pixelRatio: 2.0,
            initialTopToolbarVisible: false,
            fps: fps,
            note: _makeNote(
              "demo-tables",
              [
                ParagraphNode(id: "p1", text: AttributedText()),
              ],
            ),
            script: (stage) async {
              Future<void> pressTabAndPump() async {
                await tester.sendKeyEvent(LogicalKeyboardKey.tab);
                await tester.pump(const Duration(milliseconds: 40));
                await tester.pump(const Duration(milliseconds: 40));
                await stage.hold(110);
              }

              Future<void> tapCell(String tableId, int row, int col, {int steps = 10, Offset offset = Offset.zero}) async {
                final target = tester.getCenter(find.byKey(Key("bear_table_cell_${tableId}_${row}_$col"))) + offset;
                await stage.glideMouseTo(target, steps: steps, dispatchPointer: false);
                await tester.tapAt(target);
                await tester.pump(const Duration(milliseconds: 40));
                await stage.captureFrame(repeat: 2);
                await stage.recordAnimation(80);
              }

              tester.widget<SuperEditor>(find.byType(SuperEditor)).focusNode?.requestFocus();
              await tester.pump();
              stage.placeCaret("p1", 0);
              await stage.hold(420);

              // 1. Live Markdown pipe table conversion: `| Material | Nozzle | `
              //    automatically places the caret in row 2 cell (1, 0), ready to type.
              await stage.typeText("| Material | Nozzle | ", framesPerChar: 3);
              await stage.hold(480);

              final tableId = stage.editor.document.whereType<BearTableNode>().single.id;

              // 2. Type & Tab directly across rows without clicking
              await stage.typeText("PLA Matte", framesPerChar: 2);
              await pressTabAndPump();
              await stage.typeText("205°C", framesPerChar: 2);
              await pressTabAndPump();
              await stage.typeText("PETG", framesPerChar: 2);
              await pressTabAndPump();
              await stage.typeText("240°C", framesPerChar: 2);
              await stage.hold(360);

              // 3. Open cell `⋮` menu on "Nozzle" header and Add Column ("Bed")
              await stage.glideMouseTo(
                tester.getCenter(find.byKey(Key("bear_table_cell_${tableId}_0_1"))),
                startFrom: const Offset(458, 240),
                steps: 14,
                dispatchPointer: false,
              );
              await tapCell(tableId, 0, 1, steps: 2);
              await stage.glideAndTap(
                find.byKey(const Key("bear_table_cell_menu_0_1")),
                steps: 9,
                dispatchPointer: false,
              );
              await stage.hold(520);
              await stage.glideAndTap(
                find.text("Add Column"),
                steps: 12,
                dispatchPointer: false,
              );
              await stage.hold(340);

              // "Add Column" pre-selects the placeholder "Column" header; typing replaces it cleanly.
              await stage.typeText("Bed", framesPerChar: 2);
              await tapCell(tableId, 1, 2, steps: 8, offset: const Offset(24, 0));
              await stage.typeText("60°C", framesPerChar: 2);
              await tapCell(tableId, 2, 2, steps: 8, offset: const Offset(24, 0));
              await stage.typeText("80°C", framesPerChar: 2);
              await stage.hold(260);

              // Glide cursor off-frame before Tab-inserting a new row past the last cell
              await stage.glideMouseTo(
                const Offset(458, 250),
                steps: 12,
                dispatchPointer: false,
              );
              stage.hideCursor();

              // 4. Press Tab past the final cell -> auto-adds Row 3, fill TPU row
              await pressTabAndPump();
              await stage.typeText("TPU", framesPerChar: 2);
              await pressTabAndPump();
              await stage.typeText("225°C", framesPerChar: 2);
              await pressTabAndPump();
              await stage.typeText("50°C", framesPerChar: 2);
              await stage.hold(360);

              // 5. Center-align the Nozzle & Bed columns via cell `⋮` menu
              await stage.glideMouseTo(
                tester.getCenter(find.byKey(Key("bear_table_cell_${tableId}_0_1"))),
                startFrom: const Offset(458, 240),
                steps: 14,
                dispatchPointer: false,
              );
              await tapCell(tableId, 0, 1, steps: 2);
              await stage.glideAndTap(
                find.byKey(const Key("bear_table_cell_menu_0_1")),
                steps: 9,
                dispatchPointer: false,
              );
              await stage.hold(380);
              await stage.glideAndTap(
                find.text("Align Center"),
                steps: 12,
                dispatchPointer: false,
              );
              await stage.hold(280);

              await tapCell(tableId, 0, 2, steps: 10);
              await stage.glideAndTap(
                find.byKey(const Key("bear_table_cell_menu_0_2")),
                steps: 9,
                dispatchPointer: false,
              );
              await stage.hold(300);
              await stage.glideAndTap(
                find.text("Align Center"),
                steps: 12,
                dispatchPointer: false,
              );
              await stage.hold(260);

              // Glide cursor smoothly off-frame & hide, then clear selection for a gallery-clean hero hold
              await stage.glideMouseTo(
                const Offset(458, 250),
                steps: 14,
                dispatchPointer: false,
              );
              stage.hideCursor();
              stage.editor.execute([const ClearSelectionRequest()]);
              await tester.pump(const Duration(milliseconds: 40));

              // Hold clean finished 4×3 Bear table, then Select All + Delete to loop seamlessly
              await stage.hold(2300);
              await stage.selectAllAndDeleteForLoop(tester);
            },
          );
        } finally {
          debugDefaultTargetPlatformOverride = prevPlatform;
        }
      }

      // ---------------------------------------------------------------------
      // 8. Syntax-Highlighted Code Blocks (Live ```py Convert, Highlighting & Exit)
      // ---------------------------------------------------------------------
      if (shouldRecord("08")) {
        // Canonical 450px logical width @ 2.0× -> 900px wide.
        // Tall stage prevents auto-scrolling when exiting the code block below;
        // cropRect frames exact equal 56 logical px (112 physical px) margins on all 4 sides.
        const stageSize = Size(450, 420);
        const cropRect = Rect.fromLTWH(0, 0, 450, 340);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/08_code_blocks.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          cropRect: cropRect,
          initialTopToolbarVisible: false,
          fps: fps,
          note: _makeNote(
            "demo-code-blocks",
            [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            tester.widget<SuperEditor>(find.byType(SuperEditor)).focusNode?.requestFocus();
            await tester.pump();
            stage.placeCaret("p1", 0);
            await stage.hold(420);

            // 1. Live Markdown fenced code block conversion: ```py + Space
            await stage.typeText("```py ", framesPerChar: 3);
            await stage.hold(450);

            // 2. Type multi-line Python snippet with live syntax highlighting
            //    (comments, keywords, magenta def name, purple operators, numbers, strings)
            await stage.typeText("# Recursive Fibonacci\n", framesPerChar: 1);
            await stage.hold(120);
            await stage.typeText("def fib(n):\n", framesPerChar: 1);
            await stage.hold(120);
            await stage.typeText("    if n <= 1:\n", framesPerChar: 1);
            await stage.hold(100);
            await stage.typeText("        return n\n", framesPerChar: 1);
            await stage.hold(100);
            await stage.typeText("    return fib(n - 1) + fib(n - 2)\n", framesPerChar: 1);
            await stage.hold(120);
            await stage.typeText('print("fib(8) =", fib(8))', framesPerChar: 1);
            await stage.hold(650);

            // 3. Double-Enter at the end of the trailing code block exits cleanly
            //    into a new empty paragraph below it
            await stage.typeText("\n", framesPerChar: 1);
            await stage.hold(260);
            await stage.typeText("\n", framesPerChar: 1);
            await stage.hold(320);

            // 4. Type a crisp closing note in the regular paragraph beneath the block
            await stage.typeText("Prints 21 for n = 8.", framesPerChar: 2);
            await stage.hold(260);

            // Clear selection for a gallery-clean hero hold, then Select All + Delete to loop
            stage.editor.execute([const ClearSelectionRequest()]);
            await tester.pump(const Duration(milliseconds: 40));
            await stage.hold(2300);
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 9. Bidirectional Footnotes (Live `[^1]`/`[^2]` Convert & Jump Back/Forth)
      // ---------------------------------------------------------------------
      if (shouldRecord("09")) {
        // Canonical 450px logical width @ 2.0× -> 900×524.
        // Tall stage avoids auto-scroll jitter; cropRect frames exact equal
        // 124px top/bottom margins and 112px left/right margins around the hero state.
        const stageSize = Size(450, 420);
        const cropRect = Rect.fromLTWH(0, 0, 450, 262);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/09_footnotes.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          cropRect: cropRect,
          initialTopToolbarVisible: false,
          fps: fps,
          note: _makeNote(
            "demo-footnotes",
            [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            Offset globalCenterOfSpan(String nodeId, int startOffset, int endOffset) {
              final layoutFinder = find.byType(SingleColumnDocumentLayout);
              final layout = tester.state(layoutFinder) as DocumentLayout;
              final rect = layout.getRectForSelection(
                DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: startOffset)),
                DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: endOffset)),
              )!;
              final renderObj = tester.renderObject(layoutFinder);
              if (renderObj is RenderBox) {
                return renderObj.localToGlobal(rect.center);
              }
              if (renderObj is RenderSliverSingleBoxAdapter && renderObj.child != null) {
                return renderObj.child!.localToGlobal(rect.center);
              }
              return tester.renderObject<RenderBox>(find.byType(SuperEditor)).localToGlobal(rect.center);
            }

            tester.widget<SuperEditor>(find.byType(SuperEditor)).focusNode?.requestFocus();
            await tester.pump();
            stage.placeCaret("p1", 0);
            await stage.hold(420);

            // 1. Type first body sentence & trigger live `[^1]` Markdown footnote
            await stage.typeText("Polar bears hunt across Arctic sea ice.", framesPerChar: 1);
            await stage.hold(140);
            await stage.typeText("[^1]", framesPerChar: 3);
            await stage.hold(450);

            // Caret automatically lands inside footnote 1 — type definition text
            await stage.typeText("Up to 25 km offshore in winter.", framesPerChar: 1);
            await stage.hold(480);

            // 2. Glide cursor in from off-frame and click `↵` return arrow on footnote 1
            //    to jump right back to inline `¹` in the body
            await stage.glideMouseTo(
              tester.getCenter(find.byKey(const Key("bear_footnote_return_1"))),
              startFrom: const Offset(458, 210),
              steps: 14,
              dispatchPointer: false,
            );
            await stage.glideAndTap(
              find.byKey(const Key("bear_footnote_return_1")),
              steps: 2,
              dispatchPointer: false,
            );
            await stage.hold(520);

            // Glide cursor off-frame while typing the second paragraph & footnote 2
            await stage.glideMouseTo(
              const Offset(458, 210),
              steps: 12,
              dispatchPointer: false,
            );
            stage.hideCursor();

            // 3. Press Enter to start a second body paragraph, then add `[^2]`
            await stage.pressEnter();
            await stage.typeText("Thick blubber insulates them in icy water.", framesPerChar: 1);
            await stage.hold(140);
            await stage.typeText("[^2]", framesPerChar: 3);
            await stage.hold(450);

            // Caret automatically lands inside footnote 2 — type definition text
            await stage.typeText("Nearly 4 inches thick under dark skin.", framesPerChar: 1);
            await stage.hold(480);

            // 4. Click `↵` return arrow on footnote 2 -> jumps back up to `²`
            await stage.glideMouseTo(
              tester.getCenter(find.byKey(const Key("bear_footnote_return_2"))),
              startFrom: const Offset(458, 224),
              steps: 14,
              dispatchPointer: false,
            );
            await stage.glideAndTap(
              find.byKey(const Key("bear_footnote_return_2")),
              steps: 2,
              dispatchPointer: false,
            );
            await stage.hold(540);

            // 5. Bidirectional jump: click inline red superscript `¹` in paragraph 1
            //    -> jumps cleanly down into footnote 1!
            final p1 = stage.editor.document.getNodeById("p1")! as ParagraphNode;
            final sup1Idx = p1.text.toPlainText().indexOf("¹");
            final sup1Center = globalCenterOfSpan("p1", sup1Idx, sup1Idx + 1);
            await stage.glideMouseTo(sup1Center, steps: 16, dispatchPointer: false);

            stage.cursorNotifier.value = _DemoCursorState(position: sup1Center, visible: true, clickPulse: 0.25);
            await tester.pump(const Duration(milliseconds: 42));
            await stage.captureFrame();

            await tester.tapAt(sup1Center);
            stage.cursorNotifier.value = _DemoCursorState(position: sup1Center, visible: true, clickPulse: 0.65);
            await tester.pump(const Duration(milliseconds: 42));
            await stage.captureFrame();

            stage.cursorNotifier.value = _DemoCursorState(position: sup1Center, visible: true, clickPulse: 1.0);
            await tester.pump(const Duration(milliseconds: 42));
            await stage.captureFrame();

            stage.cursorNotifier.value = _DemoCursorState(position: sup1Center, visible: true);
            await tester.pump(const Duration(milliseconds: 42));
            await stage.captureFrame();
            await stage.hold(650);

            // Glide cursor off-frame, clear selection for gallery-clean hero hold, then loop
            await stage.glideMouseTo(
              const Offset(458, 210),
              steps: 14,
              dispatchPointer: false,
            );
            stage.hideCursor();
            stage.editor.execute([const ClearSelectionRequest()]);
            await tester.pump(const Duration(milliseconds: 40));

            await stage.hold(2300);
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 10. Inline Media & Click-to-Play GIF (Live Playback & Drag-to-Resize)
      // ---------------------------------------------------------------------
      if (shouldRecord("10")) {
        // Canonical 450px logical width @ 2.0× -> 900×648.
        // The full-width 338×211.25 (16:10) GIF card sits at x = 56..394, y = 56..267.25,
        // giving pixel-exact 112px margins on all four sides on Frame 0 and Hero Hold.
        const stageSize = Size(450, 380);
        const cropRect = Rect.fromLTWH(0, 0, 450, 324);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/10_media_and_gif.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          cropRect: cropRect,
          initialTopToolbarVisible: false,
          showTopToolbar: false,
          fps: fps,
          note: _makeNote(
            "demo-media",
            [
              BearMediaNode(
                id: "gif1",
                caption: "Panda munching bamboo",
                artworkKey: "panda_gif",
                isGif: true,
                displayWidth: 338,
                aspectRatio: 16 / 10,
              ),
            ],
          ),
          script: (stage) async {
            // Frame 0: clean full-width paused GIF card (112px margins on all 4 sides)
            await stage.hold(600);

            // 1. Glide cursor in from off-frame right to the bottom-left `▶ GIF` pill and click to play
            final gifBadgeCenter = tester.getCenter(find.byKey(const Key("bear_gif_badge_gif1")));
            await stage.glideMouseTo(
              gifBadgeCenter,
              startFrom: const Offset(458, 260),
              steps: 18,
            );
            await stage.glideAndTap(
              find.byKey(const Key("bear_gif_badge_gif1")),
              steps: 2,
            );

            // Glide cursor softly off the card while recording smooth live GIF animation
            await stage.glideMouseTo(const Offset(458, 260), steps: 14);
            stage.hideCursor();
            await stage.recordAnimation(1300);

            // 2. Glide back onto the bottom-right corner of the card to reveal the hover resize handle
            final cardRect = tester.getRect(find.byKey(const Key("bear_media_gif1")));
            await stage.glideMouseTo(
              cardRect.bottomRight - const Offset(15, 15),
              startFrom: const Offset(458, 260),
              steps: 14,
            );
            await stage.recordAnimation(260);

            // 3. Grab the bottom-right resize handle and smoothly shrink the playing GIF (338 -> ~218)
            final shrinkStart = tester.getCenter(find.byKey(const Key("bear_media_resize_gif1")));
            const shrinkDx = -120.0;
            const shrinkDy = shrinkDx / (16 / 10);
            final shrinkGesture = await tester.startGesture(shrinkStart, kind: ui.PointerDeviceKind.mouse);
            const dragSteps = 22;
            for (var i = 1; i <= dragSteps; i++) {
              final t = Curves.easeInOutCubic.transform(i / dragSteps);
              final prevT = Curves.easeInOutCubic.transform((i - 1) / dragSteps);
              final next = shrinkStart + Offset(shrinkDx * t, shrinkDy * t);
              final prev = shrinkStart + Offset(shrinkDx * prevT, shrinkDy * prevT);
              stage.cursorNotifier.value = _DemoCursorState(position: next, visible: true, clickPulse: 0.35);
              await shrinkGesture.moveBy(next - prev);
              await tester.pump(const Duration(microseconds: 41667));
              await stage.captureFrame();
            }
            await shrinkGesture.up();
            stage.cursorNotifier.value = _DemoCursorState(
              position: shrinkStart + const Offset(shrinkDx, shrinkDy),
              visible: true,
            );
            await stage.recordAnimation(950);

            // 4. Smoothly drag the resize handle back out to exact full width (338px) while GIF plays
            final currentW = (stage.editor.document.getNodeById("gif1")! as BearMediaNode).displayWidth;
            final expandDx = (338.0 - currentW) + 2.0; // account for precise mouse pan slop
            final expandDy = expandDx / (16 / 10);
            final expandStart = tester.getCenter(find.byKey(const Key("bear_media_resize_gif1")));
            await stage.glideMouseTo(expandStart, steps: 6);
            final expandGesture = await tester.startGesture(expandStart, kind: ui.PointerDeviceKind.mouse);
            for (var i = 1; i <= dragSteps; i++) {
              final t = Curves.easeInOutCubic.transform(i / dragSteps);
              final prevT = Curves.easeInOutCubic.transform((i - 1) / dragSteps);
              final next = expandStart + Offset(expandDx * t, expandDy * t);
              final prev = expandStart + Offset(expandDx * prevT, expandDy * prevT);
              stage.cursorNotifier.value = _DemoCursorState(position: next, visible: true, clickPulse: 0.35);
              await expandGesture.moveBy(next - prev);
              await tester.pump(const Duration(microseconds: 41667));
              await stage.captureFrame();
            }
            await expandGesture.up();
            // Clamp to exact 338.0 if pan slop differed by a sub-pixel so Frame 0 matches identically
            BearEditorCommands.updateMediaWidth(stage.editor, nodeId: "gif1", width: 338.0);
            await tester.pump(const Duration(microseconds: 41667));
            await stage.captureFrame();

            // 5. Glide cursor off-frame and enjoy full-width live GIF playback
            await stage.glideMouseTo(const Offset(458, 260), steps: 14);
            stage.hideCursor();
            await stage.recordAnimation(1700);

            // 6. Glide back to `⏸ GIF` badge, click to pause cleanly, and glide off-frame to loop into Frame 0
            final pauseBadgeCenter = tester.getCenter(find.byKey(const Key("bear_gif_badge_gif1")));
            await stage.glideMouseTo(
              pauseBadgeCenter,
              startFrom: const Offset(458, 260),
              steps: 16,
            );
            await stage.glideAndTap(
              find.byKey(const Key("bear_gif_badge_gif1")),
              steps: 2,
            );
            await stage.glideMouseTo(const Offset(458, 260), steps: 16);
            stage.hideCursor();
            await stage.hold(650);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 11. Inline PDF Attachments (Compact Chip <-> Full-Page Preview)
      // ---------------------------------------------------------------------
      if (shouldRecord("11")) {
        // Canonical 450px logical width @ 2.0× -> 900×944.
        // In the expanded hero state, top/bottom/left/right margins are pixel-exact 112px on all four sides.
        const stageSize = Size(450, 560);
        const cropRect = Rect.fromLTWH(0, 6, 450, 472);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/11_pdf_preview.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          cropRect: cropRect,
          initialTopToolbarVisible: false,
          showTopToolbar: false,
          fps: fps,
          note: _makeNote(
            "demo-pdf",
            [
              ParagraphNode(
                id: "p1",
                text: AttributedText("Review the park safety brief before heading out:"),
              ),
              BearPdfAttachmentNode(
                id: "pdf1",
                fileName: "Security Information",
                fileSize: "1.4 MB",
                dateLabel: "26 Sep 2025",
                previewSummary:
                    "Backcountry permits, bear canister requirements, and emergency trailhead contacts.",
                previewBullets: const [
                  "Store food inside approved bear canisters",
                  "Carry 2 L of water on exposed canyon ridges",
                ],
              ),
              ParagraphNode(
                id: "p2",
                text: AttributedText("Keep a copy saved offline for trailhead check-in."),
              ),
            ],
          ),
          script: (stage) async {
            // Frame 0: clean note with compact PDF chip
            await stage.hold(800);

            // 1. Glide cursor from off-frame right directly onto the compact PDF unfold chevron and click
            final expandTarget = tester.getCenter(find.byKey(const Key("bear_pdf_toggle_pdf1")));
            await stage.glideAndTapOffset(
              expandTarget,
              startFrom: Offset(458, expandTarget.dy + 12),
              steps: 18,
              dispatchPointer: false,
              afterMs: 380,
            );

            // 2. Glide cursor smoothly off-frame right so the viewer enjoys the full-page PDF preview
            await stage.glideMouseTo(
              Offset(458, expandTarget.dy + 8),
              steps: 16,
              dispatchPointer: false,
            );
            stage.hideCursor();
            await stage.hold(2400);

            // 3. Glide cursor back directly onto the expanded card's collapse chevron and click
            final collapseTarget = tester.getCenter(find.byKey(const Key("bear_pdf_toggle_pdf1")));
            await stage.glideAndTapOffset(
              collapseTarget,
              startFrom: Offset(458, collapseTarget.dy + 12),
              steps: 18,
              dispatchPointer: false,
              afterMs: 380,
            );

            // 4. Glide cursor off-frame right and hold clean compact state to loop seamlessly into Frame 0
            await stage.glideMouseTo(
              Offset(458, collapseTarget.dy + 12),
              steps: 16,
              dispatchPointer: false,
            );
            stage.hideCursor();
            await stage.hold(800);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 12. Rich Link Preview Cards & Edit Link Modal
      // ---------------------------------------------------------------------
      if (shouldRecord("12")) {
        // Canonical 450px logical width @ 2.0× -> 900×756.
        // Pixel-exact 112px margins on all four sides, and stageHeight = crop.top * 2 + crop.height
        // so the centered Edit Link modal floats dead-center inside the cropped frame.
        const stageSize = Size(450, 390);
        const cropRect = Rect.fromLTWH(0, 6, 450, 378);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/12_link_previews.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          cropRect: cropRect,
          initialTopToolbarVisible: false,
          showTopToolbar: false,
          fps: fps,
          note: _makeNote(
            "demo-link-preview",
            [
              ParagraphNode(
                id: "p1",
                text: AttributedText("Check trail conditions before you head out:"),
              ),
              BearLinkPreviewNode(
                id: "lp1",
                title: "National Park Service — Official Guide",
                url: "https://www.nps.gov/yose/index.htm",
                thumbnailKey: "parks",
              ),
              ParagraphNode(
                id: "p2",
                text: AttributedText("Save the map offline in case cell service drops."),
              ),
            ],
          ),
          script: (stage) async {
            // Frame 0: clean Rich Link Preview card between two paragraphs
            await stage.hold(900);

            // 1. Glide cursor from off-frame right to the card's bottom-right edit pencil and click
            final editPencil = tester.getCenter(find.byKey(const Key("bear_link_preview_edit_lp1")));
            await stage.glideAndTapOffset(
              editPencil,
              startFrom: Offset(458, editPencil.dy + 10),
              steps: 18,
              dispatchPointer: false,
              afterMs: 360,
            );
            await stage.hold(520);

            // 2. Uncheck "Show Preview" (dead-center on checkbox box) and click Done -> converts to inline link
            await stage.glideAndTap(
              find.byKey(const Key("bear_link_show_preview_box")),
              steps: 14,
              dispatchPointer: false,
            );
            await stage.hold(420);
            await stage.glideAndTap(
              find.byKey(const Key("bear_link_done_button")),
              steps: 14,
              dispatchPointer: false,
            );

            // Glide cursor softly off-frame right so the viewer clearly sees the inline red Bear link + edit pencil
            await stage.glideMouseTo(
              const Offset(458, 220),
              steps: 16,
              dispatchPointer: false,
            );
            stage.hideCursor();
            await stage.hold(1350);

            // 3. Glide cursor onto the inline link's trailing red edit pencil and click -> reopens Edit Link
            final inlinePencil = tester.getCenter(find.byKey(const Key("bear_inline_link_edit_lp1_0")));
            await stage.glideAndTapOffset(
              inlinePencil,
              startFrom: Offset(458, inlinePencil.dy + 10),
              steps: 16,
              dispatchPointer: false,
              afterMs: 360,
            );
            await stage.hold(460);

            // 4. Re-check "Show Preview" and click Done -> restores the Rich Link Preview card in place
            await stage.glideAndTap(
              find.byKey(const Key("bear_link_show_preview_box")),
              steps: 14,
              dispatchPointer: false,
            );
            await stage.hold(420);
            await stage.glideAndTap(
              find.byKey(const Key("bear_link_done_button")),
              steps: 14,
              dispatchPointer: false,
            );

            // Glide cursor off-frame right and hold restored hero state to loop seamlessly into Frame 0
            await stage.glideMouseTo(
              const Offset(458, 235),
              steps: 16,
              dispatchPointer: false,
            );
            stage.hideCursor();
            await stage.hold(1500);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 13. Caret-Anchored Autocomplete (`#tag`, `:emoji`, `[[Note/Heading]]`)
      // ---------------------------------------------------------------------
      if (shouldRecord("13")) {
        // Canonical 450px logical width @ 2.0× -> 900×512 (compact 2-line layout).
        // Stage height 380 guarantees all three popovers drop cleanly below their carets,
        // while cropRect trims excess vertical whitespace so top & bottom margins stay tight.
        const stageSize = Size(450, 380);
        const cropRect = Rect.fromLTWH(0, 20, 450, 256);
        final allInitial = createInitialBearNotes();
        final journalNote = allInitial.firstWhere((n) => n.id == "note-3d-printing-journal");
        final demoNotes = [
          journalNote,
          ...allInitial.where((n) => n.id != journalNote.id).take(2),
        ];
        const demoTags = [
          "bear",
          "hiking",
          "hobby/3D printing",
          "home/projects",
          "personal",
          "travel plans",
        ];

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/13_autocomplete.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          cropRect: cropRect,
          initialTopToolbarVisible: false,
          showTopToolbar: false,
          fps: fps,
          allNotes: demoNotes,
          allTags: demoTags,
          note: _makeNote(
            "demo-autocomplete-v2",
            [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p1", 0);
            await stage.hold(420);

            // Act 1: `:emoji` caret-anchored autocomplete with live narrowing (`:be` -> `:bear`)
            await stage.typeText("My :be", framesPerChar: 2);
            await stage.hold(520);
            await stage.typeText("ar", framesPerChar: 3);
            await stage.hold(520);

            final emojiOption = tester.getCenter(find.byKey(const Key("bear_emoji_option_0")));
            await stage.glideAndTapOffset(
              emojiOption,
              startFrom: Offset(458, emojiOption.dy + 14),
              steps: 15,
              dispatchPointer: false,
              afterMs: 300,
            );
            await stage.glideMouseTo(
              Offset(458, emojiOption.dy + 10),
              steps: 13,
              dispatchPointer: false,
            );
            stage.hideCursor();

            // Act 2: `#tag` caret-anchored autocomplete with live prefix filtering (`#h` -> `#hob`)
            await stage.typeText(" notes #h", framesPerChar: 2);
            await stage.hold(520);
            await stage.typeText("ob", framesPerChar: 3);
            await stage.hold(520);

            final tagOption = tester.getCenter(find.byKey(const Key("bear_tag_option_0")));
            await stage.glideAndTapOffset(
              tagOption,
              startFrom: Offset(458, tagOption.dy + 14),
              steps: 15,
              dispatchPointer: false,
              afterMs: 300,
            );
            await stage.glideMouseTo(
              Offset(458, tagOption.dy + 10),
              steps: 13,
              dispatchPointer: false,
            );
            stage.hideCursor();
            await stage.hold(320);

            // Act 3: `[[Note/Heading]]` caret-anchored wikilink autocomplete on line 2
            await stage.pressEnter();
            await stage.typeText("See [[", framesPerChar: 2);
            await stage.hold(520);
            await stage.typeText("My 3D printing journal/", framesPerChar: 1);
            await stage.hold(620);

            final wikiOption = tester.getCenter(find.byKey(const Key("bear_wikilink_option_1")));
            await stage.glideAndTapOffset(
              wikiOption,
              startFrom: Offset(458, wikiOption.dy + 14),
              steps: 15,
              dispatchPointer: false,
              afterMs: 300,
            );
            await stage.glideMouseTo(
              Offset(458, wikiOption.dy + 10),
              steps: 13,
              dispatchPointer: false,
            );
            stage.hideCursor();

            // Hold completed 2-line note with color emoji, styled tag pill, and note/heading wikilink
            await stage.hold(2200);

            // Select all and delete cleanly back to Frame 0 empty caret for a pixel-exact seamless loop
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 14. In-Note Find & Replace (Active Yellow / Inactive Blue Highlights)
      // ---------------------------------------------------------------------
      if (shouldRecord("14")) {
        // Canonical 450px logical width @ 2.0× -> 900×544, tightly framing Find & Replace + note.
        const stageSize = Size(450, 272);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/14_find_and_replace.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          initialTopToolbarVisible: false,
          showTopToolbar: false,
          initialFindBarVisible: true,
          fps: fps,
          note: _makeNote(
            "demo-find-v2",
            [
              ParagraphNode(
                id: "h1",
                text: AttributedText("Meet Bear"),
                metadata: const {NodeMetadata.blockType: header1Attribution},
              ),
              ParagraphNode(
                id: "p1",
                text: AttributedText(
                  "Bear keeps your notes fast and private. Write Markdown naturally in Bear.",
                ),
              ),
              ParagraphNode(
                id: "p2",
                text: AttributedText("Find and replace across Bear in one click."),
              ),
            ],
          ),
          script: (stage) async {
            // Frame 0: clean Find bar docked at top + note below (no stray focus)
            await stage.hold(650);

            // 1. Glide cursor into Find field and type "Bear" -> 1/4 active yellow + 3 inactive blue highlights
            final findField = tester.getCenter(find.byKey(const Key("bear_find_input")));
            await stage.glideAndTapOffset(
              findField,
              startFrom: Offset(458, findField.dy + 12),
              steps: 15,
              dispatchPointer: false,
              afterMs: 180,
            );
            await stage.typeIntoTextField(find.byKey(const Key("bear_find_input")), "Bear", framesPerChar: 3);
            await stage.hold(650);

            // 2. Step through matches with `>` (1/4 -> 2/4 -> 3/4)
            await stage.glideAndTap(
              find.byKey(const Key("bear_find_next")),
              steps: 14,
              dispatchPointer: false,
            );
            await stage.hold(480);
            await stage.glideAndTap(
              find.byKey(const Key("bear_find_next")),
              steps: 8,
              dispatchPointer: false,
            );
            await stage.hold(480);

            // 3. Expand Replace row smoothly, type "Grizzly", Replace one -> Replace All
            await stage.glideAndTap(
              find.byKey(const Key("bear_find_toggle_replace")),
              steps: 14,
              dispatchPointer: false,
            );
            await stage.hold(280);

            await stage.glideAndTap(
              find.byKey(const Key("bear_replace_input")),
              steps: 12,
              dispatchPointer: false,
            );
            await stage.typeIntoTextField(find.byKey(const Key("bear_replace_input")), "Grizzly", framesPerChar: 2);
            await stage.hold(420);

            await stage.glideAndTap(
              find.byKey(const Key("bear_replace_one")),
              steps: 14,
              dispatchPointer: false,
            );
            await stage.hold(650);

            await stage.glideAndTap(
              find.byKey(const Key("bear_replace_all")),
              steps: 10,
              dispatchPointer: false,
            );

            // Glide cursor off-frame right and hold replaced note
            await stage.glideMouseTo(
              const Offset(458, 72),
              steps: 14,
              dispatchPointer: false,
            );
            stage.hideCursor();
            await stage.hold(1900);

            // 4. Undo Replace All + Replace One so highlights return cleanly, then clear & collapse for seamless loop
            stage.editor.undo();
            await tester.pump(const Duration(milliseconds: 20));
            await stage.hold(420);
            stage.editor.undo();
            await tester.pump(const Duration(milliseconds: 20));
            await stage.hold(420);

            final findClear = tester.getCenter(find.byKey(const Key("bear_find_clear")));
            await stage.glideAndTapOffset(
              findClear,
              startFrom: Offset(458, findClear.dy + 8),
              steps: 14,
              dispatchPointer: false,
              afterMs: 160,
            );
            await stage.glideAndTap(
              find.byKey(const Key("bear_replace_clear")),
              steps: 10,
              dispatchPointer: false,
            );
            await stage.glideAndTap(
              find.byKey(const Key("bear_find_toggle_replace")),
              steps: 14,
              dispatchPointer: false,
            );
            await stage.glideMouseTo(
              const Offset(458, 34),
              steps: 14,
              dispatchPointer: false,
            );
            stage.hideCursor();
            FocusManager.instance.primaryFocus?.unfocus();
            stage.editor.execute([const ClearSelectionRequest()]);
            await tester.pump(const Duration(milliseconds: 20));
            await stage.hold(650);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 15. 3-Tab Info Panel (Statistics, Table Of Contents & Backlinks)
      // ---------------------------------------------------------------------
      if (shouldRecord("15")) {
        // Canonical 900px width (600×420 logical @ 1.5× -> 900×630) so the note
        // remains clearly readable on the left while the 286px floating Info Panel
        // opens cleanly beneath the top-right Liquid Glass `ⓘ` capsule.
        const stageSize = Size(600, 420);
        final sampleNotes = createInitialBearNotes();
        final sampleTags = sampleNotes.expand((n) => n.tags).toSet().toList()..sort();
        final journalNote = sampleNotes.firstWhere((n) => n.id == "note-3d-printing-journal");
        final topHeadingId = journalNote.document.first.id;

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/15_info_panel.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          initialTopToolbarVisible: true,
          showTopToolbar: true,
          fps: fps,
          note: journalNote,
          allNotes: sampleNotes,
          allTags: sampleTags,
          script: (stage) async {
            // Frame 0: clean note with subtle top-right Liquid Glass capsule (`BIU | ⓘ | ⋮`)
            await stage.hold(650);

            // 1. Glide cursor from off-frame right onto `ⓘ` and open Info Panel -> Statistics tab
            final infoBtn = tester.getCenter(find.byKey(const Key("bear_info_button")));
            await stage.glideAndTapOffset(
              infoBtn,
              startFrom: Offset(610, infoBtn.dy + 14),
              steps: 15,
              dispatchPointer: false,
              afterMs: 260,
            );
            await stage.hold(1150);

            // 2. Switch to Table Of Contents tab and click "Print queue" to smoothly jump there
            await stage.glideAndTap(
              find.byKey(const Key("bear_info_tab_toc")),
              steps: 14,
              dispatchPointer: false,
            );
            await stage.hold(650);

            await stage.glideAndTap(
              find.byKey(const Key("bear_toc_item_h2_print_queue")),
              steps: 14,
              dispatchPointer: false,
            );
            await stage.hold(1000);

            // 3. Switch to Backlinks tab to inspect linked notes & highlighted snippet previews
            await stage.glideAndTap(
              find.byKey(const Key("bear_info_tab_backlinks")),
              steps: 14,
              dispatchPointer: false,
            );
            await stage.hold(1350);

            // 4. Jump back to top heading via TOC and close `ⓘ` for a pixel-exact seamless loop
            await stage.glideAndTap(
              find.byKey(const Key("bear_info_tab_toc")),
              steps: 12,
              dispatchPointer: false,
            );
            await stage.hold(320);

            await stage.glideAndTap(
              find.byKey(Key("bear_toc_item_$topHeadingId")),
              steps: 12,
              dispatchPointer: false,
            );
            await stage.hold(380);

            await stage.glideAndTap(
              find.byKey(const Key("bear_info_button")),
              steps: 14,
              dispatchPointer: false,
            );
            await stage.glideMouseTo(
              Offset(610, infoBtn.dy + 10),
              steps: 14,
              dispatchPointer: false,
            );
            stage.hideCursor();
            stage.editor.execute([const ClearSelectionRequest()]);
            await tester.pump(const Duration(milliseconds: 20));
            await stage.hold(650);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 16. Typewriter Mode (Active Line Pinned Vertically Centered)
      // ---------------------------------------------------------------------
      if (shouldRecord("16")) {
        // Canonical 900px width (600×420 logical @ 1.5× -> 900×630) so the `⋮`
        // overflow menu fits cleanly and the active typing line stays visibly
        // centered vertically as previous lines glide smoothly upward.
        const stageSize = Size(600, 420);
        const initialP3Text =
            "The notebook opens cleanly to the last thought you left behind before coffee.";

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/16_typewriter_mode.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          initialTopToolbarVisible: true,
          showTopToolbar: true,
          fps: fps,
          note: _makeNote(
            "demo-typewriter",
            [
              ParagraphNode(
                id: "h1",
                text: AttributedText("Field Notes"),
                metadata: const {NodeMetadata.blockType: header1Attribution},
              ),
              ParagraphNode(
                id: "p1",
                text: AttributedText(
                  "Morning fog hangs low across the valley as the trail climbs above the pine ridge.",
                ),
              ),
              ParagraphNode(
                id: "p2",
                text: AttributedText(
                  "Cedar smoke drifts up from the cabin below while light breaks across the granite walls.",
                ),
              ),
              ParagraphNode(
                id: "p3",
                text: AttributedText(initialP3Text),
              ),
            ],
          ),
          script: (stage) async {
            // Frame 0: caret rests at end of paragraph 3 in the lower half of the viewport
            stage.placeCaret("p3", initialP3Text.length);
            await tester.pump(const Duration(milliseconds: 20));
            await stage.hold(550);

            // 1. Open `⋮` menu and enable Typewriter Mode -> active line glides up to center
            final moreBtn = tester.getCenter(find.byKey(const Key("bear_more_button")));
            await stage.glideAndTapOffset(
              moreBtn,
              startFrom: Offset(610, moreBtn.dy + 14),
              steps: 13,
              dispatchPointer: false,
              afterMs: 260,
            );
            await stage.hold(260);

            await stage.glideAndTap(
              find.text("Typewriter Mode"),
              steps: 13,
              dispatchPointer: false,
            );
            await stage.recordAnimation(220);
            stage.hideCursor();
            await stage.hold(320);

            // 2. Type continuously across multiple paragraphs & line wraps:
            //    top capsule auto-fades out and the active line stays locked at vertical center
            //    while previous paragraphs glide smoothly upward.
            await stage.pressEnter(animateEveryFrame: true, settleFrames: 5);
            await stage.typeText(
              "With Typewriter Mode enabled, the active line stays centered as you write.",
              framesPerChar: 1,
              animateEveryFrame: true,
            );
            await stage.recordAnimation(180);

            await stage.pressEnter(animateEveryFrame: true, settleFrames: 5);
            await stage.typeText(
              "Every wrapped line and new paragraph glides smoothly upward without pulling your eyes down.",
              framesPerChar: 1,
              animateEveryFrame: true,
            );
            await stage.recordAnimation(180);

            await stage.pressEnter(animateEveryFrame: true, settleFrames: 5);
            await stage.typeText(
              "Just calm, uninterrupted flow on every page.",
              framesPerChar: 1,
              animateEveryFrame: true,
            );
            await stage.recordAnimation(200);
            await stage.hold(750);

            // 3. Cleanly select & delete the newly written paragraphs, reveal the `⋮` capsule,
            //    and toggle Typewriter Mode OFF so the clip returns pixel-exact to Frame 0.
            final doc = stage.editor.document;
            final p3Index = doc.getNodeIndexById("p3");
            if (p3Index >= 0 && doc.nodeCount > p3Index + 1) {
              final lastNode = doc.last;
              final deleteRange = DocumentSelection(
                base: const DocumentPosition(
                  nodeId: "p3",
                  nodePosition: TextNodePosition(offset: initialP3Text.length),
                ),
                extent: DocumentPosition(
                  nodeId: lastNode.id,
                  nodePosition: lastNode.endPosition,
                ),
              );
              stage.editor.execute([
                ChangeSelectionRequest(
                  deleteRange,
                  SelectionChangeType.expandSelection,
                  SelectionReason.userInteraction,
                ),
              ]);
              await stage.hold(320);
              stage.editor.execute([
                DeleteContentRequest(documentRange: deleteRange),
                const ChangeSelectionRequest(
                  DocumentSelection.collapsed(
                    position: DocumentPosition(
                      nodeId: "p3",
                      nodePosition: TextNodePosition(offset: initialP3Text.length),
                    ),
                  ),
                  SelectionChangeType.placeCaret,
                  SelectionReason.userInteraction,
                ),
              ]);
              await stage.recordAnimation(220);
            }

            // Trigger real pointer hover in empty bottom-left corner (avoids H1 chevron,
            // popup menu hover highlight, and button tooltips) so `BIU | ⓘ | ⋮` fades back in.
            final hoverGesture = await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
            await hoverGesture.addPointer(location: const Offset(8, 412));
            await hoverGesture.moveTo(const Offset(12, 412));
            await hoverGesture.removePointer();
            await stage.recordAnimation(180);

            await stage.glideAndTapOffset(
              moreBtn,
              startFrom: Offset(610, moreBtn.dy + 14),
              steps: 13,
              dispatchPointer: false,
              afterMs: 240,
            );
            await stage.hold(200);

            await stage.glideAndTap(
              find.text("Typewriter Mode"),
              steps: 13,
              dispatchPointer: false,
            );
            await stage.recordAnimation(200);

            await stage.glideMouseTo(
              Offset(610, moreBtn.dy + 10),
              steps: 12,
              dispatchPointer: false,
            );
            stage.hideCursor();

            // Restore exact initial caret & opaque blink phase to match Frame 0
            stage.editor.execute([const ClearSelectionRequest()]);
            await tester.pump(const Duration(milliseconds: 20));
            stage.placeCaret("p3", initialP3Text.length);
            await tester.pump(const Duration(milliseconds: 20));
            final caretFinder = find.byKey(DocumentKeys.caret);
            if (caretFinder.evaluate().isNotEmpty) {
              final widget = tester.widget(caretFinder);
              final alpha = switch (widget) {
                ColoredBox(:final color) => color.a,
                Container(decoration: BoxDecoration(:final color?)) => color.a,
                _ => 1.0,
              };
              if (alpha < 0.5) {
                await tester.pump(const Duration(milliseconds: 500));
              }
            }
            await stage.hold(550);
          },
        );
      }

    },
  );
}

BearNote _makeNote(String id, List<DocumentNode> nodes) {
  final now = DateTime.now();
  return BearNote(
    id: id,
    document: MutableDocument(nodes: nodes),
    updatedAt: now,
    createdAt: now.subtract(const Duration(days: 2)),
  );
}

Future<void> _recordStageDemo({
  required WidgetTester tester,
  required String outputPath,
  required Size logicalSize,
  required double pixelRatio,
  required int fps,
  required BearNote note,
  required Future<void> Function(_DemoStageDriver stage) script,
  Rect? cropRect,
  int? outputWidth,
  bool initialTopToolbarVisible = true,
  bool showTopToolbar = true,
  bool initialFindBarVisible = false,
  List<BearNote> allNotes = const [],
  List<String> allTags = const [],
}) async {
  await tester.binding.setSurfaceSize(logicalSize);
  final boundaryKey = GlobalKey();
  final cursorNotifier = ValueNotifier<_DemoCursorState>(
    _DemoCursorState(
      position: Offset(logicalSize.width * 0.5, logicalSize.height * 0.5),
      visible: false,
    ),
  );
  addTearDown(cursorNotifier.dispose);

  const theme = BearThemeData.redGraphiteLight;
  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: BearTheme(
        data: theme,
        child: LiquidGlassWidgets.wrap(
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              brightness: theme.brightness,
              colorScheme: ColorScheme.fromSeed(
                seedColor: theme.accent,
                brightness: theme.brightness,
              ),
              fontFamily: BearThemeData.bodyFontFamily,
              fontFamilyFallback: BearThemeData.bodyFontFallback,
              useMaterial3: true,
            ),
            builder: (context, child) => Stack(
              children: [
                if (child != null) Positioned.fill(child: child),
                Positioned.fill(
                  child: IgnorePointer(
                    child: ValueListenableBuilder<_DemoCursorState>(
                      valueListenable: cursorNotifier,
                      builder: (context, state, _) => CustomPaint(
                        painter: _MacCursorPainter(state),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            home: Scaffold(
              backgroundColor: theme.editorBackground,
              body: BearEditorPane(
                note: note,
                allNotes: allNotes.isEmpty ? [note] : allNotes,
                allTags: allTags,
                paneMode: BearPaneMode.editorOnly,
                isDarkTheme: false,
                initialTopToolbarVisible: initialTopToolbarVisible,
                showTopToolbar: showTopToolbar,
                initialFindBarVisible: initialFindBarVisible,
                onNoteContentChanged: () {},
                onNewNote: () {},
                onTogglePin: () {},
                onChangePaneMode: (_) {},
                onToggleTheme: () {},
                onTrashNote: () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 60));

  final width = (logicalSize.width * pixelRatio).round();
  final height = (logicalSize.height * pixelRatio).round();

  final filters = <String>[];
  if (cropRect != null) {
    final cx = (cropRect.left * pixelRatio).round().clamp(0, width - 2);
    final cy = (cropRect.top * pixelRatio).round().clamp(0, height - 2);
    var cw = (cropRect.width * pixelRatio).round().clamp(2, width - cx);
    var ch = (cropRect.height * pixelRatio).round().clamp(2, height - cy);
    if (cw.isOdd) {
      cw -= 1;
    }
    if (ch.isOdd) {
      ch -= 1;
    }
    filters.add("crop=$cw:$ch:$cx:$cy");
  }
  if (outputWidth != null) {
    assert(outputWidth.isEven, "outputWidth must be even for yuv420p H.264, got $outputWidth");
    filters.add("scale=$outputWidth:-2:flags=lanczos");
  } else if (cropRect == null) {
    assert(width.isEven && height.isEven, "H.264 yuv420p requires even dimensions, got ${width}x$height");
  }
  final videoFilter = filters.isEmpty ? null : filters.join(",");

  final recorder = (await tester.runAsync(
    () => _FfmpegRawRecorder.start(
      outputPath: outputPath,
      width: width,
      height: height,
      fps: fps,
      videoFilter: videoFilter,
    ),
  ))!;
  final driver = _DemoStageDriver(
    tester: tester,
    boundaryKey: boundaryKey,
    cursorNotifier: cursorNotifier,
    recorder: recorder,
    pixelRatio: pixelRatio,
    fps: fps,
  );

  try {
    await script(driver);
  } finally {
    await driver.dispose();
    await tester.runAsync(recorder.finish);
  }
  debugPrint("Recorded demo: $outputPath");
}

class _DemoCursorState {
  const _DemoCursorState({
    required this.position,
    required this.visible,
    this.clickPulse = 0.0,
  });

  final Offset position;
  final bool visible;
  final double clickPulse; // 0 = idle, >0..1 = expanding subtle click ring
}

class _MacCursorPainter extends CustomPainter {
  const _MacCursorPainter(this.state);

  final _DemoCursorState state;

  @override
  void paint(Canvas canvas, Size size) {
    if (!state.visible) {
      return;
    }

    // Subtle Bear Red click ring when clicking
    if (state.clickPulse > 0) {
      final radius = 8.0 + state.clickPulse * 14.0;
      final alpha = (1.0 - state.clickPulse).clamp(0.0, 1.0) * 0.55;
      canvas.drawCircle(
        state.position,
        radius,
        Paint()
          ..color = const Color(0xFFDA5052).withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    // Classic crisp macOS arrow cursor with white border + soft shadow
    final arrow = Path()
      ..moveTo(0, 0)
      ..lineTo(0, 16.5)
      ..lineTo(4.0, 12.8)
      ..lineTo(7.2, 19.2)
      ..lineTo(9.6, 18.0)
      ..lineTo(6.5, 11.6)
      ..lineTo(11.8, 11.6)
      ..close();

    canvas
      ..save()
      ..translate(state.position.dx, state.position.dy)
      ..drawShadow(arrow, Colors.black.withValues(alpha: 0.35), 2.5, false)
      ..drawPath(
        arrow,
        Paint()
          ..color = const Color(0xFF1A1A1A)
          ..style = PaintingStyle.fill,
      )
      ..drawPath(
        arrow,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_MacCursorPainter oldDelegate) =>
      oldDelegate.state.position != state.position ||
      oldDelegate.state.visible != state.visible ||
      oldDelegate.state.clickPulse != state.clickPulse;
}

class _FfmpegRawRecorder {
  static Future<_FfmpegRawRecorder> start({
    required String outputPath,
    required int width,
    required int height,
    required int fps,
    String? videoFilter,
  }) async {
    final process = await Process.start(
      "ffmpeg",
      [
        "-y",
        "-loglevel",
        "error",
        "-f",
        "rawvideo",
        "-pix_fmt",
        "rgba",
        "-s",
        "${width}x$height",
        "-r",
        "$fps",
        "-i",
        "pipe:0",
        if (videoFilter != null) ...["-vf", videoFilter],
        "-an",
        "-c:v",
        "libx264",
        "-profile:v",
        "high",
        "-level",
        "4.0",
        "-pix_fmt",
        "yuv420p",
        "-crf",
        "22",
        "-preset",
        "slow",
        "-movflags",
        "+faststart",
        outputPath,
      ],
    );
    final stderrBuf = StringBuffer();
    unawaited(process.stdout.drain<void>());
    process.stderr.transform(const SystemEncoding().decoder).listen(stderrBuf.write);
    return _FfmpegRawRecorder._(process, stderrBuf);
  }

  _FfmpegRawRecorder._(this._process, this._stderrBuffer);

  final Process _process;
  final StringBuffer _stderrBuffer;

  Future<void> writeFrame(Uint8List rgbaBytes, {int repeat = 1}) async {
    for (var i = 0; i < repeat; i++) {
      _process.stdin.add(rgbaBytes);
    }
    await _process.stdin.flush();
  }

  Future<void> finish() async {
    await _process.stdin.flush();
    await _process.stdin.close();
    final exitCode = await _process.exitCode;
    if (exitCode != 0) {
      throw StateError("ffmpeg exited with $exitCode: $_stderrBuffer");
    }
  }
}

class _DemoStageDriver {
  _DemoStageDriver({
    required this.tester,
    required this.boundaryKey,
    required this.cursorNotifier,
    required this.recorder,
    required this.pixelRatio,
    required this.fps,
  });

  final WidgetTester tester;
  final GlobalKey boundaryKey;
  final ValueNotifier<_DemoCursorState> cursorNotifier;
  final _FfmpegRawRecorder recorder;
  final double pixelRatio;
  final int fps;
  TestGesture? _hoverMouse;

  Editor get editor => tester.widget<SuperEditor>(find.byType(SuperEditor)).editor;

  Duration get _frameDuration => Duration(microseconds: (1000000 / fps).round());

  Future<void> captureFrame({int repeat = 1}) async {
    var boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    for (var attempt = 0; attempt < 3 && boundary.debugNeedsPaint; attempt++) {
      await tester.pump();
      boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    }
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      await recorder.writeFrame(byteData!.buffer.asUint8List(), repeat: repeat);
    });
  }

  /// Holds the current visual state for [milliseconds] (fast: encodes 1 capture repeated N frames).
  Future<void> hold(int milliseconds) async {
    await tester.pump();
    final frames = math.max(1, (milliseconds * fps / 1000).round());
    await captureFrame(repeat: frames);
  }

  /// Advances animations frame-by-frame for [milliseconds] while recording every frame.
  Future<void> recordAnimation(int milliseconds) async {
    final frames = math.max(1, (milliseconds * fps / 1000).round());
    for (var i = 0; i < frames; i++) {
      await tester.pump(_frameDuration);
      await captureFrame();
    }
  }

  void placeCaret(String nodeId, int offset) {
    editor.execute([
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: offset)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  void selectRange(String nodeId, int start, int end) {
    editor.execute([
      ChangeSelectionRequest(
        DocumentSelection(
          base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: start)),
          extent: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: end)),
        ),
        SelectionChangeType.expandSelection,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  Offset? globalOffsetForTextPosition(String nodeId, int offset) {
    final layoutFinder = find.byType(SingleColumnDocumentLayout);
    if (layoutFinder.evaluate().isEmpty) {
      return null;
    }
    final layout = tester.state(layoutFinder) as DocumentLayout;
    final rect = layout.getRectForPosition(
      DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: offset)),
    );
    if (rect == null) {
      return null;
    }
    final renderObj = tester.renderObject(layoutFinder);
    if (renderObj is RenderBox) {
      return renderObj.localToGlobal(rect.center);
    }
    if (renderObj is RenderSliverSingleBoxAdapter && renderObj.child != null) {
      return renderObj.child!.localToGlobal(rect.center);
    }
    final superEditorBox = tester.renderObject<RenderBox>(find.byType(SuperEditor));
    return superEditorBox.localToGlobal(rect.center);
  }

  /// Smoothly glides the cursor to a character position in [nodeId], shows a click pulse,
  /// and places the caret there.
  Future<void> glideAndTapTextOffset(
    String nodeId,
    int offset, {
    Offset? startFrom,
    int steps = 9,
  }) async {
    final target = globalOffsetForTextPosition(nodeId, offset);
    if (target == null) {
      placeCaret(nodeId, offset);
      await tester.pump(_frameDuration);
      await captureFrame();
      return;
    }
    await glideMouseTo(target, startFrom: startFrom, steps: steps, dispatchPointer: false);

    cursorNotifier.value = _DemoCursorState(position: target, visible: true, clickPulse: 0.25);
    await tester.pump(_frameDuration);
    await captureFrame();

    placeCaret(nodeId, offset);
    cursorNotifier.value = _DemoCursorState(position: target, visible: true, clickPulse: 0.65);
    await tester.pump(_frameDuration);
    await captureFrame();

    cursorNotifier.value = _DemoCursorState(position: target, visible: true, clickPulse: 1.0);
    await tester.pump(_frameDuration);
    await captureFrame();

    cursorNotifier.value = _DemoCursorState(position: target, visible: true);
    await tester.pump(_frameDuration);
    await captureFrame();
  }

  /// Smoothly glides the cursor to [startOffset] in [nodeId], then drags across to
  /// [endOffset] while incrementally expanding the document selection highlight.
  Future<void> glideAndSelectTextRange(
    String nodeId,
    int startOffset,
    int endOffset, {
    Offset? startFrom,
    int glideSteps = 16,
    int dragSteps = 10,
  }) async {
    final startPos = globalOffsetForTextPosition(nodeId, startOffset);
    final endPos = globalOffsetForTextPosition(nodeId, endOffset);
    if (startPos == null || endPos == null) {
      selectRange(nodeId, startOffset, endOffset);
      await tester.pump(_frameDuration);
      await captureFrame();
      return;
    }

    await glideMouseTo(startPos, startFrom: startFrom, steps: glideSteps, dispatchPointer: false);

    placeCaret(nodeId, startOffset);
    cursorNotifier.value = _DemoCursorState(position: startPos, visible: true, clickPulse: 0.3);
    await tester.pump(_frameDuration);
    await captureFrame();

    for (var i = 1; i <= dragSteps; i++) {
      final t = Curves.easeInOutCubic.transform(i / dragSteps);
      final pos = Offset.lerp(startPos, endPos, t)!;
      final currentOffset = (startOffset + (endOffset - startOffset) * t).round().clamp(startOffset, endOffset);
      selectRange(nodeId, startOffset, currentOffset);
      cursorNotifier.value = _DemoCursorState(position: pos, visible: true);
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    selectRange(nodeId, startOffset, endOffset);
    cursorNotifier.value = _DemoCursorState(position: endPos, visible: true);
    await tester.pump(_frameDuration);
    await captureFrame();
  }

  Future<void> pressEnter({bool animateEveryFrame = false, int settleFrames = 3}) async {
    editor.execute([InsertNewlineAtCaretRequest()]);
    if (animateEveryFrame) {
      for (var i = 0; i < settleFrames; i++) {
        await tester.pump(_frameDuration);
        await captureFrame();
      }
      return;
    }
    await tester.pump(_frameDuration);
    await captureFrame(repeat: settleFrames);
  }

  /// Types [text] character-by-character into SuperEditor with natural cadence.
  Future<void> typeText(
    String text, {
    int framesPerChar = 2,
    bool animateEveryFrame = false,
  }) async {
    cursorNotifier.value = _DemoCursorState(
      position: cursorNotifier.value.position,
      visible: false,
    );
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (ch == "\n") {
        editor.execute([InsertNewlineAtCaretRequest()]);
      } else {
        editor.execute([InsertPlainTextAtCaretRequest(ch)]);
      }
      if (animateEveryFrame) {
        for (var f = 0; f < framesPerChar; f++) {
          await tester.pump(_frameDuration);
          await captureFrame();
        }
      } else {
        await tester.pump(_frameDuration);
        await captureFrame(repeat: framesPerChar);
      }
    }
  }

  /// Types [text] character-by-character into a Flutter [TextField] (table cell or find bar).
  Future<void> typeIntoTextField(Finder finder, String text, {int framesPerChar = 2}) async {
    final buf = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      buf.write(text[i]);
      await tester.enterText(finder, buf.toString());
      await tester.pump(_frameDuration);
      await captureFrame(repeat: framesPerChar);
    }
  }

  void hideCursor() {
    cursorNotifier.value = _DemoCursorState(
      position: cursorNotifier.value.position,
      visible: false,
    );
  }

  Future<void> dispose() async {
    final mouse = _hoverMouse;
    _hoverMouse = null;
    if (mouse != null) {
      await mouse.removePointer();
    }
  }

  Future<void> glideMouseTo(
    Offset target, {
    Offset? startFrom,
    int steps = 8,
    bool dispatchPointer = true,
  }) async {
    final start = startFrom ?? (cursorNotifier.value.visible ? cursorNotifier.value.position : const Offset(480, 320));
    TestGesture? mouse;
    if (dispatchPointer) {
      mouse = _hoverMouse;
      if (mouse == null) {
        mouse = await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
        await mouse.addPointer(location: start);
        _hoverMouse = mouse;
      }
    }
    for (var i = 1; i <= steps; i++) {
      final t = Curves.easeInOutCubic.transform(i / steps);
      final pos = Offset.lerp(start, target, t)!;
      cursorNotifier.value = _DemoCursorState(position: pos, visible: true);
      if (mouse != null) {
        await mouse.moveTo(pos);
      }
      await tester.pump(_frameDuration);
      await captureFrame();
    }
  }

  /// Selects all document content, pauses so the selection highlight is visible,
  /// deletes everything, normalizes the remaining node to a plain empty paragraph,
  /// and restores a visible caret at offset 0 so the end loops seamlessly into Frame 0.
  Future<void> selectAllAndDeleteForLoop(
    WidgetTester tester, {
    Future<void> Function()? onAfterDelete,
  }) async {
    final firstNode = editor.document.first;
    final lastNode = editor.document.last;

    final allRange = DocumentSelection(
      base: DocumentPosition(nodeId: firstNode.id, nodePosition: firstNode.beginningPosition),
      extent: DocumentPosition(nodeId: lastNode.id, nodePosition: lastNode.endPosition),
    );
    editor.execute([
      ChangeSelectionRequest(
        allRange,
        SelectionChangeType.expandSelection,
        SelectionReason.userInteraction,
      ),
    ]);
    await hold(550);

    editor.execute([
      DeleteContentRequest(documentRange: allRange),
    ]);
    await tester.pump(const Duration(milliseconds: 20));

    // If multiple nodes remain (e.g., after deleting a BlockNode + trailing ParagraphNode),
    // collapse to a single clean empty ParagraphNode.
    while (editor.document.nodeCount > 1) {
      editor.execute([DeleteNodeRequest(nodeId: editor.document.last.id)]);
      await tester.pump(const Duration(milliseconds: 20));
    }

    final remaining = editor.document.first;
    if (remaining is ParagraphNode && remaining.getMetadataValue(NodeMetadata.blockType) != paragraphAttribution) {
      editor.execute([
        ChangeParagraphBlockTypeRequest(
          nodeId: remaining.id,
          blockType: paragraphAttribution,
        ),
      ]);
      await tester.pump(const Duration(milliseconds: 20));
    } else if (remaining is! ParagraphNode) {
      editor.execute([
        ReplaceNodeRequest(
          existingNodeId: remaining.id,
          newNode: ParagraphNode(id: remaining.id, text: AttributedText()),
        ),
      ]);
      await tester.pump(const Duration(milliseconds: 20));
    }

    if (onAfterDelete != null) {
      await onAfterDelete();
    }

    editor.execute([const ClearSelectionRequest()]);
    await tester.pump(const Duration(milliseconds: 20));
    placeCaret(editor.document.first.id, 0);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pump(const Duration(milliseconds: 20));

    // Guarantee the caret is in its opaque blink phase so the final frame matches Frame 0.
    final caretFinder = find.byKey(DocumentKeys.caret);
    if (caretFinder.evaluate().isNotEmpty) {
      final widget = tester.widget(caretFinder);
      final alpha = switch (widget) {
        ColoredBox(:final color) => color.a,
        Container(decoration: BoxDecoration(:final color?)) => color.a,
        _ => 1.0,
      };
      if (alpha < 0.5) {
        await tester.pump(const Duration(milliseconds: 500));
      }
    }
    await hold(420);
  }

  Future<void> glideAndTap(
    Finder finder, {
    int steps = 14,
    bool dispatchPointer = true,
  }) async {
    await glideAndTapOffset(
      tester.getCenter(finder),
      steps: steps,
      dispatchPointer: dispatchPointer,
    );
  }

  Future<void> glideAndTapOffset(
    Offset target, {
    Offset? startFrom,
    int steps = 14,
    bool dispatchPointer = true,
    int afterMs = 340,
  }) async {
    await glideMouseTo(target, startFrom: startFrom, steps: steps, dispatchPointer: dispatchPointer);

    // Click pulse + tap
    cursorNotifier.value = _DemoCursorState(position: target, visible: true, clickPulse: 0.25);
    await tester.pump(_frameDuration);
    await captureFrame();

    await tester.tapAt(target);
    cursorNotifier.value = _DemoCursorState(position: target, visible: true, clickPulse: 0.65);
    await tester.pump(_frameDuration);
    await captureFrame();

    cursorNotifier.value = _DemoCursorState(position: target, visible: true, clickPulse: 1.0);
    await tester.pump(_frameDuration);
    await captureFrame();

    cursorNotifier.value = _DemoCursorState(position: target, visible: true);
    // Record UI transition (Material PopupMenu / Dialog / AnimatedSize / bar animation)
    await recordAnimation(afterMs);
  }

  Future<void> glideAndDrag(Finder finder, Offset delta, {int steps = 12}) async {
    final start = tester.getCenter(finder);
    await glideMouseTo(start, steps: 9);

    final gesture = await tester.startGesture(start, kind: ui.PointerDeviceKind.mouse);
    for (var i = 1; i <= steps; i++) {
      final t = Curves.easeInOutCubic.transform(i / steps);
      final next = start + delta * t;
      final prev = start + delta * Curves.easeInOutCubic.transform((i - 1) / steps);
      cursorNotifier.value = _DemoCursorState(position: next, visible: true, clickPulse: 0.35);
      await gesture.moveBy(next - prev);
      await tester.pump(_frameDuration);
      await captureFrame();
    }
    await gesture.up();
    cursorNotifier.value = _DemoCursorState(position: start + delta, visible: true);
    await tester.pump(_frameDuration);
    await captureFrame(repeat: 4);
  }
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
  ];

  await loadFamily("Avenir Next", sansFonts);
  await loadFamily("Roboto", sansFonts);

  const appleEmojiFont = "/System/Library/Fonts/Apple Color Emoji.ttc";
  if (File(appleEmojiFont).existsSync()) {
    await loadFamily("Apple Color Emoji", [appleEmojiFont]);
  }
  final notoEmojiPath = flutterRoot != null
      ? "$flutterRoot/engine/src/flutter/txt/third_party/fonts/NotoColorEmoji.ttf"
      : "";
  const symbolFont = "/System/Library/Fonts/Apple Symbols.ttf";
  if (notoEmojiPath.isNotEmpty && File(notoEmojiPath).existsSync()) {
    await loadFamily("NotoColorEmoji", [notoEmojiPath]);
  } else if (File(symbolFont).existsSync()) {
    await loadFamily("NotoColorEmoji", [symbolFont]);
  }
  if (File(symbolFont).existsSync()) {
    await loadFamily("Helvetica Neue", [symbolFont]);
    await loadFamily("sans-serif", [symbolFont]);
  }
  await loadFamily("Georgia", [
    "/System/Library/Fonts/Supplemental/Georgia.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Italic.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Bold.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Bold Italic.ttf",
    ...sansFonts,
  ]);
  await loadFamily("Menlo", ["/System/Library/Fonts/SFNSMono.ttf"]);
  if (materialFonts.isNotEmpty) {
    await loadFamily("MaterialIcons", ["$materialFonts/MaterialIcons-Regular.otf"]);
  }

  final cupertinoFont = _findCupertinoIconsFont();
  if (cupertinoFont != null) {
    await loadFamily("packages/cupertino_icons/CupertinoIcons", [cupertinoFont]);
    await loadFamily("CupertinoIcons", [cupertinoFont]);
  }
}

String? _findCupertinoIconsFont() {
  var dir = Directory.current;
  for (var depth = 0; depth < 6; depth++) {
    final packageConfig = File("${dir.path}/.dart_tool/package_config.json");
    if (packageConfig.existsSync()) {
      final text = packageConfig.readAsStringSync();
      final match = RegExp(r'"rootUri"\s*:\s*"file://([^"]*cupertino_icons[^"]*)"').firstMatch(text);
      if (match != null) {
        final candidate = "${Uri.decodeFull(match.group(1)!)}/assets/CupertinoIcons.ttf";
        if (File(candidate).existsSync()) {
          return candidate;
        }
      }
    }
    final parent = dir.parent;
    if (parent.path == dir.path) {
      break;
    }
    dir = parent;
  }
  return null;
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
