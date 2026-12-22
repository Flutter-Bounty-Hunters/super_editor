import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:math" as math;
import "dart:typed_data";
import "dart:ui" as ui;

import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ios_messenger/domain/messages_controller.dart";
import "package:ios_messenger/domain/messages_models.dart";
import "package:ios_messenger/domain/messages_seed_data.dart";
import "package:ios_messenger/editor/messages_attributions.dart";
import "package:ios_messenger/screens/conversation_screen.dart";
import "package:ios_messenger/theme/messages_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Generates focused, marketing-grade, seamlessly looping Apple Messages (iOS 26)
/// feature demo MP4 clips under `app_clones/ios_messenger/doc/demos/` via
/// deterministic headless widget testing piped directly to `ffmpeg`.
///
/// Run all clips:
///   flutter test test/ios_messenger_demo_videos_test.dart \
///     --dart-define=IOS_MESSENGER_RECORD_DEMOS=true
///
/// Record a single clip by prefix (e.g. `01`):
///   flutter test test/ios_messenger_demo_videos_test.dart \
///     --dart-define=IOS_MESSENGER_RECORD_DEMOS=true \
///     --dart-define=IOS_MESSENGER_DEMO_FILTER=01
void main() {
  const recordDemos = bool.fromEnvironment("IOS_MESSENGER_RECORD_DEMOS");
  const outDirPath = String.fromEnvironment(
    "IOS_MESSENGER_DEMOS_DIR",
    defaultValue: "doc/demos",
  );
  const demoFilter = String.fromEnvironment("IOS_MESSENGER_DEMO_FILTER");
  const fps = 30;

  bool shouldRecord(String clipPrefix) =>
      demoFilter.isEmpty || clipPrefix.startsWith(demoFilter);

  testWidgets(
    "records focused iOS 26 Messages marketing feature demo MP4 videos",
    skip: !recordDemos,
    timeout: const Timeout(Duration(minutes: 6)),
    (tester) async {
      await tester.runAsync(_loadRealTestFonts);
      debugDisableShadows = false;
      final previousPlatform = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = previousPlatform);
      addTearDown(() => debugDisableShadows = true);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final outDir = Directory(outDirPath)..createSync(recursive: true);

      // -----------------------------------------------------------------------
      // Clip 01: Inline Rich Formatting (B / I / U / S via ≡A Sheet)
      // -----------------------------------------------------------------------
      if (shouldRecord("01")) {
        // Authentic iPhone logical width (400×464 @ 2.25× = exact 900×1044, 0.862:1,
        // zero rescaling blur) so 17 pt typography, bubbles, iOS selection handles,
        // and the ≡A sheet match a real iPhone screen.
        const stageSize = Size(400, 464);
        final controller = _createClip01Controller();
        final baseMessageIds =
            controller.activeThread.messages.map((m) => m.id).toSet();

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/01_inline_formatting_sheet.mp4",
          controller: controller,
          logicalSize: stageSize,
          pixelRatio: 2.25,
          fps: fps,
          showTopHeader: false,
          showTransportBanner: false,
          script: (stage) async {
            // Frame 0: focused empty Liquid Glass composer with live opaque blue iOS caret
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(500);

            // Step 1: Type a realistic message into the SuperEditor composer pill
            await stage.typeText(
              "Ship 2.0 on Friday — Thursday is locked!",
              framesPerChar: 1,
            );
            await stage.hold(280);

            // Step 2: Touch-tap `≡A` to smoothly glide open the Text Formatting & Effects sheet
            await stage.touchTap(
              find.byKey(const Key("composer_text_effects_button")),
              afterMs: 420,
            );

            // Step 3: iOS double-tap "Ship" -> drag blue iOS teardrop handle across "2.0" -> tap Bold (`B`)
            final para = stage.document.first as ParagraphNode;
            final text = para.text.toPlainText();
            final shipStart = text.indexOf("Ship");
            final ship20End = text.indexOf("Ship 2.0") + "Ship 2.0".length;
            await stage.touchDoubleTapTextOffset(
              para.id,
              shipStart + 2,
              afterMs: 220,
            );
            await stage.touchDragDownstreamHandleToTextOffset(
              para.id,
              ship20End,
              dragSteps: 12,
              afterMs: 220,
            );
            await stage.touchTap(
              find.byKey(const Key("format_bold_button")),
              afterMs: 360,
            );

            // Step 4: iOS double-tap "Friday" -> tap Strikethrough (`S`)
            final fridayStart = text.indexOf("Friday");
            await stage.touchDoubleTapTextOffset(
              para.id,
              fridayStart + 3,
              afterMs: 240,
            );
            await stage.touchTap(
              find.byKey(const Key("format_strike_button")),
              afterMs: 360,
            );

            // Step 5: iOS double-tap "Thursday" -> tap Italic (`I`) + Underline (`U`)
            final thursdayStart = text.indexOf("Thursday");
            await stage.touchDoubleTapTextOffset(
              para.id,
              thursdayStart + 4,
              afterMs: 240,
            );
            await stage.touchTap(
              find.byKey(const Key("format_italic_button")),
              afterMs: 260,
            );
            await stage.touchTap(
              find.byKey(const Key("format_underline_button")),
              afterMs: 360,
            );

            // Step 6: Single touch-tap on "Ship" so handles collapse and active `B` chip lights up
            await stage.touchTapTextOffset(
              para.id,
              shipStart + 3,
              afterMs: 500,
            );

            // Step 7: Touch-tap `≡A` to smoothly glide the formatting sheet closed
            await stage.touchTap(
              find.byKey(const Key("composer_text_effects_button")),
              afterMs: 420,
            );

            // Step 8: Touch-tap the blue `↑` Send capsule and record the full upward bubble launch
            await stage.touchTap(
              find.byKey(const Key("composer_send_button")),
              afterMs: 650,
            );

            // Hero hold showing the delivered richly formatted iMessage bubble + live caret
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.recordAnimation(1350);

            // Cleanly restore Frame 0 transcript, scroll position & opaque caret for pixel-exact seamless loop
            final currentMsgs = List<ChatMessage>.of(controller.activeThread.messages);
            for (final msg in currentMsgs) {
              if (!baseMessageIds.contains(msg.id)) {
                controller.deleteMessage(msg.id);
              }
            }
            controller.closePanels();
            await tester.pump(const Duration(milliseconds: 60));
            final listView = tester.widget<ListView>(
              find.byKey(const Key("conversation_message_list")),
            );
            listView.controller?.jumpTo(0.0);
            await tester.pump(const Duration(milliseconds: 60));
            await tester.pump(const Duration(milliseconds: 60));
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 02: Animated Text Effects (Explode, Ripple, Big via ≡A Sheet)
      // -----------------------------------------------------------------------
      if (shouldRecord("02")) {
        const stageSize = Size(400, 464);
        final controller = _createClip02Controller();
        final baseMessageIds =
            controller.activeThread.messages.map((m) => m.id).toSet();

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/02_animated_text_effects.mp4",
          controller: controller,
          logicalSize: stageSize,
          pixelRatio: 2.25,
          fps: fps,
          showTopHeader: false,
          showTransportBanner: false,
          script: (stage) async {
            // Frame 0: focused empty composer with live blue iOS caret
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(480);

            // Step 1: Type an expressive message into the composer pill
            await stage.typeText(
              "Hey! BOOM — we actually got upgraded to First Class!",
              framesPerChar: 1,
            );
            await stage.hold(260);

            // Step 2: Touch-tap `≡A` to smoothly glide open the live-animated Text Effects sheet
            await stage.touchTap(
              find.byKey(const Key("composer_text_effects_button")),
              afterMs: 440,
            );

            // Step 3: Double-tap "BOOM" -> apply `Explode`
            final para = stage.document.first as ParagraphNode;
            final text = para.text.toPlainText();
            final boomStart = text.indexOf("BOOM");
            await stage.touchDoubleTapTextOffset(
              para.id,
              boomStart + 2,
              afterMs: 220,
            );
            await stage.touchTap(
              find.byKey(const Key("text_effect_explode")),
              afterMs: 900,
            );

            // Step 4: Double-tap "upgraded" -> apply `Ripple`
            final upgradedStart = text.indexOf("upgraded");
            await stage.touchDoubleTapTextOffset(
              para.id,
              upgradedStart + 1,
              afterMs: 220,
            );
            await stage.touchTap(
              find.byKey(const Key("text_effect_ripple")),
              afterMs: 850,
            );

            // Step 5: Double-tap "First" -> drag blue iOS handle across " Class" -> apply `Big`
            final firstStart = text.indexOf("First");
            final firstClassEnd =
                text.indexOf("First Class") + "First Class".length;
            await stage.touchDoubleTapTextOffset(
              para.id,
              firstStart + 3,
              afterMs: 280,
            );
            await stage.touchDragDownstreamHandleToTextOffset(
              para.id,
              firstClassEnd,
              dragSteps: 12,
              afterMs: 220,
            );
            await stage.touchTap(
              find.byKey(const Key("text_effect_big")),
              afterMs: 850,
            );

            // Verify all three distinct effects landed on their intended words.
            final styledText = (stage.document.first as ParagraphNode).text;
            expect(
              extractTextEffect(styledText.getAllAttributionsAt(boomStart + 1)),
              MessagesTextEffect.explode,
            );
            expect(
              extractTextEffect(styledText.getAllAttributionsAt(upgradedStart + 2)),
              MessagesTextEffect.ripple,
            );
            expect(
              extractTextEffect(styledText.getAllAttributionsAt(firstStart + 1)),
              MessagesTextEffect.big,
            );
            expect(
              extractTextEffect(styledText.getAllAttributionsAt(firstClassEnd - 1)),
              MessagesTextEffect.big,
            );

            // Step 6: Touch-tap `≡A` to smoothly glide the sheet closed
            await stage.touchTap(
              find.byKey(const Key("composer_text_effects_button")),
              afterMs: 420,
            );

            // Step 7: Touch-tap `↑` Send to launch the bubble with live per-glyph effects
            await stage.touchTap(
              find.byKey(const Key("composer_send_button")),
              afterMs: 560,
            );

            // Hero hold: record a full live cycle of Explode + Ripple + Big playing in the blue bubble
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.recordAnimation(2500);

            // Cleanly restore Frame 0 transcript, scroll position & opaque caret for pixel-exact seamless loop
            final currentMsgs = List<ChatMessage>.of(controller.activeThread.messages);
            for (final msg in currentMsgs) {
              if (!baseMessageIds.contains(msg.id)) {
                controller.deleteMessage(msg.id);
              }
            }
            controller.closePanels();
            await tester.pump(const Duration(milliseconds: 60));
            final listView = tester.widget<ListView>(
              find.byKey(const Key("conversation_message_list")),
            );
            listView.controller?.jumpTo(0.0);
            await tester.pump(const Duration(milliseconds: 60));
            await tester.pump(const Duration(milliseconds: 60));
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 03: Group @Mention Autocomplete & Attributed Mention Spans (`S07`)
      // -----------------------------------------------------------------------
      if (shouldRecord("03")) {
        // Tight iPhone-width group conversation stage (400×344 @ 2.25× = exact 900×774,
        // 1.16:1) framing group avatars, floating Liquid Glass @mention chips, composer,
        // and the delivered blue iMessage bubble with bold attributed mentions without
        // clipping the top timestamp.
        const stageSize = Size(400, 344);
        final controller = _createClip03Controller();
        final baseMessageIds =
            controller.activeThread.messages.map((m) => m.id).toSet();

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/03_mentions_autocomplete.mp4",
          controller: controller,
          logicalSize: stageSize,
          pixelRatio: 2.25,
          fps: fps,
          showTopHeader: false,
          showTransportBanner: false,
          script: (stage) async {
            // Frame 0: focused empty composer in a group thread with live blue iOS caret
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(460);

            // Step 1: Type "Hey @" -> full group roster surfaces in Liquid Glass pills
            await stage.typeText("Hey @", framesPerChar: 2);
            expect(
              find.byKey(const Key("mention_suggestion_marcus")),
              findsOneWidget,
            );
            expect(
              find.byKey(const Key("mention_suggestion_elena")),
              findsOneWidget,
            );
            await stage.hold(540);

            // Step 2: Type "mar" -> live-filters suggestions down to Marcus Chen
            await stage.typeText("mar", framesPerChar: 3);
            expect(
              find.byKey(const Key("mention_suggestion_marcus")),
              findsOneWidget,
            );
            expect(
              find.byKey(const Key("mention_suggestion_elena")),
              findsNothing,
            );
            await stage.hold(360);

            // Step 3: Touch-tap Marcus Chen pill -> inserts blue attributed "Marcus "
            await stage.touchTap(
              find.byKey(const Key("mention_suggestion_marcus")),
              afterMs: 420,
            );

            // Step 4: Type "and @" -> roster reappears, then "el" filters to Elena Vance
            await stage.typeText("and @", framesPerChar: 2);
            await stage.hold(260);
            await stage.typeText("el", framesPerChar: 3);
            expect(
              find.byKey(const Key("mention_suggestion_elena")),
              findsOneWidget,
            );
            await stage.hold(340);

            // Step 5: Touch-tap Elena Vance pill -> inserts blue attributed "Elena "
            await stage.touchTap(
              find.byKey(const Key("mention_suggestion_elena")),
              afterMs: 420,
            );

            // Step 6: Finish typing plain message text (verifying zero mention bleed)
            await stage.typeText("— can you grab ice on the way?", framesPerChar: 1);
            await stage.hold(460);

            // Assert exact mention spans before sending
            final composedText = (stage.document.first as ParagraphNode).text;
            expect(
              composedText.toPlainText(),
              "Hey Marcus and Elena — can you grab ice on the way?",
            );
            final spans = composedText
                .getAttributionSpansByFilter((a) => a is MessagesMentionAttribution)
                .toList();
            expect(spans, hasLength(2));
            expect(
              composedText.toPlainText().substring(spans[0].start, spans[0].end + 1),
              "Marcus",
            );
            expect(
              composedText.toPlainText().substring(spans[1].start, spans[1].end + 1),
              "Elena",
            );

            // Step 7: Touch-tap blue ↑ Send -> delivers bubble with bold mentions
            await stage.touchTap(
              find.byKey(const Key("composer_send_button")),
              afterMs: 560,
            );

            // Hero hold on delivered group bubble showing bold Marcus & Elena
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.hold(1650);

            // Restore exact Frame 0 state for pixel-exact seamless loop
            final currentMsgs = List<ChatMessage>.of(controller.activeThread.messages);
            for (final msg in currentMsgs) {
              if (!baseMessageIds.contains(msg.id)) {
                controller.deleteMessage(msg.id);
              }
            }
            controller.closePanels();
            await tester.pump(const Duration(milliseconds: 60));
            final listView = tester.widget<ListView>(
              find.byKey(const Key("conversation_message_list")),
            );
            listView.controller?.jumpTo(0.0);
            await tester.pump(const Duration(milliseconds: 60));
            await tester.pump(const Duration(milliseconds: 60));
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 04: Inline Message Editing (`SuperEditor`) & Edit History (`S08`)
      // -----------------------------------------------------------------------
      if (shouldRecord("04")) {
        // Tight iPhone-width stage (400×464 @ 2.25× = exact 900×1044, 0.86:1)
        // framing the blurred Liquid Glass context menu, floating SuperEditor inline
        // edit bubble with blue iOS teardrop handles, and expanded edit history stack.
        const stageSize = Size(400, 464);
        final controller = _createClip04Controller();
        final initialSnapshot = controller.activeThread;

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/04_inline_message_editing.mp4",
          controller: controller,
          logicalSize: stageSize,
          pixelRatio: 2.25,
          fps: fps,
          showTopHeader: false,
          showTransportBanner: false,
          script: (stage) async {
            const inlineKey = Key("inline_edit_super_editor");

            // Frame 0: clean 1:1 conversation with outgoing typo message + Delivered
            await stage.hold(520);

            // Step 1: Long-press outgoing bubble -> blurred Liquid Glass Tapback + Context Menu
            await stage.touchLongPress(
              find.byKey(const Key("message_bubble_c4_m2")),
              holdMs: 520,
              afterMs: 560,
            );
            expect(find.byKey(const Key("context_action_edit")), findsOneWidget);

            // Step 2: Touch-tap "Edit" -> elevates bubble into frosted SuperEditor card
            await stage.touchTap(
              find.byKey(const Key("context_action_edit")),
              afterMs: 520,
            );
            expect(find.byKey(inlineKey), findsOneWidget);

            // Step 3: Double-tap "your" inside the inline SuperEditor -> real iOS teardrop handles
            final inlineDoc = stage.editorFor(inlineKey).document;
            final inlineNode = inlineDoc.first as ParagraphNode;
            final typoIdx = inlineNode.text.toPlainText().indexOf("your");
            expect(typoIdx, greaterThanOrEqualTo(0));
            await stage.touchDoubleTapTextOffset(
              inlineNode.id,
              typoIdx + 2,
              editorKey: inlineKey,
              afterMs: 520,
            );

            // Step 4: Type "you're" to replace the selected word inside the SuperEditor bubble
            await stage.typeText(
              "you're",
              framesPerChar: 3,
              editorKey: inlineKey,
            );
            await stage.hold(460);

            // Step 5: Touch-tap blue ✓ Confirm -> commits edit & appends "Delivered • Edited"
            await stage.touchTap(
              find.byKey(const Key("inline_edit_confirm")),
              afterMs: 720,
            );
            expect(
              controller.messageById("c4_m2")!.text.toPlainText(),
              "See you at 6pm — hope you're hungry!",
            );
            expect(
              find.byKey(const Key("edited_badge_c4_m2")),
              findsOneWidget,
            );

            // Step 6: Touch-tap blue "Edited" -> expands stacked previous revision bubble
            await stage.touchTap(
              find.byKey(const Key("edited_badge_c4_m2")),
              afterMs: 1350,
            );
            expect(controller.isEditHistoryExpanded("c4_m2"), isTrue);

            // Step 7: Touch-tap "Hide Edits" -> collapses revision stack cleanly
            await stage.touchTap(
              find.byKey(const Key("edited_badge_c4_m2")),
              afterMs: 480,
            );
            expect(controller.isEditHistoryExpanded("c4_m2"), isFalse);

            // Restore exact Frame 0 state for pixel-exact seamless loop
            controller.restoreThreadSnapshot(initialSnapshot);
            await tester.pump(const Duration(milliseconds: 260));
            final listView = tester.widget<ListView>(
              find.byKey(const Key("conversation_message_list")),
            );
            listView.controller?.jumpTo(0.0);
            await tester.pump(const Duration(milliseconds: 60));
            await tester.pump(const Duration(milliseconds: 60));
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 05: Undo Send Dissolve Transition (`S08`)
      // -----------------------------------------------------------------------
      if (shouldRecord("05")) {
        // Tight iPhone-width stage (400×464 @ 2.25× = exact 900×1044, 0.86:1)
        // matching Clip 04 so the full outgoing Liquid Glass context menu and
        // the iMessage particle-puff dissolve into "You unsent a message" breathe.
        const stageSize = Size(400, 464);
        final controller = _createClip05Controller();
        final initialSnapshot = controller.activeThread;

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/05_undo_send.mp4",
          controller: controller,
          logicalSize: stageSize,
          pixelRatio: 2.25,
          fps: fps,
          showTopHeader: false,
          showTransportBanner: false,
          script: (stage) async {
            // Frame 0: clean 1:1 conversation with recently sent message + Delivered
            await stage.hold(560);

            // Step 1: Long-press outgoing bubble -> blurred Liquid Glass Tapback + Context Menu
            await stage.touchLongPress(
              find.byKey(const Key("message_bubble_c5_m3")),
              holdMs: 520,
              afterMs: 620,
            );
            expect(
              find.byKey(const Key("context_action_undo_send")),
              findsOneWidget,
            );

            // Step 2: Touch-tap "Undo Send" -> menu clears, bubble bursts into blue puff,
            // and row collapses into centered "You unsent a message" notice
            await stage.touchTap(
              find.byKey(const Key("context_action_undo_send")),
              afterMs: 1100,
            );
            expect(controller.messageById("c5_m3")!.isUnsent, isTrue);
            expect(find.text("You unsent a message"), findsOneWidget);

            // Hero hold on the settled unsent notice
            await stage.hold(860);

            // Restore exact Frame 0 state for pixel-exact seamless loop
            controller.restoreThreadSnapshot(initialSnapshot);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            final listView = tester.widget<ListView>(
              find.byKey(const Key("conversation_message_list")),
            );
            listView.controller?.jumpTo(0.0);
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 100));
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 06: Liquid Glass Tapback Bar, Emoji Reaction & Summary Popover (`S06`, `S07`)
      // -----------------------------------------------------------------------
      if (shouldRecord("06")) {
        // Tight iPhone-width stage (400×464 @ 2.25× = exact 900×1044, 0.86:1)
        // framing the group conversation, Liquid Glass Tapback pill + emoji grid
        // morph, animated thought-bubble badges, and S07 Tapback Summary Popover.
        const stageSize = Size(400, 464);
        final controller = _createClip06Controller();
        final initialSnapshot = controller.activeThread;

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/06_tapback_reactions.mp4",
          controller: controller,
          logicalSize: stageSize,
          pixelRatio: 2.25,
          fps: fps,
          showTopHeader: false,
          showTransportBanner: false,
          script: (stage) async {
            // Frame 0: group chat with Elena's tiramisu bubble (2 existing ❤️) + Priya's reply
            await stage.hold(520);

            // Step 1: Long-press Priya's message -> blurred Liquid Glass Tapback bar
            await stage.touchLongPress(
              find.byKey(const Key("message_bubble_c6_m2")),
              holdMs: 540,
              afterMs: 560,
            );
            expect(find.byKey(const Key("tapback_option_love")), findsOneWidget);

            // Step 2: Touch-tap classic Heart Tapback -> thought-bubble badge springs onto bubble
            await stage.touchTap(
              find.byKey(const Key("tapback_option_love")),
              afterMs: 680,
            );
            expect(
              controller.messageById("c6_m2")!.tapbacks.any(
                    (t) => t.kind == TapbackKind.love && t.senderId == currentUserId,
                  ),
              isTrue,
            );

            // Step 3: Long-press Elena's bubble -> open Tapback bar
            await stage.touchLongPress(
              find.byKey(const Key("message_bubble_c6_m1")),
              holdMs: 540,
              afterMs: 520,
            );
            expect(
              find.byKey(const Key("tapback_more_emoji_button")),
              findsOneWidget,
            );

            // Step 4: Touch-tap circular ☺ button -> context menu morphs into Liquid Glass emoji grid
            await stage.touchTap(
              find.byKey(const Key("tapback_more_emoji_button")),
              afterMs: 560,
            );
            expect(
              find.byKey(const Key("tapback_quick_emoji_🔥")),
              findsOneWidget,
            );

            // Step 5: Touch-tap 🔥 emoji -> attaches custom emoji reaction (badge updates to 🔥 3)
            await stage.touchTap(
              find.byKey(const Key("tapback_quick_emoji_🔥")),
              afterMs: 700,
            );
            expect(controller.messageById("c6_m1")!.tapbacks.length, 3);

            // Step 6: Touch-tap the 🔥 3 thought-bubble badge -> S07 Tapback Summary Popover
            await stage.touchTap(
              find.byKey(const Key("tapback_badge_c6_m1")),
              afterMs: 1350,
            );
            expect(
              find.byKey(const Key("tapback_summary_backdrop")),
              findsOneWidget,
            );

            // Step 7: Tap backdrop to smoothly dismiss the summary popover
            await stage.touchTapOffset(
              const Offset(200, 360),
              afterMs: 420,
            );

            // Restore exact Frame 0 state for pixel-exact seamless loop
            controller.restoreThreadSnapshot(initialSnapshot);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            final listView = tester.widget<ListView>(
              find.byKey(const Key("conversation_message_list")),
            );
            listView.controller?.jumpTo(0.0);
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 100));
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 07: Inline Replies, Quoted Preview & Focused Thread View (`S07`)
      // -----------------------------------------------------------------------
      if (shouldRecord("07")) {
        // Tight iPhone-width stage (400×464 @ 2.25× = exact 900×1044, 0.86:1)
        // framing Swipe-to-Reply, Liquid Glass reply banner, curved quoted-reply
        // preview, animated reply counter, and blurred Focused Thread View.
        const stageSize = Size(400, 464);
        final controller = _createClip07Controller();
        final initialSnapshot = controller.activeThread;

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/07_inline_replies.mp4",
          controller: controller,
          logicalSize: stageSize,
          pixelRatio: 2.25,
          fps: fps,
          showTopHeader: false,
          showTransportBanner: false,
          script: (stage) async {
            // Frame 0: group chat with Elena's dinner question ("1 Reply"),
            // Marcus's inline reply with faded quoted preview, and Priya's note
            await stage.hold(520);

            // Step 1: Swipe right on Elena's message -> circular reply indicator
            // triggers Liquid Glass "Replying to Elena" banner above composer
            final elenaBubbleCenter = tester.getCenter(
              find.byKey(const Key("message_bubble_c7_m0")),
            );
            await stage.touchDrag(
              elenaBubbleCenter - const Offset(30, 0),
              elenaBubbleCenter + const Offset(56, 0),
              dragSteps: 12,
              afterMs: 420,
            );
            expect(controller.replyingToMessageId, "c7_m0");
            expect(
              find.byKey(const ValueKey("composer_reply_banner_c7_m0")),
              findsOneWidget,
            );

            // Step 2: Type reply into the SuperEditor composer and send
            await stage.focusAndPlaceCaret(
              stage.document.first.id,
              0,
            );
            await stage.typeText("Count me in — 6:30 works!", framesPerChar: 1);
            await stage.hold(320);

            await stage.touchTap(
              find.byKey(const Key("composer_send_button")),
              afterMs: 740,
            );
            expect(controller.repliesFor("c7_m0").length, 2);
            expect(find.byKey(const Key("reply_count_c7_m0")), findsOneWidget);

            // Step 3: Touch-tap "2 Replies" -> smooth blurred Focused Thread View
            await stage.touchTap(
              find.byKey(const Key("reply_count_c7_m0")),
              afterMs: 1350,
            );
            expect(controller.focusedThreadRootMessageId, "c7_m0");
            expect(find.byKey(const Key("focused_thread_done")), findsOneWidget);

            // Step 4: Touch-tap Liquid Glass "Done" -> smooth dismiss to conversation
            await stage.touchTap(
              find.byKey(const Key("focused_thread_done")),
              afterMs: 480,
            );
            expect(controller.focusedThreadRootMessageId, isNull);

            // Restore exact Frame 0 state for pixel-exact seamless loop
            FocusManager.instance.primaryFocus?.unfocus();
            controller.restoreThreadSnapshot(initialSnapshot);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 450));
            final listView = tester.widget<ListView>(
              find.byKey(const Key("conversation_message_list")),
            );
            listView.controller?.jumpTo(0.0);
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 100));
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 08: Send with Bubble Effect (`Slam` & Scratch-to-Reveal `Invisible Ink`, `S05`)
      // -----------------------------------------------------------------------
      if (shouldRecord("08")) {
        // Tight iPhone-width stage (400×464 @ 2.25× = exact 900×1044, 0.86:1)
        // framing long-press Send -> Send with effect frosted modal -> live Slam
        // preview & impact -> Invisible Ink shimmering cloud -> scratch-to-reveal.
        const stageSize = Size(400, 464);
        final controller = _createClip08Controller();
        final initialSnapshot = controller.activeThread;

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/08_send_with_bubble_effect.mp4",
          controller: controller,
          logicalSize: stageSize,
          pixelRatio: 2.25,
          fps: fps,
          showTopHeader: false,
          showTransportBanner: false,
          script: (stage) async {
            // Frame 0: clean Light Mode conversation waiting for the big reveal
            await stage.hold(460);

            // Step 1: Type dramatic headline and long-press blue Send button
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.typeText("FRONT ROW!!", framesPerChar: 1);
            await stage.hold(180);

            await stage.touchLongPress(
              find.byKey(const Key("composer_send_button")),
              holdMs: 540,
              afterMs: 680,
            );
            expect(find.byKey(const Key("send_with_effect_overlay")), findsOneWidget);

            // Step 2: Touch-tap active blue ↑ on SLAM -> bubble SLAMS into conversation
            await stage.touchTap(
              find.byKey(const Key("bubble_effect_slam")),
              afterMs: 820,
            );
            expect(controller.showSendWithEffectOverlay, isFalse);
            expect(controller.activeThread.messages.last.bubbleEffect, BubbleEffect.slam);

            // Step 3: Type secret VIP detail and long-press Send again
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.typeText("Meet at Gate B — VIP pass!", framesPerChar: 1);
            await stage.hold(180);

            await stage.touchLongPress(
              find.byKey(const Key("composer_send_button")),
              holdMs: 540,
              afterMs: 360,
            );
            expect(find.byKey(const Key("send_with_effect_overlay")), findsOneWidget);

            // Step 4: Select INVISIBLE INK -> live shimmering particle preview
            await stage.touchTap(
              find.byKey(const Key("bubble_effect_invisibleInk")),
              afterMs: 640,
            );

            // Step 5: Tap blue ↑ on INVISIBLE INK to send shimmering hidden bubble
            await stage.touchTap(
              find.byKey(const Key("bubble_effect_invisibleInk")),
              afterMs: 740,
            );
            final inkMsg = controller.activeThread.messages.last;
            expect(inkMsg.bubbleEffect, BubbleEffect.invisibleInk);
            expect(controller.isInvisibleInkRevealed(inkMsg.id), isFalse);

            // Step 6: Scratch left-to-right across the Invisible Ink bubble to burst-reveal
            final inkRect = tester.getRect(
              find.byKey(Key("message_bubble_${inkMsg.id}")),
            );
            await stage.touchDrag(
              Offset(inkRect.left + 22, inkRect.center.dy),
              Offset(inkRect.right - 22, inkRect.center.dy),
              dragSteps: 10,
              afterMs: 880,
            );
            expect(controller.isInvisibleInkRevealed(inkMsg.id), isTrue);

            // Restore exact Frame 0 state for pixel-exact seamless loop
            FocusManager.instance.primaryFocus?.unfocus();
            controller.restoreThreadSnapshot(initialSnapshot);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 450));
            final listView = tester.widget<ListView>(
              find.byKey(const Key("conversation_message_list")),
            );
            listView.controller?.jumpTo(0.0);
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 100));
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 09: Send with Screen Effect (`Balloons` / `Confetti` + `Replay`, `S05`)
      // -----------------------------------------------------------------------
      if (shouldRecord("09")) {
        // Tight iPhone-width stage (400×464 @ 2.25× = exact 900×1044, 0.86:1)
        // framing long-press Send -> Screen tab (live glossy Balloons preview) ->
        // Confetti preview -> Send with Confetti full-screen shower -> Replay Confetti.
        const stageSize = Size(400, 464);
        final controller = _createClip09Controller();
        final initialSnapshot = controller.activeThread;

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/09_send_with_screen_effect.mp4",
          controller: controller,
          logicalSize: stageSize,
          pixelRatio: 2.25,
          fps: fps,
          showTopHeader: false,
          showTransportBanner: false,
          script: (stage) async {
            // Frame 0: clean Light Mode conversation ready for birthday surprise
            await stage.hold(420);

            // Step 1: Type celebratory message and long-press blue Send button
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.typeText("Happy Birthday!!", framesPerChar: 1);
            await stage.hold(160);

            await stage.touchLongPress(
              find.byKey(const Key("composer_send_button")),
              holdMs: 520,
              afterMs: 320,
            );
            expect(find.byKey(const Key("send_with_effect_overlay")), findsOneWidget);

            // Step 2: Tap Screen tab -> smooth pill slide + live 3D Balloons rising
            await stage.touchTap(
              find.byKey(const Key("send_effect_tab_screen")),
              afterMs: 1380,
            );
            expect(find.byKey(const Key("screen_effect_confetti")), findsOneWidget);

            // Step 3: Tap Confetti -> live tumbling 3D Confetti preview across overlay
            await stage.touchTap(
              find.byKey(const Key("screen_effect_confetti")),
              afterMs: 960,
            );

            // Step 4: Tap "Send with Confetti" -> overlay dissolves as full-screen
            // confetti rains across the live conversation and settles cleanly
            await stage.touchTap(
              find.byKey(const Key("send_screen_effect_confirm")),
              afterMs: 2680,
            );
            expect(controller.showSendWithEffectOverlay, isFalse);
            final sentMsg = controller.activeThread.messages.last;
            expect(sentMsg.screenEffect, ScreenEffect.confetti);
            expect(
              find.byKey(Key("replay_screen_effect_${sentMsg.id}")),
              findsOneWidget,
            );

            // Step 5: Touch-tap "Replay Confetti" below the sent bubble to re-trigger
            await stage.touchTap(
              find.byKey(Key("replay_screen_effect_${sentMsg.id}")),
              afterMs: 2480,
            );
            expect(controller.activePlayingScreenEffect, ScreenEffect.none);

            // Restore exact Frame 0 state for pixel-exact seamless loop
            FocusManager.instance.primaryFocus?.unfocus();
            controller.restoreThreadSnapshot(initialSnapshot);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 450));
            final listView = tester.widget<ListView>(
              find.byKey(const Key("conversation_message_list")),
            );
            listView.controller?.jumpTo(0.0);
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 100));
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 10: Send Later Scheduling (`+` Drawer, Docked Cupertino Wheel & Dashed Bubble, `S09`)
      // -----------------------------------------------------------------------
      if (shouldRecord("10")) {
        // Tight iPhone-width stage (400×464 @ 2.25× = exact 900×1044, 0.86:1)
        // framing + Apps Drawer -> Send Later -> docked Cupertino wheel picker +
        // live dashed blue composer strip -> dashed scheduled bubble -> Edit -> Send Now.
        const stageSize = Size(400, 464);
        final controller = _createClip10Controller();
        final initialSnapshot = controller.activeThread;

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/10_send_later_scheduling.mp4",
          controller: controller,
          logicalSize: stageSize,
          pixelRatio: 2.25,
          fps: fps,
          showTopHeader: false,
          showTransportBanner: false,
          script: (stage) async {
            // Frame 0: clean Light Mode conversation before opening + drawer
            await stage.hold(420);

            // Step 1: Touch-tap circular `+` button -> frosted iOS 26 Apps Drawer blurs in
            await stage.touchTap(
              find.byKey(const Key("composer_plus_button")),
              afterMs: 520,
            );
            expect(find.byKey(const Key("plus_item_send_later")), findsOneWidget);

            // Step 2: Tap `Send Later` -> drawer unblurs as docked Cupertino wheel glides up
            // beneath the composer and the dashed blue schedule strip expands inside it
            await stage.touchTap(
              find.byKey(const Key("plus_item_send_later")),
              afterMs: 480,
            );
            expect(find.byKey(const Key("send_later_picker_sheet")), findsOneWidget);
            expect(find.byKey(const Key("composer_send_later_pill")), findsOneWidget);
            final initialScheduledTime = controller.scheduledSendTime;
            expect(initialScheduledTime, isNotNull);

            // Step 3: Spin the Hour wheel on the Cupertino picker -> dashed blue pill updates live
            final pickerRect = tester.getRect(
              find.byKey(const Key("send_later_date_picker")),
            );
            final hourWheelCenter = Offset(
              pickerRect.left + pickerRect.width * 0.56,
              pickerRect.center.dy,
            );
            await stage.touchDrag(
              hourWheelCenter,
              hourWheelCenter + const Offset(0, 68),
              dragSteps: 12,
              afterMs: 420,
            );
            expect(controller.scheduledSendTime, isNot(initialScheduledTime));

            // Step 4: Type scheduled message right below the dashed blue pill while picker stays docked
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.typeText("Good morning! Heading to Gate 14", framesPerChar: 1);
            await stage.hold(440);

            // Step 5: Tap pale-blue ↑ Send button -> picker closes smoothly and
            // message lands in a dashed light-blue scheduled bubble under "Send Later"
            await stage.touchTap(
              find.byKey(const Key("composer_send_button")),
              afterMs: 920,
            );
            final scheduledMsg = controller.activeThread.messages.last;
            expect(scheduledMsg.isScheduled, isTrue);
            expect(
              find.byKey(Key("edit_scheduled_${scheduledMsg.id}")),
              findsOneWidget,
            );

            // Step 6: Touch-tap blue `Edit` above the dashed scheduled bubble -> Action Sheet
            await stage.touchTap(
              find.byKey(Key("edit_scheduled_${scheduledMsg.id}")),
              afterMs: 680,
            );
            expect(find.byKey(const Key("scheduled_action_send_now")), findsOneWidget);

            // Step 7: Tap "Send Message Now" -> header glides away and dashed bubble
            // smoothly morphs into a solid blue delivered iMessage bubble
            await stage.touchTap(
              find.byKey(const Key("scheduled_action_send_now")),
              afterMs: 920,
            );
            expect(controller.activeThread.messages.last.isScheduled, isFalse);

            // Restore exact Frame 0 state for pixel-exact seamless loop
            FocusManager.instance.primaryFocus?.unfocus();
            controller.restoreThreadSnapshot(initialSnapshot);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 450));
            final listView = tester.widget<ListView>(
              find.byKey(const Key("conversation_message_list")),
            );
            listView.controller?.jumpTo(0.0);
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 100));
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 11: Interactive Group Polls (Create, Live Voting & Add Choice, `S10`)
      // -----------------------------------------------------------------------
      if (shouldRecord("11")) {
        // Tight iPhone-width stage (400×464 @ 2.25× = exact 900×1044, 0.86:1)
        // framing + Apps Drawer -> Polls -> Create Poll sheet -> live vote tapping +
        // teammate voter avatars widening pills -> inline Add Choice.
        const stageSize = Size(400, 464);
        final controller = _createClip11Controller();
        final initialSnapshot = controller.activeThread;

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/11_interactive_group_polls.mp4",
          controller: controller,
          logicalSize: stageSize,
          pixelRatio: 2.25,
          fps: fps,
          showTopHeader: false,
          showTransportBanner: false,
          script: (stage) async {
            // Frame 0: clean Light Mode group chat before opening + drawer
            await stage.hold(420);

            // Step 1: Touch-tap `+` button -> frosted iOS 26 Apps Drawer blurs in
            await stage.touchTap(
              find.byKey(const Key("composer_plus_button")),
              afterMs: 480,
            );
            expect(find.byKey(const Key("plus_item_polls")), findsOneWidget);

            // Step 2: Tap `Polls` -> drawer transitions smoothly to Create Poll sheet
            await stage.touchTap(
              find.byKey(const Key("plus_item_polls")),
              afterMs: 460,
            );
            expect(find.byKey(const Key("poll_question_field")), findsOneWidget);

            // Step 3: Fill question + 3 choices character by character; watch
            // Send Poll smoothly illuminate once 2 choices are entered
            await stage.typeCupertinoField(
              find.byKey(const Key("poll_question_field")),
              "Dinner Saturday?",
              framesPerChar: 1,
            );
            await stage.typeCupertinoField(
              find.byKey(const Key("poll_choice_field_0")),
              "Ramen Nagi",
              framesPerChar: 1,
            );
            await stage.typeCupertinoField(
              find.byKey(const Key("poll_choice_field_1")),
              "Nopa",
              framesPerChar: 1,
            );
            await stage.typeCupertinoField(
              find.byKey(const Key("poll_choice_field_2")),
              "Tartine",
              framesPerChar: 1,
            );
            await stage.hold(280);

            // Step 4: Tap `Send Poll` -> sheet closes as blue question bubble +
            // stacked cream poll pills & Add Choice animate into the chat
            await stage.touchTap(
              find.byKey(const Key("poll_send_button")),
              afterMs: 680,
            );
            final pollMsg = controller.activeThread.messages.last;
            expect(pollMsg.poll, isNotNull);
            final options = pollMsg.poll!.options;
            expect(options, hasLength(3));

            // Step 5: Touch-tap `Ramen Nagi` to cast our vote -> pill smoothly fills
            // warm amber, ink turns white, hollow ring fades out, and pill widens
            await stage.touchTap(
              find.byKey(Key("poll_option_${options[0].id}")),
              afterMs: 560,
            );

            // Step 6: Live teammate votes roll in -> overlapping voter avatars stack
            // and pills dynamically widen to reflect vote share (matching S10)
            controller.castPollVoteAs(pollMsg.id, options[1].id, "elena");
            await stage.recordAnimation(320);
            controller.castPollVoteAs(pollMsg.id, options[1].id, "priya");
            await stage.recordAnimation(340);
            controller.castPollVoteAs(pollMsg.id, options[0].id, "jordan");
            await stage.recordAnimation(420);

            // Step 7: Touch-tap `Add Choice` below the poll -> inline cream input
            // smoothly expands, type "Burma Superstar", and tap checkmark to append
            await stage.touchTap(
              find.byKey(Key("poll_add_choice_button_${pollMsg.id}")),
              afterMs: 360,
            );
            expect(
              find.byKey(Key("poll_add_choice_input_${pollMsg.id}")),
              findsOneWidget,
            );
            await stage.typeCupertinoField(
              find.byKey(Key("poll_add_choice_input_${pollMsg.id}")),
              "Burma Superstar",
              tapFirst: false,
              framesPerChar: 1,
            );
            await stage.hold(220);

            await stage.touchTap(
              find.byKey(Key("poll_add_choice_submit_${pollMsg.id}")),
              afterMs: 1080,
            );
            expect(
              controller.messageById(pollMsg.id)!.poll!.options,
              hasLength(4),
            );

            // Restore exact Frame 0 state for pixel-exact seamless loop
            FocusManager.instance.primaryFocus?.unfocus();
            controller.restoreThreadSnapshot(initialSnapshot);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 450));
            final listView = tester.widget<ListView>(
              find.byKey(const Key("conversation_message_list")),
            );
            listView.controller?.jumpTo(0.0);
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 100));
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 12: Photo Attachments, Multi-Photo Stack & Full-Screen Lightbox (S08)
      // -----------------------------------------------------------------------
      if (shouldRecord("12")) {
        const stageSize = Size(400, 464);
        final controller = _createClip12Controller();
        final initialSnapshot = controller.activeThread;

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/12_photo_attachments.mp4",
          controller: controller,
          logicalSize: stageSize,
          pixelRatio: 2.25,
          fps: fps,
          showTopHeader: false,
          showTransportBanner: false,
          script: (stage) async {
            // Frame 0: Clean 1:1 thread on Light canvas, composer unfocused
            await stage.hold(420);

            // Step 1: Touch-tap `+` -> frosted Plus Apps drawer glides open
            await stage.touchTap(
              find.byKey(const Key("composer_plus_button")),
              afterMs: 420,
            );

            // Step 2: Touch-tap `Photos` -> curated 3x2 scenic photo grid opens
            await stage.touchTap(
              find.byKey(const Key("plus_item_photos")),
              afterMs: 460,
            );

            // Step 3: Select 2 scenic photos (numbered badges 1 & 2 + Add (2) pill)
            await stage.touchTap(
              find.byKey(const Key("photo_pick_photo_coastal")),
              afterMs: 360,
            );
            await stage.touchTap(
              find.byKey(const Key("photo_pick_photo_yosemite")),
              afterMs: 420,
            );

            // Step 4: Tap `Add (2)` -> sheet closes smoothly, composer shows staged strip
            await stage.touchTap(
              find.byKey(const Key("photo_picker_done")),
              afterMs: 560,
            );
            expect(controller.stagedPhotos, hasLength(2));

            // Step 5: Focus composer and type a caption alongside the 2 staged photos
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.typeText(
              "Golden hour along Highway 1!",
              framesPerChar: 1,
            );
            await stage.hold(240);

            // Step 6: Tap blue `↑` Send -> staged strip collapses & fanned 2-photo stack
            // + blue caption bubble glide cleanly into the transcript
            await stage.touchTap(
              find.byKey(const Key("composer_send_button")),
              afterMs: 920,
            );
            expect(controller.activeThread.messages.last.photos, hasLength(2));

            // Step 7: Touch-tap top photo card -> blurred full-screen Lightbox opens
            await stage.touchTap(
              find.byKey(const Key("photo_stack_top_photo_coastal")),
              afterMs: 1120,
            );
            expect(find.byKey(const Key("photo_lightbox_close")), findsOneWidget);

            // Step 8: Touch-tap `×` -> Lightbox smoothly dismisses back to transcript
            await stage.touchTap(
              find.byKey(const Key("photo_lightbox_close")),
              afterMs: 740,
            );

            // Restore exact Frame 0 state for pixel-exact seamless loop
            FocusManager.instance.primaryFocus?.unfocus();
            controller.restoreThreadSnapshot(initialSnapshot);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 450));
            final listView = tester.widget<ListView>(
              find.byKey(const Key("conversation_message_list")),
            );
            listView.controller?.jumpTo(0.0);
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 100));
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 13: Audio Voice Messages & Interactive Waveform Playback (S07)
      // -----------------------------------------------------------------------
      if (shouldRecord("13")) {
        const stageSize = Size(400, 464);
        final controller = _createClip13Controller();
        final initialSnapshot = controller.activeThread;

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/13_audio_voice_messages.mp4",
          controller: controller,
          logicalSize: stageSize,
          pixelRatio: 2.25,
          fps: fps,
          showTopHeader: false,
          showTransportBanner: false,
          script: (stage) async {
            // Frame 0: Clean 1:1 thread on Light canvas, composer unfocused
            await stage.hold(420);

            // Step 1: Touch-tap `+` -> frosted Plus Apps drawer glides open
            await stage.touchTap(
              find.byKey(const Key("composer_plus_button")),
              afterMs: 400,
            );

            // Step 2: Touch-tap `Audio` -> drawer dismisses as composer pill
            // smoothly morphs into the vibrant red iOS 26 live recording capsule
            await stage.touchTap(
              find.byKey(const Key("plus_item_audio")),
              afterMs: 360,
            );

            // Step 3: Record ~1.8s of live scrolling waveform & ticking timer
            await stage.recordAnimation(1800);

            // Step 4: Touch-tap white `↑` Send -> composer morphs back cleanly &
            // blue audio waveform bubble with live speech transcript glides in
            await stage.touchTap(
              find.byKey(const Key("audio_record_send")),
              afterMs: 720,
            );
            final audioMsg = controller.activeThread.messages.last;
            expect(audioMsg.audio, isNotNull);

            // Step 5: Touch-tap Play -> white highlight sweeps continuously across
            // the waveform while countdown ticks down
            await stage.touchTap(
              find.byKey(Key("audio_play_${audioMsg.id}")),
              afterMs: 1320,
            );

            // Step 6: Interactive scrub — tap near 72% along the waveform track
            // and watch playback finish smoothly and reset back to Play
            final waveformFinder =
                find.byKey(Key("audio_waveform_${audioMsg.id}"));
            expect(waveformFinder, findsOneWidget);
            final waveRect = tester.getRect(waveformFinder);
            await stage.touchTapOffset(
              Offset(waveRect.left + waveRect.width * 0.72, waveRect.center.dy),
              afterMs: 1220,
            );

            await stage.hold(360);

            // Restore exact Frame 0 state for pixel-exact seamless loop
            FocusManager.instance.primaryFocus?.unfocus();
            controller.restoreThreadSnapshot(initialSnapshot);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 450));
            final listView = tester.widget<ListView>(
              find.byKey(const Key("conversation_message_list")),
            );
            listView.controller?.jumpTo(0.0);
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 100));
            await stage.captureFrame(repeat: 2);
          },
        );
      }

      // -----------------------------------------------------------------------
      // Clip 14: iOS 26 Conversation Backgrounds & Frosted Incoming Bubbles (S11)
      // -----------------------------------------------------------------------
      if (shouldRecord("14")) {
        const stageSize = Size(400, 464);
        final controller = _createClip14Controller();
        final initialSnapshot = controller.activeThread;

        await _recordConversationDemo(
          tester: tester,
          outputPath: "${outDir.path}/14_conversation_backgrounds.mp4",
          controller: controller,
          logicalSize: stageSize,
          pixelRatio: 2.25,
          fps: fps,
          showTopHeader: false,
          showTransportBanner: false,
          script: (stage) async {
            // Frame 0: crisp Light Mode canvas with incoming + outgoing bubbles
            await stage.hold(420);

            // Tap `+` button → frosted Plus Apps Drawer opens
            await stage.touchTap(
              find.byKey(const Key("composer_plus_button")),
              afterMs: 420,
            );

            // Tap `Backgrounds` row → Details & Backgrounds sheet glides up
            await stage.touchTap(
              find.byKey(const Key("plus_item_backgrounds")),
              afterMs: 460,
            );

            // Tap `Sunset` → live canvas crossfades to Sunset & incoming bubbles frost
            await stage.touchTap(
              find.byKey(const Key("background_option_sunset")),
              afterMs: 740,
            );

            // Tap `Aurora` → live canvas crossfades to deep northern lights Aurora
            await stage.touchTap(
              find.byKey(const Key("background_option_aurora")),
              afterMs: 780,
            );

            // Close sheet → reveal full-bleed Aurora canvas, frosted bubbles & glass composer
            await stage.touchTap(
              find.byKey(const Key("details_sheet_close")),
              afterMs: 620,
            );

            // Tap composer pill & send a live reply over the Aurora background
            await stage.touchTap(
              find.text("iMessage"),
              afterMs: 140,
            );
            await stage.focusAndPlaceCaret(stage.document.first.id, 0);
            await stage.ensureCaretVisibleAndOpaque();
            await stage.typeText("Aurora looks unreal!", framesPerChar: 1);
            await stage.hold(160);
            await stage.touchTap(
              find.byKey(const Key("composer_send_button")),
              afterMs: 820,
            );

            // Restore exact Frame 0 state for pixel-exact seamless loop
            FocusManager.instance.primaryFocus?.unfocus();
            controller.restoreThreadSnapshot(initialSnapshot);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 520));
            final listView = tester.widget<ListView>(
              find.byKey(const Key("conversation_message_list")),
            );
            listView.controller?.jumpTo(0.0);
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump(const Duration(milliseconds: 100));
            await stage.captureFrame(repeat: 2);
          },
        );
      }
    },
  );
}

// =============================================================================
// Focused Demo Thread Builders
// =============================================================================

MessagesController _createClip01Controller() {
  final now = DateTime.now();
  const ashley = ChatParticipant(
    id: "ashley",
    fullName: "Ashley Kim",
    shortName: "Ashley",
    initials: "AK",
    avatarColor: Color(0xFF8B99AF),
  );
  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Matt",
    shortName: "Matt",
    initials: "MC",
    avatarColor: Color(0xFF0088FF),
    isMe: true,
  );

  final thread = ConversationThread(
    id: "demo_clip01",
    title: "Ashley",
    transport: MessageTransport.iMessage,
    participants: const [ashley, me],
    messages: [
      ChatMessage(
        id: "c1_m1",
        senderId: "ashley",
        sentAt: now.subtract(const Duration(minutes: 6)),
        text: AttributedText("Just wrapped the final App Store screenshots!"),
      ),
      ChatMessage(
        id: "c1_m2",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(minutes: 4)),
        text: AttributedText("Awesome — looks super clean."),
        deliveryStatus: DeliveryStatus.read,
      ),
      ChatMessage(
        id: "c1_m3",
        senderId: "ashley",
        sentAt: now.subtract(const Duration(minutes: 1)),
        text: AttributedText("Quick check — what date should I put in the release note?"),
      ),
    ],
  );

  return MessagesController(initialThreads: [thread], initialThreadId: thread.id);
}

MessagesController _createClip02Controller() {
  final now = DateTime.now();
  const ashley = ChatParticipant(
    id: "ashley",
    fullName: "Ashley Kim",
    shortName: "Ashley",
    initials: "AK",
    avatarColor: Color(0xFF8B99AF),
  );
  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Matt",
    shortName: "Matt",
    initials: "MC",
    avatarColor: Color(0xFF0088FF),
    isMe: true,
  );

  final thread = ConversationThread(
    id: "demo_clip02",
    title: "Ashley",
    transport: MessageTransport.iMessage,
    participants: const [ashley, me],
    messages: [
      ChatMessage(
        id: "c2_m1",
        senderId: "ashley",
        sentAt: now.subtract(const Duration(minutes: 5)),
        text: AttributedText("Did the flight upgrade actually clear?!"),
      ),
      ChatMessage(
        id: "c2_m2",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(minutes: 3)),
        text: AttributedText("Refreshing the boarding pass right now..."),
        deliveryStatus: DeliveryStatus.read,
      ),
      ChatMessage(
        id: "c2_m3",
        senderId: "ashley",
        sentAt: now.subtract(const Duration(minutes: 1)),
        text: AttributedText("Tell me it went through 🤞"),
      ),
    ],
  );

  return MessagesController(initialThreads: [thread], initialThreadId: thread.id);
}

MessagesController _createClip03Controller() {
  final now = DateTime.now();
  const marcus = ChatParticipant(
    id: "marcus",
    fullName: "Marcus Chen",
    shortName: "Marcus",
    initials: "MC",
    avatarColor: Color(0xFF4F8FF7),
  );
  const elena = ChatParticipant(
    id: "elena",
    fullName: "Elena Vance",
    shortName: "Elena",
    initials: "EV",
    avatarColor: Color(0xFF8C6EF2),
  );
  const priya = ChatParticipant(
    id: "priya",
    fullName: "Priya Patel",
    shortName: "Priya",
    initials: "PP",
    avatarColor: Color(0xFF39B56A),
  );
  const jordan = ChatParticipant(
    id: "jordan",
    fullName: "Jordan Brooks",
    shortName: "Jordan",
    initials: "JB",
    avatarColor: Color(0xFFE8873E),
  );
  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Matt",
    shortName: "Matt",
    initials: "MC",
    avatarColor: Color(0xFF0088FF),
    isMe: true,
  );

  final thread = ConversationThread(
    id: "demo_clip03",
    title: "Weekend Crew",
    transport: MessageTransport.iMessage,
    participants: const [marcus, elena, priya, jordan, me],
    messages: [
      ChatMessage(
        id: "c3_m1",
        senderId: "priya",
        sentAt: now.subtract(const Duration(minutes: 6)),
        text: AttributedText("Rooftop is all set for 7pm!"),
      ),
      ChatMessage(
        id: "c3_m2",
        senderId: "jordan",
        sentAt: now.subtract(const Duration(minutes: 2)),
        text: AttributedText("Bringing sparkling water and chips."),
      ),
    ],
  );

  return MessagesController(initialThreads: [thread], initialThreadId: thread.id);
}

MessagesController _createClip04Controller() {
  final now = DateTime.now();
  const ashley = ChatParticipant(
    id: "ashley",
    fullName: "Ashley Kim",
    shortName: "Ashley",
    initials: "AK",
    avatarColor: Color(0xFF8B99AF),
  );
  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Matt",
    shortName: "Matt",
    initials: "MC",
    avatarColor: Color(0xFF0088FF),
    isMe: true,
  );

  final thread = ConversationThread(
    id: "demo_clip04",
    title: "Ashley",
    transport: MessageTransport.iMessage,
    participants: const [ashley, me],
    messages: [
      ChatMessage(
        id: "c4_m0",
        senderId: "ashley",
        sentAt: now.subtract(const Duration(minutes: 14)),
        text: AttributedText("Did your flight make it in on time?"),
      ),
      ChatMessage(
        id: "c4_m1",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(minutes: 10)),
        text: AttributedText("Just landed! Heading to grab my bag."),
        deliveryStatus: DeliveryStatus.read,
      ),
      ChatMessage(
        id: "c4_m1b",
        senderId: "ashley",
        sentAt: now.subtract(const Duration(minutes: 4)),
        text: AttributedText("Nice! Are we still on for dinner tonight?"),
      ),
      ChatMessage(
        id: "c4_m2",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(minutes: 1)),
        text: applyDataDetectors(
          AttributedText("See you at 6pm — hope your hungry!"),
        ),
        deliveryStatus: DeliveryStatus.delivered,
      ),
    ],
  );

  return MessagesController(initialThreads: [thread], initialThreadId: thread.id);
}

MessagesController _createClip05Controller() {
  final now = DateTime.now();
  const ashley = ChatParticipant(
    id: "ashley",
    fullName: "Ashley Kim",
    shortName: "Ashley",
    initials: "AK",
    avatarColor: Color(0xFF8B99AF),
  );
  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Matt",
    shortName: "Matt",
    initials: "MC",
    avatarColor: Color(0xFF0088FF),
    isMe: true,
  );

  final thread = ConversationThread(
    id: "demo_clip05",
    title: "Ashley",
    transport: MessageTransport.iMessage,
    participants: const [ashley, me],
    messages: [
      ChatMessage(
        id: "c5_m0",
        senderId: "ashley",
        sentAt: now.subtract(const Duration(minutes: 12)),
        text: AttributedText("On my way! Need anything from the store?"),
      ),
      ChatMessage(
        id: "c5_m1",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(minutes: 9)),
        text: AttributedText("Sparkling water would be amazing, thanks!"),
        deliveryStatus: DeliveryStatus.read,
      ),
      ChatMessage(
        id: "c5_m2",
        senderId: "ashley",
        sentAt: now.subtract(const Duration(minutes: 4)),
        text: AttributedText("Got it. See you in ten!"),
      ),
      ChatMessage(
        id: "c5_m3",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(seconds: 25)),
        text: AttributedText("Oops — wrong chat, meant to text Sam!"),
        deliveryStatus: DeliveryStatus.delivered,
      ),
    ],
  );

  return MessagesController(initialThreads: [thread], initialThreadId: thread.id);
}

MessagesController _createClip06Controller() {
  final now = DateTime.now();
  const marcus = ChatParticipant(
    id: "marcus",
    fullName: "Marcus Chen",
    shortName: "Marcus",
    initials: "MC",
    avatarColor: Color(0xFF4F8FF7),
  );
  const elena = ChatParticipant(
    id: "elena",
    fullName: "Elena Vance",
    shortName: "Elena",
    initials: "EV",
    avatarColor: Color(0xFF8C6EF2),
  );
  const priya = ChatParticipant(
    id: "priya",
    fullName: "Priya Patel",
    shortName: "Priya",
    initials: "PP",
    avatarColor: Color(0xFF39B56A),
  );
  const jordan = ChatParticipant(
    id: "jordan",
    fullName: "Jordan Brooks",
    shortName: "Jordan",
    initials: "JB",
    avatarColor: Color(0xFFE8873E),
  );
  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Matt",
    shortName: "Matt",
    initials: "MC",
    avatarColor: Color(0xFF0088FF),
    isMe: true,
  );

  final thread = ConversationThread(
    id: "demo_clip06",
    title: "Weekend Crew",
    transport: MessageTransport.iMessage,
    participants: const [marcus, elena, priya, jordan, me],
    messages: [
      ChatMessage(
        id: "c6_m0",
        senderId: "marcus",
        sentAt: now.subtract(const Duration(minutes: 10)),
        text: AttributedText("Rooftop patio is booked for Saturday at 7!"),
        tapbacks: const [
          TapbackReaction(senderId: "jordan", kind: TapbackKind.like),
        ],
      ),
      ChatMessage(
        id: "c6_m1",
        senderId: "elena",
        sentAt: now.subtract(const Duration(minutes: 5)),
        text: AttributedText("I'm bringing homemade tiramisu for everyone!"),
        tapbacks: const [
          TapbackReaction(senderId: "jordan", kind: TapbackKind.love),
          TapbackReaction(senderId: "priya", kind: TapbackKind.love),
        ],
      ),
      ChatMessage(
        id: "c6_m2",
        senderId: "priya",
        sentAt: now.subtract(const Duration(minutes: 2)),
        text: AttributedText("Best news all week — save me two slices!"),
      ),
    ],
  );

  return MessagesController(initialThreads: [thread], initialThreadId: thread.id);
}

MessagesController _createClip07Controller() {
  final now = DateTime.now();
  const elena = ChatParticipant(
    id: "elena",
    fullName: "Elena Vance",
    shortName: "Elena",
    initials: "EV",
    avatarColor: Color(0xFF8C6EF2),
  );
  const marcus = ChatParticipant(
    id: "marcus",
    fullName: "Marcus Chen",
    shortName: "Marcus",
    initials: "MC",
    avatarColor: Color(0xFF4F8FF7),
  );
  const priya = ChatParticipant(
    id: "priya",
    fullName: "Priya Patel",
    shortName: "Priya",
    initials: "PP",
    avatarColor: Color(0xFF39B56A),
  );
  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Matt",
    shortName: "Matt",
    initials: "MC",
    avatarColor: Color(0xFF0088FF),
    isMe: true,
  );

  final thread = ConversationThread(
    id: "demo_clip07",
    title: "Weekend Crew",
    transport: MessageTransport.iMessage,
    participants: const [elena, marcus, priya, me],
    messages: [
      ChatMessage(
        id: "c7_m0",
        senderId: "elena",
        sentAt: now.subtract(const Duration(minutes: 8)),
        text: AttributedText("Anyone free for dinner Friday?"),
      ),
      ChatMessage(
        id: "c7_m1",
        senderId: "marcus",
        sentAt: now.subtract(const Duration(minutes: 5)),
        text: AttributedText("Yeah! I am, after 6"),
        replyToMessageId: "c7_m0",
      ),
      ChatMessage(
        id: "c7_m2",
        senderId: "priya",
        sentAt: now.subtract(const Duration(minutes: 2)),
        text: AttributedText("Should we try the new ramen spot?"),
      ),
    ],
  );

  return MessagesController(initialThreads: [thread], initialThreadId: thread.id);
}

MessagesController _createClip08Controller() {
  final now = DateTime.now();
  const ashley = ChatParticipant(
    id: "ashley",
    fullName: "Ashley Kim",
    shortName: "Ashley",
    initials: "AK",
    avatarColor: Color(0xFF8B99AF),
  );
  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Matt",
    shortName: "Matt",
    initials: "MC",
    avatarColor: Color(0xFF0088FF),
    isMe: true,
  );

  final thread = ConversationThread(
    id: "demo_clip08",
    title: "Ashley",
    transport: MessageTransport.iMessage,
    participants: const [ashley, me],
    messages: [
      ChatMessage(
        id: "c8_m0",
        senderId: "ashley",
        sentAt: now.subtract(const Duration(minutes: 4)),
        text: AttributedText("Wait — did we actually get concert tickets?!"),
      ),
      ChatMessage(
        id: "c8_m1",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(minutes: 2)),
        text: AttributedText("Even better — brace yourself"),
        deliveryStatus: DeliveryStatus.read,
      ),
    ],
  );

  return MessagesController(initialThreads: [thread], initialThreadId: thread.id);
}

MessagesController _createClip09Controller() {
  final now = DateTime.now();
  const elena = ChatParticipant(
    id: "elena",
    fullName: "Elena Vance",
    shortName: "Elena",
    initials: "EV",
    avatarColor: Color(0xFF8C6EF2),
  );
  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Matt",
    shortName: "Matt",
    initials: "MC",
    avatarColor: Color(0xFF0088FF),
    isMe: true,
  );

  final thread = ConversationThread(
    id: "demo_clip09",
    title: "Elena",
    transport: MessageTransport.iMessage,
    participants: const [elena, me],
    messages: [
      ChatMessage(
        id: "c9_m_intro",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(minutes: 8)),
        text: AttributedText("Head downstairs whenever you're ready!"),
        deliveryStatus: DeliveryStatus.read,
      ),
      ChatMessage(
        id: "c9_m0",
        senderId: "elena",
        sentAt: now.subtract(const Duration(minutes: 5)),
        text: AttributedText("Wait — did you actually plan a surprise party?!"),
      ),
      ChatMessage(
        id: "c9_m1",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(minutes: 2)),
        text: AttributedText("You'll have to see for yourself"),
        deliveryStatus: DeliveryStatus.read,
      ),
    ],
  );

  return MessagesController(initialThreads: [thread], initialThreadId: thread.id);
}

MessagesController _createClip10Controller() {
  final now = DateTime.now();
  const jordan = ChatParticipant(
    id: "jordan",
    fullName: "Jordan Brooks",
    shortName: "Jordan",
    initials: "JB",
    avatarColor: Color(0xFFE8873E),
  );
  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Matt",
    shortName: "Matt",
    initials: "MC",
    avatarColor: Color(0xFF0088FF),
    isMe: true,
  );

  final thread = ConversationThread(
    id: "demo_clip10",
    title: "Jordan",
    transport: MessageTransport.iMessage,
    participants: const [jordan, me],
    messages: [
      ChatMessage(
        id: "c10_m0",
        senderId: "jordan",
        sentAt: now.subtract(const Duration(minutes: 9)),
        text: AttributedText("Don't forget your early flight tomorrow!"),
      ),
      ChatMessage(
        id: "c10_m1",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(minutes: 6)),
        text: AttributedText("Alarm is set for 5:30 AM — I'll text you at the gate"),
        deliveryStatus: DeliveryStatus.read,
      ),
      ChatMessage(
        id: "c10_m2",
        senderId: "jordan",
        sentAt: now.subtract(const Duration(minutes: 3)),
        text: AttributedText("Safe travels! Text me when you board"),
      ),
    ],
  );

  return MessagesController(initialThreads: [thread], initialThreadId: thread.id);
}

MessagesController _createClip11Controller() {
  final now = DateTime.now();
  const elena = ChatParticipant(
    id: "elena",
    fullName: "Elena Vance",
    shortName: "Elena",
    initials: "EV",
    avatarColor: Color(0xFF8C6EF2),
  );
  const jordan = ChatParticipant(
    id: "jordan",
    fullName: "Jordan Brooks",
    shortName: "Jordan",
    initials: "JB",
    avatarColor: Color(0xFF1BA99E),
  );
  const priya = ChatParticipant(
    id: "priya",
    fullName: "Priya Patel",
    shortName: "Priya",
    initials: "PP",
    avatarColor: Color(0xFF39B56A),
  );
  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Matt",
    shortName: "Matt",
    initials: "MC",
    avatarColor: Color(0xFF0088FF),
    isMe: true,
  );

  final thread = ConversationThread(
    id: "demo_clip11",
    title: "Weekend Crew",
    transport: MessageTransport.iMessage,
    participants: const [elena, jordan, priya, me],
    messages: [
      ChatMessage(
        id: "c11_m0",
        senderId: "elena",
        sentAt: now.subtract(const Duration(minutes: 9)),
        text: AttributedText("Saturday dinner crew — any cravings yet?"),
      ),
      ChatMessage(
        id: "c11_m1",
        senderId: "jordan",
        sentAt: now.subtract(const Duration(minutes: 6)),
        text: AttributedText("Honestly down for anything, too many good spots"),
      ),
      ChatMessage(
        id: "c11_m2",
        senderId: "priya",
        sentAt: now.subtract(const Duration(minutes: 2)),
        text: AttributedText("Someone narrow this down before we starve"),
      ),
    ],
  );

  return MessagesController(initialThreads: [thread], initialThreadId: thread.id);
}

MessagesController _createClip12Controller() {
  final now = DateTime.now();
  const elena = ChatParticipant(
    id: "elena",
    fullName: "Elena Vance",
    shortName: "Elena",
    initials: "EV",
    avatarColor: Color(0xFF8C6EF2),
  );
  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Matt",
    shortName: "Matt",
    initials: "MC",
    avatarColor: Color(0xFF0088FF),
    isMe: true,
  );

  final thread = ConversationThread(
    id: "demo_clip12",
    title: "Elena",
    transport: MessageTransport.iMessage,
    participants: const [elena, me],
    messages: [
      ChatMessage(
        id: "c12_m0",
        senderId: "elena",
        sentAt: now.subtract(const Duration(minutes: 7)),
        text: AttributedText("How's the Pacific Coast Highway drive looking?"),
      ),
      ChatMessage(
        id: "c12_m1",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(minutes: 4)),
        text: AttributedText("Just pulled off near Bixby Bridge — wait till you see this"),
        deliveryStatus: DeliveryStatus.read,
      ),
      ChatMessage(
        id: "c12_m2",
        senderId: "elena",
        sentAt: now.subtract(const Duration(minutes: 2)),
        text: AttributedText("Send pics!! I'm stuck at my desk"),
      ),
    ],
  );

  return MessagesController(initialThreads: [thread], initialThreadId: thread.id);
}

MessagesController _createClip13Controller() {
  final now = DateTime.now();
  const elena = ChatParticipant(
    id: "elena",
    fullName: "Elena Vance",
    shortName: "Elena",
    initials: "EV",
    avatarColor: Color(0xFF8C6EF2),
  );
  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Matt",
    shortName: "Matt",
    initials: "MC",
    avatarColor: Color(0xFF0088FF),
    isMe: true,
  );

  final thread = ConversationThread(
    id: "demo_clip13",
    title: "Elena",
    transport: MessageTransport.iMessage,
    participants: const [elena, me],
    messages: [
      ChatMessage(
        id: "c13_m0",
        senderId: "elena",
        sentAt: now.subtract(const Duration(minutes: 6)),
        text: AttributedText("Heading to the cafe now — should I grab your usual?"),
      ),
      ChatMessage(
        id: "c13_m1",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(minutes: 4)),
        text: AttributedText("Yes please! Iced oat cortado"),
        deliveryStatus: DeliveryStatus.read,
      ),
      ChatMessage(
        id: "c13_m2",
        senderId: "elena",
        sentAt: now.subtract(const Duration(minutes: 1)),
        text: AttributedText("Got it! What time are you leaving?"),
      ),
    ],
  );

  return MessagesController(initialThreads: [thread], initialThreadId: thread.id)
    ..nextRecordedAudioTranscript =
        "Just stepping out now — I'll meet you on the patio in five minutes!";
}

MessagesController _createClip14Controller() {
  final now = DateTime.now();
  const elena = ChatParticipant(
    id: "elena",
    fullName: "Elena Vance",
    shortName: "Elena",
    initials: "EV",
    avatarColor: Color(0xFFA855F7),
  );
  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Matt",
    shortName: "Matt",
    initials: "MC",
    avatarColor: Color(0xFF0088FF),
    isMe: true,
  );

  final thread = ConversationThread(
    id: "demo_clip14",
    title: "Elena",
    transport: MessageTransport.iMessage,
    participants: const [elena, me],
    messages: [
      ChatMessage(
        id: "c14_m1",
        senderId: "elena",
        sentAt: now.subtract(const Duration(minutes: 6)),
        text: AttributedText("Still obsessed with those Big Sur sunset photos"),
      ),
      ChatMessage(
        id: "c14_m2",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(minutes: 4)),
        text: AttributedText("Right?! Let's match the chat vibe"),
        deliveryStatus: DeliveryStatus.read,
      ),
      ChatMessage(
        id: "c14_m3",
        senderId: "elena",
        sentAt: now.subtract(const Duration(minutes: 1)),
        text: AttributedText("Try one of the new iOS 26 backgrounds!"),
      ),
    ],
  );

  return MessagesController(initialThreads: [thread], initialThreadId: thread.id);
}

// =============================================================================
// Stage Runner & Deterministic Video Driver
// =============================================================================

ThemeData _buildDemoTheme(Brightness brightness) {
  final palette =
      brightness == Brightness.dark ? MessagesPalette.dark : MessagesPalette.light;
  return ThemeData(
    brightness: brightness,
    fontFamily: "Roboto",
    fontFamilyFallback: MessagesTypography.fontFallback,
    scaffoldBackgroundColor: palette.canvasBackground,
    colorScheme: brightness == Brightness.dark
        ? ColorScheme.dark(
            primary: palette.sendButtonBlue,
            surface: palette.canvasBackground,
          )
        : ColorScheme.light(
            primary: palette.sendButtonBlue,
            surface: palette.canvasBackground,
          ),
    useMaterial3: true,
  );
}

Future<void> _recordConversationDemo({
  required WidgetTester tester,
  required String outputPath,
  required MessagesController controller,
  required Size logicalSize,
  required double pixelRatio,
  required int fps,
  int? outputWidth,
  bool showTopHeader = true,
  bool showTransportBanner = true,
  Brightness brightness = Brightness.light,
  required Future<void> Function(_IosMessengerDemoStage stage) script,
}) async {
  final boundaryKey = GlobalKey();
  final touchNotifier = ValueNotifier<_TouchIndicatorState>(
    const _TouchIndicatorState.hidden(),
  );

  await tester.binding.setSurfaceSize(logicalSize);
  tester.view.devicePixelRatio = 1.0;

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      scrollBehavior: const MaterialScrollBehavior().copyWith(scrollbars: false),
      themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      theme: _buildDemoTheme(Brightness.light),
      darkTheme: _buildDemoTheme(Brightness.dark),
      builder: (context, child) {
        return RepaintBoundary(
          key: boundaryKey,
          child: Stack(
            fit: StackFit.expand,
            children: [
              child ?? const SizedBox.shrink(),
              IgnorePointer(
                child: ValueListenableBuilder<_TouchIndicatorState>(
                  valueListenable: touchNotifier,
                  builder: (context, state, _) {
                    if (!state.visible) {
                      return const SizedBox.shrink();
                    }
                    return CustomPaint(
                      painter: _IosTouchIndicatorPainter(state: state),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
      home: ConversationScreen(
        controller: controller,
        onNavigateToInbox: () {},
        showTopHeader: showTopHeader,
        showTransportBanner: showTransportBanner,
      ),
    ),
  );

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 80));
  await tester.pump(const Duration(milliseconds: 80));

  final captureWidth = (logicalSize.width * pixelRatio).round();
  final captureHeight = (logicalSize.height * pixelRatio).round();
  final videoFilter = outputWidth != null && outputWidth != captureWidth
      ? "scale=$outputWidth:-2:flags=lanczos"
      : null;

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

  final stage = _IosMessengerDemoStage(
    tester: tester,
    boundaryKey: boundaryKey,
    pixelRatio: pixelRatio,
    fps: fps,
    recorder: recorder,
    touchNotifier: touchNotifier,
    controller: controller,
  );

  try {
    await script(stage);
  } finally {
    await tester.runAsync(recorder.finish);
    touchNotifier.dispose();
  }
}

class _IosMessengerDemoStage {
  static const _defaultEditorKey = Key("messages_super_editor");

  _IosMessengerDemoStage({
    required this.tester,
    required this.boundaryKey,
    required this.pixelRatio,
    required this.fps,
    required this.recorder,
    required this.touchNotifier,
    required this.controller,
  }) : _frameDuration = Duration(microseconds: (1000000 / fps).round());

  final WidgetTester tester;
  final GlobalKey boundaryKey;
  final double pixelRatio;
  final int fps;
  final _FfmpegRawRecorder recorder;
  final ValueNotifier<_TouchIndicatorState> touchNotifier;
  final MessagesController controller;
  final Duration _frameDuration;

  SuperEditor _superEditorWidgetFor(Key editorKey) =>
      tester.widget<SuperEditor>(find.byKey(editorKey));

  Editor editorFor(Key editorKey) => _superEditorWidgetFor(editorKey).editor;

  SuperEditor get _superEditorWidget => _superEditorWidgetFor(_defaultEditorKey);

  Editor get editor => _superEditorWidget.editor;
  Document get document => editor.document;
  DocumentComposer get composer => editor.composer;
  FocusNode get focusNode => _superEditorWidget.focusNode!;

  DocumentLayout _documentLayoutFor(Key editorKey) {
    final layoutFinder = find.descendant(
      of: find.byKey(editorKey),
      matching: find.byType(SingleColumnDocumentLayout),
    );
    return tester.state(layoutFinder) as DocumentLayout;
  }

  Future<void> captureFrame({int repeat = 1}) async {
    final boundary =
        boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    for (var attempt = 0; attempt < 3 && boundary.debugNeedsPaint; attempt++) {
      await tester.pump();
    }
    final rgba = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return bytes!.buffer.asUint8List();
    });
    if (rgba == null) {
      throw StateError("Failed to capture RGBA frame from RepaintBoundary");
    }
    await tester.runAsync(() => recorder.writeFrame(rgba, repeat: repeat));
  }

  Future<void> hold(int milliseconds) async {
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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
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
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> typeText(
    String text, {
    int framesPerChar = 2,
    bool animateEveryFrame = false,
    Key editorKey = _defaultEditorKey,
  }) async {
    hideTouch();
    final targetEditor = editorFor(editorKey);
    for (final rune in text.runes) {
      final ch = String.fromCharCode(rune);
      targetEditor.execute([InsertPlainTextAtCaretRequest(ch)]);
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

  /// Smoothly types [text] character-by-character into a `CupertinoTextField`
  /// (e.g. Create Poll sheet inputs or inline Add Choice).
  Future<void> typeCupertinoField(
    Finder finder,
    String text, {
    bool tapFirst = true,
    int framesPerChar = 1,
  }) async {
    expect(finder, findsOneWidget);
    if (tapFirst) {
      await touchTap(finder, afterMs: 90);
    }
    hideTouch();
    final editableFinder = find.descendant(
      of: finder,
      matching: find.byType(EditableText),
    );
    await tester.showKeyboard(
      editableFinder.evaluate().isNotEmpty ? editableFinder : finder,
    );
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      buffer.writeCharCode(rune);
      tester.testTextInput.enterText(buffer.toString());
      await tester.pump(_frameDuration);
      await captureFrame(repeat: framesPerChar);
    }
  }

  void hideTouch() {
    touchNotifier.value = const _TouchIndicatorState.hidden();
  }

  /// Simulates a crisp mobile fingertip tap on [finder] using `PointerDeviceKind.touch`.
  Future<void> touchTap(
    Finder finder, {
    int afterMs = 320,
  }) async {
    expect(finder, findsOneWidget);
    final target = tester.getCenter(finder);
    await touchTapOffset(target, afterMs: afterMs);
  }

  /// Simulates a crisp mobile fingertip tap at [target] using `PointerDeviceKind.touch`.
  Future<void> touchTapOffset(
    Offset target, {
    int afterMs = 320,
  }) async {
    final gesture = await tester.startGesture(
      target,
      kind: PointerDeviceKind.touch,
    );
    touchNotifier.value = _TouchIndicatorState(
      visible: true,
      position: target,
      pressAmount: 0.75,
      opacity: 0.9,
    );
    await tester.pump(_frameDuration);
    await captureFrame();

    touchNotifier.value = _TouchIndicatorState(
      visible: true,
      position: target,
      pressAmount: 1.0,
      opacity: 1.0,
    );
    await tester.pump(_frameDuration);
    await captureFrame();

    await gesture.up();
    await gesture.removePointer();

    // Soft fingertip lift + expanding tap ripple while animations play underneath.
    const liftFrames = <(double, double)>[
      (0.35, 0.72),
      (0.70, 0.36),
      (1.00, 0.12),
    ];
    for (final (ripple, opacity) in liftFrames) {
      touchNotifier.value = _TouchIndicatorState(
        visible: true,
        position: target,
        pressAmount: 0.0,
        opacity: opacity,
        rippleProgress: ripple,
      );
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    hideTouch();
    final remainingMs = afterMs - (liftFrames.length * (1000 / fps)).round();
    if (remainingMs > 0) {
      await recordAnimation(remainingMs);
    } else {
      await tester.pump(_frameDuration);
      await captureFrame();
    }
  }

  /// Simulates an authentic iOS long-press gesture on [finder] (e.g. Tapbacks, Send with Effect).
  Future<void> touchLongPress(
    Finder finder, {
    int holdMs = 560,
    int afterMs = 320,
  }) async {
    expect(finder, findsOneWidget);
    final target = tester.getCenter(finder);
    final gesture = await tester.startGesture(
      target,
      kind: PointerDeviceKind.touch,
    );

    final holdFrames = math.max(4, (holdMs * fps / 1000).round());
    for (var i = 0; i < holdFrames; i++) {
      final t = (i + 1) / holdFrames;
      touchNotifier.value = _TouchIndicatorState(
        visible: true,
        position: target,
        pressAmount: 1.0,
        opacity: 1.0,
        rippleProgress: t > 0.75 ? (t - 0.75) / 0.25 : 0.0,
      );
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    await gesture.up();
    await gesture.removePointer();

    for (final opacity in const [0.55, 0.2]) {
      touchNotifier.value = _TouchIndicatorState(
        visible: true,
        position: target,
        pressAmount: 0.0,
        opacity: opacity,
      );
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    hideTouch();
    if (afterMs > 0) {
      await recordAnimation(afterMs);
    }
  }

  /// Simulates a smooth fingertip drag from [from] to [to] using `PointerDeviceKind.touch`.
  Future<void> touchDrag(
    Offset from,
    Offset to, {
    int dragSteps = 12,
    int afterMs = 260,
  }) async {
    final gesture = await tester.startGesture(
      from,
      kind: PointerDeviceKind.touch,
    );
    touchNotifier.value = _TouchIndicatorState(
      visible: true,
      position: from,
      pressAmount: 0.85,
      opacity: 0.95,
    );
    await tester.pump(_frameDuration);
    await captureFrame();

    for (var i = 1; i <= dragSteps; i++) {
      final t = Curves.easeInOutCubic.transform(i / dragSteps);
      final pos = Offset.lerp(from, to, t)!;
      await gesture.moveTo(pos);
      touchNotifier.value = _TouchIndicatorState(
        visible: true,
        position: pos,
        pressAmount: 1.0,
        opacity: 1.0,
      );
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    await gesture.up();
    await gesture.removePointer();

    for (final (ripple, opacity) in const [(0.4, 0.6), (0.85, 0.22)]) {
      touchNotifier.value = _TouchIndicatorState(
        visible: true,
        position: to,
        pressAmount: 0.0,
        opacity: opacity,
        rippleProgress: ripple,
      );
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    hideTouch();
    if (afterMs > 0) {
      await recordAnimation(afterMs);
    }
  }

  Offset _globalPositionForTextOffset(
    String nodeId,
    int offset, {
    Key editorKey = _defaultEditorKey,
  }) {
    final layout = _documentLayoutFor(editorKey);
    final rect = layout.getRectForPosition(
      DocumentPosition(
        nodeId: nodeId,
        nodePosition: TextNodePosition(offset: offset),
      ),
    );
    if (rect == null) {
      throw StateError("Could not resolve layout rect for $nodeId @ $offset");
    }
    return layout.getGlobalOffsetFromDocumentOffset(rect.centerLeft);
  }

  /// Simulates an authentic iOS single-tap on a text offset inside `SuperEditor`.
  Future<void> touchTapTextOffset(
    String nodeId,
    int offset, {
    int afterMs = 460,
    Key editorKey = _defaultEditorKey,
  }) async {
    final target = _globalPositionForTextOffset(
      nodeId,
      offset,
      editorKey: editorKey,
    );
    await touchTapOffset(target, afterMs: afterMs);
  }

  /// Simulates an authentic iOS double-tap on a word to select it and summon the blue
  /// iOS teardrop selection handles via `DocumentGestureMode.iOS`.
  Future<void> touchDoubleTapTextOffset(
    String nodeId,
    int offset, {
    int afterMs = 260,
    Key editorKey = _defaultEditorKey,
  }) async {
    final target = _globalPositionForTextOffset(
      nodeId,
      offset,
      editorKey: editorKey,
    );

    // First tap of double-tap
    final tap1 = await tester.startGesture(
      target,
      kind: PointerDeviceKind.touch,
    );
    touchNotifier.value = _TouchIndicatorState(
      visible: true,
      position: target,
      pressAmount: 1.0,
      opacity: 0.95,
    );
    await tester.pump(_frameDuration);
    await captureFrame();

    await tap1.up();
    await tap1.removePointer();
    touchNotifier.value = _TouchIndicatorState(
      visible: true,
      position: target,
      pressAmount: 0.15,
      opacity: 0.55,
      rippleProgress: 0.35,
    );
    await tester.pump(_frameDuration);
    await captureFrame();

    // Second tap of double-tap (well inside Flutter's 300ms double-tap timeout)
    final tap2 = await tester.startGesture(
      target,
      kind: PointerDeviceKind.touch,
    );
    touchNotifier.value = _TouchIndicatorState(
      visible: true,
      position: target,
      pressAmount: 1.0,
      opacity: 1.0,
    );
    await tester.pump(_frameDuration);
    await captureFrame();

    await tap2.up();
    await tap2.removePointer();

    const liftFrames = <(double, double)>[
      (0.35, 0.72),
      (0.70, 0.36),
      (1.00, 0.12),
    ];
    for (final (ripple, opacity) in liftFrames) {
      touchNotifier.value = _TouchIndicatorState(
        visible: true,
        position: target,
        pressAmount: 0.0,
        opacity: opacity,
        rippleProgress: ripple,
      );
      await tester.pump(_frameDuration);
      await captureFrame();
    }

    hideTouch();
    if (afterMs > 0) {
      await recordAnimation(afterMs);
    }
  }

  /// Drags the real iOS downstream blue teardrop selection handle (`DocumentKeys.downstreamHandle`)
  /// with a mobile fingertip gesture to expand or shrink the selection to [targetOffset].
  Future<void> touchDragDownstreamHandleToTextOffset(
    String nodeId,
    int targetOffset, {
    int dragSteps = 12,
    int afterMs = 240,
  }) async {
    final handleFinder = find.byKey(DocumentKeys.downstreamHandle);
    expect(handleFinder, findsOneWidget);
    final handleStart = tester.getCenter(handleFinder);
    final currentExtent = composer.selection?.extent;
    final currentExtentPos = currentExtent != null &&
            currentExtent.nodePosition is TextNodePosition
        ? _globalPositionForTextOffset(
            currentExtent.nodeId,
            (currentExtent.nodePosition as TextNodePosition).offset,
          )
        : null;
    final textTarget = _globalPositionForTextOffset(nodeId, targetOffset);
    final dyDelta = currentExtentPos != null
        ? textTarget.dy - currentExtentPos.dy
        : 0.0;
    final dragTarget = Offset(textTarget.dx, handleStart.dy + dyDelta);

    await touchDrag(
      handleStart,
      dragTarget,
      dragSteps: dragSteps,
      afterMs: afterMs,
    );
  }
}

// =============================================================================
// iOS Touch Interaction Indicator Overlay (Fingertip Contact + Tap Ripple)
// =============================================================================

@immutable
class _TouchIndicatorState {
  const _TouchIndicatorState({
    required this.visible,
    required this.position,
    this.pressAmount = 0.0,
    this.opacity = 1.0,
    this.rippleProgress = 0.0,
  });

  const _TouchIndicatorState.hidden()
      : visible = false,
        position = Offset.zero,
        pressAmount = 0.0,
        opacity = 0.0,
        rippleProgress = 0.0;

  final bool visible;
  final Offset position;
  final double pressAmount;
  final double opacity;
  final double rippleProgress;
}

class _IosTouchIndicatorPainter extends CustomPainter {
  const _IosTouchIndicatorPainter({required this.state});

  final _TouchIndicatorState state;

  @override
  void paint(Canvas canvas, Size size) {
    final pos = state.position;
    final opacity = state.opacity.clamp(0.0, 1.0);
    if (opacity <= 0.001) {
      return;
    }

    // Subtle expanding iOS blue tap ripple on release / long-press confirmation.
    if (state.rippleProgress > 0.0) {
      final ringRadius = 15.0 + state.rippleProgress * 14.0;
      final ringAlpha = (1.0 - state.rippleProgress) * 0.45 * opacity;
      canvas.drawCircle(
        pos,
        ringRadius,
        Paint()
          ..color = const Color(0xFF0088FF).withValues(alpha: ringAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    // Translucent frosted fingertip touch circle (compresses slightly when pressed).
    final radius = 16.0 - state.pressAmount * 2.2;
    final circlePath = Path()
      ..addOval(Rect.fromCircle(center: pos, radius: radius));

    canvas
      ..drawShadow(
        circlePath,
        Colors.black.withValues(alpha: 0.28 * opacity),
        5.0,
        true,
      )
      ..drawCircle(
        pos,
        radius,
        Paint()
          ..color = Color.lerp(
            const Color(0xFF2C2C2E),
            const Color(0xFF0A4D8C),
            state.pressAmount * 0.35,
          )!
              .withValues(alpha: (0.20 + 0.10 * state.pressAmount) * opacity),
      )
      // Subtle dark outer hairline so the white rim stays crisp on pure white canvases.
      ..drawCircle(
        pos,
        radius + 0.8,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.14 * opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9,
      )
      // Crisp white outer ring matching Apple Keynote / AssistiveTouch styling.
      ..drawCircle(
        pos,
        radius,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.92 * opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7,
      );
  }

  @override
  bool shouldRepaint(_IosTouchIndicatorPainter oldDelegate) =>
      oldDelegate.state != state;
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
        "16",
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
// Real Fonts, Cupertino/Material Icons & Native Apple Color Emoji (sbix) Loader
// =============================================================================

Future<void> _loadRealTestFonts() async {
  Future<void> loadBytes(String family, List<Uint8List> blobs) async {
    if (blobs.isEmpty) {
      return;
    }
    final loader = FontLoader(family);
    for (final blob in blobs) {
      loader.addFont(Future.syncValue(ByteData.sublistView(blob)));
    }
    await loader.load();
  }

  Future<void> loadFiles(String family, List<String> paths) async {
    final blobs = <Uint8List>[
      for (final p in paths)
        if (File(p).existsSync()) File(p).readAsBytesSync(),
    ];
    await loadBytes(family, blobs);
  }

  final materialFontsDir = _findMaterialFontsDir();
  if (materialFontsDir != null) {
    final robotoFiles = [
      "${materialFontsDir.path}/Roboto-Regular.ttf",
      "${materialFontsDir.path}/Roboto-Medium.ttf",
      "${materialFontsDir.path}/Roboto-Bold.ttf",
      "${materialFontsDir.path}/Roboto-Italic.ttf",
      "${materialFontsDir.path}/Roboto-BoldItalic.ttf",
    ];
    for (final family in const [
      "Roboto",
      ".SF Pro Text",
      ".SF Pro Display",
      ".AppleSystemUIFont",
      "SF Pro Text",
      "CupertinoSystemText",
      "CupertinoSystemDisplay",
    ]) {
      await loadFiles(family, robotoFiles);
    }
    await loadFiles("MaterialIcons", [
      "${materialFontsDir.path}/MaterialIcons-Regular.otf",
    ]);
  }

  final cupertinoFont = _findCupertinoIconsFont();
  if (cupertinoFont != null) {
    final bytes = cupertinoFont.readAsBytesSync();
    await loadBytes("CupertinoIcons", [bytes]);
    await loadBytes("packages/cupertino_icons/CupertinoIcons", [bytes]);
  }

  // Extract face 0 of macOS Apple Color Emoji.ttc (`sbix`) into an in-memory TTF
  // so Flutter's macOS test FontLoader renders full-color native Apple emojis cleanly.
  final appleEmojiTtc = File("/System/Library/Fonts/Apple Color Emoji.ttc");
  if (appleEmojiTtc.existsSync()) {
    final ttfBytes = _extractTtcFace0(appleEmojiTtc.readAsBytesSync());
    if (ttfBytes != null) {
      await loadBytes("Apple Color Emoji", [ttfBytes]);
    }
  }
}

/// Extracts face 0 from a TrueType Collection (`.ttc`) into a standalone `.ttf` buffer.
Uint8List? _extractTtcFace0(Uint8List ttc) {
  if (ttc.length < 16) {
    return null;
  }
  if (ttc[0] != 0x74 || ttc[1] != 0x74 || ttc[2] != 0x63 || ttc[3] != 0x66) {
    return ttc; // Already a standalone TTF/OTF
  }
  final view = ByteData.sublistView(ttc);
  final faceOffset = view.getUint32(12, Endian.big);
  if (faceOffset + 12 > ttc.length) {
    return null;
  }

  final numTables = view.getUint16(faceOffset + 4, Endian.big);
  final dirStart = faceOffset + 12;
  if (dirStart + numTables * 16 > ttc.length) {
    return null;
  }

  final out = BytesBuilder(copy: false)
    ..add(ttc.sublist(faceOffset, faceOffset + 12));

  final tableRecords = <({int tag, int checksum, int origOffset, int length})>[];
  var nextOffset = 12 + numTables * 16;
  final dirBytes = Uint8List(numTables * 16);
  final dirView = ByteData.sublistView(dirBytes);

  for (var i = 0; i < numTables; i++) {
    final recPos = dirStart + i * 16;
    final tag = view.getUint32(recPos, Endian.big);
    final checksum = view.getUint32(recPos + 4, Endian.big);
    final origOffset = view.getUint32(recPos + 8, Endian.big);
    final length = view.getUint32(recPos + 12, Endian.big);
    tableRecords.add((
      tag: tag,
      checksum: checksum,
      origOffset: origOffset,
      length: length,
    ));

    final outRecPos = i * 16;
    dirView
      ..setUint32(outRecPos, tag, Endian.big)
      ..setUint32(outRecPos + 4, checksum, Endian.big)
      ..setUint32(outRecPos + 8, nextOffset, Endian.big)
      ..setUint32(outRecPos + 12, length, Endian.big);
    nextOffset += (length + 3) & ~3;
  }

  out.add(dirBytes);
  final zeroPad = Uint8List(4);
  for (final rec in tableRecords) {
    out.add(ttc.sublist(rec.origOffset, rec.origOffset + rec.length));
    final pad = ((rec.length + 3) & ~3) - rec.length;
    if (pad > 0) {
      out.add(zeroPad.sublist(0, pad));
    }
  }
  return out.toBytes();
}

Directory? _findMaterialFontsDir() {
  final envRoot = Platform.environment["FLUTTER_ROOT"];
  if (envRoot != null && envRoot.isNotEmpty) {
    final candidate = Directory("$envRoot/bin/cache/artifacts/material_fonts");
    if (candidate.existsSync()) {
      return candidate;
    }
  }
  final resolvedDir = File(Platform.resolvedExecutable).parent;
  for (final direct in [
    Directory("${resolvedDir.path}/../../../artifacts/material_fonts"),
    Directory("${resolvedDir.path}/../../artifacts/material_fonts"),
    Directory("/Volumes/Dock-Drive/Dev-Libs/flutter/bin/cache/artifacts/material_fonts"),
  ]) {
    if (direct.existsSync()) {
      return direct;
    }
  }
  var dir = resolvedDir;
  for (var i = 0; i < 8; i++) {
    for (final candidate in [
      Directory("${dir.path}/bin/cache/artifacts/material_fonts"),
      Directory("${dir.path}/artifacts/material_fonts"),
      Directory("${dir.path}/material_fonts"),
    ]) {
      if (candidate.existsSync()) {
        return candidate;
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

File? _findCupertinoIconsFont() {
  var dir = Directory.current;
  for (var i = 0; i < 6; i++) {
    final pkgConfig = File("${dir.path}/.dart_tool/package_config.json");
    if (pkgConfig.existsSync()) {
      final decoded = jsonDecode(pkgConfig.readAsStringSync()) as Map<String, dynamic>;
      final packages = decoded["packages"] as List<dynamic>? ?? const [];
      for (final pkg in packages) {
        if (pkg is! Map<String, dynamic> || pkg["name"] != "cupertino_icons") {
          continue;
        }
        final rootUri = Uri.parse(pkg["rootUri"] as String);
        final resolved = rootUri.isAbsolute
            ? rootUri.toFilePath()
            : pkgConfig.parent.uri.resolveUri(rootUri).toFilePath();
        final fontFile = File("$resolved/assets/CupertinoIcons.ttf");
        if (fontFile.existsSync()) {
          return fontFile;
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
