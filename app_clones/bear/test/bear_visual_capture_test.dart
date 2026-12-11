import "dart:io";
import "dart:ui" as ui;

import "package:bear/app.dart";
import "package:bear/domain/bear_note.dart";
import "package:bear/domain/sample_notes.dart";
import "package:bear/editor/bear_callout_component.dart";
import "package:bear/editor/bear_rich_nodes.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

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

      // 10. Slice 3: All 5 Callout blocks ("Callouts" note matching 07_callouts_all_5.png)
      await tester.tap(find.byKey(const Key("note_card_note-callouts-showcase")));
      await capture("10_bear_slice3_callouts_all_5.png");

      // 11. Slice 3: 3-Tab Info Panel — Table Of Contents tab ("My 3D printing journal")
      await tester.tap(find.byKey(const Key("note_card_note-3d-printing-journal")));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.byKey(const Key("bear_info_button")));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const Key("bear_info_tab_toc")));
      await capture("11_bear_slice3_info_panel_toc.png");

      // Tap "Print queue" in TOC so the heading is focused and its gutter fold chevron is visible
      await tester.tap(find.byKey(const Key("bear_toc_item_h2_print_queue")));
      await tester.pump(const Duration(milliseconds: 200));

      // 12. Slice 3: 3-Tab Info Panel — Backlinks tab
      await tester.tap(find.byKey(const Key("bear_info_tab_backlinks")));
      await capture("12_bear_slice3_info_panel_backlinks.png");

      // Close info panel
      await tester.tap(find.byKey(const Key("bear_info_button")));
      await tester.pump(const Duration(milliseconds: 200));

      // 13. Slice 3: Section Folding (`···` pill on folded "Print queue" heading)
      await tester.tap(find.byKey(const Key("bear_fold_chevron_h2_print_queue")));
      await capture("13_bear_slice3_section_folding.png");

      // Unfold again before Find & Replace capture
      await tester.tap(find.byKey(const Key("bear_folded_pill_h2_print_queue")));
      await tester.pump(const Duration(milliseconds: 200));

      // 14. Slice 3: Find & Replace Bar + yellow active & blue inactive match highlights
      await tester.tap(find.byKey(const Key("bear_more_button")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Find & Replace"));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key("bear_find_input")), "print");
      await tester.enterText(find.byKey(const Key("bear_replace_input")), "3D print");
      await capture("14_bear_slice3_find_and_replace.png");

      // Close Find & Replace bar
      await tester.tap(find.byKey(const Key("bear_find_close")));
      await tester.pumpAndSettle();

      // 15. Slice 3: Live `[[wikilink]]` Autocomplete Popover anchored directly under the trigger token
      final superEditor = tester.widget<SuperEditor>(find.byType(SuperEditor));
      final editor = superEditor.editor;
      final bodyNode = editor.document.getNodeAt(1)! as ParagraphNode;
      final originalLength = bodyNode.text.length;
      const triggerText = " [[My 3D printing journal/";
      editor.execute([
        InsertTextRequest(
          documentPosition: DocumentPosition(
            nodeId: bodyNode.id,
            nodePosition: TextNodePosition(offset: originalLength),
          ),
          textToInsert: triggerText,
          attributions: const {},
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: bodyNode.id,
              nodePosition: TextNodePosition(offset: originalLength + triggerText.length),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      // Pump twice so DocumentLayout finishes laying out the inserted text before anchoring the popover
      await tester.pump();
      await capture("15_bear_slice3_wikilink_autocomplete.png");

      // Clean up temporary trigger text using a fresh lookup so offsets match the mutated node
      final updatedBody = editor.document.getNodeById(bodyNode.id)! as ParagraphNode;
      editor.execute([
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: bodyNode.id, nodePosition: TextNodePosition(offset: originalLength)),
            extent: DocumentPosition(
              nodeId: bodyNode.id,
              nodePosition: TextNodePosition(offset: updatedBody.text.length),
            ),
          ),
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: bodyNode.id,
              nodePosition: TextNodePosition(offset: originalLength),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pump(const Duration(milliseconds: 200));

      // Reveal the top toolbar via mouse movement after typing (Bear's authentic auto-hide behavior)
      final mouse = await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(900, 200));
      await mouse.moveTo(const Offset(950, 200));
      await tester.pumpAndSettle();

      // 16. Slice 3: Typewriter Mode active with caret centered vertically
      await tester.tap(find.byKey(const Key("bear_more_button")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Typewriter Mode"));
      await tester.pumpAndSettle();
      await capture("16_bear_slice3_typewriter_mode.png");
    },
  );

  const elephantHeroOut = String.fromEnvironment("ELEPHANT_HERO_OUT");

  testWidgets(
    "captures Elephant hero full-window screenshot at 2x Retina (1200x760)",
    skip: elephantHeroOut.isEmpty,
    (tester) async {
      await tester.runAsync(_loadRealTestFonts);

      tester.view
        ..devicePixelRatio = 2.0
        ..physicalSize = const Size(2400, 1520);
      addTearDown(tester.view.reset);

      final notes = _createElephantHeroNotes();
      final boundaryKey = GlobalKey();

      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Stack(
              children: [
                BearApp(
                  initialNotes: notes,
                  initialSelectedNoteId: "note-3d-printing-journal",
                ),
                // Authentic macOS window traffic lights nestled inside the reserved sidebar header slot.
                const Positioned(
                  left: 22,
                  top: 22,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _HeroTrafficLight(color: Color(0xFFFF5F57)),
                      SizedBox(width: 8),
                      _HeroTrafficLight(color: Color(0xFFFEBC2E)),
                      SizedBox(width: 8),
                      _HeroTrafficLight(color: Color(0xFF28C840)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final pngBytes = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        return byteData!.buffer.asUint8List();
      });

      final outFile = File(elephantHeroOut);
      outFile.parent.createSync(recursive: true);
      outFile.writeAsBytesSync(pngBytes!);
    },
  );
}

List<BearNote> _createElephantHeroNotes() {
  final sourceNotes = createInitialBearNotes();
  return [
    for (final note in sourceNotes) _sanitizeNoteForElephant(note),
  ];
}

BearNote _sanitizeNoteForElephant(BearNote note) {
  final nodes = <DocumentNode>[];
  for (var i = 0; i < note.document.nodeCount; i++) {
    final node = note.document.getNodeAt(i)!;
    if (note.id == "note-3d-printing-journal" &&
        node is ParagraphNode &&
        node.getMetadataValue(NodeMetadata.blockType) == blockquoteAttribution) {
      // Elevate the working theory callout in the hero note to mirror the iconic callout look.
      nodes.add(
        BearCalloutNode(
          id: node.id,
          calloutType: BearCalloutType.important,
          text: AttributedText("Every problem can be solved with one more prototype."),
        ),
      );
      continue;
    }

    if (node is ParagraphNode) {
      final sanitized = _replaceBearInAttributedText(node.text);
      if (sanitized != null) {
        nodes.add(
          ParagraphNode(
            id: node.id,
            text: sanitized,
            metadata: Map<String, dynamic>.from(node.metadata),
          ),
        );
        continue;
      }
    } else if (node is BearPdfAttachmentNode && node.previewSummary.toLowerCase().contains("bear")) {
      nodes.add(
        BearPdfAttachmentNode(
          id: node.id,
          fileName: node.fileName,
          fileSize: node.fileSize,
          dateLabel: node.dateLabel,
          previewSummary: node.previewSummary.replaceAll(RegExp("bear", caseSensitive: false), "food"),
          previewBullets: node.previewBullets,
        ),
      );
      continue;
    }

    nodes.add(node);
  }

  return BearNote(
    id: note.id,
    updatedAt: note.updatedAt,
    createdAt: note.createdAt,
    document: MutableDocument(nodes: nodes),
    isPinned: note.isPinned,
    isLocked: note.isLocked,
    isArchived: note.isArchived,
    isTrashed: note.isTrashed,
    thumbnailAccentColor: note.thumbnailAccentColor,
    thumbnailIcon: note.thumbnailIcon,
    attachmentBadgeLabel: note.attachmentBadgeLabel,
  );
}

AttributedText? _replaceBearInAttributedText(AttributedText text) {
  final raw = text.toPlainText();
  if (!raw.toLowerCase().contains("bear")) {
    return null;
  }

  var updated = text;
  const replacements = <String, String>{
    "Bear 3.0.7 clone": "Elephant notes app",
    "Bear's": "Elephant's",
    "Bear": "Elephant",
    "#bear": "#elephant",
    "bear": "food",
  };

  for (final entry in replacements.entries) {
    while (true) {
      final index = updated.toPlainText().indexOf(entry.key);
      if (index < 0) {
        break;
      }
      final attrs = updated.getAllAttributionsAt(index);
      updated = updated.removeRegion(startOffset: index, endOffset: index + entry.key.length);
      updated = updated.insertString(
        textToInsert: entry.value,
        startOffset: index,
        applyAttributions: attrs,
      );
    }
  }
  return updated;
}

class _HeroTrafficLight extends StatelessWidget {
  const _HeroTrafficLight({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 12,
      height: 12,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.black.withValues(alpha: 0.16),
            width: 0.5,
          ),
        ),
      ),
    );
  }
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
