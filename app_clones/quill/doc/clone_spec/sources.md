# Quill v2.0.3 — Sources & Provenance

> All sources verified on **2026-12-14** against the latest shipped Quill release (**v2.0.3**, published 2024-11-30).

## Official Live Public Demo Captures (Primary Shell Evidence)
- **Live Homepage Snow Full Demo (`S01`):** `https://quilljs.com/` (Slide 2 Snow Full editor captured directly in headless Google Chrome at `1280×1000`).
- **Live Playground Snow Demo (`S02`):** `https://quilljs.com/playground/snow` (captured directly in headless Google Chrome showing the bare `#FFFFFF` bordered Snow editor with zero outer editor chrome).

## Official Package & Source Anchors (`github.com/slab/quill`, tag `v2.0.3`)
- **Standalone & Website Demos:**
  - `packages/website/src/pages/standalone/full.mdx` (canonical 9-group Snow Full standalone toolbar)
  - `packages/website/src/pages/standalone/snow.mdx` & `bubble.mdx`
  - `packages/website/src/pages/index.jsx` & `packages/website/content/docs/modules/toolbar.mdx`
- **Exact 18×18 SVG Toolbar Icons (BSD-3-Clause):**
  - `packages/quill/src/assets/icons/*.svg` (`bold.svg`, `italic.svg`, `underline.svg`, `strike.svg`, `color.svg`, `background.svg`, `subscript.svg`, `superscript.svg`, `header.svg`, `header-2.svg`, `blockquote.svg`, `code.svg`, `list-ordered.svg`, `list-bullet.svg`, `list-check.svg`, `outdent.svg`, `indent.svg`, `direction-ltr.svg`, `direction-rtl.svg`, `align-left.svg`, `align-center.svg`, `align-right.svg`, `align-justify.svg`, `link.svg`, `image.svg`, `video.svg`, `formula.svg`, `clean.svg`, `dropdown.svg`)
- **Official Modules & Themes:**
  - `packages/quill/src/themes/base.ts`, `snow.ts`, `bubble.ts`
  - `packages/quill/src/modules/keyboard.ts`, `toolbar.ts`, `syntax.ts`, `table.ts`, `history.ts`
  - `packages/quill/src/formats/list.ts`, `code.ts`, `indent.ts`, `size.ts`, `font.ts`, `header.ts`, `link.ts`, `table.ts`

## Official CDN Stylesheets & Supplementary Sub-State Captures (`S03`–`S15`, `C01`–`C02`)
- `https://cdn.jsdelivr.net/npm/quill@2.0.3/dist/quill.snow.css`
- `https://cdn.jsdelivr.net/npm/quill@2.0.3/dist/quill.bubble.css`
- `https://cdn.jsdelivr.net/npm/quill@2.0.3/dist/quill.js`
- `https://cdnjs.cloudflare.com/ajax/libs/highlight.js/11.9.0/styles/atom-one-dark.min.css`
- `https://cdn.jsdelivr.net/npm/katex@0.16.11/dist/katex.min.css`
- Supplementary sub-states (`S03`–`S15`) and interaction clips (`C01`–`C02`) rendered live via headless Google Chrome against `quill@2.0.3`, `highlight.js@11.9.0`, and `katex@0.16.11`; colors programmatically pixel-sampled with `.agents/skills/create-clone-spec/scripts/sample_colors.py`.
