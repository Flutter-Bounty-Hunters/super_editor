# Flutter Web Architecture & Gotchas (`super_editor/website/`)

Technical architecture, repo conventions, and hard-won gotchas specific to building clone showcase pages inside `/Volumes/Dock-Drive/Projects/super_editor/website`.

---

## 1. Repo Conventions & Strict Lints

Inspect `website/analysis_options.yaml` before coding. Key rules enforced by `flutter analyze`:
- **Material import:** Import `package:material_ui/material_ui.dart` (the repo's workspace package), not `package:flutter/material.dart`.
- **Double quotes everywhere:** `prefer_double_quotes` (`"..."` instead of `'...'`).
- **Package imports:** `always_use_package_imports` (`import "package:website/<brand>/..."`, never relative `import "..."`).
- **Member ordering:** `sort_statics_and_constructors_first` (static constants/fields before constructors before instance fields/methods).
- **Const & type hygiene:** `prefer_const_declarations`, `omit_obvious_property_types` (`static const _rightMargin = 16.0;`, not `static const double _rightMargin = 16.0;`), `eol_at_end_of_file`.

---

## 2. Routing & Website Integration

### Clean Path URLs (`website/lib/main.dart`)
- `main()` calls `setUrlStrategy(PathUrlStrategy())` (from `package:flutter_web_plugins/flutter_web_plugins.dart`) so showcase routes live at clean URLs like `/elephant` instead of `/#/elephant`.
- Normalize trailing slashes in `_buildRoute`:
  ```dart
  final normalizedPath = (settings.name ?? "/").replaceAll(RegExp(r"/+$"), "");
  if (normalizedPath == ElephantPage.routeName) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => const ElephantPage(),
    );
  }
  ```
- Register the route in both `onGenerateInitialRoutes` and `onGenerateRoute` so direct deep-links (`https://supereditor.dev/<brand>`) and client-side `Navigator.pushNamed` both work cleanly.

### Homepage Header Entry Point (`website/lib/homepage/header.dart`)
- Add a `_RouteLink` for the new showcase page in **both** the desktop `_buildNavBar` and the collapsed mobile `DrawerLayout` so visitors can reach `/<brand>` from the root homepage on any device.

---

## 3. Silent Looping HTML5 `<video>` Player (Web + VM Test Stub)

Do **not** bundle showcase MP4s in `pubspec.yaml` Flutter assets—copy them to `website/web/videos/<brand>/` and serve them statically via native HTML5 `<video>` platform views:

1. **Conditional export (`feature_video.dart`):**
   ```dart
   export "feature_video_stub.dart" if (dart.library.js_interop) "feature_video_web.dart";
   ```
2. **Platform view registry shim:**
   - Import `package:website/shims/dart_ui.dart as ui;` (which conditionally exports `dart:ui_web` on `dart.library.js_interop`) and call `ui.platformViewRegistry.registerViewFactory(viewType, ...)`.
3. **Browser autoplay & scroll-safety attributes (`feature_video_web.dart`):**
   - Set **both** DOM properties and HTML attributes so Chrome, Safari, and Mobile Safari allow silent inline autoplay:
     ```dart
     _videoElement = (web.document.createElement("video") as web.HTMLVideoElement)
       ..src = widget.videoUrl
       ..autoplay = true
       ..loop = true
       ..muted = true
       ..playsInline = true
       ..controls = false
       ..preload = "auto"
       ..setAttribute("muted", "")
       ..setAttribute("playsinline", "")
       ..setAttribute("autoplay", "")
       ..setAttribute("loop", "");
     ```
   - Set `_videoElement.style.pointerEvents = "none"` so wheel/touch scrolling over an `HtmlElementView` never gets trapped by the native `<video>` element.
   - Set `objectFit = "contain"` and `backgroundColor = "#FFFFFF"` (or match the clone's canvas color).
   - Attach a `web.IntersectionObserver` (`threshold: 0.1.toJS`) to pause off-screen clips and call `_safePlay()` (catching browser autoplay rejections silently) when scrolling into view.
   - Disconnect the `IntersectionObserver` and pause the video in `dispose()`.
4. **Exact native aspect ratio:**
   - Probe every clip with `scripts/sync_and_probe_videos.py` and store exact `videoWidth` & `videoHeight` in `<brand>_features_data.dart` so `AspectRatio(aspectRatio: feature.aspectRatio)` prevents any letterboxing or CLS layout shift.
5. **VM test stub (`feature_video_stub.dart`):**
   - Render a clean placeholder matching `aspectRatio` and `borderRadius` so `flutter test` on the Dart VM runs deterministically with zero web-only import errors.

---

## 4. Route-Scoped SVG Favicon (Instant Load + SPA Navigation)

Giving each app-clone showcase page its own favicon requires **two coordinated pieces**:

1. **Standalone SVG asset (`website/web/<brand>_favicon.svg`):**
   - Author a clean vector SVG (`viewBox="0 0 64 64"`) matching the Flutter `CustomPainter` brand mark.
2. **Pre-boot swap in `website/web/index.html`:**
   - Give the default icon an id (`<link id="site-favicon" rel="icon" type="image/png" href="favicon.png"/>`).
   - Add a tiny inline `<script>` checking `window.location.pathname.replace(/\/+$/, "")` so direct navigation to `/<brand>` swaps the browser tab icon immediately before `main.dart.js` finishes booting.
3. **Runtime SPA swap (`<brand>_favicon.dart` → `_stub.dart` / `_web.dart`):**
   - Export via `if (dart.library.js_interop)` using `package:web/web.dart`.
   - Call `set<Brand>Favicon()` in `<Brand>Page.initState()` and `restoreDefaultFavicon()` in `<Brand>Page.dispose()`, updating `link[rel~="icon"]` (`type = "image/svg+xml"`, `href = "<brand>_favicon.svg"`, and restoring `image/png` + `favicon.png` on exit).

---

## 5. Capturing the Full-Window Hero Screenshot

Capture the hero screenshot directly from `app_clones/<clone>/` via an opt-in widget test (e.g., gated behind `--dart-define=<BRAND>_HERO_OUT=<path>`) so the screenshot stays reproducible whenever the clone improves:
- Render at `1200×760` logical size (`devicePixelRatio = 2.0` → `2400×1520` px) with `debugDisableShadows = false` and real loaded fonts (same font-loading pattern as `record-clone-demos`).
- **Pass an original `<Brand>` showcase vault/document** (`initialNotes: _create<Brand>ShowcaseVault()`, `vaultName: "<Brand> Vault"`) rather than reusing the clone's default target-parity seed notes—so neither the active note title/body/quote nor the sidebar notes copy the target app's marketing site (e.g., Amber's `"Time-capsule notes"` instead of Obsidian's `"Writing is telepathy"`), while leaving the clone's default seed vault intact for existing clone tests.
- Keep the active note title concise enough to fit cleanly in the tab bar with zero `...` truncation, and inspect the resulting PNG with `view_file`.
- Save to `website/assets/images/<brand>_hero_window.png` (already covered by `assets/images/` in `website/pubspec.yaml`).

---

## 6. Widget Test & Visual Snapshot Harness (`website/test/<brand>_page_test.dart`)

Include all 4 test groups in every clone webpage test file:
1. **Desktop smoke & copy-hygiene test (`1440×960`):**
   - Verifies hero headline/subtitle, hero screenshot key, all recorded feature titles, `"Why <Brand>"` highlights, dedicated bottom Super Editor spotlight, and absence of removed chrome/links.
   - Asserts zero `"Super Editor"` text appears inside `<Brand>Header` (`find.descendant(of: find.byType(<Brand>Header), matching: find.textContaining("Super Editor")) == findsNothing`).
   - Iterates over **all** `Text` and `SelectableText` widgets asserting zero occurrences of `<target_brand>`, `"pure dart"`, `"100%"`, and `"powered by"`.
2. **Mobile layout & drawer test (`390×844`):**
   - Verifies the hero screenshot uses `<brand>_hero_window.png`, renders wider than `390 px`, shifts `~25–35%` off-screen left (`expect(-rect.left / rect.width, closeTo(0.28, 0.05))`), and keeps `rect.right < 390`.
   - Taps the menu button (`Open menu`), verifies drawer links appear, closes via `Close menu`, and verifies drawer disappears.
3. **Route navigation test (`1280×900`):**
   - Boots `MaterialApp(initialRoute: <Brand>Page.routeName, ...)` and tests navigating back to `"/"`.
4. **Opt-in full visual snapshot capture (`--dart-define=<BRAND>_SNAPSHOT_DIR=...`):**
   - Loads real fonts (`Arial.ttf` / `Arial Bold.ttf` on macOS mapped to `"Aeonik"` so snapshots render real typography rather than Ahem test blocks).
   - Sets `debugDisableShadows = false` (restored in `addTearDown`).
   - Captures numbered PNGs (`pixelRatio: 1.5`) across:
     - `01_logo.png` (close-up mark + wordmark on the page's true canvas color)
     - `02_hero.png`, `03_pillars_and_intro.png`, `04_features.png`, `05_highlights.png`, `06_super_editor_and_footer.png` (`1440×1080`)
     - `07_mobile_hero.png` through `13_mobile_menu.png` (`390×844`)

---

## 7. Build & Preview Gotchas

- **`website/.gitignore` side effect:** Running `flutter build web` prints `Upgrading .gitignore` and modifies `website/.gitignore`. Always run:
  ```bash
  flutter build web --release --no-wasm-dry-run && git checkout -- .gitignore
  ```
- **SPA + Range preview server:** Python's built-in `python3 -m http.server` returns `404` on deep-linked SPA routes like `/elephant` and lacks HTTP `Range` support (which Safari/iOS requires to play/loop `<video>` tags). Always preview `website/build/web` with:
  ```bash
  python3 .agents/skills/build-clone-webpage/scripts/serve_spa_preview.py \
    website/build/web --host 0.0.0.0 --port 8080
  ```
- **Verify with `curl` before handing off:** Confirm `200 OK` on `/<brand>`, `/<brand>_favicon.svg`, `/assets/assets/images/<brand>_hero_window.png`, and `206 Partial Content` on a ranged video request (`curl -sI -H "Range: bytes=0-1023" http://127.0.0.1:8080/videos/<brand>/01_*.mp4`).
