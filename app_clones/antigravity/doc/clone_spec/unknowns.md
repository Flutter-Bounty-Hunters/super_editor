# Google Antigravity App (v2.41.1) — Unknowns & Implementation Guidance

Honest log of visual or behavioral micro-details that public documentation and screenshots could not confirm with 100% certainty, paired with pragmatic implementation choices.

1. **Exact Proprietary Typeface (`Google Sans`):**
   - Official screenshots use Google's proprietary UI sans-serif paired with a crisp monospace font for code/diffs.
   - **Guidance:** Bundle open-source `Inter` (or clean system SF Pro / Roboto fallback) + `FiraMono` (already used across sibling `app_clones/`) with tight tracking (`-0.15` on headings) so typography renders identically across macOS and headless golden tests.

2. **Light Theme / Everforest Theme Exact Hex Tokens:**
   - All official Antigravity App screenshots on `antigravity.google/docs` (`S01`–`S18`, `C01`) showcase the default **Antigravity Dark** theme (`#070709` / `#111114`). While `v2.32.0` changelog mentions Everforest Light/Dark and Settings > Theme, no official light-mode App screenshots are published on the docs pages.
   - **Guidance:** Ship **Antigravity Dark** as the faithful default theme using pixel-sampled tokens from `design_tokens.json`, without guessing unverified light/Everforest hex values.

3. **Exact Animation Curves & Transition Durations:**
   - Official static screenshots and the 12s fork clip (`C01`) show crisp, near-instant transitions for sidebar collapse, side-panel resize, popover appearance, and tab switching without exaggerated spring bounce.
   - **Guidance:** Use subtle `140–180 ms` `Curves.easeOutCubic` transitions for panel toggles and instant show/hide for autocomplete popovers and selection pills.

4. **Slash-Command Popover Exact Visual Grouping:**
   - `S06` captures the `@` mention popover in exact detail (`Browse`, `Plugins`, `Files`), while `slash-commands` docs describe the `/` menu textually (grouped commands + descriptions) without a dedicated screenshot of the open `/` menu.
   - **Guidance:** Reuse the exact `#131317` bordered popover container, `#252528` active row highlight, muted section headers, and `#2F71E3` fuzzy-match tinting verified in `S06` and `S18`.

5. **Composer Rich-Text Inline Markdown Behavior:**
   - Public docs confirm multiline input (`⇧Enter`), `@` mention chips, `/` command chips, quoted chips, and comment chips, while not specifying whether typing `**bold**` inside the composer converts live or stays Markdown until sent.
   - **Guidance:** Support seamless inline Markdown formatting & fenced code blocks inside the `SuperEditor` composer while keeping `@` mentions and `/` commands as first-class inline chips so both plain-markdown and rich-editor workflows feel effortless.
