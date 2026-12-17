# `clone_spec/` Artifact Schemas

Every clone dossier lives at `app_clones/<clone>/doc/clone_spec/` and MUST contain the exact directory layout and files below so downstream implementation agents can consume any clone uniformly.

```text
app_clones/<clone>/doc/clone_spec/
├── manifest.json
├── design_tokens.json
├── visual_spec.md
├── ux_behaviors.md
├── content_and_formatting_matrix.md
├── scope.md
├── unknowns.md
├── sources.md
└── media/
    ├── screenshots/
    │   └── 01_<descriptive_name>.(png|jpg|webp)
    ├── blueprints/
    │   ├── 01_<descriptive_name>_wireframe_overlay.png
    │   ├── 01_<descriptive_name>_layout_wireframe.png
    │   ├── 01_<descriptive_name>_painted.png
    │   └── 01_<descriptive_name>_painted_with_blueprint.png
    └── clips/
        ├── 01_<interaction>.mp4
        └── 01_<interaction>.strip.png
```

*(Note: `attempts/` may later be created by implementation/verification jobs; `create-clone-spec` never writes inside `attempts/` and leaves existing `attempts/` untouched when refreshing a spec.)*

---

## 1. `manifest.json`
Machine-readable entry point and asset index.

```json
{
  "schema_version": "1.0",
  "status": "ready",
  "generated_at": "ISO-8601 timestamp",
  "clone_directory": "app_clones/<clone>",
  "target": {
    "app_name": "Full public app name",
    "vendor": "Publisher / Company",
    "platform": "macos_desktop | web_desktop | ios_mobile | android_mobile",
    "app_store_id": "Optional string (null for web-only apps)",
    "version": "Exact version or release date anchor",
    "version_release_date": "ISO-8601 date",
    "visual_freshness_cutoff": "Release/date after which visuals are valid",
    "default_theme": "Name of default theme",
    "reference_viewport": { "width": 1280, "height": 800 }
  },
  "spec_files": {
    "visual_spec": "visual_spec.md",
    "design_tokens": "design_tokens.json",
    "ux_behaviors": "ux_behaviors.md",
    "content_and_formatting_matrix": "content_and_formatting_matrix.md",
    "scope": "scope.md",
    "unknowns": "unknowns.md",
    "sources": "sources.md"
  },
  "media": {
    "screenshots": [
      {
        "id": "S01",
        "path": "media/screenshots/01_example.png",
        "freshness": "version/date",
        "covers": ["concise list of UI/UX elements visible"]
      }
    ],
    "blueprints": [
      {
        "id": "B01",
        "screenshot_id": "S01",
        "wireframe_overlay": "media/blueprints/01_example_wireframe_overlay.png",
        "layout_wireframe": "media/blueprints/01_example_layout_wireframe.png",
        "painted": "media/blueprints/01_example_painted.png",
        "painted_with_blueprint": "media/blueprints/01_example_painted_with_blueprint.png",
        "painted_vs_screenshot_mae": 6.5
      }
    ],
    "clips": [
      {
        "id": "C01",
        "path": "media/clips/01_example.mp4",
        "filmstrip": "media/clips/01_example.strip.png",
        "duration_seconds": 8.0,
        "freshness": "source & date",
        "covers": ["dynamic interactions shown"]
      }
    ]
  },
  "validation": {
    "primary_states_covered": true,
    "blueprints_verified": true,
    "content_and_formatting_matrix_complete": true,
    "colors_pixel_sampled": true,
    "non_document_features_excluded": true,
    "total_media_size_bytes": 0
  }
}
```

---

## 2. `design_tokens.json`
Programmatically sampled tokens — every color entry MUST cite a screenshot ID (`"source": "S01"`).

Required top-level keys:
- `target_version`: string
- `sampling_method`: description of how RGB values were measured
- `themes`: object containing at least the default theme (`surfaces`, `accents_and_borders`, `text`, plus app-specific palettes like callouts/syntax/badges) and a dark theme reference if the app supports dark mode
- `typography`: primary text font, heading font, monospace/code font, open-source fallbacks if proprietary, body font size, line height, column max width, heading scale
- `layout_and_radii`: pane widths, toolbar/pill heights, corner radii, divider/caret widths

---

## 3. `visual_spec.md`
Buildable Flutter visual blueprint grounded strictly in vetted target-app screenshots and verified `media/blueprints/` artifacts (never invent host bars, theme switchers, preset pickers, or debug panels not visible in the real target app), organized into:
1. **Window Shell, Platform Idioms & Unified Blueprint Policy** (ONLY layout regions, widths, corner radii, collapse modes, dividers, and titlebar/header chrome visibly present in cited target-app screenshots and verified in `B01`+ blueprint overlays — explicitly state native platform shell conventions such as a macOS floating rounded content surface over a continuous window backdrop with a single unified top bar height, or state explicitly if the cloned surface has no outer chrome; include the generalized hit-target sizes, normalized label slots, and document-container boundaries, plus links to the **Pure Painted** and **Painted + Blueprint Overlay** PNGs)
2. **Toolbars, Navigation & Button Placement Audit** (exact button order, exact icon anatomy/SVG source paths when public, hit-target size, grouping, dropdown indicators, and exact anchor positions verified one-by-one against the Stage 1 wireframe overlay — every control and label must cite a screenshot/source)
3. **Floating Panels, Dialogs & Overlays** (info/outline panels, find/replace, link editors, autocomplete menus, selection popovers — only overlays that exist in the real target app)
4. **Document Content & Component Visuals** (markdown table mapping every element to its exact visual spec and screenshot IDs)

---

## 4. `ux_behaviors.md`
Behavioral rules and interaction triggers derived strictly from observing the target app (never inferred from `super_editor` defaults), organized into:
1. **Signature Editor Mechanics** (live markdown/rich-text rules, toolbar visibility/persistence, lists/todos/folding, tables, link management & previews, images/attachments, autocomplete/slash commands, find & replace, focus/pane modes)
2. **Editing Lifecycle & Syntax Transition Rules** — for every auto-converting trigger, hybrid Markdown syntax, or interactive block/inline element, explicitly specify the observed state at every step:
   - *Before trigger* (raw keystrokes / visual style)
   - *Immediately after trigger while the caret remains on the line/span* (e.g., whether syntax delimiters stay visible in muted heading/styled size vs. collapse immediately, whether a popover opens)
   - *When the caret leaves the line/span* (what hides, converts, or locks in)
   - *When the caret re-enters or selects the element* (what re-expands or shows inline controls)
   - Any transition not directly confirmed from public docs, clips, or playgrounds MUST be recorded in `unknowns.md` instead of left ambiguous.
3. **Keyboard Shortcuts Table** (verified shortcuts for the target platform)

---

## 5. `content_and_formatting_matrix.md`
Exhaustive verification checklist for `super_editor` capabilities across 4 mandatory tables:
1. **Inline Formatting & Spans** (syntax/trigger, shortcut, toolbar control, rendering & edit UX, ref ID)
2. **Block Formatting & Structure** (headings, lists, todos, quotes, callouts, code blocks, dividers, special blocks)
3. **Tables** (creation, row/column editing, alignment, cell formatting rules, shortcuts)
4. **Rich Embeds, Images, Link Previews & File Attachments** (insertion paths, resize/crop/alignment controls, preview cards, file chips)

If a target app genuinely does not support one of these categories (e.g., iOS Messages does not have tables), explicitly state `"Not supported by target app"` in that section rather than omitting the section.

---

## 6. `scope.md`
Clear binary scope boundary for downstream cloning attempts (no artificial Tier 1 / Tier 2 / Tier 3 buckets):
- **In Scope** — Every primary-screen document-editor capability of the target app to build and test in `super_editor`: real target window chrome (zero invented chrome), toolbars/menus, layout modes (e.g., pages/pageless, columns, headers/footers, footnotes), inline & block formatting, lists/todos/folding, tables, embeds/images/chips, popovers, comments/suggestions, find & replace, and keyboard interactions. Include hard editor capabilities here so implementation either solves them or surfaces genuine `super_editor` gaps. For capabilities that are **API-only / keyboard-only / non-chrome** in the target app (e.g., programmatic table mutations or Delta serialization with no toolbar button on the target screen), explicitly label them as **headless / API-verified (no added UI chrome)** so downstream agents verify them via commands/tests without inventing extra buttons or drawers.
- **Explicitly Out of Scope** — Non-document product infrastructure, **invented demo/showcase chrome not present in the target app**, and separate embedded apps that do not exercise `super_editor` (e.g., auth/accounts, cloud sync, database persistence, billing/admin settings UI, AI LLM/image-generation backends, live video call embeds, binary import/export pipelines, separate standalone vector drawing or spreadsheet/chart editors, CLI/extension marketplaces).

---

## 7. `unknowns.md`
Honest log of every visual or behavioral detail public evidence could not confirm with certainty (e.g., proprietary font licensing, exact animation curves/ms, uncaptured submenu layouts, caret edge cases), paired with pragmatic implementation guidance.

---

## 8. `sources.md`
Dated provenance list of every API endpoint, documentation page, blog post, video, or repository URL consulted.
