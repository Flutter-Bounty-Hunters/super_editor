# Design, Copy & Responsive Patterns for Clone Showcase Webpages

Concrete layout, editorial copy, and mobile-first optimization patterns validated while building the Elephant showcase page (`website/lib/elephant/`). Follow these defaults so every new Super Editor app-clone webpage feels polished on both desktop and phone screens from the first draft.

---

## 1. Brand Identity & Copy Discipline

### Zero Target-App Trademarks
- Never reference the original commercial app's name, vendor, or logo anywhere on the page, favicon, page `<title>`, hero screenshot, sample note copy, alt/semantic labels, or tests.
- Enforce this automatically in `website/test/<brand>_page_test.dart` by iterating over every `Text` and `SelectableText` widget in the tree and asserting the target brand string never appears.

### Truthful Technical Claims
- **Never claim `"100% pure Dart"` or `"100% Dart"`** in badges, highlights, or body copy. Flutter renders through a C++ engine (Skia/Impeller) and platform embedding layers, so `"100% pure Dart"` is factually inaccurate in marketing copy.
- Use accurate, high-signal phrasing instead:
  - `"Built with Flutter"` / `"Custom document layout—no WebViews"`
  - `"100%"` avoided altogether in favor of concrete engineering benefits (e.g., `"Open-Source Super Editor"` / `"Customizable document model"`).
- **Skip repetitive `"powered by ..."` footers** on every feature card—the page hero and `"Under the Hood"` section already establish Super Editor. Repeating `"Powered by ..."` 16 times reads like boilerplate clutter.
- **Skip vanity count callouts** (like `"16 Native-Feel Demos"`) in the hero highlights strip.

### Clean Navigation & Verified Links Only
- **No `"← Super Editor"` chip next to the brand title in the top toolbar.** Keep the desktop header clean: `[Brand Wordmark]` on the left, section jump links + GitHub + single primary CTA (`"Try Super Editor"`) on the right. Provide `"← Back to SuperEditor.dev"` in the mobile drawer (below a subtle divider) and `"Explore SuperEditor.dev"` in the bottom CTA/footer.
- **Audit every footer link** before shipping—omit dead or unwanted links (such as stale GitHub wikis, generic `"File an Issue"` links, or outdated vendor links). Keep footer links tightly focused on real, active destinations (chapter jump links, `SuperEditor.dev`, GitHub repository, pub.dev package, Discord, X/Twitter).

---

## 2. Balanced Line Wrapping (`BalancedHeading`)

Standard Flutter text wrapping greedily fills line 1 and leaves awkward single-word orphans on line 2 (e.g., `"Ready to build your own unforgettable"` / `"editor?"`).

Implement a reusable `<Brand>BalancedHeading` widget (see `ElephantBalancedHeading` in `website/lib/elephant/elephant_feature_section.dart`) for all feature titles, chapter/section headings, and CTA headlines:
1. Measure single-line width using `TextPainter` inside a `LayoutBuilder`.
2. If the heading fits on 1 line (`<= maxWidth`), render it directly.
3. Otherwise, binary-search for the **smallest `targetWidth <= maxWidth`** that preserves the **same line count** as `maxWidth`. This replicates CSS `text-wrap: balance` deterministically in Flutter.
4. **Mobile em-dash / punctuation guard:** If a balanced break on a narrow phone (`390 px`) would push an em-dash (`—`) to the start of line 2 (e.g. `"And so much more"` / `"—built with Flutter."`), insert an explicit mobile-only newline right after the em-dash (`isMobile ? "And so much more—\nbuilt with Flutter." : "And so much more—built with Flutter."`).

---

## 3. Hero Section (Desktop vs. Mobile)

### Editorial Header Rhythm
- Eyebrow pill badge (small brand mark + `"Built with Flutter & Super Editor"`)
- Display headline with accent-colored final phrase
- Concise 2–3 sentence subtitle
- **Generous breathing room above the screenshot (`~36 px` mobile, `~84 px` desktop) with NO redundant buttons crowding the gap between subtitle and screenshot.**

### Full-Window App Screenshot
- Showcase a genuine `2×` Retina screenshot of the real clone app (`1200×760` logical → `2400×1520` px) rather than a mocked-up partial interactive widget.
- **Desktop (`>= 600 px`):** Center the elevated window (`maxWidth: 1020`, `borderRadius: 20`, hairline `cardBorder`, soft ambient `heroWindowShadow`) over subtle pastel/geometric backdrop shapes (`CustomPaint`).
- **Mobile (`< 600 px`) — Left-Bleed Oversized Window:**
  - **Never** shrink a wide desktop window to fit inside `350 px`—the text becomes microscopic and ugly.
  - **Remove the decorative backdrop shape behind the app screenshot completely** on mobile so the window sits directly on the clean canvas.
  - **Enlarge the full app window and shift `~30%` off-screen to the left** so the sidebar/left chrome bleeds off the left edge while the primary editor pane fills nearly the entire phone screen legibly:
    ```dart
    // Inside ElephantHero, omit outer horizontal padding on the showcase row
    // so LayoutBuilder receives the full viewport width.
    const offScreenFraction = 0.30; // adjust slightly (0.25–0.38) if app chrome differs
    const rightMargin = 16.0;

    final viewportWidth = constraints.maxWidth;
    final visibleWidth = (viewportWidth - rightMargin).clamp(240.0, double.infinity);
    final screenshotWidth = visibleWidth / (1.0 - offScreenFraction);
    final screenshotHeight = screenshotWidth / aspectRatio;
    final leftOffset = -screenshotWidth * offScreenFraction;
    ```
  - Render inside `SizedBox(width: viewportWidth, height: screenshotHeight)` → `Stack(clipBehavior: Clip.none)` → `Positioned(left: leftOffset, top: 0, width: screenshotWidth, height: screenshotHeight, ...)`.
  - Why this works cleanly in Flutter: `Stack(clipBehavior: Clip.none)` allows negative `left` offsets with **zero RenderFlex overflow warnings**, keeps top/right/bottom shadows unclipped, and lets the outer vertical `SingleChildScrollView` clip cleanly at `x = 0`.
  - Tune `offScreenFraction` for the specific app's pane split (e.g., for Bear/Elephant's `19% sidebar | 24% note list | 57% editor`, `0.30` hides the dark sidebar, leaves a clean peek of the note list + divider on the left edge, and gives the editor `~80%` of the phone width).

### Hero Highlights Strip
- **Desktop:** Compact centered horizontal row with vertical hairline divider(s).
- **Mobile:** Replace uneven centered wrapping with a unified subtle-surface rounded container (`borderRadius: 18`, `cardBorder`) holding left-aligned highlight rows separated by a horizontal `1 px` divider.

---

## 4. Mobile Optimization Checklist (Every Section)

Avoid shipping a "downscaled desktop layout" on `< 600 px` viewports. Apply these dedicated mobile patterns across the page:

| Section | Desktop (`>= 600 px`) | Mobile (`< 600 px`) |
| --- | --- | --- |
| **Header** | Sticky bar (`horizontalPadding: 28–40`), wordmark + nav links + CTA | Compact bar (`vertical: 10`, smaller wordmark), hamburger icon toggling slide-down menu over a **full-screen tap-to-dismiss dimmed scrim** (`alpha: 0.28`) |
| **Hero App Window** | Centered `maxWidth: 1020` over pastel geometric backdrop | **No decorative backdrop**; full app window enlarged & shifted `~30%` off-screen left (`rightMargin: 16`) |
| **Hero Highlights** | Centered horizontal strip | Unified subtle-surface rounded card with left-aligned rows & hairline divider |
| **Chapter Jump Nav** | Centered `Wrap` of pills | Equal-width **2×2 grid** (`01 Title · N demos ↓`)—prevents awkward 1–1–2 wrapping pyramids |
| **Feature Video Stage** | Alternating 2-column row with asymmetric organic pastel blob backdrop | Stacked column (copy above video) with a **full-width soft pastel rounded container** (`padding: 10`, `borderRadius: 20`) maximizing legible video width |
| **Under the Hood Cards** | 3-column grid of vertical icon-top cards | Compact **horizontal icon-left row cards** (`padding: 18`, `spacing: 14`) so scrolling stays brisk |
| **Why Super Editor / Final CTA** | Go straight into the high-contrast dark callout card (no redundant comparison wall above it) | Same focused dark callout card with balanced heading and **full-width (`double.infinity`) uniformly stacked CTA buttons** |
| **Footer** | 4-column row (`Brand` + 3 link columns) | Brand block above a **balanced 2-column `Row`** (e.g. primary demo links on left; Super Editor + Community stacked on right) with taller vertical tap padding (`>= 10 px` vertical) |

---

## 5. Responsive Breakpoints

Standardize breakpoints in `<brand>_theme.dart`:
- `isMobile(context)`: `width < 600` (phone layouts, left-bleed hero, 2×2 chapter grid, horizontal capability rows, full-width CTAs, 2-column footer)
- `isCompactHeader(context)`: `width < 900` (collapses desktop header links into mobile hamburger drawer)
- `isCompact(context)`: `width < 1040` (stacks alternating 2-column feature rows vertically, scales hero display headline smoothly)
- `horizontalPadding(context)`: `20` (`< 600`), `28` (`< 900`), `40` (`>= 900`)
