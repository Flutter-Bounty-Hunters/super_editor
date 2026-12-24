/// A single looping feature demo entry on the Super Messenger showcase page.
class SuperMessengerFeature {
  const SuperMessengerFeature({
    required this.id,
    required this.title,
    required this.description,
    required this.videoUrl,
    required this.videoWidth,
    required this.videoHeight,
    required this.bullets,
  });

  final String id;
  final String title;
  final String description;
  final String videoUrl;
  final int videoWidth;
  final int videoHeight;
  final List<String> bullets;

  double get aspectRatio => videoWidth / videoHeight;
}

/// Logical narrative chapter grouping related Super Messenger feature clips.
class SuperMessengerChapter {
  const SuperMessengerChapter({
    required this.id,
    required this.number,
    required this.shortLabel,
    required this.title,
    required this.subtitle,
    required this.features,
  });

  final String id;
  final String number;
  final String shortLabel;
  final String title;
  final String subtitle;
  final List<SuperMessengerFeature> features;
}

/// User-facing highlight card displayed in the "Why Super Messenger" grid.
class SuperMessengerHighlight {
  const SuperMessengerHighlight({
    required this.iconSvg,
    required this.title,
    required this.description,
  });

  final String iconSvg;
  final String title;
  final String description;
}

/// Signature 3-pillar value proposition strip beneath the hero window.
class SuperMessengerPillar {
  const SuperMessengerPillar({
    required this.iconSvg,
    required this.title,
    required this.description,
  });

  final String iconSvg;
  final String title;
  final String description;
}

/// Complete catalog of hero metadata, 4 feature chapters (14 recorded MP4 demos),
/// 3 value pillars, and 6 user-facing highlights for Super Messenger.
abstract final class SuperMessengerCatalog {
  static const heroInboxImageAsset = "/images/super_messenger_hero_inbox.png";
  static const heroConversationImageAsset = "/images/super_messenger_hero_conversation.png";
  static const heroBackdropImageAsset = "/images/super_messenger_hero_backdrop.png";
  static const double heroPhoneAspectRatio = 780 / 1560;

  static const checkCircleIconSvg =
      '<svg viewBox="0 0 24 24" width="16" height="16" fill="currentColor" aria-hidden="true"> '
      '<path d="M12 2C6.48 2 2 6.48 2 12s4.48 10 10 10 10-4.48 10-10S17.52 2 12 2zm-1.29 14.29a1 1 0 0 1-1.42 0l-3.29-3.3a1 1 0 1 1 1.42-1.41L10 14.17l6.59-6.59a1 1 0 1 1 1.41 1.42l-7.29 7.29z"/> '
      "</svg>";

  static const arrowDownIconSvg =
      '<svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
      '<path d="M12 5v14M6 13l6 6 6-6"/> '
      "</svg>";

  static const arrowUpRightIconSvg =
      '<svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"> '
      '<path d="M7 17L17 7M9 7h8v8"/> '
      "</svg>";

  static const pillars = <SuperMessengerPillar>[
    SuperMessengerPillar(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="22" height="22" fill="currentColor" aria-hidden="true"> '
          '<path d="M19 9l1.25-2.75L23 5l-2.75-1.25L19 1l-1.25 2.75L15 5l2.75 1.25L19 9zm-7.5.5L9 4 6.5 9.5 1 12l5.5 2.5L9 20l2.5-5.5L17 12l-5.5-2.5zM19 15l-1.25 2.75L15 19l2.75 1.25L19 23l1.25-2.75L23 19l-2.75-1.25L19 15z"/> '
          "</svg>",
      title: "Say it with motion",
      description:
          "Style single words with bold, italic, and playful kinetic text effects—or send messages with full-screen celebrations.",
    ),
    SuperMessengerPillar(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="22" height="22" fill="currentColor" aria-hidden="true"> '
          '<path d="M20 6h-1v8c0 .55-.45 1-1 1H6v1c0 1.1.9 2 2 2h10l4 4V8c0-1.1-.9-2-2-2zm-3 5V4c0-1.1-.9-2-2-2H4c-1.1 0-2 .9-2 2v13l4-4h9c1.1 0 2-.9 2-2z"/> '
          "</svg>",
      title: "Keep every group in sync",
      description:
          "Run live group polls, branch inline reply threads, tag teammates with smart mentions, and react with a single press.",
    ),
    SuperMessengerPillar(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="22" height="22" fill="currentColor" aria-hidden="true"> '
          '<path d="M12 3a9 9 0 0 0 0 18c.83 0 1.5-.67 1.5-1.5 0-.39-.15-.74-.39-1.01-.23-.26-.38-.61-.38-.99 0-.83.67-1.5 1.5-1.5H16c2.76 0 5-2.24 5-5 0-4.42-4.03-8-9-8zm-5.5 9a1.5 1.5 0 1 1 0-3 1.5 1.5 0 0 1 0 3zm3-4a1.5 1.5 0 1 1 0-3 1.5 1.5 0 0 1 0 3zm5 0a1.5 1.5 0 1 1 0-3 1.5 1.5 0 0 1 0 3zm3 4a1.5 1.5 0 1 1 0-3 1.5 1.5 0 0 1 0 3z"/> '
          "</svg>",
      title: "Make every chat feel personal",
      description:
          "Transform conversations with luminous frosted backgrounds, fanned photo stacks, and scrubbable voice messages.",
    ),
  ];

  static const chapters = <SuperMessengerChapter>[
    SuperMessengerChapter(
      id: "expressive-composer",
      number: "01",
      shortLabel: "Composer",
      title: "Type with personality",
      subtitle:
          "Rich inline formatting, animated kinetic words, and instant teammate mentions right inside the composer pill.",
      features: [
        SuperMessengerFeature(
          id: "inline-formatting-sheet",
          title: "Inline formatting sheet",
          description:
              "Select any phrase in the composer and glide open the formatting tray to toggle bold, italic, underline, or strikethrough without breaking your flow.",
          videoUrl: "/videos/super_messenger/01_inline_formatting_sheet.mp4",
          videoWidth: 900,
          videoHeight: 1044,
          bullets: [
            "Precision word selection with tactile teardrop handles",
            "Live active state indicators for every formatting style",
            "Combines freely on overlapping text ranges",
          ],
        ),
        SuperMessengerFeature(
          id: "animated-text-effects",
          title: "Animated text effects",
          description:
              "Bring individual words to life with Big, Small, Shake, Nod, Explode, Ripple, Bloom, and Jitter animations that keep playing inside sent bubbles.",
          videoUrl: "/videos/super_messenger/02_animated_text_effects.mp4",
          videoWidth: 900,
          videoHeight: 1044,
          bullets: [
            "Eight kinetic typography effects on any selected span",
            "Live preview inside the composer before you send",
          ],
        ),
        SuperMessengerFeature(
          id: "mentions-autocomplete",
          title: "Smart @mentions",
          description:
              "Type @ in any group thread to summon a floating participant picker that resolves names into accented inline mention spans.",
          videoUrl: "/videos/super_messenger/03_mentions_autocomplete.mp4",
          videoWidth: 900,
          videoHeight: 774,
          bullets: [
            "Instant avatar-badged suggestions as you type",
            "Distinct accent styling that stands out in busy threads",
          ],
        ),
      ],
    ),
    SuperMessengerChapter(
      id: "editing-and-replies",
      number: "02",
      shortLabel: "Replies",
      title: "Edit, undo, and thread effortlessly",
      subtitle:
          "Fix typos inline, pull back hasty notes, react with expressive badges, and branch side discussions cleanly.",
      features: [
        SuperMessengerFeature(
          id: "inline-message-editing",
          title: "Inline message editing",
          description:
              "Long-press any recent message to edit it right inside the transcript bubble, complete with expandable revision history.",
          videoUrl: "/videos/super_messenger/04_inline_message_editing.mp4",
          videoWidth: 900,
          videoHeight: 1044,
          bullets: [
            "Focuses the live bubble directly in place",
            "Tap the Edited badge anytime to inspect prior revisions",
          ],
        ),
        SuperMessengerFeature(
          id: "undo-send",
          title: "Undo send with a dissolve",
          description:
              "Changed your mind a second too late? Long-press and tap Undo Send to watch the bubble dissolve into soft floating particles.",
          videoUrl: "/videos/super_messenger/05_undo_send.mp4",
          videoWidth: 900,
          videoHeight: 1044,
          bullets: [
            "Clean particle dissolve animation with immediate removal",
            "Leaves a clear, understated transcript notice",
          ],
        ),
        SuperMessengerFeature(
          id: "tapback-reactions",
          title: "Quick reactions & emoji",
          description:
              "Hold any bubble to reveal the floating reaction bar—pick a classic badge or open the full emoji picker to react your way.",
          videoUrl: "/videos/super_messenger/06_tapback_reactions.mp4",
          videoWidth: 900,
          videoHeight: 1044,
          bullets: [
            "Signature thought-bubble reaction badges on every message",
            "Tap badges to inspect who reacted in group chats",
          ],
        ),
        SuperMessengerFeature(
          id: "inline-replies",
          title: "Focused inline replies",
          description:
              "Reply directly to an earlier message with curved thread connectors, then tap the reply count to open a focused conversation view.",
          videoUrl: "/videos/super_messenger/07_inline_replies.mp4",
          videoWidth: 900,
          videoHeight: 1044,
          bullets: [
            "Curved visual connectors link replies to parent bubbles",
            "Dedicated focused thread overlay keeps side topics clear",
          ],
        ),
      ],
    ),
    SuperMessengerChapter(
      id: "moments-and-effects",
      number: "03",
      shortLabel: "Effects",
      title: "Deliver every moment with flair",
      subtitle:
          "Turn big announcements into memorable deliveries with tactile bubble physics, full-screen celebrations, and scheduled sends.",
      features: [
        SuperMessengerFeature(
          id: "send-with-bubble-effect",
          title: "Bubble effects & Invisible Ink",
          description:
              "Hold the send button to deliver a note with Slam, Loud, Gentle, or shimmering Invisible Ink that recipients scratch to reveal.",
          videoUrl: "/videos/super_messenger/08_send_with_bubble_effect.mp4",
          videoWidth: 900,
          videoHeight: 1044,
          bullets: [
            "Interactive shimmer veil reveals on tap or swipe",
            "Preview every bubble delivery physics before sending",
            "Works seamlessly alongside formatted text",
          ],
        ),
        SuperMessengerFeature(
          id: "send-with-screen-effect",
          title: "Full-screen celebrations",
          description:
              "Fill the entire conversation with Confetti, Fireworks, Balloons, Lasers, or Celebration bursts—and replay the moment whenever you like.",
          videoUrl: "/videos/super_messenger/09_send_with_screen_effect.mp4",
          videoWidth: 900,
          videoHeight: 1044,
          bullets: [
            "Swipe between five full-screen animated scenes",
            "Built-in Replay link stays tucked neatly below the bubble",
          ],
        ),
        SuperMessengerFeature(
          id: "send-later-scheduling",
          title: "Send Later scheduling",
          description:
              "Queue a birthday wish or morning reminder with the docked date and time wheel, then reschedule or send early right from the dashed bubble.",
          videoUrl: "/videos/super_messenger/10_send_later_scheduling.mp4",
          videoWidth: 900,
          videoHeight: 1044,
          bullets: [
            "Distinct dashed outline marks pending scheduled messages",
            "One-tap Edit menu to adjust delivery time or send immediately",
          ],
        ),
      ],
    ),
    SuperMessengerChapter(
      id: "groups-media-atmosphere",
      number: "04",
      shortLabel: "Media & Vibe",
      title: "Polls, rich media, and atmosphere",
      subtitle:
          "Decide faster together, share multi-photo memories, send transcribed voice notes, and set the mood of any thread.",
      features: [
        SuperMessengerFeature(
          id: "interactive-group-polls",
          title: "Interactive group polls",
          description:
              "Launch a poll straight from the + drawer, vote with animated progress bars and voter avatars, and let anyone add a new choice inline.",
          videoUrl: "/videos/super_messenger/11_interactive_group_polls.mp4",
          videoWidth: 900,
          videoHeight: 1044,
          bullets: [
            "Fluid tally bars expand smoothly as votes roll in",
            "Inline Add Choice lets groups brainstorm on the fly",
          ],
        ),
        SuperMessengerFeature(
          id: "photo-attachments",
          title: "Fanned photo stacks & lightbox",
          description:
              "Stage multiple photos right inside the composer tray, send them as a tactile fanned stack, and tap to browse in a fullscreen lightbox.",
          videoUrl: "/videos/super_messenger/12_photo_attachments.mp4",
          videoWidth: 900,
          videoHeight: 1044,
          bullets: [
            "Multi-select picker with live numbered selection badges",
            "Smooth fullscreen viewer with quick photo switching",
          ],
        ),
        SuperMessengerFeature(
          id: "audio-voice-messages",
          title: "Voice notes with live transcripts",
          description:
              "Record directly inside the morphing red composer capsule, then play back with a pixel-smooth waveform scrubber and readable transcript.",
          videoUrl: "/videos/super_messenger/13_audio_voice_messages.mp4",
          videoWidth: 900,
          videoHeight: 1044,
          bullets: [
            "Live scrolling waveform bars while you speak",
            "Tap or drag anywhere on the waveform to scrub playback",
          ],
        ),
        SuperMessengerFeature(
          id: "conversation-backgrounds",
          title: "Luminous conversation backgrounds",
          description:
              "Preview dynamic Sunset, Aurora, Water, Sky, and Midnight backdrops live as incoming bubbles crossfade into frosted translucent glass.",
          videoUrl: "/videos/super_messenger/14_conversation_backgrounds.mp4",
          videoWidth: 900,
          videoHeight: 1044,
          bullets: [
            "Real-time wallpaper crossfades visible right above the picker",
            "Incoming bubbles adapt automatically with frosted contrast",
          ],
        ),
      ],
    ),
  ];

  static const highlights = <SuperMessengerHighlight>[
    SuperMessengerHighlight(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="20" height="20" fill="currentColor" aria-hidden="true"> '
          '<path d="M2.5 5.5C2.5 6.33 3.17 7 4 7h3.5v10.5c0 .83.67 1.5 1.5 1.5s1.5-.67 1.5-1.5V7H14c.83 0 1.5-.67 1.5-1.5S14.83 4 14 4H4c-.83 0-1.5.67-1.5 1.5zM20 9h-6c-.83 0-1.5.67-1.5 1.5S13.17 12 14 12h1.5v5.5c0 .83.67 1.5 1.5 1.5s1.5-.67 1.5-1.5V12H20c.83 0 1.5-.67 1.5-1.5S20.83 9 20 9z"/> '
          "</svg>",
      title: "Rich text right in the composer",
      description:
          "Format words, animate spans, and insert @mentions natively inside a single fluid input pill—zero modal detours.",
    ),
    SuperMessengerHighlight(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="20" height="20" fill="currentColor" aria-hidden="true"> '
          '<path d="M12.6 18.06a1 1 0 0 1-1.2 0l-6.64-5.16a.996.996 0 0 0-1.22 0c-.63.49-.63 1.44 0 1.93l7.38 5.74c.64.5 1.54.5 2.18 0l7.38-5.74c.63-.49.63-1.44 0-1.93a.996.996 0 0 0-1.22 0l-6.66 5.16zM12 16a1 1 0 0 0 .6-.2l7.88-6.13c.65-.5.65-1.48 0-1.98L12.6 1.56a1 1 0 0 0-1.2 0L3.52 7.69c-.65.5-.65 1.48 0 1.98L11.4 15.8c.17.13.38.2.6.2z"/> '
          "</svg>",
      title: "Floating glass chrome",
      description:
          "Translucent toolbars, pills, and drawers keep your conversation front and center across light canvases and custom backdrops.",
    ),
    SuperMessengerHighlight(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="20" height="20" fill="currentColor" aria-hidden="true"> '
          '<path d="M8 18c.55 0 1-.45 1-1V7c0-.55-.45-1-1-1s-1 .45-1 1v10c0 .55.45 1 1 1zm4 4c.55 0 1-.45 1-1V3c0-.55-.45-1-1-1s-1 .45-1 1v18c0 .55.45 1 1 1zm-8-8c.55 0 1-.45 1-1v-2c0-.55-.45-1-1-1s-1 .45-1 1v2c0 .55.45 1 1 1zm12 4c.55 0 1-.45 1-1V7c0-.55-.45-1-1-1s-1 .45-1 1v10c0 .55.45 1 1 1zm3-7v2c0 .55.45 1 1 1s1-.45 1-1v-2c0-.55-.45-1-1-1s-1 .45-1 1z"/> '
          "</svg>",
      title: "Voice notes you can read or scrub",
      description:
          "Every recorded clip arrives with a crisp interactive waveform and instant text transcript for quiet rooms.",
    ),
    SuperMessengerHighlight(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="20" height="20" fill="currentColor" aria-hidden="true"> '
          '<path d="M19 3H5c-1.1 0-2 .9-2 2v14c0 1.1.9 2 2 2h14c1.1 0 2-.9 2-2V5c0-1.1-.9-2-2-2zM8 17c-.55 0-1-.45-1-1v-5c0-.55.45-1 1-1s1 .45 1 1v5c0 .55-.45 1-1 1zm4 0c-.55 0-1-.45-1-1V8c0-.55.45-1 1-1s1 .45 1 1v8c0 .55-.45 1-1 1zm4 0c-.55 0-1-.45-1-1v-2c0-.55.45-1 1-1s1 .45 1 1v2c0 .55-.45 1-1 1z"/> '
          "</svg>",
      title: "Group decisions in seconds",
      description:
          "Build polls directly in the thread so weekend plans, dinner picks, and trail votes settle without endless scrolling.",
    ),
    SuperMessengerHighlight(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="20" height="20" fill="currentColor" aria-hidden="true"> '
          '<path d="M16.5 12.5a.75.75 0 0 0-1.5 0v3.75c0 .28.14.54.37.69l2.63 1.75a.75.75 0 1 0 .83-1.25l-2.33-1.55V12.5zM16 9a7 7 0 1 0 0 14 7 7 0 0 0 0-14zm0 12a5 5 0 1 1 0-10 5 5 0 0 1 0 10zM9.2 14.5H5v-2.1l6.1-1.35A8.95 8.95 0 0 1 16 7c.54 0 1.07.05 1.59.14L4.23 2.13C3.58 1.85 2.86 2.33 2.86 3.04v14.87c0 .7.72 1.19 1.37.91l4.98-2.14a8.92 8.92 0 0 1-.01-2.18z"/> '
          "</svg>",
      title: "Perfect timing on your schedule",
      description:
          "Draft messages whenever inspiration hits and schedule delivery for the exact morning or milestone that matters.",
    ),
    SuperMessengerHighlight(
      iconSvg:
          '<svg viewBox="0 0 24 24" width="20" height="20" fill="currentColor" aria-hidden="true"> '
          '<path d="M10.67 21c-.35 0-.62-.31-.57-.66L11 14H7.5c-.88 0-.33-.75-.31-.78 1.26-2.23 3.15-5.53 5.65-9.93a.62.62 0 0 1 .54-.29c.35 0 .62.31.57.66L13.01 10h3.51c.4 0 .62.19.4.66-3.29 5.74-5.2 9.09-5.75 10.05a.6.6 0 0 1-.5.29z"/> '
          "</svg>",
      title: "Silky 60 fps Flutter craft",
      description:
          "Built with Flutter and Super Editor for custom document layout, tactile spring physics, and zero WebViews.",
    ),
  ];
}
