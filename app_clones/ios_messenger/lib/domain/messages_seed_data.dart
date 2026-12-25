import "package:ios_messenger/domain/messages_models.dart";
import "package:ios_messenger/editor/messages_attributions.dart";
import "package:ios_messenger/theme/messages_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Current local user identifier.
const currentUserId = "me";

const meParticipant = ChatParticipant(
  id: currentUserId,
  fullName: "You",
  shortName: "You",
  initials: "ME",
  avatarColor: Color(0xFF0088FF),
  isMe: true,
);

const elenaParticipant = ChatParticipant(
  id: "elena",
  fullName: "Elena Vance",
  shortName: "Elena",
  initials: "EV",
  avatarColor: Color(0xFFF3B7C8),
  avatarEmoji: "👩🏽‍🎨",
);

const marcusParticipant = ChatParticipant(
  id: "marcus",
  fullName: "Marcus Chen",
  shortName: "Marcus",
  initials: "MC",
  avatarColor: Color(0xFF9AC5F4),
  avatarEmoji: "🧑🏻‍💻",
);

const priyaParticipant = ChatParticipant(
  id: "priya",
  fullName: "Priya Nair",
  shortName: "Priya",
  initials: "PN",
  avatarColor: Color(0xFFB5DFCA),
  avatarEmoji: "👩🏾‍🔬",
);

const jordanParticipant = ChatParticipant(
  id: "jordan",
  fullName: "Jordan Brooks",
  shortName: "Jordan",
  initials: "JB",
  avatarColor: Color(0xFFFFD6A5),
  avatarEmoji: "🧑🏾‍🚀",
);

const samiraParticipant = ChatParticipant(
  id: "samira",
  fullName: "Samira Patel",
  shortName: "Samira",
  initials: "SP",
  avatarColor: Color(0xFFCDB4DB),
  avatarEmoji: "👩🏽‍🌾",
);

/// Curated sample photo library for the `+` → Photos & Camera pickers (`S08`).
const samplePhotoGallery = <PhotoAttachment>[
  PhotoAttachment(
    id: "photo_coastal",
    title: "Big Sur Overlook",
    subtitle: "Monterey Coast • Live",
    gradientColors: [Color(0xFF3A7BD5), Color(0xFF6DD5FA), Color(0xFFF6D365)],
    accentColor: Color(0xFF2E6BB8),
    iconEmoji: "🌊",
    aspectRatio: 1.32,
  ),
  PhotoAttachment(
    id: "photo_espresso",
    title: "Morning Cortado",
    subtitle: "Sightglass Coffee",
    gradientColors: [Color(0xFF5D4037), Color(0xFFA1887F), Color(0xFFE6CCB2)],
    accentColor: Color(0xFF6D4C41),
    iconEmoji: "☕️",
    aspectRatio: 1.15,
  ),
  PhotoAttachment(
    id: "photo_yosemite",
    title: "Glacier Point Dusk",
    subtitle: "Yosemite Valley",
    gradientColors: [Color(0xFF283C86), Color(0xFF7B4397), Color(0xFFDC685A)],
    accentColor: Color(0xFF5B3A7A),
    iconEmoji: "🏔️",
    aspectRatio: 1.35,
  ),
  PhotoAttachment(
    id: "photo_bakery",
    title: "Cardamom Croissants",
    subtitle: "Tartine Bakery",
    gradientColors: [Color(0xFFD98A3A), Color(0xFFF4C076), Color(0xFFFFEED9)],
    accentColor: Color(0xFFC57428),
    iconEmoji: "🥐",
    aspectRatio: 1.2,
  ),
  PhotoAttachment(
    id: "photo_botanical",
    title: "Conservatory Palms",
    subtitle: "Golden Gate Park",
    gradientColors: [Color(0xFF1B5E20), Color(0xFF4CAF50), Color(0xFFA5D6A7)],
    accentColor: Color(0xFF2E7D32),
    iconEmoji: "🌿",
    aspectRatio: 1.25,
  ),
  PhotoAttachment(
    id: "photo_vinyl",
    title: "Sunday Vinyl Spin",
    subtitle: "Living Room",
    gradientColors: [Color(0xFF1F1C2C), Color(0xFF524364), Color(0xFF928DAB)],
    accentColor: Color(0xFF3A2D4F),
    iconEmoji: "🪩",
    aspectRatio: 1.1,
  ),
];

/// Built-in iMessage Stickers library (`S06`, `S11`).
const sampleStickerLibrary = <StickerAttachment>[
  StickerAttachment(
    id: "stk_party",
    emoji: "🎉",
    label: "Celebrate",
    backgroundColor: Color(0xFFFFE082),
  ),
  StickerAttachment(
    id: "stk_star",
    emoji: "✨",
    label: "Sparkle",
    backgroundColor: Color(0xFFB3E5FC),
  ),
  StickerAttachment(
    id: "stk_sunflower",
    emoji: "🌻",
    label: "Sunflower",
    backgroundColor: Color(0xFFFFF59D),
  ),
  StickerAttachment(
    id: "stk_fire",
    emoji: "🔥",
    label: "On Fire",
    backgroundColor: Color(0xFFFFCCBC),
  ),
  StickerAttachment(
    id: "stk_heart",
    emoji: "💖",
    label: "Love It",
    backgroundColor: Color(0xFFF8BBD0),
  ),
  StickerAttachment(
    id: "stk_rocket",
    emoji: "🚀",
    label: "Launch",
    backgroundColor: Color(0xFFD1C4E9),
  ),
  StickerAttachment(
    id: "stk_coffee",
    emoji: "🧋",
    label: "Boba Run",
    backgroundColor: Color(0xFFD7CCC8),
  ),
  StickerAttachment(
    id: "stk_100",
    emoji: "💯",
    label: "100%",
    backgroundColor: Color(0xFFFFCDD2),
  ),
];

/// Sample location pins for `+` → Location.
const sampleLocations = <LocationAttachment>[
  LocationAttachment(
    placeName: "Dolores Park Overlook",
    address: "19th St & Dolores St, San Francisco",
    coordinatesLabel: "37.7596° N, 122.4269° W",
  ),
  LocationAttachment(
    placeName: "Ferry Building Marketplace",
    address: "1 Ferry Building, San Francisco",
    coordinatesLabel: "37.7955° N, 122.3937° W",
  ),
  LocationAttachment(
    placeName: "Lands End Trailhead",
    address: "680 Point Lobos Ave, San Francisco",
    coordinatesLabel: "37.7805° N, 122.5117° W",
  ),
];

/// Builds richly populated seed conversations showcasing every iOS 26 Apple Messages feature.
List<ConversationThread> createSeedConversations() {
  final now = DateTime.now();

  AttributedText styled(
    String text, {
    List<({int start, int end, Attribution attr})> spans = const [],
  }) {
    var attributed = AttributedText(text);
    for (final s in spans) {
      attributed = attributed.addAttribution(s.attr, SpanRange(s.start, s.end));
    }
    return applyDataDetectors(attributed);
  }

  // Thread 1: Elena Vance (Primary 1:1 iMessage conversation — rich formatting, Text Effects,
  // photo bubble, link card, inline reply, Tapback, standalone emojis, Edited history!)
  final elenaThread = ConversationThread(
    id: "thread_elena",
    title: elenaParticipant.shortName,
    participants: const [meParticipant, elenaParticipant],
    transport: MessageTransport.iMessage,
    isPinned: true,
    messages: [
      ChatMessage(
        id: "m_elena_1",
        senderId: elenaParticipant.id,
        text: styled("I'm heading back from the studio now, should be free by 5:30pm!"),
        sentAt: now.subtract(const Duration(hours: 2, minutes: 14)),
      ),
      ChatMessage(
        id: "m_elena_2",
        senderId: currentUserId,
        text: styled("Perfect! I just grabbed us a table by the window."),
        sentAt: now.subtract(const Duration(hours: 2, minutes: 12)),
      ),
      ChatMessage(
        id: "m_elena_3",
        senderId: currentUserId,
        text: styled(
          "Also check out this view from the overlook earlier today",
          spans: [
            (
              start: 15,
              end: 23,
              attr: boldAttribution,
            ),
          ],
        ),
        sentAt: now.subtract(const Duration(hours: 2, minutes: 11)),
        photos: [samplePhotoGallery[0]],
        tapbacks: const [
          TapbackReaction(senderId: "elena", kind: TapbackKind.love),
        ],
      ),
      ChatMessage(
        id: "m_elena_4",
        senderId: elenaParticipant.id,
        text: styled(
          "Whoa that light is unreal! Bringing the snacks too:",
          spans: [
            (
              start: 19,
              end: 24,
              attr: const MessagesTextEffectAttribution(MessagesTextEffect.bloom),
            ),
            (
              start: 19,
              end: 24,
              attr: boldAttribution,
            ),
          ],
        ),
        sentAt: now.subtract(const Duration(minutes: 24)),
        replyToMessageId: "m_elena_3",
      ),
      ChatMessage(
        id: "m_elena_5",
        senderId: elenaParticipant.id,
        text: AttributedText("🍓🍿🍪"),
        sentAt: now.subtract(const Duration(minutes: 23)),
      ),
      ChatMessage(
        id: "m_elena_6",
        senderId: elenaParticipant.id,
        text: styled("Saved the restaurant menu here: https://tartinebakery.com/menu"),
        sentAt: now.subtract(const Duration(minutes: 18)),
        linkPreview: const LinkPreviewCard(
          url: "https://tartinebakery.com/menu",
          title: "Tartine Bakery — Evening Menu",
          subtitle: "tartinebakery.com",
          badgeEmoji: "🥐",
          accentColor: Color(0xFFD98A3A),
        ),
      ),
      ChatMessage(
        id: "m_elena_7",
        senderId: currentUserId,
        text: styled(
          "Let's definitely order the sourdough — I'm SO excited!!",
          spans: [
            (start: 6, end: 15, attr: italicsAttribution),
            (
              start: 43,
              end: 53,
              attr: const MessagesTextEffectAttribution(MessagesTextEffect.explode),
            ),
            (start: 43, end: 53, attr: boldAttribution),
          ],
        ),
        sentAt: now.subtract(const Duration(minutes: 1)),
        deliveryStatus: DeliveryStatus.delivered,
        editHistory: [
          MessageEditRevision(
            text: AttributedText("Let's definitely order the bread — I'm excited!"),
            editedAt: now.subtract(const Duration(minutes: 1)),
          ),
        ],
        tapbacks: const [
          TapbackReaction(senderId: "elena", kind: TapbackKind.love),
        ],
      ),
    ],
  );

  // Thread 2: Weekend Crew (Group iMessage — Interactive iOS 26 Poll, @mentions,
  // inline reply thread, audio message bubble, Tapback stack!)
  final crewThread = ConversationThread(
    id: "thread_crew",
    title: "Weekend Crew",
    participants: const [
      meParticipant,
      elenaParticipant,
      marcusParticipant,
      priyaParticipant,
      jordanParticipant,
    ],
    transport: MessageTransport.iMessage,
    groupAvatarEmoji: "🎉",
    groupAvatarColor: const Color(0xFF4CC9F0),
    unreadCount: 2,
    isPinned: true,
    messages: [
      ChatMessage(
        id: "m_crew_1",
        senderId: priyaParticipant.id,
        text: styled("I think the third weekend of August works best for everyone"),
        sentAt: now.subtract(const Duration(hours: 1, minutes: 40)),
      ),
      ChatMessage(
        id: "m_crew_2",
        senderId: marcusParticipant.id,
        text: styled("I'm free between 8am and 3pm on August 17th if we leave early!"),
        sentAt: now.subtract(const Duration(hours: 1, minutes: 35)),
      ),
      ChatMessage(
        id: "m_crew_3",
        senderId: jordanParticipant.id,
        text: styled(
          "Even on the trail, Marcus?! 😂",
          spans: [
            (
              start: 19,
              end: 24,
              attr: const MessagesMentionAttribution(
                participantId: "marcus",
                displayName: "Marcus",
              ),
            ),
          ],
        ),
        sentAt: now.subtract(const Duration(hours: 1, minutes: 32)),
        replyToMessageId: "m_crew_2",
        tapbacks: const [
          TapbackReaction(senderId: "elena", kind: TapbackKind.laugh),
          TapbackReaction(senderId: "priya", kind: TapbackKind.emoji, customEmoji: "😂"),
        ],
      ),
      ChatMessage(
        id: "m_crew_4",
        senderId: elenaParticipant.id,
        text: AttributedText(),
        sentAt: now.subtract(const Duration(minutes: 48)),
        audio: const AudioAttachment(
          id: "aud_1",
          durationSeconds: 14,
          waveformSamples: [
            0.25, 0.45, 0.85, 0.60, 0.95, 0.70, 0.35, 0.55, 0.90, 0.75,
            0.40, 0.65, 0.88, 0.50, 0.30, 0.78, 0.92, 0.62, 0.44, 0.30,
            0.52, 0.72, 0.48, 0.25,
          ],
          transcript: "I can bring the camp stove and pour-over coffee gear for sunrise!",
        ),
      ),
      ChatMessage(
        id: "m_crew_5",
        senderId: currentUserId,
        text: styled("Let a planner take the wheel — vote on dates:"),
        sentAt: now.subtract(const Duration(minutes: 25)),
        poll: const MessagePoll(
          id: "poll_dates",
          options: [
            PollOption(
              id: "opt_1",
              text: "July 26–30",
              voterIds: [currentUserId, "marcus", "priya"],
            ),
            PollOption(
              id: "opt_2",
              text: "August 15–19",
              voterIds: ["elena", "jordan"],
            ),
            PollOption(
              id: "opt_3",
              text: "Early September",
              voterIds: ["marcus"],
            ),
          ],
        ),
      ),
    ],
  );

  // Thread 3: Marcus Chen (Custom iOS 26 Sunset Background, Frosted Incoming Bubbles,
  // Invisible Ink bubble, Send Later scheduled bubble!)
  final marcusThread = ConversationThread(
    id: "thread_marcus",
    title: marcusParticipant.shortName,
    participants: const [meParticipant, marcusParticipant],
    transport: MessageTransport.iMessage,
    backgroundStyle: ConversationBackgroundStyle.sunset,
    unreadCount: 1,
    messages: [
      ChatMessage(
        id: "m_marcus_1",
        senderId: marcusParticipant.id,
        text: styled("OK awesome, let's move forward with that design spec. Talk tomorrow!"),
        sentAt: now.subtract(const Duration(hours: 3, minutes: 5)),
      ),
      ChatMessage(
        id: "m_marcus_2",
        senderId: currentUserId,
        text: styled("We got this — secret bonus for launch day:"),
        sentAt: now.subtract(const Duration(hours: 2, minutes: 55)),
      ),
      ChatMessage(
        id: "m_marcus_3",
        senderId: currentUserId,
        text: styled("Front-row tickets for the synth show on Friday night! 🎟️"),
        sentAt: now.subtract(const Duration(hours: 2, minutes: 54)),
        bubbleEffect: BubbleEffect.invisibleInk,
        tapbacks: const [
          TapbackReaction(senderId: "marcus", kind: TapbackKind.emoji, customEmoji: "🌻"),
        ],
      ),
      ChatMessage(
        id: "m_marcus_4",
        senderId: marcusParticipant.id,
        text: styled("Let's sync in 20!"),
        sentAt: now.subtract(const Duration(minutes: 12)),
      ),
      ChatMessage(
        id: "m_marcus_5",
        senderId: currentUserId,
        text: styled("Happy birthday! So proud of everything you built this year 🎂🚀"),
        sentAt: now,
        deliveryStatus: DeliveryStatus.scheduled,
        scheduledFor: DateTime(now.year, now.month, now.day + 1, 8, 0),
      ),
    ],
  );

  // Thread 4: Samira Patel (RCS Green Bubble thread, `S12`)
  final samiraThread = ConversationThread(
    id: "thread_samira",
    title: samiraParticipant.shortName,
    participants: const [meParticipant, samiraParticipant],
    transport: MessageTransport.rcs,
    messages: [
      ChatMessage(
        id: "m_samira_1",
        senderId: currentUserId,
        text: styled("How are you doing? Back from the trip yet?"),
        sentAt: now.subtract(const Duration(hours: 5, minutes: 20)),
      ),
      ChatMessage(
        id: "m_samira_2",
        senderId: samiraParticipant.id,
        text: styled("I'm good thanks! Just got back from a camping trip in Yosemite!"),
        sentAt: now.subtract(const Duration(hours: 5, minutes: 14)),
      ),
      ChatMessage(
        id: "m_samira_3",
        senderId: currentUserId,
        text: styled("Let's grab dinner after work this Thursday at 7pm!"),
        sentAt: now.subtract(const Duration(hours: 4, minutes: 58)),
      ),
    ],
  );

  return [elenaThread, crewThread, marcusThread, samiraThread];
}
