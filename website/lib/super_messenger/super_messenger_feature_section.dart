import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/shared/looping_video.dart";
import "package:website/super_messenger/super_messenger_features_data.dart";

/// Intro banner and chapter jump strip opening the feature showcase gallery.
class SuperMessengerFeaturesIntro extends StatelessComponent {
  const SuperMessengerFeaturesIntro({super.key});

  @override
  Component build(BuildContext context) {
    return section(id: "features", classes: "sm-features-intro", [
      div(classes: "sm-container sm-features-intro-inner", [
        const p(classes: "sm-eyebrow", [Component.text("EXPLORE SUPER MESSENGER")]),
        const h2(classes: "sm-section-title", [Component.text("Every message, elevated.")]),
        const p(classes: "sm-section-subtitle", [
          Component.text(
            "Fourteen focused demos showcasing expressive text, inline replies, "
            "celebrations, polls, voice notes, and living backdrops.",
          ),
        ]),
        nav(
          classes: "sm-chapter-jump-list",
          attributes: const {"aria-label": "Feature chapters"},
          [
            for (final chapter in SuperMessengerCatalog.chapters)
              a(href: "#${chapter.id}", classes: "sm-chapter-pill", [
                span(classes: "sm-chapter-pill-num", [Component.text(chapter.number)]),
                span(classes: "sm-chapter-pill-label", [Component.text(chapter.shortLabel)]),
                span(classes: "sm-chapter-pill-count", [
                  Component.text("${chapter.features.length} demos"),
                ]),
                const span(classes: "sm-chapter-pill-arrow", [
                  RawText(SuperMessengerCatalog.arrowDownIconSvg),
                ]),
              ]),
          ],
        ),
      ]),
    ]);
  }
}

/// Renders one narrative chapter of Super Messenger feature demos in a crisp
/// light bento grid tailored specifically to portrait phone demo clips.
class SuperMessengerChapterSection extends StatelessComponent {
  const SuperMessengerChapterSection({
    super.key,
    required this.chapter,
    required this.chapterIndex,
  });

  final SuperMessengerChapter chapter;
  final int chapterIndex;

  @override
  Component build(BuildContext context) {
    final features = chapter.features;
    final hasFeaturedLead = features.length.isOdd;
    final pairedFeatures = hasFeaturedLead ? features.sublist(1) : features;

    return section(id: chapter.id, classes: "sm-chapter", [
      div(classes: "sm-container sm-chapter-inner", [
        div(classes: "sm-chapter-header", [
          span(classes: "sm-chapter-badge", [
            Component.text("CHAPTER ${chapter.number}"),
          ]),
          h2(classes: "sm-chapter-title", [Component.text(chapter.title)]),
          p(classes: "sm-chapter-subtitle", [Component.text(chapter.subtitle)]),
        ]),
        div(classes: "sm-bento-stack", [
          if (hasFeaturedLead)
            _FeaturedHorizontalBentoCard(
              feature: features.first,
              mediaOnLeft: chapterIndex.isOdd,
            ),
          if (pairedFeatures.isNotEmpty)
            div(classes: "sm-bento-pair-grid", [
              for (final feature in pairedFeatures)
                _VerticalBentoCard(feature: feature),
            ]),
        ]),
      ]),
    ]);
  }
}

class _FeaturedHorizontalBentoCard extends StatelessComponent {
  const _FeaturedHorizontalBentoCard({
    required this.feature,
    required this.mediaOnLeft,
  });

  final SuperMessengerFeature feature;
  final bool mediaOnLeft;

  @override
  Component build(BuildContext context) {
    final cardClass = mediaOnLeft
        ? "sm-bento-card sm-bento-featured is-media-left"
        : "sm-bento-card sm-bento-featured";

    return article(id: feature.id, classes: cardClass, [
      div(classes: "sm-bento-featured-copy", [
        _FeatureCopyBlock(feature: feature, isFeatured: true),
      ]),
      div(classes: "sm-bento-featured-media", [
        _PhoneDemoFrame(feature: feature),
      ]),
    ]);
  }
}

class _VerticalBentoCard extends StatelessComponent {
  const _VerticalBentoCard({required this.feature});

  final SuperMessengerFeature feature;

  @override
  Component build(BuildContext context) {
    return article(id: feature.id, classes: "sm-bento-card sm-bento-vertical", [
      _FeatureCopyBlock(feature: feature, isFeatured: false),
      div(classes: "sm-bento-vertical-media", [
        _PhoneDemoFrame(feature: feature),
      ]),
    ]);
  }
}

class _FeatureCopyBlock extends StatelessComponent {
  const _FeatureCopyBlock({
    required this.feature,
    required this.isFeatured,
  });

  final SuperMessengerFeature feature;
  final bool isFeatured;

  @override
  Component build(BuildContext context) {
    return div(classes: "sm-feature-copy", [
      h3(
        classes: isFeatured ? "sm-feature-title is-featured" : "sm-feature-title",
        [Component.text(feature.title)],
      ),
      p(
        classes: isFeatured ? "sm-feature-desc is-featured" : "sm-feature-desc",
        [Component.text(feature.description)],
      ),
      if (feature.bullets.isNotEmpty)
        ul(classes: "sm-feature-bullets", [
          for (final bullet in feature.bullets)
            li(classes: "sm-feature-bullet", [
              const span(classes: "sm-bullet-icon", [
                RawText(SuperMessengerCatalog.checkCircleIconSvg),
              ]),
              span(classes: "sm-bullet-text", [Component.text(bullet)]),
            ]),
        ]),
    ]);
  }
}

class _PhoneDemoFrame extends StatelessComponent {
  const _PhoneDemoFrame({required this.feature});

  final SuperMessengerFeature feature;

  @override
  Component build(BuildContext context) {
    return div(classes: "sm-demo-frame", [
      LoopingFeatureVideo(
        videoUrl: feature.videoUrl,
        aspectRatio: feature.aspectRatio,
        semanticLabel: feature.title,
        borderRadius: 20,
        backgroundColor: "#ffffff",
      ),
    ]);
  }
}
