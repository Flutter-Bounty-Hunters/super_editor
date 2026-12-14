# Google Docs Content & Formatting Matrix

> Exhaustive `super_editor` verification matrix across all four mandatory content buckets, grounded in official Google Docs documentation and curated media (`S01`–`S16`, `C01`–`C04`).

---

## 1. Inline Formatting & Spans

| Element | Syntax / Trigger | Keyboard Shortcut (macOS / Win) | Toolbar / Menu Control | Rendering & Edit UX | Ref IDs |
| --- | --- | --- | --- | --- | --- |
| **Bold** | `**text**` or `__text__` (Markdown auto-detect) | `⌘B` / `Ctrl+B` | Toolbar `B` toggle | Weight 700; toolbar highlights `#D3E3FD` when active | `S02`, `S06` |
| **Italic** | `*text*` or `_text_` (Markdown auto-detect) | `⌘I` / `Ctrl+I` | Toolbar `I` toggle | Italic slant; toolbar highlights `#D3E3FD` when active | `S02`, `S06` |
| **Underline** | Menu / shortcut | `⌘U` / `Ctrl+U` | Toolbar `U` toggle | Single underline matching text color | `S02` |
| **Strikethrough** | `~~text~~` (Markdown auto-detect) | `⌘+Shift+X` / `Alt+Shift+5` | `Format > Text > Strikethrough` | Horizontal strike line through x-height | `S15`, `C03` |
| **Superscript** | Menu / shortcut | `⌘.` / `Ctrl+.` | `Format > Text > Superscript` | Scaled ~65% size, raised baseline (also used for footnote markers `¹`) | `S06` |
| **Subscript** | Menu / shortcut | `⌘,` / `Ctrl+,` | `Format > Text > Subscript` | Scaled ~65% size, lowered baseline | Help `1663349` |
| **Font Family** | Toolbar / menu | — | Toolbar Font dropdown (`Arial ▾`) | Per-run font override; dropdown previews each font face | `S02`, `S03` |
| **Font Size** | Toolbar stepper / shortcut | `⌘+Shift+.` / `,` | Toolbar `− [11] +` input | Supports 1–400pt (fractional/integer); custom typed values | `S01`, `S02`, `S05` |
| **Text Color** | Toolbar / menu | — | Toolbar `A` with color bar | 8×10 palette (80 hexes) + custom hex; updates bar under `A` | `S02`, `S05` |
| **Highlight Color** | Toolbar / menu | — | Toolbar Highlighter icon | 8×10 palette + `None`; background span behind text | `S02` |
| **Hyperlink** | `[text](url)`, auto-link URL, or popover | `⌘K` / `Ctrl+K` | Toolbar `🔗` / `Insert > Link` | `#1155CC` underlined; click opens Link Preview & Edit card (not immediate nav) | `S06`, `S09`, `S12` |
| **Inline Code** | `` `code` `` (native `.MD` mode / Markdown paste) | — | Automatic in `.MD` mode | Monospace green (`#19903F`) span in `.MD` mode | `S06` |
| **Comment Anchor Highlight** | Selection + Comment action | `⌘+Option+M` / `Ctrl+Alt+M` | Toolbar `💬+` / right-edge floating pill | `#FFF0D1` inactive translucent highlight; `#FFCA34` when card selected | `S01`, `S02`, `S05`, `C04` |
| **Suggested Insertion / Deletion** | Typing/deleting in `Suggesting` mode | `⌘+Option+Shift+X` | Mode pill `Suggesting ▾` | `#006F21` green inserted text; `#006F21` green strikethrough for deleted text | `S05` |
| **Footnote Reference** | Menu / shortcut | `⌘+Option+F` / `Ctrl+Alt+F` | `Insert > Page elements > Footnotes` | Auto-numbered superscript index (`1`, `2`) linked to bottom-of-page footnote area | `S06`, `S07` |
| **Inline Cross-Reference** | Menu (`Nov 2026`) | — | `Insert > Page elements > Cross reference` | Dynamic clickable inline link targeting an inline caption or bookmark | `S07` |
| **Smart Chips (Inline Pills)** | `@` menu or `Insert > Smart chips` | `@` + query | `Insert > Smart chips ▸` | Atomic inline `#E8EAED` rounded pills (People, Date, File, Voting, Placeholder) and color-coded Dropdown pills | `S03`, `S08`, `S09`, `S12`, `S15`, `C02` |
| **Clear Formatting** | Toolbar / shortcut | `⌘\` / `Ctrl+\` | Toolbar `T\` / `Format > Clear formatting` | Strips all inline runs (bold/italic/color/font/highlight) back to active paragraph style | `S02` |

---

## 2. Block Formatting & Structure

| Element | Syntax / Trigger | Keyboard Shortcut | Toolbar / Menu Control | Rendering & Edit UX | Ref IDs |
| --- | --- | --- | --- | --- | --- |
| **Normal Text** | Default paragraph | `⌘+Option+0` | Styles `Normal text ▾` | Arial `11pt`, `#000000`, `1.15` line spacing, left aligned | `S01`, `S02` |
| **Title & Subtitle** | Styles dropdown | — | Styles `Title` / `Subtitle` | Title `26pt` `#000000` (0/3pt); Subtitle `15pt` `#666666` (0/16pt) | `S01`, `S02`, `S05` |
| **Headings H1–H6** | `# ` … `###### ` (Markdown) | `⌘+Option+1`…`6` | Styles `Heading 1`…`6` | H1 `20pt`, H2 `16pt`, H3 `14pt #434343`, H4 `12pt #666666`, H5 `11pt #666666`, H6 `11pt italic #666666`. Populate Document Outline. Collapsible in Pageless mode via hover chevron | `S01`, `S02`, `S05`, `S15`, `C03` |
| **Text Alignment** | Toolbar / shortcut | `⌘+Shift+L/E/R/J` | Align dropdown | Left, Center, Right, Justify | `S02` |
| **Line & Paragraph Spacing** | Toolbar / Format menu | — | Toolbar `↕≡` | Single (`1.0`), `1.15`, `1.5`, Double (`2.0`), Custom; Add/remove space before/after; Keep with next; Keep lines together | `S02` |
| **Indents & Ruler Margins** | Toolbar / shortcuts / ruler drag | `⌘+]` / `⌘+[` | Toolbar indent buttons + horizontal ruler | First-line indent, hanging indent, left/right indents in `0.5"` increments or continuous ruler drag | `S02`, `S10` |
| **Bulleted List** | `- ` or `* ` at line start | `⌘+Shift+8` | Toolbar Bulleted list split button | Multi-level nesting via `Tab`/`Shift+Tab`; 6 preset marker styles (`● ○ ■`, arrows, stars, diamonds) | `S02`, `S05` |
| **Numbered List** | `1. ` at line start | `⌘+Shift+7` | Toolbar Numbered list split button | Multi-level nesting (`1. → a. → i.`); 6 preset formats; right-click `Restart numbering` / `Continue previous` | `S01`, `S06` |
| **Interactive Checklist** | `[] ` at line start | `⌘+Shift+9` | Toolbar Checklist split button | Nested checkboxes (`14×14px`); click toggles check + strikethrough (or no-strike preset) | `S15`, `C03` |
| **Blockquote (Markdown)** | `> ` in `.MD` mode / Markdown paste | — | Native in `.MD` mode / styled indent | Indented block with subtle left accent bar in Markdown mode | Help `12014036`, `18289341` |
| **Code Block** | `@code` or ```` ``` ```` + Enter | — | `Insert > Building blocks > Code blocks` | `#EEF1F2` rounded box (`8px`), top-left language dropdown (20+ languages), top-right copy button, syntax highlighting | `S11` |
| **Horizontal Line** | `---` + Enter or menu | — | `Insert > Horizontal line` | Full-width `1px #CCCCCC` divider rule | `S07`, `S08` |
| **Page Break / Section Break / Column Break** | Menu / shortcut | `⌘+Enter` (Page break) | `Insert > Break ▸` | Forces next page/section/column in Paged mode; renders labeled dashed blue line when non-printing chars are shown | `S07`, `S16` |
| **Multi-Column Layout** | Format menu | — | `Format > Columns` | 1, 2, or 3 columns per section with optional vertical divider line | `S16` |
| **Header & Footer** | Double-click page top/bottom or menu | — | `Insert > Page elements > Header / Footer` | Page-margin repeating regions; supports `Different first page`, `Different odd & even`, and `Page numbers` | `S07` |
| **Table of Contents** | Menu | — | `Insert > Page elements > Table of contents` | Auto-generated clickable heading index (Plain text, Dotted, or Links styles) with refresh icon | `S07` |
| **Document Tabs & Subtabs** | Left panel `+` or menu | — | `Insert > Tab` / Left Sidebar `+` | Up to 3 nested levels, custom emojis, independent outline per tab | `S03`, `S07`, `C01` |

---

## 3. Tables

| Capability | Behavior & Specification | Ref IDs |
| --- | --- | --- |
| **Creation** | `Insert > Table > interactive grid (up to 20×20)`, `@table`, or Building Block table templates (`Product roadmap`, `Review tracker`, `Project assets`, `Content launch tracker`, `Decision log`, `Applicants`) | `S07`, `S09`, `S10` |
| **Building Block Styled Tables** | Optional merged top **Title Row** (`#F1F3F4` fill, `14pt` bold title) + typed **Header Row** (`#F1F3F4` fill, leading icons `👤 TT 📄 📅 ⌄`) + pre-populated People, File, Date, and Dropdown status chips | `S09` |
| **Navigation & Editing** | `Tab` advances to next cell (creates a new row from last cell); `Shift+Tab` moves backward; arrow keys traverse cell lines and cross cell boundaries | `S06`, `S10` |
| **Row & Column Manipulation** | Hovering left row edge or top column edge shows drag-to-reorder handle + `+` insert button; right-click context menu offers Insert row above/below, Insert column left/right, Delete row/column/table, Distribute rows/columns evenly, Merge/Unmerge cells, Sort table ascending/descending | `S10`, Help `1696711` |
| **Column / Row Resizing** | Drag any vertical column gridline or horizontal row gridline directly in the canvas, or set exact inches in `Table properties` sidebar | `S10` |
| **Header Row Pinning & Splitting** | `Table properties > Row > Pin header row` repeats header across page breaks; `Allow row to overflow across pages` toggle | `S10`, Help `1696711` |
| **Cell Styling & Borders** | `Table properties > Cell / Color`: per-cell background fill (8×10 palette), border color, border width (`0pt`–`6pt`), vertical alignment (Top / Middle / Bottom), and cell padding (`0.069"` default). Supports `Quick layouts` presets (e.g., dark header row `S10`) | `S10` |
| **Rich Content Inside Cells** | Cells support full multi-paragraph rich text, bold/italic/colors, inline code (`S06`), lists, hyperlinks (`S09`), images, and all Smart Chips (People, File, Date, Dropdown — `S09`, `S12`) | `S06`, `S09`, `S12` |

---

## 4. Rich Embeds, Images, Link Previews & File Attachments

| Element | Insertion Paths | Controls, Resize & Interaction UX | Ref IDs |
| --- | --- | --- | --- |
| **Inline & Wrapped Images** | Toolbar `🖼`, `Insert > Image ▸` (Upload from computer, Search the web, Drive, Photos, By URL, Camera), drag-and-drop, clipboard paste | Clicking selects image with `2px #1A73E8` frame, 8 resize handles (corner maintains aspect ratio), top rotation handle, and floating bottom toolbar: **5 wrap modes** (`Inline with text`, `Wrap text`, `Break text`, `Behind text`, `In front of text`), margin dropdown (`1/8"`), position mode (`Move with text` / `Fix position`), plus `Image options` right sidebar (`Size & rotation`, `Text wrapping`, `Position`, `Recolor`, `Adjustments`, `Alt text`) and `Crop` mode | `S07`, `S13`, Help `97447` |
| **Pageless Cover Image** | Blank Pageless quick-insert chip `Cover image` (`C01`), `Insert > Cover image`, or hovering top of Pageless doc | Full-bleed rounded banner (`16px` radius, `240px` height) pinned above document title. Clicking reveals bottom-left floating toolbar (`Change image` dropdown, `Reposition` vertical drag pan, `Alt text`, `Delete`) | `S03`, `S14`, `C01` |
| **Inline Captions** | `Insert > Page elements > Inline caption` (Nov 2026) | Attaches numbered figure/table caption (`Figure 1`, `Table 1`) directly tied to an image or table, targetable by Cross-references | `S07`, Help `18882431` |
| **Link Previews & Smart Chips** | Paste Drive / YouTube / Maps / Figma / Jira / Confluence URL → `Tab` to convert to chip, or `@` menu | Inline `#E8EAED` rounded pill showing app/file icon + truncated title (`S09`, `S12`). Clicking/hovering opens rich floating preview card with thumbnail/metadata, `Open`, `Copy link`, and `Switch back to link` | `S09`, `S12` |
| **Interactive Dropdown Chips** | `@dropdown` or `Insert > Dropdown` | Inline colored rounded pill with trailing `▾`. Presets include `Project status` (`Not started`, `Blocked`, `In progress`, `On hold`, `Completed`) and `Review status` (`Not started`, `In progress`, `Under review`, `Approved`), plus custom color/label editor | `S08`, `S09` |
| **Date, People, Voting & Placeholder Chips** | `@date`, `@person`, `@voting`, `@placeholder` or `Insert > Smart chips` | Date chip opens calendar popover; People chip shows hover contact card; Voting chip renders interactive emoji + incrementable vote counter; Placeholder chip converts into chosen concrete chip on click | `S03`, `S08`, `S09`, `S15`, `C02` |
| **Building Blocks** | `@` menu, Blank-doc quick-insert pills (`S04`), or `Insert > Building blocks` | Inserts structured multi-node templates: `Meeting notes` (date + attendees + notes + action checklist), `Email draft` (To/Cc/Bcc/Subject/Body structured table), `Product roadmap`, `Review tracker`, `Project assets`, `Code block` | `S04`, `S07`, `S09`, `S11` |
| **Watermarks** | `Insert > Page elements > Watermark` | Background image/text layer rendered behind paged sheet content (In Scope — see `scope.md`) | `S07` |
| **Drawings & Charts** | `Insert > Drawing / Chart` | Separate embedded Google Drawings vector editor and live Google Sheets chart app (Explicitly Out of Scope — see `scope.md`) | `S07` |
