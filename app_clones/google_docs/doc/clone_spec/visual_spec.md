# Google Docs (Web Desktop — Material Design 3 Refresh) Visual Specification

> **Reference Target:** Google Docs Web (`web_desktop`, `1440×900`), Material Design 3 Refresh (Mar 2023) + 2024–2026 Updates through November 2026.
> **Theme:** Strictly Light Mode (official Google Help Center `answer/9955476` confirms Dark Theme is mobile-only).
> **Color Tokens:** Every hex code referenced here is programmatically sampled in [`design_tokens.json`](./design_tokens.json).

---

## 1. Window Shell & Pane Architecture

Google Docs Web uses a stacked **Top Chrome + Flexible 3-Region Workspace** layout (`S01`, `S02`, `S03`, `S05`, `S10`):

```text
┌────────────────────────────────────────────────────────────────────────────┐
│ [Docs Icon]  Title Input  [.MD?]  ☆  📁  ☁   [Avatars] 🕒 💬 📹 [Share▾] ○ │  64px Top Header
│              File  Edit  View  Insert  Format  Tools  Extensions  Help     │  (in same 64px stack)
├────────────────────────────────────────────────────────────────────────────┤
│  ╭──────────────────────────────────────────────────────────────────────╮  │  40px Pill Toolbar
│  │ 🔍 ↩ ↪ 🖨 A✓ 🖌 100%▾ | Normal▾ | Arial▾ | - [11] + | B I U A 🖍 ...  │  │  (radius 24px, #F3F6FC)
│  ╰──────────────────────────────────────────────────────────────────────╯  │
├────────────────────────────────────────────────────────────────────────────┤
│  ▽━━━━━━━━━━━ 1 ━━━ 2 ━━━ 3 ━━━ 4 ━━━ 5 ━━━ 6 ━━━ 7 ━━━━━━━━━━━▽          │  22px Horizontal Ruler
├────────────────┬──────────────────────────────────────────┬────────────────┤
│ Left Panel     │ Central Document Scroll Viewport         │ Right Region   │
│ (Collapsible)  │ • Paged mode: #FAFCFD canvas, centered   │ • Inline right │
│ 248px width    │   816×1056px white sheet w/ 1px #D7D9DA  │   margin cards │
│ • Document     │   border + 96px (1") margins (S01, S10)  │   OR           │
│   Tabs &       │ • Pageless mode: #FFFFFF continuous      │ • 300px Drawer │
│   Subtabs +    │   canvas, ~768px readable measure,       │   (Comments,   │
│   Outline (S03)│   optional 240px cover image (S02, S03)  │   Table/Image  │
│                │                                          │   Properties)  │
└────────────────┴──────────────────────────────────────────┴────────────────┘
```

### 1.1 Top Header Bar (`64px` height, `#FAFCFD` in Paged / `#FFFFFF` in Pageless — `S01`, `S02`, `S05`, `S06`)
- **Left cluster:**
  - **Google Docs Icon** (`36×36px` container, `#2684FC` folded-corner sheet with 3 white horizontal lines — `S02`).
  - **Two-row Title + Menu stack** (adjacent to icon):
    - **Row 1 (Title Row, `30px` height):**
      - Inline editable document title (`18px` Google Sans/Roboto regular, `#1F1F1F`; defaults to `Untitled document` on blank docs — `S04`). Hover reveals subtle rounded outline (`1px #747775`, radius `4px`).
      - Optional format badge pill immediately right of title: e.g., filled blue `.MD` pill (`#1157CE` fill, white bold `11px` text, radius `4px` — `S06`).
      - Subtle icon action cluster (`18px` icons, `#444746`): Star (`☆`), Move to folder (`📁`), Document cloud status (`☁` check or `Saving...` text in `S15`).
    - **Row 2 (Menu Bar, `24px` height):**
      - `File`, `Edit`, `View`, `Insert`, `Format`, `Tools`, `Extensions`, `Help` (`14px` regular `#1F1F1F`, horizontal padding `7px`, hover pill `#E8EBEE`, radius `4px` — `S01`, `S02`, `S07`).
- **Right cluster (`S02`, `S05`, `S06`):**
  - Optional active collaborator circular avatar stack (`28px` circles with colored ring borders — `S05`, `S06`).
  - Icon buttons (`36×36px` circular hover targets, `#3A3D3B` icons): Version history clock (`🕒`), Open comment history (`💬`), Google Meet call dropdown (`📹 ▾`).
  - **Signature Share Split Pill (`S02`, `S05`, `S06`):** `#C2E7FF` fill, `40px` height, `20px` full pill radius, `#002760` lock/people icon + `Share` (`14px` medium) + subtle vertical `1px` white divider + dropdown chevron (`▾`).
  - Current user circular avatar (`32px`, far right).

### 1.2 Left Document Tabs & Outline Panel (`248px` width, collapsible — `S01`, `S03`, `C01`)
- **Collapsed State (`S01`, `S02`, `S06`, `S15`):** A single floating circular/rounded-square icon button (`36×36px`, `#F0F4F9` subtle circle hover, bulleted-outline icon) pinned at top-left below the ruler (`x=16, y=16` relative to viewport). When multiple tabs exist in Pageless cover-image view, displays a compact pill `[≡ 5]` overlaid on top-left of the cover banner (`S14`).
- **Expanded State (`S03`, `C01`):**
  - Pure `#FFFFFF` surface separated from the editor viewport by a `1px #D7D7D8` vertical hairline (`S03`).
  - Top row: Back-arrow collapse button (`←`).
  - Header row: `Document tabs` (`14px` medium `#444746`) + right-aligned `+` button (Add tab).
  - **Tab Tree List (up to 3 nesting levels: Tab → Subtab → Sub-subtab):**
    - Row height `34px`, full pill radius (`17px`), `12px` horizontal inset.
    - **Active Tab (`S03`):** `#D2E2FD` pill fill, `#001338` medium text, expand/collapse chevron (`▾`/`▸`) if children exist, custom emoji or default doc icon, and hover/active `⋮` options menu trigger.
    - **Hovered Inactive Tab (`S03`):** `#ECECED` pill fill.
    - **Nested Subtabs (`S03`):** Indented `20px` per level with subtle icon + title; optional comment count pill badge on the right (gray `#E3E5E4` circular badge e.g. `3`, `7`).
  - Below the active tab (or in Outline view): Document Outline listing H1–H6 headings indented by heading level; clicking smooth-scrolls to that heading.

### 1.3 Horizontal & Vertical Rulers (`22px` height / `22px` width — `S02`, `S10`, `S15`)
- **Surface:** `#FFFFFF` track bounded on the bottom by a `1px #AFB1B0` hairline (`S02`).
- **Ticks:** Inch markers (`1`, `2`, `3`, ..., `7`) with minor `1/8"` ticks and medium `1/2"` ticks; grayed-out margin zones outside left (`0"–1"`) and right (`6.5"–7.5"`) margins (`S10`).
- **Interactive Blue Indent Handles (`#3D7DEE` — `S02`, `S10`):**
  - Left side: Flat horizontal rectangle (`12×4px`) on top = **First Line Indent**; downward triangle (`12×7px`) directly beneath = **Left Indent**.
  - Right side: Downward triangle (`12×7px`) = **Right Indent**.
- **Vertical Ruler (`S10`):** Optional `22px`-wide left vertical track in Paged mode showing top/bottom page margin zones and inch ticks.

### 1.4 Central Document Viewport (`S01`, `S02`, `S03`, `S10`, `S14`)
- **Paged Mode (Default — `S01`, `S04`, `S10`):**
  - Backdrop canvas `#FAFCFD`.
  - Centered vertical stack of white `#FFFFFF` page sheets (`816×1056px` for US Letter `8.5"×11"` at `96dpi`, `0px` corner radius, `1px #D7D9DA` border, `16px` vertical gap between pages).
  - Default `1"` (`96px`) padding on all four sides → `624px` editable content column.
  - Optional Header & Footer bands inside top/bottom margin areas separated by a subtle dotted blue rule when active.
  - Optional Left-Margin Line Numbers (`#1E49BA`, `10pt` right-aligned in left margin — `S16`).
- **Pageless Mode (`S02`, `S03`, `S05`, `S14`, `S15`):**
  - Continuous `#FFFFFF` full-bleed canvas with no page breaks or page borders.
  - Optional **Cover Image** at very top (`~240px` tall, `16px` rounded corners, full width inside horizontal gutter — `S03`, `S14`).
  - Centered readable prose column (`~768px` default medium text width; configurable Narrow / Medium / Wide in `View > Text width`), while wide tables and images can overflow horizontally with smooth scroll.

### 1.5 Right Margin & Docked Sidebars (`S01`, `S02`, `S05`, `S10`, `S13`, `C04`)
- **Inline Margin Comment Cards (`S01`, `S02`, `C04`):**
  - Float in the right margin aligned vertically with their anchored text highlight (`268px` wide, `12px` corner radius).
  - **Inactive card:** `#EDF2FA` / `#E9EEF6` fill, no shadow, shows author avatar (`28px`), author name (`13px` medium), timestamp (`11px` muted), body with `#1155CC` `@mentions`, reply divider (`4 replies` / `1 more reply`), and optional emoji reaction pills (`S02`).
  - **Active card (`C04`):** Elevates to `#FFFFFF` with soft drop shadow, shifts slightly leftward toward the page edge, reveals Resolve (`✓`), More (`⋮`), and inline `Reply or add others with @` pill input.
  - **Minimized state (`C04`):** Cards collapse to compact floating circular avatar clusters (`28px`) on the right edge; hovering peeks the thread card.
- **Docked Right Sidebars (`300px` wide, `16px` corner radius or edge-docked panel):**
  - **Comments Sidebar (`S05`, `C04`):** `#F0F4F9` surface, header `Comments` + Close (`×`), segmented tabs `All comments` | `For you` (active blue `#1156CF` bottom indicator bar + search icon `🔍`), rounded filter dropdowns `All types ▾` and `All tabs ▾`, and stacked comment cards (including `#D3E3FD` `Assigned to you` header strips).
  - **Table Properties Sidebar (`S10`):** `#FFFFFF` surface, blue table icon + `Table properties` + `×`, 6 collapsible accordions (`Quick layouts`, `Table`, `Column`, `Row`, `Cell`, `Color`).
  - **Image Options Sidebar (`S13`):** `#FFFFFF` surface, blue image icon + `Image options` + `×`, collapsible accordions (`Size & rotation`, `Text wrapping` with 5 visual thumbnail buttons, `Position`, `Recolor`, `Adjustments`).

---

## 2. Toolbars & Formatting Controls

### 2.1 Main M3 Pill Formatting Toolbar (`S01`, `S02`, `S03`, `S05`)
- **Container:** Full-width rounded pill (`height: 40px`, `border-radius: 24px`, `margin: 0 16px`, background `#F3F6FC` / `#EDF2FA`).
- **Button Anatomy:** `28×28px` icon hit targets (`4px` radius), `#3A3D3B` (`#444746`) Material Symbols glyphs (`18px` visual size). Hover state: `#E1E7F0` rounded rectangle. Active/toggled state (e.g., Bold active): `#D3E3FD` fill with `#001D35` glyph. Groups separated by `1px × 20px` `#C7C7C7` vertical dividers.
- **Canonical Left-to-Right Control Order (Verified in `S02`, `S01`, `S05`):**
  1. **Utilities Group:**
     - Search menus / Tool Finder (`🔍`, `Option+/` / `Alt+/`)
     - Undo (`↩`)
     - Redo (`↪`)
     - Print (`🖨`)
     - Spelling and grammar check (`A✓` — visible in `S01`, `S04`, `S07`)
     - Paint format (`🖌`)
     - Zoom dropdown (`100% ▾` — 50%, 75%, 90%, 100%, 125%, 150%, 200%, Fit)
  2. **Text Style & Font Group:**
     - Styles dropdown (`Normal text ▾` — Normal text, Title, Subtitle, Heading 1–6; each has submenu `Apply ...` / `Update ... to match`)
     - Font family dropdown (`Arial ▾` — renders each font name in its own typeface)
     - Font size stepper (`−` `[ 11 ]` `+` — numeric box with `1px #747775` border, `4px` radius, `32×24px` editable input)
  3. **Inline Text Formatting Group:**
     - Bold (`B`), Italic (`I`), Underline (`U`)
     - Text color (`A` with `3px` active color bar underneath → opens 8×10 color swatch popover)
     - Highlight color (highlighter icon with color bar → opens 8×10 color swatch popover + `None`)
  4. **Insert & Annotate Group:**
     - Insert link (`🔗`)
     - Add comment (`💬+`)
     - Insert image (`🖼`)
  5. **Paragraph, Lists & Spacing Group:**
     - Align & indent split dropdown (Left / Center / Right / Justify icon + `▾`)
     - Line & paragraph spacing (`↕≡` — 1.0, 1.15, 1.5, Double, Add/Remove space before/after paragraph, Keep with next, Keep lines together)
     - Checklist split button (checkbox icon + `▾` for strikethrough vs non-strikethrough style)
     - Bulleted list split button (bullets icon + `▾` for 6 bullet presets)
     - Numbered list split button (numbers icon + `▾` for 6 numbering presets)
     - Decrease indent (`⇤`), Increase indent (`⇥`)
     - Clear formatting (`T\`)
  6. **Overflow & Right-Pinned Controls:**
     - Responsive overflow ellipsis (`⋮` or `⋯`) appears automatically when viewport narrows (`S01`, `S04`, `S05`).
     - **Editing Mode Pill/Dropdown (far right):**
       - `Editing` (pencil icon + `▾` — transparent on toolbar pill, or full label in wide mode `S06`)
       - `Suggesting` (highlighted `#D3E3FD` rounded pill with comment-pencil icon + `Suggesting ▾` — `S05`)
       - `Viewing` (eye icon + `Viewing ▾`)
     - Vertical divider + **Hide menus chevron** (`^` collapses the 64px top header bar; toggles to `v` to restore — `S01`, `S02`, `S05`).

### 2.2 Native `.MD` Markdown Mode Toolbar (`S06`)
When editing a `.md` file, the toolbar simplifies to Markdown-native controls: `Search menus | Undo | Redo | Print | Spellcheck | Zoom | Styles (Normal/H1-H6) | Bold | Italic | Link | Comment | Image | Checklist | Bulleted list | Numbered list` + right-aligned `Editing ▾ | ^`.

### 2.3 Top Menu Bar — Verified `Insert` Menu Anatomy (`S07`, Nov 2026)
- Container: `#FFFFFF` elevated surface, `radius: 4px–8px`, `min-width: 260px`, subtle elevation shadow (`0 2px 6px 2px rgba(60,64,67,0.15)`), item height `32px`, hover fill `#E3E5E4`, left `18px` outline icon + `14px` label + right-aligned shortcut hint (`⌘K`, `⌘+Option+M`) or submenu arrow (`▸`).
- **Exact Groups (`S07`):**
  1. `Image ▸`, `Table ▸`, `Building blocks ▸`, `Smart chips ▸`, `Smart buttons ▸`, `Link (⌘K)`, `Drawing ▸`, `Chart ▸`, `Symbols ▸`
  2. `Tab`, `Horizontal line`, `Break ▸`, `Bookmark`, `Page elements ▸` → (`Table of contents`, `Header`, `Footer`, `Inline caption`, `Cross reference`, `Watermark`, `Page numbers ▸`, `Footnotes`)
  3. `Comment (⌘+Option+M)`

---

## 3. Floating Panels, Dialogs & Overlays

1. **Inline `@` Search Menu Popover (`S08`, `C02`):**
   - Triggered by typing `@` or clicking the subtle inline `@` glyph that appears next to the caret on an empty line (`C02`).
   - Inline ghost text `Search menu` renders in muted italic gray at the caret while the `#FFFFFF` popover (`width: ~320px`, `max-height: 400px`, `radius: 8px`, subtle border + shadow) opens directly below.
   - Uppercase section headers (`11px` medium `#5F6368`, right chevron `>`): `PEOPLE` (circular avatar + bold name + muted email), `SMART CHIPS` (`Date`, `Dropdown`, `Stopwatch`, `Timer`, `Task`, `Variable`, `Voting chip`, `Placeholder chip`), `BUILDING BLOCKS` (`Meeting notes`, `Email draft`, `Product roadmap`, `Review tracker`, `Project assets`, `Content launch tracker`, `Code block`), `FILES`, `CALENDAR EVENTS`, `PAGE COMPONENTS`.
   - Active/hovered row fill `#F1F3F5`.

2. **Blank Document Quick-Insert Chips (`S04`):**
   - On an empty document's first line, a horizontal row of soft pill buttons (`#EFF4F8` fill, `height: 36px`, `radius: 18px`, `14px` medium `#1F1F1F` + leading outline icon) appears to the right of the caret: `Meeting notes`, `Email draft`, `@ More` (and `Cover image` in Pageless mode — `C01`). Immediately disappears on the first typed character.

3. **Right-Edge Floating Selection Action Pill (`S05`):**
   - When text is selected or caret rests on a paragraph, a vertical `#FFFFFF` floating pill (`width: 36px`, `radius: 18px`, drop shadow) pins along the right edge of the content column with 3 blue icon actions (`#1A73E8`): **Add comment (`💬+`)**, **Add emoji reaction (`☺+`)**, **Suggest edits (`📝`)**.

4. **Inline Link Insert / Edit Popover (`S12`):**
   - Anchored directly under the selected word or caret (`width: ~340px`, `#FFFFFF`, `radius: 8px`, shadow).
   - Top row: Search/URL input with `🔍` icon, `Search or paste a link` placeholder, `2px #004BE5` focus ring (`radius: 4px`), and right-aligned `Apply` button. (When editing existing link or adding custom label, a second `Text` input sits above.)
   - Suggestion list: Heading matches (`TT Findings`), Google Drive files (with blue Docs / green Sheets / yellow Slides icons), web suggestions, and a bottom footer row `Headings and bookmarks >` separated by a `1px` divider.
   - Clicking an existing link displays a compact **Link Preview Card** showing favicon/Doc thumbnail, title, URL, and quick icon buttons (`Copy link`, `Edit link`, `Remove link`, plus `Tab to replace with chip` hint for Drive/3rd-party URLs).

5. **Image Selection Floating Toolbar (`S13`):**
   - Clicking an image renders a `2px #1A73E8` bounding frame with 8 square resize handles (4 corners + 4 edge midpoints) and top rotation stalk.
   - Directly below the image floats a `#FFFFFF` pill/card bar (`radius: 6px`, shadow) containing: 5 wrap mode icons (`Inline`, `Wrap text`, `Break text`, `Behind text`, `In front of text`, active icon highlighted in `#D3E3FD`), margin selector (`1/8" margin ▾`), position selector (`Move with text ▾` / `Fix position on page ▾`), and overflow (`⋮` → `All image options`, `Alt text`, `Replace image`, `Crop`).

6. **Pageless Cover Image Floating Toolbar (`S14`):**
   - Clicking the cover image outlines it in `#1A73E8` and reveals a bottom-left floating pill (`height: 36px`, `radius: 18px`, `#FFFFFF`, shadow) with 4 icons: `Change image` (opens dropdown: `Choose from stock images`, `Upload from computer`, `Search the web`, `Drive`, `Photos`, `By URL`), `Reposition`, `Alt text`, `Delete`.

7. **Color Picker Popover (Text Color & Highlight Color):**
   - Renders the official **8×10 color swatch grid** (`20×20px` circular swatches with `2px` gap, checkmark on active color — exact 80 hexes in `design_tokens.json`), a `None` reset button (for Highlight), and a `CUSTOM` row with `+` swatch button and eyedropper.

---

## 4. Document Content & Component Visuals

| Element | Visual Specification | Reference IDs |
| --- | --- | --- |
| **Normal Body Text** | Arial (fallback Arimo), `11pt` (`14.67px`), weight `400`, `#000000`, line height `1.15`, `0pt` before/after | `S01`, `S02`, `S05` |
| **Title & Subtitle** | Title: `26pt` (`34.7px`) regular `#000000`, `3pt` after. Subtitle: `15pt` (`20px`) regular `#666666`, `16pt` after | `S01`, `S02`, `S05` |
| **Headings H1–H6** | H1 `20pt` `#000000` (20/6pt); H2 `16pt` `#000000` (18/6pt); H3 `14pt` `#434343` (16/4pt); H4 `12pt` `#666666` (14/4pt); H5 `11pt` `#666666` (12/4pt); H6 `11pt` italic `#666666` (12/4pt). Pageless headings show left hover chevron (`v` / `>`) to collapse/expand section | `S01`, `S02`, `S15`, `C03` |
| **Hyperlinks** | `#1155CC` (`#0351CC`) with `1px` solid underline; clicking shows floating Link Preview & Edit card | `S06`, `S09`, `S12` |
| **Bulleted & Numbered Lists** | Indented `36pt` (`48px`) per nesting level with `18pt` hanging marker; bullet cycle `●` → `○` → `■`; numbered cycle `1.` → `a.` → `i.` | `S01`, `S02`, `S06` |
| **Interactive Checklists** | `14×14px` rounded square checkbox (`2px` radius, `#5F6368` border) with `10px` gap; checked state fills `#1A73E8` with white check and strikes through & mutes item text (or no-strike variant) | `S15`, `C03` |
| **Tables** | Default `1pt #A6A6A6` grid borders, `5pt` cell padding, white cells. Building Block tables use `#F1F3F4` shaded title row + typed header row with `14px` icons (`👤`, `TT`, `📄`, `📅`, `⌄`) and subtle `#D5D7DA` borders. Hovering left/top edges reveals row/column drag handles and `+` add bar | `S06`, `S09`, `S10` |
| **Smart Chips (People, Date, File, Placeholder)** | Inline rounded pill (`#E8EAED` fill, `10px` radius, `2px 8px` padding, `11pt` `#1F1F1F` text). Leading `14px` glyph/icon (circular avatar or none for People, Doc/PDF/Figma/Jira icon for Files, muted icon for Placeholders). Date chip renders formatted date (`Aug 1, 2024`) | `S03`, `S09`, `S12`, `S15`, `C02` |
| **Dropdown Status Chips** | Inline rounded pill (`6px` radius, `2px 8px` padding) with trailing `▾` caret. Uses semantic pastel fills + high-contrast dark inks: Gray `#E6E6E6/#313131`, Peach `#FFC8AA/#642200`, Yellow `#FFE59F/#372813`, Blue `#BEE1F6/#0641A3`, Green `#D4EDBB/#006A43`, Red `#FECFC8/#AB0000` | `S09` |
| **Code Block** | Full-width rounded card (`#EEF1F2` fill, `8px` radius, `12px 16px` padding). Top bar has subtle language selector (`Java ▾`, `PHP ▾`) on left and copy/refresh button on right. Monospace `10pt` syntax-highlighted text: keywords `#1C58BC`, comments `#871B4A`, numbers `#810B41`, identifiers `#222737` | `S11` |
| **Inline Code (`.MD` mode)** | Monospace font rendered in `#19903F` green without heavy background box | `S06` |
| **Horizontal Rule** | Full content-width `1px #CCCCCC` rule with `12px` vertical breathing space | `S07`, `S08` |
| **Comment Highlight** | Soft translucent `#FFF0D1` background behind commented text spans; intensifies to `#FFCA34` when that comment card is selected | `S01`, `S02`, `S05`, `C04` |
| **Suggesting Mode Diffs** | Inline inserted text rendered in `#006F21` green; deleted text rendered in `#006F21` green with single strikethrough; paired with a Suggestion card in the right margin featuring `✓` (Accept) and `×` (Reject) | `S05` |
| **Collaborator Caret** | `2px` solid vertical caret line (`#C5221F` or assigned peer color) capped at top with a small rectangular name flag (`#C5221F` fill, `11px` white label) that briefly displays on movement | `S06` |
| **Non-Printing Characters** | Optional toggle (`View > Show non-printing characters`, `⌘+Shift+P`): blue `#1E49BA` pilcrows (`¶`), middle dots for spaces (`·`), dashed blue lines labeled `Section break (continuous)` / `Column break` / `Page break` | `S16` |
| **Images & Cover Images** | Inline or wrapped crisp bitmap with blue 8-handle resize frame on click (`S13`). Pageless cover image is full-bleed rounded banner (`16px` radius, `240px` height) at document top (`S03`, `S14`) | `S03`, `S13`, `S14` |
