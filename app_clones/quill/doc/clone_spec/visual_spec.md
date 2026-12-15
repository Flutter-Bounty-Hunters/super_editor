# Quill v2.0.3 — Visual Specification

> **Target:** Quill Rich Text Editor v2.0.3 (Slab) — Snow (Full Standalone) & Bubble Themes  
> **Canonical Surface:** `https://quilljs.com/standalone/full` (`S03`) and `https://quilljs.com/` Snow Full editor (`S01`) / `https://quilljs.com/playground/snow` (`S02`)  
> **Reference Viewport:** Desktop Web `1200×860`  
> **Grounded Media:** `S01`–`S15`, `C01`–`C02`

---

## 1. Window Shell & Pane Architecture

Quill is an embeddable, standalone document editor with **no outer application titlebar, no sidebar, no top mode-switcher bar, and no bottom/side inspector drawer** (`S01`, `S02`, `S03`). The Flutter clone renders ONLY the authentic Quill editor surface directly on a flat `#FFFFFF` viewport background:

1. **Snow Theme Shell (Primary Default — `S01`, `S02`, `S03`, `S04`, `S15`):**
   - **Outer Canvas:** Flat `#FFFFFF` viewport (`S02`, `S03`) with clean margin/full-bleed framing and **zero elevation shadows, zero gray app backdrop, and zero extra header bars**.
   - **Top Toolbar (`.ql-toolbar.ql-snow`):** `1px solid #CCCCCC` border on all four sides, `0px` corner radius, `#FFFFFF` background, `8px` internal padding. Format groups wrap cleanly across rows when the viewport narrows (`S01` single row at `1104px`; `S03` two rows at `960px`; `S15` single `42px` row for Compact default).
   - **Editor Container (`.ql-container.ql-snow`):** Attached directly below the toolbar (`border-top: 0`, `1px solid #CCCCCC` left/right/bottom), `0px` corner radius, `#FFFFFF` background (`S02`, `S03`).
   - **Document Canvas (`.ql-editor`):**
     - Internal padding: `12px` top/bottom, `15px` left/right (`S03`, `S04`).
     - Base typography: `13px` sans-serif (`Helvetica, Arial, sans-serif`), `1.42` line-height (`18.46px`), `#000000` text, `white-space: pre-wrap`, `tab-size: 4` (`S03`).
     - **Empty State (`.ql-blank`, `S02`, `S04`):** Displays italic `"Compose an epic..."` in `rgba(0, 0, 0, 0.6)` (`#666666`) aligned at `left: 15px; top: 12px`.
2. **Bubble Theme Shell (Alternate Theme Configuration — `S14`, `C02`):**
   - No top toolbar bar. Renders only the clean `#FFFFFF` `.ql-container.ql-bubble` canvas (`1px solid #CCCCCC` border or frameless container) (`S14`).
   - Formatting chrome appears exclusively on demand as a dark `#444444` pill (`.ql-tooltip`, `border-radius: 25px`) anchored above or below any non-empty text selection (`S14`, `C02`).

*(Note: Theme selection, Table mutations, and Delta serialization are configuration/API-level capabilities in Quill v2 and have no outer shell chrome on the primary Snow Full screen; see `scope.md`.)*

---

## 2. Toolbars & Formatting Controls

### 2.1 Snow Full Toolbar (`S01`, `S03`, `S05`, `S06`)
Controls are grouped into `span.ql-formats` clusters separated by `15px` right margin (`margin-right: 15px`) with **no vertical divider lines** (`S01`, `S03`).

Every button renders the **exact 18×18 SVG path geometry** from `slab/quill@v2.0.3/packages/quill/src/assets/icons/*.svg` (`2px` rounded-cap `.ql-stroke` and crisp `.ql-fill` elements in `#444444`, transitioning to `#0066CC` on hover/active):

| Group | Controls (Left → Right) | Exact `slab/quill` SVG Assets & Geometry |
| :--- | :--- | :--- |
| **1. Typography** | `Font` picker (`108×24px`), `Size` picker (`98×24px`) | Label (`14px`, weight `500`, `#444444`) + right-aligned `dropdown.svg` (`18×18` up/down chevrons) (`S03`, `S05`) |
| **2. Inline Emphasis** | `Bold`, `Italic`, `Underline`, `Strike` | `28×24px` buttons using `bold.svg`, `italic.svg`, `underline.svg`, `strike.svg` (`S03`) |
| **3. Color Pickers** | `Text Color`, `Background Color` | `28×24px` color pickers using `color.svg` (`A` over `.ql-color-label` bar) and `background.svg` (`A` over hatched `.ql-color-label` grid) (`S03`, `S06`) |
| **4. Script** | `Subscript`, `Superscript` | `28×24px` buttons using `subscript.svg`, `superscript.svg` (`S03`) |
| **5. Block Formats** | `H1`, `H2`, `Blockquote`, `Code Block` | `28×24px` buttons using `header.svg`, `header-2.svg`, `blockquote.svg`, `code.svg` (`S03`) |
| **6. Lists & Indent** | `Ordered`, `Bullet`, `Checklist`, `Outdent (-1)`, `Indent (+1)` | `28×24px` buttons using `list-ordered.svg`, `list-bullet.svg`, `list-check.svg`, `outdent.svg`, `indent.svg` (`S03`) |
| **7. Direction & Align** | `Direction (RTL)`, `Align` picker | `28×24px` button swapping `direction-ltr.svg` ↔ `direction-rtl.svg` when RTL active + `align-left/center/right/justify.svg` icon picker (`S03`, `S05`) |
| **8. Links & Embeds** | `Link`, `Image`, `Video`, `Formula` | `28×24px` buttons using `link.svg`, `image.svg`, `video.svg`, `formula.svg` (`S03`) |
| **9. Clear** | `Clean` | `28×24px` button using `clean.svg` (`S03`) |

**Interactive States (`S03`, `S05`, `S06`, `C01`):**
- **Default:** `#444444` icons/labels on transparent background (`1px solid transparent` picker label border).
- **Hover / Active (`.ql-active`):** Entire icon stroke/fill/label tints to `#0066CC` with no pill background fill (`C01` frames 3–4).
- **Expanded Picker (`.ql-picker.ql-expanded`):** Picker label turns `#CCCCCC` with `1px solid #CCCCCC` border seamlessly merging into the dropdown menu directly below (`S05`, `S06`).

### 2.2 Snow Compact Default Toolbar (`S15`)
4 groups in a single `42px` bar: `Header` picker (`98×24px`: Heading 1–3, Normal) | `Bold`, `Italic`, `Underline`, `Link` | `Ordered`, `Bullet` | `Clean`.

### 2.3 Bubble Floating Pill Toolbar (`S14`, `C02`)
- `#444444` pill (`border-radius: 25px`, `40px` height), centered `6px` triangle pointer above/below selection.
- 2 groups (`12px` gap): `Bold`, `Italic`, `Link` | `H1`, `H2`, `Blockquote` using exact `bold.svg`, `italic.svg`, `link.svg`, `header.svg`, `header-2.svg`, `blockquote.svg`.
- Inactive `#CCCCCC`, Hover/Active `#FFFFFF`.

---

## 3. Floating Panels, Dialogs & Overlays

Only overlays genuinely present in Quill v2.0.3:

1. **Text Pickers (`Font`, `Size`, `Header` — `S05`):** `#FFFFFF` box, `1px solid #CCCCCC`, `box-shadow: 0 2px 8px rgba(0,0,0,0.2)`, `4px 8px` padding, `5px` item vertical padding, live WYSIWYG font/size/heading previews, `#0066CC` selected/hover highlight.
2. **Icon Picker (`Align` — `S05`):** Vertical stack of 4 `24×24px` SVG alignment icons (`left`, `center`, `right`, `justify`).
3. **Color & Background Pickers (`S06`):** `152px` wide popover (`3px 5px` padding) with 35 square swatches (`7×5` grid, `16×16px` each, `2px` margin, `#000000` hover/selected border in Snow).
4. **Snow Tooltip (`S07`):** Single-row floating card (`#FFFFFF`, `1px solid #CCCCCC`, `box-shadow: 0 0 5px #ddd`, `padding: 5px 12px`, `10px` vertical offset):
   - **Link Preview:** `"Visit URL:"` (`#444444`) + truncated `#0066CC` URL (`max-width: 200px`) + `16px` gap + `"Edit"` (`#0066CC`) + `1px solid #CCCCCC` divider + `"Remove"` (`#0066CC`).
   - **Editing Modes (`link` / `video` / `formula`):** Label (`"Enter link:"` / `"Enter video:"` / `"Enter formula:"`) + bordered input (`170×26px`, `1px solid #CCCCCC`, placeholders `https://quilljs.com` / `Embed URL` / `e=mc^2`) + `"Save"` (`#0066CC`).
5. **Bubble Inline Link Editor (`S14`, `C02`):** Replaces icons inside the same `#444444` rounded pill with a borderless white-text input and `#CCCCCC` `×` close button.
6. **Code Block Language `<select>` Overlay (`S03`, `S11`):** Positioned top-right (`top: 5px; right: 5px`) inside each `.ql-code-block-container` displaying 14 supported languages (`Plain`, `Bash`, `C++`, `C#`, `CSS`, `Diff`, `HTML/XML`, `Java`, `JavaScript`, `Markdown`, `PHP`, `Python`, `Ruby`, `SQL`).

---

## 4. Document Content & Component Visuals

| Element | Visual Specification | Ref IDs |
| :--- | :--- | :--- |
| **Body Paragraph** | `13px` sans-serif, `1.42` line-height (`18.46px`), `#000000`, `0px` vertical margin (blank lines separate paragraphs) | `S03`, `S08` |
| **Headings H1–H6** | Bold (`700`), `0px` margin: H1 `2em` (`26px`), H2 `1.5em` (`19.5px`), H3 `1.17em` (`15.2px`), H4 `1em` (`13px`), H5 `0.83em` (`10.8px`), H6 `0.67em` (`8.7px`) | `S03`, `S09` |
| **Inline Code** | Monospace `85%` (`11.05px`), `#F0F0F0` background, `2px 4px` padding, `3px` radius | `S03`, `S08` |
| **Hyperlink** | `#0066CC` underlined text in Snow (`S03`, `S08`) | `S01`, `S03`, `S08` |
| **Subscript / Superscript** | Smaller baseline-shifted inline text (`~0.75em`, shifted down/up) | `S08` |
| **Text / Background Color** | Inline foreground tint and tight background highlight across the 35-color palette | `S06`, `S08` |
| **Font Families & Sizes** | Sans Serif, Serif, Monospace; Small (`0.75em`), Normal (`1em`), Large (`1.5em`), Huge (`2.5em`) | `S05`, `S08` |
| **Blockquote** | `4px solid #CCCCCC` left bar, `16px` left padding, `5px` top/bottom margin, upright `13px` `#000000` text | `S03`, `S09` |
| **Code Block + Syntax** | `#23241F` rounded container (`3px` radius), `#F8F8F2` monospace, `5px 10px` padding, Atom One Dark token colors, top-right 14-language selector | `S03`, `S11` |
| **Ordered List** | Right-aligned marker in `1.2em` gutter (`0.3em` gap), `1.5em` base + `3em`/level; 3-level cycle `1.` → `a.` → `i.` → `1.` | `S10` |
| **Bullet List** | `•` (`\u2022`) marker, `1.5em` base + `3em`/level (indent `0..8`) | `S10` |
| **Checklist** | Interactive `☐`/`☑` glyph in `#777777`; click toggles state; checked text has **no strikethrough** | `S03`, `S10`, `C01` |
| **Alignment & RTL** | `left` / `center` / `right` / `justify` across all blocks & embeds; RTL flips reading direction and couples with right alignment | `S09` |
| **Image / Video / Formula Embeds** | Responsive image (`max-width: 100%`), block video embed (`align` support), inline KaTeX formula | `S03`, `S12` |
| **Table (v2 Module)** | `width: 100%`, `table-layout: fixed`, `border-collapse: collapse`, `1px solid #000000`, `2px 5px` cell padding | `S13` |
