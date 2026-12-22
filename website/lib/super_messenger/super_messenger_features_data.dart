import "package:material_ui/material_ui.dart";

/// A single looping feature demo entry on the Super Messenger showcase page.
@immutable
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
@immutable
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

/// User-facing highlight card displayed in the `Why Super Messenger` grid.
@immutable
class SuperMessengerHighlight {
  const SuperMessengerHighlight({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

/// Signature 3-pillar value proposition strip beneath the hero window.
@immutable
class SuperMessengerPillar {
  const SuperMessengerPillar({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

/// Complete catalog of hero metadata, 4 feature chapters (14 recorded MP4 demos),
/// 3 value pillars, and 6 user-facing highlights for Super Messenger.
abstract final class SuperMessengerCatalog {
  static const heroInboxImageAsset = "assets/images/super_messenger_hero_inbox.png";
  static const heroConversationImageAsset = "assets/images/super_messenger_hero_conversation.png";
  static const heroBackdropImageAsset = "assets/images/super_messenger_hero_backdrop.png";
  static const double heroPhoneAspectRatio = 780 / 1560;

  static const pillars = <SuperMessengerPillar>[
    SuperMessengerPillar(
      icon: Icons.auto_awesome_rounded,
      title: "Say it with motion",
      description:
          "Style single words with bold, italic, and playful kinetic text effects—or send messages with full-screen celebrations.",
    ),
    SuperMessengerPillar(
      icon: Icons.forum_rounded,
      title: "Keep every group in sync",
      description:
          "Run live group polls, branch inline reply threads, tag teammates with smart mentions, and react with a single press.",
    ),
    SuperMessengerPillar(
      icon: Icons.palette_rounded,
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
      subtitle: "Rich inline formatting, animated kinetic words, and instant teammate mentions right inside the composer pill.",
      features: [
        SuperMessengerFeature(
          id: "inline-formatting-sheet",
          title: "Inline formatting sheet",
          description:
              "Select any phrase in the composer and glide open the formatting tray to toggle bold, italic, underline, or strikethrough without breaking your flow.",
          videoUrl: "videos/super_messenger/01_inline_formatting_sheet.mp4",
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
          videoUrl: "videos/super_messenger/02_animated_text_effects.mp4",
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
          videoUrl: "videos/super_messenger/03_mentions_autocomplete.mp4",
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
      subtitle: "Fix typos inline, pull back hasty notes, react with expressive badges, and branch side discussions cleanly.",
      features: [
        SuperMessengerFeature(
          id: "inline-message-editing",
          title: "Inline message editing",
          description:
              "Long-press any recent message to edit it right inside the transcript bubble, complete with expandable revision history.",
          videoUrl: "videos/super_messenger/04_inline_message_editing.mp4",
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
          videoUrl: "videos/super_messenger/05_undo_send.mp4",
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
          videoUrl: "videos/super_messenger/06_tapback_reactions.mp4",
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
          videoUrl: "videos/super_messenger/07_inline_replies.mp4",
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
      subtitle: "Turn big announcements into memorable deliveries with tactile bubble physics, full-screen celebrations, and scheduled sends.",
      features: [
        SuperMessengerFeature(
          id: "send-with-bubble-effect",
          title: "Bubble effects & Invisible Ink",
          description:
              "Hold the send button to deliver a note with Slam, Loud, Gentle, or shimmering Invisible Ink that recipients scratch to reveal.",
          videoUrl: "videos/super_messenger/08_send_with_bubble_effect.mp4",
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
          videoUrl: "videos/super_messenger/09_send_with_screen_effect.mp4",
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
          videoUrl: "videos/super_messenger/10_send_later_scheduling.mp4",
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
      subtitle: "Decide faster together, share multi-photo memories, send transcribed voice notes, and set the mood of any thread.",
      features: [
        SuperMessengerFeature(
          id: "interactive-group-polls",
          title: "Interactive group polls",
          description:
              "Launch a poll straight from the + drawer, vote with animated progress bars and voter avatars, and let anyone add a new choice inline.",
          videoUrl: "videos/super_messenger/11_interactive_group_polls.mp4",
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
          videoUrl: "videos/super_messenger/12_photo_attachments.mp4",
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
          videoUrl: "videos/super_messenger/13_audio_voice_messages.mp4",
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
          videoUrl: "videos/super_messenger/14_conversation_backgrounds.mp4",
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
      icon: Icons.text_fields_rounded,
      title: "Rich text right in the composer",
      description:
          "Format words, animate spans, and insert @mentions natively inside a single fluid input pill—zero modal detours.",
    ),
    SuperMessengerHighlight(
      icon: Icons.layers_rounded,
      title: "Floating glass chrome",
      description:
          "Translucent toolbars, pills, and drawers keep your conversation front and center across light canvases and custom backdrops.",
    ),
    SuperMessengerHighlight(
      icon: Icons.graphic_eq_rounded,
      title: "Voice notes you can read or scrub",
      description:
          "Every recorded clip arrives with a crisp interactive waveform and instant text transcript for quiet rooms.",
    ),
    SuperMessengerHighlight(
      icon: Icons.poll_rounded,
      title: "Group decisions in seconds",
      description:
          "Build polls directly in the thread so weekend plans, dinner picks, and trail votes settle without endless scrolling.",
    ),
    SuperMessengerHighlight(
      icon: Icons.schedule_send_rounded,
      title: "Perfect timing on your schedule",
      description:
          "Draft messages whenever inspiration hits and schedule delivery for the exact morning or milestone that matters.",
    ),
    SuperMessengerHighlight(
      icon: Icons.bolt_rounded,
      title: "Silky 60 fps Flutter craft",
      description:
          "Built with Flutter and Super Editor for custom document layout, tactile spring physics, and zero WebViews.",
    ),
  ];
}
