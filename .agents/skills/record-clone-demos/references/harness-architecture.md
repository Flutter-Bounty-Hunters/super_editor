# Recording Harness Architecture (`flutter test` → `ffmpeg`)

A deterministic Flutter widget test harness renders each feature clip headlessly at exact frame cadence (`24 fps`) and pipes raw `rgba` frames straight to `ffmpeg` without touching the OS screen recorder.

## 1. Entry Point & Selective Clip Filtering

```dart
void main() {
  const recordDemos = bool.fromEnvironment("CLONE_RECORD_DEMOS");
  const outDirPath = String.fromEnvironment("CLONE_DEMOS_DIR", defaultValue: "doc/demos");
  const demoFilter = String.fromEnvironment("CLONE_DEMO_FILTER");
  const fps = 24;

  bool shouldRecord(String clipPrefix) =>
      demoFilter.isEmpty || clipPrefix.startsWith(demoFilter);

  testWidgets(
    "records focused feature demo MP4 videos",
    skip: !recordDemos,
    timeout: const Timeout(Duration(minutes: 6)),
    (tester) async {
      await tester.runAsync(_loadRealTestFonts);
      debugDisableShadows = false;
      final previousPlatform = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = previousPlatform);
      addTearDown(() => debugDisableShadows = true);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final outDir = Directory(outDirPath)..createSync(recursive: true);

      if (shouldRecord("01")) { ... }
      // ...
    },
  );
}
```

- Always set `skip: !recordDemos` so normal `flutter test` verifies compilation without spending time encoding video.
- Always set `debugDisableShadows = false` (and restore in `addTearDown`) so floating cards, popovers, dialogs, and the synthetic cursor cast authentic soft shadows.
- Always set `debugDefaultTargetPlatformOverride = TargetPlatform.macOS` (for desktop clones; restore in `addTearDown`). Otherwise `flutter test` defaults to Android (mobile) and `SuperEditor`'s `DefaultCaretOverlayBuilder` silently hides the desktop caret!

---

## 2. Raw RGBA Pipe to `ffmpeg` (`_FfmpegRawRecorder`)

Use `RepaintBoundary.toImage(pixelRatio: pixelRatio)` → `ui.ImageByteFormat.rawRgba` piped to `ffmpeg`'s `stdin`:

```dart
final process = await Process.start(
  "ffmpeg",
  [
    "-y",
    "-loglevel", "error",
    "-f", "rawvideo",
    "-pix_fmt", "rgba",
    "-s", "${width}x$height",
    "-r", "$fps",
    "-i", "pipe:0",
    if (videoFilter != null) ...["-vf", videoFilter],
    "-an",
    "-c:v", "libx264",
    "-profile:v", "high",
    "-level", "4.0",
    "-pix_fmt", "yuv420p",
    "-crf", "22",
    "-preset", "slow",
    "-movflags", "+faststart",
    outputPath,
  ],
);
```

**Critical rules:**
- `yuv420p` requires **even** width and height (both after optional `crop` and optional `scale=900:-2:flags=lanczos`). Enforce `even` dimensions via `assert` or `(val ~/ 2) * 2`.
- Drain `process.stdout` (`unawaited(process.stdout.drain<void>())`) and collect `process.stderr` so `ffmpeg` never deadlocks on full OS pipe buffers.
- Always wrap `toImage`, `toByteData`, `writeFrame`, and `recorder.finish()` inside `tester.runAsync(...)` so Flutter's fake async test zone does not block real I/O.
- Call `image.dispose()` immediately after extracting `byteData` to avoid native GPU/Skia memory spikes on long clips.
- If `boundary.debugNeedsPaint` is true before `toImage`, `await tester.pump()` up to 3 times first.

---

## 3. Real Fonts, Icons & Color Emojis in `flutter test` (`_loadRealTestFonts`)

`flutter test` defaults to the Ahem block font unless real fonts are loaded via `FontLoader`:

| Asset | Source on macOS | Register Under |
|---|---|---|
| Sans / UI body | `<FLUTTER_SDK>/bin/cache/artifacts/material_fonts/Roboto-{Regular,Medium,Bold,Italic,BoldItalic}.ttf` | Clone's primary sans family (e.g. `"Avenir Next"`, `"Inter"`) AND `"Roboto"` |
| Serif | `/System/Library/Fonts/Supplemental/Georgia*.ttf` | `"Georgia"` (with sans fallback) |
| Monospace | `/System/Library/Fonts/SFNSMono.ttf` | Clone's mono family (`"Menlo"`, `"JetBrains Mono"`, etc.) |
| Material Icons | `<FLUTTER_SDK>/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf` | `"MaterialIcons"` |
| Cupertino Icons | Parse `.dart_tool/package_config.json` for `cupertino_icons` → `assets/CupertinoIcons.ttf` | **BOTH** `"packages/cupertino_icons/CupertinoIcons"` AND `"CupertinoIcons"` |
| **Color Emojis** | `/System/Library/Fonts/Apple Color Emoji.ttc` (`sbix`) | `"Apple Color Emoji"` |
| Symbols (`⌘`, `⌥`, `⌃`, `⇧`, arrows) | `/System/Library/Fonts/Apple Symbols.ttf` | `"Helvetica Neue"`, `"sans-serif"` |

**macOS Color Emoji Gotcha:** Skia/CoreText inside `flutter test` on macOS does **not** decode Google's CBDT/CBLC bitmap `NotoColorEmoji.ttf` (emojis render as tofu boxes). Loading `/System/Library/Fonts/Apple Color Emoji.ttc` and listing `"Apple Color Emoji"` first in `ThemeData.fontFamilyFallback` (and the clone theme's `bodyFontFallback`) produces crisp full-color Apple emojis.

---

## 4. Synthetic Cursor Overlay (`_MacCursorPainter`)

Wrap the staged `MaterialApp` in a `builder` stack whose top child is an `IgnorePointer` `CustomPaint` driven by `ValueNotifier<_DemoCursorState>`:
- Draw a crisp macOS arrow cursor (`#1A1A1A` fill, `1.4 px` white stroke, soft shadow).
- On click (`clickPulse` stepping `0.25 → 0.65 → 1.0 → 0.0`), paint an expanding subtle ring (`radius = 8 + pulse * 14`, max alpha `0.55`) in the clone's brand accent color.
- Glide smoothly with `Curves.easeInOutCubic` entering from and exiting to just off-frame (`Offset(stageWidth + 10, y)`).

---

## 5. Stage Driver Primitives (`_DemoStageDriver`)

| Helper | Purpose | Frame Strategy |
|---|---|---|
| `hold(ms)` | Static pause | Captures **1** RGBA frame and repeats it `(ms * fps / 1000).round()` times (very fast) |
| `recordAnimation(ms)` | Active transition (menus, dialogs, smooth scroll, `AnimatedSize`, GIFs) | Pumps `_frameDuration` (`41.67 ms`) and captures **every individual frame** |
| `typeText(text, {framesPerChar, animateEveryFrame})` | Character-by-character typing into `SuperEditor` | Hides cursor; uses `repeat: framesPerChar` for static canvas or per-frame pumping (`animateEveryFrame: true`) when typing triggers live scrolling (e.g. Typewriter Mode) |
| `pressEnter({animateEveryFrame, settleFrames})` | Newline / block conversion | Executes `InsertNewlineAtCaretRequest()`; pumps each frame when scroll animation follows |
| `typeIntoTextField(finder, text)` | Typing into non-editor inputs (e.g. Find bar, modals) | Incrementally calls `tester.enterText` character-by-character |
| `glideAndTap` / `glideAndTapOffset` | Click UI controls | Glides cursor → 3-frame click pulse + `tester.tapAt` → `recordAnimation(afterMs)` |
| `glideAndTapTextOffset(nodeId, offset)` | Click inside document text | Resolves global rect via `DocumentLayout.getRectForPosition`, glides cursor, pulses, calls `placeCaret` |
| `glideAndSelectTextRange(nodeId, start, end)` | Click-and-drag text selection | Glides to `start`, drags with `Curves.easeInOutCubic` updating `selectRange` every frame |
| `glideAndDrag(finder, delta)` | Drag handles (e.g. media resize) | Uses real `tester.startGesture` + incremental `moveBy` |
| `selectAllAndDeleteForLoop(tester)` | Reset "from-blank" clips to Frame 0 | Selects all → brief hold → `DeleteContentRequest` → collapses to 1 plain `ParagraphNode` → restores caret at offset `0` in its **opaque blink phase** |

---

## 6. Editor Focus, Caret Assertion & Blink-Phase Synchronization

1. **Always focus the editor's `FocusNode`** right after `pumpWidget` (e.g. `controller.focusEditor()`) and inside `placeCaret(...)` — moving the `DocumentComposer` selection alone does not focus `SuperEditor`.
2. **Hard-assert the caret exists** in editable clips so a missing desktop caret (e.g. forgotten `TargetPlatform.macOS` override or lost focus) fails the test immediately instead of silently recording a caret-less video:

```dart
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
```

Frame 0 usually shows an opaque caret (`alpha = 1.0`), whereas the end of a recording may land mid-blink (`alpha = 0.0`). Running the alpha check above right before the final `hold` locks Frame 0 and the final frame to identical blink phases (`mean_diff < 0.5`).

For full reference code, see `app_clones/bear/test/bear_demo_videos_test.dart`.
