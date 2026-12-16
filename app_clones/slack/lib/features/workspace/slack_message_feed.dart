import "dart:async";

import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:intl/intl.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/domain/slack_workspace_controller.dart";
import "package:slack/features/composer/slack_message_composer.dart";
import "package:slack/infrastructure/editor/components/slack_document_components.dart";
import "package:slack/infrastructure/editor/document/slack_mrkdwn_serializer.dart";
import "package:slack/infrastructure/overlays/slack_emoji_picker.dart";
import "package:slack/infrastructure/overlays/slack_modals.dart";
import "package:slack/infrastructure/theme/slack_avatar.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";

/// Center channel pane: Header, scrollable Message Feed with Date Dividers,
/// Huddle banner, and docked `SuperEditor` Message Composer (`S01`, `S05`, `S07`, `S15`).
class SlackChannelView extends StatefulWidget {
  const SlackChannelView({
    super.key,
    required this.controller,
    required this.onOpenQuickSwitcher,
    required this.onOpenShortcutsModal,
    this.onOpenPreferences,
    this.onMainComposerReady,
  });

  final SlackWorkspaceController controller;
  final VoidCallback onOpenQuickSwitcher;
  final VoidCallback onOpenShortcutsModal;
  final VoidCallback? onOpenPreferences;
  final ValueChanged<SlackComposerHandle>? onMainComposerReady;

  @override
  State<SlackChannelView> createState() => _SlackChannelViewState();
}

class _SlackChannelViewState extends State<SlackChannelView> {
  final _feedScrollController = ScrollController();
  final _searchFocusNode = FocusNode();
  final _searchTextController = TextEditingController();
  var _showChannelSearchBar = false;
  var _lastMessageCount = 0;
  var _lastUnfurlCount = 0;
  var _lastChannelId = "";

  int _countUnfurls(String channelId) {
    var total = 0;
    for (final m in widget.controller.messagesForChannel(channelId)) {
      total += m.unfurls.length;
    }
    return total;
  }

  @override
  void initState() {
    super.initState();
    _lastChannelId = widget.controller.activeChannelId;
    _lastMessageCount = widget.controller.messagesForChannel(_lastChannelId).length;
    _lastUnfurlCount = _countUnfurls(_lastChannelId);
    widget.controller.addListener(_onControllerUpdated);
    _jumpToBottom();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerUpdated);
    _feedScrollController.dispose();
    _searchFocusNode.dispose();
    _searchTextController.dispose();
    super.dispose();
  }

  void _onControllerUpdated() {
    final activeId = widget.controller.activeChannelId;
    final count = widget.controller.messagesForChannel(activeId).length;
    final unfurlCount = _countUnfurls(activeId);
    if (activeId != _lastChannelId) {
      _lastChannelId = activeId;
      _lastMessageCount = count;
      _lastUnfurlCount = unfurlCount;
      _jumpToBottom();
      return;
    }
    if (count > _lastMessageCount || unfurlCount > _lastUnfurlCount) {
      _scrollToBottom();
    }
    _lastMessageCount = count;
    _lastUnfurlCount = unfurlCount;
  }

  void _jumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_feedScrollController.hasClients) {
        return;
      }
      _feedScrollController.jumpTo(_feedScrollController.position.maxScrollExtent);
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_feedScrollController.hasClients) {
        return;
      }
      unawaited(
        _feedScrollController.animateTo(
          _feedScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        ),
      );
    });
  }

  void _scrollToTop() {
    if (!_feedScrollController.hasClients) {
      return;
    }
    unawaited(
      _feedScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      ),
    );
  }

  void _openChannelSearch() {
    setState(() => _showChannelSearchBar = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _searchFocusNode.requestFocus();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final channel = widget.controller.activeChannel;
    final messages = widget.controller.messagesForChannel(channel.id);
    final dmUser = channel.dmUserId != null ? widget.controller.userById(channel.dmUserId!) : null;
    final placeholder = channel.kind == SlackChannelKind.directMessage
        ? "Message ${channel.name}"
        : "Message #${channel.name}";

    return ColoredBox(
      color: palette.mainCanvasBg,
      child: Column(
        children: [
          // 1. Channel Header (`49 px`, `S01`, `S02`)
          _buildChannelHeader(palette, channel, dmUser),

          // Optional in-channel search bar (`⌘F`)
          if (_showChannelSearchBar) _buildInChannelSearchBar(palette, channel),

          // 2. Scrollable Message Feed
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Text(
                      widget.controller.channelSearchQuery.isNotEmpty
                          ? 'No messages matching "${widget.controller.channelSearchQuery}"'
                          : "Start the conversation in ${channel.displayPrefix}${channel.name}",
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 15,
                        color: palette.secondaryMutedInk,
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _feedScrollController,
                    padding: const EdgeInsets.only(top: 12, bottom: 14),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final prev = index > 0 ? messages[index - 1] : null;
                      final showDateDivider = prev == null || !_isSameDay(prev.sentAt, msg.sentAt);
                      final isCompact = !showDateDivider &&
                          prev.authorId == msg.authorId &&
                          !prev.isSystemJoin &&
                          !msg.isSystemJoin &&
                          msg.threadBroadcastParentId == null &&
                          prev.replies.isEmpty &&
                          msg.sentAt.difference(prev.sentAt).inMinutes < 5;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (showDateDivider)
                            _SlackDateDivider(
                              date: msg.sentAt,
                              onJumpToMostRecent: _scrollToBottom,
                              onJumpToBeginning: _scrollToTop,
                            ),
                          SlackMessageRow(
                            key: ValueKey(msg.id),
                            controller: widget.controller,
                            message: msg,
                            isCompact: isCompact,
                          ),
                        ],
                      );
                    },
                  ),
          ),

          // 3. Live Huddle Mint Banner (`S01`)
          if (channel.hasActiveHuddle && !widget.controller.isHuddleBannerDismissed)
            _buildHuddleBanner(palette, channel),

          // 4. Docked SuperEditor Rich-Text Message Composer (`S03`, `S05`)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SlackLayout.messageHorizontalPadding,
              4,
              SlackLayout.messageHorizontalPadding,
              14,
            ),
            child: SlackMessageComposer(
              controller: widget.controller,
              channelId: channel.id,
              placeholderText: placeholder,
              onHandleReady: widget.onMainComposerReady,
              onOpenQuickSwitcher: widget.onOpenQuickSwitcher,
              onOpenShortcutsModal: widget.onOpenShortcutsModal,
              onFocusChannelSearch: _openChannelSearch,
              onSubmit: (doc, attachments) {
                widget.controller.sendMessage(
                  document: doc,
                  channelId: channel.id,
                  attachments: attachments,
                );
              },
              onSchedule: (doc, attachments, when, label) {
                widget.controller.scheduleMessage(
                  channelId: channel.id,
                  document: doc,
                  scheduledFor: when,
                  scheduledLabel: label,
                  attachments: attachments,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChannelHeader(SlackPalette palette, SlackChannel channel, SlackUser? dmUser) {
    final members = channel.memberIds
        .map(widget.controller.userById)
        .whereType<SlackUser>()
        .toList(growable: false);

    return Container(
      height: SlackLayout.channelHeaderHeight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: palette.mainCanvasBg,
        border: Border(bottom: BorderSide(color: palette.panelDivider)),
      ),
      child: Row(
        children: [
          if (dmUser != null) ...[
            SlackAvatar(
              user: dmUser,
              size: 24,
              borderRadius: 5,
              showPresence: true,
              presenceRingColor: palette.mainCanvasBg,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (channel.kind == SlackChannelKind.publicChannel)
                  Text(
                    "# ",
                    style: TextStyle(
                      fontFamily: SlackTypography.primaryFontFamily,
                      fontSize: SlackTypography.channelHeaderTitleSize,
                      fontWeight: FontWeight.w900,
                      color: palette.headerTitleInk,
                    ),
                  ),
                Flexible(
                  child: Text(
                    channel.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: SlackTypography.primaryFontFamily,
                      fontSize: SlackTypography.channelHeaderTitleSize,
                      fontWeight: FontWeight.w900,
                      color: palette.headerTitleInk,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: palette.headerTitleInk),
              ],
            ),
          ),
          if (channel.topic.isNotEmpty) ...[
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                channel.topic,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: 13,
                  color: palette.secondaryMutedInk,
                ),
              ),
            ),
          ] else
            const Spacer(),

          // Member avatar stack pill (`S01`)
          if (members.isNotEmpty && channel.kind != SlackChannelKind.directMessage) ...[
            Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: palette.composerBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 18.0 + (members.take(3).length - 1) * 14.0,
                    height: 20,
                    child: Stack(
                      children: [
                        for (var i = 0; i < members.take(3).length; i++)
                          Positioned(
                            left: i * 14.0,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(color: palette.mainCanvasBg, width: 1.2),
                              ),
                              child: SlackAvatar(user: members[i], size: 18, borderRadius: 4),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "${members.length}",
                    style: TextStyle(
                      fontFamily: SlackTypography.primaryFontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: palette.secondaryMutedInk,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],

          // Huddles split button (`S01`)
          Tooltip(
            message: "Start or join a huddle",
            child: InkWell(
              onTap: () => widget.controller.showToast("Huddle audio is simulated in this clone"),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: palette.composerBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.headphones_outlined, size: 16, color: palette.primaryInk),
                    const SizedBox(width: 4),
                    ColoredBox(
                      color: palette.composerBorder,
                      child: const SizedBox(width: 1, height: 16),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.keyboard_arrow_down_rounded, size: 15, color: palette.secondaryMutedInk),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(width: 4),

          // More options menu (`⋮`)
          PopupMenuButton<String>(
            tooltip: "More channel actions",
            color: palette.popoverBg,
            onSelected: (v) {
              if (v == "search") {
                _openChannelSearch();
              } else if (v == "collapse") {
                widget.controller.setAllUnfurlsCollapsed(channel.id, collapsed: true);
              } else if (v == "expand") {
                widget.controller.setAllUnfurlsCollapsed(channel.id, collapsed: false);
              } else if (v == "preferences") {
                if (widget.onOpenPreferences != null) {
                  widget.onOpenPreferences!();
                } else {
                  unawaited(showSlackPreferencesDialog(context, widget.controller));
                }
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: "search",
                child: Text("Search in #${channel.name} (⌘F)", style: TextStyle(color: palette.primaryInk)),
              ),
              PopupMenuItem(
                value: "collapse",
                child: Text("Collapse link previews", style: TextStyle(color: palette.primaryInk)),
              ),
              PopupMenuItem(
                value: "expand",
                child: Text("Expand link previews", style: TextStyle(color: palette.primaryInk)),
              ),
              const PopupMenuDivider(height: 8),
              PopupMenuItem(
                value: "preferences",
                child: Text("Preferences (⌘,)", style: TextStyle(color: palette.primaryInk)),
              ),
            ],
            icon: Icon(Icons.more_vert_rounded, size: 18, color: palette.secondaryMutedInk),
          ),
        ],
      ),
    );
  }

  Widget _buildInChannelSearchBar(SlackPalette palette, SlackChannel channel) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      decoration: BoxDecoration(
        color: palette.composerToolbarBg,
        border: Border(bottom: BorderSide(color: palette.panelDivider)),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 16, color: palette.secondaryMutedInk),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchTextController,
              focusNode: _searchFocusNode,
              onChanged: widget.controller.setChannelSearchQuery,
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 13.5,
                color: palette.primaryInk,
              ),
              decoration: InputDecoration.collapsed(
                hintText: "Filter messages in #${channel.name}...",
                hintStyle: TextStyle(color: palette.tertiaryMutedInk),
              ),
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(4),
            icon: Icon(Icons.close_rounded, size: 16, color: palette.secondaryMutedInk),
            onPressed: () {
              _searchTextController.clear();
              widget.controller.setChannelSearchQuery("");
              setState(() => _showChannelSearchBar = false);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHuddleBanner(SlackPalette palette, SlackChannel channel) {
    final names = channel.huddleParticipantIds
        .map((id) => widget.controller.userById(id)?.displayName)
        .whereType<String>()
        .join(", ");

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: palette.huddleBannerBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: palette.huddleLiveBadgeBg,
              borderRadius: BorderRadius.circular(7),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.headphones_rounded, size: 17, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      "Join the huddle",
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: palette.headerTitleInk,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: palette.huddleLiveBadgeBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        "LIVE",
                        style: TextStyle(
                          fontFamily: SlackTypography.primaryFontFamily,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  "$names are here.",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: SlackTypography.primaryFontFamily,
                    fontSize: 12.5,
                    color: palette.secondaryMutedInk,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(4),
            tooltip: "Dismiss huddle banner",
            icon: Icon(Icons.close_rounded, size: 16, color: palette.secondaryMutedInk),
            onPressed: widget.controller.dismissHuddleBanner,
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Clickable date divider pill (`Today ⌄`, `Yesterday ⌄`) opening `Jump to...` menu (`S15`).
class _SlackDateDivider extends StatelessWidget {
  const _SlackDateDivider({
    required this.date,
    required this.onJumpToMostRecent,
    required this.onJumpToBeginning,
  });

  final DateTime date;
  final VoidCallback onJumpToMostRecent;
  final VoidCallback onJumpToBeginning;

  String _formatDateLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) {
      return "Today";
    }
    if (diff == 1) {
      return "Yesterday";
    }
    return DateFormat("EEEE, MMMM d").format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final label = _formatDateLabel(date);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ColoredBox(
            color: palette.panelDivider,
            child: const SizedBox(height: 1, width: double.infinity),
          ),
          PopupMenuButton<String>(
            tooltip: "Jump to date",
            color: palette.popoverBg,
            onSelected: (choice) {
              if (choice == "recent") {
                onJumpToMostRecent();
              } else if (choice == "beginning") {
                onJumpToBeginning();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                enabled: false,
                height: 28,
                child: Text(
                  "Jump to...",
                  style: TextStyle(
                    fontFamily: SlackTypography.primaryFontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: palette.secondaryMutedInk,
                  ),
                ),
              ),
              PopupMenuItem(
                value: "recent",
                height: 34,
                child: Text("Most recent", style: TextStyle(color: palette.primaryInk)),
              ),
              PopupMenuItem(
                value: "beginning",
                height: 34,
                child: Text("The very beginning", style: TextStyle(color: palette.primaryInk)),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: palette.mainCanvasBg,
                borderRadius: BorderRadius.circular(SlackLayout.dateDividerPillRadius),
                border: Border.all(color: palette.panelDivider),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: SlackTypography.primaryFontFamily,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: palette.primaryInk,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(Icons.keyboard_arrow_down_rounded, size: 15, color: palette.secondaryMutedInk),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders an individual Slack message row (used in Main Feed and Thread Side Panel)
/// with Hover Action Bar (`S07`, `S11`), Inline Edit, Native Table (`S13`), Code Snippet (`S12`),
/// Link Unfurl (`S12`), File/Image/Audio cards (`S01`, `S02`), Reaction Pills (`C03`),
/// and Thread Reply Summary Bar (`S01`, `S09`).
class SlackMessageRow extends StatefulWidget {
  const SlackMessageRow({
    super.key,
    required this.controller,
    required this.message,
    this.isCompact = false,
    this.isInThreadPanel = false,
    this.showThreadSummary = true,
  });

  final SlackWorkspaceController controller;
  final SlackMessage message;
  final bool isCompact;
  final bool isInThreadPanel;
  final bool showThreadSummary;

  @override
  State<SlackMessageRow> createState() => _SlackMessageRowState();
}

class _SlackMessageRowState extends State<SlackMessageRow> {
  final _reactionButtonLink = LayerLink();
  final _emojiPortal = OverlayPortalController();
  var _hovered = false;
  var _moreMenuOpen = false;
  var _emojiPickerOpen = false;

  void _setEmojiPickerOpen(bool open) {
    if (open) {
      _emojiPortal.show();
    } else {
      _emojiPortal.hide();
    }
    if (_emojiPickerOpen != open && mounted) {
      setState(() => _emojiPickerOpen = open);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final msg = widget.message;
    final author = widget.controller.userById(msg.authorId) ?? widget.controller.currentUser;
    final isEditing = widget.controller.editingMessageId == msg.id;
    final isOwn = msg.authorId == widget.controller.currentUserId;
    final timeLabel = DateFormat("h:mm a").format(msg.sentAt);
    final isRowActive = _hovered || _moreMenuOpen || _emojiPickerOpen;

    if (msg.isSystemJoin) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        child: Row(
          children: [
            Icon(Icons.person_add_alt_1_outlined, size: 16, color: palette.secondaryMutedInk),
            const SizedBox(width: 10),
            Text(
              "${author.displayName} ${slackDocumentToPlainText(msg.document)}",
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 13.5,
                color: palette.secondaryMutedInk,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              timeLabel,
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 12,
                color: palette.tertiaryMutedInk,
              ),
            ),
          ],
        ),
      );
    }

    final rowBg = isEditing
        ? palette.messageHighlightBg
        : msg.isPinned
            ? palette.messageHighlightBg.withValues(alpha: 0.65)
            : isRowActive
                ? palette.messageHoverBg
                : Colors.transparent;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ColoredBox(
            color: rowBg,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.isInThreadPanel ? 16 : SlackLayout.messageHorizontalPadding,
                vertical: widget.isCompact ? 3 : SlackLayout.messageVerticalPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (msg.isPinned)
                    Padding(
                      padding: const EdgeInsets.only(left: 44, bottom: 4),
                      child: Row(
                        children: [
                          Icon(Icons.push_pin_rounded, size: 12, color: palette.secondaryMutedInk),
                          const SizedBox(width: 4),
                          Text(
                            "Pinned to channel",
                            style: TextStyle(
                              fontFamily: SlackTypography.primaryFontFamily,
                              fontSize: 11.5,
                              color: palette.secondaryMutedInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (msg.threadBroadcastParentId != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 44, bottom: 4),
                      child: GestureDetector(
                        onTap: () => widget.controller
                            .openThread(msg.channelId, msg.threadBroadcastParentId!),
                        child: Row(
                          children: [
                            Icon(Icons.forum_outlined, size: 13, color: palette.linkAndMentionBlue),
                            const SizedBox(width: 5),
                            Text(
                              "Replied to a thread",
                              style: TextStyle(
                                fontFamily: SlackTypography.primaryFontFamily,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: palette.linkAndMentionBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left avatar or compact hover timestamp gutter
                      if (!widget.isCompact)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: SlackAvatar(user: author),
                        )
                      else
                        SizedBox(
                          width: SlackLayout.messageAvatarSize,
                          child: _hovered
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    DateFormat("h:mm").format(msg.sentAt),
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontFamily: SlackTypography.primaryFontFamily,
                                      fontSize: 10.5,
                                      color: palette.tertiaryMutedInk,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      const SizedBox(width: 10),
                      // Right message column
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!widget.isCompact)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Flexible(
                                    child: Text(
                                      author.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: SlackTypography.primaryFontFamily,
                                        fontSize: SlackTypography.senderNameSize,
                                        fontWeight: FontWeight.w900,
                                        color: palette.headerTitleInk,
                                      ),
                                    ),
                                  ),
                                  if (author.isApp) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding:
                                          const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: palette.appBadgeBg,
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                      child: Text(
                                        "APP",
                                        style: TextStyle(
                                          fontFamily: SlackTypography.primaryFontFamily,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: palette.appBadgeInk,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(width: 7),
                                  Text(
                                    timeLabel,
                                    style: TextStyle(
                                      fontFamily: SlackTypography.primaryFontFamily,
                                      fontSize: SlackTypography.timestampSize,
                                      color: palette.tertiaryMutedInk,
                                    ),
                                  ),
                                  if (msg.isEdited) ...[
                                    const SizedBox(width: 5),
                                    Text(
                                      "(edited)",
                                      style: TextStyle(
                                        fontFamily: SlackTypography.primaryFontFamily,
                                        fontSize: 11.5,
                                        color: palette.tertiaryMutedInk,
                                      ),
                                    ),
                                  ],
                                ],
                              ),

                            // Message Body or In-Place Inline Edit Composer (`ux_behaviors.md`)
                            if (isEditing)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: SlackMessageComposer(
                                  controller: widget.controller,
                                  mode: SlackComposerMode.inlineEdit,
                                  placeholderText: "Edit message",
                                  initialDocument: msg.document,
                                  onCancelInlineEdit: widget.controller.cancelEditingMessage,
                                  onSubmit: (updatedDoc, _) {
                                    widget.controller.saveEditedMessage(
                                      msg.channelId,
                                      msg.id,
                                      updatedDoc,
                                    );
                                  },
                                ),
                              )
                            else
                              _wrapOptionalAccentBar(
                                accentColor: msg.accentBarColor,
                                child: SlackRenderedDocument(
                                  document: msg.document,
                                  onTapChannel: widget.controller.selectChannel,
                                  onTapLink: (url) =>
                                      widget.controller.showToast("Opened link: $url"),
                                  onCopyCodeBlock: (code) {
                                    unawaited(Clipboard.setData(ClipboardData(text: code)));
                                    widget.controller.showToast("Code copied to clipboard");
                                  },
                                  onToggleTask: (nodeId) => widget.controller
                                      .toggleTaskInMessage(msg.channelId, msg.id, nodeId),
                                ),
                              ),
                            if (!isEditing && widget.isCompact && msg.isEdited)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  "(edited)",
                                  style: TextStyle(
                                    fontFamily: SlackTypography.primaryFontFamily,
                                    fontSize: 11.5,
                                    color: palette.tertiaryMutedInk,
                                  ),
                                ),
                              ),

                            // Native Slack Tables (`S13`, `S14`)
                            for (final table in msg.tables)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: SlackNativeTableCard(table: table),
                              ),

                            // Syntax-highlighted Code Snippets (`S12`)
                            for (final snippet in msg.snippets)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: SlackCodeSnippetCard(
                                  snippet: snippet,
                                  onCopy: () {
                                    unawaited(Clipboard.setData(ClipboardData(text: snippet.code)));
                                    widget.controller.showToast("Snippet copied to clipboard");
                                  },
                                ),
                              ),

                            // File / Canvas / Image Attachment Cards (`S01`, `S02`, `S11`)
                            for (final file in msg.files)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: SlackFileAttachmentCard(file: file),
                              ),

                            // Voice / Audio Clip Card (`S02`)
                            if (msg.audioClip != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: SlackAudioClipCard(clip: msg.audioClip!),
                              ),

                            // Collapsible Link Unfurl Cards (`S12`)
                            for (var i = 0; i < msg.unfurls.length; i++)
                              if (!msg.unfurls[i].isDismissed)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: SlackLinkUnfurlCard(
                                    unfurl: msg.unfurls[i],
                                    onToggleCollapse: () => widget.controller
                                        .toggleUnfurlCollapsed(msg.channelId, msg.id, i),
                                    onDismiss: () =>
                                        widget.controller.dismissUnfurl(msg.channelId, msg.id, i),
                                  ),
                                ),

                            // Emoji Reaction Pills (`S01`, `C03`)
                            if (msg.reactions.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final r in msg.reactions)
                                      _SlackReactionPill(
                                        reaction: r,
                                        isActive: r.hasReacted(widget.controller.currentUserId),
                                        onTap: () => widget.controller.toggleReaction(
                                          msg.channelId,
                                          msg.id,
                                          emoji: r.emoji,
                                          shortcode: r.shortcode,
                                        ),
                                      ),
                                  ],
                                ),
                              ),

                            // Thread Reply Summary Bar (`S01`, `S09`)
                            if (widget.showThreadSummary && msg.replies.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: _SlackThreadSummaryBar(
                                  controller: widget.controller,
                                  message: msg,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Floating Hover Action Bar (`S07`, `S11`, `C03`)
          if (isRowActive && !isEditing)
            Positioned(
              top: -14,
              right: widget.isInThreadPanel ? 12 : 20,
              child: OverlayPortal(
                controller: _emojiPortal,
                overlayChildBuilder: (overlayContext) {
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () => _setEmojiPickerOpen(false),
                        ),
                      ),
                      CompositedTransformFollower(
                        link: _reactionButtonLink,
                        showWhenUnlinked: false,
                        targetAnchor: Alignment.bottomRight,
                        followerAnchor: Alignment.topRight,
                        offset: const Offset(0, 6),
                        child: SlackTheme(
                          palette: palette,
                          child: SlackEmojiPicker(
                            onSelect: (emojiItem) {
                              _setEmojiPickerOpen(false);
                              widget.controller.toggleReaction(
                                msg.channelId,
                                msg.id,
                                emoji: emojiItem.emoji,
                                shortcode: emojiItem.shortcode,
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  );
                },
                child: CompositedTransformTarget(
                  link: _reactionButtonLink,
                  child: _SlackMessageHoverActionBar(
                    isOwnMessage: isOwn,
                    isSaved: msg.isSaved,
                    isPinned: msg.isPinned,
                    isInThreadPanel: widget.isInThreadPanel,
                    onQuickReact: (emoji, shortcode) => widget.controller.toggleReaction(
                      msg.channelId,
                      msg.id,
                      emoji: emoji,
                      shortcode: shortcode,
                    ),
                    onOpenEmojiPicker: () => _setEmojiPickerOpen(!_emojiPickerOpen),
                    onMoreMenuOpened: () {
                      if (mounted && !_moreMenuOpen) {
                        setState(() => _moreMenuOpen = true);
                      }
                    },
                    onMoreMenuClosed: () {
                      if (mounted && _moreMenuOpen) {
                        setState(() => _moreMenuOpen = false);
                      }
                    },
                    onReplyInThread: () => widget.controller.openThread(msg.channelId, msg.id),
                    onToggleSave: () => widget.controller.toggleSaveMessage(msg.channelId, msg.id),
                    onEdit: isOwn ? () => widget.controller.startEditingMessage(msg.id) : null,
                    onCopyLink: () {
                      unawaited(
                        Clipboard.setData(
                          ClipboardData(text: "https://a1company.slack.com/archives/${msg.channelId}/p${msg.id}"),
                        ),
                      );
                      widget.controller.showToast("Link copied to clipboard");
                    },
                    onCopyText: () {
                      unawaited(
                        Clipboard.setData(
                          ClipboardData(text: slackDocumentToPlainText(msg.document)),
                        ),
                      );
                      widget.controller.showToast("Message copied");
                    },
                    onTogglePin: () => widget.controller.togglePinMessage(msg.channelId, msg.id),
                    onDelete: () => widget.controller.deleteMessage(msg.channelId, msg.id),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _wrapOptionalAccentBar({
    required Color? accentColor,
    required Widget child,
  }) {
    if (accentColor == null) {
      return child;
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(2),
              ),
              child: const SizedBox(width: 4),
            ),
            const SizedBox(width: 12),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class _SlackMessageHoverActionBar extends StatelessWidget {
  const _SlackMessageHoverActionBar({
    required this.isOwnMessage,
    required this.isSaved,
    required this.isPinned,
    required this.isInThreadPanel,
    required this.onQuickReact,
    required this.onOpenEmojiPicker,
    required this.onMoreMenuOpened,
    required this.onMoreMenuClosed,
    required this.onReplyInThread,
    required this.onToggleSave,
    required this.onEdit,
    required this.onCopyLink,
    required this.onCopyText,
    required this.onTogglePin,
    required this.onDelete,
  });

  final bool isOwnMessage;
  final bool isSaved;
  final bool isPinned;
  final bool isInThreadPanel;
  final void Function(String emoji, String shortcode) onQuickReact;
  final VoidCallback onOpenEmojiPicker;
  final VoidCallback onMoreMenuOpened;
  final VoidCallback onMoreMenuClosed;
  final VoidCallback onReplyInThread;
  final VoidCallback onToggleSave;
  final VoidCallback? onEdit;
  final VoidCallback onCopyLink;
  final VoidCallback onCopyText;
  final VoidCallback onTogglePin;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: palette.popoverBg,
        borderRadius: BorderRadius.circular(SlackLayout.hoverActionBarRadius),
        border: Border.all(color: palette.popoverBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: palette.isDark ? 0.35 : 0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _HoverEmojiButton(emoji: "✅", onTap: () => onQuickReact("✅", "white_check_mark")),
          _HoverEmojiButton(emoji: "👀", onTap: () => onQuickReact("👀", "eyes")),
          _HoverEmojiButton(emoji: "🙌", onTap: () => onQuickReact("🙌", "raised_hands")),
          _HoverIconButton(
            tooltip: "Add reaction",
            icon: Icons.add_reaction_outlined,
            palette: palette,
            onTap: onOpenEmojiPicker,
          ),
          if (!isInThreadPanel)
            _HoverIconButton(
              tooltip: "Reply in thread",
              icon: Icons.chat_bubble_outline_rounded,
              palette: palette,
              onTap: onReplyInThread,
            ),
          _HoverIconButton(
            tooltip: isSaved ? "Remove from saved" : "Save for later (A)",
            icon: isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            palette: palette,
            isAccent: isSaved,
            onTap: onToggleSave,
          ),
          PopupMenuButton<String>(
            tooltip: "More actions",
            color: palette.popoverBg,
            padding: EdgeInsets.zero,
            onOpened: onMoreMenuOpened,
            onCanceled: onMoreMenuClosed,
            onSelected: (action) {
              onMoreMenuClosed();
              switch (action) {
                case "edit":
                  onEdit?.call();
                case "save":
                  onToggleSave();
                case "link":
                  onCopyLink();
                case "copy":
                  onCopyText();
                case "pin":
                  onTogglePin();
                case "delete":
                  onDelete();
              }
            },
            itemBuilder: (context) => [
              if (isOwnMessage)
                _moreItem("edit", Icons.edit_outlined, "Edit message", "E", palette),
              _moreItem(
                "save",
                isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                isSaved ? "Remove from saved" : "Add to saved",
                "A",
                palette,
              ),
              const PopupMenuDivider(height: 8),
              _moreItem("link", Icons.link_rounded, "Copy link", "L", palette),
              _moreItem("copy", Icons.text_fields_rounded, "Copy message", "⌘C", palette),
              const PopupMenuDivider(height: 8),
              _moreItem(
                "pin",
                Icons.push_pin_outlined,
                isPinned ? "Unpin from channel" : "Pin to channel",
                "P",
                palette,
              ),
              const PopupMenuDivider(height: 8),
              PopupMenuItem<String>(
                value: "delete",
                height: 36,
                child: Row(
                  children: [
                    Icon(Icons.delete_outline_rounded, size: 17, color: palette.destructiveRed),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "Delete message...",
                        style: TextStyle(
                          fontFamily: SlackTypography.primaryFontFamily,
                          fontSize: 13.5,
                          color: palette.destructiveRed,
                        ),
                      ),
                    ),
                    Text(
                      "delete",
                      style: TextStyle(fontSize: 12, color: palette.tertiaryMutedInk),
                    ),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
              child: Icon(Icons.more_vert_rounded, size: 16, color: palette.secondaryMutedInk),
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _moreItem(
    String value,
    IconData icon,
    String label,
    String shortcut,
    SlackPalette palette,
  ) {
    return PopupMenuItem<String>(
      value: value,
      height: 36,
      child: Row(
        children: [
          Icon(icon, size: 17, color: palette.secondaryMutedInk),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 13.5,
                color: palette.primaryInk,
              ),
            ),
          ),
          Text(
            shortcut,
            style: TextStyle(fontSize: 12, color: palette.tertiaryMutedInk),
          ),
        ],
      ),
    );
  }
}

class _HoverEmojiButton extends StatelessWidget {
  const _HoverEmojiButton({required this.emoji, required this.onTap});

  final String emoji;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
        child: Text(emoji, style: const TextStyle(fontSize: 14)),
      ),
    );
  }
}

class _HoverIconButton extends StatelessWidget {
  const _HoverIconButton({
    required this.tooltip,
    required this.icon,
    required this.palette,
    required this.onTap,
    this.isAccent = false,
  });

  final String tooltip;
  final IconData icon;
  final SlackPalette palette;
  final VoidCallback onTap;
  final bool isAccent;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
          child: Icon(
            icon,
            size: 16,
            color: isAccent ? palette.destructiveRed : palette.secondaryMutedInk,
          ),
        ),
      ),
    );
  }
}

class _SlackReactionPill extends StatelessWidget {
  const _SlackReactionPill({
    required this.reaction,
    required this.isActive,
    required this.onTap,
  });

  final SlackReaction reaction;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(SlackLayout.reactionPillRadius),
      child: Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: isActive ? palette.reactionPillActiveBg : palette.reactionPillBg,
          borderRadius: BorderRadius.circular(SlackLayout.reactionPillRadius),
          border: Border.all(
            color: isActive ? palette.reactionPillActiveBorder : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(reaction.emoji, style: const TextStyle(fontSize: 13)),
            const SizedBox(width: 4),
            Text(
              "${reaction.count}",
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isActive ? palette.linkAndMentionBlue : palette.primaryInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlackThreadSummaryBar extends StatelessWidget {
  const _SlackThreadSummaryBar({
    required this.controller,
    required this.message,
  });

  final SlackWorkspaceController controller;
  final SlackMessage message;

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final uniqueAuthors = <SlackUser>[];
    for (final r in message.replies) {
      final user = controller.userById(r.authorId);
      if (user != null && !uniqueAuthors.any((u) => u.id == user.id)) {
        uniqueAuthors.add(user);
      }
    }
    final count = message.replies.length;
    final replyLabel = count == 1 ? "1 reply" : "$count replies";
    final lastTime = DateFormat("h:mm a").format(message.replies.last.sentAt);

    return InkWell(
      onTap: () => controller.openThread(message.channelId, message.id),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final u in uniqueAuthors.take(4))
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: SlackAvatar(user: u, size: 22, borderRadius: 4),
              ),
            const SizedBox(width: 4),
            Text(
              replyLabel,
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: palette.linkAndMentionBlue,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              "Last reply at $lastTime",
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 12,
                color: palette.tertiaryMutedInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Native Slack bordered grid table card (`S13`, `S14`).
class SlackNativeTableCard extends StatelessWidget {
  const SlackNativeTableCard({super.key, required this.table});

  final SlackTableData table;

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(SlackLayout.tableOuterRadius),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        decoration: BoxDecoration(
          color: palette.mainCanvasBg,
          borderRadius: BorderRadius.circular(SlackLayout.tableOuterRadius),
          border: Border.all(color: palette.tableBorder),
        ),
        child: Table(
          border: TableBorder.symmetric(
            inside: BorderSide(color: palette.tableBorder),
          ),
          children: [
            TableRow(
              decoration: BoxDecoration(color: palette.tableHeaderBg),
              children: [
                for (final header in table.headers)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text(
                      header,
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: palette.headerTitleInk,
                      ),
                    ),
                  ),
              ],
            ),
            for (final row in table.rows)
              TableRow(
                children: [
                  for (final cell in row)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Text(
                        cell,
                        style: TextStyle(
                          fontFamily: SlackTypography.primaryFontFamily,
                          fontSize: 14,
                          color: palette.primaryInk,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Syntax-highlighted Code Snippet card with line-number gutter & Copy button (`S12`).
class SlackCodeSnippetCard extends StatelessWidget {
  const SlackCodeSnippetCard({
    super.key,
    required this.snippet,
    required this.onCopy,
  });

  final SlackCodeSnippet snippet;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final lines = snippet.code.replaceAll("\r\n", "\n").split("\n");

    return Container(
      constraints: const BoxConstraints(maxWidth: 580),
      decoration: BoxDecoration(
        color: palette.mainCanvasBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: palette.codeBlockBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: palette.codeGutterBg,
              border: Border(bottom: BorderSide(color: palette.codeBlockBorder)),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
            ),
            child: Row(
              children: [
                Text(
                  snippet.title,
                  style: TextStyle(
                    fontFamily: SlackTypography.primaryFontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: palette.primaryInk,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  snippet.language,
                  style: TextStyle(
                    fontFamily: SlackTypography.primaryFontFamily,
                    fontSize: 11.5,
                    color: palette.tertiaryMutedInk,
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: onCopy,
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(
                      "Copy",
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: palette.linkAndMentionBlue,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Line number gutter (`S12`)
              Container(
                width: 34,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                decoration: BoxDecoration(
                  color: palette.codeGutterBg,
                  border: Border(right: BorderSide(color: palette.codeBlockBorder)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < lines.length; i++)
                      Text(
                        "${i + 1}",
                        style: TextStyle(
                          fontFamily: SlackTypography.monospaceFontFamily,
                          fontSize: 12,
                          height: 1.55,
                          color: palette.tertiaryMutedInk,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final line in lines)
                        Text.rich(
                          _highlightCodeLine(line, palette),
                          style: TextStyle(
                            fontFamily: SlackTypography.monospaceFontFamily,
                            fontSize: 12.5,
                            height: 1.55,
                            color: palette.primaryInk,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  TextSpan _highlightCodeLine(String line, SlackPalette palette) {
    final trimmed = line.trimLeft();
    if (trimmed.startsWith("#") || trimmed.startsWith("//")) {
      return TextSpan(text: line, style: TextStyle(color: palette.syntaxComment));
    }

    final spans = <TextSpan>[];
    final pattern = RegExp(
      r"""('(?:\\.|[^'\\])*'|"(?:\\.|[^"\\])*")"""
      r"|\b(def|return|import|from|if|else|for|in|const|final|var|void|class|bool|str|True|False|print|async|await)\b"
      r"|\b(\d+(?:\.\d+)?)\b",
    );
    var cursor = 0;
    for (final m in pattern.allMatches(line)) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: line.substring(cursor, m.start)));
      }
      if (m.group(1) != null) {
        spans.add(TextSpan(text: m.group(1), style: TextStyle(color: palette.syntaxString)));
      } else if (m.group(2) != null) {
        spans.add(
          TextSpan(
            text: m.group(2),
            style: TextStyle(color: palette.syntaxKeyword, fontWeight: FontWeight.w700),
          ),
        );
      } else if (m.group(3) != null) {
        spans.add(TextSpan(text: m.group(3), style: TextStyle(color: palette.syntaxNumber)));
      }
      cursor = m.end;
    }
    if (cursor < line.length) {
      spans.add(TextSpan(text: line.substring(cursor)));
    }
    return TextSpan(children: spans);
  }
}

/// Collapsible Link Preview / Unfurl Card (`S12`).
class SlackLinkUnfurlCard extends StatefulWidget {
  const SlackLinkUnfurlCard({
    super.key,
    required this.unfurl,
    required this.onToggleCollapse,
    required this.onDismiss,
  });

  final SlackLinkUnfurl unfurl;
  final VoidCallback onToggleCollapse;
  final VoidCallback onDismiss;

  @override
  State<SlackLinkUnfurlCard> createState() => _SlackLinkUnfurlCardState();
}

class _SlackLinkUnfurlCardState extends State<SlackLinkUnfurlCard> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final u = widget.unfurl;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.blockquoteBar,
                  borderRadius: BorderRadius.circular(2),
                ),
                child: const SizedBox(width: 4),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _buildSiteIcon(u),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            u.siteName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: SlackTypography.primaryFontFamily,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: palette.primaryInk,
                            ),
                          ),
                        ),
                        if (_hovered)
                          Tooltip(
                            message: "Remove link preview",
                            child: InkWell(
                              onTap: widget.onDismiss,
                              borderRadius: BorderRadius.circular(4),
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: palette.secondaryMutedInk,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      u.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: palette.linkAndMentionBlue,
                      ),
                    ),
                    if (u.description.isNotEmpty || u.hasPreviewImage) ...[
                      const SizedBox(height: 2),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (u.description.isNotEmpty)
                            Text(
                              u.description,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: SlackTypography.primaryFontFamily,
                                fontSize: 13.5,
                                height: 1.4,
                                color: palette.primaryInk,
                              ),
                            ),
                          if (u.hasPreviewImage)
                            MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                key: ValueKey("slack_unfurl_toggle_${u.url}"),
                                onTap: widget.onToggleCollapse,
                                child: Padding(
                                  padding: EdgeInsets.only(left: u.description.isNotEmpty ? 4 : 0),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (u.sizeLabel != null)
                                        Text(
                                          "(${u.sizeLabel})",
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: palette.secondaryMutedInk,
                                          ),
                                        ),
                                      Icon(
                                        u.isCollapsed
                                            ? Icons.arrow_right_rounded
                                            : Icons.arrow_drop_down_rounded,
                                        size: 18,
                                        color: palette.linkAndMentionBlue,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (!u.isCollapsed && u.hasPreviewImage)
                      _buildPreviewImage(palette, u),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSiteIcon(SlackLinkUnfurl u) {
    if (u.faviconBytes != null && u.faviconBytes!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: Image.memory(
          u.faviconBytes!,
          width: 16,
          height: 16,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _buildFallbackSiteBadge(u),
        ),
      );
    }
    return _buildFallbackSiteBadge(u);
  }

  Widget _buildFallbackSiteBadge(SlackLinkUnfurl u) {
    final initial = u.siteName.isEmpty ? "?" : u.siteName.substring(0, 1).toUpperCase();
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: u.accentColor,
        borderRadius: BorderRadius.circular(3),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildPreviewImage(SlackPalette palette, SlackLinkUnfurl u) {
    final Widget imageWidget;
    if (u.imageBytes != null && u.imageBytes!.isNotEmpty) {
      imageWidget = Image.memory(
        u.imageBytes!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    } else if (u.imageUrl != null && u.imageUrl!.isNotEmpty) {
      imageWidget = Image.network(
        u.imageUrl!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    } else {
      return const SizedBox.shrink();
    }

    const maxW = 320.0;
    const maxH = 136.0;
    Widget sizedPreview;
    final ar = u.imageAspectRatio;
    if (ar != null && ar > 0) {
      final width = (maxH * ar).clamp(120.0, maxW);
      final height = (width / ar).clamp(64.0, maxH);
      sizedPreview = SizedBox(width: width, height: height, child: imageWidget);
    } else {
      sizedPreview = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxW, maxHeight: maxH),
        child: imageWidget,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: palette.codeBlockBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: palette.panelDivider),
        ),
        child: sizedPreview,
      ),
    );
  }
}

/// File, Canvas, or Image attachment card (`S01`, `S02`, `S11`).
class SlackFileAttachmentCard extends StatelessWidget {
  const SlackFileAttachmentCard({super.key, required this.file});

  final SlackFileAttachment file;

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);

    if (file.kind == SlackFileKind.image) {
      return Container(
        constraints: const BoxConstraints(maxWidth: 340),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: palette.panelDivider),
          color: palette.codeBlockBg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 140,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(7)),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    file.imageAccentColor ?? const Color(0xFF4A154B),
                    const Color(0xFF1264A3),
                  ],
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Icon(Icons.image_outlined, color: Colors.white70, size: 28),
                  const SizedBox(height: 6),
                  Text(
                    file.imageCaption ?? file.title,
                    style: const TextStyle(
                      fontFamily: SlackTypography.primaryFontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Text(
                "${file.title} • ${file.subtitle}",
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: 12,
                  color: palette.secondaryMutedInk,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final icon = switch (file.kind) {
      SlackFileKind.canvas => Icons.article_outlined,
      SlackFileKind.pdf => Icons.picture_as_pdf_outlined,
      SlackFileKind.spreadsheet => Icons.table_chart_outlined,
      SlackFileKind.archive => Icons.folder_zip_outlined,
      SlackFileKind.image => Icons.image_outlined,
    };

    return Container(
      constraints: const BoxConstraints(maxWidth: 360),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.mainCanvasBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.composerBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: file.badgeColor,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  file.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: SlackTypography.primaryFontFamily,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: palette.headerTitleInk,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  file.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: SlackTypography.primaryFontFamily,
                    fontSize: 12.5,
                    color: palette.secondaryMutedInk,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive Voice / Audio Clip Card with waveform & toggleable transcript (`S02`).
class SlackAudioClipCard extends StatefulWidget {
  const SlackAudioClipCard({super.key, required this.clip});

  final SlackAudioClip clip;

  @override
  State<SlackAudioClipCard> createState() => _SlackAudioClipCardState();
}

class _SlackAudioClipCardState extends State<SlackAudioClipCard> {
  var _isPlaying = false;
  var _showTranscript = false;

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    return Container(
      constraints: const BoxConstraints(maxWidth: 400),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.codeBlockBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.composerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InkWell(
                onTap: () => setState(() => _isPlaying = !_isPlaying),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: palette.linkAndMentionBlue,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 26,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      for (var i = 0; i < widget.clip.waveformBars.length; i++)
                        Container(
                          width: 3,
                          height: 6 + widget.clip.waveformBars[i] * 18,
                          decoration: BoxDecoration(
                            color: (_isPlaying && i < 8)
                                ? palette.linkAndMentionBlue
                                : palette.secondaryMutedInk.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                widget.clip.durationLabel,
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.secondaryMutedInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => setState(() => _showTranscript = !_showTranscript),
            child: Text(
              _showTranscript ? "Hide transcript" : "View full transcript",
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: palette.linkAndMentionBlue,
              ),
            ),
          ),
          if (_showTranscript) ...[
            const SizedBox(height: 6),
            Text(
              widget.clip.transcript,
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 13,
                height: 1.4,
                color: palette.primaryInk,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
