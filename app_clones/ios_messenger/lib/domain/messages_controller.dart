import "dart:async";

import "package:ios_messenger/domain/messages_models.dart";
import "package:ios_messenger/domain/messages_seed_data.dart";
import "package:ios_messenger/editor/messages_attributions.dart";
import "package:ios_messenger/theme/messages_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Active bottom/modal panel state inside the conversation screen.
enum ActiveComposerPanel {
  none,
  textEffects,
  plusDrawer,
  photoPicker,
  stickerPicker,
  pollCreator,
  audioRecorder,
  sendLaterPicker,
  locationPicker,
}

/// Central controller managing conversations, messages, overlays, Tapbacks, Polls,
/// Send Later scheduling, inline editing, Undo Send, and Backgrounds.
class MessagesController extends ChangeNotifier {
  MessagesController({
    List<ConversationThread>? initialThreads,
    String? initialThreadId,
  })  : _threads = List<ConversationThread>.from(
          initialThreads ?? createSeedConversations(),
        ),
        _activeThreadId = initialThreadId ??
            (initialThreads?.first.id ?? "thread_elena");

  final List<ConversationThread> _threads;
  String _activeThreadId;
  var _nextId = 100;

  // Overlay & contextual state
  ActiveComposerPanel _activePanel = ActiveComposerPanel.none;
  String? _replyingToMessageId;
  String? _editingMessageId;
  String? _contextMenuMessageId;
  String? _tapbackSummaryMessageId;
  String? _focusedThreadRootMessageId;
  String? _selectingTextMessageId;
  var _showSendWithEffectOverlay = false;
  var _showDetailsSheet = false;
  DateTime? _scheduledSendTime;
  final List<PhotoAttachment> _stagedPhotos = [];
  final Set<String> _expandedEditHistoryMessageIds = {};
  final Set<String> _revealedInvisibleInkIds = {};
  ScreenEffect _activePlayingScreenEffect = ScreenEffect.none;
  var _screenEffectPlaybackToken = 0;

  // Inbox filter/search state
  InboxFilter _inboxFilter = InboxFilter.all;
  var _inboxSearchQuery = "";

  // Audio playback state
  String? _playingAudioMessageId;
  var _playingAudioProgress = 0.0;
  var _playingAudioDurationSeconds = 4;
  Timer? _audioTimer;

  /// Optional speech-to-text transcript used for the next recorded audio message.
  String? nextRecordedAudioTranscript;

  List<ConversationThread> get threads => List.unmodifiable(_threads);

  ConversationThread get activeThread {
    return _threads.firstWhere(
      (t) => t.id == _activeThreadId,
      orElse: () => _threads.first,
    );
  }

  /// Unread count across OTHER threads (displayed on the top-left `<` back pill).
  int get otherThreadsUnreadCount {
    var total = 0;
    for (final t in _threads) {
      if (t.id != _activeThreadId) {
        total += t.unreadCount;
      }
    }
    return total;
  }

  ActiveComposerPanel get activePanel => _activePanel;
  String? get replyingToMessageId => _replyingToMessageId;
  String? get editingMessageId => _editingMessageId;
  String? get contextMenuMessageId => _contextMenuMessageId;
  String? get tapbackSummaryMessageId => _tapbackSummaryMessageId;
  String? get focusedThreadRootMessageId => _focusedThreadRootMessageId;
  String? get selectingTextMessageId => _selectingTextMessageId;
  bool get showSendWithEffectOverlay => _showSendWithEffectOverlay;
  bool get showDetailsSheet => _showDetailsSheet;
  DateTime? get scheduledSendTime => _scheduledSendTime;
  List<PhotoAttachment> get stagedPhotos => List.unmodifiable(_stagedPhotos);
  ScreenEffect get activePlayingScreenEffect => _activePlayingScreenEffect;
  int get screenEffectPlaybackToken => _screenEffectPlaybackToken;
  InboxFilter get inboxFilter => _inboxFilter;
  String get inboxSearchQuery => _inboxSearchQuery;
  String? get playingAudioMessageId => _playingAudioMessageId;
  double get playingAudioProgress => _playingAudioProgress;

  bool isEditHistoryExpanded(String messageId) =>
      _expandedEditHistoryMessageIds.contains(messageId);

  bool isInvisibleInkRevealed(String messageId) =>
      _revealedInvisibleInkIds.contains(messageId);

  ChatMessage? messageById(String? id) {
    if (id == null) {
      return null;
    }
    for (final m in activeThread.messages) {
      if (m.id == id) {
        return m;
      }
    }
    return null;
  }

  /// Counts inline replies anchored to [parentMessageId] in the active conversation.
  List<ChatMessage> repliesFor(String parentMessageId) {
    return activeThread.messages
        .where((m) => m.replyToMessageId == parentMessageId && !m.isUnsent)
        .toList();
  }

  List<ConversationThread> get filteredInboxThreads {
    final query = _inboxSearchQuery.trim().toLowerCase();
    return _threads.where((t) {
      switch (_inboxFilter) {
        case InboxFilter.all:
          break;
        case InboxFilter.unread:
          if (t.unreadCount == 0) {
            return false;
          }
        case InboxFilter.iMessage:
          if (t.transport != MessageTransport.iMessage) {
            return false;
          }
        case InboxFilter.smsRcs:
          if (t.transport == MessageTransport.iMessage) {
            return false;
          }
      }
      if (query.isEmpty) {
        return true;
      }
      if (t.title.toLowerCase().contains(query)) {
        return true;
      }
      return t.messages.any(
        (m) => m.text.toPlainText().toLowerCase().contains(query),
      );
    }).toList();
  }

  void selectThread(String threadId) {
    if (_activeThreadId == threadId && activeThread.unreadCount == 0) {
      return;
    }
    _activeThreadId = threadId;
    _dismissAllOverlays();
    _stagedPhotos.clear();
    _scheduledSendTime = null;
    _replyingToMessageId = null;

    final idx = _threads.indexWhere((t) => t.id == threadId);
    if (idx >= 0 && _threads[idx].unreadCount > 0) {
      _threads[idx] = _threads[idx].copyWith(unreadCount: 0);
    }
    notifyListeners();
  }

  void startNewConversation({
    required String contactName,
    required MessageTransport transport,
  }) {
    final cleanName = contactName.trim();
    if (cleanName.isEmpty) {
      return;
    }

    // Reuse existing thread if same name exists.
    for (final t in _threads) {
      if (t.title.toLowerCase() == cleanName.toLowerCase()) {
        selectThread(t.id);
        return;
      }
    }

    final id = "thread_${_nextId++}";
    final parts = cleanName.split(RegExp(r"\s+"));
    final initials = parts.length >= 2
        ? "${parts.first[0]}${parts.last[0]}".toUpperCase()
        : cleanName.substring(0, cleanName.length >= 2 ? 2 : 1).toUpperCase();
    final participant = ChatParticipant(
      id: "user_${_nextId++}",
      fullName: cleanName,
      shortName: parts.first,
      initials: initials,
      avatarColor: const Color(0xFF7FA6E8),
    );
    final thread = ConversationThread(
      id: id,
      title: parts.first,
      participants: [meParticipant, participant],
      transport: transport,
      messages: const [],
    );
    _threads.insert(0, thread);
    selectThread(id);
  }

  void setInboxFilter(InboxFilter filter) {
    _inboxFilter = filter;
    notifyListeners();
  }

  void setInboxSearchQuery(String query) {
    _inboxSearchQuery = query;
    notifyListeners();
  }

  void deleteThread(String threadId) {
    if (_threads.length <= 1) {
      return;
    }
    _threads.removeWhere((t) => t.id == threadId);
    if (_activeThreadId == threadId) {
      _activeThreadId = _threads.first.id;
    }
    notifyListeners();
  }

  // --- Panels & Overlays ---

  void setActivePanel(ActiveComposerPanel panel) {
    _activePanel = _activePanel == panel ? ActiveComposerPanel.none : panel;
    _contextMenuMessageId = null;
    _tapbackSummaryMessageId = null;
    notifyListeners();
  }

  void closePanels() {
    if (_activePanel == ActiveComposerPanel.none &&
        _contextMenuMessageId == null &&
        _tapbackSummaryMessageId == null &&
        !_showSendWithEffectOverlay &&
        !_showDetailsSheet &&
        _selectingTextMessageId == null &&
        _editingMessageId == null) {
      return;
    }
    _dismissAllOverlays();
    notifyListeners();
  }

  void _dismissAllOverlays() {
    _activePanel = ActiveComposerPanel.none;
    _contextMenuMessageId = null;
    _tapbackSummaryMessageId = null;
    _showSendWithEffectOverlay = false;
    _showDetailsSheet = false;
    _selectingTextMessageId = null;
    _editingMessageId = null;
  }

  void openContextMenuForMessage(String messageId) {
    _contextMenuMessageId = messageId;
    _activePanel = ActiveComposerPanel.none;
    _tapbackSummaryMessageId = null;
    notifyListeners();
  }

  void closeContextMenu() {
    _contextMenuMessageId = null;
    notifyListeners();
  }

  void openTapbackSummary(String messageId) {
    _tapbackSummaryMessageId = messageId;
    _contextMenuMessageId = null;
    notifyListeners();
  }

  void closeTapbackSummary() {
    _tapbackSummaryMessageId = null;
    notifyListeners();
  }

  void startReplyTo(String messageId) {
    _replyingToMessageId = messageId;
    _contextMenuMessageId = null;
    _activePanel = ActiveComposerPanel.none;
    notifyListeners();
  }

  void cancelReply() {
    _replyingToMessageId = null;
    notifyListeners();
  }

  void openFocusedReplyThread(String rootMessageId) {
    _focusedThreadRootMessageId = rootMessageId;
    _replyingToMessageId = rootMessageId;
    _contextMenuMessageId = null;
    notifyListeners();
  }

  void closeFocusedReplyThread() {
    _focusedThreadRootMessageId = null;
    _replyingToMessageId = null;
    notifyListeners();
  }

  void startInlineEdit(String messageId) {
    final msg = messageById(messageId);
    if (msg == null ||
        !msg.canEdit(DateTime.now(), currentUserId, activeThread.transport)) {
      return;
    }
    _editingMessageId = messageId;
    _contextMenuMessageId = null;
    _activePanel = ActiveComposerPanel.none;
    notifyListeners();
  }

  void cancelInlineEdit() {
    _editingMessageId = null;
    notifyListeners();
  }

  void openPartialTextSelection(String messageId) {
    _selectingTextMessageId = messageId;
    _contextMenuMessageId = null;
    notifyListeners();
  }

  void closePartialTextSelection() {
    _selectingTextMessageId = null;
    notifyListeners();
  }

  void openSendWithEffectOverlay() {
    _showSendWithEffectOverlay = true;
    _activePanel = ActiveComposerPanel.none;
    notifyListeners();
  }

  void closeSendWithEffectOverlay() {
    _showSendWithEffectOverlay = false;
    notifyListeners();
  }

  void openDetailsSheet() {
    _showDetailsSheet = true;
    _activePanel = ActiveComposerPanel.none;
    notifyListeners();
  }

  void closeDetailsSheet() {
    _showDetailsSheet = false;
    notifyListeners();
  }

  // --- Composer Staging (Photos & Send Later) ---

  void toggleStagedPhoto(PhotoAttachment photo) {
    final idx = _stagedPhotos.indexWhere((p) => p.id == photo.id);
    if (idx >= 0) {
      _stagedPhotos.removeAt(idx);
    } else {
      _stagedPhotos.add(photo);
    }
    notifyListeners();
  }

  void removeStagedPhoto(String photoId) {
    _stagedPhotos.removeWhere((p) => p.id == photoId);
    notifyListeners();
  }

  void setScheduledSendTime(DateTime? time) {
    _scheduledSendTime = time;
    if (time == null && _activePanel == ActiveComposerPanel.sendLaterPicker) {
      _activePanel = ActiveComposerPanel.none;
    }
    notifyListeners();
  }

  // --- Sending, Editing, Unsending & Reactions ---

  ChatMessage? sendMessage({
    required AttributedText text,
    BubbleEffect bubbleEffect = BubbleEffect.none,
    ScreenEffect screenEffect = ScreenEffect.none,
    List<PhotoAttachment>? photos,
    AudioAttachment? audio,
    MessagePoll? poll,
    LocationAttachment? location,
    StickerAttachment? standaloneSticker,
  }) {
    final effectivePhotos = photos ?? List<PhotoAttachment>.from(_stagedPhotos);
    final plain = text.toPlainText().trim();
    if (plain.isEmpty &&
        effectivePhotos.isEmpty &&
        audio == null &&
        poll == null &&
        location == null &&
        standaloneSticker == null) {
      return null;
    }

    final preparedText = applyDataDetectors(cloneAttributedText(text));
    LinkPreviewCard? linkPreview;
    final url = extractFirstUrl(plain);
    if (url != null) {
      final uri = Uri.tryParse(url);
      final host = uri?.host.replaceFirst("www.", "") ?? "web";
      linkPreview = LinkPreviewCard(
        url: url,
        title: _friendlyTitleForHost(host),
        subtitle: host,
        badgeEmoji: "🔗",
        accentColor: const Color(0xFF0088FF),
      );
    }

    final isScheduled = _scheduledSendTime != null &&
        activeThread.transport == MessageTransport.iMessage;

    final message = ChatMessage(
      id: "msg_${_nextId++}",
      senderId: currentUserId,
      text: preparedText,
      sentAt: DateTime.now(),
      deliveryStatus: isScheduled ? DeliveryStatus.scheduled : DeliveryStatus.delivered,
      replyToMessageId: _replyingToMessageId,
      photos: effectivePhotos,
      audio: audio,
      poll: poll,
      linkPreview: linkPreview,
      location: location,
      standaloneSticker: standaloneSticker,
      bubbleEffect: activeThread.transport == MessageTransport.iMessage
          ? bubbleEffect
          : BubbleEffect.none,
      screenEffect: activeThread.transport == MessageTransport.iMessage
          ? screenEffect
          : ScreenEffect.none,
      scheduledFor: isScheduled ? _scheduledSendTime : null,
    );

    _updateActiveThread((thread) {
      return thread.copyWith(messages: [...thread.messages, message]);
    });

    _stagedPhotos.clear();
    _scheduledSendTime = null;
    _replyingToMessageId = _focusedThreadRootMessageId;
    _showSendWithEffectOverlay = false;
    _activePanel = ActiveComposerPanel.none;

    if (message.screenEffect != ScreenEffect.none) {
      replayScreenEffect(message.screenEffect);
    }

    notifyListeners();
    return message;
  }

  void commitInlineEdit(String messageId, AttributedText updatedText) {
    final cleanPlain = updatedText.toPlainText().trim();
    if (cleanPlain.isEmpty) {
      _editingMessageId = null;
      notifyListeners();
      return;
    }

    _updateActiveThread((thread) {
      final updatedMessages = thread.messages.map((m) {
        if (m.id != messageId) {
          return m;
        }
        if (m.text.toPlainText() == updatedText.toPlainText() &&
            m.text.spans == updatedText.spans) {
          return m;
        }
        return m.copyWith(
          text: applyDataDetectors(cloneAttributedText(updatedText)),
          editHistory: [
            ...m.editHistory,
            MessageEditRevision(
              text: cloneAttributedText(m.text),
              editedAt: DateTime.now(),
            ),
          ],
        );
      }).toList();
      return thread.copyWith(messages: updatedMessages);
    });

    _editingMessageId = null;
    notifyListeners();
  }

  void toggleEditHistoryExpanded(String messageId) {
    if (_expandedEditHistoryMessageIds.contains(messageId)) {
      _expandedEditHistoryMessageIds.remove(messageId);
    } else {
      _expandedEditHistoryMessageIds.add(messageId);
    }
    notifyListeners();
  }

  void undoSendMessage(String messageId) {
    _updateActiveThread((thread) {
      final updated = thread.messages.map((m) {
        if (m.id != messageId) {
          return m;
        }
        return m.copyWith(
          isUnsent: true,
          text: AttributedText("You unsent a message"),
          photos: const [],
          tapbacks: const [],
        );
      }).toList();
      return thread.copyWith(messages: updated);
    });
    _contextMenuMessageId = null;
    notifyListeners();
  }

  void deleteMessage(String messageId) {
    _updateActiveThread((thread) {
      return thread.copyWith(
        messages: thread.messages.where((m) => m.id != messageId).toList(),
      );
    });
    _contextMenuMessageId = null;
    notifyListeners();
  }

  /// Replaces the active thread with [snapshot] and clears transient overlays.
  @visibleForTesting
  void restoreThreadSnapshot(ConversationThread snapshot) {
    _updateActiveThread((_) => snapshot);
    _activePanel = ActiveComposerPanel.none;
    _replyingToMessageId = null;
    _editingMessageId = null;
    _contextMenuMessageId = null;
    _tapbackSummaryMessageId = null;
    _focusedThreadRootMessageId = null;
    _selectingTextMessageId = null;
    _showSendWithEffectOverlay = false;
    _showDetailsSheet = false;
    _scheduledSendTime = null;
    _stagedPhotos.clear();
    _expandedEditHistoryMessageIds.clear();
    _revealedInvisibleInkIds.clear();
    _activePlayingScreenEffect = ScreenEffect.none;
    _stopAudioPlayback(notify: false);
    notifyListeners();
  }

  void toggleTapback({
    required String messageId,
    required TapbackKind kind,
    String? customEmoji,
  }) {
    _updateActiveThread((thread) {
      final updated = thread.messages.map((m) {
        if (m.id != messageId) {
          return m;
        }
        final existingMine = m.tapbacks.where((t) => t.senderId == currentUserId).toList();
        final others = m.tapbacks.where((t) => t.senderId != currentUserId).toList();
        final candidate = TapbackReaction(
          senderId: currentUserId,
          kind: kind,
          customEmoji: customEmoji,
        );
        final isRemovingSame = existingMine.length == 1 && existingMine.first == candidate;
        return m.copyWith(
          tapbacks: isRemovingSame ? others : [...others, candidate],
        );
      }).toList();
      return thread.copyWith(messages: updated);
    });
    _contextMenuMessageId = null;
    notifyListeners();
  }

  void attachStickerToMessage(String messageId, StickerAttachment sticker) {
    _updateActiveThread((thread) {
      final updated = thread.messages.map((m) {
        if (m.id != messageId) {
          return m;
        }
        return m.copyWith(
          attachedStickers: [...m.attachedStickers, sticker],
        );
      }).toList();
      return thread.copyWith(messages: updated);
    });
    _contextMenuMessageId = null;
    notifyListeners();
  }

  // --- Polls (iOS 26) ---

  void togglePollVote(String messageId, String optionId) {
    castPollVoteAs(messageId, optionId, currentUserId);
  }

  void castPollVoteAs(String messageId, String optionId, String voterId) {
    _updateActiveThread((thread) {
      final updated = thread.messages.map((m) {
        if (m.id != messageId || m.poll == null) {
          return m;
        }
        final nextOptions = m.poll!.options.map((opt) {
          if (opt.id != optionId) {
            return opt;
          }
          final voters = List<String>.from(opt.voterIds);
          if (voters.contains(voterId)) {
            voters.remove(voterId);
          } else {
            voters.add(voterId);
          }
          return opt.copyWith(voterIds: voters);
        }).toList();
        return m.copyWith(poll: m.poll!.copyWith(options: nextOptions));
      }).toList();
      return thread.copyWith(messages: updated);
    });
    notifyListeners();
  }

  void addPollChoice(String messageId, String choiceText) {
    final trimmed = choiceText.trim();
    if (trimmed.isEmpty) {
      return;
    }
    _updateActiveThread((thread) {
      final updated = thread.messages.map((m) {
        if (m.id != messageId || m.poll == null) {
          return m;
        }
        if (m.poll!.options.length >= 12) {
          return m;
        }
        final nextOpt = PollOption(
          id: "opt_${_nextId++}",
          text: trimmed,
          voterIds: const [currentUserId],
        );
        return m.copyWith(
          poll: m.poll!.copyWith(options: [...m.poll!.options, nextOpt]),
        );
      }).toList();
      return thread.copyWith(messages: updated);
    });
    notifyListeners();
  }

  // --- Scheduled Messages (Send Later) ---

  void sendScheduledMessageNow(String messageId) {
    _updateActiveThread((thread) {
      final updated = thread.messages.map((m) {
        if (m.id != messageId) {
          return m;
        }
        return m.copyWith(
          sentAt: DateTime.now(),
          deliveryStatus: DeliveryStatus.delivered,
          clearScheduledFor: true,
        );
      }).toList();
      return thread.copyWith(messages: updated);
    });
    notifyListeners();
  }

  void rescheduleMessage(String messageId, DateTime newTime) {
    _updateActiveThread((thread) {
      final updated = thread.messages.map((m) {
        if (m.id != messageId) {
          return m;
        }
        return m.copyWith(scheduledFor: newTime);
      }).toList();
      return thread.copyWith(messages: updated);
    });
    notifyListeners();
  }

  // --- Conversation Backgrounds (iOS 26) ---

  void setConversationBackground(ConversationBackgroundStyle style) {
    if (activeThread.backgroundStyle == style) {
      return;
    }
    _updateActiveThread((thread) {
      final noticeText = style == ConversationBackgroundStyle.none
          ? "You removed the background"
          : "You changed the background to ${style.label}";
      final messages = List<ChatMessage>.from(thread.messages);
      final canReplaceTrailing = messages.isNotEmpty &&
          messages.last.isSystemNotice &&
          (messages.last.text
                  .toPlainText()
                  .startsWith("You changed the background") ||
              messages.last.text.toPlainText() == "You removed the background");
      final notice = ChatMessage(
        id: canReplaceTrailing ? messages.last.id : "sys_${_nextId++}",
        senderId: currentUserId,
        text: AttributedText(noticeText),
        sentAt: DateTime.now(),
        isSystemNotice: true,
      );
      if (canReplaceTrailing) {
        messages[messages.length - 1] = notice;
      } else {
        messages.add(notice);
      }
      return thread.copyWith(
        backgroundStyle: style,
        messages: messages,
      );
    });
    notifyListeners();
  }

  // --- Invisible Ink & Screen Effects ---

  void revealInvisibleInk(String messageId) {
    _revealedInvisibleInkIds.add(messageId);
    notifyListeners();
  }

  void replayScreenEffect(ScreenEffect effect) {
    if (effect == ScreenEffect.none) {
      return;
    }
    _activePlayingScreenEffect = effect;
    _screenEffectPlaybackToken++;
    notifyListeners();
  }

  void clearPlayingScreenEffect() {
    _activePlayingScreenEffect = ScreenEffect.none;
    notifyListeners();
  }

  // --- Typing Indicator & Audio Playback ---

  void setTypingParticipant(String? participantId) {
    _updateActiveThread((thread) {
      return participantId == null
          ? thread.copyWith(clearTypingParticipant: true)
          : thread.copyWith(typingParticipantId: participantId);
    });
    notifyListeners();
  }

  void toggleAudioPlayback(String messageId, int durationSeconds) {
    if (_playingAudioMessageId == messageId) {
      _stopAudioPlayback();
      return;
    }
    _stopAudioPlayback(notify: false);
    _playingAudioMessageId = messageId;
    _playingAudioProgress = 0.0;
    _playingAudioDurationSeconds = durationSeconds.clamp(1, 300);
    notifyListeners();

    final step = 0.033 / _playingAudioDurationSeconds;
    _audioTimer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      _playingAudioProgress = (_playingAudioProgress + step).clamp(0.0, 1.0);
      if (_playingAudioProgress >= 1.0) {
        _stopAudioPlayback();
      } else {
        notifyListeners();
      }
    });
  }

  void scrubAudioPlayback(String messageId, double fraction) {
    final clamped = fraction.clamp(0.0, 1.0);
    if (_playingAudioMessageId != messageId) {
      _stopAudioPlayback(notify: false);
      _playingAudioMessageId = messageId;
      _playingAudioProgress = clamped;
      notifyListeners();
      return;
    }
    _playingAudioProgress = clamped;
    notifyListeners();
  }

  void _stopAudioPlayback({bool notify = true}) {
    _audioTimer?.cancel();
    _audioTimer = null;
    _playingAudioMessageId = null;
    _playingAudioProgress = 0.0;
    if (notify) {
      notifyListeners();
    }
  }

  void _updateActiveThread(ConversationThread Function(ConversationThread) updater) {
    final idx = _threads.indexWhere((t) => t.id == _activeThreadId);
    if (idx >= 0) {
      _threads[idx] = updater(_threads[idx]);
    }
  }

  String _friendlyTitleForHost(String host) {
    if (host.contains("apple.com")) {
      return "Apple";
    }
    if (host.contains("github.com")) {
      return "GitHub Repository";
    }
    if (host.contains("flutter.dev")) {
      return "Flutter — Build apps for any screen";
    }
    return host;
  }

  @override
  void dispose() {
    _audioTimer?.cancel();
    super.dispose();
  }
}
