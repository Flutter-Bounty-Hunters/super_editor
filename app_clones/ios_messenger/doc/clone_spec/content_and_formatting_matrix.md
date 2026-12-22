# Content & Formatting Matrix — Apple Messages (iOS 26)

Exhaustive audit of every content type and formatting capability in Apple Messages (iOS 26) across the 4 mandatory buckets.

---

## 1. Inline Formatting & Spans

| Feature | Trigger / Syntax | Shortcut | Toolbar / UI Control | Rendering & Edit UX | Ref ID |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Bold** | Selection or caret toggle | `Cmd + B` | `≡A` Text Effects sheet → `B` button | Bold weight (`FontWeight.w700`) live in composer and sent bubble; combinable with I/U/S and Text Effects. | `S04`, `S08` |
| **Italic** | Selection or caret toggle | `Cmd + I` | `≡A` Text Effects sheet → `I` button | Slanted italic style live in composer and sent bubble; combinable with B/U/S and Text Effects. | `S04` |
| **Underline** | Selection or caret toggle | `Cmd + U` | `≡A` Text Effects sheet → `U` button | Underlined text decoration live in composer and sent bubble. | `S04` |
| **Strikethrough** | Selection or caret toggle | `Cmd + Shift + X` | `≡A` Text Effects sheet → `S` button | Line-through text decoration live in composer and sent bubble. | `S04` |
| **Text Effects (8 Animated Spans)** | Selection or caret/word toggle | — | `≡A` Text Effects sheet → 2×4 grid (`Big`, `Small`, `Shake`, `Nod`, `Explode`, `Ripple`, `Bloom`, `Jitter`) | Per-span live animated text rendering in both `SuperEditor` composer and sent iMessage bubbles. Mutually exclusive per character span; combinable with B/I/U/S. | `S04`, `S08` |
| **@Mentions** | Type `@` + member name (or contact first name) in group chat | — | Inline autocomplete suggestion chip above composer | Highlighted in blue while composing; rendered bold in sent bubble (`"Even on dessert, Rody?!"`). | `S07` |
| **Auto-Detected Links & Dates** | Typing URLs (`https://...`) or dates/times (`8am`, `3pm on August 17th`) | — | Automatic data detector | Underlined interactive spans inside sent bubbles; standalone URLs also generate rich link preview cards. | `S10` |
| **Standalone Large Emoji** | Message containing strictly 1–3 emojis and no other text | — | Standard emoji input | Renders at `46 pt` without any bubble background or tail. | `S04` |
| **Inline Code / Highlight / Math / Footnotes** | *Not supported by Apple Messages* | — | None | Apple Messages does not support inline code pills, text colors/highlights, LaTeX math, or footnotes. | `S04` |

---

## 2. Block Formatting & Structure

Apple Messages is a conversational messaging editor rather than a long-form document processor, so traditional document blocks are minimal while conversational block structures are rich:

| Feature | Trigger / Syntax | Rendering & Behavior | Ref ID |
| :--- | :--- | :--- | :--- |
| **Multi-line Paragraphs** | `Shift+Return` / keyboard return key | Preserves multi-line breaks inside a single message bubble and expands the floating composer pill vertically. | `S02`, `S03`, `S04` |
| **Grouped Message Bursts** | Consecutive messages from same sender within short interval | Tight `2.5 px` vertical spacing; only the final bubble in the burst displays the curved bottom-left/bottom-right tail (`S04`). | `S04`, `S10` |
| **Date / Timestamp Dividers** | Automatic time gap breaks | Centered `11.5 pt` muted label (`Today 9:41 AM`, `Yesterday 6:12 PM`). | `S01`, `S06`, `S12` |
| **Inline Reply Thread Blocks** | Swipe right on bubble or long-press → `Reply` | Quoted miniature parent bubble + vertical gray connector + tappable blue `N Replies` link. | `S07` |
| **System Notices** | Unsend / Background changed | Centered muted single-line notice (`You unsent a message`, `You changed the background`). | `S08` |
| **Headings / Lists / Todos / Blockquotes / Code Blocks / Dividers** | *Not supported by Apple Messages* | Apple Messages does not convert Markdown headings, bullet/numbered/task lists, blockquotes, fenced code blocks, or horizontal rules. | `S04` |

---

## 3. Tables

**Not supported by target app.** Apple Messages (iOS 26) does not have table creation, cell editing, or table rendering.

---

## 4. Rich Embeds, Images, Link Previews & File Attachments

| Feature | Insertion Path | Rendering & Interactive UX | Ref ID |
| :--- | :--- | :--- | :--- |
| **Photos & Multi-Photo Stacks** | `+` → **Photos** (or long-press `+` shortcut) or **Camera** | Staged as removable rounded thumbnails inside the top of the composer pill (with optional text caption below); sent as full-bleed rounded photo bubbles with bubble tail (`S08`) or tappable fanned stacks for multiple photos; tap opens full-screen lightbox. | `S08`, `S01` |
| **Interactive Polls (iOS 26)** | `+` → **Polls** | Poll creator sheet (optional prompt + 2–12 choices); renders stacked amber/cream vote pills with live voter avatar stacks, multi-select vote toggling, and inline `Add Choice` (`S10`). | `S10` |
| **Audio Messages** | `+` → **Audio** (or audio waveform button in composer) | Live waveform recorder inside composer pill (Stop / Play preview / Cancel / Send); sent as playable audio bubble with scrubbable waveform bars, duration counter, and transcript preview. | `S07` |
| **Stickers** | `+` → **Stickers** or long-press bubble → **Attach Sticker** | Sent standalone without bubble chrome or peeled/placed onto existing bubbles (`S06`, `S11`). | `S06`, `S11` |
| **Rich Link Preview & Collaboration Cards** | Sending a URL (`https://...`) or shared Note/document link | Rounded preview card bubble with cover artwork/icon, bold title, muted domain/app label, and tap action (`S14`). | `S14` |
| **Location Pin Card** | `+` → **Location** | Rounded map pin preview card showing location name and coordinates/address. | `S01` |
| **Send Later Scheduled Messages** | `+` → **Send Later** | Dashed light-blue outline bubble at bottom of thread under `Send Later` time header with `Edit` (`Edit Time`, `Send Message`, `Delete`). | `S09` |
| **Bubble & Screen Effects** | Long-press blue `↑` Send button | Bubble effects (`Slam`, `Loud`, `Gentle`, `Invisible Ink` scratch-to-reveal) and Full-Screen effects (`Balloons`, `Confetti`, `Lasers`, `Fireworks`, `Celebration`, `Love`, `Spotlight`, `Echo`) with `Replay` trigger. | `S05` |
