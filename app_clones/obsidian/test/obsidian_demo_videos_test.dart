import "dart:async";
import "dart:io";
import "dart:math" as math;
import "dart:ui" as ui;

import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/features/editor/obsidian_editor_pane.dart";
import "package:super_editor_obsidian/features/workspace/obsidian_workspace_screen.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_callout_node.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";
import "package:super_editor_obsidian/infrastructure/vault/sample_vault.dart";

/// Generates focused, seamlessly looping marketing MP4 feature demo videos into `doc/demos/`.
///
/// Run all clips:
/// `flutter test test/obsidian_demo_videos_test.dart --dart-define=OBSIDIAN_RECORD_DEMOS=true`
///
/// Run a single clip (e.g. Clip 01):
/// `flutter test test/obsidian_demo_videos_test.dart --dart-define=OBSIDIAN_RECORD_DEMOS=true --dart-define=OBSIDIAN_DEMO_FILTER=01`
void main() {
  const recordDemos = bool.fromEnvironment("OBSIDIAN_RECORD_DEMOS");
  const outDirPath = String.fromEnvironment("OBSIDIAN_DEMOS_DIR", defaultValue: "doc/demos");
  const demoFilter = String.fromEnvironment("OBSIDIAN_DEMO_FILTER");
  const fps = 24;

  bool shouldRecord(String clipPrefix) => demoFilter.isEmpty || clipPrefix.startsWith(demoFilter);

  testWidgets(
    "records focused Obsidian 1.15.1 marketing feature demo MP4 videos",
    skip: !recordDemos,
    timeout: const Timeout(Duration(minutes: 6)),
    (tester) async {
      await tester.runAsync(_loadRealTestFonts);
      debugDisableShadows = false;
      final previousPlatform = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = previousPlatform);
      addTearDown(() => debugDisableShadows = true);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final outDir = Directory(outDirPath)..createSync(recursive: true);

      // ---------------------------------------------------------------------
      // 01. Live Preview Inline Markdown & Caret Hide/Reveal (Macro)
      // ---------------------------------------------------------------------
      if (shouldRecord("01")) {
        // Logical width 308px = 28px left + 252px text + 28px right (matches Bear Clip 01 column width).
        // Camera crop 300×144 @ 3.0× = 900×432: native 3× crispness, balanced margins on all 4 sides.
        const stageSize = Size(308, 220);
        const cropRect = Rect.fromLTWH(4, 2, 300, 144);

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/01_live_preview_markdown.mp4",
          logicalSize: stageSize,
          pixelRatio: 3.0,
          cropRect: cropRect,
          fps: fps,
          note: _makeDemoNote(
            "demo-live-markdown",
            "Live Preview",
            [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            final editor = stage.editor;
            stage.placeCaret("p1", 0);
            await stage.hold(420);

            // Act 1: Live inline Markdown auto-conversion
            await stage.typeText("Write with ", framesPerChar: 2);
            await stage.typeText("**bold**", framesPerChar: 3);
            await stage.hold(320);
            await stage.typeText(", ", framesPerChar: 2);
            await stage.typeText("*italic*", framesPerChar: 3);
            await stage.hold(320);
            await stage.typeText(", ", framesPerChar: 2);
            await stage.typeText("~~strike~~", framesPerChar: 2);
            await stage.hold(320);
            await stage.typeText(", and ", framesPerChar: 2);
            await stage.typeText("`code`", framesPerChar: 3);
            await stage.typeText(".", framesPerChar: 2);
            await stage.hold(360);

            await stage.pressEnter();
            await stage.typeText("Add ", framesPerChar: 2);
            await stage.typeText("#evergreen ", framesPerChar: 2);
            await stage.hold(320);
            await stage.typeText("tags, ", framesPerChar: 2);
            await stage.typeText("[Super Editor](https://supereditor.dev)", framesPerChar: 2);
            await stage.hold(320);
            await stage.typeText(", and ", framesPerChar: 2);
            await stage.typeText("=", framesPerChar: 3);
            stage.editor.execute([const InsertPlainTextAtCaretRequest("=h")]);
            await tester.pump(const Duration(milliseconds: 42));
            await stage.captureFrame(repeat: 3);
            await stage.typeText("ighlights==", framesPerChar: 3);
            await stage.typeText(".", framesPerChar: 2);
            await stage.hold(650);

            // Act 2: Glide cursor into formatted spans to reveal Obsidian's muted Markdown syntax
            stage.controller.notifyUserInteraction();
            final p1 = editor.document.getNodeById("p1")! as ParagraphNode;
            final boldIdx = p1.text.toPlainText().indexOf("bold");
            if (boldIdx >= 0) {
              await stage.glideAndTapTextOffset(
                "p1",
                boldIdx + 2,
                startFrom: const Offset(316, 154),
                steps: 18,
              );
              await stage.hold(950);
            }

            final p1AfterBold = editor.document.getNodeById("p1")! as ParagraphNode;
            final codeIdx = p1AfterBold.text.toPlainText().indexOf("code");
            if (codeIdx >= 0) {
              await stage.glideAndTapTextOffset(
                "p1",
                codeIdx + 2,
                steps: 18,
              );
              await stage.hold(950);
            }

            // Click at the end of line 2 so syntax collapses cleanly, then exit cursor off-frame
            final p2 = editor.document.getNodeAt(1);
            if (p2 is ParagraphNode) {
              await stage.glideAndTapTextOffset(
                p2.id,
                p2.text.length,
                steps: 18,
              );
            }
            await stage.glideMouseTo(
              const Offset(318, 156),
              steps: 10,
              dispatchPointer: false,
            );
            stage.hideCursor();

            // Hold finished result with live blinking caret before seamless loop reset
            await stage.recordAnimation(2200);
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 02. v1.14 6-Color Highlights & Inline Swatch Recoloring
      // ---------------------------------------------------------------------
      if (shouldRecord("02")) {
        // 450×304 @ 2.0× = 900×608 (1.48:1): fits the 7-row caret-anchored highlight picker
        // cleanly below both Paragraph 1 and Paragraph 2 with zero clipping or overlap.
        const stageSize = Size(450, 304);

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/02_six_color_highlights.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          note: _makeDemoNote(
            "demo-six-color-highlights",
            "Highlight Colors",
            [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            final editor = stage.editor;
            stage.placeCaret("p1", 0);
            await stage.hold(420);

            // Act 1 (Line 1): Type `==` -> pick Red, Green, and Blue from the real caret-anchored popover
            await stage.typeText("Flag ", framesPerChar: 2);
            await stage.typeText("==", framesPerChar: 3);
            await stage.hold(520);

            await stage.glideAndTap(
              find.byKey(const Key("obsidian_highlight_color_red")),
              startFrom: const Offset(460, 220),
              steps: 12,
              afterMs: 120,
            );
            await stage.typeText("urgent==", framesPerChar: 3);
            await stage.hold(260);

            await stage.typeText(" blockers, ", framesPerChar: 2);
            await stage.typeText("==", framesPerChar: 3);
            await stage.hold(400);

            await stage.glideAndTap(
              find.byKey(const Key("obsidian_highlight_color_green")),
              startFrom: const Offset(460, 220),
              steps: 12,
              afterMs: 120,
            );
            await stage.typeText("shipped==", framesPerChar: 3);
            await stage.hold(260);

            await stage.typeText(" wins, and ", framesPerChar: 2);
            await stage.typeText("==", framesPerChar: 3);
            await stage.hold(400);

            await stage.glideAndTap(
              find.byKey(const Key("obsidian_highlight_color_blue")),
              startFrom: const Offset(460, 240),
              steps: 12,
              afterMs: 120,
            );
            await stage.typeText("specs==.", framesPerChar: 3);
            await stage.hold(320);

            // Act 2 (Line 2): Pick Orange via the real popover, then type plain `==key quotes==` for default yellow
            await stage.pressEnter();
            await stage.typeText("Note ", framesPerChar: 2);
            await stage.typeText("==", framesPerChar: 3);
            await stage.hold(400);

            await stage.glideAndTap(
              find.byKey(const Key("obsidian_highlight_color_orange")),
              startFrom: const Offset(460, 240),
              steps: 12,
              afterMs: 120,
            );
            await stage.typeText("follow-ups==", framesPerChar: 3);
            await stage.hold(260);

            await stage.typeText(" and ", framesPerChar: 2);
            await stage.typeText("==", framesPerChar: 3);
            await stage.hold(220);
            await stage.typeText("key quotes==.", framesPerChar: 3);
            await stage.hold(460);

            // Act 3: Tap inside Red highlight -> reveals ==🔴urgent== & inline swatch bar -> recolor to Purple
            stage.controller.notifyUserInteraction();
            final p1 = editor.document.getNodeById("p1")! as ParagraphNode;
            final urgentIdx = p1.text.toPlainText().indexOf("urgent");
            if (urgentIdx >= 0) {
              await stage.glideAndTapTextOffset(
                "p1",
                urgentIdx + 3,
                startFrom: const Offset(460, 230),
                steps: 14,
              );
              await stage.hold(680);

              await stage.glideAndTap(
                find.byKey(const Key("obsidian_swatch_purple")),
                steps: 12,
                afterMs: 220,
              );
              await stage.hold(780);
            }

            // Click end of line 2 so ==🟣urgent== collapses cleanly and swatch bar dismisses
            final p2 = editor.document.getNodeAt(1);
            if (p2 is ParagraphNode) {
              await stage.glideAndTapTextOffset(
                p2.id,
                p2.text.length,
                steps: 14,
              );
            }
            await stage.glideMouseTo(
              const Offset(462, 246),
              steps: 10,
              dispatchPointer: false,
            );
            stage.hideCursor();

            // Hold finished multi-color showcase with live blinking caret, then seamless loop reset
            await stage.recordAnimation(1900);
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 03. Headings (H1–H3) & Nested Gutter Section Folding
      // ---------------------------------------------------------------------
      if (shouldRecord("03")) {
        // 450×322 @ 2.0× = 900×644 (1.40:1): fits H1 + p + H2 + p + H3 + p cleanly with
        // full left gutter clearance (`28 px`) for the fold chevrons.
        const stageSize = Size(450, 322);

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/03_headings_and_folding.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          note: _makeDemoNote(
            "demo-headings-and-folding",
            "Headings & Folding",
            [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            final editor = stage.editor;
            stage.placeCaret("p1", 0);
            await stage.hold(400);

            // Act 1: Type live Markdown headings (#, ##, ###): `# ` scales to heading size and stays
            // visible while typing on the heading line, then collapses cleanly on Enter.
            await stage.typeText("#", framesPerChar: 3);
            await stage.hold(180);
            await stage.typeText(" ", framesPerChar: 3);
            await stage.hold(160);
            await stage.typeText("Project Architecture", framesPerChar: 2);
            await stage.hold(320);
            await stage.pressEnter();
            await stage.hold(160);
            await stage.typeText("Local-first vault with live Markdown preview.", framesPerChar: 1);
            await stage.hold(180);

            await stage.pressEnter();
            await stage.typeText("##", framesPerChar: 3);
            await stage.hold(180);
            await stage.typeText(" ", framesPerChar: 3);
            await stage.hold(160);
            await stage.typeText("Storage Engine", framesPerChar: 2);
            await stage.hold(320);
            await stage.pressEnter();
            await stage.hold(160);
            await stage.typeText("Plain Markdown files stay portable on disk.", framesPerChar: 1);
            await stage.hold(180);

            await stage.pressEnter();
            await stage.typeText("###", framesPerChar: 3);
            await stage.hold(180);
            await stage.typeText(" ", framesPerChar: 3);
            await stage.hold(160);
            await stage.typeText("Caching Layer", framesPerChar: 2);
            await stage.hold(320);
            await stage.pressEnter();
            await stage.hold(160);
            await stage.typeText("Incremental diffs keep edits instant.", framesPerChar: 1);
            await stage.hold(460);

            final h2Id = editor.document.getNodeAt(2)!.id;
            final h3Id = editor.document.getNodeAt(4)!.id;
            final lastId = editor.document.last.id;

            // Act 2a: Tap start of H3 -> reveals `### ` prefix & gutter chevron -> click chevron to fold H3
            stage.controller.notifyUserInteraction();
            await stage.glideAndTapTextOffset(
              h3Id,
              0,
              startFrom: const Offset(460, 260),
              steps: 14,
            );
            await stage.hold(540);

            await stage.glideAndTap(
              find.byKey(Key("obsidian_fold_chevron_$h3Id")),
              steps: 10,
              afterMs: 180,
            );
            await stage.hold(520);

            // Act 2b: Hover H2 to reveal its gutter fold chevron -> click to fold both H2 and nested H3
            final h2Anchor = stage.globalOffsetForTextPosition(h2Id, 2);
            if (h2Anchor != null) {
              await stage.glideMouseTo(h2Anchor, steps: 12, dispatchPointer: true);
              await stage.hold(260);
              await stage.glideAndTap(
                find.byKey(Key("obsidian_fold_chevron_$h2Id")),
                steps: 8,
                afterMs: 180,
              );
              await stage.clearHoverPointer();
              await stage.hold(760);
            }

            // Act 2c: Click H2's folded `···` pill -> unfolds H2 (H3 stays folded with its purple chevron)
            await stage.glideAndTap(
              find.byKey(Key("obsidian_folded_pill_$h2Id")),
              steps: 12,
              afterMs: 180,
            );
            await stage.hold(620);

            // Act 2d: Click H3's purple `›` chevron -> unfolds H3 back to full document
            await stage.glideAndTap(
              find.byKey(Key("obsidian_fold_chevron_$h3Id")),
              steps: 12,
              afterMs: 180,
            );
            await stage.hold(320);

            // Park caret at end of document so all heading syntax & chevrons collapse cleanly
            final lastNode = editor.document.getNodeById(lastId);
            if (lastNode is ParagraphNode) {
              await stage.glideAndTapTextOffset(
                lastId,
                lastNode.text.length,
                steps: 12,
              );
            }
            await stage.glideMouseTo(
              const Offset(462, 290),
              steps: 10,
              dispatchPointer: false,
            );
            stage.hideCursor();

            await stage.recordAnimation(1800);
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 04: v1.15 Smart Lists Subtree Indentation, Folding & Checkboxes
      // -----------------------------------------------------------------------
      if (shouldRecord("04")) {
        final note = _makeDemoNote(
          "demo_04",
          "Smart Lists & Tasks",
          [ParagraphNode(id: "p0", text: AttributedText())],
        );

        // 450×270 @ 2.0× = 900×540 (1.67:1): fits all 6 nested list/task lines with full
        // left gutter clearance for fold chevrons and up to 3 levels of vertical indent guides.
        const stageSize = Size(450, 270);

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/04_smart_lists_and_tasks.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          note: note,
          script: (stage) async {
            final editor = stage.editor;
            stage.placeCaret("p0", 0);
            await tester.pump();
            expect(find.byKey(DocumentKeys.caret), findsOneWidget);
            await stage.hold(400);

            // Act 1: Type live Markdown list (`- `) and nested task checklist (`[ ] `)
            await stage.typeText("-", framesPerChar: 3);
            await stage.hold(160);
            await stage.typeText(" ", framesPerChar: 3);
            await stage.hold(120);
            await stage.typeText("Launch Checklist", framesPerChar: 2);
            await stage.pressKey(LogicalKeyboardKey.enter);

            await stage.typeText("Core Engine", framesPerChar: 2);
            await stage.pressKey(LogicalKeyboardKey.enter);
            await stage.pressKey(LogicalKeyboardKey.tab);
            await stage.typeText("[ ]", framesPerChar: 3);
            await stage.hold(180);
            await stage.typeText(" ", framesPerChar: 3);
            await stage.hold(140);
            await stage.typeText("Smart list subtree indent", framesPerChar: 2);
            await stage.pressKey(LogicalKeyboardKey.enter);

            await stage.typeText("Foldable list hierarchy", framesPerChar: 2);
            await stage.pressKey(LogicalKeyboardKey.enter);
            await stage.pressKey(LogicalKeyboardKey.tab);
            await stage.typeText("Sibling after folded parent", framesPerChar: 2);
            await stage.hold(420);

            // Verify structure:
            // 0: Launch Checklist (ListItem indent 0)
            // 1: Core Engine (ListItem indent 0)
            // 2: Smart list subtree indent (Task indent 1)
            // 3: Foldable list hierarchy (Task indent 1)
            // 4: Sibling after folded parent (Task indent 2)
            final coreId = editor.document.getNodeAt(1)!.id;
            final task1Id = editor.document.getNodeAt(2)!.id;
            final task3Id = editor.document.getNodeAt(4)!.id;

            // Act 2: Obsidian 1.15 Smart Lists — Tab on `Core Engine` indents the entire subtree together!
            await stage.glideAndTapTextOffset(
              coreId,
              (editor.document.getNodeById(coreId)! as TextNode).text.length,
              startFrom: const Offset(430, 220),
              steps: 12,
            );
            stage.hideCursor();
            await stage.hold(320);

            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 4);
            expect((editor.document.getNodeById(coreId)! as ListItemNode).indent, 1);
            expect((editor.document.getNodeById(task1Id)! as TaskNode).indent, 2);
            expect((editor.document.getNodeById(task3Id)! as TaskNode).indent, 3);
            await stage.hold(860);

            // Shift+Tab outdents the entire subtree back together
            await stage.pressKey(LogicalKeyboardKey.tab, shift: true, settleFrames: 4);
            expect((editor.document.getNodeById(coreId)! as ListItemNode).indent, 0);
            expect((editor.document.getNodeById(task1Id)! as TaskNode).indent, 1);
            expect((editor.document.getNodeById(task3Id)! as TaskNode).indent, 2);
            await stage.hold(620);

            // Act 3: Click interactive purple task checkboxes (solid purple fill + white check + strikethrough)
            await stage.glideAndTap(
              find.byKey(Key("obsidian_checkbox_$task1Id")),
              startFrom: const Offset(420, 120),
              steps: 14,
              afterMs: 220,
            );
            expect((editor.document.getNodeById(task1Id)! as TaskNode).isComplete, isTrue);

            await stage.glideAndTap(
              find.byKey(Key("obsidian_checkbox_$task3Id")),
              steps: 12,
              afterMs: 260,
            );
            expect((editor.document.getNodeById(task3Id)! as TaskNode).isComplete, isTrue);
            await stage.hold(380);

            // Act 4: Hover `Core Engine` -> click fold chevron -> press Enter at end of folded parent ->
            // Obsidian 1.15 Smart Lists inserts new sibling BELOW the folded subtree!
            final coreAnchor = stage.globalOffsetForTextPosition(coreId, 4);
            if (coreAnchor != null) {
              await stage.glideMouseTo(coreAnchor, steps: 12, dispatchPointer: true);
              await stage.hold(240);
              await stage.glideAndTap(
                find.byKey(Key("obsidian_list_fold_$coreId")),
                steps: 8,
                afterMs: 200,
              );
              await stage.clearHoverPointer();
              await stage.hold(600);
            }

            // Place caret at end of folded `Core Engine` and press Enter -> inserts sibling below folded children
            await stage.glideAndTapTextOffset(
              coreId,
              (editor.document.getNodeById(coreId)! as TextNode).text.length,
              steps: 10,
            );
            stage.hideCursor();
            await stage.hold(200);
            await stage.pressKey(LogicalKeyboardKey.enter, settleFrames: 4);
            await stage.typeText("Ship release notes", framesPerChar: 2);
            await stage.hold(520);

            // Click `Core Engine`'s purple `›` chevron to unfold its nested subtree cleanly above the new sibling
            await stage.glideAndTap(
              find.byKey(Key("obsidian_list_fold_$coreId")),
              startFrom: const Offset(360, 180),
              steps: 12,
              afterMs: 200,
            );
            await stage.glideMouseTo(
              const Offset(450, 260),
              steps: 10,
              dispatchPointer: false,
            );
            stage.hideCursor();

            await stage.recordAnimation(1800);
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 05: Native Callouts (`> [!tip]+`), Folding, Right-Click Type Switcher & `</>` Edit
      // -----------------------------------------------------------------------
      if (shouldRecord("05")) {
        final note = _makeDemoNote(
          "demo_05",
          "Callouts",
          [ParagraphNode(id: "p0", text: AttributedText())],
        );

        // 450×296 @ 2.0× = 900×592 (1.52:1): cleanly frames the multi-line raw callout draft,
        // rendered tinted card, and native right-click Callout Type context menu without clipping.
        const stageSize = Size(450, 296);

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/05_callouts.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          note: note,
          script: (stage) async {
            final editor = stage.editor;
            stage.placeCaret("p0", 0);
            await tester.pump();
            expect(find.byKey(DocumentKeys.caret), findsOneWidget);
            await stage.hold(420);

            // Act 1: Authentic Obsidian Live Preview callout authoring:
            // Type `> [!tip]+ Keyboard Shortcuts` + Enter + body line -> stays in raw Markdown
            // with unbroken purple blockquote bar while typing, then renders on exiting the block!
            await stage.typeText(">", framesPerChar: 3);
            await stage.hold(140);
            await stage.typeText(" ", framesPerChar: 3);
            await stage.hold(140);
            await stage.typeText("[!tip]+ Keyboard Shortcuts", framesPerChar: 2);
            await stage.hold(340);

            await stage.pressKey(LogicalKeyboardKey.enter, settleFrames: 3);
            await stage.typeText("Press ", framesPerChar: 2);
            await stage.typeText("`Cmd+P`", framesPerChar: 3);
            await stage.typeText(" to run any command in your vault.", framesPerChar: 2);
            await stage.hold(420);

            // Enter once -> empty `> ` line; Enter again -> exits blockquote & renders Tip callout card!
            await stage.pressKey(LogicalKeyboardKey.enter, settleFrames: 4);
            await stage.hold(220);
            await stage.pressKey(LogicalKeyboardKey.enter, settleFrames: 4);

            final calloutNode = editor.document.getNodeAt(0);
            expect(calloutNode, isA<ObsidianCalloutNode>());
            final callout = calloutNode! as ObsidianCalloutNode;
            expect(callout.calloutType, ObsidianCalloutType.tip);
            expect(callout.isFoldable, isTrue);
            expect(callout.displayTitle, "Keyboard Shortcuts");
            final calloutId = callout.id;
            final afterParaId = editor.document.getNodeAt(1)!.id;
            await stage.hold(780);

            // Act 2: Left-click foldable header near chevron -> collapse to slim bar (`›`), then unfold (`⌄`)
            final headerRect = tester.getRect(find.byKey(Key("obsidian_callout_header_$calloutId")));
            final foldTarget = Offset(headerRect.left + 158, headerRect.center.dy);
            await stage.glideAndTapOffset(
              foldTarget,
              startFrom: const Offset(420, 230),
              steps: 14,
              afterMs: 180,
            );
            expect((editor.document.getNodeById(calloutId)! as ObsidianCalloutNode).isCollapsed, isTrue);
            await stage.hold(620);

            await stage.glideAndTapOffset(
              foldTarget,
              steps: 6,
              afterMs: 180,
            );
            expect((editor.document.getNodeById(calloutId)! as ObsidianCalloutNode).isCollapsed, isFalse);
            await stage.hold(440);

            // Act 3: Move cursor onto the callout body (away from the fold chevron) and right-click ->
            // native Callout Type menu -> switch Tip -> Warning -> Success
            final cardRect = tester.getRect(find.byKey(Key("obsidian_callout_$calloutId")));
            final rightClickTarget = Offset(cardRect.right - 108, cardRect.bottom - 18);
            await stage.glideAndSecondaryTapOffset(
              rightClickTarget,
              steps: 14,
              afterMs: 260,
            );
            await stage.hold(420);

            await stage.glideAndTap(
              find.byKey(const Key("obsidian_callout_menu_warning")),
              steps: 14,
              afterMs: 260,
            );
            expect((editor.document.getNodeById(calloutId)! as ObsidianCalloutNode).calloutType, ObsidianCalloutType.warning);
            await stage.hold(700);

            await stage.glideAndSecondaryTapOffset(
              rightClickTarget,
              steps: 14,
              afterMs: 260,
            );
            await stage.hold(360);

            await stage.glideAndTap(
              find.byKey(const Key("obsidian_callout_menu_success")),
              steps: 14,
              afterMs: 260,
            );
            expect((editor.document.getNodeById(calloutId)! as ObsidianCalloutNode).calloutType, ObsidianCalloutType.success);
            await stage.hold(640);

            // Act 4: Hover callout to reveal Obsidian's `</>` ("Edit this block") button ->
            // click `</>` to inspect live updated `> [!success]+` Markdown -> click below to re-render!
            await stage.glideMouseTo(
              Offset(cardRect.right - 22, cardRect.top + 20),
              steps: 14,
              dispatchPointer: true,
            );
            await stage.hold(360);

            await stage.glideAndTap(
              find.byKey(Key("obsidian_callout_edit_btn_$calloutId")),
              steps: 6,
              afterMs: 160,
            );
            await stage.clearHoverPointer();
            expect(editor.document.getNodeById(calloutId), isNot(isA<ObsidianCalloutNode>()));
            await stage.glideMouseTo(
              const Offset(360, 148),
              steps: 8,
              dispatchPointer: false,
            );
            await stage.hold(880);

            // Click clean paragraph below callout -> collapses raw Markdown right back into green Success card
            await stage.glideAndTapTextOffset(
              afterParaId,
              0,
              steps: 14,
            );
            expect(editor.document.getNodeById(calloutId), isA<ObsidianCalloutNode>());
            expect((editor.document.getNodeById(calloutId)! as ObsidianCalloutNode).calloutType, ObsidianCalloutType.success);

            await stage.glideMouseTo(
              const Offset(450, 286),
              steps: 10,
              dispatchPointer: false,
            );
            stage.hideCursor();

            await stage.recordAnimation(1850);
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 06. Visual Table Editor (Markdown Pipe -> Table, Tab Auto-Row, Drag Reorder & Context Menu)
      // ---------------------------------------------------------------------
      if (shouldRecord("06")) {
        final note = _makeDemoNote(
          "demo-visual-tables",
          "Visual Tables",
          [ParagraphNode(id: "p0", text: AttributedText())],
        );

        // 450×316 @ 2.0× = 900×632 (1.42:1): frames the visual table, six-dot row drag handles,
        // and Obsidian's two-tier cascading Table Context Menu with zero clipping.
        const stageSize = Size(450, 316);

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/06_visual_tables.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          note: note,
          script: (stage) async {
            final editor = stage.editor;
            stage.placeCaret("p0", 0);
            await tester.pump();
            expect(find.byKey(DocumentKeys.caret), findsOneWidget);
            await stage.hold(420);

            // Act 1: Authentic Obsidian 2-line Markdown table authoring (`| Header |` + `| --- |`)
            await stage.typeText("| Mineral | Color | Hardness |", framesPerChar: 2);
            await stage.hold(220);
            await stage.pressEnter(settleFrames: 3);
            await stage.typeText("| --- | --- | --- |", framesPerChar: 2);

            final tableNode = editor.document.getNodeAt(0);
            expect(tableNode, isA<ObsidianTableNode>());
            final tableId = tableNode!.id;
            await stage.hold(520);

            // Act 2: Populate rows using Tab traversal + automatic row creation on final cell
            await stage.typeText("Quartz", framesPerChar: 2);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 3);
            await stage.typeText("Clear", framesPerChar: 2);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 3);
            await stage.typeText("7", framesPerChar: 3);
            await stage.hold(200);

            // Tab past last cell automatically appends Row 2
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 4);
            expect((editor.document.getNodeById(tableId)! as ObsidianTableNode).rowCount, 3);
            await stage.typeText("Basalt", framesPerChar: 2);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 3);
            await stage.typeText("Dark grey", framesPerChar: 2);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 3);
            await stage.typeText("6", framesPerChar: 3);
            await stage.hold(200);

            // Tab past last cell automatically appends Row 3
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 4);
            expect((editor.document.getNodeById(tableId)! as ObsidianTableNode).rowCount, 4);
            await stage.typeText("Obsidian", framesPerChar: 2);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 3);
            await stage.typeText("Black", framesPerChar: 2);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 3);
            await stage.typeText("5.5", framesPerChar: 2);
            await stage.hold(520);

            // Act 3: Hover Row 3 (`Obsidian`) to reveal its left-edge `⋮⋮` six-dot handle,
            // then drag Row 3 UP to Row 1 (showing solid purple pill, rounded purple outline & drop guide!)
            final row3Cell = find.byKey(Key("obsidian_table_cell_${tableId}_3_0"));
            expect(row3Cell, findsOneWidget);
            await stage.glideMouseTo(
              tester.getCenter(row3Cell),
              startFrom: const Offset(410, 260),
              steps: 12,
              dispatchPointer: true,
            );
            await stage.hold(200);

            final row3Handle = find.byKey(Key("obsidian_table_row_handle_${tableId}_3"));
            expect(row3Handle, findsOneWidget);
            final row1Cell = find.byKey(Key("obsidian_table_cell_${tableId}_1_0"));
            final dragStart = tester.getCenter(row3Handle);
            final dragEnd = Offset(dragStart.dx, tester.getCenter(row1Cell).dy);

            await stage.glideAndDragOffset(
              start: dragStart,
              end: dragEnd,
              approachSteps: 8,
              dragSteps: 14,
              midDragHoldMs: 560,
              afterDropMs: 220,
            );
            await stage.clearHoverPointer();

            var table = editor.document.getNodeById(tableId)! as ObsidianTableNode;
            expect(table.rows[1][0].toPlainText(), "Obsidian");
            expect(table.rows[2][0].toPlainText(), "Quartz");
            expect(table.rows[3][0].toPlainText(), "Basalt");
            await stage.hold(460);

            // Act 4: Right-click `Hardness` column (row 0, col 2) -> hover `Column >` -> click `Align right`
            final hardnessHeader = find.byKey(Key("obsidian_table_cell_${tableId}_0_2"));
            final hardnessRightClick = Offset(
              tester.getRect(hardnessHeader).left + 32,
              tester.getRect(hardnessHeader).center.dy,
            );
            await stage.glideAndSecondaryTapOffset(
              hardnessRightClick,
              steps: 14,
              afterMs: 220,
            );
            await stage.hold(260);

            final colMenuItem = find.byKey(const Key("obsidian_table_menu_column"));
            expect(colMenuItem, findsOneWidget);
            await stage.glideMouseTo(
              tester.getCenter(colMenuItem),
              steps: 10,
              dispatchPointer: true,
            );
            await stage.hold(420);

            final alignRightItem = find.byKey(const Key("obsidian_table_menu_align_right"));
            expect(alignRightItem, findsOneWidget);
            await stage.glideMouseTo(
              tester.getCenter(alignRightItem),
              steps: 10,
              dispatchPointer: true,
            );
            await stage.hold(220);
            await stage.glideAndTap(
              alignRightItem,
              startFrom: tester.getCenter(alignRightItem),
              steps: 1,
              afterMs: 180,
            );
            await stage.clearHoverPointer();

            table = editor.document.getNodeById(tableId)! as ObsidianTableNode;
            expect(table.alignmentForColumn(2), TextAlign.right);
            await stage.hold(560);

            // Act 5: Right-click `Mineral` column (row 2 `Quartz`, col 0) -> click `Sort by column (A to Z)`
            final mineralCell = find.byKey(Key("obsidian_table_cell_${tableId}_2_0"));
            final mineralRightClick = Offset(
              tester.getRect(mineralCell).left + 44,
              tester.getRect(mineralCell).center.dy,
            );
            await stage.glideAndSecondaryTapOffset(
              mineralRightClick,
              steps: 14,
              afterMs: 220,
            );
            await stage.hold(280);

            final sortAscItem = find.byKey(const Key("obsidian_table_menu_sort_asc"));
            expect(sortAscItem, findsOneWidget);
            await stage.glideMouseTo(
              tester.getCenter(sortAscItem),
              steps: 10,
              dispatchPointer: true,
            );
            await stage.hold(220);
            await stage.glideAndTap(
              sortAscItem,
              startFrom: tester.getCenter(sortAscItem),
              steps: 1,
              afterMs: 200,
            );
            await stage.clearHoverPointer();

            table = editor.document.getNodeById(tableId)! as ObsidianTableNode;
            expect(table.rows[1][0].toPlainText(), "Basalt");
            expect(table.rows[2][0].toPlainText(), "Obsidian");
            expect(table.rows[3][0].toPlainText(), "Quartz");

            await stage.glideMouseTo(
              const Offset(444, 306),
              steps: 10,
              dispatchPointer: false,
            );
            stage.hideCursor();

            await stage.recordAnimation(1750);
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // =========================================================================
      // CLIP 07: Fenced Code Blocks (Live Syntax Highlighting, Copy & Fence Reveal)
      // =========================================================================
      if (shouldRecord("07")) {
        final note = _makeDemoNote(
          "demo-07",
          "Code Blocks",
          [
            ParagraphNode(id: "p0", text: AttributedText()),
          ],
        );

        // 450×266 @ 2.0× = 900×532 (1.69:1): frames the fenced Dart code block with
        // balanced margins during both fence-revealed editing and collapsed display states.
        const stageSize = Size(450, 266);

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/07_code_blocks.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          note: note,
          script: (stage) async {
            final editor = stage.editor;
            stage.placeCaret("p0", 0);
            await tester.pump();
            expect(find.byKey(DocumentKeys.caret), findsOneWidget);
            await stage.hold(420);

            // Act 1: Type ```dart + Enter -> converts into a fenced Dart code block
            // with muted Live Preview ```dart / ``` fence lines visible while editing.
            await stage.typeText("```dart", framesPerChar: 3);
            await stage.hold(220);
            await stage.pressEnter(settleFrames: 4);

            final codeNode = editor.document.getNodeAt(0) as ParagraphNode?;
            expect(codeNode, isNotNull);
            expect(codeNode!.getMetadataValue(NodeMetadata.blockType), codeAttribution);
            expect(codeNode.getMetadataValue(obsidianCodeLanguageMetadataKey), "dart");
            final codeId = codeNode.id;
            await stage.hold(260);

            // Type a 6-line Dart function exercising all 5 Prism token colors
            // (comment, type, keyword, number, string) with Tab 2-space indentation.
            await stage.typeText("// Estimate reading time", framesPerChar: 1);
            await stage.pressEnter(settleFrames: 2);
            await stage.typeText("String readingTime(int words) {", framesPerChar: 1);
            await stage.pressEnter(settleFrames: 2);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 2);
            await stage.typeText("const wpm = 220;", framesPerChar: 2);
            await stage.pressEnter(settleFrames: 2);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 2);
            await stage.typeText("final mins = (words / wpm).ceil();", framesPerChar: 1);
            await stage.pressEnter(settleFrames: 2);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 2);
            await stage.typeText('return "\$mins min read";', framesPerChar: 1);
            await stage.pressEnter(settleFrames: 2);
            await stage.typeText("}", framesPerChar: 3);
            await stage.hold(420);

            // Exit past the closing ``` fence with Down Arrow -> hides fences cleanly
            // and reveals the top-right `dart` flair while placing caret on a paragraph below.
            await stage.pressKey(LogicalKeyboardKey.arrowDown, settleFrames: 4);

            final closedCode = editor.document.getNodeById(codeId)! as ParagraphNode;
            expect(closedCode.text.toPlainText().split("\n").length, 6);
            expect(editor.document.nodeCount, 2);
            final belowParaId = editor.document.getNodeAt(1)!.id;
            await stage.hold(460);

            // Act 2: Hover top-right of code block to reveal Copy button, click Copy -> `Copied`
            final codeFinder = find.byKey(Key("obsidian_code_block_$codeId"));
            expect(codeFinder, findsOneWidget);
            final codeRect = tester.getRect(codeFinder);
            final copyHoverPos = Offset(codeRect.right - 28, codeRect.top + 16);

            await stage.glideMouseTo(
              copyHoverPos,
              startFrom: const Offset(420, 240),
              steps: 14,
              dispatchPointer: true,
            );
            await stage.hold(340);

            final copyBtn = find.byKey(Key("obsidian_code_copy_$codeId"));
            expect(copyBtn, findsOneWidget);
            await stage.glideAndTap(
              copyBtn,
              startFrom: copyHoverPos,
              steps: 4,
              afterMs: 220,
            );
            expect(find.text("Copied"), findsOneWidget);
            await stage.hold(900);

            // Act 3: Click back inside the code block after `220` to re-reveal muted fences,
            // edit `220` -> `250`, then click back below to collapse fences cleanly.
            final numEndIdx = closedCode.text.toPlainText().indexOf("220") + 3;
            await stage.glideAndTapTextOffset(
              codeId,
              numEndIdx,
              steps: 14,
            );
            await stage.clearHoverPointer();
            stage.hideCursor();
            expect(editor.composer.selection?.extent.nodeId, codeId);
            await stage.hold(460);

            for (var i = 0; i < 3; i++) {
              await stage.pressKey(LogicalKeyboardKey.backspace, settleFrames: 3);
            }
            await stage.typeText("250", framesPerChar: 3);
            await stage.hold(420);

            // Click back on the paragraph below to collapse fences and restore `dart` flair
            await stage.glideAndTapTextOffset(
              belowParaId,
              0,
              startFrom: const Offset(210, 120),
              steps: 14,
            );
            await stage.glideMouseTo(
              const Offset(436, 250),
              steps: 10,
              dispatchPointer: false,
            );
            stage.hideCursor();

            final updatedCode = editor.document.getNodeById(codeId)! as ParagraphNode;
            expect(updatedCode.text.toPlainText().contains("const wpm = 250;"), isTrue);
            expect(editor.composer.selection?.extent.nodeId, belowParaId);

            await stage.recordAnimation(1700);
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // =========================================================================
      // CLIP 08: Footnotes (Inline Refs, Definitions & Bidirectional Navigation)
      // =========================================================================
      if (shouldRecord("08")) {
        final note = _makeDemoNote(
          "demo-08",
          "Footnotes",
          [
            ParagraphNode(id: "p0", text: AttributedText()),
          ],
        );

        // 450×232 @ 2.0× = 900×464 (1.94:1): frames two paragraphs with inline `[1]`/`[2]`
        // footnote references and two stacked bottom footnote definitions with balanced margins.
        const stageSize = Size(450, 232);

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/08_footnotes.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          note: note,
          script: (stage) async {
            final editor = stage.editor;
            stage.placeCaret("p0", 0);
            await tester.pump();
            expect(find.byKey(DocumentKeys.caret), findsOneWidget);
            await stage.hold(420);

            // Act 1: Type two paragraphs with inline footnote references `[^1]` and `[^2]`
            // (each auto-collapses smoothly into purple `[1]` / `[2]` once the caret steps past it).
            await stage.typeText("Plain Markdown stays portable for decades[^1]", framesPerChar: 2);
            await stage.hold(260);
            await stage.typeText(".", framesPerChar: 3);
            await stage.hold(320);

            await stage.pressEnter(settleFrames: 3);
            await stage.typeText("Inline citations stay linked to definitions[^2]", framesPerChar: 2);
            await stage.hold(260);
            await stage.typeText(".", framesPerChar: 3);
            await stage.hold(420);

            // Act 2: Author two stacked footnote definitions (`[^1]: ` and `[^2]: `) sharing
            // a single top horizontal divider.
            await stage.pressEnter(settleFrames: 3);
            await stage.typeText("[^1]: ", framesPerChar: 3);
            final fn1Node = editor.document.getNodeAt(2);
            expect(fn1Node, isA<ObsidianFootnoteDefinitionNode>());
            await stage.typeText("Standard UTF-8 files open in any editor.", framesPerChar: 2);
            await stage.hold(360);

            await stage.pressEnter(settleFrames: 3);
            await stage.typeText("[^2]: ", framesPerChar: 3);
            final fn2Node = editor.document.getNodeAt(3);
            expect(fn2Node, isA<ObsidianFootnoteDefinitionNode>());
            await stage.typeText("References jump cleanly in both directions.", framesPerChar: 2);
            await stage.hold(520);

            // Act 3: Click Footnote 1's return arrow -> jumps caret up to `[1]`,
            // revealing raw `[^1]` in Live Preview, then step right to collapse back to `[1]`.
            final returnBtn1 = find.byKey(const Key("obsidian_footnote_return_1"));
            expect(returnBtn1, findsOneWidget);
            await stage.glideAndTap(
              returnBtn1,
              startFrom: const Offset(430, 198),
              steps: 14,
              afterMs: 220,
            );
            await stage.clearHoverPointer();

            final para1 = editor.document.getNodeAt(0)! as ParagraphNode;
            expect(editor.composer.selection?.extent.nodeId, para1.id);
            expect(para1.text.toPlainText().contains("[^1]"), isTrue);
            await stage.hold(760);

            await stage.pressKey(LogicalKeyboardKey.arrowRight, settleFrames: 4);
            final para1Collapsed = editor.document.getNodeById(para1.id)! as ParagraphNode;
            expect(para1Collapsed.text.toPlainText().contains("[1]."), isTrue);
            await stage.hold(340);

            // Act 4: Cmd + Click inline `[2]` -> jumps caret straight down to Footnote 2 definition!
            final para2 = editor.document.getNodeAt(1)! as ParagraphNode;
            final ref2Idx = para2.text.toPlainText().indexOf("[2]");
            expect(ref2Idx, greaterThan(0));
            await stage.glideAndMetaTapTextOffset(
              para2.id,
              ref2Idx + 1,
              steps: 16,
              afterMs: 220,
            );

            expect(editor.composer.selection?.extent.nodeId, fn2Node!.id);
            final para2After = editor.document.getNodeById(para2.id)! as ParagraphNode;
            expect(para2After.text.toPlainText().contains("[2]."), isTrue);

            await stage.glideMouseTo(
              const Offset(436, 214),
              steps: 10,
              dispatchPointer: false,
            );
            stage.hideCursor();

            await stage.recordAnimation(1700);
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // =========================================================================
      // CLIP 09: Structured YAML Properties Editor (Created From Scratch via `---`)
      // =========================================================================
      if (shouldRecord("09")) {
        final note = _makeDemoNote(
          "demo-09",
          "Field Notes",
          [
            ParagraphNode(
              id: "p0",
              text: AttributedText(),
            ),
          ],
        );

        // 450×296 @ 2.0× = 900×592 (1.52:1): frames Inline Title, from-scratch YAML
        // Properties creation via `---`, 3 typed rows + type-picker PopupMenu, and body line.
        const stageSize = Size(450, 296);

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/09_yaml_properties.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          note: note,
          showInlineTitle: true,
          showProperties: true,
          script: (stage) async {
            stage.placeCaret("p0", 0);
            await tester.pump();
            expect(find.byKey(DocumentKeys.caret), findsOneWidget);
            expect(find.text("Properties"), findsNothing);
            await stage.hold(520);

            // Act 1: Type `---` on line 1 -> immediately creates the YAML Properties section
            // with an empty, focused `Property name` | `Empty` row.
            await stage.typeText("---", framesPerChar: 7);
            await stage.recordAnimation(220);
            expect(find.text("Properties"), findsOneWidget);
            expect(find.byKey(const Key("obsidian_new_prop_key_input")), findsOneWidget);
            await stage.hold(420);

            // Act 2: Type `tags` (icon auto-infers Tags) -> Tab -> `research, evergreen` -> Enter
            await stage.typeIntoTextField("tags", framesPerChar: 3);
            await stage.hold(200);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 3);
            await stage.typeIntoTextField("research, evergreen", framesPerChar: 2);
            await stage.submitTextField(settleFrames: 4);
            expect(note.properties.length, 1);
            expect(note.properties.first.type, ObsidianPropertyType.tags);
            expect(note.properties.first.listValues, ["research", "evergreen"]);
            await stage.hold(320);

            // Act 3: Click `+ Add property`, type `aliases` (auto-infers List) -> Tab -> `Overview, Summary` -> Enter
            final addPropBtn = find.byKey(const Key("obsidian_add_property_button"));
            expect(addPropBtn, findsOneWidget);
            await stage.glideAndTap(
              addPropBtn,
              startFrom: const Offset(416, 268),
              steps: 12,
              afterMs: 180,
            );
            expect(find.byKey(const Key("obsidian_new_prop_key_input")), findsOneWidget);
            await stage.typeIntoTextField("aliases", framesPerChar: 2);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 3);
            await stage.typeIntoTextField("Overview, Summary", framesPerChar: 2);
            await stage.submitTextField(settleFrames: 4);
            expect(note.properties.length, 2);
            expect(note.properties[1].type, ObsidianPropertyType.list);
            await stage.hold(300);

            // Act 4: Click `+ Add property`, type `published` -> Enter -> switch type to Checkbox -> toggle it
            await stage.glideAndTap(
              addPropBtn,
              steps: 9,
              afterMs: 160,
            );
            await stage.typeIntoTextField("published", framesPerChar: 2);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 2);
            await stage.submitTextField(settleFrames: 4);
            expect(note.properties.length, 3);

            final pubTypeBtn = find.byKey(const Key("obsidian_prop_type_published"));
            expect(pubTypeBtn, findsOneWidget);
            await stage.glideAndTap(
              pubTypeBtn,
              steps: 10,
              afterMs: 320,
            );
            final checkboxOpt = find.byKey(const Key("obsidian_prop_type_opt_checkbox"));
            expect(checkboxOpt, findsOneWidget);
            await stage.glideAndTap(
              checkboxOpt,
              steps: 10,
              afterMs: 320,
            );
            expect(note.properties[2].type, ObsidianPropertyType.checkbox);

            final pubCheckbox = find.byKey(const Key("obsidian_prop_checkbox_published"));
            expect(pubCheckbox, findsOneWidget);
            await stage.glideAndTap(
              pubCheckbox,
              steps: 9,
              afterMs: 300,
            );
            expect(note.properties[2].boolValue, isTrue);

            // Act 5: Collapse `Properties`, pause, re-expand, then click body and type a note line
            final propToggle = find.byKey(const Key("obsidian_properties_toggle"));
            expect(propToggle, findsOneWidget);
            await stage.glideAndTap(
              propToggle,
              steps: 10,
              afterMs: 560,
            );
            await stage.glideAndTap(
              propToggle,
              steps: 5,
              afterMs: 280,
            );

            await stage.glideAndTapTextOffset(
              "p0",
              0,
              steps: 10,
            );
            await stage.hold(140);
            await stage.typeText("Structured metadata keeps every note queryable.", framesPerChar: 1);
            await stage.recordAnimation(900);

            // Act 6: Clear body and remove the 3 properties via their type menus so the
            // Properties block vanishes automatically and returns cleanly to Frame 0.
            await stage.selectAllAndDeleteForLoop(tester);
            stage.editor.execute([const ClearSelectionRequest()]);
            await tester.pump();
            for (final key in ["published", "aliases", "tags"]) {
              final typeBtn = find.byKey(Key("obsidian_prop_type_$key"));
              expect(typeBtn, findsOneWidget);
              await stage.glideAndTap(
                typeBtn,
                startFrom: key == "published" ? const Offset(416, 268) : null,
                steps: 8,
                afterMs: 320,
              );
              final removeBtn = find.byKey(Key("obsidian_delete_prop_$key"));
              expect(removeBtn, findsOneWidget);
              await stage.glideAndTap(
                removeBtn,
                steps: 7,
                afterMs: 220,
              );
            }
            expect(note.properties, isEmpty);
            expect(find.text("Properties"), findsNothing);

            // Glide cursor off-frame and restore live blinking caret on empty line 1
            await stage.glideMouseTo(
              const Offset(440, 280),
              steps: 8,
              dispatchPointer: false,
            );
            await stage.clearHoverPointer();
            stage
              ..hideCursor()
              ..placeCaret(note.document.first.id, 0);
            await tester.pump();
            expect(find.byKey(DocumentKeys.caret), findsOneWidget);
            await stage.hold(520);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 10. Wikilink, Heading & Alias Autocomplete (`[[`, `[[Note#`, `[[Note|Alias]]`)
      // ---------------------------------------------------------------------
      if (shouldRecord("10")) {
        // 408×188 @ 2.5× (1020×470) -> 900×414 (2.17:1) — exact even RGBA stride, zoomed in
        // around the 380px popover and 2-row suggestions so content fills the frame tightly.
        const stageSize = Size(408, 188);
        final note = _makeDemoNote("demo-wiki", "Daily Notes", [
          ParagraphNode(id: "p0", text: AttributedText("")),
        ]);
        final fieldGuideNote = _makeDemoNote(
          "vault-guide",
          "Field Guide",
          [
            ParagraphNode(
              id: "g-h1",
              text: AttributedText("Naming Conventions"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
            ParagraphNode(id: "g-p1", text: AttributedText("Keep note titles concise and timeless.")),
          ],
          folder: "Reference",
        );
        final atomicNotes = _makeDemoNote(
          "vault-atomic",
          "Atomic Notes",
          [
            ParagraphNode(
              id: "e-h1",
              text: AttributedText("Ideas"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
            ParagraphNode(id: "e-p1", text: AttributedText("Each note captures one durable idea.")),
            ParagraphNode(
              id: "e-h2",
              text: AttributedText("Backlinks"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
          ],
          folder: "Concepts",
        );

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/10_wikilink_autocomplete.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.5,
          outputWidth: 900,
          fps: fps,
          note: note,
          vaultNotes: [fieldGuideNote, atomicNotes],
          script: (stage) async {
            stage
              ..hideCursor()
              ..placeCaret("p0", 0);
            await tester.pump();
            expect(find.byKey(DocumentKeys.caret), findsOneWidget);
            await stage.hold(420);

            // Act 1: Type `Read [[` -> fuzzy note autocomplete opens; ArrowDown + Enter picks `Atomic Notes`.
            await stage.typeText("Read [[", framesPerChar: 2);
            expect(find.byKey(const Key("obsidian_wikilink_popover")), findsOneWidget);
            await stage.hold(540);

            await stage.pressKey(LogicalKeyboardKey.arrowDown, settleFrames: 8);
            await stage.hold(260);
            await stage.pressKey(LogicalKeyboardKey.enter, settleFrames: 4);
            expect(find.byKey(const Key("obsidian_wikilink_popover")), findsNothing);
            await stage.hold(440);

            // Act 2: Type ` and [[At` -> filters to `Atomic Notes`; `#` switches to headings (`Ideas`, `Backlinks`).
            await stage.typeText(" and [[At", framesPerChar: 2);
            expect(find.byKey(const Key("obsidian_wikilink_popover")), findsOneWidget);
            await stage.hold(260);

            await stage.typeText("omic Notes#", framesPerChar: 1);
            expect(find.byKey(const Key("obsidian_wikilink_popover")), findsOneWidget);
            expect(find.text("Ideas"), findsOneWidget);
            expect(find.text("H2"), findsWidgets);
            await stage.hold(580);

            // Click `Ideas` heading row from the popover.
            final headingItem = find.byKey(const Key("obsidian_wikilink_item_0"));
            expect(headingItem, findsOneWidget);
            await stage.glideAndTap(
              headingItem,
              startFrom: const Offset(360, 166),
              steps: 12,
              afterMs: 360,
            );
            expect(find.byKey(const Key("obsidian_wikilink_popover")), findsNothing);
            await stage.typeText(".", framesPerChar: 2);
            await stage.pressEnter(settleFrames: 4);
            await stage.hold(220);

            // Act 3: Custom display alias `[[Field Guide|the guide]]` (picker closes as soon as `|` is typed).
            await stage.typeText("See [[Field", framesPerChar: 2);
            expect(find.byKey(const Key("obsidian_wikilink_popover")), findsOneWidget);
            await stage.hold(360);

            await stage.typeText(" Guide|the guide", framesPerChar: 2);
            expect(find.byKey(const Key("obsidian_wikilink_popover")), findsNothing);
            await stage.hold(240);

            await stage.typeText("]]", framesPerChar: 2);
            await stage.typeText(" for workflows.", framesPerChar: 1);
            await stage.hold(540);

            final p0 = note.document.getNodeAt(0)! as ParagraphNode;
            final p1 = note.document.getNodeAt(1)! as ParagraphNode;
            expect(p0.text.toPlainText(), "Read Atomic Notes and Atomic Notes > Ideas.");
            expect(p1.text.toPlainText(), "See the guide for workflows.");

            // Act 4: Click inside `the guide` -> Live Preview reveals `[[Field Guide|the guide]]`.
            final aliasOffset = p1.text.toPlainText().indexOf("the guide") + 4;
            await stage.glideAndTapTextOffset(
              p1.id,
              aliasOffset,
              startFrom: const Offset(360, 158),
              steps: 12,
            );
            expect(
              (note.document.getNodeAt(1)! as ParagraphNode).text.toPlainText(),
              contains("[[Field Guide|the guide]]"),
            );
            expect(find.byKey(const Key("obsidian_wikilink_popover")), findsNothing);
            await stage.hold(760);

            // Click inside `Atomic Notes > Ideas` -> line 2 collapses, line 1 reveals `[[Atomic Notes#Ideas]]`.
            final headingLinkOffset = p0.text.toPlainText().indexOf("Ideas") + 2;
            await stage.glideAndTapTextOffset(
              p0.id,
              headingLinkOffset,
              steps: 12,
            );
            expect((note.document.getNodeAt(1)! as ParagraphNode).text.toPlainText(), "See the guide for workflows.");
            expect(
              (note.document.getNodeAt(0)! as ParagraphNode).text.toPlainText(),
              contains("[[Atomic Notes#Ideas]]"),
            );
            await stage.hold(760);

            // Click at the end of line 2 -> line 1 collapses back to clean Live Preview.
            final endLine2Offset = (note.document.getNodeAt(1)! as ParagraphNode).text.length;
            await stage.glideAndTapTextOffset(
              p1.id,
              endLine2Offset,
              steps: 12,
            );
            expect(
              (note.document.getNodeAt(0)! as ParagraphNode).text.toPlainText(),
              "Read Atomic Notes and Atomic Notes > Ideas.",
            );
            await stage.glideMouseTo(const Offset(380, 168), steps: 8, dispatchPointer: false);
            stage.hideCursor();
            await stage.hold(660);

            // Act 5: Seamless loop reset back to Frame 0.
            await stage.selectAllAndDeleteForLoop(tester);
            expect(find.byKey(DocumentKeys.caret), findsOneWidget);
            await stage.hold(420);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 11. Slash Commands (`/`) — Live Filter, Keyboard Nav & Click Execution
      // ---------------------------------------------------------------------
      if (shouldRecord("11")) {
        // 540×362 @ 2.0× (1080×724) -> 900×604 (1.49:1) — exact even RGBA stride, fits all 8
        // slash commands cleanly below both line 1 & line 2 while framing the 4-block note tightly.
        const stageSize = Size(540, 362);
        final note = _makeDemoNote("demo-slash", "Design Notes", [
          ParagraphNode(id: "p0", text: AttributedText("")),
        ]);

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/11_slash_commands.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          note: note,
          isDark: true,
          script: (stage) async {
            stage
              ..hideCursor()
              ..placeCaret("p0", 0);
            await tester.pump();
            expect(find.byKey(DocumentKeys.caret), findsOneWidget);
            await stage.hold(420);

            // Act 1: Type `/` -> full 8-item slash menu opens; type `head` -> filters to `Heading 2`; Enter executes.
            await stage.typeText("/", framesPerChar: 2);
            expect(find.byKey(const Key("obsidian_slash_popover")), findsOneWidget);
            await stage.hold(620);

            await stage.typeText("head", framesPerChar: 2);
            expect(find.byKey(const Key("obsidian_slash_item_h2")), findsOneWidget);
            await stage.hold(340);

            await stage.pressKey(LogicalKeyboardKey.enter, settleFrames: 4);
            expect(find.byKey(const Key("obsidian_slash_popover")), findsNothing);
            await stage.typeText("Design Notes", framesPerChar: 2);
            await stage.pressEnter(settleFrames: 4);
            await stage.hold(180);

            // Act 2: `/` + ArrowDown x2 -> selects `Toggle checkbox`; Enter converts line to a task item.
            await stage.typeText("/", framesPerChar: 2);
            expect(find.byKey(const Key("obsidian_slash_popover")), findsOneWidget);
            await stage.hold(260);

            await stage.pressKey(LogicalKeyboardKey.arrowDown, settleFrames: 5);
            await stage.pressKey(LogicalKeyboardKey.arrowDown, settleFrames: 6);
            await stage.hold(260);

            await stage.pressKey(LogicalKeyboardKey.enter, settleFrames: 4);
            expect(note.document.getNodeAt(1), isA<TaskNode>());
            await stage.typeText("Ship keyboard-first workflow", framesPerChar: 1);
            await stage.pressEnter(settleFrames: 3);
            await stage.pressEnter(settleFrames: 3);
            await stage.hold(160);

            // Act 3: `/call` -> filters to `Insert callout`; Enter replaces empty line in-place with Note callout.
            await stage.typeText("/call", framesPerChar: 2);
            expect(find.byKey(const Key("obsidian_slash_item_callout")), findsOneWidget);
            await stage.hold(320);

            await stage.pressKey(LogicalKeyboardKey.enter, settleFrames: 4);
            expect(note.document.getNodeAt(2), isA<ObsidianCalloutNode>());
            await stage.typeText("Insert headings, tasks, callouts, and tables inline.", framesPerChar: 1);
            await stage.pressEnter(settleFrames: 4);
            await stage.hold(160);

            // Act 4: `/tab` -> filters to `Insert table`; click menu item with pointer and fill 2x2 table.
            await stage.typeText("/tab", framesPerChar: 1);
            final tableItem = find.byKey(const Key("obsidian_slash_item_table"));
            expect(tableItem, findsOneWidget);
            await stage.hold(340);

            await stage.glideAndTap(
              tableItem,
              startFrom: const Offset(390, 224),
              steps: 12,
              afterMs: 240,
            );
            expect(note.document.getNodeAt(3), isA<ObsidianTableNode>());

            await stage.typeText("Command", framesPerChar: 1);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 3);
            await stage.typeText("Block", framesPerChar: 1);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 3);
            await stage.typeText("/callout", framesPerChar: 1);
            await stage.pressKey(LogicalKeyboardKey.tab, settleFrames: 3);
            await stage.typeText("Note callout", framesPerChar: 1);
            stage.hideCursor();
            await stage.hold(860);

            // Act 5: Seamless loop reset back to Frame 0.
            await stage.selectAllAndDeleteForLoop(tester);
            expect(find.byKey(DocumentKeys.caret), findsOneWidget);
            await stage.hold(420);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 12. Interactive Image Resize, Keyboard Workflow & Lightbox (`S15`)
      // ---------------------------------------------------------------------
      if (shouldRecord("12")) {
        // 450×300 @ 2.0× = 900×600 (3:2): tight framing around the embedded 360×225 image,
        // live raw-Markdown bar, corner drag handle, and responsive full-canvas Lightbox.
        const stageSize = Size(450, 300);
        final note = _makeDemoNote(
          "demo-image-resize-lightbox",
          "Visual Notes",
          [
            ParagraphNode(id: "p1", text: AttributedText()),
          ],
        );

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/12_image_resize_and_lightbox.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          isDark: true,
          note: note,
          script: (stage) async {
            stage.placeCaret("p1", 0);
            await stage.hold(420);

            // Act 1: Real blank-note creation via `![[` embed autocomplete -> Enter renders live image.
            await stage.typeText("![[", framesPerChar: 3);
            expect(find.byKey(const Key("obsidian_wikilink_popover")), findsOneWidget);
            await stage.hold(420);

            await stage.typeText("know", framesPerChar: 2);
            await stage.hold(280);

            await stage.pressKey(LogicalKeyboardKey.enter, settleFrames: 5);
            expect(note.document.getNodeAt(0), isA<ObsidianImageNode>());
            expect(find.byKey(const Key("obsidian_image_p1")), findsOneWidget);
            await stage.hold(520);

            // Act 2: Click image to select (2px purple frame, WxH badge, floating actions & handle)
            // then drag bottom-right corner handle smoothly to resize proportionally.
            await stage.glideAndTap(
              find.byKey(const Key("obsidian_image_p1")),
              startFrom: const Offset(418, 250),
              steps: 14,
              afterMs: 420,
            );
            final handleFinder = find.byKey(const Key("obsidian_image_resize_handle_p1"));
            expect(handleFinder, findsOneWidget);

            final handleCenter = tester.getCenter(handleFinder);
            await stage.glideAndDragOffset(
              start: handleCenter,
              end: handleCenter + const Offset(-110, -68),
              approachSteps: 12,
              dragSteps: 18,
              midDragHoldMs: 320,
              afterDropMs: 360,
            );
            final afterDrag = note.document.getNodeAt(0)! as ObsidianImageNode;
            expect(afterDrag.width, lessThan(290));

            // Act 3: Click `</>` to reveal live `![[knowledge-graph.png|width]]` raw Markdown bar,
            // then use v1.13 keyboard resize (`+`, `+`, `0`) to watch both image & `|width` update in sync.
            final codeBtn = find.byKey(const Key("obsidian_image_code_btn_p1"));
            expect(codeBtn, findsOneWidget);
            await stage.glideAndTap(
              codeBtn,
              steps: 12,
              afterMs: 520,
            );
            expect(find.byKey(const Key("obsidian_image_raw_input_p1")), findsOneWidget);

            stage.hideCursor();
            await stage.pressKey(LogicalKeyboardKey.equal, settleFrames: 10);
            await stage.pressKey(LogicalKeyboardKey.equal, settleFrames: 10);
            await stage.hold(360);
            await stage.pressKey(LogicalKeyboardKey.digit0, settleFrames: 10);
            await stage.hold(460);

            // Close raw Markdown bar with Enter so full image frame shines cleanly.
            await stage.pressKey(LogicalKeyboardKey.enter, settleFrames: 6);
            await stage.hold(240);

            // Act 4: Click Lightbox fullscreen button -> zoom in (`120%` -> `140%`) -> reset (`100%`) -> close.
            final lightboxBtn = find.byKey(const Key("obsidian_image_lightbox_btn_p1"));
            expect(lightboxBtn, findsOneWidget);
            await stage.glideAndTap(
              lightboxBtn,
              startFrom: const Offset(415, 220),
              steps: 12,
              afterMs: 520,
            );
            expect(find.byKey(const Key("obsidian_image_lightbox")), findsOneWidget);

            final zoomInBtn = find.byKey(const Key("obsidian_lightbox_zoom_in"));
            await stage.glideAndTap(zoomInBtn, steps: 10, afterMs: 280);
            await stage.glideAndTap(zoomInBtn, steps: 4, afterMs: 520);

            final zoomResetBtn = find.byKey(const Key("obsidian_lightbox_zoom_reset"));
            await stage.glideAndTap(zoomResetBtn, steps: 8, afterMs: 360);

            final closeBtn = find.byKey(const Key("obsidian_lightbox_close"));
            await stage.glideAndTap(closeBtn, steps: 8, afterMs: 260);
            expect(find.byKey(const Key("obsidian_image_lightbox")), findsNothing);

            stage.hideCursor();
            await stage.hold(520);

            // Act 5: Seamless loop reset back to Frame 0.
            await stage.selectAllAndDeleteForLoop(tester);
            expect(find.byKey(DocumentKeys.caret), findsOneWidget);
            await stage.hold(420);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 13. Live Note/Heading/Block Transclusion & Cmd+Hover Page Preview (`S16`)
      // ---------------------------------------------------------------------
      if (shouldRecord("13")) {
        // 450×296 @ 2.0× = 900×592 (1.52:1): tight dark-mode framing around the wikilink line,
        // live transclusion card (heading & block), inline syntax editor, and full unclipped Page Preview card.
        const stageSize = Size(450, 296);
        final designSystemNote = _makeDemoNote(
          "demo-src-design-system",
          "Design System",
          [
            ParagraphNode(
              id: "ds-h1",
              text: AttributedText("Typography"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
            ParagraphNode(
              id: "ds-p1",
              text: AttributedText(
                "Clean sans-serif headings with balanced rhythm.",
                AttributedSpans(
                  attributions: const [
                    SpanMarker(attribution: boldAttribution, offset: 6, markerType: SpanMarkerType.start),
                    SpanMarker(attribution: boldAttribution, offset: 15, markerType: SpanMarkerType.end),
                  ],
                ),
              ),
            ),
            TaskNode(
              id: "ds-t1",
              isComplete: true,
              text: AttributedText("Maintain 4.5:1 contrast across dark surfaces"),
            ),
            ParagraphNode(
              id: "ds-h2",
              text: AttributedText("Spacing"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
            ParagraphNode(
              id: "ds-grid8",
              text: AttributedText("Use an 8px baseline grid for cards and panels. ^grid8"),
            ),
          ],
          folder: "Guides",
          properties: const [
            ObsidianProperty(
              key: "tags",
              type: ObsidianPropertyType.tags,
              listValues: ["design", "tokens"],
            ),
          ],
        );
        final checklistNote = _makeDemoNote(
          "demo-src-release-checklist",
          "Release Checklist",
          [
            ParagraphNode(
              id: "rc-h1",
              text: AttributedText("Pre-flight"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
            TaskNode(
              id: "rc-t1",
              isComplete: true,
              text: AttributedText("Verify dark theme token contrast"),
            ),
          ],
          folder: "Engineering",
        );
        final note = _makeDemoNote(
          "demo-transclusion-preview",
          "Working Brief",
          [
            ParagraphNode(id: "p1", text: AttributedText()),
          ],
        );

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/13_live_transclusion_and_page_preview.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          isDark: true,
          note: note,
          vaultNotes: [note, designSystemNote, checklistNote],
          script: (stage) async {
            stage.placeCaret("p1", 0);
            await stage.hold(420);

            // Act 1: Type a wikilink line, then author a live heading transclusion via `![[Design System#` picker.
            await stage.typeText("Review [[Design System]] before shipping:", framesPerChar: 1);
            await stage.pressKey(LogicalKeyboardKey.enter, settleFrames: 3);

            await stage.typeText("![[Design System#", framesPerChar: 2);
            expect(find.byKey(const Key("obsidian_wikilink_popover")), findsOneWidget);
            await stage.hold(480);

            await stage.pressKey(LogicalKeyboardKey.enter, settleFrames: 6);
            expect(note.document.getNodeAt(1), isA<ObsidianTransclusionNode>());
            final transNode = note.document.getNodeAt(1)! as ObsidianTransclusionNode;
            expect(find.byKey(Key("obsidian_transclusion_${transNode.id}")), findsOneWidget);
            await stage.hold(680);

            // Act 2: Click `</>` to reveal raw syntax bar and switch `#Typography` -> `#^grid8` block transclusion.
            final codeBtn = find.byKey(Key("obsidian_transclusion_code_btn_${transNode.id}"));
            expect(codeBtn, findsOneWidget);
            await stage.glideAndTap(
              codeBtn,
              startFrom: const Offset(410, 230),
              steps: 12,
              afterMs: 420,
            );
            final rawInput = find.byKey(Key("obsidian_transclusion_raw_input_${transNode.id}"));
            expect(rawInput, findsOneWidget);

            await stage.glideAndTap(rawInput, steps: 8, afterMs: 140);
            await stage.typeIntoTextField(
              "^grid8]]",
              initialValue: "![[Design System#",
              framesPerChar: 2,
            );
            await stage.hold(320);
            await stage.submitTextField(settleFrames: 8);
            final updatedTrans = note.document.getNodeAt(1)! as ObsidianTransclusionNode;
            expect(updatedTrans.blockId, "grid8");
            await stage.hold(680);

            // Act 3: Cmd + Hover over `[[Design System]]` to open anchored Page Preview card.
            final linkTarget = stage.globalOffsetForTextPosition("p1", 12)!;
            await stage.glideMouseTo(
              linkTarget,
              startFrom: const Offset(360, 145),
              steps: 14,
              dispatchPointer: true,
            );
            await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
            stage.cursorNotifier.value = _DemoCursorState(
              position: linkTarget,
              visible: true,
              badgeLabel: "Cmd + Hover",
            );
            await tester.pump(const Duration(milliseconds: 42));
            await stage.captureFrame();
            expect(find.byKey(const Key("obsidian_page_preview_card")), findsOneWidget);
            await stage.hold(1150);

            // Release Cmd and glide off link -> Page Preview dismisses cleanly.
            await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
            await stage.glideMouseTo(
              const Offset(418, 22),
              steps: 12,
              dispatchPointer: true,
            );
            expect(find.byKey(const Key("obsidian_page_preview_card")), findsNothing);
            stage.hideCursor();
            await stage.clearHoverPointer();
            await stage.hold(420);

            // Act 4: Seamless loop reset back to Frame 0.
            await stage.selectAllAndDeleteForLoop(tester);
            expect(find.byKey(DocumentKeys.caret), findsOneWidget);
            await stage.hold(420);
          },
        );
      }

      // =======================================================================
      // CLIP 14 — In-Note Find & Replace (`⌘F` / `⌘⌥F`, Match Case, Replace All)
      // =======================================================================
      if (shouldRecord("14")) {
        const stageSize = Size(576, 250);
        List<DocumentNode> buildOriginalNodes() => [
              ParagraphNode(
                id: "p1",
                text: AttributedText("Drafting Guide"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ParagraphNode(
                id: "p2",
                text: AttributedText(
                  "Publish the draft spec and share the draft notes with reviewers.",
                  AttributedSpans(
                    attributions: const [
                      SpanMarker(attribution: boldAttribution, offset: 12, markerType: SpanMarkerType.start),
                      SpanMarker(attribution: boldAttribution, offset: 16, markerType: SpanMarkerType.end),
                    ],
                  ),
                ),
              ),
              TaskNode(
                id: "t1",
                isComplete: false,
                text: AttributedText("Archive the previous draft once approved"),
              ),
              TaskNode(
                id: "t2",
                isComplete: true,
                text: AttributedText("Share final checklist with the core team"),
              ),
            ];

        final note = _makeDemoNote(
          "demo-14",
          "Launch Plan",
          buildOriginalNodes(),
        );

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/14_find_and_replace.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          isDark: true,
          showInlineTitle: true,
          note: note,
          script: (stage) async {
            // Hold clean starting frame with no selection or caret.
            stage.editor.execute([const ClearSelectionRequest()]);
            await tester.pump();
            await stage.hold(420);

            // Act 1: Trigger `Cmd + F` to open the docked Find bar and type `draft`.
            stage.controller.focusEditor();
            await tester.pump();
            stage.cursorNotifier.value = const _DemoCursorState(
              position: Offset(470, 34),
              visible: true,
              badgeLabel: "Cmd + F",
            );
            await stage.hold(340);

            stage.hideCursor();
            await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
            await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
            await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
            await tester.pumpAndSettle();
            expect(find.byKey(const Key("obsidian_find_bar")), findsOneWidget);
            await stage.captureFrame(repeat: 4);

            await stage.typeIntoTextField("draft", framesPerChar: 2);
            expect(find.text("1 / 4"), findsOneWidget);
            await stage.hold(620);

            // Act 2: Toggle Match Case (`Aa`) ON to exclude `Draft` in `Drafting Guide` (`1 / 3`).
            await stage.glideAndTap(
              find.byKey(const Key("obsidian_find_case_btn")),
              startFrom: const Offset(545, 118),
              steps: 12,
              afterMs: 680,
            );
            expect(find.text("1 / 3"), findsOneWidget);

            // Act 3: Step through lowercase matches (`2 / 3` -> `3 / 3` -> `1 / 3`, landing on bold `draft`).
            await stage.glideAndTap(
              find.byKey(const Key("obsidian_find_next_btn")),
              steps: 8,
              afterMs: 500,
            );
            expect(find.text("2 / 3"), findsOneWidget);

            await stage.glideAndTap(
              find.byKey(const Key("obsidian_find_next_btn")),
              steps: 1,
              afterMs: 500,
            );
            expect(find.text("3 / 3"), findsOneWidget);

            await stage.glideAndTap(
              find.byKey(const Key("obsidian_find_next_btn")),
              steps: 1,
              afterMs: 500,
            );
            expect(find.text("1 / 3"), findsOneWidget);

            // Act 4: Open Replace row, type `release`, Replace bold `draft` -> bold `release`, then Replace all.
            await stage.glideAndTap(
              find.byKey(const Key("obsidian_find_replace_toggle")),
              steps: 8,
              afterMs: 280,
            );
            expect(find.byKey(const Key("obsidian_replace_input")), findsOneWidget);

            await stage.typeIntoTextField("release", framesPerChar: 2);
            await stage.hold(360);

            await stage.glideAndTap(
              find.byKey(const Key("obsidian_replace_one_btn")),
              startFrom: const Offset(430, 132),
              steps: 10,
              afterMs: 680,
            );
            expect(find.text("1 / 2"), findsOneWidget);

            await stage.glideAndTap(
              find.byKey(const Key("obsidian_replace_all_btn")),
              steps: 8,
              afterMs: 680,
            );
            expect(find.text("0 / 0"), findsOneWidget);

            // Act 5: Close Find bar cleanly via `×` and admire the updated note (`Drafting Guide` preserved!).
            await stage.glideAndTap(
              find.byKey(const Key("obsidian_find_close_btn")),
              steps: 10,
              afterMs: 120,
            );
            expect(find.byKey(const Key("obsidian_find_bar")), findsNothing);
            await stage.glideMouseTo(const Offset(566, 132), steps: 8);
            stage.hideCursor();
            stage.editor.execute([const ClearSelectionRequest()]);
            await tester.pump();
            await stage.hold(980);

            // Act 6: Seamless loop reset back to Frame 0.
            final originals = buildOriginalNodes();
            for (var i = 0; i < originals.length; i++) {
              final existing = note.document.getNodeAt(i)!;
              stage.editor.execute([
                ReplaceNodeRequest(existingNodeId: existing.id, newNode: originals[i]),
              ]);
            }
            stage.editor.execute([const ClearSelectionRequest()]);
            await tester.pump();
            await stage.hold(500);
          },
        );
      }

      // =========================================================================
      // CLIP 15: Live Preview, Reading View & Source Mode
      // =========================================================================
      if (shouldRecord("15")) {
        const bodyText = "Review Design System for bold and highlighted tokens.";
        const commentText = "%%Draft note: confirm contrast before sharing%%";

        final linkedNote = _makeDemoNote(
          "demo-15-linked",
          "Design System",
          [
            ParagraphNode(
              id: "l1",
              text: AttributedText("Shared spacing, contrast, and typography guidelines."),
            ),
          ],
          folder: "Guides",
        );

        final note = _makeDemoNote(
          "demo-15-modes",
          "Release Brief",
          [
            ParagraphNode(
              id: "h1",
              text: AttributedText("Overview"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
            ParagraphNode(
              id: "p1",
              text: AttributedText(
                bodyText,
                AttributedSpans(
                  attributions: const [
                    SpanMarker(
                      attribution: ObsidianWikiLinkAttribution(targetNoteTitle: "Design System"),
                      offset: 7,
                      markerType: SpanMarkerType.start,
                    ),
                    SpanMarker(
                      attribution: ObsidianWikiLinkAttribution(targetNoteTitle: "Design System"),
                      offset: 19,
                      markerType: SpanMarkerType.end,
                    ),
                    SpanMarker(attribution: boldAttribution, offset: 25, markerType: SpanMarkerType.start),
                    SpanMarker(attribution: boldAttribution, offset: 28, markerType: SpanMarkerType.end),
                    SpanMarker(
                      attribution: ObsidianHighlightAttribution(ObsidianHighlightColor.defaultYellow),
                      offset: 34,
                      markerType: SpanMarkerType.start,
                    ),
                    SpanMarker(
                      attribution: ObsidianHighlightAttribution(ObsidianHighlightColor.defaultYellow),
                      offset: 44,
                      markerType: SpanMarkerType.end,
                    ),
                  ],
                ),
              ),
            ),
            ParagraphNode(
              id: "c1",
              text: AttributedText(
                commentText,
                AttributedSpans(
                  attributions: const [
                    SpanMarker(
                      attribution: obsidianCommentAttribution,
                      offset: 0,
                      markerType: SpanMarkerType.start,
                    ),
                    SpanMarker(
                      attribution: obsidianCommentAttribution,
                      offset: commentText.length - 1,
                      markerType: SpanMarkerType.end,
                    ),
                  ],
                ),
              ),
            ),
            TaskNode(
              id: "t1",
              isComplete: false,
              text: AttributedText("Publish final changelog"),
            ),
          ],
          folder: "Guides",
          properties: const [
            ObsidianProperty(
              key: "tags",
              type: ObsidianPropertyType.tags,
              listValues: ["release", "notes"],
            ),
          ],
        );

        await _recordEditorStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/15_live_reading_and_source_modes.mp4",
          logicalSize: const Size(540, 408),
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          isDark: true,
          showViewHeader: true,
          showInlineTitle: true,
          showProperties: true,
          note: note,
          vaultNotes: [note, linkedNote],
          script: (stage) async {
            // Frame 0: Clean Live Preview (no selection, no cursor).
            stage.editor.execute([const ClearSelectionRequest()]);
            stage.hideCursor();
            await tester.pump();
            await stage.hold(440);

            // Act 1: Live Preview — click inside `bold` to reveal raw `**bold**` delimiters inline.
            final boldPos = stage.globalOffsetForTextPosition("p1", 27)!;
            await stage.glideAndTapOffset(
              boldPos,
              startFrom: const Offset(310, 340),
              steps: 10,
              afterMs: 640,
            );

            // Act 2: Click View Header `📖` -> switch to Reading View (`✎` icon, `%%comment%%` vanishes!).
            await stage.glideAndTap(
              find.byKey(const Key("obsidian_mode_toggle_demo-pane")),
              steps: 11,
              afterMs: 520,
            );
            expect(find.byIcon(Icons.edit_outlined), findsOneWidget);

            // Act 3: Check off the interactive task directly inside Reading View (`[ ]` -> `[✓]`).
            await stage.glideAndTap(
              find.byKey(const Key("obsidian_checkbox_t1")),
              steps: 11,
              afterMs: 680,
            );
            expect((note.document.getNodeById("t1")! as TaskNode).isComplete, isTrue);

            // Act 4: Open `⋮` More Options -> `Source mode` to show raw YAML frontmatter & syntax-highlighted Markdown.
            await stage.glideAndTap(
              find.byKey(const Key("obsidian_more_options_demo-pane")),
              steps: 11,
              afterMs: 320,
            );
            await stage.glideAndTap(
              find.byKey(const Key("obsidian_more_item_toggle_source")),
              steps: 8,
              afterMs: 220,
            );
            expect(find.byKey(const Key("obsidian_source_markdown_demo-pane")), findsOneWidget);

            // Park and hide cursor so the viewer can cleanly admire Source Mode (YAML, ##, **, ==, %%, - [x]).
            await stage.glideMouseTo(const Offset(500, 120), steps: 6);
            stage.hideCursor();
            await stage.hold(1280);

            // Act 5: Open `⋮` More Options -> `Live Preview` to return to Live Preview.
            await stage.glideAndTap(
              find.byKey(const Key("obsidian_more_options_demo-pane")),
              startFrom: const Offset(480, 120),
              steps: 8,
              afterMs: 300,
            );
            await stage.glideAndTap(
              find.byKey(const Key("obsidian_more_item_toggle_source")),
              steps: 8,
              afterMs: 380,
            );
            expect(find.byKey(const Key("obsidian_source_markdown_demo-pane")), findsNothing);

            // Act 6: Uncheck task back to `[ ]` and clear selection for a 100% seamless loop into Frame 0.
            await stage.glideAndTap(
              find.byKey(const Key("obsidian_checkbox_t1")),
              steps: 11,
              afterMs: 120,
            );
            expect((note.document.getNodeById("t1")! as TaskNode).isComplete, isFalse);
            await stage.glideMouseTo(const Offset(340, 340), steps: 6);
            stage.hideCursor();
            stage.editor.execute([const ClearSelectionRequest()]);
            await tester.pump();
            await stage.hold(440);
          },
        );
      }

      // =========================================================================
      // CLIP 16: Stacked Tabs & Command Palette (`⌘P`)
      // =========================================================================
      if (shouldRecord("16")) {
        final notes = [
          _makeDemoNote(
            "demo-16-principles",
            "Design Principles",
            [
              ParagraphNode(
                id: "p1-h",
                text: AttributedText("Clarity First"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ParagraphNode(
                id: "p1-b",
                text: AttributedText("Keep every workspace calm, keyboard-first, and distraction-free."),
              ),
              ListItemNode.unordered(
                id: "p1-l1",
                text: AttributedText("Favor direct manipulation over nested dialogs"),
              ),
              ListItemNode.unordered(
                id: "p1-l2",
                text: AttributedText("Surface keyboard shortcuts beside every command"),
              ),
            ],
            folder: "Notes",
          ),
          _makeDemoNote(
            "demo-16-roadmap",
            "Sprint Roadmap",
            [
              ParagraphNode(
                id: "p2-h",
                text: AttributedText("Upcoming Milestones"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              TaskNode(
                id: "p2-t1",
                isComplete: true,
                text: AttributedText("Ship vertical stacked tab spines"),
              ),
              TaskNode(
                id: "p2-t2",
                isComplete: false,
                text: AttributedText("Audit keyboard command palette shortcuts"),
              ),
              TaskNode(
                id: "p2-t3",
                isComplete: false,
                text: AttributedText("Finalize dark-mode contrast tokens"),
              ),
            ],
            folder: "Projects",
          ),
          _makeDemoNote(
            "demo-16-reading",
            "Reading List",
            [
              ParagraphNode(
                id: "p3-h",
                text: AttributedText("Evergreen Essays"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ParagraphNode(
                id: "p3-q",
                text: AttributedText("Good tools recede into the background until you reach for them."),
                metadata: const {NodeMetadata.blockType: blockquoteAttribution},
              ),
              ParagraphNode(
                id: "p3-b",
                text: AttributedText("Review linked notes side by side using sliding stacked panes."),
              ),
            ],
            folder: "Library",
          ),
        ];

        await _recordWorkspaceStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/16_stacked_tabs_and_command_palette.mp4",
          logicalSize: const Size(720, 356),
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          isDark: true,
          notes: notes,
          openNoteIds: const [
            "demo-16-principles",
            "demo-16-roadmap",
            "demo-16-reading",
          ],
          script: (stage) async {
            // Frame 0: Clean dark macOS workspace with 3 horizontal tabs.
            stage.hideCursor();
            await tester.pump();
            await stage.hold(460);

            // Act 1: Trigger `Cmd + P` to open Command Palette, fuzzy-filter `stack`, press Enter.
            stage.cursorNotifier.value = const _DemoCursorState(
              position: Offset(360, 200),
              visible: true,
              badgeLabel: "Cmd + P",
            );
            await stage.hold(340);

            stage.hideCursor();
            await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
            await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
            await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
            await tester.pumpAndSettle();
            expect(find.byKey(const ValueKey("obsidian-command-palette-modal")), findsOneWidget);
            await stage.hold(460);

            await stage.typeIntoTextField("stack", framesPerChar: 3);
            expect(find.byKey(const ValueKey("obsidian-command-item-toggle-stacked-tabs")), findsOneWidget);
            await stage.hold(540);

            await tester.sendKeyEvent(LogicalKeyboardKey.enter);
            await tester.pumpAndSettle();
            expect(find.byKey(const ValueKey("obsidian-command-palette-modal")), findsNothing);
            expect(find.byKey(const ValueKey("obsidian-stacked-tabs-view")), findsOneWidget);
            await stage.hold(620);

            // Act 2: Click vertical spines to slide through stacked notes (`Sprint Roadmap` -> `Reading List` -> `Design Principles`).
            final stackedView = find.byKey(const ValueKey("obsidian-stacked-tabs-view"));
            await stage.glideAndTap(
              find.descendant(of: stackedView, matching: find.text("Sprint Roadmap")).first,
              startFrom: const Offset(430, 230),
              steps: 12,
              afterMs: 740,
            );
            expect(find.text("Upcoming Milestones", findRichText: true), findsOneWidget);

            await stage.glideAndTap(
              find.descendant(of: stackedView, matching: find.text("Reading List")).first,
              steps: 10,
              afterMs: 740,
            );
            expect(find.text("Evergreen Essays", findRichText: true), findsOneWidget);

            await stage.glideAndTap(
              find.descendant(of: stackedView, matching: find.text("Design Principles")).first,
              steps: 14,
              afterMs: 420,
            );
            expect(find.text("Clarity First", findRichText: true), findsOneWidget);

            // Act 3: Click `⌄` tab dropdown -> `Unstack tabs` to return seamlessly to horizontal tabs (Frame 0).
            await stage.glideAndTap(
              find.byKey(const ValueKey("obsidian-tab-menu-pane-primary")),
              steps: 14,
              afterMs: 320,
            );
            await stage.glideAndTap(
              find.byKey(const ValueKey("obsidian-tab-menu-stack")),
              steps: 8,
              afterMs: 140,
            );
            expect(find.byKey(const ValueKey("obsidian-stacked-tabs-view")), findsNothing);

            await stage.glideMouseTo(const Offset(520, 220), steps: 6);
            stage.hideCursor();
            await tester.pumpAndSettle();
            await stage.hold(460);
          },
        );
      }
    },
  );
}

// =============================================================================
// Recording Harness (`flutter test` -> raw RGBA pipe -> `ffmpeg`)
// =============================================================================

ObsidianNote _makeDemoNote(
  String id,
  String title,
  List<DocumentNode> nodes, {
  String folder = "",
  List<ObsidianProperty> properties = const [],
}) {
  return ObsidianNote(
    id: id,
    title: title,
    folder: folder,
    properties: properties,
    document: MutableDocument(nodes: nodes),
  );
}

Future<void> _recordWorkspaceStageDemo({
  required WidgetTester tester,
  required String outputPath,
  required Size logicalSize,
  required double pixelRatio,
  required int fps,
  required List<ObsidianNote> notes,
  required List<String> openNoteIds,
  required Future<void> Function(_DemoStageDriver stage) script,
  int? outputWidth,
  bool isDark = true,
  bool showLeftSidebar = false,
  bool showRightSidebar = false,
  bool showRibbon = false,
  bool showWindowTrafficLights = true,
}) async {
  await tester.binding.setSurfaceSize(logicalSize);

  final theme = isDark ? ObsidianThemeData.dark : ObsidianThemeData.light;
  final controller = ObsidianEditorPaneController();
  final boundaryKey = GlobalKey();
  final cursorNotifier = ValueNotifier<_DemoCursorState>(const _DemoCursorState());

  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        scrollBehavior: const MaterialScrollBehavior().copyWith(scrollbars: false),
        theme: ThemeData(
          brightness: theme.brightness,
          scaffoldBackgroundColor: theme.editorCanvas,
          colorScheme: ColorScheme.fromSeed(
            brightness: theme.brightness,
            seedColor: theme.accent,
          ),
          fontFamily: ObsidianThemeData.bodyFontFamily,
          fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
          useMaterial3: true,
        ),
        builder: (context, child) {
          return Stack(
            children: [
              ?child,
              Positioned.fill(
                child: IgnorePointer(
                  child: ValueListenableBuilder<_DemoCursorState>(
                    valueListenable: cursorNotifier,
                    builder: (_, state, _) => CustomPaint(
                      painter: _MacCursorPainter(state: state, accentColor: theme.accent),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        home: ObsidianWorkspaceScreen(
          initialDarkTheme: isDark,
          initialNotes: notes,
          initialSelectedNoteId: openNoteIds.first,
          initialOpenNoteIds: openNoteIds,
          initialShowLeftSidebar: showLeftSidebar,
          initialShowRightSidebar: showRightSidebar,
          initialShowRibbon: showRibbon,
          showWindowTrafficLights: showWindowTrafficLights,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  final captureWidth = ((logicalSize.width * pixelRatio).round() ~/ 2) * 2;
  final captureHeight = ((logicalSize.height * pixelRatio).round() ~/ 2) * 2;
  final filters = <String>[];
  if (outputWidth != null) {
    final evenW = (outputWidth ~/ 2) * 2;
    filters.add("scale=$evenW:-2:flags=lanczos");
  }
  final videoFilter = filters.isEmpty ? null : filters.join(",");

  final recorder = await tester.runAsync(
    () => _FfmpegRawRecorder.start(
      outputPath: outputPath,
      width: captureWidth,
      height: captureHeight,
      fps: fps,
      videoFilter: videoFilter,
    ),
  );
  if (recorder == null) {
    throw StateError("Failed to start ffmpeg recorder for $outputPath");
  }

  final driver = _DemoStageDriver(
    tester: tester,
    boundaryKey: boundaryKey,
    recorder: recorder,
    pixelRatio: pixelRatio,
    fps: fps,
    controller: controller,
    cursorNotifier: cursorNotifier,
  );

  try {
    await script(driver);
  } finally {
    await driver.dispose();
    cursorNotifier.dispose();
    await tester.runAsync(recorder.finish);
  }
}

Future<void> _recordEditorStageDemo({
  required WidgetTester tester,
  required String outputPath,
  required Size logicalSize,
  required double pixelRatio,
  required int fps,
  required ObsidianNote note,
  required Future<void> Function(_DemoStageDriver stage) script,
  Rect? cropRect,
  int? outputWidth,
  bool isDark = true,
  bool showViewHeader = false,
  bool showInlineTitle = false,
  bool showProperties = false,
  bool initialFindBarVisible = false,
  ObsidianViewMode initialViewMode = ObsidianViewMode.livePreview,
  List<ObsidianNote>? vaultNotes,
}) async {
  await tester.binding.setSurfaceSize(logicalSize);

  final theme = isDark ? ObsidianThemeData.dark : ObsidianThemeData.light;
  final controller = ObsidianEditorPaneController();
  final boundaryKey = GlobalKey();
  final cursorNotifier = ValueNotifier<_DemoCursorState>(const _DemoCursorState());
  final allNotes = vaultNotes ?? [note, ...createInitialObsidianVault()];
  var viewMode = initialViewMode;

  late StateSetter hostSetState;

  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        scrollBehavior: const MaterialScrollBehavior().copyWith(scrollbars: false),
        theme: ThemeData(
          brightness: theme.brightness,
          scaffoldBackgroundColor: theme.editorCanvas,
          colorScheme: ColorScheme.fromSeed(
            brightness: theme.brightness,
            seedColor: theme.accent,
          ),
          fontFamily: ObsidianThemeData.bodyFontFamily,
          fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
          useMaterial3: true,
        ),
        builder: (context, child) {
          return Stack(
            children: [
              ?child,
              Positioned.fill(
                child: IgnorePointer(
                  child: ValueListenableBuilder<_DemoCursorState>(
                    valueListenable: cursorNotifier,
                    builder: (_, state, _) => CustomPaint(
                      painter: _MacCursorPainter(state: state, accentColor: theme.accent),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        home: ObsidianTheme(
          data: theme,
          child: StatefulBuilder(
            builder: (context, setState) {
              hostSetState = setState;
              return Scaffold(
                backgroundColor: theme.editorCanvas,
                body: ObsidianEditorPane(
                  paneId: "demo-pane",
                  tab: ObsidianEditorTab(
                    id: "demo-tab",
                    noteId: note.id,
                    viewMode: viewMode,
                  ),
                  note: note,
                  allNotes: allNotes,
                  theme: theme,
                  controller: controller,
                  readableLineLength: false,
                  showViewHeader: showViewHeader,
                  showInlineTitle: showInlineTitle,
                  showProperties: showProperties,
                  initialFindBarVisible: initialFindBarVisible,
                  onNoteChanged: () {},
                  onRenameNote: (next) => hostSetState(() => note.title = next),
                  onOpenNoteByTitle: (_, {openInNewTab = false}) {},
                  onToggleViewMode: () {
                    hostSetState(() {
                      viewMode = viewMode.isReading ? ObsidianViewMode.livePreview : ObsidianViewMode.reading;
                    });
                  },
                  onSetViewMode: (next) => hostSetState(() => viewMode = next),
                  onNavigateBack: (_) {},
                  onNavigateForward: (_) {},
                  onSplitRight: () {},
                  onTogglePinTab: () {},
                  onToggleBookmark: () {},
                  onDeleteNote: () {},
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  controller.focusEditor();
  await tester.pump(const Duration(milliseconds: 80));

  final captureWidth = ((logicalSize.width * pixelRatio).round() ~/ 2) * 2;
  final captureHeight = ((logicalSize.height * pixelRatio).round() ~/ 2) * 2;
  final filters = <String>[];
  if (cropRect != null) {
    final cw = ((cropRect.width * pixelRatio).round() ~/ 2) * 2;
    final ch = ((cropRect.height * pixelRatio).round() ~/ 2) * 2;
    final cx = (cropRect.left * pixelRatio).round();
    final cy = (cropRect.top * pixelRatio).round();
    filters.add("crop=$cw:$ch:$cx:$cy");
  }
  if (outputWidth != null) {
    final evenW = (outputWidth ~/ 2) * 2;
    filters.add("scale=$evenW:-2:flags=lanczos");
  }
  final videoFilter = filters.isEmpty ? null : filters.join(",");

  final recorder = await tester.runAsync(
    () => _FfmpegRawRecorder.start(
      outputPath: outputPath,
      width: captureWidth,
      height: captureHeight,
      fps: fps,
      videoFilter: videoFilter,
    ),
  );
  if (recorder == null) {
    throw StateError("Failed to start ffmpeg recorder for $outputPath");
  }

  final driver = _DemoStageDriver(
    tester: tester,
    boundaryKey: boundaryKey,
    recorder: recorder,
    pixelRatio: pixelRatio,
    fps: fps,
    controller: controller,
    cursorNotifier: cursorNotifier,
  );

  try {
    await script(driver);
  } finally {
    await driver.dispose();
    cursorNotifier.dispose();
    await tester.runAsync(recorder.finish);
  }
}

class _FfmpegRawRecorder {
  static Future<_FfmpegRawRecorder> start({
    required String outputPath,
    required int width,
    required int height,
    required int fps,
    String? videoFilter,
  }) async {
    assert(width.isEven && height.isEven, "Raw input dimensions must be even for yuv420p.");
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
    unawaited(process.stdout.drain<void>());
    final stderrFuture = process.stderr.transform(const SystemEncoding().decoder).join();
    return _FfmpegRawRecorder._(process, stderrFuture);
  }

  _FfmpegRawRecorder._(this._process, this._stderrFuture);

  final Process _process;
  final Future<String> _stderrFuture;

  Future<void> writeFrame(Uint8List rgbaBytes, {int repeat = 1}) async {
    for (var i = 0; i < repeat; i++) {
      _process.stdin.add(rgbaBytes);
    }
    await _process.stdin.flush();
  }

  Future<void> finish() async {
    await _process.stdin.close();
    final exitCode = await _process.exitCode;
    final stderrText = await _stderrFuture;
    if (exitCode != 0) {
      throw StateError("ffmpeg exited with code $exitCode: $stderrText");
    }
  }
}

@immutable
class _DemoCursorState {
  const _DemoCursorState({
    this.position = Offset.zero,
    this.visible = false,
    this.clickPulse = 0.0,
    this.isSecondaryClick = false,
    this.badgeLabel,
  });

  final Offset position;
  final bool visible;
  final double clickPulse;
  final bool isSecondaryClick;
  final String? badgeLabel;
}

class _MacCursorPainter extends CustomPainter {
  static const _secondaryClickColor = Color(0xFFE9973F);

  const _MacCursorPainter({
    required this.state,
    required this.accentColor,
  });

  final _DemoCursorState state;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (!state.visible) {
      return;
    }

    canvas
      ..save()
      ..translate(state.position.dx, state.position.dy);

    if (state.clickPulse > 0) {
      final radius = 8 + state.clickPulse * 14;
      final alpha = (1.0 - state.clickPulse).clamp(0.0, 1.0) * 0.65;
      if (state.isSecondaryClick) {
        // Distinct amber double-ring ripple for right-click
        canvas
          ..drawCircle(
            Offset.zero,
            radius,
            Paint()
              ..color = _secondaryClickColor.withValues(alpha: alpha)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.0,
          )
          ..drawCircle(
            Offset.zero,
            (radius - 5).clamp(3.0, double.infinity),
            Paint()
              ..color = _secondaryClickColor.withValues(alpha: alpha * 0.85)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4,
          );
      } else {
        // Single purple ripple for primary left-click
        canvas.drawCircle(
          Offset.zero,
          radius,
          Paint()
            ..color = accentColor.withValues(alpha: alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }
    }

    final arrow = Path()
      ..moveTo(0, 0)
      ..lineTo(0, 17.5)
      ..lineTo(4.2, 13.6)
      ..lineTo(7.4, 20.0)
      ..lineTo(10.0, 18.8)
      ..lineTo(6.8, 12.5)
      ..lineTo(12.2, 12.5)
      ..close();

    canvas
      ..drawShadow(arrow, const Color(0x66000000), 2.5, false)
      ..drawPath(
        arrow,
        Paint()
          ..color = const Color(0xFF1A1A1A)
          ..style = PaintingStyle.fill,
      )
      ..drawPath(
        arrow,
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore();

    // Compact dark mouse badge beside cursor during right-click, modifier-click, or modifier-hover (e.g. Cmd + Hover)
    final effectiveLabel = state.isSecondaryClick ? "Right-click" : state.badgeLabel;
    if (effectiveLabel != null && (state.clickPulse > 0 || !state.isSecondaryClick)) {
      final badgeAlpha = state.clickPulse == 0
          ? 1.0
          : (state.clickPulse < 0.72 ? 1.0 : ((1.0 - state.clickPulse) / 0.28).clamp(0.0, 1.0));
      if (badgeAlpha > 0.02) {
        _paintClickBadge(
          canvas,
          size,
          badgeAlpha,
          label: effectiveLabel,
          highlightColor: state.isSecondaryClick ? _secondaryClickColor : accentColor,
          highlightRightButton: state.isSecondaryClick,
        );
      }
    }
  }

  void _paintClickBadge(
    Canvas canvas,
    Size canvasSize,
    double alpha, {
    required String label,
    required Color highlightColor,
    required bool highlightRightButton,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: ObsidianThemeData.bodyFontFamily,
          fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: const Color(0xFFEFEFEF).withValues(alpha: alpha),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    const mouseW = 10.0;
    const mouseH = 14.0;
    const padX = 7.0;
    const padY = 4.0;
    const gap = 5.0;
    final badgeW = padX * 2 + mouseW + gap + tp.width;
    final badgeH = math.max(mouseH, tp.height) + padY * 2;

    var left = state.position.dx + 16;
    if (left + badgeW > canvasSize.width - 8) {
      left = state.position.dx - badgeW - 10;
    }
    var top = state.position.dy - badgeH - 6;
    if (top < 6) {
      top = state.position.dy + 22;
    }

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, badgeW, badgeH),
      const Radius.circular(6),
    );
    canvas
      ..drawRRect(
        rrect,
        Paint()..color = const Color(0xFF262626).withValues(alpha: 0.96 * alpha),
      )
      ..drawRRect(
        rrect,
        Paint()
          ..color = highlightColor.withValues(alpha: 0.75 * alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );

    // Miniature 2-button mouse icon with the active button half highlighted
    final mx = left + padX;
    final my = top + (badgeH - mouseH) / 2;
    final mouseRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(mx, my, mouseW, mouseH),
      const Radius.circular(5),
    );
    canvas
      ..save()
      ..clipRRect(mouseRRect)
      ..drawRect(
        Rect.fromLTWH(
          highlightRightButton ? mx + mouseW / 2 : mx,
          my,
          mouseW / 2,
          mouseH * 0.48,
        ),
        Paint()..color = highlightColor.withValues(alpha: alpha),
      )
      ..restore();

    final outlinePaint = Paint()
      ..color = const Color(0xFFDADADA).withValues(alpha: 0.9 * alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas
      ..drawRRect(mouseRRect, outlinePaint)
      ..drawLine(
        Offset(mx, my + mouseH * 0.48),
        Offset(mx + mouseW, my + mouseH * 0.48),
        outlinePaint,
      )
      ..drawLine(
        Offset(mx + mouseW / 2, my),
        Offset(mx + mouseW / 2, my + mouseH * 0.48),
        outlinePaint,
      );

    tp.paint(canvas, Offset(mx + mouseW + gap, top + (badgeH - tp.height) / 2));
  }

  @override
  bool shouldRepaint(_MacCursorPainter oldDelegate) =>
      oldDelegate.state.position != state.position ||
      oldDelegate.state.visible != state.visible ||
      oldDelegate.state.clickPulse != state.clickPulse ||
      oldDelegate.state.isSecondaryClick != state.isSecondaryClick ||
      oldDelegate.state.badgeLabel != state.badgeLabel;
}

class _DemoStageDriver {
  _DemoStageDriver({
    required this.tester,
    required this.boundaryKey,
    required this.recorder,
    required this.pixelRatio,
    required this.fps,
    required this.controller,
    required this.cursorNotifier,
  });

  final WidgetTester tester;
  final GlobalKey boundaryKey;
  final _FfmpegRawRecorder recorder;
  final double pixelRatio;
  final int fps;
  final ObsidianEditorPaneController controller;
  final ValueNotifier<_DemoCursorState> cursorNotifier;

  TestGesture? _hoverMouse;

  Editor get editor => controller.editor!;

  Duration get _frameDuration => Duration(microseconds: (1000000 / fps).round());

  Future<void> captureFrame({int repeat = 1}) async {
    final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    var guard = 0;
    while (boundary.debugNeedsPaint && guard < 3) {
      await tester.pump();
      guard++;
    }
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return byteData!.buffer.asUint8List();
    });
    await tester.runAsync(() => recorder.writeFrame(bytes!, repeat: repeat));
  }

  Future<void> hold(int milliseconds) async {
    await tester.pump();
    final frames = math.max(1, (milliseconds * fps / 1000).round());
    await captureFrame(repeat: frames);
  }

  Future<void> recordAnimation(int milliseconds) async {
    final frames = math.max(1, (milliseconds * fps / 1000).round());
    for (var i = 0; i < frames; i++) {
      await tester.pump(_frameDuration);
      await captureFrame();
    }
  }

  void placeCaret(String nodeId, int offset) {
    controller.focusEditor();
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

  Future<void> glideAndTap(
    Finder finder, {
    Offset? startFrom,
    int steps = 12,
    int afterMs = 160,
  }) async {
    expect(finder, findsOneWidget);
    final target = tester.getCenter(finder);
    await glideAndTapOffset(target, startFrom: startFrom, steps: steps, afterMs: afterMs);
  }

  Future<void> glideAndTapOffset(
    Offset target, {
    Offset? startFrom,
    int steps = 12,
    int afterMs = 160,
  }) async {
    await glideMouseTo(target, startFrom: startFrom, steps: steps, dispatchPointer: false);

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
    await tester.pump(_frameDuration);
    await captureFrame();

    if (afterMs > 0) {
      await recordAnimation(afterMs);
    }
  }

  Future<void> glideAndSecondaryTap(
    Finder finder, {
    Offset? startFrom,
    int steps = 12,
    int afterMs = 240,
  }) async {
    expect(finder, findsOneWidget);
    final target = tester.getCenter(finder);
    await glideAndSecondaryTapOffset(target, startFrom: startFrom, steps: steps, afterMs: afterMs);
  }

  Future<void> glideAndSecondaryTapOffset(
    Offset target, {
    Offset? startFrom,
    int steps = 12,
    int afterMs = 240,
  }) async {
    await glideMouseTo(target, startFrom: startFrom, steps: steps, dispatchPointer: false);

    // Show amber double-ring + 'Right-click' mouse badge right as the secondary click fires
    for (final pulse in const [0.12, 0.24]) {
      cursorNotifier.value = _DemoCursorState(
        position: target,
        visible: true,
        clickPulse: pulse,
        isSecondaryClick: true,
      );
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    await tester.tapAt(target, buttons: kSecondaryMouseButton);

    for (final pulse in const [0.36, 0.48, 0.58, 0.68, 0.78, 0.88, 0.96]) {
      cursorNotifier.value = _DemoCursorState(
        position: target,
        visible: true,
        clickPulse: pulse,
        isSecondaryClick: true,
      );
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    cursorNotifier.value = _DemoCursorState(position: target, visible: true);
    await tester.pump(_frameDuration);
    await captureFrame();

    if (afterMs > 0) {
      await recordAnimation(afterMs);
    }
  }

  Future<void> glideAndTapTextOffset(
    String nodeId,
    int offset, {
    Offset? startFrom,
    int steps = 12,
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

  /// Glides to a text offset and performs a real Cmd-click (Meta + primary tap) with a
  /// crisp `Cmd + Click` mouse badge beside the cursor so viewers can distinguish follow-clicks.
  Future<void> glideAndMetaTapTextOffset(
    String nodeId,
    int offset, {
    Offset? startFrom,
    int steps = 14,
    int afterMs = 180,
  }) async {
    final target = globalOffsetForTextPosition(nodeId, offset);
    if (target == null) {
      return;
    }
    await glideMouseTo(target, startFrom: startFrom, steps: steps, dispatchPointer: false);

    // Hold 'Cmd + Click' badge briefly before click so it reads clearly at 24fps
    for (final pulse in const [0.06, 0.12, 0.18, 0.24]) {
      cursorNotifier.value = _DemoCursorState(
        position: target,
        visible: true,
        clickPulse: pulse,
        badgeLabel: "Cmd + Click",
      );
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    try {
      await tester.tapAt(target);
      await tester.pump(_frameDuration);
    } finally {
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    }

    for (final pulse in const [0.36, 0.48, 0.58, 0.68, 0.78, 0.88, 0.96]) {
      cursorNotifier.value = _DemoCursorState(
        position: target,
        visible: true,
        clickPulse: pulse,
        badgeLabel: "Cmd + Click",
      );
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    cursorNotifier.value = _DemoCursorState(position: target, visible: true);
    await tester.pump(_frameDuration);
    await captureFrame();

    if (afterMs > 0) {
      await recordAnimation(afterMs);
    }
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

  Future<void> pressKey(
    LogicalKeyboardKey key, {
    bool shift = false,
    bool meta = false,
    int settleFrames = 3,
  }) async {
    if (shift) {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    }
    if (meta) {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    }
    await tester.sendKeyDownEvent(key);
    await tester.sendKeyUpEvent(key);
    if (meta) {
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    }
    if (shift) {
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    }
    await tester.pump(_frameDuration);
    await captureFrame(repeat: settleFrames);
  }

  Future<void> typeText(
    String text, {
    int framesPerChar = 2,
    bool animateEveryFrame = false,
  }) async {
    cursorNotifier.value = _DemoCursorState(
      position: cursorNotifier.value.position,
      visible: false,
    );
    for (final rune in text.runes) {
      final ch = String.fromCharCode(rune);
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

  /// Types [text] character-by-character into the currently focused Flutter [TextField]
  /// (used for Properties inline inputs, Find & Replace, Command Palette, and Quick Switcher).
  Future<void> typeIntoTextField(
    String text, {
    int framesPerChar = 2,
    String initialValue = "",
  }) async {
    cursorNotifier.value = _DemoCursorState(
      position: cursorNotifier.value.position,
      visible: false,
    );
    final buffer = StringBuffer(initialValue);
    for (final rune in text.runes) {
      buffer.writeCharCode(rune);
      tester.testTextInput.enterText(buffer.toString());
      await tester.pump(_frameDuration);
      await captureFrame(repeat: framesPerChar);
    }
  }

  Future<void> submitTextField({int settleFrames = 4}) async {
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump(_frameDuration);
    await captureFrame(repeat: settleFrames);
  }

  void hideCursor() {
    cursorNotifier.value = _DemoCursorState(
      position: cursorNotifier.value.position,
      visible: false,
    );
  }

  Future<void> clearHoverPointer() async {
    final mouse = _hoverMouse;
    _hoverMouse = null;
    if (mouse != null) {
      await mouse.moveTo(const Offset(-20, -20));
      await tester.pump();
      await mouse.removePointer();
      await tester.pump();
    }
  }

  Future<void> dispose() async {
    await clearHoverPointer();
  }

  Future<void> glideMouseTo(
    Offset target, {
    Offset? startFrom,
    int steps = 10,
    bool dispatchPointer = false,
  }) async {
    final start = startFrom ?? (cursorNotifier.value.visible ? cursorNotifier.value.position : const Offset(360, 220));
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

  Future<void> glideAndDragOffset({
    required Offset start,
    required Offset end,
    Offset? startFrom,
    int approachSteps = 10,
    int dragSteps = 14,
    int midDragHoldMs = 460,
    int afterDropMs = 200,
  }) async {
    await glideMouseTo(start, startFrom: startFrom, steps: approachSteps, dispatchPointer: false);

    final drag = await tester.startGesture(start);
    cursorNotifier.value = _DemoCursorState(position: start, visible: true, clickPulse: 0.35);
    await tester.pump(_frameDuration);
    await captureFrame();

    // Small initial move past drag slop so vertical/horizontal drag recognizer wins immediately
    final slopPos = Offset.lerp(start, end, 0.15)!;
    await drag.moveTo(slopPos);
    cursorNotifier.value = _DemoCursorState(position: slopPos, visible: true);
    await tester.pump(_frameDuration);
    await captureFrame();

    for (var i = 2; i <= dragSteps; i++) {
      final t = Curves.easeInOutCubic.transform(i / dragSteps);
      final pos = Offset.lerp(start, end, t)!;
      await drag.moveTo(pos);
      cursorNotifier.value = _DemoCursorState(position: pos, visible: true);
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    if (midDragHoldMs > 0) {
      await hold(midDragHoldMs);
    }

    await drag.up();
    await tester.pump(_frameDuration);
    await captureFrame();

    if (afterDropMs > 0) {
      await recordAnimation(afterDropMs);
    }
  }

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

    final caretFinder = find.byKey(DocumentKeys.caret);
    expect(caretFinder, findsOneWidget);
    final widget = tester.widget(caretFinder);
    final alpha = switch (widget) {
      ColoredBox(:final color) => color.a,
      Container(decoration: BoxDecoration(:final color?)) => color.a,
      _ => 1.0,
    };
    if (alpha < 0.5) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await hold(420);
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

  await loadFamily("Inter", sansFonts);
  await loadFamily("Roboto", sansFonts);

  const appleEmojiFont = "/System/Library/Fonts/Apple Color Emoji.ttc";
  if (File(appleEmojiFont).existsSync()) {
    await loadFamily("Apple Color Emoji", [appleEmojiFont]);
  }
  await loadFamily("SF Pro Text", ["/System/Library/Fonts/SFNS.ttf"]);
  await loadFamily(".AppleSystemUIFont", ["/System/Library/Fonts/SFNS.ttf"]);
  await loadFamily("Apple Symbols", ["/System/Library/Fonts/Apple Symbols.ttf"]);
  await loadFamily("SF Mono", ["/System/Library/Fonts/SFNSMono.ttf"]);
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
