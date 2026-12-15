# Quill v2.0.3 — Clone Scope Boundary

> Binary scope contract for `app_clones/quill` built on `super_editor`.

---

## In Scope

### Visible Primary-Screen UI (Zero Invented Chrome)
1. **Authentic Snow Full Standalone Shell (`S01`, `S02`, `S03`, `S04`):**
   - Flat `#FFFFFF` canvas with **no outer app header bar, no theme switcher bar, no preset dropdown, no Delta drawer, and no drop-shadowed card chrome**.
   - Contiguous `1px solid #CCCCCC` `.ql-toolbar.ql-snow` (`8px` padding, wrapping `span.ql-formats` clusters with `15px` gaps) directly attached to `.ql-container.ql-snow` (`border-top: 0`, `12px 15px` editor padding, `13px` sans-serif, `1.42` line-height, italic `"Compose an epic..."` placeholder when empty).
   - **Exact 18×18 SVG toolbar icons** matching `slab/quill@v2.0.3/packages/quill/src/assets/icons/*.svg` (`#444444` default, `#0066CC` hover/active, live `.ql-color-label` tinting on color/background triggers).
2. **Complete Snow Pickers & Tooltips (`S05`, `S06`, `S07`):**
   - `Font` (`Sans Serif`, `Serif`, `Monospace`), `Size` (`Small`, `Normal`, `Large`, `Huge`), `Header` (`Heading 1–3`, `Normal`), and `Align` (`left`/`center`/`right`/`justify`) dropdown pickers with live WYSIWYG previews and seamless `#CCCCCC` expanded borders.
   - `Text Color` & `Background Color` `7×5` (35-swatch) grids.
   - Snow floating tooltip for Link Preview (`Visit URL: ... | Edit | Remove`), Link Edit (`Enter link:` + `mailto:` detection), Video (`Enter video:` + YouTube/Vimeo URL normalization), and Formula (`Enter formula:`).
3. **Complete Inline & Block Formatting (`S03`, `S08`, `S09`, `S10`, `S11`, `C01`):**
   - Bold, Italic, Underline, Strikethrough, Inline Code (`#F0F0F0` pill), Font Family, Font Size, Subscript/Superscript (mutually exclusive), Text/Background Color, Hyperlinks, Clean (`Tx`).
   - Headings `H1`–`H6`, single-line Blockquote, line-oriented Atom One Dark Code Blocks with adjacent-line merging and top-right 14-language selector, Ordered Lists (`1.` → `a.` → `i.` cycle), Bullet Lists, Interactive Checklists (no strikethrough), List Autofill (`- `, `* `, `1. `, `[] `, `[ ] `, `[x] `), Indentation `0..8`, Alignment, and RTL+Align coupling.
4. **Rich Embeds (`S03`, `S07`, `S12`):**
   - Image embed, Video embed, and Inline KaTeX Formula embed with alignment support.

### Headless / API-Only / Configurable Capabilities (No Added UI Chrome)
These genuine Quill v2 core features have **no visible buttons on the primary Snow Full screen** and MUST be implemented in the editor/widget API and verified via keyboard shortcuts, widget tests, and unit tests — **without inventing extra outer chrome**:
1. **Snow Compact & Bubble Theme Configurations (`S14`, `S15`, `C02`):** Configurable via `QuillEditorTheme` widget parameter (just like `new Quill('#editor', { theme: 'bubble' })`), including the dark `#444444` floating Bubble pill, upward/downward arrow pointer, active `#FFFFFF` icons, and inline link input with `×`.
2. **Quill v2 Table Module (`S13`):** `QuillTableNode`, `QuillInsertTableCommand`, row/column insert/delete & table delete commands, fixed `1px solid #000000` grid rendering, inline cell formatting, and `Tab`/`Shift+Tab`/`ArrowUp`/`ArrowDown` cell navigation.
3. **Undo / Redo History (`history.ts`):** Keyboard-driven (`Cmd/Ctrl+Z`, `Cmd/Ctrl+Shift+Z` / `Ctrl+Y`) and programmatic command API with 1000ms coalescing.
4. **Bidirectional Quill v2 Delta Serialization (`dart_quill_delta`):** Programmatic export/import API verified via unit tests.

---

## Explicitly Out of Scope

- **Invented demo/showcase chrome not present in real Quill:** No custom top header bars, theme switcher segmented controls, sample document preset dropdowns, undo/redo chrome buttons, table dropdown menus, or collapsible Delta JSON inspector drawers.
- Non-document product infrastructure: user accounts, authentication, cloud storage, real-time multiplayer/CRDT sync, settings dialogs, billing, CLI tools, or binary export pipelines.
- Live network `<iframe src="youtube/vimeo">` playback inside Flutter (represented faithfully as a visual block video embed with normalized embed URL and alignment support).
- Third-party Quill community modules outside `slab/quill` core (`@mentions`, emoji pickers, image drag-resize handles, merged table cells).
