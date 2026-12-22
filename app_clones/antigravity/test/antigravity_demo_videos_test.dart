import "dart:async";
import "dart:io";
import "dart:ui" as ui;

import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/features/side_panel/antigravity_artifact_viewer.dart";
import "package:antigravity/features/side_panel/antigravity_review_pane.dart";
import "package:antigravity/features/side_panel/antigravity_side_panel.dart";
import "package:antigravity/features/workspace/antigravity_conversation_stream.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:flutter/foundation.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Generates focused, marketing-grade, seamlessly looping Google Antigravity feature demo MP4 clips
/// under `app_clones/antigravity/doc/demos/` via deterministic headless widget testing piped to `ffmpeg`.
///
/// Run all clips:
///   flutter test test/antigravity_demo_videos_test.dart --dart-define=ANTIGRAVITY_RECORD_DEMOS=true
///
/// Record a single clip by prefix (e.g. `01`):
///   flutter test test/antigravity_demo_videos_test.dart \
///     --dart-define=ANTIGRAVITY_RECORD_DEMOS=true \
///     --dart-define=ANTIGRAVITY_DEMO_FILTER=01
void main() {
  const recordDemos = bool.fromEnvironment("ANTIGRAVITY_RECORD_DEMOS");
  const outDirPath = String.fromEnvironment("ANTIGRAVITY_DEMOS_DIR", defaultValue: "doc/demos");
  const demoFilter = String.fromEnvironment("ANTIGRAVITY_DEMO_FILTER");
  const fps = 24;

  bool shouldRecord(String clipPrefix) => demoFilter.isEmpty || clipPrefix.startsWith(demoFilter);

  testWidgets(
    "records focused Google Antigravity marketing feature demo MP4 videos",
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
      // Clip 01: `@` Fuzzy Context Mentions (`S06`, `S07`)
      // -----------------------------------------------------------------------
      if (shouldRecord("01")) {
        // 600×400 @ 1.5× -> native 900×600 (1.50:1, canonical 900px width, even height).
        // Mounted in the real AntigravityConversationStream so authentic conversation context
        // fills the upper canvas and the `@` mention popover floats cleanly over it (`S06`).
        const stageSize = Size(600, 400);

        final clip01Controller = AntigravityWorkspaceController()..createNewConversation();
        addTearDown(clip01Controller.dispose);

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/01_at_mention_autocomplete.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          controller: clip01Controller,
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: focused empty SuperEditor composer with crisp white desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Act 1: Type prompt and trigger bare `@` popover (`Rules` / `Conversation`), then fuzzy-filter `@ru`
            await stage.typeText("Add input validation ", framesPerChar: 2);
            await stage.typeText("@", framesPerChar: 2);
            await stage.hold(520);
            await stage.typeText("ru", framesPerChar: 3);
            await stage.hold(620);

            // Step through grouped Browse / Plugins / Files matches via ArrowDown -> Enter on `rules.json`:
            // 0=Rules (Browse), 1=Firebase (Plugins), 2=rules (Files), 3=rules.json (Files)
            for (var step = 0; step < 3; step++) {
              await stage.sendKey(LogicalKeyboardKey.arrowDown, holdAfterMs: 200);
            }
            await stage.hold(340);
            await stage.sendKey(LogicalKeyboardKey.enter, holdAfterMs: 420);

            // Act 2: Type second `@book` mention and select `bookmarks.js` with the synthetic macOS mouse
            await stage.typeText("for invalid URLs ", framesPerChar: 2);
            await stage.typeText("@book", framesPerChar: 2);
            await stage.hold(520);

            await stage.glideAndTap(
              find.byKey(const Key("antigravity_mention_item_0")),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 64),
              steps: 18,
              afterMs: 260,
            );
            await stage.glideMouseOffFrame(steps: 14);
            await stage.hideCursor();

            await stage.typeText("and 404 responses.", framesPerChar: 2);
            await stage.recordAnimation(920);

            // Act 3: Select-all + delete removes text and both inline mention tokens in one unified edit
            await stage.selectAllComposerText();
            await stage.hold(420);
            await stage.deleteComposerSelection();
            await stage.hold(240);

            // Normalize back to Frame 0 exact state (empty paragraph + opaque desktop caret)
            await stage.resetEmptyComposerForLoop();
            await stage.hold(460);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 02: `/` Slash Command Chaining & Multi-Line Prompt (`S19`, `S20`, `S21`)
      // -----------------------------------------------------------------------
      if (shouldRecord("02")) {
        const stageSize = Size(600, 400);
        final clip02Controller = AntigravityWorkspaceController()..createNewConversation();
        addTearDown(clip02Controller.dispose);

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/02_slash_commands.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          controller: clip02Controller,
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: focused empty SuperEditor composer with crisp white desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Act 1: Trigger flat `/` slash-command popover (`S19`), step down to `plan` -> Enter (`S21`)
            // 0=btw, 1=goal, 2=compact, 3=schedule, 4=browser, 5=plan
            await stage.typeText("/", framesPerChar: 2);
            await stage.hold(600);
            for (var step = 0; step < 5; step++) {
              await stage.sendKey(LogicalKeyboardKey.arrowDown, holdAfterMs: 160);
            }
            await stage.hold(280);
            await stage.sendKey(LogicalKeyboardKey.enter, holdAfterMs: 440);

            // Act 2: Chain `grill-me` inline by typing `/gr` (`S20`) and clicking with the synthetic macOS cursor
            await stage.typeText("/gr", framesPerChar: 3);
            await stage.hold(520);
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_slash_item_0")),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 64),
              steps: 18,
              afterMs: 260,
            );
            await stage.glideMouseOffFrame(steps: 14);
            await stage.hideCursor();

            // Act 3: Compose a 2-line prompt using Shift+Enter
            await stage.typeText("Design rate limiting for the bookmarks API.", framesPerChar: 1);
            await stage.sendShiftEnter(holdAfterMs: 240);
            await stage.typeText("Cover per-key quotas and 429 retry headers.", framesPerChar: 1);
            await stage.recordAnimation(920);

            // Act 4: Select-all + delete removes text and both inline command tokens cleanly
            await stage.selectAllComposerText();
            await stage.hold(420);
            await stage.deleteComposerSelection();
            await stage.hold(240);

            // Normalize back to Frame 0 exact state
            await stage.resetEmptyComposerForLoop();
            await stage.hold(460);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 03: Prompt Submission & Expandable Agent Work Steps (`S03`, `S12`)
      // -----------------------------------------------------------------------
      if (shouldRecord("03")) {
        // 720×480 @ 1.25× -> native 900×600 (1.50:1, canonical 900px width, even height).
        // Matches Antigravity's real center conversation column width so the expanded 3-step work
        // timeline, full Markdown reply, and action row all fit cleanly above the floating composer.
        const stageSize = Size(720, 480);
        final clip03Controller = AntigravityWorkspaceController()..createNewConversation();
        addTearDown(clip03Controller.dispose);

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/03_prompt_submission_and_work_steps.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.25,
          fps: fps,
          controller: clip03Controller,
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: focused empty SuperEditor composer with crisp white desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Act 1: Type prompt and submit via the blue circular Send button
            await stage.typeText("Return 404 when a bookmark ID is not found.", framesPerChar: 1);
            await stage.hold(360);

            await stage.glideAndTap(
              find.byKey(const Key("antigravity_composer_send_button")),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 40),
              steps: 18,
              afterMs: 240,
            );
            await stage.glideMouseOffFrame(steps: 14);
            await stage.hideCursor();
            await stage.hold(700);

            // Act 2: Click `Worked for 11s ›` to smoothly expand the 3-step agent execution timeline
            final agentTurn = clip03Controller.activeConversation.turns.last;
            final workToggleFinder = find.byKey(Key("antigravity_work_steps_toggle_${agentTurn.id}"));
            expect(workToggleFinder, findsOneWidget);

            await stage.glideAndTap(
              workToggleFinder,
              startFrom: Offset(stageSize.width + 14, stageSize.height * 0.42),
              steps: 18,
              afterMs: 80,
            );
            await stage.recordAnimation(240);
            await stage.glideMouseOffFrame(steps: 14);
            await stage.hideCursor();

            // Hero hold showing user bubble + expanded 3-step agent trace + Markdown reply
            await stage.recordAnimation(1500);

            // Act 3: Collapse `Worked for 11s ⌄` smoothly back to compact summary
            await stage.glideAndTap(
              workToggleFinder,
              startFrom: Offset(stageSize.width + 14, stageSize.height * 0.34),
              steps: 16,
              afterMs: 80,
            );
            await stage.recordAnimation(240);
            await stage.glideMouseOffFrame(steps: 14);
            await stage.hideCursor();
            await stage.hold(520);

            // Seamless loop return back to Frame 0's empty bookmarks-api conversation + opaque caret
            clip03Controller.createNewConversation();
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 40));
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 04: Model & Reasoning Effort Selector (`S09`)
      // -----------------------------------------------------------------------
      if (shouldRecord("04")) {
        // 720×480 @ 1.25× -> native 900×600 (1.50:1, canonical 900px width, even height).
        // Gives the full 4-model + 3-effort popover clean vertical clearance above the composer (`S09`).
        const stageSize = Size(720, 480);
        final clip04Controller = AntigravityWorkspaceController()..createNewConversation();
        addTearDown(clip04Controller.dispose);

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/04_model_and_effort_selector.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.25,
          fps: fps,
          controller: clip04Controller,
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: focused empty composer with `Gemini 4 Neon Medium ^` and crisp desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Act 1: Open model picker and switch `Gemini 4 Neon` -> `Gemini 4 Carbon`
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_composer_model_picker")),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 46),
              steps: 18,
              afterMs: 560,
            );
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_model_item_gemini4Carbon")),
              steps: 14,
              afterMs: 420,
            );

            // Act 2: Re-open picker (now showing checkmark on Carbon) and switch effort `Medium` -> `High`
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_composer_model_picker")),
              steps: 14,
              afterMs: 440,
            );
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_effort_high")),
              steps: 12,
              afterMs: 320,
            );

            // Glide cursor off-frame to showcase `Gemini 4 Carbon High ^` cleanly
            await stage.glideMouseOffFrame(steps: 14);
            await stage.hideCursor();
            await stage.hold(720);

            // Act 3: Switch cleanly back to `Gemini 4 Neon` + `Medium` via the real picker for a seamless loop
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_composer_model_picker")),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 46),
              steps: 16,
              afterMs: 320,
            );
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_model_item_gemini4Neon")),
              steps: 12,
              afterMs: 280,
            );
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_composer_model_picker")),
              steps: 12,
              afterMs: 280,
            );
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_effort_medium")),
              steps: 12,
              afterMs: 240,
            );
            await stage.glideMouseOffFrame(steps: 14);
            await stage.hideCursor();

            // Normalize caret back to Frame 0 exact state
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 05: Agent Permissions Picker (`S08`)
      // -----------------------------------------------------------------------
      if (shouldRecord("05")) {
        // 600×400 @ 1.5× -> native 900×600 (1.50:1, canonical 900px width, even height).
        // Right-aligned permissions popover floats cleanly above the `🔒 Default ^` trigger (`S08`).
        const stageSize = Size(600, 400);
        final clip05Controller = AntigravityWorkspaceController()..createNewConversation();
        addTearDown(clip05Controller.dispose);

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/05_permissions_picker.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          controller: clip05Controller,
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: focused empty composer with `🔒 Default ^` and crisp desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Act 1: Open right-aligned permissions popover (`S08`) and switch `Default` -> `Auto`
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_composer_permissions_picker")),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 46),
              steps: 18,
              afterMs: 620,
            );
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_permission_item_auto")),
              steps: 14,
              afterMs: 460,
            );

            // Act 2: Re-open picker (checkmark on `Auto`) and switch `Auto` -> `Turbo`
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_composer_permissions_picker")),
              steps: 14,
              afterMs: 440,
            );
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_permission_item_turbo")),
              steps: 12,
              afterMs: 320,
            );

            // Glide cursor off-frame to showcase `Turbo ^` cleanly
            await stage.glideMouseOffFrame(steps: 14);
            await stage.hideCursor();
            await stage.hold(760);

            // Act 3: Switch back to `Default` via the real picker for a seamless loop
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_composer_permissions_picker")),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 46),
              steps: 16,
              afterMs: 360,
            );
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_permission_item_defaultMode")),
              steps: 12,
              afterMs: 260,
            );
            await stage.glideMouseOffFrame(steps: 14);
            await stage.hideCursor();

            // Normalize caret back to Frame 0 exact state
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 06: Quote Selection to Composer (`S07`)
      // -----------------------------------------------------------------------
      if (shouldRecord("06")) {
        // 750×500 @ 1.2× -> native 900×600 (1.50:1, canonical 900px width, even height).
        // Uses `conv_bookmarks_401` (`S07` status codes reply) with clear separation above the docked quote chip.
        const stageSize = Size(750, 500);
        final clip06Controller = AntigravityWorkspaceController()
          ..selectConversation("conv_bookmarks_401");
        addTearDown(clip06Controller.dispose);

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/06_quote_selection_to_composer.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.2,
          fps: fps,
          controller: clip06Controller,
          script: (stage) async {
            final doc = stage.document;

            // Frame 0: clean `S07` conversation stream + focused composer with opaque desktop caret
            await stage.focusAndPlaceCaret(doc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(540);

            // Act 1: Drag-select the `400` bullet (`S07`) -> floating `Quote ⌘L` pill appears adjacent to selection end
            final bulletFinder = find.byKey(const Key("antigravity_reply_bullet_turn_401_a1_3"));
            expect(bulletFinder, findsOneWidget);
            final bulletRect = tester.getRect(bulletFinder);
            final dragStart = Offset(bulletRect.left + 2, bulletRect.center.dy);
            final dragEnd = Offset((bulletRect.left + 492).clamp(bulletRect.left + 120, bulletRect.right - 2), bulletRect.center.dy);

            await stage.glideAndDragSelect(
              dragStart,
              dragEnd,
              startFrom: Offset(stageSize.width + 14, bulletRect.center.dy + 12),
              approachSteps: 16,
              dragSteps: 22,
              afterMs: 760,
            );

            // Verify the floating `Quote ⌘L` pill appeared adjacent to the selection
            final quotePillFinder = find.byKey(const Key("antigravity_stream_quote_pill"));
            expect(quotePillFinder, findsOneWidget);

            // Act 2: Click `Quote ⌘L` -> removable quote chip docks above composer + auto-focuses composer
            await stage.glideAndTap(
              quotePillFinder,
              steps: 12,
              afterMs: 560,
            );
            expect(clip06Controller.pendingQuotes.length, 1);
            expect(clip06Controller.pendingQuotes.first.quotedText, contains("400"));
            expect(find.byKey(const Key("antigravity_composer_quote_chip_0")), findsOneWidget);

            // Act 3: Type a follow-up prompt referencing the quoted status code
            await stage.typeText(
              "Also validate that url starts with https://",
              framesPerChar: 1,
            );
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Act 4: Submit via the blue Send button -> stream auto-scrolls to show the quoted user bubble + grounded reply
            await stage.glideAndTap(
              find.byKey(const Key("antigravity_composer_send_button")),
              startFrom: Offset(stageSize.width + 14, stageSize.height - 40),
              steps: 16,
              afterMs: 360,
            );
            expect(clip06Controller.pendingQuotes, isEmpty);
            expect(clip06Controller.activeConversation.turns.length, 4);

            await stage.glideMouseOffFrame(steps: 12);
            await stage.hideCursor();
            await stage.hold(1800);

            // Seamless loop return back to Frame 0's 2-turn `S07` conversation + opaque caret
            clip06Controller.rewindConversationToTurnCount("conv_bookmarks_401", 2);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 800));
            await tester.pump(const Duration(milliseconds: 800));
            await tester.pump(const Duration(milliseconds: 500));
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(540);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 07: Inline Artifact Comments -> Docked Composer Chip -> Proceed (`S10`, `S11`, `S12`)
      // -----------------------------------------------------------------------
      if (shouldRecord("07")) {
        // 900×600 @ 1.0× -> native 900×600 (1.50:1) crisp 2-pane split:
        // Left: Conversation Stream + Composer (`392 px`) | Right: Implementation Plan Artifact (`507 px`).
        const stageSize = Size(900, 600);
        final clip07Controller = AntigravityWorkspaceController();
        addTearDown(clip07Controller.dispose);

        await _recordTwoPaneDemo(
          tester: tester,
          outputPath: "${outDir.path}/07_inline_artifact_comments.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.0,
          fps: fps,
          leftPaneWidth: 392,
          controller: clip07Controller,
          script: (stage) async {
            final composerDoc = stage.document;

            // Frame 0: clean 2-pane workspace with Implementation Plan card (`Proceed`) + artifact open
            await stage.focusAndPlaceCaret(composerDoc.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(540);

            // Act 1: Real mouse drag-select across "If the bookmark does not exist or belongs to a different user"
            final artifactEditorFinder = find.byKey(const Key("antigravity_artifact_editor_art_plan_bookmarks"));
            expect(artifactEditorFinder, findsOneWidget);
            const targetPhrase = "If the bookmark does not exist or belongs to a different user";
            final (:startPos, :endPos) = stage.findSuperEditorPhraseEndpoints(
              artifactEditorFinder,
              targetPhrase,
            );

            await stage.glideAndDragSelect(
              startPos,
              endPos,
              startFrom: Offset(stageSize.width + 14, startPos.dy + 12),
              approachSteps: 16,
              dragSteps: 22,
              afterMs: 680,
            );

            // Verify floating `Comment c | Quote ⌘L` action pill anchored below the selection
            final commentPopupBtn = find.byKey(const Key("antigravity_popup_comment_btn"));
            expect(commentPopupBtn, findsOneWidget);

            // Act 2: Click `Comment c` -> inline comment composer opens directly below highlighted passage (`S10`)
            await stage.glideAndTap(
              commentPopupBtn,
              steps: 12,
              afterMs: 360,
            );
            final commentInputFinder = find.byKey(const Key("antigravity_inline_comment_input"));
            expect(commentInputFinder, findsOneWidget);

            await stage.typeIntoTextField(
              commentInputFinder,
              "Also handle non-numeric IDs (e.g. abc)",
              framesPerChar: 1,
            );
            await stage.hold(420);

            // Click blue `Add Comment` -> right-margin `💬` icon appears AND `1 Comment` docks inside composer (`S10`)
            final submitCommentBtn = find.byKey(const Key("antigravity_inline_comment_submit"));
            await stage.glideAndTap(
              submitCommentBtn,
              startFrom: Offset(stageSize.width - 24, tester.getCenter(submitCommentBtn).dy + 20),
              steps: 14,
              afterMs: 640,
            );
            expect(clip07Controller.pendingComments.length, 1);
            final commentId = clip07Controller.pendingComments.first.id;
            expect(find.byKey(Key("antigravity_margin_comment_btn_$commentId")), findsOneWidget);

            // Act 3: Click `1 Comment` band on composer -> grouped Implementation Plan preview popover opens (`S11`)
            final commentsChipFinder = find.byKey(const Key("antigravity_composer_comments_chip"));
            expect(commentsChipFinder, findsOneWidget);
            await stage.glideAndTap(
              commentsChipFinder,
              steps: 18,
              afterMs: 1100,
            );
            expect(find.byKey(const Key("antigravity_pending_comments_popover")), findsOneWidget);

            // Dismiss preview popover so the Implementation Plan `Proceed` CTA is unobstructed
            await stage.glideAndTap(
              commentsChipFinder,
              steps: 4,
              afterMs: 220,
            );
            expect(find.byKey(const Key("antigravity_pending_comments_popover")), findsNothing);

            // Act 4: Click blue `Proceed` button -> clears pending comment, appends `Proceeded with 1 comment` + opens Walkthrough (`S12`)
            final proceedBtnFinder = find.byKey(const Key("antigravity_proceed_btn_art_plan_bookmarks"));
            expect(proceedBtnFinder, findsOneWidget);
            await stage.glideAndTap(
              proceedBtnFinder,
              steps: 14,
              afterMs: 420,
            );
            expect(clip07Controller.pendingComments, isEmpty);
            expect(find.text("Proceeded with 1 comment"), findsOneWidget);

            await stage.glideMouseOffFrame(steps: 14);
            await stage.hideCursor();
            await stage.hold(1800);

            // Seamless loop return back to Frame 0's exact initial seed state
            clip07Controller.restoreInitialConversationSeed(clip07Controller.activeConversation.id);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 800));
            await tester.pump(const Duration(milliseconds: 800));
            await tester.pump(const Duration(milliseconds: 500));
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(750);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 08: Live Artifact Markdown Editing (`SuperEditor` Artifact Surface)
      // -----------------------------------------------------------------------
      if (shouldRecord("08")) {
        // 600×400 @ 1.5× -> native 900×600 (1.50:1) focused strictly on the Antigravity
        // SuperEditor Artifact document surface so every live Markdown conversion is large and legible.
        const stageSize = Size(600, 400);

        final clip08Controller = AntigravityWorkspaceController();
        // Close the right-side Artifacts rail so the Implementation Plan fills the full stage cleanly.
        if (clip08Controller.showArtifactOutlineRail) {
          clip08Controller.toggleArtifactOutlineRail();
        }
        addTearDown(clip08Controller.dispose);

        await _recordArtifactDemo(
          tester: tester,
          outputPath: "${outDir.path}/08_artifact_markdown_editing.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.5,
          fps: fps,
          controller: clip08Controller,
          artifactId: "art_plan_bookmarks",
          script: (stage) async {
            final scrollViewFinder = find.descendant(
              of: find.byType(AntigravityArtifactViewer),
              matching: find.byType(CustomScrollView),
            );

            // Frame 0: Clean rendered Implementation Plan artifact
            await stage.hold(420);

            // Act 1: Click `⋮` -> `Edit Markdown` to enter live edit mode
            final moreMenuBtn = find.byKey(const Key("antigravity_artifact_more_menu"));
            expect(moreMenuBtn, findsOneWidget);
            await stage.glideAndTap(
              moreMenuBtn,
              startFrom: Offset(stageSize.width + 14, 52),
              steps: 12,
              afterMs: 320,
            );

            final editToggleItem = find.byKey(const Key("antigravity_artifact_edit_toggle"));
            expect(editToggleItem, findsOneWidget);
            await stage.glideAndTap(
              editToggleItem,
              steps: 8,
              afterMs: 240,
            );
            expect(find.byKey(const Key("antigravity_artifact_editing_badge")), findsOneWidget);

            // Click at the end of the Goal Description paragraph (`style.md.`) to place the live caret
            final (:startPos, :endPos) = stage.findSuperEditorPhraseEndpoints(
              stage.editorFinder,
              "style.md.",
            );
            final clickPos = Offset(endPos.dx + 4, endPos.dy);
            await stage.glideMouseTo(clickPos, steps: 12);
            await stage.tapAtPosition(clickPos, afterMs: 80);
            await stage.focusAndPlaceCaret(
              stage.document.getNodeAt(2)!.id,
              (stage.document.getNodeAt(2)! as TextNode).text.length,
            );
            await stage.ensureCaretVisibleAndOpaque();
            await stage.glideMouseOffFrame(steps: 8);
            await stage.hideCursor();

            // Act 2: Type `## Edge Cases` (pause before space so viewer reads `##`)
            stage.editor.execute([InsertNewlineAtCaretRequest()]);
            await tester.pump(stage._frameDuration);
            await stage.captureFrame(repeat: 2);

            await stage.typeText("## ", framesPerChar: 2, pauseBeforeLastCharMs: 280);
            await stage.typeText("Edge Cases", framesPerChar: 1);
            await stage.hold(200);

            // Type bullet `- Return `400` for **malformed** IDs` with readable pauses before each trigger
            stage.editor.execute([InsertNewlineAtCaretRequest()]);
            await tester.pump(stage._frameDuration);
            await stage.captureFrame(repeat: 2);

            await stage.typeText("- ", framesPerChar: 2, pauseBeforeLastCharMs: 240);
            await stage.typeText("Return ", framesPerChar: 1);
            await stage.typeText("`400`", framesPerChar: 1, pauseBeforeLastCharMs: 260);
            await stage.typeText(" for ", framesPerChar: 1);
            await stage.typeText("**malformed**", framesPerChar: 1, pauseBeforeLastCharMs: 260);
            await stage.typeText(" IDs", framesPerChar: 1);
            await stage.hold(240);

            // Act 3: Exit bullet list (2x Enter) -> type `> [!TIP] ` callout alert
            stage.editor.execute([InsertNewlineAtCaretRequest()]);
            await tester.pump(stage._frameDuration);
            stage.editor.execute([InsertNewlineAtCaretRequest()]);
            await tester.pump(stage._frameDuration);
            await stage.captureFrame(repeat: 2);

            // Smoothly scroll so Goal Description sits cleanly below header with zero clipped ascenders
            await stage.smoothScrollCustomScrollViewTo(scrollViewFinder, 112.0, steps: 10);

            await stage.typeText("> ", framesPerChar: 2, pauseBeforeLastCharMs: 220);
            await stage.typeText("[!TIP] ", framesPerChar: 1, pauseBeforeLastCharMs: 280);
            await stage.typeText("Validate ", framesPerChar: 1);
            await stage.typeText("`id`", framesPerChar: 1, pauseBeforeLastCharMs: 240);
            await stage.typeText(" before querying SQLite.", framesPerChar: 1);
            await stage.hold(240);

            // Type fenced code block ```js + Enter -> dark bordered js code card
            stage.editor.execute([InsertNewlineAtCaretRequest()]);
            await tester.pump(stage._frameDuration);
            await stage.captureFrame(repeat: 2);

            await stage.typeText("```js", framesPerChar: 1);
            await stage.hold(320);
            stage.editor.execute([InsertNewlineAtCaretRequest()]);
            await tester.pump(stage._frameDuration);
            await stage.captureFrame(repeat: 3);

            await stage.typeText(r"if (!/^\d+$/.test(id)) return res.status(400);", framesPerChar: 1);
            await stage.hold(340);

            // Act 4: Click blue `Done` button in header to save & exit edit mode
            final doneBtn = find.byKey(const Key("antigravity_artifact_done_editing_btn"));
            expect(doneBtn, findsOneWidget);
            await stage.glideAndTap(
              doneBtn,
              startFrom: Offset(stageSize.width + 14, 68),
              steps: 12,
              afterMs: 180,
            );
            expect(find.byKey(const Key("antigravity_artifact_editing_badge")), findsNothing);

            await stage.glideMouseOffFrame(steps: 10);
            await stage.hideCursor();
            await stage.hold(1550);

            // Seamless loop return back to Frame 0's exact initial seed state and scroll position
            clip08Controller.restoreInitialConversationSeed(clip08Controller.activeConversation.id);
            final scrollView = tester.widget<CustomScrollView>(scrollViewFinder);
            scrollView.controller?.jumpTo(0.0);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 800));
            await tester.pump(const Duration(milliseconds: 800));
            await tester.pump(const Duration(milliseconds: 500));
            await stage.hold(650);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 09: Review Changes, Context Expansion, Inline Diff Comments & Commit (`S15`, `S16`)
      // -----------------------------------------------------------------------
      if (shouldRecord("09")) {
        // 750×500 @ 1.2× -> native 900×600 (1.50:1, canonical 900px width, crisp 1.2× typography).
        // Mounted in the real AntigravityReviewPane so the unified diff, +6 more lines expander,
        // S16 line-anchored diff comments, Staged Changes/Changes rail, and Commit dialog shine.
        const stageSize = Size(750, 500);

        final clip09Controller = AntigravityWorkspaceController();
        addTearDown(clip09Controller.dispose);

        await _recordReviewDemo(
          tester: tester,
          outputPath: "${outDir.path}/09_review_changes_diff_comments.mp4",
          logicalSize: stageSize,
          pixelRatio: 1.2,
          fps: fps,
          controller: clip09Controller,
          script: (stage) async {
            final diffListFinder = find.byKey(const Key("antigravity_review_diff_list"));
            expect(diffListFinder, findsOneWidget);

            // Frame 0: Clean Review Changes diff view (`S15`)
            await stage.hold(520);

            // Act 1: Expand `+6 more lines` to reveal lines 4..9 of bookmarks.js
            final expandPill = find.byKey(const Key("antigravity_diff_expand_diff_bookmarks_js_3"));
            expect(expandPill, findsOneWidget);
            await stage.glideAndTap(
              expandPill,
              startFrom: Offset(stageSize.width + 14, 150),
              steps: 14,
              afterMs: 560,
            );

            // Smoothly scroll down so line 9 sits cleanly at top edge with ample room for the S16 inline comment card
            await stage.smoothScrollListViewTo(diffListFinder, 248.0, steps: 12);
            await stage.hold(200);

            // Act 2: Click line 18 gutter -> type S16 inline diff comment -> Add Comment
            final line18Gutter = find.byKey(const Key("antigravity_diff_add_comment_diff_bookmarks_js_18"));
            expect(line18Gutter, findsOneWidget);
            await stage.glideAndTap(
              line18Gutter,
              steps: 14,
              afterMs: 220,
            );
            expect(find.byKey(const Key("antigravity_diff_comment_input")), findsOneWidget);

            await stage.typeIntoTextField(
              find.byKey(const Key("antigravity_diff_comment_input")),
              'Return 400 with { error: "invalid_id" } when the id is not a number.',
              framesPerChar: 1,
            );
            await stage.hold(260);

            final addCommentBtn = find.byKey(const Key("antigravity_diff_comment_submit"));
            expect(addCommentBtn, findsOneWidget);
            await stage.glideAndTap(
              addCommentBtn,
              startFrom: Offset(stageSize.width - 180, 320),
              steps: 12,
              afterMs: 240,
            );
            expect(clip09Controller.pendingComments.length, 1);

            // Let the viewer appreciate the S16 blue-highlighted line 18 + inline comment card
            await stage.glideMouseOffFrame(steps: 10);
            await stage.hideCursor();
            await stage.hold(1050);

            // Act 3: Stage `bookmarks.test.js` in the right-hand `Changes` rail
            final testFileRow = find.byKey(const Key("antigravity_review_sidebar_file_diff_bookmarks_test_js"));
            expect(testFileRow, findsOneWidget);
            await stage.glideAndTap(
              testFileRow,
              startFrom: Offset(stageSize.width + 14, 175),
              steps: 14,
              afterMs: 620,
            );

            // Act 4: Open `Commit Changes` dialog and confirm commit -> Working tree clean
            final commitBtn = find.byKey(const Key("antigravity_review_commit_btn"));
            expect(commitBtn, findsOneWidget);
            await stage.glideAndTap(
              commitBtn,
              steps: 12,
              afterMs: 700,
            );
            expect(find.byKey(const Key("antigravity_commit_confirm_btn")), findsOneWidget);

            await stage.glideAndTap(
              find.byKey(const Key("antigravity_commit_confirm_btn")),
              steps: 12,
              afterMs: 240,
            );
            expect(find.text("Working tree clean"), findsOneWidget);

            await stage.glideMouseOffFrame(steps: 10);
            await stage.hideCursor();
            await stage.hold(1150);

            // Seamless loop return back to Frame 0's exact initial seed state and scroll position
            clip09Controller.restoreInitialConversationSeed(clip09Controller.activeConversation.id);
            await tester.pump();
            final listView = tester.widget<ListView>(diffListFinder);
            listView.controller?.jumpTo(0.0);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));
            await stage.hold(520);
          },
        );
      }
    },
  );
}

// =============================================================================
// Stage Mount Helpers
// =============================================================================

Future<void> _recordConversationDemo({
  required WidgetTester tester,
  required String outputPath,
  required Size logicalSize,
  required double pixelRatio,
  required int fps,
  required Future<void> Function(_AntigravityDemoDriver stage) script,
  AntigravityWorkspaceController? controller,
}) async {
  final effectiveController = controller ?? AntigravityWorkspaceController();
  final ownsController = controller == null;
  final boundaryKey = GlobalKey();
  final cursorNotifier = ValueNotifier<_DemoCursorState>(const _DemoCursorState.hidden());

  await tester.binding.setSurfaceSize(logicalSize);
  tester.view.devicePixelRatio = 1.0;

  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAntigravityThemeData(),
        builder: (context, child) {
          return Stack(
            children: [
              Positioned.fill(child: child!),
              Positioned.fill(
                child: IgnorePointer(
                  child: ValueListenableBuilder<_DemoCursorState>(
                    valueListenable: cursorNotifier,
                    builder: (context, state, _) => CustomPaint(painter: _MacCursorPainter(state)),
                  ),
                ),
              ),
            ],
          );
        },
        home: Scaffold(
          backgroundColor: AntigravityColors.canvasPrimary,
          body: ListenableBuilder(
            listenable: effectiveController,
            builder: (context, _) => AntigravityConversationStream(controller: effectiveController),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));

  final outW = (logicalSize.width * pixelRatio).round();
  final outH = (logicalSize.height * pixelRatio).round();
  assert(outW.isEven && outH.isEven, "Output dimensions must be even: ${outW}x$outH");

  final recorder = await tester.runAsync(
    () => _FfmpegRawRecorder.start(
      outputPath: outputPath,
      width: outW,
      height: outH,
      fps: fps,
    ),
  );
  if (recorder == null) {
    throw StateError("Failed to start ffmpeg recorder for $outputPath");
  }

  final driver = _AntigravityDemoDriver(
    tester: tester,
    boundaryKey: boundaryKey,
    recorder: recorder,
    cursorNotifier: cursorNotifier,
    logicalSize: logicalSize,
    pixelRatio: pixelRatio,
    fps: fps,
    editorFinder: find.byKey(const Key("antigravity_composer_editor")),
  );

  try {
    await script(driver);
  } finally {
    await tester.runAsync(recorder.finish);
    cursorNotifier.dispose();
    if (ownsController) {
      effectiveController.dispose();
    }
  }
}

Future<void> _recordTwoPaneDemo({
  required WidgetTester tester,
  required String outputPath,
  required Size logicalSize,
  required double pixelRatio,
  required int fps,
  required double leftPaneWidth,
  required Future<void> Function(_AntigravityDemoDriver stage) script,
  AntigravityWorkspaceController? controller,
}) async {
  final effectiveController = controller ?? AntigravityWorkspaceController();
  final ownsController = controller == null;
  final boundaryKey = GlobalKey();
  final cursorNotifier = ValueNotifier<_DemoCursorState>(const _DemoCursorState.hidden());

  await tester.binding.setSurfaceSize(logicalSize);
  tester.view.devicePixelRatio = 1.0;

  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAntigravityThemeData(),
        builder: (context, child) {
          return Stack(
            children: [
              Positioned.fill(child: child!),
              Positioned.fill(
                child: IgnorePointer(
                  child: ValueListenableBuilder<_DemoCursorState>(
                    valueListenable: cursorNotifier,
                    builder: (context, state, _) => CustomPaint(painter: _MacCursorPainter(state)),
                  ),
                ),
              ),
            ],
          );
        },
        home: Scaffold(
          backgroundColor: AntigravityColors.canvasPrimary,
          body: ListenableBuilder(
            listenable: effectiveController,
            builder: (context, _) => Row(
              children: [
                SizedBox(
                  width: leftPaneWidth,
                  child: AntigravityConversationStream(controller: effectiveController),
                ),
                Container(width: 1, color: AntigravityColors.dividerSubtle),
                Expanded(
                  child: AntigravitySidePanel(controller: effectiveController),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));

  final outW = (logicalSize.width * pixelRatio).round();
  final outH = (logicalSize.height * pixelRatio).round();
  assert(outW.isEven && outH.isEven, "Output dimensions must be even: ${outW}x$outH");

  final recorder = await tester.runAsync(
    () => _FfmpegRawRecorder.start(
      outputPath: outputPath,
      width: outW,
      height: outH,
      fps: fps,
    ),
  );
  if (recorder == null) {
    throw StateError("Failed to start ffmpeg recorder for $outputPath");
  }

  final driver = _AntigravityDemoDriver(
    tester: tester,
    boundaryKey: boundaryKey,
    recorder: recorder,
    cursorNotifier: cursorNotifier,
    logicalSize: logicalSize,
    pixelRatio: pixelRatio,
    fps: fps,
    editorFinder: find.byKey(const Key("antigravity_composer_editor")),
  );

  try {
    await script(driver);
  } finally {
    await tester.runAsync(recorder.finish);
    cursorNotifier.dispose();
    if (ownsController) {
      effectiveController.dispose();
    }
  }
}

Future<void> _recordArtifactDemo({
  required WidgetTester tester,
  required String outputPath,
  required Size logicalSize,
  required double pixelRatio,
  required int fps,
  required String artifactId,
  required Future<void> Function(_AntigravityDemoDriver stage) script,
  AntigravityWorkspaceController? controller,
}) async {
  final effectiveController = controller ?? AntigravityWorkspaceController();
  final ownsController = controller == null;
  final boundaryKey = GlobalKey();
  final cursorNotifier = ValueNotifier<_DemoCursorState>(const _DemoCursorState.hidden());

  await tester.binding.setSurfaceSize(logicalSize);
  tester.view.devicePixelRatio = 1.0;

  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAntigravityThemeData(),
        builder: (context, child) {
          return Stack(
            children: [
              Positioned.fill(child: child!),
              Positioned.fill(
                child: IgnorePointer(
                  child: ValueListenableBuilder<_DemoCursorState>(
                    valueListenable: cursorNotifier,
                    builder: (context, state, _) => CustomPaint(painter: _MacCursorPainter(state)),
                  ),
                ),
              ),
            ],
          );
        },
        home: Scaffold(
          backgroundColor: AntigravityColors.canvasPrimary,
          body: ListenableBuilder(
            listenable: effectiveController,
            builder: (context, _) {
              final artifact = effectiveController.artifactById(artifactId)!;
              return AntigravityArtifactViewer(
                controller: effectiveController,
                artifact: artifact,
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));

  final outW = (logicalSize.width * pixelRatio).round();
  final outH = (logicalSize.height * pixelRatio).round();
  assert(outW.isEven && outH.isEven, "Output dimensions must be even: ${outW}x$outH");

  final recorder = await tester.runAsync(
    () => _FfmpegRawRecorder.start(
      outputPath: outputPath,
      width: outW,
      height: outH,
      fps: fps,
    ),
  );
  if (recorder == null) {
    throw StateError("Failed to start ffmpeg recorder for $outputPath");
  }

  final driver = _AntigravityDemoDriver(
    tester: tester,
    boundaryKey: boundaryKey,
    recorder: recorder,
    cursorNotifier: cursorNotifier,
    logicalSize: logicalSize,
    pixelRatio: pixelRatio,
    fps: fps,
    editorFinder: find.byKey(Key("antigravity_artifact_editor_$artifactId")),
  );

  try {
    await script(driver);
  } finally {
    await tester.runAsync(recorder.finish);
    cursorNotifier.dispose();
    if (ownsController) {
      effectiveController.dispose();
    }
  }
}

Future<void> _recordReviewDemo({
  required WidgetTester tester,
  required String outputPath,
  required Size logicalSize,
  required double pixelRatio,
  required int fps,
  required Future<void> Function(_AntigravityDemoDriver stage) script,
  AntigravityWorkspaceController? controller,
}) async {
  final effectiveController = controller ?? AntigravityWorkspaceController();
  final ownsController = controller == null;
  final boundaryKey = GlobalKey();
  final cursorNotifier = ValueNotifier<_DemoCursorState>(const _DemoCursorState.hidden());

  await tester.binding.setSurfaceSize(logicalSize);
  tester.view.devicePixelRatio = 1.0;

  await tester.pumpWidget(
    RepaintBoundary(
      key: boundaryKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAntigravityThemeData(),
        builder: (context, child) {
          return Stack(
            children: [
              Positioned.fill(child: child!),
              Positioned.fill(
                child: IgnorePointer(
                  child: ValueListenableBuilder<_DemoCursorState>(
                    valueListenable: cursorNotifier,
                    builder: (context, state, _) => CustomPaint(painter: _MacCursorPainter(state)),
                  ),
                ),
              ),
            ],
          );
        },
        home: Scaffold(
          backgroundColor: AntigravityColors.canvasPrimary,
          body: ListenableBuilder(
            listenable: effectiveController,
            builder: (context, _) => AntigravityReviewPane(controller: effectiveController),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));

  final outW = (logicalSize.width * pixelRatio).round();
  final outH = (logicalSize.height * pixelRatio).round();
  assert(outW.isEven && outH.isEven, "Output dimensions must be even: ${outW}x$outH");

  final recorder = await tester.runAsync(
    () => _FfmpegRawRecorder.start(
      outputPath: outputPath,
      width: outW,
      height: outH,
      fps: fps,
    ),
  );
  if (recorder == null) {
    throw StateError("Failed to start ffmpeg recorder for $outputPath");
  }

  final driver = _AntigravityDemoDriver(
    tester: tester,
    boundaryKey: boundaryKey,
    recorder: recorder,
    cursorNotifier: cursorNotifier,
    logicalSize: logicalSize,
    pixelRatio: pixelRatio,
    fps: fps,
    editorFinder: find.byKey(const Key("antigravity_review_diff_list")),
  );

  try {
    await script(driver);
  } finally {
    await tester.runAsync(recorder.finish);
    cursorNotifier.dispose();
    if (ownsController) {
      effectiveController.dispose();
    }
  }
}

// =============================================================================
// Stage Driver Primitives
// =============================================================================

class _AntigravityDemoDriver {
  _AntigravityDemoDriver({
    required this.tester,
    required this.boundaryKey,
    required this.recorder,
    required this.cursorNotifier,
    required this.logicalSize,
    required this.pixelRatio,
    required this.fps,
    required this.editorFinder,
  });

  final WidgetTester tester;
  final GlobalKey boundaryKey;
  final _FfmpegRawRecorder recorder;
  final ValueNotifier<_DemoCursorState> cursorNotifier;
  final Size logicalSize;
  final double pixelRatio;
  final int fps;
  final Finder editorFinder;

  Duration get _frameDuration => Duration(microseconds: (1000000 / fps).round());

  SuperEditor get _superEditor => tester.widget<SuperEditor>(editorFinder);
  Editor get editor => _superEditor.editor;
  MutableDocument get document => editor.document;
  MutableDocumentComposer get composer => editor.composer;
  FocusNode? get focusNode => _superEditor.focusNode;

  Future<void> captureFrame({int repeat = 1}) async {
    final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    for (var i = 0; i < 3 && boundary.debugNeedsPaint; i++) {
      await tester.pump();
    }
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return byteData!.buffer.asUint8List();
    });
    if (bytes == null) {
      throw StateError("Failed to capture frame from RepaintBoundary");
    }
    await tester.runAsync(() => recorder.writeFrame(bytes, repeat: repeat));
  }

  Future<void> hold(int ms) async {
    final frames = (ms * fps / 1000).round().clamp(1, 10000);
    await captureFrame(repeat: frames);
  }

  Future<void> recordAnimation(int ms) async {
    final frames = (ms * fps / 1000).round().clamp(1, 10000);
    for (var i = 0; i < frames; i++) {
      await tester.pump(_frameDuration);
      await captureFrame();
    }
  }

  Future<void> focusAndPlaceCaret(String nodeId, int offset) async {
    focusNode?.requestFocus();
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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
  }

  Future<void> ensureCaretVisibleAndOpaque() async {
    final caretFinder = find.byKey(DocumentKeys.caret);
    expect(caretFinder, findsOneWidget, reason: "Desktop caret must be visible and focused");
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

  Future<void> typeText(
    String text, {
    int framesPerChar = 2,
    int pauseBeforeLastCharMs = 0,
  }) async {
    await hideCursor();
    for (var i = 0; i < text.length; i++) {
      if (pauseBeforeLastCharMs > 0 && i == text.length - 1) {
        await hold(pauseBeforeLastCharMs);
      }
      final ch = text[i];
      editor.execute([InsertPlainTextAtCaretRequest(ch)]);
      await tester.pump(_frameDuration);
      await captureFrame(repeat: framesPerChar);
    }
  }

  Future<void> typeIntoTextField(
    Finder textFieldFinder,
    String text, {
    int framesPerChar = 1,
  }) async {
    await hideCursor();
    final tf = tester.widget<TextField>(textFieldFinder);
    final controller = tf.controller!;
    tf.focusNode?.requestFocus();
    await tester.pump(_frameDuration);
    for (var i = 0; i < text.length; i++) {
      final next = controller.text + text[i];
      controller.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
      await tester.pump(_frameDuration);
      await captureFrame(repeat: framesPerChar);
    }
  }

  ({Offset startPos, Offset endPos}) findSuperEditorPhraseEndpoints(
    Finder superEditorFinder,
    String phrase,
  ) {
    final se = tester.widget<SuperEditor>(superEditorFinder);
    final doc = se.editor.document;
    final layout = se.documentLayoutKey!.currentState! as DocumentLayout;
    for (var i = 0; i < doc.nodeCount; i++) {
      final node = doc.getNodeAt(i);
      if (node is! TextNode) {
        continue;
      }
      final plain = node.text.toPlainText();
      final idx = plain.indexOf(phrase);
      if (idx == -1) {
        continue;
      }
      final component = layout.getComponentByNodeId(node.id)!;
      final box = component.context.findRenderObject()! as RenderBox;
      final startRect = component.getRectForPosition(TextNodePosition(offset: idx));
      final endRect = component.getRectForPosition(TextNodePosition(offset: idx + phrase.length));
      return (
        startPos: box.localToGlobal(Offset(startRect.left + 1, startRect.center.dy)),
        endPos: box.localToGlobal(Offset(endRect.right, endRect.center.dy)),
      );
    }
    throw StateError('Phrase "$phrase" not found in SuperEditor document');
  }

  Future<void> tapAtPosition(Offset pos, {int afterMs = 160}) async {
    for (final pulse in const [0.25, 0.65, 1.0]) {
      cursorNotifier.value = _DemoCursorState(position: pos, visible: true, clickPulse: pulse);
      if (pulse == 0.25) {
        await tester.tapAt(pos);
      }
      await tester.pump(_frameDuration);
      await captureFrame();
    }
    cursorNotifier.value = _DemoCursorState(position: pos, visible: true);
    if (afterMs > 0) {
      await recordAnimation(afterMs);
    }
  }

  Future<void> smoothScrollCustomScrollViewTo(
    Finder scrollViewFinder,
    double targetOffset, {
    int steps = 10,
  }) async {
    final scrollView = tester.widget<CustomScrollView>(scrollViewFinder);
    final controller = scrollView.controller!;
    final startOffset = controller.offset;
    final clampedTarget = targetOffset.clamp(
      controller.position.minScrollExtent,
      controller.position.maxScrollExtent,
    );
    for (var i = 1; i <= steps; i++) {
      final t = Curves.easeInOutCubic.transform(i / steps);
      controller.jumpTo(startOffset + (clampedTarget - startOffset) * t);
      await tester.pump(_frameDuration);
      await captureFrame();
    }
  }

  Future<void> smoothScrollListViewTo(
    Finder listViewFinder,
    double targetOffset, {
    int steps = 10,
  }) async {
    final listView = tester.widget<ListView>(listViewFinder);
    final controller = listView.controller!;
    final startOffset = controller.offset;
    final clampedTarget = targetOffset.clamp(
      controller.position.minScrollExtent,
      controller.position.maxScrollExtent,
    );
    for (var i = 1; i <= steps; i++) {
      final t = Curves.easeInOutCubic.transform(i / steps);
      controller.jumpTo(startOffset + (clampedTarget - startOffset) * t);
      await tester.pump(_frameDuration);
      await captureFrame();
    }
  }

  Future<void> sendKey(LogicalKeyboardKey key, {int holdAfterMs = 180}) async {
    await tester.sendKeyEvent(key);
    await tester.pump(_frameDuration);
    await hold(holdAfterMs);
  }

  Future<void> sendShiftEnter({int holdAfterMs = 200}) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump(_frameDuration);
    await hold(holdAfterMs);
  }

  Future<void> selectAllComposerText() async {
    final first = document.first;
    final last = document.last;
    if (first is! TextNode || last is! TextNode) {
      return;
    }
    editor.execute([
      ChangeSelectionRequest(
        DocumentSelection(
          base: DocumentPosition(nodeId: first.id, nodePosition: const TextNodePosition(offset: 0)),
          extent: DocumentPosition(nodeId: last.id, nodePosition: TextNodePosition(offset: last.text.length)),
        ),
        SelectionChangeType.expandSelection,
        SelectionReason.userInteraction,
      ),
    ]);
    await tester.pump(_frameDuration);
  }

  Future<void> deleteComposerSelection() async {
    final sel = composer.selection;
    if (sel == null || sel.isCollapsed) {
      return;
    }
    editor.execute([
      DeleteContentRequest(documentRange: sel),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: document.first.id, nodePosition: const TextNodePosition(offset: 0)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
    await tester.pump(_frameDuration);
  }

  Future<void> resetEmptyComposerForLoop() async {
    while (document.nodeCount > 1) {
      document.deleteNodeAt(document.nodeCount - 1);
    }
    final first = document.first;
    if (first is ParagraphNode && first.text.isNotEmpty) {
      editor.execute([
        DeleteContentRequest(
          documentRange: DocumentRange(
            start: DocumentPosition(nodeId: first.id, nodePosition: const TextNodePosition(offset: 0)),
            end: DocumentPosition(nodeId: first.id, nodePosition: TextNodePosition(offset: first.text.length)),
          ),
        ),
      ]);
    }
    await focusAndPlaceCaret(document.first.id, 0);
    await ensureCaretVisibleAndOpaque();
  }

  Future<void> glideMouseTo(
    Offset target, {
    Offset? startFrom,
    int steps = 16,
  }) async {
    final start = startFrom ??
        cursorNotifier.value.position ??
        Offset(logicalSize.width + 14, target.dy);
    for (var i = 1; i <= steps; i++) {
      final t = Curves.easeInOutCubic.transform(i / steps);
      final pos = Offset.lerp(start, target, t)!;
      cursorNotifier.value = _DemoCursorState(position: pos, visible: true);
      await tester.pump(_frameDuration);
      await captureFrame();
    }
  }

  Future<void> glideAndTap(
    Finder finder, {
    Offset? startFrom,
    int steps = 16,
    int afterMs = 240,
  }) async {
    expect(finder, findsOneWidget);
    final target = tester.getCenter(finder);
    await glideMouseTo(target, startFrom: startFrom, steps: steps);

    // 3-frame click pulse + real tapAt
    for (final pulse in const [0.25, 0.65, 1.0]) {
      cursorNotifier.value = _DemoCursorState(position: target, visible: true, clickPulse: pulse);
      if (pulse == 0.25) {
        await tester.tapAt(target);
      }
      await tester.pump(_frameDuration);
      await captureFrame();
    }
    cursorNotifier.value = _DemoCursorState(position: target, visible: true);
    await recordAnimation(afterMs);
  }

  Future<void> glideAndDragSelect(
    Offset from,
    Offset to, {
    Offset? startFrom,
    int approachSteps = 16,
    int dragSteps = 22,
    int afterMs = 600,
  }) async {
    await glideMouseTo(from, startFrom: startFrom, steps: approachSteps);
    await captureFrame(repeat: 2);

    final gesture = await tester.startGesture(from, kind: ui.PointerDeviceKind.mouse);
    await tester.pump(_frameDuration);
    await captureFrame();

    for (var i = 1; i <= dragSteps; i++) {
      final t = Curves.easeInOutCubic.transform(i / dragSteps);
      final pos = Offset.lerp(from, to, t)!;
      await gesture.moveTo(pos);
      cursorNotifier.value = _DemoCursorState(position: pos, visible: true);
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    await gesture.up();
    cursorNotifier.value = _DemoCursorState(position: to, visible: true);
    await tester.pump(_frameDuration);
    await recordAnimation(afterMs);
  }

  Future<void> glideMouseOffFrame({int steps = 14}) async {
    final current = cursorNotifier.value.position;
    if (current == null) {
      return;
    }
    await glideMouseTo(Offset(logicalSize.width + 18, current.dy + 18), startFrom: current, steps: steps);
  }

  Future<void> hideCursor() async {
    if (!cursorNotifier.value.visible) {
      return;
    }
    cursorNotifier.value = const _DemoCursorState.hidden();
    await tester.pump();
  }
}

// =============================================================================
// Synthetic macOS Cursor Overlay
// =============================================================================

class _DemoCursorState {
  const _DemoCursorState({
    required this.position,
    required this.visible,
    this.clickPulse = 0.0,
  });

  const _DemoCursorState.hidden()
      : position = null,
        visible = false,
        clickPulse = 0.0;

  final Offset? position;
  final bool visible;
  final double clickPulse;
}

class _MacCursorPainter extends CustomPainter {
  const _MacCursorPainter(this.state);

  final _DemoCursorState state;

  @override
  void paint(Canvas canvas, Size size) {
    if (!state.visible || state.position == null) {
      return;
    }
    final p = state.position!;

    if (state.clickPulse > 0) {
      final radius = 8.0 + state.clickPulse * 14.0;
      final alpha = (1.0 - state.clickPulse) * 0.55;
      final ringPaint = Paint()
        ..color = AntigravityColors.primaryBlue.withValues(alpha: alpha.clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(p, radius, ringPaint);
    }

    final arrow = Path()
      ..moveTo(p.dx, p.dy)
      ..lineTo(p.dx, p.dy + 17.0)
      ..lineTo(p.dx + 4.3, p.dy + 13.0)
      ..lineTo(p.dx + 7.2, p.dy + 19.2)
      ..lineTo(p.dx + 9.6, p.dy + 18.1)
      ..lineTo(p.dx + 6.7, p.dy + 12.0)
      ..lineTo(p.dx + 12.2, p.dy + 11.8)
      ..close();

    canvas
      ..drawShadow(arrow, const Color(0xAA000000), 3.0, false)
      ..drawPath(arrow, Paint()..color = const Color(0xFF141418))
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
  bool shouldRepaint(covariant _MacCursorPainter oldDelegate) {
    return oldDelegate.state.position != state.position ||
        oldDelegate.state.visible != state.visible ||
        oldDelegate.state.clickPulse != state.clickPulse;
  }
}

// =============================================================================
// Raw RGBA Pipe -> ffmpeg H.264 Recorder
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
        "18",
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
    await _process.stdin.close();
    final exitCode = await _process.exitCode;
    if (exitCode != 0) {
      throw ProcessException("ffmpeg", const [], "Exit $exitCode: $_stderrBuffer", exitCode);
    }
  }
}

// =============================================================================
// Real Font Loader (OpenSans, FiraMono, MaterialIcons, Apple Color Emoji)
// =============================================================================

Future<void> _loadRealTestFonts() async {
  Future<void> loadFamily(String family, List<String> paths) async {
    final loader = FontLoader(family);
    var loadedAny = false;
    for (final p in paths) {
      final file = File(p);
      if (file.existsSync()) {
        final bytes = await file.readAsBytes();
        loader.addFont(Future.syncValue(ByteData.sublistView(bytes)));
        loadedAny = true;
      }
    }
    if (loadedAny) {
      await loader.load();
    }
  }

  // Bundled Antigravity UI + Mono fonts
  await loadFamily("OpenSans", const [
    "assets/fonts/Open_Sans/OpenSans-Regular.ttf",
    "assets/fonts/Open_Sans/OpenSans-Italic.ttf",
    "assets/fonts/Open_Sans/OpenSans-Medium.ttf",
    "assets/fonts/Open_Sans/OpenSans-SemiBold.ttf",
    "assets/fonts/Open_Sans/OpenSans-Bold.ttf",
  ]);
  await loadFamily("FiraMono", const [
    "assets/fonts/Fira_Mono/FiraMono-Regular.ttf",
    "assets/fonts/Fira_Mono/FiraMono-Bold.ttf",
  ]);

  // Resolve Flutter SDK MaterialIcons-Regular.otf
  final flutterRoot = await _resolveFlutterSdkRoot();
  if (flutterRoot != null) {
    final materialFont = "$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf";
    await loadFamily("MaterialIcons", [materialFont]);
  }

  // macOS color emojis & keyboard symbols
  await loadFamily("Apple Color Emoji", const [
    "/System/Library/Fonts/Apple Color Emoji.ttc",
  ]);
  await loadFamily("Apple Symbols", const [
    "/System/Library/Fonts/Apple Symbols.ttf",
  ]);
}

Future<String?> _resolveFlutterSdkRoot() async {
  final env = Platform.environment["FLUTTER_ROOT"];
  if (env != null && Directory(env).existsSync()) {
    return env;
  }
  final result = await Process.run("which", const ["flutter"]);
  if (result.exitCode != 0) {
    return null;
  }
  final flutterBin = File((result.stdout as String).trim()).resolveSymbolicLinksSync();
  return File(flutterBin).parent.parent.path;
}
