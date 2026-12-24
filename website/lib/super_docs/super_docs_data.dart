/// A single looping feature showcase clip inside a [SuperDocsFeatureChapter].
class SuperDocsFeatureDemo {
  const SuperDocsFeatureDemo({
    required this.id,
    required this.title,
    required this.description,
    required this.videoUrl,
    required this.videoWidth,
    required this.videoHeight,
    required this.bullets,
  });

  final String id;
  final String title;
  final String description;
  final String videoUrl;
  final int videoWidth;
  final int videoHeight;
  final List<String> bullets;

  double get aspectRatio => videoWidth / videoHeight;
}

/// Logical narrative chapter grouping related Super Docs feature demos.
class SuperDocsFeatureChapter {
  const SuperDocsFeatureChapter({
    required this.id,
    required this.number,
    required this.shortLabel,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.features,
  });

  final String id;
  final String number;
  final String shortLabel;
  final String eyebrow;
  final String title;
  final String subtitle;
  final List<SuperDocsFeatureDemo> features;
}

/// High-level value pillar displayed beneath the Super Docs hero.
class SuperDocsPillar {
  const SuperDocsPillar({
    required this.iconSvg,
    required this.title,
    required this.description,
  });

  final String iconSvg;
  final String title;
  final String description;
}

/// Highlight item displayed in the "Why Super Docs" capability grid.
class SuperDocsHighlight {
  const SuperDocsHighlight({
    required this.iconSvg,
    required this.title,
    required this.description,
  });

  final String iconSvg;
  final String title;
  final String description;
}

/// Community & open-source resource card in the bottom Super Editor spotlight.
class SuperDocsCommunityCard {
  const SuperDocsCommunityCard({
    required this.iconSvg,
    required this.title,
    required this.description,
    required this.cta,
    required this.url,
  });

  final String iconSvg;
  final String title;
  final String description;
  final String cta;
  final String url;
}

/// Complete product catalog for the Super Docs showcase webpage, backing all
/// 16 recorded feature demo videos with exact probed native aspect ratios.
abstract final class SuperDocsCatalog {
  static const heroImageUrl = "/images/super_docs_hero_window.png";
  static const double heroAspectRatio = 2400.0 / 1520.0;

  static const pillars = <SuperDocsPillar>[
    SuperDocsPillar(
      iconSvg:
          '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 6h12M4 10h12M4 14h8"/><path d="M14.5 18.5l5-5a1.5 1.5 0 0 0-2.12-2.12l-5 5-.68 2.8 2.8-.68z"/></svg>',
      title: "Write at the speed of thought",
      description:
          "Use live Markdown shortcuts, collapsible headings, interactive checklists, and precision ruler indents without breaking flow.",
    ),
    SuperDocsPillar(
      iconSvg:
          '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="3" width="8" height="18" rx="2"/><rect x="14" y="3" width="7" height="8" rx="2"/><rect x="14" y="14" width="7" height="7" rx="2"/></svg>',
      title: "Turn pages into a smart canvas",
      description:
          "Type @ to drop People, Date, Status Dropdown, and Voting chips inline—or insert structured tables, building blocks, and code blocks.",
    ),
    SuperDocsPillar(
      iconSvg:
          '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 15a2 2 0 0 1-2 2H8l-4 4V6a2 2 0 0 1 2-2h13a2 2 0 0 1 2 2z"/><path d="M8 9h8M8 13h5"/></svg>',
      title: "Review and organize effortlessly",
      description:
          "Switch to Suggesting mode for tracked edits, anchor comment threads with emoji reactions, and structure specs across nested tabs.",
    ),
  ];

  static const chapters = <SuperDocsFeatureChapter>[
    SuperDocsFeatureChapter(
      id: "writing",
      number: "01",
      shortLabel: "Writing & Structure",
      eyebrow: "CHAPTER 01 — WRITING & STRUCTURE",
      title: "From rough notes to structured drafts",
      subtitle:
          "Draft naturally with automatic Markdown detection, crisp heading hierarchy, nested lists, checklists, and distraction-free Pageless folding.",
      features: [
        SuperDocsFeatureDemo(
          id: "markdown-inline",
          title: "Live Markdown inline formatting",
          description:
              "Keep your hands on the keyboard while typing. Super Docs automatically converts bold, italic, strikethrough, and inline code syntax the moment you close a delimiter.",
          videoUrl: "/videos/super_docs/01_markdown_inline_formatting.mp4",
          videoWidth: 900,
          videoHeight: 432,
          bullets: [
            "Auto-formats **bold**, *italic*, and ~~strikethrough~~ inline",
            "Renders crisp monospace pills as you close backtick spans",
            "Toggle automatic Markdown detection anytime from the title bar",
          ],
        ),
        SuperDocsFeatureDemo(
          id: "headings-and-styles",
          title: "Headings & text styles",
          description:
              "Shape long documents in seconds using # Markdown triggers or the toolbar style picker. Every heading stays cleanly proportioned and feeds directly into your outline.",
          videoUrl: "/videos/super_docs/02_headings_and_styles.mp4",
          videoWidth: 900,
          videoHeight: 436,
          bullets: [
            "Instant Title, Subtitle, and Heading 1–3 typographic scale",
            "Type #, ##, or ### followed by space to promote any line",
            "Live style picker mirrors the active paragraph automatically",
          ],
        ),
        SuperDocsFeatureDemo(
          id: "lists-and-nesting",
          title: "Bulleted & numbered lists",
          description:
              "Outline plans and multi-level hierarchies effortlessly. Start a list with a hyphen or number, then indent and outdent with Tab and Shift+Tab.",
          videoUrl: "/videos/super_docs/03_lists_and_nesting.mp4",
          videoWidth: 900,
          videoHeight: 560,
          bullets: [
            "Distinct bullet and numbering markers across nesting depths",
            "Automatic renumbering when inserting or promoting items",
            "Clean double-Enter exit straight back to normal paragraphs",
          ],
        ),
        SuperDocsFeatureDemo(
          id: "interactive-checklists",
          title: "Interactive checklists",
          description:
              "Track launch milestones and meeting follow-ups right inside your document. Check off completed tasks for instant strikethrough and muted styling.",
          videoUrl: "/videos/super_docs/04_interactive_checklists.mp4",
          videoWidth: 900,
          videoHeight: 400,
          bullets: [
            "Start checklists with [] or the toolbar checklist toggle",
            "One-click completion dims and strikes through finished items",
            "Supports multi-level subtask indentation with Tab",
          ],
        ),
        SuperDocsFeatureDemo(
          id: "pageless-collapsible",
          title: "Pageless mode & collapsible headings",
          description:
              "Switch from traditional US Letter sheets to an edge-to-edge Pageless canvas with cover banners and expandable headings that keep long briefs scannable.",
          videoUrl: "/videos/super_docs/05_pageless_collapsible_headings.mp4",
          videoWidth: 900,
          videoHeight: 690,
          bullets: [
            "Seamless switch between Paged sheets and full-bleed Pageless layout",
            "Fold or expand entire sections with margin chevrons",
            "Ideal for dense architecture docs, wide tables, and living specs",
          ],
        ),
      ],
    ),
    SuperDocsFeatureChapter(
      id: "formatting",
      number: "02",
      shortLabel: "Formatting & Blocks",
      eyebrow: "CHAPTER 02 — FORMATTING & BLOCKS",
      title: "Precision typography, tables, and code",
      subtitle:
          "Fine-tune visual polish with a full Material 3 toolbar, draggable margin rulers, structured tables, and syntax-highlighted code blocks.",
      features: [
        SuperDocsFeatureDemo(
          id: "toolbar-colors",
          title: "Toolbar typography & color palettes",
          description:
              "Apply bold, italic, underline, font families, exact point sizes, text color, and highlighter washes from a responsive pill toolbar built for rapid editing.",
          videoUrl: "/videos/super_docs/06_toolbar_text_and_color_formatting.mp4",
          videoWidth: 900,
          videoHeight: 404,
          bullets: [
            "Curated text color and highlight swatch grids with instant preview",
            "Font family, size stepper, alignment, and line-spacing controls",
            "One-click Clear Formatting resets mixed pasted spans cleanly",
          ],
        ),
        SuperDocsFeatureDemo(
          id: "horizontal-ruler",
          title: "Draggable horizontal ruler & indents",
          description:
              "Dial in editorial margins and hanging indents visually. Drag first-line, left, and right indent handles along the ruler with live vertical alignment guides.",
          videoUrl: "/videos/super_docs/07_horizontal_ruler_indents.mp4",
          videoWidth: 900,
          videoHeight: 380,
          bullets: [
            "Independent first-line, left-indent, and right-indent handles",
            "Crisp vertical guide lines appear during drag for exact alignment",
            "Updates active paragraph geometry in real time as you slide",
          ],
        ),
        SuperDocsFeatureDemo(
          id: "tables-and-properties",
          title: "Tables & properties sidebar",
          description:
              "Organize schedules, comparisons, and decision matrices inside clean multi-cell tables with contextual row/column controls and a docked Table Properties sidebar.",
          videoUrl: "/videos/super_docs/10_tables_and_properties.mp4",
          videoWidth: 900,
          videoHeight: 500,
          bullets: [
            "Interactive grid picker inserts custom-sized tables anywhere",
            "Customize cell background fills, borders, and alignment live",
            "Smooth Tab navigation between cells for rapid data entry",
          ],
        ),
        SuperDocsFeatureDemo(
          id: "code-blocks",
          title: "Syntax-highlighted code blocks",
          description:
              "Embed readable engineering snippets directly inside technical specs. Switch languages with the built-in dropdown for clean syntax tinting and monospace formatting.",
          videoUrl: "/videos/super_docs/11_code_blocks.mp4",
          videoWidth: 900,
          videoHeight: 490,
          bullets: [
            "Fenced triple-backtick trigger or Insert menu code blocks",
            "Language selector supports Dart, TypeScript, Python, JSON, and more",
            "Soft slate container separates code cleanly from surrounding prose",
          ],
        ),
      ],
    ),
    SuperDocsFeatureChapter(
      id: "smart-canvas",
      number: "03",
      shortLabel: "Smart Canvas",
      eyebrow: "CHAPTER 03 — SMART CANVAS & LINKS",
      title: "Interactive chips, blocks, and rich links",
      subtitle:
          "Bring structured context directly into your sentences with the @ menu, ready-made building blocks, and inline link preview cards.",
      features: [
        SuperDocsFeatureDemo(
          id: "at-menu-smart-chips",
          title: "The @ menu & Smart Chips",
          description:
              "Type @ anywhere in a paragraph to summon a filterable menu of People, Dates, interactive Status Dropdowns, Files, and Voting chips that behave like native text.",
          videoUrl: "/videos/super_docs/08_at_menu_and_smart_chips.mp4",
          videoWidth: 900,
          videoHeight: 578,
          bullets: [
            "Keyboard-filterable @ popover groups People, Chips, and Blocks",
            "Click Status Dropdown chips inline to cycle project states",
            "Atomic chips wrap naturally alongside surrounding text",
          ],
        ),
        SuperDocsFeatureDemo(
          id: "building-blocks",
          title: "Building blocks & quick-insert",
          description:
              "Kick off structured documents from blank pages in a single tap. Drop pre-formatted Meeting Notes, Email Drafts, Product Roadmaps, or Decision Logs immediately.",
          videoUrl: "/videos/super_docs/09_building_blocks_quick_insert.mp4",
          videoWidth: 900,
          videoHeight: 488,
          bullets: [
            "One-click quick-insert chips appear cleanly on blank documents",
            "Populates structured tables, owners, dates, and status pills",
            "Fully editable blocks adapt to your team's existing workflow",
          ],
        ),
        SuperDocsFeatureDemo(
          id: "hyperlinks-popover",
          title: "Hyperlink popover & preview cards",
          description:
              "Attach URLs cleanly with Cmd/Ctrl+K or the toolbar button. Clicking any linked phrase reveals an inline preview card with quick copy, edit, and unlink actions.",
          videoUrl: "/videos/super_docs/12_hyperlinks_popover_and_preview.mp4",
          videoWidth: 900,
          videoHeight: 490,
          bullets: [
            "Dedicated link editor supports custom display text and URL",
            "Compact preview card surfaces destination, copy, edit, and unlink",
            "Styled inline links stay crisp across paragraphs and lists",
          ],
        ),
      ],
    ),
    SuperDocsFeatureChapter(
      id: "collaboration",
      number: "04",
      shortLabel: "Review & Tabs",
      eyebrow: "CHAPTER 04 — COLLABORATION & NAVIGATION",
      title: "Review together, stay organized at scale",
      subtitle:
          "Discuss specific passages inline, propose tracked revisions, organize multi-tab projects, and jump to any phrase with instant Find & Replace.",
      features: [
        SuperDocsFeatureDemo(
          id: "inline-comments",
          title: "Inline comments & emoji reactions",
          description:
              "Highlight any sentence to open a focused comment thread right alongside your text. Reply inline, add quick emoji reactions, or resolve discussions in a click.",
          videoUrl: "/videos/super_docs/13_inline_comments_and_reactions.mp4",
          videoWidth: 900,
          videoHeight: 490,
          bullets: [
            "Soft amber highlights tie every discussion to its exact passage",
            "Interactive emoji reaction pills and threaded replies",
            "Docked comments sidebar filters open and resolved feedback",
          ],
        ),
        SuperDocsFeatureDemo(
          id: "suggesting-mode",
          title: "Suggesting mode & tracked edits",
          description:
              "Switch cleanly from Editing to Suggesting mode so every insertion and deletion is tracked visually in green—ready for reviewers to accept or reject individually.",
          videoUrl: "/videos/super_docs/14_suggesting_mode.mp4",
          videoWidth: 900,
          videoHeight: 474,
          bullets: [
            "Color-coded insertions and strikethrough deletions inline",
            "Dedicated review cards summarize each proposed change",
            "One-click Accept merges cleanly; Reject restores the original text",
          ],
        ),
        SuperDocsFeatureDemo(
          id: "document-tabs-outline",
          title: "Document tabs, subtabs & outline",
          description:
              "Keep sprawling launches inside a single workspace. Group briefs, timelines, and specs into nested document tabs with an auto-updating outline right underneath.",
          videoUrl: "/videos/super_docs/15_document_tabs_and_outline.mp4",
          videoWidth: 900,
          videoHeight: 490,
          bullets: [
            "Create, rename, nest, and switch between multi-level tabs",
            "Live heading outline updates automatically as you edit",
            "Each tab preserves its own document content and scroll state",
          ],
        ),
        SuperDocsFeatureDemo(
          id: "find-and-replace",
          title: "Find & Replace across your draft",
          description:
              "Locate repeated terms in an instant with live match counts, yellow occurrence highlights, active orange focus markers, and one-click Replace or Replace All.",
          videoUrl: "/videos/super_docs/16_find_and_replace.mp4",
          videoWidth: 900,
          videoHeight: 396,
          bullets: [
            "Floating Find & Replace bar with Match Case toggle",
            "Step forward and backward across highlighted document matches",
            "Replace individual matches or update the entire draft at once",
          ],
        ),
      ],
    ),
  ];

  static const highlights = <SuperDocsHighlight>[
    SuperDocsHighlight(
      iconSvg:
          '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="4" y="3" width="16" height="18" rx="2"/><line x1="8" y1="8" x2="16" y2="8"/><line x1="8" y1="12" x2="16" y2="12"/><line x1="8" y1="16" x2="13" y2="16"/></svg>',
      title: "Paged & Pageless freedom",
      description:
          "Move seamlessly between print-accurate US Letter sheets with draggable ruler margins and wide Pageless views with cover banners.",
    ),
    SuperDocsHighlight(
      iconSvg:
          '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M18 3a3 3 0 0 0-3 3v12a3 3 0 0 0 3 3 3 3 0 0 0 3-3 3 3 0 0 0-3-3H6a3 3 0 0 0-3 3 3 3 0 0 0 3 3 3 3 0 0 0 3-3V6a3 3 0 0 0-3-3 3 3 0 0 0-3 3 3 3 0 0 0 3 3h12a3 3 0 0 0 3-3 3 3 0 0 0-3-3z"/></svg>',
      title: "Keyboard-first velocity",
      description:
          "Trigger inline Markdown, @ menus, list nesting, hyperlinks, and Find & Replace without lifting your hands from the keyboard.",
    ),
    SuperDocsHighlight(
      iconSvg:
          '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><path d="M17.5 14v7M14 17.5h7"/></svg>',
      title: "Structured living documents",
      description:
          "Drop interactive status dropdowns, people mentions, dates, tables, building blocks, and syntax-highlighted code right into prose.",
    ),
    SuperDocsHighlight(
      iconSvg:
          '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 15a2 2 0 0 1-2 2H8l-4 4V6a2 2 0 0 1 2-2h13a2 2 0 0 1 2 2z"/><path d="M9 11l2 2 4-4"/></svg>',
      title: "Frictionless team review",
      description:
          "Anchor comment threads with emoji reactions and propose tracked insertions or deletions with one-click accept and reject.",
    ),
    SuperDocsHighlight(
      iconSvg:
          '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="3" width="6" height="6" rx="1.5"/><rect x="15" y="3" width="6" height="6" rx="1.5"/><rect x="15" y="15" width="6" height="6" rx="1.5"/><path d="M9 6h6M12 6v12h3"/></svg>',
      title: "Multi-tab clarity",
      description:
          "Organize briefs, timelines, and research inside nested document tabs paired with a live heading outline.",
    ),
    SuperDocsHighlight(
      iconSvg:
          '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polygon points="12 2 2 7 12 12 22 7 12 2"/><polyline points="2 12 12 17 22 12"/><polyline points="2 17 12 22 22 17"/></svg>',
      title: "Built with Flutter & Super Editor",
      description:
          "Custom document layout with zero WebViews, delivering crisp typography and smooth, responsive editing on every screen.",
    ),
  ];

  static const communityCards = <SuperDocsCommunityCard>[
    SuperDocsCommunityCard(
      iconSvg:
          '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="16 18 22 12 16 6"/><polyline points="8 6 2 12 8 18"/></svg>',
      title: "GitHub Repository",
      description: "Browse the Super Editor source, app clone examples, and release notes.",
      cta: "View on GitHub",
      url: "https://github.com/superlistapp/super_editor",
    ),
    SuperDocsCommunityCard(
      iconSvg:
          '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16Z"/><polyline points="3.29 7 12 12 20.71 7"/><line x1="12" y1="22" x2="12" y2="12"/></svg>',
      title: "pub.dev Package",
      description: "Install super_editor in your Flutter desktop, web, or mobile project.",
      cta: "Open pub.dev",
      url: "https://pub.dev/packages/super_editor",
    ),
    SuperDocsCommunityCard(
      iconSvg:
          '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 15a2 2 0 0 1-2 2H8l-4 4V6a2 2 0 0 1 2-2h13a2 2 0 0 1 2 2z"/><path d="M8 9h8M8 13h5"/></svg>',
      title: "Discord Community",
      description: "Ask questions, share custom editor blocks, and connect with contributors.",
      cta: "Join Discord",
      url: "https://discord.gg/8hna2VD32s",
    ),
  ];
}
