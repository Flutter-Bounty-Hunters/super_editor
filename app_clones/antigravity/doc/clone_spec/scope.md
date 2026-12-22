# Google Antigravity App (v2.41.1) — Clone Scope Boundary

Clean binary scope boundary for implementing `app_clones/antigravity/` with `super_editor`. Zero invented chrome, zero artificial feature tiers.

---

## In Scope

Every genuine primary-screen workspace, `SuperEditor` prompt composer, conversation stream, and rich Markdown artifact review/commenting capability of **Google Antigravity App v2.41.1** (macOS Desktop):

1. **Authentic 3-Pane Antigravity Dark Desktop Shell (`S01`–`S04`, `S15`):**
   - Collapsible `256 px` `#111114` left Project Sidebar (`⌘B`) with Antigravity `A` logo, sidebar toggle, back/forward history (`⌘[` / `⌘]`), Search button (`⌘K`), `+ New Conversation` (`⌘N`), `Automations`, `Customizations`, collapsible `Projects` tree with branch subtitles, timestamps, unread blue dots, active `#1F1F24` pill, and pinned `Settings` footer.
   - Center `#070709` Conversation Stream with `project / conversation` breadcrumb header, `⋮` actions menu (Split Right `⌘D`, Split Down `⌘⇧D`, Rename, Archive), Toggle Overview Panel (`⌘⌥O`), Toggle Side Panel (`⌘⇧B`), left-edge turn navigator dots, user bubbles, expandable `Worked for Ns ›` agent step timelines, rich Markdown replies, `Implementation Plan` & `Walkthrough` cards, `Proceed Ctrl+↵` CTA, `Proceeded with ...` pills, `N files changed +A -D` Review strip, turn Copy/Fork (`C01`)/Thumbs actions, and Split View support.
   - Top-right floating `Overview` panel (`Review`, `Files`, `Terminal`, `Plugins ›`, `Artifacts` list with `⋮` Customize Sections popover) when side panel is collapsed.
   - Right-hand Tabbed Side Panel (`⌘⇧B`, `⌘T` New Tab page, `⌘W` close tab, `⌘⇧T` reopen tab, `⌃Tab` switch, `⌘⇧M` maximize with bottom floating composer pill) hosting:
     - **Markdown Artifact Viewer/Editor tabs** (`Implementation Plan`, `Walkthrough`) with right-side collapsible `Artifacts` outline rail + comment badges.
     - **Review Changes Diff tab** (`Uncommitted` / `Branch` / `Agent Edits`, syntax-highlighted unified diff, `+N more lines` expanders, inline line comments, `Staged Changes` / `Changes` file tree with stage/unstage, and `Commit` modal).
     - **Files**, **Terminal**, and **Browser Preview** tabs.

2. **`SuperEditor`-Powered Prompt Composer (`S05`–`S11`):**
   - Full `SuperEditor` multi-line prompt input (`Enter` sends, `⇧Enter` inserts newline, live Markdown spans & fenced code blocks) with placeholder `Ask anything, @ to mention, / for actions`.
   - Live `@` fuzzy mention autocomplete popover (`Browse` Rules/Conversations, `Plugins`, `Files`) with `#2F71E3` match highlighting and atomic inline mention chips.
   - Live `/` slash-command autocomplete popover (`/plan`, `/grill-me`, `/goal`, `/boost`, `/swarm`, `/browser`, `/btw`, `/compact`, `/learn`, `/generative_ui`) inserting chainable leading command chips.
   - Docked top strip for pending `💬 N Comment(s)` chips (with hover preview card listing `L4`/`L11` comments), quoted selection chips, and attached files.
   - Bottom control strip: `+` Add Context menu, Model Selector popover (`Gemini 4 Neon`, `Gemini 4 Carbon`, `Gemini 4 Hydrogen` + reasoning effort `Low`/`Medium`/`High`, `⌘/`), Permissions Picker popover (`Request Review`, `Default`, `Auto`, `Turbo`), dictation mic icon, and dynamic circular Voice / blue `#2F71E3` Send button.

3. **`SuperEditor`-Powered Artifact Document & Inline Commenting (`S03`, `S07`, `S10`–`S14`):**
   - Rich Markdown document rendering powered by `SuperEditor` (H1–H3 with nested inline code pills, bold/italic/strikethrough, inline code pills, clickable file/artifact badge chips, bulleted/nested/ordered/task lists, GitHub-style `NOTE`/`TIP`/`IMPORTANT`/`WARNING` callouts, GFM tables, fenced code & diff blocks with Copy button, horizontal dividers, embedded screenshots with italic captions).
   - Live text selection revealing floating `Comment c` and `Quote ⌘L` popup (and `Quote ⌘L` in agent responses).
   - Google Docs–style anchored inline comments (`#0F1D34` highlight, margin comment icon, inline comment editor with `Cancel` / blue `Add Comment`, saved thread edit/delete, and automatic composer `N Comments` chip sync).
   - Complete Proceed workflow submitting pending comments and generating deterministic Walkthrough + Review diff updates in-app.

4. **Command Palette (`⌘K`, `⌘P`, `⌘⇧P`, `⌘⇧K`, `S17`, `S18`) & In-Pane Find Bar (`⌘F`):**
   - Modal command palette with category switcher (`Conversations`, `Files`, `Commands`, `Projects`), full-text search with `#2F71E3` match highlights, sort/filter menu, and keyboard navigation.
   - In-pane `⌘F` Find bar with `Aa`, `ab`, `.*` toggles and `N of M` match cycling.

5. **Headless / API-Verified Capabilities (No Added UI Chrome):**
   - Programmatic Markdown ↔ `MutableDocument` serialization/deserialization (including GFM tables, callouts, diff blocks, file badges, and inline comment anchor ranges) verified via automated unit & widget tests without adding non-Antigravity toolbar chrome.

---

## Out of Scope

Explicitly excluded non-document product infrastructure, invented demo chrome, and external runtime backends:

- **Invented showcase/debug chrome:** No extra top demo banners, non-Antigravity theme/preset pickers outside real Settings, AST inspector drawers, or synthetic formatting toolbars that do not exist in Antigravity App.
- **Live LLM / Gemini API & Auth:** No Google OAuth sign-in, live Gemini network inference, billing/AI credit checkout, or real Gemini Live WebRTC audio streaming (prompt sends and `/plan` / `Proceed` flows use realistic deterministic local agent simulation).
- **Real OS Process / Git / Browser Engine Execution:** No real PTY shell execution, real `git commit`/`push` mutations on the host repo, SSH tunnels, or embedded Chromium engine (Terminal, Review Changes, and Built-in Browser tabs render rich interactive simulated workspace views).
- **Plugin Marketplace / MCP Server Runtime:** No live MCP server spawning or external extension installation network calls.
