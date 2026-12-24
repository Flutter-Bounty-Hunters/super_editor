import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/elemental/elemental_features_data.dart";
import "package:website/shared/looping_video.dart";

/// Section intro & chapter quick-jump bar above the 9 looping feature demos.
class ElementalFeaturesIntro extends StatelessComponent {
  const ElementalFeaturesIntro({super.key});

  @override
  Component build(BuildContext context) {
    return section(id: "features", classes: "eg-features-intro", [
      div(classes: "eg-container eg-features-intro-inner", [
        const p(classes: "eg-eyebrow", [Component.text("INSIDE ELEMENTAL")]),
        const h2(classes: "eg-section-title", [
          Component.text("Every surface built for real engineering flow."),
        ]),
        const p(classes: "eg-section-subtitle", [
          Component.text(
            "Watch how Elemental handles rich prompting, session controls, "
            "live Markdown plans, and inline diff review.",
          ),
        ]),
        nav(
          classes: "eg-chapter-jump-list",
          attributes: const {"aria-label": "Feature chapters"},
          [
            for (final chapter in ElementalCatalog.chapters)
              a(href: "#${chapter.id}", classes: "eg-chapter-chip", [
                span(classes: "eg-chapter-chip-num", [Component.text(chapter.number)]),
                span(classes: "eg-chapter-chip-label", [Component.text(chapter.shortTitle)]),
                span(classes: "eg-chapter-chip-count", [
                  Component.text("· ${chapter.features.length} demos"),
                ]),
                const span(classes: "eg-chapter-chip-arrow", [
                  RawText(ElementalCatalog.arrowDownIconSvg),
                ]),
              ]),
          ],
        ),
      ]),
    ]);
  }
}

/// Renders one narrative chapter and its 3 looping dark-canvas demo cards.
class ElementalChapterSection extends StatelessComponent {
  const ElementalChapterSection({
    super.key,
    required this.chapter,
    required this.chapterIndex,
  });

  final ElementalChapter chapter;
  final int chapterIndex;

  @override
  Component build(BuildContext context) {
    return section(id: chapter.id, classes: "eg-chapter", [
      div(classes: "eg-container eg-chapter-inner", [
        div(classes: "eg-chapter-header", [
          span(classes: "eg-chapter-badge", [
            Component.text("CHAPTER ${chapter.number}"),
          ]),
          h2(classes: "eg-chapter-title", [Component.text(chapter.title)]),
          p(classes: "eg-chapter-subtitle", [Component.text(chapter.subtitle)]),
        ]),
        div(classes: "eg-feature-list", [
          for (var i = 0; i < chapter.features.length; i++)
            _ElementalFeatureCard(
              feature: chapter.features[i],
              mediaOnLeft: (chapterIndex + i).isOdd,
            ),
        ]),
      ]),
    ]);
  }
}

class _ElementalFeatureCard extends StatelessComponent {
  const _ElementalFeatureCard({
    required this.feature,
    required this.mediaOnLeft,
  });

  final ElementalFeature feature;
  final bool mediaOnLeft;

  @override
  Component build(BuildContext context) {
    return article(
      id: feature.id,
      classes: mediaOnLeft ? "eg-feature-card is-media-left" : "eg-feature-card",
      [
        div(classes: "eg-feature-media", [
          div(classes: "eg-video-stage", [
            LoopingFeatureVideo(
              videoUrl: feature.videoPath,
              aspectRatio: feature.aspectRatio,
              semanticLabel: feature.title,
              borderRadius: 16,
              backgroundColor: "#101012",
            ),
          ]),
        ]),
        div(classes: "eg-feature-copy", [
          h3(classes: "eg-feature-title", [Component.text(feature.title)]),
          p(classes: "eg-feature-desc", [Component.text(feature.description)]),
          ul(classes: "eg-feature-bullets", [
            for (final bullet in feature.bullets)
              li(classes: "eg-feature-bullet", [
                const span(classes: "eg-bullet-icon", [
                  RawText(ElementalCatalog.checkCircleIconSvg),
                ]),
                span(classes: "eg-bullet-text", [Component.text(bullet)]),
              ]),
          ]),
        ]),
      ],
    );
  }
}
