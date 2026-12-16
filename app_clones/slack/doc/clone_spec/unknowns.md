# Slack for Desktop — Verified Unknowns & Pragmatic Guidance

Details that public visual/documentation evidence could not verify with 100% pixel or millisecond precision, paired with pragmatic implementation choices:

1. **Proprietary `Slack-Lato` & `Slack-Roboto-Mono` Font Binaries:**
   - *Gap:* Slack bundles customized `Slack-Lato` and `Slack-Roboto-Mono` builds inside its Electron app that cannot be redistributed.
   - *Guidance:* Use open-source **Lato** (or system sans-serif fallback with identical `15 px` / `1.46668` metrics) and **Roboto Mono / Menlo / SF Mono** (`12 px`) for inline code and code blocks.

2. **December 2026 Inline Composer Rollout vs. Classic Top-Bar Composer:**
   - *Gap:* Slack began gradually rolling out the December 2026 Writing Space refresh (`S03`: `Aa` expands formatting inline on the bottom row + dedicated Schedule clock + green `↑` Send pill) while most desktop workspaces still display the classic 2-row composer (`S04`, `S05`: top `#F8F8F8` formatting bar + bottom `+ Aa ☺ @` row + green `▶ | ⌄` split Send button).
   - *Guidance:* Implement the full late-2026 formatting feature set (`B, I, U, S, ¶ ⌄, Link, Ordered, Bulleted, Blockquote, Inline Code, Code Block, Divider`) with the crisp top `#F8F8F8` formatting strip toggled by `Aa` (`S04`, `S05`) — which keeps all formatting buttons legible without crowding narrow thread composers and matches the majority of 2026 desktop captures — plus the `✎` Drafts button and `↕` expand toggle from `S03`.

3. **Exact `¶ ⌄` Paragraph Dropdown Menu Spacing & Shortcuts:**
   - *Gap:* While late-2026 live testing confirms the `¶ ⌄` dropdown offers Normal text plus Big, Medium, and Small headings (`S03`, `S05`, `S14`), no public screenshot captured the open `¶ ⌄` popup menu pixel-for-pixel.
   - *Guidance:* Render a clean Slack-styled `8 px` rounded popover menu matching `S07`/`S15` (`Normal text`, `Big heading`, `Medium heading`, `Small heading`) with active checkmark and live visual preview weights (`22 px` / `18 px` / `15 px` bold).

4. **Exact Micro-Animation Timings & Curves:**
   - *Gap:* Public GIFs (`C01`–`C03`) run at 10–15 fps and do not expose exact CSS transition durations for hover action bars, popover entrances, or sidebar rail tooltips.
   - *Guidance:* Use crisp desktop-native durations (`120–150 ms`, `Curves.easeOutCubic`) for hover toolbars and popovers, and instant zero-lag response for typing, autocomplete selection, and message sending.

5. **Exact Slack Custom Icon SVG Paths:**
   - *Gap:* Slack's proprietary icon font (`slack-icons-v2`) is bundled inside its authenticated client.
   - *Guidance:* Build crisp, pixel-aligned custom `CustomPainter` / vector icon paths or standard Material/Cupertino outline icons matching the exact visual anatomy shown in `S01`–`S15` (thin `1.5–1.75 px` stroke weight, `18–20 px` optical box).

6. **Exact Dark Mode Aubergine Sidebar Ramp:**
   - *Gap:* `S16` verifies exact Dark Mode message canvas (`#1B1D21`), elevated badge (`#282A2E`), primary ink (`#D1D2D3`), and secondary ink (`#ABABAD`), while Slack's "Darker sidebars" aubergine variant varies slightly by user theme preference.
   - *Guidance:* Pair `#1B1D21` dark canvas with Slack's standard dark-mode aubergine sidebar surfaces (`#19171D` rail, `#1E1B24` sidebar, `#350D36` / `#3E103F` accents) and `#222428` composer background, maintaining ≥ 7:1 text contrast.
