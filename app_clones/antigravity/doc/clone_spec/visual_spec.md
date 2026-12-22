# Google Antigravity App (v2.41.1) — Visual Blueprint

Every window region, bar, button, and overlay below is grounded strictly in vetted official screenshots (`S01`–`S21`) and clip `C01` from `antigravity.google`. Zero invented chrome.

---

## 1. Window Shell & Pane Architecture

Antigravity App uses an ultra-clean, dark-first (`#070709` canvas, `#111114` rails) three-pane desktop shell (`S01`, `S02`, `S03`):

1. **Left Project Sidebar (`256 px`, collapsible via `⌘B`, `S01`):**
   - Background `#111114` with a 1 px right separator against the `#070709` center canvas.
   - **Top utility row (`44 px`):** Antigravity `A` prism icon, Sidebar Toggle icon, Back (`←`), Forward (`→`), and Search Conversations (`🔍`, `⌘K`) button (`S01`). When the sidebar is collapsed (`S02`), the top-left of the center header displays the `Antigravity` wordmark + sidebar toggle + search icon.
   - **Primary action button:** Full-width outlined rounded button `+ New Conversation` (`#15151A` fill, subtle border, `⌘N`).
   - **Navigation links:** `Automations` (clock icon) and `Customizations` (sliders/box icon) (`S01`).
   - **Projects tree:** `Projects` header with Filter and New Project icons on the right; collapsible folder rows (e.g., `antigravity-docs`, `bookmarks-api`, `checkout-api`) listing child conversations underneath. Each conversation row shows its title, git branch/project subtitle with branch icon, relative age (`2m`), unread blue dot indicator (`#2F71E3`), and `#1F1F24` rounded pill fill when active (`S01`).
   - **Footer:** Pinned bottom `Settings` button (`⚙ Settings`, `S01`).

2. **Center Conversation Pane (flexible width, `#070709` canvas, `S01`, `S02`, `S03`):**
   - **Top Header Bar (`44 px`, `#111114` / `#070709` blend):** Breadcrumb `project-name / Conversation Title` on the left (with sidebar/back/forward/search icons when sidebar is hidden, `S02`, `S03`); on the right, More Actions (`⋮`) menu (includes Split Right/Down, Rename, Archive), Toggle Overview Panel button (`S02`, `S03`), and Toggle Side Panel button (`S02`, `S03`).
   - **Conversation Navigator (left margin dots, `S02`):** Vertical stack of tiny turn dots pinned near the left edge of the conversation viewport to jump between turns.
   - **Scrollable Conversation Stream (`max-width: 760 px` centered):**
     - **User prompt bubbles:** Right-aligned dark rounded container (`#131317`, 1 px border `#252528`, radius `14 px`) rendering **inline borderless tokens** directly inside the prose flow — leading slash-command tokens (`[icon] plan` in `S03`, no `/` prefix, no pill border), inline file/rule/conversation mention tokens (`JS bookmarks.js` in `S07`, no `@` prefix, no pill border), quoted snippets, and clickable URLs (`S02`).
     - **Agent turn stream:** Left-aligned prose directly on `#070709` canvas with expandable `Worked for 45s ›` step-summary toggles (`S02`, `S03`, `S07`), rich Markdown (bullets, bold, inline code pills `#121214`, file links with `JS`/`M↓` badges, fenced code blocks), interactive **Artifact Cards** (`Implementation Plan` with optional blue `Proceed Ctrl+↵` CTA in `S03`, `Walkthrough` card in `S02`/`S12`), `Proceeded with ...` confirmation pills (`S02`, `S12`), and a subtle bottom action row (`1m ago`, Copy, Fork `C01`, Thumbs Up, Thumbs Down).
   - **Modified Files Review Strip (when edits exist, `S04`, `S12`):** Compact rounded row directly above the composer showing `3 files changed +38 -0 ›` on the left (`#61954D` / `#D85353`) and a `Review` button on the right.
   - **Docked `SuperEditor` Message Composer (`S01`, `S05`, `S06`, `S10`, `S21`):** Centered rounded card (`#15151A`, 1 px border `#252528`, radius `16 px`) pinned to the bottom of the center pane.

3. **Right-Hand Overview Panel & Tabbed Side Panel (`S02`, `S03`, `S04`, `S15`):**
   - **Floating Overview Panel (`276 px`, `S02`):** When no side panel tab is open (or toggled via `⌘⌥O`), floats at top-right in a `#131317` bordered card (`radius: 12 px`) with header `Overview` + `⋮` (Customize Sections), launcher rows (`Review`, `Files`, `Terminal`, `Plugins ›`), hairline divider, and collapsible sections such as `Artifacts 2` (`Walkthrough`, `Implementation Plan`).
   - **Tabbed Side Panel (`~50%` split width, maximizable via `⌘⇧M`, `S03`, `S04`, `S13`, `S15`):**
     - **Tab strip (`40 px`):** Rounded `#18191B` active tab pills with leading type icons (document icon for Implementation Plan, open-book icon for Walkthrough, `JS` icon for files, globe/diff icon for Browser/Review), `+` New Tab button (`⌘T`), and top-right `Maximize Pane` + `Toggle Side Panel` icons (`S03`, `S04`).
     - **Artifact Document View (`S03`, `S10`, `S13`, `S14`):** Sub-header showing artifact title (`Implementation Plan` / `Walkthrough`), `⋮` menu (Refresh, RTL toggle, Copy Markdown), and right-side collapsible `Artifacts` outline rail (`210 px`) showing artifact entries + pending comment count badges (`S10`).
     - **New Tab Page (`S04`):** Centered `Search or enter a URL` pill input (`#2F71E3` focus ring), vertical quick launchers (`Review`, `Open File`, `Terminal`, `Browser`), and conversation `Artifacts` list.
     - **Review Changes Diff Pane (`S15`, `S16`):** Header (`Review`, `Uncommitted ⌄`, `+30 -0`, blue `Commit ⌄` split button, `⋮`, Search, Sidebar toggle), syntax-highlighted unified diff with dual line numbers, `+N more lines` context expanders, inline line-comment cards, and right-side `Staged Changes` / `Changes` file list with `M`/`A`/`U` badges.
     - **Maximized Side Panel Floating Composer (`v2.36+`):** When maximized (`⌘⇧M`), the side panel spans the workspace and displays a compact floating composer pill at the bottom center.

---

## 2. Toolbars & Formatting Controls

Antigravity App intentionally keeps formatting toolbar chrome invisible and uses **inline command/context tokens inside the editor text flow** paired with a subtle outer header strip strictly for comments/quotes/attachments (`S05`, `S06`, `S08`, `S09`, `S10`, `S21`):

| Control | Position | Visual Spec | Ref |
| :--- | :--- | :--- | :--- |
| **Docked Header Strip (Comments / Quotes / Attachments ONLY)** | Outer composer header strip above the inner editor card | Hosts `💬 1 Comment` / `💬 2 Comments` (hover opens floating preview card, `S10`, `S11`), removable quoted text chips (`Quote ⌘L`), and attached files/images. **Never used for `@`-mentions or `/` slash commands.** | `S10`, `S11` |
| **Project & Branch Strip (optional/new convo)** | Outer composer header strip directly above inner editor card | `📁 bookmarks-api ⌄` and `⎇ add-get-bookmark ⌄` muted selectors | `S06`, `S08` |
| **Composer Input Area (`SuperEditor`)** | Upper half of `#15151A` inner composer card | Single/multi-line rich text editor with placeholder `Ask anything, @ to mention, / for actions` in `#87888F`. Renders **`@`-mentions** (`JS bookmarks.js`, `S07`) and **`/` slash commands** (`[icon] btw` in `S21`, `[icon] plan` in `S03`) as **borderless, transparent inline tokens directly on the text baseline** (leading icon + `#FFFFFF` w500 label + trailing space; **no pill fill, no border, no `@`/`/` prefix, no `×`**). | `S01`, `S03`, `S05`, `S07`, `S21` |
| **Add Context (`+`)** | Bottom-left of composer | Plain `+` icon button opening context attach menu (Mentions, Attach file/image) | `S05`, `S06` |
| **Model Selector** | Next to `+` | `Gemini 4 Neon` (`#BCBDC6`) + effort level `Medium` (`#87888F`) + chevron `⌄` (`⌘/`) | `S01`, `S05`, `S09` |
| **Permissions Picker** | Bottom-right (left of voice/send) | Lock/shield icon + `Default ⌄` opening popover (`Request Review`, `Default`, `Auto`, `Turbo`) | `S05`, `S08` |
| **Dictation Mic** | Left of primary action button | Subtle microphone outline icon (`⌃M`) | `S05` |
| **Primary Action Button** | Far bottom-right (`32×32 px` circle) | When empty: high-contrast white circle with waveform/sparkle **Start Voice mode** icon (`S05`) or muted arrow (`S02`). When text or pending comments exist: `#2F71E3` blue circle with white right/up arrow (`S06`, `S10`, `S21`) | `S05`, `S06`, `S10`, `S21` |

---

## 3. Floating Panels, Dialogs & Overlays

All overlays use `#131317` fill, 1 px `#252528` border, `12 px` radius, subtle drop shadow, and `#252528` active row highlight:

1. **`@` Mention Autocomplete Popover (`S06`):** Anchored directly above the composer (full composer width). Bare `@` shows only `Browse` (`Rules`, `Conversation`). Typing characters reveals grouped sections (`Browse`, `Plugins`, `Files`, and current-conversation artifacts) with leading icons (document, folder, `{}` JSON, JS), blue `#2F71E3` fuzzy-matched characters, and muted relative folder path suffix. Accepting replaces `@query` in-place with a borderless inline token (`S07`).
2. **`/` Slash Command Autocomplete Popover (`S19`, `S20`, `S21`):** Full-width popover anchored directly above the composer using the same `#131317` surface and `#252528` active row highlight, rendered as a **flat single list with NO section headers**. Each single-line row displays a `15–16 px` muted monochrome icon, the command name **without a leading `/`** (`btw`, `goal`, `compact`, `schedule`, `browser`, `plan`, `grill-me`, `teamwork`, plus custom workflows), and a muted inline description on the same line (`S19`). Filtered matches tint `#2F71E3` (`S20`). Accepting replaces `/query` in-place inside the composer with a borderless inline token (`[icon] btw `, `S21`).
3. **Selection Action Popup (`Quote` / `Comment`, `S07`, docs: `at-mentions`):** Floating dark pill (`#131317`, bordered, rounded) positioned adjacent to text selection:
   - In conversation responses: `Quote ⌘L` (`S07`).
   - In Artifacts, Files, and Diffs: `Comment c` and `Quote ⌘L`.
4. **Inline Artifact Comment Editor & Thread Card (`S10`, `S16`):** Anchored directly below the highlighted passage (`#0F1D34` highlight fill + right-margin comment icon). Contains a `SuperEditor` / multiline comment field, `Cancel` text button, and blue `#2F71E3` `Add Comment` pill button (`S10`). Saved comments show `Delete` and `Edit Comment` actions (`S16`).
5. **Comments Chip Hover Preview (`S11`):** Floating `#131317` card above the `2 Comments` composer chip listing artifact title, badge count, and line-anchored comment snippets (`L4`, `L11`).
6. **Model Selector & Permissions Pickers (`S08`, `S09`):** Compact popovers anchored above their respective composer triggers with leading icons, descriptions, and right-aligned checkmarks.
7. **Command Palette (`⌘K` / `⌘P` / `⌘⇧P` / `⌘⇧K`, `S17`, `S18`):** Centered top-third modal (`~600 px` wide) with category selector pill (`Conversations ⌄`, `Files ⌄`, `Commands ⌄`, `Projects ⌄`), live filter input, filter icon, and result rows with `#2F71E3` match highlights, timestamps, or right-aligned macOS shortcuts.
8. **In-View Find Bar (`⌘F`, docs: `search`):** Top-right overlay bar inside conversation or side-panel tab with query input, `1 of N` match counter, `Aa` (Match Case), `ab` (Whole Word), `.*` (Regex), prev/next arrows, and close `×`.

---

## 4. Document Content & Component Visuals

| Element | Visual Specification | Ref |
| :--- | :--- | :--- |
| **Headings (H1 / H2 / H3)** | Semi-bold white `#FFFFFF` (`22 px` / `17.5 px` / `15 px`), clean vertical rhythm, inline code pills rendered proportionally inside headings (`Add GET /v1/bookmarks/:id Endpoint`) | `S03`, `S13`, `S14` |
| **Body Paragraphs & Bold/Italic** | `#F6F6F6` at `14 px`, `1.55` line height; bold `#FFFFFF` w600; italic slanted | `S01`, `S03`, `S14` |
| **Inline Code Pills** | Monospace `12.5 px`, `#92AEE0` text on `#121214` rounded pill (`radius: 5 px`, horizontal padding `5 px`) | `S03`, `S07`, `S13` |
| **File & Artifact Chips** | Leading colored file badge (`JS` `#F0C643`, `M↓` `#6098EC`, doc icon) + bold filename (`bookmarks.js`, `api-conventions.md`, `implementation plan`); clickable to open in side panel | `S03`, `S07`, `S13` |
| **Hyperlinks** | `#92AEE0` / `#6098EC` link text with optional external-link arrow glyph (`↗` / box-arrow) | `S01`, `S02` |
| **Bulleted & Nested Lists** | White circular bullets (`•` / hollow sub-bullets `◦` on nested items) with `20 px` indent and `6 px` item spacing | `S01`, `S07`, `S13` |
| **Fenced Code & Diff Blocks** | `#121214` rounded container (`radius: 10 px`, 1 px `#252528` border), header strip with language label (`diff`, `text`, `dart`) on left and Copy icon on right; monospace `12.5 px`, diff `+` lines in `#A6E22E` and `-` lines in `#D85353` | `S03`, `S13` |
| **Callout Alerts (`NOTE`, `TIP`, `IMPORTANT`, `WARNING`)** | `3 px` left vertical accent bar (`#1F6FEB` for NOTE), uppercase bold label (`NOTE`), indented body prose beneath | `S14` |
| **Horizontal Divider** | Full-width `1 px` `#1C1C20` rule with generous vertical padding | `S14` |
| **Embedded Screenshots & Captions** | Full-width rounded card (`radius: 8 px`) with subtle border and centered italic muted caption directly underneath | `S14` |
| **Artifact Summary Cards (in stream)** | Full-width `#0D0D10` / `#131317` bordered card (`radius: 12 px`) with icon + bold title (`Implementation Plan` / `Walkthrough`), muted description line, and optional blue `#2F71E3` `Proceed Ctrl+↵` pill button | `S02`, `S03`, `S12` |
| **Proceeded / Forked Status Pills** | Full-width `#131317` pill (`radius: 12 px`, 1 px border) with circled checkmark + `Proceeded with` + clickable artifact/comments chip (`Implementation Plan`, `💬 2 Comments`) | `S02`, `S12`, `C01` |
| **Unified Diff Block (Review Tab)** | Dual line-number gutter (`old` / `new`), syntax-highlighted monospace lines, `#252B18` green fill on added lines, subtle red fill on removed lines, centered `+6 more lines` pill expander | `S15`, `S16` |
