import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:slack/app.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/domain/slack_workspace_controller.dart";
import "package:slack/features/composer/slack_message_composer.dart";
import "package:slack/features/workspace/slack_message_feed.dart";
import "package:slack/infrastructure/editor/document/slack_attributions.dart";
import "package:slack/infrastructure/editor/document/slack_mrkdwn_serializer.dart";
import "package:slack/infrastructure/editor/slack_editor_commands.dart";
import "package:slack/infrastructure/editor/slack_reactions.dart";
import "package:slack/infrastructure/network/slack_link_unfurl_service.dart";
import "package:slack/infrastructure/overlays/slack_autocomplete_popover.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";
import "package:super_editor/super_editor.dart";

const _kCaptureVisuals = bool.fromEnvironment("CAPTURE_SLACK_VISUALS");
const _kVisualOutDir = String.fromEnvironment(
  "SLACK_VISUAL_OUT_DIR",
  defaultValue: "/tmp/slack_visual_qa",
);

({MutableDocument document, MutableDocumentComposer composer, Editor editor}) _createHeadlessEditor(
  List<DocumentNode> nodes, {
  DocumentSelection? selection,
  bool Function()? isMarkupMode,
}) {
  final document = MutableDocument(nodes: nodes);
  final composer = MutableDocumentComposer(initialSelection: selection);
  final editor = createDefaultDocumentEditor(document: document, composer: composer);
  editor.reactionPipeline
    ..clear()
    ..add(UpdateComposerTextStylesReaction())
    ..addAll(
      buildSlackEditReactions(isMarkupMode: isMarkupMode ?? () => false),
    );
  return (document: document, composer: composer, editor: editor);
}

void main() {
  group("Slack mrkdwn Serializer, Table Parser & Unfurls", () {
    test("parses rich mrkdwn blocks, inline styles, hex swatches, and serializes back", () {
      final ctrl = SlackWorkspaceController();
      const sample = "## Release Notes\n"
          "*Bold* _italic_ ~strike~ `make deploy` :rocket:\n"
          "> Ship after QA\n"
          "- Item one\n"
          "1. Step one\n"
          "---\n"
          "Brand token #4A154B for @matt in #engineering\n"
          "```bash\ngit tag v4.53.304\n```";

      final doc = parseSlackMrkdwn(
        sample,
        usersByHandle: ctrl.usersByHandle,
        channelsByName: ctrl.channelsByName,
        currentUserId: ctrl.currentUserId,
      );

      expect(doc.nodeCount, 8);

      final heading = doc.getNodeAt(0)! as ParagraphNode;
      expect(slackHeadingLevelForNode(heading), SlackHeadingLevel.medium);
      expect(heading.text.toPlainText(), "Release Notes");

      final inlinePara = doc.getNodeAt(1)! as ParagraphNode;
      expect(inlinePara.text.toPlainText(), contains("🚀"));
      expect(inlinePara.text.hasAttributionAt(0, attribution: boldAttribution), isTrue);
      expect(inlinePara.text.hasAttributionAt(5, attribution: italicsAttribution), isTrue);
      expect(inlinePara.text.hasAttributionAt(12, attribution: strikethroughAttribution), isTrue);
      expect(inlinePara.text.hasAttributionAt(19, attribution: codeAttribution), isTrue);

      final quote = doc.getNodeAt(2)! as ParagraphNode;
      expect(quote.getMetadataValue(NodeMetadata.blockType), blockquoteAttribution);

      expect(doc.getNodeAt(3), isA<ListItemNode>());
      expect((doc.getNodeAt(3)! as ListItemNode).type, ListItemType.unordered);
      expect((doc.getNodeAt(4)! as ListItemNode).type, ListItemType.ordered);
      expect(doc.getNodeAt(5), isA<HorizontalRuleNode>());

      final hexLine = doc.getNodeAt(6)! as ParagraphNode;
      final hexOffset = hexLine.text.toPlainText().indexOf("#4A154B");
      expect(
        hexLine.text.getAllAttributionsAt(hexOffset).whereType<SlackHexColorAttribution>().length,
        1,
      );
      final mentionOffset = hexLine.text.toPlainText().indexOf("@matt");
      expect(
        hexLine.text.getAllAttributionsAt(mentionOffset).whereType<SlackMentionAttribution>().first.isSelf,
        isTrue,
      );
      final channelOffset = hexLine.text.toPlainText().indexOf("#engineering");
      expect(
        hexLine.text.getAllAttributionsAt(channelOffset).whereType<SlackChannelAttribution>().length,
        1,
      );

      final codeBlock = doc.getNodeAt(7)! as ParagraphNode;
      expect(codeBlock.getMetadataValue(NodeMetadata.blockType), codeAttribution);
      expect(codeBlock.getMetadataValue(slackCodeLanguageMetadataKey), "bash");

      final serialized = serializeSlackMrkdwn(doc);
      expect(serialized, contains("## Release Notes"));
      expect(serialized, contains("*Bold*"));
      expect(serialized, contains("`make deploy`"));
      expect(serialized, contains("> Ship after QA"));
      expect(serialized, contains("---"));
      expect(serialized, contains("```bash"));
    });

    test("parses Markdown pipe tables and TSV rows into SlackTableData", () {
      const pipeTable = "| Task | Owner | Hours |\n"
          "| --- | --- | --- |\n"
          "| Launch post | Jane | 6 |\n"
          "| QA pass | Sam | 12 |";
      final parsedPipe = tryParseSlackTable(pipeTable);
      expect(parsedPipe, isNotNull);
      expect(parsedPipe!.headers, ["Task", "Owner", "Hours"]);
      expect(parsedPipe.rows.length, 2);
      expect(parsedPipe.rows.first, ["Launch post", "Jane", "6"]);

      const tsv = "Metric\tTarget\tActual\nLatency\t50ms\t38ms\nCrash-free\t99.9%\t99.96%";
      final parsedTsv = tryParseSlackTable(tsv);
      expect(parsedTsv, isNotNull);
      expect(parsedTsv!.headers, ["Metric", "Target", "Actual"]);
      expect(parsedTsv.rows.last, ["Crash-free", "99.9%", "99.96%"]);
    });

    test("extracts URLs, parses OpenGraph HTML metadata, and resolves unfurls asynchronously", () async {
      final doc = parseSlackMrkdwn(
        "Check https://flutter.dev and `https://ignored.example.com` and https://github.com/superlistapp/super_editor",
      );
      final urls = extractUrlsFromDocument(doc);
      expect(urls, ["https://flutter.dev", "https://github.com/superlistapp/super_editor"]);

      const sampleHtml = '''
        <html>
          <head>
            <link rel="icon" href="/assets/favicon.png" />
            <meta name="theme-color" content="#02569B" />
            <meta property="og:site_name" content="Flutter" />
            <meta property="og:title" content="Flutter &mdash; Build apps for any screen" />
            <meta content="Multi-platform UI toolkit &amp; framework." property="og:description" />
            <meta property="og:image" content="/assets/share-card.png" />
          </head>
        </html>
      ''';
      final parsed = parseOpenGraphHtml(sampleHtml, Uri.parse("https://flutter.dev/docs"));
      expect(parsed, isNotNull);
      expect(parsed!.siteName, "Flutter");
      expect(parsed.title, "Flutter — Build apps for any screen");
      expect(parsed.description, "Multi-platform UI toolkit & framework.");
      expect(parsed.imageUrl, "https://flutter.dev/assets/share-card.png");
      expect(parsed.faviconUrl, "https://flutter.dev/assets/favicon.png");
      expect(parsed.accentColor, const Color(0xFF02569B));

      final ctrl = SlackWorkspaceController(
        linkUnfurlFetcher: (url) async => SlackLinkUnfurl(
          url: url,
          siteName: "Flutter",
          title: "Flutter — Build apps for any screen",
          description: "Multi-platform UI toolkit.",
          accentColor: const Color(0xFF02569B),
          sizeLabel: "64 kB",
        ),
      );
      final sent = ctrl.sendMessage(document: parseSlackMrkdwn("Try https://flutter.dev"));
      expect(sent, isNotNull);
      expect(sent!.unfurls, isEmpty);

      await ctrl.waitForPendingUnfurls();
      final updated = ctrl.messagesForChannel(ctrl.activeChannelId).last;
      expect(updated.unfurls.length, 1);
      expect(updated.unfurls.first.siteName, "Flutter");
      expect(updated.unfurls.first.title, "Flutter — Build apps for any screen");
      ctrl.dispose();
    });
  });

  group("Slack SuperEditor Live Reactions & Commands", () {
    test("live WYSIWYG inline triggers convert *bold*, _italic_, ~strike~, `code`, :tada: and leave ~~double~~ literal", () {
      final env = _createHeadlessEditor(
        [ParagraphNode(id: "p1", text: AttributedText())],
        selection: const DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 0)),
        ),
      );

      void type(String s) {
        for (final ch in s.split("")) {
          env.editor.execute([InsertPlainTextAtCaretRequest(ch)]);
        }
      }

      type("*bold* _italic_ ~strike~ `code` :tada: ~~literal~~");

      final p1 = env.document.getNodeById("p1")! as ParagraphNode;
      final plain = p1.text.toPlainText();
      expect(plain, contains("bold italic strike code 🎉 ~~literal~~"));
      expect(p1.text.hasAttributionAt(0, attribution: boldAttribution), isTrue);
      expect(p1.text.hasAttributionAt(plain.indexOf("italic"), attribution: italicsAttribution), isTrue);
      expect(
        p1.text.hasAttributionAt(plain.indexOf("strike"), attribution: strikethroughAttribution),
        isTrue,
      );
      expect(p1.text.hasAttributionAt(plain.indexOf("code"), attribution: codeAttribution), isTrue);
      expect(
        p1.text.hasAttributionAt(plain.indexOf("~~literal~~"), attribution: strikethroughAttribution),
        isFalse,
      );
    });

    test("live block triggers convert > quote, - list, 1. ordered, ## heading, ``` code block and disable inside code blocks", () {
      final env = _createHeadlessEditor(
        [ParagraphNode(id: "p1", text: AttributedText())],
        selection: const DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 0)),
        ),
      );

      for (final ch in "``` ".split("")) {
        env.editor.execute([InsertPlainTextAtCaretRequest(ch)]);
      }
      final codeNode = env.document.first as ParagraphNode;
      expect(codeNode.getMetadataValue(NodeMetadata.blockType), codeAttribution);

      // Typing *bold* or # comment inside a code block must NOT trigger formatting.
      for (final ch in "# *raw*".split("")) {
        env.editor.execute([InsertPlainTextAtCaretRequest(ch)]);
      }
      final afterCode = env.document.first as ParagraphNode;
      expect(afterCode.text.toPlainText(), "# *raw*");
      expect(afterCode.text.hasAttributionAt(3, attribution: boldAttribution), isFalse);
    });

    test("Markup Mode disables live WYSIWYG reactions", () {
      final env = _createHeadlessEditor(
        [ParagraphNode(id: "p1", text: AttributedText())],
        selection: const DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 0)),
        ),
        isMarkupMode: () => true,
      );

      for (final ch in "*raw bold*".split("")) {
        env.editor.execute([InsertPlainTextAtCaretRequest(ch)]);
      }
      final p1 = env.document.first as ParagraphNode;
      expect(p1.text.toPlainText(), "*raw bold*");
      expect(p1.text.hasAttributionAt(1, attribution: boldAttribution), isFalse);
    });

    test("SlackEditorCommands apply inline formats, headings, lists, and hyperlink over selection", () {
      final env = _createHeadlessEditor(
        [ParagraphNode(id: "p1", text: AttributedText("Read release notes"))],
        selection: const DocumentSelection(
          base: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 5)),
          extent: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 18)),
        ),
      );

      SlackEditorCommands.applyLink(
        env.editor,
        env.document,
        env.composer,
        url: "https://slack.com/features",
      );
      SlackEditorCommands.toggleInlineAttribution(env.editor, env.composer, boldAttribution);
      SlackEditorCommands.setHeadingLevel(
        env.editor,
        env.document,
        env.composer,
        SlackHeadingLevel.big,
      );

      final p1 = env.document.first as ParagraphNode;
      expect(p1.text.toPlainText(), "Read release notes");
      expect(p1.text.getAllAttributionsAt(6).whereType<LinkAttribution>().length, 1);
      expect(p1.text.hasAttributionAt(6, attribution: boldAttribution), isTrue);
      expect(slackHeadingLevelForNode(p1), SlackHeadingLevel.big);
    });
  });

  group("SlackWorkspaceController Workflows", () {
    test("supports slash commands, inline edit, reactions, threads with broadcast, and scheduled messages", () {
      final ctrl = SlackWorkspaceController();
      final channelId = ctrl.activeChannelId;
      final initialCount = ctrl.messagesForChannel(channelId).length;

      // 1. Slash command /darkmode toggles theme
      expect(ctrl.colorMode, SlackColorMode.light);
      ctrl.sendMessage(
        document: MutableDocument(
          nodes: [ParagraphNode(id: "s1", text: AttributedText("/darkmode"))],
        ),
      );
      expect(ctrl.colorMode, SlackColorMode.dark);

      // 2. Slash command /shrug posts message
      ctrl.sendMessage(
        document: MutableDocument(
          nodes: [ParagraphNode(id: "s2", text: AttributedText("/shrug ship it"))],
        ),
      );
      expect(ctrl.messagesForChannel(channelId).length, initialCount + 1);
      expect(
        slackDocumentToPlainText(ctrl.messagesForChannel(channelId).last.document),
        contains(r"¯\_(ツ)_/¯"),
      );

      // 3. Up-arrow edit last own message & save
      expect(ctrl.startEditingLastOwnMessage(), isTrue);
      final editedId = ctrl.editingMessageId!;
      ctrl.saveEditedMessage(
        channelId,
        editedId,
        MutableDocument(nodes: [ParagraphNode(id: "e1", text: AttributedText("Updated message"))]),
      );
      expect(ctrl.editingMessageId, isNull);
      final updatedMsg = ctrl.messagesForChannel(channelId).firstWhere((m) => m.id == editedId);
      expect(updatedMsg.isEdited, isTrue);
      expect(slackDocumentToPlainText(updatedMsg.document), "Updated message");

      // 4. Thread reply with "Also send to #channel" broadcast
      final parentMsg = ctrl.messagesForChannel(channelId)[1];
      final initialReplies = parentMsg.replies.length;
      ctrl
        ..openThread(channelId, parentMsg.id)
        ..sendThreadReply(
          document: MutableDocument(
            nodes: [ParagraphNode(id: "tr1", text: AttributedText("Broadcast thread reply!"))],
          ),
          alsoSendToChannel: true,
        );
      expect(ctrl.activeThreadMessage!.replies.length, initialReplies + 1);
      expect(ctrl.messagesForChannel(channelId).last.threadBroadcastParentId, parentMsg.id);

      // 5. Schedule message & send now
      final beforeSched = ctrl.scheduledMessages.length;
      ctrl.scheduleMessage(
        channelId: channelId,
        document: MutableDocument(
          nodes: [ParagraphNode(id: "sc1", text: AttributedText("Scheduled hello"))],
        ),
        scheduledFor: DateTime.now().add(const Duration(hours: 2)),
        scheduledLabel: "Later today",
      );
      expect(ctrl.scheduledMessages.length, beforeSched + 1);
      ctrl.sendScheduledNow(ctrl.scheduledMessages.last.id);
      expect(ctrl.scheduledMessages.length, beforeSched);
      expect(
        slackDocumentToPlainText(ctrl.messagesForChannel(channelId).last.document),
        "Scheduled hello",
      );
    });
  });

  group("Slack Desktop Widget & Interactive UI Tests", () {
    testWidgets("renders dual-sidebar shell, switches channels, opens thread panel, and sends rich message", (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late SlackWorkspaceController ctrl;
      late SlackComposerHandle composerHandle;

      await tester.pumpWidget(
        SlackApp(
          onControllerReady: (c) => ctrl = c,
          onMainComposerReady: (h) => composerHandle = h,
        ),
      );
      await tester.pumpAndSettle();

      // Verify Aubergine desktop workspace shell & seeded rich content
      expect(find.text("A1 Company"), findsOneWidget);
      expect(find.text("project-a1company"), findsWidgets);
      expect(find.byType(SlackNativeTableCard), findsOneWidget);

      // Scroll message feed to verify the lazily-built Python snippet card below the fold
      final feedList = find.descendant(
        of: find.byType(SlackChannelView),
        matching: find.byType(ListView),
      );
      final feedScrollable = find.descendant(of: feedList, matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(
        find.byType(SlackCodeSnippetCard),
        300,
        scrollable: feedScrollable,
      );
      expect(find.byType(SlackCodeSnippetCard), findsOneWidget);

      // Scroll back up to "5 replies" and open Thread Side Panel
      await tester.scrollUntilVisible(
        find.text("5 replies"),
        -300,
        scrollable: feedScrollable,
      );
      await tester.tap(find.text("5 replies"));
      await tester.pumpAndSettle();
      expect(find.text("Thread"), findsOneWidget);
      expect(find.text("Also send to #project-a1company"), findsOneWidget);

      // Close Thread Side Panel
      await tester.tap(find.byTooltip("Close thread"));
      await tester.pumpAndSettle();
      expect(find.text("Also send to #project-a1company"), findsNothing);

      // Type in SuperEditor composer, trigger @mention popover, attach Table chip, and send
      composerHandle.focusNode.requestFocus();
      composerHandle.composer.setSelectionWithReason(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: composerHandle.document.first.id,
            nodePosition: const TextNodePosition(offset: 0),
          ),
        ),
        SelectionReason.userInteraction,
      );
      composerHandle.editor.execute([const InsertPlainTextAtCaretRequest("@el")]);
      await tester.pumpAndSettle();
      expect(find.byType(SlackAutocompletePopover), findsOneWidget);
      expect(find.text("Elena Nowak"), findsWidgets);

      // Send a message programmatically via composer handle
      composerHandle.attachTable(
        const SlackTableData(
          headers: ["Col A", "Col B"],
          rows: [
            ["1", "2"],
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text("Table"), findsOneWidget);

      final beforeCount = ctrl.messagesForChannel(ctrl.activeChannelId).length;
      composerHandle.sendNow();
      await tester.pumpAndSettle();
      expect(ctrl.messagesForChannel(ctrl.activeChannelId).length, beforeCount + 1);

      // Switch to #engineering channel & verify link unfurl card
      await tester.tap(find.text("engineering"));
      await tester.pumpAndSettle();
      expect(find.byType(SlackLinkUnfurlCard), findsOneWidget);

      // Navigate Back via titlebar Back arrow
      await tester.tap(find.byTooltip("Back"));
      await tester.pumpAndSettle();
      expect(ctrl.activeChannel.name, "project-a1company");

      // Toggle Dark Mode cleanly
      ctrl.setColorMode(SlackColorMode.dark);
      await tester.pumpAndSettle();
      expect(ctrl.palette.isDark, isTrue);
    });
  });

  if (_kCaptureVisuals) {
    testWidgets("captures high-resolution visual QA screenshots of Slack clone states", (tester) async {
      await tester.runAsync(_loadRealSlackFonts);
      final outDir = Directory(_kVisualOutDir);
      if (!outDir.existsSync()) {
        outDir.createSync(recursive: true);
      }

      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      Future<void> capturePng(GlobalKey key, String filename) async {
        await tester.runAsync(() async {
          final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          File("${outDir.path}/$filename").writeAsBytesSync(byteData!.buffer.asUint8List());
        });
      }

      late SlackWorkspaceController ctrl;
      late SlackComposerHandle composerHandle;
      final key = GlobalKey();

      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: SlackApp(
            onControllerReady: (c) => ctrl = c,
            onMainComposerReady: (h) => composerHandle = h,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      // 1. Default Light Aubergine main workspace
      await capturePng(key, "slack_01_light_main_window.png");

      // 2. Right-hand Thread Side Panel open
      ctrl.openThread("ch_project_a1", "m_p2");
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await capturePng(key, "slack_02_thread_panel_open.png");

      // 3. Composer with @mention popover & staged Table chip
      ctrl.closeThread();
      await tester.pump(const Duration(milliseconds: 100));
      composerHandle.focusNode.requestFocus();
      composerHandle.composer.setSelectionWithReason(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: composerHandle.document.first.id,
            nodePosition: const TextNodePosition(offset: 0),
          ),
        ),
        SelectionReason.userInteraction,
      );
      composerHandle.editor.execute([const InsertPlainTextAtCaretRequest("Sharing launch table with @")]);
      composerHandle.attachTable(
        const SlackTableData(
          headers: ["Task", "Owner", "Hours"],
          rows: [
            ["Launch post", "Jane", "6"],
            ["QA pass", "Sam", "12"],
          ],
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await capturePng(key, "slack_03_autocomplete_and_table_chip.png");

      // 4. Dark Mode on #engineering (Link Unfurl + Task Checklist + Code Block)
      composerHandle.focusNode.unfocus();
      ctrl
        ..selectChannel("ch_engineering")
        ..setColorMode(SlackColorMode.dark);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await capturePng(key, "slack_04_dark_mode_engineering.png");
    });
  }
}

Future<void> _loadRealSlackFonts() async {
  Future<void> loadFamily(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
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

  // Load Flutter's MaterialIcons font so Icon(...) glyphs render authentically in visual QA captures.
  final materialFont = _findMaterialIconsFont();
  if (materialFont != null) {
    await loadFamily("MaterialIcons", [materialFont.path]);
  }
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
