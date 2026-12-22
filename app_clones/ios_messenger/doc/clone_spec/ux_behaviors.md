# UX Behaviors & Interaction Lifecycle — Apple Messages (iOS 26)

All behaviors below are grounded in official Apple iOS 26 Support documentation and curated captures (`S01`–`S14`).

---

## 1. Signature Editor & Conversation Mechanics

1. **Floating `SuperEditor` Message Composer (`S01`, `S02`, `S03`, `S04`):**
   - Starts as a single-line Liquid Glass pill (`40 px` tall) with `"iMessage"` (or `"Text Message • RCS"` / `"Text Message • SMS"`) placeholder and a trailing dictation/audio button.
   - As text wraps or newlines are inserted, the pill smoothly expands upward up to ~5–6 visible lines before scrolling internally (`S02`, `S03`).
   - As soon as at least 1 non-whitespace character or staged attachment (photo/sticker/poll) is present, the trailing icon morphs into the active `#0088FF` capsule `↑` Send button (`S04`).
   - Tapping `↑` sends the message immediately, appends it to the transcript with spring-in animation, scrolls to bottom, resets active formatting/text effects, and triggers `Delivered` receipt.
   - **Long-pressing `↑`** opens the full-screen `Send with effect` Liquid Glass overlay (`Bubble` and `Screen` effects, `S05`).

2. **Rich Inline Formatting & Animated Text Effects (`S04`, `S08`):**
   - Available on iMessage threads (disabled/plain on SMS).
   - **Two application modes:**
     - *Selection mode:* Select any letter, word, emoji, or phrase → tap `≡A` (Text Effects button) or choose `Text Effects` from the selection callout → toggle **Bold (`B`)**, **Italic (`I`)**, **Underline (`U`)**, **Strikethrough (`S`)**, or choose one of the **8 Text Effects** (**Big**, **Small**, **Shake**, **Nod**, **Explode**, **Ripple**, **Bloom**, **Jitter**). The selected range immediately renders the formatting and plays the animation **live inside the composer**!
     - *Typing / whole-word mode:* Tap `≡A` with a collapsed caret → toggle formatting or an effect → newly typed characters inherit those attributions (or if the caret is inside an existing word with no selection, Apple Messages applies the chosen effect to the current word or upcoming text).
   - **Exclusivity rule:** The 4 inline formatting styles (`B`, `I`, `U`, `S`) can be freely combined with each other AND with a Text Effect; however, only **one** Text Effect (`Big` / `Small` / `Shake` / `Nod` / `Explode` / `Ripple` / `Bloom` / `Jitter`) can be active on a given character span at a time (selecting a different effect replaces the prior effect on that span; tapping the active effect toggles it off).
   - **Sent rendering:** Sent bubbles preserve all inline formatting spans and play their animated Text Effects continuously/periodically on loop inside the message bubble.

3. **@Mentions in Group Conversations (`S07`):**
   - Typing `@` (or typing a participant's first name) in a group thread surfaces a matching mention suggestion above the composer.
   - Selecting the suggestion inserts an attributed mention span (highlighted in iMessage blue while composing, rendered **bold** in sent bubbles as seen in `S07`: `"Even on dessert, Rody?!"`).

4. **Tapback Reactions (`S06`, `S07`, `S11`):**
   - **Double-tap** OR **long-press** any message bubble to open the blurred focus overlay with the floating Liquid Glass Tapback pill (`Heart`, `Thumbs Up`, `Thumbs Down`, `HA HA`, `!!`, `?`, recent emojis, and `☺` full emoji picker button) plus the context menu below (`S06`).
   - Selecting a Tapback attaches a thought-bubble badge to the message's top-inner corner (`S07`, `S11`). Tapping the same Tapback again removes your reaction; tapping a different one replaces yours.
   - Tapping an existing Tapback badge on a bubble opens the Tapback Summary popover listing each reaction and the participants who reacted (`S07`).

5. **Inline Replies & Swipe Gestures (`S06`, `S07`):**
   - **Swipe right** on any message bubble (with subtle reply arrow reveal & haptic snap) OR long-press → **Reply** enters Inline Reply mode (`S06`, `S07`), blurring unrelated messages and pinning the quoted target above the composer.
   - Sending attaches the reply to that parent with a quoted miniature bubble preview, vertical thread connector, and tappable blue `N Replies` badge (`S07`). Tapping `N Replies` opens the focused thread view.
   - **Swipe left** across the transcript smoothly shifts bubbles slightly left to reveal exact per-message timestamps (`9:41 AM`) aligned along the right margin; releasing springs them back.

6. **Edit Message & Undo Send (`S08`):**
   - **Edit (within 15 min, up to 5 edits on outgoing iMessages):** Long-press outgoing bubble → **Edit** → bubble transforms into an inline editable `SuperEditor` card flanked by `×` (cancel) and blue `✓` (confirm) (`S08`). Confirming updates the bubble text, appends `• Edited` beside `Delivered`, and preserves prior versions. Tapping blue **`Edited`** expands the previous versions stacked softly above the edited bubble.
   - **Undo Send (within 2 min on outgoing iMessages):** Long-press outgoing bubble → **Undo Send** → bubble dissolves/poofs out and is replaced by centered muted text `"You unsent a message"` (`S08`).

7. **Interactive Polls (`S10`):**
   - Accessed via `+` → **Polls**. User enters a question/prompt (optional) and 2–12 choices, then sends.
   - In the transcript, tapping any poll option toggles the user's vote (multi-vote allowed), immediately updating voter avatar stacks and highlighting the leading/voted option in rich `#FEBD61` amber (`S10`).
   - Tapping **`Add Choice`** lets any participant append a new option inline (`S10`).

8. **Send Later Scheduling (`S09`):**
   - Accessed via `+` → **Send Later**. Opens a Cupertino date/time picker sheet and adds a dashed blue schedule pill (`🕒 Thu, Apr 10 at 7:00 AM ›` with `×`) inside the composer (`S09`).
   - Tapping Send appends the message in a dashed-blue scheduled bubble at the bottom of the transcript under a `Send Later` timestamp header with blue `Edit` (`Edit Time` / `Send Now` / `Delete Message`).

9. **Conversation Backgrounds (`S11`):**
   - Accessed via tapping the centered Contact/Group Name pill (`Ashley ›`) → **Backgrounds** (or via `+` drawer shortcut). Switching backgrounds updates the thread wallpaper live and automatically switches incoming bubbles to translucent frosted glass with white text for legibility (`S11`).

10. **Bubble & Screen Effects (`S05`):**
    - Long-pressing `↑` opens `Send with effect` (`S05`).
    - **Bubble Effects:** `Slam` (impact scale-down + shake), `Loud` (swell-up shake), `Gentle` (soft expand from small), `Invisible Ink` (shimmering particle noise overlay cleared by swiping/tapping the bubble to reveal, then re-hiding after a few seconds!).
    - **Screen Effects:** Full-screen animated overlays (`Balloons`, `Confetti`, `Lasers`, `Fireworks`, `Celebration`, `Love`, `Spotlight`, `Echo`) with a `Replay` button beneath the sent bubble.

---

## 2. Editing Lifecycle & Syntax Transition Rules

| Feature | Before Trigger | Immediately After Trigger (Caret Active) | Caret Leaves Span / Line | Caret Re-Enters / Selects | Exit / Deletion |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Inline Styles (`B`/`I`/`U`/`S`)** | Plain 17 pt text inside composer pill (`S02`). | Selected text immediately renders bold/italic/underline/strikethrough; or with collapsed caret, toggled style activates in the `≡A` bar and applies to subsequent typed characters (`S04`). | Style remains permanently attributed to the formatted range (no hidden Markdown delimiters). | Moving caret inside a styled span reflects active toggles (`B`/`I`/`U`/`S`) in the `≡A` sheet. | Toggle button off in `≡A` sheet or backspace over the styled characters. |
| **Text Effects (8 animations)** | Plain or formatted text inside composer (`S04`). | Applying e.g. `Explode` or `Ripple` immediately plays the animated glyph effect on that span live inside the composer (`S04`). Replaces any prior Text Effect on the same span. | Span continues rendering its subtle effect preview in composer and animates in sent bubble. | Caret inside effect span highlights the active effect card in the `≡A` grid. | Tap active effect card again to remove effect, or delete the text. |
| **@Mention Autocomplete** | Typing `@` or partial member name in a group thread. | Floating suggestion chip(s) appear above the composer pill; tapping inserts a blue-highlighted mention span (`SuperEditor` attribution). | Mention stays attributed as a single participant reference; renders bold in sent bubble (`S07`). | Caret inside/at end allows normal editing; editing characters breaks mention attribution back to plain text. | Backspace removes characters or deletes the mention span. |
| **Inline Message Edit** | Sent outgoing iMessage bubble (`Delivered`). | Bubble elevates into editable white pill with `×` and blue `✓` buttons; caret placed at end of message text (`S08`). | Tapping `✓` commits edited rich text + appends blue `Edited` badge; tapping `×` discards changes. | Tapping blue `Edited` toggles expanded version history above the bubble (`S08`). | Available up to 5 edits within 15 minutes; edit menu item hides after window expires. |
| **Standalone Emoji Auto-Scale** | Typing 1–3 emojis with no other text in composer. | Composer displays normal 17 pt emojis; upon sending, bubble chrome disappears and emojis render at `46 pt` (`S04`). | N/A (applies on send). | Editing to add text converts back to a normal blue bubble on commit. | Standard message Undo Send / Delete. |
| **Send Later Mode** | Normal composer pill (`iMessage`). | Dashed blue schedule strip (`🕒 <time> ›` + `×`) docks inside top of composer pill; Cupertino date picker opens (`S09`). | Sending creates a dashed-outline scheduled bubble at thread bottom and clears schedule mode. | Tapping `Edit` above scheduled bubble offers `Send Message`, `Edit Time`, or `Delete`. | Tapping `×` on composer schedule strip immediately exits Send Later back to normal send. |

---

## 3. Keyboard Shortcuts Table (Hardware Keyboard / iPadOS & macOS Testing)

| Shortcut | Action |
| :--- | :--- |
| `Return` / `Enter` | Send message (or `Shift+Return` / `Option+Return` to insert a newline inside the composer) |
| `Cmd + B` | Toggle **Bold** attribution on selection / caret |
| `Cmd + I` | Toggle *Italic* attribution on selection / caret |
| `Cmd + U` | Toggle <u>Underline</u> attribution on selection / caret |
| `Cmd + Shift + X` | Toggle ~~Strikethrough~~ attribution on selection / caret |
| `Cmd + Z` / `Cmd + Shift + Z` | Undo / Redo inside the `SuperEditor` composer |
| `Escape` | Dismiss active overlay (Text Effects sheet, `+` drawer, Tapback menu, Inline Edit, or Send with Effect) |
