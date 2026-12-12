---
name: record-clone-demos
description: Plan, build, record, visually verify, and iterate on tight, seamless-looping marketing feature demo MP4 videos for a Super Editor app clone (e.g., Bear, Google Docs, Obsidian, Quill, Slack, Medium, iOS Messenger) inside `app_clones/<clone>/doc/demos/`. Use when creating a library of focused editor feature showcase clips using deterministic Flutter widget tests piped directly to `ffmpeg`.
---

# Record Clone Demos (Focused Feature MP4 Builder)

Create crisp, marketing-grade, seamlessly looping feature demo `.mp4` clips under `app_clones/<clone>/doc/demos/` using deterministic headless `flutter test` rendering piped directly to `ffmpeg` — zero screen recording, zero OS chrome, zero flaky timing.

**Core Principles:**
- **One feature per macro clip:** Focus tightly on a single editor capability (`01_...` through `NN_...`) rather than zoomed-out full-window tours. Hide unrelated app chrome (sidebars, note lists, toolbars) unless the showcased feature explicitly lives inside that chrome.
- **Canonical encoding & framing:** `900 px` output width, even dimensions, `24 fps`, silent H.264 (`high`, `yuv420p`, `-crf 22`, `-preset slow`, `-movflags +faststart`), tight margins with zero excess vertical whitespace, typically `8–24 s` (`40–300 KB` each).
- **One-clip-at-a-time user approval:** Record, inspect, and present **one clip at a time** (embedded in chat with Markdown image syntax) and wait for explicit user approval before building the next clip.
- **Seamless looping by construction:** Every clip must return to Frame 0's exact visual state (`Frame 0 vs Final` mean RGB diff `< 0.5`).
- **Demos are visual QA — fix real clone bugs:** Never fake or paper over visual glitches in the demo script. When frame inspection reveals rendering, layout, scroll, or interaction bugs in the clone, fix the clone itself and run its full test suite. Never put `TextField`s inside any Super Editor `DocumentComponent`.

---

## Workflow

### Step 0 — Audit Features & Plan the Clip Shot List
1. Inspect `app_clones/<clone>/doc/clone_spec/feature_tiers.md` (and `content_and_formatting_matrix.md` if present) alongside the clone's actual implemented features and tests.
2. Propose a numbered shot list (`01_<feature>.mp4` … `NN_<feature>.mp4`) covering the clone's standout Super Editor capabilities, ordered from core inline writing → structural blocks → rich embeds/tables → power tools/popovers/modes.
3. Keep each clip tightly scoped to one coherent story (e.g., split `PDF Preview` and `Link Previews` or `Info Panel` and `Typewriter Mode` into separate clips rather than cramming unrelated flows into one tall viewport).

### Step 1 — Build the Deterministic Recording Harness
Create `app_clones/<clone>/test/<clone>_demo_videos_test.dart` following [references/harness-architecture.md](references/harness-architecture.md):
1. Gate recording behind `--dart-define=<CLONE>_RECORD_DEMOS=true` (`skip: !recordDemos`) and support single-clip selective recording via `--dart-define=<CLONE>_DEMO_FILTER=<prefix>` (e.g. `15`) so normal `flutter test` stays fast and iteration takes ~3–5 seconds per clip.
2. Enable real Flutter shadows (`debugDisableShadows = false`, restored via `addTearDown`).
3. Load real fonts via `FontLoader` (never render Ahem test boxes):
   - Flutter SDK bundled `Roboto` fonts mapped to your clone's UI/body families, plus macOS system serif/mono fonts (`Georgia`, `SFNSMono`).
   - `MaterialIcons-Regular.otf` and `CupertinoIcons.ttf` (resolved from `.dart_tool/package_config.json`, registered under both `"packages/cupertino_icons/CupertinoIcons"` and `"CupertinoIcons"`).
   - **Color emoji on macOS:** Load `/System/Library/Fonts/Apple Color Emoji.ttc` (`sbix`) under `"Apple Color Emoji"` and list `"Apple Color Emoji"` first in the theme's `fontFamilyFallback` (Skia/CoreText in `flutter test` on macOS renders CBDT/CBLC `NotoColorEmoji.ttf` as tofu).
4. Implement `_FfmpegRawRecorder` (piping `RepaintBoundary.toImage(pixelRatio: ...)` raw `rgba` frames to `ffmpeg`), `_MacCursorPainter` (crisp arrow + subtle brand-colored click ring), and `_DemoStageDriver` (`hold`, `recordAnimation`, `typeText`, `pressEnter`, `glideMouseTo`, `glideAndTap`, `glideAndTapOffset`, `glideAndTapTextOffset`, `glideAndSelectTextRange`, `glideAndDrag`, `selectAllAndDeleteForLoop`).
5. Add clean demo-friendly constructor flags to the clone's editor pane only when genuinely useful for focused embedding (e.g., `showTopToolbar: false`, `initialFindBarVisible: true`), preserving real app defaults.

### Step 2 — Design Framing & Choreography (One Clip at a Time)
Before writing a clip's script, consult [references/framing-and-gotchas.md](references/framing-and-gotchas.md) and decide:
1. **Tight viewport / crop geometry:**
   - **Macro canvas clips (no outer chrome):** Render a compact logical stage at `2.0×–3.0×` `pixelRatio` and apply an `ffmpeg` `crop=W:H:X:Y` (plus `scale=900:-2:flags=lanczos` if needed) so content fills ~80–85% of the width and fits snugly vertically with zero dead space below.
   - **Popover / menu / floating-bar clips:** Size the logical stage tightly to the tallest interactive state (e.g. `450×256` @ `2.0×` → `900×512`, or `600×420` @ `1.5×` → `900×630`) so overlays never clip and empty vertical space stays minimal.
2. **Smooth motion & real interactions:**
   - Use `hold(ms)` (repeating 1 captured frame) only when the scene is static.
   - Use `recordAnimation(ms)` and `animateEveryFrame: true` whenever a scroll, menu, dialog, `AnimatedSize`, GIF, or Typewriter Mode glide is animating so every `1/24 s` frame renders smoothly.
   - Glide the synthetic cursor smoothly (`Curves.easeInOutCubic`) from off-frame and back off-frame before hiding.
   - Default `dispatchPointer: false` so parked Flutter pointers never leak stray tooltips, hover chevrons, or stuck menu highlights. When intentionally triggering hover-to-reveal chrome, dispatch hover on an empty corner and call `removePointer()` immediately.
3. **Pixel-exact loop return:**
   - Return document content, scroll position (`0.0`), overlay visibility, cursor visibility, and caret blink phase (`alpha >= 0.5`) to match Frame 0 identically.

### Step 3 — Record, Programmatically Verify & Visually Inspect
1. Record the single clip:
   ```bash
   flutter test test/<clone>_demo_videos_test.dart \
     --dart-define=<CLONE>_RECORD_DEMOS=true \
     --dart-define=<CLONE>_DEMO_FILTER=<NN>
   ```
2. Run the stdlib-only verifier script (extracting PNG frames into your scratch directory — never `/tmp/` and never inside the git repo):
   ```bash
   python3 .agents/skills/record-clone-demos/scripts/verify_demo_video.py \
     app_clones/<clone>/doc/demos/<NN>_<name>.mp4 \
     --out-dir <scratch_dir>/clip<NN> \
     --contact-sheet
   ```
3. **Mandatory Visual QA:** Open the extracted start, key-beat, end, and contact-sheet PNGs with `view_file` and check:
   - [ ] Output is `900 px` wide, even height, `24 fps`, `h264`/`yuv420p`, and compact in size?
   - [ ] `Frame 0 vs Final` `mean_diff < 0.5` (seamless loop)?
   - [ ] Tight vertical & horizontal framing with no excess dead whitespace?
   - [ ] Zero clipped popovers/menus/dialogs, zero tofu emojis/icons, zero stray hover tooltips/chevrons?
   - [ ] Every animated transition (scroll, fold, expand, replace, autocomplete, typewriter) reads clearly without jump cuts?
4. If any clone bug is uncovered, fix it in `lib/`, run the clone's test suite (`flutter test`), and re-record.

### Step 4 — Present to User & Iterate Until Approved
1. Embed the clip directly in chat using Markdown image syntax with its absolute path (`![Clip NN — Title](/abs/path/to/NN_name.mp4)`), along with its exact resolution, duration, file size, loop `mean_diff`, and any clone fixes landed.
2. Wait for explicit user approval (or tighten framing/pacing based on feedback) before moving to Clip `NN + 1`.

### Step 5 — Final Housekeeping
Once all clips are approved:
1. Verify `app_clones/<clone>/doc/demos/` contains only the approved final `.mp4` files (delete any superseded drafts).
2. Remove any temporary draft blocks or unused constants in `test/<clone>_demo_videos_test.dart`.
3. Run `flutter test` and `flutter analyze` across `app_clones/<clone>/` to confirm everything compiles and passes cleanly.

---

## Reference Example
For a completed 16-clip gold-standard implementation produced with this workflow, inspect:
- `app_clones/bear/test/bear_demo_videos_test.dart`
- `app_clones/bear/doc/demos/` (`01_live_markdown_and_reveal.mp4` through `16_typewriter_mode.mp4`)
