# Obsidian 1.15.1 — Research Sources & Provenance

All sources below were consulted on **2026-12-11** without installing Obsidian locally.

---

## 1. Official Version & Release Metadata
- **Obsidian Desktop Releases API (GitHub)**: `https://api.github.com/repos/obsidianmd/obsidian-releases/releases` — Verified latest public desktop release **v1.15.1** (`2026-11-12T15:43:18Z`); Catalyst early access v1.16.1 (`2026-12-09`) noted for context only.
- **Obsidian Official Changelog**: `https://obsidian.md/changelog/` — Verified feature milestones across v1.0 ("Dragonglass" tabbed workspace, Oct 2022), v1.4 (Properties), v1.5 (Visual Table Editor), v1.6 (Vault Profile footer & sidebar refresh), v1.9 (Bases & modern chrome), v1.13 (OKLCH color migration, `--callout-color` update, Live Preview keyboard image workflow & lightbox, Jul 30, 2026), v1.14 (Six native highlight colors `==🔴...==` & inline swatch, Oct 5, 2026), and v1.15 / v1.15.1 (Pele theme-aware Mermaid diagrams, Smart Lists subtree indentation/Enter, vertical caret alignment, initial Live Preview caret polish, Nov 2 & Nov 12, 2026).
- **Apple iTunes Lookup API (iOS / iPadOS App Store)**: `https://itunes.apple.com/lookup?id=1557175442` — Verified App Store ID `1557175442` (v1.15.1) and sourced high-resolution official Stacked Tabs (`S07`) and Split Pane (`S08`) references.

---

## 2. Official Product Documentation (`obsidianmd/obsidian-help`)
Consulted raw Markdown documentation from `https://github.com/obsidianmd/obsidian-help/tree/master/en/` and live renders on `https://help.obsidian.md/`:
- **Editing & Formatting**:
  - `Basic formatting syntax.md` (`https://help.obsidian.md/syntax`) — `S12`, `S13`, `S14`
  - `Advanced formatting syntax.md` (`https://help.obsidian.md/advanced-syntax`) — `S17`
  - `Obsidian Flavored Markdown.md` (`https://help.obsidian.md/obsidian-flavored-markdown`)
  - `Callouts.md` (`https://help.obsidian.md/callouts`) — `S11`
  - `Properties.md` (`https://help.obsidian.md/properties`) — `S04`
  - `Views and editing mode.md` (`https://help.obsidian.md/editing-and-formatting/views-and-editing-mode`)
  - `Editing shortcuts.md` (`https://help.obsidian.md/editing-shortcuts`)
  - `Folding.md` (`https://help.obsidian.md/folding`)
  - `Find and replace.md` (`https://help.obsidian.md/find-and-replace`)
  - `Multiple cursors.md` (`https://help.obsidian.md/multiple-cursors`)
  - `Tags.md`, `Attachments.md`, `HTML content.md`, `Embed web pages.md`
- **Linking & Embeds**:
  - `Internal links.md` (`https://help.obsidian.md/links`) — `S09`
  - `Embed files.md` (`https://help.obsidian.md/embeds`) — `S16`
  - `Aliases.md`, `PDFs.md`
- **User Interface & Core Document Plugins**:
  - `Workspace.md`, `Tabs.md`, `Sidebar.md`, `Ribbon.md`, `Status bar.md`, `More options menu.md`, `Appearance.md`, `Hotkeys.md`, `Drag and drop.md`
  - `Command palette.md`, `Quick switcher.md`, `Slash commands.md`, `Page preview.md`, `File explorer.md`, `Search.md`, `Backlinks.md`, `Outgoing links.md`, `Outline.md`, `Tags view.md`, `Properties view.md`, `Footnotes view.md`, `Bookmarks.md`, `Word count.md`

---

## 3. Official CSS Variable Reference (`obsidianmd/obsidian-developer-docs`)
Consulted official CSS variable specifications from `https://github.com/obsidianmd/obsidian-developer-docs/tree/main/en/Reference/CSS%20variables/` and extracted live computed CSS variables via headless Chrome CDP from `https://help.obsidian.md/callouts`:
- **Foundations**: `Colors.md`, `Typography.md`, `Spacing.md`, `Borders.md`, `Radiuses.md`, `Icons.md`, `Layers.md`
- **Window & Chrome**: `Window frame.md`, `Workspace.md`, `Ribbon.md`, `Sidebar.md`, `Status bar.md`, `Divider.md`, `Vault profile.md`
- **Components**: `Tabs.md`, `Button.md`, `Checkbox.md`, `Popover.md`, `Prompt.md`, `Navigation.md`, `Multi-select.md`, `Indentation guides.md`
- **Editor**: `File.md`, `Inline title.md`, `Headings.md`, `Properties.md`, `Link.md`, `List.md`, `Blockquote.md`, `Callout.md`, `Code.md`, `Table.md`, `Tag.md`, `Embed.md`, `Footnote.md`, `Horizontal rule.md`, `Block.md`

---

## 4. Official Visual Media Provenance
- **Obsidian Homepage Showcase**: `https://obsidian.md/` — Source for `S01` (`01_main_workspace_dark.jpg`, cropped cleanly to the macOS desktop window).
- **Obsidian Official Changelogs & Help Attachments**:
  - `https://obsidian.md/images/changelog/1.9-bases-light.png` / `help_bases_dark` (`obsidianmd/obsidian-help/en/Attachments/`) — `S02`, `S03`
  - `https://obsidian.md/images/changelog/1.4-properties.png` — `S04`
  - `https://obsidian.md/images/changelog/1.0-desktop.png` — `S05`
  - `obsidianmd/obsidian-help/en/Attachments/style-guide-modal.png` — `S06`
  - Apple App Store (`id=1557175442`, v1.15.1 iPad screenshots) — `S07`, `S08`
  - `obsidianmd/obsidian-help/en/Attachments/internal-links-header.png` & `link-block-heading.png` — `S09`
  - `https://obsidian.md/images/changelog/1.5-table-editor.mp4` — `S10`, `C01`
  - `https://obsidian.md/images/changelog/1.0-tabs.gif` — `C02`
  - `obsidianmd/obsidian-help/en/Attachments/image-resize.png` — `S15`
  - `obsidianmd/obsidian-help/en/Attachments/search-query-rendered.png` — `S16`
- **Live Official Theme Renders (`help.obsidian.md`, captured Dec 11, 2026 via headless Chrome @2x)**:
  - `https://help.obsidian.md/callouts` (Light & Dark) — `S11`
  - `https://help.obsidian.md/syntax` (Light) — `S12`, `S13`, `S14`
  - `https://help.obsidian.md/embeds` (Light) — `S16`
  - `https://help.obsidian.md/advanced-syntax` (Light) — `S17`
