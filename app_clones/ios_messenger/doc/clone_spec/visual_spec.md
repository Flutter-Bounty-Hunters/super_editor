# Visual Specification — Apple Messages (iOS 26)

Every layout region, floating glass pill, button, sheet, and bubble documented below is grounded directly in vetted iOS 26 / iOS 26.5 evidence (`S01`–`S14`). **Zero invented chrome** is included — no debug drawers, no custom theme-switcher header bars, and no non-Messages toolbars.

---

## 1. Window Shell & Pane Architecture

Apple Messages on iPhone (`402×874` logical pt reference viewport) uses a **single-column full-bleed mobile navigation stack** transitioning between the **Messages Inbox (`S13`)** and the **Primary Conversation Screen (`S01`, `S04`, `S10`, `S11`)**.

### Primary Conversation Screen (`S01`, `S04`, `S11`, `S14`)
- **Full-bleed scrollable transcript canvas:** Spans edge-to-edge under both the top Liquid Glass header and the bottom floating composer bar (`S04`, `S11`). Messages scroll behind a soft progressive top backdrop blur/gradient veil so text fades smoothly behind the floating header pills (`S04`, `S10`, `S11`).
- **Default background vs. Conversation Background (`S01`, `S03`, `S11`):**
  - Default Light Mode: solid `#FFFFFF` (`S01`, `S02`).
  - Default Dark Mode: solid `#000000` (`S03` modal sheet uses `#1C1C1E`).
  - Custom Conversation Backgrounds (`S11`): edge-to-edge dynamic gradient/photo artwork (e.g., Sunset/Aurora, Water, Sky, Color) that refracts subtly through the top and bottom Liquid Glass capsules.
- **Top Floating Liquid Glass Header (`S01`, `S04`, `S10`, `S11`, `S14`):**
  - **Left:** Circular `44×44` Liquid Glass back button containing a `<` chevron (`S01`, `S04`), expanding into a pill with unread count badge when other conversations have unread messages.
  - **Center:** Centered contact or group circular avatar (`48×48`, `S01`, `S14`) positioned so its bottom edge slightly overlaps the top of a floating Liquid Glass name capsule (`height: 30 px`, `radius: 15 px`) showing the bold contact/group name + subtle gray `›` chevron (e.g., `Ashley ›`, `Lucky 7 ›`, `G.A.L.A. ›` in `S04`, `S10`, `S11`). Tapping opens the Contact/Conversation Details sheet (including Backgrounds switcher in iOS 26).
  - **Right:** Circular `44×44` Liquid Glass button containing an outlined FaceTime video camera icon (`S01`, `S04`, `S10`). (Omitted on SMS/RCS threads without FaceTime — see `S12`.)
- **Bottom Floating Liquid Glass Composer Bar (`S01`, `S02`, `S03`, `S04`, `S07`, `S09`):**
  - Floats above the keyboard (or above the home indicator safe area when idle) with horizontal padding `12 px` and bottom padding `8 px`.
  - **Left:** Circular `38×38` Liquid Glass `+` button (`S01`, `S04`) with a centered `+` glyph (`#000000` in light mode, `#FFFFFF` in dark mode).
  - **Right (flex-expanded):** Pill-shaped Liquid Glass input container (`minHeight: 40 px`, `borderRadius: 20 px`, subtle `0.5 px` glass rim + soft drop shadow) housing the multi-line `SuperEditor` composer (`S02`, `S03`, `S04`).
  - **Trailing Control inside Composer Pill:**
    - When composer is empty: subtle gray microphone/dictation glyph (`S01`, `S11`) or 5-bar audio waveform glyph (`S07`).
    - When composer has text or staged attachments: vibrant `#0088FF` capsule Send button (`40×28 px`, `radius: 14 px`) with a crisp white `↑` arrow (`S04`; green `#4BDD70` for SMS/RCS; soft pale-blue tint when scheduling via Send Later `S09`).
- **Messages Inbox Screen (`S13`, accessible via the top-left `<` back button):**
  - Top floating Liquid Glass `Edit` pill (left) and circular Filter `≡` button (right), large `34 px` bold `Messages` title, conversation rows (blue unread dot, circular avatar, contact name, relative timestamp + `›`, 2-line preview, indented hairline divider), and bottom floating Liquid Glass `🔍 Search` capsule + circular `📝` Compose button (`S13`).

---

## 2. Toolbars & Formatting Controls

Apple Messages keeps the conversation screen uncluttered — formatting controls appear contextually rather than as a permanent desktop ribbon:

1. **Keyboard Accessory / Text Effects Trigger (`S08`):**
   - When the composer is focused with the keyboard active, the predictive-text accessory bar includes the **`≡A` (Text Effects)** button on the right (`S08`).
   - Selecting text inside the composer also surfaces the floating Liquid Glass selection callout (`Cut | Copy | Paste | Replace... | ›` including `Text Effects`, `S08`).
2. **Text Formatting & Text Effects Sheet (`S04`):**
   - Replaces the keyboard area when `≡A` (or `Text Effects` from the selection callout) is tapped (`S04`).
   - Surface: `#E2E4E6` (light) / `#1B1B1D` (dark) with rounded top corners (`20 px`).
   - **Formatting Toggle Row (top):** 4 evenly distributed toggle buttons — **`B`** (Bold), ***`I`*** (Italic), **`U`** (Underline), **`S`** (Strikethrough). Active styles highlight in a circular/pill tinted pill.
   - **Animated Text Effects Grid (below):** 2 columns × 4 rows of white (`#FBFBFB` light / `#404041` dark) pill cards (`radius: 22 px`, `height: 46 px`), each displaying its name with a live preview of its animation:
     - Row 1: **Big** | **Small**
     - Row 2: **Shake** | **Nod**
     - Row 3: **Explode** | **Ripple**
     - Row 4: **Bloom** | **Jitter**
3. **Inline Message Editing Controls (`S08`):**
   - When editing a sent iMessage, the target bubble lifts into an inline white editable bubble flanked by a circular Liquid Glass **`×`** cancel button on the left and a circular `#0088FF` **`✓`** confirm button on the right (`S08`).
4. **Send Later In-Composer Strip (`S09`):**
   - Activating Send Later embeds a dashed light-blue pill header (`🕒 Thu, Apr 10 at 7:00 AM ›` + `×` clear button) directly inside the top of the composer capsule above the text input, paired with a Cupertino wheel date/time picker sheet below (`S09`).

---

## 3. Floating Panels, Dialogs & Overlays

1. **Long-Press Tapback Bar & Context Menu (`S06`, `S07`):**
   - Background blurs and dims while the selected bubble elevates cleanly (`S06`).
   - **Tapback Pill (above bubble):** Horizontal scrollable Liquid Glass capsule (`height: 54 px`, `radius: 27 px`) showing the 6 colorful gradient classic Tapbacks (**Heart**, **Thumbs Up**, **Thumbs Down**, **HA HA**, **`!!`**, **`?`**) followed by recent emojis and a circular thought-bubble smiley (`☺`) picker button attached at bottom-right (`S06`, `S07`).
   - **Context Menu (below bubble):** Floating Liquid Glass card (`radius: 24 px`, `width: ~230 px`) with leading outline icons: `Reply`, `Attach Sticker`, divider, `Copy`, `Translate`, `Select`, `More...` (plus `Edit` within 15 min and `Undo Send` within 2 min for outgoing iMessages).
2. **Tapback Reactor Summary Card (`S07`):**
   - Tapping a Tapback badge on any bubble opens a centered Liquid Glass card near the top displaying each reaction pill above overlapping circular avatars of participants who reacted (`S07`).
3. **Send with Effect Full-Screen Overlay (`S05`):**
   - Triggered by long-pressing the blue `↑` Send button (`S05`).
   - Full-screen frosted Liquid Glass backdrop with title `Send with effect`, segmented pill control (`Bubble` | `Screen`), vertical white capsule selector rail (`SLAM`, `LOUD`, `GENTLE`, `INVISIBLE INK` for Bubble; swipeable full-screen previews for Screen: `Echo`, `Spotlight`, `Balloons`, `Confetti`, `Love`, `Lasers`, `Fireworks`, `Celebration`), active blue `↑` send button, and circular gray `×` cancel button (`S05`).
4. **Plus (`+`) iMessage Apps Vertical Drawer (Apple Support iOS 26 spec, `S01`):**
   - Triggered by tapping the circular `+` button. Dimmed/blurred conversation canvas with a left-aligned vertical list of circular colorful app icons + crisp labels: **Camera**, **Photos**, **Stickers**, **Polls**, **Audio**, **Send Later**, **Location**, **Backgrounds** (scrolls to reveal more).
5. **Inline Reply Focus Thread (`S07`):**
   - Swiping right on a message or tapping `Reply` blurs the surrounding thread, isolates the parent message + its inline replies with subtle vertical gray connector paths, and focuses the composer to send an inline reply (`S07`).
6. **Partial Text Selection Sheet (`Select`, `S06`):**
   - Tapping `Select` from the long-press menu isolates the message text in an interactive selectable sheet so the user can copy a substring.

---

## 4. Document Content & Component Visuals

| Element | Visual Specification | Ref IDs |
| :--- | :--- | :--- |
| **Outgoing iMessage Bubble** | Right-aligned rounded rect (`radius: 19 px`, max width 74% viewport), subtle vertical gradient `#44B5FB` → `#269FFC`, `#FFFFFF` 17 pt text, bottom-right curved Bezier tail ONLY on final message in a consecutive burst. | `S01`, `S04`, `S10`, `S11` |
| **Outgoing RCS / SMS Bubble** | Same geometry as iMessage bubble with `#4BDD70` vibrant green fill and `#FFFFFF` text. | `S12` |
| **Incoming Bubble (Default)** | Left-aligned rounded rect (`radius: 19 px`, max width 74%), `#E9E9EA` (light) / `#262629` (dark) fill, `#000000` / `#FFFFFF` 17 pt text, bottom-left Bezier tail on last bubble of burst. In group chats, small `28 px` avatar sits beside bottom-left of last bubble and `12 pt` gray sender name sits above first bubble of burst. | `S04`, `S10`, `S12`, `S14` |
| **Incoming Bubble (Custom Wallpaper)** | Translucent dark-frosted glass fill (`rgba(60,60,68,0.48)` + backdrop blur) with `#FFFFFF` text for high legibility over colorful backgrounds. | `S11` |
| **Standalone Emoji (1–3 emojis)** | Rendered at `46 pt` with zero bubble background or tail. | `S04` |
| **Rich Formatted & Animated Text** | Bold, Italic, Underline, Strikethrough, and live-animated Text Effects (Big, Small, Shake, Nod, Explode, Ripple, Bloom, Jitter) render live inside both the `SuperEditor` composer and sent bubbles. | `S04`, `S08` |
| **@Mention Highlight** | Mentioned participant names render in bold (and highlight in iMessage blue during composition / autocomplete confirmation). | `S07` |
| **Data Detectors (Links/Dates)** | URLs, dates, and times (e.g., `8am`, `3pm on August 17th`) render with subtle underline styling inside bubbles. | `S10` |
| **Tapback Badge** | Circular thought-bubble badge (`~28 px`) anchored to the top-inner corner of a bubble with two tiny trailing dots; colored fill for self-reactions or frosted surface for others. | `S07`, `S11` |
| **Inline Reply Connector** | Miniature faded quoted parent bubble (`border` outline, `13 pt` muted text) linked via a subtle vertical gray connector line to the reply bubble, with tappable blue `N Replies` label underneath. | `S07` |
| **Interactive Poll Stack** | Right-aligned (or left-aligned) stacked pill options (`radius: 20 px`), winning/voted option in `#FEBD61` with white text, unselected in `#FFF4E2` with amber text and trailing radio ring, overlapping voter avatars, plus trailing `Add Choice` link. | `S10` |
| **Photo & Multi-Photo Stack** | Full-bleed rounded image (`radius: 18 px`) with optional bubble tail (`S08`); multiple photos fan into a tappable stacked deck. | `S08` |
| **Rich Link / Collaboration Card** | Rounded card bubble (`radius: 18 px`) containing preview artwork/icon, bold title, muted domain/app subtitle, and optional trailing badge (`S14`). | `S14` |
| **Audio Message Bubble** | Outgoing blue / incoming gray bubble housing Play/Pause button, interactive scrubbable vertical bar waveform, duration (`0:14`), and optional live transcript preview. | `S07` |
| **Scheduled (Send Later) Bubble** | Outgoing bubble with dashed `#6BC5FB` stroke (`1.5 px`), white/transparent fill, centered `Send Later` + date/time + blue `Edit` header above. | `S09` |
| **Status & System Notices** | Centered `iMessage` + `🔒 Encrypted` header (`S01`), centered `Today 9:41 AM` timestamp breaks, right-aligned `Delivered` / `Read` / `Delivered • Edited` under last outgoing bubble (`S01`, `S08`), centered `You unsent a message` (`S08`), and animated 3-dot typing indicator bubble. | `S01`, `S08`, `S12` |
