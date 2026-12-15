import "package:material_ui/material_ui.dart";

/// A single recorded feature demonstration showcased on the Feather webpage.
class FeatherFeature {
  const FeatherFeature({
    required this.id,
    required this.number,
    required this.title,
    required this.description,
    required this.videoUrl,
    required this.videoWidth,
    required this.videoHeight,
    required this.bullets,
  });

  final String id;
  final String number;
  final String title;
  final String description;
  final String videoUrl;
  final int videoWidth;
  final int videoHeight;
  final List<String> bullets;

  double get aspectRatio => videoWidth / videoHeight;
}

/// A thematic chapter grouping related Feather feature demonstrations.
class FeatherChapter {
  const FeatherChapter({
    required this.id,
    required this.number,
    required this.title,
    required this.shortTitle,
    required this.subtitle,
    required this.features,
  });

  final String id;
  final String number;
  final String title;
  final String shortTitle;
  final String subtitle;
  final List<FeatherFeature> features;
}

/// One of Feather's core architectural value propositions shown right beneath the hero.
class FeatherPillar {
  const FeatherPillar({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

/// A concise highlight item rendered in the "Why Feather" section.
class FeatherHighlight {
  const FeatherHighlight({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

/// Complete catalog of Feather's pillars, 11 recorded feature demos (grouped into
/// 4 balanced chapters), and user-facing product highlights.
abstract final class FeatherCatalog {
  static const heroImageAsset = "assets/images/feather_hero_window.png";
  static const heroImageWidth = 2080;
  static const heroImageHeight = 1160;
  static const double heroAspectRatio = heroImageWidth / heroImageHeight;

  static const pillars = <FeatherPillar>[
    FeatherPillar(
      icon: Icons.tune_rounded,
      title: "Precision Formatting",
      description:
          "Every toolbar control—from inline styles and 35-swatch color grids to WYSIWYG font pickers—responds instantaneously with predictable state.",
    ),
    FeatherPillar(
      icon: Icons.view_quilt_outlined,
      title: "Structured Rich Blocks",
      description:
          "Compose nested lists, interactive checklists, bidirectional RTL text, syntax-highlighted code, inline TeX math, media embeds, and tables in one canvas.",
    ),
    FeatherPillar(
      icon: Icons.layers_outlined,
      title: "Clean Document Architecture",
      description:
          "Behind the airy writing surface sits a clean, deterministic document model—keeping complex edits crisp, undoable, and free of fragile markup.",
    ),
  ];

  static const chapters = <FeatherChapter>[
    FeatherChapter(
      id: "typography",
      number: "01",
      title: "Typography & Inline Polish",
      shortTitle: "Typography",
      subtitle:
          "Shape every word with crisp inline toggles, live-previewed typeface and size menus, and expressive ink and highlight palettes.",
      features: [
        FeatherFeature(
          id: "inline-formatting",
          number: "01",
          title: "Inline Styles & Quick Clean",
          description:
              "Combine bold, italic, underline, and strikethrough freely, toggle mutually exclusive subscript and superscript, or strip all formatting back to plain text in a single click.",
          videoUrl: "videos/feather/01_inline_formatting.mp4",
          videoWidth: 900,
          videoHeight: 402,
          bullets: [
            "Live toolbar state mirrors the exact attributions under your caret",
            "Mutually exclusive subscript and superscript for chemical formulas and exponents",
            "One-click Clean control clears inline styling without disturbing your words",
          ],
        ),
        FeatherFeature(
          id: "fonts-and-sizes",
          number: "02",
          title: "WYSIWYG Font & Size Pickers",
          description:
              "Preview every font family and text scale right inside the toolbar dropdowns before you apply them—pairing Sans Serif, Serif, and Monospace with four balanced typographic scales.",
          videoUrl: "videos/feather/02_fonts_and_sizes.mp4",
          videoWidth: 900,
          videoHeight: 444,
          bullets: [
            "Dropdown items render in their actual typeface and visual scale",
            "Instant caret alignment across mixed inline text sizes",
            "Consistent typographic rhythm across headings, notes, and inline quotes",
          ],
        ),
        FeatherFeature(
          id: "colors-and-highlights",
          number: "03",
          title: "35-Swatch Color & Highlight Palettes",
          description:
              "Call out key decisions with balanced foreground ink and background highlight grids—complete with an active-color bar beneath each toolbar icon and one-tap reset.",
          videoUrl: "videos/feather/03_colors_and_highlights.mp4",
          videoWidth: 900,
          videoHeight: 384,
          bullets: [
            "Curated 7×5 color grids for both foreground text and soft highlights",
            "Toolbar icon underlines reflect the active selection's current swatch",
            "Clear back to default ink or transparent background in one click",
          ],
        ),
      ],
    ),
    FeatherChapter(
      id: "structure",
      number: "02",
      title: "Links, Lists & Flow",
      shortTitle: "Lists & Links",
      subtitle:
          "Turn loose thoughts into structured outlines, actionable checklists, and verifiable references without ever breaking your typing cadence.",
      features: [
        FeatherFeature(
          id: "hyperlinks",
          number: "04",
          title: "Inline Hyperlinks & Preview Popover",
          description:
              "Attach links directly inside prose with automatic URL normalization, then inspect any link with a compact floating popover to visit, edit, or remove it on the spot.",
          videoUrl: "videos/feather/04_hyperlinks_snow.mp4",
          videoWidth: 900,
          videoHeight: 384,
          bullets: [
            "Auto-prefixes bare domains with https:// for clean, clickable links",
            "Contextual Visit URL, Edit, and Remove popover follows your caret",
            "Edit destinations in place without losing the linked wording",
          ],
        ),
        FeatherFeature(
          id: "lists-and-nesting",
          number: "05",
          title: "Smart Lists & Multi-Level Nesting",
          description:
              "Kick off ordered or bulleted lists right from the keyboard by typing 1. or -, then indent across nested levels with automatic 1. → a. → i. counter styles.",
          videoUrl: "videos/feather/05_lists_and_nesting.mp4",
          videoWidth: 900,
          videoHeight: 444,
          bullets: [
            "Typing 1. or - converts a plain paragraph into a live list item",
            "Tab and Shift+Tab step cleanly through nested outline depths",
            "Distinct decimal, alphabetic, and roman markers at each indent tier",
          ],
        ),
        FeatherFeature(
          id: "checklists",
          number: "06",
          title: "Interactive Checklists",
          description:
              "Track launch milestones and review tasks with crisp interactive checkboxes that toggle directly on tap—keeping every completed item legible without distracting strikethrough.",
          videoUrl: "videos/feather/06_checklists.mp4",
          videoWidth: 900,
          videoHeight: 402,
          bullets: [
            "Tap any checkbox to toggle completion immediately without shifting selection",
            "Enter continues the checklist cleanly; empty Enter returns to body text",
            "Clean, legible completed items with subtle checkmarks",
          ],
        ),
      ],
    ),
    FeatherChapter(
      id: "technical",
      number: "03",
      title: "Layout, Code & Math",
      shortTitle: "Code & Math",
      subtitle:
          "Write technical specifications, international prose, syntax-highlighted code snippets, and mathematical expressions side by side.",
      features: [
        FeatherFeature(
          id: "alignment-and-rtl",
          number: "07",
          title: "Alignment & Bidirectional RTL",
          description:
              "Align paragraphs left, centered, right, or justified from a clean picker, and flip individual blocks into right-to-left writing direction with synchronized alignment.",
          videoUrl: "videos/feather/07_alignment_and_rtl.mp4",
          videoWidth: 900,
          videoHeight: 420,
          bullets: [
            "Four-way alignment picker for crisp headlines, captions, and body copy",
            "RTL toggle couples direction with right alignment automatically",
            "Mix left-to-right and right-to-left paragraphs cleanly in one document",
          ],
        ),
        FeatherFeature(
          id: "code-blocks",
          number: "08",
          title: "Syntax-Highlighted Code Blocks",
          description:
              "Drop multi-line code into high-contrast dark blocks with live syntax tokenization and a floating language picker that updates highlighting across the entire block.",
          videoUrl: "videos/feather/08_code_blocks.mp4",
          videoWidth: 900,
          videoHeight: 444,
          bullets: [
            "Contiguous code lines coalesce into one cohesive dark block",
            "Switch languages per block with instant syntax re-tokenization",
            "Enter stays inside the block with monospace rhythm preserved",
          ],
        ),
        FeatherFeature(
          id: "formulas",
          number: "09",
          title: "Inline Math Formulas",
          description:
              "Author TeX expressions in a focused inline popover and watch stacked fractions, square-root radicals, Greek symbols, and superscripts render smoothly inside prose.",
          videoUrl: "videos/feather/09_formulas.mp4",
          videoWidth: 900,
          videoHeight: 402,
          bullets: [
            "Atomic inline math embeds sit cleanly on the surrounding text baseline",
            "Supports stacked fractions, square roots, Greek glyphs, and exponents",
            "Mix multiple formulas naturally within explanatory sentences",
          ],
        ),
      ],
    ),
    FeatherChapter(
      id: "rich-blocks",
      number: "04",
      title: "Rich Media & Tables",
      shortTitle: "Media & Tables",
      subtitle:
          "Bring documents to life with visual embeds and keyboard-friendly structured tables that stay effortless to edit.",
      features: [
        FeatherFeature(
          id: "media-embeds",
          number: "10",
          title: "Image & Video Embeds",
          description:
              "Insert images and video cards directly into the document flow via URL with automatic video link normalization and crisp block alignment.",
          videoUrl: "videos/feather/10_media_embeds.mp4",
          videoWidth: 900,
          videoHeight: 756,
          bullets: [
            "Clean inline URL popovers for both photos and video embeds",
            "Automatic normalization for standard YouTube and Vimeo watch links",
            "Align media blocks left, centered, or right alongside prose",
          ],
        ),
        FeatherFeature(
          id: "tables",
          number: "11",
          title: "Editable Tables & Keyboard Navigation",
          description:
              "Edit structured grids directly in place—gliding cell to cell with Tab, Shift+Tab, and Arrow keys while inserting or removing rows and columns on the fly.",
          videoUrl: "videos/feather/11_tables.mp4",
          videoWidth: 900,
          videoHeight: 402,
          bullets: [
            "Natural Tab, Shift+Tab, and Arrow-key traversal across every cell",
            "Insert or delete rows and columns without breaking grid alignment",
            "Clean focus handoff between table cells and surrounding prose",
          ],
        ),
      ],
    ),
  ];

  static const highlights = <FeatherHighlight>[
    FeatherHighlight(
      icon: Icons.dashboard_customize_outlined,
      title: "Focused, Familiar Toolbar",
      description:
          "Every formatting group sits in logical order with live active states—giving writers immediate visual feedback without hunting through nested menus.",
    ),
    FeatherHighlight(
      icon: Icons.keyboard_outlined,
      title: "Keyboard-First Editing Flow",
      description:
          "From list autofill triggers and Tab indentation to table cell traversal and link popovers, Feather rewards hands-on-keyboard writing.",
    ),
    FeatherHighlight(
      icon: Icons.translate_rounded,
      title: "Bidirectional & Multi-Script",
      description:
          "Mix left-to-right and right-to-left paragraphs cleanly within the same document, with alignment and indentation adapting automatically.",
    ),
    FeatherHighlight(
      icon: Icons.functions_rounded,
      title: "Technical Authoring Built In",
      description:
          "Move seamlessly from narrative prose to dark syntax-highlighted code blocks, inline TeX formulas, and structured data tables.",
    ),
    FeatherHighlight(
      icon: Icons.data_object_rounded,
      title: "Structured Document State",
      description:
          "Every bold span, nested list, formula, media embed, and table cell maps cleanly to a predictable, serializable document model.",
    ),
    FeatherHighlight(
      icon: Icons.bolt_rounded,
      title: "Crisp Flutter Rendering",
      description:
          "Built with Flutter and Super Editor for custom document layout without WebViews—delivering responsive typing and sharp typography everywhere.",
    ),
  ];
}
