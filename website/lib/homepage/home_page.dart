import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/homepage/home_data.dart";
import "package:website/homepage/home_header.dart";
import "package:website/homepage/home_hero_showcase.dart";
import "package:website/shared/looping_video.dart";

/// Revamped Super Editor marketing homepage: light print-inspired palette,
/// generous negative space, soft-shadowed visual specimens, and clone proof.
class HomePage extends StatelessComponent {
  static const routeName = "/";
  static const _starIconSvg =
      '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2"/></svg>';
  static const _downloadIconSvg =
      '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>';
  static const _externalArrowSvg =
      '<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><line x1="7" y1="17" x2="17" y2="7"/><polyline points="7 7 17 7 17 17"/></svg>';
  static const _heartIconSvg =
      '<svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M12 21.35l-1.45-1.32C5.4 15.36 2 12.28 2 8.5 2 5.42 4.42 3 7.5 3c1.74 0 3.41.81 4.5 2.09C13.09 3.81 14.76 3 16.5 3 19.58 3 22 5.42 22 8.5c0 3.78-3.4 6.86-8.55 11.54L12 21.35z"/></svg>';
  static const _githubIconSvg =
      '<svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M12 .5C5.65.5.5 5.65.5 12c0 5.08 3.29 9.39 7.86 10.91.58.11.79-.25.79-.56 0-.28-.01-1.02-.02-2-3.2.69-3.88-1.54-3.88-1.54-.52-1.33-1.28-1.69-1.28-1.69-1.05-.71.08-.7.08-.7 1.16.08 1.77 1.19 1.77 1.19 1.03 1.76 2.7 1.25 3.36.96.1-.75.4-1.25.73-1.54-2.55-.29-5.24-1.28-5.24-5.69 0-1.26.45-2.29 1.19-3.09-.12-.29-.52-1.46.11-3.05 0 0 .97-.31 3.17 1.18a11.02 11.02 0 0 1 5.78 0c2.2-1.49 3.17-1.18 3.17-1.18.63 1.59.23 2.76.11 3.05.74.8 1.19 1.83 1.19 3.09 0 4.42-2.69 5.4-5.26 5.68.41.36.78 1.06.78 2.14 0 1.54-.01 2.79-.01 3.17 0 .31.21.67.8.56A11.51 11.51 0 0 0 23.5 12C23.5 5.65 18.35.5 12 .5z"/></svg>';

  const HomePage({super.key});

  @override
  Component build(BuildContext context) {
    return div(classes: "se-page", [
      const Document.head(
        title: "Super Editor — Build any editor or composer in Flutter",
        meta: {
          "description":
              "Open-source Flutter engine for document editing, document viewing, user chat composing, and AI chat composing across desktop, tablet, and phone.",
        },
        children: [
          link(
            id: "site-favicon",
            rel: "icon",
            type: "image/svg+xml",
            href: "/super_editor_favicon.svg",
          ),
          link(rel: "stylesheet", href: "/styles/home.css"),
        ],
      ),
      const HomeHeader(),
      main_([
        _buildHero(),
        _buildTrustStrip(),
        _buildCloneProofSection(),
        _buildCapabilitiesSection(),
        _buildSocialProofSection(),
        _buildSponsorSection(),
        _buildFinalCta(),
      ]),
      _buildFooter(),
    ]);
  }

  Component _buildHero() {
    return const section(classes: "se-section se-hero-section", [
      div(classes: "se-container", [
        div(classes: "se-hero-header", [
          p(classes: "se-eyebrow", [
            Component.text("Flutter Document Editing Toolkit"),
          ]),
          h1(classes: "se-hero-title", [
            Component.text("Build any editor or composer in Flutter."),
          ]),
          p(classes: "se-hero-subtitle", [
            Component.text(
              "From desktop editors and AI composers, to mobile readers and chat—ship great rich text experiences with Flutter, across desktop, tablet, and phone.",
            ),
          ]),
          div(classes: "se-hero-byline-wrap", [
            p(classes: "se-hero-byline", [
              span(classes: "se-hero-byline-label", [Component.text("Created by")]),
              a(
                href: "https://superdeclarative.com",
                target: Target.blank,
                attributes: {"rel": "noopener noreferrer"},
                classes: "se-hero-byline-link",
                [
                  img(
                    src: "/images/matt_carroll_avatar.png",
                    alt: "Matt Carroll",
                    classes: "se-hero-byline-avatar",
                    width: 30,
                    height: 30,
                  ),
                  span(classes: "se-hero-byline-name", [
                    Component.text("Matt Carroll (SuperDeclarative!)"),
                  ]),
                ],
              ),
            ]),
          ]),
        ]),
      ]),
      div(classes: "se-container-wide", [
        HomeHeroShowcase(),
      ]),
    ]);
  }

  Component _buildTrustStrip() {
    return const section(
      classes: "se-trust-strip",
      attributes: {"aria-label": "Platform highlights"},
      [
        div(classes: "se-container", [
          div(classes: "se-trust-grid", [
            div(classes: "se-trust-item", [
              span(classes: "se-trust-value", [Component.text("Pure Flutter")]),
              span(classes: "se-trust-label", [Component.text("Zero WebViews—rendered directly in Flutter")]),
            ]),
            div(classes: "se-trust-item", [
              span(classes: "se-trust-value", [Component.text("All Platforms")]),
              span(classes: "se-trust-label", [Component.text("iOS, Android, macOS, Windows, Linux & Web")]),
            ]),
            div(classes: "se-trust-item", [
              span(classes: "se-trust-value", [Component.text("All Use-Cases")]),
              span(classes: "se-trust-label", [Component.text("Docs, viewers, user chat & AI composers")]),
            ]),
            div(classes: "se-trust-item", [
              span(classes: "se-trust-value", [Component.text("Production Ready")]),
              span(classes: "se-trust-label", [Component.text("Used by companies that ship")]),
            ]),
          ]),
        ]),
      ],
    );
  }

  Component _buildCloneProofSection() {
    return section(id: "clones", classes: "se-section se-clones-section", [
      const div(classes: "se-container", [
        div(classes: "se-section-header", [
          p(classes: "se-kicker", [Component.text("THE PROOF IS IN THE CLONE")]),
          h2(classes: "se-section-title", [
            Component.text("Build how your designers speak."),
          ]),
          p(classes: "se-section-lead", [
            Component.text(
              "Have you ever noticed how Product Managers design composers? They never start from scratch.",
            ),
          ]),
          p(classes: "se-section-lead", [
            Component.text(
              'Product Managers say things like "I want rich text styles like Slack, with the toolbar from Discord, and a bottom sheet like Antigravity".',
            ),
          ]),
          p(classes: "se-section-lead", [
            Component.text(
              "We built clones of popular rich text apps so that you know Super Editor can do what your designers request - match pieces of popular apps.",
            ),
          ]),
        ]),
      ]),
      div(classes: "se-container-wide", [
        div(classes: "se-flagship-list", [
          for (var i = 0; i < HomeCatalog.flagshipClones.length; i++)
            _buildFlagshipCloneRow(HomeCatalog.flagshipClones[i], reverse: i.isOdd),
        ]),
      ]),
      div(classes: "se-container", [
        div(classes: "se-secondary-clones-block", [
          const div(classes: "se-secondary-header", [
            h3(classes: "se-secondary-title", [
              Component.text("Other clones of popular apps"),
            ]),
          ]),
          div(classes: "se-secondary-grid", [
            for (final item in HomeCatalog.secondaryClones) _buildSecondaryCloneCard(item),
          ]),
        ]),
      ]),
    ]);
  }

  Component _buildFlagshipCloneRow(FlagshipCloneItem item, {required bool reverse}) {
    final rowClasses = reverse ? "se-flagship-row se-flagship-row-reverse" : "se-flagship-row";
    final stageClasses = item.isMobileClip
        ? "se-clone-media-stage se-pattern-dots se-clone-media-mobile"
        : "se-clone-media-stage se-pattern-dots";
    final clipFrameClasses = item.isMobileClip
        ? "se-clone-video-shell se-clone-video-phone"
        : item.isDarkClip
        ? "se-clone-video-shell se-clone-video-dark"
        : "se-clone-video-shell";

    return article(classes: rowClasses, [
      a(href: item.route, classes: stageClasses, [
        div(classes: clipFrameClasses, [
          LoopingFeatureVideo(
            videoUrl: item.videoUrl,
            aspectRatio: item.videoAspectRatio,
            semanticLabel: item.videoAlt,
            borderRadius: item.isMobileClip ? 20 : 12,
            backgroundColor: item.isDarkClip ? "#14161A" : "#FFFFFF",
          ),
        ]),
      ]),
      div(classes: "se-flagship-body", [
        div(classes: "se-flagship-tags", [
          span(classes: "se-tag-modality", [Component.text(item.modalityLabel)]),
          span(classes: "se-tag-platform", [Component.text(item.platformsLabel)]),
        ]),
        div(classes: "se-flagship-title-row", [
          h3(classes: "se-flagship-name", [Component.text(item.displayTitle)]),
        ]),
        p(classes: "se-flagship-desc", [Component.text(item.description)]),
        a(href: item.route, classes: "se-card-link", [
          Component.text("Explore ${item.sourceName} clone"),
          const span(classes: "se-arrow", [Component.text(" →")]),
        ]),
      ]),
    ]);
  }

  Component _buildSecondaryCloneCard(SecondaryCloneItem item) {
    return a(href: item.route, classes: "se-secondary-card", [
      div(classes: "se-secondary-thumb-wrap se-pattern-dots", [
        img(
          src: item.imageSrc,
          alt: item.imageAlt,
          classes: "se-secondary-thumb",
          attributes: const {"loading": "lazy"},
        ),
      ]),
      div(classes: "se-secondary-card-body", [
        div(classes: "se-secondary-card-top", [
          span(classes: "se-secondary-card-name", [Component.text(item.displayTitle)]),
        ]),
        div(classes: "se-secondary-card-bottom", [
          span(classes: "se-secondary-card-cat", [Component.text(item.category)]),
          const span(classes: "se-secondary-card-arrow", [Component.text("→")]),
        ]),
      ]),
    ]);
  }

  Component _buildCapabilitiesSection() {
    return const section(id: "capabilities", classes: "se-section se-section-tinted", [
      div(classes: "se-container", [
        div(classes: "se-section-header", [
          p(classes: "se-kicker", [Component.text("YOUR BEST OPTION")]),
          h2(classes: "se-section-title", [
            Component.text("Why Super Editor? Why not some other package?"),
          ]),
          p(classes: "se-section-lead", [
            Component.text(
              "Super Editor is the most versatile and complete solution on Pub for building custom document editors, readers, and chat composers.",
            ),
          ]),
          p(classes: "se-section-lead", [
            Component.text(
              "Other packages will force you into their UI, or provide just a single tool, or worst of all, inject a WebView into your beautiful Flutter app.",
            ),
          ]),
        ]),
        div(classes: "se-capabilities-grid", [
          article(classes: "se-capability-card", [
            div(classes: "se-specimen-stage se-pattern-dots", [
              div(classes: "se-composer-specimen", [
                AiComposerContent(),
              ]),
            ]),
            div(classes: "se-capability-body", [
              h3(classes: "se-capability-title", [Component.text("Portable Editor")]),
              p(classes: "se-capability-desc", [
                Component.text(
                  "The editor exists on its own. Bring any controls and frame you want.",
                ),
              ]),
            ]),
          ]),
          article(classes: "se-capability-card", [
            div(classes: "se-specimen-stage se-pattern-grid", [
              div(classes: "se-toolbar-specimen-wrap", [
                div(classes: "se-floating-toolbar-specimen", [
                  span(classes: "se-tb-btn se-tb-active", [strong([Component.text("B")])]),
                  span(classes: "se-tb-btn", [em([Component.text("I")])]),
                  span(classes: "se-tb-btn se-tb-underline", [Component.text("U")]),
                  span(classes: "se-tb-divider", []),
                  span(classes: "se-tb-btn se-tb-mono", [Component.text("<>")]),
                  span(classes: "se-tb-btn", [Component.text("Link")]),
                ]),
                div(classes: "se-paper-line-specimen", [
                  Component.text("Ship "),
                  span(classes: "se-selected-phrase", [Component.text("native selection")]),
                  Component.text(" everywhere."),
                ]),
                div(classes: "se-platform-pills-row", [
                  span(classes: "se-micro-pill", [Component.text("⌘B Desktop")]),
                  span(classes: "se-micro-pill", [Component.text("iOS & Android IME")]),
                ]),
              ]),
            ]),
            div(classes: "se-capability-body", [
              h3(classes: "se-capability-title", [Component.text("Desktop, Tablet & Phone")]),
              p(classes: "se-capability-desc", [
                Component.text(
                  "Automatic adjustments for desktop vs mobile, and Android vs iOS.",
                ),
              ]),
            ]),
          ]),
          article(classes: "se-capability-card", [
            div(classes: "se-specimen-stage se-pattern-dots", [
              div(classes: "se-pipeline-specimen", [
                div(classes: "se-pipe-node", [
                  span(classes: "se-pipe-dot", []),
                  span(classes: "se-pipe-text", [Component.text("Your App UI")]),
                ]),
                span(classes: "se-pipe-arrow", [Component.text("↓")]),
                div(classes: "se-pipe-node se-pipe-node-accent", [
                  span(classes: "se-pipe-text", [Component.text("SuperEditor")]),
                ]),
                span(classes: "se-pipe-arrow", [Component.text("↓")]),
                div(classes: "se-pipe-node", [
                  span(classes: "se-pipe-text", [Component.text("Flutter")]),
                ]),
              ]),
            ]),
            div(classes: "se-capability-body", [
              h3(classes: "se-capability-title", [Component.text("Pure Flutter. No WebViews.")]),
              p(classes: "se-capability-desc", [
                Component.text(
                  "No HTML bridges or WebView jank. One shared model powers read-only viewers, chat inputs, and full editors directly in Flutter.",
                ),
              ]),
            ]),
          ]),
        ]),
      ]),
    ]);
  }

  Component _buildSocialProofSection() {
    const featured = HomeCatalog.featuredCompany;

    return section(id: "trusted-by", classes: "se-section se-proof-section", [
      div(classes: "se-container", [
        const div(classes: "se-section-header", [
          p(classes: "se-kicker", [Component.text("PROVEN IN PRODUCTION")]),
          h2(classes: "se-section-title", [
            Component.text("Trusted by great Flutter teams."),
          ]),
          p(classes: "se-section-lead", [
            Component.text(
              "Super Editor is battle-tested and shipped in production by leading Flutter companies, and strengthened by an active open-source community.",
            ),
          ]),
        ]),
        div(classes: "se-proof-bento", [
          a(
            href: featured.url,
            target: Target.blank,
            classes: "se-proof-card se-proof-card-featured",
            attributes: const {"rel": "noopener noreferrer"},
            [
              div(classes: "se-proof-featured-top", [
                div(classes: "se-proof-brand-row", [
                  div(classes: "se-proof-logo-tile se-proof-logo-tile-lg", [
                    img(
                      src: featured.logoSrc,
                      alt: featured.logoAlt,
                      classes: "se-proof-logo-img se-proof-logo-img-lg",
                    ),
                  ]),
                  div(classes: "se-proof-brand-heading", [
                    h3(classes: "se-proof-company-name se-proof-company-name-lg", [
                      Component.text(featured.name),
                    ]),
                    span(classes: "se-proof-category-pill", [
                      Component.text(featured.category),
                    ]),
                  ]),
                ]),
                span(classes: "se-proof-visit", [
                  Component.text(featured.displayUrl),
                  const RawText(_externalArrowSvg),
                ]),
              ]),
              p(classes: "se-proof-desc se-proof-desc-lg", [
                Component.text(featured.description),
              ]),
            ],
          ),
          div(classes: "se-proof-secondary-grid", [
            for (final company in HomeCatalog.partnerCompanies) _buildPartnerCompanyCard(company),
          ]),
        ]),
        div(classes: "se-proof-metrics", [
          for (final metric in HomeCatalog.communityMetrics) _buildCommunityMetricCell(metric),
        ]),
      ]),
    ]);
  }

  Component _buildPartnerCompanyCard(SocialProofCompany company) {
    return a(
      href: company.url,
      target: Target.blank,
      classes: "se-proof-card se-proof-card-partner",
      attributes: const {"rel": "noopener noreferrer"},
      [
        div(classes: "se-proof-card-top", [
          div(classes: "se-proof-brand-row", [
            div(classes: "se-proof-logo-tile", [
              img(
                src: company.logoSrc,
                alt: company.logoAlt,
                classes: "se-proof-logo-img",
              ),
            ]),
            div(classes: "se-proof-brand-heading", [
              h3(classes: "se-proof-company-name", [
                Component.text(company.name),
              ]),
              span(classes: "se-proof-category-pill", [
                Component.text(company.category),
              ]),
            ]),
          ]),
          span(classes: "se-proof-visit", [
            Component.text(company.displayUrl),
            const RawText(_externalArrowSvg),
          ]),
        ]),
        p(classes: "se-proof-desc", [
          Component.text(company.description),
        ]),
      ],
    );
  }

  Component _buildCommunityMetricCell(SocialProofMetric metric) {
    return a(
      href: metric.url,
      target: Target.blank,
      classes: "se-proof-metric-cell",
      attributes: const {"rel": "noopener noreferrer"},
      [
        div(classes: "se-proof-metric-top", [
          span(classes: "se-proof-metric-value", [Component.text(metric.value)]),
          if (metric.id == "contributors")
            div(classes: "se-proof-avatar-stack", [
              for (final avatar in HomeCatalog.contributorAvatars)
                img(
                  src: avatar.src,
                  alt: avatar.alt,
                  classes: "se-proof-contributor-avatar",
                ),
            ])
          else if (metric.id == "stars")
            const span(classes: "se-proof-metric-badge", [RawText(_starIconSvg)])
          else
            const span(classes: "se-proof-metric-badge", [RawText(_downloadIconSvg)]),
        ]),
        div(classes: "se-proof-metric-copy", [
          span(classes: "se-proof-metric-label", [
            Component.text(metric.label),
            const RawText(_externalArrowSvg),
          ]),
          span(classes: "se-proof-metric-detail", [Component.text(metric.detail)]),
        ]),
      ],
    );
  }

  Component _buildSponsorSection() {
    return section(id: "sponsor", classes: "se-section se-section-tinted se-sponsor-section", [
      div(classes: "se-container", [
        const div(classes: "se-section-header se-sponsor-header", [
          p(classes: "se-kicker", [Component.text("GITHUB SPONSORS")]),
          h2(classes: "se-section-title", [
            Component.text("Sponsor Super Editor on GitHub."),
          ]),
          p(classes: "se-section-lead", [
            Component.text(
              "Super Editor is free and MIT-licensed. Support me on GitHub so I can continue to bring modern text editing to Flutter apps.",
            ),
          ]),
        ]),
        div(classes: "se-sponsor-card", [
          const div(classes: "se-sponsor-card-main", [
            div(classes: "se-sponsor-content", [
              div(classes: "se-sponsor-profile-head", [
                img(
                  src: "/images/matt_carroll_avatar.png",
                  alt: "Matt Carroll",
                  classes: "se-sponsor-avatar",
                  width: 60,
                  height: 60,
                ),
                div(classes: "se-sponsor-identity", [
                  h3(classes: "se-sponsor-name", [Component.text("Matt Carroll")]),
                  a(
                    href: HomeCatalog.githubProfileUrl,
                    target: Target.blank,
                    classes: "se-sponsor-handle",
                    attributes: {"rel": "noopener noreferrer"},
                    [
                      span(classes: "se-sponsor-github-icon", [RawText(_githubIconSvg)]),
                      span(classes: "se-sponsor-handle-text", [Component.text("@matthew-carroll")]),
                    ],
                  ),
                  p(classes: "se-sponsor-role", [
                    Component.text("Creator & Maintainer of Super Editor"),
                  ]),
                ]),
              ]),
              div(classes: "se-sponsor-actions", [
                a(
                  href: HomeCatalog.sponsorUrl,
                  target: Target.blank,
                  classes: "se-btn se-btn-sponsor",
                  attributes: {"rel": "noopener noreferrer"},
                  [
                    span(classes: "se-sponsor-heart", [RawText(_heartIconSvg)]),
                    Component.text("Sponsor on GitHub"),
                  ],
                ),
              ]),
            ]),
          ]),
          div(classes: "se-sponsor-tiers-bar", [
            for (final tier in HomeCatalog.sponsorTiers)
              a(
                href: tier.url,
                target: Target.blank,
                classes: "se-sponsor-tier-cell",
                attributes: const {"rel": "noopener noreferrer"},
                [
                  div(classes: "se-sponsor-tier-top", [
                    span(classes: "se-sponsor-tier-price", [
                      Component.text(tier.amount),
                      span(classes: "se-sponsor-tier-cadence", [Component.text(tier.cadence)]),
                    ]),
                    const span(classes: "se-sponsor-tier-arrow", [RawText(_externalArrowSvg)]),
                  ]),
                  span(classes: "se-sponsor-tier-label", [Component.text(tier.label)]),
                ],
              ),
          ]),
        ]),
      ]),
    ]);
  }

  Component _buildFinalCta() {
    return const section(id: "get-started", classes: "se-section se-cta-section", [
      div(classes: "se-container", [
        div(classes: "se-cta-canvas se-pattern-dots", [
          div(classes: "se-cta-card", [
            p(classes: "se-kicker", [Component.text("GET STARTED")]),
            h2(classes: "se-cta-title", [
              Component.text("Add in seconds. Free forever."),
            ]),
            p(classes: "se-cta-subtitle", [
              Component.text("Add "),
              code(classes: "se-inline-code", [Component.text("super_editor")]),
              Component.text(
                " to your Flutter pubspec. In minutes you can add an editor, viewer, or composer to your app.",
              ),
            ]),
            div(classes: "se-cta-actions", [
              a(
                href: "https://pub.dev/packages/super_editor",
                target: Target.blank,
                classes: "se-btn se-btn-primary",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("Install from pub.dev")],
              ),
              a(
                href: "https://github.com/superlistapp/super_editor",
                target: Target.blank,
                classes: "se-btn se-btn-secondary",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("View on GitHub")],
              ),
            ]),
            div(classes: "se-install-pill se-install-pill-center", [
              span(classes: "se-install-prompt", [Component.text("\$")]),
              code(classes: "se-install-cmd", [Component.text("flutter pub add super_editor")]),
            ]),
          ]),
        ]),
      ]),
    ]);
  }

  Component _buildFooter() {
    return footer(classes: "se-footer", [
      div(classes: "se-container", [
        div(classes: "se-footer-grid", [
          const div(classes: "se-footer-brand-col", [
            p(classes: "se-footer-brand", [Component.text("Super Editor")]),
            p(classes: "se-footer-tagline", [
              Component.text(
                "Open-source document editing, document viewing, user chat, and AI composing for Flutter.",
              ),
            ]),
            p(classes: "se-footer-meta", [
              Component.text("MIT Licensed · Built for Flutter on Desktop, Tablet & Mobile."),
            ]),
          ]),
          div(classes: "se-footer-col", [
            const p(classes: "se-footer-heading", [Component.text("Showcase Clones")]),
            div(classes: "se-footer-links-two-col", [
              for (final clone in HomeCatalog.flagshipClones)
                a(href: clone.route, classes: "se-footer-link", [Component.text(clone.sourceName)]),
              for (final clone in HomeCatalog.secondaryClones)
                a(href: clone.route, classes: "se-footer-link", [Component.text(clone.sourceName)]),
            ]),
          ]),
          const div(classes: "se-footer-col", [
            p(classes: "se-footer-heading", [Component.text("Developers")]),
            div(classes: "se-footer-links", [
              a(
                href: "https://pub.dev/packages/super_editor",
                target: Target.blank,
                classes: "se-footer-link",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("pub.dev Package")],
              ),
              a(
                href: "https://github.com/superlistapp/super_editor",
                target: Target.blank,
                classes: "se-footer-link",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("GitHub Repository")],
              ),
              a(
                href: "https://github.com/superlistapp/super_editor/wiki",
                target: Target.blank,
                classes: "se-footer-link",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("Documentation")],
              ),
              a(
                href: HomeCatalog.sponsorUrl,
                target: Target.blank,
                classes: "se-footer-link",
                attributes: {"rel": "noopener noreferrer"},
                [Component.text("GitHub Sponsors")],
              ),
            ]),
          ]),
        ]),
      ]),
    ]);
  }
}
