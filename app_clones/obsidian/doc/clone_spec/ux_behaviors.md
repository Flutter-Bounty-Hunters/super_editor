# Obsidian 1.15.1 (macOS Desktop) — UX Behaviors & Interaction Rules

This specification captures the signature editor mechanics, state transitions, and verified macOS keyboard shortcuts for Obsidian 1.15.1 Desktop.

---

## 1. Signature Editor Mechanics

### 1.1 Three Viewing & Editing Modes (`Views and editing mode`)
Obsidian separates **Reading View** from **Editing View**, with two Editing sub-modes toggled per pane (`⌘E` toggles Reading ↔ Editing; More Options menu or status bar switches Live Preview ↔ Source Mode):
- **Live Preview (Default Editing Mode)**: WYSIWYG-like hybrid Markdown. Headings, bold/italic/strikethrough/highlights, wikilinks, tags, checkboxes, blockquotes, callouts, tables, math, diagrams, and embeds render visually while raw Markdown syntax tokens (`**`, `[[`, `##`, `> [!note]`) remain **hidden** until the caret enters or selects that specific line/element.
  - **v1.15 Initial Caret Rule**: Opening a note in Live Preview keeps Markdown syntax cleanly rendered at the initial caret position until the user explicitly moves the caret or starts typing.
  - **Smart Caret Vertical Alignment (v1.15)**: Moving the caret vertically (`↑`/`↓`) across list items and checkboxes preserves horizontal visual column alignment.
- **Source Mode**: Displays raw plain-text Markdown syntax with light syntax coloring (headings scaled, delimiters visible, YAML shown as raw `---` text).
- **Reading View**: Read-only rendered preview. Inline footnotes (`^[...]`) render only here; `%%...%%` comments are hidden; checkboxes remain interactive (clicking toggles `- [ ]` ↔ `- [x]` in the underlying file); hover over internal links triggers Page Preview without holding `⌘`.

### 1.2 Live Markdown Formatting & v1.14 Colored Highlights
- **Auto-pairing & Wrapping**: Typing `*`, `_`, `` ` ``, `~`, `=`, `(`, `[`, `{` with text selected wraps the selection rather than replacing it (e.g., selecting text and typing `[[` wraps it as `[[selected text]]`).
- **Auto-conversion on Space**: Typing `# `–`###### `, `- ` / `* ` / `+ `, `1. `, `- [ ] `, or `> ` at the start of a line immediately converts the block into a Heading, List, Task item, or Blockquote in Live Preview.
- **Six-Color Highlights (v1.14)** (`S12`):
  - Typing `==` opens an inline suggestion popover listing the 6 native highlight colors (`🔴 Red`, `🟠 Orange`, `🟡 Yellow`, `🟢 Green`, `🔵 Blue`, `🟣 Purple`) plus theme default.
  - Syntax stores the leading color circle emoji directly inside delimiters (`==🔴Important==`), while Live Preview/Reading View hides the raw emoji and renders the colored highlight pill.
  - Placing the caret inside an existing highlight in Live Preview displays an inline color swatch to change color without manually editing emojis.
- **Inline Title Sync**: Editing the top **Inline Title** directly renames the `.md` file and automatically updates all internal wikilinks across the vault.

### 1.3 Properties (Structured YAML Metadata) (`S04`)
- Triggered by `⌘;`, Command Palette **Add file property**, More Options → *Add file property*, or typing `---` on line 1 of a note.
- Renders as a collapsible `Properties` widget between Inline Title and body content (configurable to *Visible*, *Hidden*, or *Source* YAML).
- Supports 7 typed editors: **Text**, **List** (multi-value chips like `aliases`), **Number**, **Checkbox**, **Date**, **Date & time**, and **Tags** (purple pills). Clicking a property's leading type icon changes its type vault-wide.

### 1.4 Smart Lists, Checkboxes & Folding (v1.15)
- **Smart Lists (v1.15)**:
  - Indenting (`Tab`) or outdenting (`Shift+Tab`) or moving a parent list item automatically moves/indents all nested child items together.
  - Pressing `Enter` at the end of a parent list item that has **unfolded children** inserts a new **first child** beneath it; if the children are **folded**, `Enter` inserts a new **sibling** below the folded subtree.
  - Pressing `Enter` on an empty list item outdents one level (or exits the list at depth 0).
- **Task Toggling**: Clicking a checkbox (in Live Preview or Reading View) or pressing `⌘L` toggles `- [ ]` ↔ `- [x]`. Pressing `⌘L` on a plain paragraph converts it into a bullet/task item (`Cycle bullet/checkbox`).
- **Section & Indent Folding**:
  - Hovering the left gutter of any Heading (`H1`–`H6`) or parent list item reveals a fold chevron (`⌄`). Clicking collapses all nested sub-headings/paragraphs/child items and locks the rotated chevron (`›`) visible.
  - Command Palette provides **Fold all headings and lists**, **Unfold all headings and lists**, **Fold more**, and **Fold less**.

### 1.5 Visual Table Editor (`S10`, `C01`)
- Inserted via Command Palette **Insert Table**, right-click *Insert → Table*, or typing Markdown pipe syntax (`| Col 1 | Col 2 |`).
- **Keyboard Navigation**: `Tab` / `Shift+Tab` moves between cells; pressing `Tab` in the final bottom-right cell automatically appends a new row. `Enter` inserts a newline (`<br>`) or moves down depending on modifier (`Shift+Enter` for soft line break inside cell).
- **Direct Manipulation (`S10`, `C01`)**:
  - Hovering the top edge of a column or left edge of a row reveals a six-dot grip handle (`⋮⋮`). Dragging reorders the entire column or row with a live purple outline and drop guide line.
  - Clicking the grip selects the whole row/column; dragging across cells performs rectangular multi-cell selection for copy/cut/clear.
  - Right-clicking any cell opens the Table Context Menu to insert/duplicate/move/delete rows or columns, align columns (`Left`, `Center`, `Right`), or sort rows (`A to Z`, `Z to A`).

### 1.6 Callouts (`S11`)
- Created via Command Palette **Insert callout** (pre-selects the type identifier inside `> [!note]` so you can immediately type `tip`, `warning`, etc., or wraps currently selected blocks) or typing `> [!type]` manually.
- Adding `+` (default expanded) or `-` (default collapsed) right after the type bracket (`> [!faq]- Question`) makes the callout user-foldable with an interactive chevron (`S11`).
- Right-clicking the callout title in Live Preview opens a type-switcher menu to change between all 13 built-in callout types without editing raw Markdown.

### 1.7 Internal Links, Block References, Transclusions & Page Preview (`S09`, `S16`)
- Typing `[[` triggers fuzzy file autocomplete; typing `#` inside `[[Note#` switches to heading autocomplete (`H1`–`H6` badges); typing `[[##` searches headings across the entire vault (`S09`); typing `^` (`[[Note#^` or `[[^^`) triggers block-reference autocomplete and auto-generates a `^xxxxxx` block ID on the target paragraph/list when selected (`S09`).
- Typing `|` inside a link (`[[Note|Display text]]`) sets custom display text.
- Prefixing with `!` (`![[Note]]`, `![[Note#Heading]]`, `![[Note#^block]]`) transcludes live rendered content inline (`S16`).
- **Following & Previewing Links**:
  - In Reading View: single-click follows link; `⌘+Click` opens in a new tab; plain hover opens **Page Preview** popover.
  - In Editing View: clicking places the text caret inside the link; `⌘+Click` follows the link; `⌘+Option+Click` opens in a split pane; `⌘+Hover` opens **Page Preview** popover.

### 1.8 Images, Keyboard Image Workflow & Lightbox (v1.13+) (`S15`)
- Drag-and-drop or paste (`⌘V`) saves the image to the configured attachments folder and inserts `![[filename.png]]`.
- **Interactive Resize (`S15`)**: Clicking an image in Live Preview selects it with a purple frame without expanding raw Markdown; dragging the bottom-right corner resizes proportionally (writing `|width` into the link).
- **Keyboard Image Workflow (v1.13)**: With an image selected in Live Preview:
  - `+` / `-` scales width up/down; `0` resets to original dimensions.
  - `Enter` reveals and edits the underlying Markdown syntax (same as clicking the floating `</>` button).
  - `Tab` focuses direct width/size editing.
  - `⌘C` / `⌘X` copies/cuts the image; `Backspace` / `Delete` removes it.
  - Clicking/zooming opens a full-screen **Image Lightbox** viewer with pan, zoom, and previous/next navigation across images in the note.

### 1.9 Multi-Cursor, Command Palette, Slash Commands, Find & Tabs (`S05`–`S08`, `C02`)
- **Multiple Cursors**: `Option+Click` adds independent carets; `Shift+Option+Drag` (or middle-mouse drag) performs rectangular column selection; `Escape` collapses back to a single caret.
- **Command Palette (`⌘P`) & Quick Switcher (`⌘O`)**: Fuzzy-search all editor/workspace commands (`⌘P`) or jump/create notes (`⌘O`, `⌘Enter` opens in new tab, `Shift+Enter` forces creation of exact typed name).
- **Slash Commands (`/`)**: Optional core plugin triggered by typing `/` at line start or after whitespace; fuzzy-filters commands inline (`Esc` or `Space` dismisses).
- **Find & Replace (`⌘F` / `⌘⌥F`)**: Highlights all matches in the active note, steps Previous/Next, supports `Find all` (multi-cursor selects every match), `Replace`, and `Replace all`.
- **Tabs, Pinning & History (`S05`, `S06`, `S07`, `C02`)**:
  - Dragging tabs reorders or splits panes via highlighted drop zones; dragging outside the window pops out a new window.
  - Right-click tab → **Pin** locks the tab (`S06`); clicking any link inside a pinned tab opens the destination in a separate tab.
  - Clicking/holding `←` / `→` shows per-tab navigation history (`S05`).

---

## 2. Verified Keyboard Shortcuts Table (macOS Desktop)

All shortcuts below are verified against official Obsidian Help (`Editing shortcuts`, `Hotkeys`, `Find and replace`, `Properties`, `Quick switcher`, `Command palette`, `Tabs`, and `S06`).

| Category | Action | macOS Shortcut |
| :--- | :--- | :--- |
| **Formatting** | Toggle Bold (`**text**`) | `⌘B` |
| **Formatting** | Toggle Italic (`*text*`) | `⌘I` |
| **Formatting** | Cycle Bullet / Checkbox (`- [ ]`) | `⌘L` |
| **Formatting** | Add Internal Link (`[[...]]`) | Type `[[` (or select + `[[`) |
| **Formatting** | Add Highlight (`==...==`) / v1.14 Color Picker | Type `==` |
| **Properties** | Add File Property | `⌘;` |
| **Editing** | Copy (or Copy entire paragraph if no selection) | `⌘C` |
| **Editing** | Cut (or Cut entire paragraph if no selection) | `⌘X` |
| **Editing** | Paste / Paste without formatting | `⌘V` / `⌘⇧V` |
| **Editing** | Undo / Redo | `⌘Z` / `⌘⇧Z` |
| **Editing** | Delete current line (with no selection) | `⌘⇧K` |
| **Editing** | Delete previous / next word | `⌥Backspace` / `⌥Delete` |
| **Editing** | Delete to start / end of line | `⌘Backspace` / `⌘Delete` |
| **Editing** | Indent / Outdent list item (Smart Lists moves children) | `Tab` / `⇧Tab` |
| **Editing** | Add cursor / Rectangular selection | `⌥+Click` / `⇧⌥+Drag` |
| **Editing** | Simplify selection / collapse multi-cursor | `Escape` |
| **Navigation** | Move word left / right | `⌥←` / `⌥→` |
| **Navigation** | Move line start / end | `⌘←` / `⌘→` |
| **Navigation** | Move document start / end | `⌘↑` / `⌘↓` |
| **Navigation** | Page up / Page down | `Fn+↑` / `Fn+↓` |
| **Views & Modes** | Toggle Reading View ↔ Editing View | `⌘E` |
| **Find & Search** | Find in current note | `⌘F` |
| **Find & Search** | Find & Replace in current note | `⌘⌥F` |
| **Find & Search** | Search across vault (Left Sidebar Search tab) | `⌘⇧F` |
| **Modals** | Open Command Palette | `⌘P` |
| **Modals** | Open Quick Switcher (Jump to / Create note) | `⌘O` |
| **Modals** | Quick Switcher: Open in new tab / Create exact note | `⌘Enter` / `⇧Enter` |
| **Notes & Files** | Create new note | `⌘N` |
| **Notes & Files** | Save current file (auto-save is active by default) | `⌘S` |
| **Notes & Files** | Rename active note | `F2` |
| **Tabs & History** | New tab / Close active tab / Undo close tab | `⌘T` / `⌘W` / `⌘⇧T` |
| **Tabs & History** | Next tab / Previous tab | `^Tab` or `⌘⇧]` / `^⇧Tab` or `⌘⇧[` |
| **Tabs & History** | Go to Tab #1–#8 / Go to Last Tab | `⌘1`–`⌘8` / `⌘9` |
| **Tabs & History** | Navigate Back / Forward in tab history | `⌘⌥←` / `⌘⌥→` |
| **Images (v1.13)** | Selected image: Resize up / down / reset | `+` / `-` / `0` |
| **Images (v1.13)** | Selected image: Edit Markdown / Edit size | `Enter` / `Tab` |
