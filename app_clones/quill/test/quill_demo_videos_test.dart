import "dart:async";
import "dart:io";
import "dart:ui" as ui;

import "package:feather/features/editor/quill_default_documents.dart";
import "package:feather/features/editor/quill_editor_view.dart";
import "package:feather/infrastructure/editor/document/quill_nodes.dart";
import "package:feather/infrastructure/editor/quill_editor_commands.dart";
import "package:feather/infrastructure/theme/quill_icons.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

const _kRecordDemos = bool.fromEnvironment("QUILL_RECORD_DEMOS");
const _kOutDir = String.fromEnvironment("QUILL_DEMOS_DIR", defaultValue: "doc/demos");
const _kDemoFilter = String.fromEnvironment("QUILL_DEMO_FILTER");
const _kFps = 24;
const _kFrameDuration = Duration(microseconds: 1000000 ~/ _kFps);

bool _shouldRecord(String clipPrefix) => _kDemoFilter.isEmpty || clipPrefix.startsWith(_kDemoFilter);

/// Deterministic Flutter-to-ffmpeg feature demo recorder for the Quill v2.0.3 clone.
///
/// Planned shot list (`app_clones/quill/doc/demos/`, canonical light theme):
/// 01_inline_formatting.mp4      — Bold, Italic, Underline, Strike, Sub/Super mutual exclusion, Clean
/// 02_fonts_and_sizes.mp4        — Font Family & Size WYSIWYG dropdown pickers
/// 03_colors_and_highlights.mp4  — 35-swatch Text Color & Background Highlight popovers
/// 04_hyperlinks_snow.mp4        — Snow link creation, Visit URL | Edit | Remove preview tooltip
/// 05_lists_and_nesting.mp4      — Ordered & bulleted list autofill + 1. -> a. -> i. nesting
/// 06_checklists.mp4             — Interactive checklists (live toggle without strikethrough)
/// 07_alignment_and_rtl.mp4      — Align picker & RTL direction + align:right coupling
/// 08_code_blocks.mp4            — Atom One Dark syntax-highlighted code blocks & language picker
/// 09_formulas.mp4               — Inline KaTeX formula tooltip & rendering
/// 10_media_embeds.mp4           — Image & Video embeds with URL normalization & alignment
/// 11_tables.mp4                 — Quill v2 Table editing, Tab/Arrow navigation & row/column mutations
void main() {
  testWidgets(
    "records focused Quill v2.0.3 feature demo MP4 videos",
    skip: !_kRecordDemos,
    timeout: const Timeout(Duration(minutes: 6)),
    (tester) async {
      await tester.runAsync(_loadRealQuillDemoFonts);

      debugDisableShadows = false;
      final previousPlatform = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = previousPlatform);
      addTearDown(() => debugDisableShadows = true);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final outDir = Directory(_kOutDir)..createSync(recursive: true);

      if (_shouldRecord("01")) {
        await _record01InlineFormatting(tester, "${outDir.path}/01_inline_formatting.mp4");
      }
      if (_shouldRecord("02")) {
        await _record02FontsAndSizes(tester, "${outDir.path}/02_fonts_and_sizes.mp4");
      }
      if (_shouldRecord("03")) {
        await _record03ColorsAndHighlights(tester, "${outDir.path}/03_colors_and_highlights.mp4");
      }
      if (_shouldRecord("04")) {
        await _record04HyperlinksSnow(tester, "${outDir.path}/04_hyperlinks_snow.mp4");
      }
      if (_shouldRecord("05")) {
        await _record05ListsAndNesting(tester, "${outDir.path}/05_lists_and_nesting.mp4");
      }
      if (_shouldRecord("06")) {
        await _record06Checklists(tester, "${outDir.path}/06_checklists.mp4");
      }
      if (_shouldRecord("07")) {
        await _record07AlignmentAndRtl(tester, "${outDir.path}/07_alignment_and_rtl.mp4");
      }
      if (_shouldRecord("08")) {
        await _record08CodeBlocks(tester, "${outDir.path}/08_code_blocks.mp4");
      }
      if (_shouldRecord("09")) {
        await _record09Formulas(tester, "${outDir.path}/09_formulas.mp4");
      }
      if (_shouldRecord("10")) {
        await _record10MediaEmbeds(tester, "${outDir.path}/10_media_embeds.mp4");
      }
      if (_shouldRecord("11")) {
        await _record11Tables(tester, "${outDir.path}/11_tables.mp4");
      }
    },
  );
}

// =============================================================================
// Clip 01 — Inline Text Formatting (Bold, Italic, Underline, Strike, Sub/Super, Clean)
// =============================================================================

Future<void> _record01InlineFormatting(WidgetTester tester, String outputPath) async {
  final driver = await _QuillDemoStageDriver.mount(
    tester: tester,
    stageSize: const Size(600, 268),
    pixelRatio: 1.5,
    outputPath: outputPath,
    themeMode: QuillThemeMode.snowFull,
    initialDocument: createQuillEmptyDocument(),
    outerPadding: const EdgeInsets.all(12),
  );

  try {
    await driver.ensureCaretVisibleAndOpaque();
    await driver.hold(550);

    // Line 1: Live inline toggles — keep cursor naturally parked over the button while typing each word
    await driver.typeText("Quill formats ", framesPerChar: 1);

    await driver.glideAndTapTooltip("Bold", glideMs: 240, afterMs: 100);
    await driver.typeText("bold", framesPerChar: 2, keepCursorVisible: true);
    await driver.tapCurrentTooltip("Bold", afterMs: 80);

    await driver.typeText(", ", framesPerChar: 1, keepCursorVisible: true);

    await driver.glideAndTapTooltip("Italic", glideMs: 120, afterMs: 100);
    await driver.typeText("italic", framesPerChar: 2, keepCursorVisible: true);
    await driver.tapCurrentTooltip("Italic", afterMs: 80);

    await driver.typeText(", ", framesPerChar: 1, keepCursorVisible: true);

    await driver.glideAndTapTooltip("Underline", glideMs: 120, afterMs: 100);
    await driver.typeText("underlined", framesPerChar: 1, keepCursorVisible: true);
    await driver.tapCurrentTooltip("Underline", afterMs: 80);

    await driver.typeText(", and ", framesPerChar: 1, keepCursorVisible: true);

    await driver.glideAndTapTooltip("Strike", glideMs: 120, afterMs: 100);
    await driver.typeText("struck", framesPerChar: 2, keepCursorVisible: true);
    await driver.tapCurrentTooltip("Strike", afterMs: 80);

    await driver.typeText(" text live.", framesPerChar: 1, keepCursorVisible: true);
    await driver.pressEnter();
    await driver.pressEnter();

    // Line 2: Subscript & Superscript (showing direct mutual exclusion x2 -> x^2)
    await driver.typeText("Formulas support H", framesPerChar: 1, keepCursorVisible: true);
    await driver.glideAndTapTooltip("Subscript", glideMs: 180, afterMs: 100);
    await driver.typeText("2", framesPerChar: 2, keepCursorVisible: true);
    await driver.tapCurrentTooltip("Subscript", afterMs: 80);

    await driver.typeText("O and E = mc", framesPerChar: 1, keepCursorVisible: true);
    await driver.tapCurrentTooltip("Subscript", afterMs: 260);
    // Click Superscript directly while Subscript is active -> mutual exclusion turns x2 off
    await driver.glideAndTapTooltip("Superscript", glideMs: 140, afterMs: 200);
    await driver.typeText("2", framesPerChar: 2, keepCursorVisible: true);
    await driver.tapCurrentTooltip("Superscript", afterMs: 80);
    await driver.typeText(" seamlessly.", framesPerChar: 1, keepCursorVisible: true);
    await driver.pressEnter();
    await driver.pressEnter();

    // Line 3: Multi-style selection + Clean (Tx)
    await driver.typeText("Select any phrase to combine styles or reset all formats in one click.", framesPerChar: 1);
    await driver.hold(220);

    final line3Id = driver.controller.document.last.id;
    // "combine styles" starts at index 21 ("Select any phrase to " = 21 chars) and ends at 35
    await driver.glideAndSelectTextRange(line3Id, 21, 35, dragMs: 320);
    await driver.hold(160);

    await driver.glideAndTapTooltip("Bold", glideMs: 200, afterMs: 110);
    await driver.glideAndTapTooltip("Italic", glideMs: 110, afterMs: 110);
    await driver.glideAndTapTooltip("Underline", glideMs: 110, afterMs: 220);
    await driver.hold(750);

    // Strip all formatting with Clean (Tx)
    await driver.glideAndTapTooltip("Remove Formatting", glideMs: 260, afterMs: 260);

    // Collapse selection to end of line and hero hold
    final lastNode = driver.controller.document.last as TextNode;
    await driver.glideAndTapTextOffset(lastNode.id, lastNode.text.length, glideMs: 220);
    await driver.glideCursorOffFrame();
    await driver.recordAnimation(900);

    // Clean reset to Frame 0 for seamless looping
    await driver.selectAllAndDeleteForLoop();
    await driver.hold(420);
  } finally {
    await driver.finish();
  }
}

// =============================================================================
// Clip 02 — Font Family & Size Pickers (Sans Serif / Serif / Monospace, Small–Huge)
// =============================================================================

Future<void> _record02FontsAndSizes(WidgetTester tester, String outputPath) async {
  final driver = await _QuillDemoStageDriver.mount(
    tester: tester,
    stageSize: const Size(600, 296),
    pixelRatio: 1.5,
    outputPath: outputPath,
    themeMode: QuillThemeMode.snowFull,
    initialDocument: createQuillEmptyDocument(),
    outerPadding: const EdgeInsets.all(12),
  );

  try {
    await driver.ensureCaretVisibleAndOpaque();
    await driver.hold(520);

    // Beat 1: Font Family Picker — Sans Serif (default), Serif, Monospace
    await driver.typeText("Sans Serif default, ", framesPerChar: 1);

    await driver.glideAndTapTooltip("Font", glideMs: 220, afterMs: 360);
    await driver.glideAndTapFinder(find.text("Serif").last, glideMs: 160, afterMs: 120);
    await driver.typeText("editorial Serif", framesPerChar: 1);

    await driver.glideAndTapTooltip("Font", glideMs: 180, afterMs: 200);
    await driver.glideAndTapFinder(find.text("Monospace").last, glideMs: 160, afterMs: 120);
    await driver.typeText(" & Monospace code.", framesPerChar: 1);

    // Reset font back to Sans Serif for the Size showcase
    await driver.glideAndTapTooltip("Font", glideMs: 180, afterMs: 140);
    await driver.glideAndTapFinder(find.text("Sans Serif").last, glideMs: 140, afterMs: 100);
    await driver.pressEnter();
    await driver.pressEnter();

    // Beat 2: Font Size Picker — Small, Normal, Large, Huge
    await driver.glideAndTapTooltip("Size", glideMs: 180, afterMs: 420);
    await driver.glideAndTapFinder(find.text("Small").last, glideMs: 150, afterMs: 100);
    await driver.typeText("Small caption  ", framesPerChar: 1);

    await driver.glideAndTapTooltip("Size", glideMs: 180, afterMs: 150);
    await driver.glideAndTapFinder(find.text("Normal").last, glideMs: 140, afterMs: 100);
    await driver.typeText("Normal body  ", framesPerChar: 1);

    await driver.glideAndTapTooltip("Size", glideMs: 180, afterMs: 180);
    await driver.glideAndTapFinder(find.text("Large").last, glideMs: 150, afterMs: 100);
    await driver.typeText("Large Lead", framesPerChar: 1);
    await driver.pressEnter();

    await driver.glideAndTapTooltip("Size", glideMs: 180, afterMs: 240);
    await driver.glideAndTapFinder(find.text("Huge").last, glideMs: 170, afterMs: 120);
    await driver.typeText("Huge Display", framesPerChar: 2);
    await driver.hold(300);

    // Beat 3: Click back into Serif phrase so viewer sees Font & Size pickers live-sync to caret
    final firstNodeId = driver.controller.document.first.id;
    await driver.glideAndTapTextOffset(firstNodeId, 26, glideMs: 240);
    await driver.glideCursorOffFrame();
    await driver.recordAnimation(950);

    // Clean reset to Frame 0 for seamless looping
    await driver.selectAllAndDeleteForLoop();
    await driver.hold(420);
  } finally {
    await driver.finish();
  }
}

// =============================================================================
// Clip 03 — Text Color & Background Highlight (35-swatch Quill Snow popovers)
// =============================================================================

Future<void> _record03ColorsAndHighlights(WidgetTester tester, String outputPath) async {
  final driver = await _QuillDemoStageDriver.mount(
    tester: tester,
    stageSize: const Size(600, 256),
    pixelRatio: 1.5,
    outputPath: outputPath,
    themeMode: QuillThemeMode.snowFull,
    initialDocument: createQuillEmptyDocument(),
    outerPadding: const EdgeInsets.all(12),
  );

  try {
    await driver.ensureCaretVisibleAndOpaque();
    await driver.hold(480);

    // Beat 1: Live Text Color typing via the 35-swatch Text Color popover
    await driver.typeText("Color text live: ", framesPerChar: 1);

    await driver.glideAndTapTooltip("Text Color", glideMs: 180, afterMs: 420);
    await driver.glideAndTapColorSwatch(const Color(0xFFE60000), glideMs: 150, afterMs: 80);
    await driver.typeText("crimson, ", framesPerChar: 1, keepCursorVisible: true);

    await driver.glideAndTapTooltip("Text Color", glideMs: 130, afterMs: 110);
    await driver.glideAndTapColorSwatch(const Color(0xFF0066CC), glideMs: 120, afterMs: 80);
    await driver.typeText("cobalt, ", framesPerChar: 1, keepCursorVisible: true);

    await driver.glideAndTapTooltip("Text Color", glideMs: 130, afterMs: 110);
    await driver.glideAndTapColorSwatch(const Color(0xFF008A00), glideMs: 120, afterMs: 80);
    await driver.typeText("emerald", framesPerChar: 1, keepCursorVisible: true);

    // Reset back to default black (top-left swatch)
    await driver.glideAndTapTooltip("Text Color", glideMs: 130, afterMs: 100);
    await driver.glideAndTapColorSwatch(const Color(0xFF000000), glideMs: 120, afterMs: 80);
    await driver.typeText(" & default.", framesPerChar: 1);
    await driver.pressEnter();
    await driver.pressEnter();

    // Beat 2: Background Highlights & paired text/background accents on selected phrases
    const line2Text = "Highlight key callouts and critical warnings in seconds.";
    await driver.typeText(line2Text, framesPerChar: 1);
    await driver.hold(140);

    final line2Id = driver.controller.document.last.id;
    // Select "key callouts" (10..22) -> highlight yellow (#FFFF66)
    await driver.glideAndSelectTextRange(line2Id, 10, 22, dragMs: 220);
    await driver.glideAndTapTooltip("Background Color", glideMs: 160, afterMs: 420);
    await driver.glideAndTapColorSwatch(const Color(0xFFFFFF66), glideMs: 140, afterMs: 120);

    // Select "critical warnings" (27..44) -> soft coral background (#FACCCC) + dark crimson ink (#A10000)
    await driver.glideAndSelectTextRange(line2Id, 27, 44, dragMs: 220);
    await driver.glideAndTapTooltip("Background Color", glideMs: 140, afterMs: 120);
    await driver.glideAndTapColorSwatch(const Color(0xFFFACCCC), glideMs: 120, afterMs: 80);
    await driver.glideAndTapTooltip("Text Color", glideMs: 110, afterMs: 120);
    await driver.glideAndTapColorSwatch(const Color(0xFFA10000), glideMs: 120, afterMs: 120);

    // Collapse to end of line 2 and add Line 3 with a high-contrast dark badge
    await driver.glideAndTapTextOffset(line2Id, line2Text.length, glideMs: 160);
    await driver.pressEnter();
    await driver.pressEnter();

    const line3Text = "Pair deep palette fills like  SHIPPED  with crisp white ink.";
    await driver.typeText(line3Text, framesPerChar: 1);
    final line3Id = driver.controller.document.last.id;

    // Select " SHIPPED " (indices 29..38) -> bold + #0066CC bg + #FFFFFF text
    await driver.glideAndSelectTextRange(line3Id, 29, 38, dragMs: 190);
    await driver.glideAndTapTooltip("Bold", glideMs: 140, afterMs: 80);
    await driver.glideAndTapTooltip("Background Color", glideMs: 130, afterMs: 130);
    await driver.glideAndTapColorSwatch(const Color(0xFF0066CC), glideMs: 120, afterMs: 80);
    await driver.glideAndTapTooltip("Text Color", glideMs: 110, afterMs: 130);
    await driver.glideAndTapColorSwatch(const Color(0xFFFFFFFF), glideMs: 120, afterMs: 120);

    // Beat 3: Click into "critical warnings" so both toolbar color indicators live-sync to caret
    await driver.glideAndTapTextOffset(line2Id, 34, glideMs: 190);
    await driver.glideCursorOffFrame();
    await driver.recordAnimation(950);

    // Clean reset to Frame 0 for seamless looping
    await driver.selectAllAndDeleteForLoop();
    await driver.hold(420);
  } finally {
    await driver.finish();
  }
}

// =============================================================================
// Clip 04 — Hyperlinks (Snow): Enter link, Visit URL preview, Edit & Remove
// =============================================================================

Future<void> _record04HyperlinksSnow(WidgetTester tester, String outputPath) async {
  final driver = await _QuillDemoStageDriver.mount(
    tester: tester,
    stageSize: const Size(600, 256),
    pixelRatio: 1.5,
    outputPath: outputPath,
    themeMode: QuillThemeMode.snowFull,
    initialDocument: createQuillEmptyDocument(),
    outerPadding: const EdgeInsets.all(12),
  );

  try {
    await driver.ensureCaretVisibleAndOpaque();
    await driver.hold(480);

    // Beat 1: Line 1 — create a link, inspect Snow preview tooltip, then Remove it
    const line1Text = "Check the release notes for the latest v2 updates.";
    await driver.typeText(line1Text, framesPerChar: 1);
    await driver.hold(140);

    final line1Id = driver.controller.document.first.id;
    final notesStart = line1Text.indexOf("release notes");
    final notesEnd = notesStart + "release notes".length;
    await driver.glideAndSelectTextRange(line1Id, notesStart, notesEnd, dragMs: 220);

    await driver.glideAndTapTooltip("Link", glideMs: 170, afterMs: 360);
    await driver.typeIntoTextField(find.byType(TextField), "https://quilljs.com/v2", framesPerChar: 1);
    await driver.hold(160);
    await driver.glideAndTapFinder(find.text("Save"), glideMs: 150, afterMs: 180);

    await driver.glideAndTapTextOffset(line1Id, notesStart + 6, glideMs: 190);
    await driver.hold(460);
    await driver.glideAndTapFinder(find.text("Remove"), glideMs: 150, afterMs: 240);

    // Beat 2: Line 2 — create a link, inspect preview, then Edit its URL in-place
    await driver.glideAndTapTextOffset(line1Id, line1Text.length, glideMs: 170);
    await driver.pressEnter();
    await driver.pressEnter();

    const line2Text = "Read the Quill documentation to explore the full API.";
    await driver.typeText(line2Text, framesPerChar: 1);
    await driver.hold(140);

    final line2Id = driver.controller.document.last.id;
    final docsStart = line2Text.indexOf("Quill documentation");
    final docsEnd = docsStart + "Quill documentation".length;
    await driver.glideAndSelectTextRange(line2Id, docsStart, docsEnd, dragMs: 220);

    await driver.glideAndTapTooltip("Link", glideMs: 170, afterMs: 240);
    await driver.typeIntoTextField(find.byType(TextField), "https://quilljs.com/docs", framesPerChar: 1);
    await driver.hold(140);
    await driver.glideAndTapFinder(find.text("Save"), glideMs: 150, afterMs: 180);

    // Click into link -> Snow Preview tooltip appears below Line 2 -> Edit -> Save
    await driver.glideAndTapTextOffset(line2Id, docsStart + 8, glideMs: 200);
    await driver.hold(520);

    await driver.glideAndTapFinder(find.text("Edit"), glideMs: 150, afterMs: 260);
    await driver.typeIntoTextField(find.byType(TextField), "https://supereditor.dev", framesPerChar: 1);
    await driver.hold(160);
    await driver.glideAndTapFinder(find.text("Save"), glideMs: 150, afterMs: 180);

    // Hero hold: both lines unobstructed + live Visit URL preview bar below Line 2
    await driver.glideCursorOffFrame();
    await driver.recordAnimation(950);

    // Clean reset to Frame 0 for seamless looping
    await driver.selectAllAndDeleteForLoop();
    await driver.hold(420);
  } finally {
    await driver.finish();
  }
}

// =============================================================================
// Clip 05 — Lists & Nesting (1. / - Autofill, 1. -> a. -> i. & Tab/Toolbar Nesting)
// =============================================================================

Future<void> _record05ListsAndNesting(WidgetTester tester, String outputPath) async {
  final driver = await _QuillDemoStageDriver.mount(
    tester: tester,
    stageSize: const Size(600, 296),
    pixelRatio: 1.5,
    outputPath: outputPath,
    themeMode: QuillThemeMode.snowFull,
    initialDocument: createQuillEmptyDocument(),
    outerPadding: const EdgeInsets.all(12),
  );

  try {
    await driver.ensureCaretVisibleAndOpaque();
    await driver.hold(480);

    // Beat 1: Ordered list autofill via "1. " -> 3-level nesting (1. -> a. -> i.)
    await driver.typeText("1. ", framesPerChar: 3);
    await driver.hold(160);
    await driver.typeText("Plan release architecture", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 120);

    // Level 1 (a.) via Tab key
    await driver.pressTabKey(afterMs: 180);
    await driver.typeText("Audit core editor engine", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 120);

    // Level 2 (i.) via Tab key
    await driver.pressTabKey(afterMs: 180);
    await driver.typeText("Verify caret & selection math", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 100);
    await driver.typeText("Benchmark live formatting", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 120);

    // Outdent twice: toolbar Outdent (iii. -> b.), then Shift+Tab (b. -> 2.)
    await driver.glideAndTapTooltip("Outdent", glideMs: 180, afterMs: 220);
    await driver.pressTabKey(shift: true, afterMs: 220);
    await driver.typeText("Ship v2.0.3 milestone", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 100);
    // Enter on empty ordered item exits back to normal paragraph, then leave a blank line
    await driver.pressEnterKey(afterMs: 120);
    await driver.pressEnterKey(afterMs: 100);

    // Beat 2: Bulleted list autofill via "- " + nested sub-bullets via toolbar Indent
    await driver.typeText("- ", framesPerChar: 3);
    await driver.hold(160);
    await driver.typeText("Zero-config Snow & Bubble themes", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 120);

    await driver.glideAndTapTooltip("Indent", glideMs: 180, afterMs: 200);
    await driver.typeText("Shared Delta v2 document model", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 100);
    await driver.typeText("Full keyboard & toolbar parity", framesPerChar: 1);

    // Hero hold
    await driver.glideCursorOffFrame();
    await driver.recordAnimation(950);

    // Clean reset to Frame 0 for seamless looping
    await driver.selectAllAndDeleteForLoop();
    await driver.hold(420);
  } finally {
    await driver.finish();
  }
}

// =============================================================================
// Clip 06 — Interactive Checklists ([x] Autofill, Nested Sub-Tasks & Live Toggles)
// =============================================================================

Future<void> _record06Checklists(WidgetTester tester, String outputPath) async {
  final driver = await _QuillDemoStageDriver.mount(
    tester: tester,
    stageSize: const Size(600, 268),
    pixelRatio: 1.5,
    outputPath: outputPath,
    themeMode: QuillThemeMode.snowFull,
    initialDocument: createQuillEmptyDocument(),
    outerPadding: const EdgeInsets.all(12),
  );

  try {
    await driver.ensureCaretVisibleAndOpaque();
    await driver.hold(480);

    // Beat 1: Autofill checked task via "[x] ", then Enter creates fresh unchecked tasks + Tab sub-tasks
    await driver.typeText("[x] ", framesPerChar: 3);
    await driver.hold(160);
    await driver.typeText("Ship Quill v2.0.3 Snow & Bubble themes", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 140);

    await driver.typeText("Record interactive feature demos", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 100);

    // Indent nested sub-tasks with Tab
    await driver.pressTabKey(afterMs: 160);
    await driver.typeText("Verify caret alignment & selection math", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 100);
    await driver.typeText("Confirm seamless loop & framing QA", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 120);

    // Outdent back to root task level
    await driver.pressTabKey(shift: true, afterMs: 160);
    await driver.typeText("Publish interactive showcase webpage", framesPerChar: 1);
    await driver.hold(220);

    // Beat 2: Live checkbox clicks — toggle sub-tasks & parent checked, plus uncheck/re-check
    await driver.glideAndTapChecklistBox(2, glideMs: 220, afterMs: 240);
    await driver.glideAndTapChecklistBox(3, glideMs: 150, afterMs: 240);
    await driver.glideAndTapChecklistBox(1, glideMs: 160, afterMs: 260);

    // Show live uncheck -> re-check on the final item (no strikethrough — authentic Quill Snow)
    await driver.glideAndTapChecklistBox(4, glideMs: 180, afterMs: 260);
    await driver.glideAndTapChecklistBox(4, glideMs: 100, afterMs: 240);

    // Hero hold
    await driver.glideCursorOffFrame();
    await driver.recordAnimation(950);

    // Clean reset to Frame 0 for seamless looping
    await driver.selectAllAndDeleteForLoop();
    await driver.hold(420);
  } finally {
    await driver.finish();
  }
}

// =============================================================================
// Clip 07 — Alignment & RTL Direction (Center, Justify, Right, RTL + align:right coupling)
// =============================================================================

Future<void> _record07AlignmentAndRtl(WidgetTester tester, String outputPath) async {
  final driver = await _QuillDemoStageDriver.mount(
    tester: tester,
    stageSize: const Size(600, 280),
    pixelRatio: 1.5,
    outputPath: outputPath,
    themeMode: QuillThemeMode.snowFull,
    initialDocument: createQuillEmptyDocument(),
    outerPadding: const EdgeInsets.all(12),
  );

  try {
    await driver.ensureCaretVisibleAndOpaque();
    await driver.hold(550);

    // Beat 1: Centered headline via Align dropdown
    await driver.typeText("Centered Editorial Headline", framesPerChar: 1);
    await driver.glideAndTapTooltip("Align", glideMs: 220, afterMs: 220);
    await driver.glideAndTapAlignOption(QuillIconType.alignCenter, glideMs: 140, afterMs: 280);

    // Beat 2: Multi-line justified paragraph — watch the ragged right edge snap flush
    await driver.pressEnter();
    await driver.pressEnter();
    await driver.typeText(
      "Quill aligns paragraphs left, center, right, or justified so multi-line editorial copy stays crisp and flush across both margins.",
      framesPerChar: 1,
    );
    await driver.hold(160);
    await driver.glideAndTapTooltip("Align", glideMs: 220, afterMs: 220);
    await driver.glideAndTapAlignOption(QuillIconType.alignJustify, glideMs: 160, afterMs: 320);

    // Beat 3: Right-aligned caption
    await driver.pressEnter();
    await driver.pressEnter();
    await driver.typeText("— Right-aligned caption", framesPerChar: 1);
    await driver.glideAndTapTooltip("Align", glideMs: 200, afterMs: 200);
    await driver.glideAndTapAlignOption(QuillIconType.alignRight, glideMs: 150, afterMs: 280);

    // Beat 4: RTL bullet item — toggling Text Direction automatically couples align:right,
    // flips bullet marker to the right edge, and inverts toolbar Outdent/Indent direction.
    await driver.pressEnter();
    await driver.pressEnter();
    await driver.typeText("- ", framesPerChar: 3);
    await driver.typeText("Right-to-left mode flips markers & couples right alignment.", framesPerChar: 1);
    await driver.hold(180);
    await driver.glideAndTapTooltip("Text Direction", glideMs: 220, afterMs: 360);

    // Under RTL, toolbar Outdent (pointing left/inward) indents inward from the right margin
    await driver.glideAndTapTooltip("Outdent", glideMs: 160, afterMs: 280);

    // Hero hold
    await driver.glideCursorOffFrame();
    await driver.recordAnimation(950);

    // Clean reset to Frame 0 for seamless looping
    await driver.selectAllAndDeleteForLoop();
    await driver.hold(420);
  } finally {
    await driver.finish();
  }
}

// =============================================================================
// Clip 08 — Syntax-Highlighted Code Blocks (Atom One Dark, Language Picker, Double-Enter Exit)
// =============================================================================

Future<void> _record08CodeBlocks(WidgetTester tester, String outputPath) async {
  final driver = await _QuillDemoStageDriver.mount(
    tester: tester,
    stageSize: const Size(600, 296),
    pixelRatio: 1.5,
    outputPath: outputPath,
    themeMode: QuillThemeMode.snowFull,
    initialDocument: createQuillEmptyDocument(),
    outerPadding: const EdgeInsets.all(12),
  );

  try {
    await driver.ensureCaretVisibleAndOpaque();
    await driver.hold(550);

    // Beat 1: Click Code Block (</>) button -> dark #23241F container + top-right Plain picker
    await driver.glideAndTapTooltip("Code Block", glideMs: 220, afterMs: 220);

    // Type 5-line JS snippet in Plain mode with Enter line splits & Tab 2-space indent
    await driver.typeText("// Initialize Quill v2 Snow editor", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 80);
    await driver.typeText("const quill = new Quill('#editor', {", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 80);
    await driver.pressTabKey(afterMs: 80);
    await driver.typeText("theme: 'snow',", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 80);
    await driver.pressTabKey(afterMs: 80);
    await driver.typeText("readOnly: false,", framesPerChar: 1);
    await driver.pressEnterKey(afterMs: 80);
    await driver.typeText("});", framesPerChar: 2);
    await driver.hold(260);

    // Beat 2: Open top-right language dropdown (Plain -> JavaScript) -> Atom One Dark lights up!
    await driver.glideAndTapTooltip("Code language", glideMs: 240, afterMs: 360);
    await driver.glideAndTapFinder(find.text("JavaScript").last, glideMs: 220, afterMs: 420);

    // Beat 3: Double-Enter exits cleanly back to a normal paragraph below the code block
    final lastCodeLine = driver.controller.document.last as TextNode;
    await driver.glideAndTapTextOffset(lastCodeLine.id, lastCodeLine.text.length, glideMs: 200);
    await driver.pressEnterKey(afterMs: 120);
    await driver.pressEnterKey(afterMs: 120);
    await driver.pressEnterKey(afterMs: 180);
    await driver.typeText("Double-Enter exits cleanly back to a normal paragraph.", framesPerChar: 1);

    // Hero hold
    await driver.glideCursorOffFrame();
    await driver.recordAnimation(950);

    // Clean reset to Frame 0 for seamless looping
    await driver.selectAllAndDeleteForLoop();
    await driver.hold(420);
  } finally {
    await driver.finish();
  }
}

// =============================================================================
// Clip 09 — Inline KaTeX Formulas (Snow Formula Tooltip, Superscripts, Fractions, Radicals)
// =============================================================================

Future<void> _record09Formulas(WidgetTester tester, String outputPath) async {
  final driver = await _QuillDemoStageDriver.mount(
    tester: tester,
    stageSize: const Size(600, 268),
    pixelRatio: 1.5,
    outputPath: outputPath,
    themeMode: QuillThemeMode.snowFull,
    initialDocument: createQuillEmptyDocument(),
    outerPadding: const EdgeInsets.all(12),
  );

  try {
    await driver.ensureCaretVisibleAndOpaque();
    await driver.hold(550);

    // Beat 1: Inline equation e = mc^2 via Snow Formula (fx) tooltip
    await driver.typeText("Mass-energy equivalence: ", framesPerChar: 1);
    await driver.glideAndTapTooltip("Formula", glideMs: 220, afterMs: 220);
    await driver.typeIntoTextField(find.byType(TextField), "e=mc^2", framesPerChar: 2);
    await driver.hold(180);
    await driver.glideAndTapFinder(find.text("Save"), glideMs: 160, afterMs: 260);
    await driver.typeText("flows inline with prose.", framesPerChar: 1);

    // Beat 2: Euler's identity with compound superscript & Greek pi
    await driver.pressEnter();
    await driver.pressEnter();
    await driver.typeText("Euler's identity: ", framesPerChar: 1);
    await driver.glideAndTapTooltip("Formula", glideMs: 200, afterMs: 200);
    await driver.typeIntoTextField(find.byType(TextField), r"e^{i\pi} + 1 = 0", framesPerChar: 1);
    await driver.hold(180);
    await driver.glideAndTapFinder(find.text("Save"), glideMs: 160, afterMs: 260);

    // Beat 3: Quadratic formula with stacked vertical \frac and \sqrt radical overbar
    await driver.pressEnter();
    await driver.pressEnter();
    await driver.typeText("Quadratic roots: ", framesPerChar: 1);
    await driver.glideAndTapTooltip("Formula", glideMs: 200, afterMs: 200);
    await driver.typeIntoTextField(
      find.byType(TextField),
      r"x = \frac{-b \pm \sqrt{b^2 - 4ac}}{2a}",
      framesPerChar: 1,
    );
    await driver.hold(200);
    await driver.glideAndTapFinder(find.text("Save"), glideMs: 160, afterMs: 300);

    // Hero hold
    await driver.glideCursorOffFrame();
    await driver.recordAnimation(950);

    // Clean reset to Frame 0 for seamless looping
    await driver.selectAllAndDeleteForLoop();
    await driver.hold(420);
  } finally {
    await driver.finish();
  }
}

// =============================================================================
// Clip 10 — Media Embeds (Image & Video Insert, YouTube URL Normalization, Alignment)
// =============================================================================

Future<void> _record10MediaEmbeds(WidgetTester tester, String outputPath) async {
  final imageBytes = File("test/fixtures/alpine_lake.jpg").readAsBytesSync();
  await HttpOverrides.runZoned(
    () => _record10MediaEmbedsBody(tester, outputPath),
    createHttpClient: (_) => _DemoFixtureHttpClient(imageBytes),
  );
}

Future<void> _record10MediaEmbedsBody(WidgetTester tester, String outputPath) async {
  final driver = await _QuillDemoStageDriver.mount(
    tester: tester,
    stageSize: const Size(600, 504),
    pixelRatio: 1.5,
    outputPath: outputPath,
    themeMode: QuillThemeMode.snowFull,
    initialDocument: createQuillEmptyDocument(),
    outerPadding: const EdgeInsets.all(12),
  );

  try {
    await driver.ensureCaretVisibleAndOpaque();
    await driver.hold(550);

    // Beat 1: Insert an editorial photo via Snow Image tooltip
    await driver.typeText("Alpine lake reflection:", framesPerChar: 1);
    await driver.glideAndTapTooltip("Image", glideMs: 220, afterMs: 200);
    await driver.typeIntoTextField(
      find.byType(TextField),
      "https://quilljs.com/assets/alpine-lake.jpg",
      framesPerChar: 1,
    );
    await driver.hold(180);

    // Click Save, wait for real async JPEG decode before capturing post-save hold
    final saveImageTarget = tester.getCenter(find.text("Save"));
    await driver.glideMouseTo(saveImageTarget, ms: 160);
    for (final pulse in const [0.25, 0.65, 1.0]) {
      driver._setCursor(visible: true, pos: saveImageTarget, clickPulse: pulse);
      if (pulse == 0.25) {
        await tester.tapAt(saveImageTarget);
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await tester.pump();
      }
      await tester.pump(_kFrameDuration);
      await driver.captureFrame();
    }
    driver._setCursor(visible: true, pos: saveImageTarget);
    await tester.pump(_kFrameDuration);
    await driver.captureFrame();
    await driver.recordAnimation(320);

    // Beat 2: Select the inserted image and align it Center via the Snow Align picker
    final imageFinder = find.byType(Image);
    expect(imageFinder, findsOneWidget);
    await driver.glideAndTapFinder(imageFinder, glideMs: 220, afterMs: 140);
    // Explicitly select the ImageNode so Align applies to it cleanly
    final imageNode = driver.controller.document.whereType<ImageNode>().first;
    driver.controller.composer.setSelectionWithReason(
      DocumentSelection.collapsed(
        position: DocumentPosition(
          nodeId: imageNode.id,
          nodePosition: const UpstreamDownstreamNodePosition.downstream(),
        ),
      ),
      SelectionReason.userInteraction,
    );
    await tester.pump(_kFrameDuration);
    await driver.glideAndTapTooltip("Align", glideMs: 220, afterMs: 140);
    await driver.glideAndTapAlignOption(QuillIconType.alignCenter, glideMs: 150, afterMs: 320);

    // Beat 3: Move caret to paragraph below image and insert YouTube video via Snow Video tooltip
    final trailingAfterImage = driver.controller.document.last;
    driver.controller.composer.setSelectionWithReason(
      DocumentSelection.collapsed(
        position: DocumentPosition(
          nodeId: trailingAfterImage.id,
          nodePosition: const TextNodePosition(offset: 0),
        ),
      ),
      SelectionReason.userInteraction,
    );
    await tester.pump(_kFrameDuration);
    await driver.typeText("Release walkthrough:", framesPerChar: 1);
    await driver.glideAndTapTooltip("Video", glideMs: 220, afterMs: 200);
    await driver.typeIntoTextField(
      find.byType(TextField),
      "https://youtu.be/quillv2",
      framesPerChar: 1,
    );
    await driver.hold(220);
    await driver.glideAndTapFinder(find.text("Save"), glideMs: 160, afterMs: 320);

    // Beat 4: Align the normalized YouTube video embed to Center
    final videoFinder = find.text("https://www.youtube.com/embed/quillv2?showinfo=0");
    expect(videoFinder, findsOneWidget);
    await driver.glideAndTapFinder(videoFinder, glideMs: 220, afterMs: 140);
    final videoNode = driver.controller.document.getNodeAt(3)!;
    driver.controller.composer.setSelectionWithReason(
      DocumentSelection.collapsed(
        position: DocumentPosition(
          nodeId: videoNode.id,
          nodePosition: const UpstreamDownstreamNodePosition.downstream(),
        ),
      ),
      SelectionReason.userInteraction,
    );
    await tester.pump(_kFrameDuration);
    await driver.glideAndTapTooltip("Align", glideMs: 220, afterMs: 140);
    await driver.glideAndTapAlignOption(QuillIconType.alignCenter, glideMs: 150, afterMs: 320);

    // Collapse caret on trailing empty paragraph for a clean hero hold
    final finalTrailing = driver.controller.document.last;
    driver.controller.composer.setSelectionWithReason(
      DocumentSelection.collapsed(
        position: DocumentPosition(
          nodeId: finalTrailing.id,
          nodePosition: const TextNodePosition(offset: 0),
        ),
      ),
      SelectionReason.userInteraction,
    );
    await tester.pump(_kFrameDuration);

    // Hero hold
    await driver.glideCursorOffFrame();
    await driver.recordAnimation(950);

    // Clean reset to Frame 0 for seamless looping
    await driver.selectAllAndDeleteForLoop();
    await driver.hold(420);
  } finally {
    await driver.finish();
  }
}

// =============================================================================
// Clip 11 — Quill v2 Tables (Cell Editing, Tab/Arrow Navigation, Row/Column Mutations)
// =============================================================================

MutableDocument _createTableDemoInitialDocument() {
  return MutableDocument(
    nodes: [
      ParagraphNode(
        id: "t-heading",
        text: AttributedText("Release Matrix"),
        metadata: const {"blockType": header2Attribution},
      ),
      QuillTableNode(
        id: "t-grid",
        rows: [
          [
            QuillTableCell(id: "c-0-0", text: AttributedText()),
            QuillTableCell(id: "c-0-1", text: AttributedText()),
          ],
          [
            QuillTableCell(id: "c-1-0", text: AttributedText()),
            QuillTableCell(id: "c-1-1", text: AttributedText()),
          ],
        ],
      ),
      ParagraphNode(id: "t-tail", text: AttributedText()),
    ],
  );
}

Future<void> _record11Tables(WidgetTester tester, String outputPath) async {
  final driver = await _QuillDemoStageDriver.mount(
    tester: tester,
    stageSize: const Size(600, 268),
    pixelRatio: 1.5,
    outputPath: outputPath,
    themeMode: QuillThemeMode.snowFull,
    initialDocument: _createTableDemoInitialDocument(),
    outerPadding: const EdgeInsets.all(12),
  );

  Finder cellFinder(int row, int col) {
    final table = driver.controller.document.getNodeById("t-grid")! as QuillTableNode;
    final flatIndex = row * table.columnCount + col;
    return find.byType(EditableText).at(flatIndex);
  }

  Future<void> typeInFocusedCell(String value, {int framesPerChar = 1}) async {
    for (var i = 1; i <= value.length; i++) {
      tester.testTextInput.enterText(value.substring(0, i));
      await tester.pump(_kFrameDuration);
      await driver.captureFrame(repeat: framesPerChar);
    }
  }

  Future<void> sendCellKey(LogicalKeyboardKey key, {int afterMs = 140}) async {
    await tester.sendKeyEvent(key);
    await tester.pump(_kFrameDuration);
    await driver.captureFrame(repeat: 2);
    if (afterMs > 0) {
      await driver.recordAnimation(afterMs);
    }
  }

  try {
    await driver.ensureCaretVisibleAndOpaque();
    await driver.hold(550);

    // Beat 1: Click cell (0,0), type header & first row using Tab navigation
    await driver.glideAndTapFinder(cellFinder(0, 0), glideMs: 220, afterMs: 120);
    await driver.glideCursorOffFrame(ms: 140);
    await typeInFocusedCell("Feature");
    await sendCellKey(LogicalKeyboardKey.tab);
    await typeInFocusedCell("Module");
    await sendCellKey(LogicalKeyboardKey.tab);
    await typeInFocusedCell("Code Blocks");
    await sendCellKey(LogicalKeyboardKey.tab);
    await typeInFocusedCell("Syntax");
    await driver.hold(220);

    // Beat 2: Dynamically insert a 3rd column on the right via Quill v2 Table API
    driver.controller.editor.execute([
      const QuillMutateTableCommand(
        tableNodeId: "t-grid",
        mutation: QuillTableMutation.insertColumnRight,
        rowIndex: 0,
        columnIndex: 1,
      ),
    ]);
    await tester.pump(_kFrameDuration);
    await driver.recordAnimation(260);

    // Click cell (0,2), type "Status", ArrowDown to (1,2), type "Shipped"
    await driver.glideAndTapFinder(cellFinder(0, 2), glideMs: 200, afterMs: 100);
    await driver.glideCursorOffFrame(ms: 140);
    await typeInFocusedCell("Status");
    await sendCellKey(LogicalKeyboardKey.arrowDown);
    await typeInFocusedCell("Shipped");
    await driver.hold(220);

    // Beat 3: Insert Row 3 below and fill via Tab navigation
    driver.controller.editor.execute([
      const QuillMutateTableCommand(
        tableNodeId: "t-grid",
        mutation: QuillTableMutation.insertRowBelow,
        rowIndex: 1,
        columnIndex: 0,
      ),
    ]);
    await tester.pump(_kFrameDuration);
    await driver.recordAnimation(240);

    await driver.glideAndTapFinder(cellFinder(2, 0), glideMs: 200, afterMs: 100);
    await driver.glideCursorOffFrame(ms: 140);
    await typeInFocusedCell("KaTeX Math");
    await sendCellKey(LogicalKeyboardKey.tab);
    await typeInFocusedCell("Formula");
    await sendCellKey(LogicalKeyboardKey.tab);
    await typeInFocusedCell("Shipped");
    await driver.hold(200);

    // Beat 4: Insert Row 4 below and fill via Tab navigation
    driver.controller.editor.execute([
      const QuillMutateTableCommand(
        tableNodeId: "t-grid",
        mutation: QuillTableMutation.insertRowBelow,
        rowIndex: 2,
        columnIndex: 0,
      ),
    ]);
    await tester.pump(_kFrameDuration);
    await driver.recordAnimation(240);

    await driver.glideAndTapFinder(cellFinder(3, 0), glideMs: 200, afterMs: 100);
    await driver.glideCursorOffFrame(ms: 140);
    await typeInFocusedCell("Data Grids");
    await sendCellKey(LogicalKeyboardKey.tab);
    await typeInFocusedCell("Table");
    await sendCellKey(LogicalKeyboardKey.tab);
    await typeInFocusedCell("Shipped");

    // Hero hold
    await driver.recordAnimation(950);

    // Clean reset to Frame 0 state for seamless looping
    FocusManager.instance.primaryFocus?.unfocus();
    final resetDoc = _createTableDemoInitialDocument();
    while (driver.controller.document.nodeCount > 0) {
      driver.controller.document.deleteNodeAt(driver.controller.document.nodeCount - 1);
    }
    for (var i = 0; i < resetDoc.nodeCount; i++) {
      driver.controller.document.insertNodeAt(i, resetDoc.getNodeAt(i)!);
    }
    driver.controller.composer.preferences.clearStyles();
    driver.controller.composer.setSelectionWithReason(
      const DocumentSelection.collapsed(
        position: DocumentPosition(nodeId: "t-heading", nodePosition: TextNodePosition(offset: 0)),
      ),
      SelectionReason.userInteraction,
    );
    driver.controller.focusEditor();
    await tester.pump(_kFrameDuration);
    await driver.ensureCaretVisibleAndOpaque();
    await driver.hold(420);
  } finally {
    await driver.finish();
  }
}

class _DemoFixtureHttpClient extends Fake implements HttpClient {
  _DemoFixtureHttpClient(this._bytes);

  final Uint8List _bytes;

  @override
  var autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _DemoFixtureHttpRequest(_bytes);
}

class _DemoFixtureHttpRequest extends Fake implements HttpClientRequest {
  _DemoFixtureHttpRequest(this._bytes);

  final Uint8List _bytes;

  @override
  final HttpHeaders headers = _DemoFixtureHttpHeaders();

  @override
  Future<HttpClientResponse> close() async => _DemoFixtureHttpResponse(_bytes);
}

class _DemoFixtureHttpHeaders extends Fake implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
}

class _DemoFixtureHttpResponse extends Fake implements HttpClientResponse {
  _DemoFixtureHttpResponse(this._bytes);

  final Uint8List _bytes;

  @override
  int get statusCode => HttpStatus.ok;

  @override
  int get contentLength => _bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_bytes).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

// =============================================================================
// Deterministic Recording Harness
// =============================================================================

class _DemoCursorState {
  const _DemoCursorState({
    required this.visible,
    required this.position,
    this.clickPulse = 0.0,
  });

  final bool visible;
  final Offset position;
  final double clickPulse;
}

class _MacCursorPainter extends CustomPainter {
  const _MacCursorPainter(this.state);

  final _DemoCursorState state;

  @override
  void paint(Canvas canvas, Size size) {
    if (!state.visible) {
      return;
    }

    final pos = state.position;

    if (state.clickPulse > 0) {
      final pulse = state.clickPulse.clamp(0.0, 1.0);
      final ringPaint = Paint()
        ..color = QuillColors.activeBlue.withValues(alpha: (1.0 - pulse) * 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(pos, 7 + pulse * 13, ringPaint);
    }

    canvas
      ..save()
      ..translate(pos.dx, pos.dy);

    final arrow = Path()
      ..moveTo(0, 0)
      ..lineTo(0, 16.5)
      ..lineTo(4.2, 12.8)
      ..lineTo(7.4, 19.2)
      ..lineTo(9.8, 18.0)
      ..lineTo(6.6, 11.6)
      ..lineTo(12.2, 11.6)
      ..close();

    canvas.drawShadow(arrow, const Color(0x88000000), 2.5, false);

    final fillPaint = Paint()
      ..color = const Color(0xFF1A1A1A)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round;

    canvas
      ..drawPath(arrow, fillPaint)
      ..drawPath(arrow, strokePaint)
      ..restore();
  }

  @override
  bool shouldRepaint(_MacCursorPainter oldDelegate) =>
      oldDelegate.state.visible != state.visible ||
      oldDelegate.state.position != state.position ||
      oldDelegate.state.clickPulse != state.clickPulse;
}

class _FfmpegRawRecorder {
  static Future<_FfmpegRawRecorder> start({
    required int width,
    required int height,
    required String outputPath,
    String? videoFilter,
  }) async {
    assert(width.isEven && height.isEven, "yuv420p requires even dimensions, got ${width}x$height");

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
        "$_kFps",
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
        "22",
        "-preset",
        "slow",
        "-movflags",
        "+faststart",
        outputPath,
      ],
    );

    final stderrBuf = StringBuffer();
    unawaited(process.stdout.drain<void>());
    process.stderr.transform(const SystemEncoding().decoder).listen(stderrBuf.write);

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
      throw StateError("ffmpeg exited with code $exitCode: $_stderrBuffer");
    }
  }
}

class _QuillDemoStageDriver {
  static Future<_QuillDemoStageDriver> mount({
    required WidgetTester tester,
    required Size stageSize,
    required double pixelRatio,
    required String outputPath,
    required QuillThemeMode themeMode,
    required MutableDocument initialDocument,
    EdgeInsets outerPadding = const EdgeInsets.all(12),
    bool showBubbleBorder = false,
    String? videoFilter,
  }) async {
    await tester.binding.setSurfaceSize(stageSize);
    tester.view.devicePixelRatio = 1.0;

    final boundaryKey = GlobalKey();
    final cursorNotifier = ValueNotifier<_DemoCursorState>(
      _DemoCursorState(visible: false, position: Offset(stageSize.width + 16, stageSize.height * 0.45)),
    );
    late QuillCloneController controller;

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            fontFamily: QuillTypography.sansSerifFamily,
            scaffoldBackgroundColor: QuillColors.pageBackground,
            colorScheme: const ColorScheme.light(
              primary: QuillColors.activeBlue,
              surface: QuillColors.pageBackground,
              onSurface: QuillColors.textPrimary,
            ),
          ),
          builder: (context, child) {
            return Stack(
              children: [
                ?child,
                Positioned.fill(
                  child: IgnorePointer(
                    child: ValueListenableBuilder<_DemoCursorState>(
                      valueListenable: cursorNotifier,
                      builder: (context, state, _) {
                        return CustomPaint(painter: _MacCursorPainter(state));
                      },
                    ),
                  ),
                ),
              ],
            );
          },
          home: Scaffold(
            backgroundColor: QuillColors.pageBackground,
            body: Padding(
              padding: outerPadding,
              child: QuillEditorView(
                themeMode: themeMode,
                initialDocument: initialDocument,
                showBubbleBorder: showBubbleBorder,
                onControllerReady: (c) => controller = c,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Focus editor & place caret at start of first node.
    final firstNode = controller.document.first;
    controller.composer.setSelectionWithReason(
      DocumentSelection.collapsed(
        position: DocumentPosition(nodeId: firstNode.id, nodePosition: firstNode.beginningPosition),
      ),
      SelectionReason.userInteraction,
    );
    controller.focusEditor();
    await tester.pump(const Duration(milliseconds: 50));

    final width = (stageSize.width * pixelRatio).round();
    final height = (stageSize.height * pixelRatio).round();
    final recorder = await tester.runAsync(
      () => _FfmpegRawRecorder.start(
        width: width,
        height: height,
        outputPath: outputPath,
        videoFilter: videoFilter,
      ),
    );

    final driver = _QuillDemoStageDriver._(
      tester: tester,
      stageSize: stageSize,
      pixelRatio: pixelRatio,
      boundaryKey: boundaryKey,
      cursorNotifier: cursorNotifier,
      controller: controller,
      recorder: recorder!,
    ).._cursorPos = Offset(stageSize.width + 16, stageSize.height * 0.45);
    return driver;
  }

  _QuillDemoStageDriver._({
    required this.tester,
    required this.stageSize,
    required this.pixelRatio,
    required this.boundaryKey,
    required this.cursorNotifier,
    required this.controller,
    required this.recorder,
  });

  final WidgetTester tester;
  final Size stageSize;
  final double pixelRatio;
  final GlobalKey boundaryKey;
  final ValueNotifier<_DemoCursorState> cursorNotifier;
  final QuillCloneController controller;
  final _FfmpegRawRecorder recorder;

  Offset _cursorPos = Offset.zero;

  Future<void> captureFrame({int repeat = 1}) async {
    for (var i = 0; i < 3; i++) {
      final ro = boundaryKey.currentContext?.findRenderObject();
      if (ro is RenderRepaintBoundary && !ro.debugNeedsPaint) {
        break;
      }
      await tester.pump();
    }

    await tester.runAsync(() async {
      final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      try {
        final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        await recorder.writeFrame(byteData!.buffer.asUint8List(), repeat: repeat);
      } finally {
        image.dispose();
      }
    });
  }

  Future<void> hold(int ms) async {
    final frames = (ms * _kFps / 1000).round().clamp(1, 10000);
    await captureFrame(repeat: frames);
  }

  Future<void> recordAnimation(int ms) async {
    final frames = (ms * _kFps / 1000).round().clamp(1, 10000);
    for (var i = 0; i < frames; i++) {
      await tester.pump(_kFrameDuration);
      await captureFrame();
    }
  }

  Future<void> ensureCaretVisibleAndOpaque() async {
    controller.focusEditor();
    await tester.pump();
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

  void _setCursor({required bool visible, required Offset pos, double clickPulse = 0.0}) {
    _cursorPos = pos;
    cursorNotifier.value = _DemoCursorState(
      visible: visible,
      position: pos,
      clickPulse: clickPulse,
    );
  }

  Future<void> hideCursor() async {
    _setCursor(visible: false, pos: _cursorPos);
    await tester.pump();
  }

  Future<void> glideMouseTo(Offset target, {int ms = 260}) async {
    final start = cursorNotifier.value.visible ? _cursorPos : Offset(stageSize.width + 12, target.dy);
    final frames = (ms * _kFps / 1000).round().clamp(2, 120);
    for (var i = 1; i <= frames; i++) {
      final t = Curves.easeInOutCubic.transform(i / frames);
      final pos = Offset.lerp(start, target, t)!;
      _setCursor(visible: true, pos: pos);
      await tester.pump(_kFrameDuration);
      await captureFrame();
    }
  }

  Future<void> glideCursorOffFrame({int ms = 220}) async {
    if (!cursorNotifier.value.visible) {
      return;
    }
    final exitPos = Offset(stageSize.width + 18, _cursorPos.dy);
    await glideMouseTo(exitPos, ms: ms);
    await hideCursor();
  }

  Future<void> glideAndTapOffset(Offset target, {int glideMs = 240, int afterMs = 180}) async {
    await glideMouseTo(target, ms: glideMs);
    for (final pulse in const [0.25, 0.65, 1.0]) {
      _setCursor(visible: true, pos: target, clickPulse: pulse);
      if (pulse == 0.25) {
        await tester.tapAt(target);
      }
      await tester.pump(_kFrameDuration);
      await captureFrame();
    }
    _setCursor(visible: true, pos: target);
    await tester.pump(_kFrameDuration);
    await captureFrame();
    if (afterMs > 0) {
      await recordAnimation(afterMs);
    }
  }

  Future<void> glideAndTapTooltip(String tooltip, {int glideMs = 240, int afterMs = 180}) async {
    final finder = find.byTooltip(tooltip);
    expect(finder, findsOneWidget);
    final target = tester.getCenter(finder);
    await glideAndTapOffset(target, glideMs: glideMs, afterMs: afterMs);
  }

  Future<void> glideAndTapFinder(Finder finder, {int glideMs = 200, int afterMs = 140}) async {
    expect(finder, findsOneWidget);
    final target = tester.getCenter(finder);
    await glideAndTapOffset(target, glideMs: glideMs, afterMs: afterMs);
  }

  Future<void> glideAndTapColorSwatch(Color color, {int glideMs = 160, int afterMs = 140}) async {
    final finder = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.constraints == const BoxConstraints.tightFor(width: 16, height: 16) &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).color == color,
    );
    await glideAndTapFinder(finder.last, glideMs: glideMs, afterMs: afterMs);
  }

  Future<void> glideAndTapChecklistBox(int index, {int glideMs = 180, int afterMs = 200}) async {
    final finder = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.size == const Size(11, 11),
    );
    await glideAndTapFinder(finder.at(index), glideMs: glideMs, afterMs: afterMs);
  }

  Future<void> glideAndTapAlignOption(QuillIconType icon, {int glideMs = 150, int afterMs = 220}) async {
    final finder = find.byWidgetPredicate(
      (w) => w is QuillSvgIcon && w.icon == icon,
    );
    await glideAndTapFinder(finder.last, glideMs: glideMs, afterMs: afterMs);
  }

  Future<void> tapCurrentTooltip(String tooltip, {int afterMs = 120}) async {
    final finder = find.byTooltip(tooltip);
    expect(finder, findsOneWidget);
    final target = tester.getCenter(finder);
    for (final pulse in const [0.25, 0.65, 1.0]) {
      _setCursor(visible: true, pos: target, clickPulse: pulse);
      if (pulse == 0.25) {
        await tester.tapAt(target);
      }
      await tester.pump(_kFrameDuration);
      await captureFrame();
    }
    _setCursor(visible: true, pos: target);
    await tester.pump(_kFrameDuration);
    await captureFrame();
    if (afterMs > 0) {
      await recordAnimation(afterMs);
    }
  }

  Offset _globalCaretPointForTextOffset(String nodeId, int offset) {
    final layout = controller.documentLayout!;
    final rect = layout.getRectForPosition(
      DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: offset)),
    )!;
    // Use rect.left (exact caret x boundary before glyph at `offset`) + vertical center.
    return layout.getGlobalOffsetFromDocumentOffset(Offset(rect.left, rect.center.dy));
  }

  Future<void> glideAndTapTextOffset(String nodeId, int offset, {int glideMs = 240}) async {
    final target = _globalCaretPointForTextOffset(nodeId, offset);
    await glideAndTapOffset(target, glideMs: glideMs, afterMs: 80);
    controller.composer.setSelectionWithReason(
      DocumentSelection.collapsed(
        position: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: offset)),
      ),
      SelectionReason.userInteraction,
    );
    controller.focusEditor();
    await tester.pump();
  }

  Future<void> glideAndSelectTextRange(String nodeId, int startOffset, int endOffset, {int dragMs = 360}) async {
    final startPos = _globalCaretPointForTextOffset(nodeId, startOffset);
    final endPos = _globalCaretPointForTextOffset(nodeId, endOffset);
    await glideMouseTo(startPos, ms: 200);

    final gesture = await tester.startGesture(startPos, kind: PointerDeviceKind.mouse);
    await tester.pump();
    // Cross Flutter's precise-pointer pan slop (2px) vertically at the exact start x
    // so PanGestureRecognizer anchors onPanStart at startOffset without skipping the first glyph.
    await gesture.moveTo(startPos + const Offset(0, 2.2));
    await tester.pump();

    final frames = (dragMs * _kFps / 1000).round().clamp(4, 120);
    for (var i = 1; i <= frames; i++) {
      final t = Curves.easeInOutCubic.transform(i / frames);
      final pos = Offset.lerp(startPos, endPos, t)!;
      _setCursor(visible: true, pos: pos);
      await gesture.moveTo(pos);
      await tester.pump(_kFrameDuration);
      await captureFrame();
    }
    await gesture.up();
    await gesture.removePointer();
    await tester.pump(_kFrameDuration);
    await captureFrame();

    final actual = controller.composer.selection;
    expect(actual, isNotNull);
    expect(actual!.base.nodeId, nodeId);
    expect(actual.extent.nodeId, nodeId);
    expect((actual.base.nodePosition as TextNodePosition).offset, startOffset);
    expect((actual.extent.nodePosition as TextNodePosition).offset, endOffset);
  }

  Future<void> typeText(String text, {int framesPerChar = 2, bool keepCursorVisible = false}) async {
    if (!keepCursorVisible && cursorNotifier.value.visible) {
      await glideCursorOffFrame(ms: 140);
    }
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      controller.editor.execute([InsertPlainTextAtCaretRequest(ch)]);
      await tester.pump(_kFrameDuration);
      await captureFrame(repeat: framesPerChar);
    }
  }

  Future<void> typeIntoTextField(
    Finder finder,
    String text, {
    int framesPerChar = 1,
    bool keepCursorVisible = true,
  }) async {
    if (!keepCursorVisible && cursorNotifier.value.visible) {
      await glideCursorOffFrame(ms: 120);
    }
    expect(finder, findsOneWidget);
    final field = tester.widget<TextField>(finder);
    final textController = field.controller!;
    final buf = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      buf.write(text[i]);
      final current = buf.toString();
      textController.value = TextEditingValue(
        text: current,
        selection: TextSelection.collapsed(offset: current.length),
      );
      await tester.pump(_kFrameDuration);
      await captureFrame(repeat: framesPerChar);
    }
  }

  Future<void> pressEnter() async {
    controller.editor.execute([InsertNewlineAtCaretRequest()]);
    await tester.pump(_kFrameDuration);
    await captureFrame(repeat: 2);
  }

  Future<void> pressEnterKey({int afterMs = 0}) async {
    controller.focusEditor();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(_kFrameDuration);
    await captureFrame(repeat: 2);
    if (afterMs > 0) {
      await recordAnimation(afterMs);
    }
  }

  Future<void> pressTabKey({bool shift = false, int afterMs = 0}) async {
    controller.focusEditor();
    if (shift) {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    if (shift) {
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    }
    await tester.pump(_kFrameDuration);
    await captureFrame(repeat: 2);
    if (afterMs > 0) {
      await recordAnimation(afterMs);
    }
  }

  Future<void> selectAllAndDeleteForLoop() async {
    final first = controller.document.first;
    final last = controller.document.last;
    controller.composer.setSelectionWithReason(
      DocumentSelection(
        base: DocumentPosition(nodeId: first.id, nodePosition: first.beginningPosition),
        extent: DocumentPosition(nodeId: last.id, nodePosition: last.endPosition),
      ),
      SelectionReason.userInteraction,
    );
    await tester.pump(_kFrameDuration);
    await hold(450);

    controller.editor.execute([
      DeleteContentRequest(documentRange: controller.composer.selection!),
    ]);
    controller.composer.preferences.clearStyles();

    // Ensure exactly 1 plain empty ParagraphNode matching Frame 0.
    while (controller.document.nodeCount > 1) {
      controller.document.deleteNodeAt(controller.document.nodeCount - 1);
    }
    final remaining = controller.document.first;
    controller.document.replaceNodeById(
      remaining.id,
      ParagraphNode(id: remaining.id, text: AttributedText()),
    );
    controller.composer.setSelectionWithReason(
      DocumentSelection.collapsed(
        position: DocumentPosition(nodeId: remaining.id, nodePosition: const TextNodePosition(offset: 0)),
      ),
      SelectionReason.userInteraction,
    );
    if (controller.scrollController.hasClients && controller.scrollController.offset != 0.0) {
      controller.scrollController.jumpTo(0.0);
    }
    await tester.pump(_kFrameDuration);
    await ensureCaretVisibleAndOpaque();
  }

  Future<void> finish() async {
    await tester.runAsync(recorder.finish);
    cursorNotifier.dispose();
  }
}

Future<void> _loadRealQuillDemoFonts() async {
  Future<void> loadFamily(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.syncValue(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await loadFamily(QuillTypography.sansSerifFamily, [
    "assets/fonts/Open_Sans/static/OpenSans-Regular.ttf",
    "assets/fonts/Open_Sans/static/OpenSans-Italic.ttf",
    "assets/fonts/Open_Sans/static/OpenSans-Medium.ttf",
    "assets/fonts/Open_Sans/static/OpenSans-Bold.ttf",
    "assets/fonts/Open_Sans/static/OpenSans-BoldItalic.ttf",
  ]);
  await loadFamily(QuillTypography.serifFamily, [
    "assets/fonts/EB_Garamond/static/EBGaramond-Regular.ttf",
    "assets/fonts/EB_Garamond/static/EBGaramond-Italic.ttf",
    "assets/fonts/EB_Garamond/static/EBGaramond-Bold.ttf",
    "assets/fonts/EB_Garamond/static/EBGaramond-BoldItalic.ttf",
  ]);
  await loadFamily(QuillTypography.monospaceFamily, [
    "assets/fonts/Fira_Mono/FiraMono-Regular.ttf",
    "assets/fonts/Fira_Mono/FiraMono-Bold.ttf",
  ]);
}
