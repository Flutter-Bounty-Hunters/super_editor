# Framing Patterns, Loop Hygiene & Hard-Won Gotchas

Lessons captured across **Bear 3.0.7** (16 light-theme clips) and **Obsidian 1.15.1** (16 dark-theme clips).

---

## 1. Framing, Theme Polarity & Zero-Wasted-Height Discipline

Users immediately notice inconsistent themes or excess vertical whitespace. Treat every pixel of height and canvas tone as intentional:

- **One theme polarity for the whole library:** Keep every clip in the clone's flagship theme (e.g., all dark `#1A1A1A`/`#1C1C1C` for Obsidian, all light `#FFFFFF` for Bear) unless a clip specifically demonstrates theme switching. Pass `--expected-theme dark|light` to `verify_demo_video.py` so a single misconfigured clip can never slip through.
- **Tight active vertical fill (`Unused bottom band <= 30%`, ideally `< 15%`):** Measure the tallest state actually rendered during the clip and size the logical viewport / crop height directly to it. Never leave half of the canvas empty below the content; `verify_demo_video.py` automatically measures and fails clips with `> 30%` pure unused bottom background.

### Pattern A — High-DPI Macro Crop (Inline & Block Features)
Best for live Markdown, headings, todos, lists, folding, callouts, tables, code blocks, footnotes:
- Hide outer chrome (`showTopToolbar: false`, no sidebar/list).
- Pick a compact text column (`~250–300 px` logical text width, e.g. `300 px` crop width @ `3.0×` = native `900 px` with zero scaling) so copy wraps naturally into 3–4 balanced lines rather than a skinny, extra-wide `2`-line ribbon.
- **Avoid overly wide/short strips (`> 2.5:1`, e.g. `900×286`).** Aim for cohesive card proportions between `~1.4:1` and `2.3:1` (typically `900×396`–`900×680`) so clips sit harmoniously side-by-side in web showcase grids.
- Crop tightly around the rendered content using `cropRect` (mapped into `ffmpeg` `crop=W:H:X:Y` + `scale=900:-2:flags=lanczos` if needed) so:
  - Text fills ~80–85% of the frame width with no awkward word splits or orphan punctuation.
  - Top/bottom padding is crisp and symmetrical (~`18–26` logical px), matching the tallest state in the clip with no dead blank half below.

### Pattern B — Tight Popover / Chrome Viewport (Menus, Popovers, Find Bar, Modes)
Best for autocomplete popovers, Find & Replace, Info Panel, Typewriter Mode:
- Measure the tallest interactive state (e.g. Find & Replace expanded + 2 paragraphs, or Info Panel Statistics tab, or overflow `⋮` menu).
- Size the logical stage directly so `width * pixelRatio == 900`:
  - Compact autocomplete: `450×256 @ 2.0×` → `900×512` (tightened to 2 compact lines so the popover sits snugly inside the frame with zero excess height below).
  - Find & Replace bar + short note: `450×272 @ 2.0×` → `900×544` (with `topPadding` tightened when `showTopToolbar: false` and reduced first-node top padding while Find bar is open).
  - Floating Info Panel / Overflow Menu / Typewriter Mode: `600×420 @ 1.5×` → `900×630` (gives the `286 px` popover or `⋮` menu full clearance while keeping the note readable on the left).

---

## 2. Pointer Hover Traps (Tooltips, Fold Chevrons & Stuck Menu Highlights)

**Gotcha:** Leaving a real Flutter mouse pointer (`PointerDeviceKind.mouse`) parked over a widget causes three invisible artifacts that show up on frame inspection:
1. `Tooltip` / `PopupMenuButton(tooltip: ...)` pops up a dark gray tooltip box at the end of the clip, breaking Frame 0 vs Final parity.
2. Hover-reactive widgets (like Bear's heading fold chevron) stay visible on Frame N-1 when they were hidden on Frame 0.
3. Opening a `PopupMenuButton` while the real pointer is parked at menu coordinates highlights a random row gray.

**Rule:**
- Pass `dispatchPointer: false` for normal `glideMouseTo` / `glideAndTap` calls (the synthetic `_MacCursorPainter` renders the visual cursor, and `tester.tapAt` fires the click cleanly).
- When a feature genuinely requires real pointer hover (e.g., revealing an auto-hiding top toolbar), dispatch a transient hover in an **empty canvas corner** away from headings/buttons/menus and call `removePointer()` immediately:
  ```dart
  final hoverGesture = await tester.createGesture(kind: ui.PointerDeviceKind.mouse);
  await hoverGesture.addPointer(location: const Offset(8, 412));
  await hoverGesture.moveTo(const Offset(12, 412));
  await hoverGesture.removePointer();
  ```

---

## 3. Smooth Scroll, Syntax Pacing, Caret Blink & Animation Capture

- **Pre-conversion syntax pause (`~220–350 ms`):** When typing Markdown syntax that transforms immediately on a trigger character (`## `, `**bold**`, `==highlight==`, `> `, ```` ``` ````, `---`), add a short `hold(250..350)` *right before* the trigger keystroke so a silent viewer can read the raw syntax before it converts.
- **Natural exit from styled inline pills:** After typing a `#tag`, inline code span, or highlight, visibly type the exiting Space/Enter or ArrowRight step so the caret clearly leaves the pill instead of seeming to teleport.
- **Never use `hold()` or `captureFrame(repeat: N)` across an animating transition.** Repeating a single frame freezes `ScrollController.animateTo`, `AnimatedSize`, `PopupMenu` fades, animated GIFs, and caret blinking.
- For Typewriter Mode or live-scrolling edits, pass `animateEveryFrame: true` to `typeText` and `pressEnter` so each `1/24 s` tick advances and captures the smooth vertical glide.
- For final hero holds where the caret is parked at the end of the text, prefer `recordAnimation(ms)` over `hold(ms)` so the caret blinks naturally rather than freezing off-blink.
- After any click that triggers an animation (`PopupMenu`, `Dialog`, `AnimatedSize`, TOC scroll jump), record `recordAnimation(220..340)` before holding.

---

## 4. Seamless Loop Patterns (`mean_diff < 0.5`)

- **From-blank clips:** End with `selectAllAndDeleteForLoop` (select all → pause `550 ms` → delete → normalize remaining node to plain empty `ParagraphNode` → clear & re-place caret at offset `0` → assert `DocumentKeys.caret` exists and sync blink alpha).
- **Stateful / pre-populated document clips:**
  - When deleting newly added trailing paragraphs with `DeleteContentRequest`, **also execute `ChangeSelectionRequest`** in the same `editor.execute([...])` batch to place the caret back on a surviving node! Otherwise `composer.selection` still references the deleted node ID, causing scroll/typewriter/overlay listeners (`layout.getRectForPosition`) to return `null`.
  - When jumping back to the top heading via TOC or closing a mode, confirm scroll offset returns to exactly `0.0` (not `19.0` or clamped to a non-zero offset).
  - Always glide the synthetic cursor off-frame and call `hideCursor()` before the final `hold`.

---

## 5. Strict Target-App Fidelity & Real Clone Bugs Demos Expose

**Golden Rule — Clone, Don't Improvise:**
- Never invent borders, strokes, shadows, or boosted contrast to make an element "pop" in a marketing clip (for example, Obsidian's default `--code-background` is genuinely a subtle `#232323` on `#1C1C1C` with `4 px` radius and **no border** — adding a stroke or brighter fill breaks fidelity).
- Whenever a color, surface, alignment, or live-conversion behavior looks subtle or questionable during frame QA, **verify against `doc/clone_spec/` (and observed target-app behavior) first** — never assume stock `super_editor` reactions match the target app (e.g., Obsidian Live Preview renders `# ` at heading size while keeping `#` visible until the caret moves off the line).
- **Simulate authentic user behavior only:** Every character typed by the caret must be genuinely typeable by a real user on a keyboard. Never programmatically inject non-keyboard characters (like `🔴`/`🔵` circle emojis) or skip a real popover/picker/menu via `InsertPlainTextAtCaretRequest` or direct document edits just to speed up a clip. Always open the real popover/menu and click or keyboard-select; if repeating the popover for every variant makes the clip too long, trim the showcase to 2–4 representative items instead.
- **Audit blank-note creation before scripting (no pre-populated shortcuts):** Reference screenshots almost always show pre-populated notes, which hides missing or stubbed authoring triggers (e.g., an empty-state guard like `properties.isNotEmpty`, a hardcoded `status: draft` add-button stub, or a missing `---` line-1 reaction). For every authoring feature, verify the real creation triggers in `doc/clone_spec/ux_behaviors.md`, fix any missing/stubbed trigger in `lib/` with a blank-note widget test first, and record the clip creating the construct from scratch.
- For silent-viewer clarity, choose showcase content whose payoff happens *in the active clip's mode* (e.g., show `%%comments%%` vanishing in a Reading View / Mode-Switching clip rather than in a Live Preview clip where `%%` stays visible), and visually distinguish non-left clicks (`Right-click` double-ring + badge, `Cmd + Click` badge).

Visual frame QA during clone demos consistently catches real product issues — watch for these classes of bugs:

| Bug Category | What Appears in Frames | Proper Fix in Clone / Harness |
|---|---|---|
| Pre-populated fixture hiding missing/stubbed creation | Structured feature (e.g. YAML Properties) already exists on Frame 0 instead of being created live; `⌘;` appends hardcoded dummy data or `---` does nothing | Audit `ux_behaviors.md` creation triggers from a blank note; remove `isNotEmpty` creation blockers, replace dummy stubs with empty focused inputs, add blank-note widget tests, and start the clip before the construct exists |
| Ghost underlays on collapsed sections/callouts | Collapsing a callout or folded heading hides the text, but inline-code or highlight background pills still float in empty space | Skip hidden/collapsed node IDs inside custom `DocumentUnderlayBuilder`s and `DocumentOverlayBuilder`s |
| Unexpected horizontal inset on custom blocks | Tables, code blocks, or callouts sit indented farther right than sibling body paragraphs | Audit stylesheet `padding` vs. component internal `margin`/`padding` so custom blocks share the exact left content edge of paragraphs unless the target app indents them |
| Wrong live Markdown conversion timing | Typing `# ` either keeps regular body size until Enter or erases `#` immediately even while the caret is still on the line | Verify the target app's exact mid-typing behavior (e.g. Obsidian Live Preview styles `# ` as heading immediately while keeping `#` visible until the caret leaves the line) rather than relying on stock `super_editor` reactions |
| Missing desktop caret in widget tests | Caret invisible on Frame 0, while typing, and on cursor taps | Set `debugDefaultTargetPlatformOverride = TargetPlatform.macOS`, call `controller.focusEditor()`, and assert `expect(find.byKey(DocumentKeys.caret), findsOneWidget)` |
| Embedded `TextField` in `DocumentComponent` | Broken selection, focus fights, non-native editing | Build custom blocks (e.g. tables) with native Super Editor `DocumentComponent` + `TextComponent` only |
| Multi-line wrapped inline spans (`code`, `highlight`, `tag`) | One giant bounding box spanning unrelated words between lines, or sharp unpadded `TextStyle.backgroundColor` | Compute snug per-line rectangles (`_computeLineRectsForSpan`) in a `DocumentUnderlayBuilder` matching target radius/padding/fill |
| Viewport jump on Find/Replace All | Stepping matches or Replace All scrolls title off-screen on short notes | Pass `onlyIfOffscreen: true` when stepping matches; append `ClearSelectionRequest()` after Replace All |
| Top-heading TOC jump offset | Jumping to H1 scrolls to `y = 19` instead of `0.0` | Animate cleanly to `minScrollExtent` (`0.0`) when jumping to the document's first node |
| Typewriter Mode toggle jump | Toggling top spacer (`56 ↔ 240`) causes 1-frame jump or strands H1 off-screen on turn-off | Compensate `_scrollController` by `±topPaddingDelta` in post-frame callback before animating to center |
| Emoji tofu boxes on macOS | `□` glyphs in autocomplete or document | Load `/System/Library/Fonts/Apple Color Emoji.ttc` and put `"Apple Color Emoji"` first in `fontFamilyFallback` |
| Popover width mismatch | Autocomplete overflows narrow stage or looks misaligned | Align popover widget width and anchor clamp width to the same constant |
| Clipped or cramped floating bar | Excessive top padding above Find bar when top toolbar is hidden | Make bar `topPadding` and stylesheet first-node top padding responsive to `showTopToolbar` / `isFindBarVisible` |

---

## 6. Reference Shot Lists

### Obsidian 1.15.1 (Dark Theme — 16 Clips)
1. `01_live_preview_markdown.mp4` — Caret-aware Live Preview inline Markdown
2. `02_six_color_highlights.mp4` — 6-color highlights via real swatch popover
3. `03_headings_and_folding.mp4` — Live heading syntax & section folding
4. `04_smart_lists_and_tasks.mp4` — Nested lists & interactive task checkboxes
5. `05_callouts.mp4` — Callouts, collapse & right-click type switcher
6. `06_visual_tables.mp4` — Native Super Editor visual table creation & editing
7. `07_code_blocks.mp4` — Syntax-highlighted fenced code blocks
8. `08_footnotes.mp4` — Inline & bottom-linked footnotes
9. `09_yaml_properties.mp4` — Blank-note `---` YAML Properties creation & editing
10. `10_wikilink_autocomplete.mp4` — `[[` wikilink autocomplete popover
11. `11_slash_commands.mp4` — `/` slash command palette
12. `12_image_resize_and_lightbox.mp4` — Inline image embed, drag resize & lightbox
13. `13_live_transclusion_and_page_preview.mp4` — `![[Note#Heading]]` live transclusion & Cmd+Hover Page Preview
14. `14_find_and_replace.mp4` — In-note Find & Replace
15. `15_live_reading_and_source_modes.mp4` — Live Preview ↔ Reading View ↔ Source Mode
16. `16_stacked_tabs_and_command_palette.mp4` — Command Palette (`⌘P`) & Stacked Tabs

### Bear 3.0.7 (Light Theme — 16 Clips)
1. `01_live_markdown_and_reveal.mp4` (`900×396`) — Live inline Markdown & caret hide/reveal
2. `02_headings.mp4` (`900×656`) — Headings H1–H6
3. `03_todos.mp4` (`900×396`) — Interactive todos
4. `04_bulleted_lists.mp4` (`900×576`) — Bulleted lists & nesting
5. `05_folding.mp4` (`900×636`) — Section folding (`···` pill)
6. `06_callouts.mp4` (`900×572`) — Callouts + double-Enter exit
7. `07_tables.mp4` (`900×544`) — Native Super Editor editable tables
8. `08_code_blocks.mp4` (`900×680`) — Syntax-highlighted code blocks + double-Enter exit
9. `09_footnotes.mp4` (`900×524`) — Bidirectional footnotes
10. `10_media_and_gif.mp4` (`900×648`) — Inline media, click-to-play GIF & drag-to-resize
11. `11_pdf_preview.mp4` (`900×944`) — Inline PDF compact chip ↔ full-page preview
12. `12_link_previews.mp4` (`900×756`) — Rich link preview cards & Edit Link modal
13. `13_autocomplete.mp4` (`900×512`) — Caret-anchored autocomplete (`:emoji`, `#tag`, `[[Note/Heading]]`)
14. `14_find_and_replace.mp4` (`900×544`) — In-note Find & Replace with active/inactive highlights
15. `15_info_panel.mp4` (`900×630`) — 3-Tab Info Panel (Statistics, Table Of Contents jump, Backlinks)
16. `16_typewriter_mode.mp4` (`900×630`) — Typewriter Mode (active line pinned vertically centered)
