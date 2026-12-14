import "dart:io";
import "dart:ui" as ui;

import "package:example_docs/app.dart";
import "package:example_docs/features/workspace/docs_models.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

/// Deterministic visual QA capture test rendering desktop 1440×900 PNGs with
/// real system/Material fonts loaded (zero Ahem boxes).
///
/// Only writes files when `DOCS_CAPTURE_DIR` environment variable is set.
void main() {
  final outDirPath = Platform.environment["DOCS_CAPTURE_DIR"];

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
