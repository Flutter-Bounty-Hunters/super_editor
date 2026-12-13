# Design, Copy & Responsive Patterns for Clone Showcase Webpages

Concrete target-mirroring rules, editorial copy standards, and mobile-first responsive patterns validated across contrasting Super Editor clone webpages (`website/lib/elephant/` for Bear's light editorial look and `website/lib/amber/` for Obsidian's dark architectural look).

---

## 0. Mirror the Cloned App's Real Marketing Website

**Never reuse one clone's visual style as a cookie-cutter template for another clone.** Every showcase page must closely imitate the real public marketing website of the app you cloned, changing only the brand identity, copy, and (optionally) accent hue.

Before creating `<brand>_theme.dart` or any layout widget, extract a **Target Website Visual Brief** from the target app's real homepage HTML/CSS:
1. **Theme polarity & surface ladder:** Match the target site's dark vs. light polarity verbatim (e.g., `obsidian.md` uses `#0F0F0F` canvas + `#1F1F1F` cards + `#262626` hairlines + `rgba(255,255,255,0.06)` inset card rings; `bear.app` uses a warm white editorial canvas + soft tinted surfaces).
2. **Accent color ratio & hue remapping:** Match *how* the target site deploys accent color (e.g., Obsidian uses accent on ~2% of pixels—primary CTA fill, accent links/icons, and a very faint ambient radial glow—never pastel blobs!), then hue-shift that accent ramp to your showcase brand (e.g., Obsidian violet → Amber warm amber) while verifying WCAG AA contrast on every button and link.
3. **Hero & section alignment:** Match whether the target site left-aligns or centers its display headline, whether its primary CTA sits in the hero or only in the header/closing banner, and whether it opens with a signature section (e.g., Obsidian's 2-column divided pillar list + glossy squircle logo card).
4. **Card geometry & decorative framing:** Match the target site's corner radii (`8–12 px` hairline-ringed architectural cards vs. softer `20–28 px` pastel shapes), feature layout (2-column bento cards vs. alternating split rows), and closing CTA cadence (e.g., Obsidian's centered display headline + solid CTA + 3 shimmer community cards vs. Bear's contrasting dark CTA banner).

Everything below in Sections 1–5 are **universal engineering, copy, and responsive guardrails** that apply regardless of whether the target website is dark or light.

---

## 1. Brand Identity, Product-First Positioning & Logo Craft

### Promote `<Brand>` First — Do Not Upsell Super Editor Everywhere
The showcase page should read like `<Brand>`'s own flagship product website, not a developer SDK pitch wrapped in a fake app skin:
- **Top navigation bar:** 100% `<Brand>`-focused (`Features`, `Why <Brand>`, `Community`, primary CTA `Explore <Brand>`). **Never** put `"Super Editor"` chips, badges, `"← Super Editor"`, or `"Explore Super Editor"` buttons in the desktop header. Enforce this in `<brand>_page_test.dart` (`find.descendant(of: find.byType(<Brand>Header), matching: find.textContaining("Super Editor")) == findsNothing`).
- **Hero & Pillars:** Lead with `<Brand>`'s headline, subtitle, and a `<Brand>`-focused primary CTA (`Explore features` scrolling to demos). At most include one understated secondary text link (`Built with Super Editor`) that scrolls down to the bottom Super Editor spotlight. Write pillars purely about `<Brand>`'s user benefits.
- **Highlights Grid (`Why <Brand>`):** Replace developer-centric `"Under the Hood"` Flutter/widget-architecture cards with 6 user-facing `<Brand>` highlights (plain-text files, keyboard flow, tabs, speed, etc.), keeping Super Editor to at most one light mention in a single performance/editing card.
- **Dedicated Bottom Super Editor Spotlight:** Give Super Editor **one** intentional, high-impact section near the bottom (`BUILT WITH SUPER EDITOR` / `"Build an editor like <Brand>."` + `Explore Super Editor` / `Visit SuperEditor.dev` + GitHub / pub.dev / Discord cards), plus a subtle footer credit and `"← Back to SuperEditor.dev"` inside the mobile drawer.

### Brand Metaphor & Zero Target-App Trademarks
- Anchor the copy in an original concept tied to the new brand name (e.g., **Amber** preserving fleeting thoughts like prehistoric amber preserves specimens → `"Store your brain."` / `"Capture fleeting thoughts and connected ideas in Amber."`) rather than generic note-app copy or lightly paraphrased target marketing copy.
- Never reference the original commercial app's name, vendor, logo, or copied marketing sample notes anywhere on the page, favicon, page `<title>`, hero screenshot, sample note copy, alt/semantic labels, or tests.
- Enforce zero target-brand text automatically in `website/test/<brand>_page_test.dart` by iterating over every `Text` and `SelectableText` widget in the tree.

### Traditional Logo Design Guidance (Never "Mobile-Game Icon" Clutter)
When authoring `<brand>_logo.dart` (`CustomPainter`) and `website/web/<brand>_favicon.svg`, follow classic vector identity design principles:
1. **Silhouette first:** The outer contour must be instantly recognizable as a flat 1-color silhouette and stay crisp at **`16×16` favicon size** as well as `64×64` hero display size.
2. **Restraint (2–4 tonal planes max):** Build form with 2–4 deliberate, harmonious tonal planes and a clean directional light source—not a busy mosaic of 8+ bright facets, star sparkles, cartoon bevels, or heavy neon glow that looks like a generic mobile-game gem asset.
3. **Deliberate geometry / organic poise:** Prefer subtle, balanced asymmetry or crisp architectural geometry over clip-art symmetry.
4. **Exact SVG parity:** Keep the vector paths in `website/web/<brand>_favicon.svg` and `<brand>_logo.dart` synchronized so the browser tab favicon and on-page mark are unmistakably the same emblem.

### Truthful Technical Claims & Verified Links Only
- **Never claim `"100% pure Dart"` or `"100% Dart"`** in badges, highlights, or body copy. Flutter renders through a C++ engine (Skia/Impeller) and platform embedding layers, so `"100% pure Dart"` is factually inaccurate in marketing copy.
- Use accurate, high-signal phrasing instead: `"Built with Flutter"` / `"Custom document layout—no WebViews"`.
- **Skip repetitive `"powered by ..."` footers** on every feature card and vanity demo-count badges in the hero.
- **Audit every footer link** before shipping—omit dead or unwanted links (such as stale GitHub wikis or generic `"File an Issue"` links). Keep footer links tightly focused on real, active destinations (section jump links, `SuperEditor.dev`, GitHub repository, pub.dev package, Discord, X/Twitter).

---

## 2. Balanced Line Wrapping (`BalancedHeading`)

Standard Flutter text wrapping greedily fills line 1 and leaves awkward single-word orphans on line 2 (e.g., `"Ready to build your own unforgettable"` / `"editor?"`).

Implement a reusable `<Brand>BalancedHeading` widget for all feature titles, chapter/section headings, and CTA headlines:
1. Measure single-line width using `TextPainter` inside a `LayoutBuilder`.
2. If the heading fits on 1 line (`<= maxWidth`), render it directly.
3. Otherwise, binary-search for the **smallest `targetWidth <= maxWidth`** that preserves the **same line count** as `maxWidth`. This replicates CSS `text-wrap: balance` deterministically in Flutter.
4. **Mobile em-dash / punctuation guard:** If a balanced break on a narrow phone (`390 px`) would push an em-dash (`—`) to the start of line 2 (e.g. `"And so much more"` / `"—built with Flutter."`), insert an explicit mobile-only newline right after the em-dash (`isMobile ? "And so much more—\nbuilt with Flutter." : "And so much more—built with Flutter."`).

---

## 3. Hero Section (Desktop vs. Mobile)

### Target-Faithful Header Rhythm
- Mirror the target website's hero typography scale, alignment (`TextAlign.start` on desktop for `obsidian.md`-style sites; `TextAlign.center` for `bear.app`-style sites), and CTA rhythm.
- Leave clean breathing room between the hero header block and the full-window app screenshot.

### Full-Window App Screenshot (With Original Showcase Content)
- Showcase a genuine `2×` Retina screenshot of the real clone app (`1200×760` logical → `2400×1520` px) rather than a mocked-up partial interactive widget.
- **Never reuse copied target-site sample notes:** A clone's default seed vault often mirrors the target app's marketing screenshot (e.g., Obsidian's `"Writing is telepathy"` / Stephen King quote) for clone visual-QA parity. When capturing `<brand>_hero_window.png`, inject a **dedicated original showcase vault/document** (`initialNotes: _create<Brand>ShowcaseVault()`, `vaultName: "<Brand> Vault"`) with fresh note title, properties, body copy, quote, and sidebar file names (e.g., Amber's `"Time-capsule notes"`).
- **Check tab-bar fit & bottom framing:** Choose a concise active note title (`<= ~18–20 chars`) so it never truncates with `...` in the tab bar, keep tag pills cleanly spaced, and verify the bottom window edge doesn't awkwardly slice a line of body text in half.
- **Desktop (`>= 600 px`):** Frame the elevated full window (`maxWidth: 1020–1120`) in the target site's visual language (e.g., `borderRadius: 12`, `ring-1 ring-white/15`, deep elevation, and subtle ambient radial glow for dark sites like Obsidian; `borderRadius: 20` over pastel geometric shapes for light sites like Bear).
- **Mobile (`< 600 px`) — Left-Bleed Oversized Window:**
  - **Never** shrink a wide desktop window to fit inside `350 px`—the text becomes microscopic and ugly.
  - **Remove decorative backdrop shapes behind the app screenshot completely** on mobile so the window sits directly on the clean page canvas.
  - **Enlarge the full app window and shift `~25–35%` off-screen to the left** so the sidebar/left chrome bleeds off the left edge while the primary editor pane fills nearly the entire phone screen legibly:
    ```dart
    // Inside <Brand>Hero, omit outer horizontal padding on the showcase row
    // so LayoutBuilder receives the full viewport width.
    const offScreenFraction = 0.28; // tune (0.24–0.38) to match the app's sidebar width
    const rightMargin = 16.0;

    final viewportWidth = constraints.maxWidth;
    final visibleWidth = (viewportWidth - rightMargin).clamp(240.0, double.infinity);
    final screenshotWidth = visibleWidth / (1.0 - offScreenFraction);
    final screenshotHeight = screenshotWidth / aspectRatio;
    final leftOffset = -screenshotWidth * offScreenFraction;
    ```
  - Render inside `SizedBox(width: viewportWidth, height: screenshotHeight)` → `Stack(clipBehavior: Clip.none)` → `Positioned(left: leftOffset, top: 0, width: screenshotWidth, height: screenshotHeight, ...)`.
  - Why this works cleanly in Flutter: `Stack(clipBehavior: Clip.none)` allows negative `left` offsets with **zero RenderFlex overflow warnings**, keeps top/right/bottom shadows unclipped, and lets the outer vertical `SingleChildScrollView` clip cleanly at `x = 0`.
  - Tune `offScreenFraction` for the specific app's pane split (e.g., `0.30` for Bear's 3-pane layout; `0.25–0.28` for Obsidian's 2-pane sidebar + editor layout).

---

## 4. Mobile Optimization Checklist (Every Section)

Avoid shipping a "downscaled desktop layout" on `< 600 px` viewports. Apply these dedicated mobile patterns across the page while keeping the target site's theme polarity and card styling:

| Section | Desktop (`>= 600 px`) | Mobile (`< 600 px`) |
| --- | --- | --- |
| **Header** | Sticky bar (`horizontalPadding: 28–40`), 100% `<Brand>`-focused nav (zero Super Editor upsell) | Compact bar (`vertical: 10`, smaller wordmark), hamburger icon toggling slide-down menu over a **full-screen tap-to-dismiss dimmed scrim** |
| **Hero App Window** | Centered `maxWidth: 1020–1120` framed in target site's style with original `<Brand>` note content | **No decorative backdrop**; full app window enlarged & shifted `~25–35%` off-screen left (`rightMargin: 16`) |
| **Chapter Jump Nav** | Target-styled pill strip / horizontal bar | Equal-width **2×2 grid** (`01 Title · N demos ↓`)—prevents awkward 1–1–2 wrapping pyramids |
| **Feature Video Stage** | Target-faithful presentation (e.g., 2-column dark bento cards for Obsidian, alternating split rows for Bear) | Stacked single-column cards with a **full-width framed video container** maximizing legible video width |
| **Why `<Brand>` Highlights** | 3-column grid of vertical icon-top product highlights | Compact **horizontal icon-left row items/cards** (`spacing: 14`) so scrolling stays brisk |
| **Bottom Super Editor Spotlight** | Dedicated closing section (`BUILT WITH SUPER EDITOR` + solid CTA + community cards) | Balanced heading, **full-width (`double.infinity`) stacked CTA buttons**, and full-width stacked resource cards |
| **Footer** | Target-faithful multi-column row matching page polarity | Brand block + **balanced 2-column `Row`** of verified links with taller vertical tap padding (`>= 10 px` vertical) |

---

## 5. Responsive Breakpoints

Standardize breakpoints in `<brand>_theme.dart`:
- `isMobile(context)`: `width < 600` (phone layouts, left-bleed hero, 2×2 chapter grid, horizontal highlight rows, full-width CTAs, 2-column footer)
- `isCompactHeader(context)`: `width < 900` (collapses desktop header links into mobile hamburger drawer)
- `isCompact(context)`: `width < 1040` (stacks multi-column desktop sections smoothly, scales hero display headline)
- `horizontalPadding(context)`: `20` (`< 600`), `28` (`< 900`), `40` (`>= 900`)
