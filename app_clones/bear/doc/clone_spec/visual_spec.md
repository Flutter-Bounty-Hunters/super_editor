# Bear 3.0.7 (macOS) — Visual Specification

> **Target:** Bear `3.0.7` on macOS (post-v2.6 macOS 26 "Liquid Glass" refresh)  
> **Default Theme:** Red Graphite (Light)  
> **Scope:** Primary document window UI/UX only (no settings persistence, iCloud sync, export pipelines, or database backend).

---

## 1. Window Shell & Pane Architecture (`S01`, `S02`, `S03`, `S04`)

Bear uses an adaptive **3-pane desktop layout** that collapses cleanly into 2-pane (`^2`) or 1-pane Focus Mode (`^1`):

1. **Left Sidebar (~210 px, collapsible)** — *Liquid Glass Inset Style (`S03`, `S02`)*:
   - In v2.6+/3.0, the dark charcoal sidebar (`#2E3235`) is a **floating rounded container** (`~12 px` radius, `~8 px` inset from the window edge) rather than a flat edge-to-edge strip.
   - **Top row:** macOS traffic lights on the left; settings/preferences sliders icon (`≡`) on the top right.
   - **Primary Smart Sections:**
     - `Notes` (disclosure chevron `v`, document icon; expands to show `Untagged`, `Todo`, `Today`, `Locked`, `Pinned`)
     - `Archive`
     - `Trash`
   - **Tags Section:** Hierarchical list of `#tags`, each with a monochrome **TagCon** icon on the left, disclosure chevron `>`/`v` for nested tags, and a subtle pin icon on the right for pinned tags. Active row uses a rounded `#474747` pill highlight.

2. **Middle Note List (~290 px, collapsible)** — *(`S01`, `S03`)*:
   - White canvas (`#FFFFFF`) separated from the Editor by a crisp `1 px` vertical divider (`#E6E6E6`).
   - **Header bar (~52 px):** Active view title (`Notes ⌄` or TagCon + tag name `life ⌄`) on the left; two **circular frosted-glass buttons** on the right: **New Note** (square with pencil) and **Search** (magnifying glass).
   - **Note Cards:**
     - Vertical list with thin horizontal dividers between unselected items.
     - Each card shows: bold title (1 line), 2-line muted preview snippet (`#7D7D7D`), optional rounded media thumbnail, and muted relative timestamp (`Just now`, `19 minutes ago`, `Yesterday`) with optional red pin glyph.
     - **Selected Note Card:** Rounded inset card (`#F3F5F7`, `8 px` radius) with a **4 px vertical Bear-red accent bar (`#DA5052`)** flush along its left edge.

3. **Right Editor Pane (Flexible, fills remaining width)** — *(`S01`, `S02`, `S14`)*:
   - Pure white canvas (`#FFFFFF`), centered reading/writing column constrained to **`48 em` (~720 px)** max width (`S15`) with generous horizontal margins and vertical breathing room (~64–80 px top padding below toolbar, generous bottom overscroll space).
   - **Top-Right Floating Toolbar Capsule (`S01`, `S02`, `S14`):**
     - Positioned top-right (~14 px inset) inside a **Liquid Glass pill capsule** (`height: 36 px`, `radius: 18 px`, translucent white with subtle hairline border & soft elevation).
     - Contains 3 buttons left-to-right:
       1. **`BIU`** (bold `B`, serif italic `I`, underlined `U`) — toggles the bottom Formatting Bar.
       2. **`ⓘ`** (circle info icon) — toggles the Info Panel popover.
       3. **`⋮`** (vertical ellipsis) — opens the note actions menu.

---

## 2. Bottom Formatting Bar (`S05`)

Toggled by the top-right `BIU` button. Floats horizontally centered near the bottom edge of the editor pane (`~20–24 px` above bottom):
- **Surface:** Rounded pill/bar (`#EDEAEA`, `10 px` radius, `40 px` height, soft shadow).
- **Exact 10 Icons in 3 Visual Clusters:**
  1. **Structure:** `H⌄` (Headings dropdown H1–H6) · `[✓]` (Todo checkbox) · `•≡⌄` (Lists dropdown: unordered with red dots, ordered, quote, callout)
  2. **Inline Style:** `B` (Bold) · *`I`* (serif Italic) · `[Highlighter marker with red tip & pink stroke]` (Highlight)
  3. **Insert & More:** `[Chain link]` (Insert link) · `[3×2 Grid]` (Insert table) · `[Overlapping photo]` (Attach photo/file) · `⋮` (Overflow: underline, strikethrough, inline code, code block, line separator, footnote)
- Buttons with a small `⌄` chevron expand a submenu on click or long-press.

---

## 3. Floating Panels & Overlays

### Info Panel Popover (`S06`)
Anchored below the `ⓘ` button (tearable into a floating window on macOS). Rounded white card with a **3-tab segmented pill bar** at the top:
1. **Statistics (bar-chart icon):** 2×2 grid of light rounded stat cards (`Words`, `Characters`, `Paragraphs`, `Read Time`) with subtle top-right icons, followed by `Modification Date` and `Creation Date` rows.
2. **Table of Contents (outline icon):** Indented clickable list of all H1–H6 headings in the note with collapsible chevrons.
3. **Backlinks (reply-arrow icon):** Collapsible `Linked mentions` and `Unlinked mentions` showing note titles and context excerpts with Bear-red link text.

### In-Note Find & Replace Bar (`S13`)
Slides down across the top of the editor below the titlebar with a `1 px` bottom divider:
- Row 1: Search input (`🔍⌄`, match counter `1/16`, clear `×`), segmented `< | >` previous/next buttons, and dismiss `×`.
- Row 2 (in Find & Replace mode): Replacement input with **Bear-red focus border**, `Replace` and `All` buttons.
- Matches in document: active match highlighted bright yellow (`#FFEE58`), other matches soft blue (`#D2E3FC`).

### Autocomplete Popovers (`S12`)
- **Tag Autocomplete (`#st`):** Inline `#st` renders immediately inside a rounded `#E4E5E6` pill with the red caret inside. Floating white rounded card below shows rows of `[TagCon] [bold-matched-prefix + remainder]`. Selected row has light gray pill background and Bear-red TagCon.
- **WikiLink Autocomplete (`[[Title/`):** Same card aesthetic showing document icon + matching note titles (or chapter headings after `/`), with Bear-red document icon on the highlighted row.

---

## 4. Document Content & Component Visuals

| Element | Visual Spec | Reference |
| :--- | :--- | :--- |
| **Caret** | `2 px` wide vertical bar in Bear Red (`#DA5052`). | `S01`, `S12`, `S14` |
| **Headings (H1–H6)** | Bold geometric sans (`#444444`). When caret is on the heading line, a muted gray left-gutter icon (`≡₁`–`≡₆`) appears outside the left column edge; clicking it opens the Heading/Folding menu. Hidden when caret leaves. | `S11`, `C01` |
| **Folded Section** | Left-margin chevron (`>` folded, `v` expanded on hover/gutter) + rounded light-gray **`...` ellipsis pill** immediately trailing the folded heading or parent list item. | `S02`, `S10` |
| **Unordered Lists** | 4-level cyclic Bear Red (`#DA5052`) bullet progression: Level 0 filled circle (`●`), Level 1 hollow circle (`○`), Level 2 filled diamond (`◆`), Level 3 hollow diamond (`◇`). | `S10` |
| **Ordered Lists** | Standard numbered list (`1.`, `2.`, …) aligned cleanly with hanging indent. | `S10` / FAQ |
| **Todo Checkboxes** | Rounded square outline (`16×16 px`, `4 px` radius). **Checked state:** muted light-gray square with checkmark + **muted gray text (`#9E9E9E`) with NO strikethrough**. | `S01`, `S10` |
| **Inline Styles** | **Bold** (`#444444`, w700), *Italic*, **Underline** (dark text with **Bear-red underline**), ~~Strikethrough~~ (muted gray `#9E9E9E` with strike line), **Highlight** (`#FAF1A0` rounded pill), `` `inline code` `` (`RobotoMono` on `#F3F5F7` pill). All styles nest freely—including inside headings and table cells (`S19`, `S18`). | `S01`, `S18`, `S19`, `C01` |
| **Links, Edit Popover & Previews** | Inline links render in Bear Red (`#DA5052`) with a trailing slanted red pencil `✎`. Editing reveals `[Title](✎)` and opens the speech-bubble **Edit Link** popover (`Title`, `URL`, `Show Preview`, `Cancel`, Bear-red `Done`). Enabled previews render as a bordered card with hero thumbnail, title, domain, and lower-right `✎` (`S16`). WikiLinks (`[[Title]]`) use muted gray brackets and Bear-red text. | `S01`, `S13`, `S16` |
| **Inline `#Tags`** | Light gray rounded pill (`#E4E5E6`, `12 px` radius) containing optional small TagCon icon + tag text; scales to match heading size (`S18`). | `S01`, `S12`, `S18` |
| **Footnotes** | Inline Bear-red superscript numeral (`¹` in `S19`) linked to numbered `[^1]: ...` block at note bottom. | `S19` |
| **Blockquotes** | Left-margin vertical accent bar in theme color; regular body typography with no shaded fill or forced italic. | FAQ |
| **Callouts (5 Types)** | Rounded card (`6 px` radius), `4 px` colored left accent bar, subtle tinted fill + hairline border, colored icon + bold title row, rich body content below: **Note** (`#4479B2` / `#F7FBFF`), **Tip** (`#61B147` / `#F8FEF5`), **Important** (`#B243B3` / `#FFFAFF`), **Warning** (`#FABC02` / `#FEFDF0`), **Caution** (`#FF8300` / `#FFF8F1`). | `S01`, `S07` |
| **Tables** | Rounded outer border (`#DFDFE2`, `6 px` radius), bold dark header row on `#F3F5F7`, alternating `#FFFFFF` / `#F3F5F7` rows, Left/Center/Right column alignment (`S18`), rich cell formatting, hover/focus `⋮` cell menu. | `S08`, `S18`, `S02` |
| **Code Blocks** | Rounded `#F3F5F7` box (`6 px` radius), muted faint gray ```` ``` ```` delimiters + language tag (`py`), `RobotoMono-Regular` with syntax highlighting. | `S09` |
| **Images, GIFs & PDFs** | Images render inline with hover bottom-right resize handle (auto-snapping to sibling image widths). GIFs show a bottom-right `GIF` badge pill (`S17`). PDFs toggle between compact metadata chip (`PDF · size · date`) and full-page preview card (`S17`). | `S01`, `S17`, `S19` |
| **Math & Mermaid** | Inline `$source$` pill beside live equation; block `$$source$$` box above centered equation; ```` ```mermaid ```` code block above rendered diagram (`S21`). | `S21` |
| **Horizontal Rule** | Crisp `1 px` light-gray line spanning the document column width with generous vertical padding. | `S13` |
