import "dart:math" as math;

import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/elemental/elemental_features_data.dart";
import "package:website/elemental/elemental_logo.dart";

/// Hero section featuring the subtle orbital particle field, centered display
/// lockup, full-window Retina app screenshot, and 3-card value-proposition strip.
class ElementalHero extends StatelessComponent {
  static final String _orbitalSvg = _buildOrbitalParticlesSvg();

  static String _buildOrbitalParticlesSvg() {
    const colors = <String>[
      "#0D9488",
      "#14B8A6",
      "#38BDF8",
      "#6366F1",
      "#F59E0B",
    ];
    const width = 1200.0;
    const height = 440.0;
    const centerX = width / 2;
    const centerY = height * 0.48;
    const count = 42;

    final buffer = StringBuffer(
      '<svg class="eg-orbital-svg" viewBox="0 0 1200 440" preserveAspectRatio="xMidYMid slice" aria-hidden="true">',
    );

    for (var i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 2 + (i.isEven ? 0.08 : -0.05);
      final ring = 0.56 + (i % 5) * 0.11;
      final rx = (width * 0.44) * ring;
      final ry = (height * 0.62) * ring;
      final x = centerX + math.cos(angle) * rx;
      final y = centerY + math.sin(angle) * ry;

      final dxNorm = (x - centerX).abs() / (width * 0.30);
      final dyNorm = (y - centerY).abs() / (height * 0.36);
      if (dxNorm < 1.0 && dyNorm < 1.0) {
        continue;
      }

      final color = colors[i % colors.length];
      final opacity = (0.42 - (i % 3) * 0.08).toStringAsFixed(2);
      final strokeWidth = i % 4 == 0 ? "2.6" : "2.0";
      final len = 4.5 + (i % 3) * 2.2;
      final tangent = angle + math.pi * 0.32;
      final x1 = (x - math.cos(tangent) * len * 0.5).toStringAsFixed(1);
      final y1 = (y - math.sin(tangent) * len * 0.5).toStringAsFixed(1);
      final x2 = (x + math.cos(tangent) * len * 0.5).toStringAsFixed(1);
      final y2 = (y + math.sin(tangent) * len * 0.5).toStringAsFixed(1);

      buffer.write(
        '<line x1="$x1" y1="$y1" x2="$x2" y2="$y2" stroke="$color" '
        'stroke-opacity="$opacity" stroke-width="$strokeWidth" stroke-linecap="round"/>',
      );
    }

    buffer.write("</svg>");
    return buffer.toString();
  }

  const ElementalHero({super.key});

  @override
  Component build(BuildContext context) {
    return section(classes: "eg-hero", [
      // Hero copy + subtle orbital particle backdrop (pure white canvas)
      div(classes: "eg-hero-top", [
        div(classes: "eg-orbital-backdrop", [RawText(_orbitalSvg)]),
        const div(classes: "eg-hero-lockup", [
          ElementalWordmark(markSize: 26, fontSize: 21),
          h1(classes: "eg-hero-title", [
            Component.text("Master every element of agentic coding."),
          ]),
          p(classes: "eg-hero-subtitle", [
            Component.text(
              "Elemental unites an @-aware prompt composer, live Markdown artifacts, "
              "and inline diff reviews in one distraction-free desktop workspace.",
            ),
          ]),
          div(classes: "eg-hero-actions", [
            a(href: "#features", classes: "eg-pill-primary", [
              Component.text("Explore features"),
            ]),
            a(href: "#super-editor", classes: "eg-pill-tonal", [
              Component.text("Built with Super Editor"),
            ]),
          ]),
        ]),
      ]),

      // Full-window 2x Retina app screenshot (centered desktop, left-bleed on mobile)
      const div(classes: "eg-hero-window-wrap", [
        div(classes: "eg-hero-window-frame", [
          img(
            src: ElementalCatalog.heroWindowImageAsset,
            alt: "Elemental desktop workspace showing prompt composer, Markdown artifact editor, and review diff",
            classes: "eg-hero-window-img",
            width: 1200,
            height: 760,
          ),
        ]),
      ]),

      // Signature 3-card value-proposition strip
      div(classes: "eg-container eg-pillars-wrap", [
        div(classes: "eg-pillars-grid", [
          for (final pillar in ElementalCatalog.pillars)
            article(classes: "eg-pillar-card", [
              div(classes: "eg-pillar-icon", [RawText(pillar.iconSvg)]),
              h2(classes: "eg-pillar-title", [Component.text(pillar.title)]),
              p(classes: "eg-pillar-desc", [Component.text(pillar.description)]),
            ]),
        ]),
      ]),
    ]);
  }
}
