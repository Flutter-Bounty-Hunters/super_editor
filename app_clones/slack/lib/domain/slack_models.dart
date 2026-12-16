import "dart:typed_data";

import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Online presence indicator for workspace members (`S01`, `S10`).
enum SlackPresence {
  active,
  away,
  dnd,
}

/// Primary left navigation rail destination (`S01`, `S02`).
enum SlackNavSection {
  home,
  dms,
  activity,
  later,
}

/// Sub-view inside the Home workspace sidebar (`S01`).
enum SlackHomeSubView {
  channel,
  threads,
  draftsAndSent,
  huddles,
}

/// Channel vs. direct message distinction.
enum SlackChannelKind {
  publicChannel,
  privateChannel,
  directMessage,
}

/// A workspace member or app bot (`S01`, `S08`, `S10`).
@immutable
class SlackUser {
  const SlackUser({
    required this.id,
    required this.handle,
    required this.displayName,
    required this.title,
    required this.avatarColor,
    required this.initials,
    this.presence = SlackPresence.active,
    this.isApp = false,
    this.statusEmoji,
    this.statusText,
  });

  final String id;
  final String handle;
  final String displayName;
  final String title;
  final Color avatarColor;
  final String initials;
  final SlackPresence presence;
  final bool isApp;
  final String? statusEmoji;
  final String? statusText;

  SlackUser copyWith({
    SlackPresence? presence,
    String? statusEmoji,
    String? statusText,
    bool clearStatus = false,
  }) {
    return SlackUser(
      id: id,
      handle: handle,
      displayName: displayName,
      title: title,
      avatarColor: avatarColor,
      initials: initials,
      presence: presence ?? this.presence,
      isApp: isApp,
      statusEmoji: clearStatus ? null : (statusEmoji ?? this.statusEmoji),
      statusText: clearStatus ? null : (statusText ?? this.statusText),
    );
  }
}

/// A Slack channel or direct message conversation (`S01`).
@immutable
class SlackChannel {
  const SlackChannel({
    required this.id,
    required this.name,
    required this.kind,
    this.topic = "",
    this.section = "Active projects",
    this.memberIds = const [],
    this.unreadCount = 0,
    this.dmUserId,
    this.hasActiveHuddle = false,
    this.huddleParticipantIds = const [],
  });

  final String id;
  final String name;
  final SlackChannelKind kind;
  final String topic;
  final String section;
  final List<String> memberIds;
  final int unreadCount;
  final String? dmUserId;
  final bool hasActiveHuddle;
  final List<String> huddleParticipantIds;

  String get displayPrefix => switch (kind) {
        SlackChannelKind.publicChannel => "#",
        SlackChannelKind.privateChannel => "🔒",
        SlackChannelKind.directMessage => "",
      };

  SlackChannel copyWith({
    String? topic,
    int? unreadCount,
    bool? hasActiveHuddle,
    List<String>? huddleParticipantIds,
  }) {
    return SlackChannel(
      id: id,
      name: name,
      kind: kind,
      topic: topic ?? this.topic,
      section: section,
      memberIds: memberIds,
      unreadCount: unreadCount ?? this.unreadCount,
      dmUserId: dmUserId,
      hasActiveHuddle: hasActiveHuddle ?? this.hasActiveHuddle,
      huddleParticipantIds: huddleParticipantIds ?? this.huddleParticipantIds,
    );
  }
}

/// An emoji reaction pill attached to a message (`S01`, `C03`).
@immutable
class SlackReaction {
  const SlackReaction({
    required this.emoji,
    required this.shortcode,
    required this.userIds,
  });

  final String emoji;
  final String shortcode;
  final List<String> userIds;

  int get count => userIds.length;

  bool hasReacted(String userId) => userIds.contains(userId);

  SlackReaction toggleForUser(String userId) {
    final next = List<String>.from(userIds);
    if (next.contains(userId)) {
      next.remove(userId);
    } else {
      next.add(userId);
    }
    return SlackReaction(emoji: emoji, shortcode: shortcode, userIds: next);
  }
}

/// Native Slack message table data (`S13`, `S14`).
@immutable
class SlackTableData {
  const SlackTableData({
    required this.headers,
    required this.rows,
  });

  final List<String> headers;
  final List<List<String>> rows;

  String get headerSummary => headers.join(", ");

  String get firstRowSummary {
    if (rows.isEmpty) {
      return "";
    }
    return rows.first.join(", ");
  }
}

/// Syntax-highlighted code snippet attachment with line numbers (`S12`).
@immutable
class SlackCodeSnippet {
  const SlackCodeSnippet({
    required this.title,
    required this.language,
    required this.code,
  });

  final String title;
  final String language;
  final String code;
}

/// Collapsible URL link unfurl preview card (`S12`).
@immutable
class SlackLinkUnfurl {
  const SlackLinkUnfurl({
    required this.url,
    required this.siteName,
    required this.title,
    required this.description,
    required this.accentColor,
    this.sizeLabel,
    this.imageUrl,
    this.imageBytes,
    this.imageAspectRatio,
    this.faviconUrl,
    this.faviconBytes,
    this.isCollapsed = false,
    this.isDismissed = false,
  });

  final String url;
  final String siteName;
  final String title;
  final String description;
  final Color accentColor;
  final String? sizeLabel;
  final String? imageUrl;
  final Uint8List? imageBytes;
  final double? imageAspectRatio;
  final String? faviconUrl;
  final Uint8List? faviconBytes;
  final bool isCollapsed;
  final bool isDismissed;

  bool get hasPreviewImage =>
      (imageBytes != null && imageBytes!.isNotEmpty) ||
      (imageUrl != null && imageUrl!.isNotEmpty);

  SlackLinkUnfurl copyWith({
    bool? isCollapsed,
    bool? isDismissed,
  }) {
    return SlackLinkUnfurl(
      url: url,
      siteName: siteName,
      title: title,
      description: description,
      accentColor: accentColor,
      sizeLabel: sizeLabel,
      imageUrl: imageUrl,
      imageBytes: imageBytes,
      imageAspectRatio: imageAspectRatio,
      faviconUrl: faviconUrl,
      faviconBytes: faviconBytes,
      isCollapsed: isCollapsed ?? this.isCollapsed,
      isDismissed: isDismissed ?? this.isDismissed,
    );
  }
}

/// File, Canvas, or Image attachment card (`S01`, `S02`, `S11`).
enum SlackFileKind {
  canvas,
  pdf,
  image,
  archive,
  spreadsheet,
}

@immutable
class SlackFileAttachment {
  const SlackFileAttachment({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.kind,
    required this.badgeColor,
    this.imageAccentColor,
    this.imageCaption,
  });

  final String id;
  final String title;
  final String subtitle;
  final SlackFileKind kind;
  final Color badgeColor;
  final Color? imageAccentColor;
  final String? imageCaption;
}

/// Voice / audio clip card (`S02`).
@immutable
class SlackAudioClip {
  const SlackAudioClip({
    required this.durationLabel,
    required this.transcript,
    required this.waveformBars,
  });

  final String durationLabel;
  final String transcript;
  final List<double> waveformBars;
}

/// Staged attachment inside a composer prior to sending (`S13`, `S12`).
@immutable
class SlackComposerAttachments {
  const SlackComposerAttachments({
    this.tables = const [],
    this.snippets = const [],
    this.files = const [],
  });

  final List<SlackTableData> tables;
  final List<SlackCodeSnippet> snippets;
  final List<SlackFileAttachment> files;

  bool get isEmpty => tables.isEmpty && snippets.isEmpty && files.isEmpty;
  bool get isNotEmpty => !isEmpty;

  SlackComposerAttachments copyWith({
    List<SlackTableData>? tables,
    List<SlackCodeSnippet>? snippets,
    List<SlackFileAttachment>? files,
  }) {
    return SlackComposerAttachments(
      tables: tables ?? this.tables,
      snippets: snippets ?? this.snippets,
      files: files ?? this.files,
    );
  }
}

/// A Slack channel or thread message (`S01`, `S06`, `S08`, `S12`, `S13`, `S14`).
class SlackMessage {
  SlackMessage({
    required this.id,
    required this.channelId,
    required this.authorId,
    required this.sentAt,
    required this.document,
    this.reactions = const [],
    this.replies = const [],
    this.tables = const [],
    this.snippets = const [],
    this.unfurls = const [],
    this.files = const [],
    this.audioClip,
    this.accentBarColor,
    this.isEdited = false,
    this.isPinned = false,
    this.isSaved = false,
    this.isSystemJoin = false,
    this.threadBroadcastParentId,
  });

  final String id;
  final String channelId;
  final String authorId;
  final DateTime sentAt;
  final MutableDocument document;
  final List<SlackReaction> reactions;
  final List<SlackMessage> replies;
  final List<SlackTableData> tables;
  final List<SlackCodeSnippet> snippets;
  final List<SlackLinkUnfurl> unfurls;
  final List<SlackFileAttachment> files;
  final SlackAudioClip? audioClip;
  final Color? accentBarColor;
  final bool isEdited;
  final bool isPinned;
  final bool isSaved;
  final bool isSystemJoin;
  final String? threadBroadcastParentId;

  SlackMessage copyWith({
    MutableDocument? document,
    List<SlackReaction>? reactions,
    List<SlackMessage>? replies,
    List<SlackTableData>? tables,
    List<SlackCodeSnippet>? snippets,
    List<SlackLinkUnfurl>? unfurls,
    List<SlackFileAttachment>? files,
    SlackAudioClip? audioClip,
    Color? accentBarColor,
    bool? isEdited,
    bool? isPinned,
    bool? isSaved,
  }) {
    return SlackMessage(
      id: id,
      channelId: channelId,
      authorId: authorId,
      sentAt: sentAt,
      document: document ?? this.document,
      reactions: reactions ?? this.reactions,
      replies: replies ?? this.replies,
      tables: tables ?? this.tables,
      snippets: snippets ?? this.snippets,
      unfurls: unfurls ?? this.unfurls,
      files: files ?? this.files,
      audioClip: audioClip ?? this.audioClip,
      accentBarColor: accentBarColor ?? this.accentBarColor,
      isEdited: isEdited ?? this.isEdited,
      isPinned: isPinned ?? this.isPinned,
      isSaved: isSaved ?? this.isSaved,
      isSystemJoin: isSystemJoin,
      threadBroadcastParentId: threadBroadcastParentId,
    );
  }
}

/// Unsent draft saved per channel (`S01`, `S03`).
@immutable
class SlackDraft {
  const SlackDraft({
    required this.channelId,
    required this.plainPreview,
    required this.mrkdwnSource,
    required this.updatedAt,
    this.attachments = const SlackComposerAttachments(),
  });

  final String channelId;
  final String plainPreview;
  final String mrkdwnSource;
  final DateTime updatedAt;
  final SlackComposerAttachments attachments;
}

/// A message scheduled for future delivery (`S02`).
@immutable
class SlackScheduledMessage {
  const SlackScheduledMessage({
    required this.id,
    required this.channelId,
    required this.scheduledFor,
    required this.scheduledLabel,
    required this.document,
    required this.plainPreview,
    this.attachments = const SlackComposerAttachments(),
  });

  final String id;
  final String channelId;
  final DateTime scheduledFor;
  final String scheduledLabel;
  final MutableDocument document;
  final String plainPreview;
  final SlackComposerAttachments attachments;
}

/// Entry in the categorized Emoji Picker & `:emoji:` inline autocomplete (`S11`).
@immutable
class SlackEmojiItem {
  const SlackEmojiItem({
    required this.emoji,
    required this.shortcode,
    required this.category,
    this.keywords = const [],
  });

  final String emoji;
  final String shortcode;
  final String category;
  final List<String> keywords;
}

/// Entry in the `/` Slash Commands autocomplete menu (`S04`, `S05`).
@immutable
class SlackSlashCommand {
  const SlackSlashCommand({
    required this.name,
    required this.hint,
    required this.description,
  });

  final String name;
  final String hint;
  final String description;
}
