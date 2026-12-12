# Bear 3.0.7 (macOS) — UX & Interaction Specification

> **Target:** Bear `3.0.7` on macOS  
> **Scope:** Primary document screen interactions, Markdown mechanics, chrome behaviors, and keyboard shortcuts.

---

## 1. Signature Editor Mechanics

### A. Live CommonMark + "Hide Markdown" (`S01`, `C01`, FAQ)
Bear formats text immediately as Markdown is typed and **hides Markdown syntax delimiters** when the caret is outside the formatted span:
- **Reveal on Caret Entry:** Moving the caret inside or adjacent to a formatted span (e.g., `my new **3D printer**|` in `S01`, or `~never~|` in `C01`) reveals its syntax markers (`**`, `_`, `~`, `~~`, `==`, `` ` ``) in muted gray (`#B5B5B5`) while keeping the text styled.
- **Hide on Caret Exit:** Moving the caret away collapses the markers cleanly so the document reads like rich prose.
- **Headings (`# ` – `###### `):** Typing `# ` at line start immediately converts the paragraph to H1, replaces `#` with the left-gutter `≡₁` button while focused, and hides `≡₁` once the caret moves to another block (`C01`).
- **Nested & Combined Styles:** Users can stack bold + italic + underline + highlight (even inside headings and callouts). Toggling a single style shortcut/button inside a combined span removes only that style.

### B. Top Toolbar Auto-Hide & Reveal (macOS)
- When the user begins typing or editing document content, the top-right `BIU | ⓘ | ⋮` capsule smoothly fades out to eliminate visual clutter.
- Moving the mouse pointer inside the editor pane fades the top-right capsule back in.
- *(Note from existing clone & macOS behavior)*: Scrolling while scrolled past top subtly reveals a hairline top-bar divider if needed; interactive buttons must remain clickable (never blocked by pointer absorption).

### C. Formatting Bar (`BIU`) Interactions (`S05`, FAQ)
- Clicking `BIU` slides/fades the bottom Formatting Bar up from the bottom edge of the editor; clicking again dismisses it.
- Clicking inline buttons (`B`, `I`, Highlighter) toggles the style on the current selection or at the caret.
- Clicking or long-pressing buttons with a `⌄` chevron (`H⌄`, `•≡⌄`) opens a compact popover menu:
  - `H⌄` → Heading 1 through Heading 6
  - `•≡⌄` → Unordered List, Ordered List, Quote, Callout
- Clicking `⋮` opens overflow styles (Underline, Strikethrough, Inline Code, Code Block, Line Separator, Footnote).

### D. Lists, Todos, and Folding (`S10`, `S11`, FAQ)
- **Triggering Lists:** `- ` or `* ` creates an unordered list; `1. ` creates an ordered list; `- [ ] ` creates an unchecked todo.
- **Indentation:** `Tab` (`⇥`) indents the list item (advancing the red bullet shape `● → ○ → ◆ → ◇`); `Shift+Tab` (`⇧⇥`) outdents.
- **Exiting a List:**
  - `Shift+Return` (`⇧↩`) inserts a soft/plain line without a bullet.
  - Pressing `Return` twice on an empty list item outdents one level or exits the list to a normal paragraph.
- **Toggling Todos:** Clicking a checkbox or pressing `⌘.` toggles completion; completed todos dim to `#9E9E9E` (no strikethrough).
- **Folding Headings & Nested Lists:**
  - Hovering the left margin ("Side Actions") reveals folding chevrons (`v` / `>`) beside headings and parent list/todo items.
  - Clicking the chevron, pressing **`⌘'`**, or clicking the heading gutter icon `≡₁` → `Toggle Folding` collapses all subordinate content under that heading/item and appends the inline `...` pill (`S02`, `S10`).
  - Clicking the chevron or `...` pill unfolds the section.

### E. Callouts (`S07`, FAQ)
- **Markdown trigger:** Typing `> [!NOTE]`, `> [!TIP]`, `> [!IMPORTANT]`, `> [!WARNING]`, or `> [!CAUTION]` (optionally followed by a custom title on the same line, and content on subsequent `> ` lines) converts into a styled Callout block.
- **Toolbar creation:** `BIU` → `•≡⌄` → `Callout`.
- **Switching Type:** Clicking the Callout's icon (left of title) opens a picker to switch between all 5 callout types in place.
- Supports nested formatting (lists, bold, italic, inline code, highlights) and title-only callouts.

### F. Tables (`S08`, `S18`, FAQ)
- **Creation:** `BIU` → Table grid icon, **`⌥⌘T`**, or typing Markdown pipe table syntax (`| Col 1 | Col 2 |` + `|---|---|`).
- **Structure & Alignment:** Top row is always styled bold as the header row. Hovering or focusing a cell reveals a **`⋮`** menu button on the cell's right edge (also accessible via right-click or `Format → Tables`) with: `Add Row`, `Add Column`, `Delete Row`, `Delete Column`, `Align Column (Left / Center / Right)`, and `Copy Table As (Markdown / HTML / CSV)`.
- **Shortcuts:** `^⌘↓` or `^⌘⏎` (Add Row), `^⌘→` or `⇧⌘⏎` (Add Column), `^⌘⌫` (Delete Row), `^⇧⌘⌫` (Delete Column).
- **Rich Cell Content:** Cells support bold, italic, underline, highlight, inline code, links, and WikiLinks (`S18`), but not nested lists, images, or merged cells.

### G. Link Management & Link Previews (`S16`, Blog & FAQ)
- **Creating & Editing (`⌘K` or Style Bar link icon):** Opens the anchored **Edit Link** popover (`Title`, `URL`, `Show Preview` checkbox, `Cancel`, Bear-red `Done`).
  - **Smart Clipboard Detection:** If a URL is on the clipboard when pressing `⌘K`, Bear auto-fills the URL field.
  - **Paste URL Over Selection:** Selecting text and pasting a URL converts the selection directly into a titled link `[selected text](url)`.
  - **Inline Edit Affordance:** Clicking the trailing red pencil (`✎`) on any link reveals `[Title](✎)` and opens the anchored Edit Link popover (`S16`).
  - **Reverting / Unlinking:** Clearing `Title` reverts to a bare URL; clearing `URL` strips the link back to plain text.
- **Link Previews:** Ticking `Show Preview` converts the link into a bordered card (hero image + bold title + domain + lower-right edit pencil `✎`). Right-clicking a card → `Hide Preview` collapses it back to an inline link.

### H. Images, GIFs & File Attachments (`S17`, Blog & FAQ)
- **Insertion:** Style Bar photo/attach button, **`⇧⌘V`** (Insert File), clipboard paste (`⌘V`), or drag-and-drop onto the document caret (`S17`).
- **Image Resizing & Snapping (macOS):** Hovering an inline image reveals a bottom-right drag handle; dragging resizes proportionally and **auto-snaps to align with widths of other images** in the same note.
- **GIFs:** Render inline with a bottom-right `GIF` pill badge and play on click (no auto-play).
- **PDFs & Files:** Toggle between a compact metadata card (`Title` + `PDF · size · date`) and an inline full-page preview via right-click → `Hide Preview` / `Show Preview` (`S17`).

### I. Inline `#Tags`, `[[WikiLinks]]` & `:Emoji` Autocomplete (`S12`, `S20`, FAQ)
- **Tags:** Typing `#` opens the Tag Autocomplete popover filtered by prefix (bolded prefix match). Supports single-word (`#work`), multi-word (`#vacation plans#`), and nested (`#hobby/3D printing#`) tags—including inside headings (`S18`).
- **WikiLinks:** Typing `[[` opens Note Autocomplete; typing `/` lists headings in that note (`[[Alice in wonderland/Chapter 2]]`, or `[[/` for current note); supports display aliases via `[[Note|alias]]`.
- **Emoji (`:alias`):** Typing `:` + letters opens Emoji Autocomplete (`S20`) with emoji glyph, bold-matched alias, and description; arrows + Return inserts.

### J. Footnotes & Blockquotes (`S19`, FAQ)
- **Footnotes (`⇧⌘E` or Style Bar `⋮` → Footnote):** Inserts auto-incremented red superscript reference (`[^1]` → `¹`) inline, creates `[^1]: ` at the bottom of the note, and moves caret there. Clicking the numeral jumps between reference and definition.
- **Blockquotes (`> ` or `⇧⌘T`):** Renders with a theme-colored left vertical accent bar (no forced italics/shading); blank line exits the blockquote.

### K. Info Panel (`S06`), Find & Replace (`S13`), Typewriter Mode (`S14`), Pane Modes (`S04`)
- **Info Panel (`ⓘ`):** Popover (tearable on macOS) with live **Statistics** (`Words`, `Characters`, `Paragraphs`, `Read Time`), clickable **Table of Contents** (H1–H6), and **Backlinks** (Linked/Unlinked mentions).
- **In-Note Find (`⌘F`) / Find & Replace (`⌥⌘F`):** Slide-down bar with yellow active match, soft-blue inactive matches, `⌘G` / `⇧⌘G`, `Replace`, and `All`.
- **Typewriter Mode (`⌃⌘T`):** Vertically centers the active editing line.
- **Pane Modes:** `^1` Editor only, `^2` Note List + Editor, `^3` All 3 panes. Style Bar open/closed state persists across sessions (since v2.4).

---

## 2. Complete macOS Keyboard Shortcuts (Primary Document Screen)

*(Verified from `https://bear.app/faq/mac-keyboard-shortcuts/` and `typewriter-mode/`)*

| Category | Shortcut | Action |
| :--- | :--- | :--- |
| **Headings** | `⌘1` – `⌘6` | Apply/toggle Heading 1–6 |
| **Inline Styles** | `⌘B` / `⌘I` / `⌘U` | Bold / Italic / Underline |
| **Inline Styles** | `⇧⌘U` / `⇧⌘M` | Strikethrough / Highlighter |
| **Inline Styles** | `⌥⌘C` / `^⌘C` | Inline Code / Code Block |
| **Links & Inserts** | `⌘K` / `⌘D` | Insert Link / Wiki Link |
| **Links & Inserts** | `⌥⌘S` / `⇧⌘E` | Line Separator / Footnote |
| **Lists & Blocks** | `⌘L` / `⇧⌘L` | Unordered List / Ordered List |
| **Lists & Blocks** | `⌘T` / `⌘.` | Create Todo / Toggle Todo |
| **Lists & Blocks** | `⇧⌘T` | Blockquote |
| **List Indent** | `⇥` / `⇧⇥` | Indent / Outdent list item |
| **Line Structure** | `⌥⌘→` / `⌥⌘←` | Shift line right / left |
| **Line Structure** | `⌘⌥↑` / `⌘⌥↓` | Move line up / down |
| **Folding** | `⌘'` | Toggle folding at caret |
| **Tables** | `⌥⌘T` | Create Table |
| **Tables** | `^⌘↓` / `^⌘→` | Add Row / Add Column |
| **Tables** | `^⌘⌫` / `^⇧⌘⌫` | Delete Row / Delete Column |
| **Panels & Find** | `⇧⌘I` / `⇧⌘A` / `⇧⌘B` | Toggle Statistics / ToC / Backlinks |
| **Panels & Find** | `⌘F` / `⌥⌘F` | Find / Find & Replace in note |
| **Panels & Find** | `⌘G` / `⇧⌘G` | Next / Previous find match |
| **Focus & Layout** | `^⌘T` | Toggle Typewriter Mode |
| **Focus & Layout** | `^1` / `^2` / `^3` | Editor only / Note List + Editor / All 3 panes |
| **Notes Navigation** | `⌘N` | Create new sample note |
