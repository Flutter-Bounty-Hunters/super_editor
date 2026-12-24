import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/byline/byline_data.dart";
import "package:website/byline/byline_header.dart";
import "package:website/byline/byline_logo.dart";
import "package:website/shared/looping_video.dart";

/// Marketing showcase webpage for Byline ("Premium independent publishing"),
/// an editorial story editor built with Flutter and Super Editor.
class BylinePage extends StatelessComponent {
  static const routeName = "/byline";

  static const _southArrowSvg =
      '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 5v14M6 13l6 6 6-6"/></svg>';

  static const _northEastArrowSvg =
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M7 17L17 7M9 7h8v8"/></svg>';

  /// Flat screenprint editorial illustration echoing Medium's green-and-ink print artwork.
  static const _editorialIllustrationSvg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 300" width="400" height="300" role="img" aria-label="Editorial broadsheet print illustration"> '
      '<rect x="138" y="22" width="232" height="204" fill="#1A8917" stroke="#242424" stroke-width="1.5"/> '
      '<path d="M234 226 C242 148 294 96 370 92 L370 226 Z" fill="#136911"/> '
      '<circle cx="320" cy="74" r="22" fill="#F7F4ED" stroke="#242424" stroke-width="1.5"/> '
      '<rect x="40" y="58" width="236" height="218" fill="#191919"/> '
      '<rect x="34" y="52" width="236" height="218" fill="#FFFFFF" stroke="#242424" stroke-width="1.5"/> '
      '<line x1="56" y1="76" x2="248" y2="76" stroke="#242424" stroke-width="1.5"/> '
      '<rect x="56" y="86" width="62" height="6" fill="#1A8917"/> '
      '<rect x="56" y="104" width="174" height="14" fill="#191919"/> '
      '<rect x="56" y="126" width="134" height="14" fill="#191919"/> '
      '<rect x="56" y="158" width="34" height="34" fill="#F7F4ED" stroke="#242424" stroke-width="1.5"/> '
      '<rect x="100" y="160" width="148" height="5" fill="#6B6B6B" fill-opacity="0.45"/> '
      '<rect x="100" y="173" width="142" height="5" fill="#6B6B6B" fill-opacity="0.45"/> '
      '<rect x="100" y="186" width="124" height="5" fill="#6B6B6B" fill-opacity="0.45"/> '
      '<rect x="56" y="206" width="192" height="5" fill="#6B6B6B" fill-opacity="0.45"/> '
      '<rect x="56" y="219" width="176" height="5" fill="#6B6B6B" fill-opacity="0.45"/> '
      '<circle cx="138" cy="244" r="2.2" fill="#191919"/> '
      '<circle cx="152" cy="244" r="2.2" fill="#191919"/> '
      '<circle cx="166" cy="244" r="2.2" fill="#191919"/> '
      '<rect x="226" y="224" width="124" height="34" rx="17" fill="#191919"/> '
      '<circle cx="246" cy="241" r="5" fill="#2E9E2B"/> '
      '<rect x="260" y="238" width="72" height="6" rx="3" fill="#F7F4ED"/> '
      "</svg>";

  const BylinePage({super.key});

  @override
  Component build(BuildContext context) {
    return Component.fragment([
      const Document.head(
        title: "Byline — Premium independent publishing",
        meta: {
          "description":
              "A quiet writing room for essays, journalism, and visual stories—where clear typography and effortless publishing stay front and center.",
        },
        children: [
          link(id: "site-favicon", rel: "icon", type: "image/svg+xml", href: "/byline_favicon.svg"),
          link(rel: "stylesheet", href: "/styles/byline.css"),
        ],
      ),
      div(id: "top", classes: "by-page", [
        const BylineHeader(),
        main_([
          _buildHero(),
          _buildFeaturesIntro(),
          for (var c = 0; c < BylineCatalog.chapters.length; c++)
            _buildChapterSection(
              chapter: BylineCatalog.chapters[c],
              chapterIndex: c,
            ),
          _buildHighlightsSection(),
          _buildSuperEditorSection(),
        ]),
        _buildFooter(),
      ]),
    ]);
  }

  Component _buildHero() {
    return section(classes: "by-hero", [
      const div(classes: "by-container by-hero-top", [
        div(classes: "by-hero-grid", [
          div(classes: "by-hero-copy", [
            div(classes: "by-hero-eyebrow", [
              span(classes: "by-hero-dot", []),
              span(classes: "by-hero-eyebrow-text", [Component.text("INDEPENDENT STORY EDITOR")]),
            ]),
            h1(classes: "by-hero-title", [Component.text("Premium independent publishing.")]),
            p(classes: "by-hero-subtitle", [
              Component.text(
                "A quiet writing room for essays, journalism, and visual stories—where clear typography and effortless publishing stay front and center.",
              ),
            ]),
            div(classes: "by-hero-actions", [
              a(href: "#features", classes: "by-btn-primary", [Component.text("Start exploring")]),
              a(href: "#super-editor", classes: "by-hero-secondary-link", [
                Component.text("Built with Super Editor ↓"),
              ]),
            ]),
          ]),
          div(classes: "by-hero-art", [
            RawText(_editorialIllustrationSvg),
          ]),
        ]),
      ]),
      const div(classes: "by-hero-window-section", [
        div(classes: "by-hero-window-shell", [
          div(classes: "by-hero-window-frame", [
            img(
              src: BylineCatalog.heroImageUrl,
              alt: "Byline editorial story editor workspace window",
              classes: "by-hero-window-img",
              width: 1200,
              height: 760,
            ),
          ]),
        ]),
      ]),
      div(classes: "by-pillars-band", [
        div(classes: "by-container by-pillars-inner", [
          for (final pillar in BylineCatalog.pillars)
            div(classes: "by-pillar", [
              div(classes: "by-pillar-num", [Component.text(pillar.number)]),
              h2(classes: "by-pillar-title", [Component.text(pillar.title)]),
              p(classes: "by-pillar-body", [Component.text(pillar.body)]),
            ]),
        ]),
      ]),
    ]);
  }

  Component _buildFeaturesIntro() {
    return section(id: "features", classes: "by-features-intro", [
      div(classes: "by-container by-features-intro-inner", [
        const div(classes: "by-eyebrow-accent", [Component.text("INSIDE THE EDITOR")]),
        const h2(classes: "by-intro-title", [Component.text("Every detail tuned for long-form writing.")]),
        const p(classes: "by-intro-subtitle", [
          Component.text(
            "Explore live recordings of Byline in motion—from positional story headers and pull quotes to breakout photography, copy-desk safeguards, and publishing.",
          ),
        ]),
        nav(
          classes: "by-chapter-nav",
          attributes: const {"aria-label": "Feature chapters"},
          [
            for (final chapter in BylineCatalog.chapters)
              a(href: "#${chapter.id}", classes: "by-chapter-jump", [
                span(classes: "by-chapter-jump-top", [
                  span(classes: "by-chapter-jump-num", [Component.text(chapter.number)]),
                  const span(classes: "by-chapter-jump-arrow-mobile", [RawText(_southArrowSvg)]),
                ]),
                span(classes: "by-chapter-jump-label", [Component.text(chapter.shortTitle)]),
                span(classes: "by-chapter-jump-count", [
                  Component.text(
                    chapter.features.length == 1 ? "1 demo" : "${chapter.features.length} demos",
                  ),
                ]),
                const span(classes: "by-chapter-jump-arrow", [RawText(_southArrowSvg)]),
              ]),
          ],
        ),
      ]),
    ]);
  }

  Component _buildChapterSection({
    required BylineChapter chapter,
    required int chapterIndex,
  }) {
    final isWhiteBand = chapterIndex.isOdd;

    return section(
      id: chapter.id,
      classes: isWhiteBand ? "by-chapter by-chapter--white" : "by-chapter by-chapter--canvas",
      [
        div(classes: "by-container by-chapter-inner", [
          div(classes: "by-chapter-folio", [
            span(classes: "by-chapter-folio-label", [Component.text("CHAPTER ${chapter.number}")]),
            const span(classes: "by-chapter-folio-rule", []),
          ]),
          h2(classes: "by-chapter-title", [Component.text(chapter.title)]),
          p(classes: "by-chapter-subtitle", [Component.text(chapter.subtitle)]),
          div(classes: "by-feature-list", [
            for (var i = 0; i < chapter.features.length; i++) ...[
              if (i > 0) const hr(classes: "by-feature-divider"),
              _buildFeatureRow(
                feature: chapter.features[i],
                reverseOnDesktop: (chapterIndex + i).isOdd,
              ),
            ],
          ]),
        ]),
      ],
    );
  }

  Component _buildFeatureRow({
    required BylineFeature feature,
    required bool reverseOnDesktop,
  }) {
    return article(
      id: feature.id,
      classes: reverseOnDesktop ? "by-feature-row by-feature-row--reverse" : "by-feature-row",
      [
        div(classes: "by-feature-copy", [
          div(classes: "by-feature-eyebrow", [Component.text(feature.eyebrow)]),
          h3(classes: "by-feature-title", [Component.text(feature.title)]),
          p(classes: "by-feature-desc", [Component.text(feature.description)]),
          ul(classes: "by-feature-bullets", [
            for (final bullet in feature.bullets)
              li(classes: "by-feature-bullet", [
                const span(classes: "by-feature-bullet-dot", []),
                span(classes: "by-feature-bullet-text", [Component.text(bullet)]),
              ]),
          ]),
        ]),
        div(classes: "by-feature-stage", [
          LoopingFeatureVideo(
            videoUrl: feature.videoUrl,
            aspectRatio: feature.aspectRatio,
            semanticLabel: feature.title,
            borderRadius: 0,
            backgroundColor: feature.canvasColor,
            classes: "by-feature-video",
          ),
        ]),
      ],
    );
  }

  Component _buildHighlightsSection() {
    return section(id: "why-byline", classes: "by-highlights", [
      div(classes: "by-container by-highlights-inner", [
        const div(classes: "by-eyebrow-accent", [Component.text("WHY BYLINE")]),
        const h2(classes: "by-highlights-title", [
          Component.text("Designed for writers who care how every page reads."),
        ]),
        div(classes: "by-highlights-grid", [
          for (final item in BylineCatalog.highlights)
            article(classes: "by-highlight-card", [
              div(classes: "by-highlight-icon", [RawText(item.iconSvg)]),
              div(classes: "by-highlight-content", [
                h3(classes: "by-highlight-title", [Component.text(item.title)]),
                p(classes: "by-highlight-body", [Component.text(item.body)]),
              ]),
            ]),
        ]),
      ]),
    ]);
  }

  Component _buildSuperEditorSection() {
    return section(id: "super-editor", classes: "by-dark-band", [
      div(classes: "by-container by-dark-band-inner", [
        const div(classes: "by-dark-eyebrow", [Component.text("BUILT WITH SUPER EDITOR")]),
        const h2(classes: "by-dark-title", [Component.text("Build a publishing editor like Byline.")]),
        const p(classes: "by-dark-desc", [
          Component.text(
            "Every positional heading, drop cap, breakout photograph, TK gutter reminder, and dark-mode transition in Byline was built with Flutter and Super Editor—custom document layout with zero WebViews.",
          ),
        ]),
        const div(classes: "by-dark-actions", [
          a(href: "/", classes: "by-dark-btn by-dark-btn--filled", [
            Component.text("Explore Super Editor"),
          ]),
          a(
            href: "https://supereditor.dev",
            target: Target.blank,
            classes: "by-dark-btn by-dark-btn--outline",
            attributes: {"rel": "noopener noreferrer"},
            [Component.text("Visit SuperEditor.dev")],
          ),
        ]),
        const hr(classes: "by-dark-divider"),
        div(classes: "by-dev-grid", [
          for (final card in BylineCatalog.developerResources)
            a(
              href: card.url,
              target: Target.blank,
              classes: "by-dev-card",
              attributes: const {"rel": "noopener noreferrer"},
              [
                div(classes: "by-dev-card-head", [
                  h3(classes: "by-dev-card-title", [Component.text(card.title)]),
                  const span(classes: "by-dev-card-arrow", [RawText(_northEastArrowSvg)]),
                ]),
                p(classes: "by-dev-card-desc", [Component.text(card.description)]),
              ],
            ),
        ]),
      ]),
    ]);
  }

  Component _buildFooter() {
    return const footer(classes: "by-footer", [
      div(classes: "by-container by-footer-inner", [
        div(classes: "by-footer-brand", [
          BylineWordmark(iconSize: 28, classes: "by-footer-wordmark"),
          p(classes: "by-footer-tagline", [
            Component.text(
              "Premium independent publishing—quiet writing tools, broadsheet typography, and seamless story previews.",
            ),
          ]),
          p(classes: "by-footer-meta", [
            Component.text("An interactive showcase built with Super Editor."),
          ]),
        ]),
        div(classes: "by-footer-columns", [
          div(classes: "by-footer-col", [
            h3(classes: "by-footer-heading", [Component.text("BYLINE")]),
            a(href: "#features", classes: "by-footer-link", [Component.text("Features")]),
            a(href: "#publishing", classes: "by-footer-link", [Component.text("Publishing")]),
            a(href: "#why-byline", classes: "by-footer-link", [Component.text("Why Byline")]),
            a(href: "#super-editor", classes: "by-footer-link", [Component.text("Super Editor")]),
          ]),
          div(classes: "by-footer-col", [
            h3(classes: "by-footer-heading", [Component.text("RESOURCES")]),
            a(href: "/", classes: "by-footer-link", [Component.text("SuperEditor.dev")]),
            a(
              href: "https://github.com/superlistapp/super_editor",
              target: Target.blank,
              classes: "by-footer-link",
              attributes: {"rel": "noopener noreferrer"},
              [Component.text("GitHub")],
            ),
            a(
              href: "https://pub.dev/packages/super_editor",
              target: Target.blank,
              classes: "by-footer-link",
              attributes: {"rel": "noopener noreferrer"},
              [Component.text("pub.dev")],
            ),
            a(
              href: "https://discord.gg/8hna2VD32s",
              target: Target.blank,
              classes: "by-footer-link",
              attributes: {"rel": "noopener noreferrer"},
              [Component.text("Discord")],
            ),
          ]),
        ]),
      ]),
    ]);
  }
}
