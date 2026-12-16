# Slack for Desktop — Content & Formatting Matrix

Exhaustive verification checklist of all Slack message-composer and rendered-message capabilities across the 4 mandatory buckets.

---

## 1. Inline Formatting & Spans

| Feature | Trigger / Syntax | Shortcut (macOS) | Toolbar Control | Rendering & Edit UX | Ref ID |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Bold** | `*text*` or `**text**` | `⌘ B` | `B` button | Weight 700; live conversion consumes asterisks; active `B` pill (`#EAEAEA`) | `S03`, `S05`, `S06`, `C01` |
| **Italic** | `_text_` | `⌘ I` | `I` button | Slanted italic; combinable with Bold/Strike/Underline | `S03`, `S05`, `S06` |
| **Underline** | Toolbar / shortcut only | `⌘ U` | `U` button | Standard underline; combinable with other inline styles | `S03`, `S04`, `S05` |
| **Strikethrough** | `~text~` *(single tilde)* | `⌘ ⇧ X` | `S` button | Line-through; note `~~text~~` stays literal on typing but converts on Markdown paste | `S03`, `S05`, `S06` |
| **Inline Code** | `` `text` `` | `⌘ ⇧ C` | `</>` button | `12 px` monospace crimson (`#C01343`) on `#F6F6F6` pill with `1 px` `#DADADA` border, `radius 3 px`; combinable with Bold (`S06`) | `S05`, `S06`, `S14` |
| **Hyperlink (Named)** | `[text](url)` + `⌘⇧F`, paste URL over selection, or Link modal | `⌘ ⇧ U` or `⌘ V` (URL on selection) | `🔗` Link button | `#1264A3` (light) / `#1D9BD1` (dark), underline on hover; `Add link` modal has `Text` + `Link` + `Save` | `S05`, `S06`, `S12` |
| **Auto-linked Bare URL** | Typing/pasting `https://...` | Automatic | — | Auto-styled in `#1264A3` clickable blue; triggers unfurl card on send | `S06`, `S12` |
| **`@user` / `@channel` / `@here` Mention** | Typing `@` + query | `@` autocomplete (`Enter`/`Tab`) | `@` button | Atomic pill (`#E5F7FD` bg, `#1264A3` text; `#FFFAE0` warm yellow bg for self-mention); floating popover with avatars & presence dots | `S01`, `S06`, `S10`, `S14`, `C02` |
| **`#channel` Mention** | Typing `#` + channel name | `#` autocomplete (`Enter`/`Tab`) | — | Atomic pill (`#E5F7FD` bg, `#1264A3` text); clicking switches to that channel | `S06` |
| **Emoji & `:shortcode:`** | Typing `:name:` or picking from Emoji Picker | `:` autocomplete | `☺` button | Floating autocomplete with yellow match highlight (`S11`); full categorized picker (`S11`); jumbo size when message is emoji-only (up to 23 emoji) | `S06`, `S11`, `C03` |
| **Inline Hex Color Swatch** | Typing `#RRGGBB` (e.g., `#EF4444`) | Automatic | — | Renders `12×12 px` rounded colored square swatch right next to the hex code | `S14` |
| **Slash Command** | Typing `/` at start of composer | `/` autocomplete | `[/]` button | Floating command menu (`/shrug`, `/topic`, `/status`, `/darkmode`, `/collapse`, `/table`, etc.) | `S04`, `S05` |
| **Text / Background Color Picker** | Not supported by Slack | — | None | Slack intentionally has no custom text color or highlight picker in messages (`sources.md`) | `S05`, `S14` |

---

## 2. Block Formatting & Structure

| Block Type | Trigger / Syntax | Shortcut (macOS) | Toolbar Control | Rendering & Edit UX | Ref ID |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Paragraph (Normal)** | Default block | — | `¶ ⌄ → Normal` | `15 px` Slack-Lato, `1.47` line height; `Shift+Enter` adds line break, `Enter` sends | `S05`, `S06` |
| **Headings (Big / Medium / Small)** | `# `, `## `, `### ` at line start or `¶ ⌄` dropdown | — | `¶ ⌄` dropdown | Bold structured headings (`22 px` / `18 px` / `15 px`) added in late-2026 composer | `S03`, `S05`, `S14` |
| **Bulleted List (Nested)** | `* ` or `- ` at line start | `⌘ ⇧ 8` | `•` button | Level 0 `•` solid disc, Level 1 `○` hollow circle, Level 2 `▪`; `Tab`/`Shift+Tab` indent/outdent; `Enter` on empty exits | `S05`, `S06`, `S14` |
| **Ordered (Numbered) List (Nested)** | `1. ` at line start | `⌘ ⇧ 7` | `1 2` button | Sequential `1.`, `2.`, `3.` (nested `a.`, `b.`); `Tab`/`Shift+Tab` indent/outdent; `Enter` on empty exits | `S05`, `S06`, `S14` |
| **Blockquote** | `> ` at line start | `⌘ ⇧ 9` | `|≡` button | `4 px` rounded `#DDDDDD` left vertical accent bar, `12 px` inset; `Enter` on empty exits | `S05`, `S06`, `S14` |
| **Fenced Code Block** | ```` ``` ```` + space/Enter | `⌘ ⌥ ⇧ C` | `[</>]` button | Full-width `#F8F8F8` (`#222529` dark) box, `1 px` `#DDDDDD` border, `radius 4 px`, `12 px` monospace; optional language label + line numbers + copy button | `S05`, `S06`, `S14` |
| **Horizontal Divider** | Toolbar button (or pasted Markdown `---`) | — | `=̲` Divider button | Full-width `1 px` `#DDDDDD` horizontal line separating message sections | `S03`, `S05`, `S14` |
| **Colored Vertical Attachment Bar** | System/app attachments (`good`, `warning`, `danger`, hex) | — | — | `4 px` colored left vertical bar (`#2EB886`, `#DAA038`, `#A30200`) beside structured message block | `S14` |
| **Task / Checklist Block** | Rendered in Markdown/Block Kit messages (unchecked/checked strikethrough); no composer button | — | None in composer | Rendered checkboxes with strikethrough when checked (`S14`); composer has no native checklist button | `S14` |

---

## 3. Tables

| Capability | Behavior & Spec | Ref ID |
| :--- | :--- | :--- |
| **Creation Paths** | Supported natively in late-2026 Slack messages by **pasting** a Markdown pipe table (`\| Col1 \| Col2 \|`) or tab-separated spreadsheet cells into the composer, or via the `+` Attach / `/table` helper (`S13`). | `S13`, `S14` |
| **Composer Representation** | Appears as a rounded **Table attachment chip** (`Table` title + bold column headers + row preview + remove `×` button) docked inside the composer below the text area (`S13`). | `S13` |
| **Rendered Feed Layout** | `8 px` rounded outer container with `1 px` `#DDDDDD` border and crisp `1 px` internal row/column grid lines; bold first header row (`Task`, `Owner`, `Hours`); clean left-aligned body cells (`8 px 12 px` padding) (`S13`, `S14`). | `S13`, `S14` |
| **Limits & Formatting** | Slack native message tables support up to 20 columns and 100 rows; inline formatting (bold, italic, links, inline code) works inside cells. | `S13`, `S14` |

---

## 4. Rich Embeds, Images, Link Previews & File Attachments

| Embed / Attachment Type | Creation / Trigger | Visual & Interactive UX | Ref ID |
| :--- | :--- | :--- | :--- |
| **Image Attachments** | `+ → Upload from computer`, drag-and-drop, or clipboard paste (`⌘V`) | Staging thumbnail chip with `×` inside composer before send; rendered inline as rounded image card (`radius 8 px`, max-width `360 px`) with filename header and collapse caret | `S11`, `S12` |
| **File Attachment Cards** | `+ → Upload from computer` (PDF, Doc, Canvas, Zip, etc.) | Rounded bordered card (`radius 8 px`, `1 px` `#DDDDDD` border) with colored file-type icon, bold filename, file type/size subtitle | `S01`, `S02`, `S11` |
| **Syntax-Highlighted Code Snippets** | `+ → Create a code snippet` or `⌘ ⇧ Enter` in composer | Rounded bordered snippet card with light-gray line-number gutter (`1, 2, 3`), language badge, copy-to-clipboard button, and syntax-highlighted monospace code | `S12`, `S14` |
| **Link Preview / Unfurl Cards** | Automatically generated when sending a message containing a recognized URL | `4 px` left `#DDDDDD` accent bar, site favicon + publisher name, bold `#1264A3` link title, description text, size + blue collapse caret, rounded thumbnail image, hover `×` to remove preview | `S12` |
| **Voice / Audio Clip Card** | Recorded/attached audio clip via `+` Attach menu | Rounded pill card with circular blue Play/Pause button, interactive waveform bars, duration (`1:21`), and `View full transcript` link | `S02` |
| **Emoji Reactions** | Hover message → `☺+` or quick reaction → Emoji Picker | Horizontal wrapped row of `24 px` rounded pills (`#F2F2F2` default; `#E8F5FA` with `1 px` `#1264A3` border when toggled by current user) with emoji + count | `S01`, `S02`, `S11`, `C03` |
| **Thread Reply Summary Bar** | Any message with ≥1 reply | Overlapping `24×24 px` participant avatars + bold `#1264A3` `N replies` link + muted `Last reply ...`; clicking opens right-hand Thread side panel | `S01`, `S02`, `S08`, `S09` |
