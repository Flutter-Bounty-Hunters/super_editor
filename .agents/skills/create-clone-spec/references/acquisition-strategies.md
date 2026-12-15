# Acquisition Strategies by App Type

Different target apps expose ground truth differently. Pick the highest-fidelity strategy available without requiring the user to install the app locally.

---

## Strategy Matrix

| App Profile | Examples in `super_editor` | Primary Evidence Sources |
| :--- | :--- | :--- |
| **1. Open Web Editor / Playground** | `quill` | **First:** Live public demo/playground page itself (full outer shell, exact default content, computed CSS, DOM structure, exact SVG icon assets). **Supplementary only:** isolated local CDN harness for sub-states (open pickers, tooltips, edge-case blocks) — never as a substitute for the real demo's outer shell. |
| **2. Auth-Gated Web App** | `google_docs`, `medium`, `slack` | Official design systems & specs (Material 3, Slack Block Kit / design tokens), official marketing/product pages, Help Center & release blogs (raw HTML media crawl), public read-only shared docs, vetted forum/community screenshots, recent walkthrough videos/GIFs. |
| **3. Desktop / Electron with Open Theme Ecosystem** | `obsidian` | Official CSS variable / theme developer docs (`docs.obsidian.md`), official marketing/Help Vault docs & changelog screenshots, vetted forum/community screenshots, community default-theme CSS references (exact hex tokens, font sizes, spacing without running Electron). |
| **4. Native Apple App (macOS / iOS)** | `bear`, `ios_messenger` | Apple iTunes Lookup API retina App Store & marketing screenshots, official FAQ + release blog raw HTML image/GIF/MP4 crawl, vetted forum/community screenshots for sub-states, Apple HIG / Figma UI Kit specs (for iOS Messages, Xcode's preinstalled iOS Simulator may also already contain Messages if available). |

---

## Concrete Harvesting Techniques

### A. Apple App Store Metadata & High-Res Screenshots (macOS & iOS)
Query Apple's public iTunes Lookup API (no auth required):
```bash
# By App Store ID (e.g., Bear macOS = 1091189122)
curl -s "https://itunes.apple.com/lookup?id=1091189122"

# Or search by name + entity (macSoftware | software)
curl -s "https://itunes.apple.com/search?term=Bear+Markdown&entity=macSoftware&limit=5"
```
**Tip:** Apple `mzstatic.com` URLs often end in `/800x500bb.jpg`; replacing the suffix with `/1600x1000bb.png` (or `/2560x1600bb.png`) typically fetches crisp retina PNGs directly from Apple's CDN.

### B. Raw HTML Media Harvesting (Official Docs, FAQs & Blogs)
Markdown fetchers discard `<img>`, `<video>`, and `<source>` tags. Use Python's standard-library `urllib.request` + `html.parser` to:
1. Enumerate **all** links on the target app's FAQ/help index (avoid missing pages like Attachments, Link Previews, Tables, Footnotes, or Emoji due to narrow keyword searches).
2. Extract both clean body text and every `<img src>`, `<img alt>`, `<video src>`, and `<source src>` on relevant editor/formatting pages.
3. Also crawl the last 12–18 months of official release blog posts to catch recent UI refreshes and newly launched blocks/popovers.

### C. Turning Official GIFs / Short Videos into Compact MP4 + Vision Filmstrips
Use `ffmpeg` to produce both a tiny muted `.mp4` clip and a tiled `.strip.png` keyframe sheet so any vision model can read the motion sequence:
```bash
# Convert GIF/video to compact fast-start MP4
ffmpeg -y -i input.gif -movflags faststart -pix_fmt yuv420p \
  -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2" output.mp4

# Check duration to choose sampling fps (aim for 4-8 evenly spaced frames)
ffprobe -v error -show_entries format=duration -of csv=p=0 input.gif

# Generate tiled 2x4 filmstrip PNG (adjust fps = 8 / duration)
ffmpeg -y -i input.gif -vf "fps=0.45,tile=2x4" -frames:v 1 -update 1 output.strip.png
```

### D. Alpha-Safe JPEG Conversion & Side-by-Side Compositing
Transparent PNGs converted directly to JPEG turn transparent borders black. Always composite onto white:
```bash
# Single PNG -> white-flattened JPEG (max width 1000px)
ffmpeg -y -v error -i in.png \
  -filter_complex "[0:v]scale='min(1000,iw)':-2[fg];color=white:s=16x16[bg];[bg][fg]scale2ref[bg2][fg2];[bg2][fg2]overlay=shortest=1:format=auto" \
  -q:v 3 out.jpg

# Side-by-side 2-image composite on white canvas (height 480px)
ffmpeg -y -v error -i left.png -i right.png \
  -filter_complex \
  "[0:v]scale=-1:480[fg0];color=white:s=16x16[bg0];[bg0][fg0]scale2ref[b0][f0];[b0][f0]overlay=shortest=1[a];\
   [1:v]scale=-1:480[fg1];color=white:s=16x16[bg1];[bg1][fg1]scale2ref[b1][f1];[b1][f1]overlay=shortest=1[b];\
   [a][b]hstack=inputs=2" \
  -q:v 3 composite.jpg
```

### E. Programmatic Pixel Sampling
Always measure exact hex values using `scripts/sample_colors.py` instead of estimating colors visually:
```bash
# Inspect dimensions
python3 .agents/skills/create-clone-spec/scripts/sample_colors.py info path/to/shot.png

# Sample dominant colors in a pixel box (x0 y0 x1 y1)
python3 .agents/skills/create-clone-spec/scripts/sample_colors.py box path/to/shot.png 140 200 220 280

# Sample pixels along a horizontal scanline (y x0 x1) to find accent bars/borders
python3 .agents/skills/create-clone-spec/scripts/sample_colors.py scanx path/to/shot.png 250 475 515
```
