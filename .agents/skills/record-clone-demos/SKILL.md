---
name: record-clone-demos
description: Plan, build, record, visually verify, and iterate on tight, seamless-looping marketing feature demo MP4 videos for a Super Editor app clone (e.g., Bear, Google Docs, Obsidian, Quill, Slack, Medium, iOS Messenger) inside `app_clones/<clone>/doc/demos/`. Use when creating a library of focused editor feature showcase clips using deterministic Flutter widget tests piped directly to `ffmpeg`.
---

# Record Clone Demos (Focused Feature MP4 Builder)

Create crisp, marketing-grade, seamlessly looping feature demo `.mp4` clips under `app_clones/<clone>/doc/demos/` using deterministic headless `flutter test` rendering piped directly to `ffmpeg` — zero screen recording, zero OS chrome, zero flaky timing.

**Core Principles:**
- **One cohesive feature per macro clip (never bundle unrelated features):** Focus tightly on a single editor capability (`01_...` through `NN_...`) rather than zoomed-out full-window tours or grab-bag bundles. Combine sub-capabilities in one clip **only** when they belong to the same cohesive feature or single interaction surface (e.g., blockquote + pull quote + upright italic inversion inside one quote feature; bold/italic/link inside one floating selection toolbar; bulleted + numbered lists as one list-authoring feature). **Separate unrelated features into their own clips** — never pair unrelated capabilities just to reduce clip count or because they share a generic menu (e.g., never combine Quotes + Section Dividers, Inline Typography + Lists, TK Reminders + Private Notes, Emoji + Mentions, or Keyboard Shortcuts + Dark Mode). Hide unrelated app chrome (sidebars, note lists, toolbars) unless the showcased feature explicitly lives inside that chrome.
- **Consistent theme polarity across the entire demo library:** Pick one canonical canvas theme for the clone (matching its flagship identity — e.g., **dark** for Obsidian, **light** for Bear) and enforce it on **every** clip (`--expected-theme dark|light` in `verify_demo_video.py`), unless a clip explicitly showcases theme toggling. Never accidentally flip a single clip to the opposite background polarity.
- **Canonical encoding & tight framing:** `900 px` output width, even dimensions, `24 fps`, silent H.264 (`high`, `yuv420p`, `-crf 22`, `-preset slow`, `-movflags +faststart`), tight margins with minimal unused vertical height (`Unused bottom band <= 30%` on the tallest active beat), balanced aspect ratio (`~1.4:1` to `2.3:1`, typically `900×396`–`900×680` — avoid overly wide/short `>2.5:1` strips by using a cozy `~250–300 px` text column that wraps naturally into 3–4 lines), typically `8–24 s` (`40–300 KB` each).
- **One-clip-at-a-time user approval:** Record, inspect, and present **one clip at a time** (embedded in chat with Markdown image syntax) and wait for explicit user approval before building the next clip.
- **Seamless looping by construction:** Every clip must return to Frame 0's exact visual state (`Frame 0 vs Final` mean RGB diff `< 0.5`).
- **Strict target-app fidelity (never invent styling or assume default `super_editor` reactions):** Demos are visual QA — when frame inspection reveals rendering, layout, scroll, or interaction bugs in the clone, fix the clone itself and run its full test suite. **Never** invent borders, strokes, shadows, or boosted contrast to make an element "pop" on video. Whenever a color, surface, alignment, or live-conversion animation looks subtle or unexpected, verify it against `app_clones/<clone>/doc/clone_spec/` (and observed target-app behavior) first, and only change genuine deviations from the target app. Never put `TextField`s inside any Super Editor `DocumentComponent`.
- **Simulate authentic user behavior only:** Everything the caret types must be characters a real user would actually type on a keyboard. Never programmatically inject non-keyboard characters (such as colored circle emojis like `🔴`/`🔵`) or bypass a picker, autocomplete popover, swatch bar, or context menu via `InsertPlainTextAtCaretRequest` / direct document mutation just to save time. If the real user workflow expects choosing from a popover or menu, always open the real popover and select via mouse click or keyboard navigation; if showing all variants through the real UI makes the clip too long, trim to 2–4 representative items rather than faking input.
- **Demonstrate real creation from scratch (never hide missing triggers behind pre-populated fixtures):** For every authoring or structured-content feature (e.g., YAML Properties, callouts, tables, code blocks, footnotes, lists, embeds), start without that construct present and show the user actually creating it via the real target-app trigger (`---`, `⌘;`, slash command, toolbar button, Markdown syntax, etc.). Never open a pre-populated fixture just because reference screenshots show populated data or because the clone's creation trigger is missing/stubbed. Pre-populated starting notes are acceptable *only* for genuinely navigation/search/mode-switching clips (e.g., Find & Replace, Reading/Source View switching, TOC/backlink jumps, lightbox preview) — and even there, never to paper over an unimplemented authoring path.

---

## Workflow

### Step 0 — Audit Features & Plan the Clip Shot List
1. Inspect `app_clones/<clone>/doc/clone_spec/scope.md` (or legacy `feature_tiers.md`) and `content_and_formatting_matrix.md` alongside the clone's actual implemented features and tests.
2. Propose a numbered shot list (`01_<feature>.mp4` … `NN_<feature>.mp4`) covering the clone's standout Super Editor capabilities, ordered from core inline writing → structural blocks → rich embeds/tables → power tools/popovers/modes.
3. **Cohesion check before recording:** Every clip must tell one coherent, single-feature story — let the clip count grow naturally rather than cramming unrelated capabilities together:
   - **Combine ONLY tightly related sub-features** that share a single mental model or UI control (e.g., `Blockquote + Pull Quote + Upright Italic Inversion`, `Bulleted + Numbered Lists`, `Inline Typography Shortcuts (em-dash, superscript, inline code)`, `Image Placement + Alt Text + Focal Point`, or `Code Block Creation + Language Picker`).
   - **Always separate unrelated features** into distinct clips (e.g., keep `Quotes` and `Section Dividers`, `Inline Shortcuts` and `Lists`, `TK Reminders` and `Private Notes`, `Emoji Picker` and `@Mentions`, `Keyboard Shortcuts` and `Dark Mode`, `Code Blocks` and `Footnotes`, `Wikilink Autocomplete` and `Slash Commands`, `PDF Preview` and `Link Previews`, or `Info Panel` and `Typewriter Mode` in separate clips).
   - **Title smell test:** If a proposed clip title has `"and"` joining two independent nouns/workflows (e.g., `"Quotes and Section Dividers"`, `"TK Reminders and Private Notes"`, `"Shortcuts and Dark Mode"`), split it into two focused clips.

### Step 1 — Build the Deterministic Recording Harness
Create `app_clones/<clone>/test/<clone>_demo_videos_test.dart` following [references/harness-architecture.md](references/harness-architecture.md):
1. Gate recording behind `--dart-define=<CLONE>_RECORD_DEMOS=true` (`skip: !recordDemos`) and support single-clip selective recording via `--dart-define=<CLONE>_DEMO_FILTER=<prefix>` (e.g. `15`) so normal `flutter test` stays fast and iteration takes ~3–5 seconds per clip.
2. Enable real Flutter shadows (`debugDisableShadows = false`) and set **`debugDefaultTargetPlatformOverride = TargetPlatform.macOS`** (for desktop clones; restore both via `addTearDown`). Without the desktop platform override, `flutter test` defaults to Android mobile and `SuperEditor`'s `DefaultCaretOverlayBuilder` silently hides the desktop caret.
3. Explicitly focus the editor's `FocusNode` (e.g. `controller.focusEditor()`) on stage startup and in `placeCaret`, and assert **`expect(find.byKey(DocumentKeys.caret), findsOneWidget)`** in editable clips so a missing or unfocused caret fails the test immediately.
4. Load real fonts via `FontLoader` (never render Ahem test boxes):
   - Flutter SDK bundled `Roboto` fonts mapped to your clone's UI/body families, plus macOS system serif/mono fonts (`Georgia`, `SFNSMono`).
   - `MaterialIcons-Regular.otf` and `CupertinoIcons.ttf` (resolved from `.dart_tool/package_config.json`, registered under both `"packages/cupertino_icons/CupertinoIcons"` and `"CupertinoIcons"`).
   - **Color emoji on macOS:** Load `/System/Library/Fonts/Apple Color Emoji.ttc` (`sbix`) under `"Apple Color Emoji"` and list `"Apple Color Emoji"` first in the theme's `fontFamilyFallback` (Skia/CoreText in `flutter test` on macOS renders CBDT/CBLC `NotoColorEmoji.ttf` as tofu).
5. Implement `_FfmpegRawRecorder` (piping `RepaintBoundary.toImage(pixelRatio: ...)` raw `rgba` frames to `ffmpeg`), `_MacCursorPainter` (crisp arrow + subtle brand-colored left-click ring + distinct visual badges/rings for non-obvious clicks like `Right-click` or `Cmd + Click`), and `_DemoStageDriver` (`hold`, `recordAnimation`, `typeText`, `pressEnter`, `glideMouseTo`, `glideAndTap`, `glideAndTapOffset`, `glideAndTapTextOffset`, `glideAndSelectTextRange`, `glideAndDrag`, `selectAllAndDeleteForLoop`).
6. Add clean demo-friendly constructor flags to the clone's editor pane only when genuinely useful for focused embedding (e.g., `showTopToolbar: false`, `initialFindBarVisible: true`), preserving real app defaults.

### Step 2 — Audit Full Feature Lifecycle, Then Design Framing & Choreography (One Clip at a Time)
Before writing a clip's script, consult [references/framing-and-gotchas.md](references/framing-and-gotchas.md) and complete this sequence:
1. **Mandatory Pre-Clip Lifecycle & Mid-Typing Behavior Audit (against `doc/clone_spec/`):**
   - Read the feature's exact behavioral rules in `doc/clone_spec/ux_behaviors.md` and `content_and_formatting_matrix.md` — do **not** rely solely on a static reference screenshot or assume `super_editor`'s stock reactions match the target app.
   - Verify **how live syntax transitions unfold mid-typing** in the real target app (e.g., in Obsidian Live Preview, typing `# ` styles the line at heading size immediately while keeping `#` visible until the caret leaves the line — it does not silently erase `#` while the caret is still on the heading).
   - Trace the clone's actual code across the **entire user lifecycle**: **Blank-note creation/entry** (every documented shortcut, Markdown trigger like `---`, slash command, menu item, and empty-state visibility guard) → **Active editing, live preview/reveal & block left-margin alignment** → **Secondary interactions, fold/collapse underlay cleanup, exit, & deletion**.
   - Actively check for static-fixture shortcuts and stubs: hidden empty-state gates (e.g., `items.isNotEmpty` preventing creation on a blank note), hardcoded dummy-data stubs (e.g., appending a canned item instead of opening an empty focused input), or missing typing triggers.
   - If *any* documented creation trigger or lifecycle behavior is missing or stubbed, **fix the clone in `lib/` and add a widget test verifying blank-note creation first**, before writing the demo script.
2. **Tight viewport / crop geometry:**
   - **Macro canvas clips (no outer chrome):** Render a compact logical stage at `2.0×–3.0×` `pixelRatio` and apply an `ffmpeg` `crop=W:H:X:Y` (plus `scale=900:-2:flags=lanczos` if needed) so content fills ~80–85% of the width and fits snugly vertically (`Unused bottom band <= 30%`, ideally `< 15%`) with zero dead half-canvas below.
   - **Popover / menu / floating-bar clips:** Size the logical stage tightly to the tallest interactive state (e.g. `450×256` @ `2.0×` → `900×512`, or `600×420` @ `1.5×` → `900×630`) so overlays never clip and empty vertical space stays minimal.
3. **Silent-viewer self-evidence & syntax readability pacing:**
   - **Pause briefly (`~220–350 ms`) before Markdown conversion triggers:** Right before pressing the character that triggers a live visual transform (such as the space after `##`, the closing `**` or `==`, or Enter after ```` ``` ```` / `---`), hold briefly so silent viewers can actually read the typed syntax before watching it convert.
   - **Show clean exits from styled pills/tokens:** When finishing an inline pill (`#tag`, `` `code` ``, highlight), visibly type the terminating Space/Enter or ArrowRight transition so the caret never appears to teleport out of the pill.
   - Every token, gesture, or control shown in a silent clip must visually demonstrate its signature payoff *within that clip's mode*. Save mode-dependent behaviors (such as `%%comments%%` disappearing in Reading View) for the mode-switching clip rather than leaving them looking "unconverted" beside delimiter-collapsing spans.
   - Visually distinguish non-obvious pointer interactions (e.g., amber double-ring + `Right-click` badge for context menus; `Cmd + Click` badge for modifier jumps) and move the cursor cleanly to an unambiguous target before clicking.
4. **Smooth motion & authentic user interactions:**
   - Only type characters a real user would genuinely type on a keyboard — never inject un-typeable symbols/emojis or skip a real popover/picker via programmatic `InsertPlainTextAtCaretRequest` shortcuts. Whenever a user is expected to select from a popover, menu, or swatch bar, open and interact with the real UI (trimming the number of repeated items if needed for pacing).
   - Use `hold(ms)` (repeating 1 captured frame) only when the scene is static.
   - Use `recordAnimation(ms)` and `animateEveryFrame: true` whenever a scroll, menu, dialog, `AnimatedSize`, GIF, Typewriter Mode glide, or final hero caret blink is animating so every `1/24 s` frame renders smoothly.
   - Glide the synthetic cursor smoothly (`Curves.easeInOutCubic`) from off-frame and back off-frame before hiding.
   - **Real pointer events for clicks and drag-selection:** Always drive caret clicks (`tester.tapAt(pos)`) and drag-selection (`tester.startGesture(start, kind: PointerDeviceKind.mouse)` → `gesture.moveTo(pos)` → `gesture.up()` → `gesture.removePointer()`) through Flutter's real pointer pipeline with the synthetic cursor painted at the exact same `pos` on every frame. Never fake a drag selection by calling programmatic `ChangeSelectionRequest` while separately interpolating the fake cursor — real pointer events keep selection 100% locked to the cursor tip (including across wrapped lines) and also catch real hit-test bugs (e.g., `DecoratedBox` swallowing drags inside custom `DocumentComponent`s).
   - Default `dispatchPointer: false` during non-dragging glides so parked Flutter pointers never leak stray tooltips, hover chevrons, or stuck menu highlights. Always call `gesture.removePointer()` right after `gesture.up()` (or after intentionally dispatching hover-to-reveal chrome).
5. **Pixel-exact loop return:**
   - Return document content, scroll position (`0.0`), overlay visibility, cursor visibility, and caret blink phase (`alpha >= 0.5`) to match Frame 0 identically.

### Step 3 — Record, Programmatically Verify & Visually Inspect
1. Record the single clip:
   ```bash
   flutter test test/<clone>_demo_videos_test.dart \
     --dart-define=<CLONE>_RECORD_DEMOS=true \
     --dart-define=<CLONE>_DEMO_FILTER=<NN>
   ```
2. Run the stdlib-only verifier script (extracting PNG frames + `4×3` contact sheet into your scratch directory — never `/tmp/` and never inside the git repo), passing `--expected-theme dark` or `--expected-theme light` to enforce library-wide theme consistency:
   ```bash
   python3 .agents/skills/record-clone-demos/scripts/verify_demo_video.py \
     app_clones/<clone>/doc/demos/<NN>_<name>.mp4 \
     --expected-theme <dark|light> \
     --out-dir <scratch_dir>/clip<NN> \
     --contact-sheet
   ```
3. **Mandatory Visual QA:** Open the extracted start, key-beat, end, and `4×3` contact-sheet PNGs with `view_file` (plus a dense `ffmpeg` frame strip around any trigger keystroke, popover, or tap transition) and check:
   - [ ] **Single cohesive feature:** Does the clip focus strictly on one cohesive feature (or tightly related sub-features of one workflow/control) with zero unrelated features tacked on?
   - [ ] Output is `900 px` wide, even height, balanced aspect ratio (`~1.4:1`–`2.3:1`), `24 fps`, `h264`/`yuv420p`, consistent canvas theme polarity across the whole library, and compact in size?
   - [ ] `Frame 0 vs Final` `mean_diff < 0.5` (seamless loop) and `Unused bottom band <= 30%` (no half-empty vertical dead space)?
   - [ ] **Live caret clearly visible** on Frame 0 (if editable), while typing, on pill/tag exits, and at every simulated cursor tap beat?
   - [ ] **Syntax readability:** Do live Markdown conversion triggers (`## `, `**...**`, `---`, ```` ``` ````) pause long enough before converting for a viewer to read the syntax?
   - [ ] **From-scratch creation shown:** For authoring/structured-content features, does the clip show how a user actually creates the construct from scratch via the real target-app trigger (never starting with it pre-populated to hide a missing/stubbed trigger)?
   - [ ] **Authentic user behavior:** Every typed character is genuinely keyboard-typeable, and every popover/picker/menu action is performed through the real UI (no programmatic text/emoji shortcuts bypassing user-facing popovers)?
   - [ ] **Strict target-app fidelity & clean block layout:** Colors, pills, borders, typography, left-margin alignment (e.g., tables/callouts aligned with body text unless target indents them), collapsed-section underlays (zero ghost highlights/code pills when folded), and live-conversion behaviors match `doc/clone_spec/`?
   - [ ] Zero clipped popovers/menus/dialogs (including transient trigger flashes), zero tofu emojis/icons, zero stray hover tooltips/chevrons?
   - [ ] Every animated transition (scroll, fold, expand, replace, autocomplete, typewriter) reads clearly without jump cuts, and every showcased token/gesture (including right-click / modifier-click badges) is self-evident to a silent first-time viewer?
4. If any genuine clone deviation/bug is uncovered, verify against `doc/clone_spec/`, fix it in `lib/`, run the clone's test suite (`flutter test`), and re-record.

### Step 4 — Present to User & Iterate Until Approved
1. Embed the clip directly in chat using Markdown image syntax with its absolute path (`![Clip NN — Title](/abs/path/to/NN_name.mp4)`), along with its exact resolution, duration, file size, loop `mean_diff`, and any clone fixes landed.
2. Wait for explicit user approval (or tighten framing/pacing based on feedback) before moving to Clip `NN + 1`.

### Step 5 — Final Housekeeping
Once all clips are approved:
1. Verify `app_clones/<clone>/doc/demos/` contains only the approved final `.mp4` files (delete any superseded drafts).
2. Remove any temporary draft blocks or unused constants in `test/<clone>_demo_videos_test.dart`.
3. Run `flutter test` and `flutter analyze` across `app_clones/<clone>/` to confirm everything compiles and passes cleanly.

---

## Reference Examples
For completed 16-clip gold-standard implementations produced with this workflow (both light and dark themes), inspect:
- **Dark theme (Obsidian 1.15.1):** `app_clones/obsidian/test/obsidian_demo_videos_test.dart` & `app_clones/obsidian/doc/demos/` (`01_live_preview_markdown.mp4` through `16_stacked_tabs_and_command_palette.mp4`)
- **Light theme (Bear 3.0.7):** `app_clones/bear/test/bear_demo_videos_test.dart` & `app_clones/bear/doc/demos/` (`01_live_markdown_and_reveal.mp4` through `16_typewriter_mode.mp4`)
