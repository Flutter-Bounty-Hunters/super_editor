# Visual Blueprint & Painted Spec Pipeline

Prose descriptions (`visual_spec.md`) and hex palettes (`design_tokens.json`) alone routinely produce high-level approximations with subtle but glaring UI fidelity errors:
- **Misread shell geometry** (e.g., drawing a full-height vertical divider between sidebar and main content when the real macOS desktop app floats the content area inside a rounded rectangle card over a continuous dark backdrop).
- **Mismatched header/bar heights** (e.g., giving a primary conversation column and right inspector pane two different top-bar heights when both live inside one shared bar).
- **Wrong button placement or substituted labels** (e.g., placing icon buttons in different slots, or rendering a `"Commands"` button where the real app shows a settings cog + `"Settings"` in the lower-left).
- **Scale & visual density drift** (fonts, icons, and paddings quietly inflating larger than the real app's compact proportions).

To eliminate these errors before wiring complex interactive state, build and verify **visual blueprints and painted specs** for every primary window screenshot (`S01`, and additional distinct shell states as needed) using the 4-stage pipeline below.

---

## Stage 1 — Tight Element-Boundary Wireframe + Screenshot Overlay

**Goal:** Prove your spatial understanding of *every* visible region, container, icon, button, badge, and text label directly against the authentic screenshot before generalizing layout rules.

1. **Draw blue lines on a white background** (`#1A6DFF` strokes on `#FFFFFF`) at the exact 1:1 native pixel resolution of the reference screenshot (`S01`, etc.).
2. **Bound every visible element tightly:**
   - Outer window shell, rounded content wells, sidebars, toolbars, cards, inputs, dividers, and overlays.
   - Every icon, button, badge, avatar, status dot, and control.
   - **Critical rule — NO text glyphs in the wireframe:** Represent every text label or line of text as an **outlined rectangle** rather than drawing text glyphs. Rendering glyphs introduces font-metric noise and hides alignment, baseline, and padding errors.
3. **Overlay directly onto the reference screenshot** at 1:1 resolution (e.g., `<id>_wireframe_overlay.png`) and inspect it with `view_file`.
4. **Run the Platform & Control Audit while inspecting the overlay:**
   - **Native platform layout idioms:** Interpret shell nesting using real platform conventions (e.g., macOS desktop sidebar + floating rounded content card with a single continuous header bar; iOS navigation bars and safe areas; web app chrome).
   - **Zero split-height illusions:** Check that adjacent columns inside a shared rounded card share exact top-bar and bottom-edge heights.
   - **Button-by-button audit:** Verify every single icon, button order, left/right anchor, and label text directly against the screenshot (catch swapped icon locations and mislabeled controls like `"Commands"` vs. `"Settings"` immediately).
   - **Iterate until tight bounds lock onto the screenshot** with zero drift.

---

## Stage 2 — Generalized Layout Wireframe & Cross-Screen Blueprint Policy

**Goal:** Transform the tight pixel-hugging sighting boxes from Stage 1 into an **actual buildable layout wireframe** that maps cleanly to Flutter `Row`/`Column`/`Stack`/`SuperEditor` widgets.

Apply these 4 normalization rules to produce `<id>_layout_wireframe.png` (and optional screenshot overlay):

1. **Add explicit interactive touch / hit boundaries around small controls:**
   - Every icon button, close `×`, chevron, toolbar action, and compact control MUST receive an outer interactive hit-target boundary (e.g., `24×24`, `28×28`, `32×32`, or pill bounds) around the inner icon glyph box, using a distinct blue stroke style (e.g., dashed or lighter stroke weight).
2. **Normalize text-label containers to available layout space:**
   - Replace tight glyph-hugging rectangles with the **available layout slot** for each label so sibling controls share uniform geometry.
   - Example: Every sidebar navigation item or conversation row gets the same full available row width and uniform height; trailing timestamps/unread dots share a consistent right-aligned slot (sized to fit 3+ character labels like `"14m"` without clipping, not just `"2m"`).
3. **Group document bodies as single semantic document containers:**
   - Place a single container boundary around an entire rich document surface—such as a full chat message bubble/turn, a Markdown artifact editor, or the primary `SuperEditor` document canvas—rather than treating each wrapped paragraph, bullet, or inline code span inside the document as independent UI labels.
4. **Consolidate into a cross-screen blueprint policy (when multiple screens are blueprinted):**
   - Once individual screen blueprints look accurate, generalize shared shell metrics (window corner radius, sidebar width, rounded content-well insets, unified header height, button hit-target sizes, composer dock height) into **one consistent layout blueprint policy** recorded in `visual_spec.md` §1–§2.

---

## Stage 3 — Dual Painted Specs (Pure + Blueprint Overlay)

**Goal:** Verify colors, typography scale, icon sizing, contrast, and visual density *before* building full interactive application logic.

Paint and theme the verified Stage 2 generalized layout wireframe at exact 1:1 reference viewport resolution using the pixel-sampled tokens from `design_tokens.json` and realistic representative content.

Produce **two paired PNGs** for each primary screen inside `app_clones/<clone>/doc/clone_spec/media/blueprints/`:

1. **`<id>_painted.png` — Pure Painted Spec:** The clean painted UI with **no blueprint lines**. This is the pixel-accurate visual target.
2. **`<id>_painted_with_blueprint.png` — Painted + Blueprint Overlay:** The exact same painted UI with the Stage 2 generalized layout wireframe overlaid on top. This is the structural construction reference showing exact container bounds, hit targets, available label slots, and document regions.

### Pre-Implementation Fidelity Gate
Before marking the `clone_spec/` dossier `status: "ready"`:
1. Visually inspect `<id>_painted.png` side-by-side with the real reference screenshot (`S01`, etc.) using `view_file`.
   - Specifically check **visual density and scale**: do font sizes, line heights, icon strokes, and chrome heights feel just as compact/spacious as the real app, or does everything look slightly oversized?
2. Run the zero-dependency diff scorer to establish a quantitative baseline and pinpoint any high-error quadrant:
   ```bash
   python3 .agents/skills/create-clone-spec/scripts/compare_visuals.py \
     app_clones/<clone>/doc/clone_spec/media/blueprints/01_<name>_painted.png \
     app_clones/<clone>/doc/clone_spec/media/screenshots/01_<name>.png \
     --grid 4x3
   ```
   *(Pass `--diff-out /tmp/diff.png` temporarily if you need a heatmap to diagnose a stubborn region, then inspect it and delete temporary files outside `clone_spec/`.)*
3. Refine tokens/metrics in `design_tokens.json` and `visual_spec.md` until the Pure Painted Spec matches the real screenshot cleanly in structure, scale, color hierarchy, and button placement.

---

## Stage 4 — Downstream Clone Implementation & Routine Visual Comparison

When implementing or updating the real, interactive Flutter + `SuperEditor` clone from this dossier:

1. **Use both painted specs together:**
   - **Visual target:** `<id>_painted.png` (pure painted version).
   - **Structural reference:** `<id>_painted_with_blueprint.png` (painted version with the generalized layout blueprint overlaid).
2. **Routinely compare visual renders during implementation (do not wait until the end):**
   - Render the real Flutter app at the exact 1:1 reference viewport (e.g., via a deterministic widget test using `RepaintBoundary` + real app fonts) after each major milestone (shell & chrome, sidebar & tabs, `SuperEditor` document styling, overlays).
   - Inspect renders visually with `view_file` **and** compare quantitatively against both `<id>_painted.png` and the original reference screenshot (`S01`) using `scripts/compare_visuals.py`.
3. **Verify secondary states & layout edge cases:**
   - Visually inspect secondary panels/tabs (e.g., Overview, Diff/Review, Popovers, Modals) and run full `flutter test` (including Flutter's wider fallback Ahem test font) to catch silent text clipping (e.g., `"14m"` vs. `"2m"`), narrow-panel `RenderFlex` overflows, and controller hot-swap bugs before finishing.
