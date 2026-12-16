# Slack for Desktop — Visual Specification

Grounded strictly in vetted Slack desktop & web visual evidence (`S01`–`S16`, `C01`–`C03`). Every layout region, toolbar button, popover, and content component below cites the screenshot/clip where it visibly appears.

---

## 1. Window Shell & Pane Architecture

Slack for Desktop (`S01`, `S02`, `S08`, `S09`) uses the **Dual-Sidebar "Built for Focus" Shell** wrapped in a deep Aubergine frame (`#4A154B`) with rounded inner workspace panes:

1. **Top Titlebar (`40 px` height, `#4A154B` — `S01`, `S02`):**
   - Left: macOS window traffic lights (`70 px` inset on macOS) followed by Back (`←`), Forward (`→`), and History (`⏱`) icon buttons (visible on desktop shell).
   - Center: Translucent rounded Search bar (`#754B78`, radius `6 px`, height `26–28 px`) with magnifying glass icon and `Search <Workspace>` placeholder (`S01`, `S02`). Clicking focuses workspace search / quick-switcher (`⌘K` / `⌘G`).
   - Right: Subtle Help (`?`) button (optional/compact).
2. **Primary Navigation Rail (`70 px` fixed width, `#4A154B` — `S01`, `S02`):**
   - Top: Rounded square Workspace Switcher badge (`36×36 px`, radius `8 px`) (`S01`).
   - Primary vertical navigation destinations (icon centered in `36×36 px` rounded square highlight on active + `11 px` caption below):
     - **Home** (active white/translucent rounded tile — `S01`)
     - **DMs** (direct messages inbox)
     - **Activity** (bell icon with lavender unread badge count — `S01`, `S02`)
     - **More** (`•••` — `S01`, `S02`)
   - Bottom pinned controls (`S01`, `S02`):
     - Circular **Create (`+`)** button (`36×36 px`, translucent aubergine fill) opening the Create popover (Message, Channel, Huddle, Canvas)
     - Current user **Profile avatar** (`36×36 px`, radius `8 px`) with bottom-right green active presence dot (`#2ACA41` with `#4A154B` ring — `S01`).
3. **Channel & Conversation Sidebar (`240 px` default width, `#522854`, top-left `8 px` rounded corner — `S01`):**
   - **Workspace Header (`49 px` height):** Bold workspace name with chevron (`A1 Company ⌄`), filter icon, and New Message compose button (`✎`) (`S01`).
   - **Quick-Access Rows:** `Threads`, `Huddles`, `Drafts & sent` (`S01`).
   - **Collapsible Sections:** E.g. `Channels` / `Active projects` (`#channel-name`) and `Direct messages` (rounded `20×20 px` user avatar + presence dot + name).
   - **Selected Channel Row:** Full-width rounded pill (`#F9F0FF`, radius `6 px`) with dark Aubergine bold text (`#481C4A`) (`S01`). Unread channels use bold white text (`#FFFFFF`); muted/read channels use softened white (`~75%` opacity).
   - **Dark Mode Adaptation (`S16`):** In Dark Color Mode, the primary message canvas switches to `#1B1D21` with `#D1D2D3` text while the Aubergine sidebar deepens cleanly (or uses dark-tinted aubergine `#19171D` / `#1E1B24`).
4. **Main Channel View (Flexible center pane, `#FFFFFF` light / `#1B1D21` dark — `S01`, `S08`, `S16`):**
   - **Channel Header (`49 px` height, `1 px` `#E2E2E2` bottom border — `S01`, `S02`):**
     - Left: Bold `# channel-name ⌄` (`18 px`, weight 900, `#1D1C1D`).
     - Right: Member avatar stack pill (`3` overlapping `20×20 px` avatars + member count inside rounded pill border), Huddles split button (`🎧 | ⌄`), and More options (`⋮`) (`S01`, `S02`).
   - **Channel Message Feed (Scrollable vertically, bottom-anchored — `S01`, `S06`, `S15`):**
     - **Date Dividers (`S15`):** Full-width `1 px` `#E2E2E2` rule bisected by a centered white rounded pill (`radius 24 px`, `1 px` border) displaying `Today ⌄` or `Friday, October 2nd ⌄`.
     - **Message Rows (`S01`, `S06`, `S07`):** `36×36 px` rounded-square avatar (`radius 6 px`) on the left, bold sender name (`15 px`, weight 900) + optional `APP` badge + muted timestamp (`12 px`, `#757475`) on the top line, followed by rich-text message body (`15 px`, line-height `1.47`), optional attachments/tables/unfurls/snippets, emoji reaction pills, and thread reply bar.
     - **Compact Consecutive Messages:** Subsequent messages by the same sender within 5 minutes omit the avatar and header, aligning flush with the message text column (`56 px` left inset) and showing only a subtle hover timestamp in the left gutter.
   - **Message Composer (Docked at bottom with `20 px` horizontal margin and `16 px` bottom margin — `S03`, `S04`, `S05`):** Full multi-line `SuperEditor` rich-text composer (detailed in §2).
5. **Right-Hand Thread Side Panel (Conditional, `360–400 px` width, `1 px` left divider `#E2E2E2`, `#FFFFFF` light / `#1B1D21` dark — `S08`, `S09`):**
   - Opens when clicking `Reply in thread` on a message's hover action bar or clicking a message's `N replies` bar (`S01`, `S07`, `S09`).
   - **Header (`49 px` height):** Bold `Thread` title + muted `#channel-name` subtitle (`S09`), More actions (`⋮`), and Close (`✕`) button (`S08`, `S09`).
   - **Body:** Root message at top → `N replies` horizontal divider (`S08`) → chronological thread replies → embedded **Thread Reply Composer** (`Reply...` placeholder) with **`Also send to #<channel>`** checkbox directly below it (`S09`).

---

## 2. Toolbars & Formatting Controls

Slack's desktop message composer (`S03`, `S04`, `S05`, `C01`) is a rounded bordered card (`#FFFFFF` light / `#222428` dark, `1 px` `#DDDDDD` border, darkening slightly on focus, radius `8–12 px`) supporting both the **classic top formatting bar (`S04`, `S05`)** and the **December 2026 inline-expandable formatting bar (`S03`, `C01`)**:

### A. Formatting Controls (Exact Canonical Order — `S03`, `S05`, `C01`)
Toggled via the **`Aa`** formatting icon (hidden or expanded; when formatting is active on the selection/caret, buttons highlight in a rounded `#EAEAEA` pill — `S03`):

1. **Group 1 — Inline Text & Block Style:**
   - **`B`** — Bold (`⌘B`)
   - **`I`** — Italic (`⌘I`)
   - **`U`** — Underline (`⌘U`)
   - **`S`** — Strikethrough (`⌘⇧X`)
   - **`¶ ⌄`** — Text / Paragraph Style dropdown (`Normal text`, `Big heading`, `Medium heading`, `Small heading`) (`S03`, `S05`)
2. *Vertical separator (`1 px × 18 px`, `#DDDDDD`)*
3. **Group 2 — Links & Lists:**
   - **Link (`🔗`)** — Insert / edit hyperlink (`⌘⇧U`)
   - **Ordered list (`1 2`)** — Numbered list (`⌘⇧7`)
   - **Bulleted list (`•`)** — Bulleted list (`⌘⇧8`)
4. *Vertical separator*
5. **Group 3 — Quotes, Code & Dividers:**
   - **Blockquote (`|≡`)** — Left-bar quote (`⌘⇧9`)
   - **Inline code (`</>`)** — Monospace inline code span (`⌘⇧C`)
   - **Code block (`[</>]`)** — Fenced monospace code block (`⌘⌥⇧C`)
   - **Divider (`=̲`)** — Horizontal rule divider (`S03`, `S05`)
6. *(In Dec 2026 compact inline layout `S03`)* **`<`** chevron to collapse formatting icons back into `Aa`.

### B. Composer Bottom Action Bar (`S03`, `S04`, `S05`)
- **Left Controls:**
  1. **`+`** (Circular `#F8F8F8` button, `28×28 px`) — Attach / Create menu (`Upload file / image`, `Create code snippet`, `Insert table`, `Record audio/video clip`) (`S03`, `S05`).
  2. **`Aa`** — Toggle formatting toolbar (underlined when open in classic bar `S04`/`S05`, or expands inline formatting controls with `Aa >` hover pill in Dec 2026 layout `S03`/`C01`).
  3. **`☺`** — Open Emoji Picker (`S03`, `S05`).
  4. **`@`** — Insert `@mention` trigger (`S04`, `S05`).
  5. **`✎`** (Dec 2026 Drafts icon `S03`, `S05`) — View/save unsent drafts for the current channel.
  6. **`[/]`** — Run slash command / shortcut (`S04`, `S05`).
- **Top-Right Composer Control (`S03`):**
  - **`↕`** — Expand/collapse writing space height toggle.
- **Right Send Controls (`S01`, `S02`, `S03`, `S05`):**
  - **Schedule Message** (either split-button chevron `▶ | ⌄` in `S01`/`S05` or dedicated clock-send icon next to the green `↑` Send button in `S03`).
  - **Send Button:** Solid Slack Green (`#007A5A`, white icon) when composer has content; muted gray/disabled when empty (`S04`, `S05`).

### C. Message Hover Floating Action Bar (`S07`, `S11`, `C03`)
Appears docked at the top-right edge of a hovered message row (`#FFFFFF` card, `1 px` `#DDDDDD` border, subtle shadow, `radius 6 px`):
- Quick 1-click emoji reactions (optional) + **Add reaction (`☺+`)**, **Reply in thread (`💬`)**, **Forward (`↪`)**, **Save / Add to to-dos (`🔖`)**, and **More actions (`⋮`)** (`S07`, `S11`).

---

## 3. Floating Panels, Dialogs & Overlays

1. **`@mention` Autocomplete Popover (`S10`, `C02`):** Floating white card (`radius 8 px`, shadow, `1 px` `#DDDDDD` border) anchored above the composer. Lists matching members with `20×20 px` rounded avatar, display name, presence dot (solid green active / hollow away), plus special broadcast mentions (`@channel`, `@here`, `@everyone`). Selected row uses solid `#1264A3` fill with white text.
2. **`#channel` Autocomplete Popover (`S06`):** Same floating card pattern triggered by typing `#`, listing `#channel-name` rows with active blue highlight.
3. **`:emoji` Inline Autocomplete Popover (`S11`):** Floating card triggered by `:query` (≥2 chars), showing emoji glyph + `:shortcode:` with matched substring highlighted in pale yellow (`#F2C744` on `#1264A3` active row).
4. **Full Emoji Picker Popover (`S11`, `C03`):** `340 px` wide floating card with top category icon tabs (Frequently Used, Smileys, Nature, Food, Activities, Travel, Objects, Symbols, Flags), Search input, scrollable grid sections, and bottom `Handy Reactions` bar.
5. **Add / Edit Link Dialog (verified via Slack docs & `S05`/`S06`):** Centered modal (`Add link`) with `Text` input, `Link` URL input, `Cancel` button, and green `Save` button (`#007A5A`).
6. **Code Snippet Modal (`S12`):** Centered modal (`Create a snippet`) with optional `Title`, `Type` (language selector for syntax highlighting), monospace multi-line code editor, and `Create Snippet` button.
7. **Message More Actions Dropdown (`S07`):** Anchored to `⋮` in hover bar. Lists `Edit message (E)` (for own messages), `Add to saved (A)`, `Add a reminder`, `Copy link (L)`, `Copy message (⌘C)`, `Pin to channel (P)`, divider, and crimson `Delete message... (delete)` (`#C01343`).
8. **Schedule Message Menu (`S02`):** Anchored above Send chevron/clock (`Schedule message` header, `Later today`, `Tomorrow at 09:00`, `Monday at 09:00`, divider, `Custom time`).
9. **Jump to Date Menu (`S15`):** Anchored to clicked date divider pill (`Jump to...` header, `Today` / `Most recent`, `Last week`, `Last month`, `The very beginning`).
10. **Quick Switcher / Search Modal (`⌘K` — `S01`):** Centered command-palette overlay triggered from the top `#754B78` search bar or `⌘K`, filtering channels, DMs, and messages.

---

## 4. Document Content & Component Visuals

| Element | Visual Specification | Ref ID |
| :--- | :--- | :--- |
| **Plain Paragraph** | `15 px` Slack-Lato / Lato, line-height `1.47`, `#1D1C1D` (light) / `#D1D2D3` (dark) | `S05`, `S06`, `S16` |
| **Bold / Italic / Underline / Strike** | Weight 700 / italic / underline / line-through; combinable simultaneously | `S05`, `S06`, `S14` |
| **Headings (Big / Medium / Small)** | Bold block headings (`22 px` / `18 px` / `15 px`, weight 900) via `¶ ⌄` or `# ` / `## ` / `### ` | `S03`, `S14` |
| **Inline Code** | `12 px` monospace, crimson `#C01343` (light) / `#E8912D` or `#E06C75` (dark), `#F6F6F6` pill bg, `1 px` `#DADADA` border, `radius 3 px`, `2 px 4 px` padding | `S05`, `S06`, `S14` |
| **Hyperlink** | `#1264A3` (light) / `#1D9BD1` (dark), underline on hover | `S05`, `S06`, `S12` |
| **`@mention` & `#channel` Pill** | `#E5F7FD` rounded highlight (`radius 3 px`, `1 px 3 px` padding) with `#1264A3` text; self-mention uses `#FFFAE0` warm yellow tint | `S01`, `S06`, `S14` |
| **Inline Hex Color Swatch** | Typing `#RRGGBB` renders a `12×12 px` rounded (`radius 2 px`) filled swatch with subtle `1 px` border immediately after the hex code | `S14` |
| **Bulleted List (Nested)** | Level 0 solid disc `•`, Level 1 hollow circle `○`, Level 2 solid square `▪`; `20 px` indent per level | `S05`, `S06`, `S14` |
| **Numbered List (Nested)** | `1.`, `2.`, `3.` (Level 1 `a.`, `b.`); clean aligned hanging indent | `S05`, `S06`, `S14` |
| **Blockquote** | `4 px` solid `#DDDDDD` rounded left vertical bar (`radius 2 px`), `12 px` left text inset | `S05`, `S06`, `S14` |
| **Fenced Code Block** | Full-width `#F8F8F8` box (`#222529` dark), `1 px` `#DDDDDD` border, `radius 4 px`, `8 px` padding, `12 px` monospace; optional language header + line numbers + copy button | `S05`, `S06`, `S14` |
| **Horizontal Divider** | Full-width `1 px` `#DDDDDD` horizontal line with `8 px` vertical margin | `S03`, `S14` |
| **Native Message Table** | In composer: rounded `Table` preview chip (`S13`). In feed: `8 px` rounded bordered grid (`1 px` `#DDDDDD` outer + cell borders), bold header row, `8 px 12 px` cell padding | `S13`, `S14` |
| **Code Snippet Card** | Rounded card (`1 px` `#DDDDDD` border) with light-gray line-number gutter (`#F8F8F8`) and syntax-highlighted monospace code | `S12` |
| **Link Unfurl Preview Card** | `4 px` left `#DDDDDD` bar, favicon + site name, bold `#1264A3` title, description, optional rounded thumbnail image (`radius 6 px`), dismiss `×` on hover | `S12` |
| **Image / File Attachment Card** | Rounded file chip (`1 px` `#DDDDDD` border, file-type icon, filename, metadata) or inline rounded image preview (`max-width 360 px`, `radius 8 px`) | `S01`, `S02`, `S11` |
| **Emoji Reaction Pill** | Rounded pill (`radius 12 px`, `height 24 px`, `padding 0 8 px`), `#F2F2F2` default or `#E8F5FA` with `1 px` `#1264A3` border when active/user-reacted | `S01`, `S02`, `C03` |
| **Thread Reply Summary Bar** | Row of up to 4 mini `24×24 px` rounded avatars, bold `#1264A3` `N replies` link, muted `Last reply ...` text | `S01`, `S02`, `S09` |
