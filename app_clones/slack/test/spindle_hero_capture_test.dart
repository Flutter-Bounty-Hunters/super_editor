import "dart:io";
import "dart:ui" as ui;

import "package:flutter/foundation.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/domain/slack_seed_data.dart";
import "package:slack/domain/slack_workspace_controller.dart";
import "package:slack/features/composer/slack_message_composer.dart";
import "package:slack/features/workspace/slack_workspace_shell.dart";
import "package:slack/infrastructure/editor/document/slack_mrkdwn_serializer.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";
import "package:super_editor/super_editor.dart";

/// Opt-in test that captures a crisp 2x Retina full-window screenshot of the Spindle
/// showcase workspace for the Super Editor marketing website (`/spindle`).
///
/// Run:
///   flutter test test/spindle_hero_capture_test.dart \
///     --dart-define=SPINDLE_HERO_OUT=../../website/assets/images/spindle_hero_window.png
void main() {
  const heroOutPath = String.fromEnvironment("SPINDLE_HERO_OUT");

  testWidgets(
    "captures 2x Spindle showcase hero window screenshot",
    skip: heroOutPath.isEmpty,
    (tester) async {
      await tester.runAsync(_loadRealFonts);

      final prevShadows = debugDisableShadows;
      final prevPlatform = debugDefaultTargetPlatformOverride;
      debugDisableShadows = false;
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDisableShadows = prevShadows);
      addTearDown(() => debugDefaultTargetPlatformOverride = prevPlatform);

      tester.view.devicePixelRatio = 2.0;
      tester.view.physicalSize = const Size(2400, 1520); // 1200x760 logical @ 2x
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = SlackWorkspaceController(
        seedWorkspace: _createSpindleShowcaseWorkspace(),
        paletteOverride: _spindleLightPalette,
      );
      addTearDown(controller.dispose);

      SlackComposerHandle? composerHandle;
      final boundaryKey = GlobalKey();

      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              fontFamily: SlackTypography.primaryFontFamily,
              fontFamilyFallback: SlackTypography.fontFamilyFallback,
              useMaterial3: true,
            ),
            home: SlackWorkspaceShell(
              controller: controller,
              onMainComposerReady: (handle) => composerHandle = handle,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Seed a crisp formatted draft in the active composer so the hero shows live rich authoring.
      final handle = composerHandle;
      if (handle != null) {
        final draftDoc = parseSlackMrkdwn(
          "*Release notes* look sharp — looping in @priya before we tag `v3.2` for #product-launch.",
          usersByHandle: controller.usersByHandle,
          channelsByName: controller.channelsByName,
          currentUserId: controller.currentUserId,
        );
        final targetNode = handle.document.first as ParagraphNode;
        final sourceNode = draftDoc.first as ParagraphNode;
        handle.document.replaceNodeById(
          targetNode.id,
          ParagraphNode(
            id: targetNode.id,
            text: sourceNode.text.copy(),
            metadata: Map<String, dynamic>.from(sourceNode.metadata),
          ),
        );
        final endOffset = sourceNode.text.length;
        handle.editor.execute([
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(
                nodeId: targetNode.id,
                nodePosition: TextNodePosition(offset: endOffset),
              ),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
        await tester.pumpAndSettle();
      }

      await tester.runAsync(() async {
        final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2.0);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();

        final outFile = File(heroOutPath);
        outFile.parent.createSync(recursive: true);
        outFile.writeAsBytesSync(bytes!.buffer.asUint8List());
      });

      expect(File(heroOutPath).existsSync(), isTrue);
    },
  );
}

/// Spindle showcase light palette: shifts the sidebar chrome to Spindle's Deep Indigo
/// while preserving crisp high-contrast white message & composer surfaces.
const _spindleLightPalette = SlackPalette(
  mode: SlackColorMode.light,
  topTitlebarBg: Color(0xFF1F1B54),
  primaryNavRailBg: Color(0xFF1F1B54),
  primaryNavActiveTile: Color(0x33FFFFFF),
  channelSidebarBg: Color(0xFF282368),
  searchBarFill: Color(0xFF423C8A),
  sidebarSelectedChannelPill: Color(0xFFF2F1FF),
  sidebarSelectedChannelInk: Color(0xFF1F1B54),
  sidebarHoverPill: Color(0x22FFFFFF),
  sidebarDefaultInk: Color(0xFFFFFFFF),
  sidebarMutedInk: Color(0xCCDDDDF8),
  sidebarDivider: Color(0x26FFFFFF),
  mainCanvasBg: Color(0xFFFFFFFF),
  threadPanelBg: Color(0xFFFFFFFF),
  composerBg: Color(0xFFFFFFFF),
  composerToolbarBg: Color(0xFFF8F8F8),
  composerPlusButtonBg: Color(0xFFF2F2F2),
  composerActiveFormatPill: Color(0xFFEAEAEA),
  composerBorder: Color(0xFFDDDDDD),
  composerFocusedBorder: Color(0xFF868686),
  messageHoverBg: Color(0xFFF8F8F8),
  messageHighlightBg: Color(0xFFFFFAE0),
  inlineCodeBg: Color(0xFFF6F6F6),
  inlineCodeBorder: Color(0xFFDADADA),
  inlineCodeInk: Color(0xFFC01343),
  codeBlockBg: Color(0xFFF8F8F8),
  codeBlockBorder: Color(0xFFDDDDDD),
  codeGutterBg: Color(0xFFF3F3F3),
  blockquoteBar: Color(0xFFDDDDDD),
  reactionPillBg: Color(0xFFF2F2F2),
  reactionPillActiveBg: Color(0xFFEEF0FF),
  reactionPillActiveBorder: Color(0xFF4F46E5),
  mentionChipBg: Color(0xFFE5F7FD),
  selfMentionChipBg: Color(0x66F2C744),
  huddleBannerBg: Color(0xFFDCFFF2),
  huddleLiveBadgeBg: Color(0xFF007A5A),
  sendButtonActiveBg: Color(0xFF007A5A),
  sendButtonDisabledBg: Color(0x00000000),
  sendIconDisabledInk: Color(0xFFBBBBBB),
  linkAndMentionBlue: Color(0xFF1264A3),
  autocompleteSelectedRowBg: Color(0xFF1264A3),
  emojiMatchHighlightBg: Color(0xFFF2C744),
  panelDivider: Color(0xFFE2E2E2),
  destructiveRed: Color(0xFFC01343),
  presenceActiveGreen: Color(0xFF2ACA41),
  primaryInk: Color(0xFF1D1C1D),
  headerTitleInk: Color(0xFF1D1C1D),
  secondaryMutedInk: Color(0xFF616061),
  tertiaryMutedInk: Color(0xFF757475),
  popoverBg: Color(0xFFFFFFFF),
  popoverBorder: Color(0xFFDDDDDD),
  appBadgeBg: Color(0xFFECECEC),
  appBadgeInk: Color(0xFF616061),
  tableHeaderBg: Color(0xFFFAFAFA),
  tableBorder: Color(0xFFDDDDDD),
  syntaxKeyword: Color(0xFF4F46E5),
  syntaxString: Color(0xFF0B7A4B),
  syntaxComment: Color(0xFF757475),
  syntaxNumber: Color(0xFFB45309),
);

SlackSeedWorkspace _createSpindleShowcaseWorkspace() {
  const maya = SlackUser(
    id: "u_maya",
    handle: "maya",
    displayName: "Maya Lin",
    title: "Head of Product",
    avatarColor: Color(0xFF4F46E5),
    initials: "ML",
    presence: SlackPresence.active,
    statusEmoji: "✨",
    statusText: "Shipping v3.2",
  );
  const devon = SlackUser(
    id: "u_devon",
    handle: "devon",
    displayName: "Devon Brooks",
    title: "Staff Systems Engineer",
    avatarColor: Color(0xFF007A5A),
    initials: "DB",
    presence: SlackPresence.active,
  );
  const priya = SlackUser(
    id: "u_priya",
    handle: "priya",
    displayName: "Priya Patel",
    title: "Design Systems Lead",
    avatarColor: Color(0xFFD97706),
    initials: "PP",
    presence: SlackPresence.active,
  );
  const samira = SlackUser(
    id: "u_samira",
    handle: "samira",
    displayName: "Samira Okafor",
    title: "Release Engineering",
    avatarColor: Color(0xFFE11D48),
    initials: "SO",
    presence: SlackPresence.active,
  );
  const jonah = SlackUser(
    id: "u_jonah",
    handle: "jonah",
    displayName: "Jonah Park",
    title: "Frontend Architect",
    avatarColor: Color(0xFF0284C7),
    initials: "JP",
    presence: SlackPresence.away,
  );

  final users = <SlackUser>[maya, devon, priya, samira, jonah];
  final usersByHandle = {for (final u in users) u.handle: u};

  const channels = <SlackChannel>[
    SlackChannel(
      id: "ch_launch",
      name: "product-launch",
      kind: SlackChannelKind.publicChannel,
      section: "Channels",
      topic: "v3.2 launch readiness & release milestones",
      memberIds: ["u_maya", "u_devon", "u_priya", "u_samira", "u_jonah"],
      hasActiveHuddle: false,
    ),
    SlackChannel(
      id: "ch_engineering",
      name: "engineering",
      kind: SlackChannelKind.publicChannel,
      section: "Channels",
      topic: "Architecture, PR reviews, and build pipeline",
      memberIds: ["u_maya", "u_devon", "u_samira", "u_jonah"],
      unreadCount: 3,
    ),
    SlackChannel(
      id: "ch_tokens",
      name: "design-tokens",
      kind: SlackChannelKind.publicChannel,
      section: "Channels",
      topic: "Color ramps, typography scale, and surface tokens",
      memberIds: ["u_maya", "u_priya", "u_jonah"],
    ),
    SlackChannel(
      id: "ch_ship_log",
      name: "ship-log",
      kind: SlackChannelKind.publicChannel,
      section: "Channels",
      topic: "Weekly milestones and changelog highlights",
      memberIds: ["u_maya", "u_devon", "u_priya", "u_samira"],
    ),
    SlackChannel(
      id: "ch_security",
      name: "release-ops",
      kind: SlackChannelKind.privateChannel,
      section: "Channels",
      topic: "Staging checks and rollout coordination",
      memberIds: ["u_maya", "u_devon", "u_samira"],
      unreadCount: 1,
    ),
    SlackChannel(
      id: "dm_devon",
      name: "Devon Brooks",
      kind: SlackChannelKind.directMessage,
      section: "Direct messages",
      dmUserId: "u_devon",
      memberIds: ["u_maya", "u_devon"],
    ),
    SlackChannel(
      id: "dm_priya",
      name: "Priya Patel",
      kind: SlackChannelKind.directMessage,
      section: "Direct messages",
      dmUserId: "u_priya",
      memberIds: ["u_maya", "u_priya"],
    ),
    SlackChannel(
      id: "dm_samira",
      name: "Samira Okafor",
      kind: SlackChannelKind.directMessage,
      section: "Direct messages",
      dmUserId: "u_samira",
      memberIds: ["u_maya", "u_samira"],
    ),
  ];

  final channelsByName = {
    for (final c in channels)
      if (c.kind != SlackChannelKind.directMessage) c.name: c,
  };

  MutableDocument doc(String mrkdwn) => parseSlackMrkdwn(
        mrkdwn,
        usersByHandle: usersByHandle,
        channelsByName: channelsByName,
        currentUserId: maya.id,
      );

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day, 10, 12);

  final launchMessages = <SlackMessage>[
    SlackMessage(
      id: "m_launch_1",
      channelId: "ch_launch",
      authorId: "u_maya",
      sentAt: today,
      document: doc(
        "## v3.2 Launch Readiness\n"
        "Hey @devon and @priya — final milestone matrix for #product-launch is green across every target:",
      ),
      tables: const [
        SlackTableData(
          headers: ["Workstream", "Owner", "Status"],
          rows: [
            ["Rich Composer & Tables", "Devon Brooks", "Ready"],
            ["Indigo Surface Tokens", "Priya Patel", "Approved"],
            ["Staging Canary Rollout", "Samira Okafor", "In progress"],
          ],
        ),
      ],
      reactions: const [
        SlackReaction(emoji: "🚀", shortcode: "rocket", userIds: ["u_maya", "u_devon", "u_priya", "u_samira"]),
        SlackReaction(emoji: "✅", shortcode: "white_check_mark", userIds: ["u_devon", "u_priya"]),
      ],
    ),
    SlackMessage(
      id: "m_launch_2",
      channelId: "ch_launch",
      authorId: "u_priya",
      sentAt: today.add(const Duration(minutes: 6)),
      document: doc(
        "Updated #design-tokens with our final contrast ramp: #4F46E5 primary action, #007A5A send state, and #F4EFE6 warm surface.\n"
        "```dart\n"
        "final theme = SpindleTheme.indigo(accent: Color(0xFF4F46E5));\n"
        'await workspace.publishRelease("v3.2.0");\n'
        "```",
      ),
      reactions: const [
        SlackReaction(emoji: "🎨", shortcode: "art", userIds: ["u_maya", "u_jonah", "u_devon"]),
      ],
      replies: [
        SlackMessage(
          id: "m_launch_2_r1",
          channelId: "ch_launch",
          authorId: "u_devon",
          sentAt: today.add(const Duration(minutes: 9)),
          document: doc("Contrast passes AAA on white and warm cream. Merging the token update now."),
        ),
        SlackMessage(
          id: "m_launch_2_r2",
          channelId: "ch_launch",
          authorId: "u_samira",
          sentAt: today.add(const Duration(minutes: 12)),
          document: doc("Canary build is green — zero regressions across desktop and web."),
        ),
      ],
    ),
  ];

  return SlackSeedWorkspace(
    workspaceName: "Spindle Labs",
    currentUser: maya,
    users: users,
    channels: channels,
    messagesByChannel: {
      "ch_launch": launchMessages,
      "ch_engineering": [
        SlackMessage(
          id: "m_eng_1",
          channelId: "ch_engineering",
          authorId: "u_devon",
          sentAt: today,
          document: doc("All `v3.2` integration checks passed in 42 seconds."),
        ),
      ],
      "ch_tokens": const [],
      "ch_ship_log": const [],
      "ch_security": const [],
      "dm_devon": const [],
      "dm_priya": const [],
      "dm_samira": const [],
    },
    scheduledMessages: const [],
  );
}

Future<void> _loadRealFonts() async {
  Future<void> loadFamily(String family, List<String> paths) async {
    final existing = paths.where((p) => File(p).existsSync()).toList();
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
