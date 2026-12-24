/// A single recorded editorial feature showcase clip on the Byline page.
class BylineFeature {
  const BylineFeature({
    required this.id,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.videoUrl,
    required this.videoWidth,
    required this.videoHeight,
    required this.bullets,
    this.canvasColor = "#FDFDFD",
  });

  final String id;
  final String eyebrow;
  final String title;
  final String description;
  final String videoUrl;
  final int videoWidth;
  final int videoHeight;
  final List<String> bullets;
  final String canvasColor;

  double get aspectRatio => videoWidth / videoHeight;
}

/// Narrative editorial chapter grouping related Byline demos.
class BylineChapter {
  const BylineChapter({
    required this.id,
    required this.number,
    required this.shortTitle,
    required this.title,
    required this.subtitle,
    required this.features,
  });

  final String id;
  final String number;
  final String shortTitle;
  final String title;
  final String subtitle;
  final List<BylineFeature> features;
}

/// Hero print pillar column displayed in the ruled band below the hero window.
class BylinePillar {
  const BylinePillar({
    required this.number,
    required this.title,
    required this.body,
  });

  final String number;
  final String title;
  final String body;
}

/// User-facing highlight entry for the "Why Byline" editorial grid.
class BylineHighlight {
  const BylineHighlight({
    required this.iconSvg,
    required this.title,
    required this.body,
  });

  final String iconSvg;
  final String title;
  final String body;
}

/// Developer resource card displayed in the bottom Super Editor dark band.
class BylineDeveloperResource {
  const BylineDeveloperResource({
    required this.title,
    required this.description,
    required this.url,
  });

  final String title;
  final String description;
  final String url;
}

/// Complete catalog of all 17 verified Byline feature demo MP4 clips, pillars,
/// highlights, and developer resources.
abstract final class BylineCatalog {
  static const heroImageUrl = "/images/byline_hero_window.png";
  static const double heroAspectRatio = 1200.0 / 760.0;

  static const pillars = <BylinePillar>[
    BylinePillar(
      number: "01",
      title: "Unhurried craft",
      body: "Formatting tools stay completely out of sight until you highlight text or open a fresh line.",
    ),
    BylinePillar(
      number: "02",
      title: "Broadsheet typography",
      body: "Positional kickers, drop caps, pull quotes, and breakout photography work together by default.",
    ),
    BylinePillar(
      number: "03",
      title: "Built to go to press",
      body: "Draft with newsroom TK reminders and margin notes, then verify your story preview before publishing.",
    ),
  ];

  static const chapters = <BylineChapter>[
    BylineChapter(
      id: "typography",
      number: "01",
      shortTitle: "Typography",
      title: "Editorial typography that shapes itself.",
      subtitle:
          "Open a quiet page and let hierarchy emerge naturally—from positional kickers and drop caps to pull quotes and book-grade typographic shortcuts.",
      features: [
        BylineFeature(
          id: "positional-hierarchy",
          eyebrow: "OPENING STRUCTURE",
          title: "Positional kicker, title, and subtitle.",
          description:
              "No cluttered style dropdowns. Large and small headings resolve dynamically at the top of your story, turning an opening line into a kicker, headline, and subtitle in place.",
          videoUrl: "/videos/byline/01_positional_kicker_title_subtitle.mp4",
          videoWidth: 900,
          videoHeight: 504,
          bullets: [
            "Press Enter at the start of a title to elevate an uppercase kicker",
            "Demote the following line automatically into a muted deck subtitle",
            "Seamless keyboard flow directly into body prose",
          ],
        ),
        BylineFeature(
          id: "floating-toolbar",
          eyebrow: "CONTEXTUAL FORMATTING",
          title: "Floating toolbar, live word count, and drop caps.",
          description:
              "Every formatting button stays hidden until you highlight a phrase. Apply bold, italics, inline links, or a broadsheet drop cap while the header counts your exact selection.",
          videoUrl: "/videos/byline/02_floating_selection_toolbar.mp4",
          videoWidth: 900,
          videoHeight: 400,
          bullets: [
            "Dark caret-anchored toolbar appears right above selected text",
            "Drop cap toggle surfaces only when selecting the start of a paragraph",
            "Real-time selected word counter replaces the draft status bar",
          ],
        ),
        BylineFeature(
          id: "two-stage-quotes",
          eyebrow: "EMPHASIS & VOICE",
          title: "Two-stage blockquotes and centered pull quotes.",
          description:
              "Cycle a single quote button from a left-ruled editorial blockquote into a large centered pull quote—with automatic upright-roman inversion when you italicize inside a quote.",
          videoUrl: "/videos/byline/03_two_stage_quotes.mp4",
          videoWidth: 900,
          videoHeight: 420,
          bullets: [
            "First tap sets a crisp left-bordered italic blockquote",
            "Second tap elevates the passage into a centered magazine pull quote",
            "Smart inverse italics keep emphasized words distinct inside quotes",
          ],
        ),
        BylineFeature(
          id: "section-dividers",
          eyebrow: "PACING & CADENCE",
          title: "Three-dot editorial section dividers.",
          description:
              "Signal a shift in time, place, or argument with classic centered three-dot dividers inserted from the empty-line plus menu or a single keyboard chord.",
          videoUrl: "/videos/byline/04_section_dividers.mp4",
          videoWidth: 900,
          videoHeight: 474,
          bullets: [
            "Insert via the quiet empty-line + menu or Cmd/Ctrl + Enter",
            "Generous print-inspired vertical rhythm between story parts",
            "Cleanly selectable and removable with Backspace",
          ],
        ),
        BylineFeature(
          id: "inline-shortcuts",
          eyebrow: "KEYBOARD CRAFT",
          title: "Inline typography shortcuts as you write.",
          description:
              "Keep your hands on the keyboard while Byline sets proper punctuation—turning double hyphens into em-dashes, carets into numeric superscripts, and backticks into crisp inline code.",
          videoUrl: "/videos/byline/05_inline_typography_shortcuts.mp4",
          videoWidth: 900,
          videoHeight: 492,
          bullets: [
            "Type -- to set a true editorial em-dash automatically",
            "Type 6^7 for clean numeric superscripts and footnotes",
            "Wrap technical terms in backticks for subtle inline code",
          ],
        ),
      ],
    ),
    BylineChapter(
      id: "media",
      number: "02",
      shortTitle: "Media & Blocks",
      title: "Structured blocks and full-bleed storytelling.",
      subtitle:
          "Pair essays with clean lists, syntax-highlighted code, live link cards, embedded videos, and photographic layouts that step gracefully outside the text column.",
      features: [
        BylineFeature(
          id: "single-level-lists",
          eyebrow: "CLEAN STRUCTURE",
          title: "Single-level bulleted and numbered lists.",
          description:
              "Type an asterisk or a number followed by a space to start a rhythmic editorial list. Byline keeps lists intentionally flat so long-form arguments stay scannable.",
          videoUrl: "/videos/byline/06_single_level_lists.mp4",
          videoWidth: 900,
          videoHeight: 558,
          bullets: [
            "Instant markdown triggers for * bullets and 1. ordered items",
            "Press Enter on an empty item to return cleanly to prose",
            "Generous line-height tuned for long-form reading",
          ],
        ),
        BylineFeature(
          id: "code-blocks",
          eyebrow: "TECHNICAL ESSAYS",
          title: "Syntax-highlighted code blocks with language picker.",
          description:
              "Type three backticks to open a calm monospace code canvas with automatic syntax highlighting and an inline language selector for engineering essays.",
          videoUrl: "/videos/byline/07_code_blocks.mp4",
          videoWidth: 900,
          videoHeight: 546,
          bullets: [
            "Open instantly with ``` or the empty-line + menu",
            "Switch language presets inline without leaving the block",
            "Subtle neutral surface keeps code legible without visual noise",
          ],
        ),
        BylineFeature(
          id: "link-preview-embeds",
          eyebrow: "RICH CITATIONS",
          title: "Live Open Graph link preview cards.",
          description:
              "Paste a URL through the embed action to fetch its real title, description, domain, and preview thumbnail into an editorial citation card right inside your draft.",
          videoUrl: "/videos/byline/08_link_preview_embeds.mp4",
          videoWidth: 900,
          videoHeight: 474,
          bullets: [
            "Fetches live page title, summary, and thumbnail asynchronously",
            "Crisp horizontal split card keeps citations aligned to the column",
            "Drops caret automatically onto a fresh paragraph below",
          ],
        ),
        BylineFeature(
          id: "video-embeds",
          eyebrow: "MOTION IN CONTEXT",
          title: "Inline video embeds with live metadata.",
          description:
              "Weave talks, interviews, and documentary clips directly into your narrative. Pasting a video link resolves its poster frame and title automatically.",
          videoUrl: "/videos/byline/09_video_embeds.mp4",
          videoWidth: 900,
          videoHeight: 576,
          bullets: [
            "Automatic oEmbed title and poster artwork resolution",
            "16:9 widescreen card framed neatly within the reading column",
            "Continue writing seamlessly immediately below the clip",
          ],
        ),
        BylineFeature(
          id: "image-placement",
          eyebrow: "VISUAL LAYOUT",
          title: "Four image widths and accessible alt text.",
          description:
              "Click any photograph to resize it across column-width, wide outset, edge-to-edge full-bleed, or left-inset layouts—and add descriptive alt text in one click.",
          videoUrl: "/videos/byline/10_image_placement_and_alt_text.mp4",
          videoWidth: 900,
          videoHeight: 504,
          bullets: [
            "Four print-inspired placements: inset, column, outset, and full-bleed",
            "Built-in Alt text modal surfaces a clear ALT badge on the image",
            "Centered editorial captions below every frame",
          ],
        ),
        BylineFeature(
          id: "photo-grids",
          eyebrow: "PHOTOJOURNALISM",
          title: "Curated multi-photo triptych grids.",
          description:
              "Arrange photographic sequences side by side in balanced multi-image rows with a shared caption—ideal for travel dispatches, design studies, and visual essays.",
          videoUrl: "/videos/byline/11_photo_grid_layout.mp4",
          videoWidth: 900,
          videoHeight: 684,
          bullets: [
            "Insert multi-photo grids directly from the empty-line + menu",
            "Equal-height gallery cells align cleanly across the column",
            "Single shared editorial caption anchors the sequence",
          ],
        ),
      ],
    ),
    BylineChapter(
      id: "workflow",
      number: "03",
      shortTitle: "Workflow",
      title: "Newsroom tools built for real drafts.",
      subtitle:
          "Keep momentum during rough drafts without letting unfinished facts slip into print—using classic journalism placeholders, margin notes, and inline mentions.",
      features: [
        BylineFeature(
          id: "tk-reminders",
          eyebrow: "COPY DESK GUARD",
          title: "Newsroom TK reminders and publish guard.",
          description:
              "Drop “TK” anywhere you still need a statistic or quote. Byline flags the paragraph with an amber margin badge and warns you before you publish an unfinished draft.",
          videoUrl: "/videos/byline/12_tk_reminders.mp4",
          videoWidth: 900,
          videoHeight: 420,
          bullets: [
            "Automatic amber TK gutter indicator on any line with placeholders",
            "Pre-publish dialog counts unresolved TK notes before going live",
            "Replacing the placeholder clears the gutter badge immediately",
          ],
        ),
        BylineFeature(
          id: "private-notes",
          eyebrow: "EDITORIAL COLLABORATION",
          title: "Private margin notes for editors and co-authors.",
          description:
              "Attach quiet, non-public editorial feedback directly to any paragraph. A subtle green margin comment icon lets you revisit and resolve notes without cluttering the prose.",
          videoUrl: "/videos/byline/13_private_notes.mp4",
          videoWidth: 900,
          videoHeight: 480,
          bullets: [
            "Select any passage and tap the lock-bubble icon to leave a note",
            "Interactive green comment icon anchors cleanly in the right margin",
            "Click the margin badge anytime to review or edit the note",
          ],
        ),
        BylineFeature(
          id: "emoji-autocomplete",
          eyebrow: "EXPRESSIVE SHORTHAND",
          title: "Inline colon emoji autocomplete.",
          description:
              "Type a colon and a couple letters to filter crisp native emoji right at the caret—perfect for newsletters, release notes, and informal dispatches.",
          videoUrl: "/videos/byline/14_inline_emoji_autocomplete.mp4",
          videoWidth: 900,
          videoHeight: 432,
          bullets: [
            "Live caret-anchored popover triggers on :shortcode queries",
            "Fast incremental filtering as you type without breaking flow",
            "Replaces the trigger cleanly with full-color emoji",
          ],
        ),
        BylineFeature(
          id: "inline-mentions",
          eyebrow: "ATTRIBUTION",
          title: "Inline author and collaborator mentions.",
          description:
              "Credit photographers, editors, and fellow writers inline by typing @. Byline filters your publication directory and inserts a distinct green author attribution.",
          videoUrl: "/videos/byline/15_inline_mentions.mp4",
          videoWidth: 900,
          videoHeight: 594,
          bullets: [
            "Type @ anywhere to browse authors with avatars and handles",
            "Incremental filtering narrows matches immediately",
            "Inserts styled inline attribution mentions directly in prose",
          ],
        ),
      ],
    ),
    BylineChapter(
      id: "publishing",
      number: "04",
      shortTitle: "Publishing",
      title: "Write after dusk. Ship with confidence.",
      subtitle:
          "Switch into a tuned low-glare charcoal theme for late-night revisions, then fine-tune your preview card, topics, and subscriber delivery before going live.",
      features: [
        BylineFeature(
          id: "dark-mode",
          eyebrow: "LATE-NIGHT REVISION",
          title: "Calibrated charcoal dark mode.",
          description:
              "Toggle Dark Mode from the header overflow menu to shift the entire canvas, popovers, blockquotes, and syntax-highlighted code blocks into a calm, low-contrast charcoal palette.",
          videoUrl: "/videos/byline/16_dark_mode.mp4",
          videoWidth: 900,
          videoHeight: 684,
          bullets: [
            "Deep #171717 canvas eases eye strain during evening edits",
            "Every surface, menu, quote rule, and caret adapts together",
            "Switch effortlessly back to newsprint light mode in two clicks",
          ],
        ),
        BylineFeature(
          id: "story-preview-publish",
          eyebrow: "GOING TO PRESS",
          title: "Two-column story preview and subscriber publishing.",
          description:
              "Click Publish to inspect exactly how your story card will appear to readers—complete with featured artwork, editable preview title and deck, topic tags, and subscriber email delivery.",
          videoUrl: "/videos/byline/17_publish_story_preview.mp4",
          videoWidth: 900,
          videoHeight: 642,
          bullets: [
            "Auto-extracts featured artwork, headline, and subtitle into the preview",
            "Add up to five topic tags so readers discover your essay",
            "Notify subscribers and transition the draft cleanly to Published",
          ],
        ),
      ],
    ),
  ];

  static const highlights = <BylineHighlight>[
    BylineHighlight(
      iconSvg:
          '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="4" y="3" width="16" height="18" rx="2"/><line x1="8" y1="8" x2="16" y2="8"/><line x1="8" y1="12" x2="16" y2="12"/><line x1="8" y1="16" x2="13" y2="16"/></svg>',
      title: "Distraction-free newsprint canvas",
      body:
          "Chrome stays quiet until needed—letting kickers, headings, captions, and serif prose hold the entire room.",
    ),
    BylineHighlight(
      iconSvg:
          '<svg width="20" height="20" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M9.983 3v7.391c0 5.704-3.731 9.57-8.983 10.609l-.995-2.151c2.432-.917 3.995-3.638 3.995-5.849H1V3h8.983zm14.017 0v7.391c0 5.704-3.748 9.571-9 10.609l-.996-2.151c2.433-.917 3.996-3.638 3.996-5.849h-3V3h9z"/></svg>',
      title: "Book-grade typographic hierarchy",
      body:
          "Positional opening headings, drop caps, two-stage quotes, and automatic em-dashes give every essay print poise.",
    ),
    BylineHighlight(
      iconSvg:
          '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="5" width="18" height="14" rx="2"/><circle cx="8.5" cy="10" r="1.5"/><path d="M21 15l-4.5-4.5L11 16l-2.5-2.5L3 19"/></svg>',
      title: "Magazine photography & live embeds",
      body:
          "Break photographs out to outset or full-bleed widths, assemble triptychs, and resolve live Open Graph and video cards.",
    ),
    BylineHighlight(
      iconSvg:
          '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="4" width="18" height="16" rx="2"/><line x1="7" y1="9" x2="11" y2="9"/><line x1="7" y1="13" x2="11" y2="13"/><line x1="7" y1="17" x2="10" y2="17"/><path d="M14 12.5l1.8 1.8L19 10.5"/></svg>',
      title: "Built-in copy desk safeguards",
      body:
          "Flag unfinished facts with newsroom TK reminders and attach private margin notes for editors without cluttering drafts.",
    ),
    BylineHighlight(
      iconSvg:
          '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg>',
      title: "Daylight and dusk reading modes",
      body:
          "Move between crisp light editorial paper and calibrated charcoal dark mode with consistent contrast across every block.",
    ),
    BylineHighlight(
      iconSvg:
          '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polygon points="13 2 3 14 12 14 11 22 21 10 12 10 13 2"/></svg>',
      title: "Fluid, native-grade editing",
      body:
          "Built with Flutter and Super Editor for responsive typing, custom document layout without WebViews, and crisp rendering everywhere.",
    ),
  ];

  static const developerResources = <BylineDeveloperResource>[
    BylineDeveloperResource(
      title: "Explore on GitHub",
      description:
          "Inspect the Super Editor source, custom document nodes, edit reactions, and complete clone implementations.",
      url: "https://github.com/superlistapp/super_editor",
    ),
    BylineDeveloperResource(
      title: "Install from pub.dev",
      description:
          "Add super_editor to your Flutter workspace and compose rich, bespoke writing experiences.",
      url: "https://pub.dev/packages/super_editor",
    ),
    BylineDeveloperResource(
      title: "Join the Discord",
      description:
          "Trade architecture notes, ask layout questions, and connect with teams building Flutter editors.",
      url: "https://discord.gg/8hna2VD32s",
    ),
  ];
}
