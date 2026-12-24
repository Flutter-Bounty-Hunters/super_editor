/// Identifier for crisp inline SVG icons used in Amber's highlights grid.
enum AmberIcon {
  description,
  visibility,
  bolt,
  hub,
  viewCarousel,
  speed,
}

extension AmberIconSvg on AmberIcon {
  String svg({double size = 28}) {
    final body = switch (this) {
      AmberIcon.description =>
        '<path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/> '
            '<path d="M14 2v6h6"/><path d="M8 13h8"/><path d="M8 17h8"/><path d="M8 9h2"/>',
      AmberIcon.visibility =>
        '<path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7-10-7-10-7z"/> '
            '<circle cx="12" cy="12" r="3"/>',
      AmberIcon.bolt =>
        '<path d="M13 2L4 14h7l-1 8 9-12h-7l1-8z"/>',
      AmberIcon.hub =>
        '<circle cx="12" cy="12" r="3"/><circle cx="5" cy="6" r="2"/><circle cx="19" cy="6" r="2"/> '
            '<circle cx="5" cy="18" r="2"/><circle cx="19" cy="18" r="2"/> '
            '<path d="M9.7 10.2L6.6 7.4"/><path d="M14.3 10.2l3.1-2.8"/> '
            '<path d="M9.7 13.8l-3.1 2.8"/><path d="M14.3 13.8l3.1 2.8"/>',
      AmberIcon.viewCarousel =>
        '<rect x="7" y="4" width="10" height="16" rx="1.5"/> '
            '<path d="M2 7h2.5v10H2"/><path d="M22 7h-2.5v10H22"/>',
      AmberIcon.speed =>
        '<path d="M12 4a9 9 0 0 0-9 9c0 2.5 1 4.8 2.7 6.4h12.6A9 9 0 0 0 21 13a9 9 0 0 0-9-9z"/> '
            '<path d="M12 13l4-4"/><circle cx="12" cy="13" r="1.5"/>',
    };

    return '<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" '
        'viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" '
        'stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">$body</svg>';
  }
}

/// Thematic chapter grouping feature showcase bento cards.
class AmberFeatureChapter {
  const AmberFeatureChapter({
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
  final List<AmberFeatureItem> features;
}

/// A single feature showcase card backed by a recorded looping MP4 clip.
class AmberFeatureItem {
  const AmberFeatureItem({
    required this.number,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.bullets,
    required this.videoUrl,
    required this.aspectRatio,
  });

  final String number;
  final String eyebrow;
  final String title;
  final String description;
  final List<String> bullets;
  final String videoUrl;
  final double aspectRatio;
}

/// Under-the-hood architectural highlight in the 3-column dark icon grid.
class AmberCapabilityCard {
  const AmberCapabilityCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final AmberIcon icon;
  final String title;
  final String description;
}

/// Catalog of all 16 recorded feature demos and architectural highlights for Amber.
abstract final class AmberCatalog {
  static const chapters = [
    AmberFeatureChapter(
      id: "markdown",
      label: "Live Markdown",
      title: "Catch thoughts before they fade.",
      subtitle:
          "Plain Markdown sets into rich typography as you type—revealing raw tokens only when your caret steps inside.",
      features: [
        AmberFeatureItem(
          number: "01",
          eyebrow: "LIVE PREVIEW",
          title: "Markdown that sets as you type",
          description:
              "Write with familiar Markdown delimiters and watch them crystallize into clean typography—without switching modes.",
          bullets: [
            "Live-renders **bold**, *italic*, ~~strikethrough~~, ==highlight==, `inline code`, and #tags inline.",
            "Step the caret into any styled span to reveal muted delimiters for precision edits.",
          ],
          videoUrl: "videos/amber/01_live_preview_markdown.mp4",
          aspectRatio: 900 / 432,
        ),
        AmberFeatureItem(
          number: "02",
          eyebrow: "COLOR HIGHLIGHTS",
          title: "Pin key insights in six vivid hues",
          description:
              "Tag standout passages with six semantic highlight colors stored directly inside portable Markdown syntax.",
          bullets: [
            "Type ==text== for classic warm yellow or pick red, orange, green, blue, and purple semantic highlights.",
            "Caret reveal exposes the underlying token so plain-text files stay clean and portable.",
          ],
          videoUrl: "videos/amber/02_six_color_highlights.mp4",
          aspectRatio: 900 / 608,
        ),
        AmberFeatureItem(
          number: "03",
          eyebrow: "HEADINGS & FOLDING",
          title: "Layer and fold deep archives",
          description:
              "Organize dense research across six heading levels and tuck whole subtrees out of sight in a single click.",
          bullets: [
            "Type `# ` through `###### ` to style headings live with crisp typographic hierarchy.",
            "Click any heading gutter chevron to fold or unfold nested paragraphs, lists, and subheadings.",
          ],
          videoUrl: "videos/amber/03_headings_and_folding.mp4",
          aspectRatio: 900 / 644,
        ),
        AmberFeatureItem(
          number: "04",
          eyebrow: "LISTS & TASKS",
          title: "Capture checklists and nested outlines",
          description:
              "Log tasks and half-formed thoughts smoothly with keyboard indentation, automatic numbering, and live check states.",
          bullets: [
            "Start bullets (`- `), ordered lists (`1. `), or interactive checkboxes (`- [ ] `) with zero friction.",
            "Press `Tab` and `Shift+Tab` to nest levels with subtle vertical indent guides.",
          ],
          videoUrl: "videos/amber/04_smart_lists_and_tasks.mp4",
          aspectRatio: 900 / 540,
        ),
      ],
    ),
    AmberFeatureChapter(
      id: "blocks",
      label: "Structured Blocks",
      title: "Preserve every detail intact.",
      subtitle:
          "From themed callouts and visual tables to fenced code, footnotes, and YAML metadata—seal complex context cleanly inline.",
      features: [
        AmberFeatureItem(
          number: "05",
          eyebrow: "CALLOUTS",
          title: "Frame key notes in 13 themed callouts",
          description:
              "Turn blockquotes into color-coded, collapsible callout cards for warnings, field notes, examples, and abstracts.",
          bullets: [
            "Type `> [!tip]`, `> [!warning]`, `> [!example]`, or any of 13 semantic types with matching icons.",
            "Support collapsible `+/-` callouts that expand or fold inline without disrupting surrounding prose.",
          ],
          videoUrl: "videos/amber/05_callouts.mp4",
          aspectRatio: 900 / 592,
        ),
        AmberFeatureItem(
          number: "06",
          eyebrow: "VISUAL TABLES",
          title: "Store structured data without pipe friction",
          description:
              "Build and edit multi-column tables visually with keyboard cell navigation while keeping clean Markdown underneath.",
          bullets: [
            "Type a pipe header row or insert a table to enter a full visual grid editor.",
            "Navigate cells with `Tab` and arrow keys while keeping clean Markdown serialization underneath.",
          ],
          videoUrl: "videos/amber/06_visual_tables.mp4",
          aspectRatio: 900 / 632,
        ),
        AmberFeatureItem(
          number: "07",
          eyebrow: "CODE BLOCKS",
          title: "Preserve snippets with one-click copy",
          description:
              "Keep code specimens crisp inside labeled monospace blocks with an elevated dark surface and instant copy.",
          bullets: [
            "Type triple backticks and a language identifier (` ```dart `) to spawn a dedicated code block.",
            "Enjoy crisp monospace formatting on an elevated dark code surface with a floating copy button.",
          ],
          videoUrl: "videos/amber/07_code_blocks.mp4",
          aspectRatio: 900 / 532,
        ),
        AmberFeatureItem(
          number: "08",
          eyebrow: "FOOTNOTES",
          title: "Keep citations anchored to the source",
          description:
              "Pin references and side notes cleanly with interactive superscript markers linked straight to definitions below.",
          bullets: [
            "Insert inline `[^1]` references that render as crisp interactive superscripts.",
            "Jump between an inline citation and its bottom footnote definition with a single click.",
          ],
          videoUrl: "videos/amber/08_footnotes.mp4",
          aspectRatio: 900 / 464,
        ),
        AmberFeatureItem(
          number: "09",
          eyebrow: "YAML PROPERTIES",
          title: "Catalog every note with typed metadata",
          description:
              "Stamp dates, tags, aliases, checkboxes, and links at the top of any document in a structured visual header.",
          bullets: [
            "Type `---` at the top of a note to open the structured YAML frontmatter panel.",
            "Edit typed properties—tags, lists, text, dates, numbers, and booleans—with interactive chips.",
            "Collapse or expand the Properties header anytime while keeping standard YAML underneath.",
          ],
          videoUrl: "videos/amber/09_yaml_properties.mp4",
          aspectRatio: 900 / 592,
        ),
      ],
    ),
    AmberFeatureChapter(
      id: "knowledge",
      label: "Linked Notes",
      title: "Weave a living archive.",
      subtitle:
          "Connect specimens across your vault with instant wikilinks, slash commands, inline visuals, and live transclusions.",
      features: [
        AmberFeatureItem(
          number: "10",
          eyebrow: "WIKILINKS",
          title: "Link memories instantly with wikilinks",
          description:
              "Tie related notes together in two keystrokes—complete with fuzzy vault matching and custom display aliases.",
          bullets: [
            "Type `[[` anywhere to summon a caret-anchored popover filtered across every note in your vault.",
            "Click any wikilink to jump straight to the target note—or create a new one on the fly.",
          ],
          videoUrl: "videos/amber/10_wikilink_autocomplete.mp4",
          aspectRatio: 900 / 414,
        ),
        AmberFeatureItem(
          number: "11",
          eyebrow: "SLASH COMMANDS",
          title: "Drop any block straight from the keyboard",
          description:
              "Summon tables, callouts, code blocks, checklists, footnotes, and properties from an inline command menu.",
          bullets: [
            "Type `/` to open a searchable floating menu anchored cleanly to your caret.",
            "Filter commands as you type and confirm with `Enter` to transform or insert the block.",
          ],
          videoUrl: "videos/amber/11_slash_commands.mp4",
          aspectRatio: 900 / 604,
        ),
        AmberFeatureItem(
          number: "12",
          eyebrow: "IMAGES & LIGHTBOX",
          title: "Embed visual artifacts and inspect close-up",
          description:
              "Place images directly beside your prose, drag-resize smoothly, and inspect every detail in a dark lightbox.",
          bullets: [
            "Embed local images with `![[image.png]]` and drag the edge handle to scale cleanly.",
            "Click any embedded image to inspect it full-size in an unobtrusive dark lightbox.",
          ],
          videoUrl: "videos/amber/12_image_resize_and_lightbox.mp4",
          aspectRatio: 900 / 600,
        ),
        AmberFeatureItem(
          number: "13",
          eyebrow: "TRANSCLUSION",
          title: "Surface live notes without copying twice",
          description:
              "Embed evergreen notes across documents with `![[Note]]` transclusion cards and instant link hover previews.",
          bullets: [
            "Embed another note inline with `![[Note Title]]` inside a clean left-accented transclusion card.",
            "Hover over any wikilink to peek at the linked note’s content without losing your place.",
          ],
          videoUrl: "videos/amber/13_live_transclusion_and_page_preview.mp4",
          aspectRatio: 900 / 592,
        ),
      ],
    ),
    AmberFeatureChapter(
      id: "workspace",
      label: "Workspace Power",
      title: "Unearth anything in seconds.",
      subtitle:
          "Search and replace across long archives, switch viewing layers, and glide through open threads with stacked tabs.",
      features: [
        AmberFeatureItem(
          number: "14",
          eyebrow: "FIND & REPLACE",
          title: "Pinpoint every term across long notes",
          description:
              "Locate and update occurrences in milliseconds with amber match highlights, live counters, and batch replace.",
          bullets: [
            "Press `Cmd+F` or `Cmd+Opt+F` to open the sleek top-right Find & Replace bar over the editor.",
            "Step through matches with amber active-match highlights and replace single or all occurrences.",
          ],
          videoUrl: "videos/amber/14_find_and_replace.mp4",
          aspectRatio: 900 / 390,
        ),
        AmberFeatureItem(
          number: "15",
          eyebrow: "VIEW MODES",
          title: "Inspect Live, Reading, and raw Source layers",
          description:
              "Draft in Live Preview, flip to clean Reading view for review, or inspect the underlying Markdown Source anytime.",
          bullets: [
            "Toggle Reading mode with a single click to lock edits and enjoy clean published layout.",
            "Switch to Source mode whenever you want every delimiter, tag, and frontmatter line visible.",
          ],
          videoUrl: "videos/amber/15_live_reading_and_source_modes.mp4",
          aspectRatio: 900 / 680,
        ),
        AmberFeatureItem(
          number: "16",
          eyebrow: "TABS & PALETTE",
          title: "Cross-examine threads with stacked tabs",
          description:
              "Lay an entire research trail side by side in sliding stacked spines and trigger any vault action from the Command Palette.",
          bullets: [
            "Toggle Stacked Tabs to browse multiple open notes as sliding cards with vertical title spines.",
            "Press `Cmd+P` to launch the fuzzy Command Palette for instant workspace and editor commands.",
            "Jump between open tabs, split panes, and vault actions without touching the mouse.",
          ],
          videoUrl: "videos/amber/16_stacked_tabs_and_command_palette.mp4",
          aspectRatio: 900 / 446,
        ),
      ],
    ),
  ];

  static const highlightCards = [
    AmberCapabilityCard(
      icon: AmberIcon.description,
      title: "Portable Plain-Text Files",
      description:
          "Every note stays clean standard Markdown with typed YAML frontmatter—readable anywhere, with zero lock-in.",
    ),
    AmberCapabilityCard(
      icon: AmberIcon.visibility,
      title: "Caret-Aware Live Preview",
      description:
          "Formatting delimiters step aside while you read and reappear the instant your cursor enters a styled span.",
    ),
    AmberCapabilityCard(
      icon: AmberIcon.bolt,
      title: "Instant Keyboard Flow",
      description:
          "Slash commands, wikilink autocomplete, smart list nesting, and a fuzzy Command Palette keep your hands on the keys.",
    ),
    AmberCapabilityCard(
      icon: AmberIcon.hub,
      title: "Connected Vault Memory",
      description:
          "Link ideas with [[wikilinks]], hover to preview linked notes inline, and embed live evergreen notes with transclusions.",
    ),
    AmberCapabilityCard(
      icon: AmberIcon.viewCarousel,
      title: "Stacked Research Threads",
      description:
          "Open an entire trail of notes side by side in sliding stacked tabs, split panes, or distraction-free Reading view.",
    ),
    AmberCapabilityCard(
      icon: AmberIcon.speed,
      title: "Fast, Fluid Editing",
      description:
          "Crafted in Flutter with Super Editor for crisp typography, smooth scrolling, and zero WebView sluggishness.",
    ),
  ];
}
