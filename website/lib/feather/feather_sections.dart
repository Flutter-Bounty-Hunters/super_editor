import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/feather/feather_features_data.dart";
import "package:website/feather/feather_logo.dart";
import "package:website/shared/looping_video.dart";

/// Hero showcase + signature architectural 3-pillar strip for Feather.
class FeatherHero extends StatelessComponent {
  const FeatherHero({super.key});

  @override
  Component build(BuildContext context) {
    return section(
      id: "top",
      classes: "ft-hero",
      [
        const div(classes: "ft-hero-stage", [
          div(classes: "ft-narrow ft-hero-copy", [
            div(classes: "ft-release-pill", [
              span(
                classes: "ft-pill-desktop",
                [Component.text("Feather 2.0  •  Inline math, code blocks, checklists, media & tables")],
              ),
              span(
                classes: "ft-pill-mobile",
                [Component.text("Feather 2.0  •  Rich text, code, math & tables")],
              ),
            ]),
            h1(classes: "ft-hero-title", [
              Component.text("Your feather-light rich text editor."),
            ]),
            p(classes: "ft-hero-subtitle", [
              Component.text(
                "A fast, structured editing surface for prose, checklists, code, math, "
                "media, and tables—effortless to write in and clean by design.",
              ),
            ]),
            div(classes: "ft-hero-actions", [
              a(
                href: "#features",
                classes: "ft-btn-primary",
                [Component.text("EXPLORE FEATURES")],
              ),
              a(
                href: "#community",
                classes: "ft-hero-subtle-link",
                [Component.text("Built with Super Editor ↓")],
              ),
            ]),
          ]),

          // Desktop Dark-Bezel Laptop Showcase Frame
          div(classes: "ft-laptop-wrap", [
            div(classes: "ft-laptop-bezel", [
              div(classes: "ft-camera-cluster", [
                span(classes: "ft-camera-dot", []),
                span(classes: "ft-camera-dot ft-camera-dot-active", []),
                span(classes: "ft-camera-dot", []),
              ]),
              div(classes: "ft-laptop-screen", [
                img(
                  src: FeatherCatalog.heroImageUrl,
                  alt: "Feather rich text editor desktop window showing formatted notes, checklist, code block, formula, and table",
                  classes: "ft-hero-img",
                ),
              ]),
            ]),
          ]),

          // Mobile Left-Bleed Oversized Hero Window (< 600 px)
          div(classes: "ft-mobile-hero-window-wrap", [
            div(classes: "ft-mobile-hero-window", [
              img(
                src: FeatherCatalog.heroImageUrl,
                alt: "Feather rich text editor window showing toolbar, formatted prose, code block, formula, and table",
                classes: "ft-hero-img",
              ),
            ]),
          ]),
        ]),

        // Signature Detail & 3-Pillar Hairline-Divided Band (#FFFFFF)
        div(classes: "ft-pillars-band", [
          div(classes: "ft-container ft-pillars-inner", [
            const h2(classes: "ft-pillars-heading", [
              Component.text("Structured. Effortless. Ready for Anything."),
            ]),
            div(classes: "ft-pillars-grid", [
              for (final pillar in FeatherCatalog.pillars)
                div(classes: "ft-pillar-card", [
                  div(classes: "ft-icon-badge ft-icon-badge-lg", [
                    featherIcon(pillar.iconId, size: 22),
                  ]),
                  h3(classes: "ft-pillar-title", [Component.text(pillar.title)]),
                  p(classes: "ft-pillar-desc", [Component.text(pillar.description)]),
                ]),
            ]),
          ]),
        ]),
      ],
    );
  }
}

/// Feature showcase introduction header paired with quick-jump chapter pills
/// on desktop and a balanced 2×2 chapter grid on mobile.
class FeatherFeaturesIntro extends StatelessComponent {
  const FeatherFeaturesIntro({super.key});

  @override
  Component build(BuildContext context) {
    return section(
      id: "features",
      classes: "ft-features-intro",
      [
        div(classes: "ft-container ft-features-intro-inner", [
          const p(classes: "ft-eyebrow", [Component.text("FEATURE TOUR")]),
          const h2(classes: "ft-section-heading", [
            Component.text("Every editing craft, demonstrated live."),
          ]),
          const p(classes: "ft-section-subtitle", [
            Component.text(
              "Explore how Feather handles typography, color palettes, lists, checklists, "
              "RTL layout, syntax-highlighted code, inline TeX math, media embeds, and editable tables.",
            ),
          ]),
          div(classes: "ft-chapter-pills", [
            for (final chapter in FeatherCatalog.chapters)
              a(
                href: "#chapter-${chapter.id}",
                classes: "ft-chapter-pill",
                [
                  span(classes: "ft-chapter-pill-num", [Component.text(chapter.number)]),
                  span(classes: "ft-chapter-pill-title", [Component.text(chapter.shortTitle)]),
                  span(classes: "ft-chapter-pill-count", [Component.text("· ${chapter.features.length}")]),
                ],
              ),
          ]),
          div(classes: "ft-chapter-mobile-grid", [
            for (final chapter in FeatherCatalog.chapters)
              a(
                href: "#chapter-${chapter.id}",
                classes: "ft-chapter-mobile-tile",
                [
                  div(classes: "ft-chapter-mobile-tile-top", [
                    span(classes: "ft-chapter-mobile-num", [Component.text(chapter.number)]),
                    span(classes: "ft-chapter-mobile-arrow", [featherIcon("south", size: 14)]),
                  ]),
                  span(classes: "ft-chapter-mobile-title", [Component.text(chapter.shortTitle)]),
                  span(classes: "ft-chapter-mobile-count", [Component.text("${chapter.features.length} demos")]),
                ],
              ),
          ]),
        ]),
      ],
    );
  }
}

/// Renders one narrative chapter of Feather feature demonstrations with
/// alternating architectural split rows on desktop and full-width video cards on mobile.
class FeatherChapterSection extends StatelessComponent {
  const FeatherChapterSection({
    super.key,
    required this.chapter,
    required this.chapterIndex,
  });

  final FeatherChapter chapter;
  final int chapterIndex;

  @override
  Component build(BuildContext context) {
    final isTinted = chapterIndex.isOdd;

    return section(
      id: "chapter-${chapter.id}",
      classes: isTinted ? "ft-chapter ft-chapter-tinted" : "ft-chapter",
      [
        div(classes: "ft-container ft-chapter-inner", [
          div(classes: "ft-chapter-bar", [
            span(classes: "ft-chapter-badge", [Component.text("CHAPTER ${chapter.number}")]),
            const span(classes: "ft-chapter-rule", []),
          ]),
          h2(classes: "ft-chapter-title", [Component.text(chapter.title)]),
          p(classes: "ft-chapter-subtitle", [Component.text(chapter.subtitle)]),
          div(classes: "ft-feature-list", [
            for (var i = 0; i < chapter.features.length; i++)
              _FeatherFeatureRow(
                feature: chapter.features[i],
                videoOnRight: (chapterIndex + i).isEven,
              ),
          ]),
        ]),
      ],
    );
  }
}

class _FeatherFeatureRow extends StatelessComponent {
  const _FeatherFeatureRow({
    required this.feature,
    required this.videoOnRight,
  });

  final FeatherFeature feature;
  final bool videoOnRight;

  @override
  Component build(BuildContext context) {
    final isTallClip = feature.aspectRatio < 1.5;

    return div(
      id: "feature-${feature.id}",
      classes: videoOnRight ? "ft-feature-row ft-feature-row-video-right" : "ft-feature-row ft-feature-row-video-left",
      [
        div(
          classes: isTallClip ? "ft-feature-video-col ft-feature-video-tall" : "ft-feature-video-col",
          [
            div(classes: "ft-video-frame", [
              LoopingFeatureVideo(
                videoUrl: feature.videoUrl,
                aspectRatio: feature.aspectRatio,
                semanticLabel: "${feature.title} demo",
                borderRadius: 8,
                backgroundColor: "#fdfdfd",
              ),
            ]),
          ],
        ),
        div(classes: "ft-feature-copy-col", [
          p(classes: "ft-demo-eyebrow", [Component.text("DEMO ${feature.number}")]),
          h3(classes: "ft-feature-title", [Component.text(feature.title)]),
          p(classes: "ft-feature-desc", [Component.text(feature.description)]),
          ul(classes: "ft-feature-bullets", [
            for (final bullet in feature.bullets)
              li(classes: "ft-feature-bullet", [
                const span(classes: "ft-bullet-dot", []),
                span(classes: "ft-bullet-text", [Component.text(bullet)]),
              ]),
          ]),
        ]),
      ],
    );
  }
}

/// "Why Feather" 6-card user-facing highlights section.
class FeatherHighlightsSection extends StatelessComponent {
  const FeatherHighlightsSection({super.key});

  @override
  Component build(BuildContext context) {
    return section(
      id: "why-feather",
      classes: "ft-highlights",
      [
        div(classes: "ft-container ft-highlights-inner", [
          const p(classes: "ft-eyebrow", [Component.text("WHY FEATHER")]),
          const h2(classes: "ft-highlights-heading", [
            Component.text("Lightweight on the surface—"),
            br(),
            Component.text("structured underneath."),
          ]),
          const p(classes: "ft-section-subtitle ft-highlights-subtitle", [
            Component.text(
              "Designed for writers, engineers, and product teams who want rich text editing "
              "that feels immediate, predictable, and uncluttered.",
            ),
          ]),
          div(classes: "ft-highlights-grid", [
            for (final highlight in FeatherCatalog.highlights)
              div(classes: "ft-highlight-card", [
                div(classes: "ft-icon-badge", [
                  featherIcon(highlight.iconId, size: 21),
                ]),
                div(classes: "ft-highlight-body", [
                  h3(classes: "ft-highlight-title", [Component.text(highlight.title)]),
                  p(classes: "ft-highlight-desc", [Component.text(highlight.description)]),
                ]),
              ]),
          ]),
        ]),
      ],
    );
  }
}

/// Dedicated bottom Super Editor spotlight rendered in Feather's signature deep
/// ink-navy (`#1D1E30`) closing band with crisp tracked action buttons and resource cards.
class FeatherSuperEditorSection extends StatelessComponent {
  const FeatherSuperEditorSection({super.key});

  @override
  Component build(BuildContext context) {
    return const section(
      id: "community",
      classes: "ft-super-editor",
      [
        div(classes: "ft-container ft-super-editor-inner", [
          FeatherLogoMark(size: 52, onDark: true),
          p(classes: "ft-super-editor-eyebrow", [Component.text("BUILT WITH SUPER EDITOR")]),
          h2(classes: "ft-super-editor-heading", [
            Component.text("Build an editor like Feather."),
          ]),
          p(classes: "ft-super-editor-subtitle", [
            Component.text(
              "Feather is crafted with Flutter and Super Editor—an open-source document editing "
              "toolkit for building tailored, responsive writing surfaces with zero WebViews.",
            ),
          ]),
          div(classes: "ft-dark-actions", [
            a(
              href: "/",
              classes: "ft-dark-btn ft-dark-btn-filled",
              [Component.text("EXPLORE SUPER EDITOR")],
            ),
            a(
              href: "https://supereditor.dev",
              target: Target.blank,
              classes: "ft-dark-btn ft-dark-btn-outlined",
              attributes: {"rel": "noopener noreferrer"},
              [Component.text("VISIT SUPEREDITOR.DEV")],
            ),
          ]),
          div(classes: "ft-community-grid", [
            _FeatherCommunityCard(
              iconId: "code",
              title: "GitHub",
              subtitle: "Explore the Super Editor source code, examples, and release history.",
              ctaLabel: "View repository →",
              url: "https://github.com/superlistapp/super_editor",
            ),
            _FeatherCommunityCard(
              iconId: "package",
              title: "pub.dev",
              subtitle: "Install super_editor in your Flutter workspace and read API references.",
              ctaLabel: "Open package →",
              url: "https://pub.dev/packages/super_editor",
            ),
            _FeatherCommunityCard(
              iconId: "forum",
              title: "Discord",
              subtitle: "Join Flutter engineers building rich editors, notes apps, and publishing tools.",
              ctaLabel: "Join community →",
              url: "https://discord.gg/8hna2VD32s",
            ),
          ]),
        ]),
      ],
    );
  }
}

class _FeatherCommunityCard extends StatelessComponent {
  const _FeatherCommunityCard({
    required this.iconId,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.url,
  });

  final String iconId;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String url;

  @override
  Component build(BuildContext context) {
    return a(
      href: url,
      target: Target.blank,
      classes: "ft-community-card",
      attributes: const {"rel": "noopener noreferrer"},
      [
        div(classes: "ft-community-card-head", [
          span(classes: "ft-community-card-icon", [featherIcon(iconId, size: 20)]),
          span(classes: "ft-community-card-title", [Component.text(title)]),
        ]),
        p(classes: "ft-community-card-sub", [Component.text(subtitle)]),
        span(classes: "ft-community-card-cta", [Component.text(ctaLabel)]),
      ],
    );
  }
}

/// Clean deep-navy footer bar with Feather brand mark and verified links.
class FeatherFooter extends StatelessComponent {
  const FeatherFooter({super.key});

  @override
  Component build(BuildContext context) {
    return const footer(classes: "ft-footer", [
      div(classes: "ft-container ft-footer-inner", [
        div(classes: "ft-footer-top", [
          div(classes: "ft-footer-brand", [
            FeatherLogo(iconSize: 28, onDark: true),
            p(classes: "ft-footer-tagline ft-footer-tagline-desktop", [
              Component.text(
                "Your feather-light rich text editor—a showcase crafted with Flutter and Super Editor.",
              ),
            ]),
            p(classes: "ft-footer-tagline ft-footer-tagline-mobile", [
              Component.text(
                "Your feather-light rich text editor, built with Flutter and Super Editor.",
              ),
            ]),
          ]),
          div(classes: "ft-footer-columns", [
            div(classes: "ft-footer-col", [
              h3(classes: "ft-footer-col-title", [Component.text("FEATHER")]),
              a(href: "#features", classes: "ft-footer-link", [Component.text("Feature Tour")]),
              a(href: "#why-feather", classes: "ft-footer-link", [Component.text("Why Feather")]),
              a(href: "#community", classes: "ft-footer-link", [Component.text("Community")]),
            ]),
            div(classes: "ft-footer-col", [
              h3(classes: "ft-footer-col-title", [Component.text("SUPER EDITOR")]),
              a(href: "/", classes: "ft-footer-link", [Component.text("SuperEditor.dev")]),
              a(
                href: "https://github.com/superlistapp/super_editor",
                target: Target.blank,
                classes: "ft-footer-link",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("GitHub")],
              ),
              a(
                href: "https://pub.dev/packages/super_editor",
                target: Target.blank,
                classes: "ft-footer-link",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("pub.dev")],
              ),
              a(
                href: "https://discord.gg/8hna2VD32s",
                target: Target.blank,
                classes: "ft-footer-link",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("Discord")],
              ),
            ]),
          ]),
        ]),
        div(classes: "ft-footer-divider", []),
        p(classes: "ft-footer-bottom", [
          Component.text("Feather Showcase • Built with Flutter & Super Editor"),
        ]),
      ]),
    ]);
  }
}
