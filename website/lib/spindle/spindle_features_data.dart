import "package:material_ui/material_ui.dart";

/// A single showcase feature demo clip on the Spindle page.
@immutable
class SpindleFeatureDemo {
  const SpindleFeatureDemo({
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

/// A thematic chapter organizing Spindle's 16 recorded feature demos.
@immutable
class SpindleFeatureChapter {
  const SpindleFeatureChapter({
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
  final List<SpindleFeatureDemo> features;
}

/// Value-proposition pillar displayed in the warm-cream proof band below the hero.
@immutable
class SpindlePillar {
  const SpindlePillar({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

/// Highlight item rendered in the `WHY SPINDLE` grid.
@immutable
class SpindleHighlight {
  const SpindleHighlight({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

/// Complete catalog of pillars, 4 feature chapters (16 clips), and product highlights for Spindle.
abstract final class SpindleCatalog {
  static const pillars = <SpindlePillar>[
    SpindlePillar(
      icon: Icons.bolt_rounded,
      title: "Write at the speed of thought",
      description:
          "Type inline markup, hit keyboard shortcuts, or click the formatting bar—everything stays in sync as you draft.",
    ),
    SpindlePillar(
      icon: Icons.hub_rounded,
      title: "Keep context inside the channel",
      description:
          "Drop native tables, code snippets, hex color swatches, and live link previews right where decisions happen.",
    ),
    SpindlePillar(
      icon: Icons.forum_rounded,
      title: "Focused threads, zero clutter",
      description:
          "Spin up side-panel replies, edit sent messages in place, and broadcast critical updates back to the main channel.",
    ),
  ];

  static const chapters = <SpindleFeatureChapter>[
    SpindleFeatureChapter(
      id: "formatting",
      number: "01",
      shortLabel: "Formatting",
      eyebrow: "CHAPTER 01 · RICH FORMATTING",
      title: "Expressive messaging without slowing down",
      subtitle:
          "Every message starts in a crisp rich composer that turns lightweight syntax, headings, lists, and quotes into scannable team updates.",
      features: [
        SpindleFeatureDemo(
          id: "live-mrkdwn",
          title: "Live inline formatting & toolbar sync",
          description:
              "Wrap words in *bold*, _italic_, ~strikethrough~, or `code` to transform them the instant you type the closing delimiter, with active toolbar pills tracking your caret.",
          videoUrl: "videos/spindle/01_live_mrkdwn_formatting.mp4",
          videoWidth: 900,
          videoHeight: 416,
          bullets: [
            "Real-time triggers for bold, italic, strikethrough, and inline code",
            "Active toolbar buttons mirror the formatting under your selection",
            "Multi-line drafting with Shift+Enter before sending",
          ],
        ),
        SpindleFeatureDemo(
          id: "headings-styles",
          title: "Headings & structured text styles",
          description:
              "Turn launch notes and incident recaps into readable updates using Big, Medium, and Small headings paired with underline and keyboard shortcuts.",
          videoUrl: "videos/spindle/02_headings_and_text_styles.mp4",
          videoWidth: 900,
          videoHeight: 512,
          bullets: [
            "Three balanced heading levels selectable from the toolbar or markdown",
            "Clean typographic hierarchy that holds up inside dense channel feeds",
            "Fast keyboard formatting with ⌘B, ⌘I, and ⌘U",
          ],
        ),
        SpindleFeatureDemo(
          id: "lists-nesting",
          title: "Nested bullet & numbered lists",
          description:
              "Draft action plans and rollout checklists with bulleted and ordered lists that indent cleanly with Tab and renumber automatically.",
          videoUrl: "videos/spindle/03_lists_and_nesting.mp4",
          videoWidth: 900,
          videoHeight: 584,
          bullets: [
            "Start lists automatically with - or 1. at the beginning of a line",
            "Multi-level nesting via Tab and outdent via Shift+Tab",
            "Press Enter on an empty item to return cleanly to body text",
          ],
        ),
        SpindleFeatureDemo(
          id: "blockquotes",
          title: "Multi-line blockquotes & callouts",
          description:
              "Highlight customer quotes, decisions, or spec excerpts with left-bordered blockquote rails that span multiple lines seamlessly.",
          videoUrl: "videos/spindle/04_blockquotes.mp4",
          videoWidth: 900,
          videoHeight: 472,
          bullets: [
            "Trigger instantly by typing > followed by a space",
            "Continue across lines naturally or exit with a single empty Enter",
            "Pairs cleanly with inline links, emphasis, and monospace code",
          ],
        ),
      ],
    ),
    SpindleFeatureChapter(
      id: "structured",
      number: "02",
      shortLabel: "Structured",
      eyebrow: "CHAPTER 02 · CODE, LINKS & DATA",
      title: "Share code, tables, and live previews in place",
      subtitle:
          "Skip switching tabs for every spec or release metric. Spindle renders technical blocks, tables, and rich OpenGraph cards directly in the conversation.",
      features: [
        SpindleFeatureDemo(
          id: "code-snippets",
          title: "Syntax-highlighted code blocks & snippets",
          description:
              "Type triple backticks for fenced code blocks with monospace clarity, or open the Code Snippet modal to share titled multi-language files.",
          videoUrl: "videos/spindle/05_code_blocks_and_snippets.mp4",
          videoWidth: 900,
          videoHeight: 630,
          bullets: [
            "Instant ``` fenced blocks with automatic indentation and clean borders",
            "Dedicated snippet cards with language badges and filenames",
            "Sharp crimson inline code pills for commands, flags, and tags",
          ],
        ),
        SpindleFeatureDemo(
          id: "hyperlinks",
          title: "Hyperlinks & instant link editing",
          description:
              "Attach clean titled links via the ⌘⇧U dialog, paste URLs straight onto selected text, or edit destinations without breaking your prose.",
          videoUrl: "videos/spindle/06_hyperlinks.mp4",
          videoWidth: 900,
          videoHeight: 580,
          bullets: [
            "Toolbar and keyboard shortcut modal for custom display text",
            "Auto-detected bare URLs styled consistently across channels",
            "Inline link editing without retyping surrounding sentences",
          ],
        ),
        SpindleFeatureDemo(
          id: "native-tables",
          title: "Native message tables",
          description:
              "Insert structured rows and columns directly into your message with /table or the toolbar—ideal for release trackers, owners, and status matrices.",
          videoUrl: "videos/spindle/11_native_tables.mp4",
          videoWidth: 900,
          videoHeight: 630,
          bullets: [
            "Interactive grid editing with headers, rows, and columns",
            "Renders cleanly inside both the composer preview and sent feed",
            "Eliminates broken ASCII tables and awkward screenshots",
          ],
        ),
        SpindleFeatureDemo(
          id: "link-unfurls",
          title: "Real-time link previews & unfurls",
          description:
              "Drop any URL into a channel and Spindle resolves live OpenGraph titles, descriptions, favicons, and preview artwork directly beneath your message.",
          videoUrl: "videos/spindle/12_link_unfurls.mp4",
          videoWidth: 900,
          videoHeight: 664,
          bullets: [
            "Live metadata resolution with crisp accent-bordered preview cards",
            "Displays site favicons, titles, summaries, and rich thumbnails",
            "Dismiss or collapse previews anytime to keep feeds compact",
          ],
        ),
      ],
    ),
    SpindleFeatureChapter(
      id: "mentions",
      number: "03",
      shortLabel: "Mentions & /",
      eyebrow: "CHAPTER 03 · MENTIONS, EMOJI & COMMANDS",
      title: "Connect people, channels, and actions from the keyboard",
      subtitle:
          "Reach the right teammate, cross-reference another channel, pick an emoji, or trigger workspace actions without lifting your hands.",
      features: [
        SpindleFeatureDemo(
          id: "mentions-autocomplete",
          title: "People & group mention autocomplete",
          description:
              "Type @ to filter teammates, presence indicators, and channel-wide alerts like @here and @channel with keyboard navigation.",
          videoUrl: "videos/spindle/07_mentions_autocomplete.mp4",
          videoWidth: 900,
          videoHeight: 644,
          bullets: [
            "Live fuzzy filtering across names, handles, and broadcast groups",
            "Arrow-key selection and instant Enter or Tab completion",
            "Renders as crisp interactive mention pills in the feed",
          ],
        ),
        SpindleFeatureDemo(
          id: "channel-mentions",
          title: "Instant channel cross-references",
          description:
              "Type # to search public and private channels, inserting clickable channel pills that jump teammates straight to related discussions.",
          videoUrl: "videos/spindle/08_channel_mentions.mp4",
          videoWidth: 900,
          videoHeight: 582,
          bullets: [
            "Autocomplete popover displays channel icons and live topics",
            "Zero manual copy-pasting of channel names or links",
            "Keeps cross-functional workstreams tightly linked together",
          ],
        ),
        SpindleFeatureDemo(
          id: "emoji-picker",
          title: "Emoji shortcodes & visual picker",
          description:
              "Type :shortcode: hints like :rocket: for instant inline completion, or open the categorized emoji picker to add reactions and tone.",
          videoUrl: "videos/spindle/09_emoji_autocomplete_and_picker.mp4",
          videoWidth: 900,
          videoHeight: 642,
          bullets: [
            "Instant :shortcode: autocomplete with highlighted query matches",
            "Browseable emoji popover organized by category and search",
            "Full-color rendering across both the composer and message pills",
          ],
        ),
        SpindleFeatureDemo(
          id: "slash-commands",
          title: "Built-in slash commands",
          description:
              "Start any message with / to trigger fast workspace actions—from /shrug and /topic updates to /status, /table, and /markup.",
          videoUrl: "videos/spindle/10_slash_commands.mp4",
          videoWidth: 900,
          videoHeight: 604,
          bullets: [
            "Discoverable command palette with argument hints and descriptions",
            "Execute channel actions directly from the main composer",
            "Keyboard-first flow with zero modal hunting",
          ],
        ),
      ],
    ),
    SpindleFeatureChapter(
      id: "workflows",
      number: "04",
      shortLabel: "Workflows",
      eyebrow: "CHAPTER 04 · SWATCHES, THREADS & MODES",
      title: "Built for real team workflows from draft to thread",
      subtitle:
          "Design reviews, quick typo fixes, threaded deep-dives, and power-user markup preferences all work right out of the box.",
      features: [
        SpindleFeatureDemo(
          id: "hex-swatches",
          title: "Inline hex color swatches",
          description:
              "Mention any 6-digit hex color like #4F46E5 or #007A5A and Spindle automatically paints a crisp live color chip right next to the code.",
          videoUrl: "videos/spindle/13_hex_color_swatches.mp4",
          videoWidth: 900,
          videoHeight: 630,
          bullets: [
            "Automatic inline swatch detection in both composer and message feed",
            "Subtle contrast borders keep light cream and white swatches legible",
            "Ideal for design reviews, token handoffs, and brand QA",
          ],
        ),
        SpindleFeatureDemo(
          id: "inline-editing",
          title: "In-place inline message editing",
          description:
              "Fix a typo or add missing details right where the message lives—complete with full rich formatting, Cancel/Save controls, and an (edited) badge.",
          videoUrl: "videos/spindle/14_inline_message_editing.mp4",
          videoWidth: 900,
          videoHeight: 636,
          bullets: [
            "Open inline edit from the hover action menu or Up Arrow shortcut",
            "Reuses the full rich composer with toolbar and formatting triggers",
            "Press Escape to cancel or Enter to save changes immediately",
          ],
        ),
        SpindleFeatureDemo(
          id: "threads-broadcast",
          title: "Threads & channel broadcast",
          description:
              "Keep side discussions organized in the right-hand Thread panel, and check Also send to channel whenever a resolution deserves wider visibility.",
          videoUrl: "videos/spindle/15_threads_and_channel_broadcast.mp4",
          videoWidth: 900,
          videoHeight: 540,
          bullets: [
            "Dedicated right-side thread panel with independent rich composer",
            "Live reply count summaries and participant avatars in the feed",
            "One-click broadcast posts crucial thread answers back to the channel",
          ],
        ),
        SpindleFeatureDemo(
          id: "markup-mode",
          title: "Raw markup mode preference",
          description:
              "Prefer seeing literal asterisks, backticks, and markdown characters until you hit Send? Toggle Format messages with markup via ⌘, Preferences or /markup.",
          videoUrl: "videos/spindle/16_markup_mode.mp4",
          videoWidth: 900,
          videoHeight: 642,
          bullets: [
            "Switch seamlessly between live WYSIWYG and literal markup drafting",
            "Syntax converts into rich formatted messages automatically on send",
            "Accessible from Preferences (⌘,) or the /markup slash command",
          ],
        ),
      ],
    ),
  ];

  static const highlights = <SpindleHighlight>[
    SpindleHighlight(
      icon: Icons.auto_fix_high_rounded,
      title: "Live formatting or raw markup",
      description:
          "Draft with instant rich styles or toggle literal markup mode whenever you want direct control over syntax.",
    ),
    SpindleHighlight(
      icon: Icons.table_chart_rounded,
      title: "Tables, code & color tokens",
      description:
          "Native message tables, syntax-aware code snippets, and live hex swatches keep technical discussions readable.",
    ),
    SpindleHighlight(
      icon: Icons.alternate_email_rounded,
      title: "Keyboard-first autocomplete",
      description:
          "Mention people with @, link channels with #, insert emoji with :, and run commands with / without leaving the keyboard.",
    ),
    SpindleHighlight(
      icon: Icons.link_rounded,
      title: "Live OpenGraph unfurls",
      description:
          "Shared URLs resolve real titles, descriptions, favicons, and imagery straight into compact preview cards.",
    ),
    SpindleHighlight(
      icon: Icons.edit_note_rounded,
      title: "In-place edits & threads",
      description:
          "Edit messages directly in the feed and keep deep follow-ups tidy inside a dedicated thread side panel.",
    ),
    SpindleHighlight(
      icon: Icons.layers_rounded,
      title: "Built with Flutter & Super Editor",
      description:
          "Custom document layout—no WebViews—giving every composer, feed, and thread crisp native responsiveness.",
    ),
  ];
}
