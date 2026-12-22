import "package:jaspr/dom.dart";
import "package:jaspr/jaspr.dart";
import "package:website/super_messenger/super_messenger_features_data.dart";
import "package:website/super_messenger/super_messenger_logo.dart";

/// Hero section and 3-pillar value strip for Super Messenger.
class SuperMessengerHero extends StatelessComponent {
  const SuperMessengerHero({super.key});

  @override
  Component build(BuildContext context) {
    return section(classes: "sm-hero", [
      // 1. Centered Product Hero Lockup
      const div(classes: "sm-hero-lockup", [
        div(classes: "sm-brand-pill", [
          SuperMessengerLogoMark(size: 18, gradientId: "sm-hero-badge"),
          span(classes: "sm-brand-pill-text", [Component.text("Super Messenger")]),
        ]),
        h1(classes: "sm-hero-title", [
          Component.text("Conversations that feel alive."),
        ]),
        p(classes: "sm-hero-subtitle", [
          Component.text(
            "Style words with motion, react with expressive badges, "
            "run live group polls, and send full-screen celebrations—all in one mobile chat.",
          ),
        ]),
        div(classes: "sm-hero-actions", [
          a(href: "#features", classes: "sm-btn-primary", [
            span([Component.text("Explore features")]),
            RawText(SuperMessengerCatalog.arrowDownIconSvg),
          ]),
          a(href: "#super-editor", classes: "sm-btn-secondary", [
            span([Component.text("Built with Super Editor")]),
            RawText(SuperMessengerCatalog.arrowDownIconSvg),
          ]),
        ]),
      ]),

      // 2. Genuine Mobile App Screenshots (3-phone triptych on desktop, centered phone on mobile)
      const div(classes: "sm-hero-stage", [
        div(classes: "sm-triptych", [
          div(classes: "sm-phone-slot sm-phone-side", [
            _MobileDeviceScreenshot(
              src: SuperMessengerCatalog.heroInboxImageAsset,
              alt: "Super Messenger inbox view showing pinned conversations and unread threads",
              isElevated: false,
            ),
          ]),
          div(classes: "sm-phone-slot sm-phone-center", [
            _MobileDeviceScreenshot(
              src: SuperMessengerCatalog.heroConversationImageAsset,
              alt: "Super Messenger group conversation with expressive reactions, rich formatting, and inline poll",
              isElevated: true,
            ),
          ]),
          div(classes: "sm-phone-slot sm-phone-side", [
            _MobileDeviceScreenshot(
              src: SuperMessengerCatalog.heroBackdropImageAsset,
              alt: "Super Messenger conversation with luminous frosted backdrop and translucent glass bubbles",
              isElevated: false,
            ),
          ]),
        ]),
      ]),

      // 3. Signature 3-Pillar Product Value Strip
      div(classes: "sm-container sm-pillars-wrap", [
        div(classes: "sm-pillars-grid", [
          for (final pillar in SuperMessengerCatalog.pillars)
            article(classes: "sm-pillar-card", [
              div(classes: "sm-pillar-icon", [RawText(pillar.iconSvg)]),
              h2(classes: "sm-pillar-title", [Component.text(pillar.title)]),
              p(classes: "sm-pillar-desc", [Component.text(pillar.description)]),
            ]),
        ]),
      ]),
    ]);
  }
}

class _MobileDeviceScreenshot extends StatelessComponent {
  const _MobileDeviceScreenshot({
    required this.src,
    required this.alt,
    required this.isElevated,
  });

  final String src;
  final String alt;
  final bool isElevated;

  @override
  Component build(BuildContext context) {
    return div(
      classes: isElevated ? "sm-phone-frame is-elevated" : "sm-phone-frame",
      [
        div(classes: "sm-phone-screen", [
          img(
            src: src,
            alt: alt,
            classes: "sm-phone-img",
            width: 780,
            height: 1560,
          ),
        ]),
      ],
    );
  }
}
