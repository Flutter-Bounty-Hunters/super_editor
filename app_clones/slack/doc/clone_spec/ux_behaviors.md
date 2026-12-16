# Slack for Desktop — UX Behaviors & Interaction Rules

Every editing rule, live-formatting transition, and shortcut below is grounded strictly in Slack desktop documentation (`202288908`, `201374536`, `205240127`, `202931348`, `115000769927`, `204145658`) and live 2026 visual captures (`S01`–`S16`, `C01`–`C03`).

---

## 1. Signature Editor Mechanics

1. **Enter vs. Shift+Enter Sending Model (Core Chat UX):**
   - Pressing **`Enter`** in an active message composer (when not inside a code block, open autocomplete popover, or list continuation edge case) **immediately sends** the message to the active channel or thread, clears the composer, and scrolls the feed to the bottom (`C02`).
   - Pressing **`Shift+Enter`** inserts a soft/hard new line inside the composer without sending.
   - Inside a **Code Block**, `Enter` inserts a new line inside the code block; pressing `Enter` three times (or `Shift+Enter` / arrowing out / clicking below) exits the code block; `⌘+Enter` sends immediately.
   - Inside a **Bulleted or Numbered List**, `Enter` on a non-empty list item creates the next list item (`•` / `2.`); `Enter` on an **empty** list item exits the list back to a normal paragraph instead of sending (`S05`).
   - Inside a **Blockquote**, `Enter` continues the quote; `Enter` on an empty quote line exits the blockquote back to a normal paragraph.
   - When an **Autocomplete Popover** (`@`, `#`, `:`, `/`) is open, `Up`/`Down` moves the blue selection highlight, `Enter` or `Tab` commits the selected item, and `Esc` dismisses the popover without sending (`S10`, `S11`, `C02`).
2. **Dual Formatting Modes (WYSIWYG Default vs. Markup Mode):**
   - **Default WYSIWYG Mode (`S03`, `S05`):** Formatting applies live in the composer via toolbar buttons, keyboard shortcuts, and live markdown-style inline triggers (`*bold*`, `**bold**`, `_italic_`, `~strike~`, `` `code` ``, ```` ``` ````, `> `, `* `, `- `, `1. `, `# `, `## `, `### `). Delimiters are consumed on trigger and replaced by styled rich text immediately.
   - **Show/Hide Formatting Toolbar (`Aa`):** Clicking `Aa` toggles the formatting toolbar (`S03`, `S04`, `C01`). Selecting text in the composer can also reveal/enable active formatting toggles.
   - **Markup Mode (`S04`):** When `Format messages with markup` is toggled in Preferences, the toolbar and `Aa` button hide, raw syntax stays visible in the composer, and formatting is parsed on send.
3. **Inline Message Editing & Unsend:**
   - Pressing **`Up Arrow`** in an empty composer immediately enters **inline edit mode** on the user's most recent sent message in that channel (or clicking `Edit message` from `⋮` `S07`).
   - Inline edit replaces the message body in-place with a bordered rich-text composer (`Cancel` and green `Save Changes` buttons, `Esc` cancels, `Enter` saves) and appends a muted `(edited)` tag to the message.
   - Pressing `⌘Z` immediately after sending (in desktop Slack) can offer Unsend; deleting via `⋮ → Delete message...` (`S07`) removes the message cleanly.
4. **Threads & "Also send to #channel":**
   - Clicking `Reply in thread` (`S07`) or `N replies` (`S01`) opens the right-hand Thread side panel (`S08`, `S09`).
   - Replying in the Thread composer appends to the thread and updates the parent message's `N replies` avatar stack & count in real time (`S01`, `S09`).
   - Checking **`Also send to #<channel>`** (`S09`) posts the reply both in the thread AND as a broadcast message in the main channel referencing the thread.
5. **Mentions, Channels, Emoji & Slash Autocomplete:**
   - Typing `@` opens the `@mention` popover (`S10`, `C02`), filtering teammates plus `@channel`, `@here`, `@everyone`. Selecting inserts an atomic styled mention chip (`#E5F7FD` pill, `#1264A3` text, or `#FFFAE0` for self-mentions `S14`) followed by a space.
   - Typing `#` opens the `#channel` popover, inserting a styled `#channel-name` link pill (`S06`).
   - Typing `:query` (≥2 chars) opens the `:emoji:` popover with yellow match highlighting (`S11`); selecting or typing closing `:` replaces the shortcode with the Unicode emoji.
   - Typing `/` at the start of an empty composer opens the **Slash Commands** popover (e.g., `/shrug`, `/topic`, `/status`, `/dnd`, `/remind`, `/collapse`, `/expand`, `/table`, `/darkmode`).
6. **Paste Intelligence (Links, Markdown & Tables):**
   - **Paste URL over Selected Text (`⌘V`):** Highlighting text and pasting an `http(s)://` URL directly turns the selection into a hyperlink without overwriting the label text!
   - **Paste Markdown Pipe Table / TSV (`S13`):** Pasting a Markdown pipe table or tab-separated spreadsheet rows converts it into a native **Table attachment chip** inside the composer, which renders as a real bordered Slack table when sent (`S13`).
   - **URL Auto-Unfurling (`S12`):** Sending a message containing a recognized URL automatically renders a collapsible link preview card beneath the message (dismissible via hover `×`).
7. **Reactions, Pinning, Saving & Drafts:**
   - Hovering a message reveals the floating action bar (`S07`, `S11`, `C03`). Clicking an existing reaction pill toggles the current user's vote (+1 / -1, toggling blue active border `C03`); clicking `☺+` opens the Emoji Picker (`S11`).
   - Unsent composer text is preserved per channel as a **Draft**, surfaced via the sidebar `Drafts & sent` view (`S01`) and the Dec 2026 composer `Drafts` (`✎`) button (`S03`).

---

## 2. Editing Lifecycle & Syntax Transition Rules

| Trigger / Feature | Before Trigger | Immediately After Trigger (Caret on Span/Line) | When Caret Leaves Span/Line | When Caret Re-enters / Backspace / Exit |
| :--- | :--- | :--- | :--- | :--- |
| **Bold (`*text*` or `**text**`)** | Raw `*text*` typed in composer | Closing `*` consumes both delimiters immediately; `text` renders bold (`w700`); typing after space continues plain text (`S05`, `S06`) | Remains bold; no hidden markdown characters shown | Caret inside bold span lights up `B` pill (`#EAEAEA`, `S03`); `⌘B` toggles off |
| **Italic (`_text_`)** | Raw `_text_` typed | Closing `_` consumes delimiters immediately; `text` renders italic | Remains italic | Caret inside lights up `I` pill; `⌘I` toggles off |
| **Strikethrough (`~text~`)** | Raw `~text~` typed *(note: `~~text~~` stays literal on typing)* | Closing `~` consumes delimiters immediately; `text` renders with line-through (`S05`) | Remains struck through | Caret inside lights up `S` pill; `⌘⇧X` toggles off |
| **Inline Code (`` `code` ``)** | Raw `` `code` `` typed | Closing backtick consumes both backticks; text renders in `#C01343` monospace inside `#F6F6F6` bordered pill (`S05`) | Remains inline code pill; typing after right-arrowing past pill resumes normal text | Caret inside lights up `</>` pill; `Backspace` deletes last char inside pill until empty, then exits code span |
| **Code Block (` ``` `)** | Typing three backticks ```` ``` ```` (plus space or Enter) | Delimiters vanish; paragraph converts into full-width `#F8F8F8` bordered monospace code block (`S05`) | Remains code block | `Enter` inserts newline inside block; `Backspace` on empty code block converts back to normal paragraph; `⌘⇧⌥C` toggles |
| **Blockquote (`> `)** | Typing `>` + `Space` at line start | `> ` vanishes; line converts into indented blockquote with `4 px` `#DDDDDD` left vertical bar (`S05`) | Remains blockquote | `Enter` continues blockquote; `Enter` or `Backspace` on empty blockquote line exits to normal paragraph |
| **Bulleted List (`* ` or `- `)** | Typing `*` or `-` + `Space` at line start | Marker converts immediately into solid bullet `•` (`S05`, `S06`) | Remains list item | `Tab` indents to Level 1 hollow circle `○` (`S06`); `Shift+Tab` outdents; `Enter` on empty item or `Backspace` at start exits list |
| **Numbered List (`1. `)** | Typing `1.` + `Space` at line start | Converts immediately into ordered list item `1.` (`S05`) | Remains numbered list; subsequent items auto-increment (`2.`, `3.`) | `Tab` indents; `Shift+Tab` outdents; `Enter` on empty item exits list |
| **Heading (`# `, `## `, `### ` or `¶ ⌄`)** | Typing `#` / `##` / `###` + `Space` or picking from `¶ ⌄` | Hashes vanish; line renders as bold Big (`22 px`), Medium (`18 px`), or Small (`15 px`) heading (`S03`, `S14`) | Remains heading block | `Enter` at end starts a normal paragraph below; `Backspace` at start of empty heading reverts to normal paragraph |
| **Hyperlink (`⌘⇧U` / paste URL)** | Selected text or caret | `⌘⇧U` opens `Add link` modal (`Text` + `Link`, `Save`); pasting URL over selection instantly links it in `#1264A3` (`S05`) | Renders blue clickable link | Clicking link in composer opens Edit/Remove link tooltip; typing after space continues plain text |
| **Mention (`@name`) / Channel (`#chan`)** | Typing `@` or `#` | Floating autocomplete popover appears immediately above composer (`S10`, `C02`) | Selecting item replaces `@query` with atomic `#E5F7FD` pill + trailing space (`C02`) | `Backspace` immediately after pill selects/deletes the entire atomic mention token cleanly |
| **Emoji Shortcode (`:word`)** | Typing `:` + ≥2 chars | Floating `:emoji:` popover appears with yellow highlight (`S11`) | Selecting or typing closing `:` replaces shortcode with emoji glyph | `Backspace` deletes emoji as single grapheme cluster |
| **Inline Hex Swatch (`#RRGGBB`)** | Typing `#EF4444` in message | On render in feed (and optionally live preview), renders `12×12 px` colored rounded square swatch adjacent to hex code (`S14`) | Swatch persists next to hex token | Editing hex code updates/removes swatch dynamically |

---

## 3. Keyboard Shortcuts Table (macOS Desktop)

Verified against Slack Help Center (`201374536-Slack-keyboard-shortcuts`) and `S07`:

| Category | Action | macOS Shortcut |
| :--- | :--- | :--- |
| **Formatting** | Bold | `⌘ B` |
| **Formatting** | Italic | `⌘ I` |
| **Formatting** | Underline | `⌘ U` |
| **Formatting** | Strikethrough | `⌘ ⇧ X` |
| **Formatting** | Hyperlink (`Add link` modal) | `⌘ ⇧ U` |
| **Formatting** | Paste URL as hyperlink onto selection | `⌘ V` (when clipboard is URL) |
| **Formatting** | Blockquote | `⌘ ⇧ 9` |
| **Formatting** | Inline code | `⌘ ⇧ C` |
| **Formatting** | Code block | `⌘ ⌥ ⇧ C` |
| **Formatting** | Ordered (numbered) list | `⌘ ⇧ 7` |
| **Formatting** | Bulleted list | `⌘ ⇧ 8` |
| **Formatting** | Apply Markdown formatting (e.g. `[text](url)`) | `⌘ ⇧ F` |
| **Formatting** | Indent / outdent list item | `Tab` / `⇧ Tab` |
| **Composer** | Send message | `Enter` |
| **Composer** | Insert new line | `⇧ Enter` |
| **Composer** | Convert composer text to Code Snippet | `⌘ ⇧ Enter` |
| **Composer** | Edit last message sent in channel | `↑` (in empty composer) |
| **Composer** | Undo / Redo | `⌘ Z` / `⌘ ⇧ Z` |
| **Navigation** | Quick Switcher / Jump to conversation | `⌘ K` or `⌘ G` |
| **Navigation** | Search in current conversation | `⌘ F` |
| **Navigation** | Previous / Next channel | `⌥ ↑` / `⌥ ↓` |
| **Navigation** | Mark channel read / Mark all read | `Esc` / `⇧ Esc` |
| **Navigation** | Open Keyboard Shortcuts reference | `⌘ /` |
| **Message Actions** | Save message / Pin / Copy link (when focused/menu open) | `A` / `P` / `L` (`S07`) |
