/// Pastel backdrop theme used behind each alternating feature video card.
enum FeatureBackdropStyle {
  blue,
  lavender,
  mint,
  butter,
  blush,
}

extension FeatureBackdropTokens on FeatureBackdropStyle {
  String get cssModifier => switch (this) {
        FeatureBackdropStyle.blue => "blue",
        FeatureBackdropStyle.lavender => "lavender",
        FeatureBackdropStyle.mint => "mint",
        FeatureBackdropStyle.butter => "butter",
        FeatureBackdropStyle.blush => "blush",
      };

  String get fillHex => switch (this) {
        FeatureBackdropStyle.blue => "#DEF0FF",
        FeatureBackdropStyle.lavender => "#EDE5FD",
        FeatureBackdropStyle.mint => "#DDF5E8",
        FeatureBackdropStyle.butter => "#FEF3CE",
        FeatureBackdropStyle.blush => "#FCE8E8",
      };

  String get accentHex => switch (this) {
        FeatureBackdropStyle.blue => "#5BA4F5",
        FeatureBackdropStyle.lavender => "#9673F0",
        FeatureBackdropStyle.mint => "#43B581",
        FeatureBackdropStyle.butter => "#E3AC2B",
        FeatureBackdropStyle.blush => "#DD4C4F",
      };
}

/// Identifier for crisp inline SVG icons used on the Elephant showcase page.
enum ElephantIcon {
  layers,
  bolt,
  brush,
  devices,
  keyboard,
  verified,
  code,
}

extension ElephantIconSvg on ElephantIcon {
  String svg({double size = 24}) {
    final body = switch (this) {
      ElephantIcon.layers =>
        '<path d="M12 2L2 7l10 5 10-5-10-5z"/><path d="M2 17l10 5 10-5"/><path d="M2 12l10 5 10-5"/>',
      ElephantIcon.bolt =>
        '<path d="M13 2L4 14h7l-1 8 9-12h-7l1-8z"/>',
      ElephantIcon.brush =>
        '<path d="M9.06 11.9l8.07-8.06a2.85 2.85 0 1 1 4.03 4.03l-8.06 8.08"/> '
            '<path d="M7.07 14.94c-1.66 0-3 1.35-3 3.02 0 1.33-2.5 1.52-2 2.02 1.08 1.1 2.49 2.02 4 2.02 2.2 0 4-1.8 4-4.04a3.01 3.01 0 0 0-3-3.02z"/>',
      ElephantIcon.devices =>
        '<rect x="2" y="4" width="14" height="10" rx="2"/><path d="M6 18h6"/><path d="M9 14v4"/> '
            '<rect x="16" y="8" width="6" height="12" rx="1.5"/>',
      ElephantIcon.keyboard =>
        '<rect x="2" y="5" width="20" height="14" rx="2"/><path d="M6 9h.01M10 9h.01M14 9h.01M18 9h.01M6 13h.01M10 13h.01M14 13h.01M18 13h.01M8 16h8"/>',
      ElephantIcon.verified =>
        '<path d="M12 2l2.4 2.4 3.4-.5.9 3.3 3 1.6-1.1 3.2 1.1 3.2-3 1.6-.9 3.3-3.4-.5L12 22l-2.4-2.4-3.4.5-.9-3.3-3-1.6 1.1-3.2-1.1-3.2 3-1.6.9-3.3 3.4.5L12 2z"/> '
            '<path d="M9 12l2 2 4-4"/>',
      ElephantIcon.code =>
        '<path d="M16 18l6-6-6-6"/><path d="M8 6l-6 6 6 6"/>',
    };

    return '<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" '
        'viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" '
        'stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">$body</svg>';
  }
}

/// Thematic chapter grouping several alternating feature sections.
class ElephantFeatureChapter {
  const ElephantFeatureChapter({
    required this.id,
    required this.label,
    required this.title,
    required this.subtitle,
    required this.features,
  });

  final String id;
  final String label;
  final String title;
  final String subtitle;
  final List<ElephantFeatureItem> features;
}

/// A single alternating feature section backed by a recorded looping MP4 clip.
class ElephantFeatureItem {
  const ElephantFeatureItem({
    required this.number,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.bullets,
    required this.videoUrl,
    required this.aspectRatio,
    required this.backdropStyle,
    required this.shapeVariant,
  });

  final String number;
  final String eyebrow;
  final String title;
  final String description;
  final List<String> bullets;
  final String videoUrl;
  final double aspectRatio;
  final FeatureBackdropStyle backdropStyle;
  final int shapeVariant;
}

/// Under-the-hood architectural highlight card in the ancillary section.
class ElephantCapabilityCard {
  const ElephantCapabilityCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.backdropStyle,
  });

  final ElephantIcon icon;
  final String title;
  final String description;
  final FeatureBackdropStyle backdropStyle;
}

/// Catalog of all 16 recorded feature demos and ancillary highlights.
abstract final class ElephantCatalog {
  static const chapters = [
    ElephantFeatureChapter(
      id: "writing",
      label: "Writing & Outlining",
      title: "Write naturally.",
      subtitle:
          "Clean Markdown formatting stays invisible while you read and reappears the instant your caret steps inside.",
      features: [
        ElephantFeatureItem(
          number: "01",
          eyebrow: "LIVE MARKDOWN",
          title: "Syntax that hides until you need it",
          description:
              "Write with familiar Markdown shorthand and watch it style in real time—without cluttering your prose.",
          bullets: [
            "Auto-converts **bold**, _italic_, ~underline~, ==highlight==, `code`, ~~strike~~, and [links](url).",
            "Move your caret into any formatted span to reveal muted syntax tokens for effortless edits.",
            "Step back out and the markup folds away cleanly.",
          ],
          videoUrl: "videos/elephant/01_live_markdown_and_reveal.mp4",
          aspectRatio: 900 / 396,
          backdropStyle: FeatureBackdropStyle.blue,
          shapeVariant: 0,
        ),
        ElephantFeatureItem(
          number: "02",
          eyebrow: "HEADINGS & GUTTER",
          title: "Structure thoughts with gutter precision",
          description:
              "Create crisp typographic hierarchy directly from the keyboard or reshape any heading in a single click.",
          bullets: [
            "Type # through ###### for instant H1–H6 headings with live caret syntax reveal.",
            "Click the subtle left-margin gutter indicator to jump between heading levels or body text.",
            "Clear visual scale keeps long documents scannable at a glance.",
          ],
          videoUrl: "videos/elephant/02_headings.mp4",
          aspectRatio: 900 / 656,
          backdropStyle: FeatureBackdropStyle.lavender,
          shapeVariant: 1,
        ),
        ElephantFeatureItem(
          number: "03",
          eyebrow: "INTERACTIVE TO-DOS",
          title: "Turn ideas into checkable action",
          description:
              "Capture tasks right beside your prose with responsive checkboxes and nested subtask indentation.",
          bullets: [
            "Type - [ ] to spawn an interactive to-do item without reaching for the mouse.",
            "Press Tab or Shift+Tab to nest and promote subtasks smoothly.",
            "Completed items soften gracefully—dimmed cleanly without noisy strikethroughs.",
          ],
          videoUrl: "videos/elephant/03_todos.mp4",
          aspectRatio: 900 / 396,
          backdropStyle: FeatureBackdropStyle.mint,
          shapeVariant: 2,
        ),
        ElephantFeatureItem(
          number: "04",
          eyebrow: "NESTED LISTS",
          title: "Four levels of crisp bullet hierarchy",
          description:
              "Brainstorm and outline freely with cyclic coral-accented bullets that keep deep hierarchies effortless to read.",
          bullets: [
            "Start any list with - and indent seamlessly across four distinct bullet styles.",
            "Full Tab and Shift+Tab keyboard ergonomics mirror native desktop editors.",
            "Consistent baseline alignment across every nesting depth.",
          ],
          videoUrl: "videos/elephant/04_bulleted_lists.mp4",
          aspectRatio: 900 / 576,
          backdropStyle: FeatureBackdropStyle.butter,
          shapeVariant: 3,
        ),
        ElephantFeatureItem(
          number: "05",
          eyebrow: "SECTION FOLDING",
          title: "Fold away the noise, keep your flow",
          description:
              "Collapse entire heading sections or nested list branches into compact pills whenever you want laser focus.",
          bullets: [
            "Hover any heading or parent bullet to reveal a delicate collapse chevron.",
            "Collapsed sections tuck neatly behind a clickable ··· indicator pill.",
            "Unfold with a single tap to bring every nested block right back.",
          ],
          videoUrl: "videos/elephant/05_folding.mp4",
          aspectRatio: 900 / 636,
          backdropStyle: FeatureBackdropStyle.blush,
          shapeVariant: 4,
        ),
      ],
    ),
    ElephantFeatureChapter(
      id: "blocks",
      label: "Structured Blocks",
      title: "Far beyond plain text.",
      subtitle:
          "Compose callouts, editable tables, syntax-highlighted code, and linked footnotes directly inside the document flow.",
      features: [
        ElephantFeatureItem(
          number: "06",
          eyebrow: "CALLOUT BLOCKS",
          title: "Highlight what matters most",
          description:
              "Draw the eye to key takeaways, warnings, and helpful tips with GitHub-style Markdown callouts.",
          bullets: [
            "Type > [!NOTE], > [!TIP], or > [!WARNING] to transform prose into a tinted callout card.",
            "Click the header badge to switch between five semantic styles in place.",
            "Full rich-text editing works seamlessly inside every callout body.",
          ],
          videoUrl: "videos/elephant/06_callouts.mp4",
          aspectRatio: 900 / 572,
          backdropStyle: FeatureBackdropStyle.blue,
          shapeVariant: 1,
        ),
        ElephantFeatureItem(
          number: "07",
          eyebrow: "EDITABLE TABLES",
          title: "Real Markdown tables, zero friction",
          description:
              "Organize structured specs, schedules, and comparisons in live grid cells without fighting ASCII pipes.",
          bullets: [
            "Start a table naturally by typing | Column | Column |.",
            "Press Tab across cells to advance and automatically append new rows.",
            "Use the cell menu to add columns, remove rows, or toggle left, center, and right alignment.",
          ],
          videoUrl: "videos/elephant/07_tables.mp4",
          aspectRatio: 900 / 544,
          backdropStyle: FeatureBackdropStyle.lavender,
          shapeVariant: 2,
        ),
        ElephantFeatureItem(
          number: "08",
          eyebrow: "CODE BLOCKS",
          title: "Syntax-highlighted code, built right in",
          description:
              "Drop snippets alongside your notes with language-aware coloring, monospace clarity, and clean keyboard exit.",
          bullets: [
            "Open a fenced block with ```py, ```dart, or any language tag.",
            "Live token highlighting keeps keywords, strings, and comments legible.",
            "Exit smoothly back into normal paragraphs without breaking your rhythm.",
          ],
          videoUrl: "videos/elephant/08_code_blocks.mp4",
          aspectRatio: 900 / 680,
          backdropStyle: FeatureBackdropStyle.mint,
          shapeVariant: 3,
        ),
        ElephantFeatureItem(
          number: "09",
          eyebrow: "FOOTNOTES",
          title: "Bidirectional footnotes that jump in place",
          description:
              "Add citations and side-notes without interrupting the main narrative—complete with instant back-and-forth navigation.",
          bullets: [
            "Type [^1] inline to create a superscript reference linked to its bottom definition.",
            "Click any reference to jump straight to the footnote text.",
            "Tap the return arrow ↩ to spring right back to your exact reading spot.",
          ],
          videoUrl: "videos/elephant/09_footnotes.mp4",
          aspectRatio: 900 / 524,
          backdropStyle: FeatureBackdropStyle.butter,
          shapeVariant: 4,
        ),
      ],
    ),
    ElephantFeatureChapter(
      id: "media",
      label: "Media & Previews",
      title: "See everything at a glance.",
      subtitle:
          "Notes shouldn't be walls of URLs. Embed resizable imagery, interactive GIFs, inline PDFs, and rich link cards.",
      features: [
        ElephantFeatureItem(
          number: "10",
          eyebrow: "INLINE MEDIA & GIFS",
          title: "Click-to-play GIFs & smooth drag resizing",
          description:
              "Keep your workspace serene until you're ready for motion, and tailor every visual's size right on the canvas.",
          bullets: [
            "Inline animated GIFs rest on a calm preview badge until you click to play or pause.",
            "Hover any image or GIF and drag the corner handle to resize proportionally.",
            "Rendered directly in Flutter—no embedded WebViews.",
          ],
          videoUrl: "videos/elephant/10_media_and_gif.mp4",
          aspectRatio: 900 / 648,
          backdropStyle: FeatureBackdropStyle.blush,
          shapeVariant: 0,
        ),
        ElephantFeatureItem(
          number: "11",
          eyebrow: "PDF ATTACHMENTS",
          title: "Preview PDFs without leaving your note",
          description:
              "Keep manuals, papers, and receipts neatly attached—compact when you're skimming, expanded when you're reading.",
          bullets: [
            "Flip effortlessly between a tidy file chip and a full-page inline preview.",
            "Preserves document scroll continuity as attachments expand and collapse.",
            "Ideal for research notebooks and project dossiers.",
          ],
          videoUrl: "videos/elephant/11_pdf_preview.mp4",
          aspectRatio: 900 / 944,
          backdropStyle: FeatureBackdropStyle.blue,
          shapeVariant: 2,
        ),
        ElephantFeatureItem(
          number: "12",
          eyebrow: "RICH LINK CARDS",
          title: "Links that look like bookmarks, not clutter",
          description:
              "Elevate bare URLs into clean visual cards with site metadata, thumbnails, and quick inline editing.",
          bullets: [
            "Display title, excerpt, domain, and thumbnail in a refined horizontal card.",
            "Open the inline Edit Link modal to customize titles or toggle Show Preview.",
            "Switch cleanly between compact inline links and rich preview cards anytime.",
          ],
          videoUrl: "videos/elephant/12_link_previews.mp4",
          aspectRatio: 900 / 756,
          backdropStyle: FeatureBackdropStyle.lavender,
          shapeVariant: 3,
        ),
      ],
    ),
    ElephantFeatureChapter(
      id: "tools",
      label: "Power Tools",
      title: "Fast tools that stay out of your way.",
      subtitle:
          "Caret-anchored autocomplete, live search & replace, document insights, and Typewriter Mode—all reactive and keyboard-first.",
      features: [
        ElephantFeatureItem(
          number: "13",
          eyebrow: "CARET AUTOCOMPLETE",
          title: "Tags, emoji, and wiki-links right at your caret",
          description:
              "Connect notes and add visual personality without lifting your fingers from the keyboard.",
          bullets: [
            "Trigger instant caret-anchored popovers with # for nested tags, : for emoji, and [[ for wiki-links.",
            "Filter live as you type and confirm selections with Enter or click.",
            "Supports deep [[Note/Heading]] anchors across your workspace.",
          ],
          videoUrl: "videos/elephant/13_autocomplete.mp4",
          aspectRatio: 900 / 512,
          backdropStyle: FeatureBackdropStyle.mint,
          shapeVariant: 4,
        ),
        ElephantFeatureItem(
          number: "14",
          eyebrow: "FIND & REPLACE",
          title: "Pinpoint every match in milliseconds",
          description:
              "Search across long notes with unmistakable color-coded highlights and effortless single or bulk replacement.",
          bullets: [
            "Highlights the active match in warm yellow and remaining matches in soft sky blue.",
            "Track your place with a live 1/N counter and quick next/previous navigation.",
            "Replace one occurrence at a time or update every match with Replace All.",
          ],
          videoUrl: "videos/elephant/14_find_and_replace.mp4",
          aspectRatio: 900 / 544,
          backdropStyle: FeatureBackdropStyle.butter,
          shapeVariant: 0,
        ),
        ElephantFeatureItem(
          number: "15",
          eyebrow: "DOCUMENT INFO PANEL",
          title: "Stats, outline, and backlinks in one floating card",
          description:
              "Understand the shape of your writing at a glance with a sleek three-tab floating inspector.",
          bullets: [
            "Statistics tab tracks live word count, characters, paragraphs, and estimated reading time.",
            "Table of Contents lists every heading for one-click jump navigation.",
            "Backlinks tab surfaces every other note linking into your current page.",
          ],
          videoUrl: "videos/elephant/15_info_panel.mp4",
          aspectRatio: 900 / 630,
          backdropStyle: FeatureBackdropStyle.blush,
          shapeVariant: 1,
        ),
        ElephantFeatureItem(
          number: "16",
          eyebrow: "TYPEWRITER MODE",
          title: "Keep your active line gently centered",
          description:
              "Write for hours without chasing the bottom edge of your screen. Typewriter Mode glides your current line to eye level.",
          bullets: [
            "Toggle Typewriter Mode directly from the top-right overflow menu.",
            "Smoothly centers your active typing line vertically as new paragraphs grow.",
            "Pairs beautifully with folding and hidden Markdown for distraction-free drafting.",
          ],
          videoUrl: "videos/elephant/16_typewriter_mode.mp4",
          aspectRatio: 900 / 630,
          backdropStyle: FeatureBackdropStyle.blue,
          shapeVariant: 2,
        ),
      ],
    ),
  ];

  static const underTheHoodCards = [
    ElephantCapabilityCard(
      icon: ElephantIcon.layers,
      title: "Composable Document Model",
      description:
          "Tables, callouts, PDF previews, link cards, and footnotes aren't hacks—they're first-class DocumentNodes living cleanly beside rich text.",
      backdropStyle: FeatureBackdropStyle.blue,
    ),
    ElephantCapabilityCard(
      icon: ElephantIcon.bolt,
      title: "Modular Edit Reactions",
      description:
          "Every live Markdown shortcut—from **bold** and - [ ] to > [!NOTE] and pipe tables—runs through composable, unit-testable EditReactions.",
      backdropStyle: FeatureBackdropStyle.lavender,
    ),
    ElephantCapabilityCard(
      icon: ElephantIcon.brush,
      title: "Pixel-Level Custom Painting",
      description:
          "Own every detail of caret color, active-span syntax reveal, Find & Replace highlight layers, and custom bullet glyphs.",
      backdropStyle: FeatureBackdropStyle.mint,
    ),
    ElephantCapabilityCard(
      icon: ElephantIcon.devices,
      title: "Cross-Platform Flutter",
      description:
          "No embedded WebViews or HTML wrappers. Share one customizable Super Editor codebase across macOS, Windows, Linux, Web, iOS, and Android.",
      backdropStyle: FeatureBackdropStyle.butter,
    ),
    ElephantCapabilityCard(
      icon: ElephantIcon.keyboard,
      title: "Keyboard-First Commands",
      description:
          "Intercept Tab indentation, popover navigation, code-block exits, and Find & Replace shortcuts with Super Editor's clean command architecture.",
      backdropStyle: FeatureBackdropStyle.blush,
    ),
    ElephantCapabilityCard(
      icon: ElephantIcon.verified,
      title: "Deterministic Widget Tests",
      description:
          "Every single feature video on this page was rendered straight from automated Flutter widget tests—proving every interaction stays rock-solid.",
      backdropStyle: FeatureBackdropStyle.blue,
    ),
  ];
}
