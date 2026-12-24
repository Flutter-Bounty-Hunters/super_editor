import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/elephant/elephant_features_data.dart";
import "package:website/elephant/elephant_logo.dart";
import "package:website/shared/looping_video.dart";

/// Centered intro header + chapter quick-jump pills introducing the 16 feature demos.
class ElephantFeaturesIntro extends StatelessComponent {
  const ElephantFeaturesIntro({super.key});

  @override
  Component build(BuildContext context) {
    return section(id: "features", classes: "el-features-intro", [
      div(classes: "el-editorial-container", [
        const ElephantLogoMark(size: 38, classes: "el-intro-mark"),
        const h2(classes: "el-intro-title", [
          Component.text("Because an elephant never forgets."),
        ]),
        const p(classes: "el-intro-subtitle", [
          Component.text(
            "Explore all 16 live feature demos below—each recorded straight from our Flutter "
            "workspace to show what’s possible when you build on Super Editor.",
          ),
        ]),
        div(classes: "el-chapter-pills", [
          for (final chapter in ElephantCatalog.chapters)
            a(href: "#chapter-${chapter.id}", classes: "el-chapter-pill", [
              span(classes: "el-chapter-pill-label", [Component.text(chapter.label)]),
              span(classes: "el-chapter-pill-count", [Component.text("${chapter.features.length}")]),
            ]),
        ]),
        div(classes: "el-mobile-chapter-grid", [
          for (var i = 0; i < ElephantCatalog.chapters.length; i++)
            a(href: "#chapter-${ElephantCatalog.chapters[i].id}", classes: "el-mobile-chapter-tile", [
              span(classes: "el-mobile-chapter-num", [Component.text("0${i + 1}")]),
              span(classes: "el-mobile-chapter-label", [Component.text(ElephantCatalog.chapters[i].label)]),
              span(classes: "el-mobile-chapter-count", [
                Component.text("${ElephantCatalog.chapters[i].features.length} demos ↓"),
              ]),
            ]),
        ]),
      ]),
    ]);
  }
}

/// Editorial chapter banner dividing the alternating feature sections into thematic groups.
class ElephantChapterHeader extends StatelessComponent {
  const ElephantChapterHeader({
    super.key,
    required this.chapter,
    required this.chapterIndex,
  });

  final ElephantFeatureChapter chapter;
  final int chapterIndex;

  @override
  Component build(BuildContext context) {
    return div(id: "chapter-${chapter.id}", classes: "el-chapter-header", [
      div(classes: "el-editorial-container", [
        div(classes: "el-chapter-eyebrow", [
          Component.text("CHAPTER 0${chapterIndex + 1} · ${chapter.label.toUpperCase()}"),
        ]),
        h2(classes: "el-chapter-title", [Component.text(chapter.title)]),
        p(classes: "el-chapter-subtitle", [Component.text(chapter.subtitle)]),
      ]),
    ]);
  }
}

/// Alternating two-column feature showcase pairing editorial copy with a pastel-backed
/// looping demo video card.
class ElephantFeatureRow extends StatelessComponent {
  const ElephantFeatureRow({
    super.key,
    required this.feature,
    required this.videoOnLeft,
  });

  final ElephantFeatureItem feature;
  final bool videoOnLeft;

  @override
  Component build(BuildContext context) {
    final styleMod = feature.backdropStyle.cssModifier;
    final rowClasses = videoOnLeft ? "el-feature-grid el-feature-grid--reversed" : "el-feature-grid";

    return section(classes: "el-feature-row", [
      div(classes: "el-container", [
        div(classes: rowClasses, [
          div(classes: "el-feature-copy", [
            div(classes: "el-feature-eyebrow-row", [
              span(classes: "el-feature-num el-pastel-$styleMod", [
                Component.text(feature.number),
              ]),
              span(classes: "el-feature-eyebrow", [
                Component.text(feature.eyebrow),
              ]),
            ]),
            h3(classes: "el-feature-title", [Component.text(feature.title)]),
            p(classes: "el-feature-desc", [Component.text(feature.description)]),
            ul(classes: "el-feature-bullets", [
              for (final bullet in feature.bullets)
                li(classes: "el-feature-bullet", [
                  span(classes: "el-bullet-dot el-dot-$styleMod", const []),
                  span(classes: "el-bullet-text", [Component.text(bullet)]),
                ]),
            ]),
          ]),
          div(classes: "el-video-stage el-stage-$styleMod", [
            div(classes: "el-organic-backdrop", [
              RawText(_buildOrganicBackdropSvg(
                fillHex: feature.backdropStyle.fillHex,
                accentHex: feature.backdropStyle.accentHex,
                variant: feature.shapeVariant,
              )),
            ]),
            div(classes: "el-video-card", [
              LoopingFeatureVideo(
                videoUrl: feature.videoUrl,
                aspectRatio: feature.aspectRatio,
                semanticLabel: "${feature.title} demo video",
                borderRadius: 12,
                maxHeight: 440,
                backgroundColor: "#FFFFFF",
                classes: "el-video-frame",
              ),
            ]),
          ]),
        ]),
      ]),
    ]);
  }
}

String _buildOrganicBackdropSvg({
  required String fillHex,
  required String accentHex,
  required int variant,
}) {
  final shapes = switch (variant % 5) {
    0 => '''
<path fill="$fillHex" d="M 100 56 C 360 -14, 780 28, 940 154 C 1030 294, 980 546, 840 644 C 620 728, 220 686, 60 574 C -20 434, -10 168, 100 56 Z"/>
<circle cx="930" cy="84" r="52" fill="$accentHex" fill-opacity="0.24"/>''',
    1 => '''
<rect x="20" y="28" width="920" height="644" rx="56" ry="56" fill="$fillHex"/>
<circle cx="80" cy="630" r="63" fill="$accentHex" fill-opacity="0.24"/>''',
    2 => '''
<path fill="$fillHex" d="M 180 35 C 480 0, 860 42, 960 238 C 1020 420, 900 644, 660 679 C 380 714, 80 644, 30 462 C -20 266, 20 70, 180 35 Z"/>
<circle cx="920" cy="602" r="56" fill="$accentHex" fill-opacity="0.24"/>''',
    3 => '''
<rect x="60" y="14" width="920" height="616" rx="62" ry="62" fill="$fillHex"/>
<circle cx="100" cy="84" r="60" fill="$accentHex" fill-opacity="0.24"/>''',
    _ => '''
<path fill="$fillHex" d="M 120 98 C 340 -7, 720 7, 920 112 C 1020 252, 960 518, 800 658 C 560 721, 180 672, 50 532 C -30 378, 0 168, 120 98 Z"/>
<circle cx="900" cy="105" r="52" fill="$accentHex" fill-opacity="0.24"/>''',
  };

  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 700" '
      'preserveAspectRatio="none" aria-hidden="true">$shapes</svg>';
}
