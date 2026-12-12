# Bear 3.0.7 Clone (`super_editor`)

A macOS-focused Bear `3.0.7` clone built with [Super Editor](../../super_editor), demonstrating live Markdown auto-conversion, caret-driven Hide/Reveal syntax, rich interactive document components, and Bear's 3-pane macOS workspace with Liquid Glass chrome.

## Feature Demos

Short, tightly-framed marketing clips (`1050×660`, 24 fps, H.264 `yuv420p`, `+faststart`, silent `.mp4`, ~1.4 MB total) showcasing each unique Bear editor component and interaction:

| # | Feature | Demo Video | Size | Length |
|---|---|---|---|---|
| 01 | **Live Markdown & Caret Hide/Reveal** — auto-converts `**bold**`, `_italic_`, `~underline~`, `==highlight==`, and `` `inline code` `` while typing, and reveals muted syntax when the caret enters a span | [`01_live_markdown_and_reveal.mp4`](doc/demos/01_live_markdown_and_reveal.mp4) | 52 KB | 11.9s |
| 02 | **Headings, Gutter Picker & `BIU` Style Bar** — `# ` / `## ` heading conversion, floating bottom Style Bar formatting, and `≡ₙ` gutter level switching | [`02_headings_and_style_bar.mp4`](doc/demos/02_headings_and_style_bar.mp4) | 109 KB | 17.9s |
| 03 | **Todos, 4-Level Red Bullets & Section Folding** — live `- [ ] ` todo conversion, dim-without-strikethrough completion, 4-level bullet hierarchy, and heading fold/unfold via `···` pills | [`03_todos_lists_and_folding.mp4`](doc/demos/03_todos_lists_and_folding.mp4) | 83 KB | 10.8s |
| 04 | **Callout Blocks** — live `> [!NOTE] ` / `> [!IMPORTANT] ` Markdown conversion and in-place style switching (`Note` → `Tip` → `Warning` → `Important`) | [`04_callouts.mp4`](doc/demos/04_callouts.mp4) | 110 KB | 18.1s |
| 05 | **Editable Markdown Tables** — live `\| Material \| Nozzle \| ` pipe-table creation, cell editing, column alignment, adding columns, and adding rows via the cell `⋮` menu | [`05_tables.mp4`](doc/demos/05_tables.mp4) | 216 KB | 23.5s |
| 06 | **Syntax-Highlighted Code Blocks & Footnotes** — ```` ```py ```` fenced code block highlighting, inserting footnotes via Style Bar overflow, and jumping back via `↩` | [`06_code_block_and_footnotes.mp4`](doc/demos/06_code_block_and_footnotes.mp4) | 161 KB | 19.7s |
| 07 | **Click-to-Play GIFs & Drag-to-Resize Media** — toggling inline GIF playback and smoothly resizing media via the hover corner handle | [`07_media_and_gif.mp4`](doc/demos/07_media_and_gif.mp4) | 60 KB | 4.2s |
| 08 | **PDF Preview & Rich Link Previews** — toggling a PDF attachment between compact file chip and full-page preview, plus editing a Link Preview card (`Show Preview` toggle) | [`08_pdf_and_link_preview.mp4`](doc/demos/08_pdf_and_link_preview.mp4) | 126 KB | 8.5s |
| 09 | **Tag, Emoji & Wiki-Link Autocomplete** — caret-anchored `#tag`, `:emoji`, and `[[Note/Heading]]` popovers | [`09_autocomplete_and_wikilinks.mp4`](doc/demos/09_autocomplete_and_wikilinks.mp4) | 82 KB | 11.2s |
| 10 | **In-Note Find & Replace** — active yellow & inactive blue match highlights, `1/N` counter, `< >` navigation, single `Replace`, and `All` | [`10_find_and_replace.mp4`](doc/demos/10_find_and_replace.mp4) | 151 KB | 12.2s |
| 11 | **3-Tab Info Panel & Typewriter Mode** — `Statistics`, `Table Of Contents` jump navigation, `Backlinks`, and `Typewriter Mode` | [`11_info_panel_and_typewriter.mp4`](doc/demos/11_info_panel_and_typewriter.mp4) | 231 KB | 11.8s |

## Regenerating the Demo Videos

Requires `ffmpeg` on `PATH`. All 11 clips are deterministically rendered from the live widget tree via [`test/bear_demo_videos_test.dart`](test/bear_demo_videos_test.dart):

```bash
flutter test test/bear_demo_videos_test.dart --dart-define=BEAR_RECORD_DEMOS=true
```

## Running the App & Tests

```bash
flutter run -d macos
flutter analyze
flutter test
```
