# Google Antigravity App (v2.41.1) — UX Behaviors & Interaction Rules

Every interaction rule below is derived from official Antigravity App documentation (`at-mentions`, `side-panel`, `implementation-plan`, `walkthrough`, `review-changes`, `slash-commands`, `search`, `cheatsheet`, `btw`) and vetted screenshots/clips (`S01`–`S21`, `C01`).

---

## 1. Signature Editor Mechanics

1. **Dual `SuperEditor` Surface Model:**
   - **Prompt Composer (`SuperEditor`):** Supports rich multi-line prompting (`Enter` sends, `⇧Enter` inserts newline), fuzzy `@` context mentions inserted as **borderless inline tokens inside the text flow** (`S07`), leading `/` slash commands inserted as **borderless inline tokens inside the text flow** (`S03`, `S21`, chaining supported e.g. `plan` `grill-me`), live Markdown formatting (inline code, bold/italic, fenced code blocks, lists), plus a **separate docked header/context strip** strictly for pending artifact comments (`S10`, `S11`), quoted selections, and attached files/images.
   - **Artifact Document Surface (`SuperEditor`):** Renders agent-authored Markdown artifacts (`Implementation Plan`, `Walkthrough`, `.md` files) with rich custom components (file badges, syntax/diff code blocks, GitHub-style alerts, tables, embedded screenshots with captions, horizontal dividers) AND supports **live text selection -> floating `Comment c` / `Quote ⌘L` popover**, **Google Docs–style anchored inline comment threads**, optional direct editing / raw-preview toggle, and `⌘F` find-in-document.

2. **`@` Context Mentions & Quoting (`S06`, `S07`, docs: `at-mentions`):**
   - Typing `@` in the composer (or clicking `+` Add Context → Mentions) opens the mention popover directly above the box.
   - **Bare `@`** lists **only** the `Browse` category (`Rules`, `Conversation`) — it does not dump all project files until query characters are typed.
   - Typing characters after `@` fuzzy-matches across `Browse`, `Plugins`, `Files` (workspace files & folders), and current-conversation artifacts (e.g., `@ru` highlights `ru` in `#2F71E3` inside `rules/`, `rules.json`, `routes/`). Subagents do **not** appear in the App `@` menu (CLI-only).
   - **Scoped sub-menus:** Choosing `Rules` or typing `@rules:` lists all workspace and global rules (including `manual`-trigger rules) with name and text preview; selecting injects the rule's full text into the turn. Choosing `Conversation` or typing `@conversation:` lists recent conversations and searches **by title and message content** (e.g., `@conversation:rate limiter`). Mentioning a file/folder passes its path (does not inline file contents).
   - `↑` / `↓` navigates rows; `Enter` or `Tab` (or click) replaces `@query` **in-place inside the `SuperEditor` text flow** with an **atomic, borderless inline token** (colored file/category icon + `#FFFFFF` label, e.g., `JS bookmarks.js`, no `@` prefix, no pill border/fill, no `×`) followed by a trailing space (`S07`). Mentions **never** move to a docked pill bar above the composer. `Esc` dismisses the menu while preserving raw typed text.
   - Selecting text in an agent reply reveals `Quote ⌘L`; clicking it or pressing `⌘L` / `⌘I` attaches a removable Quote chip in the composer's docked context area and focuses the composer. Selecting text in an artifact, file, or diff reveals both `Comment c` and `Quote ⌘L` (quoting a file/diff inserts `filename #L13-17`).

3. **`/` Slash Commands (`S03`, `S19`, `S20`, `S21`, docs: `slash-commands`, `btw`):**
   - Typing `/` at the start of the prompt (or immediately after an existing leading slash-command token) opens the **flat, ungrouped** Slash Commands popover directly above the composer (`S19`). Each single-line row shows a monochrome icon, the command name **without a leading `/`** (`btw`, `goal`, `compact`, `schedule`, `browser`, `plan`, `grill-me`, `teamwork`, plus custom workflows), and a muted inline description on the same line.
   - Typing characters filters the list and tints matched characters in `#2F71E3` (`S20`).
   - Selecting a command (`Enter` / `Tab` / click) replaces `/query` **in-place inside the `SuperEditor` text flow** with an **atomic, borderless inline token** (monochrome icon + `#FFFFFF` medium-weight command name, e.g., `[icon] btw` in `S21` or `[icon] plan` in `S03`, with transparent background, no border, no `/` prefix, and no `×`) plus a trailing space so subsequent text continues on the exact same baseline. Consecutive leading commands chain inline. Slash commands **never** become docked pills above the composer.

4. **Implementation Plan Review, Inline Commenting & Proceed Flow (`S03`, `S10`, `S11`, `S12`):**
   - Clicking an `Implementation Plan` or `Walkthrough` card in the stream (or under `Overview > Artifacts`) opens it as a tab in the right-hand side panel.
   - Selecting any passage in the artifact and pressing `c` (or `⌘⌥M` or clicking `Comment` in the selection popup) highlights that range in `#0F1D34`, displays a comment icon in the right margin, and opens an inline comment card directly below the passage (`Cancel` / blue `Add Comment`).
   - Saving a comment docks a `💬 N Comment(s)` chip inside the top strip of the composer (and updates the comment badge on the side-panel `Artifacts` rail). Hovering the chip displays a preview popover listing each comment with its anchor line (`L4`, `L11`).
   - Clicking **Proceed** (`Ctrl+↵` / `Option+Enter`) or sending a prompt submits all pending comments together, appends a `Proceeded with [Implementation Plan / N Comments]` pill to the stream, clears pending comment chips, and advances the conversation turn (generating a simulated Walkthrough + Review diff update).

5. **Side Panel, Overview Panel, Tab Management & Maximized Floating Composer (`S02`, `S04`, `S15`):**
   - Clicking `Review`, `Files`, `Terminal`, or any artifact opens a tab in the side panel (`⌘⇧B` toggles side panel, `⌘⌥O` toggles Overview panel).
   - `⌘T` opens the New Tab page (`Search or enter a URL` + quick launchers + Artifacts). `⌘W` closes the active tab (and closes the side panel when the last tab closes); `⌘⇧T` reopens the last closed tab. `Ctrl+Tab` / `Ctrl+⇧Tab` cycles tabs.
   - `⌘⇧M` maximizes the side panel over the conversation stream and reveals the compact **floating composer pill** docked at bottom-center so the user can still prompt without leaving full-width review.
   - `⌘D` / `⌘⇧D` splits the conversation pane right/down for side-by-side conversations.

6. **Command Palette (`⌘K`, `⌘P`, `⌘⇧P`, `⌘⇧K`, `S17`, `S18`) & Find Bar (`⌘F`):**
   - `⌘K` opens Conversations full-text search (matches titles, projects, prompts, responses with `#2F71E3` match highlighting + sort/filter menu). `⌘P` opens Files search; `⌘⇧P` opens Commands palette with shortcut hints; `⌘⇧K` opens Projects switcher. Typing `>` in an empty palette switches to `Commands`.
   - `⌘F` opens the in-pane Find bar for the focused conversation or side-panel artifact/diff with `Aa`, `ab`, `.*` toggles and `N of M` navigation (`Enter` / `⇧Enter`, `Esc` closes).

7. **Conversation Forking (`C01`):**
   - Clicking the Fork icon in any agent turn's action bar opens a compact menu (`Fork in Current Folder`, `Fork in New Git Worktree`), creating a branched conversation with a `Forked from <original title>` pill and cloned history up to that turn.

---

## 2. Editing Lifecycle & Syntax Transition Rules

| Feature | Before Trigger | Immediately After Trigger (Caret on Line/Span) | Caret Leaves Line/Span | Caret Re-enters / Selects | Exit / Deletion |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`@` Mention in Composer** | User types `@` (bare shows `Rules`, `Conversation`) or `@ru` / `@rules:` / `@conversation:` in plain body text | Mention popover opens immediately above composer; fuzzy match characters tint `#2F71E3`; pressing `Enter`/`Tab` replaces `@query` **in-place** with an atomic, **borderless inline token** (icon + label, no `@`, no pill box, no `×`) + trailing space | Token stays rendered inline on the text baseline (`JS bookmarks.js`, `S07`) — never moved to a docked pill bar | Caret steps across token atomically; Backspace immediately after token deletes the whole token in one keystroke | `Esc` closes popover leaving literal `@ru` text |
| **`/` Slash Command in Composer** | Caret at start of prompt (or after another leading command token); user types `/` or `/btw` | Flat, ungrouped slash-command popover (`S19`) opens above composer with monochrome icon + command name (no `/`) + inline description; matched chars tint `#2F71E3` (`S20`); `Enter`/`Tab` replaces `/query` **in-place** with a **borderless inline token** (`[icon] btw `, `S21`) | Token stays inline on the text baseline inside the editor and sent user bubble (`S03`, `S21`) — never docked above composer | Caret steps across token atomically; Backspace immediately after token removes it in one keystroke | `Esc` closes popover leaving literal `/btw` text |
| **Composer Inline Markdown (`**bold**`, `` `code` ``, ```` ``` ````)** | Raw keystrokes typed in composer | Live WYSIWYG attribution or monospace code styling applies cleanly on closing delimiter; triple backticks + `Enter` creates a fenced code block node inside composer | Styled text / code block persists cleanly | Caret navigates inside styled span or code block normally | Backspace at start of empty code block converts back to paragraph |
| **Quote Selection (`⌘L` / Popup)** | User drags across text in agent reply, artifact, or diff | Highlight appears in `#112242` and floating pill (`Quote ⌘L`, plus `Comment c` in artifacts/diffs) anchors adjacent to selection | Clicking `Quote` or pressing `⌘L` inserts a removable Quote chip into composer top strip and moves focus to composer | Clicking `×` on chip removes the quote; hovering previews full quoted text | Clicking outside clears selection and dismisses popup |
| **Inline Artifact Comment (`c` / `Comment`)** | User selects text in Implementation Plan or Walkthrough | Selection converts to persistent `#0F1D34` anchored highlight + inline comment editor opens below paragraph with focus inside comment field | Submitting (`Add Comment` or `⌘Enter`) collapses editor into saved comment thread badge (`💬`) + docks `N Comments` chip on composer | Clicking highlighted span or margin icon re-opens comment card (`Edit Comment` / `Delete`) | Clicking `Cancel` or `Esc` before saving removes unsaved highlight; `Delete` removes saved comment & decrements chip |
| **Composer Send (`Enter` vs `⇧Enter`)** | Non-empty text or pending comment/quote chips; Send circle turns `#2F71E3` | Pressing `Enter` dispatches prompt + attached chips/comments as new user bubble, clears composer, and appends deterministic agent response turn; `⇧Enter` inserts a soft/paragraph newline | Composer returns to empty placeholder (`Ask anything, @ to mention, / for actions`) | Pressing `↑` in empty composer or clicking composer resumes editing | `Ctrl+C` cancels simulated streaming response if active |

---

## 3. Verified macOS Keyboard Shortcuts Table

| Action | macOS Shortcut | Scope |
| :--- | :--- | :--- |
| Search conversations (Command Palette) | `⌘K` | Global |
| Search files (Command Palette) | `⌘P` | Global |
| Search commands (Command Palette) | `⌘⇧P` | Global |
| Search projects (Command Palette) | `⌘⇧K` | Global |
| Find in focused conversation / artifact / diff | `⌘F` | Active pane |
| New conversation | `⌘N` | Global |
| Focus message box / Quote selection | `⌘L` or `⌘I` | Global / Selection |
| Comment on selected text (Artifact / Diff) | `c` or `⌘⌥M` | Artifact / Diff selection |
| Open model selector | `⌘/` | Composer |
| Send message | `Enter` | Composer |
| New line in composer | `⇧Enter` | Composer |
| Proceed on pending Implementation Plan | `⌃Enter` or `⌥Enter` | Conversation |
| Cancel active response | `⌃C` | Active turn |
| Show / hide left project sidebar | `⌘B` | Global |
| Show / hide right side panel | `⌘⇧B` | Global |
| Maximize / restore side panel | `⌘⇧M` | Side panel |
| Show / hide Overview panel | `⌘⌥O` | Conversation |
| New side panel tab | `⌘T` | Side panel |
| Close current side panel tab | `⌘W` | Side panel |
| Reopen last closed side panel tab | `⌘⇧T` | Side panel |
| Next / previous side panel tab | `⌃Tab` / `⌃⇧Tab` | Side panel |
| Split conversation right / down | `⌘D` / `⌘⇧D` | Conversation |
| Previous / next conversation in sidebar | `⌥↑` / `⌥↓` | Global |
| Go back / forward in conversation history | `⌘[` / `⌘]` | Global |
| Jump to previous / next turn | `⌘⌥[` / `⌘⌥]` | Conversation |
| Open Terminal tab in side panel | `⌘J` | Global |
