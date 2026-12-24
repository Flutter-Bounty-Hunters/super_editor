import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/shared/looping_video.dart";
import "package:website/spindle/spindle_features_data.dart";
import "package:website/spindle/spindle_logo.dart";

/// Centered, product-led hero paired with the real 2x Retina Spindle
/// full-window screenshot and the signature warm-cream three-pillar band.
class SpindleHero extends StatelessComponent {
  const SpindleHero({super.key});

  @override
  Component build(BuildContext context) {
    return section(
      id: "top",
      classes: "sp-hero",
      [
        const div(classes: "sp-hero-stage", [
          div(classes: "sp-hero-glow sp-hero-glow-left", []),
          div(classes: "sp-hero-glow sp-hero-glow-right", []),
          div(classes: "sp-container sp-hero-copy", [
            h1(classes: "sp-hero-title", [
              Component.text("Where every team conversation moves in sync."),
            ]),
            p(classes: "sp-hero-subtitle", [
              Component.text(
                "Spindle brings channels, threads, rich formatting, tables, and live link previews together in one fast workspace.",
              ),
            ]),
            div(classes: "sp-hero-actions", [
              a(
                href: "#features",
                classes: "sp-btn sp-btn-filled",
                [Component.text("EXPLORE FEATURES")],
              ),
              a(
                href: "#community",
                classes: "sp-btn sp-btn-outlined",
                [Component.text("BUILT WITH SUPER EDITOR")],
              ),
            ]),
          ]),

          // Desktop Centered Full-Window Hero Screenshot
          div(classes: "sp-hero-window-wrap", [
            div(classes: "sp-hero-window-frame", [
              img(
                src: SpindleCatalog.heroImageUrl,
                alt: "Spindle desktop team workspace showing channels, formatted messages, native table, hex color swatches, code block, and active composer",
                classes: "sp-hero-img",
              ),
            ]),
          ]),

          // Mobile Left-Bleed Oversized Hero Window (< 600 px)
          div(classes: "sp-mobile-hero-window-wrap", [
            div(classes: "sp-mobile-hero-window-frame", [
              img(
                src: SpindleCatalog.heroImageUrl,
                alt: "Spindle desktop team workspace showing channels, formatted messages, native table, hex color swatches, code block, and active composer",
                classes: "sp-hero-img",
              ),
            ]),
          ]),
        ]),

        // Warm-Cream Proof & Pillars Band (#F4EFE6)
        div(classes: "sp-pillars-band", [
          div(classes: "sp-container sp-pillars-inner", [
            div(classes: "sp-pillars-grid", [
              for (final pillar in SpindleCatalog.pillars)
                div(classes: "sp-pillar-card", [
                  div(classes: "sp-pillar-icon", [
                    spindleIcon(pillar.iconId, size: 22),
                  ]),
                  div(classes: "sp-pillar-body", [
                    h2(classes: "sp-pillar-title", [Component.text(pillar.title)]),
                    p(classes: "sp-pillar-desc", [Component.text(pillar.description)]),
                  ]),
                ]),
            ]),
          ]),
        ]),
      ],
    );
  }
}

/// Features showcase intro banner with chapter quick-jump pills (desktop) / 2x2 grid (mobile).
class SpindleFeaturesIntro extends StatelessComponent {
  const SpindleFeaturesIntro({super.key});

  @override
  Component build(BuildContext context) {
    return section(
      id: "features",
      classes: "sp-features-intro",
      [
        div(classes: "sp-container sp-features-intro-inner", [
          const p(classes: "sp-eyebrow", [Component.text("INSIDE THE COMPOSER")]),
          const h2(classes: "sp-section-heading", [
            Component.text("Everything teams reach for, built straight into chat."),
          ]),
          const p(classes: "sp-section-subtitle", [
            Component.text(
              "Explore every composer workflow in action—from live inline formatting and native tables to mentions, link unfurls, and threads.",
            ),
          ]),
          div(classes: "sp-chapter-pills", [
            for (final chapter in SpindleCatalog.chapters)
              a(
                href: "#chapter-${chapter.id}",
                classes: "sp-chapter-pill",
                [
                  span(classes: "sp-chapter-pill-num", [Component.text(chapter.number)]),
                  span(classes: "sp-chapter-pill-label", [Component.text(chapter.shortLabel)]),
                  span(classes: "sp-chapter-pill-count", [Component.text("· ${chapter.features.length}")]),
                ],
              ),
          ]),
          div(classes: "sp-chapter-mobile-grid", [
            for (final chapter in SpindleCatalog.chapters)
              a(
                href: "#chapter-${chapter.id}",
                classes: "sp-chapter-mobile-tile",
                [
                  div(classes: "sp-chapter-mobile-top", [
                    span(classes: "sp-chapter-mobile-num", [Component.text(chapter.number)]),
                    span(classes: "sp-chapter-mobile-arrow", [spindleIcon("arrow-down", size: 14)]),
                  ]),
                  span(classes: "sp-chapter-mobile-label", [Component.text(chapter.shortLabel)]),
                  span(classes: "sp-chapter-mobile-count", [Component.text("${chapter.features.length} demos")]),
                ],
              ),
          ]),
        ]),
      ],
    );
  }
}

/// Renders one narrative chapter and all of its alternating split-row feature demos.
class SpindleFeatureChapterSection extends StatelessComponent {
  const SpindleFeatureChapterSection({
    super.key,
    required this.chapter,
    required this.chapterIndex,
  });

  final SpindleFeatureChapter chapter;
  final int chapterIndex;

  @override
  Component build(BuildContext context) {
    final isTinted = chapterIndex.isOdd;

    return section(
      id: "chapter-${chapter.id}",
      classes: isTinted ? "sp-chapter sp-chapter-tinted" : "sp-chapter",
      [
        div(classes: "sp-container sp-chapter-inner", [
          span(classes: "sp-chapter-eyebrow-pill", [Component.text(chapter.eyebrow)]),
          h2(classes: "sp-chapter-title", [Component.text(chapter.title)]),
          p(classes: "sp-chapter-subtitle", [Component.text(chapter.subtitle)]),
          div(classes: "sp-feature-list", [
            for (var i = 0; i < chapter.features.length; i++)
              _SpindleFeatureRow(
                feature: chapter.features[i],
                reverseOnDesktop: (chapterIndex + i).isOdd,
                onTintedBand: isTinted,
              ),
          ]),
        ]),
      ],
    );
  }
}

class _SpindleFeatureRow extends StatelessComponent {
  const _SpindleFeatureRow({
    required this.feature,
    required this.reverseOnDesktop,
    required this.onTintedBand,
  });

  final SpindleFeatureDemo feature;
  final bool reverseOnDesktop;
  final bool onTintedBand;

  @override
  Component build(BuildContext context) {
    return div(
      id: "feature-${feature.id}",
      classes: reverseOnDesktop ? "sp-feature-row sp-feature-row-reversed" : "sp-feature-row",
      [
        div(classes: "sp-feature-video-col", [
          div(
            classes: onTintedBand ? "sp-video-stage sp-video-stage-on-tinted" : "sp-video-stage",
            [
              div(classes: "sp-video-inner", [
                LoopingFeatureVideo(
                  videoUrl: feature.videoUrl,
                  aspectRatio: feature.aspectRatio,
                  semanticLabel: feature.title,
                  borderRadius: 12,
                  backgroundColor: "#ffffff",
                ),
              ]),
            ],
          ),
        ]),
        div(classes: "sp-feature-copy-col", [
          h3(classes: "sp-feature-title", [Component.text(feature.title)]),
          p(classes: "sp-feature-desc", [Component.text(feature.description)]),
          ul(classes: "sp-feature-bullets", [
            for (final bullet in feature.bullets)
              li(classes: "sp-feature-bullet", [
                span(classes: "sp-bullet-check", [spindleIcon("check", size: 13)]),
                span(classes: "sp-bullet-text", [Component.text(bullet)]),
              ]),
          ]),
        ]),
      ],
    );
  }
}

/// User-facing `WHY SPINDLE` highlights grid (3-column desktop cards -> compact horizontal mobile rows).
class SpindleHighlightsSection extends StatelessComponent {
  const SpindleHighlightsSection({super.key});

  @override
  Component build(BuildContext context) {
    return section(
      id: "why-spindle",
      classes: "sp-highlights",
      [
        div(classes: "sp-container sp-highlights-inner", [
          const p(classes: "sp-eyebrow", [Component.text("WHY SPINDLE")]),
          const h2(classes: "sp-highlights-heading", [
            Component.text("And so much more—built for fast teams."),
          ]),
          const p(classes: "sp-section-subtitle sp-highlights-subtitle", [
            Component.text(
              "Every detail of the composer, message feed, and thread side panel is crafted for real daily team communication.",
            ),
          ]),
          div(classes: "sp-highlights-grid", [
            for (final item in SpindleCatalog.highlights)
              div(classes: "sp-highlight-card", [
                div(classes: "sp-highlight-icon", [
                  spindleIcon(item.iconId, size: 21),
                ]),
                div(classes: "sp-highlight-body", [
                  h3(classes: "sp-highlight-title", [Component.text(item.title)]),
                  p(classes: "sp-highlight-desc", [Component.text(item.description)]),
                ]),
              ]),
          ]),
        ]),
      ],
    );
  }
}

/// Dedicated bottom Super Editor spotlight framed in a signature curved Deep Indigo band.
class SpindleSuperEditorSection extends StatelessComponent {
  const SpindleSuperEditorSection({super.key});

  @override
  Component build(BuildContext context) {
    return const section(
      id: "community",
      classes: "sp-super-editor-wrap",
      [
        div(classes: "sp-super-editor", [
          div(classes: "sp-container sp-super-editor-inner", [
            span(classes: "sp-dark-badge", [Component.text("BUILT WITH SUPER EDITOR")]),
            h2(classes: "sp-super-editor-heading", [
              Component.text("Build team chat like Spindle."),
            ]),
            p(classes: "sp-super-editor-subtitle", [
              Component.text(
                "Spindle's live formatting composer, mentions, native tables, hex swatches, and threaded editors are built with Super Editor—the open-source rich text editing toolkit for Flutter.",
              ),
            ]),
            div(classes: "sp-dark-actions", [
              a(
                href: "/",
                classes: "sp-dark-btn sp-dark-btn-solid",
                [Component.text("EXPLORE SUPER EDITOR")],
              ),
              a(
                href: "https://supereditor.dev",
                target: Target.blank,
                classes: "sp-dark-btn sp-dark-btn-outline",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("VISIT SUPEREDITOR.DEV")],
              ),
            ]),
            div(classes: "sp-community-grid", [
              _SpindleCommunityCard(
                iconId: "code",
                title: "GitHub Repository",
                subtitle: "Inspect the open-source editor engine, reactions, and sample apps.",
                cta: "View source →",
                url: "https://github.com/superlistapp/super_editor",
              ),
              _SpindleCommunityCard(
                iconId: "package",
                title: "pub.dev Package",
                subtitle: "Add Super Editor to any Flutter desktop, web, or mobile project.",
                cta: "Install package →",
                url: "https://pub.dev/packages/super_editor",
              ),
              _SpindleCommunityCard(
                iconId: "forum",
                title: "Community Discord",
                subtitle: "Chat with the maintainers and other teams shipping custom editors.",
                cta: "Join community →",
                url: "https://discord.gg/8hna2VD32s",
              ),
            ]),
          ]),
        ]),
      ],
    );
  }
}

class _SpindleCommunityCard extends StatelessComponent {
  const _SpindleCommunityCard({
    required this.iconId,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.url,
  });

  final String iconId;
  final String title;
  final String subtitle;
  final String cta;
  final String url;

  @override
  Component build(BuildContext context) {
    return a(
      href: url,
      target: Target.blank,
      classes: "sp-community-card",
      attributes: const {"rel": "noopener noreferrer"},
      [
        span(classes: "sp-community-card-icon", [spindleIcon(iconId, size: 24)]),
        h3(classes: "sp-community-card-title", [Component.text(title)]),
        p(classes: "sp-community-card-sub", [Component.text(subtitle)]),
        span(classes: "sp-community-card-cta", [Component.text(cta)]),
      ],
    );
  }
}

/// Clean light multi-column footer with verified links only (2-column balanced layout on mobile).
class SpindleFooter extends StatelessComponent {
  const SpindleFooter({super.key});

  @override
  Component build(BuildContext context) {
    return const footer(classes: "sp-footer", [
      div(classes: "sp-container sp-footer-inner", [
        div(classes: "sp-footer-top", [
          div(classes: "sp-footer-brand", [
            SpindleLogo(iconSize: 30),
            p(classes: "sp-footer-tagline", [
              Component.text("Fast, structured team messaging built with Flutter and Super Editor."),
            ]),
          ]),
          div(classes: "sp-footer-columns", [
            div(classes: "sp-footer-col", [
              h3(classes: "sp-footer-col-title", [Component.text("SPINDLE")]),
              a(href: "#chapter-formatting", classes: "sp-footer-link", [Component.text("Formatting")]),
              a(href: "#chapter-structured", classes: "sp-footer-link", [Component.text("Code & Tables")]),
              a(href: "#chapter-mentions", classes: "sp-footer-link", [Component.text("Mentions & /")]),
              a(href: "#chapter-workflows", classes: "sp-footer-link", [Component.text("Threads & Modes")]),
              a(href: "#why-spindle", classes: "sp-footer-link", [Component.text("Why Spindle")]),
            ]),
            div(classes: "sp-footer-col", [
              h3(classes: "sp-footer-col-title", [Component.text("SUPER EDITOR")]),
              a(href: "/", classes: "sp-footer-link", [Component.text("SuperEditor.dev")]),
              a(
                href: "https://github.com/superlistapp/super_editor",
                target: Target.blank,
                classes: "sp-footer-link",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("GitHub")],
              ),
              a(
                href: "https://pub.dev/packages/super_editor",
                target: Target.blank,
                classes: "sp-footer-link",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("pub.dev")],
              ),
              a(
                href: "https://discord.gg/8hna2VD32s",
                target: Target.blank,
                classes: "sp-footer-link",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("Discord")],
              ),
              a(
                href: "https://x.com/SuprDeclarative",
                target: Target.blank,
                classes: "sp-footer-link",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("X / Twitter")],
              ),
            ]),
          ]),
        ]),
        div(classes: "sp-footer-divider", []),
        p(classes: "sp-footer-bottom", [
          Component.text(
            "Spindle is a showcase workspace built with the open-source Super Editor package for Flutter.",
          ),
        ]),
      ]),
    ]);
  }
}
