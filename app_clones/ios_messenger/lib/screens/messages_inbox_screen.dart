import "dart:async";
import "dart:ui";

import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:ios_messenger/domain/messages_controller.dart";
import "package:ios_messenger/domain/messages_models.dart";
import "package:ios_messenger/theme/messages_theme.dart";
import "package:ios_messenger/widgets/message_avatar.dart";

/// Official iOS 26 Messages Inbox screen (`S13`) with Liquid Glass `Edit` pill,
/// Filter `≡` button, large `Messages` title, conversation list rows, and bottom
/// floating Liquid Glass `Search` pill + circular Compose button.
class MessagesInboxScreen extends StatefulWidget {
  const MessagesInboxScreen({
    super.key,
    required this.controller,
    required this.onOpenThread,
  });

  final MessagesController controller;
  final void Function(String threadId) onOpenThread;

  @override
  State<MessagesInboxScreen> createState() => _MessagesInboxScreenState();
}

class _MessagesInboxScreenState extends State<MessagesInboxScreen> {
  var _isEditing = false;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: widget.controller.inboxSearchQuery,
    );
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant MessagesInboxScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _searchController.text = widget.controller.inboxSearchQuery;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _showFilterSheet() {
    unawaited(
      showCupertinoModalPopup<void>(
        context: context,
        builder: (ctx) => CupertinoActionSheet(
          title: const Text("Filter Messages"),
          actions: [
            for (final filter in InboxFilter.values)
              CupertinoActionSheetAction(
                key: Key("inbox_filter_${filter.name}"),
                isDefaultAction: widget.controller.inboxFilter == filter,
                onPressed: () {
                  widget.controller.setInboxFilter(filter);
                  Navigator.of(ctx).pop();
                },
                child: Text(
                  widget.controller.inboxFilter == filter
                      ? "✓ ${filter.label}"
                      : filter.label,
                ),
              ),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Cancel"),
          ),
        ),
      ),
    );
  }

  void _showNewMessageModal() {
    final nameController = TextEditingController();
    MessageTransport selectedTransport = MessageTransport.iMessage;

    unawaited(
      showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final palette = MessagesPalette.of(ctx);
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: Container(
                key: const Key("new_message_modal"),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                decoration: BoxDecoration(
                  color: palette.modalSheetBackground,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.of(ctx).pop(),
                          child: Text(
                            "Cancel",
                            style: TextStyle(
                              fontSize: 16,
                              color: palette.sendButtonBlue,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          "New Message",
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: palette.primaryText,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          key: const Key("new_message_start_button"),
                          onTap: () {
                            final name = nameController.text.trim();
                            if (name.isEmpty) {
                              return;
                            }
                            widget.controller.startNewConversation(
                              contactName: name,
                              transport: selectedTransport,
                            );
                            Navigator.of(ctx).pop();
                            widget.onOpenThread(
                              widget.controller.activeThread.id,
                            );
                          },
                          child: Text(
                            "Start",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: palette.sendButtonBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.incomingBubbleFill,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Text(
                            "To:",
                            style: TextStyle(
                              fontSize: 16,
                              color: palette.secondaryText,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              key: const Key("new_message_to_field"),
                              controller: nameController,
                              autofocus: true,
                              style: TextStyle(
                                fontSize: 16,
                                color: palette.primaryText,
                              ),
                              decoration: InputDecoration(
                                hintText: "Name or phone number",
                                hintStyle: TextStyle(
                                  color: palette.placeholderText,
                                ),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _TransportChoiceChip(
                            label: "iMessage",
                            selected:
                                selectedTransport == MessageTransport.iMessage,
                            color: palette.sendButtonBlue,
                            palette: palette,
                            onTap: () => setModalState(
                              () =>
                                  selectedTransport = MessageTransport.iMessage,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _TransportChoiceChip(
                            label: "RCS / SMS",
                            selected: selectedTransport == MessageTransport.rcs,
                            color: palette.outgoingGreenBubble,
                            palette: palette,
                            onTap: () => setModalState(
                              () => selectedTransport = MessageTransport.rcs,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = MessagesPalette.of(context);
    final topSafe = MediaQuery.paddingOf(context).top;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final threads = widget.controller.filteredInboxThreads;

    return Scaffold(
      key: const Key("messages_inbox_screen"),
      backgroundColor: palette.canvasBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Main scrolling inbox list.
          CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, topSafe + 64, 20, 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "Messages",
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          color: palette.primaryText,
                        ),
                      ),
                      if (widget.controller.inboxFilter != InboxFilter.all) ...[
                        const SizedBox(width: 10),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  palette.sendButtonBlue.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              widget.controller.inboxFilter.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: palette.sendButtonBlue,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (threads.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      "No matching conversations",
                      style: TextStyle(
                        fontSize: 15,
                        color: palette.secondaryText,
                      ),
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final thread = threads[index];
                      return _InboxConversationRow(
                        key: Key("inbox_thread_${thread.id}"),
                        thread: thread,
                        palette: palette,
                        isEditing: _isEditing,
                        onTap: () => widget.onOpenThread(thread.id),
                        onDelete: () =>
                            widget.controller.deleteThread(thread.id),
                      );
                    },
                    childCount: threads.length,
                  ),
                ),
              SliverToBoxAdapter(
                child: SizedBox(height: 100 + bottomSafe),
              ),
            ],
          ),

          // Progressive top blur behind floating Edit & Filter Liquid Glass controls.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: topSafe + 60,
            child: IgnorePointer(
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          palette.canvasBackground.withValues(alpha: 0.92),
                          palette.canvasBackground.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Top floating Liquid Glass `Edit` pill (left) + `≡` Filter circle (right) (`S13`).
          Positioned(
            top: topSafe + 8,
            left: 16,
            right: 16,
            child: Row(
              children: [
                GestureDetector(
                  key: const Key("inbox_edit_button"),
                  onTap: () => setState(() => _isEditing = !_isEditing),
                  child: LiquidGlassSurface(
                    height: 40,
                    borderRadius: BorderRadius.circular(20),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Center(
                      child: Text(
                        _isEditing ? "Done" : "Edit",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: palette.primaryText,
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  key: const Key("inbox_filter_button"),
                  onTap: _showFilterSheet,
                  child: LiquidGlassSurface(
                    width: 40,
                    height: 40,
                    borderRadius: BorderRadius.circular(20),
                    child: Icon(
                      CupertinoIcons.line_horizontal_3_decrease,
                      size: 20,
                      color: widget.controller.inboxFilter != InboxFilter.all
                          ? palette.sendButtonBlue
                          : palette.primaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Bottom floating Liquid Glass `Search` capsule + circular Compose button (`S13`).
          Positioned(
            left: 16,
            right: 16,
            bottom: bottomSafe + 12,
            child: Row(
              children: [
                Expanded(
                  child: LiquidGlassSurface(
                    height: 46,
                    borderRadius: BorderRadius.circular(23),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.search,
                          size: 18,
                          color: palette.secondaryText,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            key: const Key("inbox_search_field"),
                            controller: _searchController,
                            onChanged: widget.controller.setInboxSearchQuery,
                            style: TextStyle(
                              fontSize: 16,
                              color: palette.primaryText,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                              hintText: "Search",
                              hintStyle: TextStyle(
                                fontSize: 16,
                                color: palette.placeholderText,
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        if (_searchController.text.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              widget.controller.setInboxSearchQuery("");
                            },
                            child: Icon(
                              CupertinoIcons.xmark_circle_fill,
                              size: 17,
                              color: palette.secondaryText,
                            ),
                          )
                        else
                          Icon(
                            CupertinoIcons.mic,
                            size: 18,
                            color: palette.secondaryText,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  key: const Key("inbox_compose_button"),
                  onTap: _showNewMessageModal,
                  child: LiquidGlassSurface(
                    width: 46,
                    height: 46,
                    borderRadius: BorderRadius.circular(23),
                    child: Icon(
                      CupertinoIcons.square_pencil,
                      size: 21,
                      color: palette.primaryText,
                    ),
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

class _InboxConversationRow extends StatelessWidget {
  const _InboxConversationRow({
    super.key,
    required this.thread,
    required this.palette,
    required this.isEditing,
    required this.onTap,
    required this.onDelete,
  });

  final ConversationThread thread;
  final MessagesPalette palette;
  final bool isEditing;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final last = thread.messages.isNotEmpty ? thread.messages.last : null;
    final preview = _previewTextFor(last);
    final timeStr = last != null ? _formatInboxTime(last.sentAt) : "";

    return InkWell(
      onTap: isEditing ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 16, 0),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (isEditing)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: onDelete,
                      child: const Icon(
                        CupertinoIcons.minus_circle_fill,
                        color: Color(0xFFFF3B30),
                        size: 22,
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: 16,
                    child: thread.unreadCount > 0
                        ? Center(
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: palette.sendButtonBlue,
                              ),
                            ),
                          )
                        : null,
                  ),
                ThreadAvatar(thread: thread, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              thread.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                                color: palette.primaryText,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            timeStr,
                            style: TextStyle(
                              fontSize: 14,
                              color: palette.secondaryText,
                            ),
                          ),
                          const SizedBox(width: 3),
                          Icon(
                            CupertinoIcons.chevron_right,
                            size: 13,
                            color: palette.secondaryText.withValues(alpha: 0.65),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.28,
                          color: palette.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 80),
              child: Divider(
                height: 0.5,
                thickness: 0.5,
                color: palette.separatorColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _previewTextFor(ChatMessage? msg) {
    if (msg == null) {
      return "No messages yet";
    }
    if (msg.isUnsent) {
      return "You unsent a message";
    }
    final plain = msg.text.toPlainText().trim();
    if (plain.isNotEmpty) {
      return plain;
    }
    if (msg.poll != null) {
      final firstOpt = msg.poll!.options.isNotEmpty
          ? msg.poll!.options.first.text
          : "Vote now";
      return "Poll: $firstOpt";
    }
    if (msg.photos.isNotEmpty) {
      return msg.photos.length == 1
          ? "Photo"
          : "${msg.photos.length} Photos";
    }
    if (msg.audio != null) {
      return "Audio Message";
    }
    if (msg.location != null) {
      return "Location: ${msg.location!.placeName}";
    }
    if (msg.standaloneSticker != null) {
      return "Sticker";
    }
    return "Message";
  }

  String _formatInboxTime(DateTime dt) {
    final now = DateTime.now();
    final isToday =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    if (!isToday) {
      return "Yesterday";
    }
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, "0");
    final period = dt.hour >= 12 ? "PM" : "AM";
    return "$hour12:$minute $period";
  }
}

class _TransportChoiceChip extends StatelessWidget {
  const _TransportChoiceChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final MessagesPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color : palette.incomingBubbleFill,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : palette.primaryText,
          ),
        ),
      ),
    );
  }
}
