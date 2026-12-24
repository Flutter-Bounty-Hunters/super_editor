import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/shared/looping_video.dart";
import "package:website/super_docs/super_docs_data.dart";
import "package:website/super_docs/super_docs_header.dart";
import "package:website/super_docs/super_docs_logo.dart";

/// Marketing showcase webpage for Super Docs ("Documents built to think together."),
/// a collaborative document editor built with Flutter and Super Editor.
class SuperDocsPage extends StatelessComponent {
  static const routeName = "/super-docs";

  static const _arrowDownSvg =
      '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 5v14M6 13l6 6 6-6"/></svg>';

  static const _southArrowSmallSvg =
      '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 5v14M6 13l6 6 6-6"/></svg>';

  static const _arrowForwardSvg =
      '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12h14M13 6l6 6-6 6"/></svg>';

  static const _checkCircleSvg =
      '<svg width="17" height="17" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm-1.41 14.41L6.7 12.53a1 1 0 0 1 1.41-1.41l2.48 2.47 5.3-5.3a1 1 0 1 1 1.41 1.41l-6.01 6.01a1 1 0 0 1-1.41 0z"/></svg>';

  const SuperDocsPage({super.key});

  @override
  Component build(BuildContext context) {
    return Component.fragment([
      const Document.head(
        title: "Super Docs — Documents built to think together.",
        meta: {
          "description":
              "Draft effortlessly with live Markdown, Smart Chips, multi-tab outlines, tracked suggestions, and inline review—all inside one fluid workspace.",
        },
        children: [
          link(id: "site-favicon", rel: "icon", type: "image/svg+xml", href: "/super_docs_favicon.svg"),
          link(rel: "stylesheet", href: "/styles/super_docs.css"),
        ],
      ),
      div(id: "top", classes: "sd-page", [
        const SuperDocsHeader(),
        main_([
          _buildHero(),
          _buildFeaturesIntro(),
          for (var c = 0; c < SuperDocsCatalog.chapters.length; c++)
            _buildChapterSection(
              chapter: SuperDocsCatalog.chapters[c],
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
    return section(classes: "sd-hero", [
      div(classes: "sd-hero-lockup", [
        div(classes: "sd-brand-pill", [
          span(classes: "sd-brand-pill-mark", [RawText(superDocsLogoMarkSvg(size: 18))]),
          const span(classes: "sd-brand-pill-text", [Component.text("Super Docs")]),
        ]),
        const h1(classes: "sd-hero-title", [Component.text("Documents built to think together.")]),
        const p(classes: "sd-hero-subtitle", [
          Component.text(
            "Draft effortlessly with live Markdown, Smart Chips, multi-tab outlines, "
            "tracked suggestions, and inline review—all inside one fluid workspace.",
          ),
        ]),
        const div(classes: "sd-hero-actions", [
          a(href: "#features", classes: "sd-btn-primary", [
            span([Component.text("Explore features")]),
            span(classes: "sd-btn-icon", [RawText(_arrowDownSvg)]),
          ]),
          a(href: "#super-editor", classes: "sd-btn-secondary", [
            span([Component.text("Built with Super Editor")]),
            span(classes: "sd-btn-icon", [RawText(_southArrowSmallSvg)]),
          ]),
        ]),
      ]),
      const div(classes: "sd-hero-window-section", [
        div(classes: "sd-hero-window-shell", [
          div(classes: "sd-hero-window-stage", [
            div(classes: "sd-hero-window-frame", [
              img(
                src: SuperDocsCatalog.heroImageUrl,
                alt: "Super Docs collaborative document workspace window",
                classes: "sd-hero-window-img",
                width: 2400,
                height: 1520,
              ),
            ]),
          ]),
        ]),
      ]),
      div(classes: "sd-container sd-pillars-wrap", [
        div(classes: "sd-pillars-grid", [
          for (final pillar in SuperDocsCatalog.pillars)
            article(classes: "sd-pillar-card", [
              div(classes: "sd-icon-badge", [RawText(pillar.iconSvg)]),
              h2(classes: "sd-pillar-title", [Component.text(pillar.title)]),
              p(classes: "sd-pillar-desc", [Component.text(pillar.description)]),
            ]),
        ]),
      ]),
    ]);
  }

  Component _buildFeaturesIntro() {
    return section(id: "features", classes: "sd-features-intro", [
      div(classes: "sd-container sd-features-intro-inner", [
        const div(classes: "sd-eyebrow", [Component.text("EXPLORE SUPER DOCS")]),
        const h2(classes: "sd-intro-title", [
          Component.text("Every tool your team reaches for, right in the page."),
        ]),
        const p(classes: "sd-intro-subtitle", [
          Component.text(
            "Jump straight to any workflow below to watch real interactions in action—from "
            "live Markdown and draggable rulers to Smart Chips, tables, and Suggesting mode.",
          ),
        ]),
        nav(
          classes: "sd-chapter-nav",
          attributes: const {"aria-label": "Feature chapters"},
          [
            for (final chapter in SuperDocsCatalog.chapters)
              a(href: "#${chapter.id}", classes: "sd-chapter-jump", [
                span(classes: "sd-chapter-jump-top", [
                  span(classes: "sd-chapter-jump-num", [Component.text(chapter.number)]),
                  const span(classes: "sd-chapter-jump-arrow-mobile", [RawText(_southArrowSmallSvg)]),
                ]),
                span(classes: "sd-chapter-jump-label", [Component.text(chapter.shortLabel)]),
                span(classes: "sd-chapter-jump-count", [
                  Component.text("${chapter.features.length} demos"),
                ]),
                const span(classes: "sd-chapter-jump-arrow", [RawText(_southArrowSmallSvg)]),
              ]),
          ],
        ),
      ]),
    ]);
  }

  Component _buildChapterSection({
    required SuperDocsFeatureChapter chapter,
    required int chapterIndex,
  }) {
    final isTintedBand = chapterIndex.isOdd;

    return section(
      id: chapter.id,
      classes: isTintedBand ? "sd-chapter sd-chapter--tint" : "sd-chapter sd-chapter--canvas",
      [
        div(classes: "sd-container sd-chapter-inner", [
          div(classes: "sd-chapter-header", [
            span(classes: "sd-chapter-eyebrow-pill", [Component.text(chapter.eyebrow)]),
            h2(classes: "sd-chapter-title", [Component.text(chapter.title)]),
            p(classes: "sd-chapter-subtitle", [Component.text(chapter.subtitle)]),
          ]),
          div(classes: "sd-feature-list", [
            for (var i = 0; i < chapter.features.length; i++)
              _buildFeatureRow(
                feature: chapter.features[i],
                videoOnRight: (chapterIndex + i).isEven,
              ),
          ]),
        ]),
      ],
    );
  }

  Component _buildFeatureRow({
    required SuperDocsFeatureDemo feature,
    required bool videoOnRight,
  }) {
    return article(
      id: feature.id,
      classes: videoOnRight ? "sd-feature-row" : "sd-feature-row sd-feature-row--reverse",
      [
        div(classes: "sd-feature-copy", [
          h3(classes: "sd-feature-title", [Component.text(feature.title)]),
          p(classes: "sd-feature-desc", [Component.text(feature.description)]),
          ul(classes: "sd-feature-bullets", [
            for (final bullet in feature.bullets)
              li(classes: "sd-feature-bullet", [
                const span(classes: "sd-feature-bullet-icon", [RawText(_checkCircleSvg)]),
                span(classes: "sd-feature-bullet-text", [Component.text(bullet)]),
              ]),
          ]),
        ]),
        div(classes: "sd-feature-stage", [
          div(classes: "sd-feature-stage-inner", [
            LoopingFeatureVideo(
              videoUrl: feature.videoUrl,
              aspectRatio: feature.aspectRatio,
              semanticLabel: feature.title,
              borderRadius: 11,
              backgroundColor: "#FFFFFF",
              classes: "sd-feature-video",
            ),
          ]),
        ]),
      ],
    );
  }

  Component _buildHighlightsSection() {
    return section(id: "why-super-docs", classes: "sd-highlights", [
      div(classes: "sd-container sd-highlights-inner", [
        const div(classes: "sd-highlights-header", [
          div(classes: "sd-eyebrow", [Component.text("WHY SUPER DOCS")]),
          h2(classes: "sd-highlights-title", [
            Component.text("Thoughtful details—built for real work."),
          ]),
          p(classes: "sd-highlights-subtitle", [
            Component.text(
              "Designed for teams who live inside long-form specs, meeting notes, and living project plans every day.",
            ),
          ]),
        ]),
        div(classes: "sd-highlights-grid", [
          for (final item in SuperDocsCatalog.highlights)
            article(classes: "sd-highlight-card", [
              div(classes: "sd-icon-badge sd-highlight-icon", [RawText(item.iconSvg)]),
              div(classes: "sd-highlight-content", [
                h3(classes: "sd-highlight-title", [Component.text(item.title)]),
                p(classes: "sd-highlight-desc", [Component.text(item.description)]),
              ]),
            ]),
        ]),
      ]),
    ]);
  }

  Component _buildSuperEditorSection() {
    return section(id: "super-editor", classes: "sd-spotlight", [
      div(classes: "sd-container sd-spotlight-inner", [
        const span(classes: "sd-spotlight-pill", [Component.text("BUILT WITH SUPER EDITOR")]),
        const h2(classes: "sd-spotlight-title", [Component.text("Build an editor like Super Docs.")]),
        const p(classes: "sd-spotlight-desc", [
          Component.text(
            "Super Docs is built with Super Editor—the open-source rich text and document "
            "editing toolkit for Flutter. Create custom inline chips, rulers, tables, "
            "comments, and collaborative workspaces with full layout control.",
          ),
        ]),
        const div(classes: "sd-spotlight-actions", [
          a(href: "/", classes: "sd-spotlight-btn sd-spotlight-btn--primary", [
            Component.text("Explore Super Editor"),
          ]),
          a(
            href: "https://supereditor.dev",
            target: Target.blank,
            classes: "sd-spotlight-btn sd-spotlight-btn--secondary",
            attributes: {"rel": "noopener noreferrer"},
            [Component.text("Visit SuperEditor.dev")],
          ),
        ]),
        div(classes: "sd-community-grid", [
          for (final card in SuperDocsCatalog.communityCards)
            a(
              href: card.url,
              target: Target.blank,
              classes: "sd-community-card",
              attributes: const {"rel": "noopener noreferrer"},
              [
                div(classes: "sd-community-icon", [RawText(card.iconSvg)]),
                h3(classes: "sd-community-title", [Component.text(card.title)]),
                p(classes: "sd-community-desc", [Component.text(card.description)]),
                span(classes: "sd-community-cta", [
                  span([Component.text(card.cta)]),
                  const span(classes: "sd-community-cta-arrow", [RawText(_arrowForwardSvg)]),
                ]),
              ],
            ),
        ]),
      ]),
    ]);
  }

  Component _buildFooter() {
    return const footer(classes: "sd-footer", [
      div(classes: "sd-container sd-footer-inner", [
        div(classes: "sd-footer-top", [
          div(classes: "sd-footer-brand", [
            SuperDocsWordmark(markSize: 26, classes: "sd-footer-wordmark"),
            p(classes: "sd-footer-tagline", [
              Component.text("A collaborative document showcase built with Flutter and Super Editor."),
            ]),
          ]),
          div(classes: "sd-footer-columns", [
            div(classes: "sd-footer-col", [
              h3(classes: "sd-footer-heading", [Component.text("Super Docs")]),
              a(href: "#features", classes: "sd-footer-link", [Component.text("Features")]),
              a(href: "#why-super-docs", classes: "sd-footer-link", [Component.text("Why Super Docs")]),
              a(href: "#super-editor", classes: "sd-footer-link", [Component.text("Community")]),
            ]),
            div(classes: "sd-footer-col", [
              h3(classes: "sd-footer-heading", [Component.text("Super Editor")]),
              a(href: "/", classes: "sd-footer-link", [Component.text("SuperEditor.dev")]),
              a(
                href: "https://github.com/superlistapp/super_editor",
                target: Target.blank,
                classes: "sd-footer-link",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("GitHub")],
              ),
              a(
                href: "https://pub.dev/packages/super_editor",
                target: Target.blank,
                classes: "sd-footer-link",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("pub.dev")],
              ),
              a(
                href: "https://discord.gg/8hna2VD32s",
                target: Target.blank,
                classes: "sd-footer-link",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("Discord")],
              ),
            ]),
          ]),
        ]),
        hr(classes: "sd-footer-divider"),
        p(classes: "sd-footer-colophon", [
          Component.text("Super Docs — Showcase built with Super Editor for Flutter."),
        ]),
      ]),
    ]);
  }
}
