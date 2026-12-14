# Medium Web Story Editor — Sources & Provenance

> All sources below were accessed and verified on **2026-12-13**. Direct unauthenticated HTML fetches to `medium.com/*` and `help.medium.com/hc/*` returned Cloudflare HTTP 403 challenges; all first-party text and official media were retrieved cleanly via Medium's public Zendesk Help Center JSON API, official Medium RSS feeds, and `cdn-images-1.medium.com`, supplemented by non-Cloudflare technical guides for complete UI coverage.

---

## 1. Official Medium Help Center API (`help.medium.com/api/v2/help_center/en-us/`)

All writing & editing articles listed below carry official `updated_at` timestamps of **November 11–13, 2026** in Zendesk API metadata:

1. **Help Center Article Directory (213 articles enumerated):**
   `https://help.medium.com/api/v2/help_center/en-us/articles.json?per_page=100`
2. **Using the story editor (`215194537`):**
   `https://help.medium.com/api/v2/help_center/en-us/articles/215194537.json`
   *(Bold, italics, links, Title/Subtitle/Kicker/Header/Subheader, Blockquote/Pull Quote, single-level lists, `@mentions`, `:emoji:`, numeric superscript `^`, Drop Caps & custom image drop caps, `TK` reminders, selection word count, `Shift+Enter`, footnotes & math non-support.)*
3. **Using images (`215679797`):**
   `https://help.medium.com/api/v2/help_center/en-us/articles/215679797.json`
   *(Upload via `+` / Unsplash / drag-and-drop, 25 MB limit, ≥1192px requirement for all placement widths, green selection border & delete, Alt text, captions without italics, multi-image alphabetical photo grids, `⌘+K` image links.)*
4. **Using embeds (`214981378`):**
   `https://help.medium.com/api/v2/help_center/en-us/articles/214981378.json`
   *(URL-only embeds via Embed.ly, preview card fallback, explicit Airtable workaround for tables, embed.fun for math, no raw `<script>` / embed HTML codes, no Instagram.)*
5. **Using code blocks and inline code (`35756844492439`):**
   `https://help.medium.com/api/v2/help_center/en-us/articles/35756844492439.json`
   *(`+ → { }`, triple backtick ```` ``` ````, syntax highlighting language dropdown, single backtick `` ` `` inline code, highlight-and-backtick wrapping.)*
6. **Editor keyboard shortcuts (`214672207`):**
   `https://help.medium.com/api/v2/help_center/en-us/articles/214672207.json`
   *(Complete verified macOS and Windows/Linux keyboard shortcut table including `⌘+?`, `⌘+Opt+1/2/5/6`, `⌘+Enter`, `Shift+F`, `Opt+Click`.)*
7. **Writing and publishing your first story (`225168768`):**
   `https://help.medium.com/api/v2/help_center/en-us/articles/225168768.json`
8. **Types of stories (`214874698`), Share draft link (`215564177`), Change display title / subtitle (`214895188`), Set featured image (`215680047`), Revision history (`214895528`), Private notes (`214035868`), Publications overview (`1500005638842`), Uploading files not supported (`1500009146761`):**
   `https://help.medium.com/api/v2/help_center/en-us/articles/{id}.json`

---

## 2. Official Medium Blog, Engineering & Handbook RSS Feeds (Oct–Nov 2026)

1. **Medium Staff — *Tips and Tricks for Medium Writers*** (updated Nov 23, 2026 via `https://blog.medium.com/feed`):
   Source for official high-DPI light-mode screenshots **`S03`**, **`S04`**, **`S05`**, **`S06`**, **`S07`**, **`S08`**, and **`S14`**.
2. **Medium Staff — *Getting feedback on your story from Medium editors just got a little bit better*** (Nov 23, 2026 via `https://blog.medium.com/feed`):
   Documented Nov 2026 Tracked Edits and DM-style Private Notes (400-char limit); source for **`S15`**.
3. **Medium Engineering — *Dark mode was never on our roadmap. Here's how it got built.*** (Oct 22, 2026 via `https://medium.engineering/feed`):
   Authoritative first-party architecture & CSS token provenance: confirmed Story Editor runs on `M2`, `--color-bg-neutral-primary: light-dark(#ffffff, #171717)`, `--color-fg-neutral-primary` light fallback `rgba(0, 0, 0, 0.84)` (`#292929` on `#FFFFFF`), and Guardrail #1 ("light mode couldn't change at all").
4. **Medium Engineering — *How we built the new Table of Contents feature*** (Jul 23, 2026 via `https://medium.engineering/feed`):
   Confirmed automatic published-story Table of Contents derived from Story Editor headers.
5. **The Medium Handbook — *Writer & Editor Newsletters*** (Nov 11 & Nov 13, 2026 via `https://medium.com/feed/the-medium-handbook`):
   Confirmed November 2026 rollout of Dark Mode to the Story Editor (`M2`).

---

## 3. Verified Technical & Visual Third-Party Guides

1. **G2 Learn — *How to Write on Medium* (2025–2026):**
   `https://learn.g2.com/how-to-write-on-medium`
   Source for **`S01`** (crisp full-window 2025–2026 Story Editor capture showing current serif `Medium` wordmark, live `1 word` selection counter, `#1A8917` rounded pill `Publish` button, outline bell, avatar, and mid-paragraph dark floating toolbar).
2. **Coding Beauty — *How to Use Built-In Syntax Highlighting in Medium Code Blocks* (Nov 2022–2026):**
   `https://codingbeautydev.com/blog/medium-code-blocks/`
   Source for **`S09`** and **`C02`** (focused `#F9F9F9` syntax-highlighted code block, `Auto (<Lang>) ⌄` live language detection, white scrollable language dropdown, `#F0F0F0` inline code pill, `highlight.js` palette, and `#5AA45A` caret).
3. **DEV Community — *Boost Your Medium Visibility: 12 Essential Tips for Writers* (Sep 2024):**
   `https://dev.to/ssukhpinder/boost-your-medium-visibility-12-essential-tips-for-writers-4826`
   Source for **`S10`** (link preview embed card), **`S11`** (multi-image photo grid), **`C01`** (positional Kicker / Title / Subtitle state transitions), and **`C03`** (Drop Cap & two-stage Quote / Pull Quote toolbar transitions).
4. **FindingTom — *How to Write on Medium* (M2 Editor Guide):**
   `https://dev.findingtom.com/how-to-write-on-medium/`
   Source for **`S02`** (`Draft in <Author> Saved` header + `#E6E6E6` left-gutter `Title` / `Subtitle` guide), **`S12`** (`...` overflow dropdown menu), and **`S13`** (two-column Story Preview publish modal).
5. **Cody / Medium Formatting Edge-Case Guide (via Medium RSS):**
   Corroborated formatting constraints: headers cannot be bold/italic, blockquotes invert italics, pull quotes only permit links, single-level lists only, `--` auto em-dash, inline code leading-whitespace rule, `Menlo`/`Monaco` monospace stack, and `Ctrl+?` shortcut bar.
6. **Web Search Verification (`medium-editor` OPTIONS.md & Medium Writer Guides):**
   Confirmed exact inline link-input placeholder (`Paste or type a link`) and exact `+` menu 6-button tooltip labels (`Add an image`, `Add an image from Unsplash`, `Add a video`, `Add an embed`, `Add a new code block`, `Add a new part`).
