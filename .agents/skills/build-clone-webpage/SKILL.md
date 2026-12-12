---
name: build-clone-webpage
description: Design, build, and visually verify a responsive, standalone Flutter Web marketing showcase page inside `website/lib/<brand>/` for a Super Editor app clone (e.g., Bear/Elephant, Google Docs, Obsidian, Quill, Slack, Medium, iOS Messenger). Use when turning a finished app clone and its recorded demo MP4s into a branded showcase route (`/<brand>`) on the Super Editor website, complete with original branding, route-scoped SVG favicon, full-window hero screenshot, looping HTML5 feature demos, mobile-optimized layouts, and automated visual QA.
---

# Build Clone Webpage (Super Editor Showcase Page Builder)

Build a crisp, marketing-grade, fully responsive Flutter Web showcase webpage inside `website/lib/<brand>/` (routed at `/<brand>`) for any completed Super Editor app clone, featuring an original brand identity, a real full-window app screenshot, every recorded feature demo MP4, and mobile-native layouts verified across desktop and phone viewports.

**Core Principles:**
- **Original brand, zero target trademarks:** Never use the target app's trademarked name, logo, or mascot anywhere on the webpage, hero screenshot, favicon, metadata, or tests (e.g., Bear → **Elephant**). Create a cohesive original brand name, vector mark (`CustomPainter` + matching SVG favicon), and editorial palette inspired by—never copied from—the target app.
- **Honest, restrained marketing copy:** Never make inaccurate technical claims (never write `"100% pure Dart"`—Flutter includes native engine/Skia/Impeller layers; write `"Built with Flutter"` / `"Custom document layout—no WebViews"`). Avoid repetitive `"powered by ..."` boilerplate lines on feature cards, vanity demo-count badges in the hero, and dead/unverified external links in the footer.
- **Real app visuals, never faked mockups:** The hero must showcase a genuine high-resolution (`2×`) screenshot of the actual clone app window (with target brand strings replaced by your showcase brand), and feature sections must play the real recorded `.mp4` clips from `app_clones/<clone>/doc/demos/`.
- **Mobile-optimized, never downscaled desktop:** Design dedicated mobile layouts for `< 600 px` viewports—especially the **left-bleed oversized hero screenshot** (no decorative backdrop, enlarged window shifted `~30%` off-screen left so the editor pane fills the phone width), balanced 2×2 chapter grids, full-width video frames, horizontal icon-left capability cards, full-width stacked CTAs, and a 2-column footer.
- **Balanced typography & mandatory visual QA:** Use `TextPainter`-based balanced line wrapping on section/feature/CTA headings, and visually inspect automated desktop (`1440×1080`) and full-page mobile (`390×844`) widget-test snapshots before declaring the page done.

---

## Workflow

### Step 0 — Audit Inputs & Establish the Showcase Brand
1. Inspect the clone's recorded clips under `app_clones/<clone>/doc/demos/` and its design dossier (`app_clones/<clone>/doc/clone_spec/design_tokens.json`, `feature_tiers.md`).
2. Confirm with the user (or follow their prompt) on:
   - **Showcase brand name, route slug, and mascot/icon** (e.g., `Elephant` at `/elephant`).
   - **Color palette & mood** (light editorial canvas, primary accent, soft pastel accents, dark CTA contrast).
   - **Chapter groupings** organizing all recorded MP4 clips into 3–4 logical narrative chapters.
3. Verify no original target-brand text appears in the sample note or UI used for the hero screenshot; update or override initial document content cleanly in the capture harness if needed.

### Step 1 — Sync Demo Videos & Capture the Hero App Screenshot
1. Copy and probe all approved demo MP4s into `website/web/videos/<brand>/` using the helper script:
   ```bash
   python3 .agents/skills/build-clone-webpage/scripts/sync_and_probe_videos.py \
     app_clones/<clone>/doc/demos \
     website/web/videos/<brand>
   ```
   Record the exact `videoWidth` and `videoHeight` printed for every clip so every video card uses its true native aspect ratio with zero letterboxing or layout jump.
2. Capture a crisp `2×` Retina full-window screenshot (`1200×760` logical → `2400×1520` px) of the real clone app via a deterministic Flutter widget test (`debugDisableShadows = false`, real fonts loaded) and save it to `website/assets/images/<brand>_hero_window.png`.
3. Inspect the captured hero PNG with `view_file` to verify crisp typography, realistic rich document content, clean framing, and zero target-brand text.

### Step 2 — Design & Implement the Webpage Architecture
Consult [references/design-and-responsive-patterns.md](references/design-and-responsive-patterns.md) and [references/flutter-web-architecture.md](references/flutter-web-architecture.md) while building modular files under `website/lib/<brand>/`:
1. **`<brand>_theme.dart`** — Colors, shadows, radii, width caps, and responsive breakpoint helpers (`isMobile < 600`, `isCompactHeader < 900`, `isCompact < 1040`, `horizontalPadding`).
2. **`<brand>_logo.dart` + `website/web/<brand>_favicon.svg`** — Crisp vector `CustomPainter` brand mark + wordmark widget, paired with a matching standalone SVG favicon.
3. **`<brand>_favicon.dart` (`_stub.dart` / `_web.dart`) + `website/web/index.html`** — Route-scoped favicon swapper: inline `<script>` in `index.html` for instant direct-load swap on `/<brand>`, plus `initState`/`dispose` Dart helper for SPA navigation (`/<brand>` ↔ `/`).
4. **`feature_video.dart` (`_stub.dart` / `_web.dart`)** — Silent, looping HTML5 `<video>` `HtmlElementView` (`muted`, `playsinline`, `autoplay`, `loop`, `pointerEvents = "none"`, `IntersectionObserver` pause/resume, hover pause/play control) backed by `website/lib/shims/dart_ui.dart`, with a clean VM-test stub.
5. **`<brand>_features_data.dart`** — Typed catalog of chapters and feature entries (`id`, `title`, `description`, `videoPath`, `videoWidth`, `videoHeight`, `highlights`). Keep descriptions crisp and free of `"powered by"` boilerplate.
6. **`<brand>_header.dart`** — Sticky top bar (wordmark, section links, single primary CTA—no redundant `"← Super Editor"` chip next to the title) + mobile slide-down menu over a tap-to-dismiss dimmed scrim (`Colors.black.withValues(alpha: 0.28)`).
7. **`<brand>_hero.dart`** — Eyebrow badge, display headline, concise subtitle, generous breathing room (no clutter of hero buttons above the screenshot), full-window showcase, and truthful highlights strip:
   - **Desktop:** centered window over subtle geometric/pastel backdrop shapes.
   - **Mobile (`< 600 px`):** remove decorative backdrop shapes completely; enlarge the full app window screenshot and shift `~30%` off-screen left (`rightMargin: 16`, `Stack(clipBehavior: Clip.none)`) so the editor pane fills the phone width cleanly; render highlights inside a unified subtle-surface rounded card with a hairline divider.
8. **`<brand>_feature_section.dart`** — Balanced-wrap heading widget (`LayoutBuilder` + `TextPainter` binary search), intro banner + chapter quick-jump nav (desktop wrap pills; mobile equal-width 2×2 grid), chapter headers, and alternating left/right feature rows (desktop organic pastel video frame; mobile full-width rounded pastel frame with `padding: 10`).
9. **`<brand>_ancillary.dart`** — `"Under the Hood"` capability cards (desktop 3-column grid; mobile compact horizontal icon-left row cards), `"Why Super Editor"` dark CTA callout card (no redundant comparison wall above it; balanced heading; full-width stacked CTA buttons on mobile), and a clean footer (desktop 4-column; mobile balanced 2-column with verified links only).
10. **`<brand>_page.dart` + routing integration** — Assemble the page inside `website/lib/main.dart` (`PathUrlStrategy()`, trailing-slash-normalized `/<brand>` route) and add navigation entry points in `website/lib/homepage/header.dart` (both desktop bar and collapsed drawer).

### Step 3 — Write Automated Tests & Run Full Visual QA
Create `website/test/<brand>_page_test.dart` covering:
1. **Desktop verification (`1440×960`):** all feature titles present, hero screenshot present, removed/forbidden chrome absent, and an exhaustive sweep of every `Text` and `SelectableText` widget asserting zero occurrences of the target brand name, `"pure dart"`, `"100%"`, or `"powered by"`.
2. **Mobile verification (`390×844`):** hero uses full-window screenshot enlarged wider than `390 px` with `~30%` pushed off-screen left (`-rect.left / rect.width ≈ 0.30`) and right edge inside viewport; mobile drawer opens/closes cleanly; zero overflow errors.
3. **Routing test:** `/<brand>` renders and navigates back to `/`.
4. **Opt-in visual snapshot audit (`--dart-define=<BRAND>_SNAPSHOT_DIR=...`):** load real system fonts via `FontLoader`, set `debugDisableShadows = false`, and capture:
   - Logo close-up (`01_logo.png`)
   - Desktop (`1440×1080`): hero, alternating features, under-the-hood/CTA, footer (`02`–`05`)
   - Mobile (`390×844`): hero, intro + 2×2 grid, feature card, under-the-hood, CTA banner, footer, open mobile menu (`06`–`12`)

Run analysis and capture snapshots into your scratch directory (never `/tmp/` and never inside the git repo):
```bash
flutter analyze
flutter test --dart-define=<BRAND>_SNAPSHOT_DIR=<scratch_dir>/<brand>_shots
```
**Mandatory Visual QA:** Open **every** captured desktop and mobile PNG with `view_file` and verify:
- [ ] Hero screenshot is crisp, balanced, free of target-brand text, and on mobile bleeds `~30%` off-screen left with zero decorative backdrop behind it?
- [ ] All headings wrap cleanly with no single-word orphans or awkward leading punctuation (e.g., leading `—`)?
- [ ] Mobile chapter nav is a balanced 2×2 grid, videos use full phone width, capability cards are compact icon-left rows, CTA buttons are full-width stacked, and footer is a clean 2-column layout?
- [ ] Mobile drawer has a dimmed scrim and clean touch spacing?
- [ ] Desktop layout has zero regressions?

### Step 4 — Build Web Release & Verify Live Preview
1. Build the release web bundle and immediately revert Flutter's automatic `.gitignore` mutation:
   ```bash
   flutter build web --release --no-wasm-dry-run && git checkout -- .gitignore
   ```
2. If the user wants a live local/remote preview, serve `website/build/web` with the included SPA + HTTP Range preview server:
   ```bash
   python3 .agents/skills/build-clone-webpage/scripts/serve_spa_preview.py \
     website/build/web --host 0.0.0.0 --port 8080
   ```
3. Spot-check with `curl -sI` that `/<brand>`, `/<brand>_favicon.svg`, `/assets/assets/images/<brand>_hero_window.png`, and `/videos/<brand>/01_*.mp4` all return `200 OK` (and `206 Partial Content` on a `Range: bytes=0-1023` request for Safari/iOS video playback).

---

## Reference Example
For a completed gold-standard showcase webpage built with this workflow, inspect:
- `website/lib/elephant/` (all modular components, theme, SVG-matched logo, favicon swapper, HTML5 video player)
- `website/web/elephant_favicon.svg`, `website/web/index.html`, and `website/web/videos/elephant/`
- `website/test/elephant_page_test.dart`
