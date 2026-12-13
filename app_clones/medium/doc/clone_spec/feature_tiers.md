# Medium Web Story Editor — Feature Tiers & Clone Scope

> Scopes downstream `app_clones/medium` implementation strictly to **document authoring, visual identity, and rich editing interactions** — cleanly excluding Medium's publishing backend, accounts, paywall, and social graph.

---

## Tier 1 — Iconic Visual Identity & Core Everyday Editing *(Must Have)*

1. **Distraction-Free Single-Column Shell (`S01`, `S02`):**
   - Pure `#FFFFFF` canvas, borderless `65px` top bar (`max-width: 1032px`) with bold serif `Medium` wordmark, `Draft in <Author>  Saved` status that dynamically swaps to live `<N> words` counter whenever text is selected (`S01`), `#1A8917` green pill `Publish` button, `...` overflow button, outline bell, and circular avatar.
   - Centered `700px` editorial serif reading/writing column (`21px` serif body, `1.58` line-height, `#292929` ink) with generous left margin gutter.
2. **Positional Kicker / Title / Subtitle State Machine (`S02`, `C01`):**
   - Empty `Title` + `Tell your story...` placeholders, `#E6E6E6` vertical left-gutter guide with muted `Kicker` / `Title` / `Subtitle` labels, and automatic promotion/demotion between `Title`/`Subtitle` and body `Header`/`Subheader` when inserting or formatting lines at the top of the story (`C01`).
3. **Contextual Dark Floating Selection Toolbar (`S01`, `S03`, `S04`, `S05`, `C03`):**
   - `#30302E → #272726` dark floating bar (`44px` tall, `5px` radius, downward pointer caret) positioned cleanly above any non-empty text selection.
   - Exact button order: `B`, `i`, `🔗` `|` Large `T`, Small `T`, `“`, *(contextual)* Drop Cap `|` Private Note icon.
   - Exact contextual enablement: `B` & `i` dimmed/disabled (`#616160`) on Titles/Subtitles/Kickers/Headers/Subheaders/Pull Quotes; Drop Cap visible ONLY when selection starts at index 0 of a normal body paragraph; active toggles highlight in `#B5E5A4`.
   - Inline link-entry transformation (`Paste or type a link...` + `Enter` / `Esc`) inside the same dark bar (`⌘+K`).
4. **Left-Gutter `+` Block Inserter (`S06`):**
   - Circular `32px` `1px`-stroked `+` button in the left gutter of any empty focused paragraph.
   - Clicking rotates `+` → `×` and expands the 6-icon horizontal insert bar (`Add an image`, `Add an image from Unsplash`, `Add a video`, `Add an embed`, `Add a new code block`, `Add a new part`).
5. **Core Typography, Quotes, Lists & Section Breaks (`C03`):**
   - Bold, Italic (with italic-inversion inside blockquotes), Underlined Links.
   - Two-stage quote cycling (`⌘+Opt+5` / `“`): Blockquote (`3px` left bar, italic) → Pull Quote (`30px` large indented italic, no bar, `B`/`i` disabled) → Normal.
   - Single-level Bulleted (`* ` / `- `) and Numbered (`1. `) lists with Enter-on-empty exit.
   - Centered three-dot section separator (`·  ·  ·`) via `⌘+Enter` or `+ → Add a new part`.
   - Smart `--` → em-dash `—` and `Shift+Enter` soft line breaks.

---

## Tier 2 — Signature Rich Blocks, Popovers & Polish *(High-Impact)*

1. **Syntax-Highlighted Code Blocks & Inline Code (`S09`, `C02`):**
   - Triple backtick ```` ``` ````, `⌘+Opt+6`, or `+ → { }` inserts `#F9F9F9` rounded code block with `#939393` focus border, `#5AA45A` caret, `Auto (<Lang>) ⌄` scrollable white language popover (`None`, `Auto`, and curated language list), and `highlight.js`-style light syntax palette (`#C662B6`, `#8172E2`, `#79999D`, `#66AA66`).
   - Single backtick `` ` `` inline code rendered in `#F0F0F0` rounded monospace pills (`C02`).
2. **Drop Caps (`S05`, `C03`):**
   - Two-line tall initial letter (`~60px`) toggled from selection toolbar at paragraph start.
3. **Images with Placement Toolbar, Captions, Alt Text & Grids (`S08`, `S11`, `S14`):**
   - Click image → `#0F730D` green border + floating dark image toolbar (`Column-width`, `Outset 1000px`, `Full-bleed 100vw`, `|` `Alt text`), centered caption editing (italics blocked), `⌘+K` clickable image link, `Shift+F` featured image toggle, and multi-image horizontal photo grid layout (`S11`).
4. **Link Preview Cards (`S10`):**
   - Pasting a URL on an empty line + `Enter` (or via `+ → Add an embed`) generates Medium's bordered `162px` horizontal Open Graph preview card (bold sans title, 2-line `#6B6B6B` description, domain footer, right square thumbnail).
5. **Editorial Micro-Interactions (`S07`, `S12`, `S13`, `S14`):**
   - Amber `TK` left-gutter indicator (`#E7AF0D`) reacting live to `TK` tokens in paragraphs + pre-publish warning banner.
   - Numeric superscript (`^` + digits → `6⁷`).
   - `:emoji:` and `@mention` (`#1A8917`) inline typeahead popovers with mock local data.
   - Top-right `...` overflow dropdown (`S12`), `Hints and keyboard shortcuts` (`⌘+?`) bottom cheat-sheet bar, and lightweight local **Story Preview / Publish** modal (`S13` + `S14` featured image picker) for full visual authenticity.
   - Light/Dark theme switch matching Medium's Nov 2026 `#FFFFFF` / `#171717` CSS `light-dark()` palette.

---

## Tier 3 — Specialized Heavy Engines *(Defer / Stretch)*

1. **Live Third-Party Embed.ly / Unsplash Network Integrations:** Real Unsplash API image search, live Open Graph URL scraping, and live interactive YouTube/CodePen/Gist/X/Airtable iframe sandboxes (replace with rich deterministic local mock fixtures in Tier 2).
2. **Custom Image Drop Caps & Focal Point Cropping (`Opt+Click`):** Dragging an image file directly onto a selected drop-cap letter and storing normalized `(x, y)` focal-point crop metadata.
3. **Revision History Diff Viewer & Nov 2026 Tracked Edits Bar (`S15`):** Multi-snapshot draft versioning timeline and editorial `Changes / Original / Latest` tracked-edit review workflow (`S15`).
4. **Private Notes Side Threading:** Persistent paragraph-anchored DM-style private notes popover (`blog_writing_0`).
5. **Automatic Published Table of Contents (`eng_3`):** Floating reader-mode ToC generated from story headers.

---

## Explicitly Out of Scope *(Do Not Build)*

- Medium accounts, sign-in/OAuth, user profiles, follower graphs, or real `@mention` notifications
- Backend draft auto-save persistence, cloud sync, database storage, or real URL publishing/scheduling
- Medium Partner Program metering, paywalls, earnings dashboards, or reader stats (`blog_tips_5_15`)
- Publications directory, submission queues (`blog_tips_5_10`), email newsletters, or social sharing to X/Bluesky/LinkedIn (`blog_tips_5_11`)
- Story settings pages, custom domains, SEO/canonical link management, or Medium mobile-app-only flows
- Native tables, checklists/todos, callouts, footnotes, or file attachments (all explicitly unsupported by Medium itself)
