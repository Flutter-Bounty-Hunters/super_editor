# Framing Patterns, Loop Hygiene & Hard-Won Gotchas

Lessons captured across Bear 3.0.7's 16 approved feature demo videos (`01_live_markdown_and_reveal.mp4` through `16_typewriter_mode.mp4`).

---

## 1. Framing & Zero-Wasted-Height Discipline

Users immediately notice excess vertical whitespace. Treat every pixel of height as intentional:

### Pattern A — High-DPI Macro Crop (Inline & Block Features)
Best for live Markdown, headings, todos, lists, folding, callouts, tables, code blocks, footnotes:
- Hide outer chrome (`showTopToolbar: false`, no sidebar/list).
- Pick a compact logical stage width (e.g., `364`–`480 px`) and render at `2.0×–3.0×` `pixelRatio`.
- Crop tightly around the rendered content using `cropRect` (mapped into `ffmpeg` `crop=W:H:X:Y` + `scale=900:-2:flags=lanczos`) so:
  - Text fills ~80–85% of the frame width.
  - Top/bottom padding is crisp and balanced (~`24–40` logical px), matching the tallest state in the clip with no dead blank half below.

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

## 3. Smooth Scroll & Animation Capture

- **Never use `hold()` or `captureFrame(repeat: N)` across an animating transition.** Repeating a single frame freezes `ScrollController.animateTo`, `AnimatedSize`, `PopupMenu` fades, and animated GIFs.
- For Typewriter Mode or live-scrolling edits, pass `animateEveryFrame: true` to `typeText` and `pressEnter` so each `1/24 s` tick advances and captures the smooth vertical glide.
- After any click that triggers an animation (`PopupMenu`, `Dialog`, `AnimatedSize`, TOC scroll jump), record `recordAnimation(220..340)` before holding.

---

## 4. Seamless Loop Patterns (`mean_diff < 0.5`)

- **From-blank clips:** End with `selectAllAndDeleteForLoop` (select all → pause `550 ms` → delete → normalize remaining node to plain empty `ParagraphNode` → clear & re-place caret at offset `0` → sync caret blink alpha).
- **Stateful / pre-populated document clips:**
  - When deleting newly added trailing paragraphs with `DeleteContentRequest`, **also execute `ChangeSelectionRequest`** in the same `editor.execute([...])` batch to place the caret back on a surviving node! Otherwise `composer.selection` still references the deleted node ID, causing scroll/typewriter/overlay listeners (`layout.getRectForPosition`) to return `null`.
  - When jumping back to the top heading via TOC or closing a mode, confirm scroll offset returns to exactly `0.0` (not `19.0` or clamped to a non-zero offset).
  - Always glide the synthetic cursor off-frame and call `hideCursor()` before the final `hold`.

---

## 5. Real Clone Bugs Demos Consistently Expose (Fix the App, Not the Script!)

Visual frame QA during Bear's 16 clips caught and fixed real product issues — watch for the same classes of bugs in future clones:

| Bug Category | What Appears in Frames | Proper Fix in Clone |
|---|---|---|
| Embedded `TextField` in `DocumentComponent` | Broken selection, focus fights, non-native editing | Build custom blocks (e.g. tables) with native Super Editor `DocumentComponent` + `TextComponent` only |
| Multi-line wrapped inline spans (`code`, `highlight`, `tag`) | One giant bounding box spanning unrelated words between lines | Compute snug per-line rectangles (`_computeLineRectsForSpan`) in the underlay painter |
| Viewport jump on Find/Replace All | Stepping matches or Replace All scrolls title off-screen on short notes | Pass `onlyIfOffscreen: true` when stepping matches; append `ClearSelectionRequest()` after Replace All |
| Top-heading TOC jump offset | Jumping to H1 scrolls to `y = 19` instead of `0.0` | Animate cleanly to `minScrollExtent` (`0.0`) when jumping to the document's first node |
| Typewriter Mode toggle jump | Toggling top spacer (`56 ↔ 240`) causes 1-frame jump or strands H1 off-screen on turn-off | Compensate `_scrollController` by `±topPaddingDelta` in post-frame callback before animating to center |
| Emoji tofu boxes on macOS | `□` glyphs in autocomplete or document | Load `/System/Library/Fonts/Apple Color Emoji.ttc` and put `"Apple Color Emoji"` first in `fontFamilyFallback` |
| Popover width mismatch | Autocomplete overflows narrow stage or looks misaligned | Align popover widget width and anchor clamp width to the same constant |
| Clipped or cramped floating bar | Excessive top padding above Find bar when top toolbar is hidden | Make bar `topPadding` and stylesheet first-node top padding responsive to `showTopToolbar` / `isFindBarVisible` |

---

## 6. Reference Shot List (Bear 3.0.7 — 16 Clips, ~2.18 MB Total)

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
