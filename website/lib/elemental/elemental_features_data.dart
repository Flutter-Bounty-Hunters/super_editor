/// A single looping feature demo showcased on the Elemental page.
class ElementalFeature {
  const ElementalFeature({
    required this.id,
    required this.title,
    required this.description,
    required this.videoPath,
    required this.videoWidth,
    required this.videoHeight,
    required this.bullets,
  });

  final String id;
  final String title;
  final String description;
  final String videoPath;
  final int videoWidth;
  final int videoHeight;
  final List<String> bullets;

  double get aspectRatio => videoWidth / videoHeight;
}

/// Logical chapter grouping for Elemental's recorded feature demos.
class ElementalChapter {
  const ElementalChapter({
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
  final List<ElementalFeature> features;
}

/// Top-level product pillar shown beneath the hero window.
class ElementalPillar {
  const ElementalPillar({
    required this.iconSvg,
    required this.title,
    required this.description,
  });

  final String iconSvg;
  final String title;
  final String description;
}

/// User-facing highlight item in the "Why Elemental" grid.
class ElementalHighlight {
  const ElementalHighlight({
    required this.iconSvg,
    required this.title,
    required this.description,
  });

  final String iconSvg;
  final String title;
  final String description;
}

/// Complete catalog of Elemental's 9 verified demo clips and product messaging.
abstract final class ElementalCatalog {
  static const heroWindowImageAsset = "/images/elemental_hero_window.png";
  static const double heroAspectRatio = 1200.0 / 760.0;

  static const checkCircleIconSvg =
      '<svg viewBox="0 0 24 24" width="16" height="16" fill="currentColor" aria-hidden="true"> '
      '<path d="M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm-1.29 14.29a1 1 0 0 1-1.42 0l-3.29-3.3a1 1 0 1 1 1.42-1.41L10 14.17l6.59-6.59a1 1 0 1 1 1.41 1.42l-7.29 7.29z"/> '
      "</svg>";

  static const arrowDownIconSvg =
      '<svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
      '<path d="M12 5v14M6 13l6 6 6-6"/> '
      "</svg>";

  static const arrowOutwardIconSvg =
      '<svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
      '<path d="M7 17L17 7M9 7h8v8"/> '
      "</svg>";

  static const pillars = <ElementalPillar>[
    ElementalPillar(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
          '<circle cx="12" cy="12" r="4"/> '
          '<path d="M16 8v5a3 3 0 0 0 6 0v-1a10 10 0 1 0-3.92 7.94"/> '
          "</svg>",
      title: "Context-first prompting",
      description:
          "Pull workspace files, project rules, and structured workflows directly into your prompt without breaking flow.",
    ),
    ElementalPillar(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
          '<rect x="4" y="3" width="16" height="18" rx="2"/> '
          '<path d="M8 8h8M8 12h8M8 16h5"/> '
          "</svg>",
      title: "Editable living plans",
      description:
          "Inspect, comment on, and edit rich Markdown plans side by side before a single line of production code changes.",
    ),
    ElementalPillar(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
          '<path d="M14 2H8a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h8a2 2 0 0 0 2-2V6z"/> '
          '<path d="M14 2v4h4M12 8v4M10 10h4M10 14h4"/> '
          '<path d="M4 8v11a2 2 0 0 0 2 2h9"/> '
          "</svg>",
      title: "Verifiable diff reviews",
      description:
          "Expand hidden context lines and attach precise line-level feedback directly inside the review diff.",
    ),
  ];

  static const chapters = <ElementalChapter>[
    ElementalChapter(
      id: "prompting",
      number: "01",
      shortTitle: "Prompting",
      title: "Prompt with precision context",
      subtitle:
          "Reference files, trigger reusable workflows, and track every agent step directly from the composer.",
      features: [
        ElementalFeature(
          id: "at-mentions",
          title: "Inline @ mentions and context chips",
          description:
              "Type @ anywhere in the composer to filter workspace files and project rules, then insert structured context chips inline as you write.",
          videoPath: "/videos/elemental/01_at_mention_autocomplete.mp4",
          videoWidth: 900,
          videoHeight: 600,
          bullets: [
            "Live fuzzy filtering across files, rules, and plugins",
            "Atomic inline chips with effortless backspace removal",
          ],
        ),
        ElementalFeature(
          id: "slash-commands",
          title: "Slash commands and agent workflows",
          description:
              "Invoke structured modes like /\u2060plan, /\u2060goal, or /\u2060grill-me from an instant keyboard menu that turns commands into clean inline prompt tokens.",
          videoPath: "/videos/elemental/02_slash_commands.mp4",
          videoWidth: 900,
          videoHeight: 600,
          bullets: [
            "Keyboard-navigable command palette anchored to your caret",
            "Instant filtering by workflow name or intent",
          ],
        ),
        ElementalFeature(
          id: "work-steps",
          title: "Prompt submission and live work steps",
          description:
              "Send rich multi-token prompts and follow transparent progress summaries, expandable step logs, and linked artifact cards in the stream.",
          videoPath: "/videos/elemental/03_prompt_submission_and_work_steps.mp4",
          videoWidth: 900,
          videoHeight: 600,
          bullets: [
            "Preserves command and file chips inside sent turns",
            "Collapsible step-by-step execution traces on demand",
          ],
        ),
      ],
    ),
    ElementalChapter(
      id: "controls",
      number: "02",
      shortTitle: "Controls",
      title: "Tune every run on the fly",
      subtitle:
          "Dial in model reasoning, safety policies, and quoted context without leaving the active conversation.",
      features: [
        ElementalFeature(
          id: "model-effort",
          title: "Model and reasoning effort selector",
          description:
              "Switch models and adjust reasoning depth between Low, Medium, and High from a compact popover anchored right inside the composer bar.",
          videoPath: "/videos/elemental/04_model_and_effort_selector.mp4",
          videoWidth: 900,
          videoHeight: 600,
          bullets: [
            "Fast model switching per conversation turn",
            "Segmented reasoning-effort control built into the picker",
          ],
        ),
        ElementalFeature(
          id: "permissions",
          title: "Agent permissions and safety controls",
          description:
              "Choose how much autonomy each session gets—from explicit command approvals to frictionless autonomous execution—in a single click.",
          videoPath: "/videos/elemental/05_permissions_picker.mp4",
          videoWidth: 900,
          videoHeight: 600,
          bullets: [
            "Clear safety posture summaries before switching modes",
            "Always-visible status badge in the composer toolbar",
          ],
        ),
        ElementalFeature(
          id: "quote-selection",
          title: "Quote any selection into the composer",
          description:
              "Highlight any passage in an artifact or conversation turn and click Quote to dock a scoped reference card directly above your next prompt.",
          videoPath: "/videos/elemental/06_quote_selection_to_composer.mp4",
          videoWidth: 900,
          videoHeight: 600,
          bullets: [
            "Floating selection popover appears right over highlighted text",
            "Docked quote chip sends focused context with your reply",
          ],
        ),
      ],
    ),
    ElementalChapter(
      id: "artifacts-review",
      number: "03",
      shortTitle: "Review",
      title: "Shape plans and audit every diff",
      subtitle:
          "Collaborate directly on living Markdown plans and leave line-anchored review notes on changed code.",
      features: [
        ElementalFeature(
          id: "artifact-comments",
          title: "Inline artifact comments and batched feedback",
          description:
              "Select a sentence in any plan, attach a review note inline, inspect queued comments from the docked composer badge, and proceed in one step.",
          videoPath: "/videos/elemental/07_inline_artifact_comments.mp4",
          videoWidth: 900,
          videoHeight: 600,
          bullets: [
            "Anchored highlight spans keep comments tied to exact text",
            "Batch multiple notes before sending your revision",
          ],
        ),
        ElementalFeature(
          id: "markdown-editing",
          title: "Live Markdown artifact editing",
          description:
              "Click straight into an artifact to edit headings, checklists, inline formatting, callout alerts, and code blocks with real-time styling.",
          videoPath: "/videos/elemental/08_artifact_markdown_editing.mp4",
          videoWidth: 900,
          videoHeight: 600,
          bullets: [
            "Seamless rich Markdown typing with zero mode switching",
            "Native support for alerts, lists, links, and diff fences",
          ],
        ),
        ElementalFeature(
          id: "review-changes",
          title: "Review changes and line-level diff comments",
          description:
              "Inspect modified files, expand collapsed context lines, pin comments directly below specific diff lines, and submit changes with confidence.",
          videoPath: "/videos/elemental/09_review_changes_diff_comments.mp4",
          videoWidth: 900,
          videoHeight: 600,
          bullets: [
            "One-click hunk expansion reveals hidden surrounding code",
            "Line-anchored review cards sync straight to the composer",
          ],
        ),
      ],
    ),
  ];

  static const highlights = <ElementalHighlight>[
    ElementalHighlight(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="19" height="19" fill="currentColor" aria-hidden="true"> '
          '<path d="M10.67 21c-.35 0-.62-.31-.57-.66L11 14H7.5c-.88 0-.33-.75-.31-.78 1.26-2.23 3.15-5.53 5.65-9.93a.62.62 0 0 1 .54-.29c.35 0 .62.31.57.66L13.01 10h3.51c.4 0 .62.19.4.66-3.29 5.74-5.2 9.09-5.75 10.05a.6.6 0 0 1-.5.29z"/> '
          "</svg>",
      title: "Native desktop responsiveness",
      description:
          "Built with Flutter and Super Editor for custom document layout—crisp typography, smooth scrolling, and no WebViews.",
    ),
    ElementalHighlight(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="19" height="19" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
          '<path d="M18 3a3 3 0 0 0-3 3v12a3 3 0 0 0 3 3 3 3 0 0 0 3-3 3 3 0 0 0-3-3H6a3 3 0 0 0-3 3 3 3 0 0 0 3 3 3 3 0 0 0 3-3V6a3 3 0 0 0-3-3 3 3 0 0 0-3 3 3 3 0 0 0 3 3h12a3 3 0 0 0 3-3 3 3 0 0 0-3-3z"/> '
          "</svg>",
      title: "Keyboard-first composition",
      description:
          "Trigger @ mentions, slash workflows, model controls, and quote replies without taking your hands off the home row.",
    ),
    ElementalHighlight(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="19" height="19" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
          '<rect x="3" y="4" width="6" height="5" rx="1"/> '
          '<rect x="15" y="4" width="6" height="5" rx="1"/> '
          '<rect x="15" y="15" width="6" height="5" rx="1"/> '
          '<path d="M9 6.5h6M12 6.5v11h3"/> '
          "</svg>",
      title: "Transparent execution steps",
      description:
          "Inspect every file read, command run, and drafted plan in collapsible work steps alongside the conversation.",
    ),
    ElementalHighlight(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="19" height="19" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
          '<path d="M4 6h12M4 10h12M4 14h8"/> '
          '<path d="M14.5 19.5l5-5a1.5 1.5 0 0 0-2.12-2.12l-5 5V19.5h2.12z"/> '
          "</svg>",
      title: "Living Markdown artifacts",
      description:
          "Review and edit plans, walkthroughs, callouts, and diffs in place while keeping inline review threads intact.",
    ),
    ElementalHighlight(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="19" height="19" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
          '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/> '
          '<path d="M9 12l2 2 4-4"/> '
          "</svg>",
      title: "Granular session safety",
      description:
          "Switch approval policies and reasoning effort per conversation so exploratory runs and production edits stay safe.",
    ),
    ElementalHighlight(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="19" height="19" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
          '<path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/> '
          '<path d="M8 10h8M8 13.5h5"/> '
          "</svg>",
      title: "Line-accurate diff reviews",
      description:
          "Expand unchanged context lines and attach targeted notes directly to changed code before committing.",
    ),
  ];
}
