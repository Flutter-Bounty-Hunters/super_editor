# Google Antigravity App (v2.41.1) — UX Behaviors & Interaction Rules

Every interaction rule below is derived from official Antigravity App documentation (`at-mentions`, `side-panel`, `implementation-plan`, `walkthrough`, `review-changes`, `slash-commands`, `search`, `cheatsheet`) and vetted screenshots/clips (`S01`–`S18`, `C01`).

---

## 1. Signature Editor Mechanics

1. **Dual `SuperEditor` Surface Model:**
   - **Prompt Composer (`SuperEditor`):** Supports rich multi-line prompting (`Enter` sends, `⇧Enter` inserts newline), fuzzy `@` context mentions inserted as structured inline chips, leading `/` slash-command chips (chaining supported, e.g., `/plan /grill-me`), quoted selection chips, pending artifact comment chips, and live Markdown formatting (inline code, bold/italic, fenced code blocks, lists).
   - **Artifact Document Surface (`SuperEditor`):** Renders agent-authored Markdown artifacts (`Implementation Plan`, `Walkthrough`, `.md` files) with rich custom components (file badges, syntax/diff code blocks, GitHub-style alerts, tables, embedded screenshots with captions, horizontal dividers) AND supports **live text selection -> floating `Comment c` / `Quote ⌘L` popover**, **Google Docs–style anchored inline comment threads**, optional direct editing / raw-preview toggle, and `⌘F` find-in-document.

2. **`@` Context Mentions & Quoting (`S06`, `S07`):**
   - Typing `@` in the composer opens the mention popover directly above the box.
   - Bare `@` shows `Browse` (`Rules`, `Conversation`). Typing characters fuzzy-matches across `Browse`, `Plugins`, `Files` (e.g., `@ru` highlights `ru` in `#2F71E3` inside `rules/`, `rules.json`, `routes/`), and conversation artifacts.
   - `↑` / `↓` navigates rows; `Enter` or `Tab` (or click) replaces `@query` with an atomic inline chip showing the item's file/category icon + name (`JS bookmarks.js`). `Esc` dismisses the menu while preserving raw typed text.
   - Selecting text in an agent reply reveals `Quote ⌘L`; clicking it or pressing `⌘L` / `⌘I` attaches a quoted chip to the composer and focuses the composer. Selecting text in an artifact, file, or diff reveals both `Comment c` and `Quote ⌘L` (quoting a file/diff inserts `filename #L13-17`).

3. **`/` Slash Commands (`S03`, docs: `slash-commands`):**
   - Typing `/` at the start of the prompt (or immediately after an existing leading slash command chip) opens the Slash Commands popover (`/plan`, `/grill-me`, `/goal`, `/boost`, `/swarm`, `/browser`, `/btw`, `/compact`, `/learn`, `/generative_ui`, `/antigravity-guide`).
   - Selecting a command inserts an inline command chip (e.g., `[⊞ plan]`) at the start of the prompt; consecutive leading commands chain cleanly (`/plan /grill-me ...`).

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
| **`@` Mention in Composer** | User types `@` or `@ru` in plain body text | Mention popover opens immediately above composer; fuzzy match characters tint `#2F71E3`; pressing `Enter`/`Tab` replaces `@ru` with an atomic inline mention chip + trailing space | Chip stays rendered with file/category icon + name | Clicking or arrowing onto chip selects it atomically; Backspace at right edge deletes the whole chip in one keystroke | `Esc` closes popover leaving literal `@ru` text |
| **`/` Slash Command in Composer** | Caret at start of prompt (or after another command chip); user types `/pl` | Slash command popover opens above composer filtering matching commands; `Enter`/`Tab` converts `/pl` to leading command chip (`[⊞ plan] `) | Chip remains pinned at start of prompt | Backspace immediately after chip removes the chip atomically | `Esc` closes popover leaving literal `/pl` |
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
