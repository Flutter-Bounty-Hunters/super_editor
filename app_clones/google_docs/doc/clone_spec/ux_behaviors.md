# Google Docs (Web Desktop) UX & Interaction Behaviors

> Derived strictly from official Google Docs Help Center documentation (22 articles harvested), Google Workspace Updates announcements (2023–2026), and direct frame-by-frame observation of `S01`–`S16` and `C01`–`C04`.

---

## 1. Signature Editor Mechanics

### 1.1 Dual Layout Modes: Pages vs. Pageless (`File > Page setup`)
- **Pages Mode (Default):** Documents render on discrete white sheets (`8.5"×11"` US Letter default, `1"` margins) centered over `#FAFCFD` canvas (`S01`, `S10`). Supports Headers, Footers, Page Numbers, Watermarks, Columns, Footnotes, Page Breaks, Vertical Ruler, and Left-Margin Line Numbers (`S16`).
- **Pageless Mode:** Switches canvas to continuous `#FFFFFF` (`S02`, `S03`, `S14`, `S15`). Unlocks **Cover Images** at top of document, **Collapsible Headings** (`C03`), configurable readable text width (`View > Text width`: Narrow / Medium / Wide), and wide horizontally scrollable tables/images without page clipping. Page-only features (headers, footers, page numbers, watermarks, line numbers) are hidden while in Pageless mode.

### 1.2 Persistent M3 Formatting Toolbar & Focus Mode
- Unlike minimalist floating-only editors, Google Docs keeps the **M3 Pill Formatting Toolbar** permanently anchored above the ruler (`S01`, `S02`).
- Toolbar controls reflect live caret/selection attributes instantaneously (Active style name, font family, font size, Bold/Italic/Underline toggles, text/highlight color bar, alignment icon, list toggles).
- Clicking the far-right **`^` (Hide the menus)** chevron (or pressing `Ctrl+Shift+F`) collapses the 64px top Title + Menu bar while leaving the Pill Toolbar visible for distraction-free writing; clicking `v` restores the header (`S02`).
- **Tool Finder (`Option+/` on macOS, `Alt+/` on Windows/ChromeOS):** Clicking the magnifying glass at the far left of the toolbar opens a command palette searching every menu command, recent actions, and document tools.

### 1.3 Document Tabs & Nested Subtabs (`S03`, `C01`)
- Every document starts with `Tab 1` (tabs sidebar auto-hides when only 1 tab exists unless opened via the left outline toggle).
- Clicking `+` in the left panel creates a new tab (`Tab N`), focuses its title inline for immediate renaming, and opens the tab's blank canvas (`C01`).
- Up to **3 nesting levels** (Tab → Subtab → Sub-subtab) and up to 100 tabs per document.
- Users can drag-and-drop tabs to reorder or nest under another tab (`C01`), assign an emoji icon via the tab emoji picker (`C01`), duplicate, copy link to tab, or delete via the `⋮` tab menu.
- Each tab maintains its own independent body content and Document Outline (headings list).

### 1.4 Inline `@` Menu, Smart Chips & Building Blocks (`S08`, `S09`, `C02`)
- Typing `@` anywhere in body text or clicking the subtle `@` icon that appears beside the caret on an empty line opens the inline **`Search menu`** popover (`S08`, `C02`).
- Continuing to type after `@` filters People, Smart Chips, Building Blocks, Files, and Headings in real time (`@date`, `@dropdown`, `@code`, `@table`, `@meeting`).
- **Smart Chips** behave as **atomic inline objects**: arrowing left/right steps over the entire pill in one keypress; pressing Backspace immediately after a chip deletes the whole chip; clicking a chip opens its contextual popover:
  - **Dropdown chip (`S09`):** Click opens option menu to switch status (e.g., `Not started` → `In progress` → `Blocked` → `Approved`) or click `Add / Edit options` to customize labels and colors.
  - **Date chip (`S03`, `S15`):** Click opens mini calendar picker and date format selector.
  - **People chip (`S09`, `C02`):** Hover reveals contact card (name, email, avatar).
  - **File / Third-party Link chip (`S09`, `S12`):** Hover reveals rich preview card with Open/Copy/Switch-to-URL actions.
  - **Placeholder chip (`S09`):** Clicking opens picker to bind a concrete Person, File, Date, or Dropdown in place.

### 1.5 Lists, Checklists & Collapsible Headings (`S15`, `C03`)
- **Lists:** `Tab` indents a list item (advancing marker style `● → ○ → ■` or `1. → a. → i.`); `Shift+Tab` outdents. Pressing `Enter` on an empty list item exits the list to Normal text. `Shift+Enter` inserts a soft line break inside the same list item.
- **Checklists (`S15`, `C03`):** Clicking a checkbox toggles completion. Default checklist preset strikes through and mutes completed text; second toolbar preset (`Checklist ▾`) checks the box without strikethrough.
- **Collapsible Headings (Pageless mode — `S15`, `C03`):** Hovering any Heading (`H1`–`H6`) reveals a circular chevron (`v`) in the left gutter. Clicking it collapses all content beneath that heading until the next heading of equal or higher rank, rotating the chevron to `>` (which stays persistently visible while collapsed so the user knows content is hidden). Right-clicking a heading also exposes `Collapse/Expand all headings of the same style`.

### 1.6 Tables & Table Properties (`S06`, `S09`, `S10`)
- Inserted via `Insert > Table > grid picker (up to 20×20)` or `@table` or via Building Blocks (`Product roadmap`, `Review tracker`, `Project assets`).
- **Cell Navigation:** `Tab` moves to next cell (and inserts a new row when pressed in the bottom-right cell); `Shift+Tab` moves to previous cell.
- **Direct Manipulation:** Hovering column/row borders shows resize cursor for column widths and minimum row heights. Hovering the left edge of a row or top edge of a column reveals drag-to-reorder grip dots and `+` quick-insert row/column buttons.
- **Table Properties Sidebar (`S10`):** Opened via right-click `Table properties` or toolbar overflow. Provides accordion controls for `Quick layouts`, `Table` alignment, `Column` width, `Row` minimum height & `Pin header row` (repeats header across page breaks), `Cell` vertical alignment/padding, and `Color` (border color/width & cell background fill).

### 1.7 Comments, Emoji Reactions & Suggesting Mode (`S01`, `S02`, `S05`, `C04`)
- **Adding a Comment (`⌘+Option+M` / `Ctrl+Alt+M`):** Selecting text reveals the right-edge floating action pill (`Add comment`, `Add emoji reaction`, `Suggest edits` — `S05`). Clicking `Add comment` highlights the anchor span in `#FFCA34` and opens a white elevated card in the right margin with an input field (`Comment or add others with @`), `Comment` primary blue button, and `Cancel`.
- **Selecting & Minimizing Comments (`C04`):** Clicking any margin card or highlighted span elevates that card to `#FFFFFF`, shifts it slightly left, and intensifies its text highlight from `#FFF0D1` to `#FFCA34`. Hovering the margin reveals `Minimize comments` (collapsing cards to avatar bubbles).
- **Comments Sidebar (`S05`, `C04`):** Clicking the top-bar comment icon (`💬`) opens the right Comments drawer with `All comments` | `For you` tabs, `All types ▾` (For you / Open / Resolved) and `All tabs ▾` filters, and search.
- **Suggesting Mode (`S05`):** Switching the right-hand mode selector to `Suggesting` highlights the toolbar pill in `#D3E3FD`. Typing inserts green (`#006F21`) text; deleting strikes through text in green (`#006F21`) without removing it; formatting changes record a suggestion card in the right margin. Each suggestion card provides one-click **Accept (`✓`)** (commits change cleanly) and **Reject (`×`)** (reverts change).

### 1.8 Ruler Margin & Indent Dragging (`S02`, `S10`)
- Dragging the top blue rectangle on the horizontal ruler adjusts the **First Line Indent** of the active paragraph(s).
- Dragging the downward blue triangle adjusts **Left Indent** (moving the First Line rectangle together with it).
- Dragging the right blue triangle adjusts **Right Indent**.
- Clicking empty ruler track inserts a **Left / Center / Right Tab Stop** marker.

---

## 2. Editing Lifecycle & Syntax Transition Rules

> Note: Google Docs uses **immediate WYSIWYG conversion** (not hybrid raw-delimiter reveal like Obsidian/Bear). Once a Markdown trigger fires (when `Tools > Preferences > Automatically detect Markdown` is enabled — on by default), syntax characters are immediately consumed and converted into real rich-text formatting/blocks. Pressing `⌘Z` / `Ctrl+Z` immediately after auto-conversion undoes the conversion and restores the raw Markdown characters.

### 2.1 Headings (`# `, `## ` ... `###### `)
- **Before trigger:** User types `#`, `##`, ..., `######` at the start of an empty paragraph; characters render as plain Normal text (`11pt` Arial).
- **Immediately after trigger (`Space`):** The `#` characters and trailing space are **immediately removed**; the paragraph's block style switches to `Heading 1`–`Heading 6`, toolbar Styles dropdown updates to `Heading N`, and caret scales to the heading's font size (`20pt` for H1, `16pt` for H2, etc.).
- **When caret leaves the line:** Heading formatting remains permanently applied; no raw `#` markers exist. Pressing `Enter` at the end of a Heading creates a new paragraph reset to `Normal text`.
- **When caret re-enters the line:** Renders purely as formatted heading; toolbar displays `Heading N`. No Markdown delimiters re-appear. Backspacing at offset 0 of an empty heading resets it to `Normal text` (or merges with previous paragraph).

### 2.2 Inline Markdown Formatting (`**bold**`, `*italic*`, `~~strike~~`, `[text](url)`, `` `code` ``)
- **Before trigger:** Raw markers (`**word*`, `*word`, `~~word~`, `[label](https://...)`) render as plain text while typing.
- **Immediately after closing delimiter (`**`, `*`, `~~`, `)`):** Closing delimiter triggers immediate conversion: delimiters are stripped, enclosed text becomes styled Bold / Italic / Strikethrough / Hyperlink (`#1155CC` underlined), and the caret moves immediately after the styled span with formatting turned off for subsequent plain text. *(Note: Inline backtick `` `code` `` converts to monospace green span in `.MD` mode `S06`; standard Docs `.gdoc` supports Markdown paste/import for inline code and `Code block` via ```` ``` ```` or `@code`.)*
- **When caret leaves the span:** Styled formatting persists cleanly.
- **When caret re-enters or selects the span:** Raw Markdown markers NEVER re-appear. Toolbar buttons (`B`, `I`, etc.) highlight active (`#D3E3FD`). Clicking a hyperlink opens the floating Link Preview/Edit card (`S12`).

### 2.3 Lists & Checklists (`- `, `* `, `1. `, `[] `)
- **Before trigger:** User types `-`, `*`, `1.`, or `[]` at line start as plain text.
- **Immediately after trigger (`Space`):** Raw prefix is consumed and paragraph converts into a Bulleted List, Numbered List, or Interactive Checklist (`S15`). Caret sits at offset 0 of the list item with hanging indent applied (`36pt`).
- **When caret leaves the line (`Enter`):** Creates a sibling list/checklist item at the same indent level. Pressing `Enter` on an empty item outdents one level (or exits to Normal text if at level 0).
- **When caret re-enters:** Toolbar highlights active list/checklist icon; Backspace at offset 0 removes the bullet/checkbox while preserving text on the line.

### 2.4 Code Blocks (`@code` or `Insert > Building blocks > Code blocks` or ```` ``` ````)
- **Before trigger:** User opens `@code` menu (or types triple backticks + `Enter` in Markdown-enabled docs).
- **Immediately after trigger:** Inserts a full-width `#EEF1F2` rounded Code Block container (`S11`) with language dropdown (`Unset` / selected language) at top-left, copy icon at top-right, and caret placed inside line 1 in monospace font.
- **While caret is inside:** `Enter` inserts newlines inside the code block; `Tab` indents code; syntax highlighting updates automatically based on selected language (`C/C++`, `Java`, `JavaScript`, `Python`, `Dart`, `HTML`, `CSS`, `Go`, `JSON`, `Kotlin`, `PHP`, `Rust`, `SQL`, `Swift`, `TypeScript`, etc.).
- **When caret leaves:** Click below the code block (or press Down Arrow from the last line) to move into a normal paragraph below. Code block stays rendered with its subtle header bar.
- **When caret re-enters:** Clicking inside focuses monospace editing; clicking the language label opens the scrollable language dropdown (`S11`).

### 2.5 Hyperlinks (`⌘K` / `Ctrl+K`, Paste URL, or Auto-link on Space)
- **Before trigger:** Either user selects text and presses `⌘K` (or clicks toolbar `🔗`), OR types/pastes a URL (`https://example.com`).
- **Immediately after trigger:**
  - Via `⌘K`: Link popover opens directly below selection (`S12`) with URL search input focused (`#004BE5` border). Pressing `Enter` or clicking `Apply` closes the popover and styles text `#1155CC` underlined.
  - Via typing URL + `Space`/`Enter`: Auto-converts to blue underlined link. If URL is a supported Google Drive / YouTube / Maps / Figma / Jira / Confluence URL, a transient floating prompt `Press Tab to replace with chip` appears briefly; pressing `Tab` converts the link into an inline Smart Chip (`S12`).
- **When caret leaves:** Renders as `#1155CC` underlined link (or Smart Chip pill).
- **When caret re-enters / clicks link:** Opens floating Link Preview card below the link with quick actions (`Copy`, `Edit`, `Remove`, and `Chip / Link` toggle when applicable) without navigating away until the preview title/URL itself is clicked.

### 2.6 Inline `@` Search Menu (`@`)
- **Before trigger:** Caret on an empty line shows a faint inline `@` hint icon (`C02`), or user types `@` anywhere in text.
- **Immediately after trigger:** Caret renders inside italic ghost prompt `Search menu` while the categorized autocomplete popover opens beneath (`S08`, `C02`). Up/Down arrows navigate options; typing filters list live; `Escape` or `Space` (with no match) dismisses the popover leaving literal `@`.
- **On selection (`Enter` or click):** `@query` is replaced with the selected Smart Chip pill, Building Block table, or page element, and caret lands immediately after the inserted chip (`C02`).

### 2.7 Horizontal Rule (`---` + `Enter` or `Insert > Horizontal line`)
- **Before trigger:** Plain text `---` on an empty line (or menu command).
- **Immediately after trigger:** Inserts a full-width `1px #CCCCCC` horizontal divider block and places the caret on a new Normal paragraph directly underneath.
- **When caret re-enters / deletes:** Backspace at offset 0 of the following paragraph deletes the horizontal line.

---

## 3. Keyboard Shortcuts Table

Verified from official Google Docs Help Center & `S07`:

| Action | macOS Shortcut | Windows / Linux Shortcut |
| --- | --- | --- |
| **Bold** | `⌘ + B` | `Ctrl + B` |
| **Italic** | `⌘ + I` | `Ctrl + I` |
| **Underline** | `⌘ + U` | `Ctrl + U` |
| **Strikethrough** | `⌘ + Shift + X` | `Alt + Shift + 5` |
| **Superscript** | `⌘ + .` | `Ctrl + .` |
| **Subscript** | `⌘ + ,` | `Ctrl + ,` |
| **Clear formatting** | `⌘ + \` | `Ctrl + \` |
| **Increase / Decrease font size** | `⌘ + Shift + .` / `⌘ + Shift + ,` | `Ctrl + Shift + .` / `Ctrl + Shift + ,` |
| **Normal text** | `⌘ + Option + 0` | `Ctrl + Alt + 0` |
| **Heading 1 – 6** | `⌘ + Option + 1` … `6` | `Ctrl + Alt + 1` … `6` |
| **Align Left / Center / Right / Justify** | `⌘ + Shift + L` / `E` / `R` / `J` | `Ctrl + Shift + L` / `E` / `R` / `J` |
| **Numbered list** | `⌘ + Shift + 7` | `Ctrl + Shift + 7` |
| **Bulleted list** | `⌘ + Shift + 8` | `Ctrl + Shift + 8` |
| **Checklist** | `⌘ + Shift + 9` | `Ctrl + Shift + 9` |
| **Increase / Decrease indent** | `⌘ + ]` / `⌘ + [` (or `Tab`/`Shift+Tab` in lists) | `Ctrl + ]` / `Ctrl + [` |
| **Insert / Edit Link** | `⌘ + K` | `Ctrl + K` |
| **Insert Comment** | `⌘ + Option + M` | `Ctrl + Alt + M` |
| **Insert Footnote** | `⌘ + Option + F` | `Ctrl + Alt + F` |
| **Insert Page Break** | `⌘ + Enter` | `Ctrl + Enter` |
| **Copy / Paste formatting (Paint format)** | `⌘ + Option + C` / `⌘ + Option + V` | `Ctrl + Alt + C` / `Ctrl + Alt + V` |
| **Paste without formatting** | `⌘ + Shift + V` | `Ctrl + Shift + V` |
| **Find / Find & Replace** | `⌘ + F` / `⌘ + Shift + H` | `Ctrl + F` / `Ctrl + H` |
| **Word count dialog** | `⌘ + Shift + C` | `Ctrl + Shift + C` |
| **Tool finder (Search menus)** | `Option + /` | `Alt + /` |
| **Switch to Editing / Suggesting / Viewing** | `⌘ + Option + Shift + Z` / `X` / `C` | `Ctrl + Alt + Shift + Z` / `X` / `C` |
| **Show / Hide Non-printing characters** | `⌘ + Shift + P` | `Ctrl + Shift + P` |
| **Toggle Outline / Tabs sidebar** | `⌘ + Option + A` then `H` | `Ctrl + Alt + A` then `H` |
| **Undo / Redo** | `⌘ + Z` / `⌘ + Shift + Z` (or `⌘ + Y`) | `Ctrl + Z` / `Ctrl + Y` |
