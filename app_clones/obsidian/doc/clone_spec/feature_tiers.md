# Obsidian 1.15.1 — Feature Tiers & Implementation Scope

This triage guides downstream `super_editor` cloning attempts so effort goes into the iconic Obsidian visual shell and Live Preview Markdown editing experience while avoiding non-editor infrastructure.

---

## Tier 1 — Iconic Visual Identity & Core Everyday Editing *(Must Have)*

1. **Authentic macOS Desktop Shell (Dark & Light Default Themes)** (`S01`, `S02`, `S03`, `S04`):
   - `40px` unified macOS titlebar/tab strip with traffic lights, sidebar tab icons, sidebar collapse toggles (`◧`/`◨`), active rounded tabs (`10px 10px 0 0` merging seamlessly into the `#FFFFFF` / `#1E1E1E` canvas), inactive hairline tabs, `+` new tab, and tab dropdown (`⌄`).
   - Collapsible/resizable **Left Sidebar** (`260px` default, `#F6F6F6` / `#262626`) hosting the **File Explorer** (5-button action bar + expandable folder/note tree + rounded active pill) and **Vault Profile footer** (`VaultName | ? | ⚙`).
   - Optional toggleable `44px` **Left Ribbon** (`S04`, `S06`).
   - `40px` **Pane View Header** (`← →`, centered `Folder / Note Title` breadcrumb, `📖`/`✎` Reading/Editing toggle, `⋮` More options menu).
   - Floating bottom-right **Status Bar** (`8px 0 0 0` corner radius, live backlinks count, mode icon, word & character count).
2. **Core Live Preview Markdown Editor (`super_editor` Core)** (`S01`, `S04`, `S12`, `S13`, `S14`):
   - Centered `700px` readable column with `16px` / `1.5` typography and editable top **Inline Title** (`1.618em` bold `700`) synced with the tab & File Explorer name.
   - Live Preview token hiding/revealing on active line/span (with v1.15 rule: don't expand raw syntax at initial caret on note open until moved/typed) + full **Reading View** toggle (`⌘E`) and **Source Mode** toggle.
   - Inline spans: **Bold** (`⌘B`), **Italic** (`⌘I`), **Strikethrough**, **Inline Code**, **Default Yellow Highlight** (`==text==`), **v1.14 Six-Color Highlights** (`==🔴..🟣...==`), **Inline Tags** (`#tag` purple pills), **Internal Wikilinks** (`[[Note]]` / `[[Note|Alias]]`), and **External Links** (`↗`).
   - Core blocks: **H1–H6** (golden-ratio scale), **Paragraphs**, **Unordered & Ordered Nested Lists** (with vertical indentation guides + v1.15 Smart Lists indent/enter behavior), **Interactive Task Lists** (`- [ ]`/`- [x]`, purple rounded checkboxes + strikethrough completed text, `⌘L`), **Blockquotes** (`2px` purple left bar), **Fenced Code Blocks** (`#FAFAFA`/`#232323` with language badge & copy button), and **Horizontal Rules** (`---`).
3. **Essential Workspace Navigation & Commands** (`S06`, `S09`):
   - **Command Palette (`⌘P`)** and **Quick Switcher (`⌘O`)** fuzzy modals with right-aligned shortcut keycaps and footer hints.
   - **Internal Link Autocomplete (`[[`)** caret-anchored popover with folder subtitles and footer hints (`#`, `^`, `|`).
   - **In-Note Find & Replace (`⌘F` / `⌘⌥F`)** with match count, Next/Prev, Replace, and Replace All.
   - All verified Tier 1 macOS editing & tab shortcuts (`⌘B`, `⌘I`, `⌘L`, `⌘E`, `⌘P`, `⌘O`, `⌘F`, `⌘T`, `⌘W`, `⌘1`–`⌘9`).

---

## Tier 2 — Signature Rich Blocks, Popovers & Polish *(High-Impact)*

1. **Structured Properties Editor (`S04`)**:
   - Collapsible `Properties` section below Inline Title (`⌘;`) supporting Text, List chips (`aliases`), Purple Tag pills (`tags`), Wikilink values, Number, Checkbox, and Date/Datetime rows plus `+ Add property`.
2. **All 13 Native Callout Types (`S05`, `S11`)**:
   - Full OKLCH tinted cards with Lucide icons, aliases, collapsible `+`/`-` chevrons, nested callouts, and right-click callout type switcher.
3. **Visual Table Editor (`S10`, `C01`)**:
   - In-place GFM table editing with `Tab` cell navigation + auto-row creation, hover six-dot drag handles (`⋮⋮`) to reorder rows/columns with purple drop guides, column alignment (`Left`/`Center`/`Right`), A–Z/Z–A sorting, and right-click `Row >` / `Column >` context menu.
4. **Split Panes, Stacked Tabs & Pinned Tabs (`S06`, `S07`, `S08`, `C02`)**:
   - Horizontal/vertical pane splitting (`Split right` / `Split down`), **Stacked Tabs** (`40px` vertical rotated spines + sliding `700px` active pane), pinned tab pushpin behavior, and `←`/`→` **Navigation History dropdown** (`S05`).
5. **Interactive Image Embeds & Transclusions (`S15`, `S16`)**:
   - Image embed selection outline (`#8660D1`), corner drag-to-resize (`|width`), top-right `</>` toggle, v1.13 keyboard resize (`+`/`-`/`0`/`Enter`) & image lightbox viewer, plus note/heading/block transclusions (`![[Note#Heading]]`, `![[Note#^block]]`) and `[[##` / `[[^^` heading/block autocomplete (`S09`).
6. **Right Sidebar Document Panels & Hover Previews**:
   - Collapsible Right Sidebar hosting **Outline** (heading TOC), **Backlinks** (linked/unlinked mentions), **Tags view**, and **Footnotes view**, plus **Page Preview** hover popover (`⌘+Hover` in Editing View / hover in Reading View).
7. **Heading & List Folding + Slash Commands (`/`) + Multi-Cursor (`⌥+Click`) + Footnotes & `%%` Comments (`S14`)**.

---

## Tier 3 — Specialized Heavy Engines *(Defer / Stretch)*

- **Mermaid / Pele Diagram Renderer (`S17`)**: Rendering fenced `mermaid` code blocks into theme-aware flowcharts/sequence diagrams with clickable `internal-link` nodes.
- **MathJax / LaTeX Typesetting Engine (`S17`)**: Full TeX parser and SVG layout engine for inline `$...$` and block `$$...$$` matrices/equations.
- **Embedded Interactive PDF Viewer (`S16`)**: Native PDF rendering with `#page=N&height=400`, text selection links, and annotation highlights.
- **Embedded HTML5 Audio/Video Players & Live `query` Search Blocks (`S16`)**: Inline audio/video transport controls and live-updating vault query result cards inside notes.
- **Local Graph View Pane (`S01`)**: Force-directed interactive node-link canvas showing immediate backlinks/outgoing links.
- **PrismJS Full Multi-Language Syntax Highlighting**: Broad grammar coverage across dozens of programming languages inside code blocks.

---

## Explicitly Out of Scope *(Do Not Build)*

- **Obsidian Sync, Obsidian Publish & Account/Auth/Billing** (login, E2E encryption, cloud sync logs, publish domains, Catalyst licensing).
- **Obsidian Bases & Obsidian Canvas Full Applications** (full database query/formula engine and infinite 2D node whiteboard — keep `Bases` screenshots strictly as workspace-chrome visual reference only).
- **Community Plugin Marketplace, CSS Snippets Engine & Electron JS Plugin Runtime** (third-party plugin loader, community theme browser, full Settings window with 20+ preference tabs).
- **Real OS Filesystem Vault Indexing, Multi-Vault Manager, macOS Quick Look Extension & Standalone `.md` OS File Associations** (in-memory sample vault fixtures are sufficient for the clone).
- **Obsidian CLI, Obsidian URI Protocol Handler & Web Clipper Browser Extension**.
- **Audio Recorder Core Plugin & Real PDF Export Print Pipeline**.
