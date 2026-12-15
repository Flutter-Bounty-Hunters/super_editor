# Quill v2.0.3 — UX Behaviors & Editing Lifecycles

> Derived strictly from live `quill@2.0.3` observation (`S01`–`S15`, `C01`–`C02`) and official `slab/quill@v2.0.3` module sources (`keyboard.ts`, `toolbar.ts`, `syntax.ts`, `table.ts`, `history.ts`, `snow.ts`, `bubble.ts`).

---

## 1. Signature Editor Mechanics

1. **Line-Oriented Block Model:** Adjacent `code-block` lines visually merge into one `.ql-code-block-container`; toggling `code-block` off on a subset of lines splits only those lines back to plain paragraphs. Blockquotes are single-line blocks (`Enter` on an empty blockquote exits to a normal paragraph).
2. **Exclusive & Mutually Exclusive Inline Formats:**
   - `font`, `size`, `color`, and `background` replace any prior value of the same format family cleanly.
   - `script: 'sub'` and `script: 'super'` are mutually exclusive (enabling one removes the other).
3. **Toolbar Active State Sync (`toolbar.ts`, `C01`):** Selection/caret changes immediately sync toolbar icons (`#0066CC` in Snow, `#FFFFFF` in Bubble), picker labels (`Font`, `Size`, `Header`, `Align`), color indicator bars, and `direction` icon orientation (`direction-ltr` ↔ `direction-rtl`).
4. **Direction + Alignment Coupling (`toolbar.ts`):**
   - Toggling `direction: rtl` on an unaligned block automatically sets `align: right`; toggling `direction` off clears coupled `align: right`.
   - When `direction: rtl` is active, toolbar `indent (+1)` and `outdent (-1)` buttons invert their sign, clamped to `0..8`.
5. **Clean Formatting (`Tx`):** On a collapsed caret, clears active typing inline formats; on an expanded selection, strips all inline formats and resets block-level formats on selected lines.
6. **Link Creation & Preview Lifecycle (`snow.ts`, `bubble.ts`, `S07`, `S14`):**
   - **Snow:** Placing a collapsed caret inside a hyperlink opens the `Visit URL: <href> | Edit | Remove` preview tooltip. Clicking `Edit` (or clicking the toolbar Link icon / `Cmd/Ctrl+K`) opens `Enter link: [input] Save`. Auto-prepends `mailto:` for email addresses and normalizes URLs.
   - **Bubble:** Clicking the Link icon inside the dark floating pill swaps the pill contents to an inline borderless URL input with `×` close button (`S14`, `C02`).
7. **Interactive Checklists (`S03`, `S10`, `C01`):** Clicking a checklist checkbox toggles `unchecked` ↔ `checked` without moving focus away; checked text retains normal styling (no strikethrough). Pressing `Enter` at the end of a checked item creates a new **unchecked** checklist item.
8. **Code Block Mechanics (`syntax.ts`, `keyboard.ts`, `S11`):**
   - Changing the top-right language `<select>` updates every contiguous line in that code block container.
   - `Tab` inserts 2 spaces; `Shift+Tab` outdents up to 2 leading spaces.
   - Pressing `Enter` twice consecutively on empty code lines exits the code block to a plain paragraph.
9. **Embed Insertion (`base.ts`, `S07`, `S12`):**
   - **Video:** Snow `Enter video:` tooltip normalizes YouTube (`youtu.be` / `watch?v=`) and Vimeo URLs to embed URLs and inserts a block video embed.
   - **Formula:** Snow `Enter formula:` tooltip inserts an inline math formula span followed by a trailing space.
   - **Image:** Inserts a responsive image embed supporting block alignment.
10. **Undo/Redo History (`history.ts`):** Headless keyboard-driven history (`Cmd/Ctrl+Z`, `Cmd/Ctrl+Shift+Z` / `Ctrl+Y`) with 1000ms typing coalescing and 100-entry stack depth.
11. **Table Module (`table.ts`, `keyboard.ts`, `S13`):** Headless API-driven table creation/row/column mutation (`insertTable`, `insertRowAbove/Below`, `insertColumnLeft/Right`, `deleteRow/Column/Table`), with `Tab`/`Shift+Tab` moving across cells and `ArrowUp`/`ArrowDown` navigating vertically between rows.

---

## 2. Editing Lifecycle & Syntax Transition Rules

| Feature | Before Trigger | Immediately After Trigger (Caret On Line/Span) | Caret Leaves | Caret Re-Enters | Exit / Deletion |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **List Autofill** (`- `, `* `, `1. `, `[] `, `[ ] `, `[x] `) | Plain paragraph at offset 0 (ignored inside `blockquote` and `code-block`) | Typing `Space` strips the prefix token immediately and converts the line to bullet / ordered / unchecked / checked list with caret at offset 0 | Remains list item | Caret starts at text offset 0 (past gutter marker) | `Backspace` at offset 0 outdents (`indent > 0`) or exits list (`indent == 0`); `Enter` on empty list item exits to plain paragraph |
| **Headings (H1–H6)** | Plain paragraph or selection | Toolbar `H1`/`H2` or `Header` picker sets heading level immediately (`#0066CC` active icon) | Remains heading | Caret shows active heading button/picker | `Enter` at end of heading creates a new **Normal** paragraph; `Backspace` on empty heading exits to paragraph |
| **Blockquote** | Plain paragraph | Toolbar `Blockquote` applies `4px #CCCCCC` left bar immediately | Remains blockquote | Active `Blockquote` icon highlights `#0066CC` | `Enter` on empty blockquote or `Backspace` at offset 0 exits to paragraph |
| **Code Block** | Plain paragraph(s) | Toolbar `Code Block` converts line(s) into `#23241F` code line(s) merging adjacent code lines and showing top-right language dropdown | Remains highlighted code block | Active `Code Block` icon highlights `#0066CC` | 2 consecutive empty `Enter`s exit to plain paragraph; toggling `Code Block` off splits only selected lines back to paragraphs |
| **Snow Hyperlink** | Selected text or collapsed caret | `Cmd/Ctrl+K` or Link button opens `Enter link:` tooltip; `Enter`/`Save` applies `#0066CC` underlined link and closes tooltip | Link stays styled blue underline; tooltip hides | Collapsed caret inside link opens `Visit URL \| Edit \| Remove` preview tooltip | Clicking `Remove` strips link attribution while keeping text |
| **Bubble Pill** | Frameless canvas, no toolbar visible | Drag/keyboard selection (>0 chars) reveals `#444444` floating pill anchored to selection bounds (`C02`) | Collapsing selection hides pill immediately | Re-selecting text re-shows pill synced to active formats | Clicking `Link` enters inline URL edit mode; `Esc` or `×` returns/dismisses |

---

## 3. Keyboard Shortcuts Table

| Action | macOS | Windows / Linux | Ref |
| :--- | :--- | :--- | :--- |
| Bold | `Cmd+B` | `Ctrl+B` | `keyboard.ts` |
| Italic | `Cmd+I` | `Ctrl+I` | `keyboard.ts` |
| Underline | `Cmd+U` | `Ctrl+U` | `keyboard.ts` |
| Link Tooltip | `Cmd+K` | `Ctrl+K` | `snow.ts` |
| Undo | `Cmd+Z` | `Ctrl+Z` | `history.ts` |
| Redo | `Cmd+Shift+Z` | `Ctrl+Y` / `Ctrl+Shift+Z` | `history.ts` |
| Indent List / Code Line | `Tab` | `Tab` | `keyboard.ts` |
| Outdent List / Code Line | `Shift+Tab` | `Shift+Tab` | `keyboard.ts` |
| Table Next / Previous Cell | `Tab` / `Shift+Tab` | `Tab` / `Shift+Tab` | `keyboard.ts` |
| Exit Empty Heading / Quote / List | `Enter` or `Backspace` at offset 0 | `Enter` or `Backspace` at offset 0 | `keyboard.ts` |
| Exit Code Block | Double `Enter` on empty line | Double `Enter` on empty line | `keyboard.ts` |
