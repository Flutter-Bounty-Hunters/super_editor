import "dart:io";
import "dart:ui" as ui;

import "package:bear/app.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

/// On-demand visual verification capture test (`1280×800`).
///
/// Run with:
///   flutter test test/bear_visual_capture_test.dart --dart-define=BEAR_CAPTURE_DIR=/tmp/bear_preview
void main() {
  const captureDir = String.fromEnvironment("BEAR_CAPTURE_DIR");

  testWidgets(
    "captures Bear 3.0.7 Tier 1 reference states at 1280x800",
    skip: captureDir.isEmpty,
    (tester) async {
      await tester.runAsync(_loadRealTestFonts);

      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final outDir = Directory(captureDir)..createSync(recursive: true);
      final boundaryKey = GlobalKey();

      Future<void> capture(String filename) async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final pngBytes = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1.0);
          final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          return byteData!.buffer.asUint8List();
        });
        File("${outDir.path}/$filename").writeAsBytesSync(pngBytes!);
      }

      // 1. Light default 3-pane window ("My 3D printing journal")
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: const BearApp(),
        ),
      );
      await capture("01_bear_light_default.png");

      // 2. Light window with bottom Formatting Bar + Info Popover open
      await tester.tap(find.byKey(const Key("bear_biu_button")));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.byKey(const Key("bear_info_button")));
      await capture("02_bear_light_formatting_and_info.png");

      // 3. Light window on "Gamepad stand ideas" (4-level red bullets + todos)
      await tester.tap(find.byKey(const Key("bear_info_button")));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const Key("note_card_note-gamepad-stand")));
      await capture("03_bear_light_lists_and_todos.png");

      // 4. Dark theme toggle
      await tester.tap(find.byKey(const Key("bear_sidebar_theme_button")));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const Key("note_card_note-3d-printing-journal")));
      await capture("04_bear_dark_theme.png");

      // Switch back to Light theme for Slice 2 visual proofs
      await tester.tap(find.byKey(const Key("bear_sidebar_theme_button")));
      await tester.pump(const Duration(milliseconds: 200));
      // Close bottom BIU bar so Slice 2 rich blocks have full vertical viewport
      await tester.tap(find.byKey(const Key("bear_biu_button")));
      await tester.pump(const Duration(milliseconds: 200));

      // 5. Slice 2: Editable Bear Table ("Filament experiments")
      await tester.tap(find.byKey(const Key("note_card_note-filament-experiments")));
      await capture("05_bear_slice2_table.png");

      // 6. Slice 2: Compact PDF chip + Link Preview card + Click-to-play GIF ("USA National Parks!")
      await tester.tap(find.byKey(const Key("note_card_note-national-parks")));
      await capture("06_bear_slice2_media_pdf_linkpreview.png");

      // 7. Slice 2: Expanded PDF Full-Page Preview + Edit Link Preview Dialog
      await tester.tap(find.text("Security Information"));
      await capture("07_bear_slice2_pdf_expanded.png");

      // Collapse PDF back & open Edit Link Preview dialog on Link Preview card
      await tester.tap(find.text("Security Information"));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byTooltip("Edit Link Preview"));
      await capture("08_bear_slice2_edit_link_dialog.png");

      // Close dialog, switch to hero note, and scroll down to show resizable image + footnote
      await tester.tap(find.text("Cancel"));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const Key("note_card_note-3d-printing-journal")));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.drag(find.byKey(const ValueKey("bear_editor_note-3d-printing-journal")), const Offset(0, -650));
      await capture("09_bear_slice2_media_and_footnote.png");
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

  // Locate Flutter SDK material_fonts relative to `flutter` binary if available.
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

  await loadFamily("Avenir Next", sansFonts);
  await loadFamily("Roboto", sansFonts);
  await loadFamily("Georgia", [
    "/System/Library/Fonts/Supplemental/Georgia.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Italic.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Bold.ttf",
    "/System/Library/Fonts/Supplemental/Georgia Bold Italic.ttf",
    ...sansFonts,
  ]);
  await loadFamily("Menlo", ["/System/Library/Fonts/SFNSMono.ttf"]);
  if (materialFonts.isNotEmpty) {
    await loadFamily("MaterialIcons", ["$materialFonts/MaterialIcons-Regular.otf"]);
  }

  final cupertinoFont = _findCupertinoIconsFont();
  if (cupertinoFont != null) {
    await loadFamily("packages/cupertino_icons/CupertinoIcons", [cupertinoFont]);
    await loadFamily("CupertinoIcons", [cupertinoFont]);
  }
}

String? _findCupertinoIconsFont() {
  var dir = Directory.current;
  for (var depth = 0; depth < 6; depth++) {
    final packageConfig = File("${dir.path}/.dart_tool/package_config.json");
    if (packageConfig.existsSync()) {
      final text = packageConfig.readAsStringSync();
      final match = RegExp(r'"rootUri"\s*:\s*"file://([^"]*cupertino_icons[^"]*)"').firstMatch(text);
      if (match != null) {
        final candidate = "${Uri.decodeFull(match.group(1)!)}/assets/CupertinoIcons.ttf";
        if (File(candidate).existsSync()) {
          return candidate;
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
