import "dart:io";
import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/app.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

/// On-demand visual verification capture test (`1280×800`) for Obsidian 1.15.1.
///
/// Run with:
/// `flutter test test/obsidian_visual_capture_test.dart --dart-define=OBSIDIAN_CAPTURE_DIR=<path>`
void main() {
  const captureDir = String.fromEnvironment("OBSIDIAN_CAPTURE_DIR");

  testWidgets(
    "captures Obsidian 1.15.1 visual reference states at 1280x800",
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

      Future<void> pumpScene(Widget app) async {
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundaryKey,
            child: app,
          ),
        );
      }

      // 01. Dark Default Workspace ("Writing is telepathy", matching S01)
      await pumpScene(
        const ObsidianApp(
          key: ValueKey("scene-01"),
          initialDarkTheme: true,
          initialSelectedNoteId: "note-writing-is-telepathy",
        ),
      );
      await capture("01_obsidian_dark_default.png");

      // 02. Light Default Workspace ("Writing is telepathy", matching S02/S03)
      await pumpScene(
        const ObsidianApp(
          key: ValueKey("scene-02"),
          initialDarkTheme: false,
          initialSelectedNoteId: "note-writing-is-telepathy",
        ),
      );
      await capture("02_obsidian_light_default.png");

      // 03. Light Workspace with Ribbon + YAML Properties ("Start Here", matching S04)
      await pumpScene(
        const ObsidianApp(
          key: ValueKey("scene-03"),
          initialDarkTheme: false,
          initialShowRibbon: true,
          initialSelectedNoteId: "note-start-here",
        ),
      );
      await capture("03_obsidian_properties_and_ribbon.png");

      // 04. Dark Command Palette Modal (`⌘P`, matching S06)
      await pumpScene(
        const ObsidianApp(
          key: ValueKey("scene-04"),
          initialDarkTheme: true,
          initialShowRibbon: true,
          initialSelectedNoteId: "note-writing-is-telepathy",
          initialCommandPaletteOpen: true,
        ),
      );
      await capture("04_obsidian_command_palette.png");

      // 05. Stacked Tabs Mode (matching S07)
      await pumpScene(
        const ObsidianApp(
          key: ValueKey("scene-05"),
          initialDarkTheme: false,
          initialStackedTabs: true,
          initialSelectedNoteId: "note-writing-is-telepathy",
          initialOpenNoteIds: [
            "note-evergreen-notes",
            "note-on-writing",
            "note-calmness",
            "note-writing-is-telepathy",
          ],
        ),
      );
      await capture("05_obsidian_stacked_tabs.png");

      // 06. Split Panes — Live Preview vs Reading View (matching S08)
      await pumpScene(
        const ObsidianApp(
          key: ValueKey("scene-06"),
          initialDarkTheme: true,
          initialShowLeftSidebar: false,
          initialSelectedNoteId: "note-formatting-highlights",
          initialSplitNoteId: "note-formatting-highlights",
          initialSplitViewMode: ObsidianViewMode.reading,
        ),
      );
      await capture("06_obsidian_split_live_vs_reading.png");

      // 07. Visual Table Editor ("Mineral Hardness", matching S10)
      await pumpScene(
        const ObsidianApp(
          key: ValueKey("scene-07"),
          initialDarkTheme: false,
          initialSelectedNoteId: "note-mineral-hardness",
        ),
      );
      await capture("07_obsidian_visual_table_light.png");

      // 08. All 13 Callouts Showcase Dark (matching S11)
      await pumpScene(
        const ObsidianApp(
          key: ValueKey("scene-08"),
          initialDarkTheme: true,
          initialSelectedNoteId: "note-callouts-showcase",
        ),
      );
      await capture("08_obsidian_callouts_dark.png");

      // 09. Formatting, v1.14 6-Color Highlights & Right Sidebar Outline (matching S12/S14)
      await pumpScene(
        const ObsidianApp(
          key: ValueKey("scene-09"),
          initialDarkTheme: true,
          initialSelectedNoteId: "note-formatting-highlights",
          initialShowRightSidebar: true,
          initialRightSidebarTab: ObsidianRightSidebarTab.outline,
        ),
      );
      await capture("09_obsidian_highlights_and_outline.png");

      // 10. Embeds & Media (Resizable Image + Live Transclusion) + Backlinks Sidebar (matching S15/S16)
      await pumpScene(
        const ObsidianApp(
          key: ValueKey("scene-10"),
          initialDarkTheme: false,
          initialSelectedNoteId: "note-embeds-media",
          initialShowRightSidebar: true,
          initialRightSidebarTab: ObsidianRightSidebarTab.backlinks,
        ),
      );
      await capture("10_obsidian_embeds_and_backlinks.png");
    },
  );

  const amberHeroOut = String.fromEnvironment("AMBER_HERO_OUT");
  testWidgets(
    "captures 2x Retina Amber showcase hero window at 1200x760",
    skip: amberHeroOut.isEmpty,
    (tester) async {
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = true);
      await tester.runAsync(_loadRealTestFonts);

      await tester.binding.setSurfaceSize(const Size(1200, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: ObsidianApp(
            key: const ValueKey("amber-hero-window"),
            initialDarkTheme: true,
            initialShowLeftSidebar: true,
            initialShowRightSidebar: false,
            initialNotes: _createAmberShowcaseVault(),
            initialSelectedNoteId: "amber-time-capsules",
            initialOpenNoteIds: const [
              "amber-time-capsules",
              "amber-field-notebook",
              "amber-baltic-specimens",
            ],
            vaultName: "Amber Vault",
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

      final outFile = File(amberHeroOut);
      outFile.parent.createSync(recursive: true);
      outFile.writeAsBytesSync(pngBytes!);
    },
  );
}

AttributedText _amberRich(List<(String text, Set<Attribution> attrs)> segments) {
  final buffer = StringBuffer();
  final markers = <SpanMarker>[];
  var offset = 0;
  for (final (segment, attrs) in segments) {
    if (segment.isEmpty) {
      continue;
    }
    buffer.write(segment);
    for (final attr in attrs) {
      markers
        ..add(SpanMarker(attribution: attr, offset: offset, markerType: SpanMarkerType.start))
        ..add(SpanMarker(attribution: attr, offset: offset + segment.length - 1, markerType: SpanMarkerType.end));
    }
    offset += segment.length;
  }
  return AttributedText(buffer.toString(), AttributedSpans(attributions: markers));
}

ParagraphNode _amberHeading(String id, int level, String text) {
  return ParagraphNode(
    id: id,
    text: AttributedText(text),
    metadata: {
      NodeMetadata.blockType: obsidianHeaderAttributionForLevel(level),
    },
  );
}

ObsidianNote _amberStubNote({
  required String id,
  required String title,
  String folder = "",
  String? backlinkTarget,
}) {
  return ObsidianNote(
    id: id,
    title: title,
    folder: folder,
    document: MutableDocument(
      nodes: [
        ParagraphNode(
          id: "${id}_p1",
          text: backlinkTarget != null
              ? _amberRich([
                  ("Related to ", const {}),
                  (backlinkTarget, {ObsidianWikiLinkAttribution(targetNoteTitle: backlinkTarget)}),
                  (".", const {}),
                ])
              : AttributedText("Working notes for $title."),
        ),
      ],
    ),
  );
}

List<ObsidianNote> _createAmberShowcaseVault() {
  return [
    ObsidianNote(
      id: "amber-time-capsules",
      title: "Time-capsule notes",
      folder: "Ideas",
      isBookmarked: true,
      properties: const [
        ObsidianProperty(
          key: "aliases",
          type: ObsidianPropertyType.list,
          listValues: ["Time Capsules", "Context Preservation"],
        ),
        ObsidianProperty(
          key: "tags",
          type: ObsidianPropertyType.tags,
          listValues: ["archive", "thinking"],
        ),
        ObsidianProperty(
          key: "related",
          type: ObsidianPropertyType.text,
          textValue: "[[Field Notebook]]",
        ),
        ObsidianProperty(
          key: "last updated",
          type: ObsidianPropertyType.dateTime,
          textValue: "12/13/2026, 09:40 AM",
        ),
      ],
      document: MutableDocument(
        nodes: [
          ParagraphNode(
            id: "atc_tags",
            text: _amberRich([
              ("#archive", {obsidianTagAttribution}),
            ]),
          ),
          ParagraphNode(
            id: "atc_from",
            text: _amberRich([
              ("Inspired by ", const {}),
              (
                "The Long Now",
                {const ObsidianWikiLinkAttribution(targetNoteTitle: "The Long Now")},
              ),
            ]),
          ),
          _amberHeading("atc_h2_context", 2, "Preserve context, not just conclusions"),
          ParagraphNode(
            id: "atc_p1",
            text: _amberRich([
              ("A finished conclusion rarely ages well on its own. What keeps a note useful years later is the ", const {}),
              ("original context", {obsidianDefaultHighlightAttribution}),
              (" — the sparks and questions around it:", const {}),
            ]),
          ),
          ListItemNode.unordered(
            id: "atc_li1",
            text: _amberRich([
              ("Capture the spark", {boldAttribution}),
              (" — record why an observation surprised you before hindsight smooths it over", const {}),
            ]),
          ),
          ListItemNode.unordered(
            id: "atc_li2",
            text: _amberRich([
              ("Link the terrain", {boldAttribution}),
              (" — tie neighboring threads together so your future self can step right back in", const {}),
            ]),
          ),
          _amberHeading("atc_h2_excerpt", 2, "Excerpt"),
          ParagraphNode(
            id: "atc_quote",
            text: AttributedText(
              "Every notebook is a small geological record. Leave a raw sentence undisturbed long enough "
              "and it hardens into evidence — not just of what you knew, but of how you were looking at "
              "the world on an ordinary afternoon. When you return seasons later, a single detail can "
              "reopen the entire line of thought.",
            ),
            metadata: const {
              NodeMetadata.blockType: blockquoteAttribution,
            },
          ),
          _amberHeading("atc_h2_next", 2, "Next steps"),
          TaskNode(
            id: "atc_task1",
            isComplete: true,
            text: _amberRich([
              ("Cross-reference with ", const {}),
              ("Field Notebook", {const ObsidianWikiLinkAttribution(targetNoteTitle: "Field Notebook")}),
            ]),
          ),
          TaskNode(
            id: "atc_task2",
            isComplete: false,
            text: _amberRich([
              ("Compare patterns in ", const {}),
              ("Compound curiosity", {const ObsidianWikiLinkAttribution(targetNoteTitle: "Compound curiosity")}),
            ]),
          ),
        ],
      ),
    ),
    _amberStubNote(
      id: "amber-slow-reading",
      title: "Slow reading habits",
      folder: "Clippings",
    ),
    _amberStubNote(
      id: "amber-daily",
      title: "2026-12-13",
      folder: "Daily",
    ),
    _amberStubNote(
      id: "amber-compound-curiosity",
      title: "Compound curiosity",
      folder: "Ideas",
      backlinkTarget: "Time-capsule notes",
    ),
    _amberStubNote(
      id: "amber-thinking-on-paper",
      title: "Thinking on paper",
      folder: "Ideas",
      backlinkTarget: "Time-capsule notes",
    ),
    _amberStubNote(
      id: "amber-baltic-specimens",
      title: "Baltic Specimens",
      folder: "Projects",
    ),
    _amberStubNote(
      id: "amber-studio-redesign",
      title: "Studio Redesign",
      folder: "Projects",
    ),
    _amberStubNote(
      id: "amber-callouts",
      title: "Callouts & Snippets",
      folder: "References",
    ),
    _amberStubNote(
      id: "amber-formatting",
      title: "Formatting Guide",
      folder: "References",
    ),
    _amberStubNote(
      id: "amber-long-now",
      title: "The Long Now",
      folder: "References",
      backlinkTarget: "Time-capsule notes",
    ),
    _amberStubNote(
      id: "amber-field-notebook",
      title: "Field Notebook",
      backlinkTarget: "Time-capsule notes",
    ),
    _amberStubNote(
      id: "amber-start-here",
      title: "Start Here",
    ),
  ];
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
  ];

  await loadFamily("Inter", sansFonts);
  await loadFamily("Roboto", sansFonts);
  await loadFamily("SF Pro Text", ["/System/Library/Fonts/SFNS.ttf"]);
  await loadFamily(".AppleSystemUIFont", ["/System/Library/Fonts/SFNS.ttf"]);
  await loadFamily("Apple Symbols", ["/System/Library/Fonts/Apple Symbols.ttf"]);
  await loadFamily("SF Mono", ["/System/Library/Fonts/SFNSMono.ttf"]);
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
