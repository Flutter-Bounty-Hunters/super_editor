---
name: create-clone-spec
description: Research the latest public UI and UX of a target application's primary document editor (without installing the app) and produce a reusable, visually verified `clone_spec/` dossier inside `app_clones/<clone>/doc/clone_spec/`. Use when creating or refreshing a target specification before implementing or updating a Super Editor app clone (e.g., Bear, Google Docs, Obsidian, Quill, Slack, Medium, iOS Messenger).
---

# Create Clone Spec (`clone_spec/` Dossier Builder)

Build a complete, grounded, reusable reference dossier for any Super Editor app clone under `app_clones/<clone>/doc/clone_spec/` so downstream implementation agents can attempt, verify, and retry cloning the app without redoing research.

**Core Principles:**
- **Primary document screen only — authentic outer shell:** Capture the target app's real chrome, layout, typography, styling, formatting, blocks, tables, embeds, popovers, and editor interactions. Explicitly exclude auth, cloud sync, databases, billing, settings dialogs, CLI/MCP integrations, and export pipelines.
- **Zero local install required (prefer authentic captures over synthetic stand-ins):** Gather ground truth from authentic public visual evidence. When an official public web demo/playground exists (e.g., Quill), capture the **real live demo page itself** for the primary window/shell reference before using any isolated harness for sub-states. When the target app is not locally runnable (native desktop/mobile or auth-gated web apps), use official marketing/App Store screenshots, help docs, release blogs, open theme/CSS tokens, official videos, and vetted forum/community screenshots — direct local app captures are never required, but the outer shell must always come from real target-app evidence, never a synthetic stand-in.
- **Zero invented chrome (STRICT):** NEVER invent host chrome, top header bars, theme/mode switchers, sample document pickers, debug/inspector drawers, or extra toolbar buttons that do not visibly exist in vetted evidence of the target app. Every window region, bar, button, and overlay described in `visual_spec.md` §1–§3 MUST cite a screenshot/media ID where it visibly appears (or explicitly state that the target surface has no outer chrome, e.g., a bare embeddable editor).
- **API-only & headless features stay headless:** When a target editor supports capabilities purely via programmatic APIs, config options, or keyboard/markdown triggers with no visible chrome on the primary screen (e.g., programmatic table APIs, Delta JSON export, or build-time theme configuration), keep those capabilities **In Scope** for engine/keyboard/unit-test verification — NEVER invent toolbar buttons, menus, or drawers on the primary screen to expose them.
- **No ungrounded guessing:** Every hex color must be programmatically pixel-sampled from a vetted screenshot; every UX rule and every UI chrome element must cite an official source or media ID; every unverified micro-detail must be logged in `unknowns.md`.
- **Target-app behavior is the sole source of truth:** Never leave interaction transitions vague or assume `super_editor` defaults match the target app. For every formatting trigger, live preview/markdown rule, or interactive block, observe and specify the full editing lifecycle (*blank-document creation trigger & immediate empty/focused UI state → immediately after trigger while the caret stays on the line/span → when the caret leaves → when the caret re-enters → exit/deletion*), or log any unobserved transition in `unknowns.md`.
- **Binary scope (no artificial feature tiers):** Draw a clean **In Scope** vs. **Out of Scope** boundary in `scope.md`. Every genuine primary-screen document-editor capability of the target app belongs **In Scope**—never split editor features into artificial "Tier 1 / Tier 2 / Tier 3" buckets that give downstream agents an excuse to quietly defer hard `super_editor` challenges. Exclude only non-document product plumbing (auth, sync, DB, billing, settings, AI LLM backends, export pipelines) and separate standalone applications embedded inside the host product.
- **Exhaustive formatting & content coverage:** Because clones exist to prove `super_editor` can render and behave like the target app, never stop at surface chrome—explicitly capture **all** inline styles, block types, lists/todos, tables, link management/previews, image/file embeds, and popovers in `content_and_formatting_matrix.md`.

---

## Workflow

### Step 0 — Identify Target App & Platform
Inspect only the target clone's metadata (do **not** let stale clone code bias the target spec):
1. Read `app_clones/<clone>/pubspec.yaml`, `README.md`, and platform folders (`macos/`, `web/`, `ios/`, `android/`).
2. Establish:
   - **Public app name & vendor** (e.g., `Bear` by Shiny Frog, `Google Docs`, `Obsidian`, `Quill`, `Slack`, `Medium`, `Apple Messages (iOS)`).
   - **Target platform & reference viewport** (e.g., `macos_desktop` at `1280×800`, `web_desktop` at `1440×900`, or `ios_mobile` at `393×852`).
   - **Canonical target surface/URL** (for web demos/playgrounds, lock the exact public demo page being cloned, e.g., `https://quilljs.com/` or `https://quilljs.com/playground/snow`, so the outer shell is unambiguous).

### Step 1 — Lock Current Version & Visual Freshness Cutoff
Before harvesting any screenshot or behavior, determine the latest shipped version so you never clone an outdated redesign:
1. Search official release notes, changelog, blog, or App Store listing (use Apple's iTunes Lookup API `https://itunes.apple.com/lookup?id=<app_id>` for macOS/iOS apps).
2. Identify the most recent major UI refresh date/version and set it as the **visual freshness cutoff** (e.g., Bear v2.6+ Liquid Glass, Google Docs Material 3 refresh, iOS 26 Messages).
3. Treat any screenshot predating the visual freshness cutoff as **structural-only** or discard it unless corroborated by current assets.

### Step 2 — Harvest Docs & Raw Media (Routed by App Type)
Consult [references/acquisition-strategies.md](references/acquisition-strategies.md) to pick the right acquisition path for the app's observability profile:
- **Open web demo / playground** (e.g., Quill) → first capture the **live public demo page itself** (full outer shell, real DOM/computed CSS, exact SVG icon assets, and real default content) via headless browser. Only use a local isolation harness afterward to capture supplementary sub-states (e.g., open pickers, tooltips, edge-case formatting) — never as a substitute for the primary shell capture.
- **Native Apple / desktop / auth-gated web** (e.g., Bear, Obsidian, Google Docs, Slack, Medium, iOS Messenger) → App Store / official marketing screenshots + raw HTML scraping of official docs/FAQs/release blogs + open CSS/design token specs + official GIFs/MP4s + vetted forum/community screenshots when official images omit a sub-state.

**Important:** Web-to-markdown tools strip `<img>` and `<video>` tags. Always inspect raw HTML or official APIs to discover embedded screenshots and demo clips.

### Step 3 — Exhaustive Content & Formatting Audit (Avoid Keyword Tunnel Vision)
List **all** pages/sections in the target app's official help center/editor docs first—do not rely solely on a narrow keyword filter on pass 1. Audit and record every item in these 4 mandatory buckets:
1. **Inline Formatting & Spans:** bold, italic, underline, strikethrough, highlight, inline code, font/color pickers, nested/combined styles, web links (including **link creation/edit popovers** and previews), internal/wiki links, mentions/tags, footnotes, inline math, emoji/slash autocomplete.
2. **Block Types & Structure:** headings (levels, gutter icons, folding), unordered/ordered/task lists (nesting, bullet glyphs, checked styling, indentation/exit rules), blockquotes, callouts/admonitions, code blocks (language, syntax highlighting), dividers, math/diagram blocks.
3. **Tables:** creation triggers, header/row styling, alignment, cell menus (add/delete rows & columns), keyboard navigation, rich cell formatting limits.
4. **Rich Embeds & Attachments:** **image insertion** (toolbar, paste, drag-and-drop), image resizing/alignment/captions, GIFs, link preview cards, file/PDF attachment cards, video/audio embeds if applicable.

### Step 4 — Curate, Composite & Visually Inspect Media
Save all vetted assets inside `app_clones/<clone>/doc/clone_spec/media/`:
- `media/screenshots/` — Numbered, descriptive stills (`01_main_window_light.png`, …, `16_link_edit_popover.jpg`). Keep crisp PNGs for primary screenshots used for pixel sampling; use compressed JPEGs/WebPs (`max-width: 1000–1400 px`) for secondary shots and multi-image composites.
- `media/clips/` — Very short, muted MP4 clips (`3–20 s`, `≤ 1 MB` each) for dynamic micro-UX (e.g., live Markdown hiding/revealing, floating toolbar reveal), **paired with a vision-friendly filmstrip PNG** (`<clip>.strip.png`, 4–8 frames tiled) so any image-only vision agent can inspect motion step-by-step.
- **Alpha-safety rule:** Whenever converting PNGs with transparency to JPEG or compositing them with `ffmpeg`, explicitly flatten onto a white background (`overlay` onto `color=white`) so transparent regions never render black.
- **Mandatory Visual QA:** Open and inspect every curated screenshot, composite, and filmstrip with `view_file` to verify legibility, freshness, and clean framing.
- **Size budget:** Keep total `media/` footprint compact and git-friendly (target `≤ 3 MB`).

### Step 5 — Programmatic Pixel Sampling & Dossier Synthesis
1. Run `scripts/sample_colors.py` on your primary light/dark and component screenshots to extract exact RGB hex values (canvas, sidebars, selected cards, accent colors, text hierarchy, highlights, callouts, borders, code/table backgrounds). Never guess hex codes by eye.
2. Write all **8 required dossier files** following the exact schemas in [references/artifact-schemas.md](references/artifact-schemas.md):
   - `manifest.json`
   - `design_tokens.json`
   - `visual_spec.md`
   - `ux_behaviors.md`
   - `content_and_formatting_matrix.md`
   - `scope.md`
   - `unknowns.md`
   - `sources.md`
3. Clean up any temporary staging files outside `clone_spec/`.

### Step 6 — Validate Completeness & Loop on Gaps
Run the validator script:
```bash
python3 .agents/skills/create-clone-spec/scripts/validate_clone_spec.py app_clones/<clone>/doc/clone_spec
```
Then run a **Completeness Rubric Check** before declaring the dossier `status: "ready"`:
- [ ] Primary window states covered from authentic target-app evidence (real live demo/playground capture for open web apps, or official marketing/App Store/docs/vetted community screenshots for non-local apps — idle document, active editing/caret, formatting toolbar/controls, key panels/popovers, dark mode if supported)?
- [ ] Zero invented chrome: every window region, bar, switcher, button, and overlay in `visual_spec.md` §1–§3 visibly exists in a cited screenshot of the real target app (no invented host header bars, preset pickers, or debug drawers; API-only features are kept headless/test-verified)?
- [ ] Every applicable bucket in `content_and_formatting_matrix.md` has verified visual + behavioral coverage (inline styles, links + edit popover, images/embeds, tables, lists/todos, headings, quotes/callouts, code)?
- [ ] All colors in `design_tokens.json` are programmatically pixel-sampled and cite a screenshot ID, and exact icon sources/SVG references (where publicly available) are documented in `visual_spec.md` / `sources.md`?
- [ ] `scope.md` draws a clean binary **In Scope** vs. **Out of Scope** boundary (all genuine document-editor features included without artificial tier deferral; API-only/headless capabilities clearly noted as non-chrome; non-document product plumbing and separate embedded apps explicitly excluded)?
- [ ] Any remaining uncaptured visual/behavioral edge cases are honestly logged in `unknowns.md`?

If any rubric item fails, perform a targeted second harvest pass (max 2 retries) and re-run validation.

---

## Reference Example
For a completed gold-standard output produced by this workflow, inspect `app_clones/bear/doc/clone_spec/`.
