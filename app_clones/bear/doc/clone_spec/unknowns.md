# Bear 3.0.7 — Known Unknowns & Low-Confidence Details

Public screenshots, FAQ articles, and official animations cover ~90% of Bear's visual and behavioral surface. The items below could **not** be confirmed with pixel-exact or frame-exact certainty without running the live Bear 3.0.7 macOS binary. Downstream Job 2 agents should treat these as **reasonable-inference zones** rather than claiming exact parity:

1. **Formatting Bar Under macOS 26 Liquid Glass (`S05` vs `S01`):**
   - `S05` (`faq_formatting_bar_mac.png`) confirms the exact 10 icons and 3-group structure, with `#EDEAEA` background. Bear 2.6+ / 3.0.3 refreshed panel designs with Liquid Glass translucency (`S01`, `S14`), so the live v3.0.7 bottom Formatting Bar likely uses a slightly more rounded/frosted capsule surface than `S05`.
   - *Guidance:* Keep the exact 10 icons & grouping from `S05`, styled with subtle frosted Liquid Glass consistency matching the top-right `BIU` pill in `S01`.

2. **Proprietary Font (`BearSansUI` & `BearSansUIHeadline`):**
   - Bear ships a bespoke licensed typeface (`BearSansUI`, derived from Avenir/humanist geometric sans) that cannot be redistributed in an open-source repo.
   - *Guidance:* Use `Avenir Next` on macOS (or open-source `Inter` / `Nunito Sans`) for prose/headings, and exact `Roboto Mono` for code (`S15`).

3. **Exact Animation Curves & Durations:**
   - Exact millisecond durations and spring curves for top-bar hover fade, Formatting Bar slide-in, Info Panel popover appearance, and section folding collapse were not captured at 60 fps.
   - *Guidance:* Use crisp native macOS timing (`180–250 ms`, `Curves.easeOutCubic` / `Curves.easeInOut`).

4. **Hide-Markdown Caret Edge Cases:**
   - `S01` and `C01` clearly show delimiter reveal when the caret is inside or immediately trailing `**bold**` or `~underline~`, and hiding when the caret leaves.
   - Unverified edge cases: exact behavior when selecting *across* two nested spans, pressing Backspace immediately after a revealed closing `**`, or pasting raw Markdown into an existing formatted span.

5. **Nested Bullet Cycle Beyond Level 4:**
   - `S10` confirms Levels 0–3 (`●`, `○`, `◆`, `◇`). Whether Level 4 wraps back to `●` or stays `◇` is not explicitly documented.
   - *Guidance:* Cycle modulo 4 (`indent % 4`).

6. **Exact Top-Bar Scroll Divider Trigger:**
   - The existing clone's `_testDocumentContent` notes a subtle rule where scrolling fades in a hairline divider beneath the top bar when visible. Public v3.0.7 screenshots (`S01`, `S14`) show a completely clean floating capsule without a full-width top bar border—indicating v2.6+ Liquid Glass likely eliminated the full-width top bar border in favor of the floating pill.

7. **Exact Visual Layout of Open Submenus (Table `⋮`, Style Bar `⋮`, and Plain Blockquote Crop):**
   - We verified the exact *actions* inside the table cell `⋮` menu (`Add Row`, `Add Column`, `Delete Row`, `Delete Column`, `Align Column → Left/Center/Right`, `Copy Table As → Markdown/HTML/CSV`) and the Style Bar `⋮` overflow (`Underline`, `Strikethrough`, `Inline Code`, `Code Block`, `Line Separator`, `Footnote`), plus plain blockquote styling (left theme-colored accent bar, regular text). However, no high-res macOS screenshot of those open popup menus or an isolated plain blockquote was available on Bear's official docs/blog.
   - *Guidance:* Render open menus using Bear's verified native macOS popover menu styling (`S11` heading menu) with right-aligned shortcut hints, and render plain blockquotes with a `3 px` Bear Red (`#DA5052`) left vertical bar and `12 px` left text inset.
