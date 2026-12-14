# Medium Web Story Editor — UX Behaviors & Interaction Rules

> All behavioral rules below are derived directly from Medium's official Help Center documentation (`help.medium.com/api/v2`), Medium Engineering/Staff blog posts (updated Nov 2026), and recorded Medium editor clips (`C01`–`C03`). Do **not** substitute `super_editor` default behaviors where Medium specifies distinct transitions.

---

## 1. Signature Editor Mechanics

### 1.1 Zero-Chrome Progressive Disclosure
- **No persistent toolbar:** Formatting tools never occupy header or bottom real estate while typing. The dark floating selection toolbar appears **only** when a non-collapsed text range is selected (`S01`, `S03`, `S04`, `C03`).
- **Empty-line `+` trigger:** Moving the caret to any empty paragraph reveals the circular `+` button in the left margin gutter (`S06`). Typing any character immediately hides `+`; deleting all text on the line reveals `+` again.
- **Contextual toolbar pruning:**
  - The **Drop Cap** button is rendered in the floating selection toolbar **only** when the selection includes the start of a standard body paragraph (`S04`, `S05`, `C03`). Mid-paragraph selections (`S01`) and non-paragraph blocks (`S03`, `C03` frame 4) omit the Drop Cap button entirely.
  - **Bold (`B`)** and **Italic (`i`)** buttons remain visible in the toolbar when selecting Titles, Subtitles, Kickers, Headers, Subheaders, or Pull Quotes, but become **visually dimmed (`#616160`) and non-interactive** (`S03`, `C03` frame 4). Hyperlink (`🔗`) stays enabled everywhere.

### 1.2 Positional Kicker / Title / Subtitle State Machine (`S02`, `C01`)
Medium does **not** have separate dedicated Title/Subtitle/Kicker buttons. Instead, **Large `T`** (`⌘+Opt+1`) and **Small `T`** (`⌘+Opt+2`) dynamically resolve their semantic role and typography based on **document position**:
- **New empty draft:** Starts with a `Title` placeholder on line 1 (large serif) and `Tell your story...` placeholder on line 2 (body serif).
- **Line 1 with Large `T`:** Becomes the story **`Title`** (42px serif, left-gutter `Title` guide).
- **Line immediately after `Title` with Small `T`:** Becomes the story **`Subtitle`** (24px muted sans, left-gutter `Subtitle` guide).
- **Creating a `Kicker` above `Title` (`C01` exact observed lifecycle):**
  1. User places caret at index 0 of `Title` and presses `Enter` (inserting a new paragraph at line 1).
  2. **Immediate visual demotion (`C01` frames 2–3):** Because the former `Title` is no longer on line 1, it **immediately demotes** from 42px serif `Title` into 32px bold sans `Header` (`H1`), and the `Subtitle` beneath it demotes into 24px bold sans `Subheader` (`H2`), while the left-gutter `Title`/`Subtitle` guides disappear.
  3. User types kicker text on line 1, selects it, and clicks **Small `T`** (or presses `⌘+Opt+2`).
  4. **Immediate visual promotion (`C01` frame 4):** Line 1 snaps to muted sans **`Kicker`**, line 2 snaps back to 42px serif **`Title`**, line 3 snaps back to muted sans **`Subtitle`**, and all three left-gutter labels (`Kicker`, `Title`, `Subtitle`) reappear alongside the `#E6E6E6` vertical guide.
- **Anywhere else in the story body:** Large `T` = `Header` (`H1`), Small `T` = `Subheader` (`H2`). Clicking an active `T` button again reverts the block to a normal body paragraph.

### 1.3 Live Selection Word Count (`S01`)
- While the caret is collapsed, the top-left header reads `Draft in <Author>  Saved` (`S02`).
- As soon as the user selects any non-empty text span (one word, a paragraph, or `⌘A` for the entire story), the top-left header dynamically swaps to `<N> word` / `<N> words` (`1 word` in `S01`). Collapsing the selection restores `Draft in <Author>  Saved`.

### 1.4 Two-Stage Quote Cycling (`C03`, Help Center `215194537`)
- Clicking `“` (or pressing `⌘+Opt+5` / `Ctrl+Alt+5`) cycles through three states in order:
  1. **1st click → Blockquote:** Italic serif text (`21px`) with a `3px` dark left vertical bar. Supports Bold, Links, and **inverted Italic** (selecting words and pressing `i` turns them upright roman inside the italic quote).
  2. **2nd click → Pull Quote (`C03` frame 4):** Large indented italic serif (`30px`, muted ink, NO left bar). Bold and Italic become disabled (`#616160`); only Hyperlinks remain allowed.
  3. **3rd click → Normal Paragraph:** Reverts to standard body prose.
- Pressing `Enter` inside a quote creates a new line within the quote; pressing `Enter` on an empty line inside a quote (or double-Enter) exits back to a normal paragraph.

### 1.5 Single-Level Lists Only (Help Center `215194537`)
- Medium strictly supports **one level** of bulleted and numbered lists (no Tab-nesting / sub-lists).
- Pressing `Enter` at the end of a non-empty list item creates the next bullet or incremented number.
- Pressing `Enter` on an **empty** list item immediately removes the empty bullet/number and exits list mode into a normal paragraph.
- Numbered lists always start at `1.` and **cannot continue** across section breaks (`· · ·`) or images.

### 1.6 Smart Typography & Inline Shortcuts
- **Em-dash (`--`):** Typing two consecutive hyphens `--` converts immediately into an em-dash `—`.
- **Numeric Superscript (`^`):** Typing `^` immediately followed by digits (`6^7`, `word^5`) converts the digits into Unicode/styled superscript (`6⁷`, `word⁵`). Typing any non-numeric character (space, letter, punctuation) exits superscript mode. Only digits are supported (no alphabetic superscripts).
- **Soft Line Break (`Shift+Enter`):** Inserts a single-spaced line break within the same paragraph (e.g., for poetry or manual footnote stacks) without adding the `29px` paragraph margin.
- **`TK` Editorial Reminder (`S07`):** Typing uppercase `TK` as a standalone token anywhere in a paragraph immediately reveals the amber `TK` badge (`#E7AF0D`) in the left margin gutter beside that paragraph. Removing `TK` clears the badge. Clicking `Publish` while any `TK` remains triggers a confirmation warning before publishing.
- **Drop Caps (`S05`, `C03`):** Toggling Drop Cap enlarges the first letter of the paragraph across 2 lines (`~60px`). Clicking the drop-cap letter directly outlines it in `#0F730D` green, allowing an author to drag-and-drop a custom image onto it to replace the typographic letter (Help Center `215194537`).

### 1.7 Images, Focal Point, Featured Image & Grids (`S08`, `S11`, `S14`)
- **Insertion:** Via `+ → Add an image`, `+ → Add an image from Unsplash`, or drag-and-drop onto the canvas (JPG, JPEG, GIF, PNG up to 25 MB).
- **Selection & Deletion:** Clicking an image highlights it with a `#0F730D` green border and opens the dark floating image toolbar (`S08`). Pressing `Delete` / `Backspace` while selected removes the image.
- **Image Caption:** While an image is selected (or clicking directly beneath it), typing enters centered muted caption text (`14px`, `#6B6B6B`). **Italics are explicitly unsupported** in image captions (Help Center `215679797`). Unsplash inserts auto-populate photographer attribution in the caption.
- **Image Link:** Selecting an image and pressing `⌘K` / `Ctrl+K` opens the link input to make the entire image clickable.
- **Featured Image (`Shift+F`):** Selecting an image and pressing `Shift+F` marks it as the story's featured preview image (also selectable via `... → Change featured image` or inside the Publish preview modal `S13`/`S14`).
- **Focal Point (`Opt+Click` / `Alt+Click`):** Holding `Option`/`Alt` and clicking a spot on an image sets a green focal-point circle indicator used when Medium crops thumbnails.
- **Photo Grids (`S11`):** Uploading multiple image files simultaneously auto-arranges them into horizontal equal-height grid rows sorted alphabetically by filename. Images can be dragged to reorder within/across rows (except Firefox).

### 1.8 Links & Auto-Embeds (`S10`, Help Center `214981378`)
- **Inline Hyperlink:** Select text → click `🔗` or press `⌘K` / `Ctrl+K` → type/paste URL in `Paste or type a link...` → press `Enter`. Links always open in a new tab on published stories. Editing/removing an existing link requires re-selecting the linked text and clicking the active green `🔗` icon to toggle/unlink.
- **Auto-Embed / Link Preview Card:** Pasting any bare `http://` or `https://` URL on an **empty line** and pressing `Enter` converts it into an interactive Embed.ly embed (for supported providers like YouTube, Vimeo, X, GitHub Gist, CodePen, Airtable, embed.fun) OR falls back to a horizontal **Link Preview Card** (`S10`) displaying Open Graph title, 2-line description, domain, and square right thumbnail. Raw HTML embed codes are not supported.

---

## 2. Editing Lifecycle & Syntax Transition Rules

Every auto-converting trigger and interactive element in Medium follows strict WYSIWYG conversion rules — **Medium is NOT a hybrid Markdown editor like Bear or Obsidian**: once a trigger fires, the raw trigger syntax is **immediately consumed and replaced** by rich formatting (it never re-expands when the caret re-enters the block).

| Trigger / Element | Before Trigger (Raw Keystrokes) | Immediately After Trigger (Caret Remains) | When Caret Leaves Line / Span | When Caret Re-enters / Selects |
| --- | --- | --- | --- | --- |
| **Bulleted list (`* ` or `- `)** | User types `*` or `-` at start of empty paragraph (renders as plain serif char). | On `Space`, `* ` / `- ` is **immediately consumed**; line becomes an indented bullet item (`•`) with caret at text start. | Remains a bulleted list item. | Caret enters list item text directly; raw `*`/`-` never reappears. `Backspace` at index 0 converts back to plain paragraph. |
| **Numbered list (`1. `)** | User types `1.` at start of empty paragraph. | On `Space`, `1. ` is **immediately consumed**; line becomes an indented ordered item (`1.`) with caret at text start. | Remains a numbered list item; subsequent `Enter` increments (`2.`, `3.`). | Raw `1.` never reappears as editable text. `Backspace` at index 0 converts back to plain paragraph. |
| **Inline code (`` ` ``)** | Preceded by whitespace or line start, user types `` ` `` (or selects existing text and presses `` ` ``). | On typing `` ` `` at word start (or wrapping selection), backtick is consumed and inline code span (`#F0F0F0` monospace pill, `C02`) activates; typing continues inside the pill. Typing closing `` ` `` (or space after closing backtick) exits the pill. | Remains a `#F0F0F0` monospace pill inside serif prose (`C02`). | Caret enters inside the monospace pill without revealing backticks; deleting all characters removes the pill. |
| **Code block (```` ``` ```` or `⌘+Opt+6` or `+ → { }`)** | User types ```` ``` ```` at start of an empty line. | On the 3rd backtick, ```` ``` ```` is **immediately consumed** and replaced by a `#F9F9F9` code block with `#939393` 1px focus outline, top-left `Auto (<Lang>) ⌄` dropdown, and `#5AA45A` green caret (`S09`, `C02`). Syntax highlighting updates live as code is typed (`Auto (TypeScript) → Auto (Bash) → Auto (JavaScript)`). | Focus outline softens; syntax highlighting stays rendered; `Auto (<Lang>)` selector remains accessible on hover/focus (`S09`). *(Exact unfocused border opacity noted in `unknowns.md`.)* | Clicking inside restores `#939393` focus border and enables `Auto (<Lang>) ⌄` popover (`C02`). Pressing `Enter` inserts newline inside block; pressing `⌘+Enter` or arrowing out moves below block. |
| **Em-dash (`--`)** | User types first `-` (plain hyphen). | On second `-`, `--` is **immediately replaced** with a single em-dash `—`. | Remains `—`. | Behaves as a single Unicode `—` character (`Backspace` deletes the em-dash). |
| **Numeric superscript (`^7`)** | User types `6^` (caret sees literal `^` briefly or waits for digit). | On typing digit `7`, `^7` converts immediately into superscript `⁷` (`6⁷`). Subsequent digits stay superscripted; any non-digit exits superscript mode. | Remains rendered superscript digits. | Clicking into superscript lets user edit/insert digits within the superscript run; `^` never re-expands. |
| **Emoji shortcode (`:star`)** | User types `:` followed by 1+ letters. | Inline emoji autocomplete popover opens below caret listing matching emojis + names. Selecting an entry (or completing `:name:`) replaces shortcode with native emoji character. | Committed as standard Unicode emoji. | Treated as a normal character; `:shortcode:` never re-expands. |
| **User mention (`@name`)** | User types `@` followed by name/handle characters. | Inline user-search popover opens below caret. Clicking/pressing `Enter` replaces `@query` with a green (`#1A8917`) linked user mention token. | Remains green mention link. | Selecting/backspacing acts on the mention token/link; popover does not re-open unless re-typed. |
| **Link paste on blank line (`https://...` + `Enter`)** | User pastes URL on empty paragraph (appears as plain text URL). | On `Enter`, URL is replaced by an Embed.ly interactive embed or a horizontal Link Preview Card (`S10`) and caret moves to a new line below. | Remains rendered embed / preview card. | Clicking card selects the block (green border / delete via `Backspace`); does not revert to raw URL string. |
| **`TK` placeholder** | User types `T` (nothing happens). | On typing `K` (forming standalone `TK`), amber `TK` (`#E7AF0D`) appears immediately in the left gutter (`S07`). | Amber `TK` stays visible in left gutter until edited away. | Editing `TK` to any other string immediately removes the gutter indicator. |
| **Kicker / Title / Subtitle (`C01`)** | Line 1 = serif `Title`, Line 2 = muted `Subtitle`. | Pressing `Enter` at start of `Title` demotes `Title → H1` and `Subtitle → H2`. Formatting line 1 with small `T` promotes line 1 → `Kicker`, line 2 → `Title`, line 3 → `Subtitle` (`C01`). | Semantic hierarchy locks in and drives Story Preview title/subtitle defaults (`S13`). | Focusing any of the 3 top lines displays left-gutter `Kicker`/`Title`/`Subtitle` labels and `#E6E6E6` vertical guide (`S02`, `C01`). |
| **Section separator (`⌘+Enter` or `+ → Add a new part`)** | Empty paragraph or end of paragraph. | Inserts centered `·  ·  ·` divider block and places caret on a fresh paragraph below. | Remains centered three-dot separator. | Clicking selects divider (can delete with `Backspace`); resets numbered list counters below it. |

---

## 3. Keyboard Shortcuts Table (Verified Official Web Desktop)

Source: Medium Help Center article `214672207` (*Editor keyboard shortcuts*, updated Nov 2026) and `215194537` (*Using the story editor*).

| Action | macOS | Windows / Linux | Notes |
| --- | --- | --- | --- |
| **Show shortcuts help bar** | `⌘ + ?` (`⌘ + Shift + /`) | `Ctrl + ?` (`Ctrl + Shift + /`) | Toggles bottom keyboard shortcut cheat-sheet |
| **Bold** | `⌘ + B` | `Ctrl + B` | Disabled on Headings & Pull Quotes |
| **Italic** | `⌘ + I` | `Ctrl + I` | Disabled on Headings, Pull Quotes & Image Captions; inverts inside Blockquotes |
| **Add / Edit Hyperlink** | `⌘ + K` | `Ctrl + K` | Works on selected text OR selected image |
| **Header (Large `T` / Title)** | `⌘ + Opt + 1` | `Ctrl + Alt + 1` | Title if on line 1; Header elsewhere |
| **Subheader (Small `T` / Subtitle / Kicker)** | `⌘ + Opt + 2` | `Ctrl + Alt + 2` | Kicker above Title; Subtitle below Title; Subheader elsewhere |
| **Quote (Blockquote / Pull Quote)** | `⌘ + Opt + 5` | `Ctrl + Alt + 5` | Cycles Normal → Blockquote → Pull Quote → Normal |
| **Code Block** | `⌘ + Opt + 6` or ```` ``` ```` | `Ctrl + Alt + 6` or ```` ``` ```` | Triple backtick on empty line also triggers |
| **Inline Code** | `` ` `` | `` ` `` | Wrap selected text with `` ` ``, or type `` ` `` after space/line-start |
| **Section Separator (`· · ·`)** | `⌘ + Enter` | `Ctrl + Enter` | Inserts new part divider |
| **Soft Line Break** | `Shift + Enter` | `Shift + Enter` | Single-spaced break inside same paragraph |
| **Bulleted List** | `*` + `Space` (or `-` + `Space`) | `*` + `Space` (or `-` + `Space`) | Single-level only |
| **Numbered List** | `1.` + `Space` | `1.` + `Space` | Single-level only |
| **Mention a User** | `@username` or `@name` | `@username` or `@name` | Opens inline mention popover |
| **Emoji Picker** | `:emoji_name` | `:emoji_name` | Web only |
| **Numeric Superscript** | `^` + digits (e.g. `6^7`) | `^` + digits (e.g. `6^7`) | Web only; numbers only |
| **Em-dash** | `--` | `--` | Auto-converts immediately to `—` |
| **Set Featured Image** | `Shift + F` | `Shift + F` | While an image is selected |
| **Set Image Focal Point** | `Opt + Click` | `Alt + Click` | Click target point on an image |
| **Delete Selected Image** | `Delete` / `Backspace` | `Backspace` / `Delete` | While image has green selection border |
| **Undo / Redo** | `⌘ + Z` / `⌘ + Shift + Z` | `Ctrl + Z` / `Ctrl + Y` | Standard editor undo stack |
| **Select All (Story Word Count)** | `⌘ + A` | `Ctrl + A` | Reveals total story word count in top-left header (`S01`) |
