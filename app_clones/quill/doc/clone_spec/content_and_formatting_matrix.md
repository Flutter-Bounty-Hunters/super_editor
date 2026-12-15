# Quill v2.0.3 — Content & Formatting Matrix

> Exhaustive verification matrix across all 4 mandatory buckets for `super_editor`.

---

## 1. Inline Formatting & Spans

| Feature | Trigger / Shortcut | Toolbar Control | Rendering & Edit UX | Ref IDs |
| :--- | :--- | :--- | :--- | :--- |
| **Bold** | `Cmd/Ctrl+B` | Snow `bold.svg`, Bubble `bold.svg` | Bold (`w700`); active icon `#0066CC` (Snow) / `#FFFFFF` (Bubble) | `S03`, `S08`, `S14`, `C01` |
| **Italic** | `Cmd/Ctrl+I` | Snow `italic.svg`, Bubble `italic.svg` | Italic style | `S03`, `S08`, `S14`, `C01` |
| **Underline** | `Cmd/Ctrl+U` | Snow `underline.svg` | Text underline | `S03`, `S08` |
| **Strikethrough** | Toolbar / API | Snow `strike.svg` | Line-through decoration | `S03`, `S08` |
| **Inline Code** | API / Delta (`code: true`) | — (API/Delta) | Monospace `85%`, `#F0F0F0` background, `2px 4px` padding, `3px` radius | `S03`, `S08` |
| **Font Family** | Picker | Snow `Font` picker (`108×24px`) | Exclusive: `Sans Serif`, `Serif`, `Monospace` with live picker previews | `S03`, `S05`, `S08` |
| **Font Size** | Picker | Snow `Size` picker (`98×24px`) | Exclusive: `Small` (`0.75em`), `Normal` (`1em`), `Large` (`1.5em`), `Huge` (`2.5em`) with live picker previews | `S03`, `S05`, `S08` |
| **Subscript / Superscript** | Toolbar | Snow `subscript.svg`, `superscript.svg` | Mutually exclusive baseline-shifted inline text (`~0.75em`) | `S03`, `S08` |
| **Text Color** | 35-swatch picker | Snow `color.svg` (`7×5` grid) | Exclusive inline foreground color; updates `.ql-color-label` bar | `S03`, `S06`, `S08` |
| **Background Highlight** | 35-swatch picker | Snow `background.svg` (`7×5` grid) | Exclusive inline highlight fill; updates `.ql-color-label` hatched fill | `S03`, `S06`, `S08` |
| **Hyperlink** | `Cmd/Ctrl+K` / Toolbar | Snow `link.svg`, Bubble `link.svg` | `#0066CC` underline; Snow `Visit URL \| Edit \| Remove` preview + `Enter link:` tooltip (`mailto:` auto-detect); Bubble inline pill URL input | `S01`, `S03`, `S07`, `S14`, `C02` |
| **Clean Formatting** | Toolbar | Snow `clean.svg` | Collapsed caret clears active inline typing styles; selection clears inline + block formats | `S03`, `S15` |

---

## 2. Block Formatting & Structure

| Feature | Trigger / Shortcut | Toolbar Control | Rendering & Edit UX | Ref IDs |
| :--- | :--- | :--- | :--- | :--- |
| **Headings (H1–H6)** | Toolbar / Picker / API | Snow `header.svg` (`H1`), `header-2.svg` (`H2`), Compact `Header` picker; Bubble `H1`, `H2` | Bold `2em` → `0.67em`; `Enter` at end exits to Normal paragraph | `S01`, `S03`, `S09`, `S15` |
| **Blockquote** | Toolbar | Snow `blockquote.svg`, Bubble `blockquote.svg` | `4px solid #CCCCCC` left bar, `16px` left padding, single-line semantics; `Enter` on empty exits | `S03`, `S09`, `S14` |
| **Code Block + Syntax** | Toolbar | Snow `code.svg` + in-block 14-language `<select>` | Adjacent code lines merge into `#23241F` rounded container with Atom One Dark tokens; toggling off splits selected lines only; `Tab`/`Shift+Tab` 2-space indent; double empty `Enter` exits | `S03`, `S11` |
| **Ordered List** | Toolbar / `1. ` + `Space` | Snow `list-ordered.svg` | Right-aligned counter in `1.2em` gutter; 3-level cycle `1.` → `a.` → `i.` → `1.` | `S03`, `S10` |
| **Bullet List** | Toolbar / `- ` or `* ` + `Space` | Snow `list-bullet.svg` | `•` marker in `1.2em` gutter; levels `0..8` | `S03`, `S10` |
| **Interactive Checklist** | Toolbar / `[] `, `[ ] `, `[x] ` + `Space` | Snow `list-check.svg` | Interactive `☐`/`☑` in `#777777`; click toggles without strikethrough; `Enter` on checked creates unchecked item | `S03`, `S10`, `C01` |
| **Indentation (0–8)** | `Tab` / `Shift+Tab` / Toolbar | Snow `outdent.svg`, `indent.svg` | `+3em` per level, clamped `0..8`; sign inverts when RTL active | `S03`, `S10`, `C01` |
| **Direction (LTR/RTL)** | Toolbar | Snow `direction-ltr.svg` ↔ `direction-rtl.svg` | Flips reading direction, shifts markers to right gutter, couples automatically with `align: right` | `S03`, `S09` |
| **Alignment** | Picker | Snow `align-*.svg` icon picker | `left`, `center`, `right`, `justify` across text blocks and media embeds | `S03`, `S05`, `S09`, `S12` |

---

## 3. Tables

| Feature | Trigger / Shortcut | Toolbar Control | Rendering & Edit UX | Ref IDs |
| :--- | :--- | :--- | :--- | :--- |
| **Quill v2 Table Module** | Headless API (`insertTable`, `insertRowAbove/Below`, `insertColumnLeft/Right`, `deleteRow/Column/Table`) | None on primary Snow toolbar (API-only in Quill v2) | `width: 100%`, `table-layout: fixed`, `1px solid #000000` cell borders, `2px 5px` cell padding; inline formatting inside cells; `Tab`/`Shift+Tab`/`ArrowUp`/`ArrowDown` cell navigation | `S13` |

---

## 4. Rich Embeds, Images, Link Previews & File Attachments

| Feature | Trigger / Shortcut | Toolbar Control | Rendering & Edit UX | Ref IDs |
| :--- | :--- | :--- | :--- | :--- |
| **Image Embed** | Toolbar / API | Snow `image.svg` | Responsive image embed (`max-width: 100%`) supporting block alignment (`left`/`center`/`right`) | `S03`, `S12` |
| **Video Embed** | Toolbar → `Enter video:` tooltip | Snow `video.svg` | Normalizes YouTube/Vimeo URLs; renders block video embed supporting alignment | `S03`, `S07`, `S12` |
| **Formula Embed (KaTeX)** | Toolbar → `Enter formula:` tooltip | Snow `formula.svg` | Inserts inline rendered mathematical equation (`e = mc^2`, fractions, radicals, sub/superscripts) with trailing space | `S03`, `S07`, `S12` |
| **Link Preview** | Collapsed caret inside link (Snow) | Snow tooltip (`S07`) | Floating `Visit URL: <href> \| Edit \| Remove` card; no rich unfurled OpenGraph card in Quill core | `S07` |
| **File / PDF Attachments** | Not supported by target app | — | Not supported by Quill v2 core | — |
