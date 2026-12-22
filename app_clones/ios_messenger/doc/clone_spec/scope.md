# Scope Boundary — Apple Messages (iOS 26) Clone

Clean binary boundary separating primary-screen Messages editor/conversation capabilities (**In Scope**) from non-document product infrastructure (**Out of Scope**).

---

## In Scope

Every genuine primary-screen editor, composer, transcript, and messaging UX capability of Apple Messages (iOS 26):

1. **Authentic iOS 26 Liquid Glass Shell (Zero Invented Chrome):**
   - Primary Conversation Screen with floating circular Liquid Glass `<` back button (with unread badge), centered overlapping contact/group avatar + floating name pill (`Name ›`), and circular FaceTime video pill (`S01`, `S04`, `S11`).
   - Messages Inbox view reachable via the `<` back button (Edit, Filter, unread blue dots, conversation previews, bottom floating Liquid Glass Search + Compose pills, `S13`) so users can switch between 1:1 iMessage, Group iMessage, and SMS/RCS threads authentically.
   - Light Mode and Dark Mode following system/platform `Brightness` (`S02`, `S03`) — no invented theme-toggle chrome in the app bar.
   - iOS 26 Conversation Backgrounds (Default, Aurora, Sunset, Ocean Water, Meadow, Midnight) accessible through the real Contact/Group Details sheet when tapping the centered `Name ›` pill (`S11`).
2. **`SuperEditor`-Powered Message Composer:**
   - Floating Liquid Glass pill with circular `+` button, multi-line auto-growing `SuperEditor` input, inline attachment staging strip (removable photo thumbnails / Send Later schedule pill), microphone/waveform icon when empty, and vibrant blue/green capsule `↑` Send button when populated (`S01`–`S04`, `S09`).
   - Full rich text editing powered by `SuperEditor` (`MutableDocument`, `MutableDocumentComposer`, `Editor`) with custom attributions for **Bold**, **Italic**, **Underline**, **Strikethrough**, **all 8 Animated Text Effects** (`Big`, `Small`, `Shake`, `Nod`, `Explode`, `Ripple`, `Bloom`, `Jitter`), and **@Mentions** (`S04`, `S07`, `S08`).
   - Contextual **`≡A` Text Formatting & Text Effects sheet** (`B`/`I`/`U`/`S` + 2×4 live-animated effect cards, `S04`) accessible via the keyboard accessory trigger or text selection callout (`S08`).
   - Hardware keyboard shortcuts (`Cmd+B`, `Cmd+I`, `Cmd+U`, `Cmd+Shift+X`, `Enter` to send / `Shift+Enter` newline, `Escape` to dismiss overlays) — headless/keyboard-verified with no invented desktop toolbar.
3. **Rich Message Bubbles & Transcript Interactions:**
   - Outgoing iMessage blue gradient bubbles, outgoing RCS/SMS green bubbles, incoming light/dark gray bubbles, and frosted translucent incoming bubbles over custom backgrounds, with grouped corner spacing and Bezier tails on final burst messages (`S01`, `S04`, `S11`, `S12`).
   - Live-animated Text Effects rendering inside sent bubbles (every effect animates authentically on the attributed character runs, not just static styling).
   - Standalone 1–3 large emoji messages (`46 pt`, no bubble, `S04`), underlined date/time/URL data detectors (`S10`), rich Link Preview cards (`S14`), photo bubbles & multi-photo stacks (`S08`), audio message bubbles with playable scrubbable waveform (`S07`), interactive iOS 26 Polls with live voting & `Add Choice` (`S10`), and dashed-outline Send Later scheduled bubbles (`S09`).
   - Double-tap / long-press blurred overlay with scrollable Liquid Glass **Tapback Bar** (6 colorful gradient classic Tapbacks + recent emojis + full emoji picker) and **Context Menu** (`Reply`, `Attach Sticker`, `Copy`, `Select`, `Edit`, `Undo Send`, `More/Delete`, `S06`), plus **Tapback Summary Popover** (`S07`).
   - **Inline Replies** via swipe-right gesture or context menu, miniature quoted parent previews, vertical thread connectors, and focused thread view (`S07`).
   - **Swipe-left to reveal per-message timestamps**.
   - **Inline Message Editing** (elevated `SuperEditor` bubble with `×` and blue `✓`, `Delivered • Edited` badge, tappable edit history expansion, 5-edit / 15-min rule, `S08`) and **Undo Send** (dissolve animation + `"You unsent a message"` notice within 2-min window, `S08`).
   - **Long-press Send → Send with Effect overlay** (`Bubble`: Slam, Loud, Gentle, Invisible Ink with interactive scratch-to-reveal; `Screen`: Balloons, Confetti, Fireworks, Lasers, Love, Spotlight, Echo, Celebration + `Replay` button, `S05`).
   - **Plus (`+`) Attachment Drawer** with interactive Photos picker (curated local sample photos), Stickers, Polls creator, Audio recorder, Send Later Cupertino wheel picker, and Location card.
   - Live typing indicator bubble, `Delivered` / `Read` receipts, and `Select` partial-text selection sheet (`S06`).

---

## Explicitly Out of Scope

- Real APNs / iMessage / SMS / RCS carrier networking, Apple ID authentication, end-to-end encryption key exchange, or iCloud sync.
- Real live FaceTime video/audio calling (tapping the FaceTime video button shows an authentic non-destructive action sheet / alert rather than WebRTC calling).
- Real Apple Cash payments / Wallet integration or real third-party iMessage App Store downloads.
- Real on-device Apple Intelligence LLM backends (Live Translation ML model, Genmoji / Image Playground diffusion generation).
- Real device camera/microphone hardware capture or live GPS/MapKit tiles (Camera/Photos/Audio/Location flows use deterministic in-app mock assets & simulated waveform recording so everything works reliably cross-platform and in widget tests).
- Real iOS system Settings app, Check In safety telemetry, Satellite radio hardware, or CarPlay UI.
- Any invented demo/showcase host chrome (such as custom debug bars, theme switcher buttons in the header, or sample-picker drawers not present in Apple Messages).
