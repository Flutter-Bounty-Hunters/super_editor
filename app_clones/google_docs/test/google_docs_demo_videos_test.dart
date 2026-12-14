import "dart:async";
import "dart:io";
import "dart:math" as math;
import "dart:ui" as ui;

import "package:example_docs/features/workspace/docs_models.dart";
import "package:example_docs/features/workspace/docs_workspace_screen.dart";
import "package:example_docs/infrastructure/editor/docs_editor_commands.dart";
import "package:example_docs/infrastructure/editor/document/docs_attributions.dart";
import "package:example_docs/infrastructure/editor/document/docs_nodes.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:flutter/foundation.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Generates focused, size-optimized marketing MP4 feature demo videos into `doc/demos/`.
///
/// Run a single clip with:
///   flutter test test/google_docs_demo_videos_test.dart \
///     --dart-define=GOOGLE_DOCS_RECORD_DEMOS=true \
///     --dart-define=GOOGLE_DOCS_DEMO_FILTER=01
void main() {
  const recordDemos = bool.fromEnvironment("GOOGLE_DOCS_RECORD_DEMOS");
  const outDirPath = String.fromEnvironment("GOOGLE_DOCS_DEMOS_DIR", defaultValue: "doc/demos");
  const demoFilter = String.fromEnvironment("GOOGLE_DOCS_DEMO_FILTER");
  const fps = 24;

  bool shouldRecord(String clipPrefix) => demoFilter.isEmpty || clipPrefix.startsWith(demoFilter);

  testWidgets(
    "records focused Google Docs marketing feature demo MP4 videos",
    skip: !recordDemos,
    timeout: const Timeout(Duration(minutes: 6)),
    (tester) async {
      await tester.runAsync(_loadRealTestFonts);
      debugDisableShadows = false;
      final previousPlatform = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() async {
        debugDisableShadows = true;
        debugDefaultTargetPlatformOverride = previousPlatform;
        await tester.binding.setSurfaceSize(null);
      });

      final outDir = Directory(outDirPath)..createSync(recursive: true);

      // -----------------------------------------------------------------------
      // 01. Live Inline Markdown Formatting (Macro Canvas)
      // -----------------------------------------------------------------------
      if (shouldRecord("01")) {
        // 316×152 @ 3.0× supersampled -> canonical 900×432 (2.08:1 aspect ratio).
        // Pageless sheet adds a 26px heading-collapse gutter on normal paragraphs,
        // so left=0 (+26px = 26px) balances right=26px evenly with tight vertical margins.
        const stageSize = Size(316, 152);

        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "${outDir.path}/01_markdown_inline_formatting.mp4",
          logicalSize: stageSize,
          pixelRatio: 3.0,
          outputWidth: 900,
          fps: fps,
          workspace: DocsWorkspaceScreen(
            initialPageless: true,
            initialShowLeftSidebar: false,
            initialMarkdownBadge: true,
            showHeaderBar: false,
            showToolbar: false,
            showRuler: false,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: stageSize.width,
            sheetMinHeightOverride: stageSize.height,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(0, 18, 26, 16),
            initialDocument: MutableDocument(
              nodes: [
                ParagraphNode(id: "p1", text: AttributedText()),
              ],
            ),
          ),
          script: (stage) async {
            final editor = stage.editor;
            await stage.focusAndPlaceCaret("p1", 0);
            await stage.hold(420);

            // Paragraph 1: **bold**, *italic*, ~~strike~~, and `code()`
            await stage.typeText("Write ", framesPerChar: 1);
            await stage.typeText("**bold*", framesPerChar: 2);
            await stage.hold(280); // let viewer read raw Markdown before closing `*`
            await stage.typeText("*", framesPerChar: 2);
            await stage.hold(280);

            await stage.typeText(", ", framesPerChar: 1);
            await stage.typeText("*italic", framesPerChar: 2);
            await stage.hold(280);
            await stage.typeText("*", framesPerChar: 2);
            await stage.hold(280);

            await stage.typeText(", ", framesPerChar: 1);
            await stage.typeText("~~strike~", framesPerChar: 2);
            await stage.hold(280);
            await stage.typeText("~", framesPerChar: 2);
            await stage.hold(280);

            await stage.typeText(", and ", framesPerChar: 1);
            await stage.typeText("`code()", framesPerChar: 2);
            await stage.hold(280);
            await stage.typeText("`", framesPerChar: 2);
            await stage.hold(280);
            await stage.typeText(" inline.", framesPerChar: 1);
            await stage.hold(320);

            // Paragraph 2: [Google Docs](https://docs.google.com) live link
            await stage.pressEnter();
            await stage.typeText("Turn ", framesPerChar: 1);
            await stage.typeText("[Google Docs](https://docs.google.com", framesPerChar: 1);
            await stage.hold(300);
            await stage.typeText(")", framesPerChar: 2);
            await stage.hold(300);
            await stage.typeText(" into a live link.", framesPerChar: 1);
            await stage.hold(320);

            // Paragraph 3: clean WYSIWYG continuation
            await stage.pressEnter();
            await stage.typeText("Clean WYSIWYG—no raw symbols left behind.", framesPerChar: 1);
            await stage.hold(460);

            // Click inside "bold" to show caret lands cleanly with no raw delimiters re-appearing
            final p1 = editor.document.getNodeById("p1")! as ParagraphNode;
            final boldIdx = p1.text.toPlainText().indexOf("bold");
            if (boldIdx >= 0) {
              await stage.glideAndTapTextOffset(
                "p1",
                boldIdx + 2,
                startFrom: const Offset(332, 166),
                steps: 14,
              );
              await stage.hold(220);
            }

            // Glide cursor smoothly out of frame so the caret inside "bold" is unobstructed
            await stage.glideMouseTo(
              const Offset(336, 170),
              steps: 12,
              dispatchPointer: false,
            );
            stage.hideCursor();

            // Hold finished result so viewers can read every formatted span clearly
            await stage.hold(1900);

            // Select all and delete cleanly to match Frame 0 for a seamless loop
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // -----------------------------------------------------------------------
      // 02. Headings & Styles (Live # Markdown + Toolbar Styles Dropdown)
      // -----------------------------------------------------------------------
      if (shouldRecord("02")) {
        // 756×366 @ 2.0× supersampled -> canonical 900×436 (2.06:1 aspect ratio).
        // Frames the M3 pill toolbar cleanly through `- [20] +` with a single divider before `Editing ▾`
        // above a clean white Pageless sheet with room for the Styles dropdown.
        const stageSize = Size(756, 366);

        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "${outDir.path}/02_headings_and_styles.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          workspace: DocsWorkspaceScreen(
            initialPageless: true,
            initialShowLeftSidebar: false,
            showHeaderBar: false,
            showToolbar: true,
            showRuler: false,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: stageSize.width,
            sheetMinHeightOverride: stageSize.height - 52,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(12, 16, 38, 16),
            initialDocument: MutableDocument(
              nodes: [
                ParagraphNode(id: "p1", text: AttributedText()),
              ],
            ),
          ),
          script: (stage) async {
            final editor = stage.editor;
            await stage.focusAndPlaceCaret("p1", 0);
            await stage.hold(420);

            // 1. Live `# ` Heading 1 creation (toolbar updates to "Heading 1" / "20")
            await stage.typeText("#", framesPerChar: 2);
            await stage.hold(280);
            await stage.typeText(" ", framesPerChar: 2);
            await stage.hold(220);
            await stage.typeText("Design Architecture", framesPerChar: 1);
            await stage.hold(360);

            // Pressing Enter resets the new line to Normal text ("Normal text" / "11")
            await stage.pressEnter();
            await stage.hold(220);

            // 2. Live `## ` Heading 2 + body paragraph
            await stage.typeText("##", framesPerChar: 2);
            await stage.hold(280);
            await stage.typeText(" ", framesPerChar: 2);
            await stage.hold(220);
            await stage.typeText("Core Principles", framesPerChar: 1);
            await stage.hold(320);
            await stage.pressEnter();
            await stage.typeText("Live headings update the toolbar style and scale automatically.", framesPerChar: 1);
            await stage.hold(340);

            // 3. Live `### ` Heading 3 + body paragraph
            await stage.pressEnter();
            await stage.typeText("###", framesPerChar: 2);
            await stage.hold(280);
            await stage.typeText(" ", framesPerChar: 2);
            await stage.hold(220);
            await stage.typeText("Visual Hierarchy", framesPerChar: 1);
            await stage.hold(320);
            await stage.pressEnter();
            await stage.typeText("Pressing Enter returns to Normal text right away.", framesPerChar: 1);
            await stage.hold(440);

            // 4. Click back into Heading 1, open Styles dropdown, and upgrade it to "Title" (26pt)
            final h1Node = editor.document.first;
            await stage.glideAndTapTextOffset(
              h1Node.id,
              6,
              startFrom: const Offset(772, 380),
              steps: 14,
            );
            await stage.hold(320);

            await stage.glideAndTap(
              find.byKey(const Key("docs_tb_styles")),
              steps: 14,
            );
            await stage.hold(560);

            // Click "Title" inside the Styles popup menu
            await stage.glideAndTap(
              find.text("Title").last,
              steps: 10,
            );
            expect(
              editor.document.first.getMetadataValue("blockType"),
              docsTitleBlockAttribution,
              reason: "Selecting Title from the Styles dropdown must update the paragraph blockType",
            );
            await stage.hold(300);

            // Glide cursor smoothly out of frame
            await stage.glideMouseTo(
              const Offset(776, 382),
              steps: 14,
              dispatchPointer: false,
            );
            stage.hideCursor();
            await stage.ensureCaretOpaque();

            // Hold finished hierarchy so viewers can inspect Title (26pt), H2, H3, and Normal text
            await stage.hold(2000);

            // Select all, delete, and normalize back to Normal text for seamless loop
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // -----------------------------------------------------------------------
      // 03. Bulleted & Numbered Lists with Multi-Level Nesting (Macro Canvas)
      // -----------------------------------------------------------------------
      if (shouldRecord("03")) {
        // 396×246 @ 2.5× supersampled -> canonical 900×560 (1.61:1 aspect ratio).
        // Macro Pageless canvas framing both 3-tier bullet cycling (`●`, `○`, `■`)
        // and 3-tier ordered numeral cycling (`1.`, `a.`, `i.`, `2.`).
        const stageSize = Size(396, 246);

        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "${outDir.path}/03_lists_and_nesting.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.5,
          outputWidth: 900,
          fps: fps,
          workspace: DocsWorkspaceScreen(
            initialPageless: true,
            initialShowLeftSidebar: false,
            showHeaderBar: false,
            showToolbar: false,
            showRuler: false,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: stageSize.width,
            sheetMinHeightOverride: stageSize.height,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(0, 18, 28, 16),
            initialDocument: MutableDocument(
              nodes: [
                ParagraphNode(id: "p1", text: AttributedText()),
              ],
            ),
          ),
          script: (stage) async {
            await stage.focusAndPlaceCaret("p1", 0);
            await stage.hold(420);

            // 1. Bulleted list: `- ` -> ● -> Tab ○ -> Tab ■ -> Shift+Tab Shift+Tab ●
            await stage.typeText("-", framesPerChar: 2);
            await stage.hold(260);
            await stage.typeText(" ", framesPerChar: 2);
            await stage.hold(200);
            await stage.typeText("Launch milestones", framesPerChar: 1);
            await stage.hold(240);

            await stage.pressEnter();
            await stage.indentActiveListItem();
            await stage.hold(260);
            await stage.typeText("Design review", framesPerChar: 1);
            await stage.hold(220);

            await stage.pressEnter();
            await stage.indentActiveListItem();
            await stage.hold(260);
            await stage.typeText("Verify mobile breakpoints", framesPerChar: 1);
            await stage.hold(240);

            await stage.pressEnter();
            await stage.unindentActiveListItem();
            await stage.hold(200);
            await stage.unindentActiveListItem();
            await stage.hold(220);
            await stage.typeText("Ship beta release", framesPerChar: 1);
            await stage.hold(300);

            // Exit bulleted list cleanly with double Enter + 1 blank separator line
            await stage.pressEnter();
            await stage.pressEnter();
            await stage.pressEnter();
            await stage.hold(200);

            // 2. Numbered list: `1. ` -> 1. -> Tab a. -> Tab i. -> Shift+Tab Shift+Tab 2.
            await stage.typeText("1.", framesPerChar: 2);
            await stage.hold(260);
            await stage.typeText(" ", framesPerChar: 2);
            await stage.hold(200);
            await stage.typeText("Draft launch plan", framesPerChar: 1);
            await stage.hold(240);

            await stage.pressEnter();
            await stage.indentActiveListItem();
            await stage.hold(260);
            await stage.typeText("Assign reviewers", framesPerChar: 1);
            await stage.hold(220);

            await stage.pressEnter();
            await stage.indentActiveListItem();
            await stage.hold(260);
            await stage.typeText("Confirm final sign-off", framesPerChar: 1);
            await stage.hold(240);

            await stage.pressEnter();
            await stage.unindentActiveListItem();
            await stage.hold(200);
            await stage.unindentActiveListItem();
            await stage.hold(220);
            await stage.typeText("Publish release notes", framesPerChar: 1);

            await stage.ensureCaretOpaque();
            await stage.hold(2000);

            // Select all and delete cleanly to match Frame 0 for a seamless loop
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // -----------------------------------------------------------------------
      // 04. Interactive Checklists (`[] ` trigger, Sub-Task Nesting & Click-Off)
      // -----------------------------------------------------------------------
      if (shouldRecord("04")) {
        // 392×174 @ 2.5× supersampled -> canonical 900×400 (2.25:1 aspect ratio).
        // Macro Pageless canvas showing `[] ` conversion, nested sub-tasks,
        // and animated Google Docs Blue `#1A73E8` check + muted strikethrough.
        const stageSize = Size(392, 174);

        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "${outDir.path}/04_interactive_checklists.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.5,
          outputWidth: 900,
          fps: fps,
          workspace: DocsWorkspaceScreen(
            initialPageless: true,
            initialShowLeftSidebar: false,
            showHeaderBar: false,
            showToolbar: false,
            showRuler: false,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: stageSize.width,
            sheetMinHeightOverride: stageSize.height,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(0, 18, 28, 16),
            initialDocument: MutableDocument(
              nodes: [
                ParagraphNode(id: "p1", text: AttributedText()),
              ],
            ),
          ),
          script: (stage) async {
            final editor = stage.editor;
            await stage.focusAndPlaceCaret("p1", 0);
            await stage.hold(420);

            // 1. Live `[] ` Markdown trigger converts paragraph into a checklist item
            await stage.typeText("[]", framesPerChar: 2);
            await stage.hold(280);
            await stage.typeText(" ", framesPerChar: 2);
            await stage.hold(220);
            await stage.typeText("Finalize launch checklist", framesPerChar: 1);
            final task1Id = editor.composer.selection!.extent.nodeId;
            await stage.hold(240);

            // 2. Press Enter + Tab indent to create nested sub-tasks (`36px` indent)
            await stage.pressEnter();
            final task2Id = editor.composer.selection!.extent.nodeId;
            editor.execute([
              UpdateParagraphMetadataRequest(
                nodeId: task2Id,
                updates: const {DocsNodeMetadata.leftIndentPx: 36.0},
              ),
            ]);
            await tester.pump(const Duration(milliseconds: 42));
            await stage.captureFrame(repeat: 3);
            await stage.hold(220);
            await stage.typeText("Review security audit", framesPerChar: 1);
            await stage.hold(220);

            // Pressing Enter automatically preserves sub-task indentation
            await stage.pressEnter();
            final task3Id = editor.composer.selection!.extent.nodeId;
            await stage.typeText("Confirm mobile responsive QA", framesPerChar: 1);
            await stage.hold(240);

            // 3. Press Enter + Shift+Tab outdent back to top-level checklist item
            await stage.pressEnter();
            final task4Id = editor.composer.selection!.extent.nodeId;
            editor.execute([
              UpdateParagraphMetadataRequest(
                nodeId: task4Id,
                updates: const {DocsNodeMetadata.leftIndentPx: 0.0},
              ),
            ]);
            await tester.pump(const Duration(milliseconds: 42));
            await stage.captureFrame(repeat: 3);
            await stage.hold(180);
            await stage.typeText("Publish release announcement", framesPerChar: 1);
            await stage.hold(380);

            // 4. Glide cursor and click checkboxes to toggle Google Docs Blue + strikethrough
            await stage.glideAndTap(
              find.byKey(Key("docs_checkbox_$task2Id")),
              steps: 14,
            );
            expect((editor.document.getNodeById(task2Id)! as TaskNode).isComplete, isTrue);
            await stage.hold(240);

            await stage.glideAndTap(
              find.byKey(Key("docs_checkbox_$task3Id")),
              steps: 10,
            );
            expect((editor.document.getNodeById(task3Id)! as TaskNode).isComplete, isTrue);
            await stage.hold(240);

            await stage.glideAndTap(
              find.byKey(Key("docs_checkbox_$task1Id")),
              steps: 12,
            );
            expect((editor.document.getNodeById(task1Id)! as TaskNode).isComplete, isTrue);
            await stage.hold(200);

            // Glide cursor cleanly out of frame
            await stage.glideMouseTo(
              const Offset(410, 190),
              steps: 14,
              dispatchPointer: false,
            );
            stage.hideCursor();

            await stage.hold(2000);

            // Select all and delete cleanly to match Frame 0 for a seamless loop
            await stage.selectAllAndDeleteForLoop(tester);
          },
        );
      }

      // -----------------------------------------------------------------------
      // 05. Pageless Collapsible Headings (Macro Canvas)
      // -----------------------------------------------------------------------
      if (shouldRecord("05")) {
        // 480×368 @ 2.5× supersampled -> canonical 900×690 (1.30:1 aspect ratio).
        // Pre-populated Pageless hierarchy matching S15: clean unhovered headings,
        // #ECEEF1 circular hover reveal, nested H2 + H1 collapse with zero phantom
        // gaps, and state-preserving expand back to exact Frame 0 for seamless loop.
        const stageSize = Size(480, 368);

        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "${outDir.path}/05_pageless_collapsible_headings.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.5,
          outputWidth: 900,
          fps: fps,
          workspace: DocsWorkspaceScreen(
            initialPageless: true,
            initialShowLeftSidebar: false,
            initialMarkdownBadge: false,
            showHeaderBar: false,
            showToolbar: false,
            showRuler: false,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: stageSize.width,
            sheetMinHeightOverride: stageSize.height,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(12, 0, 22, 12),
            initialDocument: MutableDocument(
              nodes: [
                ParagraphNode(
                  id: "h1_plan",
                  text: AttributedText("Q4 Launch Plan"),
                  metadata: const {NodeMetadata.blockType: header1Attribution},
                ),
                ParagraphNode(
                  id: "h2_design",
                  text: AttributedText("Design Review"),
                  metadata: const {NodeMetadata.blockType: header2Attribution},
                ),
                TaskNode(
                  id: "t_design_1",
                  text: AttributedText("Finalize responsive mobile breakpoints"),
                  isComplete: true,
                ),
                TaskNode(
                  id: "t_design_2",
                  text: AttributedText("Audit typography scale and contrast"),
                  isComplete: false,
                ),
                ParagraphNode(
                  id: "h2_eng",
                  text: AttributedText("Engineering QA"),
                  metadata: const {NodeMetadata.blockType: header2Attribution},
                ),
                ParagraphNode(
                  id: "p_eng",
                  text: AttributedText("Run cross-browser regression checks before release cutoff."),
                ),
                ParagraphNode(
                  id: "h1_notes",
                  text: AttributedText("Release Notes"),
                  metadata: const {NodeMetadata.blockType: header1Attribution},
                ),
                ParagraphNode(
                  id: "p_notes",
                  text: AttributedText("Draft customer changelog and staged rollout timeline."),
                ),
              ],
            ),
          ),
          script: (stage) async {
            final editor = stage.editor;
            final h1ChevronFinder = find.byKey(const Key("docs_heading_collapse_h1_plan"));
            final h2ChevronFinder = find.byKey(const Key("docs_heading_collapse_h2_design"));
            final h2EngChevronFinder = find.byKey(const Key("docs_heading_collapse_h2_eng"));
            final h1NotesChevronFinder = find.byKey(const Key("docs_heading_collapse_h1_notes"));
            final designTaskFinder = find.byKey(const Key("docs_checkbox_t_design_1"));

            // 1. Hold initial clean expanded document (zero unhovered chevrons, exact S15)
            expect(designTaskFinder, findsOneWidget);
            expect(h2EngChevronFinder, findsOneWidget);
            expect(h1NotesChevronFinder, findsOneWidget);
            await stage.hold(650);

            // 2. Glide onto H2 ("Design Review") collapse chevron -> hover pill + `v` appears
            // Slight (+3, +3) offset keeps the `v` / `>` icon unobstructed (matching S15).
            final h2Target = tester.getCenter(h2ChevronFinder) + const Offset(3, 3);
            await stage.glideMouseTo(
              h2Target,
              startFrom: const Offset(340, 135),
              steps: 14,
              dispatchPointer: true,
            );
            await stage.hold(340);

            // Click H2 chevron -> collapses its checklist items cleanly
            await stage.glideAndTapOffset(
              h2Target,
              steps: 1,
              dispatchPointer: true,
              afterMs: 420,
            );
            expect(editor.document.getNodeById("h2_design")!.metadata[DocsNodeMetadata.collapsedHeading], isTrue);
            expect(designTaskFinder, findsNothing);
            expect(h2EngChevronFinder, findsOneWidget);
            await stage.hold(360);

            // 3. Glide onto H1 ("Q4 Launch Plan") collapse chevron -> hover pill + `v` appears
            final h1Target = tester.getCenter(h1ChevronFinder) + const Offset(3, 3);
            await stage.glideMouseTo(
              h1Target,
              steps: 12,
              dispatchPointer: true,
            );
            await stage.hold(320);

            // Click H1 chevron -> collapses entire H1 tree (nested H2s + tasks + paragraph)
            await stage.glideAndTapOffset(
              h1Target,
              steps: 1,
              dispatchPointer: true,
              afterMs: 360,
            );
            expect(editor.document.getNodeById("h1_plan")!.metadata[DocsNodeMetadata.collapsedHeading], isTrue);
            expect(h2ChevronFinder, findsNothing);
            expect(h2EngChevronFinder, findsNothing);
            expect(h1NotesChevronFinder, findsOneWidget);

            // Move cursor off the heading so viewer sees clean unhovered `>` chevron on collapsed H1
            await stage.glideMouseTo(
              const Offset(340, 230),
              steps: 12,
              dispatchPointer: true,
            );
            await stage.hold(1100);

            // 4. Glide back to H1 chevron and expand -> restores H1 tree while keeping H2 collapsed!
            await stage.glideMouseTo(
              h1Target,
              steps: 12,
              dispatchPointer: true,
            );
            await stage.hold(260);
            await stage.glideAndTapOffset(
              h1Target,
              steps: 1,
              dispatchPointer: true,
              afterMs: 420,
            );
            expect(editor.document.getNodeById("h1_plan")!.metadata[DocsNodeMetadata.collapsedHeading], isFalse);
            expect(h2ChevronFinder, findsOneWidget);
            expect(designTaskFinder, findsNothing);
            expect(h2EngChevronFinder, findsOneWidget);
            await stage.hold(420);

            // 5. Glide down to H2 ("Design Review") chevron and expand back to full document
            final h2TargetAfter = tester.getCenter(h2ChevronFinder) + const Offset(3, 3);
            await stage.glideMouseTo(
              h2TargetAfter,
              steps: 12,
              dispatchPointer: true,
            );
            await stage.hold(260);
            await stage.glideAndTapOffset(
              h2TargetAfter,
              steps: 1,
              dispatchPointer: true,
              afterMs: 380,
            );
            expect(editor.document.getNodeById("h2_design")!.metadata[DocsNodeMetadata.collapsedHeading], isFalse);
            expect(designTaskFinder, findsOneWidget);

            // 6. Glide cursor onto non-heading task whitespace (dispatchPointer: true clears _isHovered) and hide
            await stage.glideMouseTo(
              const Offset(360, 145),
              steps: 12,
              dispatchPointer: true,
            );
            stage.hideCursor();
            await stage.hold(700);
          },
        );
      }

      // -----------------------------------------------------------------------
      // 06. Toolbar Text & Color Formatting (Font, Size, B/I/U, 8×10 Color & Highlight)
      // -----------------------------------------------------------------------
      if (shouldRecord("06")) {
        // 920×412 @ 2.0× supersampled -> canonical 900×402 (2.24:1 aspect ratio).
        // Frames the complete M3 pill toolbar cleanly through Highlight color (zero partial icon
        // slivers before Editing ▾) with full room for Font/Size dropdowns and the 8×10 color grid.
        const stageSize = Size(920, 412);

        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "${outDir.path}/06_toolbar_text_and_color_formatting.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          workspace: DocsWorkspaceScreen(
            initialPageless: true,
            initialShowLeftSidebar: false,
            initialMarkdownBadge: false,
            showHeaderBar: false,
            showToolbar: true,
            showRuler: false,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: stageSize.width,
            sheetMinHeightOverride: stageSize.height - 52,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(92, 24, 92, 18),
            initialDocument: MutableDocument(
              nodes: [
                ParagraphNode(
                  id: "p1",
                  text: AttributedText("Quarterly Release Brief"),
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 10.0},
                ),
                ParagraphNode(
                  id: "p2",
                  text: AttributedText(
                    "Style any selection directly from the M3 formatting toolbar—switch font families, scale typography, toggle bold, italic, or underline, and watch every indicator update live as you edit.",
                  ),
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 12.0},
                ),
                ParagraphNode(
                  id: "p3",
                  text: AttributedText(
                    "Open the official 8×10 palette to accent key phrases in custom colors or call out launch decisions with soft yellow highlights for instant readability across long documents.",
                  ),
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 12.0},
                ),
                ParagraphNode(
                  id: "p4",
                  text: AttributedText(
                    "Use Clear formatting (Cmd+\\) anytime to reset inline styling back to clean Normal text.",
                  ),
                ),
              ],
            ),
          ),
          script: (stage) async {
            final editor = stage.editor;
            await stage.focusAndPlaceCaret("p1", 0);
            await stage.hold(420);

            // 1. Drag-select "Quarterly Release Brief" -> Georgia, 18pt, Bold, Google Blue (#1155CC)
            await stage.dragSelectText(
              "p1",
              0,
              "Quarterly Release Brief".length,
              startFrom: const Offset(480, 260),
              glideSteps: 9,
              dragSteps: 8,
            );

            // Switch font family: Arial -> Georgia
            await stage.glideAndTap(find.byKey(const Key("docs_tb_font")), steps: 9);
            await stage.hold(320);
            await stage.glideAndTap(find.text("Georgia").last, steps: 7);
            await stage.hold(180);

            // Switch font size: 11 -> 18 via Font size dropdown
            await stage.glideAndTap(find.byKey(const Key("docs_tb_size_value")), steps: 7);
            await stage.hold(300);
            await stage.glideAndTap(find.text("18").last, steps: 7);
            await stage.hold(180);

            // Toggle Bold (active pill highlights in #D3E3FD)
            await stage.glideAndTap(find.byKey(const Key("docs_tb_bold")), steps: 7);
            await stage.hold(160);

            // Open 8×10 Text color popover and select Google Blue (#1155CC)
            await stage.glideAndTap(find.byKey(const Key("docs_tb_text_color")), steps: 7);
            await stage.hold(420);
            await stage.glideAndTap(find.byKey(const Key("docs_color_swatch_ff1155cc")), steps: 8);
            await stage.hold(240);

            final p1Text = (editor.document.getNodeById("p1")! as ParagraphNode).text;
            expect(p1Text.getAllAttributionsAt(0), contains(boldAttribution));
            expect(p1Text.getAllAttributionsAt(0), contains(const FontFamilyAttribution("Georgia")));
            expect(p1Text.getAllAttributionsAt(0), contains(const ColorAttribution(Color(0xFF1155CC))));

            // 2. Drag-select "custom colors" in p3 -> Italic + Underline + Deep Crimson (#990000)
            const p3Str =
                "Open the official 8×10 palette to accent key phrases in custom colors or call out launch decisions with soft yellow highlights for instant readability across long documents.";
            final colorStart = p3Str.indexOf("custom colors");
            final colorEnd = colorStart + "custom colors".length;
            await stage.dragSelectText("p3", colorStart, colorEnd, glideSteps: 9, dragSteps: 7);

            await stage.glideAndTap(find.byKey(const Key("docs_tb_italic")), steps: 8);
            await stage.glideAndTap(find.byKey(const Key("docs_tb_underline")), steps: 5);
            await stage.glideAndTap(find.byKey(const Key("docs_tb_text_color")), steps: 7);
            await stage.hold(380);
            await stage.glideAndTap(find.byKey(const Key("docs_color_swatch_ff990000")), steps: 8);
            await stage.hold(240);

            // 3. Drag-select "soft yellow highlights" in p3 -> Highlight Color (#FFE599)
            final hlStart = p3Str.indexOf("soft yellow highlights");
            final hlEnd = hlStart + "soft yellow highlights".length;
            await stage.dragSelectText("p3", hlStart, hlEnd, glideSteps: 8, dragSteps: 8);

            await stage.glideAndTap(find.byKey(const Key("docs_tb_highlight_color")), steps: 9);
            await stage.hold(440);
            await stage.glideAndTap(find.byKey(const Key("docs_color_swatch_ffffe599")), steps: 8);
            await stage.hold(260);

            final p3Text = (editor.document.getNodeById("p3")! as ParagraphNode).text;
            expect(p3Text.getAllAttributionsAt(colorStart), contains(italicsAttribution));
            expect(p3Text.getAllAttributionsAt(colorStart), contains(underlineAttribution));
            expect(p3Text.getAllAttributionsAt(colorStart), contains(const ColorAttribution(Color(0xFF990000))));
            expect(p3Text.getAllAttributionsAt(hlStart), contains(const BackgroundColorAttribution(Color(0xFFFFE599))));

            // Place caret at end of styled headline so toolbar reflects Georgia / 18 / Bold / Blue bar
            await stage.glideAndTapTextOffset("p1", "Quarterly Release Brief".length, steps: 9);
            await stage.glideMouseTo(const Offset(900, 390), steps: 9, dispatchPointer: false);
            stage.hideCursor();
            await stage.ensureCaretOpaque();
            await stage.hold(1700);

            // 4. Select All + Clear Formatting (Cmd+\) to return cleanly to Frame 0 for seamless loop
            final firstNode = editor.document.first;
            final lastNode = editor.document.last;
            editor.execute([
              ChangeSelectionRequest(
                DocumentSelection(
                  base: DocumentPosition(nodeId: firstNode.id, nodePosition: firstNode.beginningPosition),
                  extent: DocumentPosition(nodeId: lastNode.id, nodePosition: lastNode.endPosition),
                ),
                SelectionChangeType.expandSelection,
                SelectionReason.userInteraction,
              ),
            ]);
            await stage.hold(420);

            editor.execute([const ClearDocsFormattingRequest()]);
            await tester.pump(const Duration(milliseconds: 20));
            expect((editor.document.getNodeById("p1")! as ParagraphNode).text.getAllAttributionsAt(0), isEmpty);
            expect((editor.document.getNodeById("p3")! as ParagraphNode).text.getAllAttributionsAt(colorStart), isEmpty);
            expect((editor.document.getNodeById("p3")! as ParagraphNode).text.getAllAttributionsAt(hlStart), isEmpty);

            stage.placeCaret("p1", 0);
            await tester.pump(const Duration(milliseconds: 20));
            await tester.pump(const Duration(milliseconds: 20));
            await stage.ensureCaretOpaque();
            await stage.hold(460);
          },
        );
      }

      // =======================================================================
      // Clip 07 — Horizontal Ruler & Indents (First-Line, Left, Right + Live Guide)
      // =======================================================================
      if (shouldRecord("07")) {
        const stageSize = Size(900, 380);
        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "doc/demos/07_horizontal_ruler_indents.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: 24,
          outputWidth: 900,
          workspace: DocsWorkspaceScreen(
            initialPageless: false,
            initialShowLeftSidebar: false,
            showHeaderBar: false,
            showToolbar: false,
            showRuler: true,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: 816,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(96, 28, 96, 24),
            sheetMinHeightOverride: 334,
            initialDocument: MutableDocument(
              nodes: [
                ParagraphNode(
                  id: "h1",
                  text: AttributedText("Typography & Paragraph Margins"),
                  metadata: const {"blockType": header2Attribution},
                ),
                ParagraphNode(
                  id: "p1",
                  text: AttributedText(
                    "Drag the blue first-line indent bar along the horizontal ruler to offset only the opening line of a paragraph while subsequent wrapped lines remain aligned flush to the left margin.",
                  ),
                ),
                ParagraphNode(
                  id: "p2",
                  text: AttributedText(
                    "Use the left and right indent triangles to frame callouts, pull quotes, or nested commentary with 1/8-inch snapping, crisp margin boundaries, and live vertical alignment guides.",
                  ),
                ),
                ParagraphNode(
                  id: "p3",
                  text: AttributedText(
                    "Every paragraph stores its own margins independently, so clicking between blocks immediately updates all three ruler handles to reflect the active selection.",
                  ),
                ),
                ParagraphNode(
                  id: "p4",
                  text: AttributedText(
                    "Combine first-line indents with custom left and right insets to structure editorial prose, executive summaries, and legal excerpts without manual spacing.",
                  ),
                ),
              ],
            ),
          ),
          script: (stage) async {
            final editor = stage.editor;
            await stage.focusAndPlaceCaret("p1", 0);
            await stage.hold(420);

            // 1. Drag First-Line Indent bar (0" -> 0.50" = 48px) on p1:
            //    ONLY line 1 indents while wrapped lines 2-3 remain flush at 0".
            await stage.dragRulerHandle(
              find.byKey(const Key("docs_ruler_first_line_handle")),
              48.0,
              startFrom: const Offset(280, 155),
              glideSteps: 10,
              dragSteps: 14,
              holdBeforeReleaseMs: 240,
              afterMs: 420,
            );
            expect(
              (editor.document.getNodeById("p1")! as ParagraphNode).metadata[DocsNodeMetadata.firstLineIndentPx],
              48.0,
            );

            // 2. Click into p2 -> ruler handles snap cleanly back to 0" for p2.
            await stage.glideAndTapTextOffset("p2", 0, steps: 10);
            await stage.hold(280);

            // 3. Drag Left Indent triangle (0" -> 0.50" = 48px) on p2:
            //    Both Left triangle and First-Line bar move together; entire paragraph shifts right.
            await stage.dragRulerHandle(
              find.byKey(const Key("docs_ruler_left_handle")),
              48.0,
              glideSteps: 10,
              dragSteps: 14,
              holdBeforeReleaseMs: 240,
              afterMs: 360,
            );
            expect(
              (editor.document.getNodeById("p2")! as ParagraphNode).metadata[DocsNodeMetadata.leftIndentPx],
              48.0,
            );

            // 4. Drag Right Indent triangle (6.50" -> 5.75" = rightIndent 72px) on p2:
            //    Paragraph reflows live into a balanced inset block.
            await stage.dragRulerHandle(
              find.byKey(const Key("docs_ruler_right_handle")),
              -72.0,
              glideSteps: 13,
              dragSteps: 16,
              holdBeforeReleaseMs: 260,
              afterMs: 440,
            );
            expect(
              (editor.document.getNodeById("p2")! as ParagraphNode).metadata[DocsNodeMetadata.rightIndentPx],
              72.0,
            );

            // 5. Click back into p1 -> all three ruler handles immediately jump to p1's margins!
            await stage.glideAndTapTextOffset("p1", 0, steps: 10);
            await stage.glideMouseTo(const Offset(890, 360), steps: 9, dispatchPointer: false);
            stage.hideCursor();
            await stage.ensureCaretOpaque();
            await stage.hold(1250);

            // 6. Seamless loop reset back to 0" margins on the two modified paragraphs (p1 & p2)
            final p1Node = editor.document.getNodeById("p1")!;
            final p2Node = editor.document.getNodeById("p2")!;
            editor.execute([
              ChangeSelectionRequest(
                DocumentSelection(
                  base: DocumentPosition(nodeId: p1Node.id, nodePosition: p1Node.beginningPosition),
                  extent: DocumentPosition(nodeId: p2Node.id, nodePosition: p2Node.endPosition),
                ),
                SelectionChangeType.expandSelection,
                SelectionReason.userInteraction,
              ),
            ]);
            await stage.hold(280);

            editor.execute([
              const UpdateParagraphMetadataRequest(
                updates: {
                  DocsNodeMetadata.firstLineIndentPx: 0.0,
                  DocsNodeMetadata.leftIndentPx: 0.0,
                  DocsNodeMetadata.rightIndentPx: 0.0,
                },
              ),
            ]);
            await tester.pump(const Duration(milliseconds: 20));
            stage.placeCaret("p1", 0);
            await tester.pump(const Duration(milliseconds: 20));
            await tester.pump(const Duration(milliseconds: 20));
            await stage.ensureCaretOpaque();
            await stage.hold(420);
          },
        );
      }

      // =======================================================================
      // Clip 08 — `@` Search Menu & Interactive Smart Chips (People, Date, Dropdown, Voting)
      // =======================================================================
      if (shouldRecord("08")) {
        const stageSize = Size(560, 360);
        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "doc/demos/08_at_menu_and_smart_chips.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: 24,
          outputWidth: 900,
          workspace: DocsWorkspaceScreen(
            initialPageless: false,
            initialShowLeftSidebar: false,
            showHeaderBar: false,
            showToolbar: false,
            showRuler: false,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: 528,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(36, 20, 36, 18),
            sheetMinHeightOverride: 344,
            initialDocument: MutableDocument(
              nodes: [
                ParagraphNode(
                  id: "h1",
                  text: AttributedText("Launch Readiness Brief"),
                  metadata: const {"blockType": header2Attribution},
                ),
                ParagraphNode(
                  id: "p1",
                  text: AttributedText("Lead: "),
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 8.0},
                ),
                ParagraphNode(
                  id: "p2",
                  text: AttributedText("Launch date: "),
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 8.0},
                ),
                ParagraphNode(
                  id: "p3",
                  text: AttributedText("Status: "),
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 8.0},
                ),
                ParagraphNode(
                  id: "p4",
                  text: AttributedText("Team sign-off: "),
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 14.0},
                ),
                ParagraphNode(
                  id: "p5",
                  text: AttributedText(
                    "Type @ anywhere in a document to insert live People, Date, Dropdown, and Voting smart chips inline.",
                  ),
                ),
              ],
            ),
          ),
          script: (stage) async {
            final editor = stage.editor;
            await stage.focusAndPlaceCaret("p1", "Lead: ".length);
            await stage.hold(360);

            // 1. Type `@` after "Lead: " -> caret-anchored S08 `@` Search Menu opens directly beneath `@`.
            await stage.typeText("@", framesPerChar: 3);
            expect(find.byKey(const Key("docs_at_search_menu")), findsOneWidget);
            await stage.hold(520);

            // Glide and click `Amanda Hayes` -> inserts inline People Smart Chip.
            final amandaTarget = tester.getCenter(find.text("Amanda Hayes"));
            await stage.glideAndTapOffset(
              amandaTarget,
              startFrom: amandaTarget + const Offset(110, 64),
              steps: 9,
              afterMs: 220,
            );
            expect(find.byKey(const Key("docs_at_search_menu")), findsNothing);
            expect(find.text("Amanda Hayes"), findsOneWidget);

            // 2. Click end of "Launch date: ", type `@date` + Enter -> inserts inline Date Smart Chip.
            await stage.glideAndTapTextOffset("p2", "Launch date: ".length, steps: 7);
            await stage.typeText("@date", framesPerChar: 2);
            await stage.hold(260);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 220);
            expect(find.text("Nov 18, 2026"), findsOneWidget);

            // 3. Click end of "Status: ", type `@drop` + Enter -> inserts inline Dropdown Smart Chip.
            final p3Start = stage.globalOffsetForTextPosition("p3", "Status: ".length) ?? const Offset(120, 145);
            await stage.glideAndTapTextOffset(
              "p3",
              "Status: ".length,
              startFrom: p3Start + const Offset(96, 26),
              steps: 7,
            );
            await stage.typeText("@drop", framesPerChar: 2);
            await stage.hold(240);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 220);
            expect(find.text("In progress"), findsOneWidget);

            // Click the Dropdown chip -> anchored popover opens directly beneath chip; select `Approved`.
            final dropdownCenter = tester.getCenter(find.text("In progress"));
            await stage.glideAndTapOffset(
              dropdownCenter,
              startFrom: dropdownCenter + const Offset(88, 34),
              steps: 8,
              afterMs: 360,
            );
            expect(find.byKey(const Key("docs_dropdown_chip_popover")), findsOneWidget);
            await stage.glideAndTap(
              find.byKey(const Key("docs_dropdown_option_3")),
              steps: 7,
              afterMs: 240,
            );
            expect(find.text("Approved"), findsOneWidget);

            // 4. Click end of "Team sign-off: ", type `@vote` + Enter -> inserts Voting chip (`0`), click -> `+1` blue.
            await stage.glideAndTapTextOffset("p4", "Team sign-off: ".length, steps: 7);
            await stage.typeText("@vote", framesPerChar: 2);
            await stage.hold(240);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 220);
            expect(find.text("0"), findsOneWidget);

            final voteCenter = tester.getCenter(find.text("0"));
            await stage.glideAndTapOffset(
              voteCenter,
              startFrom: voteCenter + const Offset(84, 30),
              steps: 8,
              afterMs: 260,
            );
            expect(find.text("1"), findsOneWidget);

            // 5. Hero hold showcasing all 4 live inline Smart Chips.
            await stage.glideMouseTo(const Offset(552, 348), steps: 7, dispatchPointer: false);
            stage.hideCursor();
            await stage.focusAndPlaceCaret("p4", (editor.document.getNodeById("p4")! as ParagraphNode).text.length);
            await stage.hold(1150);

            // 6. Clean seamless loop reset back to Frame 0.
            final resetLabels = <String, String>{
              "p1": "Lead: ",
              "p2": "Launch date: ",
              "p3": "Status: ",
              "p4": "Team sign-off: ",
            };
            for (final entry in resetLabels.entries) {
              final node = editor.document.getNodeById(entry.key)! as ParagraphNode;
              editor.execute([
                ReplaceNodeRequest(
                  existingNodeId: node.id,
                  newNode: ParagraphNode(
                    id: node.id,
                    text: AttributedText(entry.value),
                    metadata: Map<String, dynamic>.from(node.metadata),
                  ),
                ),
              ]);
            }
            await tester.pump(const Duration(milliseconds: 20));
            await stage.focusAndPlaceCaret("p1", "Lead: ".length);
            await stage.hold(360);
          },
        );
      }

      // =======================================================================
      // Clip 09 — Blank Document Quick-Insert Pills & Building Blocks (`S04`, `S09`)
      // =======================================================================
      if (shouldRecord("09")) {
        const stageSize = Size(820, 444);
        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "doc/demos/09_building_blocks_quick_insert.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: 24,
          outputWidth: 900,
          workspace: const DocsWorkspaceScreen(
            initialPageless: false,
            initialShowLeftSidebar: false,
            initialBlankDocument: true,
            showHeaderBar: false,
            showToolbar: false,
            showRuler: false,
            showQuickInsertChips: true,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: 784,
            sheetPaddingOverride: EdgeInsets.fromLTRB(36, 22, 36, 20),
            sheetMinHeightOverride: 426,
          ),
          script: (stage) async {
            final editor = stage.editor;
            final firstNodeId = editor.document.first.id;
            await stage.focusAndPlaceCaret(firstNodeId, 0);
            expect(find.byKey(const Key("docs_blank_quick_insert_chips")), findsOneWidget);
            await stage.hold(460);

            // 1. Glide to the `Decision log` Quick-Insert pill and click -> inserts S09 Building Block table.
            final decisionLogPill = find.text("Decision log");
            final pillCenter = tester.getCenter(decisionLogPill);
            await stage.glideAndTapOffset(
              pillCenter,
              startFrom: pillCenter + const Offset(130, 80),
              steps: 10,
              afterMs: 560,
            );
            expect(find.text("Detailed decision log"), findsOneWidget);
            expect(find.byKey(const Key("docs_blank_quick_insert_chips")), findsNothing);

            // 2. Click the `In progress` Dropdown Smart Chip inside the Building Block -> switch to `Approved`.
            final inProgressChip = find.text("In progress");
            expect(inProgressChip, findsOneWidget);
            await stage.glideAndTapOffset(
              tester.getCenter(inProgressChip),
              steps: 9,
              afterMs: 360,
            );
            expect(find.byKey(const Key("docs_dropdown_chip_popover")), findsOneWidget);
            await stage.glideAndTap(
              find.byKey(const Key("docs_dropdown_option_3")),
              steps: 7,
              afterMs: 280,
            );
            expect(find.text("Approved"), findsNWidgets(2));

            // 3. Type `@email` + Enter in the trailing paragraph below -> inserts Email draft Building Block.
            final trailingId = editor.document.last.id;
            await stage.focusAndPlaceCaret(trailingId, 0);
            await stage.typeText("@email", framesPerChar: 2);
            expect(find.byKey(const Key("docs_at_search_menu")), findsOneWidget);
            await stage.hold(320);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 240);
            expect(find.text("Email draft"), findsOneWidget);

            // 4. Hero hold showcasing both live Building Blocks (`Detailed decision log` + `Email draft`).
            stage.hideCursor();
            await stage.focusAndPlaceCaret(editor.document.last.id, 0);
            await stage.hold(1250);

            // 5. Clean seamless loop reset back to blank document with Quick-Insert pills visible.
            await stage.selectAllAndDeleteForLoop(tester);
            expect(find.byKey(const Key("docs_blank_quick_insert_chips")), findsOneWidget);
          },
        );
      }

      // =======================================================================
      // Clip 10 — Interactive Tables & Docked `Table properties` Sidebar (`S10`)
      // =======================================================================
      if (shouldRecord("10")) {
        DocsTableNode buildInitialCakeTable() => DocsTableNode(
              id: "tbl_cake",
              hasStyledHeaderRow: false,
              borderColor: DocsThemeData.tableBorderDefault,
              borderWidth: 1.0,
              cellPadding: 7.5,
              columnWeights: const [1.05, 0.72, 1.53],
              rows: [
                [
                  DocsTableCell(text: AttributedText("Ingredient")),
                  DocsTableCell(text: AttributedText("Amount")),
                  DocsTableCell(text: AttributedText("Notes")),
                ],
                [
                  DocsTableCell(text: AttributedText("Flour")),
                  DocsTableCell(text: AttributedText("3 cups")),
                  DocsTableCell(text: AttributedText("Having extra on hand")),
                ],
                [
                  DocsTableCell(text: AttributedText("Baking powder")),
                  DocsTableCell(text: AttributedText("1 tbsp")),
                  DocsTableCell(text: AttributedText("Fresh tin")),
                ],
                [
                  DocsTableCell(text: AttributedText("Eggs")),
                  DocsTableCell(text: AttributedText("2")),
                  DocsTableCell(text: AttributedText("Separate yolks ahead of time")),
                ],
                [
                  DocsTableCell(text: AttributedText("Unsalted butter")),
                  DocsTableCell(text: AttributedText("2 cups")),
                  DocsTableCell(text: AttributedText("Have extra for pans")),
                ],
              ],
            );

        const introText = "Measure dry ingredients before preheating the oven so the batter mixes evenly.";
        const stageSize = Size(900, 500);
        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "doc/demos/10_tables_and_properties.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: 24,
          outputWidth: 900,
          workspace: DocsWorkspaceScreen(
            initialPageless: false,
            initialShowLeftSidebar: false,
            showHeaderBar: false,
            showToolbar: false,
            showRuler: false,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: 556,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(32, 20, 32, 20),
            sheetMinHeightOverride: 478,
            initialDocument: MutableDocument(
              nodes: [
                ParagraphNode(
                  id: "h1",
                  text: AttributedText("Cake Basics"),
                  metadata: const {
                    NodeMetadata.blockType: header1Attribution,
                    DocsNodeMetadata.spaceAfterPt: 6.0,
                  },
                ),
                ParagraphNode(
                  id: "intro",
                  text: AttributedText(introText),
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 4.0},
                ),
                buildInitialCakeTable(),
                ParagraphNode(id: "p_end", text: AttributedText()),
              ],
            ),
          ),
          script: (stage) async {
            final editor = stage.editor;
            await stage.focusAndPlaceCaret("intro", introText.length);
            await stage.hold(360);

            // 1. Click final cell -> press Tab to auto-append a new row -> type Sugar | 1 cup | Granulated.
            final lastCellFinder = find.byKey(const Key("docs_table_tbl_cake_r4_c2"));
            final lastCellCenter = tester.getCenter(lastCellFinder);
            await stage.glideAndTapOffset(
              lastCellCenter,
              startFrom: lastCellCenter + const Offset(96, 54),
              steps: 8,
              afterMs: 220,
            );
            await stage.pressKey(LogicalKeyboardKey.tab, afterMs: 180);
            expect(find.byKey(const Key("docs_table_tbl_cake_r5_c0")), findsOneWidget);

            await stage.typeIntoActiveTextField("Sugar", framesPerChar: 2);
            await stage.pressKey(LogicalKeyboardKey.tab, afterMs: 140);
            await stage.typeIntoActiveTextField("1 cup", framesPerChar: 2);
            await stage.pressKey(LogicalKeyboardKey.tab, afterMs: 140);
            await stage.typeIntoActiveTextField("Granulated", framesPerChar: 1);
            await stage.hold(220);

            // 2. Click `Properties` on the table quick-actions bar -> opens S10 docked `Table properties` sidebar.
            final propsBtn = find.byKey(const Key("docs_table_mini_properties"));
            expect(propsBtn, findsOneWidget);
            final propsCenter = tester.getCenter(propsBtn);
            await stage.glideAndTapOffset(
              propsCenter,
              startFrom: propsCenter + const Offset(-40, 120),
              steps: 9,
              dispatchPointer: true,
              afterMs: 360,
            );
            expect(find.byKey(const Key("docs_table_properties_sidebar")), findsOneWidget);
            expect(find.text("Sugar", findRichText: true), findsOneWidget);
            expect(find.text("1 cup", findRichText: true), findsOneWidget);
            expect(find.text("Granulated", findRichText: true), findsOneWidget);
            final updatedTable = editor.document.getNodeById("tbl_cake")! as DocsTableNode;
            expect(updatedTable.rowCount, 6);
            expect(updatedTable.rows[5][0].text.toPlainText(), "Sugar");
            expect(updatedTable.rows[5][1].text.toPlainText(), "1 cup");
            expect(updatedTable.rows[5][2].text.toPlainText(), "Granulated");

            // 3. Expand `Quick layouts` -> preview `Blue accent` -> apply S10 `Black header`.
            await stage.glideAndTap(
              find.byKey(const Key("docs_tp_section_quick_layouts")),
              steps: 8,
              dispatchPointer: true,
              afterMs: 240,
            );
            await stage.glideAndTap(
              find.byKey(const Key("docs_tp_layout_blue_accent")),
              steps: 6,
              dispatchPointer: true,
              afterMs: 360,
            );
            await stage.glideAndTap(
              find.byKey(const Key("docs_tp_layout_black_header")),
              steps: 6,
              dispatchPointer: true,
              afterMs: 360,
            );

            // 4. Collapse `Quick layouts`, expand `Color`, and thicken table borders to `1.5 pt`.
            await stage.glideAndTap(
              find.byKey(const Key("docs_tp_section_quick_layouts")),
              steps: 6,
              dispatchPointer: true,
              afterMs: 140,
            );
            await stage.glideAndTap(
              find.byKey(const Key("docs_tp_section_color")),
              steps: 7,
              dispatchPointer: true,
              afterMs: 220,
            );
            await stage.glideAndTap(
              find.byKey(const Key("docs_tp_border_width_1_5")),
              steps: 6,
              dispatchPointer: true,
              afterMs: 240,
            );

            // 5. Hero hold showcasing S10 Black header table + appended row + docked `Table properties` sidebar.
            stage.hideCursor();
            await stage.hold(1150);

            // 6. Seamless loop reset: close sidebar, restore initial table, refocus `intro` caret.
            await tester.tap(find.byKey(const Key("docs_table_properties_close")));
            await tester.pump(const Duration(milliseconds: 20));
            editor.execute([
              ReplaceDocsTableRequest(updatedTable: buildInitialCakeTable()),
            ]);
            await tester.pump(const Duration(milliseconds: 20));
            await stage.focusAndPlaceCaret("intro", introText.length);
            await stage.hold(360);
          },
        );
      }

      // =======================================================================
      // Clip 11 — Code Blocks & Syntax Highlighting (`S11`)
      // =======================================================================
      if (shouldRecord("11")) {
        const introText = "Embed syntax-highlighted snippets directly in your doc with triple backticks or the @ menu.";
        const stageSize = Size(900, 490);
        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "doc/demos/11_code_blocks.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: 24,
          outputWidth: 900,
          workspace: DocsWorkspaceScreen(
            initialPageless: false,
            initialShowLeftSidebar: false,
            showHeaderBar: false,
            showToolbar: false,
            showRuler: false,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: 730,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(44, 24, 44, 24),
            sheetMinHeightOverride: 468,
            initialDocument: MutableDocument(
              nodes: [
                ParagraphNode(
                  id: "h1",
                  text: AttributedText("Collaboration API"),
                  metadata: const {
                    NodeMetadata.blockType: header1Attribution,
                    DocsNodeMetadata.spaceAfterPt: 6.0,
                  },
                ),
                ParagraphNode(
                  id: "intro",
                  text: AttributedText(introText),
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 8.0},
                ),
                ParagraphNode(id: "p_code", text: AttributedText()),
              ],
            ),
          ),
          script: (stage) async {
            final editor = stage.editor;
            await stage.focusAndPlaceCaret("p_code", 0);
            await stage.hold(360);

            // 1. Type triple backticks + Enter -> creates `#EEF1F2` rounded Code Block (`Unset ▾`).
            await stage.typeText("```", framesPerChar: 3);
            await stage.hold(180);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 220);

            final codeNode = editor.document.whereType<DocsCodeBlockNode>().first;
            expect(codeNode.language, "Unset");

            // 2. Type the S11 Java collaboration snippet using real Enter & Tab indentation.
            await stage.typeText("/** Collaborate with code on Google Docs. */", framesPerChar: 1, charsPerFrame: 4);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 40);
            await stage.typeText("class Collaboration {", framesPerChar: 1, charsPerFrame: 4);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 40);
            await stage.pressKey(LogicalKeyboardKey.tab, afterMs: 30);
            await stage.typeText("private final Collaborator user;", framesPerChar: 1, charsPerFrame: 4);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 40);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 40);
            await stage.pressKey(LogicalKeyboardKey.tab, afterMs: 30);
            await stage.typeText("public static void startCollaboration() {", framesPerChar: 1, charsPerFrame: 4);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 40);
            await stage.pressKey(LogicalKeyboardKey.tab, afterMs: 20);
            await stage.pressKey(LogicalKeyboardKey.tab, afterMs: 20);
            await stage.typeText("// Set the collaborator ID and document.", framesPerChar: 1, charsPerFrame: 4);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 40);
            await stage.pressKey(LogicalKeyboardKey.tab, afterMs: 20);
            await stage.pressKey(LogicalKeyboardKey.tab, afterMs: 20);
            await stage.typeText('user.setId("doc user");', framesPerChar: 1, charsPerFrame: 4);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 40);
            await stage.pressKey(LogicalKeyboardKey.tab, afterMs: 20);
            await stage.pressKey(LogicalKeyboardKey.tab, afterMs: 20);
            await stage.typeText("user.setDoc(123);", framesPerChar: 1, charsPerFrame: 4);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 40);
            await stage.pressKey(LogicalKeyboardKey.tab, afterMs: 20);
            await stage.pressKey(LogicalKeyboardKey.tab, afterMs: 20);
            await stage.typeText("user.startCollaboration();", framesPerChar: 1, charsPerFrame: 4);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 40);
            await stage.pressKey(LogicalKeyboardKey.tab, afterMs: 20);
            await stage.typeText("}", framesPerChar: 1);
            await stage.pressKey(LogicalKeyboardKey.enter, afterMs: 40);
            await stage.typeText("}", framesPerChar: 1);
            await stage.hold(320);

            // 3. Open the S11 language dropdown (`Unset ▾`) and pick `Java` -> live syntax colors illuminate!
            final langTrigger = find.byKey(Key("docs_code_lang_${codeNode.id}"));
            expect(langTrigger, findsOneWidget);
            final langCenter = tester.getCenter(langTrigger);
            await stage.glideAndTapOffset(
              langCenter,
              startFrom: langCenter + const Offset(110, 88),
              steps: 9,
              dispatchPointer: true,
              afterMs: 420,
            );

            final javaItem = find.byKey(const Key("docs_code_lang_item_java"));
            expect(javaItem, findsOneWidget);
            await stage.glideAndTap(
              javaItem,
              steps: 8,
              dispatchPointer: true,
              afterMs: 420,
            );
            expect((editor.document.getNodeById(codeNode.id)! as DocsCodeBlockNode).language, "Java");

            // 4. Click Copy button top-right -> shows green `✓ Copied` feedback.
            final copyBtn = find.byKey(Key("docs_code_copy_${codeNode.id}"));
            expect(copyBtn, findsOneWidget);
            await stage.glideAndTap(
              copyBtn,
              steps: 10,
              dispatchPointer: true,
              afterMs: 260,
            );
            expect(find.text("Copied"), findsOneWidget);

            // 5. Hero hold showcasing S11 Java syntax-highlighted code block + Copied confirmation.
            stage.hideCursor();
            await stage.hold(1100);

            // 6. Seamless loop reset: restore initial document with empty `p_code` and caret at 0.
            final extraIds = editor.document
                .map((n) => n.id)
                .where((id) => id != "h1" && id != "intro")
                .toList();
            editor.execute([
              const ClearSelectionRequest(),
              for (final id in extraIds) DeleteNodeRequest(nodeId: id),
              InsertNodeAfterNodeRequest(
                existingNodeId: "intro",
                newNode: ParagraphNode(id: "p_code", text: AttributedText()),
              ),
            ]);
            await tester.pump(const Duration(milliseconds: 20));
            await stage.focusAndPlaceCaret("p_code", 0);
            await stage.hold(360);
          },
        );
      }

      // =======================================================================
      // Clip 12 — Hyperlinks, Anchored Popover, Preview Card & Smart Chip (`S12`)
      // =======================================================================
      if (shouldRecord("12")) {
        const p1Text =
            "Check out our findings for a complete summary of Q2 user interviews and launch milestones.";
        const p2Text =
            "Participants highlighted faster document navigation, inline smart chips, and streamlined review workflows across every team.";
        const stageSize = Size(900, 490);
        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "${outDir.path}/12_hyperlinks_popover_and_preview.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          outputWidth: 900,
          workspace: DocsWorkspaceScreen(
            initialPageless: false,
            initialShowLeftSidebar: false,
            showHeaderBar: false,
            showToolbar: false,
            showRuler: false,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: 730,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(56, 28, 56, 28),
            sheetMinHeightOverride: 468,
            initialDocument: MutableDocument(
              nodes: [
                ParagraphNode(
                  id: "h1",
                  text: AttributedText("Research Summary"),
                  metadata: const {
                    NodeMetadata.blockType: header1Attribution,
                    DocsNodeMetadata.spaceAfterPt: 6.0,
                  },
                ),
                ParagraphNode(
                  id: "p1",
                  text: AttributedText(p1Text),
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 10.0},
                ),
                ParagraphNode(
                  id: "h2",
                  text: AttributedText("Findings"),
                  metadata: const {
                    NodeMetadata.blockType: header2Attribution,
                    DocsNodeMetadata.spaceAfterPt: 6.0,
                  },
                ),
                ParagraphNode(
                  id: "p2",
                  text: AttributedText(p2Text),
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 12.0},
                ),
                ParagraphNode(
                  id: "h3",
                  text: AttributedText("Method"),
                  metadata: const {
                    NodeMetadata.blockType: header2Attribution,
                    DocsNodeMetadata.spaceAfterPt: 6.0,
                  },
                ),
                ParagraphNode(
                  id: "p3",
                  text: AttributedText(
                    "Twelve product teams participated in moderated 30-minute sessions comparing inline smart chips against standard URLs.",
                  ),
                ),
              ],
            ),
          ),
          script: (stage) async {
            final editor = stage.editor;
            final start = p1Text.indexOf("our findings");
            final end = start + "our findings".length;

            await stage.focusAndPlaceCaret("p1", p1Text.length);
            await stage.hold(360);

            // 1. Drag-select "our findings".
            final dragStartPos = stage.globalOffsetForTextPosition("p1", start)!;
            await stage.dragSelectText(
              "p1",
              start,
              end,
              startFrom: dragStartPos + const Offset(130, 80),
              glideSteps: 8,
              dragSteps: 9,
            );

            // 2. Press Cmd+K -> opens S12 anchored Link Popover directly beneath "our findings".
            await stage.pressPrimaryShortcut(LogicalKeyboardKey.keyK, afterMs: 420);
            expect(find.byKey(const Key("docs_link_popover_card")), findsOneWidget);

            // 3. Hover "Findings" heading suggestion, then glide to "2021 Research Findings" and click.
            final findingsRow = find.text("Findings").last;
            await stage.glideMouseTo(
              tester.getCenter(findingsRow),
              steps: 8,
              dispatchPointer: true,
            );
            await stage.hold(260);

            final docSuggestion = find.text("2021 Research Findings");
            expect(docSuggestion, findsOneWidget);
            await stage.glideAndTap(
              docSuggestion,
              steps: 7,
              dispatchPointer: true,
              afterMs: 420,
            );
            expect(find.byKey(const Key("docs_link_popover_card")), findsNothing);

            // 4. Glide back to the #1155CC underlined hyperlink "our findings" and click -> opens preview card.
            final linkClickPos = stage.globalOffsetForTextPosition("p1", start + 5)!;
            await stage.glideAndTapOffset(
              linkClickPos,
              steps: 9,
              dispatchPointer: true,
              afterMs: 460,
            );
            expect(find.byKey(const Key("docs_link_preview_card")), findsOneWidget);

            // 5. Click Copy for green check feedback, then click "Replace URL with: [2021 Research Findings]".
            await stage.glideAndTap(
              find.byKey(const Key("docs_link_preview_copy")),
              steps: 8,
              dispatchPointer: true,
              afterMs: 280,
            );
            await stage.glideAndTap(
              find.byKey(const Key("docs_link_preview_chip_btn")),
              steps: 8,
              dispatchPointer: true,
              afterMs: 260,
            );
            expect(find.byKey(const Key("docs_link_preview_card")), findsNothing);

            // 6. Hero hold showcasing inline Google Docs File Smart Chip pill inside the paragraph.
            stage.hideCursor();
            await stage.hold(1150);

            // 7. Seamless loop reset: restore plain p1 text and refocus caret at end of p1.
            editor.execute([
              const ClearSelectionRequest(),
              ReplaceNodeRequest(
                existingNodeId: "p1",
                newNode: ParagraphNode(
                  id: "p1",
                  text: AttributedText(p1Text),
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 10.0},
                ),
              ),
            ]);
            await tester.pump(const Duration(milliseconds: 20));
            await stage.focusAndPlaceCaret("p1", p1Text.length);
            await stage.hold(360);
          },
        );
      }

      // =======================================================================
      // Clip 13 — Inline Comments, Floating Action Pill & Emoji Reactions (`S01`, `S02`, `S05`)
      // =======================================================================
      if (shouldRecord("13")) {
        const p1Text =
            "Review Q3 rollout milestones with engineering and legal before the regional launch window opens.";
        const p2Text =
            "Eliminate document silos across product teams so every specification stays searchable and up to date.";
        const p3Text =
            "Enable real-time co-authoring with inline review threads, mentions, and lightweight team reactions.";
        const stageSize = Size(900, 490);

        Widget buildClip13Workspace() {
          final p1AttrText = AttributedText(p1Text);
          final seedStart = p1Text.indexOf("Q3 rollout milestones");
          p1AttrText.addAttribution(
            const DocsCommentAttribution("c_seed"),
            SpanRange(seedStart, seedStart + "Q3 rollout milestones".length - 1),
          );
          return DocsWorkspaceScreen(
            initialPageless: false,
            initialShowLeftSidebar: false,
            showHeaderBar: false,
            showToolbar: false,
            showRuler: false,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: 572,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(40, 24, 40, 24),
            sheetMinHeightOverride: 468,
            initialDocument: MutableDocument(
              nodes: [
                ParagraphNode(
                  id: "h1",
                  text: AttributedText("Enterprise Content Management"),
                  metadata: const {
                    NodeMetadata.blockType: header1Attribution,
                    DocsNodeMetadata.spaceAfterPt: 6.0,
                  },
                ),
                ParagraphNode(
                  id: "h2",
                  text: AttributedText("1. Introduction"),
                  metadata: const {
                    NodeMetadata.blockType: header2Attribution,
                    DocsNodeMetadata.spaceAfterPt: 4.0,
                  },
                ),
                ParagraphNode(
                  id: "p1",
                  text: p1AttrText,
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 10.0},
                ),
                ParagraphNode(
                  id: "h3",
                  text: AttributedText("2. Business Objectives"),
                  metadata: const {
                    NodeMetadata.blockType: header2Attribution,
                    DocsNodeMetadata.spaceAfterPt: 4.0,
                  },
                ),
                ParagraphNode(
                  id: "p2",
                  text: AttributedText(p2Text),
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 8.0},
                ),
                ParagraphNode(
                  id: "p3",
                  text: AttributedText(p3Text),
                  metadata: const {DocsNodeMetadata.spaceAfterPt: 10.0},
                ),
                ParagraphNode(
                  id: "h4",
                  text: AttributedText("3. Next Steps"),
                  metadata: const {
                    NodeMetadata.blockType: header2Attribution,
                    DocsNodeMetadata.spaceAfterPt: 4.0,
                  },
                ),
                ParagraphNode(
                  id: "p4",
                  text: AttributedText(
                    "Share sign-off notes directly in the margin before Friday's architecture checkpoint.",
                  ),
                ),
              ],
            ),
            initialComments: [
              DocsCommentThread(
                id: "c_seed",
                tabId: "tab_1",
                anchorNodeId: "p1",
                quotedText: "Q3 rollout milestones",
                authorName: "Adam Lee",
                authorInitials: "AL",
                avatarColor: const Color(0xFF00796B),
                timestamp: "10:14 AM",
                body: "@Susan Johnson Can you confirm launch dates?",
                emojiReactions: {"👍": 1},
              ),
            ],
          );
        }

        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "${outDir.path}/13_inline_comments_and_reactions.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          outputWidth: 900,
          workspaceBuilder: buildClip13Workspace,
          script: (stage) async {
            await stage.focusAndPlaceCaret("p3", p3Text.length);
            await stage.hold(360);

            // 1. Drag-select "Eliminate document silos" -> floating S05 selection action pill appears.
            final s1 = p2Text.indexOf("Eliminate document silos");
            final e1 = s1 + "Eliminate document silos".length;
            final s1Pos = stage.globalOffsetForTextPosition("p2", s1)!;
            await stage.dragSelectText(
              "p2",
              s1,
              e1,
              startFrom: s1Pos + const Offset(110, 70),
              glideSteps: 7,
              dragSteps: 8,
            );
            expect(find.byKey(const Key("docs_selection_action_pill")), findsOneWidget);
            await stage.hold(220);

            // 2. Click Add comment on the floating pill -> opens elevated white DocsDraftCommentCard.
            await stage.glideAndTap(
              find.byKey(const Key("docs_selection_add_comment")),
              steps: 9,
              dispatchPointer: true,
              afterMs: 220,
            );
            expect(find.byKey(const Key("docs_draft_comment_card")), findsOneWidget);

            // 3. Type @mention comment and click Comment button to post.
            await stage.typeIntoActiveTextField(
              "@Susan Johnson Love this framing!",
              framesPerChar: 1,
              charsPerFrame: 2,
            );
            await stage.hold(160);
            await stage.glideAndTap(
              find.byKey(const Key("docs_draft_comment_submit")),
              steps: 7,
              dispatchPointer: true,
              afterMs: 320,
            );
            expect(find.byKey(const Key("docs_draft_comment_card")), findsNothing);

            // 4. Click 👍 1 on Adam Lee's card (1 -> 2) and add 🔥 via inline emoji picker.
            await stage.glideAndTap(
              find.byKey(const Key("docs_comment_reaction_c_seed_thumbs_up")),
              steps: 8,
              dispatchPointer: true,
              afterMs: 220,
            );
            await stage.glideAndTap(
              find.byKey(const Key("docs_comment_add_reaction_c_seed")),
              steps: 6,
              dispatchPointer: true,
              afterMs: 240,
            );
            await stage.glideAndTap(
              find.byKey(const Key("docs_comment_pick_c_seed_fire")),
              steps: 6,
              dispatchPointer: true,
              afterMs: 280,
            );

            // 5. Drag-select "real-time co-authoring" -> open pill emoji bar -> click ❤️ for standalone S02 pill.
            final s2 = p3Text.indexOf("real-time co-authoring");
            final e2 = s2 + "real-time co-authoring".length;
            await stage.dragSelectText(
              "p3",
              s2,
              e2,
              glideSteps: 9,
              dragSteps: 8,
            );
            await stage.glideAndTap(
              find.byKey(const Key("docs_selection_add_reaction")),
              steps: 8,
              dispatchPointer: true,
              afterMs: 260,
            );
            expect(find.byKey(const Key("docs_selection_emoji_bar")), findsOneWidget);
            await stage.glideAndTap(
              find.byKey(const Key("docs_pill_emoji_heart")),
              steps: 7,
              dispatchPointer: true,
              afterMs: 220,
            );
            expect(find.byKey(const Key("docs_selection_emoji_bar")), findsNothing);

            // 6. Hero hold showcasing yellow highlights, right-margin comment cards, and emoji reactions.
            stage.hideCursor();
            await stage.hold(1150);

            // 7. Seamless loop reset back to Frame 0.
            await stage.resetWorkspace();
            await stage.focusAndPlaceCaret("p3", p3Text.length);
            await stage.hold(360);
          },
        );
      }

      // =========================================================================
      // Clip 14: Suggesting Mode — Tracked Edits, Replace Card, Accept & Reject
      // =========================================================================
      if (shouldRecord("14_suggesting_mode")) {
        const stageSize = Size(932, 490);
        const b1Text = "Improve document organization: Eliminate document silos so teams can quickly find what they need.";
        const b2Text = "improved collaboration: Facilitate seamless document sharing and real-time co-authoring.";
        const b3Text = "Strengthen security: Implement robust controls across desktop and mobile teams to protect sensitive data.";
        const b4Text = "Increase workflow efficiency: Streamline document review and approval processes across departments.";
        const b5Text = "Reduce storage costs: Consolidate documents into a central repository, minimizing reliance on physical storage.";

        AttributedText boldLead(String text, String lead, {Attribution? extraAttr, String? extraSub}) {
          final spans = AttributedSpans()
            ..addAttribution(
              newAttribution: boldAttribution,
              start: 0,
              end: lead.length - 1,
            );
          if (extraAttr != null && extraSub != null) {
            final idx = text.indexOf(extraSub);
            if (idx >= 0) {
              spans.addAttribution(
                newAttribution: extraAttr,
                start: idx,
                end: idx + extraSub.length - 1,
              );
            }
          }
          return AttributedText(text, spans);
        }

        Widget buildClip14Workspace() {
          return DocsWorkspaceScreen(
            showHeaderBar: false,
            showToolbar: true,
            showRuler: false,
            initialShowLeftSidebar: false,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: 604,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(36, 20, 36, 20),
            sheetMinHeightOverride: 406,
            initialDocument: MutableDocument(
              nodes: [
                ParagraphNode(
                  id: "h2",
                  text: AttributedText("2. Business Objectives"),
                  metadata: const {NodeMetadata.blockType: header2Attribution},
                ),
                ListItemNode.unordered(
                  id: "b1",
                  text: boldLead(b1Text, "Improve document organization:"),
                ),
                ListItemNode.unordered(
                  id: "b2",
                  text: boldLead(b2Text, "improved collaboration:"),
                ),
                ListItemNode.unordered(
                  id: "b3",
                  text: boldLead(
                    b3Text,
                    "Strengthen security:",
                    extraAttr: const DocsSuggestedInsertionAttribution("sug_seed"),
                    extraSub: "and mobile ",
                  ),
                ),
                ListItemNode.unordered(
                  id: "b4",
                  text: boldLead(b4Text, "Increase workflow efficiency:"),
                ),
                ListItemNode.unordered(
                  id: "b5",
                  text: boldLead(b5Text, "Reduce storage costs:"),
                ),
              ],
            ),
            initialSuggestions: [
              DocsSuggestionItem(
                id: "sug_seed",
                tabId: "tab_1",
                nodeId: "b3",
                authorName: "Adam Lee",
                authorInitials: "AL",
                avatarColor: const Color(0xFF00796B),
                timestamp: "2:30 PM",
                actionLabel: "Add",
                summaryText: '"and mobile"',
              ),
            ],
          );
        }

        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "${outDir.path}/14_suggesting_mode.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          outputWidth: 900,
          workspaceBuilder: buildClip14Workspace,
          script: (stage) async {
            await stage.focusAndPlaceCaret("b5", b5Text.length);
            await stage.hold(360);

            // 1. Click right-pinned Editing pill on M3 toolbar -> select Suggesting (pill turns #D3E3FD blue).
            await stage.glideAndTapOffset(
              tester.getCenter(find.byKey(const Key("docs_tb_mode_switcher"))),
              startFrom: const Offset(690, 120),
              steps: 9,
              dispatchPointer: true,
              afterMs: 260,
            );
            expect(find.byKey(const Key("docs_mode_item_suggesting")), findsOneWidget);
            await stage.glideAndTap(
              find.byKey(const Key("docs_mode_item_suggesting")),
              steps: 7,
              dispatchPointer: true,
              afterMs: 300,
            );
            expect(find.text("Suggesting"), findsOneWidget);

            // 2. Drag-select "improved " in bullet 2 and press Backspace -> green strikethrough + Delete card.
            await stage.dragSelectText(
              "b2",
              0,
              "improved ".length,
              glideSteps: 10,
              dragSteps: 7,
            );
            await stage.hold(140);
            await stage.pressKey(LogicalKeyboardKey.backspace, afterMs: 320);

            // Capture the dynamically created suggestion ID from b2's deletion span.
            final editor = tester.widget<SuperEditor>(find.byType(SuperEditor)).editor;
            final b2AfterDel = editor.document.getNodeById("b2")! as ListItemNode;
            final replaceId = b2AfterDel.text
                .getAllAttributionsAt(0)
                .whereType<DocsSuggestedDeletionAttribution>()
                .first
                .suggestionId;
            expect(find.byKey(Key("docs_suggestion_card_$replaceId")), findsOneWidget);

            // 3. Type "Enhanced " -> coalesces live into green inline Replace diff + Replace margin card!
            await stage.typeText("Enhanced ", framesPerChar: 2);
            expect(find.text("Replace"), findsOneWidget);
            expect(find.text('"improved" with "Enhanced"'), findsOneWidget);
            await stage.hold(780);

            // 4. Click Accept (✓) on the Replace card -> commits "Enhanced " and deletes "improved ".
            await stage.glideAndTap(
              find.byKey(Key("docs_accept_suggestion_$replaceId")),
              steps: 9,
              dispatchPointer: true,
              afterMs: 420,
            );
            expect(find.byKey(Key("docs_suggestion_card_$replaceId")), findsNothing);

            // 5. Click Reject (✕) on Adam Lee's seeded Add card -> removes "and mobile " cleanly.
            await stage.glideAndTap(
              find.byKey(const Key("docs_reject_suggestion_sug_seed")),
              steps: 7,
              dispatchPointer: true,
              afterMs: 260,
            );
            expect(find.byKey(const Key("docs_suggestion_card_sug_seed")), findsNothing);

            // 6. Park mouse off the margin column so no hover tooltip lingers, then hold hero state.
            await stage.glideMouseTo(const Offset(560, 440), steps: 6, dispatchPointer: true);
            stage.hideCursor();
            await stage.hold(1050);

            // 7. Seamless loop reset back to Frame 0.
            await stage.resetWorkspace();
            await stage.focusAndPlaceCaret("b5", b5Text.length);
            await stage.hold(360);
          },
        );
      }

      // =========================================================================
      // Clip 15: Document Tabs & Outline — Multi-Tab Tree, Outline Jump & Subtabs
      // =========================================================================
      if (shouldRecord("15_document_tabs_and_outline")) {
        const stageSize = Size(900, 490);

        Widget buildClip15Workspace() {
          final overviewDoc = MutableDocument(
            nodes: [
              ParagraphNode(
                id: "t1",
                text: AttributedText("Cymbal on-the-go"),
                metadata: const {NodeMetadata.blockType: docsTitleBlockAttribution},
              ),
              ParagraphNode(
                id: "h1",
                text: AttributedText("Project Description"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ParagraphNode(
                id: "p1",
                text: AttributedText(
                  "The goal of this project is to create a mobile application that healthcare providers can use to manage their patients' care, track medications, appointments, referrals, and vital signs.",
                ),
              ),
              ParagraphNode(
                id: "h2",
                text: AttributedText("Project Goals"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ListItemNode.unordered(
                id: "g1",
                text: AttributedText("Deliver offline-first patient charts across clinic tablets and mobile phones."),
              ),
              ListItemNode.unordered(
                id: "g2",
                text: AttributedText("Reduce nurse handoff time by 35% with real-time medication alerts."),
              ),
              ListItemNode.unordered(
                id: "g3",
                text: AttributedText("Streamline pharmacy referrals with zero duplicate data entry across departments."),
              ),
              ListItemNode.unordered(
                id: "g4",
                text: AttributedText("Surface real-time lab summaries directly inside clinician handoff sheets."),
              ),
              ParagraphNode(
                id: "p2",
                text: AttributedText(
                  "Clinical leads across cardiology, primary care, and outpatient triage reviewed early prototypes to validate single-handed charting flows on ward rounds.",
                ),
              ),
              ParagraphNode(
                id: "p2b",
                text: AttributedText(
                  "Weekly usability checkpoints ensure every medication reconciliation workflow meets hospital accessibility and latency standards.",
                ),
              ),
              ParagraphNode(
                id: "p2c",
                text: AttributedText(
                  "Nursing supervisors and pharmacy directors review adoption metrics each Friday to confirm handoff reliability before expanding ward coverage.",
                ),
              ),
              ParagraphNode(
                id: "h3",
                text: AttributedText("Launch Readiness"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ParagraphNode(
                id: "p3",
                text: AttributedText(
                  "All HIPAA encryption audits, SSO provisioning checks, and hospital Wi-Fi failover drills are scheduled to close prior to the Phase 1 pilot cohort.",
                ),
              ),
              ParagraphNode(
                id: "p4",
                text: AttributedText(
                  "On-call engineering and clinical support playbooks will be published to the Launch Portal two weeks ahead of general rollout.",
                ),
              ),
              ParagraphNode(
                id: "p5",
                text: AttributedText(
                  "Regional clinic directors receive automated readiness dashboards summarizing device enrollment, sync health, and clinician onboarding progress.",
                ),
              ),
            ],
          );

          final timelineDoc = MutableDocument(
            nodes: [
              ParagraphNode(
                id: "tl_title",
                text: AttributedText("Delivery Timeline"),
                metadata: const {NodeMetadata.blockType: docsTitleBlockAttribution},
              ),
              ParagraphNode(
                id: "tl_h1",
                text: AttributedText("Q3 Milestones"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ListItemNode.unordered(
                id: "tl_b1",
                text: AttributedText("Aug 12 — Complete clinical beta across 4 regional clinics."),
              ),
              ListItemNode.unordered(
                id: "tl_b2",
                text: AttributedText("Sep 03 — Finalize security penetration testing and audit sign-off."),
              ),
              ListItemNode.unordered(
                id: "tl_b3",
                text: AttributedText("Sep 24 — General availability launch across all care teams."),
              ),
              ParagraphNode(
                id: "tl_h2",
                text: AttributedText("Release Sign-Off"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ParagraphNode(
                id: "tl_p1",
                text: AttributedText(
                  "Product, Security, and Clinical Operations leads review readiness weekly every Tuesday morning.",
                ),
              ),
            ],
          );

          final requirementsDoc = MutableDocument(
            nodes: [
              ParagraphNode(
                id: "req_title",
                text: AttributedText("Core Requirements"),
                metadata: const {NodeMetadata.blockType: docsTitleBlockAttribution},
              ),
              ParagraphNode(
                id: "req_h1",
                text: AttributedText("Offline Sync"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ParagraphNode(
                id: "req_p1",
                text: AttributedText("All clinical notes queue locally and reconcile automatically once connectivity returns."),
              ),
            ],
          );

          final researchDoc = MutableDocument(
            nodes: [
              ParagraphNode(
                id: "rs_title",
                text: AttributedText("User Research"),
                metadata: const {NodeMetadata.blockType: docsTitleBlockAttribution},
              ),
              ParagraphNode(
                id: "rs_h1",
                text: AttributedText("Clinician Interviews"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ParagraphNode(
                id: "rs_p1",
                text: AttributedText(
                  "Interviewed 24 nurses and primary care clinicians across four hospitals to map high-frequency charting workflows.",
                ),
              ),
              ParagraphNode(
                id: "rs_h2",
                text: AttributedText("Key Findings"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ListItemNode.unordered(
                id: "rs_b1",
                text: AttributedText("Clinicians need one-tap access to active prescriptions during patient handoffs."),
              ),
              ListItemNode.unordered(
                id: "rs_b2",
                text: AttributedText("Sub-second search across recent lab summaries saves over 18 minutes per shift."),
              ),
            ],
          );

          final quantDoc = MutableDocument(
            nodes: [
              ParagraphNode(
                id: "q_title",
                text: AttributedText("Quantitative Metrics"),
                metadata: const {NodeMetadata.blockType: docsTitleBlockAttribution},
              ),
              ParagraphNode(
                id: "q_h1",
                text: AttributedText("Adoption Funnel"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ParagraphNode(
                id: "q_p1",
                text: AttributedText("Weekly active clinician retention reached 91% in the second week of pilot testing."),
              ),
            ],
          );

          return DocsWorkspaceScreen(
            showHeaderBar: false,
            showToolbar: false,
            showRuler: false,
            initialShowLeftSidebar: true,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: true,
            sheetWidthOverride: 590,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(42, 26, 42, 28),
            sheetMinHeightOverride: 446,
            initialTabs: [
              DocsInitialTabSpec(
                id: "overview",
                title: "Project overview",
                emoji: "📌",
                document: overviewDoc,
              ),
              DocsInitialTabSpec(
                id: "timeline",
                title: "Timeline",
                emoji: "🗓️",
                parentId: "overview",
                document: timelineDoc,
              ),
              DocsInitialTabSpec(
                id: "requirements",
                title: "Requirements",
                emoji: "📋",
                parentId: "overview",
                document: requirementsDoc,
              ),
              DocsInitialTabSpec(
                id: "research",
                title: "Research",
                emoji: "🔍",
                document: researchDoc,
              ),
              DocsInitialTabSpec(
                id: "quant",
                title: "Quant",
                emoji: "📈",
                parentId: "research",
                document: quantDoc,
              ),
            ],
          );
        }

        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "${outDir.path}/15_document_tabs_and_outline.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          outputWidth: 900,
          crf: 18,
          workspaceBuilder: buildClip15Workspace,
          script: (stage) async {
            await stage.focusAndPlaceCaret("h1", 0);
            await stage.ensureCaretOpaque();
            await stage.hold(360);

            // 1. Click "Launch Readiness" in the inline Document Outline -> smooth scroll + blue highlight!
            await stage.glideAndTapOffset(
              tester.getCenter(find.byKey(const Key("docs_outline_h3"))),
              startFrom: const Offset(360, 140),
              steps: 9,
              dispatchPointer: true,
              afterMs: 620,
            );

            // 2. Click "Research" parent tab, open ⋮ menu -> Add subtab!
            await stage.glideAndTap(
              find.byKey(const Key("docs_tab_research")),
              steps: 8,
              dispatchPointer: true,
              afterMs: 420,
            );
            await stage.glideAndTap(
              find.byKey(const Key("docs_tab_menu_research")),
              steps: 7,
              dispatchPointer: true,
              afterMs: 380,
            );
            expect(find.byKey(const Key("docs_tab_menu_subtab")), findsOneWidget);
            await stage.glideAndTap(
              find.byKey(const Key("docs_tab_menu_subtab")),
              steps: 7,
              dispatchPointer: true,
              afterMs: 480,
            );
            expect(find.text("Subtab 6"), findsAtLeastNWidgets(1));

            // 3. Switch to "Timeline" subtab -> active blue pill + inline outline + rich Delivery Timeline doc.
            await stage.glideAndTap(
              find.byKey(const Key("docs_tab_timeline")),
              steps: 8,
              dispatchPointer: true,
              afterMs: 520,
            );
            expect(find.byKey(const Key("docs_outline_tl_h1")), findsOneWidget);

            // 4. Collapse left sidebar -> full-width centered sheet + floating top-left expand button (`S02`).
            await stage.glideAndTap(
              find.byKey(const Key("docs_collapse_left_sidebar")),
              steps: 8,
              dispatchPointer: true,
              afterMs: 560,
            );
            expect(find.byKey(const Key("docs_expand_left_sidebar")), findsOneWidget);

            // 5. Re-expand left sidebar via floating toggle button.
            await stage.glideAndTap(
              find.byKey(const Key("docs_expand_left_sidebar")),
              steps: 6,
              dispatchPointer: true,
              afterMs: 260,
            );
            expect(find.byKey(const Key("docs_left_sidebar")), findsOneWidget);

            // 6. Park mouse off sidebar (avoid hover tooltips) and hold hero frame.
            await stage.glideMouseTo(const Offset(560, 430), steps: 7, dispatchPointer: true);
            stage.hideCursor();
            await stage.hold(950);

            // 7. Seamless loop reset back to Frame 0.
            await stage.resetWorkspace();
            await stage.focusAndPlaceCaret("h1", 0);
            await stage.ensureCaretOpaque();
            await stage.hold(420);
          },
        );
      }

      // =========================================================================
      // Clip 16: Find & Replace — Live Green Highlights, Match Case & Replace All
      // =========================================================================
      if (shouldRecord("16_find_and_replace")) {
        const stageSize = Size(900, 396);

        Widget buildClip16Workspace() {
          final doc = MutableDocument(
            nodes: [
              ParagraphNode(
                id: "title",
                text: AttributedText("Project Aurora"),
                metadata: const {NodeMetadata.blockType: docsTitleBlockAttribution},
              ),
              ParagraphNode(
                id: "h1",
                text: AttributedText("Rollout Overview"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ParagraphNode(
                id: "p1",
                text: AttributedText(
                  "The aurora sync engine is undergoing final validation across four regional clinics before next month's pilot.",
                ),
              ),
              ParagraphNode(
                id: "h2",
                text: AttributedText("Regional Milestones"),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ListItemNode.unordered(
                id: "b1",
                text: AttributedText("Deploy Aurora build 2.4 to outpatient triage tablets across regional wards."),
              ),
              ListItemNode.unordered(
                id: "b2",
                text: AttributedText("Verify offline aurora failover caching under simulated hospital Wi-Fi drops."),
              ),
              ListItemNode.unordered(
                id: "b3",
                text: AttributedText("Publish Aurora readiness scorecards for clinical leads before general rollout."),
              ),
              ParagraphNode(
                id: "p2",
                text: AttributedText(
                  "Weekly launch reviews track device enrollment, latency targets, and clinician feedback across every pilot site.",
                ),
              ),
            ],
          );

          return DocsWorkspaceScreen(
            showHeaderBar: false,
            showToolbar: false,
            showRuler: false,
            initialShowLeftSidebar: false,
            showQuickInsertChips: false,
            showCollaboratorBadge: false,
            showCollapsedSidebarButton: false,
            sheetWidthOverride: 760,
            sheetPaddingOverride: const EdgeInsets.fromLTRB(52, 22, 52, 18),
            sheetMinHeightOverride: 364,
            initialDocument: doc,
          );
        }

        await _recordWorkspaceDemo(
          tester: tester,
          outputPath: "${outDir.path}/16_find_and_replace.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          outputWidth: 900,
          crf: 18,
          workspaceBuilder: buildClip16Workspace,
          script: (stage) async {
            await stage.focusAndPlaceCaret("h1", 0);
            await stage.ensureCaretOpaque();
            await stage.hold(300);

            // 1. Cmd+F opens the compact floating Find bar at top-right.
            await stage.pressPrimaryShortcut(LogicalKeyboardKey.keyF, afterMs: 200);
            expect(find.byKey(const Key("docs_find_replace_card")), findsOneWidget);

            // 2. Type "Aurora" -> live 1 of 5 counter + all 5 Google Docs green highlights pop in!
            await stage.typeIntoActiveTextField("Aurora", framesPerChar: 1);
            expect(find.text("1 of 5"), findsOneWidget);
            expect(find.byKey(const Key("docs_find_highlights_underlay")), findsOneWidget);
            await stage.hold(360);

            // 3. Step through matches with Next (`↓`) -> active vivid green highlight jumps down!
            await stage.glideAndTapOffset(
              tester.getCenter(find.byKey(const Key("docs_find_next"))),
              startFrom: const Offset(560, 140),
              steps: 6,
              dispatchPointer: true,
              afterMs: 280,
            );
            expect(find.text("2 of 5"), findsOneWidget);

            await stage.glideAndTap(
              find.byKey(const Key("docs_find_next")),
              steps: 2,
              dispatchPointer: true,
              afterMs: 280,
            );
            expect(find.text("3 of 5"), findsOneWidget);

            // 4. Click `⋮` (More options) to expand Find & Replace controls.
            await stage.glideAndTap(
              find.byKey(const Key("docs_find_toggle_replace")),
              steps: 4,
              dispatchPointer: true,
              afterMs: 280,
            );
            expect(find.byKey(const Key("docs_replace_input")), findsOneWidget);

            // 5. Toggle "Match case" -> narrows from 5 matches down to 3 capitalized "Aurora" matches!
            await stage.glideAndTap(
              find.byKey(const Key("docs_find_match_case")),
              steps: 6,
              dispatchPointer: true,
              afterMs: 420,
            );
            expect(find.text("3 of 3"), findsOneWidget);

            // Uncheck "Match case" so all 5 matches (both cases) return before replacing.
            await stage.glideAndTap(
              find.byKey(const Key("docs_find_match_case")),
              steps: 2,
              dispatchPointer: true,
              afterMs: 260,
            );
            expect(find.text("3 of 5"), findsOneWidget);

            // 6. Focus "Replace with" and type "Solstice".
            await stage.glideAndTap(
              find.byKey(const Key("docs_replace_input")),
              steps: 5,
              dispatchPointer: true,
              afterMs: 140,
            );
            await stage.typeIntoActiveTextField("Solstice", framesPerChar: 1);
            await stage.hold(220);

            // 7. Click "Replace" -> replaces match #3 only (4 matches remain, active highlight advances).
            await stage.glideAndTap(
              find.byKey(const Key("docs_find_replace_one")),
              steps: 6,
              dispatchPointer: true,
              afterMs: 320,
            );
            expect(find.text("3 of 4"), findsOneWidget);

            // 8. Click "Replace all" -> atomically replaces all remaining 4 occurrences ("0 of 0").
            await stage.glideAndTap(
              find.byKey(const Key("docs_find_replace_all")),
              steps: 5,
              dispatchPointer: true,
              afterMs: 360,
            );
            expect(find.text("0 of 0"), findsOneWidget);

            // 9. Dismiss Find bar via `✕` button, hide cursor, and hold the clean "Project Solstice" hero frame!
            await stage.glideAndTap(
              find.byKey(const Key("docs_find_close")),
              steps: 6,
              dispatchPointer: true,
              afterMs: 140,
            );
            expect(find.byKey(const Key("docs_find_replace_card")), findsNothing);
            await stage.glideMouseTo(const Offset(560, 360), steps: 5, dispatchPointer: true);
            stage.hideCursor();
            await stage.hold(820);

            // 10. Seamless loop reset back to Frame 0.
            await stage.resetWorkspace();
            await stage.focusAndPlaceCaret("h1", 0);
            await stage.ensureCaretOpaque();
            await stage.hold(340);
          },
        );
      }
    },
  );
}

// =============================================================================
// Recording Harness Infrastructure
// =============================================================================

Future<void> _recordWorkspaceDemo({
  required WidgetTester tester,
  required String outputPath,
  required Size logicalSize,
  required double pixelRatio,
  required int fps,
  Widget? workspace,
  Widget Function()? workspaceBuilder,
  required Future<void> Function(_DemoStageDriver stage) script,
  Rect? cropRect,
  int? outputWidth,
  int crf = 22,
}) async {
  assert(workspace != null || workspaceBuilder != null, "Provide workspace or workspaceBuilder");
  await tester.binding.setSurfaceSize(logicalSize);

  final boundaryKey = GlobalKey();
  final cursorNotifier = ValueNotifier<_DemoCursorState>(
    const _DemoCursorState(position: Offset(-50, -50), visible: false),
  );
  final epochNotifier = ValueNotifier<int>(0);

  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: MediaQuery(
        data: MediaQueryData(
          size: logicalSize,
          devicePixelRatio: pixelRatio,
          platformBrightness: Brightness.light,
        ),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: DocsThemeData.primaryBlue,
              brightness: Brightness.light,
            ),
            fontFamily: DocsThemeData.uiFontFamily,
            fontFamilyFallback: DocsThemeData.uiFontFallback,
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
          home: ValueListenableBuilder<int>(
            valueListenable: epochNotifier,
            builder: (_, epoch, _) => KeyedSubtree(
              key: ValueKey(epoch),
              child: workspaceBuilder != null ? workspaceBuilder() : workspace!,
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
      crf: crf,
    ),
  ))!;

  final driver = _DemoStageDriver(
    tester: tester,
    boundaryKey: boundaryKey,
    cursorNotifier: cursorNotifier,
    recorder: recorder,
    pixelRatio: pixelRatio,
    fps: fps,
    onResetWorkspace: () async {
      epochNotifier.value += 1;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
    },
  );

  try {
    await script(driver);
  } finally {
    await driver.dispose();
    epochNotifier.dispose();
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
  final double clickPulse;
}

class _MacCursorPainter extends CustomPainter {
  const _MacCursorPainter(this.state);

  final _DemoCursorState state;

  @override
  void paint(Canvas canvas, Size size) {
    if (!state.visible) {
      return;
    }

    // Subtle Google Docs Blue click ring when clicking
    if (state.clickPulse > 0) {
      final radius = 8.0 + state.clickPulse * 14.0;
      final alpha = (1.0 - state.clickPulse).clamp(0.0, 1.0) * 0.55;
      canvas.drawCircle(
        state.position,
        radius,
        Paint()
          ..color = DocsThemeData.primaryBlue.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    // Crisp macOS arrow cursor with white border + soft shadow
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
    int crf = 22,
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
        "$crf",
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
    this.onResetWorkspace,
  });

  final WidgetTester tester;
  final GlobalKey boundaryKey;
  final ValueNotifier<_DemoCursorState> cursorNotifier;
  final _FfmpegRawRecorder recorder;
  final double pixelRatio;
  final int fps;
  final Future<void> Function()? onResetWorkspace;
  TestGesture? _hoverMouse;

  SuperEditor get superEditorWidget => tester.widget<SuperEditor>(find.byType(SuperEditor));
  Editor get editor => superEditorWidget.editor;

  Duration get _frameDuration => Duration(microseconds: (1000000 / fps).round());

  Future<void> resetWorkspace() async {
    await onResetWorkspace?.call();
  }

  Future<void> focusAndPlaceCaret(String nodeId, int offset) async {
    superEditorWidget.focusNode?.requestFocus();
    await tester.pump();
    placeCaret(nodeId, offset);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pump(const Duration(milliseconds: 20));
    await ensureCaretOpaque();
  }

  Future<void> ensureCaretOpaque() async {
    final caretFinder = find.byKey(DocumentKeys.caret);
    expect(caretFinder, findsOneWidget, reason: "Desktop caret must be mounted and visible when editor is focused");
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

  Future<void> dragSelectText(
    String nodeId,
    int start,
    int end, {
    Offset? startFrom,
    int glideSteps = 10,
    int dragSteps = 10,
  }) async {
    final startPos = globalOffsetForTextPosition(nodeId, start);
    final endPos = globalOffsetForTextPosition(nodeId, end);
    if (startPos == null || endPos == null) {
      selectRange(nodeId, start, end);
      await hold(180);
      return;
    }

    await glideMouseTo(startPos, startFrom: startFrom, steps: glideSteps, dispatchPointer: false);
    placeCaret(nodeId, start);
    await tester.pump(_frameDuration);
    await captureFrame();

    for (var i = 1; i <= dragSteps; i++) {
      final t = Curves.easeInOutCubic.transform(i / dragSteps);
      final curOffset = (start + (end - start) * t).round();
      final pos = globalOffsetForTextPosition(nodeId, curOffset) ?? Offset.lerp(startPos, endPos, t)!;
      cursorNotifier.value = _DemoCursorState(position: pos, visible: true);
      selectRange(nodeId, start, curOffset);
      await tester.pump(_frameDuration);
      await captureFrame();
    }
    selectRange(nodeId, start, end);
    await hold(180);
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

  Future<void> indentActiveListItem({int settleFrames = 3}) async {
    final nodeId = editor.composer.selection?.extent.nodeId;
    if (nodeId == null) {
      return;
    }
    editor.execute([IndentListItemRequest(nodeId: nodeId)]);
    await tester.pump(_frameDuration);
    await captureFrame(repeat: settleFrames);
  }

  Future<void> unindentActiveListItem({int settleFrames = 3}) async {
    final nodeId = editor.composer.selection?.extent.nodeId;
    if (nodeId == null) {
      return;
    }
    editor.execute([UnIndentListItemRequest(nodeId: nodeId)]);
    await tester.pump(_frameDuration);
    await captureFrame(repeat: settleFrames);
  }

  Future<void> typeText(
    String text, {
    int framesPerChar = 2,
    int charsPerFrame = 1,
    bool animateEveryFrame = false,
  }) async {
    cursorNotifier.value = _DemoCursorState(
      position: cursorNotifier.value.position,
      visible: false,
    );
    var i = 0;
    while (i < text.length) {
      if (text[i] == "\n") {
        editor.execute([InsertNewlineAtCaretRequest()]);
        i += 1;
      } else {
        final step = charsPerFrame < 1 ? 1 : charsPerFrame;
        final end = math.min<int>(text.length, i + step);
        final nlIdx = text.indexOf("\n", i);
        final chunkEnd = (nlIdx != -1 && nlIdx < end) ? nlIdx : end;
        editor.execute([InsertPlainTextAtCaretRequest(text.substring(i, chunkEnd))]);
        i = chunkEnd;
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

  Future<void> typeIntoActiveTextField(
    String text, {
    int framesPerChar = 2,
    int charsPerFrame = 1,
  }) async {
    hideCursor();
    final editableFinder = find.byType(EditableText);
    expect(editableFinder, findsWidgets);
    await tester.showKeyboard(editableFinder.last);
    final editableState = tester.state<EditableTextState>(editableFinder.last);
    final buffer = StringBuffer(editableState.textEditingValue.text);
    final step = charsPerFrame < 1 ? 1 : charsPerFrame;
    for (var i = 0; i < text.length; i += step) {
      final end = math.min<int>(text.length, i + step);
      buffer.write(text.substring(i, end));
      tester.testTextInput.enterText(buffer.toString());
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
    bool dispatchPointer = false,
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
    await ensureCaretOpaque();
    await hold(420);
  }

  Future<void> glideAndTap(
    Finder finder, {
    int steps = 14,
    bool dispatchPointer = false,
    int afterMs = 340,
  }) async {
    await glideAndTapOffset(
      tester.getCenter(finder),
      steps: steps,
      dispatchPointer: dispatchPointer,
      afterMs: afterMs,
    );
  }

  Future<void> pressKey(
    LogicalKeyboardKey key, {
    int afterMs = 220,
  }) async {
    await tester.sendKeyEvent(key);
    await recordAnimation(afterMs);
  }

  Future<void> pressPrimaryShortcut(
    LogicalKeyboardKey key, {
    int afterMs = 260,
  }) async {
    final mod = defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.iOS
        ? LogicalKeyboardKey.metaLeft
        : LogicalKeyboardKey.controlLeft;
    await tester.sendKeyDownEvent(mod);
    await tester.sendKeyEvent(key);
    await tester.sendKeyUpEvent(mod);
    await recordAnimation(afterMs);
  }

  Future<void> glideAndTapOffset(
    Offset target, {
    Offset? startFrom,
    int steps = 14,
    bool dispatchPointer = false,
    int afterMs = 340,
  }) async {
    await glideMouseTo(target, startFrom: startFrom, steps: steps, dispatchPointer: dispatchPointer);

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
    await recordAnimation(afterMs);
  }

  /// Glides onto a horizontal ruler handle, presses down, smoothly drags horizontally
  /// by [deltaX] logical pixels so the live vertical guide and paragraph reflow animate
  /// frame-by-frame, pauses briefly at the destination, and releases.
  Future<void> dragRulerHandle(
    Finder handleFinder,
    double deltaX, {
    Offset? startFrom,
    int glideSteps = 10,
    int dragSteps = 14,
    int holdBeforeReleaseMs = 240,
    int afterMs = 420,
  }) async {
    final startPos = tester.getCenter(handleFinder);
    await glideMouseTo(startPos, startFrom: startFrom, steps: glideSteps, dispatchPointer: false);

    final gesture = await tester.startGesture(startPos, kind: ui.PointerDeviceKind.mouse);
    cursorNotifier.value = _DemoCursorState(position: startPos, visible: true, clickPulse: 0.4);
    await tester.pump(_frameDuration);
    await captureFrame();

    cursorNotifier.value = _DemoCursorState(position: startPos, visible: true);
    await tester.pump(_frameDuration);
    await captureFrame();

    var lastPos = startPos;
    for (var i = 1; i <= dragSteps; i++) {
      final t = Curves.easeInOut.transform(i / dragSteps);
      final nextPos = Offset(startPos.dx + deltaX * t, startPos.dy);
      await gesture.moveBy(nextPos - lastPos);
      lastPos = nextPos;
      cursorNotifier.value = _DemoCursorState(position: nextPos, visible: true);
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    if (holdBeforeReleaseMs > 0) {
      await recordAnimation(holdBeforeReleaseMs);
    }

    await gesture.up();
    await gesture.removePointer();
    await tester.pump(_frameDuration);
    await captureFrame();
    await recordAnimation(afterMs);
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

  final robotoFonts = <String>[
    if (materialFonts.isNotEmpty) ...[
      "$materialFonts/Roboto-Regular.ttf",
      "$materialFonts/Roboto-Medium.ttf",
      "$materialFonts/Roboto-Bold.ttf",
      "$materialFonts/Roboto-Italic.ttf",
      "$materialFonts/Roboto-BoldItalic.ttf",
    ],
  ];

  // Google Docs authentic Arial body font (with real Regular, Bold, Italic, Bold Italic weights)
  await loadFamily("Arial", [
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
    "/System/Library/Fonts/Supplemental/Arial Italic.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold Italic.ttf",
    ...robotoFonts,
  ]);
  await loadFamily("Roboto", robotoFonts);

  // Monospace fonts for inline code and code blocks
  await loadFamily("Roboto Mono", [
    "/System/Library/Fonts/SFNSMono.ttf",
    "/System/Library/Fonts/Supplemental/Courier New.ttf",
    "/System/Library/Fonts/Supplemental/Courier New Bold.ttf",
  ]);
  await loadFamily("Menlo", ["/System/Library/Fonts/SFNSMono.ttf"]);
  await loadFamily("Courier New", [
    "/System/Library/Fonts/Supplemental/Courier New.ttf",
    "/System/Library/Fonts/Supplemental/Courier New Bold.ttf",
    "/System/Library/Fonts/Supplemental/Courier New Italic.ttf",
    "/System/Library/Fonts/Supplemental/Courier New Bold Italic.ttf",
  ]);

  // Document font family options (matching DocsThemeData.availableDocumentFonts)
  await loadFamily("Georgia", [
    "/System/Library/Fonts/Supplemental/Georgia.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Bold.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Italic.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Bold Italic.ttf",
  ]);
  await loadFamily("Times New Roman", [
    "/System/Library/Fonts/Supplemental/Times New Roman.ttf",
    "/System/Library/Fonts/Supplemental/Times New Roman Bold.ttf",
    "/System/Library/Fonts/Supplemental/Times New Roman Italic.ttf",
    "/System/Library/Fonts/Supplemental/Times New Roman Bold Italic.ttf",
  ]);
  await loadFamily("Verdana", [
    "/System/Library/Fonts/Supplemental/Verdana.ttf",
    "/System/Library/Fonts/Supplemental/Verdana Bold.ttf",
    "/System/Library/Fonts/Supplemental/Verdana Italic.ttf",
    "/System/Library/Fonts/Supplemental/Verdana Bold Italic.ttf",
  ]);
  await loadFamily("Trebuchet MS", [
    "/System/Library/Fonts/Supplemental/Trebuchet MS.ttf",
    "/System/Library/Fonts/Supplemental/Trebuchet MS Bold.ttf",
    "/System/Library/Fonts/Supplemental/Trebuchet MS Italic.ttf",
    "/System/Library/Fonts/Supplemental/Trebuchet MS Bold Italic.ttf",
  ]);

  // Full-color macOS emoji font
  const appleEmojiFont = "/System/Library/Fonts/Apple Color Emoji.ttc";
  if (File(appleEmojiFont).existsSync()) {
    await loadFamily("Apple Color Emoji", [appleEmojiFont]);
  }

  // Material Icons font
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
