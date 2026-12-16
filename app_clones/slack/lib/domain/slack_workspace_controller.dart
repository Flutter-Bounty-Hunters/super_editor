import "dart:async";

import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/domain/slack_seed_data.dart";
import "package:slack/infrastructure/editor/document/slack_mrkdwn_serializer.dart";
import "package:slack/infrastructure/network/slack_link_unfurl_service.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";
import "package:super_editor/super_editor.dart";

/// Central reactive controller for the Slack Desktop workspace clone.
class SlackWorkspaceController extends ChangeNotifier {
  SlackWorkspaceController({
    SlackColorMode initialColorMode = SlackColorMode.light,
    SlackLinkUnfurlFetcher? linkUnfurlFetcher,
    SlackSeedWorkspace? seedWorkspace,
    this.paletteOverride,
  })  : _colorMode = initialColorMode,
        _linkUnfurlFetcher = linkUnfurlFetcher ?? fetchSlackLinkUnfurl {
    final seed = seedWorkspace ?? SlackSeedWorkspace.create();
    workspaceName = seed.workspaceName;
    _currentUserId = seed.currentUser.id;
    _users = {for (final u in seed.users) u.id: u};
    _channels = List<SlackChannel>.from(seed.channels);
    _messagesByChannel = {
      for (final entry in seed.messagesByChannel.entries)
        entry.key: List<SlackMessage>.from(entry.value),
    };
    _scheduledMessages = List<SlackScheduledMessage>.from(seed.scheduledMessages);
    _activeChannelId = _channels.first.id;
    _history.add(_activeChannelId);
    _historyIndex = 0;
  }

  late final String workspaceName;
  late final String _currentUserId;
  late final Map<String, SlackUser> _users;
  late final List<SlackChannel> _channels;
  late final Map<String, List<SlackMessage>> _messagesByChannel;
  late final List<SlackScheduledMessage> _scheduledMessages;
  final SlackPalette? paletteOverride;
  final SlackLinkUnfurlFetcher _linkUnfurlFetcher;
  final Set<Future<void>> _pendingUnfurlFutures = {};

  final Map<String, SlackDraft> _draftsByChannel = {};
  final List<String> _history = [];
  var _historyIndex = 0;

  late String _activeChannelId;
  SlackNavSection _navSection = SlackNavSection.home;
  SlackHomeSubView _homeSubView = SlackHomeSubView.channel;
  SlackColorMode _colorMode;
  var _isMarkupMode = false;
  var _isHuddleBannerDismissed = false;
  String? _activeThreadChannelId;
  String? _activeThreadMessageId;
  String? _editingMessageId;
  var _channelSearchQuery = "";
  String? _toastMessage;
  var _idCounter = 1000;
  var _disposed = false;

  /// Whether any asynchronous OpenGraph unfurl requests are currently in flight.
  bool get hasPendingUnfurls => _pendingUnfurlFutures.isNotEmpty;

  /// Awaits all in-flight asynchronous OpenGraph unfurl requests.
  Future<void> waitForPendingUnfurls() async {
    while (_pendingUnfurlFutures.isNotEmpty) {
      await Future.wait(List<Future<void>>.from(_pendingUnfurlFutures));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  // --- Read-only Accessors ---

  SlackColorMode get colorMode => _colorMode;
  SlackPalette get palette => paletteOverride ?? SlackPalette.forMode(_colorMode);
  bool get isMarkupMode => _isMarkupMode;
  SlackNavSection get navSection => _navSection;
  SlackHomeSubView get homeSubView => _homeSubView;
  String get activeChannelId => _activeChannelId;
  String get currentUserId => _currentUserId;
  SlackUser get currentUser => _users[_currentUserId]!;
  List<SlackUser> get users => _users.values.toList(growable: false);
  List<SlackChannel> get channels => List.unmodifiable(_channels);
  List<SlackScheduledMessage> get scheduledMessages => List.unmodifiable(_scheduledMessages);
  Map<String, SlackDraft> get draftsByChannel => Map.unmodifiable(_draftsByChannel);
  bool get canGoBack => _historyIndex > 0;
  bool get canGoForward => _historyIndex < _history.length - 1;
  bool get isHuddleBannerDismissed => _isHuddleBannerDismissed;
  String? get editingMessageId => _editingMessageId;
  String get channelSearchQuery => _channelSearchQuery;
  String? get toastMessage => _toastMessage;

  Map<String, SlackUser> get usersByHandle => {
        for (final u in _users.values) u.handle: u,
      };

  Map<String, SlackChannel> get channelsByName => {
        for (final c in _channels)
          if (c.kind != SlackChannelKind.directMessage) c.name: c,
      };

  SlackUser? userById(String id) => _users[id];

  SlackChannel get activeChannel =>
      _channels.firstWhere((c) => c.id == _activeChannelId, orElse: () => _channels.first);

  SlackChannel? channelById(String id) {
    for (final c in _channels) {
      if (c.id == id) {
        return c;
      }
    }
    return null;
  }

  List<SlackChannel> get publicAndPrivateChannels => _channels
      .where((c) => c.kind != SlackChannelKind.directMessage)
      .toList(growable: false);

  List<SlackChannel> get directMessageChannels => _channels
      .where((c) => c.kind == SlackChannelKind.directMessage)
      .toList(growable: false);

  int get totalUnreadCount => _channels.fold(0, (sum, c) => sum + c.unreadCount);

  List<SlackMessage> messagesForChannel(String channelId) {
    final all = _messagesByChannel[channelId] ?? const [];
    if (_channelSearchQuery.trim().isEmpty || channelId != _activeChannelId) {
      return List.unmodifiable(all);
    }
    final q = _channelSearchQuery.trim().toLowerCase();
    return all.where((m) {
      final author = userById(m.authorId)?.displayName.toLowerCase() ?? "";
      final text = slackDocumentToPlainText(m.document).toLowerCase();
      return text.contains(q) || author.contains(q);
    }).toList(growable: false);
  }

  SlackMessage? get activeThreadMessage {
    if (_activeThreadChannelId == null || _activeThreadMessageId == null) {
      return null;
    }
    final list = _messagesByChannel[_activeThreadChannelId];
    if (list == null) {
      return null;
    }
    for (final m in list) {
      if (m.id == _activeThreadMessageId) {
        return m;
      }
    }
    return null;
  }

  SlackChannel? get activeThreadChannel =>
      _activeThreadChannelId != null ? channelById(_activeThreadChannelId!) : null;

  bool get isThreadPanelOpen => activeThreadMessage != null;

  List<SlackMessage> get allThreadedMessages {
    final result = <SlackMessage>[];
    for (final list in _messagesByChannel.values) {
      for (final msg in list) {
        if (msg.replies.isNotEmpty) {
          result.add(msg);
        }
      }
    }
    return result;
  }

  List<SlackMessage> get allSavedMessages {
    final result = <SlackMessage>[];
    for (final list in _messagesByChannel.values) {
      for (final msg in list) {
        if (msg.isSaved) {
          result.add(msg);
        }
      }
    }
    return result;
  }

  List<SlackMessage> get recentSentByCurrentUser {
    final result = <SlackMessage>[];
    for (final list in _messagesByChannel.values) {
      for (final msg in list) {
        if (msg.authorId == _currentUserId) {
          result.add(msg);
        }
      }
    }
    result.sort((a, b) => b.sentAt.compareTo(a.sentAt));
    return result;
  }

  // --- Navigation & Preferences ---

  void setColorMode(SlackColorMode mode) {
    if (_colorMode == mode) {
      return;
    }
    _colorMode = mode;
    notifyListeners();
  }

  void toggleColorMode() {
    setColorMode(_colorMode == SlackColorMode.light ? SlackColorMode.dark : SlackColorMode.light);
  }

  void setMarkupMode({required bool enabled}) {
    if (_isMarkupMode == enabled) {
      return;
    }
    _isMarkupMode = enabled;
    notifyListeners();
  }

  void selectNavSection(SlackNavSection section) {
    _navSection = section;
    if (section == SlackNavSection.dms) {
      final firstDm = directMessageChannels.firstOrNull;
      if (firstDm != null && activeChannel.kind != SlackChannelKind.directMessage) {
        selectChannel(firstDm.id);
        return;
      }
    }
    notifyListeners();
  }

  void selectHomeSubView(SlackHomeSubView view) {
    _navSection = SlackNavSection.home;
    _homeSubView = view;
    notifyListeners();
  }

  void selectChannel(String channelId, {bool recordHistory = true}) {
    final index = _channels.indexWhere((c) => c.id == channelId);
    if (index == -1) {
      return;
    }
    _activeChannelId = channelId;
    _homeSubView = SlackHomeSubView.channel;
    if (_channels[index].kind == SlackChannelKind.directMessage &&
        _navSection != SlackNavSection.dms) {
      _navSection = SlackNavSection.home;
    } else if (_channels[index].kind != SlackChannelKind.directMessage) {
      _navSection = SlackNavSection.home;
    }
    _channels[index] = _channels[index].copyWith(unreadCount: 0);
    _editingMessageId = null;
    _channelSearchQuery = "";

    if (recordHistory) {
      if (_historyIndex < _history.length - 1) {
        _history.removeRange(_historyIndex + 1, _history.length);
      }
      if (_history.isEmpty || _history.last != channelId) {
        _history.add(channelId);
        _historyIndex = _history.length - 1;
      }
    }
    notifyListeners();
  }

  void goBack() {
    if (!canGoBack) {
      return;
    }
    _historyIndex--;
    selectChannel(_history[_historyIndex], recordHistory: false);
  }

  void goForward() {
    if (!canGoForward) {
      return;
    }
    _historyIndex++;
    selectChannel(_history[_historyIndex], recordHistory: false);
  }

  void selectAdjacentChannel({required int delta}) {
    final idx = _channels.indexWhere((c) => c.id == _activeChannelId);
    if (idx == -1) {
      return;
    }
    final nextIdx = (idx + delta).clamp(0, _channels.length - 1);
    if (nextIdx != idx) {
      selectChannel(_channels[nextIdx].id);
    }
  }

  void markActiveChannelRead() {
    final idx = _channels.indexWhere((c) => c.id == _activeChannelId);
    if (idx != -1 && _channels[idx].unreadCount > 0) {
      _channels[idx] = _channels[idx].copyWith(unreadCount: 0);
      notifyListeners();
    }
  }

  void markAllChannelsRead() {
    for (var i = 0; i < _channels.length; i++) {
      if (_channels[i].unreadCount > 0) {
        _channels[i] = _channels[i].copyWith(unreadCount: 0);
      }
    }
    showToast("Marked all conversations as read");
  }

  void setChannelSearchQuery(String query) {
    if (_channelSearchQuery == query) {
      return;
    }
    _channelSearchQuery = query;
    notifyListeners();
  }

  void dismissHuddleBanner() {
    _isHuddleBannerDismissed = true;
    notifyListeners();
  }

  void createChannel(String rawName, {String topic = ""}) {
    final slug = rawName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r"[^a-z0-9\-_]"), "-")
        .replaceAll(RegExp("-+"), "-");
    if (slug.isEmpty) {
      return;
    }
    final id = "ch_custom_${++_idCounter}";
    final channel = SlackChannel(
      id: id,
      name: slug,
      kind: SlackChannelKind.publicChannel,
      section: "Active projects",
      topic: topic,
      memberIds: [_currentUserId],
    );
    _channels.insert(publicAndPrivateChannels.length, channel);
    _messagesByChannel[id] = [
      SlackMessage(
        id: "m_join_${++_idCounter}",
        channelId: id,
        authorId: _currentUserId,
        sentAt: DateTime.now(),
        document: MutableDocument(
          nodes: [
            ParagraphNode(
              id: Editor.createNodeId(),
              text: AttributedText("joined #$slug."),
            ),
          ],
        ),
        isSystemJoin: true,
      ),
    ];
    selectChannel(id);
  }

  void updateCurrentUserStatus({String? emoji, String? text, SlackPresence? presence}) {
    final current = currentUser;
    _users[_currentUserId] = current.copyWith(
      statusEmoji: emoji,
      statusText: text,
      presence: presence,
    );
    notifyListeners();
  }

  void showToast(String message) {
    _toastMessage = message;
    notifyListeners();
  }

  void clearToast() {
    if (_toastMessage == null) {
      return;
    }
    _toastMessage = null;
    notifyListeners();
  }

  // --- Messaging, Slash Commands & Drafts ---

  /// Sends a message to [channelId] (defaulting to [activeChannelId]).
  ///
  /// Handles Markup Mode parsing, `/slash` commands, automatic URL unfurling,
  /// staged tables/snippets/files, and clearing the channel draft.
  SlackMessage? sendMessage({
    required Document document,
    String? channelId,
    SlackComposerAttachments attachments = const SlackComposerAttachments(),
  }) {
    final targetChannelId = channelId ?? _activeChannelId;
    final plain = slackDocumentToPlainText(document).trim();
    if (plain.isEmpty && attachments.isEmpty) {
      return null;
    }

    // Intercept Slack /slash commands
    if (plain.startsWith("/")) {
      final handled = _tryExecuteSlashCommand(plain, targetChannelId);
      if (handled) {
        _draftsByChannel.remove(targetChannelId);
        notifyListeners();
        return null;
      }
    }

    final finalDoc = _isMarkupMode
        ? parseSlackMrkdwn(
            plain,
            usersByHandle: usersByHandle,
            channelsByName: channelsByName,
            currentUserId: _currentUserId,
          )
        : cloneSlackDocument(document);
    autoLinkUrlsInSlackDocument(finalDoc);
    refreshHexColorsInSlackDocument(finalDoc);

    final urls = extractUrlsFromDocument(finalDoc);

    final msg = SlackMessage(
      id: "m_${++_idCounter}",
      channelId: targetChannelId,
      authorId: _currentUserId,
      sentAt: DateTime.now(),
      document: finalDoc,
      tables: List<SlackTableData>.from(attachments.tables),
      snippets: List<SlackCodeSnippet>.from(attachments.snippets),
      files: List<SlackFileAttachment>.from(attachments.files),
    );

    _messagesByChannel.putIfAbsent(targetChannelId, () => []).add(msg);
    _draftsByChannel.remove(targetChannelId);
    notifyListeners();
    if (urls.isNotEmpty) {
      _scheduleUnfurlResolution(targetChannelId, [msg.id], urls);
    }
    return msg;
  }

  bool _tryExecuteSlashCommand(String raw, String channelId) {
    final parts = raw.split(RegExp(r"\s+"));
    final cmd = parts.first.toLowerCase();
    final arg = parts.length > 1 ? raw.substring(cmd.length).trim() : "";

    switch (cmd) {
      case "/shrug":
        final text = arg.isEmpty ? r"¯\_(ツ)_/¯" : r"$arg ¯\_(ツ)_/¯".replaceFirst(r"$arg", arg);
        final msg = SlackMessage(
          id: "m_${++_idCounter}",
          channelId: channelId,
          authorId: _currentUserId,
          sentAt: DateTime.now(),
          document: MutableDocument(
            nodes: [ParagraphNode(id: Editor.createNodeId(), text: AttributedText(text))],
          ),
        );
        _messagesByChannel.putIfAbsent(channelId, () => []).add(msg);
        return true;

      case "/topic":
        if (arg.isNotEmpty) {
          final idx = _channels.indexWhere((c) => c.id == channelId);
          if (idx != -1) {
            _channels[idx] = _channels[idx].copyWith(topic: arg);
            showToast("Channel topic updated");
          }
        }
        return true;

      case "/status":
        updateCurrentUserStatus(
          emoji: arg.isEmpty ? null : "💬",
          text: arg.isEmpty ? null : arg,
        );
        showToast(arg.isEmpty ? "Cleared your status" : "Status set to: $arg");
        return true;

      case "/dnd":
        updateCurrentUserStatus(presence: SlackPresence.dnd);
        showToast("Notifications paused (${arg.isEmpty ? "1 hour" : arg})");
        return true;

      case "/darkmode":
        toggleColorMode();
        showToast("Switched to ${_colorMode == SlackColorMode.dark ? "Dark" : "Light"} mode");
        return true;

      case "/markup":
        setMarkupMode(enabled: !_isMarkupMode);
        showToast(_isMarkupMode ? "Format messages with markup: ON" : "WYSIWYG formatting: ON");
        return true;

      case "/collapse":
        setAllUnfurlsCollapsed(channelId, collapsed: true);
        showToast("Collapsed all link previews");
        return true;

      case "/expand":
        setAllUnfurlsCollapsed(channelId, collapsed: false);
        showToast("Expanded all link previews");
        return true;

      case "/remind":
        showToast("Reminder saved: ${arg.isEmpty ? "Check back in 30m" : arg}");
        return true;

      default:
        return false;
    }
  }

  void setAllUnfurlsCollapsed(String channelId, {required bool collapsed}) {
    final list = _messagesByChannel[channelId];
    if (list == null) {
      return;
    }
    for (var i = 0; i < list.length; i++) {
      if (list[i].unfurls.isEmpty) {
        continue;
      }
      list[i] = list[i].copyWith(
        unfurls: [
          for (final u in list[i].unfurls) u.copyWith(isCollapsed: collapsed),
        ],
      );
    }
    notifyListeners();
  }

  // --- Drafts & Scheduled Messages ---

  void saveDraft({
    required String channelId,
    required Document document,
    SlackComposerAttachments attachments = const SlackComposerAttachments(),
    bool notify = true,
  }) {
    final plain = slackDocumentToPlainText(document).trim();
    if (plain.isEmpty && attachments.isEmpty) {
      if (_draftsByChannel.remove(channelId) != null && notify) {
        notifyListeners();
      }
      return;
    }
    _draftsByChannel[channelId] = SlackDraft(
      channelId: channelId,
      plainPreview: plain.isEmpty ? "Staged attachment" : plain,
      mrkdwnSource: serializeSlackMrkdwn(document),
      updatedAt: DateTime.now(),
      attachments: attachments,
    );
    if (notify) {
      notifyListeners();
    }
  }

  void notifyDraftsChanged() => notifyListeners();

  SlackDraft? draftForChannel(String channelId) => _draftsByChannel[channelId];

  void deleteDraft(String channelId) {
    if (_draftsByChannel.remove(channelId) != null) {
      notifyListeners();
    }
  }

  void scheduleMessage({
    required String channelId,
    required Document document,
    required DateTime scheduledFor,
    required String scheduledLabel,
    SlackComposerAttachments attachments = const SlackComposerAttachments(),
  }) {
    final plain = slackDocumentToPlainText(document).trim();
    if (plain.isEmpty && attachments.isEmpty) {
      return;
    }
    _scheduledMessages.add(
      SlackScheduledMessage(
        id: "sched_${++_idCounter}",
        channelId: channelId,
        scheduledFor: scheduledFor,
        scheduledLabel: scheduledLabel,
        document: cloneSlackDocument(document),
        plainPreview: plain.isEmpty ? "Scheduled attachment" : plain,
        attachments: attachments,
      ),
    );
    _draftsByChannel.remove(channelId);
    showToast("Message scheduled for $scheduledLabel");
  }

  void sendScheduledNow(String scheduledId) {
    final idx = _scheduledMessages.indexWhere((s) => s.id == scheduledId);
    if (idx == -1) {
      return;
    }
    final item = _scheduledMessages.removeAt(idx);
    sendMessage(
      document: item.document,
      channelId: item.channelId,
      attachments: item.attachments,
    );
    showToast("Scheduled message sent");
  }

  void deleteScheduledMessage(String scheduledId) {
    _scheduledMessages.removeWhere((s) => s.id == scheduledId);
    notifyListeners();
  }

  // --- Threads (`S08`, `S09`) ---

  void openThread(String channelId, String messageId) {
    _activeThreadChannelId = channelId;
    _activeThreadMessageId = messageId;
    notifyListeners();
  }

  void closeThread() {
    if (_activeThreadMessageId == null) {
      return;
    }
    _activeThreadChannelId = null;
    _activeThreadMessageId = null;
    notifyListeners();
  }

  SlackMessage? sendThreadReply({
    required Document document,
    SlackComposerAttachments attachments = const SlackComposerAttachments(),
    bool alsoSendToChannel = false,
  }) {
    final channelId = _activeThreadChannelId;
    final parentId = _activeThreadMessageId;
    if (channelId == null || parentId == null) {
      return null;
    }
    final list = _messagesByChannel[channelId];
    if (list == null) {
      return null;
    }
    final parentIdx = list.indexWhere((m) => m.id == parentId);
    if (parentIdx == -1) {
      return null;
    }
    final plain = slackDocumentToPlainText(document).trim();
    if (plain.isEmpty && attachments.isEmpty) {
      return null;
    }

    final finalDoc = _isMarkupMode
        ? parseSlackMrkdwn(
            plain,
            usersByHandle: usersByHandle,
            channelsByName: channelsByName,
            currentUserId: _currentUserId,
          )
        : cloneSlackDocument(document);
    autoLinkUrlsInSlackDocument(finalDoc);
    refreshHexColorsInSlackDocument(finalDoc);

    final urls = extractUrlsFromDocument(finalDoc);

    final reply = SlackMessage(
      id: "r_${++_idCounter}",
      channelId: channelId,
      authorId: _currentUserId,
      sentAt: DateTime.now(),
      document: finalDoc,
      tables: List<SlackTableData>.from(attachments.tables),
      snippets: List<SlackCodeSnippet>.from(attachments.snippets),
      files: List<SlackFileAttachment>.from(attachments.files),
    );

    final updatedReplies = [...list[parentIdx].replies, reply];
    list[parentIdx] = list[parentIdx].copyWith(replies: updatedReplies);

    final unfurlTargetIds = <String>[reply.id];

    // "Also send to #channel" checkbox (`S09`)
    if (alsoSendToChannel) {
      final broadcast = SlackMessage(
        id: "m_bcast_${++_idCounter}",
        channelId: channelId,
        authorId: _currentUserId,
        sentAt: reply.sentAt,
        document: cloneSlackDocument(finalDoc),
        tables: List<SlackTableData>.from(attachments.tables),
        snippets: List<SlackCodeSnippet>.from(attachments.snippets),
        files: List<SlackFileAttachment>.from(attachments.files),
        threadBroadcastParentId: parentId,
      );
      list.add(broadcast);
      unfurlTargetIds.add(broadcast.id);
    }

    notifyListeners();
    if (urls.isNotEmpty) {
      _scheduleUnfurlResolution(channelId, unfurlTargetIds, urls);
    }
    return reply;
  }

  // --- Inline Message Editing, Reactions, Pinning, Saving, Deletion (`S07`) ---

  void startEditingMessage(String messageId) {
    _editingMessageId = messageId;
    notifyListeners();
  }

  /// Up-arrow in empty composer edits the user's most recent message in the active channel (`ux_behaviors.md`).
  bool startEditingLastOwnMessage() {
    final list = _messagesByChannel[_activeChannelId];
    if (list == null) {
      return false;
    }
    for (var i = list.length - 1; i >= 0; i--) {
      if (list[i].authorId != _currentUserId || list[i].isSystemJoin) {
        continue;
      }
      _editingMessageId = list[i].id;
      notifyListeners();
      return true;
    }
    return false;
  }

  void cancelEditingMessage() {
    if (_editingMessageId == null) {
      return;
    }
    _editingMessageId = null;
    notifyListeners();
  }

  void saveEditedMessage(String channelId, String messageId, Document updatedDocument) {
    final list = _messagesByChannel[channelId];
    if (list == null) {
      return;
    }
    final nextDoc = cloneSlackDocument(updatedDocument);
    autoLinkUrlsInSlackDocument(nextDoc);
    refreshHexColorsInSlackDocument(nextDoc);
    final urls = extractUrlsFromDocument(nextDoc);

    final idx = list.indexWhere((m) => m.id == messageId);
    if (idx != -1) {
      list[idx] = list[idx].copyWith(
        document: nextDoc,
        isEdited: true,
      );
      _editingMessageId = null;
      notifyListeners();
      if (urls.isNotEmpty) {
        _scheduleUnfurlResolution(channelId, [messageId], urls);
      }
      return;
    }
    // Check thread replies
    for (var i = 0; i < list.length; i++) {
      final rIdx = list[i].replies.indexWhere((r) => r.id == messageId);
      if (rIdx == -1) {
        continue;
      }
      final nextReplies = List<SlackMessage>.from(list[i].replies);
      nextReplies[rIdx] = nextReplies[rIdx].copyWith(
        document: nextDoc,
        isEdited: true,
      );
      list[i] = list[i].copyWith(replies: nextReplies);
      _editingMessageId = null;
      notifyListeners();
      if (urls.isNotEmpty) {
        _scheduleUnfurlResolution(channelId, [messageId], urls);
      }
      return;
    }
  }

  void deleteMessage(String channelId, String messageId) {
    final list = _messagesByChannel[channelId];
    if (list == null) {
      return;
    }
    final beforeLen = list.length;
    list.removeWhere((m) => m.id == messageId);
    if (list.length != beforeLen) {
      if (_activeThreadMessageId == messageId) {
        _activeThreadMessageId = null;
        _activeThreadChannelId = null;
      }
      notifyListeners();
      return;
    }
    for (var i = 0; i < list.length; i++) {
      final nextReplies = list[i].replies.where((r) => r.id != messageId).toList();
      if (nextReplies.length == list[i].replies.length) {
        continue;
      }
      list[i] = list[i].copyWith(replies: nextReplies);
      notifyListeners();
      return;
    }
  }

  void toggleReaction(
    String channelId,
    String messageId, {
    required String emoji,
    required String shortcode,
  }) {
    _updateMessageById(channelId, messageId, (msg) {
      final reactions = List<SlackReaction>.from(msg.reactions);
      final idx = reactions.indexWhere((r) => r.emoji == emoji);
      if (idx == -1) {
        reactions.add(
          SlackReaction(emoji: emoji, shortcode: shortcode, userIds: [_currentUserId]),
        );
      } else {
        final updated = reactions[idx].toggleForUser(_currentUserId);
        if (updated.count == 0) {
          reactions.removeAt(idx);
        } else {
          reactions[idx] = updated;
        }
      }
      return msg.copyWith(reactions: reactions);
    });
  }

  void toggleSaveMessage(String channelId, String messageId) {
    _updateMessageById(channelId, messageId, (msg) {
      final next = !msg.isSaved;
      showToast(next ? "Saved to Later" : "Removed from saved items");
      return msg.copyWith(isSaved: next);
    });
  }

  void togglePinMessage(String channelId, String messageId) {
    _updateMessageById(channelId, messageId, (msg) {
      final next = !msg.isPinned;
      showToast(next ? "Pinned to channel" : "Unpinned from channel");
      return msg.copyWith(isPinned: next);
    });
  }

  void toggleTaskInMessage(String channelId, String messageId, String taskNodeId) {
    _updateMessageById(channelId, messageId, (msg) {
      final node = msg.document.getNodeById(taskNodeId);
      if (node is TaskNode) {
        msg.document.replaceNodeById(
          taskNodeId,
          TaskNode(
            id: node.id,
            text: node.text.copy(),
            isComplete: !node.isComplete,
            indent: node.indent,
          ),
        );
      }
      return msg;
    });
  }

  void toggleUnfurlCollapsed(String channelId, String messageId, int unfurlIndex) {
    _updateMessageById(channelId, messageId, (msg) {
      if (unfurlIndex < 0 || unfurlIndex >= msg.unfurls.length) {
        return msg;
      }
      final next = List<SlackLinkUnfurl>.from(msg.unfurls);
      next[unfurlIndex] = next[unfurlIndex].copyWith(isCollapsed: !next[unfurlIndex].isCollapsed);
      return msg.copyWith(unfurls: next);
    });
  }

  void dismissUnfurl(String channelId, String messageId, int unfurlIndex) {
    _updateMessageById(channelId, messageId, (msg) {
      if (unfurlIndex < 0 || unfurlIndex >= msg.unfurls.length) {
        return msg;
      }
      final next = List<SlackLinkUnfurl>.from(msg.unfurls);
      next[unfurlIndex] = next[unfurlIndex].copyWith(isDismissed: true);
      return msg.copyWith(unfurls: next);
    });
  }

  void _updateMessageById(
    String channelId,
    String messageId,
    SlackMessage Function(SlackMessage) transform,
  ) {
    final list = _messagesByChannel[channelId];
    if (list == null) {
      return;
    }
    final idx = list.indexWhere((m) => m.id == messageId);
    if (idx != -1) {
      list[idx] = transform(list[idx]);
      notifyListeners();
      return;
    }
    for (var i = 0; i < list.length; i++) {
      final rIdx = list[i].replies.indexWhere((r) => r.id == messageId);
      if (rIdx == -1) {
        continue;
      }
      final nextReplies = List<SlackMessage>.from(list[i].replies);
      nextReplies[rIdx] = transform(nextReplies[rIdx]);
      list[i] = list[i].copyWith(replies: nextReplies);
      notifyListeners();
      return;
    }
  }

  void _scheduleUnfurlResolution(
    String channelId,
    List<String> messageIds,
    List<String> urls,
  ) {
    for (final url in urls) {
      unawaited(_resolveSingleUnfurl(channelId, messageIds, url));
    }
  }

  Future<void> _resolveSingleUnfurl(
    String channelId,
    List<String> messageIds,
    String url,
  ) {
    late final Future<void> task;
    task = () async {
      try {
        final unfurl = await _linkUnfurlFetcher(url);
        if (_disposed || unfurl == null) {
          return;
        }
        for (final messageId in messageIds) {
          _updateMessageById(channelId, messageId, (msg) {
            if (msg.unfurls.any((existing) => existing.url == unfurl.url)) {
              return msg;
            }
            return msg.copyWith(unfurls: [...msg.unfurls, unfurl]);
          });
        }
      } catch (_) {
        // Ignore network/parse errors gracefully — message remains cleanly posted without preview.
      } finally {
        _pendingUnfurlFutures.remove(task);
      }
    }();
    _pendingUnfurlFutures.add(task);
    return task;
  }
}
