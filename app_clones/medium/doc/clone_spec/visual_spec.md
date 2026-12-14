# Medium Web Story Editor — Visual Specification

> **Target Anchor:** Medium Web Story Editor (`M2`, Nov 2026 refresh) · Desktop Web (`1440×900` reference viewport)
> **Default Theme:** Light (`#FFFFFF` pure white canvas, `#292929` ink, `#1A8917` green primary actions), with Nov 2026 CSS `light-dark()` Dark Mode (`#171717` canvas) reference tokens in [`design_tokens.json`](design_tokens.json).

---

## 1. Window Shell & Pane Architecture

Medium's Story Editor is the archetypal **distraction-free, single-column publishing canvas**. Unlike note-taking workspaces (Bear, Obsidian) or ribbon suites (Google Docs), it has **no sidebar, no persistent formatting toolbar, no footer status bar, and no horizontal header border** (`S01`, `S02`).

```text
+------------------------------------------------------------------------------------------------------+
|  [Max-width 1032px centered top bar, height 65px, pure #FFFFFF, NO bottom divider]                   |
|  Medium   Draft in <Author>  Saved                         [ Publish ]   •••   🔔   (Avatar 32px)    |
|  (or: "1 word" / "42 words" while text is selected — S01)                                            |
+------------------------------------------------------------------------------------------------------+
|                                                                                                      |
|           Left Gutter (~90px)   |         Centered Story Column (max-width 700px text)               |
|                                 |                                                                    |
|                     Title       |   How to write on Medium?                           (42px serif)   |
|                  Subtitle       |   Subtitle goes here                                (24px muted)   |
|                                 |                                                                    |
|                       (+)       |   [Empty paragraph shows circular 32px '+' trigger]                |
|                                 |                                                                    |
|                        TK       |   Body paragraph with classic 21px serif prose...                  |
|                                 |   (Outset images expand to 1000px; full-bleed spans 100% viewport) |
+------------------------------------------------------------------------------------------------------+
```

### 1.1 Top Header Bar (`S01`, `S02`)
- **Geometry:** Height `65px`, centered container `max-width: 1032px` with `20px` horizontal padding, background `#FFFFFF` with **zero bottom border or elevation shadow**.
- **Left Cluster (left to right):**
  1. **Brand Wordmark (`S01`):** High-contrast bold editorial serif `Medium` wordmark (`#000000` / `#292929`, ~28px tall). *(Note: replaced the older 3-dot geometric monogram visible in pre-2024 captures `S02`/`S12`.)*
  2. **Status Slot (16px right of wordmark):**
     - **Default / Idle (`S02`):** `Draft in <Author Name>` (`14px` regular sans `#292929`) followed by `Saved` or `Saving...` (`14px` regular sans `#757575`, 12px gap).
     - **Active Text Selection (`S01`):** Replaces the draft status inline with a live selection word count (`1 word`, `14 words`) in `14px` sans `#292929`.
- **Right Cluster (left to right, 18–20px gaps):**
  1. **`Publish` Pill Button (`S01`):** Fully rounded pill (`border-radius: 999px`), height `25px`–`28px`, horizontal padding `12px`, solid Medium green `#1A8917`, white sans label `13px` (`Publish` for drafts; `Save and publish` when editing a published story). Dimmed/disabled opacity (`~0.35`) when the draft is completely empty.
  2. **Overflow Menu Trigger (`...`):** Three horizontal dots (`#757575`, hover `#292929`) opening the settings/utility dropdown (`S12`).
  3. **Notifications Bell (`S01`):** 1px-stroked outline bell icon (`#757575`). *(Excluded from functional scope in clone; static decorative chrome or omitted cleanly if non-functional.)*
  4. **User Avatar (`S01`):** `32×32px` circular profile photo (`border-radius: 50%`).

### 1.2 Document Canvas & Responsive Breakouts (`S01`, `S02`, `S11`)
- **Primary Text Column:** Horizontally centered, `max-width: 740px` (`700px` inner text width with `20px` side padding).
- **Left Margin Gutter:** Unbounded whitespace to the left of the 700px column hosts three contextual micro-elements that never shift text layout:
  1. **Positional Title/Subtitle/Kicker Guide (`S02`, `C01`):** Right-aligned muted sans labels (`Kicker`, `Title`, `Subtitle`, `12px`, `#757575`) separated from the text edge by a `1px` vertical hairline `#E6E6E6` positioned `16px` left of the column edge. Appears while the caret is inside the title/subtitle/kicker block or while empty placeholders are active.
  2. **Circular `+` Block Inserter (`S06`):** `32×32px` circle (`1px` stroke `#292929`, transparent/white fill, centered thin `+` cross) centered vertically on any empty focused paragraph, offset `~46px` left of the text column edge.
  3. **`TK` Left-Margin Warning (`S07`):** Bold uppercase amber sans label `TK` (`13px`, weight `700`, `#E7AF0D`) aligned horizontally with the first line of any paragraph containing the token `TK`.
- **Wide / Breakout Media Tracks:** Images support up to four alignment widths (`S08`, Help Center `215679797`):
  - **Left-inset / Float-left** (for narrower images; wraps body prose to the right)
  - **Column-width (`700px`)** (default; flush with body prose)
  - **Outset / Wide (`1000px`)** (extends `150px` symmetrically into both margins)
  - **Full-bleed (`100vw`)** (edge-to-edge across the entire viewport)

---

## 2. Toolbars & Formatting Controls

Medium has **zero persistent formatting bars**. Every formatting control is ephemeral and floats directly adjacent to the active block or selection.

### 2.1 Floating Dark Text Selection Toolbar (`S01`, `S03`, `S04`, `S05`, `C03`)
Appears horizontally centered **above** any non-empty text selection, with a centered downward-pointing `8px` triangle caret (`#272726`) pointing to the selection midpoint.
- **Container Visuals:** Height `44px`, `border-radius: 5px`, subtle vertical dark charcoal gradient `#30302E` (top) → `#2A2A29` (middle) → `#272726` (bottom), crisp drop shadow.
- **Exact Left-to-Right Button Order & Grouping:**
  1. **Group 1 — Inline Formatting:**
     - `B` — Bold (bold serif `B`). **Enabled (`#FFFFFF`)** on body paragraphs, lists, and blockquotes; **dimmed/disabled (`#616160`)** on Titles, Subtitles, Kickers, Headers, Subheaders, and Pull Quotes (`S03`, `C03` frame 4).
     - `i` — Italic (italic serif `i`). Same enabled/disabled rules as Bold (`S03`, `C03`). Inside a Blockquote (which is italic by default), toggles de-italicization.
     - `🔗` — Link (45°-angled two-link chain icon). Enabled (`#FFFFFF`) across all text blocks including Headings and Pull Quotes (`S03`, `C03`).
  2. **Vertical Divider (`1px × 24px`, `#565655`)** (`S03`).
  3. **Group 2 — Block Formatting:**
     - **Large `T`** — Header / Title (tall serif `T`). Toggles large heading (or `Title` if on line 1).
     - **Small `T`** — Subheader / Subtitle / Kicker (shorter serif `T`). Toggles subheading (or `Kicker` above Title, or `Subtitle` below Title).
     - **`“`** — Quote (paired stylized double opening quotation marks). Cycles `Normal → Blockquote → Pull Quote → Normal`.
     - **Drop Cap (`T` + 3 horizontal lines)** *(CONTEXTUAL — ONLY rendered when the selection includes the start of a normal body paragraph!)* Compare `S04`/`S05` (present at paragraph start) vs. `S01` (absent on mid-paragraph word `"Google"`) and `S03` (absent on subheader).
  4. **Vertical Divider (`1px × 24px`, `#565655`)** (`S03`, `S04`).
  5. **Group 3 — Collaboration:**
     - **Private Note Icon** — White filled speech bubble containing a dark padlock silhouette (`S03`, `S04`, `S05`).
- **Active State Color:** Any active format highlights its icon glyph in soft pastel green **`#B5E5A4`** (`S03` active small `T`, `S05` active Drop Cap).
- **Inline Link Input State:** Clicking `🔗` (or pressing `⌘K` / `Ctrl+K`) replaces the icon row inside the same dark `44px` floating container with a transparent inline text input (`Paste or type a link...`, white text, muted gray placeholder) and a right-aligned `×` close icon. Pressing `Enter` applies the link and restores/dismisses the toolbar; pressing `Esc` cancels.

### 2.2 Left-Gutter `+` Block Insert Menu (`S06`, Official Docs)
- **Collapsed State (`S06`):** Single circular `32×32px` `1px`-outlined `+` button in the left gutter on empty focused paragraphs.
- **Expanded State:** Clicking `+` rotates the `+` icon `45°` into an `×` dismiss icon and reveals a horizontal row of **6 circular `32×32px` `1px`-outlined icon buttons** (extending rightward over the empty line, hiding any placeholder text while open). From left to right with exact official tooltip labels:
  1. **Add an image** — Camera / picture frame outline icon (opens file picker; supports multi-select for grids).
  2. **Add an image from Unsplash** — Magnifying glass / Unsplash icon (replaces line with inline prompt `Type keywords to search Unsplash, and press Enter`).
  3. **Add a video** — Play triangle inside rounded rectangle (replaces line with inline prompt `Paste a YouTube, Vimeo, or other video link, and press Enter`).
  4. **Add an embed** — `< >` angle brackets icon (replaces line with inline prompt `Paste a link to embed content from another site (e.g. Twitter) and press Enter`).
  5. **Add a new code block** — `{ }` curly braces icon (immediately inserts a syntax-highlighted code block).
  6. **Add a new part** — Horizontal dashed/three-dot section separator icon (inserts centered `·  ·  ·` divider and places caret on a new paragraph below).
  - *Visual note:* Uncaptured exact stroke weight/color of the expanded 6-icon green vs. dark-gray outline hover states is logged in [`unknowns.md`](unknowns.md) (pragmatic guidance: `#1A8917` Medium green outline/glyph for the 6 expanded circles, `#292929` for the rotated `×` close circle).

### 2.3 Floating Dark Image Toolbar (`S08`)
Clicking any image outlines the image with a `2–3px` solid Medium green selection ring (`#0F730D`, `S14`) and displays a dark floating toolbar centered above the image (`#30302E → #272726`, height `44px`, `border-radius: 5px`, downward caret):
- **Placement Icons (left to right, active icon `#B5E5A4`, inactive `#FFFFFF`):**
  1. *(Conditional)* **Left-inset / Wrap** (only shown for narrower images when applicable)
  2. **Column-width** — Square box with top and bottom horizontal bars (`S08`, active `#B5E5A4`)
  3. **Outset / Wide** — Wider rectangle extending past top/bottom bars (`S08`)
  4. **Full-bleed** — Full-width rectangle over short bottom bar (`S08`)
  *(Per official Help Center `215679797`, an image must be ≥1192px wide for all wide/full-bleed placement options to appear.)*
- **Vertical Divider (`1px × 24px`, `#565655`)**
- **`Alt text` Button:** Plain white sans text label (`14px`) opening an inline/modal alt-text description editor.

---

## 3. Floating Panels, Dialogs & Overlays

### 3.1 Top-Right Overflow Dropdown (`...`) (`S12`)
White elevated popover (`width: ~240px`, `border-radius: 4px`, `1px` border `#CDCECC`, soft drop shadow, upward triangle pointer anchored under `...`). Divided into two sections by a `1px` horizontal hairline:
- **Section 1:** `Add to publication`, `Share draft link`, `Share to X` *(formerly Twitter)*, `Manage unlisted setting`, `Change featured image`, `Change display title / subtitle`, `Change topics` *(formerly tags)*, `See revision history`, `More settings`
- **Section 2:** `Hints and keyboard shortcuts`, `More help`

### 3.2 Code Block Language Selector Popover (`S09`, `C02`)
- **Trigger:** Top-left inside focused code block (`Auto (<DetectedLang>) ⌄` or `<SelectedLang> ⌄` or `None ⌄`, `12px` sans `#686868`).
- **Popover (`C02`):** White elevated scrollable menu (`width: ~180px`, `max-height: ~240px`, `border-radius: 4px`, soft shadow, upward pointer caret).
- **Order of Items:** `None`, `Auto (<DetectedLang>)` (with right-aligned checkmark `✓` when active), followed by 36 alphabetically sorted languages (`Bash`, `C`, `C++`, `C#`, `CSS`, `Diff`, `Go`, `GraphQL`, `HTML, XML`, `Java`, `JavaScript`, `JSON`, `Kotlin`, `Less`, `Lua`, `Makefile`, `Markdown`, `Objective-C`, `Perl`, `PHP`, `Python`, `R`, `Ruby`, `Rust`, `SCSS`, `Shell`, `SQL`, `Swift`, `TOML, INI`, `TypeScript`, `Visual Basic`, `WebAssembly`, `YAML`, etc.).

### 3.3 Story Preview / Publish Overlay (`S13`) & Featured Image Picker (`S14`)
- **Story Preview Overlay (`S13`):** Full-viewport white modal (`#FFFFFF`) with top-right `×` dismiss icon and a centered two-column layout:
  - *Left (`Story Preview`):* `16:9`-ish preview thumbnail box with centered translucent dark pill `Change preview image` (opens `S14` Featured Image Picker), followed by bottom-bordered editable Display Title (`bold sans`) and Display Subtitle (`muted sans`) inputs and helper caption.
  - *Right (`Publishing to: <Author>`):* Up to 5 topic/tag chips inside a `#FAFAFA` bordered box (`#D5D5D5`), subscriber email & metering checkboxes (`#10740E` checked green), solid green `Publish now` button (`#1A8917`), and muted `Schedule for later` link.
- **Featured Image Picker (`S14`):** Clean dialog titled `Select one of your images to feature.` showing a horizontal thumbnail grid of images already in the story (`#0F730D` 3px green frame around the chosen image) and an outlined pill `Done` button below a hairline divider.

### 3.4 Inline Typeahead Menus, Keyboard Shortcut Help Bar & Tracked Edits Bar
- **`@Mention` Popover:** Triggered by typing `@` + characters; white elevated dropdown listing matching users (avatar + full name + `@handle`). Selecting inserts a green non-editable mention chip (`#1A8917`).
- **`:Emoji:` Popover:** Triggered by typing `:` + query (e.g., `:star`); compact dropdown listing matching Unicode emojis + shortcodes.
- **Keyboard Shortcuts Bar (`⌘?` / `Ctrl+?`):** Fixed bottom horizontal cheat-sheet overlay listing core formatting shortcuts with an `×` dismiss button (exact styling logged in [`unknowns.md`](unknowns.md)).
- **Tracked Edits Bar (`S15`, Nov 2026):** Floating rounded pill bar anchored near top of story during editor review (`<Avatar> 0 of 4 edits reviewed | Keep the rest (#1A8917) | < 1 of 4 > | [Changes | Original | Latest] segmented pill | ...`), pairing with yellow-underlined inline diffs.

---

## 4. Document Content & Component Visuals

| Element | Visual Specification | Reference IDs |
| --- | --- | --- |
| **Kicker** | `20px` regular sans-serif (`#6B6B6B`), positioned exclusively on the line immediately above `Title`; shows muted `Kicker` label + `#E6E6E6` vertical guide in left gutter when focused. | `C01` |
| **Title** | `42px` editorial serif (`#292929`, line-height `1.25`), weight `400`, top of story; shows muted `Title` label + `#E6E6E6` vertical guide in left gutter when empty/focused. | `S01`, `S02`, `C01` |
| **Subtitle** | `24px` regular sans-serif (`#6B6B6B`, line-height `1.35`), positioned immediately beneath `Title`; shows muted `Subtitle` label + `#E6E6E6` vertical guide in left gutter. | `S02`, `C01` |
| **Header (Large `T`)** | `32px` bold sans-serif (`#292929`, weight `700`, tight line-height `1.15`), generous top margin (`36–40px`). Bold/italic disabled. | `C01` |
| **Subheader (Small `T`)** | `24px` bold sans-serif (`#292929`, weight `700`, line-height `1.22`), top margin `28–32px`. Bold/italic disabled (`S03`). | `S01`, `S03`, `C01` |
| **Body Paragraph** | `21px` classic serif (`#292929`, line-height `1.58`), `29px` vertical gap between paragraphs; supports **Bold**, *Italic*, underlined **Links** (`#292929` with 1px underline), `inline code`, `@mentions` (`#1A8917`), numeric superscripts (`6⁷`), and em-dashes (`—`). | `S01`, `S04`, `S07`, `C02` |
| **Drop Cap Paragraph** | First character rendered as a `~60px` tall bold initial letter (`#292929`) floated left across 2 lines of body serif prose; clicking letter outlines it in `#0F730D` green for optional custom image drag-drop. | `S05`, `C03` |
| **Blockquote (1× `“`)** | `21px` italic serif (`#292929`), `3px` solid dark left vertical bar (`#292929`), `20px` left padding, slight negative outer offset (`-23px`) so bar hangs slightly into left gutter. Supports bold, links, and italic-inversion. | `C03` |
| **Pull Quote (2× `“`)** | `30px` large italic serif (`#6B6B6B` / muted primary ink, line-height `1.48`), NO vertical left bar, indented/inset visually (`~40px` left padding). Bold and italic disabled; links allowed. | `C03` (frame 4) |
| **Bulleted & Numbered Lists** | Single-level ONLY (no nesting). `21px` serif items (`#292929`), `30px` left indent, classic disc bullet (`•`) or `1.` numeral in left gutter, tighter inter-item spacing (`~12px`) than paragraphs. | Help Center `215194537` |
| **Inline Code** | `16px` monospace (`Menlo` / `JetBrains Mono`, `#292929`) wrapped in a `#F0F0F0` background pill (`border-radius: 3px`, `padding: 2px 4px`). | `C02` |
| **Code Block** | Full-column (`700px`) box on `#F9F9F9` surface (`border-radius: 4px`, `1px` `#939393` border when focused, light hairline when unfocused), top-left `Auto (<Lang>) ⌄` selector (`12px` `#686868`), `15px` monospace with `highlight.js` light syntax colors (`#C662B6` keyword, `#8172E2` number/method, `#79999D` builtin, `#66AA66` comment) and `#5AA45A` caret. | `S09`, `C02` |
| **Section Separator (`Add a new part`)** | Centered horizontal sequence of three small dots (`·    ·    ·`, `20px` spacing, `#292929`) with generous `32–40px` vertical breathing room above and below. | Help Center `214672207` |
| **Single Image & Caption** | Sharp rectangular (`0px` radius) image at Column (`700px`), Outset (`1000px`), Full-bleed (`100vw`), or Left-inset width; `#0F730D` selection ring when clicked; optional centered `14px` muted sans caption (`#6B6B6B`, no italics) directly below. | `S02`, `S08`, `S14` |
| **Photo Grid** | Multi-image equal-height horizontal row(s) separated by `~10px` white gutters; each row can carry a single centered caption beneath it. | `S11` |
| **Link Preview Card (Embed)** | Full-column (`700px`) horizontal card (`height: ~162px`, `1px` border `#F2F2F2`, `#FFFFFF` fill, `2px` radius): left flex column with `16px` bold sans title (`#292929`), 2-line muted sans description (`#6B6B6B`, `14px`), and domain footer (`12px` `#6B6B6B`); right `160×160px` cover-cropped thumbnail. | `S10` |
| **`TK` Reminder Badge** | Bold `13px` sans `TK` in `#E7AF0D` amber positioned in the left gutter aligned to the paragraph containing `TK`. | `S07` |
