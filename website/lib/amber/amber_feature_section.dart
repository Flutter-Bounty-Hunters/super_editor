import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/amber/amber_features_data.dart";
import "package:website/shared/looping_video.dart";

/// Intro banner and chapter quick-jump bar modeled after obsidian.md's
/// "Spark ideas." section header.
class AmberFeaturesIntro extends StatelessComponent {
  static const _arrowDownSvg =
      '<svg xmlns="http://www.w3.org/2000/svg" width="13" height="13" viewBox="0 0 24 24" '
      'fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" '
      'stroke-linejoin="round" aria-hidden="true">'
      ' <path d="M12 5v14"/><path d="M19 12l-7 7-7-7"/></svg>';

  const AmberFeaturesIntro({super.key});

  @override
  Component build(BuildContext context) {
    return section(id: "features", classes: "am-features-intro", [
      div(classes: "am-container", [
        const div(classes: "am-intro-copy", [
          h2(classes: "am-section-title", [Component.text("Preserve every idea.")]),
          p(classes: "am-intro-subtitle", [
            Component.text(
              "Catch rough sparks, seal structured details, and connect your archive across tabs—everything you need to capture and revisit your best thinking.",
            ),
          ]),
        ]),
        div(classes: "am-chapter-pills", [
          for (var i = 0; i < AmberCatalog.chapters.length; i++)
            a(href: "#chapter-${AmberCatalog.chapters[i].id}", classes: "am-chapter-pill", [
              span(classes: "am-chapter-pill-idx", [
                Component.text((i + 1).toString().padLeft(2, "0")),
              ]),
              span(classes: "am-chapter-pill-label", [
                Component.text(AmberCatalog.chapters[i].label),
              ]),
            ]),
        ]),
        div(classes: "am-chapter-grid-mobile", [
          for (var i = 0; i < AmberCatalog.chapters.length; i++)
            a(href: "#chapter-${AmberCatalog.chapters[i].id}", classes: "am-chapter-card", [
              div(classes: "am-chapter-card-top", [
                span(classes: "am-chapter-card-idx", [
                  Component.text((i + 1).toString().padLeft(2, "0")),
                ]),
                const span(classes: "am-chapter-card-arrow", [RawText(_arrowDownSvg)]),
              ]),
              div(classes: "am-chapter-card-label", [
                Component.text(AmberCatalog.chapters[i].label),
              ]),
              div(classes: "am-chapter-card-count", [
                Component.text("${AmberCatalog.chapters[i].features.length} demos"),
              ]),
            ]),
        ]),
      ]),
    ]);
  }
}

/// Chapter section containing an obsidian.md-styled header and dark `#1F1F1F`
/// hairline-ringed bento feature cards (2-column on desktop, full-width wide
/// card for any trailing odd item, single-column full-width on mobile).
class AmberChapterSection extends StatelessComponent {
  const AmberChapterSection({
    super.key,
    required this.chapter,
    required this.chapterIndex,
  });

  final AmberFeatureChapter chapter;
  final int chapterIndex;

  @override
  Component build(BuildContext context) {
    final chapterNumber = (chapterIndex + 1).toString().padLeft(2, "0");
    final features = chapter.features;
    final hasTrailingOdd = features.length.isOdd;

    return section(id: "chapter-${chapter.id}", classes: "am-chapter-section", [
      div(classes: "am-container", [
        div(classes: "am-chapter-header", [
          div(classes: "am-eyebrow", [
            Component.text("$chapterNumber · ${chapter.label.toUpperCase()}"),
          ]),
          h2(classes: "am-chapter-title", [Component.text(chapter.title)]),
          p(classes: "am-chapter-subtitle", [Component.text(chapter.subtitle)]),
        ]),
        div(classes: "am-bento-grid", [
          for (var i = 0; i < features.length; i++)
            _AmberBentoCard(
              feature: features[i],
              isWide: hasTrailingOdd && i == features.length - 1,
            ),
        ]),
      ]),
    ]);
  }
}

class _AmberBentoCard extends StatelessComponent {
  const _AmberBentoCard({
    required this.feature,
    required this.isWide,
  });

  final AmberFeatureItem feature;
  final bool isWide;

  @override
  Component build(BuildContext context) {
    return article(
      classes: isWide ? "am-bento-card am-bento-card--wide" : "am-bento-card",
      [
        div(classes: "am-bento-copy", [
          div(classes: "am-eyebrow", [
            Component.text("${feature.number} · ${feature.eyebrow}"),
          ]),
          h3(classes: "am-bento-title", [Component.text(feature.title)]),
          p(classes: "am-bento-desc", [Component.text(feature.description)]),
          if (feature.bullets.isNotEmpty)
            ul(classes: "am-bento-bullets", [
              for (final bullet in feature.bullets)
                li(classes: "am-bento-bullet", [
                  const span(classes: "am-bento-dot", []),
                  span(classes: "am-bento-bullet-text", [Component.text(bullet)]),
                ]),
            ]),
        ]),
        div(classes: "am-bento-stage-wrap", [
          div(classes: "am-bento-stage", [
            div(classes: "am-video-frame", [
              LoopingFeatureVideo(
                videoUrl: feature.videoUrl,
                aspectRatio: feature.aspectRatio,
                semanticLabel: "${feature.title} demo",
                borderRadius: 7,
                backgroundColor: "#1C1C1C",
              ),
            ]),
          ]),
        ]),
      ],
    );
  }
}
