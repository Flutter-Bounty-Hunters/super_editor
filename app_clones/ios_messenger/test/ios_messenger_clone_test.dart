import "dart:io";
import "dart:ui" as ui;

import "package:flutter/material.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ios_messenger/app.dart";
import "package:ios_messenger/domain/messages_controller.dart";
import "package:ios_messenger/domain/messages_models.dart";
import "package:ios_messenger/editor/messages_attributions.dart";
import "package:ios_messenger/theme/messages_theme.dart";
import "package:super_editor/super_editor.dart";

void main() {
  const phoneSize = Size(402, 874);

  Future<void> pumpApp(
    WidgetTester tester, {
    MessagesController? controller,
    ThemeMode themeMode = ThemeMode.light,
    String? initialThreadId,
    bool startInInbox = false,
    double devicePixelRatio = 1.0,
  }) async {
    tester.view.physicalSize = phoneSize * devicePixelRatio;
    tester.view.devicePixelRatio = devicePixelRatio;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      IOSMessengerApp(
        controller: controller,
        themeMode: themeMode,
        initialThreadId: initialThreadId,
        startInInbox: startInInbox,
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
  }

  Future<void> focusComposerAndType(WidgetTester tester, String text) async {
    final boxFinder = find.byKey(const Key("composer_input_box"));
    final editorFinder = find.byKey(const Key("messages_super_editor"));
    expect(boxFinder, findsOneWidget);
    expect(editorFinder, findsOneWidget);

    await tester.tap(boxFinder);
    await tester.pump(const Duration(milliseconds: 100));

    final superEditor = tester.widget<SuperEditor>(editorFinder);
    final doc = superEditor.editor.document;
    final lastNode = doc.last as TextNode;
    if (superEditor.editor.composer.selection == null) {
      superEditor.editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: lastNode.id,
              nodePosition: TextNodePosition(offset: lastNode.text.length),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
    }
    superEditor.editor.execute([
      InsertPlainTextAtCaretRequest(text),
    ]);
    await tester.pump(const Duration(milliseconds: 120));
  }

  group("iOS 26 Apple Messages Clone", () {
    testWidgets("renders Light and Dark conversation without overflow errors", (tester) async {
      await pumpApp(tester, themeMode: ThemeMode.light);
      expect(find.text("Elena"), findsOneWidget);
      expect(find.byKey(const Key("messages_super_editor")), findsOneWidget);
      expect(find.byKey(const Key("header_facetime_button")), findsOneWidget);
      expect(tester.takeException(), isNull);

      await pumpApp(tester, themeMode: ThemeMode.dark);
      expect(find.text("Elena"), findsOneWidget);
      expect(find.byKey(const Key("messages_super_editor")), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets("composes and sends a plain message via SuperEditor composer", (tester) async {
      final controller = MessagesController();
      addTearDown(controller.dispose);
      final initialCount = controller.activeThread.messages.length;

      await pumpApp(tester, controller: controller);
      await focusComposerAndType(tester, "See you at 6pm sharp!");

      final sendButton = find.byKey(const Key("composer_send_button"));
      expect(sendButton, findsOneWidget);
      await tester.tap(sendButton);
      await tester.pump(const Duration(milliseconds: 300));

      expect(controller.activeThread.messages.length, initialCount + 1);
      expect(
        controller.activeThread.messages.last.text.toPlainText(),
        "See you at 6pm sharp!",
      );
      expect(find.textContaining("See you at 6pm sharp!"), findsOneWidget);
    });

    testWidgets("applies Bold, Italic, and mutually exclusive Text Effects via formatting sheet", (tester) async {
      final controller = MessagesController();
      addTearDown(controller.dispose);

      await pumpApp(tester, controller: controller);
      await tester.tap(find.byKey(const Key("composer_input_box")));
      await tester.pump(const Duration(milliseconds: 100));

      // Open the Text Formatting & Effects sheet via ≡A button and let it slide open.
      await tester.tap(find.byKey(const Key("composer_text_effects_button")));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byKey(const Key("text_formatting_sheet")), findsOneWidget);

      // Enable Bold + Italic + Explode, then replace Explode with Ripple (mutually exclusive).
      await tester.tap(find.byKey(const Key("format_bold_button")));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.byKey(const Key("format_italic_button")));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.byKey(const Key("text_effect_explode")));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.byKey(const Key("text_effect_ripple")));
      await tester.pump(const Duration(milliseconds: 60));

      await focusComposerAndType(tester, "Launch day!");
      await tester.tap(find.byKey(const Key("composer_send_button")));
      await tester.pump(const Duration(milliseconds: 300));

      final sent = controller.activeThread.messages.last;
      expect(sent.text.toPlainText(), "Launch day!");
      final attrs = sent.text.getAllAttributionsAt(0);
      expect(attrs.contains(boldAttribution), isTrue);
      expect(attrs.contains(italicsAttribution), isTrue);
      expect(extractTextEffect(attrs), MessagesTextEffect.ripple);
    });

    testWidgets("inserts @mention in group chat and sends mention attribution", (tester) async {
      final controller = MessagesController(initialThreadId: "thread_crew");
      addTearDown(controller.dispose);

      await pumpApp(tester, controller: controller, initialThreadId: "thread_crew");
      await focusComposerAndType(tester, "Hey @mar");

      // Mention suggestion pill for Marcus Chen appears.
      final marcusSuggestion = find.byKey(const Key("mention_suggestion_marcus"));
      expect(marcusSuggestion, findsOneWidget);
      await tester.tap(marcusSuggestion);
      await tester.pump(const Duration(milliseconds: 120));

      // Subsequent typing after the inserted mention must remain plain unattributed text.
      final editorFinder = find.byKey(const Key("messages_super_editor"));
      tester.widget<SuperEditor>(editorFinder).editor.execute([
        const InsertPlainTextAtCaretRequest("are you in?"),
      ]);
      await tester.pump(const Duration(milliseconds: 80));

      await tester.tap(find.byKey(const Key("composer_send_button")));
      await tester.pump(const Duration(milliseconds: 300));

      final sent = controller.activeThread.messages.last;
      expect(sent.text.toPlainText(), "Hey Marcus are you in?");
      final mentionSpans = sent.text
          .getAttributionSpansByFilter((a) => a is MessagesMentionAttribution)
          .toList();
      expect(mentionSpans, hasLength(1));
      expect(mentionSpans.first.start, 4);
      expect(mentionSpans.first.end, 9);
    });

    testWidgets("toggles Tapback reaction and opens Tapback summary popover", (tester) async {
      final controller = MessagesController();
      addTearDown(controller.dispose);

      await pumpApp(tester, controller: controller);
      final targetMessage = controller.activeThread.messages.last;
      controller.openContextMenuForMessage(targetMessage.id);
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byKey(const Key("tapback_option_love")), findsOneWidget);
      await tester.tap(find.byKey(const Key("tapback_option_love")));
      await tester.pump(const Duration(milliseconds: 200));

      final updated = controller.messageById(targetMessage.id)!;
      expect(
        updated.tapbacks.any((t) => t.kind == TapbackKind.love),
        isTrue,
      );

      controller.openTapbackSummary(targetMessage.id);
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    });

    testWidgets("supports inline message editing via SuperEditor and Undo Send", (tester) async {
      final controller = MessagesController();
      addTearDown(controller.dispose);

      await pumpApp(tester, controller: controller);
      await focusComposerAndType(tester, "Meeting at 5pm");
      await tester.tap(find.byKey(const Key("composer_send_button")));
      await tester.pump(const Duration(milliseconds: 250));

      final sent = controller.activeThread.messages.last;
      controller.openContextMenuForMessage(sent.id);
      await tester.pump(const Duration(milliseconds: 150));

      await tester.tap(find.byKey(const Key("context_action_edit")));
      await tester.pump(const Duration(milliseconds: 200));

      final inlineEditorFinder = find.byKey(const Key("inline_edit_super_editor"));
      expect(inlineEditorFinder, findsOneWidget);

      tester.widget<SuperEditor>(inlineEditorFinder).editor.execute([
        const InsertPlainTextAtCaretRequest(" sharp"),
      ]);
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byKey(const Key("inline_edit_confirm")));
      await tester.pump(const Duration(milliseconds: 250));

      final edited = controller.messageById(sent.id)!;
      expect(edited.text.toPlainText(), "Meeting at 5pm sharp");
      expect(edited.isEdited, isTrue);
      expect(edited.editHistory.first.text.toPlainText(), "Meeting at 5pm");

      // Undo Send
      controller.openContextMenuForMessage(sent.id);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.byKey(const Key("context_action_undo_send")));
      await tester.pump(const Duration(milliseconds: 250));

      final unsent = controller.messageById(sent.id)!;
      expect(unsent.isUnsent, isTrue);
      expect(find.text("You unsent a message"), findsWidgets);
    });

    testWidgets("votes on interactive iOS 26 Poll and creates a new Poll via + drawer", (tester) async {
      final controller = MessagesController(initialThreadId: "thread_crew");
      addTearDown(controller.dispose);

      await pumpApp(tester, controller: controller, initialThreadId: "thread_crew");
      final pollMsg = controller.activeThread.messages.firstWhere((m) => m.poll != null);
      final firstOption = pollMsg.poll!.options.first;
      final beforeVotes = firstOption.voterIds.length;

      controller.togglePollVote(pollMsg.id, firstOption.id);
      await tester.pump(const Duration(milliseconds: 150));
      final afterVotes = controller.messageById(pollMsg.id)!.poll!.options.first.voterIds.length;
      expect(afterVotes, isNot(beforeVotes));

      // Create a new Poll from the + drawer.
      await tester.tap(find.byKey(const Key("composer_plus_button")));
      await tester.pump(const Duration(milliseconds: 180));
      await tester.tap(find.byKey(const Key("plus_item_polls")));
      await tester.pump(const Duration(milliseconds: 180));

      await tester.enterText(find.byKey(const Key("poll_question_field")), "Coffee spot?");
      await tester.enterText(find.byKey(const Key("poll_choice_field_0")), "Sightglass");
      await tester.enterText(find.byKey(const Key("poll_choice_field_1")), "Blue Bottle");
      await tester.tap(find.byKey(const Key("poll_send_button")));
      await tester.pump(const Duration(milliseconds: 250));

      final latest = controller.activeThread.messages.last;
      expect(latest.poll, isNotNull);
      expect(latest.poll!.options.length, 2);
      expect(latest.poll!.options.first.text, "Sightglass");
    });

    testWidgets("switches iOS 26 Conversation Background via Details sheet", (tester) async {
      final controller = MessagesController();
      addTearDown(controller.dispose);

      await pumpApp(tester, controller: controller);
      await tester.tap(find.byKey(const Key("header_contact_pill")));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const Key("conversation_details_sheet")), findsOneWidget);

      await tester.tap(find.byKey(const Key("background_option_aurora")));
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        controller.activeThread.backgroundStyle,
        ConversationBackgroundStyle.aurora,
      );
      expect(
        controller.activeThread.messages.last.text.toPlainText(),
        "You changed the background to Aurora",
      );
    });

    testWidgets("navigates to Messages Inbox, searches, and opens RCS green-bubble thread", (tester) async {
      final controller = MessagesController();
      addTearDown(controller.dispose);

      await pumpApp(tester, controller: controller);
      await tester.tap(find.byKey(const Key("header_back_button")));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const Key("messages_inbox_screen")), findsOneWidget);
      expect(find.text("Messages"), findsOneWidget);

      await tester.enterText(find.byKey(const Key("inbox_search_field")), "Samira");
      await tester.pump(const Duration(milliseconds: 150));

      final samiraRow = find.byKey(const Key("inbox_thread_thread_samira"));
      expect(samiraRow, findsOneWidget);
      await tester.tap(samiraRow);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 350));

      expect(controller.activeThread.transport, MessageTransport.rcs);
      expect(find.byKey(const Key("header_facetime_button")), findsNothing);
      expect(find.text("Samira"), findsOneWidget);
    });

    testWidgets(
      "captures visual QA screenshots when IOS_MESSENGER_QA_DIR is set",
      (tester) async {
        const qaDir = String.fromEnvironment("IOS_MESSENGER_QA_DIR");
        if (qaDir.isEmpty) {
          return;
        }

        await tester.runAsync(_loadRealFontsForQa);
        // Settle all repeating animations (Text Effects, typing indicators) cleanly for static QA snapshots.
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

        final outDir = Directory(qaDir);
        if (!outDir.existsSync()) {
          outDir.createSync(recursive: true);
        }

        Future<void> capture(String fileName) async {
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pump(const Duration(milliseconds: 350));
          await tester.runAsync(() async {
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byType(RepaintBoundary).first,
            );
            final image = await boundary.toImage(pixelRatio: 2.0);
            final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
            File("${outDir.path}/$fileName").writeAsBytesSync(
              bytes!.buffer.asUint8List(),
            );
          });
        }

        // 1. Light Mode 1:1 iMessage conversation (Elena)
        final c1 = MessagesController(initialThreadId: "thread_elena");
        addTearDown(c1.dispose);
        await pumpApp(
          tester,
          controller: c1,
          themeMode: ThemeMode.light,
          initialThreadId: "thread_elena",
        );
        await capture("01_conversation_light.png");

        // 2. Dark Mode 1:1 iMessage conversation (Elena)
        await pumpApp(
          tester,
          controller: c1,
          themeMode: ThemeMode.dark,
          initialThreadId: "thread_elena",
        );
        await capture("02_conversation_dark.png");

        // 3. Text Formatting & Effects sheet open with rich draft text (Light Mode)
        await pumpApp(
          tester,
          controller: c1,
          themeMode: ThemeMode.light,
          initialThreadId: "thread_elena",
        );
        await focusComposerAndType(tester, "Let's celebrate tonight!");
        await tester.tap(find.byKey(const Key("composer_text_effects_button")));
        await tester.pump(const Duration(milliseconds: 220));
        await capture("03_formatting_effects_sheet_light.png");
        // 4. Long-press Tapback pill & Liquid Glass Context Menu
        c1
          ..closePanels()
          ..openContextMenuForMessage(c1.activeThread.messages.last.id);
        await tester.pump(const Duration(milliseconds: 220));
        await capture("04_tapback_context_menu.png");

        // 5. Group Chat with interactive iOS 26 Poll & Tapbacks (Weekend Crew)
        final c2 = MessagesController(initialThreadId: "thread_crew");
        addTearDown(c2.dispose);
        await pumpApp(
          tester,
          controller: c2,
          themeMode: ThemeMode.light,
          initialThreadId: "thread_crew",
        );
        await capture("05_group_poll_light.png");

        // 6. Custom iOS 26 Sunset Wallpaper + Send Later + Invisible Ink (Marcus)
        final c3 = MessagesController(initialThreadId: "thread_marcus");
        addTearDown(c3.dispose);
        await pumpApp(
          tester,
          controller: c3,
          themeMode: ThemeMode.light,
          initialThreadId: "thread_marcus",
        );
        await capture("06_custom_background_wallpaper.png");

        // 7. iOS 26 Messages Inbox (Light Mode)
        final c4 = MessagesController();
        addTearDown(c4.dispose);
        await pumpApp(
          tester,
          controller: c4,
          themeMode: ThemeMode.light,
          startInInbox: true,
        );
        await capture("07_messages_inbox_light.png");

        // 8. RCS Green Bubbles thread (Samira)
        final c5 = MessagesController(initialThreadId: "thread_samira");
        addTearDown(c5.dispose);
        await pumpApp(
          tester,
          controller: c5,
          themeMode: ThemeMode.light,
          initialThreadId: "thread_samira",
        );
        await capture("08_rcs_green_bubbles_light.png");
      },
    );
  });
}

Future<void> _loadRealFontsForQa() async {
  // Locate Flutter SDK's bundled Roboto font weights (Regular, Medium, Bold, Italic)
  // so QA screenshots render crisp Latin & italic typography instead of Ahem blocks.
  final resolvedDir = File(Platform.resolvedExecutable).parent;
  final candidateDirs = <Directory>[
    Directory("${resolvedDir.path}/../../../artifacts/material_fonts"),
    Directory("${resolvedDir.path}/../../artifacts/material_fonts"),
    Directory("/Volumes/Dock-Drive/Dev-Libs/flutter/bin/cache/artifacts/material_fonts"),
  ];

  final fontFiles = <File>[];
  for (final dir in candidateDirs) {
    if (!dir.existsSync()) {
      continue;
    }
    for (final name in const [
      "Roboto-Regular.ttf",
      "Roboto-Medium.ttf",
      "Roboto-Bold.ttf",
      "Roboto-Italic.ttf",
      "Roboto-BoldItalic.ttf",
    ]) {
      final f = File("${dir.path}/$name");
      if (f.existsSync()) {
        fontFiles.add(f);
      }
    }
    if (fontFiles.isNotEmpty) {
      break;
    }
  }

  if (fontFiles.isEmpty) {
    for (final fallbackPath in const [
      "/System/Library/Fonts/SFNS.ttf",
      "/System/Library/Fonts/Supplemental/Arial.ttf",
    ]) {
      final f = File(fallbackPath);
      if (!f.existsSync()) {
        continue;
      }
      fontFiles.add(f);
      break;
    }
  }

  if (fontFiles.isNotEmpty) {
    final buffers = <Uint8List>[
      for (final f in fontFiles) await f.readAsBytes(),
    ];
    for (final family in const ["Roboto", "SF Pro Text", ".SF Pro Text"]) {
      final loader = FontLoader(family);
      for (final bytes in buffers) {
        loader.addFont(Future.syncValue(ByteData.view(bytes.buffer)));
      }
      await loader.load();
    }
  }

  // Load an emoji font (e.g., extracted AppleColorEmoji.ttf via IOS_MESSENGER_QA_EMOJI_FONT
  // or Flutter SDK's NotoColorEmoji.ttf) so color emojis render crisply in QA snapshots.
  const customEmojiFont = String.fromEnvironment("IOS_MESSENGER_QA_EMOJI_FONT");
  final emojiCandidates = <String>[
    if (customEmojiFont.isNotEmpty) customEmojiFont,
    "${resolvedDir.path}/../../../../../engine/src/flutter/txt/third_party/fonts/NotoColorEmoji.ttf",
    "/Volumes/Dock-Drive/Dev-Libs/flutter/engine/src/flutter/txt/third_party/fonts/NotoColorEmoji.ttf",
  ];
  for (final path in emojiCandidates) {
    final emojiFile = File(path);
    if (!emojiFile.existsSync()) {
      continue;
    }
    final bytes = await emojiFile.readAsBytes();
    for (final family in const ["Apple Color Emoji", "Noto Color Emoji"]) {
      final loader = FontLoader(family)
        ..addFont(Future.syncValue(ByteData.view(bytes.buffer)));
      await loader.load();
    }
    break;
  }

  // Load CupertinoIcons font directly from rootBundle if available.
  try {
    final cupertinoBytes = await rootBundle.load(
      "packages/cupertino_icons/assets/CupertinoIcons.ttf",
    );
    final loader = FontLoader("packages/cupertino_icons/CupertinoIcons")
      ..addFont(Future.syncValue(cupertinoBytes));
    await loader.load();
  } catch (_) {
    // Fallback gracefully if asset path differs.
  }
}
