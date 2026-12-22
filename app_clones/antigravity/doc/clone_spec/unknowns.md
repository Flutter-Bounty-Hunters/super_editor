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

4. **Slash-Command Popover Exact Visual Grouping *(Resolved 2026-12-18 via `S19`–`S21`)*:**
   - Verified directly from Google Antigravity's official `/btw` video (`S19`, `S20`, `S21`) and confirmed against the official Google Codelab light-mode screenshot: the `/` menu is a **flat, ungrouped single list** (no section headers) with monochrome icon + command name **without a leading `/`** + muted inline description on one line, `#252528` active row highlight, and `#2F71E3` fuzzy-match tinting. Accepting a command inserts a **borderless, transparent inline token** inside the composer text flow (`S21`).

5. **Composer `@`-Mention Token Hover/Selection Micro-State:**
   - `S21` pixel-verifies that accepted `/` slash commands inside the composer are completely borderless and transparent (`rgb(22, 21, 26)` matching the composer surface, no pill fill/border/`×`), matching `S03` (sent `plan` bubble) and `S07` (sent `JS bookmarks.js` bubble). No public dark-mode screenshot shows an `@`-mention token *mid-edit* inside the composer while hovered or selected.
   - **Guidance:** Render `@`-mention tokens in the composer with the exact same borderless inline anatomy as `S07` and `S21` (colored file/category icon + `#FFFFFF` w500 label + trailing space, no `@`, no pill box, no `×`), and apply a subtle `#252528` highlight only when explicitly selected/focused or hovered.
