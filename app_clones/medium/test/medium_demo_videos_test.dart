import "dart:async";
import "dart:io";
import "dart:math" as math;
import "dart:ui" as ui;

import "package:flutter/foundation.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:medium/features/editor/medium_editor_screen.dart";
import "package:medium/features/editor/medium_sample_stories.dart";
import "package:medium/infrastructure/editor/document/medium_attributions.dart";
import "package:medium/infrastructure/editor/document/medium_nodes.dart";
import "package:medium/infrastructure/editor/medium_editor_commands.dart";
import "package:medium/infrastructure/editor/medium_embed_resolver.dart";
import "package:medium/infrastructure/theme/medium_theme.dart";
import "package:super_editor/super_editor.dart";

/// Deterministic marketing feature demo MP4 generator for the Medium Web Story Editor clone.
///
/// Renders tight, focused, seamlessly looping `900px`-wide, `24fps`, silent H.264 `.mp4` clips
/// directly into `doc/demos/` by piping headless `RepaintBoundary` raw RGBA frames to `ffmpeg`.
///
/// Run a single clip:
///   flutter test test/medium_demo_videos_test.dart \
///     --dart-define=MEDIUM_RECORD_DEMOS=true \
///     --dart-define=MEDIUM_DEMO_FILTER=01
///
/// Run all clips:
///   flutter test test/medium_demo_videos_test.dart --dart-define=MEDIUM_RECORD_DEMOS=true
void main() {
  const recordDemos = bool.fromEnvironment("MEDIUM_RECORD_DEMOS");
  const outDirPath = String.fromEnvironment("MEDIUM_DEMOS_DIR", defaultValue: "doc/demos");
  const demoFilter = String.fromEnvironment("MEDIUM_DEMO_FILTER");
  const fps = 24;

  bool shouldRecord(String clipPrefix) => demoFilter.isEmpty || clipPrefix.startsWith(demoFilter);

  testWidgets(
    "records focused Medium Web Story Editor marketing feature demo MP4 videos",
    skip: !recordDemos,
    timeout: const Timeout(Duration(minutes: 6)),
    (tester) async {
      await tester.runAsync(_loadRealTestFonts);
      debugDisableShadows = false;
      final previousPlatform = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final previousResolver = MediumEditorCommands.embedResolver;
      MediumEditorCommands.embedResolver = const _LiveDemoEmbedResolver();
      addTearDown(() {
        debugDefaultTargetPlatformOverride = previousPlatform;
        MediumEditorCommands.embedResolver = previousResolver;
      });
      addTearDown(() => debugDisableShadows = true);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final outDir = Directory(outDirPath)..createSync(recursive: true);

      // ---------------------------------------------------------------------
      // 01. Positional Kicker / Title / Subtitle State Machine
      // ---------------------------------------------------------------------
      if (shouldRecord("01")) {
        // Logical stage 600×336 @ 1.5× -> 900×504 (1.79:1).
        // columnMaxWidth 460 centers text from x=90..510, giving left-gutter
        // Kicker/Title/Subtitle labels + vertical hairline clean clearance, while
        // topCanvasPadding 68 gives the dark floating toolbar above Line 0 room.
        const stageSize = Size(600, 336);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/01_positional_kicker_title_subtitle.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          showHeader: false,
          topCanvasPadding: 68,
          columnMaxWidth: 460,
          initialDocument: MediumSampleStories.createBlankDraft(),
          script: (stage) async {
            stage.placeCaret("title", 0);
            await stage.syncCaretOpaque();
            await stage.hold(500);

            // Act 1: Type story Title, press real Enter into "Tell your story...", write & promote Subtitle
            await stage.typeText("The Quiet Craft of Writing", framesPerChar: 2);
            await stage.hold(240);
            await stage.pressEnter();
            await stage.hold(180);

            await stage.typeText("Invisible chrome for calm longform publishing.", framesPerChar: 1);
            await stage.hold(280);

            final subNodeId = stage.document.getNodeAt(1)!.id;
            final subText = (stage.document.getNodeAt(1)! as ParagraphNode).text.toPlainText();
            await stage.glideAndSelectTextRange(
              subNodeId,
              0,
              subText.length,
              startFrom: const Offset(612, 260),
              moveSteps: 16,
              dragSteps: 18,
            );
            await stage.hold(320);

            // Click Small `T` in dark floating toolbar -> promotes Line 2 into muted Subtitle + gutter guide
            await stage.glideAndTap(
              find.byKey(const Key("medium_tb_subheader")),
              steps: 14,
              afterMs: 260,
            );
            await stage.hold(520);

            // Act 2: Click start of Title & press real Enter -> Title demotes to Header, Subtitle demotes to Subheader!
            await stage.glideAndTapTextOffset(
              "title",
              0,
              steps: 16,
              afterMs: 220,
            );
            await stage.hold(260);
            await stage.pressEnter();
            await stage.hold(780);

            // Type Kicker text on Line 0, select it, and click Small `T` -> all 3 snap into Kicker / Title / Subtitle!
            await stage.typeText("FIELD NOTES ON PUBLISHING", framesPerChar: 2);
            await stage.hold(280);

            final kickerNodeId = stage.document.getNodeAt(0)!.id;
            final kickerText = (stage.document.getNodeAt(0)! as ParagraphNode).text.toPlainText();
            await stage.glideAndSelectTextRange(
              kickerNodeId,
              0,
              kickerText.length,
              moveSteps: 14,
              dragSteps: 16,
            );
            await stage.hold(320);

            await stage.glideAndTap(
              find.byKey(const Key("medium_tb_subheader")),
              steps: 14,
              afterMs: 260,
            );

            // Collapse selection cleanly onto end of Kicker, glide cursor off-frame, admire all 3 guides
            stage.placeCaret(kickerNodeId, kickerText.length);
            await stage.glideMouseTo(const Offset(615, 110), steps: 14);
            stage.hideCursor();
            await stage.recordAnimation(1150);

            // Act 3: Select all -> brief pause -> reset back to exact Frame 0 blank draft for seamless loop
            await stage.selectAllAndResetToBlankDraft();
          },
        );
      }

      // ---------------------------------------------------------------------
      // 02. Dark Floating Selection Toolbar, Live Word Count & Inline Link
      // ---------------------------------------------------------------------
      if (shouldRecord("02")) {
        // Logical stage 720×320 @ 1.25× -> 900×400 (2.25:1).
        // Includes Medium's 65px borderless header so the live `<N> words` swap
        // is prominently visible alongside the dark floating toolbar.
        const stageSize = Size(720, 320);
        const p1Initial =
            "Good editorial software stays invisible until you format a crisp heading or link a reference.";
        const p2Initial = "Designing for calm focus";

        MutableDocument buildClip02Doc() => MutableDocument(
          nodes: [
            ParagraphNode(id: "p1", text: AttributedText(p1Initial)),
            ParagraphNode(id: "p2", text: AttributedText(p2Initial)),
          ],
        );

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/02_floating_selection_toolbar.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.25,
          fps: fps,
          showHeader: true,
          topCanvasPadding: 38,
          columnMaxWidth: 580,
          initialDocument: buildClip02Doc(),
          script: (stage) async {
            stage.placeCaret("p1", p1Initial.length);
            await stage.syncCaretOpaque();
            await stage.hold(520);

            // Act 1: Drag-select "editorial software" (single line) -> Header swaps to "2 words" -> click Bold
            final boldStart = p1Initial.indexOf("editorial software");
            await stage.glideAndSelectTextRange(
              "p1",
              boldStart,
              boldStart + "editorial software".length,
              startFrom: const Offset(730, 175),
              moveSteps: 14,
              dragSteps: 16,
            );
            await stage.hold(340);
            await stage.glideAndTap(find.byKey(const Key("medium_tb_bold")), steps: 12, afterMs: 240);
            await stage.hold(420);

            // Act 2: Drag-select "crisp heading" -> Header shows "2 words" -> click Italic
            final italicStart = p1Initial.indexOf("crisp heading");
            await stage.glideAndSelectTextRange(
              "p1",
              italicStart,
              italicStart + "crisp heading".length,
              moveSteps: 14,
              dragSteps: 14,
            );
            await stage.hold(280);
            await stage.glideAndTap(find.byKey(const Key("medium_tb_italic")), steps: 12, afterMs: 240);
            await stage.hold(400);

            // Act 3: Drag-select "link a reference" -> Header updates to "3 words" -> click Link -> type URL -> Enter
            final linkStart = p1Initial.indexOf("link a reference");
            await stage.glideAndSelectTextRange(
              "p1",
              linkStart,
              linkStart + "link a reference".length,
              moveSteps: 14,
              dragSteps: 14,
            );
            await stage.hold(260);
            await stage.glideAndTap(find.byKey(const Key("medium_tb_link")), steps: 12, afterMs: 220);
            await stage.hold(220);
            await stage.typeIntoTextField(
              find.byKey(const Key("medium_tb_link_input")),
              "supereditor.dev",
              framesPerChar: 2,
            );
            await stage.hold(320);
            await stage.submitTextField(afterMs: 260);
            await stage.hold(460);

            // Act 4: Drag-select "Designing for calm focus" -> Header updates to "4 words" -> Large T -> B/i dim!
            await stage.glideAndSelectTextRange(
              "p2",
              0,
              p2Initial.length,
              moveSteps: 14,
              dragSteps: 16,
            );
            await stage.hold(260);
            await stage.glideAndTap(find.byKey(const Key("medium_tb_header")), steps: 12, afterMs: 260);
            await stage.hold(900);

            // Collapse selection back to end of p1 -> header restores "Draft in Clara Vance  Saved"
            await stage.glideAndTapTextOffset("p1", p1Initial.length, steps: 14, afterMs: 200);
            await stage.glideMouseTo(const Offset(735, 185), steps: 14);
            stage.hideCursor();
            await stage.recordAnimation(950);

            // Seamless loop return: restore exact Frame 0 unformatted document + settle "Saved" + opaque caret
            stage.editor.execute([
              const ClearSelectionRequest(),
              DeleteNodeRequest(nodeId: "p1"),
              DeleteNodeRequest(nodeId: "p2"),
              InsertNodeAtIndexRequest(nodeIndex: 0, newNode: ParagraphNode(id: "p1", text: AttributedText(p1Initial))),
              InsertNodeAtIndexRequest(nodeIndex: 1, newNode: ParagraphNode(id: "p2", text: AttributedText(p2Initial))),
              const ChangeSelectionRequest(
                DocumentSelection.collapsed(
                  position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: p1Initial.length)),
                ),
                SelectionChangeType.placeCaret,
                SelectionReason.userInteraction,
              ),
            ]);
            stage.screenState.focusEditor();
            final scrollController = tester.widget<CustomScrollView>(find.byType(CustomScrollView)).controller;
            if (scrollController != null && scrollController.hasClients) {
              scrollController.jumpTo(0);
            }
            await tester.pump(const Duration(milliseconds: 750));
            await stage.syncCaretOpaque();
            await stage.hold(480);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 03. Two-Stage Quote Cycling (Blockquote -> Pull Quote -> Body)
      // ---------------------------------------------------------------------
      if (shouldRecord("03")) {
        // Logical stage 600×280 @ 1.5× -> 900×420 (2.14:1).
        // columnMaxWidth 440 gives the 3px left blockquote bar generous margin and
        // wraps the quote naturally into 2-3 lines across Blockquote & Pull Quote.
        const stageSize = Size(600, 280);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/03_two_stage_quotes.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          showHeader: false,
          topCanvasPadding: 72,
          columnMaxWidth: 440,
          initialDocument: MutableDocument(
            nodes: [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p1", 0);
            await stage.syncCaretOpaque();
            await stage.hold(480);

            // Act 1: Type a quote sentence from scratch
            const quoteText = "Good typography is invisible until the moment it fails.";
            await stage.typeText(quoteText, framesPerChar: 1);
            await stage.hold(260);

            // Drag-select -> click `“` (1st click) -> Blockquote (3px left bar + italic serif)
            await stage.glideAndSelectTextRange(
              "p1",
              0,
              quoteText.length,
              startFrom: const Offset(615, 145),
              moveSteps: 14,
              dragSteps: 16,
            );
            await stage.hold(280);
            await stage.glideAndTap(find.byKey(const Key("medium_tb_quote")), steps: 12, afterMs: 260);
            await stage.hold(560);

            // Act 2: Select "invisible" inside Blockquote -> click `i` -> upright roman inversion
            final invStart = quoteText.indexOf("invisible");
            await stage.glideAndSelectTextRange(
              "p1",
              invStart,
              invStart + "invisible".length,
              moveSteps: 14,
              dragSteps: 14,
            );
            await stage.hold(260);
            await stage.glideAndTap(find.byKey(const Key("medium_tb_italic")), steps: 12, afterMs: 260);
            await stage.hold(620);

            // Act 3: Select the quote -> click `“` a 2nd time -> Pull Quote (30px muted italic, bar removed, B/i dimmed)
            await stage.glideAndSelectTextRange(
              "p1",
              0,
              quoteText.length,
              moveSteps: 12,
              dragSteps: 14,
            );
            await stage.hold(200);
            await stage.glideAndTap(find.byKey(const Key("medium_tb_quote")), steps: 12, afterMs: 280);
            await stage.hold(960);

            // Act 4: Click `“` a 3rd time -> cycles cleanly back to standard body paragraph
            await stage.glideAndTap(find.byKey(const Key("medium_tb_quote")), steps: 12, afterMs: 280);
            await stage.hold(640);

            // Seamless loop return: select all -> hold -> reset to single empty p1 + opaque caret
            await stage.selectAllAndResetToSingleParagraph();
          },
        );
      }

      // ---------------------------------------------------------------------
      // 04. Section Dividers (`+ -> ···` & `⌘ + Enter`)
      // ---------------------------------------------------------------------
      if (shouldRecord("04")) {
        // Logical stage 600×316 @ 1.5× -> 900×474 (1.90:1).
        // columnMaxWidth 460 gives the left-gutter `+` button generous margin.
        const stageSize = Size(600, 316);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/04_section_dividers.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          showHeader: false,
          topCanvasPadding: 48,
          columnMaxWidth: 460,
          initialDocument: MutableDocument(
            nodes: [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p1", 0);
            await stage.syncCaretOpaque();
            await stage.hold(480);

            // Act 1: Type Part 1, press Enter -> empty line reveals left-gutter `+`
            await stage.typeText("Long essays need quiet pauses between ideas.", framesPerChar: 1);
            await stage.hold(220);
            await stage.pressEnter(settleFrames: 4);
            await stage.hold(300);

            // Click `+` -> expands 6-icon green bar -> click `···` ("Add a new part")
            await stage.glideAndTap(
              find.byKey(const Key("medium_plus_button")),
              startFrom: const Offset(615, 160),
              steps: 14,
              afterMs: 260,
            );
            await stage.hold(360);
            await stage.glideAndTap(find.byKey(const Key("medium_plus_divider")), steps: 14, afterMs: 260);
            await stage.glideMouseTo(const Offset(615, 160), steps: 10);
            stage.hideCursor();
            await stage.hold(280);

            // Act 2: Type Part 2 and press Cmd + Enter for a second three-dot divider
            await stage.typeText("Or press Cmd + Enter to add another part.", framesPerChar: 1);
            await stage.hold(420);
            await stage.pressModifierKey(LogicalKeyboardKey.metaLeft, LogicalKeyboardKey.enter, settleFrames: 6);
            await stage.hold(320);

            // Act 3: Type Part 3 below the second divider
            await stage.typeText("The next chapter begins cleanly below.", framesPerChar: 1);
            await stage.recordAnimation(980);

            // Seamless loop return: select all -> hold -> reset to single empty p1 + opaque caret
            await stage.selectAllAndResetToSingleParagraph();
          },
        );
      }

      // ---------------------------------------------------------------------
      // 05. Inline Typography Shortcuts (`--` em-dash, `^digits` superscript, `` `code` ``)
      // ---------------------------------------------------------------------
      if (shouldRecord("05")) {
        // Logical stage 600×328 @ 1.5× -> 900×492 (1.83:1) so bottom padding matches top padding.
        const stageSize = Size(600, 328);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/05_inline_typography_shortcuts.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          showHeader: false,
          topCanvasPadding: 54,
          columnMaxWidth: 460,
          initialDocument: MutableDocument(
            nodes: [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p1", 0);
            await stage.syncCaretOpaque();
            await stage.hold(480);

            // Act 1: Em-dash (`--` -> `—`) with visible pre-trigger pauses
            await stage.typeText("Good prose-", framesPerChar: 1);
            await stage.hold(280);
            await stage.typeText("-", framesPerChar: 2);
            await stage.hold(320);
            await stage.typeText("like quiet typography-", framesPerChar: 1);
            await stage.hold(260);
            await stage.typeText("-", framesPerChar: 2);
            await stage.hold(240);
            await stage.typeText("stays calm.", framesPerChar: 1);
            await stage.hold(340);

            // Act 2: Numeric superscript (`^digits` -> `²`, `¹²`)
            await stage.pressEnter(settleFrames: 4);
            await stage.typeText("Scale ratios by 10^", framesPerChar: 1);
            await stage.hold(320);
            await stage.typeText("2", framesPerChar: 2);
            await stage.hold(280);
            await stage.typeText(" or cite note^", framesPerChar: 1);
            await stage.hold(320);
            await stage.typeText("1", framesPerChar: 2);
            await stage.hold(160);
            await stage.typeText("2", framesPerChar: 2);
            await stage.hold(260);
            await stage.typeText(".", framesPerChar: 2);
            await stage.hold(340);

            // Act 3: Backtick inline code (`` `SuperEditor` `` -> monospace `#F0F0F0` pill)
            await stage.pressEnter(settleFrames: 4);
            await stage.typeText("Wrap `SuperEditor", framesPerChar: 1);
            await stage.hold(340);
            await stage.typeText("`", framesPerChar: 2);
            await stage.hold(340);
            await stage.typeText(" in clean inline code.", framesPerChar: 1);
            await stage.recordAnimation(980);

            // Seamless loop return: select all -> hold -> reset to single empty p1 + opaque caret
            await stage.selectAllAndResetToSingleParagraph();
          },
        );
      }

      // ---------------------------------------------------------------------
      // 06. Bulleted & Numbered Lists (`* ` and `1. `, single-level)
      // ---------------------------------------------------------------------
      if (shouldRecord("06")) {
        // Logical stage 600×372 @ 1.5× -> 900×558 (1.61:1).
        const stageSize = Size(600, 372);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/06_single_level_lists.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          showHeader: false,
          topCanvasPadding: 56,
          columnMaxWidth: 460,
          initialDocument: MutableDocument(
            nodes: [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p1", 0);
            await stage.syncCaretOpaque();
            await stage.hold(480);

            // Act 1: Bulleted list (`* `) with visible pre-trigger pause
            await stage.typeText("*", framesPerChar: 2);
            await stage.hold(300);
            await stage.typeText(" ", framesPerChar: 2);
            await stage.hold(220);
            await stage.typeText("Quiet serif typography", framesPerChar: 1);
            await stage.pressEnter(settleFrames: 3);
            await stage.typeText("Distraction-free single column", framesPerChar: 1);
            await stage.hold(200);
            // Double Enter cleanly exits the bulleted list back to a paragraph
            await stage.pressEnter(settleFrames: 4);
            await stage.hold(260);
            await stage.pressEnter(settleFrames: 4);
            await stage.hold(280);

            // Act 2: Numbered list (`1. `) with visible pre-trigger pause
            await stage.typeText("1.", framesPerChar: 2);
            await stage.hold(320);
            await stage.typeText(" ", framesPerChar: 2);
            await stage.hold(220);
            await stage.typeText("Draft without clutter", framesPerChar: 1);
            await stage.pressEnter(settleFrames: 3);
            await stage.typeText("Refine with floating tools", framesPerChar: 1);
            await stage.pressEnter(settleFrames: 3);
            await stage.typeText("Publish to your readers", framesPerChar: 1);
            await stage.recordAnimation(980);

            // Seamless loop return: select all -> hold -> reset to single empty p1 + opaque caret
            await stage.selectAllAndResetToSingleParagraph();
          },
        );
      }

      // ---------------------------------------------------------------------
      // 07. Code Blocks (``` trigger, live syntax highlighting & language picker)
      // ---------------------------------------------------------------------
      if (shouldRecord("07")) {
        // Logical stage 600×364 @ 1.5× -> 900×546 (1.65:1).
        const stageSize = Size(600, 364);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/07_code_blocks.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          showHeader: false,
          topCanvasPadding: 60,
          columnMaxWidth: 500,
          initialDocument: MutableDocument(
            nodes: [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p1", 0);
            await stage.syncCaretOpaque();
            await stage.hold(460);

            // Beat 1: Type ``` with visible pause before the 3rd backtick triggers code block
            await stage.typeText("``", framesPerChar: 3);
            await stage.hold(300);
            await stage.typeText("`", framesPerChar: 2);
            await stage.hold(420);

            // Beat 2: Type multi-line Dart snippet with live auto-detection & syntax colors
            await stage.typeText("// Live syntax highlighting", framesPerChar: 1);
            await stage.pressEnter(settleFrames: 2);
            await stage.typeText("class StoryDraft {", framesPerChar: 1);
            await stage.pressEnter(settleFrames: 2);
            await stage.typeText('  final title = "Quiet Craft";', framesPerChar: 1);
            await stage.pressEnter(settleFrames: 2);
            await stage.typeText("  final reads = 1280;", framesPerChar: 1);
            await stage.pressEnter(settleFrames: 2);
            await stage.pressEnter(settleFrames: 2);
            await stage.typeText("  void publish() => print(title.length);", framesPerChar: 1);
            await stage.pressEnter(settleFrames: 2);
            await stage.typeText("}", framesPerChar: 1);
            await stage.hold(620);

            // Beat 3: Open language picker dropdown, toggle to Plain (`None`), then back to `Auto (Dart)`
            final langButton = find.byKey(const Key("medium_code_lang_button_p1"));
            await stage.glideAndTap(
              langButton,
              startFrom: const Offset(480, 260),
              steps: 14,
              afterMs: 480,
            );

            final noneOption = find.descendant(
              of: find.byKey(const Key("medium_code_lang_popover_p1")),
              matching: find.text("None"),
            );
            await stage.glideAndTap(noneOption, steps: 10, afterMs: 560);

            await stage.glideAndTap(langButton, steps: 10, afterMs: 420);
            final autoDartOption = find.descendant(
              of: find.byKey(const Key("medium_code_lang_popover_p1")),
              matching: find.text("Auto (Dart)"),
            );
            await stage.glideAndTap(autoDartOption, steps: 10, afterMs: 180);

            // Glide cursor away cleanly and hold on the syntax-highlighted final code block
            await stage.glideMouseTo(const Offset(540, 310), steps: 10);
            stage.hideCursor();
            await stage.recordAnimation(920);

            // Seamless loop return: select all -> hold -> reset to single empty p1 + opaque caret
            await stage.selectAllAndResetToSingleParagraph();
          },
        );
      }

      // ---------------------------------------------------------------------
      // 08. Rich Link Preview Cards (bare real URL + Enter -> live Open Graph card)
      // ---------------------------------------------------------------------
      if (shouldRecord("08")) {
        // Canonical empty-line geometry: columnMaxWidth 460, topCanvasPadding 50.
        // Logical stage 600×316 @ 1.5× -> 900×474 (1.90:1).
        const stageSize = Size(600, 316);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/08_link_preview_embeds.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          showHeader: false,
          topCanvasPadding: 50,
          columnMaxWidth: 460,
          initialDocument: MutableDocument(
            nodes: [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p1", 0);
            await stage.syncCaretOpaque();
            await stage.hold(480);

            // Beat 1: Type a real public URL on its own line
            await stage.typeText("https://developer.apple.com/design/", framesPerChar: 1);
            await stage.hold(480);

            // Beat 2: Press Enter -> shows authentic loading skeleton, then resolves live Open Graph metadata & thumbnail
            await stage.pressEnter(settleFrames: 8);
            await stage.awaitPendingEmbed();
            final linkNode = stage.document.whereType<MediumLinkPreviewNode>().single;
            expect(linkNode.isLoading, isFalse);
            expect(linkNode.title, contains("Design"));
            expect(linkNode.thumbnailBytes, isNotNull);
            await stage.hold(620);

            // Beat 3: Continue writing naturally in the trailing paragraph below the card
            await stage.typeText("Paste any link for a rich preview card.", framesPerChar: 1);
            await stage.recordAnimation(980);

            // Seamless loop return: select all -> hold -> reset to single empty p1 + opaque caret
            await stage.selectAllAndResetToSingleParagraph();
          },
        );
      }

      // ---------------------------------------------------------------------
      // 09. Video Embeds (`+` menu -> Add a video -> live YouTube oEmbed card)
      // ---------------------------------------------------------------------
      if (shouldRecord("09")) {
        // Canonical empty-line geometry: columnMaxWidth 460, topCanvasPadding 50.
        // Logical stage 600×382 @ 1.5× -> 900×573 -> even 384 (900×576, 1.56:1).
        const stageSize = Size(600, 384);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/09_video_embeds.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          showHeader: false,
          topCanvasPadding: 50,
          columnMaxWidth: 460,
          initialDocument: MutableDocument(
            nodes: [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p1", 0);
            await stage.syncCaretOpaque();
            await stage.hold(460);

            // Beat 1: Expand `+` menu on the empty line
            await stage.glideAndTap(
              find.byKey(const Key("medium_plus_button")),
              startFrom: const Offset(280, 170),
              steps: 14,
              afterMs: 420,
            );

            // Beat 2: Click `Add a video` (`▷`) to open inline video URL prompt
            await stage.glideAndTap(
              find.byKey(const Key("medium_plus_video")),
              steps: 12,
              afterMs: 420,
            );

            // Beat 3: Paste a real YouTube video URL and submit -> resolves live YouTube oEmbed + 16:9 thumbnail
            await stage.typeIntoTextField(
              find.byKey(const Key("medium_plus_prompt_video")),
              "https://youtu.be/zKQYGKAe5W8",
              framesPerChar: 1,
            );
            await stage.hold(460);
            await stage.submitTextField(afterMs: 360);
            await stage.awaitPendingEmbed();
            final videoNode = stage.document.whereType<MediumVideoEmbedNode>().single;
            expect(videoNode.isLoading, isFalse);
            expect(videoNode.loadFailed, isFalse);
            expect(videoNode.title, contains("Flutter"));
            expect(videoNode.thumbnailBytes, isNotNull);
            await stage.hold(520);

            // Beat 4: Continue prose cleanly on one line below the embedded video card
            await stage.typeText("Embedded videos fit cleanly in the story.", framesPerChar: 1);
            await stage.recordAnimation(980);

            // Seamless loop return: select all -> hold -> reset to single empty p1 + opaque caret
            await stage.selectAllAndResetToSingleParagraph();
          },
        );
      }

      // ---------------------------------------------------------------------
      // 10. Image Placement Toolbar & Alt Text (Column -> Outset -> Full-bleed -> Left Inset -> Column + Alt Text)
      // ---------------------------------------------------------------------
      if (shouldRecord("10")) {
        // Logical stage 1200×672 @ 1.5× -> cropped full frame & scaled via lanczos to 900×504 (1.79:1).
        // Wide 1200 logical viewport lets all 4 real Medium image widths (420 / 700 / 1000 / 1200)
        // visibly resize inside the 700px editorial column.
        const stageSize = Size(1200, 672);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/10_image_placement_and_alt_text.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          cropRect: const Rect.fromLTWH(0, 0, 1200, 672),
          fps: fps,
          showHeader: false,
          topCanvasPadding: 84,
          columnMaxWidth: MediumThemeData.columnMaxWidth,
          expectCaret: false,
          initialDocument: MutableDocument(
            nodes: [
              MediumImageNode(
                id: "hero",
                scene: MediumArtworkScene.pacificCoast,
                placement: MediumImagePlacement.columnWidth,
                aspectRatio: 2.25,
                intrinsicWidth: 1600,
                caption: "Morning light along the Pacific coast.",
              ),
              ParagraphNode(
                id: "p1",
                text: AttributedText(
                  "Every photograph can align to the column, step out past the margins, or span the full width of the canvas.",
                ),
              ),
            ],
          ),
          script: (stage) async {
            stage.editor.execute([const ClearSelectionRequest()]);
            await tester.pump();
            await stage.hold(520);

            // Beat 1: Click the image -> green selection frame + dark floating placement toolbar appear
            await stage.glideAndTap(
              find.byKey(const Key("medium_image_hero")),
              startFrom: const Offset(960, 440),
              steps: 16,
              afterMs: 480,
            );
            expect(find.byKey(const Key("medium_image_toolbar")), findsOneWidget);

            // Beat 2: Cycle through Outset (1000px) -> Full-bleed (1200px) -> Left inset (420px) -> Column (700px)
            await stage.glideAndTap(
              find.byKey(const Key("medium_img_outset")),
              steps: 12,
              afterMs: 650,
            );
            expect(
              (stage.document.getNodeById("hero")! as MediumImageNode).placement,
              MediumImagePlacement.outset,
            );

            await stage.glideAndTap(
              find.byKey(const Key("medium_img_full_bleed")),
              steps: 10,
              afterMs: 720,
            );
            expect(
              (stage.document.getNodeById("hero")! as MediumImageNode).placement,
              MediumImagePlacement.fullBleed,
            );

            await stage.glideAndTap(
              find.byKey(const Key("medium_img_left_inset")),
              steps: 12,
              afterMs: 650,
            );
            expect(
              (stage.document.getNodeById("hero")! as MediumImageNode).placement,
              MediumImagePlacement.leftInset,
            );

            await stage.glideAndTap(
              find.byKey(const Key("medium_img_column")),
              steps: 10,
              afterMs: 480,
            );
            expect(
              (stage.document.getNodeById("hero")! as MediumImageNode).placement,
              MediumImagePlacement.columnWidth,
            );

            // Beat 3: Open Alt Text modal from the image toolbar, enter real description, and Save
            await stage.glideAndTap(
              find.byKey(const Key("medium_img_alt_text")),
              steps: 12,
              afterMs: 420,
            );
            await stage.typeIntoTextField(
              find.byKey(const Key("medium_prompt_dialog_field")),
              "Warm sunrise over coastal headlands.",
              framesPerChar: 1,
            );
            await stage.hold(360);

            await stage.glideAndTap(
              find.byKey(const Key("medium_prompt_dialog_save")),
              startFrom: const Offset(620, 380),
              steps: 12,
              afterMs: 420,
            );
            expect(
              (stage.document.getNodeById("hero")! as MediumImageNode).altText,
              "Warm sunrise over coastal headlands.",
            );

            // Glide cursor off to the margin, hold so the ALT badge & confirmation toast are clearly readable
            await stage.glideMouseTo(const Offset(960, 440), steps: 12);
            await stage.hold(900);

            // Seamless loop return: click top canvas margin above SuperEditor to dismiss image selection cleanly
            await stage.glideAndTapOffset(const Offset(120, 32), steps: 12, afterMs: 260);
            stage.hideCursor();
            // Advance past the 3s toast timer so Frame Final has zero toast and matches Frame 0 identically
            await tester.pump(const Duration(seconds: 2));
            await stage.hold(420);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 11. Photo Grid Layout (`+` menu -> Unsplash picker -> Insert 3-photo grid)
      // ---------------------------------------------------------------------
      if (shouldRecord("11")) {
        // Canonical empty-line geometry: columnMaxWidth 460, topCanvasPadding 50.
        // Logical stage 600×456 @ 1.5× -> 900×684 (1.32:1).
        const stageSize = Size(600, 456);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/11_photo_grid_layout.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          showHeader: false,
          topCanvasPadding: 50,
          columnMaxWidth: 460,
          initialDocument: MutableDocument(
            nodes: [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p1", 0);
            await stage.syncCaretOpaque();
            await stage.hold(460);

            // Beat 1: Expand `+` menu on the empty line
            await stage.glideAndTap(
              find.byKey(const Key("medium_plus_button")),
              startFrom: const Offset(280, 200),
              steps: 14,
              afterMs: 420,
            );

            // Beat 2: Open Unsplash photo picker from the `+` bar
            await stage.glideAndTap(
              find.byKey(const Key("medium_plus_unsplash")),
              steps: 10,
              afterMs: 560,
            );
            expect(find.byKey(const Key("medium_unsplash_picker")), findsOneWidget);

            // Beat 3: Click "Insert 3-photo grid" -> inserts breakout 3-panel horizontal photo grid
            await stage.glideAndTap(
              find.byKey(const Key("medium_unsplash_insert_grid")),
              steps: 14,
              afterMs: 560,
            );
            expect(stage.document.whereType<MediumPhotoGridNode>().length, 1);

            // Beat 4: Continue writing cleanly below the photo grid
            await stage.typeText("Multiple photos align into a balanced row.", framesPerChar: 1);
            await stage.recordAnimation(980);

            // Seamless loop return: select all -> hold -> reset to single empty p1 + opaque caret
            await stage.selectAllAndResetToSingleParagraph();
          },
        );
      }

      // ---------------------------------------------------------------------
      // 12. TK Reminders (Typing `TK` -> Amber Gutter Badge -> Publish Guard -> Resolve)
      // ---------------------------------------------------------------------
      if (shouldRecord("12")) {
        // Logical stage 720×336 @ 1.25× -> 900×420 (2.14:1).
        // Header + 2-paragraph editorial draft + left-gutter amber TK badge + Publish guard modal.
        const stageSize = Size(720, 336);
        const p1Initial =
            "Editorial benchmarks help readers evaluate performance claims with concrete evidence.";
        const p2Initial = "Across desktop viewports, median layout latency dropped to ";

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/12_tk_reminders.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.25,
          fps: fps,
          showHeader: true,
          topCanvasPadding: 36,
          columnMaxWidth: 560,
          initialDocument: MutableDocument(
            nodes: [
              ParagraphNode(id: "p1", text: AttributedText(p1Initial)),
              ParagraphNode(id: "p2", text: AttributedText(p2Initial)),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p2", p2Initial.length);
            await stage.syncCaretOpaque();
            await stage.hold(480);

            // Beat 1: Type `TK` -> amber left-gutter `TK` badge appears immediately, then finish the sentence
            await stage.typeText("TK", framesPerChar: 2);
            expect(find.byKey(const Key("medium_tk_badge_p2")), findsOneWidget);
            await stage.hold(460);
            await stage.typeText(" ms under continuous typing.", framesPerChar: 1);
            await stage.hold(420);

            // Beat 2: Click green `Publish` pill -> TK publish guard warning modal intercepts publishing
            await stage.glideAndTap(
              find.byKey(const Key("medium_publish_button")),
              startFrom: const Offset(520, 225),
              steps: 14,
              afterMs: 360,
            );
            expect(find.byKey(const Key("medium_tk_warning_dialog")), findsOneWidget);
            await stage.hold(1150);

            // Beat 3: Click `Go back & edit` to return to the unfinished line
            await stage.glideAndTap(
              find.byKey(const Key("medium_tk_dialog_cancel")),
              steps: 12,
              afterMs: 320,
            );
            expect(find.byKey(const Key("medium_tk_warning_dialog")), findsNothing);
            await stage.hold(320);

            // Beat 4: Click right after `TK`, backspace twice (amber `TK` badge clears!), and type `14`
            await stage.glideAndTapTextOffset(
              "p2",
              p2Initial.length + 2,
              steps: 14,
              afterMs: 180,
            );
            stage.hideCursor();
            await stage.pressBackspace(settleFrames: 4);
            expect(find.byKey(const Key("medium_tk_badge_p2")), findsNothing);
            await stage.pressBackspace(settleFrames: 4);
            await stage.typeText("14", framesPerChar: 2);
            expect(
              (stage.document.getNodeById("p2")! as ParagraphNode).text.toPlainText(),
              "${p2Initial}14 ms under continuous typing.",
            );
            await stage.recordAnimation(980);

            // Seamless loop return: restore exact Frame 0 document + settle "Saved" + opaque caret
            stage.editor.execute([
              const ClearSelectionRequest(),
              DeleteNodeRequest(nodeId: "p2"),
              InsertNodeAtIndexRequest(
                nodeIndex: 1,
                newNode: ParagraphNode(id: "p2", text: AttributedText(p2Initial)),
              ),
              const ChangeSelectionRequest(
                DocumentSelection.collapsed(
                  position: DocumentPosition(
                    nodeId: "p2",
                    nodePosition: TextNodePosition(offset: p2Initial.length),
                  ),
                ),
                SelectionChangeType.placeCaret,
                SelectionReason.userInteraction,
              ),
            ]);
            stage.screenState.focusEditor();
            await tester.pump(const Duration(milliseconds: 750));
            await stage.syncCaretOpaque();
            await stage.hold(460);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 13. Private Notes (Selection Toolbar -> Private Note Dialog -> Green Margin Badge -> Reopen)
      // ---------------------------------------------------------------------
      if (shouldRecord("13")) {
        // Logical stage 600×320 @ 1.5× -> 900×480 (1.88:1).
        // columnMaxWidth 460 gives generous right-margin space for the green comment badge (`right: -38`).
        const stageSize = Size(600, 320);
        const p1Text = "Great drafts improve when editors leave quiet feedback right alongside the prose.";
        const p2Text =
            "Attach a note to any paragraph so reviewers can discuss revisions without cluttering the story.";

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/13_private_notes.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          showHeader: false,
          topCanvasPadding: 54,
          columnMaxWidth: 460,
          initialDocument: MutableDocument(
            nodes: [
              ParagraphNode(id: "p1", text: AttributedText(p1Text)),
              ParagraphNode(id: "p2", text: AttributedText(p2Text)),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p2", p2Text.length);
            await stage.syncCaretOpaque();
            await stage.hold(460);

            // Beat 1: Drag-select "discuss revisions" in p2 -> floating dark toolbar appears cleanly above p2
            final selStart = p2Text.indexOf("discuss revisions");
            await stage.glideAndSelectTextRange(
              "p2",
              selStart,
              selStart + "discuss revisions".length,
              startFrom: const Offset(540, 210),
              moveSteps: 14,
              dragSteps: 16,
            );
            await stage.hold(360);

            // Beat 2: Click the Private Note lock-bubble icon in the floating toolbar
            await stage.glideAndTap(
              find.byKey(const Key("medium_tb_private_note")),
              steps: 12,
              afterMs: 360,
            );
            expect(find.byKey(const Key("medium_prompt_dialog_field")), findsOneWidget);

            // Type the editorial private note and click Save note
            await stage.typeIntoTextField(
              find.byKey(const Key("medium_prompt_dialog_field")),
              "Verify the Q4 benchmark source before publishing.",
              framesPerChar: 1,
            );
            await stage.hold(380);
            await stage.glideAndTap(
              find.byKey(const Key("medium_prompt_dialog_save")),
              startFrom: const Offset(420, 240),
              steps: 12,
              afterMs: 420,
            );
            expect(find.byKey(const Key("medium_private_note_badge_p2")), findsOneWidget);

            // Beat 3: Collapse selection at end of p2 so the paragraph, green margin badge, and toast are clear
            await stage.glideAndTapTextOffset(
              "p2",
              p2Text.length,
              steps: 12,
              afterMs: 420,
            );
            await stage.hold(420);

            // Beat 4: Click the green right-margin comment badge to reopen and inspect the saved note
            await stage.glideAndTap(
              find.byKey(const Key("medium_private_note_badge_p2")),
              steps: 14,
              afterMs: 360,
            );
            expect(find.byKey(const Key("medium_prompt_dialog_field")), findsOneWidget);
            await stage.hold(920);

            // Dismiss dialog cleanly with Cancel
            await stage.glideAndTap(
              find.text("Cancel"),
              steps: 12,
              afterMs: 320,
            );
            stage.hideCursor();
            await stage.hold(420);

            // Seamless loop return: clear private note metadata, let toast expire, restore exact Frame 0 state
            MediumEditorCommands.setPrivateNote(stage.editor, "p2", "");
            stage.placeCaret("p2", p2Text.length);
            stage.screenState.focusEditor();
            await tester.pump(const Duration(seconds: 3));
            await stage.syncCaretOpaque();
            await stage.hold(460);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 14. Inline Emoji Autocomplete (`:shortcode` -> Caret-Anchored Popover -> Insert Emoji)
      // ---------------------------------------------------------------------
      if (shouldRecord("14")) {
        // Canonical empty-line geometry: columnMaxWidth 460, topCanvasPadding 50.
        // Logical stage 600×288 @ 1.5× -> 900×432 (2.08:1).
        const stageSize = Size(600, 288);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/14_inline_emoji_autocomplete.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          showHeader: false,
          topCanvasPadding: 50,
          columnMaxWidth: 460,
          initialDocument: MutableDocument(
            nodes: [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p1", 0);
            await stage.syncCaretOpaque();
            await stage.hold(460);

            // Beat 1: Type prose and `:c` -> caret-anchored popover opens with 3 matching shortcodes
            await stage.typeText("Launch checklist is complete ", framesPerChar: 1);
            await stage.typeText(":c", framesPerChar: 2);
            expect(find.byKey(const Key("medium_emoji_popover")), findsOneWidget);
            await stage.hold(460);

            // Narrow query with `h` (`:ch` -> `:check:`) and click to insert ✅
            await stage.typeText("h", framesPerChar: 2);
            await stage.hold(320);
            await stage.glideAndTap(
              find.byKey(const Key("medium_emoji_option_check")),
              startFrom: const Offset(480, 170),
              steps: 12,
              afterMs: 280,
            );
            expect(find.byKey(const Key("medium_emoji_popover")), findsNothing);
            await stage.typeText("across every desktop build.", framesPerChar: 1);
            await stage.hold(260);

            // Beat 2: Press Enter and insert a second emoji via `:sp` -> ✨
            await stage.pressEnter(settleFrames: 4);
            await stage.typeText("Ready to ship the draft and celebrate ", framesPerChar: 1);
            await stage.typeText(":sp", framesPerChar: 2);
            expect(find.byKey(const Key("medium_emoji_popover")), findsOneWidget);
            await stage.hold(420);

            await stage.glideAndTap(
              find.byKey(const Key("medium_emoji_option_sparkles")),
              startFrom: const Offset(460, 220),
              steps: 12,
              afterMs: 280,
            );
            expect(find.byKey(const Key("medium_emoji_popover")), findsNothing);
            await stage.typeText("with the whole team.", framesPerChar: 1);
            await stage.recordAnimation(980);

            // Seamless loop return: select all -> hold -> reset to single empty p1 + opaque caret
            await stage.selectAllAndResetToSingleParagraph();
          },
        );
      }

      // ---------------------------------------------------------------------
      // 15. Inline Mentions (`@query` -> Caret-Anchored Author Popover -> Green Mention Token)
      // ---------------------------------------------------------------------
      if (shouldRecord("15")) {
        // Canonical empty-line geometry: columnMaxWidth 460, topCanvasPadding 50.
        // Logical stage 600×396 @ 1.5× -> 900×594 (1.52:1) fits the full 5-author popover unclipped.
        const stageSize = Size(600, 396);

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/15_inline_mentions.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          showHeader: false,
          topCanvasPadding: 50,
          columnMaxWidth: 460,
          initialDocument: MutableDocument(
            nodes: [
              ParagraphNode(id: "p1", text: AttributedText()),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p1", 0);
            await stage.syncCaretOpaque();
            await stage.hold(460);

            // Beat 1: Type prose and `@` -> full 5-author popover opens right below caret
            await stage.typeText("Co-authored with ", framesPerChar: 1);
            await stage.typeText("@", framesPerChar: 2);
            expect(find.byKey(const Key("medium_mention_popover")), findsOneWidget);
            await stage.hold(520);

            // Live-filter with `el` -> narrows to Elena Rostova -> click to insert green mention
            await stage.typeText("el", framesPerChar: 2);
            await stage.hold(320);
            await stage.glideAndTap(
              find.byKey(const Key("medium_mention_option_elena_rostova")),
              startFrom: const Offset(480, 210),
              steps: 12,
              afterMs: 280,
            );
            expect(find.byKey(const Key("medium_mention_popover")), findsNothing);
            await stage.typeText("for the design systems editorial desk.", framesPerChar: 1);
            await stage.hold(240);

            // Beat 2: Second paragraph with `@mar` -> Marcus Chen green mention
            await stage.pressEnter(settleFrames: 4);
            await stage.typeText("Technical review by ", framesPerChar: 1);
            await stage.typeText("@mar", framesPerChar: 2);
            expect(find.byKey(const Key("medium_mention_popover")), findsOneWidget);
            await stage.hold(420);

            await stage.glideAndTap(
              find.byKey(const Key("medium_mention_option_marcus_chen")),
              startFrom: const Offset(480, 290),
              steps: 12,
              afterMs: 280,
            );
            expect(find.byKey(const Key("medium_mention_popover")), findsNothing);
            await stage.typeText("kept every benchmark reproducible across builds.", framesPerChar: 1);
            await stage.hold(240);

            // Beat 3: Clean closing line balancing top and bottom canvas margins
            await stage.pressEnter(settleFrames: 4);
            await stage.typeText(
              "Mentioning contributors turns plain text into living editorial credits.",
              framesPerChar: 1,
            );
            await stage.recordAnimation(980);

            // Seamless loop return: select all -> hold -> reset to single empty p1 + opaque caret
            await stage.selectAllAndResetToSingleParagraph();
          },
        );
      }

      // ---------------------------------------------------------------------
      // 16. Dark Mode (`...` Overflow Menu -> Switch to Dark Mode `#171717` -> Switch Back)
      // ---------------------------------------------------------------------
      if (shouldRecord("16")) {
        // Logical stage 800×608 @ 1.125× -> 900×684 (1.32:1).
        // Fits the full `...` overflow dropdown unclipped and frames header, headings,
        // prose, blockquote, and full syntax-highlighted code block with balanced top/bottom padding.
        const stageSize = Size(800, 608);
        const titleText = "Writing after dusk";
        const subtitleText = "Every surface, quote, and code block adapts cleanly.";
        const p1Text =
            "Late-night drafts feel calmer when bright white chrome recedes into deep charcoal.";
        const quoteText =
            "Dark mode isn’t an inverted stylesheet—it’s a tuned contrast hierarchy.";
        const codeText =
            "final theme = isDarkMode\n    ? MediumThemeData.dark\n    : MediumThemeData.light;";

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/16_dark_mode.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.125,
          fps: fps,
          showHeader: true,
          topCanvasPadding: 28,
          columnMaxWidth: 600,
          initialDocument: MutableDocument(
            nodes: [
              ParagraphNode(
                id: "title",
                text: AttributedText(titleText),
                metadata: const {NodeMetadata.blockType: header1Attribution},
              ),
              ParagraphNode(
                id: "subtitle",
                text: AttributedText(subtitleText),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              ParagraphNode(id: "p1", text: AttributedText(p1Text)),
              ParagraphNode(
                id: "quote",
                text: AttributedText(quoteText),
                metadata: const {NodeMetadata.blockType: blockquoteAttribution},
              ),
              ParagraphNode(
                id: "code",
                text: AttributedText(codeText),
                metadata: const {
                  NodeMetadata.blockType: mediumCodeBlockAttribution,
                  MediumMetadataKeys.codeLanguage: "Dart",
                },
              ),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p1", p1Text.length);
            await stage.syncCaretOpaque();
            await stage.hold(540);

            // Beat 1: Open `...` overflow menu in Light Mode
            await stage.glideAndTap(
              find.byKey(const Key("medium_overflow_button")),
              startFrom: const Offset(510, 220),
              steps: 14,
              afterMs: 360,
            );
            expect(find.byKey(const Key("medium_overflow_menu")), findsOneWidget);
            await stage.hold(440);

            // Beat 2: Click "Switch to Dark mode" -> entire editor switches to `#171717` Dark Mode
            await stage.glideAndTap(
              find.byKey(const Key("medium_menu_dark_mode")),
              steps: 14,
              afterMs: 320,
            );
            await stage.glideMouseTo(const Offset(560, 220), steps: 10);
            stage.hideCursor();
            await stage.hold(1350);

            // Beat 3: Open `...` overflow menu in Dark Mode -> dark `#242424` menu shows "Switch to Light mode"
            await stage.glideAndTap(
              find.byKey(const Key("medium_overflow_button")),
              startFrom: const Offset(560, 220),
              steps: 14,
              afterMs: 360,
            );
            expect(find.byKey(const Key("medium_overflow_menu")), findsOneWidget);
            await stage.hold(620);

            // Beat 4: Click "Switch to Light mode" -> seamless return to Frame 0 Light Mode
            await stage.glideAndTap(
              find.byKey(const Key("medium_menu_dark_mode")),
              steps: 14,
              afterMs: 280,
            );
            stage
              ..hideCursor()
              ..placeCaret("p1", p1Text.length);
            await stage.syncCaretOpaque();
            await stage.hold(540);
          },
        );
      }

      // ---------------------------------------------------------------------
      // 17. Publish & Story Preview (Publish Pill -> 2-Column Preview -> Add Topic -> Email Subscribers -> Publish Now)
      // ---------------------------------------------------------------------
      if (shouldRecord("17")) {
        // Logical stage 900×642 @ 1.5× -> Lanczos-scaled to razor-sharp 900×642 (1.40:1).
        // Width 900px (820px inner width >= 780px breakpoint) renders Medium's full 2-column
        // Story Preview & Publishing settings layout unclipped with balanced top/bottom padding,
        // and leaves clean clearance below the body line for the bottom "Published" confirmation toast.
        const stageSize = Size(900, 642);
        const titleText = "Designing calm reading tools";
        const subtitleText = "Why restraint and clear hierarchy still matter.";
        const p1Text =
            "Good writing software steps out of the way until you’re ready to share.";

        await _recordStageDemo(
          tester: tester,
          outputPath: "${outDir.path}/17_publish_story_preview.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          cropRect: const Rect.fromLTWH(0, 0, 900, 642),
          fps: fps,
          showHeader: true,
          topCanvasPadding: 18,
          columnMaxWidth: MediumThemeData.columnMaxWidth,
          initialDocument: MutableDocument(
            nodes: [
              ParagraphNode(
                id: "title",
                text: AttributedText(titleText),
                metadata: const {NodeMetadata.blockType: header1Attribution},
              ),
              ParagraphNode(
                id: "subtitle",
                text: AttributedText(subtitleText),
                metadata: const {NodeMetadata.blockType: header2Attribution},
              ),
              MediumImageNode(
                id: "hero",
                scene: MediumArtworkScene.architecturalLight,
                placement: MediumImagePlacement.columnWidth,
                aspectRatio: 2.75,
                intrinsicWidth: 1600,
                isFeatured: true,
                caption: "Morning light across an editorial studio.",
              ),
              ParagraphNode(id: "p1", text: AttributedText(p1Text)),
            ],
          ),
          script: (stage) async {
            stage.placeCaret("p1", p1Text.length);
            await stage.syncCaretOpaque();
            await stage.hold(520);

            // Beat 1: Click green Publish pill -> opens full 2-column Story Preview modal
            await stage.glideAndTap(
              find.byKey(const Key("medium_publish_button")),
              startFrom: const Offset(560, 260),
              steps: 14,
              afterMs: 360,
            );
            expect(find.byKey(const Key("medium_publish_modal")), findsOneWidget);
            await stage.hold(720);

            // Beat 2: Focus "Add a topic..." field, type "Editorial", and submit to add a topic chip
            final topicField = find.byKey(const Key("medium_publish_topic_field"));
            await stage.glideAndTap(topicField, steps: 14, afterMs: 220);
            await stage.typeIntoTextField(topicField, "Editorial", framesPerChar: 2);
            await stage.hold(240);
            await stage.submitTextField(afterMs: 360);
            expect(find.text("Editorial"), findsOneWidget);
            await stage.hold(420);

            // Beat 3: Check "Email a link to my subscribers"
            await stage.glideAndTap(
              find.byKey(const Key("medium_publish_subscribers_checkbox")),
              startFrom: const Offset(630, 260),
              steps: 12,
              afterMs: 360,
            );
            await stage.hold(460);

            // Beat 4: Click green "Publish now" -> closes modal, updates header to "Published", shows toast
            await stage.glideAndTap(
              find.byKey(const Key("medium_publish_now_button")),
              steps: 12,
              afterMs: 320,
            );
            expect(find.byKey(const Key("medium_publish_modal")), findsNothing);
            expect(find.byKey(const Key("medium_status_toast")), findsOneWidget);
            expect(find.text("Published"), findsOneWidget);
            stage
              ..hideCursor()
              ..placeCaret("p1", p1Text.length);
            await stage.syncCaretOpaque();
            await stage.hold(1450);

            // Beat 5: Let the 3s toast expire cleanly for a smooth loop seam
            await tester.pump(const Duration(milliseconds: 3000));
            expect(find.byKey(const Key("medium_status_toast")), findsNothing);
            await stage.syncCaretOpaque();
            await stage.hold(520);
          },
        );
      }
    },
  );
}

// ============================================================================
// Stage Orchestration
// ============================================================================

Future<void> _recordStageDemo({
  required WidgetTester tester,
  required String outputPath,
  required Size logicalSize,
  required double pixelRatio,
  required int fps,
  required MutableDocument initialDocument,
  required Future<void> Function(_DemoStageDriver stage) script,
  Rect? cropRect,
  bool showHeader = true,
  double topCanvasPadding = 36,
  double columnMaxWidth = MediumThemeData.columnMaxWidth,
  bool initialDarkMode = false,
  bool expectCaret = true,
}) async {
  await tester.binding.setSurfaceSize(logicalSize);
  final boundaryKey = GlobalKey();
  final screenKey = GlobalKey<MediumEditorScreenState>();
  final cursorNotifier = ValueNotifier<_DemoCursorState>(const _DemoCursorState.hidden());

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
            brightness: initialDarkMode ? Brightness.dark : Brightness.light,
          ),
          scaffoldBackgroundColor: initialDarkMode
              ? MediumThemeData.dark.canvasBackground
              : MediumThemeData.light.canvasBackground,
        ),
        builder: (context, child) {
          return Stack(
            children: [
              ?child,
              Positioned.fill(
                child: IgnorePointer(
                  child: ValueListenableBuilder<_DemoCursorState>(
                    valueListenable: cursorNotifier,
                    builder: (context, cursor, _) {
                      if (!cursor.visible) {
                        return const SizedBox.shrink();
                      }
                      return CustomPaint(
                        painter: _MacCursorPainter(cursor: cursor),
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
        home: MediumEditorScreen(
          key: screenKey,
          initialDocument: initialDocument,
          initialDarkMode: initialDarkMode,
          showHeader: showHeader,
          topCanvasPadding: topCanvasPadding,
          columnMaxWidth: columnMaxWidth,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  screenKey.currentState!.focusEditor();
  await tester.pump();

  final rawWidth = (logicalSize.width * pixelRatio).round();
  final rawHeight = (logicalSize.height * pixelRatio).round();

  String? videoFilter;
  if (cropRect != null) {
    final cx = (cropRect.left * pixelRatio).round();
    final cy = (cropRect.top * pixelRatio).round();
    final cw = ((cropRect.width * pixelRatio).round() ~/ 2) * 2;
    final ch = ((cropRect.height * pixelRatio).round() ~/ 2) * 2;
    if (cw != 900) {
      videoFilter = "crop=$cw:$ch:$cx:$cy,scale=900:-2:flags=lanczos";
    } else {
      videoFilter = "crop=$cw:$ch:$cx:$cy";
    }
  } else {
    assert(rawWidth == 900, "Uncropped stage raw width must be 900px (got $rawWidth)");
    assert(rawHeight.isEven, "Uncropped stage raw height must be even (got $rawHeight)");
  }

  final recorder = await tester.runAsync(
    () => _FfmpegRawRecorder.start(
      outputPath: outputPath,
      width: rawWidth,
      height: rawHeight,
      fps: fps,
      videoFilter: videoFilter,
    ),
  );

  final driver = _DemoStageDriver(
    tester: tester,
    boundaryKey: boundaryKey,
    screenKey: screenKey,
    cursorNotifier: cursorNotifier,
    recorder: recorder!,
    pixelRatio: pixelRatio,
    fps: fps,
    expectCaret: expectCaret,
  );

  try {
    await script(driver);
  } finally {
    await tester.runAsync(recorder.finish);
    cursorNotifier.dispose();
  }
}

// ============================================================================
// Stage Driver
// ============================================================================

class _DemoStageDriver {
  _DemoStageDriver({
    required this.tester,
    required this.boundaryKey,
    required this.screenKey,
    required this.cursorNotifier,
    required this.recorder,
    required this.pixelRatio,
    required this.fps,
    required this.expectCaret,
  });

  final WidgetTester tester;
  final GlobalKey boundaryKey;
  final GlobalKey<MediumEditorScreenState> screenKey;
  final ValueNotifier<_DemoCursorState> cursorNotifier;
  final _FfmpegRawRecorder recorder;
  final double pixelRatio;
  final int fps;
  final bool expectCaret;

  MediumEditorScreenState get screenState => screenKey.currentState!;
  Editor get editor => screenState.editor;
  MutableDocument get document => screenState.document;
  DocumentComposer get composer => screenState.composer;

  Duration get _frameDuration => Duration(microseconds: (1000000 / fps).round());

  var _cursorPos = const Offset(-40, -40);
  var _cursorVisible = false;

  void _setCursor({
    required Offset position,
    bool visible = true,
    double clickPulse = 0.0,
    String? badge,
  }) {
    _cursorPos = position;
    _cursorVisible = visible;
    cursorNotifier.value = _DemoCursorState(
      position: position,
      visible: visible,
      clickPulse: clickPulse,
      badge: badge,
    );
  }

  void hideCursor() {
    _cursorVisible = false;
    cursorNotifier.value = const _DemoCursorState.hidden();
  }

  Future<void> captureFrame({int repeat = 1}) async {
    for (var i = 0; i < 3; i++) {
      final b = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (b != null && !b.debugNeedsPaint) {
        break;
      }
      await tester.pump();
    }

    final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return byteData!.buffer.asUint8List();
    });

    await tester.runAsync(() async {
      for (var i = 0; i < repeat; i++) {
        await recorder.writeFrame(bytes!);
      }
    });
  }

  /// Holds a static scene by repeating one rendered RGBA frame.
  Future<void> hold(int milliseconds) async {
    final frames = math.max(1, (milliseconds * fps / 1000).round());
    await tester.pump();
    await captureFrame(repeat: frames);
  }

  /// Pumps and captures every individual 1/24s frame across an active animation.
  Future<void> recordAnimation(int milliseconds) async {
    final frames = math.max(1, (milliseconds * fps / 1000).round());
    for (var i = 0; i < frames; i++) {
      await tester.pump(_frameDuration);
      await captureFrame();
    }
  }

  /// Focuses the editor and places a collapsed caret at [offset] in [nodeId].
  void placeCaret(String nodeId, int offset) {
    screenState.focusEditor();
    editor.execute([
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: nodeId,
            nodePosition: TextNodePosition(offset: offset),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  /// Focuses the editor and selects [start]..[end] inside [nodeId].
  void selectRange(String nodeId, int start, int end) {
    screenState.focusEditor();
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

  /// Asserts that the desktop caret exists and synchronizes its blink phase to opaque (`alpha >= 0.5`).
  Future<void> syncCaretOpaque() async {
    await tester.pump();
    if (!expectCaret) {
      return;
    }
    final caretFinder = find.byKey(DocumentKeys.caret);
    expect(caretFinder, findsOneWidget, reason: "Expected live SuperEditor caret to be visible");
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

  /// Types [text] character-by-character through SuperEditor's real insert pipeline.
  Future<void> typeText(
    String text, {
    int framesPerChar = 2,
    bool animateEveryFrame = false,
  }) async {
    hideCursor();
    screenState.focusEditor();
    for (final rune in text.runes) {
      final char = String.fromCharCode(rune);
      editor.execute([InsertPlainTextAtCaretRequest(char)]);
      if (animateEveryFrame) {
        for (var i = 0; i < framesPerChar; i++) {
          await tester.pump(_frameDuration);
          await captureFrame();
        }
      } else {
        await tester.pump(_frameDuration);
        await captureFrame(repeat: framesPerChar);
      }
    }
  }

  /// Presses real Enter so all Medium custom Enter keyboard actions fire authentically.
  Future<void> pressEnter({
    int settleFrames = 2,
    bool animateEveryFrame = false,
  }) async {
    screenState.focusEditor();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    if (animateEveryFrame) {
      for (var i = 0; i < settleFrames; i++) {
        await tester.pump(_frameDuration);
        await captureFrame();
      }
    } else {
      await tester.pump(_frameDuration);
      await captureFrame(repeat: settleFrames);
    }
  }

  /// Presses real Backspace through SuperEditor's keyboard action pipeline.
  Future<void> pressBackspace({int settleFrames = 2}) async {
    screenState.focusEditor();
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump(_frameDuration);
    await captureFrame(repeat: settleFrames);
  }

  /// Dispatches a real modifier+key shortcut (e.g., `Cmd + Enter`).
  Future<void> pressModifierKey(
    LogicalKeyboardKey modifier,
    LogicalKeyboardKey key, {
    int settleFrames = 4,
  }) async {
    screenState.focusEditor();
    await tester.sendKeyDownEvent(modifier);
    await tester.sendKeyEvent(key);
    await tester.sendKeyUpEvent(modifier);
    await tester.pump(_frameDuration);
    await captureFrame(repeat: settleFrames);
  }

  /// Types [text] character-by-character into a non-editor [TextField] (e.g. inline link input, modal fields).
  Future<void> typeIntoTextField(
    Finder finder,
    String text, {
    int framesPerChar = 2,
  }) async {
    hideCursor();
    for (var i = 1; i <= text.length; i++) {
      await tester.enterText(finder, text.substring(0, i));
      await tester.pump(_frameDuration);
      await captureFrame(repeat: framesPerChar);
    }
  }

  /// Submits the currently focused [TextField] via IME `done` action and records [afterMs].
  Future<void> submitTextField({int afterMs = 220}) async {
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    if (afterMs > 0) {
      await recordAnimation(afterMs);
    }
  }

  /// Glides the synthetic cursor smoothly to [target].
  Future<void> glideMouseTo(
    Offset target, {
    Offset? startFrom,
    int steps = 14,
  }) async {
    final origin = startFrom ?? (_cursorVisible ? _cursorPos : target + const Offset(90, 50));
    for (var i = 1; i <= steps; i++) {
      final t = Curves.easeInOutCubic.transform(i / steps);
      final pos = Offset.lerp(origin, target, t)!;
      _setCursor(position: pos);
      await tester.pump(_frameDuration);
      await captureFrame();
    }
  }

  /// Glides to the center of [finder], shows a click ring pulse, taps, and records settle animation.
  Future<void> glideAndTap(
    Finder finder, {
    Offset? startFrom,
    int steps = 14,
    int afterMs = 220,
    String? badge,
  }) async {
    final target = tester.getCenter(finder);
    await glideAndTapOffset(target, startFrom: startFrom, steps: steps, afterMs: afterMs, badge: badge);
  }

  /// Glides to [target], shows a 3-frame click pulse, dispatches a real tap, and records [afterMs].
  Future<void> glideAndTapOffset(
    Offset target, {
    Offset? startFrom,
    int steps = 14,
    int afterMs = 220,
    String? badge,
  }) async {
    await glideMouseTo(target, startFrom: startFrom, steps: steps);
    for (final pulse in const [0.3, 0.7, 1.0]) {
      _setCursor(position: target, clickPulse: pulse, badge: badge);
      if (pulse == 0.3) {
        await tester.tapAt(target);
      }
      await tester.pump(_frameDuration);
      await captureFrame();
    }
    _setCursor(position: target);
    if (afterMs > 0) {
      await recordAnimation(afterMs);
    }
  }

  Offset _globalPointForTextOffset(String nodeId, int offset) {
    final layout = screenState.documentLayout!;
    final rect = layout.getRectForPosition(
      DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: offset)),
    )!;
    return layout.getGlobalOffsetFromDocumentOffset(rect.center);
  }

  /// Glides cursor to [offset] inside [nodeId] and dispatches a real pointer tap at that coordinate.
  Future<void> glideAndTapTextOffset(
    String nodeId,
    int offset, {
    Offset? startFrom,
    int steps = 14,
    int afterMs = 180,
  }) async {
    final target = _globalPointForTextOffset(nodeId, offset);
    await glideMouseTo(target, startFrom: startFrom, steps: steps);
    for (final pulse in const [0.3, 0.7, 1.0]) {
      _setCursor(position: target, clickPulse: pulse);
      if (pulse == 0.3) {
        await tester.tapAt(target);
      }
      await tester.pump(_frameDuration);
      await captureFrame();
    }
    _setCursor(position: target);
    if (afterMs > 0) {
      await recordAnimation(afterMs);
    }
  }

  /// Glides to [start] in [nodeId], then dispatches a real mouse drag gesture to [end]
  /// with the synthetic cursor positioned at the exact simulated pointer location on every frame.
  Future<void> glideAndSelectTextRange(
    String nodeId,
    int start,
    int end, {
    Offset? startFrom,
    int moveSteps = 14,
    int dragSteps = 16,
  }) async {
    final rawStart = _globalPointForTextOffset(nodeId, start);
    final rawEnd = _globalPointForTextOffset(nodeId, end);
    // Give single-line drags a tiny vertical delta (+/- 1.5px) so SuperEditor's
    // drag-rect hit-test always has non-zero height while staying centered on the line.
    final sameLine = (rawEnd.dy - rawStart.dy).abs() < 2.0;
    final startPoint = sameLine ? rawStart + const Offset(0, -1.5) : rawStart;
    final endPoint = sameLine ? rawEnd + const Offset(0, 1.5) : rawEnd;

    await glideMouseTo(startPoint, startFrom: startFrom, steps: moveSteps);

    final gesture = await tester.startGesture(startPoint, kind: ui.PointerDeviceKind.mouse);
    _setCursor(position: startPoint, clickPulse: 0.4);
    await tester.pump(_frameDuration);
    await captureFrame();

    for (var i = 1; i <= dragSteps; i++) {
      final t = Curves.easeInOutCubic.transform(i / dragSteps);
      final pos = Offset.lerp(startPoint, endPoint, t)!;
      await gesture.moveTo(pos);
      _setCursor(position: pos);
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    await gesture.up();
    await gesture.removePointer();
    _setCursor(position: endPoint);
    await tester.pump(_frameDuration);
    await captureFrame();
  }

  /// Selects all document content, pauses briefly, then resets cleanly to the exact Frame 0 blank draft.
  Future<void> selectAllAndResetToBlankDraft() async {
    hideCursor();
    final first = document.first;
    final last = document.last;
    editor.execute([
      ChangeSelectionRequest(
        DocumentSelection(
          base: DocumentPosition(nodeId: first.id, nodePosition: first.beginningPosition),
          extent: DocumentPosition(nodeId: last.id, nodePosition: last.endPosition),
        ),
        SelectionChangeType.expandSelection,
        SelectionReason.userInteraction,
      ),
    ]);
    await hold(450);

    // Replace everything back to the exact initial blank draft `[title (H1), body_0 (paragraph)]`.
    final existingIds = <String>[
      for (var i = 0; i < document.nodeCount; i++) document.getNodeAt(i)!.id,
    ];
    final requests = <EditRequest>[
      const ClearSelectionRequest(),
      for (final id in existingIds) DeleteNodeRequest(nodeId: id),
      InsertNodeAtIndexRequest(
        nodeIndex: 0,
        newNode: ParagraphNode(
          id: "title",
          text: AttributedText(),
          metadata: const {NodeMetadata.blockType: header1Attribution},
        ),
      ),
      InsertNodeAtIndexRequest(
        nodeIndex: 1,
        newNode: ParagraphNode(
          id: "body_0",
          text: AttributedText(),
        ),
      ),
      const ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "title", nodePosition: TextNodePosition(offset: 0)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ];
    editor.execute(requests);
    screenState.focusEditor();
    await tester.pump();
    await syncCaretOpaque();
    await hold(420);
  }

  /// Selects all document content, pauses briefly, then resets cleanly to a single empty paragraph (`p1`).
  Future<void> selectAllAndResetToSingleParagraph({String nodeId = "p1"}) async {
    hideCursor();
    final first = document.first;
    final last = document.last;
    editor.execute([
      ChangeSelectionRequest(
        DocumentSelection(
          base: DocumentPosition(nodeId: first.id, nodePosition: first.beginningPosition),
          extent: DocumentPosition(nodeId: last.id, nodePosition: last.endPosition),
        ),
        SelectionChangeType.expandSelection,
        SelectionReason.userInteraction,
      ),
    ]);
    await hold(450);

    final existingIds = <String>[
      for (var i = 0; i < document.nodeCount; i++) document.getNodeAt(i)!.id,
    ];
    editor.execute([
      const ClearSelectionRequest(),
      for (final id in existingIds) DeleteNodeRequest(nodeId: id),
      InsertNodeAtIndexRequest(
        nodeIndex: 0,
        newNode: ParagraphNode(id: nodeId, text: AttributedText()),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: nodeId, nodePosition: const TextNodePosition(offset: 0)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
    screenState.focusEditor();
    await tester.pump(const Duration(milliseconds: 750));
    await syncCaretOpaque();
    await hold(420);
  }

  /// Awaits the most recent live HTTP Open Graph / oEmbed fetch triggered by [MediumEditorCommands]
  /// and decodes any fetched thumbnail bytes before capturing subsequent frames.
  Future<void> awaitPendingEmbed() async {
    final rawFetch = _LiveDemoEmbedResolver.lastRawFetch;
    if (rawFetch != null) {
      await tester.runAsync(() => rawFetch);
    }
    // Pump back in the FakeAsync zone so the `.then` continuation in MediumEditorCommands
    // executes its ReplaceNodeRequest and rebuilds the card with real metadata.
    await tester.pump();
    await tester.pump();
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(MediumEditorScreen));
      for (var i = 0; i < document.nodeCount; i++) {
        final node = document.getNodeAt(i);
        if (node is MediumLinkPreviewNode && node.thumbnailBytes != null) {
          await precacheImage(MemoryImage(node.thumbnailBytes!), ctx);
        } else if (node is MediumVideoEmbedNode && node.thumbnailBytes != null) {
          await precacheImage(MemoryImage(node.thumbnailBytes!), ctx);
        }
      }
    });
    await tester.pump();
  }
}

// ============================================================================
// Synthetic macOS Cursor Overlay
// ============================================================================

class _DemoCursorState {
  const _DemoCursorState({
    required this.position,
    required this.visible,
    this.clickPulse = 0.0,
    this.badge,
  });

  const _DemoCursorState.hidden()
      : position = Offset.zero,
        visible = false,
        clickPulse = 0.0,
        badge = null;

  final Offset position;
  final bool visible;
  final double clickPulse;
  final String? badge;
}

class _MacCursorPainter extends CustomPainter {
  const _MacCursorPainter({required this.cursor});

  final _DemoCursorState cursor;

  @override
  void paint(Canvas canvas, Size size) {
    final pos = cursor.position;

    // Subtle expanding Medium-green click ripple
    if (cursor.clickPulse > 0) {
      final radius = 7.0 + cursor.clickPulse * 14.0;
      final alpha = ((1.0 - cursor.clickPulse) * 0.55).clamp(0.0, 0.55);
      canvas.drawCircle(
        pos,
        radius,
        Paint()
          ..color = MediumThemeData.light.publishGreen.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    // Crisp macOS arrow pointer with subtle drop shadow
    final arrow = Path()
      ..moveTo(pos.dx, pos.dy)
      ..lineTo(pos.dx, pos.dy + 17.0)
      ..lineTo(pos.dx + 4.3, pos.dy + 13.0)
      ..lineTo(pos.dx + 7.4, pos.dy + 19.2)
      ..lineTo(pos.dx + 9.9, pos.dy + 18.0)
      ..lineTo(pos.dx + 6.8, pos.dy + 11.8)
      ..lineTo(pos.dx + 12.2, pos.dy + 11.8)
      ..close();

    canvas
      ..drawShadow(arrow, const Color(0x55000000), 3.0, false)
      ..drawPath(arrow, Paint()..color = const Color(0xFF1A1A1A))
      ..drawPath(
        arrow,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.35
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(covariant _MacCursorPainter oldDelegate) =>
      oldDelegate.cursor.position != cursor.position ||
      oldDelegate.cursor.visible != cursor.visible ||
      oldDelegate.cursor.clickPulse != cursor.clickPulse ||
      oldDelegate.cursor.badge != cursor.badge;
}

// ============================================================================
// Raw RGBA Pipe to ffmpeg
// ============================================================================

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
    unawaited(process.stdout.drain<void>());
    final stderrBuffer = StringBuffer();
    process.stderr.transform(const SystemEncoding().decoder).listen(stderrBuffer.write);
    return _FfmpegRawRecorder._(process, stderrBuffer);
  }

  _FfmpegRawRecorder._(this._process, this._stderrBuffer);

  final Process _process;
  final StringBuffer _stderrBuffer;

  Future<void> writeFrame(Uint8List rgbaBytes) async {
    _process.stdin.add(rgbaBytes);
    await _process.stdin.flush();
  }

  Future<void> finish() async {
    await _process.stdin.close();
    final exitCode = await _process.exitCode;
    if (exitCode != 0) {
      throw StateError("ffmpeg exited with code $exitCode:\n$_stderrBuffer");
    }
  }
}

// ============================================================================
// Real Font Loader (Georgia, Charter, Roboto, SF Mono, MaterialIcons, Apple Color Emoji)
// ============================================================================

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
  await loadFamily("Apple Color Emoji", ["/System/Library/Fonts/Apple Color Emoji.ttc"]);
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

class _RealHttpOverrides extends HttpOverrides {}

class _LiveDemoEmbedResolver implements MediumEmbedResolver {
  static const _inner = HttpMediumEmbedResolver();
  static Future<Object?>? lastRawFetch;

  const _LiveDemoEmbedResolver();

  @override
  Future<MediumLinkPreviewMetadata?> resolveLinkPreview(String rawUrl) {
    final future = Zone.root.run(
      () => HttpOverrides.runWithHttpOverrides(
        () => _inner.resolveLinkPreview(rawUrl),
        _RealHttpOverrides(),
      ),
    );
    lastRawFetch = future;
    return future;
  }

  @override
  Future<MediumVideoEmbedMetadata?> resolveVideoEmbed(String rawUrl) {
    final future = Zone.root.run(
      () => HttpOverrides.runWithHttpOverrides(
        () => _inner.resolveVideoEmbed(rawUrl),
        _RealHttpOverrides(),
      ),
    );
    lastRawFetch = future;
    return future;
  }
}
