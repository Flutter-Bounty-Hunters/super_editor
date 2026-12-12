# Bear 3.0.7 Clone — Feature Triage & Scope Boundary

Because our goal is to demonstrate that **Super Editor** can faithfully render and behave like Bear's primary document screen (without building a full note-taking SaaS), features are triaged into 3 implementation tiers plus an explicit out-of-scope list.

---

## Tier 1 — Iconic Visual Identity & Core Everyday Editing *(Must Have)*

1. **Bear 3.0.7 macOS 3-Pane Window Shell (`S01`, `S03`, `S04`):**
   - Floating rounded dark sidebar (`#2E3235`) populated with realistic sample smart items (`Notes`, `Untagged`, `Todo`, `Today`, `Archive`, `Trash`) and clickable sample `#tags` with TagCons.
   - Note List populated with 4–5 rich sample notes (including Bear's welcome/journal style) where clicking switches the active `Document` in `SuperEditor`, plus New Note (`⌘N`) and pane toggles (`^1`, `^2`, `^3`).
   - Selected note card with `#F3F5F7` fill and `#DA5052` left accent bar.
2. **Editor Chrome & Formatting Bar (`S01`, `S05`, `S14`):**
   - Centered `48 em` (~720 px) editor column with Bear Red (`#DA5052`) caret and generous padding.
   - Top-right Liquid Glass capsule (`BIU | ⓘ | ⋮`) that auto-hides while typing, reappears on pointer hover, and has fully working buttons (fixing the current clone's `AbsorbPointer` bug).
   - Fully wired bottom **Formatting Bar** matching Bear's exact 10-icon / 3-cluster layout (with `H⌄` and `•≡⌄` dropdowns).
3. **Bear Typography & Core Document Blocks (`S01`, `S10`, `S15`):**
   - H1–H6 scale + bold headline styling + left-gutter `≡₁` indicator when focused.
   - Unordered lists with Bear's 4-level cyclic red bullet progression (`●`, `○`, `◆`, `◇`).
   - Ordered lists and **rounded-square Todo checklists** (with dimmed non-strikethrough checked state and `⌘.` toggle).
   - Blockquotes, horizontal rules, inline code, and fenced code blocks (`RobotoMono` on `#F3F5F7`).
4. **Live Markdown Formatting & Core Shortcuts (`C01`, FAQ):**
   - Markdown typing triggers (`# `–`###### `, `- `, `1. `, `- [ ] `, `> `, `---`, ```` ``` ````).
   - Inline styles: **Bold** (`⌘B`), *Italic* (`⌘I`), **Red-Underlined Underline** (`⌘U`), ~~Strikethrough~~ (`⇧⌘U`), **Yellow Highlight** (`⇧⌘M`), red Links (`⌘K`), and inline `#tag` pills.
   - Live syntax hiding/revealing on caret enter/exit for core inline styles (or document any `super_editor` core gaps honestly if partial).

---

## Tier 2 — Signature Bear 2.x / 3.x Rich Blocks & Panels *(High-Impact Polish)*

1. **Callout Blocks (`S07`):** All 5 styled callouts (`Note`, `Tip`, `Important`, `Warning`, `Caution`) via `> [!TYPE]` or toolbar, with clickable icon to switch callout type.
2. **Info Panel Popover (`S06`):** Live-computed **Statistics** (words, chars, paragraphs, read time), clickable **Table of Contents** (scrolls to heading), and **Backlinks** across sample notes.
3. **Section Folding (`S02`, `S10`, `S11`):** Hover chevrons in left margin + `⌘'` + heading gutter menu (`Heading 1–6`, `Toggle Folding`, `Fold/Unfold All`) + trailing `...` pill.
4. **In-Note Find & Replace Bar (`S13`):** `⌘F` / `⌥⌘F` bar with active yellow + inactive blue match highlights and Replace/All.
5. **Tag & WikiLink Autocomplete (`S12`):** Popover on `#` and `[[` matching the sample vault's tags and notes.
6. **Tables (`S08`):** Markdown table rendering with shaded bold header, alternating row fill, and cell `⋮` add/delete row & column menu.
7. **Typewriter Mode (`S14`):** `⌃⌘T` vertical caret centering.
8. **Dark Theme Toggle (`S02`):** Switch between default Red Graphite (Light) and Dark theme.

---

## Tier 3 — Specialized Rendering Engines *(Defer / Stretch)*

- **Mermaid Diagrams** (live flowchart/chart rendering below ```` ```mermaid ```` blocks) — requires a Mermaid rendering engine beyond `super_editor` scope.
- **LaTeX / MathJax Formulas** (`$...$` / `$$...$$` live math typesetting) — heavy math layout dependency.
- **Inline Image Cropping, Sketching Canvas, & PDF Previews** — can display static sample image nodes, but omit drawing/cropping/PDF engines.

---

## Explicitly Out of Scope *(Do Not Build)*

- iCloud / CloudKit sync, Bear Web authentication, and conflict resolution
- Database persistence (SQLite/CoreData), backups, and Trash restoration pipelines
- Note encryption / FaceID / TouchID locking
- OCR text search inside images and PDFs
- BearCLI, local MCP server, Claude Connector, Apple Shortcuts, Siri, X-Callback URLs
- Web Clipper browser extension, Kumagotchi widget, Bear Pro paywall, and multi-format export (DOCX/PDF/ePub)
- Full Preferences window (Settings tabs)
