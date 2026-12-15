import "dart:io";
import "dart:ui" as ui;

import "package:example_docs/app.dart";
import "package:example_docs/features/workspace/docs_models.dart";
import "package:example_docs/features/workspace/docs_workspace_screen.dart";
import "package:example_docs/infrastructure/editor/document/docs_attributions.dart";
import "package:example_docs/infrastructure/editor/document/docs_nodes.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Deterministic visual QA capture test rendering desktop 1440×900 PNGs with
/// real system/Material fonts loaded (zero Ahem boxes).
///
/// Only writes files when `DOCS_CAPTURE_DIR` environment variable or
/// `--dart-define=SUPER_DOCS_HERO_OUT=...` is set.
void main() {
  final outDirPath = Platform.environment["DOCS_CAPTURE_DIR"];
  const superDocsHeroOut = String.fromEnvironment("SUPER_DOCS_HERO_OUT");

  testWidgets(
    "capture Google Docs visual QA screenshots",
    skip: outDirPath == null || outDirPath.isEmpty,
    (tester) async {
      await _loadRealTestFonts();

      final outDir = Directory(outDirPath!);
      if (!outDir.existsSync()) {
        outDir.createSync(recursive: true);
      }

      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final boundaryKey = GlobalKey();

      Future<void> capture(String filename, Widget app) async {
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundaryKey,
            child: app,
          ),
        );
        await tester.pumpAndSettle();

        final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 1.0));
        final byteData = await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.png));
        final bytes = byteData!.buffer.asUint8List();
        File("${outDir.path}/$filename").writeAsBytesSync(bytes);
        image!.dispose();
      }

      // 1. Default Paged Workspace with Left Tabs, Pill Toolbar, Ruler, US Letter Sheet & Margin Comments
      await capture(
        "01_paged_workspace_comments.png",
        const DocsApp(key: ValueKey("cap_1")),
      );

      // 2. Pageless Mode with Full-Bleed Cover Image & Collapsed Left Sidebar
      await capture(
        "02_pageless_cover_collapsible.png",
        const DocsApp(
          key: ValueKey("cap_2"),
          initialPageless: true,
          initialShowLeftSidebar: false,
        ),
      );

      // 3. Suggesting Mode (`#D3E3FD` pill) + Docked `#F0F4F9` Comments Sidebar
      await capture(
        "03_suggesting_comments_sidebar.png",
        const DocsApp(
          key: ValueKey("cap_3"),
          initialEditingMode: DocsEditingMode.suggesting,
          initialRightSidebar: DocsRightSidebarKind.comments,
        ),
      );

      // 4. Inline `@` Search Menu Popover over active document
      await capture(
        "04_at_search_menu_smart_chips.png",
        const DocsApp(
          key: ValueKey("cap_4"),
          initialOpenAtMenu: true,
        ),
      );

      // 5. Blank Document with `#EFF4F8` Quick-Insert Chips
      await capture(
        "05_blank_quick_insert_chips.png",
        const DocsApp(
          key: ValueKey("cap_5"),
          initialBlankDocument: true,
        ),
      );

      // 6. `.MD` Markdown Badge + Paged Blue Line Numbers & Non-Printing Pilcrows
      await capture(
        "06_non_printing_line_numbers_md.png",
        const DocsApp(
          key: ValueKey("cap_6"),
          initialMarkdownBadge: true,
          initialShowNonPrintingChars: true,
          initialShowLineNumbers: true,
        ),
      );
    },
  );

  testWidgets(
    "capture Super Docs 2x hero screenshot",
    skip: superDocsHeroOut.isEmpty,
    (tester) async {
      await _loadRealTestFonts();

      final prevDisableShadows = debugDisableShadows;
      debugDisableShadows = false;
      tester.view.physicalSize = const Size(2400, 1520);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        debugDisableShadows = prevDisableShadows;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final showcase = _createSuperDocsShowcaseWorkspace();
      final boundaryKey = GlobalKey();

      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: MaterialApp(
            title: "Super Docs",
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.light,
              fontFamily: DocsThemeData.uiFontFamily,
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF1B6EF3),
                brightness: Brightness.light,
                surface: DocsThemeData.pageSheet,
              ),
              scaffoldBackgroundColor: DocsThemeData.canvasPagedBackground,
            ),
            home: DocsWorkspaceScreen(
              initialDocumentTitle: showcase.documentTitle,
              initialTabs: showcase.tabs,
              initialTabId: showcase.tabs.first.id,
              initialComments: showcase.comments,
              initialSuggestions: showcase.suggestions,
              initialShowLeftSidebar: true,
              initialRightSidebar: DocsRightSidebarKind.none,
              showCollaboratorBadge: false,
              leadingLogoOverride: const _SuperDocsHeroLogoMark(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final outFile = File(superDocsHeroOut);
      if (!outFile.parent.existsSync()) {
        outFile.parent.createSync(recursive: true);
      }

      final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 2.0));
      final byteData = await tester.runAsync(() => image!.toByteData(format: ui.ImageByteFormat.png));
      outFile.writeAsBytesSync(byteData!.buffer.asUint8List());
      image!.dispose();
    },
  );
}

/// Builds a 100% original workspace for the Super Docs marketing webpage hero
/// screenshot (zero target-brand trademarks or copied target-site sample text).
({
  String documentTitle,
  List<DocsInitialTabSpec> tabs,
  List<DocsCommentThread> comments,
  List<DocsSuggestionItem> suggestions,
}) _createSuperDocsShowcaseWorkspace() {
  const briefTabId = "tab_brief";
  const readinessTabId = "tab_readiness";
  const architectureTabId = "tab_architecture";
  const timelineTabId = "tab_timeline";
  const fieldNotesTabId = "tab_field_notes";

  const commentId = "hero_comment_1";

  const introPlain =
      "Autumn brings our new multi-tab canvas to every team across desktop and web. "
      "Before Friday's design sign-off, we want to finalize offline sync latency and "
      "share interactive milestone updates directly inline.";
  final introSpans = AttributedSpans();
  final highlightStart = introPlain.indexOf("finalize offline sync latency");
  introSpans.addAttribution(
    newAttribution: const DocsCommentAttribution(commentId),
    start: highlightStart,
    end: highlightStart + "finalize offline sync latency".length - 1,
  );

  final metaLine = AttributedText(
    "Lead: ",
    null,
    {
      6: const PeopleChipPlaceholder(
        id: "hero_chip_maya",
        name: "Maya Lin",
        email: "maya@northstar.studio",
        role: "Product Design Lead",
        avatarColor: Color(0xFF1B6EF3),
      ),
    },
  ).copyAndAppend(
    AttributedText(
      "  •  Target ",
      null,
      {
        12: DateChipPlaceholder(
          id: "hero_chip_date",
          date: DateTime(2026, 10, 14),
        ),
      },
    ),
  ).copyAndAppend(
    AttributedText(
      "  •  ",
      null,
      {
        5: DropdownChipPlaceholder.projectStatus(
          id: "hero_chip_status",
          selectedIndex: 1,
        ),
      },
    ),
  );

  final briefDoc = MutableDocument(
    nodes: [
      ParagraphNode(
        id: "hero_title",
        text: AttributedText("Autumn Launch Plan"),
        metadata: const {"blockType": docsTitleBlockAttribution},
      ),
      ParagraphNode(
        id: "hero_subtitle",
        text: AttributedText("Northstar Studio  •  Collaborative Document Workspace"),
        metadata: const {"blockType": docsSubtitleBlockAttribution},
      ),
      ParagraphNode(
        id: "hero_meta",
        text: metaLine,
      ),
      ParagraphNode(
        id: "hero_h1_goals",
        text: AttributedText("1. Release Goals"),
        metadata: const {"blockType": header1Attribution},
      ),
      ParagraphNode(
        id: "hero_intro",
        text: AttributedText(introPlain, introSpans),
      ),
      ListItemNode.unordered(
        id: "hero_bullet_1",
        text: AttributedText(
          "Instant Smart Chips: Insert People, Dates, Status Dropdowns, and Voting chips inline with the @ menu.",
          AttributedSpans(
            attributions: [
              const SpanMarker(attribution: boldAttribution, offset: 0, markerType: SpanMarkerType.start),
              const SpanMarker(attribution: boldAttribution, offset: 19, markerType: SpanMarkerType.end),
            ],
          ),
        ),
      ),
      ListItemNode.unordered(
        id: "hero_bullet_2",
        text: AttributedText(
          "Keyboard-first review: Accept tracked suggestions, resolve comment threads, and jump between tabs without leaving the home row.",
          AttributedSpans(
            attributions: [
              const SpanMarker(attribution: boldAttribution, offset: 0, markerType: SpanMarkerType.start),
              const SpanMarker(attribution: boldAttribution, offset: 21, markerType: SpanMarkerType.end),
            ],
          ),
        ),
      ),
      ParagraphNode(
        id: "hero_h2_checklist",
        text: AttributedText("2. Pre-Launch Checklist"),
        metadata: const {"blockType": header2Attribution},
      ),
      TaskNode(
        id: "hero_check_1",
        text: AttributedText("Verify collapsible headings and cover banners in Pageless mode"),
        isComplete: true,
      ),
      TaskNode(
        id: "hero_check_2",
        text: AttributedText("Finalize crisp contrast for nested tables and syntax-highlighted code blocks"),
        isComplete: false,
      ),
      TaskNode(
        id: "hero_check_3",
        text: AttributedText("Publish team release notes with interactive status dropdowns"),
        isComplete: false,
      ),
    ],
  );

  MutableDocument stubDoc(String title, String body) => MutableDocument(
        nodes: [
          ParagraphNode(
            id: "${title}_h1",
            text: AttributedText(title),
            metadata: const {"blockType": header1Attribution},
          ),
          ParagraphNode(
            id: "${title}_p",
            text: AttributedText(body),
          ),
        ],
      );

  return (
    documentTitle: "Autumn Launch Plan",
    tabs: [
      DocsInitialTabSpec(
        id: briefTabId,
        title: "Launch Brief",
        emoji: "🚀",
        document: briefDoc,
      ),
      DocsInitialTabSpec(
        id: readinessTabId,
        title: "Readiness",
        emoji: "📋",
        parentId: briefTabId,
        document: stubDoc("Readiness Checklist", "Launch sign-off metrics and rollout milestones."),
      ),
      DocsInitialTabSpec(
        id: architectureTabId,
        title: "Architecture",
        emoji: "⚙️",
        parentId: briefTabId,
        document: stubDoc("Workspace Architecture", "Document tabs, rulers, and custom inline blocks."),
      ),
      DocsInitialTabSpec(
        id: timelineTabId,
        title: "Timeline",
        emoji: "🗓️",
        document: stubDoc("Release Timeline", "Key dates for beta feedback and launch week."),
      ),
      DocsInitialTabSpec(
        id: fieldNotesTabId,
        title: "Field Notes",
        emoji: "🔍",
        document: stubDoc("Customer Field Notes", "Observations from early design studio partners."),
      ),
    ],
    comments: [
      DocsCommentThread(
        id: commentId,
        tabId: briefTabId,
        anchorNodeId: "hero_intro",
        quotedText: "finalize offline sync latency",
        authorName: "Maya Lin",
        authorInitials: "ML",
        avatarColor: const Color(0xFF1B6EF3),
        timestamp: "2:14 PM",
        body: "Benchmarks are under 45 ms on desktop—let's include the updated chart in Readiness.",
        emojiReactions: const {"🙌": 3, "✨": 2},
      ),
    ],
    suggestions: const <DocsSuggestionItem>[],
  );
}

/// Twin-sheet cobalt Super Docs emblem rendered in the hero app window header.
class _SuperDocsHeroLogoMark extends StatelessWidget {
  const _SuperDocsHeroLogoMark();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(28, 32),
      painter: _SuperDocsHeroLogoPainter(),
    );
  }
}

class _SuperDocsHeroLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Back layered sheet (subtle sky-indigo plane)
    final backRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, h * 0.10, w * 0.78, h * 0.86),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(backRect, Paint()..color = const Color(0xFFA8C7FA));

    // Front document sheet with clean architectural folded top-right corner
    final left = w * 0.18;
    final right = w;
    const top = 0.0;
    final bottom = h * 0.90;
    final fold = w * 0.28;
    const r = 3.5;

    final frontPath = Path()
      ..moveTo(left + r, top)
      ..lineTo(right - fold, top)
      ..lineTo(right, top + fold)
      ..lineTo(right, bottom - r)
      ..quadraticBezierTo(right, bottom, right - r, bottom)
      ..lineTo(left + r, bottom)
      ..quadraticBezierTo(left, bottom, left, bottom - r)
      ..lineTo(left, top + r)
      ..quadraticBezierTo(left, top, left + r, top)
      ..close();
    canvas.drawPath(frontPath, Paint()..color = const Color(0xFF1B6EF3));

    // Deep cobalt folded corner plane
    final foldPath = Path()
      ..moveTo(right - fold, top)
      ..lineTo(right, top + fold)
      ..lineTo(right - fold, top + fold)
      ..close();
    canvas.drawPath(foldPath, Paint()..color = const Color(0xFF0B47B0));

    // Crisp editorial white text bars
    final linePaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final x1 = left + (right - left) * 0.22;
    final x2 = right - (right - left) * 0.22;
    final x3 = right - (right - left) * 0.38;
    canvas
      ..drawLine(Offset(x1, bottom * 0.48), Offset(x2, bottom * 0.48), linePaint)
      ..drawLine(Offset(x1, bottom * 0.63), Offset(x2, bottom * 0.63), linePaint)
      ..drawLine(Offset(x1, bottom * 0.78), Offset(x3, bottom * 0.78), linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
    "/System/Library/Fonts/SFNS.ttf",
  ];

  final arialFonts = <String>[
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
    "/System/Library/Fonts/Supplemental/Arial Italic.ttf",
    "/System/Library/Fonts/Supplemental/Arial Bold Italic.ttf",
    ...sansFonts,
  ];

  final monoFonts = <String>[
    "/System/Library/Fonts/SFNSMono.ttf",
    "/System/Library/Fonts/Supplemental/Courier New.ttf",
  ];

  await loadFamily(".AppleSystemUIFont", sansFonts);
  await loadFamily("Roboto", sansFonts);
  await loadFamily("Arial", arialFonts);
  await loadFamily("Roboto Mono", monoFonts);
  await loadFamily("Menlo", monoFonts);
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
