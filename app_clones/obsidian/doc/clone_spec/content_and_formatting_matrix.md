# Obsidian 1.15.1 — Content & Formatting Matrix

Exhaustive `super_editor` verification matrix covering Obsidian Flavored Markdown (CommonMark + GFM + Obsidian extensions + LaTeX + v1.13–v1.15 additions) across all four required capability buckets.

---

## 1. Inline Formatting & Spans

| Style / Span | Markdown Syntax / Trigger | macOS Shortcut | Toolbar / Menu Control | Rendering & Live Preview Edit UX | Ref ID |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Bold** | `**text**` or `__text__` | `⌘B` | Context menu *Format → Bold*; Command Palette | Renders weight `700`; delimiters hidden in Live Preview until caret enters span. | `S01`, `S12` |
| **Italic** | `*text*` or `_text_` | `⌘I` | Context menu *Format → Italic*; Command Palette | Renders italic; can nest inside bold (`**bold _italic_**`) or combine (`***both***`). | `S12` |
| **Strikethrough** | `~~text~~` | *(Unbound by default)* | Context menu *Format → Strikethrough*; Command Palette | Line-through decoration; delimiters hidden until caret enters span. | `S12` |
| **Default Highlight** | `==text==` | *(Unbound by default)* | Context menu *Format → Highlight*; Command Palette | Soft warm yellow background (`#F3E9AD` light); typing `==` triggers v1.14 color suggestions. | `S12` |
| **6-Color Highlights (v1.14)** | `==🔴text==`, `==🟠text==`, `==🟡text==`, `==🟢text==`, `==🔵text==`, `==🟣text==` | Type `==` picker | Context menu *Format → Highlight* color swatches; inline caret swatch | Hides leading color circle emoji and renders semantic tinted highlight. Placing caret inside shows an inline swatch button to recolor. | `S12` |
| **Inline Code** | `` `code` `` (double backticks `` `` ` `` `` to escape) | *(Unbound by default)* | Context menu *Format → Code*; Command Palette | `0.875em` monospace chip on `#FAFAFA` (light) / `#232323` (dark) with `4px` radius. | `S09`, `S14` |
| **Internal Link (Wikilink)** | `[[Note]]`, `[[Folder/Note]]`, `[[Note\|Alias]]`, `[[Note#Heading]]`, `[[Note#^block]]` | Type `[[` (wraps selection) | Command Palette *Add internal link*; Caret autocomplete popover | Purple underlined link (`#7C67CC` light / `#AF94FF` dark); unresolved targets appear muted (~55% opacity). `⌘+Click` follows in Editing View; `⌘+Hover` opens Page Preview. | `S01`, `S02`, `S04`, `S09` |
| **External Link** | `[Label](https://...)` or bare `<https://...>` | *(Paste URL over selection wraps)* | Context menu *Add external link* | Purple underlined link with trailing external arrow-up-right (`↗`) icon. | `S14`, `S17` |
| **Inline Tag** | `#tag` or nested `#parent/child` | Type `#` (tag autocomplete) | Inline text (also synced with `tags` property) | Rounded full-pill chip (`border-radius: 2em`), 10% purple fill (`#F2EFFF` / `#2E293F`), purple text. Clicking searches vault for tag. | `S01`, `S07`, `S08` |
| **Inline Math (LaTeX)** | `$e^{2i\pi} = 1$` | *(Manual syntax)* | None (Markdown trigger) | Renders baseline-aligned MathJax SVG inline; expands to `$...$` raw LaTeX when caret enters. | `S17` |
| **Inline Footnote / Reference** | `[^1]` (reference) or `^[inline footnote]` | *(Manual syntax)* | Command Palette *Insert footnote* | `[^1]` renders clickable superscript `[1]` linking to bottom definition list. Inline `^[...]` renders in Reading View only. | `S14` |
| **Obsidian Comments** | `%%hidden comment%%` (or HTML `<!-- ... -->`) | *(Unbound by default)* | Context menu *Format → Comment*; Command Palette | Visible in muted text in Editing View (Live Preview & Source); completely stripped in Reading View. | `S14` |
| **Escaped Syntax** | `\*literal\*` (backslash before token) | `\` | None | Forces literal character rendering; hides backslash in Reading View / Live Preview outside active line. | `S12` |

---

## 2. Block Formatting & Structure

| Block Type | Markdown Syntax / Trigger | macOS Shortcut / Command | Visual Rendering & Interactive Behavior | Ref ID |
| :--- | :--- | :--- | :--- | :--- |
| **Inline Title** | File name (not stored in body unless H1 added) | `F2` (Rename) or click title | Top editable `1.618em` bold `700` title; editing syncs filename and updates vault wikilinks. | `S01`, `S04`, `S05` |
| **Properties (YAML Frontmatter)** | `---\nkey: value\n---` at top of note | `⌘;` / *Add file property* | Collapsible structured key-value table supporting Text, List, Number, Checkbox, Date, Date & time, and Tags pills. | `S04` |
| **Headings (H1–H6)** | `# ` through `###### ` at line start | Context menu *Paragraph → Heading 1–6*; Command Palette | 6-tier bold scale (`1.618em`→`1.0em`), `40px` top margin. Left-gutter hover chevron folds all nested content beneath the heading. | `S01`, `S04`, `S12`, `S17` |
| **Unordered List** | `- `, `* `, or `+ ` at line start | Context menu *Paragraph → Bullet list* | Muted bullet markers, `~24px` nesting indents with `1px` vertical indentation guides, left-gutter fold chevron on parents, v1.15 Smart Lists subtree moves. | `S01`, `S04`, `S13` |
| **Ordered List** | `1. ` or `1) ` at line start | Context menu *Paragraph → Numbered list* | Auto-incrementing numbers; mixes freely with nested bullet and task lists; supports folding and v1.15 Smart Lists. | `S13` |
| **Task List (Checklist)** | `- [ ] ` (incomplete) / `- [x]` (complete) | `⌘L` (*Toggle checkbox status*) | `16×16px` rounded square (`4px` radius). Checked fills solid purple (`#9075F5` / `#815EEE`) with white check and strikes through muted label text. Clickable in both Live Preview and Reading View. | `S02`, `S03`, `S13` |
| **Blockquote** | `> ` at line start (nestable with `>> `) | Context menu *Paragraph → Quote* | Transparent fill with `2px` solid purple left border (`#8B5CED` / `#7753CF`) and left inset. | `S01`, `S07`, `S09`, `S13` |
| **Callouts (13 Built-in Types + Aliases)** | `> [!note] Title`, `> [!tip]+`, `> [!faq]-` (`note`, `abstract`/`summary`/`tldr`, `info`, `todo`, `tip`/`hint`/`important`, `success`/`check`/`done`, `question`/`help`/`faq`, `warning`/`caution`/`attention`, `failure`/`fail`/`missing`, `danger`/`error`, `bug`, `example`, `quote`/`cite`) | Command Palette *Insert callout*; right-click callout header in Live Preview | Rounded `4px` semantic OKLCH tinted card (`padding: 12 12 12 24`), Lucide icon + colored bold title, optional `+`/`-` fold chevron, supports nested callouts and inner Markdown blocks. | `S05`, `S11`, `S13`, `S14`, `S17` |
| **Fenced & Indented Code Blocks** | ```` ```lang ````, `~~~lang`, or 4-space/`Tab` indent; 4+ backticks to nest | Context menu *Insert → Code block* | Full-width `#FAFAFA` (light) / `#232323` (dark) `4px`-rounded block, `0.875em` monospace, language label (`md`, `js`) & hover Copy button. PrismJS highlights Reading View; CodeMirror highlights Editing View. | `S13`, `S14`, `S15` |
| **Horizontal Rule (Divider)** | `---`, `***`, or `___` on blank line | Context menu *Insert → Horizontal rule* | Full-column-width `1px`–`2px` neutral divider (`#E4E4E4` light / `#363636` dark). | `S04`, `S11` |
| **Display Math Block** | `$$\n...\n$$` | Context menu *Insert → Math block* | Centered MathJax SVG block equation; clicking/entering reveals raw LaTeX in Live Preview. | `S17` |
| **Diagram Block (Mermaid / Pele v1.15)** | ```` ```mermaid\n...\n``` ```` | Manual fenced block | Rendered inline SVG diagram inheriting Obsidian theme colors & fonts (v1.15 Pele engine); nodes can link internally via `class Node internal-link`. | `S17` |
| **Block ID Anchor** | Trailing `^block-id` after paragraph, list, or table | Auto-generated via `[[^` picker | Invisible in Reading View; subtle muted tag in Live Preview enabling precise `[[Note#^block-id]]` links and transclusions. | `S09`, `S16` |
| **Raw HTML Block** | `<div>...</div>`, `<iframe>...</iframe>` | Manual HTML | Rendered directly in preview; Markdown syntax inside HTML tags is intentionally not parsed (OFM performance rule). | *(OFM spec)* |

---

## 3. Tables

Obsidian ships a full **Visual Table Editor** in Live Preview (introduced in v1.5, refined through v1.15) backed by standard GitHub Flavored Markdown pipe tables (`S10`, `S12`, `C01`).

| Capability | Trigger / Control | Exact Behavior & Visual Spec | Ref ID |
| :--- | :--- | :--- | :--- |
| **Table Creation** | Command Palette **Insert Table**, right-click *Insert → Table*, or typing `\| H1 \| H2 \|\n\| -- \| -- \|` | Inserts a 2×2 editable grid (`1px` `#E4E4E4` / `#333333` full borders, bold header cells on transparent background). | `S10`, `S12` |
| **Cell Navigation & Auto-Append Row** | `Tab` (next cell), `⇧Tab` (prev cell), arrow keys, `⇧Enter` (line break `<br>` inside cell) | Pressing `Tab` in the bottom-right cell immediately appends a new blank row and focuses its first cell (`C01`). | `C01` |
| **Drag-to-Reorder Rows & Columns** | Hover left of any row or above any column header → grab six-dot pill handle (`⋮⋮`) | Handle turns solid purple (`#8B5CED`), dragged row/column highlights with purple outline + `#EFE8FC` fill, and a `2px` purple insertion guide snaps between target rows/columns. | `S10`, `C01` |
| **Multi-Cell Rectangular Selection** | Click-drag across adjacent cells or click row/column handle | Outlines selected cell range in purple (`#8B5CED`) with `#EFE8FC` tint for bulk Copy, Cut, Paste, or Clear. | `C01` |
| **Right-Click Table Context Menu** | Right-click any cell in Live Preview | Displays `Cut`, `Copy`, `Paste`, `Paste as plain text`, `Select all`, `Row >` (*Add row before/after, Move row up/down, Duplicate row, Delete row*), `Column >` (*Add column before/after, Move column right/left, Align left/center/right, Duplicate column, Delete column*), `Sort by column (A to Z)`, `Sort by column (Z to A)`. | `S10`, `C01` |
| **Column Alignment** | Context menu *Column → Align left / center / right* or GFM header colons (`:--`, `:--:`, `--:`) | Updates underlying separator row colons and aligns header + body cell text live. | `S10` |
| **Rich Content Inside Cells** | Inline formatting (`**bold**`, `*italic*`, `` `code` ``, `==highlight==`), wikilinks (`[[Note\|Alias]]`), resized images (`![[img.jpg\|100]]`) | Supports full inline OFM; pipes inside cell wikilinks/image sizes require backslash escaping (`\|`) in raw Markdown (handled automatically by the visual editor). | `S12` |

---

## 4. Rich Embeds, Images, Link Previews & File Attachments

| Embed / Attachment Type | Syntax / Insertion Path | Interactive Controls, Sizing & Rendering | Ref ID |
| :--- | :--- | :--- | :--- |
| **Local Vault Image** | `![[image.png]]`, `![[image.png\|300]]`, `![[image.png\|300x200]]`; drag-and-drop or `⌘V` paste | Renders inline. Clicking in Live Preview frames image in `2px` purple border (`#8660D1`) with bottom-right drag-to-resize handle and top-right `</>` raw-Markdown button (`S15`). v1.13 keyboard shortcuts: `+`/`-` resize, `0` reset, `Enter` edit Markdown, `Tab` edit size, click/zoom opens full-screen Lightbox with pan & multi-image navigation. | `S15`, `S16` |
| **External Web Image** | `![Alt\|200](https://example.com/img.png)` | Identical inline rendering, resize syntax (`\|width`), and Live Preview interactive resize controls. | `S15` |
| **Transcluded Note / Heading / Block** | `![[Note]]`, `![[Note#Heading]]`, `![[Note#^block-id]]` | Renders live synchronized content inline inside an embed container (`2px` left accent border + top-right jump-to-source link button). Updates automatically whenever the source note changes. | `S16` |
| **Embedded Audio File** | `![[clip.mp3]]`, `.ogg`, `.wav`, `.m4a`, `.flac`, `.webm` | Renders native rounded inline HTML5 audio player (Play/Pause, `0:00 / 0:26` scrubber, volume, overflow menu). | `S16` |
| **Embedded Video File** | `![[clip.mp4]]`, `.webm`, `.ogv`, `.mov`, `.mkv` | Renders native inline HTML5 video player with transport controls. | *(Obsidian Help)* |
| **Embedded PDF** | `![[Doc.pdf]]`, `![[Doc.pdf#page=3]]`, `![[Doc.pdf#page=3&height=400]]` | Renders an interactive inline PDF viewer at requested page and pixel height (full PDF viewer supports text selection, copy link to selection/annotation, outline, and search). | `S16` |
| **Embedded Search Query Block** | ```` ```query\n"embed OR search"\n``` ```` | Renders a live bordered card with search query header + `</>` edit button, collapsible matched notes with count badges, context snippets, and yellow match highlights. | `S16` |
| **Embedded Web Page (`<iframe>`)** | `<iframe src="https://..."></iframe>` | Renders interactive embedded web page inline (commonly used for YouTube/tweets/interactive tools). | *(Obsidian Help)* |
| **Embedded Canvas** | `![[Board.canvas]]` | Renders read-only vector preview of Canvas shapes/connections (card text omitted in embed; click opens Canvas). | *(Obsidian Help)* |
| **Internal Link Page Preview (Hover Card)** | Hover over internal link in Reading View / Sidebars, or `⌘+Hover` in Editing View | Pops up a `~400×400px` elevated, scrollable mini-note preview card rendering full Markdown/Properties/Embeds of the target note, heading, or block. | *(Obsidian Help)* |
| **Non-Previewable File Link / Attachment** | `[[archive.zip]]` or drag-and-drop file | Saved into vault attachments folder; renders as clickable purple internal link chip opening in macOS default app. | *(Obsidian Help)* |
