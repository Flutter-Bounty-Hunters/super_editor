# Google Docs Clone — Scope Boundary

> Binary scope contract for the Google Docs (`web_desktop`, Material Design 3 Refresh + 2024–2026 updates) clone. Every genuine primary-screen document-editor capability belongs **In Scope** so implementation either solves it with `super_editor` or surfaces concrete `super_editor` gaps. Only non-document product plumbing and separate embedded standalone applications are **Explicitly Out of Scope**.

---

## In Scope

### 1. Window Shell, Chrome & Navigation
- **M3 Top Header Bar (`S01`, `S02`, `S05`, `S06`):** Google Docs blue icon (`#2684FC`), inline-editable document title (`Untitled document`), optional `.MD` format pill badge, Star/Folder/Cloud status indicators, 8-item Menu Bar (`File`, `Edit`, `View`, `Insert`, `Format`, `Tools`, `Extensions`, `Help`) with authentic M3 dropdowns wired to real editor actions, right-side collaborator avatars, Version History / Comments / Meet icon chrome, signature `#C2E7FF` rounded split **Share** pill, and collapsible header toggle (`^` / `v`).
- **M3 Pill Formatting Toolbar (`S01`, `S02`, `S05`):** Full `#F3F6FC` / `#EDF2FA` `40px` pill toolbar in exact canonical control order: Tool Finder (`🔍`), Undo, Redo, Print, Spellcheck icon, Paint format, Zoom (`50%`–`200%`), Styles dropdown (`Normal text` through `Heading 6`, `Title`, `Subtitle`, with `Apply` and `Update to match`), Font family dropdown (`Arial`/Arimo, `Roboto`, `Georgia`, `Times New Roman`/Tinos, `Courier New`/Cousine, `Lora`, `Merriweather`, `Roboto Mono`), Font size `− [11] +` stepper, Bold, Italic, Underline, Text Color (`8×10` 80-swatch palette + custom), Highlight Color (`8×10` palette + `None`), Insert Link, Add Comment, Insert Image, Alignment dropdown, Line & paragraph spacing, Checklist split, Bulleted list split, Numbered list split, Decrease/Increase indent, Clear formatting, responsive overflow `⋮`, Editing/Suggesting/Viewing mode pill, and Hide Menus chevron.
- **Document Tabs & Outline Left Sidebar (`S03`, `C01`):** Collapsible `248px` white panel with `#D2E2FD` active tab pill, `#ECECED` hover pill, `+` add tab button, inline rename, emoji icon picker, drag-and-drop reordering and nesting up to 3 levels (Tab → Subtab → Sub-subtab), independent per-tab document body, and live clickable Document Outline (`H1`–`H6`).

### 2. Document Layout, Pagination & Rulers
- **Pages Mode (`S01`, `S10`, `S16`):** `#FAFCFD` canvas with centered `816×1056px` US Letter white sheets (`1px #D7D9DA` border, `96px` margins, `16px` page gap), multi-page layout and pagination reflow across pages, explicit Page / Section / Column breaks, editable Headers & Footers (including page numbers and first-page/odd-even options), Footnotes anchored to page bottoms, Multi-Column sections (`1` / `2` / `3` columns), Page Watermark layer, and optional Left-Margin Line Numbers (`#1E49BA`).
- **Pageless Mode (`S02`, `S03`, `S14`, `S15`):** Continuous `#FFFFFF` full-bleed canvas, configurable readable text width (Narrow / Medium / Wide), full-bleed rounded **Cover Images** (`16px` radius, `240px` height) with floating `Change image` / `Reposition` / `Alt text` / `Delete` toolbar, **Collapsible Headings** (`v`/`>` hover chevron collapsing sections beneath a heading), and wide horizontally scrollable tables/images.
- **Horizontal & Vertical Rulers (`S02`, `S10`):** Inch tick tracks with shaded margin zones and interactive draggable `#3D7DEE` First-Line Indent, Left Indent, Right Indent, and Tab Stop handles.
- **Non-Printing Characters (`S16`):** Toggle (`View > Show non-printing characters`, `⌘+Shift+P`) rendering `#1E49BA` pilcrows (`¶`), space dots (`·`), and labeled dashed Section/Column/Page break markers.

### 3. Inline & Block Rich-Text Editing
- **Typography & Inline Spans:** Full Google Docs default typography scale (`Title 26pt` through `H6 11pt italic`, `Normal 11pt` Arial/Arimo, `1.15` line spacing), Bold, Italic, Underline, Strikethrough, Superscript, Subscript, Font Family, Font Size, Text Color, Highlight Color, Hyperlinks (`#1155CC`), Inline Code (green monospace in `.MD` mode), Clear Formatting, Paint Format, and Paste Without Formatting.
- **Immediate WYSIWYG Markdown Auto-Detection:** `# `–`###### `, `- `, `* `, `1. `, `[] `, `**bold**`, `*italic*`, `~~strike~~`, `[text](url)`, `---`, and ```` ``` ```` with single-step Undo (`⌘Z`) restoring raw characters.
- **Lists & Checklists (`S01`, `S02`, `S15`, `C03`):** Multi-level Bulleted Lists (`● → ○ → ■` + preset styles), Numbered Lists (`1. → a. → i.` + restart/continue numbering), and interactive Checklists (with strikethrough and non-strikethrough presets) with `Tab` / `Shift+Tab` nesting.
- **Table of Contents, Bookmarks, Inline Captions & Cross-References (`S07`):** Auto-generated clickable TOC with refresh control, in-document bookmarks, numbered figure/table inline captions, and clickable cross-references.
- **Blank Document Quick-Insert Chips (`S04`):** Soft `#EFF4F8` pill triggers (`Meeting notes`, `Email draft`, `@ More`, plus `Cover image` in Pageless) beside the initial caret on empty documents, disappearing on first keystroke.

### 4. Tables, Code Blocks, Smart Chips & Rich Embeds
- **Tables & Table Properties (`S06`, `S09`, `S10`):** Grid insertion (`Insert > Table`), `Tab` / `Shift+Tab` navigation (including auto-appending rows), direct border dragging for column widths/row heights, row/column hover drag-reorder & `+` insert handles, cell merge/unmerge, header row pinning across pages, rich multi-block content & Smart Chips inside cells, and docked `Table properties` right sidebar (`Quick layouts`, `Table`, `Column`, `Row`, `Cell`, `Color`).
- **Building Block Templates (`S04`, `S09`):** `Meeting notes`, `Email draft`, `Product roadmap`, `Review tracker`, `Project assets`, `Content launch tracker`, `Decision log` with `#F1F3F4` shaded title rows and typed header columns.
- **Syntax-Highlighted Code Blocks (`S11`):** `#EEF1F2` rounded code container (`8px` radius), top-left language selector dropdown (`C/C++`, `CSharp`, `CSS`, `Dart`, `Go`, `HTML`, `Java`, `JavaScript`, `JSON`, `Kotlin`, `PHP`, `Python`, `Rust`, `SQL`, `Swift`, `TypeScript`, `Unset`), top-right copy button, monospace editing, and live syntax highlighting (`#1C58BC` keywords, `#871B4A` comments, `#810B41` numbers).
- **Inline `@` Search Menu & Atomic Smart Chips (`S08`, `S09`, `S12`, `C02`):** Triggered via `@` or empty-line `@` hint icon; live filtering across `PEOPLE`, `SMART CHIPS`, `BUILDING BLOCKS`, `FILES`, and headings. Atomic inline pills for **Dropdown status chips** (color-coded pastel pills with option picker & custom option editor), **People chips** (with hover contact card), **Date chips** (with calendar picker), **File / Third-party link chips** (with rich preview card), **Voting chips**, and **Placeholder chips**.
- **Hyperlinks Popover & Preview Card (`S12`):** `⌘K` anchored search/paste popover (`#004BE5` focus ring, `Apply`, `Headings and bookmarks >` list), auto-link on URL space, `Tab to replace with chip` prompt, and click-to-preview card (`Copy`, `Edit`, `Remove`).
- **Images & Image Options (`S13`):** Insertion via toolbar/menu/paste/drag-and-drop; `#1A73E8` 8-handle resize & rotation selection frame; floating wrap/margin toolbar (`Inline with text`, `Wrap text`, `Break text`, `Behind text`, `In front of text`, margin selector, `Move with text` / `Fix position`); crop & alt text; docked `Image options` sidebar.

### 5. Collaboration UX, Review & Editor Power Tools
- **Comments & Emoji Reactions (`S01`, `S02`, `S05`, `C04`):** Right-edge floating selection action pill (`Add comment`, `Add emoji reaction`, `Suggest edits`), anchored margin comment cards (`#EDF2FA` inactive → `#FFFFFF` elevated active synced with `#FFF0D1` → `#FFCA34` text highlights), reply composer with `@` mentions, Resolve (`✓`), Minimize comments to avatar clusters, standalone emoji reaction pills, and docked `Comments` sidebar (`All comments | For you` tabs, `All types` / `All tabs` filters, `Assigned to you` banners).
- **Suggesting Mode (`S05`):** `#D3E3FD` active toolbar pill; inline `#006F21` green insertions and `#006F21` strikethrough deletions paired with right-margin Accept (`✓`) / Reject (`×`) suggestion cards.
- **Collaborator Caret Presence (`S06`):** Local visual representation of remote collaborator caret & floating name flag (`#C5221F` or peer colors) for multi-cursor editor verification.
- **Find & Replace, Word Count & Tool Finder:** `⌘F` / `⌘+Shift+H` Find & Replace floating bar/dialog with match counts and highlights, `⌘+Shift+C` Word Count dialog (plus live floating word counter option), and `Option+/` Tool Finder searchable command palette.

---

## Explicitly Out of Scope

- **Accounts, Authentication & Sharing ACLs:** Google Account OAuth sign-in, real permission management, and link publishing backend (the Share pill is visual chrome and may open a lightweight local mock dialog only).
- **Cloud Sync, Persistence & Multi-User Networking:** Google Drive cloud storage, folder browser backend, offline sync engine, and real-time OT/CRDT WebSocket collaboration server.
- **AI / LLM & Media Generation Backends:** Gemini ("Help me write", "Help me create an image") generative AI services and live Google web-image search APIs.
- **Separate Embedded Applications:** Google Meet live video/audio call widget, embedded Google Drawings vector canvas application, embedded live Google Sheets chart engine, and Google Workspace Add-ons / Apps Script runtime.
- **Binary File Conversion & OS Print Pipelines:** Native `.docx` / `.pdf` / `.epub` / `.odt` binary import/export serializers, OS print spooler drivers, spellcheck/grammar ML dictionaries, and admin/billing/account settings UI.
