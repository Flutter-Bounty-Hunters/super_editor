# Bear 3.0.7 — Exhaustive Content & Formatting Matrix

> **Purpose:** Every formatting option, block type, embedded content type, insertion workflow, and management popover in Bear's editor—so `super_editor` is tested against the complete content surface rather than a subset.

---

## 1. Inline Formatting & Spans

| Feature | Markdown Syntax | Mac Shortcut | Toolbar / UI Trigger | Visual Rendering & Edit UX | Ref |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Bold** | `**text**` | `⌘B` | Style Bar `B` | `w700` `#444444`. Reveals muted `**` when caret enters/adjoins span; hides on exit. | `S01`, `C01` |
| **Italic** | `_text_` | `⌘I` | Style Bar *`I`* | Italic style; reveals muted `_` on caret entry. | `C01`, `S19` |
| **Underline** | `~text~` | `⌘U` | Style Bar `⋮` → Underline | Dark text with **Bear-red (`#DA5052`) underline**. Reveals muted `~` on caret entry. | `S01`, `S18`, `C01` |
| **Strikethrough** | `~~text~~` | `⇧⌘U` | Style Bar `⋮` → Strikethrough | Muted gray text (`#9E9E9E`) with horizontal strike line. | `S19` |
| **Highlighter / Marker** | `==text==` | `⇧⌘M` | Style Bar Highlighter icon | Rounded tinted highlight pill (`#FAF1A0` in Red Graphite v3; green tint in earlier themes). | `S01`, `S18`, `S19`, `C01` |
| **Inline Code** | `` `code` `` | `⌥⌘C` | Style Bar `⋮` → Inline Code | `RobotoMono-Regular` inside subtle `#F3F5F7` rounded pill. | `S02` |
| **Nested / Combined Styles** | e.g. `**_~==text==~_**` | Sequential shortcuts | Sequential toolbar toggles | All styles stack cleanly—even inside **Headings**, **Callouts**, and **Table cells** (`S19`: bold + italic + highlight + red underline inside H2). Re-toggling one style strips only that style. | `S19`, `S18` |
| **Web Link (Inline)** | `[Title](url)` | `⌘K` | Style Bar Chain icon | Bear Red (`#DA5052`) text + tiny slanted red pencil `✎` trailing glyph. Clicking `✎` or pressing `⌘K` reveals `[Title](✎)` and anchors the **Edit Link** popover (`Title`, `URL`, `Show Preview` checkbox, `Cancel`, `Done`). Smart clipboard detection auto-fills URL; pasting a URL onto selected text turns selection into titled link; clearing `Title` reverts to raw URL; clearing `URL` unlinks to plain text. | `S01`, `S16`, `S19` |
| **Wiki Link (Note / Heading / Alias)** | `[[Note]]`, `[[Note/Heading]]`, `[[/Heading]]`, `[[Note\|alias]]` | `⌘D` | Typing `[[` or Format menu | Muted gray `[[` `]]` brackets with Bear Red link text. Typing `[[` opens Note Autocomplete popover; typing `/` lists headings in target note (`[[/` for current note). | `S12`, `S13` |
| **Inline `#Tag`** | `#tag`, `#multi word#`, `#parent/child#` | — | Typing `#` | Light-gray rounded pill (`#E4E5E6`, `12 px` radius) with optional TagCon icon. Scales to match parent block font size (e.g., works inside H1 in `S18`). Typing `#` opens Tag Autocomplete popover. | `S01`, `S12`, `S18` |
| **Footnote Reference** | `[^1]` | `⇧⌘E` | Style Bar `⋮` → Footnote | Red superscript numeral (`¹` in `S19`). Auto-increments starting at `1`. Inserts matching `[^1]: ...` at note bottom and moves focus there; clicking numeral jumps between reference and definition. | `S19`, FAQ |
| **Inline LaTeX Math** | `$formula$` | Format → Code → Math | Format menu | Renders typeset math inline; when caret enters, shows monospace `$source$` pill beside live rendered preview (`S21`). | `S21` |
| **Emoji Autocomplete** | `:alias` | — | Typing `:` + letters | Floating popover lists matching emoji + bolded matched alias + description; arrow keys + Return inserts emoji (`S20`). | `S20` |

---

## 2. Block Formatting & Structure

| Feature | Markdown Syntax | Mac Shortcut | Toolbar / UI Trigger | Visual Rendering & Edit UX | Ref |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Headings (H1–H6)** | `# ` to `###### ` | `⌘1` – `⌘6` | Style Bar `H⌄` dropdown | Bold geometric sans scale (`28` down to `14 pt`). Focused heading displays muted left-gutter `≡₁`–`≡₆` icon; clicking opens menu (`Heading 1–6`, `Toggle Folding`, `Fold/Unfold All Headers`, `Copy Link to here`). Supports folding (`⌘'`, hover chevron, trailing `...` pill). | `S01`, `S02`, `S11`, `C01` |
| **Unordered List** | `- ` or `* ` | `⌘L` | Style Bar `•≡⌄` → Bulleted | 4-level Bear Red bullet progression (`●`, `○`, `◆`, `◇`). `Tab` / `Shift+Tab` indents/outdents. Double `Return` exits/outdents; `⇧↩` inserts bulletless line. Nested items fold via left-margin hover chevrons + `...` pill. | `S10` |
| **Ordered List** | `1. ` | `⇧⌘L` | Style Bar `•≡⌄` → Numbered | Hanging-indent numbered list (`1.`, `2.`, …), supports nesting & folding. | `S10`, FAQ |
| **Todo / Task List** | `- [ ] ` / `- [x] ` | `⌘T` (create), `⌘.` (toggle) | Style Bar `[✓]` button | Rounded square checkbox (`16×16`, `4 px` radius). Checked state dims checkbox & text to `#9E9E9E` with **no strikethrough**. Supports infinite nesting & folding. | `S01`, `S10` |
| **Blockquote** | `> ` | `⇧⌘T` | Style Bar `•≡⌄` → Quote | Left-margin vertical accent bar matching theme color; normal body typography (no forced italic or shaded fill). Hides `>` when Hide Markdown is on; blank line closes quote. | FAQ, Search |
| **Callout (5 Types)** | `> [!NOTE\|TIP\|IMPORTANT\|WARNING\|CAUTION] [Custom Title]` | — | Style Bar `•≡⌄` → Callout, or Format → Callout | Rounded tinted card (`6 px` radius) with `4 px` colored left bar, icon + bold title, and rich nested body content (lists, bold, inline code, highlights) or title-only. Clicking the callout icon opens a type-switcher menu. | `S01`, `S07` |
| **Fenced Code Block** | ```` ```lang ```` … ```` ``` ```` | `^⌘C` | Style Bar `⋮` → Code Block | Rounded `#F3F5F7` container (`6 px` radius), muted faint ```` ``` ```` markers + language tag (`py`, etc.), `RobotoMono-Regular` with syntax highlighting. | `S09` |
| **Horizontal Line Separator** | `---` | `⌥⌘S` | Style Bar `⋮` → Line Separator | Crisp `1 px` full-column-width light-gray divider with vertical breathing room. | `S13` |
| **Footnote Definition** | `[^1]: text` | `⇧⌘E` | Auto-created at bottom | Numbered definition block at bottom of note; clickable back-jump to inline reference. | FAQ |
| **Block LaTeX Math** | `$$` … `$$` | Format → Code → Math block | Format menu | Centered typeset display equation; when focused, expands a `#F3F5F7` monospace source editor box above the live rendered equation (`S21`). | `S21` |
| **Mermaid Diagram Block** | ```` ```mermaid ```` … ```` ``` ```` | — | Typing code block with `mermaid` | Fenced code block (`#F3F5F7`) with syntax-highlighted Mermaid DSL and live rendered diagram centered directly beneath (`S21`, `S03`-AppStore). | `S21` |

---

## 3. Tables (Creation, Styling, Editing & Alignment)

| Capability | Trigger / Shortcut | Behavior & Visual Spec | Ref |
| :--- | :--- | :--- | :--- |
| **Create Table** | Style Bar Grid icon, **`⌥⌘T`**, or typing Markdown pipe syntax (`\| A \| B \|` + `\|---\|---\|`) | Inserts a bordered rounded table (`6 px` radius, `#DFDFE2` border) with bold top header row (`#F3F5F7` fill) and alternating white / `#F3F5F7` body rows. | `S08`, `S18`, `S02` |
| **Cell Menu (`⋮`)** | Hover or focus any cell → click **`⋮`** on cell right edge (or right-click cell / `Format → Tables`) | Opens table actions menu: `Add Row`, `Add Column`, `Delete Row`, `Delete Column`, `Align Column → Left / Center / Right`, `Copy Table As → Markdown / HTML / CSV`. | `S08`, FAQ |
| **Row / Column Shortcuts** | `^⌘↓` or `^⌘⏎` (Add Row) · `^⌘→` or `⇧⌘⏎` (Add Column) · `^⌘⌫` (Delete Row) · `^⇧⌘⌫` (Delete Column) | Structural edits without leaving the keyboard; `Tab` moves across cells. | FAQ |
| **Column Alignment** | Cell `⋮` → `Align Column` (or `:---`, `:---:`, `---:` in pasted Markdown) | Left, center, or right aligns both header and body cells in that column (`S18` top shows Left / Center / Right). | `S18` |
| **Rich Cell Content** | Standard inline shortcuts inside any cell | Supports bold, italic, underline, highlight, inline code, links (with `✎` icon), and WikiLinks inside cells (`S18` bottom). No nested lists, images, or merged cells. | `S08`, `S18` |

---

## 4. Rich Embeds, Images, Link Previews & File Attachments

| Content Type | Insertion Methods | Visual Rendering & Interactive Controls | Ref |
| :--- | :--- | :--- | :--- |
| **Images (PNG/JPG/WebP)** | • Style Bar Photo icon<br>• **`⇧⌘V`** (Insert File)<br>• Drag-and-drop from Finder/browser onto insertion caret (`S17` left)<br>• Clipboard paste (`⌘V`) | Renders inline as a full-width or resized rounded block (`S01`, `S19`). **Mac Resize:** hovering an image reveals a bottom-right drag handle; dragging resizes proportionally and **auto-snaps to match the width/alignment of other images** in the note. Right-click context menu provides Open/Quick Look, Resize, Rename, Copy, Delete. | `S01`, `S17`, `S19`, Blog |
| **Animated GIFs** | Same as images | Displays first frame inline with a subtle translucent **`GIF` pill badge** in the bottom-right corner (`S17` center). Clicking/tapping toggles playback (never auto-plays by default). | `S17` |
| **Link Preview Cards** | `⌘K` / Edit Link popover → tick **`Show Preview`** → `Done` (`S16` right) | Replaces inline link with a rounded bordered card: top hero thumbnail image, bold webpage title, muted domain subtitle (`bear.app`), and a **bottom-right pencil `✎` icon** to reopen Edit Link. Right-click → `Hide Preview` reverts to an inline link. | `S16` |
| **PDF & File Attachments** | Style Bar Photo/Attach icon, `⇧⌘V`, drag-and-drop | Two toggleable visual modes (`S17` right):<br>1. **Compact File Card:** Rounded bordered chip showing filename (`Security Information`), `PDF` badge pill, file size, and date (`1.4 MB · 26 Sep 2025`).<br>2. **Full-Page Preview:** Rounded bordered card rendering page preview with `PDF` badge in bottom-right corner.<br>Right-click → `Hide Preview` / `Show Preview` toggles between modes; double-click opens Quick Look. | `S17`, `S03` |
| **Sketches** | Inserted from iOS/iPadOS canvas or pasted | Renders inline as an image block inside the macOS document flow (drawing canvas is iPad/iPhone Apple Pencil focused). | FAQ |
