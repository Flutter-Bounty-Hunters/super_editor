/// Immutable marketing content catalog for the Super Editor homepage.
class FlagshipCloneItem {
  const FlagshipCloneItem({
    required this.sourceName,
    required this.cloneName,
    required this.modalityLabel,
    required this.platformsLabel,
    required this.description,
    required this.route,
    required this.videoUrl,
    required this.videoAspectRatio,
    required this.videoAlt,
    this.isMobileClip = false,
    this.isDarkClip = false,
  });

  final String sourceName;
  final String cloneName;
  final String modalityLabel;
  final String platformsLabel;
  final String description;
  final String route;
  final String videoUrl;
  final double videoAspectRatio;
  final String videoAlt;
  final bool isMobileClip;
  final bool isDarkClip;

  String get displayTitle => "$sourceName ($cloneName)";
}

class SecondaryCloneItem {
  const SecondaryCloneItem({
    required this.sourceName,
    required this.cloneName,
    required this.category,
    required this.route,
    required this.imageSrc,
    required this.imageAlt,
  });

  final String sourceName;
  final String cloneName;
  final String category;
  final String route;
  final String imageSrc;
  final String imageAlt;

  String get displayTitle => "$sourceName ($cloneName)";
}

class SocialProofCompany {
  const SocialProofCompany({
    required this.name,
    required this.category,
    required this.description,
    required this.url,
    required this.displayUrl,
    required this.logoSrc,
    required this.logoAlt,
  });

  final String name;
  final String category;
  final String description;
  final String url;
  final String displayUrl;
  final String logoSrc;
  final String logoAlt;
}

class SocialProofMetric {
  const SocialProofMetric({
    required this.id,
    required this.value,
    required this.label,
    required this.detail,
    required this.url,
  });

  final String id;
  final String value;
  final String label;
  final String detail;
  final String url;
}

class SponsorTierItem {
  const SponsorTierItem({
    required this.amount,
    required this.cadence,
    required this.label,
    required this.url,
  });

  final String amount;
  final String cadence;
  final String label;
  final String url;
}

abstract final class HomeCatalog {
  static const flagshipClones = <FlagshipCloneItem>[
    FlagshipCloneItem(
      sourceName: "Google Docs",
      cloneName: "Super Docs",
      modalityLabel: "Document Editing",
      platformsLabel: "Desktop & Tablet",
      description:
          "Full formatting toolbars, @ smart chips, interactive checklists, tracked suggestions, and multi-tab documents.",
      route: "/super-docs",
      videoUrl: "videos/super_docs/08_at_menu_and_smart_chips.mp4",
      videoAspectRatio: 900 / 578,
      videoAlt: "Google Docs clone @ menu and smart chips demo",
    ),
    FlagshipCloneItem(
      sourceName: "Antigravity",
      cloneName: "Elemental",
      modalityLabel: "AI Chat Composing",
      platformsLabel: "Desktop",
      description:
          "Agentic prompt composer with @ file mentions, / slash commands, model controls, and live markdown artifacts.",
      route: "/elemental",
      videoUrl: "videos/elemental/01_at_mention_autocomplete.mp4",
      videoAspectRatio: 900 / 600,
      videoAlt: "Antigravity clone @ mention autocomplete AI composer demo",
      isDarkClip: true,
    ),
    FlagshipCloneItem(
      sourceName: "iMessage",
      cloneName: "Super Messenger",
      modalityLabel: "User Chat & Viewing",
      platformsLabel: "Phone",
      description:
          "Mobile-first message bubbles, rich inline formatting sheets, tapback reactions, inline replies, and group polls.",
      route: "/super-messenger",
      videoUrl: "videos/super_messenger/01_inline_formatting_sheet.mp4",
      videoAspectRatio: 900 / 1044,
      videoAlt: "iMessage clone mobile inline formatting sheet demo",
      isMobileClip: true,
    ),
    FlagshipCloneItem(
      sourceName: "Obsidian",
      cloneName: "Amber",
      modalityLabel: "Markdown & Viewing",
      platformsLabel: "Desktop & Mobile",
      description:
          "Live-preview Markdown, bi-directional wikilinks, collapsible headings, callouts, and instant reading mode.",
      route: "/amber",
      videoUrl: "videos/amber/15_live_reading_and_source_modes.mp4",
      videoAspectRatio: 900 / 680,
      videoAlt: "Obsidian clone live preview, reading mode, and source mode demo",
      isDarkClip: true,
    ),
  ];

  static const secondaryClones = <SecondaryCloneItem>[
    SecondaryCloneItem(
      sourceName: "Bear",
      cloneName: "Elephant",
      category: "Markdown Notes",
      route: "/elephant",
      imageSrc: "/images/elephant_hero_window.png",
      imageAlt: "Bear clone built with Super Editor",
    ),
    SecondaryCloneItem(
      sourceName: "Slack",
      cloneName: "Spindle",
      category: "Team Messaging",
      route: "/spindle",
      imageSrc: "/images/spindle_hero_window.png",
      imageAlt: "Slack clone built with Super Editor",
    ),
    SecondaryCloneItem(
      sourceName: "Medium",
      cloneName: "Byline",
      category: "Editorial Publishing",
      route: "/byline",
      imageSrc: "/images/byline_hero_window.png",
      imageAlt: "Medium clone built with Super Editor",
    ),
    SecondaryCloneItem(
      sourceName: "Quill",
      cloneName: "Feather",
      category: "Lightweight WYSIWYG",
      route: "/feather",
      imageSrc: "/images/feather_hero_window.png",
      imageAlt: "Quill clone built with Super Editor",
    ),
  ];

  static const featuredCompany = SocialProofCompany(
    name: "ClickUp",
    category: "Productivity Platform",
    description:
        "ClickUp uses Super Editor in their Flutter apps for rich text editing, Quill Delta interoperability, and production-grade mobile IME behavior at scale.",
    url: "https://clickup.com",
    displayUrl: "clickup.com",
    logoSrc: "/images/social_proof/clickup.png",
    logoAlt: "ClickUp logo",
  );

  static const partnerCompanies = <SocialProofCompany>[
    SocialProofCompany(
      name: "Superlist",
      category: "Tasks & Notes",
      description:
          "As Super Editor's first adopter, Superlist ships it across macOS, Web, iOS, and Android to power fast, collaborative tasks and rich notes in Flutter.",
      url: "https://www.superlist.com",
      displayUrl: "superlist.com",
      logoSrc: "/images/social_proof/superlist.png",
      logoAlt: "Superlist logo",
    ),
    SocialProofCompany(
      name: "Clearful",
      category: "Journaling & Reflection",
      description:
          "Clearful uses Super Editor on iOS and Android to deliver a calm, distraction-free mobile writing experience for daily journaling.",
      url: "https://www.clearful.com",
      displayUrl: "clearful.com",
      logoSrc: "/images/social_proof/clearful.png",
      logoAlt: "Clearful logo",
    ),
  ];

  static const contributorAvatars = <({String src, String alt})>[
    (src: "/images/social_proof/contributor_1.png", alt: "Matt Carroll GitHub avatar"),
    (src: "/images/social_proof/contributor_2.png", alt: "Angelo Silvestre GitHub avatar"),
    (src: "/images/social_proof/contributor_3.png", alt: "Matej Knopp GitHub avatar"),
    (src: "/images/social_proof/contributor_4.png", alt: "Miguel Medeiros GitHub avatar"),
    (src: "/images/social_proof/contributor_5.png", alt: "Rutvik Tak GitHub avatar"),
    (src: "/images/social_proof/contributor_6.png", alt: "John Matth GitHub avatar"),
  ];

  static const communityMetrics = <SocialProofMetric>[
    SocialProofMetric(
      id: "contributors",
      value: "50+",
      label: "GitHub Contributors",
      detail: "Active open-source community on GitHub",
      url: "https://github.com/Flutter-Bounty-Hunters/super_editor/graphs/contributors",
    ),
    SocialProofMetric(
      id: "stars",
      value: "1.9k+",
      label: "GitHub Stars",
      detail: "MIT-licensed and developed in the open",
      url: "https://github.com/Flutter-Bounty-Hunters/super_editor",
    ),
    SocialProofMetric(
      id: "downloads",
      value: "16.9k+",
      label: "Monthly Pub Downloads",
      detail: "Downloads every 30 days on pub.dev",
      url: "https://pub.dev/packages/super_editor",
    ),
  ];

  static const sponsorUrl = "https://github.com/sponsors/matthew-carroll";
  static const githubProfileUrl = "https://github.com/matthew-carroll";

  static const sponsorTiers = <SponsorTierItem>[
    SponsorTierItem(
      amount: r"$10",
      cadence: "/mo",
      label: "Community",
      url: "https://github.com/sponsors/matthew-carroll",
    ),
    SponsorTierItem(
      amount: r"$20",
      cadence: "/mo",
      label: "Supporter",
      url: "https://github.com/sponsors/matthew-carroll",
    ),
    SponsorTierItem(
      amount: r"$150",
      cadence: "/mo",
      label: "Startup",
      url: "https://github.com/sponsors/matthew-carroll",
    ),
    SponsorTierItem(
      amount: r"$500",
      cadence: "/mo",
      label: "Corporate",
      url: "https://github.com/sponsors/matthew-carroll",
    ),
  ];
}
