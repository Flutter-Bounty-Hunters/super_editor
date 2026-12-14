# Obsidian 1.15.1 (macOS Desktop) — Visual Specification

Target reference viewport: **`1280 × 800`** macOS desktop window, Default Theme (supports both **Dark** `#1E1E1E` and **Light** `#FFFFFF`, following macOS appearance, with purple accent `hsl(258, 88%, 66%)`). Every visual rule below is grounded in curated screenshots `S01`–`S17` and interaction clips `C01`–`C02`.

---

## 1. Window Shell & Pane Architecture

Obsidian uses a unified, frameless-titlebar ("hidden frame") macOS desktop shell divided into four primary horizontal zones plus a floating bottom-right status bar (`S01`, `S02`, `S03`, `S04`):

```text
┌─────────────────────────────────────────────────────────────────────────┐
│ ● ● ●  [📁 🔍 🏷️]  [◧] │ [ 📄 Active Tab × ]  Inactive Tab   +   ⌄ [◨] │  40px Top Tab/Title Bar
├────┬───────────────────┼────────────────────────────────────────────────┤
│    │ [✎][📁+][⇅][▤][⤓] │ ← →      Folder / Note Title          📖  ⋮  │  40px View Header
│ R  ├───────────────────┤                                                │
│ i  │ ▾ Ideas           │          Inline Title (H1 scale, 26px)         │
│ b  │   ┌─────────────┐ │                                                │
│ b  │   │ Active Note │ │          Properties (collapsible key-value)    │
│ o  │   └─────────────┘ │                                                │
│ n  │ ▸ Projects        │          Markdown Document Canvas              │
│    │ ▸ References      │          (700px centered readable line width)  │
│44px│                   │                                                │
│opt.├───────────────────┤                                                │
│    │ ⇅ VaultName  ? ⚙ │                      ┌────────────────────────┐│  40px Vault Footer
└────┴───────────────────┴──────────────────────┤ 1 backlink ✎ 206 words ├┘  Floating Status Bar
```

### Layout Regions & Exact Geometry
1. **Top Titlebar / Tab Strip (`40px` height)** (`S01`, `S02`, `S03`, `S06`):
   - **Left Sidebar Header segment** (aligns directly above Left Sidebar): macOS traffic lights (`● ● ●`), sidebar tab icon strip (`File Explorer` folder icon, `Search` magnifying glass, optional `Bookmarks`/`Tags` icons), and right-aligned **Toggle Left Sidebar** icon (`◧`). Active sidebar tab has a subtle rounded pill fill (`S02`, `S03`).
   - **Main Workspace Tab Bar**: Displays open document tabs (`200px` default width, `320px` max width).
     - **Active tab**: Matches the editor canvas fill (`#FFFFFF` light / `#1E1E1E` dark), `10px 10px 0 0` top corner radius, seamless bottom edge merging into the pane below (`S02`, `S03`, `S04`). Displays file icon (for non-note/special views), note title, and right-aligned `×` close button (or purple pushpin icon when pinned, `S06`).
     - **Inactive tabs**: Transparent over the `#F0F0F0` / `#363636` tab strip with subtle vertical hairline separators (`1px`) between inactive tabs (`S02`, `S06`).
     - **Trailing controls**: `+` (New tab) immediately after the last tab; far right contains Tab List Dropdown chevron (`⌄`) and **Toggle Right Sidebar** icon (`◨`) (`S02`, `S04`, `S06`).
2. **Optional Left Ribbon (`44px` width, hidden by default in new vaults since 2024/2025)** (`S04`, `S05`, `S06` vs `S01`, `S02`, `S03`):
   - When enabled via *View → Ribbon*, sits at the far left (`44px` wide) with vertical icon groups: top group for vault actions (Quick Switcher, Graph view, Canvas, Daily note, Templates, Command Palette `>_`), bottom group for Help (`?`) and Settings (`⚙`). Remains visible even when the Left Sidebar is collapsed (`S04`, `S06`).
   - When hidden (modern default, `S01`, `S02`, `S03`), Vault Switcher, Help (`?`), and Settings (`⚙`) move into the **Vault Profile footer** at the bottom of the Left Sidebar.
3. **Left Sidebar (`~260px` default, collapsible & resizable via `1px` divider)** (`S01`, `S02`, `S03`, `S05`):
   - Background `#F6F6F6` (Light) / `#262626` (Dark), separated from the editor by a `1px` hairline (`#E1E1E1` light / `#333333` dark).
   - **File Explorer Action Bar (`40px` height)** (`S02`, `S03`): Centered row of 5 ghost icon buttons (`New note`, `New folder`, `Change sort order`, `Auto-reveal current file`, `Collapse all`).
   - **Folder & Note Tree**: Disclosure chevrons (`▸`/`▾`) for folders, indented `16px` per nesting level with subtle vertical guide lines on hover. Active note row uses a full-width rounded pill (`#E6E6E6` light / `#343434` dark, `4px` radius, `S01`, `S02`).
   - **Vault Profile Footer (`40px` height, pinned to bottom of Left Sidebar)** (`S01`, `S02`, `S03`): Top `1px` divider; left side shows `⇅ Vault Name` switcher trigger; right side shows `?` (Help) and `⚙` (Settings) icon buttons.
4. **Main Workspace & Split Panes / Stacked Tabs**:
   - **Split Tab Groups (`S01`, `S08`)**: Any tab group can split horizontally (`Split right`) or vertically (`Split down`), separated by a `1px` draggable divider that highlights in purple accent on hover. Each pane has its own independent tab strip and `40px` View Header.
   - **Stacked Tabs Mode (`S07`, `C02`)**: Activated via the tab dropdown (`⌄ → Stack tabs`) or Command Palette (`Toggle stacked tabs`). Converts horizontal tabs into vertical `40px`-wide left/right spines showing a top `×`, file icon, and 90°-rotated note title; active pane (`700px` default width) slides horizontally with a subtle left drop shadow (`S07`).
5. **Right Sidebar (`~280px` default, collapsed by default on launch)** (`S02`, `S04`, `S06`):
   - Hosts contextual document views: **Backlinks**, **Outgoing links**, **Outline (Table of Contents)**, **Tags**, **Properties view**, and **Footnotes view**, selectable via top icon tabs mirroring the Left Sidebar header.
6. **Floating Bottom-Right Status Bar (`S01`, `S02`, `S03`, `S04`, `S05`, `S06`, `S15`)**:
   - Anchored flush to the bottom-right window corner with `8px 0 0 0` top-left rounded corner, `1px` top and left borders, `#F6F6F6` (Light) / `#262626` (Dark) fill, `12px` muted text (`S02`, `S03`).
   - Displays compact inline items separated by ~12px gaps: backlink count (`1 backlink`), property count (`1 property`), active mode indicator icon (pencil `✎` for Live Preview / book `📖` for Reading view / `</>` for Source mode), and word/character counters (`160 words  1035 characters`) (`S04`, `S06`).

---

## 2. Toolbars & Formatting Controls

**Obsidian desktop deliberately omits a persistent WYSIWYG formatting toolbar.** Formatting is Markdown-first (Live Preview), keyboard-shortcut driven, right-click context-menu driven, and Command Palette / Slash-Command driven.

### Pane View Header (`40px` height, directly beneath active tab) (`S04`, `S05`, `S06`, `S08`, `S15`)
Exact left-to-right control order:
1. **Left cluster**:
   - `←` **Navigate back** (click navigates; click-and-hold or right-click opens Navigation History popover, `S05`).
   - `→` **Navigate forward** (dimmed when forward stack is empty).
2. **Center cluster**:
   - **Folder breadcrumb & Note title**: Muted folder path segments separated by `/` (e.g., `Contributing to Obsidian / `) followed by editable note filename (`Style guide`) in primary text ink (`S06`, `S15`).
3. **Right cluster**:
   - **Toggle Editing / Reading View button**: Displays an open-book icon (`📖`) when currently in Editing View (`S04`, `S05`, `S06`, `S15`) and a pencil icon (`✎`) when currently in Reading View (`S08`, right pane).
   - **More Options (`⋮` or `⋯`) button**: Opens the full note action menu (View & layout, Manage note, Find/Replace, Copy path, Linked views, Reveal in Finder).

### Contextual & On-Demand Formatting Controls
- **Editor Right-Click Context Menu**: Standard Cut/Copy/Paste, **Format** submenu (Bold, Italic, Strikethrough, Highlight + 6 color swatches in v1.14, Code, Comment, Clear formatting), **Paragraph** submenu (Heading 1–6, Bullet list, Numbered list, Task list, Quote, Callout), **Insert** submenu (Table, Callout, Horizontal rule, Code block, Math block, Footnote, Template), and **Link** actions.
- **Visual Table Controls (`S10`, `C01`)**:
  - Hovering above a column header or to the left of a row reveals a small six-dot drag handle pill (`⋮⋮`); dragging activates a purple `#8B5CED` pill, `#EFE8FC` tinted row/column outline, and a `2px` purple insertion drop line (`S10`).
  - Right-clicking any table cell opens a dedicated Table Context Menu (`Cut`, `Copy`, `Paste`, `Paste as plain text`, `Select all`, divider, `Row >`, `Column >`, divider, `Sort by column (A to Z)`, `Sort by column (Z to A)`). `Column >` expands to `Add column before`, `Add column after`, `Move column right`, `Move column left`, `Align left`, `Align center`, `Align right`, `Duplicate column`, `Delete column` (`S10`).
- **Image Embed Controls (`S15`)**: Selecting or hovering an image in Live Preview shows a `2px` purple selection frame (`#8660D1`), a bottom-right corner drag-resize cursor, and a floating top-right `</>` square button to reveal raw Markdown syntax.
- **v1.14 Colored Highlight Inline Swatch (`S12`)**: Placing the caret inside a `==...==` highlight in Live Preview displays an inline color-swatch button to switch between Default Yellow, Red, Orange, Yellow, Green, Blue, and Purple.

---

## 3. Floating Panels, Dialogs & Overlays

1. **Command Palette Modal (`⌘P`) (`S06`)**:
   - Horizontally centered floating card (`~560–700px` wide, `12px` corner radius, `#FFFFFF` light / `#262626` dark, subtle `1px` border, soft wide drop shadow over a non-blocking dimmed canvas).
   - Top search input (`Select a command...`, full width, bottom `1px` hairline).
   - Scrollable command rows (`~34px` row height, `4px` corner radius on selected row `#ECECEC` light / `#343434` dark), left-aligned command title, right-aligned monospace shortcut keycap badges (`⌘ S`, `F2`, `⌘ ⇧ T`, `^ Tab`).
   - Bottom footer hint bar (`↑↓ to navigate   ↵ to use   esc to dismiss`, `12px` muted text with bold key labels).
2. **Quick Switcher Modal (`⌘O`)**: Identical modal shell to Command Palette, listing recently opened notes when empty and fuzzy-matching note titles/aliases with folder subtitles and `Shift+Enter` create-note footer hints.
3. **Internal Link / Heading / Block Autocomplete Popover (`[[`, `[[#`, `[[^`) (`S09`)**:
   - Anchored directly below the editor caret (`~360–420px` wide, `8px` radius, elevated card with subtle border and shadow).
   - Each suggestion row displays primary title (note name, heading text, or block preview) on line 1, muted vault path subtitle (`Concepts/Insider builds`) on line 2, and optional right-aligned type badge (`H2`, `H3`, etc.) (`S09`).
   - Bottom hint strip: `Type # to link heading   Type ^ to link blocks   Type | to change display text` (`S09`).
4. **Slash Commands Popover (`/`)**: Shares the exact same caret-anchored suggestion popover chrome as link autocomplete, fuzzy-filtering editor commands.
5. **Page Preview Hover Popover (`⌘ + hover` in Editing View, plain hover in Reading View)**: Elevated `~400×400px` scrollable mini-document card rendering the linked note/heading/block inline without leaving the active tab.
6. **Navigation History Dropdown (`S05`)**: Compact vertical popover anchored beneath `←` / `→` in the View Header showing file icons and previously visited note titles (`No prior experience`, `Start Here`).
7. **In-Note Find & Replace Bar (`⌘F` / `⌘⌥F`)**: Docked compact top-right strip inside the active editor pane containing search input, match counter (`1 / 12`), Previous/Next chevrons, Case-sensitive toggle, `Find all` action, optional Replace row (`Replace`, `Replace all`), and close `×`. *(Exact pixel chrome uncaptured in public screenshots; documented in `unknowns.md`.)*

---

## 4. Document Content & Component Visuals

All editor content flows inside a centered `700px` max-width readable column (toggleable via *Readable line length*) with `16px` body font and `1.5` line-height.

| Element | Visual Specification | Screenshot Ref |
| :--- | :--- | :--- |
| **Inline Title** | Editable note filename rendered at top of canvas (`25.9px` / `1.618em`, bold `700`, `1.2` line-height, no bottom divider). | `S01`, `S04`, `S05`, `S07` |
| **Properties (YAML Frontmatter)** | Collapsible `Properties` section right below Inline Title. Two-column key-value grid: left column shows muted type icon + property name (`aliases`, `tags`, `related`, `last updated`); right column shows interactive chips (`Welcome ×`), purple tag pills (`basics ×`), underlined wikilinks, checkboxes, numbers, or formatted datetime pickers, ending with `+ Add property`. | `S04` |
| **Headings (H1–H6)** | Sans-serif bold scale (`1.618em`→`1.0em`, weights `700`→`600`), generous `40px` top margin. Hovering left margin reveals a fold chevron (`⌄`/`›`) that stays visible when folded. In Live Preview, `#` markers appear only when the caret enters the heading line. | `S01`, `S04`, `S12`, `S13`, `S17` |
| **Paragraphs & Inline Styles** | `16px` body (`#222222` light / `#DADADA` dark), `16px` bottom spacing. Bold (`700`), Italic, Strikethrough, and **Highlight** (`==text==` default warm yellow `#F3E9AD` light; plus 6 v1.14 color variants via `==🔴..🟣...==`). | `S01`, `S12` |
| **Internal Links (Wikilinks)** | Purple accent text (`#7C67CC` light / `#AF94FF` dark) with subtle underline (`S01`, `S02`, `S04`). Unresolved (non-existent) note links render at reduced opacity (`~55%`). | `S01`, `S02`, `S04`, `S07` |
| **External Links** | Same purple accent & underline plus a trailing muted external-link arrow-up-right icon (`↗`). | `S14`, `S17` |
| **Inline Tags** | Full-pill rounded chip (`border-radius: 2em`, `14px` / `0.875em`), soft 10% purple tint fill (`#F2EFFF` light / `#2E293F` dark) with purple text (`#7C67CC` light / `#AA92FF` dark). | `S01`, `S04`, `S07`, `S08` |
| **Blockquotes** | Transparent background with a crisp `2px` solid purple left border (`#8B5CED` light / `#7753CF` dark) and `~16px` left inset. | `S01`, `S07`, `S08`, `S09`, `S13` |
| **Callouts (13 Native Types)** | Rounded `4px` container (`padding: 12px 12px 12px 24px`) with 10% OKLCH semantic background fill (Blue: `note`/`info`/`todo`, Cyan: `abstract`/`tip`, Green: `success`, Orange: `question`/`warning`, Red: `failure`/`danger`/`bug`, Purple: `example`, Gray: `quote`), matching Lucide icon + bold title row, optional fold chevron (`>` / `⌄`), and nested body content. | `S05`, `S11`, `S13`, `S14`, `S17` |
| **Lists & Nesting Guides** | Bullet (`•`) and numbered (`1.`) lists with muted markers, clean `~24px` indent per nesting level, and subtle `1px` vertical indentation guide lines connecting nested children. Supports mixed list nesting. | `S01`, `S04`, `S07`, `S13` |
| **Task Lists (Checkboxes)** | `16×16px` rounded square (`4px` radius). Unchecked: transparent fill with `1px` `#BABABA` border. Checked: solid purple fill (`#9075F5` light / `#815EEE` dark) with crisp white checkmark; completed task text gets muted color + strikethrough. | `S02`, `S03`, `S13` |
| **Inline Code & Code Blocks** | Inline code: `0.875em` monospace inside a `#FAFAFA` (light) / `#232323` (dark) `4px`-rounded chip. Code blocks: full-width `#FAFAFA` / `#232323` rounded box (`4px` radius) with top-right muted language badge (`md`, `js`) or Copy button on hover. | `S09`, `S13`, `S14`, `S15` |
| **Visual Tables** | Clean `1px` `#E4E4E4` (light) / `#333333` (dark) full gridlines, bold header cells on transparent background, generous cell padding, purple drag handles & selection overlays in Live Preview. | `S10`, `S12`, `C01` |
| **Horizontal Rule (`---`)** | Full-column-width `1px`–`2px` subtle horizontal divider (`#E4E4E4` light / `#363636` dark). | `S04`, `S11` |
| **Images & Interactive Resize** | Embedded inline at native or `|width` / `|widthxheight` size. Clicking in Live Preview frames the image with a `2px` purple selection border, bottom-right resize handle, and top-right `</>` raw-Markdown toggle button. | `S15`, `S16` |
| **Transcluded Note / Search Embeds** | Embedded notes/blocks (`![[Note]]`) render inline with a subtle left accent bar and top-right link jump icon; embedded `query` blocks render a bordered card with search icon header, collapsible file headers, match count badges, and yellow match highlights. | `S16` |
| **Audio, Diagrams & MathJax** | Audio files render a native rounded inline playback bar; Mermaid/Pele diagrams render crisp theme-aware SVG diagrams; MathJax renders centered display equations (`$$`) and baseline-aligned inline equations (`$`). | `S16`, `S17` |
| **Footnotes & Comments** | Footnotes render clickable superscript indices (`[1]`) linked to a bottom divider-separated reference list; `%%...%%` comments render muted in Editing View and are completely hidden in Reading View. | `S14` |
