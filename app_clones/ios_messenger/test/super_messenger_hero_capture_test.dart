import "dart:convert";
import "dart:io";
import "dart:typed_data";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:ios_messenger/domain/messages_controller.dart";
import "package:ios_messenger/domain/messages_models.dart";
import "package:ios_messenger/domain/messages_seed_data.dart";
import "package:ios_messenger/screens/conversation_screen.dart";
import "package:ios_messenger/screens/messages_inbox_screen.dart";
import "package:ios_messenger/theme/messages_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

void main() {
  const heroOutDir = String.fromEnvironment("SUPER_MESSENGER_HERO_DIR");

  testWidgets(
    "captures 2x Retina mobile phone hero screenshots for Super Messenger webpage",
    skip: heroOutDir.isEmpty,
    (tester) async {
      await tester.runAsync(_loadRealTestFonts);

      final prevShadows = debugDisableShadows;
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = prevShadows);

      const phoneLogicalSize = Size(390, 780);
      await tester.binding.setSurfaceSize(phoneLogicalSize);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() async {
        await tester.binding.setSurfaceSize(null);
        tester.view.resetDevicePixelRatio();
      });

      final outDirectory = Directory(heroOutDir)..createSync(recursive: true);

      Future<void> captureBoundary(GlobalKey key, String filename) async {
        await tester.runAsync(() async {
          final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2.0);
          final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          File("${outDirectory.path}/$filename").writeAsBytesSync(byteData!.buffer.asUint8List());
        });
      }

      Widget wrapMobileApp(GlobalKey key, Widget child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          scrollBehavior: const MaterialScrollBehavior().copyWith(scrollbars: false),
          theme: ThemeData(
            brightness: Brightness.light,
            fontFamily: "Roboto",
            fontFamilyFallback: MessagesTypography.fontFallback,
            scaffoldBackgroundColor: MessagesPalette.light.canvasBackground,
            colorScheme: ColorScheme.light(
              primary: MessagesPalette.light.sendButtonBlue,
              surface: MessagesPalette.light.canvasBackground,
            ),
            useMaterial3: true,
          ),
          home: RepaintBoundary(
            key: key,
            child: child,
          ),
        );
      }

      // 1. Mobile Inbox Screen (390x780 @ 2x = 780x1560)
      final inboxController = _createSuperMessengerHeroController();
      addTearDown(inboxController.dispose);
      final inboxKey = GlobalKey();
      await tester.pumpWidget(
        wrapMobileApp(
          inboxKey,
          MessagesInboxScreen(
            controller: inboxController,
            onOpenThread: inboxController.selectThread,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 160));
      await captureBoundary(inboxKey, "super_messenger_hero_inbox.png");

      // 2. Mobile Primary Group Conversation Screen (Coastline Crew)
      final convoController = _createSuperMessengerHeroController();
      addTearDown(convoController.dispose);
      final convoKey = GlobalKey();
      await tester.pumpWidget(
        wrapMobileApp(
          convoKey,
          ConversationScreen(
            controller: convoController,
            onNavigateToInbox: () {},
            showTopHeader: true,
            showTransportBanner: false,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));

      _insertComposerDraft(tester, "Bringing fresh croissants!");
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      _scrollConversationToBottom(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));
      await captureBoundary(convoKey, "super_messenger_hero_conversation.png");

      // 3. Mobile Luminous Backdrop + Photo Stack Screen (Nora Alvarez, Aurora)
      final backdropController = _createSuperMessengerHeroController(initialThreadId: "sm_nora");
      addTearDown(backdropController.dispose);
      final backdropKey = GlobalKey();
      await tester.pumpWidget(
        wrapMobileApp(
          backdropKey,
          ConversationScreen(
            controller: backdropController,
            onNavigateToInbox: () {},
            showTopHeader: true,
            showTransportBanner: false,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));

      _insertComposerDraft(tester, "Love how these turned out!");
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));
      _scrollConversationToBottom(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));
      await captureBoundary(backdropKey, "super_messenger_hero_backdrop.png");

      expect(File("${outDirectory.path}/super_messenger_hero_inbox.png").existsSync(), isTrue);
      expect(File("${outDirectory.path}/super_messenger_hero_conversation.png").existsSync(), isTrue);
      expect(File("${outDirectory.path}/super_messenger_hero_backdrop.png").existsSync(), isTrue);
    },
  );
}

void _insertComposerDraft(WidgetTester tester, String draftText) {
  final superEditor = tester.widget<SuperEditor>(
    find.byKey(const Key("messages_super_editor")),
  );
  final nodeId = superEditor.editor.document.first.id;
  superEditor.editor.execute([
    ChangeSelectionRequest(
      DocumentSelection.collapsed(
        position: DocumentPosition(
          nodeId: nodeId,
          nodePosition: const TextNodePosition(offset: 0),
        ),
      ),
      SelectionChangeType.placeCaret,
      SelectionReason.userInteraction,
    ),
    InsertPlainTextAtCaretRequest(draftText),
  ]);
}

void _scrollConversationToBottom(WidgetTester tester) {
  final listView = tester.widget<ListView>(
    find.byKey(const Key("conversation_message_list")),
  );
  final scrollController = listView.controller;
  if (scrollController != null && scrollController.hasClients) {
    scrollController.jumpTo(scrollController.position.maxScrollExtent);
  }
}

MessagesController _createSuperMessengerHeroController({String initialThreadId = "sm_coastline"}) {
  final now = DateTime.now();

  const me = ChatParticipant(
    id: currentUserId,
    fullName: "Jordan Lee",
    shortName: "Jordan",
    initials: "JL",
    avatarColor: Color(0xFF0071E3),
    isMe: true,
  );
  const maya = ChatParticipant(
    id: "maya",
    fullName: "Maya Lin",
    shortName: "Maya",
    initials: "ML",
    avatarColor: Color(0xFFAF52DE),
  );
  const devon = ChatParticipant(
    id: "devon",
    fullName: "Devon Park",
    shortName: "Devon",
    initials: "DP",
    avatarColor: Color(0xFF30B0C7),
  );
  const samir = ChatParticipant(
    id: "samir",
    fullName: "Samir Patel",
    shortName: "Samir",
    initials: "SP",
    avatarColor: Color(0xFFFF9500),
  );
  const nora = ChatParticipant(
    id: "nora",
    fullName: "Nora Alvarez",
    shortName: "Nora",
    initials: "NA",
    avatarColor: Color(0xFF34C759),
  );
  const clara = ChatParticipant(
    id: "clara",
    fullName: "Clara Kim",
    shortName: "Clara",
    initials: "CK",
    avatarColor: Color(0xFFFF2D55),
  );
  const owen = ChatParticipant(
    id: "owen",
    fullName: "Owen Ross",
    shortName: "Owen",
    initials: "OR",
    avatarColor: Color(0xFF5856D6),
  );

  final formattedReply = AttributedText(
    "Count me in! I'll pack the pour-over kit and leave at 6:30 sharp.",
  )
      .addAttribution(boldAttribution, const SpanRange(0, 11))
      .addAttribution(italicsAttribution, const SpanRange(53, 62));

  final coastlineThread = ConversationThread(
    id: "sm_coastline",
    title: "Coastline Crew",
    transport: MessageTransport.iMessage,
    participants: const [maya, devon, samir, me],
    messages: [
      ChatMessage(
        id: "sm_m1",
        senderId: "maya",
        sentAt: now.subtract(const Duration(minutes: 14)),
        text: AttributedText(
          "Bluff cabin is confirmed for Saturday — who's driving up early?",
        ),
        tapbacks: const [
          TapbackReaction(kind: TapbackKind.love, senderId: "devon"),
          TapbackReaction(kind: TapbackKind.love, senderId: currentUserId),
        ],
      ),
      ChatMessage(
        id: "sm_m2",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(minutes: 10)),
        text: formattedReply,
        deliveryStatus: DeliveryStatus.read,
        readAt: now.subtract(const Duration(minutes: 9)),
      ),
      ChatMessage(
        id: "sm_m3",
        senderId: "devon",
        sentAt: now.subtract(const Duration(minutes: 6)),
        text: AttributedText("Sunday Morning Trail"),
        poll: const MessagePoll(
          id: "sm_poll_trail",
          options: [
            PollOption(
              id: "opt_bluff",
              text: "Cypress Bluff Loop",
              voterIds: ["maya", "devon", currentUserId],
            ),
            PollOption(
              id: "opt_cove",
              text: "Tidepool Cove",
              voterIds: ["samir"],
            ),
            PollOption(
              id: "opt_ridge",
              text: "Redwood Overlook",
              voterIds: [],
            ),
          ],
        ),
      ),
      ChatMessage(
        id: "sm_m4",
        senderId: "samir",
        sentAt: now.subtract(const Duration(minutes: 2)),
        text: AttributedText(""),
        audio: const AudioAttachment(
          id: "sm_audio_1",
          durationSeconds: 11,
          transcript: "Bringing extra headlamps too in case we stay for stargazing!",
          waveformSamples: [
            0.28, 0.54, 0.82, 0.65, 0.40, 0.72, 0.94, 0.60, 0.35, 0.78,
            0.88, 0.52, 0.44, 0.70, 0.90, 0.62, 0.48, 0.80, 0.66, 0.38,
            0.55, 0.74, 0.46, 0.30,
          ],
        ),
      ),
    ],
  );

  final auroraReply = AttributedText(
    "Obsessed with these! That golden ridge shot is pure magic.",
  ).addAttribution(boldAttribution, const SpanRange(0, 19));

  final noraThread = ConversationThread(
    id: "sm_nora",
    title: "Nora Alvarez",
    transport: MessageTransport.iMessage,
    participants: const [nora, me],
    unreadCount: 2,
    backgroundStyle: ConversationBackgroundStyle.aurora,
    messages: [
      ChatMessage(
        id: "sm_n1",
        senderId: "nora",
        sentAt: now.subtract(const Duration(minutes: 22)),
        text: AttributedText("Just finished editing the Big Sur sunset selects!"),
      ),
      ChatMessage(
        id: "sm_n2",
        senderId: "nora",
        sentAt: now.subtract(const Duration(minutes: 20)),
        text: AttributedText(""),
        photos: samplePhotoGallery.take(3).toList(),
        tapbacks: const [
          TapbackReaction(kind: TapbackKind.love, senderId: currentUserId),
        ],
      ),
      ChatMessage(
        id: "sm_n3",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(minutes: 18)),
        text: auroraReply,
        deliveryStatus: DeliveryStatus.read,
        readAt: now.subtract(const Duration(minutes: 17)),
      ),
      ChatMessage(
        id: "sm_n4",
        senderId: "nora",
        sentAt: now.subtract(const Duration(minutes: 14)),
        text: AttributedText("Pick your favorite two and I'll print them for the cabin."),
      ),
    ],
  );

  final studioThread = ConversationThread(
    id: "sm_studio",
    title: "Product Studio",
    transport: MessageTransport.iMessage,
    participants: const [clara, owen, me],
    unreadCount: 1,
    messages: [
      ChatMessage(
        id: "sm_s1",
        senderId: "clara",
        sentAt: now.subtract(const Duration(minutes: 42)),
        text: AttributedText("Motion pass on the spring curves feels super crisp now."),
      ),
    ],
  );

  final samirThread = ConversationThread(
    id: "sm_samir",
    title: "Samir Patel",
    transport: MessageTransport.iMessage,
    participants: const [samir, me],
    messages: [
      ChatMessage(
        id: "sm_p1",
        senderId: "samir",
        sentAt: now.subtract(const Duration(hours: 2)),
        text: AttributedText("Grabbed the trail map PDF for this weekend."),
      ),
    ],
  );

  final claraThread = ConversationThread(
    id: "sm_clara",
    title: "Clara Kim",
    transport: MessageTransport.iMessage,
    participants: const [clara, me],
    messages: [
      ChatMessage(
        id: "sm_c1",
        senderId: currentUserId,
        sentAt: now.subtract(const Duration(hours: 5)),
        text: AttributedText("Coffee at 9:30 tomorrow before the design critique?"),
        deliveryStatus: DeliveryStatus.read,
      ),
    ],
  );

  final owenThread = ConversationThread(
    id: "sm_owen",
    title: "Owen Ross",
    transport: MessageTransport.rcs,
    participants: const [owen, me],
    messages: [
      ChatMessage(
        id: "sm_o1",
        senderId: "owen",
        sentAt: now.subtract(const Duration(days: 1)),
        text: AttributedText("Just landed! Catching a cab downtown now."),
      ),
    ],
  );

  return MessagesController(
    initialThreads: [
      coastlineThread,
      noraThread,
      studioThread,
      samirThread,
      claraThread,
      owenThread,
    ],
    initialThreadId: initialThreadId,
  );
}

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

  final appleEmojiTtc = File("/System/Library/Fonts/Apple Color Emoji.ttc");
  if (appleEmojiTtc.existsSync()) {
    final ttfBytes = _extractTtcFace0(appleEmojiTtc.readAsBytesSync());
    if (ttfBytes != null) {
      await loadBytes("Apple Color Emoji", [ttfBytes]);
    }
  }
}

Uint8List? _extractTtcFace0(Uint8List ttc) {
  if (ttc.length < 16) {
    return null;
  }
  if (ttc[0] != 0x74 || ttc[1] != 0x74 || ttc[2] != 0x63 || ttc[3] != 0x66) {
    return ttc;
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
    tableRecords.add((tag: tag, checksum: checksum, origOffset: origOffset, length: length));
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
