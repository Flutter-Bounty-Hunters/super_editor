import "package:flutter/material.dart";
import "package:ios_messenger/theme/messages_theme.dart";
import "package:super_editor/super_editor.dart";

/// Transport protocol for a Messages conversation (`S01`, `S12`).
enum MessageTransport {
  iMessage("iMessage", true),
  rcs("Text Message • RCS", true),
  sms("Text Message • SMS", false);

  const MessageTransport(this.label, this.isEncrypted);
  final String label;
  final bool isEncrypted;

  bool get isBlue => this == MessageTransport.iMessage;
}

/// Participant in a 1:1 or group conversation.
@immutable
class ChatParticipant {
  const ChatParticipant({
    required this.id,
    required this.fullName,
    required this.shortName,
    required this.initials,
    required this.avatarColor,
    this.avatarEmoji,
    this.isMe = false,
  });

  final String id;
  final String fullName;
  final String shortName;
  final String initials;
  final Color avatarColor;
  final String? avatarEmoji;
  final bool isMe;
}

/// Classic 6 Apple Tapbacks plus arbitrary emoji reactions (`S06`, `S07`, `S11`).
enum TapbackKind {
  love("♥", Color(0xFFFF4D8D)),
  like("👍", Color(0xFFFFB800)),
  dislike("👎", Color(0xFFFF9500)),
  laugh("HA\nHA", Color(0xFF0A84FF)),
  emphasis("!!", Color(0xFFFF3B30)),
  question("?", Color(0xFFAF52DE)),
  emoji("", Color(0xFF0088FF));

  const TapbackKind(this.defaultGlyph, this.tintColor);
  final String defaultGlyph;
  final Color tintColor;
}

@immutable
class TapbackReaction {
  const TapbackReaction({
    required this.senderId,
    required this.kind,
    this.customEmoji,
  });

  final String senderId;
  final TapbackKind kind;
  final String? customEmoji;

  String get displayKey => kind == TapbackKind.emoji ? (customEmoji ?? "❤️") : kind.name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TapbackReaction &&
          senderId == other.senderId &&
          kind == other.kind &&
          customEmoji == other.customEmoji;

  @override
  int get hashCode => Object.hash(senderId, kind, customEmoji);
}

/// Bubble effects triggered by long-pressing Send (`S05`).
enum BubbleEffect {
  none("None"),
  slam("SLAM"),
  loud("LOUD"),
  gentle("GENTLE"),
  invisibleInk("INVISIBLE INK");

  const BubbleEffect(this.label);
  final String label;
}

/// Full-screen effects triggered by long-pressing Send (`S05`).
enum ScreenEffect {
  none("None"),
  balloons("Balloons"),
  confetti("Confetti"),
  fireworks("Fireworks"),
  lasers("Lasers"),
  love("Love"),
  spotlight("Spotlight"),
  echo("Echo"),
  celebration("Celebration");

  const ScreenEffect(this.label);
  final String label;
}

/// Delivery receipt beneath the latest outgoing message (`S01`, `S08`).
enum DeliveryStatus {
  sending,
  delivered,
  read,
  scheduled,
}

/// Curated local photo artwork rendered procedurally so photo bubbles & stacks
/// look rich offline and in deterministic tests (`S08`).
@immutable
class PhotoAttachment {
  const PhotoAttachment({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.gradientColors,
    required this.accentColor,
    required this.iconEmoji,
    this.aspectRatio = 1.25,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<Color> gradientColors;
  final Color accentColor;
  final String iconEmoji;
  final double aspectRatio;
}

/// Playable audio message bubble with scrubbable waveform & transcript (`S07`).
@immutable
class AudioAttachment {
  const AudioAttachment({
    required this.id,
    required this.durationSeconds,
    required this.waveformSamples,
    this.transcript,
  });

  final String id;
  final int durationSeconds;
  final List<double> waveformSamples;
  final String? transcript;
}

/// Interactive iOS 26 Poll option (`S10`).
@immutable
class PollOption {
  const PollOption({
    required this.id,
    required this.text,
    required this.voterIds,
  });

  final String id;
  final String text;
  final List<String> voterIds;

  PollOption copyWith({
    String? text,
    List<String>? voterIds,
  }) {
    return PollOption(
      id: id,
      text: text ?? this.text,
      voterIds: voterIds ?? this.voterIds,
    );
  }
}

/// Interactive iOS 26 Poll block (`S10`).
@immutable
class MessagePoll {
  const MessagePoll({
    required this.id,
    required this.options,
  });

  final String id;
  final List<PollOption> options;

  int get maxVotes {
    var best = 0;
    for (final opt in options) {
      if (opt.voterIds.length > best) {
        best = opt.voterIds.length;
      }
    }
    return best;
  }

  MessagePoll copyWith({List<PollOption>? options}) {
    return MessagePoll(
      id: id,
      options: options ?? this.options,
    );
  }
}

/// Rich link or collaboration preview card (`S14`).
@immutable
class LinkPreviewCard {
  const LinkPreviewCard({
    required this.url,
    required this.title,
    required this.subtitle,
    required this.badgeEmoji,
    required this.accentColor,
    this.isCollaboration = false,
  });

  final String url;
  final String title;
  final String subtitle;
  final String badgeEmoji;
  final Color accentColor;
  final bool isCollaboration;
}

/// Shared Location pin card.
@immutable
class LocationAttachment {
  const LocationAttachment({
    required this.placeName,
    required this.address,
    required this.coordinatesLabel,
  });

  final String placeName;
  final String address;
  final String coordinatesLabel;
}

/// Peel-and-place sticker attached to a message bubble or sent standalone (`S06`, `S11`).
@immutable
class StickerAttachment {
  const StickerAttachment({
    required this.id,
    required this.emoji,
    required this.label,
    required this.backgroundColor,
    this.alignmentX = 0.78,
    this.alignmentY = -0.15,
    this.rotationRadians = 0.12,
  });

  final String id;
  final String emoji;
  final String label;
  final Color backgroundColor;
  final double alignmentX;
  final double alignmentY;
  final double rotationRadians;
}

/// Snapshot of a prior edited version of a message (`S08`).
@immutable
class MessageEditRevision {
  const MessageEditRevision({
    required this.text,
    required this.editedAt,
  });

  final AttributedText text;
  final DateTime editedAt;
}

/// Single message inside a Messages conversation transcript.
@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.sentAt,
    this.deliveryStatus = DeliveryStatus.delivered,
    this.readAt,
    this.replyToMessageId,
    this.tapbacks = const [],
    this.editHistory = const [],
    this.isUnsent = false,
    this.isSystemNotice = false,
    this.photos = const [],
    this.audio,
    this.poll,
    this.linkPreview,
    this.location,
    this.standaloneSticker,
    this.attachedStickers = const [],
    this.bubbleEffect = BubbleEffect.none,
    this.screenEffect = ScreenEffect.none,
    this.scheduledFor,
  });

  final String id;
  final String senderId;
  final AttributedText text;
  final DateTime sentAt;
  final DeliveryStatus deliveryStatus;
  final DateTime? readAt;
  final String? replyToMessageId;
  final List<TapbackReaction> tapbacks;
  final List<MessageEditRevision> editHistory;
  final bool isUnsent;
  final bool isSystemNotice;
  final List<PhotoAttachment> photos;
  final AudioAttachment? audio;
  final MessagePoll? poll;
  final LinkPreviewCard? linkPreview;
  final LocationAttachment? location;
  final StickerAttachment? standaloneSticker;
  final List<StickerAttachment> attachedStickers;
  final BubbleEffect bubbleEffect;
  final ScreenEffect screenEffect;
  final DateTime? scheduledFor;

  bool get isEdited => editHistory.isNotEmpty;
  bool get isScheduled => scheduledFor != null;
  bool get hasAttachments =>
      photos.isNotEmpty ||
      audio != null ||
      poll != null ||
      linkPreview != null ||
      location != null ||
      standaloneSticker != null;

  /// Apple Messages allows editing up to 5 times within 15 minutes (`S08`).
  bool canEdit(DateTime now, String currentUserId, MessageTransport transport) {
    if (transport != MessageTransport.iMessage) {
      return false;
    }
    if (senderId != currentUserId || isUnsent || isSystemNotice || text.isEmpty) {
      return false;
    }
    if (editHistory.length >= 5) {
      return false;
    }
    return isScheduled || now.difference(sentAt).inMinutes < 15;
  }

  /// Apple Messages allows Undo Send within 2 minutes on iMessage (`S08`).
  bool canUndoSend(DateTime now, String currentUserId, MessageTransport transport) {
    if (transport != MessageTransport.iMessage) {
      return false;
    }
    if (senderId != currentUserId || isUnsent || isSystemNotice || isScheduled) {
      return false;
    }
    return now.difference(sentAt).inMinutes < 2;
  }

  ChatMessage copyWith({
    AttributedText? text,
    DateTime? sentAt,
    DeliveryStatus? deliveryStatus,
    DateTime? readAt,
    String? replyToMessageId,
    List<TapbackReaction>? tapbacks,
    List<MessageEditRevision>? editHistory,
    bool? isUnsent,
    bool? isSystemNotice,
    List<PhotoAttachment>? photos,
    AudioAttachment? audio,
    MessagePoll? poll,
    LinkPreviewCard? linkPreview,
    LocationAttachment? location,
    StickerAttachment? standaloneSticker,
    List<StickerAttachment>? attachedStickers,
    BubbleEffect? bubbleEffect,
    ScreenEffect? screenEffect,
    DateTime? scheduledFor,
    bool clearScheduledFor = false,
  }) {
    return ChatMessage(
      id: id,
      senderId: senderId,
      text: text ?? this.text,
      sentAt: sentAt ?? this.sentAt,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      readAt: readAt ?? this.readAt,
      replyToMessageId: replyToMessageId ?? this.replyToMessageId,
      tapbacks: tapbacks ?? this.tapbacks,
      editHistory: editHistory ?? this.editHistory,
      isUnsent: isUnsent ?? this.isUnsent,
      isSystemNotice: isSystemNotice ?? this.isSystemNotice,
      photos: photos ?? this.photos,
      audio: audio ?? this.audio,
      poll: poll ?? this.poll,
      linkPreview: linkPreview ?? this.linkPreview,
      location: location ?? this.location,
      standaloneSticker: standaloneSticker ?? this.standaloneSticker,
      attachedStickers: attachedStickers ?? this.attachedStickers,
      bubbleEffect: bubbleEffect ?? this.bubbleEffect,
      screenEffect: screenEffect ?? this.screenEffect,
      scheduledFor: clearScheduledFor ? null : (scheduledFor ?? this.scheduledFor),
    );
  }
}

/// Complete Messages conversation thread.
@immutable
class ConversationThread {
  const ConversationThread({
    required this.id,
    required this.title,
    required this.participants,
    required this.transport,
    required this.messages,
    this.groupAvatarEmoji,
    this.groupAvatarColor,
    this.unreadCount = 0,
    this.isPinned = false,
    this.backgroundStyle = ConversationBackgroundStyle.none,
    this.typingParticipantId,
  });

  final String id;
  final String title;
  final List<ChatParticipant> participants;
  final MessageTransport transport;
  final List<ChatMessage> messages;
  final String? groupAvatarEmoji;
  final Color? groupAvatarColor;
  final int unreadCount;
  final bool isPinned;
  final ConversationBackgroundStyle backgroundStyle;
  final String? typingParticipantId;

  bool get isGroup => participants.where((p) => !p.isMe).length > 1;

  ChatParticipant? get primaryOtherParticipant {
    for (final p in participants) {
      if (!p.isMe) {
        return p;
      }
    }
    return null;
  }

  ChatParticipant? participantById(String id) {
    for (final p in participants) {
      if (p.id == id) {
        return p;
      }
    }
    return null;
  }

  ChatMessage? get lastVisibleMessage {
    for (int i = messages.length - 1; i >= 0; i--) {
      if (!messages[i].isScheduled) {
        return messages[i];
      }
    }
    return messages.isNotEmpty ? messages.last : null;
  }

  ConversationThread copyWith({
    String? title,
    List<ChatParticipant>? participants,
    MessageTransport? transport,
    List<ChatMessage>? messages,
    int? unreadCount,
    bool? isPinned,
    ConversationBackgroundStyle? backgroundStyle,
    String? typingParticipantId,
    bool clearTypingParticipant = false,
  }) {
    return ConversationThread(
      id: id,
      title: title ?? this.title,
      participants: participants ?? this.participants,
      transport: transport ?? this.transport,
      messages: messages ?? this.messages,
      groupAvatarEmoji: groupAvatarEmoji,
      groupAvatarColor: groupAvatarColor,
      unreadCount: unreadCount ?? this.unreadCount,
      isPinned: isPinned ?? this.isPinned,
      backgroundStyle: backgroundStyle ?? this.backgroundStyle,
      typingParticipantId: clearTypingParticipant
          ? null
          : (typingParticipantId ?? this.typingParticipantId),
    );
  }
}

/// Filter options inside the iOS 26 Messages Inbox top-right Filter menu (`S13`).
enum InboxFilter {
  all("All Messages"),
  unread("Unread"),
  iMessage("iMessage"),
  smsRcs("RCS & SMS");

  const InboxFilter(this.label);
  final String label;
}
