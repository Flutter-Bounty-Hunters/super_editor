import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:math" as math;
import "dart:ui" as ui;

import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_workspace_controller.dart";
import "package:slack/features/composer/slack_message_composer.dart";
import "package:slack/features/workspace/slack_message_feed.dart";
import "package:slack/features/workspace/slack_thread_panel.dart";
import "package:slack/infrastructure/network/slack_link_unfurl_service.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";
import "package:super_editor/super_editor.dart";

/// Generates focused, marketing-grade, seamlessly looping Slack Desktop feature demo MP4 clips
/// under `app_clones/slack/doc/demos/` via deterministic headless widget testing piped to `ffmpeg`.
///
/// Run all clips:
///   flutter test test/slack_demo_videos_test.dart --dart-define=SLACK_RECORD_DEMOS=true
///
/// Record a single clip by prefix (e.g. `01`):
///   flutter test test/slack_demo_videos_test.dart \
///     --dart-define=SLACK_RECORD_DEMOS=true \
///     --dart-define=SLACK_DEMO_FILTER=01
void main() {
  const recordDemos = bool.fromEnvironment("SLACK_RECORD_DEMOS");
  const outDirPath = String.fromEnvironment("SLACK_DEMOS_DIR", defaultValue: "doc/demos");
  const demoFilter = String.fromEnvironment("SLACK_DEMO_FILTER");
  const fps = 24;

  bool shouldRecord(String clipPrefix) => demoFilter.isEmpty || clipPrefix.startsWith(demoFilter);

  testWidgets(
    "records focused Slack Desktop marketing feature demo MP4 videos",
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

      // -----------------------------------------------------------------------
      // Clip 01: Live Inline mrkdwn Formatting & Active Toolbar Sync
      // -----------------------------------------------------------------------
      if (shouldRecord("01")) {
        // 450×208 @ 2.0× -> 900×416 (2.16:1, canonical 900px width, even height).
        // Composer sits anchored at the bottom like real Slack Desktop so it grows upward
        // naturally as Shift+Enter adds lines, keeping unused vertical space minimal.
        const stageSize = Size(450, 208);

        await _recordComposerDemo(
          tester: tester,
          outputPath: "${outDir.path}/01_live_mrkdwn_formatting.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          placeholderText: "Message #project-a1company",
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: focused empty composer with live opaque desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Act 1: Live inline mrkdwn triggers with readable pre-trigger pauses
            await stage.typeText("*Release 2.4*", framesPerChar: 2, pauseBeforeLastCharMs: 300);
            await stage.hold(320);
            await stage.typeText(" is ", framesPerChar: 2);
            await stage.typeText("_ready_", framesPerChar: 2, pauseBeforeLastCharMs: 300);
            await stage.hold(320);
            await stage.typeText(" for ", framesPerChar: 2);
            await stage.typeText("~Friday~", framesPerChar: 2, pauseBeforeLastCharMs: 300);
            await stage.hold(320);
            await stage.typeText(" Thursday.", framesPerChar: 2);
            await stage.hold(360);

            // Shift+Enter inserts a new line inside the composer without sending
            await stage.pressShiftEnter();
            await stage.typeText("Run ", framesPerChar: 2);
            await stage.typeText("`make deploy`", framesPerChar: 2, pauseBeforeLastCharMs: 320);
            await stage.hold(340);
            await stage.typeText(" before tagging the build.", framesPerChar: 2);
            await stage.hold(340);

            await stage.pressShiftEnter();
            await stage.typeText("Share final QA sign-off in thread.", framesPerChar: 2);
            await stage.hold(480);

            // Act 2: Glide cursor into Bold & Inline Code to show live toolbar pill sync,
            // then drag-select "Thursday" via real mouse events and click Underline (`U`).
            final firstPara = doc.first as ParagraphNode;
            final firstText = firstPara.text.toPlainText();
            final releaseIdx = firstText.indexOf("Release");
            await stage.glideAndTapTextOffset(
              firstPara.id,
              releaseIdx + 3,
              startFrom: Offset(stageSize.width + 14, stageSize.height - 28),
              steps: 18,
            );
            await stage.hold(680);

            final secondPara = doc.getNodeAt(1)! as ParagraphNode;
            final codeIdx = secondPara.text.toPlainText().indexOf("make deploy");
            await stage.glideAndTapTextOffset(
              secondPara.id,
              codeIdx + 5,
              steps: 16,
            );
            await stage.hold(680);

            // Real mouse drag-selection across "Thursday" + click `U` toolbar button
            final thursdayIdx = firstText.indexOf("Thursday");
            await stage.glideAndDragSelectTextRange(
              firstPara.id,
              thursdayIdx,
              thursdayIdx + "Thursday".length,
              moveSteps: 16,
              dragSteps: 16,
            );
            await stage.hold(320);

            await stage.glideAndTap(
              find.byTooltip("Underline (⌘U)"),
              steps: 16,
              afterMs: 260,
            );
            await stage.hold(420);

            // Click at the end of line 3 so selection collapses cleanly, then exit cursor off-frame
            final thirdPara = doc.getNodeAt(2)! as ParagraphNode;
            await stage.glideAndTapTextOffset(
              thirdPara.id,
              thirdPara.text.length,
              steps: 16,
            );
            await stage.glideMouseTo(
              Offset(stageSize.width + 18, stageSize.height - 24),
              steps: 14,
            );
            stage.hideCursor();

            // Hold finished result with live blinking caret before resetting for a seamless loop
            await stage.recordAnimation(1700);

            // Select all & delete to return pixel-identically to Frame 0
            await stage.selectAllAndDeleteForLoop();
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 02: Headings & Text Styles (# / ## / ### + ¶ ⌄ Heading Dropdown)
      // -----------------------------------------------------------------------
      if (shouldRecord("02")) {
        // 450×256 @ 2.0× -> 900×512 (1.76:1, canonical 900px width, even height).
        // Sized cleanly so all 3 heading tiers + normal paragraph fit without scrolling
        // AND the 4-tier `¶ ⌄` PopupMenu opens directly below the toolbar with zero clipping.
        const stageSize = Size(450, 256);

        await _recordComposerDemo(
          tester: tester,
          outputPath: "${outDir.path}/02_headings_and_text_styles.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          placeholderText: "Message #project-a1company",
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: focused blank composer with live opaque desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Act 1: Live `# `, `## `, `### ` heading triggers with readable pre-space pauses
            await stage.typeText("# ", framesPerChar: 2, pauseBeforeLastCharMs: 320);
            await stage.typeText("Q3 Launch Plan", framesPerChar: 2);
            await stage.hold(340);

            // Shift+Enter at end of heading resets new line to Normal text (`¶ ⌄` turns off)
            await stage.pressShiftEnter();
            await stage.typeText("## ", framesPerChar: 2, pauseBeforeLastCharMs: 320);
            await stage.typeText("Rollout Milestones", framesPerChar: 2);
            await stage.hold(340);

            await stage.pressShiftEnter();
            await stage.typeText("### ", framesPerChar: 2, pauseBeforeLastCharMs: 320);
            await stage.typeText("Beta Sign-off", framesPerChar: 2);
            await stage.hold(340);

            await stage.pressShiftEnter();
            await stage.typeText("All staging checks are green.", framesPerChar: 2);
            await stage.hold(480);

            // Act 2: Click into the Small heading ("Beta Sign-off") to light up `¶ ⌄`,
            // open the real 4-tier Heading & Text Style dropdown, and promote it to Medium heading.
            final smallHeadingNode = doc.getNodeAt(2)! as ParagraphNode;
            await stage.glideAndTapTextOffset(
              smallHeadingNode.id,
              smallHeadingNode.text.length,
              startFrom: Offset(stageSize.width + 14, stageSize.height - 32),
              steps: 18,
              afterMs: 320,
            );

            await stage.glideAndTap(
              find.byTooltip("Heading & text style"),
              steps: 16,
              afterMs: 320,
            );
            // Hold open dropdown so all 4 tiers + active blue checkmark are clearly legible
            await stage.hold(640);

            // Click "Medium heading" inside the real open PopupMenu
            await stage.glideAndTap(
              find.text("Medium heading"),
              steps: 16,
              afterMs: 360,
            );
            await stage.hold(420);

            // Click at the end of the normal body line (`¶ ⌄` pill turns off), then exit cursor
            final normalNode = doc.getNodeAt(3)! as ParagraphNode;
            await stage.glideAndTapTextOffset(
              normalNode.id,
              normalNode.text.length,
              steps: 16,
            );
            await stage.glideMouseTo(
              Offset(stageSize.width + 18, stageSize.height - 24),
              steps: 14,
            );
            stage.hideCursor();

            // Hold finished heading hierarchy with blinking desktop caret before seamless loop reset
            await stage.recordAnimation(1700);

            // Select all & delete to return pixel-identically to Frame 0
            await stage.selectAllAndDeleteForLoop();
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 03: Bulleted & Numbered Lists with Multi-Level Nesting
      // -----------------------------------------------------------------------
      if (shouldRecord("03")) {
        // 450×292 @ 2.0× -> 900×584 (1.54:1, canonical 900px width, even height).
        // Fits 6 nested list lines cleanly inside the composer without internal scrolling.
        const stageSize = Size(450, 292);

        await _recordComposerDemo(
          tester: tester,
          outputPath: "${outDir.path}/03_lists_and_nesting.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          placeholderText: "Message #project-a1company",
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: focused blank composer with live opaque desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Act 1: Live `- ` bulleted list -> Enter continuation -> Tab nesting (• -> ○ -> ▪)
            await stage.typeText("- ", framesPerChar: 2, pauseBeforeLastCharMs: 320);
            await stage.typeText("Prepare release notes", framesPerChar: 2);
            await stage.hold(280);

            // Plain Enter continues the list without sending; Tab indents to Level 1 (○)
            await stage.pressEnter(settleMs: 180);
            await stage.pressTab(settleMs: 260);
            await stage.typeText("Highlight breaking changes", framesPerChar: 2);
            await stage.hold(280);

            // Plain Enter stays at Level 1; Tab indents to Level 2 (▪)
            await stage.pressEnter(settleMs: 180);
            await stage.pressTab(settleMs: 260);
            await stage.typeText("Update migration guide", framesPerChar: 2);
            await stage.hold(320);

            // Enter -> Shift+Tab twice back to Level 0 -> empty Enter exits bullet list cleanly
            await stage.pressEnter(settleMs: 180);
            await stage.pressShiftTab(settleMs: 220);
            await stage.pressShiftTab(settleMs: 220);
            await stage.pressEnter(settleMs: 280);

            // Act 2: Live `1. ` numbered list -> nested `a.` via Tab -> outdent to auto-increment `2.`
            await stage.typeText("1. ", framesPerChar: 2, pauseBeforeLastCharMs: 320);
            await stage.typeText("Tag v2.4.0 build", framesPerChar: 2);
            await stage.hold(280);

            await stage.pressEnter(settleMs: 180);
            await stage.pressTab(settleMs: 260);
            await stage.typeText("Verify macOS & Web artifacts", framesPerChar: 2);
            await stage.hold(280);

            await stage.pressEnter(settleMs: 180);
            await stage.pressShiftTab(settleMs: 260);
            await stage.typeText("Publish release announcement", framesPerChar: 2);
            await stage.hold(360);

            // Act 3: Glide pointer into bulleted list to show live Bulleted List pill sync,
            // then back to the end of `2.` to show Ordered List pill sync before exiting cursor.
            final bulletNode = doc.getNodeAt(1)! as ListItemNode;
            await stage.glideAndTapTextOffset(
              bulletNode.id,
              bulletNode.text.length,
              startFrom: Offset(stageSize.width + 14, stageSize.height - 32),
              steps: 18,
              afterMs: 560,
            );

            final lastOrderedNode = doc.last as ListItemNode;
            await stage.glideAndTapTextOffset(
              lastOrderedNode.id,
              lastOrderedNode.text.length,
              steps: 16,
              afterMs: 220,
            );
            await stage.glideMouseTo(
              Offset(stageSize.width + 18, stageSize.height - 24),
              steps: 14,
            );
            stage.hideCursor();

            // Hold finished nested lists with blinking desktop caret before loop reset
            await stage.recordAnimation(1700);

            // Select all & delete to return pixel-identically to Frame 0
            await stage.selectAllAndDeleteForLoop();
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 04: Blockquotes (> Trigger, Seamless Multi-Line Continuation & Toolbar Toggle)
      // -----------------------------------------------------------------------
      if (shouldRecord("04")) {
        // 450×236 @ 2.0× -> 900×472 (1.91:1, canonical 900px width, even height).
        const stageSize = Size(450, 236);

        await _recordComposerDemo(
          tester: tester,
          outputPath: "${outDir.path}/04_blockquotes.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          fps: fps,
          placeholderText: "Message #project-a1company",
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: focused blank composer with live opaque desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Act 1: Lead-in line -> live `> ` blockquote trigger -> seamless multi-line Enter -> empty Enter exit
            await stage.typeText("From today's architecture review:", framesPerChar: 2);
            await stage.hold(260);

            await stage.pressShiftEnter();
            await stage.typeText("> ", framesPerChar: 2, pauseBeforeLastCharMs: 320);
            await stage.typeText("Keep the ", framesPerChar: 2);
            await stage.typeText("*hot path*", framesPerChar: 2, pauseBeforeLastCharMs: 260);
            await stage.typeText(" zero-allocation.", framesPerChar: 2);
            await stage.hold(280);

            // Plain Enter continues the blockquote with one seamless vertical `#DDDDDD` bar
            await stage.pressEnter(settleMs: 200);
            await stage.typeText("Fallback retries run on a background worker.", framesPerChar: 2);
            await stage.hold(300);

            // Plain Enter creates an empty quote line; second Enter exits back to normal paragraph
            await stage.pressEnter(settleMs: 240);
            await stage.pressEnter(settleMs: 300);

            await stage.typeText("Will share updated benchmarks after staging.", framesPerChar: 2);
            await stage.hold(480);

            // Act 2: Glide cursor to Blockquote toolbar button (`⌘⇧9`), toggle on then off
            await stage.glideAndTap(
              find.byTooltip("Blockquote (⌘⇧9)"),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 32),
              steps: 18,
              afterMs: 560,
            );
            await stage.glideAndTap(
              find.byTooltip("Blockquote (⌘⇧9)"),
              steps: 6,
              afterMs: 320,
            );

            // Exit cursor smoothly off-frame
            await stage.glideMouseTo(
              Offset(stageSize.width + 18, stageSize.height - 24),
              steps: 14,
            );
            stage.hideCursor();

            // Hold finished result with live blinking caret before seamless loop reset
            await stage.recordAnimation(1700);

            // Select all & delete to return pixel-identically to Frame 0
            await stage.selectAllAndDeleteForLoop();
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 05: Fenced Code Blocks (```) & Code Snippets Modal
      // -----------------------------------------------------------------------
      if (shouldRecord("05")) {
        // 480×336 @ 2.0× scaled to 900×630 (1.43:1, canonical 900px width, even height).
        // Accommodates the fenced code block, staged snippet chip, upward `+` menu, and modal cleanly.
        const stageSize = Size(480, 336);

        await _recordComposerDemo(
          tester: tester,
          outputPath: "${outDir.path}/05_code_blocks_and_snippets.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          placeholderText: "Message #project-a1company",
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: focused blank composer with live opaque desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Act 1: Lead-in line -> live ``` fenced code block -> multiline Enter -> literal *syntax* -> triple-Enter exit
            await stage.typeText("Deploy verification script:", framesPerChar: 2);
            await stage.hold(240);

            await stage.pressShiftEnter();
            await stage.typeText("``` ", framesPerChar: 2, pauseBeforeLastCharMs: 340);
            await stage.typeText('const version = "2.4.0";', framesPerChar: 2);
            await stage.pressEnter(settleMs: 160);
            await stage.typeText("// *raw* syntax stays literal", framesPerChar: 2);
            await stage.pressEnter(settleMs: 160);
            await stage.typeText("deploy(version);", framesPerChar: 2);
            await stage.hold(320);

            // Triple Enter cleanly exits the fenced code block back to a normal paragraph
            await stage.pressEnter(settleMs: 140);
            await stage.pressEnter(settleMs: 160);
            await stage.pressEnter(settleMs: 280);

            await stage.typeText("Full script attached below.", framesPerChar: 2);
            await stage.hold(380);

            // Act 2: Click `+` -> `Create a code snippet` modal -> title & Create Snippet -> staged chip
            await stage.glideAndTap(
              find.byTooltip("Attach & create"),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 28),
              steps: 18,
              afterMs: 420,
            );
            await stage.glideAndTap(
              find.text("Create a code snippet (⌘⇧Enter)"),
              steps: 14,
              afterMs: 360,
            );

            // Type snippet title cleanly into the real modal TextField
            final titleField = find.byWidgetPredicate(
              (w) => w is TextField && w.decoration?.hintText == "release_check.py",
            );
            await stage.glideAndTap(titleField, steps: 14, afterMs: 160);
            await stage.typeIntoTextField(titleField, "release_check.py", framesPerChar: 2);
            await stage.hold(460);

            // Click green "Create Snippet" button -> attaches staged snippet chip to composer
            await stage.glideAndTap(
              find.text("Create Snippet"),
              steps: 16,
              afterMs: 320,
            );

            // Exit cursor smoothly off-frame
            await stage.glideMouseTo(
              Offset(stageSize.width + 18, stageSize.height - 24),
              steps: 14,
            );
            stage.hideCursor();

            // Hold finished fenced code block + staged snippet chip with blinking caret
            await stage.recordAnimation(1700);

            // Cleanly remove staged chip + select all & delete to return pixel-identically to Frame 0
            await stage.selectAllAndDeleteForLoop(
              clearStagedChips: true,
            );
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 06: Hyperlinks (Auto-Link URLs, Add Link Modal & Cmd+V Paste Over Selection)
      // -----------------------------------------------------------------------
      if (shouldRecord("06")) {
        // 540×348 @ 2.0× -> scaled to 900×580 (1.55:1, even height).
        // Fits the Light-theme `Add link` modal cleanly over the composer with zero clipping.
        const stageSize = Size(540, 348);

        var mockClipboardText = "https://status.slack.com";
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == "Clipboard.getData") {
            return <String, dynamic>{"text": mockClipboardText};
          }
          if (call.method != "Clipboard.setData") {
            return null;
          }
          final args = call.arguments as Map<dynamic, dynamic>?;
          mockClipboardText = (args?["text"] as String?) ?? "";
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        await _recordComposerDemo(
          tester: tester,
          outputPath: "${outDir.path}/06_hyperlinks.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          placeholderText: "Message #project-a1company",
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: focused blank composer with live opaque desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Beat 1: Bare URL auto-links on Space; trailing text stays plain black
            await stage.typeText("Docs: https://supereditor.dev ", framesPerChar: 2, pauseBeforeLastCharMs: 360);
            await stage.typeText("is live.", framesPerChar: 2);
            await stage.hold(300);

            // Beat 2: Select text -> toolbar Link (⌘⇧U) -> `Add link` modal -> Save
            await stage.pressShiftEnter();
            await stage.typeText("Review the release notes before launch.", framesPerChar: 2);
            await stage.hold(260);

            final line2 = doc.last as TextNode;
            final line2Text = line2.text.toPlainText();
            final releaseStart = line2Text.indexOf("release notes");
            final releaseEnd = releaseStart + "release notes".length;
            await stage.glideAndDragSelectTextRange(
              line2.id,
              releaseStart,
              releaseEnd,
              startFrom: Offset(stageSize.width + 14, stageSize.height - 64),
              moveSteps: 16,
              dragSteps: 14,
            );
            expect(
              stage.composer.selection,
              DocumentSelection(
                base: DocumentPosition(
                  nodeId: line2.id,
                  nodePosition: TextNodePosition(offset: releaseStart),
                ),
                extent: DocumentPosition(
                  nodeId: line2.id,
                  nodePosition: TextNodePosition(offset: releaseEnd),
                ),
              ),
            );
            await stage.hold(220);

            await stage.glideAndTap(
              find.byTooltip("Link (⌘⇧U)"),
              steps: 16,
              afterMs: 420,
            );

            // Modal opens with `Text` pre-populated as "release notes"; type URL into `Link`
            final linkField = find.byWidgetPredicate(
              (w) => w is TextField && w.decoration?.hintText == "https://slack.com/features",
            );
            await stage.glideAndTap(linkField, steps: 14, afterMs: 160);
            await stage.typeIntoTextField(
              linkField,
              "https://slack.com/releases/4.53",
              framesPerChar: 1,
            );
            await stage.hold(420);

            // Click green Save button -> applies hyperlink inline
            await stage.glideAndTap(
              find.text("Save"),
              steps: 14,
              afterMs: 360,
            );

            // Beat 3: Smart-paste URL (`⌘V`) directly over selected text without overwriting label
            final updatedLine2 = doc.getNodeById(line2.id)! as TextNode;
            await stage.glideAndTapTextOffset(
              updatedLine2.id,
              updatedLine2.text.length,
              steps: 12,
              afterMs: 140,
            );
            await stage.pressShiftEnter();
            await stage.typeText("Track status in the launch dashboard.", framesPerChar: 2);
            await stage.hold(260);

            final line3 = doc.last as TextNode;
            final line3Text = line3.text.toPlainText();
            final dashStart = line3Text.indexOf("launch dashboard");
            final dashEnd = dashStart + "launch dashboard".length;
            await stage.glideAndDragSelectTextRange(
              line3.id,
              dashStart,
              dashEnd,
              startFrom: Offset(stageSize.width + 14, stageSize.height - 64),
              moveSteps: 16,
              dragSteps: 14,
            );
            expect(
              stage.composer.selection,
              DocumentSelection(
                base: DocumentPosition(
                  nodeId: line3.id,
                  nodePosition: TextNodePosition(offset: dashStart),
                ),
                extent: DocumentPosition(
                  nodeId: line3.id,
                  nodePosition: TextNodePosition(offset: dashEnd),
                ),
              ),
            );
            await stage.hold(320);

            // Press ⌘V with `https://status.slack.com` on clipboard -> turns selection blue immediately
            await stage.pressCmdV(settleMs: 460);

            // Tap end of line to clear selection so all 3 blue hyperlinks shine cleanly
            await stage.glideAndTapTextOffset(
              line3.id,
              line3.text.length,
              steps: 12,
              afterMs: 180,
            );
            await stage.glideMouseTo(
              Offset(stageSize.width + 18, stageSize.height - 24),
              steps: 14,
            );
            stage.hideCursor();

            // Hold finished multi-link composer with blinking caret
            await stage.recordAnimation(1700);

            // Select all and delete cleanly to return pixel-identically to Frame 0
            await stage.selectAllAndDeleteForLoop();
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 07: @Mentions & Broadcast Autocomplete
      // -----------------------------------------------------------------------
      if (shouldRecord("07")) {
        // 590×422 @ 2.0× -> scaled to 900×644 (1.40:1, even height).
        // Leaves full clearance above the 2-line composer for the 260px People & broadcast popover.
        const stageSize = Size(590, 422);

        await _recordComposerDemo(
          tester: tester,
          outputPath: "${outDir.path}/07_mentions_autocomplete.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          placeholderText: "Message #project-a1company",
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: focused blank composer with live opaque desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Beat 1: Type `@` -> People & broadcast popover opens -> ArrowDown twice -> Enter -> cyan user pill
            await stage.typeText("Hey @", framesPerChar: 2);
            await stage.hold(460);
            await stage.pressArrowDown(settleMs: 260);
            await stage.pressArrowDown(settleMs: 360);
            await stage.pressEnter(settleMs: 320);

            // Beat 2: Filter live with `@li` -> click `Lisa Amos` row in popover -> second cyan pill
            await stage.typeText("and @li", framesPerChar: 2);
            await stage.hold(360);
            await stage.glideAndTap(
              find.text("Lisa Amos"),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 140),
              steps: 16,
              afterMs: 280,
            );
            await stage.typeText("— ready to ship v4.53?", framesPerChar: 2);
            await stage.hold(320);

            // Beat 3: Bottom `@` trigger button -> filter `@ch` -> Enter -> warm-yellow `@channel` broadcast pill
            await stage.pressShiftEnter();
            await stage.typeText("Heads up ", framesPerChar: 2);
            await stage.glideAndTap(
              find.byTooltip("Mention someone"),
              steps: 16,
              afterMs: 360,
            );
            await stage.typeText("ch", framesPerChar: 3);
            await stage.hold(420);
            await stage.pressEnter(settleMs: 340);
            await stage.typeText("deploy starts at 3pm.", framesPerChar: 2);

            // Hold finished composer showing both cyan user pills and yellow broadcast pill
            await stage.recordAnimation(1700);

            // Select all and delete cleanly to return pixel-identically to Frame 0
            await stage.selectAllAndDeleteForLoop();
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 08: #Channel Mentions Autocomplete
      // -----------------------------------------------------------------------
      if (shouldRecord("08")) {
        // 570×368 @ 2.0× -> scaled to 900×582 (1.55:1, even height).
        // Fits the full 5-channel `Channels` popover cleanly above the 2-line composer.
        const stageSize = Size(570, 368);

        await _recordComposerDemo(
          tester: tester,
          outputPath: "${outDir.path}/08_channel_mentions.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          placeholderText: "Message #project-a1company",
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: focused blank composer with live opaque desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Beat 1: Type `#` mid-sentence -> Channels popover opens -> ArrowDown -> Enter -> #engineering pill
            await stage.typeText("Cutover notes live in #", framesPerChar: 2);
            await stage.hold(460);
            await stage.pressArrowDown(settleMs: 320);
            await stage.pressEnter(settleMs: 320);

            // Beat 2: Filter live with `#des` -> click `design-systems` row -> second cyan channel pill
            await stage.typeText("and tokens in #des", framesPerChar: 2);
            await stage.hold(360);
            await stage.glideAndTap(
              find.text("design-systems"),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 130),
              steps: 16,
              afterMs: 280,
            );
            await stage.pressBackspace(settleMs: 80);
            await stage.typeText(".", framesPerChar: 2);
            await stage.hold(300);

            // Beat 3: Second line with `#mark` -> Tab commit -> `#marketing-campaign` pill
            await stage.pressShiftEnter();
            await stage.typeText("Share launch screenshots in #mark", framesPerChar: 2);
            await stage.hold(420);
            await stage.pressTab(settleMs: 340);
            await stage.typeText("before Friday.", framesPerChar: 2);

            // Hold finished 2-line message with 3 inline #channel pills and blinking caret
            await stage.recordAnimation(1700);

            // Select all and delete cleanly to return pixel-identically to Frame 0
            await stage.selectAllAndDeleteForLoop();
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 09: Emoji Autocomplete (:shortcode:) & Categorized Emoji Picker
      // -----------------------------------------------------------------------
      if (shouldRecord("09")) {
        // 600×428 @ 2.0× -> scaled to 900×642 (1.40:1, even height).
        // Fits the full 340×360 Light-theme Emoji Picker popover cleanly above the composer.
        const stageSize = Size(600, 428);

        await _recordComposerDemo(
          tester: tester,
          outputPath: "${outDir.path}/09_emoji_autocomplete_and_picker.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          placeholderText: "Message #project-a1company",
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: focused blank composer with live opaque desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Beat 1: `:roc` opens Emoji autocomplete with yellow match highlight -> Enter inserts 🚀
            await stage.typeText("Shipped v4.53 :ro", framesPerChar: 2);
            await stage.hold(360);
            await stage.typeText("c", framesPerChar: 2);
            await stage.hold(520);
            await stage.pressEnter(settleMs: 320);

            // Beat 2: Typing `:tada` opens multi-match popover, closing `:` auto-expands live into 🎉
            await stage.typeText("Great work team :ta", framesPerChar: 2);
            await stage.hold(340);
            await stage.typeText(
              "da:",
              framesPerChar: 2,
              pauseBeforeLastCharMs: 420,
            );
            await stage.hold(320);

            // Beat 3: Click `☺` Emoji Picker -> switch to Nature tab -> click ✨ -> inserts into composer
            await stage.pressShiftEnter();
            await stage.typeText("Next up: ", framesPerChar: 2);
            await stage.glideAndTap(
              find.byTooltip("Emoji"),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 28),
              steps: 16,
              afterMs: 440,
            );

            // Switch category tab to Nature (green active underline + filtered grid)
            await stage.glideAndTap(
              find.byTooltip("Nature"),
              steps: 14,
              afterMs: 360,
            );

            // Click ✨ in the picker grid -> closes picker and inserts ✨ at caret
            await stage.glideAndTap(
              find.text("✨"),
              steps: 14,
              afterMs: 280,
            );

            await stage.typeText(" polish & dark mode!", framesPerChar: 2);

            // Hold finished 2-line composer with all three color emojis and live blinking caret
            await stage.recordAnimation(1700);

            // Select all and delete cleanly to return pixel-identically to Frame 0
            await stage.selectAllAndDeleteForLoop();
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 10: Slash Commands (/ & [/] Menu, /topic, /shrug)
      // -----------------------------------------------------------------------
      if (shouldRecord("10")) {
        // 640×430 @ 2.0× -> scaled to 900×604 (1.49:1, canonical 900px width, even height).
        // Renders the real SlackChannelView (#weekly-status-updates header + feed + composer)
        // so the 260px `Commands` popover, live `/topic` header update, and live `/shrug`
        // posted message all fit cleanly with zero cut-off avatars or scrollbar drift.
        const stageSize = Size(640, 430);
        const channelId = "ch_weekly";
        const initialTopic = "Friday async updates across product & engineering";

        await _recordChannelDemo(
          tester: tester,
          outputPath: "${outDir.path}/10_slash_commands.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          initialChannelId: channelId,
          onSetupController: (controller) {
            controller.dismissHuddleBanner();
          },
          script: (stage) async {
            final ctrl = stage.controller;

            // Frame 0: #weekly-status-updates channel with focused blank composer and opaque desktop caret
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Beat 1: Type `/` -> `Commands` popover opens -> ArrowDown to `/topic` -> Enter -> set live topic
            await stage.typeText("/", framesPerChar: 2);
            await stage.hold(560);
            await stage.pressArrowDown(settleMs: 360);
            await stage.pressEnter(settleMs: 300);
            await stage.typeText("v4.53 deploy live at 3pm", framesPerChar: 2);
            await stage.hold(340);
            await stage.pressEnter(settleMs: 120);

            // Hold so viewer clearly sees the updated header topic AND Slack's `Channel topic updated` toast
            await stage.recordAnimation(950);
            ctrl.clearToast();
            await tester.pump();
            await stage.hold(260);

            // Beat 2: Click `[/]` toolbar button -> filter `sh` -> click `/shrug` row -> post `¯\_(ツ)_/¯` message
            await stage.glideAndTap(
              find.byTooltip("Run shortcut / slash command"),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 28),
              steps: 16,
              afterMs: 360,
            );
            await stage.typeText("sh", framesPerChar: 3);
            await stage.hold(380);
            await stage.glideAndTap(
              find.text("/shrug"),
              steps: 14,
              afterMs: 280,
            );
            await stage.typeText("Works on my machine", framesPerChar: 2);
            await stage.hold(340);
            await stage.pressEnter(settleMs: 80);

            // Animate feed settling as Matt's `Works on my machine ¯\_(ツ)_/¯` message lands in the channel
            await stage.recordAnimation(320);

            // Exit synthetic cursor cleanly off-frame
            await stage.glideMouseTo(
              Offset(stageSize.width + 18, stageSize.height - 24),
              steps: 14,
            );
            stage.hideCursor();

            // Hero hold showing both updated channel topic and posted shrug message with live blinking caret
            await stage.recordAnimation(1700);

            // Cleanly restore Frame 0 channel state & opaque caret for a pixel-exact seamless loop
            final msgs = ctrl.messagesForChannel(channelId);
            if (msgs.isNotEmpty && msgs.last.id != "m_w1") {
              ctrl.deleteMessage(channelId, msgs.last.id);
            }
            ctrl
              ..sendMessage(
                channelId: channelId,
                document: MutableDocument(
                  nodes: [
                    ParagraphNode(
                      id: Editor.createNodeId(),
                      text: AttributedText("/topic $initialTopic"),
                    ),
                  ],
                ),
              )
              ..clearToast();
            await tester.pump(const Duration(milliseconds: 60));
            await tester.pump(const Duration(milliseconds: 60));
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 11: Native Message Tables (+ Insert Table Modal, Staging Chip & Feed Grid)
      // -----------------------------------------------------------------------
      if (shouldRecord("11")) {
        // 640×448 @ 2.0× -> scaled to 900×630 (1.43:1, canonical 900px width, even height).
        // Fits the empty Light-theme `Insert table` modal, composer `Table` staging chip,
        // and native bordered Slack feed table cleanly with zero clipping.
        const stageSize = Size(640, 448);

        late String demoChannelId;
        late String initialJoinMsgId;

        await _recordChannelDemo(
          tester: tester,
          outputPath: "${outDir.path}/11_native_tables.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          onSetupController: (controller) {
            controller
              ..dismissHuddleBanner()
              ..createChannel("launch-plan", topic: "Q3 release milestones & ownership");
            demoChannelId = controller.activeChannelId;
            initialJoinMsgId = controller.messagesForChannel(demoChannelId).first.id;
          },
          script: (stage) async {
            final ctrl = stage.controller;

            // Frame 0: clean #launch-plan channel with focused blank composer and opaque caret
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Step 1: Type intro line in composer, then open `+` -> `Insert table`
            await stage.typeText("Q3 launch checklist:", framesPerChar: 2);
            await stage.hold(240);

            await stage.glideAndTap(
              find.byTooltip("Attach & create"),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 28),
              steps: 16,
              afterMs: 420,
            );
            await stage.glideAndTap(
              find.text("Insert table"),
              steps: 14,
              afterMs: 420,
            );

            // Hold briefly so viewer clearly sees the empty focused modal with `Attach Table` disabled
            await stage.hold(520);

            // Step 2: Visibly type a Markdown pipe table from scratch into the empty modal
            final tableField = find.byType(TextField);
            await stage.typeIntoTextField(
              tableField,
              "| Task | Owner | Hours |\n"
              "| --- | --- | --- |\n"
              "| Launch post | Jane | 6 |\n"
              "| QA pass | Sam | 12 |",
              framesPerChar: 1,
            );

            // Hold so viewer sees the typed table and enabled green `Attach Table` button
            await stage.hold(620);

            // Step 3: Click `Attach Table` -> docks the native `Table` staging chip in the composer
            await stage.glideAndTap(
              find.text("Attach Table"),
              startFrom: Offset(stageSize.width - 140, stageSize.height - 130),
              steps: 14,
              afterMs: 360,
            );

            // Hold so viewer clearly sees the `Table` chip (`Task, Owner, Hours | Launch post, Jane, 6`)
            await stage.hold(900);

            // Step 4: Click green Send button -> renders the native bordered Slack table in the feed
            await stage.glideAndTap(
              find.byTooltip("Send now (Enter)"),
              steps: 16,
              afterMs: 120,
            );
            await stage.recordAnimation(320);

            // Exit synthetic cursor cleanly off-frame
            await stage.glideMouseTo(
              Offset(stageSize.width + 18, stageSize.height - 24),
              steps: 14,
            );
            stage.hideCursor();

            // Hero hold showing the rendered native bordered Slack table with live blinking caret
            await stage.recordAnimation(1800);

            // Cleanly restore Frame 0 channel state & opaque caret for a pixel-exact seamless loop
            final msgs = List.of(ctrl.messagesForChannel(demoChannelId));
            for (final m in msgs) {
              if (m.id != initialJoinMsgId) {
                ctrl.deleteMessage(demoChannelId, m.id);
              }
            }
            ctrl.clearToast();
            await tester.pump(const Duration(milliseconds: 60));
            await tester.pump(const Duration(milliseconds: 60));
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // =========================================================================
      // CLIP 12 — Link Unfurls (Live OpenGraph Metadata & Image Fetching)
      // =========================================================================
      if (shouldRecord("12")) {
        // 760×560 @ 2.0× -> scaled to 900×664 (1.36:1, canonical 900px width, even height).
        // Fits the channel header, Today pill, join line, full expanded live GitHub OpenGraph card,
        // and the second message 100% unclipped during both collapse/expand and hero hold.
        const stageSize = Size(760, 560);
        const firstUrl = "https://github.com/superlistapp/super_editor";
        const secondUrl = "https://flutter.dev";
        late String demoChannelId;
        late String initialJoinMsgId;

        await _recordChannelDemo(
          tester: tester,
          outputPath: "${outDir.path}/12_link_unfurls.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          linkUnfurlFetcher: (url) => fetchSlackLinkUnfurl(url, bypassTestHttpOverrides: true),
          onSetupController: (controller) {
            controller
              ..dismissHuddleBanner()
              ..createChannel(
                "design-review",
                topic: "Specs, PRs, and feature previews",
              );
            demoChannelId = controller.activeChannelId;
            initialJoinMsgId = controller.messagesForChannel(demoChannelId).first.id;
          },
          script: (stage) async {
            final ctrl = stage.controller;

            Future<void> awaitAndPrecacheLiveUnfurls() async {
              // Let real HTTP requests complete on the real event loop while pumping FakeAsync
              // so SlackWorkspaceController's .then() / notifyListeners() microtasks drain.
              for (var i = 0; i < 120 && ctrl.hasPendingUnfurls; i++) {
                await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
                await tester.pump();
              }
              expect(ctrl.hasPendingUnfurls, isFalse, reason: "Timed out waiting for live OpenGraph unfurl");

              final msgs = ctrl.messagesForChannel(demoChannelId);
              final ctx = stage.boundaryKey.currentContext;
              if (ctx != null && ctx.mounted) {
                for (final msg in msgs) {
                  for (final u in msg.unfurls) {
                    if (u.imageBytes != null && u.imageBytes!.isNotEmpty) {
                      await tester.runAsync(() => precacheImage(MemoryImage(u.imageBytes!), ctx));
                    }
                    if (u.faviconBytes != null && u.faviconBytes!.isNotEmpty) {
                      await tester.runAsync(() => precacheImage(MemoryImage(u.faviconBytes!), ctx));
                    }
                  }
                }
              }
              await tester.pump(const Duration(milliseconds: 40));
              await tester.pump(const Duration(milliseconds: 40));
            }

            // Frame 0: clean #design-review channel with focused composer & live caret
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(520);

            // Step 1: Type a message with a real URL and press Enter -> message posts, then live
            // GitHub OpenGraph unfurl resolves asynchronously with real favicon & preview image.
            await stage.typeText(
              "Check out the editor toolkit: $firstUrl",
              framesPerChar: 1,
            );
            await stage.hold(280);
            await stage.pressEnter(settleMs: 180);
            await awaitAndPrecacheLiveUnfurls();
            await stage.recordAnimation(900);

            // Step 2: Click the real `(XX kB) ▾` toggle to collapse the OpenGraph preview image
            final toggleFinder = find.byKey(const ValueKey("slack_unfurl_toggle_$firstUrl"));
            expect(toggleFinder, findsOneWidget);
            await stage.glideAndTap(
              toggleFinder,
              startFrom: Offset(stageSize.width - 60, stageSize.height - 60),
              steps: 18,
              afterMs: 260,
            );
            await stage.hold(760);

            // Step 3: Click `(XX kB) ▸` again to expand the preview image back
            await stage.glideAndTap(
              toggleFinder,
              steps: 6,
              afterMs: 260,
            );
            await stage.hold(620);

            // Step 4: Send a second live URL -> resolves real Flutter OpenGraph unfurl card
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.typeText(
              "Built with Flutter: $secondUrl",
              framesPerChar: 1,
            );
            await stage.hold(260);
            await stage.pressEnter(settleMs: 180);
            await awaitAndPrecacheLiveUnfurls();
            await stage.recordAnimation(860);

            // Step 5: Hover the Flutter unfurl card to reveal the `×` dismiss button, then dismiss it
            expect(find.byType(SlackLinkUnfurlCard), findsNWidgets(2));
            final secondCardFinder = find.byType(SlackLinkUnfurlCard).last;
            final secondCardRect = tester.getRect(secondCardFinder);
            final hoverTarget = Offset(
              secondCardRect.left + 160,
              (secondCardRect.top + 36).clamp(80.0, stageSize.height - 150),
            );
            final hoverStart = Offset(stageSize.width - 42, stageSize.height - 150);
            final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
            await mouse.addPointer(location: hoverStart);
            await tester.pump();

            await stage.glideMouseTo(
              hoverTarget,
              startFrom: hoverStart,
              steps: 16,
              mouseGesture: mouse,
            );
            await stage.hold(340);

            final dismissFinder = find.byTooltip("Remove link preview").last;
            final dismissTarget = tester.getCenter(dismissFinder);
            await stage.glideMouseTo(
              dismissTarget,
              steps: 12,
              mouseGesture: mouse,
            );
            await stage.hold(360);

            await stage.clickAtWithMouse(
              dismissTarget,
              mouseGesture: mouse,
              afterMs: 300,
            );

            // Glide cursor cleanly off-frame and release real hover pointer
            await stage.glideMouseTo(
              Offset(stageSize.width + 18, stageSize.height - 24),
              steps: 14,
              mouseGesture: mouse,
            );
            await mouse.removePointer();
            await tester.pump();
            stage.hideCursor();

            // Hero hold showing Message 1 with expanded real GitHub unfurl + Message 2 with dismissed preview
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.recordAnimation(1700);

            // Cleanly restore Frame 0 channel state & opaque caret for a pixel-exact seamless loop
            final msgs = List.of(ctrl.messagesForChannel(demoChannelId));
            for (final m in msgs) {
              if (m.id != initialJoinMsgId) {
                ctrl.deleteMessage(demoChannelId, m.id);
              }
            }
            ctrl.clearToast();
            await tester.pump(const Duration(milliseconds: 60));
            await tester.pump(const Duration(milliseconds: 60));
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // =========================================================================
      // CLIP 13 — Inline Hex Color Swatches (#RRGGBB)
      // =========================================================================
      if (shouldRecord("13")) {
        // 640×448 @ 2.0× -> scaled to 900×630 (1.43:1, canonical 900px width, even height).
        const stageSize = Size(640, 448);
        late String demoChannelId;
        late String initialJoinMsgId;

        await _recordChannelDemo(
          tester: tester,
          outputPath: "${outDir.path}/13_hex_color_swatches.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          onSetupController: (controller) {
            controller
              ..dismissHuddleBanner()
              ..createChannel(
                "brand-tokens",
                topic: "Semantic color tokens",
              );
            demoChannelId = controller.activeChannelId;
            initialJoinMsgId = controller.messagesForChannel(demoChannelId).first.id;
          },
          script: (stage) async {
            final ctrl = stage.controller;

            // Frame 0: clean #brand-tokens channel with focused composer & live opaque caret
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(520);

            // Message 1: Multi-line palette with uppercase + lowercase #RRGGBB codes
            // plus an inline code span proving `#4A154B` in code stays literal without a swatch.
            await stage.typeText("Semantic palette tokens:", framesPerChar: 1);
            await stage.pressShiftEnter(settleMs: 120);
            await stage.typeText(
              "Brand #4A154B · Success #22c55e · Alert #EF4444 · Link #3B82F6",
              framesPerChar: 1,
            );
            await stage.pressShiftEnter(settleMs: 120);
            await stage.typeText(
              "Inline code `#4A154B` stays literal without a swatch",
              framesPerChar: 1,
            );
            await stage.hold(340);

            // Send Message 1 -> renders 12×12 rounded color swatches right beside each hex code
            await stage.pressEnter(settleMs: 220);
            await stage.recordAnimation(900);

            // Message 2: Light surface + warm gold + emerald swatches (shows crisp border on light swatches)
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.typeText(
              "Accents: Surface #F8F8F8 · Gold #F2C744 · Emerald #007A5A",
              framesPerChar: 1,
            );
            await stage.hold(320);

            // Send Message 2 -> renders second message with light/accent swatches
            await stage.pressEnter(settleMs: 220);
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);

            // Hero hold showing all rendered inline hex swatches with live blinking caret
            await stage.recordAnimation(1800);

            // Cleanly restore Frame 0 channel state & opaque caret for a pixel-exact seamless loop
            final msgs = List.of(ctrl.messagesForChannel(demoChannelId));
            for (final m in msgs) {
              if (m.id != initialJoinMsgId) {
                ctrl.deleteMessage(demoChannelId, m.id);
              }
            }
            ctrl.clearToast();
            await tester.pump(const Duration(milliseconds: 60));
            await tester.pump(const Duration(milliseconds: 60));
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // =========================================================================
      // CLIP 14 — Inline Message Editing (Hover ⋮ -> Edit, Save Changes, ↑ & Esc)
      // =========================================================================
      if (shouldRecord("14")) {
        // 680×480 @ 2.0× -> scaled to 900×636 (1.42:1, canonical 900px width, even height).
        // Gives comfortable room for the More Actions dropdown menu and in-place inline edit composer.
        const stageSize = Size(680, 480);
        late String demoChannelId;
        late String initialJoinMsgId;

        await _recordChannelDemo(
          tester: tester,
          outputPath: "${outDir.path}/14_inline_message_editing.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          onSetupController: (controller) {
            controller
              ..dismissHuddleBanner()
              ..createChannel(
                "release-notes",
                topic: "Launch checklists & sign-offs",
              );
            demoChannelId = controller.activeChannelId;
            initialJoinMsgId = controller.messagesForChannel(demoChannelId).first.id;
          },
          script: (stage) async {
            final ctrl = stage.controller;

            // Frame 0: clean #release-notes channel with focused composer & live opaque caret
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(520);

            // Step 1: Compose and send a message to edit
            await stage.typeText(
              "Release 4.2 deploy is scheduled for Friday at 3pm.",
              framesPerChar: 1,
            );
            await stage.hold(260);
            await stage.pressEnter(settleMs: 220);
            await stage.recordAnimation(640);

            // Step 2: Hover the sent message row with a real mouse pointer to reveal the floating action bar
            final msgRowFinder = find.byType(SlackMessageRow).last;
            expect(msgRowFinder, findsOneWidget);
            final msgRect = tester.getRect(msgRowFinder);
            final hoverStart = Offset(stageSize.width - 44, stageSize.height - 130);
            final hoverTarget = Offset(msgRect.left + 210, msgRect.center.dy);

            final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
            await mouse.addPointer(location: hoverStart);
            await tester.pump();

            await stage.glideMouseTo(
              hoverTarget,
              startFrom: hoverStart,
              steps: 14,
              mouseGesture: mouse,
            );
            await stage.hold(320);

            // Click `⋮` More actions button to open the dropdown menu
            final moreFinder = find.byTooltip("More actions");
            expect(moreFinder, findsOneWidget);
            final moreTarget = tester.getCenter(moreFinder);
            await stage.glideMouseTo(
              moreTarget,
              steps: 12,
              mouseGesture: mouse,
            );
            await stage.clickAtWithMouse(
              moreTarget,
              mouseGesture: mouse,
              afterMs: 360,
            );

            // Hold briefly so `Edit message` menu item is clearly readable, then click it
            final editMenuItemFinder = find.text("Edit message");
            expect(editMenuItemFinder, findsOneWidget);
            final editMenuTarget = tester.getCenter(editMenuItemFinder);
            await stage.glideMouseTo(
              editMenuTarget,
              steps: 12,
              mouseGesture: mouse,
            );
            await stage.hold(260);
            await stage.glideAndTapOffset(
              editMenuTarget,
              startFrom: editMenuTarget,
              steps: 1,
              afterMs: 360,
            );
            await mouse.removePointer();
            await tester.pump();

            // Hide cursor while typing inside the auto-focused inline SuperEditor composer
            stage.hideCursor();
            final inlineComposerFinder = find.byWidgetPredicate(
              (w) => w is SlackMessageComposer && w.mode == SlackComposerMode.inlineEdit,
            );
            expect(inlineComposerFinder, findsOneWidget);
            final inlineEditor = tester
                .widget<SuperEditor>(
                  find.descendant(of: inlineComposerFinder, matching: find.byType(SuperEditor)),
                )
                .editor;

            // Backspace `3pm.` (4 chars) using real hardware Backspace key events
            for (var i = 0; i < 4; i++) {
              await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
              await tester.pump(const Duration(milliseconds: 42));
              await stage.captureFrame(repeat: 2);
            }
            await stage.hold(180);

            // Type revised time with live *bold* mrkdwn and :white_check_mark: emoji right inside inline edit
            const replacement = "*4:30 PM* — all checks green :white_check_mark:";
            for (var i = 0; i < replacement.length; i++) {
              inlineEditor.execute([InsertPlainTextAtCaretRequest(replacement[i])]);
              await tester.pump(const Duration(milliseconds: 42));
              await stage.captureFrame(repeat: 1);
            }
            await stage.hold(420);

            // Step 3: Glide to green `Save Changes` button and click it
            final saveBtnFinder = find.text("Save Changes");
            expect(saveBtnFinder, findsOneWidget);
            final saveBtnTarget = tester.getCenter(saveBtnFinder);
            await stage.glideAndTapOffset(
              saveBtnTarget,
              startFrom: Offset(saveBtnTarget.dx - 90, saveBtnTarget.dy + 42),
              steps: 14,
              afterMs: 360,
            );

            // Exit synthetic cursor cleanly off-frame so the updated message + `(edited)` badge shine cleanly
            await stage.glideMouseTo(
              Offset(stageSize.width + 18, stageSize.height - 24),
              steps: 12,
            );
            stage.hideCursor();
            await stage.recordAnimation(700);

            // Step 4: Quick keyboard shortcut beat — press `↑` in empty main composer to re-open inline edit,
            // then press `Esc` to cancel without modifying the saved message.
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.hold(260);
            await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
            await stage.recordAnimation(640);
            expect(inlineComposerFinder, findsOneWidget);

            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
            await stage.recordAnimation(260);
            expect(inlineComposerFinder, findsNothing);

            // Hero hold showing final edited message with `(edited)` badge & live blinking caret in main composer
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.recordAnimation(1700);

            // Cleanly restore Frame 0 channel state & opaque caret for a pixel-exact seamless loop
            final msgs = List.of(ctrl.messagesForChannel(demoChannelId));
            for (final m in msgs) {
              if (m.id != initialJoinMsgId) {
                ctrl.deleteMessage(demoChannelId, m.id);
              }
            }
            ctrl.clearToast();
            await tester.pump(const Duration(milliseconds: 60));
            await tester.pump(const Duration(milliseconds: 60));
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // =========================================================================
      // CLIP 15 — Threads Side Panel & "Also send to #channel" Broadcast
      // =========================================================================
      if (shouldRecord("15")) {
        // 900×540 @ 2.0× -> scaled to 900×540 (1.67:1, canonical 900px width, even height).
        // Gives 520px to #team-design feed on the left + 380px to the Thread side panel on the right.
        const stageSize = Size(900, 540);
        late String demoChannelId;
        late String initialJoinMsgId;

        await _recordChannelDemo(
          tester: tester,
          outputPath: "${outDir.path}/15_threads_and_channel_broadcast.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          showThreadPanel: true,
          onSetupController: (controller) {
            controller
              ..dismissHuddleBanner()
              ..createChannel(
                "team-design",
                topic: "Design reviews",
              );
            demoChannelId = controller.activeChannelId;
            initialJoinMsgId = controller.messagesForChannel(demoChannelId).first.id;
          },
          script: (stage) async {
            final ctrl = stage.controller;

            // Frame 0: clean #team-design channel with focused composer & live opaque caret
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(520);

            // Step 1: Post a root channel message to start a thread on
            await stage.typeText(
              "Release 4.2 checklist: who owns final QA sign-off?",
              framesPerChar: 1,
            );
            await stage.hold(240);
            await stage.pressEnter(settleMs: 220);
            await stage.recordAnimation(540);

            // Step 2: Hover the sent message row and click `Reply in thread` (`💬`) in the hover bar
            final msgRowFinder = find.byType(SlackMessageRow).last;
            expect(msgRowFinder, findsOneWidget);
            final msgRect = tester.getRect(msgRowFinder);
            final hoverStart = Offset(stageSize.width - 70, stageSize.height - 140);
            final hoverTarget = Offset(msgRect.left + 220, msgRect.center.dy);

            final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
            await mouse.addPointer(location: hoverStart);
            await tester.pump();

            await stage.glideMouseTo(
              hoverTarget,
              startFrom: hoverStart,
              steps: 14,
              mouseGesture: mouse,
            );
            await stage.hold(280);

            final replyBtnFinder = find.byTooltip("Reply in thread");
            expect(replyBtnFinder, findsOneWidget);
            final replyBtnTarget = tester.getCenter(replyBtnFinder);
            await stage.glideMouseTo(
              replyBtnTarget,
              steps: 14,
              mouseGesture: mouse,
            );
            await stage.clickAtWithMouse(
              replyBtnTarget,
              mouseGesture: mouse,
              afterMs: 360,
            );
            await mouse.removePointer();
            await tester.pump();
            stage.hideCursor();

            // Verify Thread side panel opened with auto-focused `Reply...` composer
            final threadPanelFinder = find.byType(SlackThreadPanel);
            expect(threadPanelFinder, findsOneWidget);
            final threadComposerFinder = find.descendant(
              of: threadPanelFinder,
              matching: find.byType(SlackMessageComposer),
            );
            expect(threadComposerFinder, findsOneWidget);
            final threadEditor = tester
                .widget<SuperEditor>(
                  find.descendant(of: threadComposerFinder, matching: find.byType(SuperEditor)),
                )
                .editor;

            // Step 3: Post Reply 1 (thread-only reply with live *bold* & `code`)
            const reply1 = "I can verify *toolbar shortcuts* and inline `code` styles.";
            for (var i = 0; i < reply1.length; i++) {
              threadEditor.execute([InsertPlainTextAtCaretRequest(reply1[i])]);
              await tester.pump(const Duration(milliseconds: 42));
              await stage.captureFrame(repeat: 1);
            }
            await stage.hold(240);
            await stage.pressEnter(settleMs: 260);
            await stage.recordAnimation(640);

            // Step 4: Type Reply 2, check `Also send to #team-design`, and send -> broadcasts to main feed!
            const reply2 = "All QA checks green — ready to ship :rocket:";
            for (var i = 0; i < reply2.length; i++) {
              threadEditor.execute([InsertPlainTextAtCaretRequest(reply2[i])]);
              await tester.pump(const Duration(milliseconds: 42));
              await stage.captureFrame(repeat: 1);
            }
            await stage.hold(240);

            final broadcastLabelFinder = find.text("Also send to #team-design");
            expect(broadcastLabelFinder, findsOneWidget);
            final checkboxFinder = find.descendant(
              of: threadPanelFinder,
              matching: find.byType(Checkbox),
            );
            expect(checkboxFinder, findsOneWidget);
            final checkboxTarget = tester.getCenter(checkboxFinder);
            await stage.glideAndTapOffset(
              checkboxTarget,
              startFrom: Offset(checkboxTarget.dx + 80, checkboxTarget.dy - 65),
              steps: 14,
              afterMs: 360,
            );

            // Click the Send icon inside the thread composer (or glide off & press Enter)
            final threadSendFinder = find.descendant(
              of: threadComposerFinder,
              matching: find.byIcon(Icons.send_rounded),
            );
            expect(threadSendFinder, findsOneWidget);
            final threadSendTarget = tester.getCenter(threadSendFinder);
            await stage.glideAndTapOffset(
              threadSendTarget,
              steps: 14,
              afterMs: 300,
            );

            // Glide cursor cleanly off-frame
            await stage.glideMouseTo(
              Offset(stageSize.width + 18, stageSize.height - 24),
              steps: 12,
            );
            stage.hideCursor();

            // Hero hold showing BOTH panes:
            // Left: #team-design with `2 replies` thread summary bar + `Replied to a thread` broadcast
            // Right: Thread #team-design with root message, `2 replies`, and live `Reply...` composer
            await stage.recordAnimation(1800);

            // Cleanly restore Frame 0 channel state & opaque caret for a pixel-exact seamless loop
            ctrl.closeThread();
            final msgs = List.of(ctrl.messagesForChannel(demoChannelId));
            for (final m in msgs) {
              if (m.id != initialJoinMsgId) {
                ctrl.deleteMessage(demoChannelId, m.id);
              }
            }
            ctrl.clearToast();
            await tester.pump(const Duration(milliseconds: 60));
            await tester.pump(const Duration(milliseconds: 60));
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // =========================================================================
      // CLIP 16 — Format Messages with Markup (Markup Mode)
      // =========================================================================
      if (shouldRecord("16")) {
        // 700×500 @ 2.0× -> scaled to 900×644 (1.40:1, canonical 900px width, even height).
        // Fits the Preferences modal cleanly and showcases the toolbar/Aa disappearing,
        // raw mrkdwn staying literal in monospace while typing, and rich rendering on send.
        const stageSize = Size(700, 500);
        late String demoChannelId;
        late String initialJoinMsgId;

        await _recordChannelDemo(
          tester: tester,
          outputPath: "${outDir.path}/16_markup_mode.mp4",
          logicalSize: stageSize,
          pixelRatio: 2.0,
          outputWidth: 900,
          fps: fps,
          onSetupController: (controller) {
            controller
              ..dismissHuddleBanner()
              ..createChannel(
                "dev-ops",
                topic: "Deploys & raw mrkdwn workflow",
              );
            demoChannelId = controller.activeChannelId;
            initialJoinMsgId = controller.messagesForChannel(demoChannelId).first.id;
          },
          script: (stage) async {
            final ctrl = stage.controller;

            // Frame 0: default WYSIWYG mode — top formatting toolbar & `Aa` visible, live opaque caret
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(520);

            // Step 1: Open channel header `⋮` menu and click `Preferences (⌘,)`
            final moreChannelFinder = find.byTooltip("More channel actions");
            expect(moreChannelFinder, findsOneWidget);
            await stage.glideAndTap(
              moreChannelFinder,
              startFrom: Offset(stageSize.width - 110, stageSize.height - 120),
              steps: 14,
              afterMs: 320,
            );

            final prefsItemFinder = find.text("Preferences (⌘,)");
            expect(prefsItemFinder, findsOneWidget);
            await stage.glideAndTap(
              prefsItemFinder,
              steps: 12,
              afterMs: 420,
            );

            // Step 2: Inside Preferences dialog, check `Format messages with markup`
            final dialogFinder = find.byType(Dialog);
            expect(dialogFinder, findsOneWidget);
            final markupCheckboxFinder = find.descendant(
              of: dialogFinder,
              matching: find.byType(Checkbox),
            );
            expect(markupCheckboxFinder, findsOneWidget);
            await stage.glideAndTap(
              markupCheckboxFinder,
              steps: 16,
              afterMs: 520,
            );
            expect(ctrl.isMarkupMode, isTrue);

            // Close Preferences dialog -> composer immediately hides toolbar + `Aa` & shows `Markup mode`
            final closeDialogFinder = find.descendant(
              of: dialogFinder,
              matching: find.byIcon(Icons.close_rounded),
            );
            expect(closeDialogFinder, findsOneWidget);
            await stage.glideAndTap(
              closeDialogFinder,
              steps: 14,
              afterMs: 360,
            );

            // Glide cursor off-frame cleanly
            await stage.glideMouseTo(
              Offset(stageSize.width + 18, 42),
              steps: 12,
            );
            stage.hideCursor();

            // Step 3: Focus Markup Mode composer and type raw multi-line mrkdwn —
            // syntax stays 100% literal in monospace without live WYSIWYG conversion!
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.hold(280);

            await stage.typeText(
              "*Release 4.2* is _live_ — ~legacy~ `super_editor` mode",
              framesPerChar: 1,
            );
            await stage.pressShiftEnter(settleMs: 120);
            await stage.typeText(
              "> Raw markup stays *literal* while typing",
              framesPerChar: 1,
            );
            await stage.pressShiftEnter(settleMs: 120);
            await stage.typeText(
              "- Converts cleanly to rich text on *Enter*",
              framesPerChar: 1,
            );

            // Hold clearly on the raw literal mrkdwn inside the composer BEFORE sending!
            await stage.hold(820);

            // Step 4: Press Enter -> parses raw mrkdwn into rich bold, italic, strike, code, blockquote, & list!
            await stage.pressEnter(settleMs: 240);
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);

            // Hero hold showing rendered rich message in feed + toolbar-free Markup Mode composer with live caret
            await stage.recordAnimation(1800);

            // Cleanly restore Frame 0 state (WYSIWYG mode ON, clean channel, opaque caret) for seamless loop
            ctrl.setMarkupMode(enabled: false);
            final msgs = List.of(ctrl.messagesForChannel(demoChannelId));
            for (final m in msgs) {
              if (m.id != initialJoinMsgId) {
                ctrl.deleteMessage(demoChannelId, m.id);
              }
            }
            ctrl.clearToast();
            await tester.pump(const Duration(milliseconds: 60));
            await tester.pump(const Duration(milliseconds: 60));
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.captureFrame(repeat: 2);
          },
        );
      }
    },
  );
}

// =============================================================================
// Stage Builders
// =============================================================================

Future<void> _recordChannelDemo({
  required WidgetTester tester,
  required String outputPath,
  required Size logicalSize,
  required double pixelRatio,
  required int fps,
  required Future<void> Function(_SlackDemoStageDriver stage) script,
  String initialChannelId = "ch_project_a1",
  void Function(SlackWorkspaceController controller)? onSetupController,
  SlackLinkUnfurlFetcher? linkUnfurlFetcher,
  bool showThreadPanel = false,
  Rect? cropRect,
  int? outputWidth,
  SlackColorMode colorMode = SlackColorMode.light,
}) async {
  tester.view.physicalSize = Size(
    logicalSize.width * pixelRatio,
    logicalSize.height * pixelRatio,
  );
  tester.view.devicePixelRatio = pixelRatio;
  await tester.binding.setSurfaceSize(logicalSize);

  final controller = SlackWorkspaceController(
    initialColorMode: colorMode,
    linkUnfurlFetcher: linkUnfurlFetcher,
  )..selectChannel(initialChannelId, recordHistory: false);
  onSetupController?.call(controller);

  final boundaryKey = GlobalKey();
  final cursorNotifier = ValueNotifier<_DemoCursorState>(const _DemoCursorState.hidden());
  late SlackComposerHandle handle;

  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final palette = controller.palette;
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              useMaterial3: true,
              fontFamily: SlackTypography.primaryFontFamily,
              fontFamilyFallback: SlackTypography.fontFamilyFallback,
              brightness: palette.isDark ? Brightness.dark : Brightness.light,
              scaffoldBackgroundColor: palette.mainCanvasBg,
            ),
            builder: (context, child) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  child ?? const SizedBox.shrink(),
                  IgnorePointer(
                    child: ValueListenableBuilder<_DemoCursorState>(
                      valueListenable: cursorNotifier,
                      builder: (context, state, _) {
                        if (!state.visible) {
                          return const SizedBox.shrink();
                        }
                        return CustomPaint(
                          painter: _MacCursorPainter(state: state),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
            home: SlackTheme(
              palette: palette,
              child: Scaffold(
                backgroundColor: palette.mainCanvasBg,
                body: Stack(
                  fit: StackFit.expand,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: SlackChannelView(
                            controller: controller,
                            onOpenQuickSwitcher: () {},
                            onOpenShortcutsModal: () {},
                            onMainComposerReady: (h) => handle = h,
                          ),
                        ),
                        if (showThreadPanel && controller.isThreadPanelOpen)
                          SlackThreadPanel(controller: controller),
                      ],
                    ),
                    if (controller.toastMessage != null)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 18,
                        child: IgnorePointer(
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1D1C1D),
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x33000000),
                                    blurRadius: 10,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Text(
                                controller.toastMessage!,
                                style: const TextStyle(
                                  fontFamily: SlackTypography.primaryFontFamily,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 60));
  await tester.pump(const Duration(milliseconds: 60));

  final rawWidth = (logicalSize.width * pixelRatio).round();
  final rawHeight = (logicalSize.height * pixelRatio).round();
  String? videoFilter;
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
  if (filters.isNotEmpty) {
    videoFilter = filters.join(",");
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

  final driver = _SlackDemoStageDriver(
    tester: tester,
    boundaryKey: boundaryKey,
    pixelRatio: pixelRatio,
    fps: fps,
    recorder: recorder!,
    cursorNotifier: cursorNotifier,
    handle: handle,
    controller: controller,
  );

  try {
    await script(driver);
  } finally {
    await tester.runAsync(recorder.finish);
    cursorNotifier.dispose();
    controller.dispose();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  }
}

Future<void> _recordComposerDemo({
  required WidgetTester tester,
  required String outputPath,
  required Size logicalSize,
  required double pixelRatio,
  required int fps,
  required String placeholderText,
  required Future<void> Function(_SlackDemoStageDriver stage) script,
  Rect? cropRect,
  int? outputWidth,
  bool initialShowToolbar = true,
  SlackColorMode colorMode = SlackColorMode.light,
}) async {
  tester.view.physicalSize = Size(
    logicalSize.width * pixelRatio,
    logicalSize.height * pixelRatio,
  );
  tester.view.devicePixelRatio = pixelRatio;
  await tester.binding.setSurfaceSize(logicalSize);

  final controller = SlackWorkspaceController(initialColorMode: colorMode);
  final boundaryKey = GlobalKey();
  final cursorNotifier = ValueNotifier<_DemoCursorState>(const _DemoCursorState.hidden());
  late SlackComposerHandle handle;

  final palette = controller.palette;

  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: SlackTypography.primaryFontFamily,
          fontFamilyFallback: SlackTypography.fontFamilyFallback,
          brightness: palette.isDark ? Brightness.dark : Brightness.light,
          scaffoldBackgroundColor: palette.mainCanvasBg,
        ),
        builder: (context, child) {
          return Stack(
            fit: StackFit.expand,
            children: [
              child ?? const SizedBox.shrink(),
              IgnorePointer(
                child: ValueListenableBuilder<_DemoCursorState>(
                  valueListenable: cursorNotifier,
                  builder: (context, state, _) {
                    if (!state.visible) {
                      return const SizedBox.shrink();
                    }
                    return CustomPaint(
                      painter: _MacCursorPainter(state: state),
                    );
                  },
                ),
              ),
            ],
          );
        },
        home: SlackTheme(
          palette: palette,
          child: Scaffold(
            backgroundColor: palette.mainCanvasBg,
            body: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: SlackMessageComposer(
                  controller: controller,
                  channelId: "demo_channel",
                  placeholderText: placeholderText,
                  initialShowToolbar: initialShowToolbar,
                  onHandleReady: (h) => handle = h,
                  onSubmit: (doc, attachments) {},
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 60));
  await tester.pump(const Duration(milliseconds: 60));

  final rawWidth = (logicalSize.width * pixelRatio).round();
  final rawHeight = (logicalSize.height * pixelRatio).round();
  String? videoFilter;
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
  if (filters.isNotEmpty) {
    videoFilter = filters.join(",");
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

  final driver = _SlackDemoStageDriver(
    tester: tester,
    boundaryKey: boundaryKey,
    pixelRatio: pixelRatio,
    fps: fps,
    recorder: recorder!,
    cursorNotifier: cursorNotifier,
    handle: handle,
    controller: controller,
  );

  try {
    await script(driver);
  } finally {
    await tester.runAsync(recorder.finish);
    cursorNotifier.dispose();
    controller.dispose();
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  }
}

// =============================================================================
// Stage Driver
// =============================================================================

class _SlackDemoStageDriver {
  _SlackDemoStageDriver({
    required this.tester,
    required this.boundaryKey,
    required this.pixelRatio,
    required this.fps,
    required this.recorder,
    required this.cursorNotifier,
    required this.handle,
    required this.controller,
  }) : _frameDuration = Duration(microseconds: (1000000 / fps).round());

  final WidgetTester tester;
  final GlobalKey boundaryKey;
  final double pixelRatio;
  final int fps;
  final _FfmpegRawRecorder recorder;
  final ValueNotifier<_DemoCursorState> cursorNotifier;
  final SlackComposerHandle handle;
  final SlackWorkspaceController controller;
  final Duration _frameDuration;

  MutableDocument get document => handle.document;
  MutableDocumentComposer get composer => handle.composer;
  Editor get editor => handle.editor;
  FocusNode get focusNode => handle.focusNode;

  DocumentLayout get documentLayout => handle.documentLayoutKey.currentState! as DocumentLayout;

  Future<void> captureFrame({int repeat = 1}) async {
    for (var i = 0; i < 3; i++) {
      final ro = boundaryKey.currentContext?.findRenderObject();
      if (ro is RenderRepaintBoundary && !ro.debugNeedsPaint) {
        break;
      }
      await tester.pump();
    }

    final bytes = await tester.runAsync(() async {
      final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return data!.buffer.asUint8List();
    });

    await tester.runAsync(() => recorder.writeFrame(bytes!, repeat: repeat));
  }

  Future<void> hold(int ms) async {
    final frames = math.max(1, (ms * fps / 1000).round());
    await captureFrame(repeat: frames);
  }

  Future<void> recordAnimation(int ms) async {
    final frames = math.max(1, (ms * fps / 1000).round());
    for (var i = 0; i < frames; i++) {
      await tester.pump(_frameDuration);
      await captureFrame();
    }
  }

  Future<void> focusAndPlaceCaret(String nodeId, int offset) async {
    focusNode.requestFocus();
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
    await tester.pump(const Duration(milliseconds: 40));
  }

  Future<void> ensureCaretVisibleAndOpaque() async {
    final caretFinder = find.byKey(DocumentKeys.caret);
    expect(caretFinder, findsOneWidget);
    final widget = tester.widget(caretFinder);
    final alpha = switch (widget) {
      ColoredBox(:final color) => color.a,
      Container(decoration: BoxDecoration(:final color?)) => color.a,
      _ => 1.0,
    };
    if (alpha < 0.5) {
      await tester.pump(const Duration(milliseconds: 520));
    }
  }

  Future<void> typeText(
    String text, {
    int framesPerChar = 2,
    int pauseBeforeLastCharMs = 0,
    bool animateEveryFrame = false,
  }) async {
    hideCursor();
    for (var i = 0; i < text.length; i++) {
      if (pauseBeforeLastCharMs > 0 && i == text.length - 1) {
        await hold(pauseBeforeLastCharMs);
      }
      final ch = text[i];
      editor.execute([InsertPlainTextAtCaretRequest(ch)]);
      await tester.pump(_frameDuration);
      if (animateEveryFrame) {
        await captureFrame();
        for (var f = 1; f < framesPerChar; f++) {
          await tester.pump(_frameDuration);
          await captureFrame();
        }
      } else {
        await captureFrame(repeat: framesPerChar);
      }
    }
  }

  Future<void> pressShiftEnter({int settleMs = 140}) async {
    hideCursor();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await recordAnimation(settleMs);
  }

  Future<void> pressEnter({int settleMs = 140}) async {
    hideCursor();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await recordAnimation(settleMs);
  }

  Future<void> pressTab({int settleMs = 180}) async {
    hideCursor();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await recordAnimation(settleMs);
  }

  Future<void> pressShiftTab({int settleMs = 180}) async {
    hideCursor();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await recordAnimation(settleMs);
  }

  Future<void> pressBackspace({int settleMs = 140}) async {
    hideCursor();
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await recordAnimation(settleMs);
  }

  Future<void> pressCmdV({int settleMs = 360}) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pump(_frameDuration);
    await recordAnimation(settleMs);
  }

  Future<void> pressArrowDown({int settleMs = 200}) async {
    hideCursor();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await recordAnimation(settleMs);
  }

  void hideCursor() {
    cursorNotifier.value = const _DemoCursorState.hidden();
  }

  Future<void> glideMouseTo(
    Offset target, {
    Offset? startFrom,
    int steps = 16,
    String? badge,
    TestGesture? mouseGesture,
  }) async {
    final origin = startFrom ??
        (cursorNotifier.value.visible ? cursorNotifier.value.position : target + const Offset(48, 36));
    for (var i = 1; i <= steps; i++) {
      final t = Curves.easeInOutCubic.transform(i / steps);
      final pos = Offset.lerp(origin, target, t)!;
      if (mouseGesture != null) {
        await mouseGesture.moveTo(pos);
      }
      cursorNotifier.value = _DemoCursorState(
        visible: true,
        position: pos,
        badge: badge,
      );
      await tester.pump(_frameDuration);
      await captureFrame();
    }
  }

  Future<void> clickAtWithMouse(
    Offset target, {
    required TestGesture mouseGesture,
    int afterMs = 200,
    String? badge,
  }) async {
    for (final pulse in const [0.28, 0.68, 1.0]) {
      cursorNotifier.value = _DemoCursorState(
        visible: true,
        position: target,
        clickPulse: pulse,
        badge: badge,
      );
      if (pulse == 0.28) {
        await mouseGesture.down(target);
        await mouseGesture.up();
      }
      await tester.pump(_frameDuration);
      await captureFrame();
    }
    cursorNotifier.value = _DemoCursorState(
      visible: true,
      position: target,
      badge: badge,
    );
    await recordAnimation(afterMs);
  }

  Future<void> glideAndTap(
    Finder finder, {
    Offset? startFrom,
    int steps = 16,
    int afterMs = 200,
    String? badge,
  }) async {
    final target = tester.getCenter(finder);
    await glideAndTapOffset(
      target,
      startFrom: startFrom,
      steps: steps,
      afterMs: afterMs,
      badge: badge,
    );
  }

  Future<void> glideAndTapOffset(
    Offset target, {
    Offset? startFrom,
    int steps = 16,
    int afterMs = 200,
    String? badge,
  }) async {
    await glideMouseTo(target, startFrom: startFrom, steps: steps, badge: badge);
    for (final pulse in const [0.28, 0.68, 1.0]) {
      cursorNotifier.value = _DemoCursorState(
        visible: true,
        position: target,
        clickPulse: pulse,
        badge: badge,
      );
      if (pulse == 0.28) {
        await tester.tapAt(target);
      }
      await tester.pump(_frameDuration);
      await captureFrame();
    }
    cursorNotifier.value = _DemoCursorState(
      visible: true,
      position: target,
      badge: badge,
    );
    await recordAnimation(afterMs);
  }

  Offset globalPointForTextOffset(String nodeId, int offset) {
    final docPos = DocumentPosition(
      nodeId: nodeId,
      nodePosition: TextNodePosition(offset: offset),
    );
    final localRect = documentLayout.getRectForPosition(docPos);
    expect(localRect, isNotNull, reason: "Expected layout rect for $nodeId@$offset");
    return documentLayout.getGlobalOffsetFromDocumentOffset(localRect!.centerLeft);
  }

  Future<void> glideAndTapTextOffset(
    String nodeId,
    int offset, {
    Offset? startFrom,
    int steps = 16,
    int afterMs = 180,
  }) async {
    final target = globalPointForTextOffset(nodeId, offset);
    await glideAndTapOffset(
      target,
      startFrom: startFrom,
      steps: steps,
      afterMs: afterMs,
    );
    // Guarantee focus & exact caret placement in case font metrics land 1 char adjacent
    await focusAndPlaceCaret(nodeId, offset);
    await captureFrame();
  }

  /// Drags a real Flutter mouse pointer across `[startOffset, endOffset]` in `nodeId`,
  /// keeping the synthetic cursor locked 1:1 to the real pointer location on every frame.
  Future<void> glideAndDragSelectTextRange(
    String nodeId,
    int startOffset,
    int endOffset, {
    Offset? startFrom,
    int moveSteps = 16,
    int dragSteps = 16,
  }) async {
    final startPoint = globalPointForTextOffset(nodeId, startOffset);
    final endPoint = globalPointForTextOffset(nodeId, endOffset);

    await glideMouseTo(startPoint, startFrom: startFrom, steps: moveSteps);

    final gesture = await tester.startGesture(startPoint, kind: PointerDeviceKind.mouse);
    cursorNotifier.value = _DemoCursorState(
      visible: true,
      position: startPoint,
      clickPulse: 0.35,
    );
    await tester.pump(_frameDuration);
    await captureFrame();

    // Break mouse pan slop vertically (zero horizontal drift) so `onPanStart`
    // anchors precisely on `startOffset` even before narrow glyphs like `l` or `i`.
    await gesture.moveTo(startPoint + const Offset(0, 2.5));
    await tester.pump(_frameDuration);

    for (var i = 1; i <= dragSteps; i++) {
      final t = Curves.easeInOutCubic.transform(i / dragSteps);
      final pos = Offset.lerp(startPoint, endPoint, t)!;
      await gesture.moveTo(pos);
      cursorNotifier.value = _DemoCursorState(
        visible: true,
        position: pos,
      );
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    await gesture.up();
    await gesture.removePointer();
    await tester.pump(_frameDuration);
    await captureFrame();
  }

  Future<void> typeIntoTextField(
    Finder fieldFinder,
    String text, {
    int framesPerChar = 2,
  }) async {
    hideCursor();
    for (var i = 1; i <= text.length; i++) {
      await tester.enterText(fieldFinder, text.substring(0, i));
      await tester.pump(_frameDuration);
      await captureFrame(repeat: framesPerChar);
    }
  }

  Future<void> selectAllAndDeleteForLoop({bool clearStagedChips = false}) async {
    hideCursor();
    final firstNode = document.first;
    final lastNode = document.last;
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
      await tester.pump(_frameDuration);
      await hold(500);

      editor.execute([DeleteContentRequest(documentRange: allRange)]);
      await tester.pump(const Duration(milliseconds: 40));
    }

    if (clearStagedChips) {
      while (find.byIcon(Icons.close_rounded).evaluate().isNotEmpty) {
        await tester.tap(find.byIcon(Icons.close_rounded).first);
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    // Ensure clean plain empty ParagraphNode & clear preferences so Frame N matches Frame 0
    final firstAfterDelete = document.first;
    final hasNonParagraphBlock = firstAfterDelete is ParagraphNode &&
        firstAfterDelete.getMetadataValue(NodeMetadata.blockType) != null &&
        firstAfterDelete.getMetadataValue(NodeMetadata.blockType) != paragraphAttribution;
    if (document.nodeCount > 1 || firstAfterDelete is! ParagraphNode || hasNonParagraphBlock) {
      final reqs = <EditRequest>[
        for (var i = document.nodeCount - 1; i >= 0; i--)
          DeleteNodeRequest(nodeId: document.getNodeAt(i)!.id),
        InsertNodeAtIndexRequest(
          nodeIndex: 0,
          newNode: ParagraphNode(id: Editor.createNodeId(), text: AttributedText()),
        ),
      ];
      editor.execute(reqs);
      await tester.pump(const Duration(milliseconds: 40));
    }
    composer.preferences.clearStyles();
    await focusAndPlaceCaret(document.first.id, 0);
    await ensureCaretVisibleAndOpaque();
    await hold(460);
  }
}

// =============================================================================
// Synthetic macOS Cursor Overlay
// =============================================================================

@immutable
class _DemoCursorState {
  const _DemoCursorState({
    required this.visible,
    required this.position,
    this.clickPulse = 0,
    this.badge,
  });

  const _DemoCursorState.hidden()
      : visible = false,
        position = Offset.zero,
        clickPulse = 0,
        badge = null;

  final bool visible;
  final Offset position;
  final double clickPulse;
  final String? badge;
}

class _MacCursorPainter extends CustomPainter {
  const _MacCursorPainter({required this.state});

  final _DemoCursorState state;

  @override
  void paint(Canvas canvas, Size size) {
    final pos = state.position;

    if (state.clickPulse > 0) {
      final radius = 8 + state.clickPulse * 14;
      final alpha = (1.0 - state.clickPulse) * 0.55;
      final ringColor = state.badge != null ? const Color(0xFFD97706) : const Color(0xFF1264A3);
      canvas.drawCircle(
        pos,
        radius,
        Paint()
          ..color = ringColor.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    // Standard macOS arrow pointer
    final path = Path()
      ..moveTo(pos.dx, pos.dy)
      ..lineTo(pos.dx, pos.dy + 17.5)
      ..lineTo(pos.dx + 4.2, pos.dy + 13.6)
      ..lineTo(pos.dx + 7.2, pos.dy + 20.0)
      ..lineTo(pos.dx + 9.6, pos.dy + 18.8)
      ..lineTo(pos.dx + 6.6, pos.dy + 12.6)
      ..lineTo(pos.dx + 12.0, pos.dy + 12.6)
      ..close();

    canvas
      ..drawShadow(path, Colors.black.withValues(alpha: 0.4), 2.5, false)
      ..drawPath(path, Paint()..color = const Color(0xFF1A1A1A))
      ..drawPath(
        path,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.35
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_MacCursorPainter oldDelegate) => oldDelegate.state != state;
}

// =============================================================================
// FFmpeg Raw RGBA Video Pipe
// =============================================================================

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
    process.stderr.transform(utf8.decoder).listen(stderrBuf.write);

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
    await _process.stdin.close();
    final exitCode = await _process.exitCode;
    if (exitCode != 0) {
      throw StateError("ffmpeg exited with code $exitCode:\n$_stderrBuffer");
    }
  }
}

// =============================================================================
// Real Fonts, Icons & Color Emojis Loader
// =============================================================================

Future<void> _loadRealTestFonts() async {
  Future<void> loadFamily(String family, List<String> paths) async {
    final existing = [
      for (final p in paths)
        if (File(p).existsSync()) p,
    ];
    if (existing.isEmpty) {
      return;
    }
    final loader = FontLoader(family);
    for (final path in existing) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.syncValue(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await loadFamily(SlackTypography.primaryFontFamily, [
    "assets/fonts/Lato/Lato-Regular.ttf",
    "assets/fonts/Lato/Lato-Italic.ttf",
    "assets/fonts/Lato/Lato-Bold.ttf",
    "assets/fonts/Lato/Lato-BoldItalic.ttf",
    "assets/fonts/Lato/Lato-Black.ttf",
  ]);
  await loadFamily(SlackTypography.monospaceFontFamily, [
    "assets/fonts/Fira_Mono/FiraMono-Regular.ttf",
    "assets/fonts/Fira_Mono/FiraMono-Bold.ttf",
  ]);

  final materialFont = _findMaterialIconsFont();
  if (materialFont != null) {
    await loadFamily("MaterialIcons", [materialFont.path]);
  }

  // Full-color Apple emojis, macOS command symbols (`⌘`, `⇧`, `⌥`), & Katakana (`ツ` in `/shrug`)
  await loadFamily("Apple Color Emoji", ["/System/Library/Fonts/Apple Color Emoji.ttc"]);
  await loadFamily("Apple Symbols", ["/System/Library/Fonts/Apple Symbols.ttf"]);
  await loadFamily("Hiragino Sans GB", ["/System/Library/Fonts/Hiragino Sans GB.ttc"]);
  await loadFamily("Helvetica Neue", ["/System/Library/Fonts/Apple Symbols.ttf"]);
  await loadFamily("sans-serif", ["/System/Library/Fonts/Apple Symbols.ttf"]);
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
