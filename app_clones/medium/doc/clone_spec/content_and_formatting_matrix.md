# Medium Web Story Editor — Content & Formatting Matrix

> Exhaustive verification checklist of all inline spans, block structures, tables, and rich embeds supported (or explicitly unsupported) by the Medium Web Story Editor (`M2`, Nov 2026) for `super_editor` capability mapping.

---

## 1. Inline Formatting & Spans

| Feature | Syntax / Trigger | Keyboard Shortcut | Toolbar Control | Rendering & Edit UX | Ref ID |
| --- | --- | --- | --- | --- | --- |
| **Bold** | Selection + toolbar/shortcut *(no live `**` Markdown auto-conversion)* | `⌘+B` / `Ctrl+B` | `B` in floating dark toolbar | Heavyweight serif (`700`) in body/lists/blockquotes. **Disabled & dimmed (`#616160`)** in Titles, Subtitles, Kickers, Headers, Subheaders, and Pull Quotes. | `S01`, `S03`, `S04`, `C03` |
| **Italic** | Selection + toolbar/shortcut *(no live `*` Markdown auto-conversion)* | `⌘+I` / `Ctrl+I` | `i` in floating dark toolbar | Italic serif in body/lists. Inside a Blockquote (italic by default), toggles **upright roman inversion**. **Disabled & dimmed (`#616160`)** in Headings, Pull Quotes, and Image Captions. | `S03`, `S04`, `C03` |
| **Hyperlink** | Selection + toolbar/shortcut → inline URL input `Paste or type a link...` + `Enter` | `⌘+K` / `Ctrl+K` | Chain icon (`🔗`) in floating dark toolbar | Rendered with `#292929` text + subtle 1px underline. Supported inside ALL text blocks including Headings and Pull Quotes, plus clickable Images. Active link highlights `🔗` in `#B5E5A4`; clicking removes link. | `S03`, `S04`, `C03` |
| **Inline Code** | Type `` ` `` after space or line start, type code, close with `` ` ``; OR select text and press `` ` `` | `` ` `` | None (keyboard-only) | `16px` monospace (`Menlo` / `JetBrains Mono`) inside `#F0F0F0` rounded pill (`3px` radius, `2px 4px` padding). Raw backticks consumed immediately. | `C02`, Help `35756844492439` |
| **Numeric Superscript** | Type `^` followed immediately by digits (e.g., `6^7`, `word^5`) | `^` + digits | None (typing-only, Web only) | Immediately converts digits to superscript (`6⁷`, `word⁵`); any non-digit exits superscript mode. **Numbers only** (letters/symbols unsupported). Commonly used to hand-craft manual footnotes. | Help `215194537` |
| **Em-Dash** | Type two hyphens `--` | `--` | None | Immediately auto-converts `--` to em-dash `—`. | `cody_4` |
| **User `@Mention`** | Type `@` + name or username, pick from dropdown | `@` + query | Inline typeahead popover | Inserts linked user name in Medium green (`#1A8917`). | Help `215194537` |
| **Emoji Shortcode** | Type `:` + emoji name (e.g., `:star`), pick from dropdown | `:` + query | Inline typeahead popover (Web only) | Replaces shortcode with standard Unicode emoji; works in body and headings. | Help `215194537` |
| **`TK` Reminder Token** | Type uppercase `TK` anywhere in a paragraph | `TK` | None (triggers `#E7AF0D` amber `TK` left-gutter badge) | Leaves `TK` inline text unstyled while placing an amber `TK` reminder in the left margin; triggers a pre-publish confirmation prompt if left in draft. | `S07` |
| **Soft Line Break** | Single-spaced break inside a paragraph | `Shift+Enter` | None (Desktop web only) | Breaks line with body line-height (`1.58`) without inserting the `29px` paragraph margin. | Help `215194537` |
| **Underline / Strikethrough / Text Color / Highlight / Subscript / Math** | **Not supported by target app** | — | None | Medium intentionally excludes underline (reserved exclusively for links), strikethrough, custom font colors, author-applied highlights (reader highlights are reading-mode only), subscript, and native LaTeX math (`embed.fun` recommended for math). | Help `215194537` |

---

## 2. Block Formatting & Structure

| Block Type | Syntax / Trigger | Keyboard Shortcut | Toolbar / Insert Control | Rendering & Edit UX | Ref ID |
| --- | --- | --- | --- | --- | --- |
| **Title** | Top placeholder (`Title`) OR Large `T` on Line 1 (or Line 2 below Kicker) | `⌘+Opt+1` / `Ctrl+Alt+1` | Large `T` in floating toolbar | `42px` editorial serif (`#292929`), displays muted `Title` label + `#E6E6E6` vertical guide in left gutter when focused. Automatically demotes to `Header` if a non-Kicker line is inserted above it (`C01`). | `S01`, `S02`, `C01` |
| **Subtitle** | Small `T` on the line immediately following `Title` | `⌘+Opt+2` / `Ctrl+Alt+2` | Small `T` in floating toolbar | `24px` regular muted sans-serif (`#6B6B6B`), displays muted `Subtitle` label + `#E6E6E6` vertical guide in left gutter. Demotes to `Subheader` if separated from `Title` (`C01`). | `S02`, `C01` |
| **Kicker** | Small `T` on Line 1 immediately above `Title` | `⌘+Opt+2` / `Ctrl+Alt+2` | Small `T` in floating toolbar | `20px` regular muted sans-serif (`#6B6B6B`), displays muted `Kicker` label + `#E6E6E6` vertical guide in left gutter (`C01` frame 4). | `C01` |
| **Header (`H1`)** | Large `T` anywhere in story body | `⌘+Opt+1` / `Ctrl+Alt+1` | Large `T` in floating toolbar | `32px` bold sans-serif (`#292929`, weight `700`). Bold/italic disabled (`#616160`); links enabled. Feeds published story's automatic Table of Contents (Jul 2026). | `C01`, `eng_3` |
| **Subheader (`H2`)** | Small `T` anywhere in story body | `⌘+Opt+2` / `Ctrl+Alt+2` | Small `T` in floating toolbar | `24px` bold sans-serif (`#292929`, weight `700`). Bold/italic disabled (`#616160`); links enabled (`S03`). *(No H3–H6 levels exist in Medium.)* | `S01`, `S03`, `C01` |
| **Body Paragraph** | Default block (`Tell your story...`) | `Enter` | Default when toggling off active block style | `21px` classic serif (`#292929`, line-height `1.58`, `29px` top margin, `700px` max column width). | `S01`, `S04`, `S07` |
| **Drop Cap Paragraph** | Select text starting at index 0 of a body paragraph → click Drop Cap icon | None | Drop Cap icon (`T` + 3 lines) in floating toolbar *(contextual)* | First character enlarges to `~60px` bold initial letter spanning 2 lines (`C03`). Clicking the drop-cap letter outlines it in `#0F730D` green to accept drag-and-drop custom image replacement. | `S04`, `S05`, `C03` |
| **Blockquote (Style 1)** | Click `“` once or press quote shortcut | `⌘+Opt+5` / `Ctrl+Alt+5` (1×) | `“` in floating toolbar (active `#B5E5A4`) | `21px` italic serif (`#292929`) with `3px` solid dark left vertical bar (`20px` left padding). Supports Bold, Links, and inverted Italic. | `C03`, Help `215194537` |
| **Pull Quote (Style 2)** | Click `“` a second time or press quote shortcut twice | `⌘+Opt+5` / `Ctrl+Alt+5` (2×) | `“` in floating toolbar (2nd click) | `30px` large indented italic serif (`#6B6B6B`), NO left bar. Bold & Italic disabled (`#616160`); Links allowed (`C03` frame 4). | `C03`, Help `215194537` |
| **Bulleted List** | `* ` or `- ` at start of empty line | `*` + `Space` | None (typing trigger only) | Single-level ONLY (no nesting). `21px` serif items with disc bullets (`•`). `Enter` on empty item exits list. | Help `215194537` |
| **Numbered List** | `1. ` at start of empty line | `1.` + `Space` | None (typing trigger only) | Single-level ONLY (no nesting). `21px` serif items with auto-incrementing numerals (`1.`, `2.`, ...). Resets after images or section breaks; `Enter` on empty item exits list. | Help `215194537` |
| **Syntax-Highlighted Code Block** | ```` ``` ```` on empty line, shortcut, or `+ → { }` | `⌘+Opt+6` / `Ctrl+Alt+6` or ```` ``` ```` | `{ }` (`Add a new code block`) in `+` menu | `#F9F9F9` surface (`4px` radius, `1px` `#939393` focus border), top-left `Auto (<Lang>) ⌄` dropdown (`None`, `Auto`, + 36 `highlight.js` languages), live auto-detection while typing, `#5AA45A` caret. | `S09`, `C02`, Help `35756844492439` |
| **Section Separator (`Add a new part`)** | `+ → Add a new part` or shortcut | `⌘+Enter` / `Ctrl+Enter` | Dashed/dots icon in `+` menu | Centered three-dot editorial divider (`·    ·    ·`) with generous vertical whitespace; resets subsequent numbered lists. | Help `214672207` |
| **Checklists / Todos / Callouts / Toggles / Footnotes** | **Not supported by target app** | — | None | Medium does not support task checkboxes, callout admonitions, collapsible toggle sections, or native footnote blocks. | Help `215194537` |

---

## 3. Tables

**Not supported by target app.**

Per Medium's official Help Center (*Using embeds*, article `214981378`) and community verification:
- The Medium Web Story Editor has **no native table block**, no Markdown pipe-table conversion, and strips HTML/Markdown tables when pasted or imported.
- Medium's official documentation explicitly instructs writers who need tabular data to embed a third-party **Airtable** view via URL embed (or insert an image screenshot / monospace code block).

---

## 4. Rich Embeds, Images, Link Previews & File Attachments

| Media / Embed Type | Insertion Path | Layout / Alignment Controls | Caption, Link & Metadata UX | Ref ID |
| --- | --- | --- | --- | --- |
| **Single Image** | `+ → Add an image`, drag-and-drop file onto canvas (JPG, JPEG, GIF, PNG ≤ 25 MB) | Clicking image shows `#0F730D` green border + floating dark toolbar (`S08`): **Left-inset/Wrap** *(narrow images)*, **Column-width (`700px`)**, **Outset (`1000px`)**, **Full-bleed (`100vw`)** *(requires ≥1192px source width for all wide options)* `\|` **`Alt text`**. | Click image and type to edit centered `14px` muted sans caption below (italics unsupported). `⌘+K` adds hyperlink to image. `Shift+F` sets Featured Image (`S14`). `Opt+Click` sets green focal-point circle. `Delete`/`Backspace` deletes selected image. | `S02`, `S08`, `S14`, Help `215679797` |
| **Unsplash Stock Image** | `+ → Add an image from Unsplash` (magnifying glass) → inline search prompt + `Enter` → pick photo from inline grid | Same 4 placement widths + `Alt text` toolbar as uploaded images (`S08`). | Auto-inserts centered attribution caption (`Photo by <Author> on Unsplash` with links). | Help `215679797` |
| **Multi-Image Photo Grid** | Upload 2+ images at once via file picker or drag-and-drop | Auto-arranges into horizontal equal-height grid row(s) sorted alphabetically by filename (`S11`). Drag-and-drop reorders images within/across rows (not supported on Firefox). | Each grid row supports a single centered caption beneath the row. Clicking an image in published view opens lightbox zoom. | `S11`, Help `215679797` |
| **Video Embed** | `+ → Add a video` (play icon) OR paste YouTube/Vimeo URL on empty line + `Enter` | Centered responsive 16:9 player inside column width; supports centered caption below. | Raw `<iframe` / HTML embed codes are unsupported; direct `http(s)://` URL only. Interactive playback activates upon publishing (preview thumbnail shown in editor). | Help `214981378` |
| **Third-Party Interactive Embed** | `+ → Add an embed` (`< >`) OR paste supported Embed.ly URL (X/Twitter, GitHub Gist, CodePen, JSFiddle, SoundCloud, Airtable, embed.fun, Google Forms, etc.) on empty line + `Enter` | Column-width embedded card/iframe via Embed.ly (300+ providers). Instagram embeds are explicitly unsupported. | Supports optional caption below; raw `<script>` or HTML embed snippets are blocked for security. | Help `214981378` |
| **URL Link Preview Card (Bookmark)** | Paste any non-Embed.ly `http(s)://` URL (or another Medium story URL) on an empty line + `Enter` | Full-column (`700px`) horizontal bordered card (`height: ~162px`, `1px` `#F2F2F2` border, `2px` radius): left bold sans title, 2-line muted `#6B6B6B` description, domain footer; right `160×160px` thumbnail (`S10`). | Metadata pulled via Open Graph (`og:title`, `og:description`, `og:image`). Card is selectable/deletable as an atomic block. | `S10`, Help `214981378` |
| **File Attachments (PDF, ZIP, DOCX)** | **Not supported by target app** | — | Per official Help Center `1500009146761`, Medium does not support uploading/attaching arbitrary files or importing document files; writers must paste content or embed Google Drive / Scribd links via Embed.ly. | Help `1500009146761` |
