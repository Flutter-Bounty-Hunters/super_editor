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
- **Blueprint-first visual verification (wireframe → layout wireframe → painted spec):** Prose descriptions and hex palettes alone miss subtle shell nesting, header heights, button placements, and visual density. Before declaring a spec ready for cloning, ground every primary screen visually by building (1) a tight blue-on-white element wireframe overlaid directly on the real screenshot (using outlined rectangles for text labels—never rendered text glyphs), (2) a generalized layout wireframe (explicit icon touch boundaries, uniform available-space label containers, and single document container boundaries), and (3) paired **Pure Painted** and **Painted + Blueprint Overlay** specs verified against the real screenshot.
- **Platform layout literacy & true-scale discipline:** Incorporate native platform conventions (e.g., standard macOS desktop windows where a rounded content surface floats over a continuous window backdrop with one unified header bar rather than mismatched split-pane headers), verify every single button position/label one-by-one against the screenshot, and lock font/icon proportions at 1:1 reference scale so the clone never drifts oversized.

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
- `media/blueprints/` — Generated in Step 6: verified wireframes, screenshot overlays, generalized layout wireframes, and paired painted specs (`<screen>_painted.png` and `<screen>_painted_with_blueprint.png`).
- **Alpha-safety rule:** Whenever converting PNGs with transparency to JPEG or compositing them with `ffmpeg`, explicitly flatten onto a white background (`overlay` onto `color=white`) so transparent regions never render black.
- **Mandatory Visual QA:** Open and inspect every curated screenshot, composite, filmstrip, blueprint overlay, and painted spec with `view_file` to verify legibility, freshness, alignment, and clean framing.
- **Size budget:** Keep total `media/` footprint compact and git-friendly (target `≤ 4 MB` including blueprints).

### Step 5 — Programmatic Pixel Sampling
Run `scripts/sample_colors.py` on your primary light/dark and component screenshots to extract exact RGB hex values (window backdrop, rounded content surfaces, sidebars, selected cards, accent colors, text hierarchy, highlights, callouts, borders, code/table backgrounds). Never guess hex codes by eye.

### Step 6 — Visual Blueprint & Painted Spec Pipeline (3-Stage Fidelity Verification)
Before writing final prose specs or cloning UI code, execute the 3-stage visual grounding pipeline detailed in [references/blueprint-pipeline.md](references/blueprint-pipeline.md) for every primary window screenshot (`S01`, plus distinct major shell states):

1. **Stage 6.1 — Tight Element-Boundary Wireframe + Screenshot Overlay:**
   - Draw a crisp **blue-lines-on-white** wireframe at exact 1:1 reference pixel dimensions placing tight bounding boxes around every visible region, container, chrome bar, icon, button, badge, and text label/line.
   - **Never render text glyphs in the wireframe** — always use outlined rectangles for text labels/lines so font metrics cannot obscure alignment.
   - Overlay the wireframe directly on top of the authentic reference screenshot (`media/blueprints/<screen>_wireframe_overlay.png`) and inspect it with `view_file`.
   - Audit shell nesting against native platform conventions (e.g., macOS rounded-content-well windows with a single shared header bar vs. separate split panes) and verify **every icon button's exact position and label** against the screenshot. Iterate until tight bounds lock cleanly onto the screenshot.
2. **Stage 6.2 — Generalized Layout Wireframe & Cross-Screen Blueprint Policy:**
   - Convert the tight element wireframe into an **actual buildable layout wireframe** (`media/blueprints/<screen>_layout_wireframe.png`):
     - Add explicit **interactive touch / hit boundaries** around all icon buttons and small controls.
     - Normalize text-label boxes from tight glyph widths to **uniform available layout space** (e.g., all sidebar items share identical full-row width/height; trailing timestamps/badges share an aligned slot sized for 3+ character labels like `"14m"`).
     - Wrap entire rich document surfaces (e.g., a complete chat message, artifact document, or editor body) in a **single document container boundary** rather than independent per-line rectangles.
   - When blueprinting multiple screenshots, consolidate recurring shell geometry, header heights, radii, and button slots into one **unified cross-screen blueprint policy**.
3. **Stage 6.3 — Dual Painted Specs (Pure + Blueprint Overlay):**
   - Paint and theme the verified generalized layout wireframe using the pixel-sampled tokens (`design_tokens.json`) and realistic representative content at 1:1 reference resolution to produce **both**:
     - `media/blueprints/<screen>_painted.png` — **Pure Painted Spec** (clean visual target, no blueprint lines).
     - `media/blueprints/<screen>_painted_with_blueprint.png` — **Painted + Blueprint Overlay** (structural construction reference with the generalized layout wireframe on top).
   - Inspect `<screen>_painted.png` side-by-side with the real screenshot (`view_file`) to verify **scale, visual density, font sizing, and icon proportions** (catch oversized-looking UI immediately), and run `scripts/compare_visuals.py` to log baseline MAE / within-tolerance % and inspect any high-error grid regions:
     ```bash
     python3 .agents/skills/create-clone-spec/scripts/compare_visuals.py \
       app_clones/<clone>/doc/clone_spec/media/blueprints/01_<name>_painted.png \
       app_clones/<clone>/doc/clone_spec/media/screenshots/01_<name>.png \
       --grid 4x3
     ```

### Step 7 — Synthesize Dossier Files & Downstream Clone QA Contract
1. Write all **8 required dossier files** following the exact schemas in [references/artifact-schemas.md](references/artifact-schemas.md), grounding `visual_spec.md` §1–§2 in the verified cross-screen blueprint policy and registering `media/blueprints/` artifacts in `manifest.json`:
   - `manifest.json`
   - `design_tokens.json`
   - `visual_spec.md`
   - `ux_behaviors.md`
   - `content_and_formatting_matrix.md`
   - `scope.md`
   - `unknowns.md`
   - `sources.md`
2. **Downstream Cloning Workflow (when implementing the Flutter clone from this spec):**
   - Take the **Pure Painted Spec** (`<screen>_painted.png`) as the visual target and the **Painted + Blueprint Overlay** (`<screen>_painted_with_blueprint.png`) as the structural/layout reference.
   - **Routinely render and compare** the live interactive Flutter clone at exact 1:1 reference viewport dimensions against both the Pure Painted Spec and the real reference screenshot (visually via `view_file` and quantitatively via `scripts/compare_visuals.py`) at each major implementation milestone—not just at the end.
   - Verify secondary states and narrow/fallback-font edge cases (`flutter test`) to catch clipped labels and `RenderFlex` overflows before finishing.
3. Clean up any temporary staging files outside `clone_spec/`.

### Step 8 — Validate Completeness & Loop on Gaps
Run the validator script:
```bash
python3 .agents/skills/create-clone-spec/scripts/validate_clone_spec.py app_clones/<clone>/doc/clone_spec
```
Then run a **Completeness Rubric Check** before declaring the dossier `status: "ready"`:
- [ ] Primary window states covered from authentic target-app evidence (real live demo/playground capture for open web apps, or official marketing/App Store/docs/vetted community screenshots for non-local apps — idle document, active editing/caret, formatting toolbar/controls, key panels/popovers, dark mode if supported)?
- [ ] Blueprint pipeline completed for primary screen(s): tight rect-only wireframe overlaid on the real screenshot, generalized layout wireframe (hit targets, normalized available-space label slots, unified document containers), and paired **Pure Painted** + **Painted + Blueprint Overlay** PNGs verified visually and via `scripts/compare_visuals.py`?
- [ ] Zero invented chrome & verified control placement: every window region, bar height, switcher, icon button, and label in `visual_spec.md` §1–§3 matches a cited screenshot and blueprint overlay (native platform conventions respected; no invented host bars or mislabeled buttons; API-only features kept headless/test-verified)?
- [ ] Every applicable bucket in `content_and_formatting_matrix.md` has verified visual + behavioral coverage (inline styles, links + edit popover, images/embeds, tables, lists/todos, headings, quotes/callouts, code)?
- [ ] All colors in `design_tokens.json` are programmatically pixel-sampled and cite a screenshot ID, and exact icon sources/SVG references (where publicly available) are documented in `visual_spec.md` / `sources.md`?
- [ ] `scope.md` draws a clean binary **In Scope** vs. **Out of Scope** boundary (all genuine document-editor features included without artificial tier deferral; API-only/headless capabilities clearly noted as non-chrome; non-document product plumbing and separate embedded apps explicitly excluded)?
- [ ] Any remaining uncaptured visual/behavioral edge cases are honestly logged in `unknowns.md`?

If any rubric item fails, perform a targeted second harvest/blueprint pass (max 2 retries) and re-run validation.

---

## Reference Examples
- For a completed dossier with verified `media/blueprints/` artifacts (wireframe overlay, generalized layout wireframe, pure painted spec, and painted + blueprint overlay), inspect `app_clones/antigravity/doc/clone_spec/`.
- For an additional completed dossier structure, inspect `app_clones/bear/doc/clone_spec/`.
- For the full blueprint-to-painted-spec-to-clone workflow guide, read [references/blueprint-pipeline.md](references/blueprint-pipeline.md).
