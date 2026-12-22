import "dart:async";
import "dart:math" as math;
import "dart:ui";

import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:ios_messenger/domain/messages_models.dart";
import "package:ios_messenger/domain/messages_seed_data.dart";
import "package:ios_messenger/editor/messages_attributions.dart";
import "package:ios_messenger/theme/messages_theme.dart";
import "package:ios_messenger/widgets/animated_rich_message_text.dart";
import "package:ios_messenger/widgets/message_avatar.dart";
import "package:ios_messenger/widgets/photo_artwork.dart";

/// Renders a single Apple Messages transcript item (bubble, photo/stack, interactive Poll,
/// playable audio waveform, rich link card, location pin, sticker, standalone emoji,
/// inline reply quote/connector, Tapback badges, Swipe-to-Reply, Invisible Ink, and receipts).
class MessageBubbleRow extends StatefulWidget {
  const MessageBubbleRow({
    super.key,
    required this.message,
    required this.thread,
    required this.showTail,
    required this.showSenderName,
    required this.showSenderAvatar,
    required this.showDeliveryReceipt,
    required this.replyCount,
    required this.isEditHistoryExpanded,
    required this.isInvisibleInkRevealed,
    required this.isAudioPlaying,
    required this.audioProgress,
    required this.timestampRevealFraction,
    required this.onLongPress,
    required this.onDoubleTap,
    required this.onSwipeReply,
    required this.onTapTapbackBadge,
    required this.onTapReplyCount,
    this.onTapQuotedParent,
    required this.onTapEditedBadge,
    required this.onRevealInvisibleInk,
    required this.onReplayScreenEffect,
    required this.onTogglePollVote,
    required this.onAddPollChoice,
    required this.onToggleAudioPlay,
    required this.onScrubAudio,
    required this.onTapPhoto,
    required this.onEditScheduledMessage,
    this.quotedParentMessage,
    this.animateEntrance = false,
  });

  final ChatMessage message;
  final ConversationThread thread;
  final bool showTail;
  final bool showSenderName;
  final bool showSenderAvatar;
  final bool showDeliveryReceipt;
  final int replyCount;
  final bool isEditHistoryExpanded;
  final bool isInvisibleInkRevealed;
  final bool isAudioPlaying;
  final double audioProgress;
  final double timestampRevealFraction;
  final ChatMessage? quotedParentMessage;
  final bool animateEntrance;

  final VoidCallback onLongPress;
  final VoidCallback onDoubleTap;
  final VoidCallback onSwipeReply;
  final VoidCallback onTapTapbackBadge;
  final VoidCallback onTapReplyCount;
  final VoidCallback? onTapQuotedParent;
  final VoidCallback onTapEditedBadge;
  final VoidCallback onRevealInvisibleInk;
  final VoidCallback onReplayScreenEffect;
  final void Function(String optionId) onTogglePollVote;
  final void Function(String choiceText) onAddPollChoice;
  final VoidCallback onToggleAudioPlay;
  final void Function(double fraction) onScrubAudio;
  final void Function(PhotoAttachment photo) onTapPhoto;
  final VoidCallback onEditScheduledMessage;

  @override
  State<MessageBubbleRow> createState() => _MessageBubbleRowState();
}

class _MessageBubbleRowState extends State<MessageBubbleRow>
    with TickerProviderStateMixin {
  double _swipeReplyOffset = 0;
  var _isSwipingReply = false;
  var _addingPollChoice = false;
  final _pollChoiceController = TextEditingController();
  late final Set<String> _initialPollOptionIds;
  late final AnimationController _bubbleEffectController;
  late final AnimationController _entranceController;
  late final AnimationController _editHistoryController;
  late final AnimationController _unsendController;
  Widget? _lastBubbleForUnsend;
  Widget? _unsendSnapshotBubble;
  Widget? _lastReceiptForUnsend;
  Widget? _unsendSnapshotReceipt;

  @override
  void initState() {
    super.initState();
    _initialPollOptionIds = {
      ...?widget.message.poll?.options.map((o) => o.id),
    };
    _bubbleEffectController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    final hasMotionBubbleEffect =
        widget.message.bubbleEffect == BubbleEffect.slam ||
            widget.message.bubbleEffect == BubbleEffect.loud ||
            widget.message.bubbleEffect == BubbleEffect.gentle;
    if (hasMotionBubbleEffect) {
      unawaited(_bubbleEffectController.forward());
    } else {
      _bubbleEffectController.value = 1.0;
    }

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    if (widget.animateEntrance && !hasMotionBubbleEffect) {
      unawaited(_entranceController.forward());
    } else {
      _entranceController.value = 1.0;
    }

    _editHistoryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 220),
      value: widget.isEditHistoryExpanded && widget.message.editHistory.isNotEmpty
          ? 1.0
          : 0.0,
    );

    _unsendController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
      value: widget.message.isUnsent ? 1.0 : 0.0,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed &&
            _unsendSnapshotBubble != null &&
            mounted) {
          setState(() {
            _unsendSnapshotBubble = null;
            _unsendSnapshotReceipt = null;
          });
        }
      });
  }

  @override
  void didUpdateWidget(covariant MessageBubbleRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldShow =
        widget.isEditHistoryExpanded && widget.message.editHistory.isNotEmpty;
    final wasShowing =
        oldWidget.isEditHistoryExpanded && oldWidget.message.editHistory.isNotEmpty;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (shouldShow != wasShowing) {
      if (reduceMotion) {
        _editHistoryController.value = shouldShow ? 1.0 : 0.0;
      } else if (shouldShow) {
        unawaited(_editHistoryController.forward());
      } else {
        unawaited(_editHistoryController.reverse());
      }
    } else if (widget.message.editHistory.isEmpty &&
        _editHistoryController.value > 0) {
      _editHistoryController.value = 0.0;
    }

    if (!oldWidget.message.isUnsent && widget.message.isUnsent) {
      if (reduceMotion || _lastBubbleForUnsend == null) {
        _unsendSnapshotBubble = null;
        _unsendSnapshotReceipt = null;
        _unsendController.value = 1.0;
      } else {
        _unsendSnapshotBubble = _lastBubbleForUnsend;
        _unsendSnapshotReceipt = _lastReceiptForUnsend;
        unawaited(_unsendController.forward(from: 0.0));
      }
    } else if (oldWidget.message.isUnsent && !widget.message.isUnsent) {
      _unsendController.value = 0.0;
      _unsendSnapshotBubble = null;
      _unsendSnapshotReceipt = null;
    }
  }

  @override
  void dispose() {
    _pollChoiceController.dispose();
    _bubbleEffectController.dispose();
    _entranceController.dispose();
    _editHistoryController.dispose();
    _unsendController.dispose();
    super.dispose();
  }

  bool get _isOutgoing => widget.message.senderId == currentUserId;

  @override
  Widget build(BuildContext context) {
    final palette = MessagesPalette.of(context);
    final msg = widget.message;
    final hasWallpaper = widget.thread.backgroundStyle.hasArtwork;

    // Centered system notice or "You unsent a message" (S08), with iMessage dissolve-poof.
    if (msg.isUnsent || msg.isSystemNotice) {
      final notice = Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 24),
        child: Center(
          child: Text(
            msg.text.toPlainText(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: hasWallpaper ? FontWeight.w500 : FontWeight.w400,
              color: hasWallpaper
                  ? Colors.white.withValues(alpha: 0.92)
                  : palette.secondaryText,
              shadows: hasWallpaper
                  ? const [
                      Shadow(
                        color: Color(0x66000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
          ),
        ),
      );

      final snapshotBubble = _unsendSnapshotBubble;
      if (!msg.isUnsent || snapshotBubble == null) {
        return notice;
      }

      return AnimatedBuilder(
        animation: _unsendController,
        child: notice,
        builder: (context, builtNotice) {
          final t = _unsendController.value.clamp(0.0, 1.0);
          // Let the context menu frosted veil clear briefly before the bubble bursts.
          final swellT = Curves.easeOutCubic.transform((t / 0.22).clamp(0.0, 1.0));
          final dissolveT = ((t - 0.16) / 0.40).clamp(0.0, 1.0);
          final dissolveCurve = Curves.easeInCubic.transform(dissolveT);
          final burstT = ((t - 0.14) / 0.70).clamp(0.0, 1.0);
          final noticeT =
              Curves.easeOutCubic.transform(((t - 0.56) / 0.44).clamp(0.0, 1.0));
          final collapseT = Curves.easeInOutCubic
              .transform(((t - 0.56) / 0.44).clamp(0.0, 1.0));

          final bubbleScale =
              lerpDouble(1.0, 1.04, swellT)! + 0.11 * dissolveCurve;
          final bubbleOpacity = (1.0 - dissolveCurve).clamp(0.0, 1.0);
          final blurSigma = (10.0 * dissolveCurve).clamp(0.001, 10.0);
          final receiptOpacity = 1.0 - (t / 0.24).clamp(0.0, 1.0);
          final particleColor = _isOutgoing
              ? (widget.thread.transport == MessageTransport.iMessage
                  ? palette.outgoingIMessageBottom
                  : palette.outgoingGreenBubble)
              : palette.incomingBubbleFill;

          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: noticeT,
                child: Transform.scale(
                  scale: 0.94 + 0.06 * noticeT,
                  child: builtNotice,
                ),
              ),
              IgnorePointer(
                child: ExcludeSemantics(
                  child: Align(
                    alignment: Alignment.center,
                    heightFactor: (1.0 - collapseT).clamp(0.0, 1.0),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: _isOutgoing
                            ? CrossAxisAlignment.end
                            : CrossAxisAlignment.start,
                        children: [
                          Align(
                            alignment: _isOutgoing
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: CustomPaint(
                              foregroundPainter: _UnsendDissolvePainter(
                                progress: burstT,
                                baseColor: particleColor,
                                seed: msg.id.hashCode,
                              ),
                              child: Opacity(
                                opacity: bubbleOpacity,
                                child: Transform.scale(
                                  scale: bubbleScale,
                                  child: dissolveCurve > 0.01
                                      ? ImageFiltered(
                                          imageFilter: ImageFilter.blur(
                                            sigmaX: blurSigma,
                                            sigmaY: blurSigma,
                                            tileMode: TileMode.decal,
                                          ),
                                          child: snapshotBubble,
                                        )
                                      : snapshotBubble,
                                ),
                              ),
                            ),
                          ),
                          if (_unsendSnapshotReceipt != null)
                            Opacity(
                              opacity: receiptOpacity,
                              child: _unsendSnapshotReceipt,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      );
    }

    final sender = widget.thread.participantById(msg.senderId);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) {
        setState(() => _isSwipingReply = true);
      },
      onHorizontalDragUpdate: (details) {
        if (details.delta.dx > 0 || _swipeReplyOffset > 0) {
          setState(() {
            _isSwipingReply = true;
            _swipeReplyOffset =
                (_swipeReplyOffset + details.delta.dx).clamp(0.0, 62.0);
          });
        }
      },
      onHorizontalDragEnd: (_) {
        if (_swipeReplyOffset >= 40) {
          widget.onSwipeReply();
        }
        setState(() {
          _isSwipingReply = false;
          _swipeReplyOffset = 0;
        });
      },
      onHorizontalDragCancel: () {
        setState(() {
          _isSwipingReply = false;
          _swipeReplyOffset = 0;
        });
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: _swipeReplyOffset),
        duration:
            _isSwipingReply ? Duration.zero : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        builder: (context, animatedSwipeOffset, _) {
          final swipeProgress = (animatedSwipeOffset / 44.0).clamp(0.0, 1.0);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              if (animatedSwipeOffset > 1.5)
                Positioned(
                  left: 12,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Opacity(
                      opacity: swipeProgress,
                      child: Transform.scale(
                        scale: 0.65 + 0.35 * swipeProgress,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: animatedSwipeOffset >= 40
                                ? palette.sendButtonBlue
                                : palette.incomingBubbleFill
                                    .withValues(alpha: 0.92),
                          ),
                          child: Icon(
                            CupertinoIcons.reply,
                            size: 16,
                            color: animatedSwipeOffset >= 40
                                ? Colors.white
                                : palette.primaryText,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              // Per-message timestamp revealed along right margin when swiping left.
              if (widget.timestampRevealFraction > 0.01)
                Positioned(
                  right: 8,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Opacity(
                      opacity: widget.timestampRevealFraction.clamp(0.0, 1.0),
                      child: Text(
                        _formatClockTime(msg.sentAt),
                        style: TextStyle(
                          fontSize: MessagesTypography.timestampSize,
                          color: hasWallpaper
                              ? Colors.white.withValues(alpha: 0.85)
                              : palette.secondaryText,
                        ),
                      ),
                    ),
                  ),
                ),
              AnimatedBuilder(
                animation: _entranceController,
                builder: (context, child) {
                  final rawT = reduceMotion ? 1.0 : _entranceController.value;
                  final slideT = Curves.easeOutCubic.transform(rawT);
                  final scaleT = Curves.easeOutBack.transform(rawT);
                  final bubbleOpacity = (rawT / 0.22).clamp(0.0, 1.0);
                  final receiptOpacity = ((rawT - 0.62) / 0.38).clamp(0.0, 1.0);
                  final dy = (1.0 - slideT) * 62.0;
                  final scale = 0.84 + 0.16 * scaleT;

                  return Transform.translate(
                    offset: Offset(
                      animatedSwipeOffset -
                          (widget.timestampRevealFraction * 58),
                      0,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        crossAxisAlignment: _isOutgoing
                            ? CrossAxisAlignment.end
                            : CrossAxisAlignment.start,
                        children: [
                          AnimatedSize(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              child: msg.isScheduled
                                  ? KeyedSubtree(
                                      key: ValueKey(
                                        "sched_hdr_${msg.id}_${msg.scheduledFor?.millisecondsSinceEpoch}",
                                      ),
                                      child: _buildScheduledHeader(
                                        palette,
                                        hasWallpaper,
                                      ),
                                    )
                                  : const SizedBox.shrink(
                                      key: ValueKey("sched_hdr_none"),
                                    ),
                            ),
                          ),
                          if (widget.quotedParentMessage != null)
                            _buildQuotedParentPreview(palette, hasWallpaper),
                          if (widget.showSenderName &&
                              !_isOutgoing &&
                              sender != null)
                            Padding(
                          padding: EdgeInsets.only(
                            left: widget.thread.isGroup ? 44 : 14,
                            bottom: 3,
                            top: 4,
                          ),
                          child: Text(
                            sender.fullName,
                            style: TextStyle(
                              fontSize: MessagesTypography.senderLabelSize,
                              color: hasWallpaper
                                  ? Colors.white.withValues(alpha: 0.86)
                                  : palette.secondaryText,
                            ),
                          ),
                        ),
                      if (msg.editHistory.isNotEmpty)
                        AnimatedBuilder(
                          animation: _editHistoryController,
                          child: _buildEditHistoryStack(palette),
                          builder: (context, child) {
                            final rawT = reduceMotion
                                ? (widget.isEditHistoryExpanded ? 1.0 : 0.0)
                                : _editHistoryController.value;
                            if (rawT <= 0.001) {
                              return const SizedBox.shrink();
                            }
                            final isReversing = _editHistoryController.status ==
                                AnimationStatus.reverse;
                            final expandT = (isReversing
                                    ? Curves.easeInCubic.transform(rawT)
                                    : Curves.easeOutCubic.transform(rawT))
                                .clamp(0.0, 1.0);
                            final scaleT = isReversing
                                ? Curves.easeInCubic.transform(rawT)
                                : Curves.easeOutBack.transform(rawT);
                            return ClipRect(
                              child: Align(
                                alignment: Alignment.bottomRight,
                                heightFactor: expandT,
                                child: Opacity(
                                  opacity: expandT,
                                  child: Transform.translate(
                                    offset: Offset(0, 10 * (1.0 - expandT)),
                                    child: Transform.scale(
                                      scale: 0.90 + 0.10 * scaleT,
                                      alignment: Alignment.bottomRight,
                                      child: child,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      Opacity(
                        opacity: bubbleOpacity,
                        child: Transform.translate(
                          offset: Offset(0, dy),
                          child: Transform.scale(
                            scale: scale,
                            alignment: _isOutgoing
                                ? Alignment.bottomRight
                                : Alignment.bottomLeft,
                            child: Row(
                              mainAxisAlignment: _isOutgoing
                                  ? MainAxisAlignment.end
                                  : MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (!_isOutgoing && widget.thread.isGroup) ...[
                                  SizedBox(
                                    width: 30,
                                    child: widget.showSenderAvatar && sender != null
                                        ? ParticipantAvatar(participant: sender, size: 28)
                                        : const SizedBox.shrink(),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Flexible(
                                  child: _lastBubbleForUnsend =
                                      _buildInteractiveBubbleContainer(
                                    context,
                                    palette,
                                    hasWallpaper,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (msg.poll != null) ...[
                        const SizedBox(height: 6),
                        _buildPollOptionsStack(palette, msg.poll!),
                      ],
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        alignment: _isOutgoing
                            ? Alignment.topRight
                            : Alignment.topLeft,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: widget.replyCount > 0
                              ? Padding(
                                  key: ValueKey("reply_count_val_${widget.replyCount}"),
                                  padding: EdgeInsets.only(
                                    top: 4,
                                    left: !_isOutgoing && widget.thread.isGroup
                                        ? 44
                                        : 12,
                                    right: _isOutgoing ? 12 : 0,
                                  ),
                                  child: GestureDetector(
                                    key: Key("reply_count_${msg.id}"),
                                    behavior: HitTestBehavior.opaque,
                                    onTap: widget.onTapReplyCount,
                                    child: Text(
                                      "${widget.replyCount} ${widget.replyCount == 1 ? "Reply" : "Replies"}",
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        color: hasWallpaper
                                            ? Colors.white
                                            : palette.actionLinkBlue,
                                      ),
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(
                                  key: ValueKey("reply_count_none"),
                                ),
                        ),
                      ),
                      if (msg.screenEffect != ScreenEffect.none)
                        Padding(
                          padding: const EdgeInsets.only(top: 4, right: 6, left: 6),
                          child: GestureDetector(
                            key: Key("replay_screen_effect_${msg.id}"),
                            behavior: HitTestBehavior.opaque,
                            onTap: widget.onReplayScreenEffect,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    CupertinoIcons.arrow_counterclockwise,
                                    size: 12,
                                    color: hasWallpaper
                                        ? Colors.white
                                        : palette.actionLinkBlue,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    "Replay ${msg.screenEffect.label}",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: hasWallpaper
                                          ? Colors.white
                                          : palette.actionLinkBlue,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topRight,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: widget.showDeliveryReceipt &&
                                  _isOutgoing &&
                                  !msg.isScheduled
                              ? Opacity(
                                  key: const ValueKey("receipt_visible"),
                                  opacity: receiptOpacity,
                                  child: _lastReceiptForUnsend =
                                      _buildDeliveryReceipt(
                                    palette,
                                    hasWallpaper,
                                  ),
                                )
                              : const SizedBox.shrink(
                                  key: ValueKey("receipt_hidden"),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildScheduledHeader(MessagesPalette palette, bool hasWallpaper) {
    final scheduled = widget.message.scheduledFor!;
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: Center(
        child: Column(
          children: [
            Text(
              "Send Later",
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: hasWallpaper ? Colors.white70 : palette.secondaryText,
              ),
            ),
            const SizedBox(height: 1),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatScheduledDateTime(scheduled),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: hasWallpaper ? Colors.white70 : palette.secondaryText,
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  key: Key("edit_scheduled_${widget.message.id}"),
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onEditScheduledMessage,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Text(
                      "Edit",
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: hasWallpaper ? Colors.white : palette.actionLinkBlue,
                      ),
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

  Widget _buildQuotedParentPreview(MessagesPalette palette, bool hasWallpaper) {
    final parent = widget.quotedParentMessage!;
    final parentSender = widget.thread.participantById(parent.senderId);
    final snippet = parent.text.toPlainText().trim().isNotEmpty
        ? parent.text.toPlainText().trim()
        : (parent.photos.isNotEmpty
            ? "Photo"
            : (parent.audio != null ? "Audio Message" : "Message"));

    final connectorColor = hasWallpaper
        ? Colors.white.withValues(alpha: 0.45)
        : palette.replyConnectorColor;

    final miniBubble = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 230),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: hasWallpaper
              ? Colors.white.withValues(alpha: 0.22)
              : (palette.isDark
                  ? palette.incomingBubbleFill.withValues(alpha: 0.42)
                  : const Color(0xFFF3F3F6)),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: hasWallpaper
                ? Colors.white.withValues(alpha: 0.38)
                : (palette.isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : const Color(0xFFD1D1D6)),
            width: 0.9,
          ),
        ),
        child: Text(
          snippet,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            height: 1.2,
            color: hasWallpaper
                ? Colors.white.withValues(alpha: 0.9)
                : palette.secondaryText,
          ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(
        left: !_isOutgoing && widget.thread.isGroup ? 5 : 8,
        right: _isOutgoing ? 6 : 0,
        bottom: 2,
      ),
      child: GestureDetector(
        key: Key("quoted_reply_preview_${widget.message.id}"),
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTapQuotedParent ?? widget.onTapReplyCount,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!_isOutgoing) ...[
              if (widget.thread.isGroup && parentSender != null)
                Padding(
                  padding: const EdgeInsets.only(right: 11, bottom: 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: 0.62,
                        child: ParticipantAvatar(
                          participant: parentSender,
                          size: 18,
                        ),
                      ),
                      const SizedBox(height: 3),
                      CustomPaint(
                        size: const Size(18, 16),
                        painter: _ReplyConnectorPainter(
                          color: connectorColor,
                          isOutgoing: false,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: CustomPaint(
                    size: const Size(14, 24),
                    painter: _ReplyConnectorPainter(
                      color: connectorColor,
                      isOutgoing: false,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: miniBubble,
              ),
            ] else ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: miniBubble,
              ),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: CustomPaint(
                  size: const Size(16, 26),
                  painter: _ReplyConnectorPainter(
                    color: connectorColor,
                    isOutgoing: true,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEditHistoryStack(MessagesPalette palette) {
    final textColor = palette.isDark
        ? Colors.white.withValues(alpha: 0.78)
        : const Color(0xFF1F4C7A);
    return Padding(
      padding: const EdgeInsets.only(right: 6, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final rev in widget.message.editHistory)
            Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.72,
              ),
              decoration: BoxDecoration(
                color: palette.isDark
                    ? const Color(0xFF1A3A5C)
                    : const Color(0xFFD6EAFF),
                borderRadius: BorderRadius.circular(18),
              ),
              child: AnimatedRichMessageText(
                text: rev.text,
                baseStyle: TextStyle(
                  fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                  fontSize: 15.5,
                  height: MessagesTypography.bodyLineHeight,
                  color: textColor,
                  fontFamilyFallback: MessagesTypography.fontFallback,
                ),
                palette: palette,
                isOnDarkBubble: palette.isDark,
                animate: false,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDeliveryReceipt(MessagesPalette palette, bool hasWallpaper) {
    final msg = widget.message;
    final statusLabel = switch (msg.deliveryStatus) {
      DeliveryStatus.read => "Read ${_formatClockTime(msg.readAt ?? msg.sentAt)}",
      DeliveryStatus.sending => "Sending...",
      DeliveryStatus.delivered => "Delivered",
      DeliveryStatus.scheduled => "Scheduled",
    };
    final textColor = hasWallpaper
        ? Colors.white.withValues(alpha: 0.92)
        : palette.secondaryText;

    return Padding(
      padding: const EdgeInsets.only(top: 3, right: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            statusLabel,
            style: TextStyle(
              fontSize: MessagesTypography.receiptSize,
              fontWeight: FontWeight.w500,
              color: textColor,
              shadows: hasWallpaper
                  ? const [
                      Shadow(
                        color: Color(0x66000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment.centerLeft,
            child: msg.isEdited
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        " • ",
                        style: TextStyle(
                          fontSize: MessagesTypography.receiptSize,
                          color: textColor,
                        ),
                      ),
                      GestureDetector(
                        key: Key("edited_badge_${msg.id}"),
                        onTap: widget.onTapEditedBadge,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          layoutBuilder: (currentChild, previousChildren) =>
                              Stack(
                            alignment: Alignment.centerLeft,
                            children: [
                              ...previousChildren,
                              ?currentChild,
                            ],
                          ),
                          child: Text(
                            widget.isEditHistoryExpanded
                                ? "Hide Edits"
                                : "Edited",
                            key: ValueKey(widget.isEditHistoryExpanded),
                            style: TextStyle(
                              fontSize: MessagesTypography.receiptSize,
                              fontWeight: FontWeight.w600,
                              color: hasWallpaper
                                  ? Colors.white
                                  : palette.actionLinkBlue,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveBubbleContainer(
    BuildContext context,
    MessagesPalette palette,
    bool hasWallpaper,
  ) {
    final msg = widget.message;
    final plain = msg.text.toPlainText();
    final isBigEmoji = !msg.hasAttachments &&
        !msg.isScheduled &&
        isStandaloneEmojiMessage(plain);

    Widget core;
    if (msg.standaloneSticker != null) {
      core = _buildStandaloneSticker(msg.standaloneSticker!);
    } else if (isBigEmoji) {
      core = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          plain.trim(),
          style: const TextStyle(
            fontSize: MessagesTypography.standaloneEmojiSize,
            height: 1.15,
          ),
        ),
      );
    } else {
      core = _buildBubbleCard(context, palette, hasWallpaper);
    }

    // Apply Bubble Effect animation (Slam / Loud / Gentle).
    if (msg.bubbleEffect == BubbleEffect.slam ||
        msg.bubbleEffect == BubbleEffect.loud ||
        msg.bubbleEffect == BubbleEffect.gentle) {
      core = AnimatedBuilder(
        animation: _bubbleEffectController,
        builder: (context, child) {
          final t = _bubbleEffectController.value;
          var scale = 1.0;
          var dx = 0.0;
          var dy = 0.0;
          var opacity = 1.0;
          if (msg.bubbleEffect == BubbleEffect.slam) {
            if (t < 0.42) {
              final k = Curves.easeInCubic.transform(t / 0.42);
              scale = lerpDouble(1.62, 0.90, k)!;
              opacity = (t / 0.14).clamp(0.0, 1.0);
            } else if (t < 0.72) {
              final k = Curves.easeOutCubic.transform((t - 0.42) / 0.30);
              scale = lerpDouble(0.90, 1.04, k)!;
              final shakeEnv = 1.0 - ((t - 0.42) / 0.30);
              dx = math.sin((t - 0.42) * 58.0) * 4.2 * shakeEnv;
              dy = math.cos((t - 0.42) * 44.0) * 2.4 * shakeEnv;
            } else {
              final k = Curves.easeOutCubic.transform((t - 0.72) / 0.28);
              scale = lerpDouble(1.04, 1.0, k)!;
            }
          } else if (msg.bubbleEffect == BubbleEffect.loud) {
            if (t < 0.45) {
              final k = Curves.easeOutBack.transform(t / 0.45);
              scale = lerpDouble(0.78, 1.24, k)!;
              dx = math.sin(t * 48.0) * 3.0 * (1.0 - t);
            } else {
              final k = Curves.easeOutCubic.transform((t - 0.45) / 0.55);
              scale = lerpDouble(1.24, 1.0, k)!;
            }
          } else if (msg.bubbleEffect == BubbleEffect.gentle) {
            final k = Curves.easeOutCubic.transform(t);
            scale = lerpDouble(0.68, 1.0, k)!;
            opacity = lerpDouble(0.35, 1.0, k)!;
          }
          return Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(dx, dy),
              child: Transform.scale(scale: scale, child: child),
            ),
          );
        },
        child: core,
      );
    }

    // Invisible Ink shimmer veil with smooth scratch/tap burst-scatter reveal (`S05`).
    if (msg.bubbleEffect == BubbleEffect.invisibleInk) {
      core = _InvisibleInkRevealWrapper(
        isOutgoing: _isOutgoing,
        isRevealed: widget.isInvisibleInkRevealed,
        onReveal: widget.onRevealInvisibleInk,
        child: core,
      );
    }

    return GestureDetector(
      key: Key("message_bubble_${msg.id}"),
      onLongPress: widget.onLongPress,
      onDoubleTap: widget.onDoubleTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedPadding(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.only(
              top: msg.tapbacks.isNotEmpty ? 16 : 0,
              left: _isOutgoing && msg.tapbacks.isNotEmpty ? 10 : 0,
              right: !_isOutgoing && msg.tapbacks.isNotEmpty ? 10 : 0,
            ),
            child: core,
          ),
          // Peel-and-place attached stickers (`S06`).
          for (int i = 0; i < msg.attachedStickers.length; i++)
            Positioned(
              top: (msg.tapbacks.isNotEmpty ? 4 : -12) + (i * 8),
              right: _isOutgoing ? null : -14,
              left: _isOutgoing ? -14 : null,
              child: Transform.rotate(
                angle: msg.attachedStickers[i].rotationRadians,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: msg.attachedStickers[i].backgroundColor,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    msg.attachedStickers[i].emoji,
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),
            ),
          // Tapback thought-bubble badge (`S07`, `S11`), kept strictly inside
          // the Stack's layout bounds so taps always open the summary popover.
          Positioned(
            top: 0,
            left: _isOutgoing ? 0 : null,
            right: _isOutgoing ? null : 0,
            child: GestureDetector(
              key: Key("tapback_badge_${msg.id}"),
              behavior: HitTestBehavior.opaque,
              onTap: msg.tapbacks.isEmpty ? null : widget.onTapTapbackBadge,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(
                    scale: anim,
                    alignment: _isOutgoing
                        ? Alignment.bottomLeft
                        : Alignment.bottomRight,
                    child: child,
                  ),
                ),
                child: msg.tapbacks.isEmpty
                    ? const SizedBox.shrink(key: ValueKey("no_tapbacks"))
                    : _TapbackThoughtBadge(
                        key: ValueKey(
                          "${msg.tapbacks.map((t) => t.displayKey).join("|")}_${msg.tapbacks.length}",
                        ),
                        reactions: msg.tapbacks,
                        isOutgoingBubble: _isOutgoing,
                        palette: palette,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBubbleCard(
    BuildContext context,
    MessagesPalette palette,
    bool hasWallpaper,
  ) {
    final msg = widget.message;
    final maxBubbleWidth = MediaQuery.sizeOf(context).width * 0.74;
    final hasText = msg.text.toPlainText().trim().isNotEmpty;

    final children = <Widget>[];

    // 1. Photos or Multi-Photo Stack (`S08`)
    if (msg.photos.isNotEmpty) {
      children.add(
        _buildPhotoAttachmentWidget(
          msg.photos,
          maxWidth: maxBubbleWidth,
          showTail: widget.showTail && !hasText && msg.linkPreview == null,
        ),
      );
      if (hasText) {
        children.add(const SizedBox(height: 4));
      }
    }

    // 2. Audio Message Waveform Bubble (`S07`)
    if (msg.audio != null) {
      children.add(
        _buildAudioBubble(palette, msg.audio!, maxBubbleWidth, hasWallpaper),
      );
    }

    // 3. Location Map Pin Card
    if (msg.location != null) {
      children.add(
        _buildLocationCard(palette, msg.location!, maxBubbleWidth),
      );
    }

    // 4. Rich Link / Collaboration Preview Card (`S14`)
    if (msg.linkPreview != null) {
      children.add(
        _buildLinkPreviewCard(palette, msg.linkPreview!, maxBubbleWidth),
      );
      if (hasText) {
        children.add(const SizedBox(height: 4));
      }
    }

    // 5. Text Bubble (with Bezier tail or Send Later dashed border)
    if (hasText) {
      final isBlue = _isOutgoing && widget.thread.transport.isBlue;
      final isGreen = _isOutgoing && !widget.thread.transport.isBlue;
      final isDarkIncomingSurface = !_isOutgoing && (palette.isDark || hasWallpaper);
      final textColor = msg.isScheduled
          ? palette.primaryText
          : (_isOutgoing
              ? palette.onOutgoingBubbleText
              : (isDarkIncomingSurface ? Colors.white : palette.primaryText));

      final textWidget = AnimatedRichMessageText(
        text: msg.text,
        baseStyle: TextStyle(
          fontFamily: DefaultTextStyle.of(context).style.fontFamily,
          fontSize: MessagesTypography.bodySize,
          height: MessagesTypography.bodyLineHeight,
          color: textColor,
          fontFamilyFallback: MessagesTypography.fontFallback,
        ),
        palette: palette,
        isOnDarkBubble: (_isOutgoing && !msg.isScheduled) || isDarkIncomingSurface,
      );

      final bubble = AnimatedSwitcher(
        duration: const Duration(milliseconds: 340),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: ConstrainedBox(
          key: ValueKey("text_bubble_${msg.id}_${msg.isScheduled}_$hasWallpaper"),
          constraints: BoxConstraints(maxWidth: maxBubbleWidth),
          child: CustomPaint(
            painter: MessageBubblePainter(
              isOutgoing: _isOutgoing,
              showTail: widget.showTail,
              fillColor: msg.isScheduled
                  ? (palette.isDark ? palette.canvasBackground : Colors.white)
                  : (isGreen
                      ? palette.outgoingGreenBubble
                      : (isBlue
                          ? palette.outgoingIMessageBottom
                          : (hasWallpaper
                              ? palette.incomingBubbleOnWallpaperFill
                              : palette.incomingBubbleFill))),
              gradientTopColor: isBlue && !msg.isScheduled
                  ? palette.outgoingIMessageTop
                  : null,
              gradientBottomColor: isBlue && !msg.isScheduled
                  ? palette.outgoingIMessageBottom
                  : null,
              borderColor: !_isOutgoing && hasWallpaper && !msg.isScheduled
                  ? Colors.white.withValues(alpha: 0.28)
                  : null,
              dashedBorderColor:
                  msg.isScheduled ? palette.sendLaterDashedBorder : null,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                _isOutgoing ? 13 : 18,
                8,
                _isOutgoing ? 18 : 13,
                9,
              ),
              child: textWidget,
            ),
          ),
        ),
      );

      children.add(bubble);
    }

    if (children.length == 1) {
      return children.first;
    }
    return Column(
      crossAxisAlignment:
          _isOutgoing ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: children,
    );
  }

  Widget _buildPhotoAttachmentWidget(
    List<PhotoAttachment> photos, {
    required double maxWidth,
    required bool showTail,
  }) {
    final width = math.min(maxWidth, 218.0);
    if (photos.length == 1) {
      final photo = photos.first;
      return GestureDetector(
        key: Key("photo_bubble_${photo.id}"),
        onTap: () => widget.onTapPhoto(photo),
        child: PhotoArtworkCard(
          photo: photo,
          width: width,
          height: width / photo.aspectRatio,
        ),
      );
    }

    // Fanned multi-photo stack (like iMessage photo stacks).
    final cardWidth = width - 10;
    final cardHeight = cardWidth / 1.32;
    return SizedBox(
      width: width + 14,
      height: cardHeight + 16,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (int i = photos.length - 1; i >= 0; i--)
            Transform.translate(
              offset: Offset(i == 0 ? -4 : (i.isOdd ? 10 : -10), i * 3.5),
              child: Transform.rotate(
                angle: i == 0 ? -0.015 : (i.isOdd ? 0.065 : -0.065),
                child: GestureDetector(
                  key: i == 0 ? Key("photo_stack_top_${photos[i].id}") : null,
                  onTap: () => widget.onTapPhoto(photos[i]),
                  child: PhotoArtworkCard(
                    photo: photos[i],
                    width: cardWidth,
                    height: cardHeight,
                    showCaption: i == 0,
                    badgeLabel: i == 0 ? "${photos.length} Photos" : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAudioBubble(
    MessagesPalette palette,
    AudioAttachment audio,
    double maxWidth,
    bool hasWallpaper,
  ) {
    final msg = widget.message;
    final isOutgoing = _isOutgoing;
    final isBlue = isOutgoing && widget.thread.transport.isBlue;
    final isGreen = isOutgoing && !widget.thread.transport.isBlue;
    final fillColor = isGreen
        ? palette.outgoingGreenBubble
        : (isBlue
            ? palette.outgoingIMessageBottom
            : (hasWallpaper
                ? palette.incomingBubbleOnWallpaperFill
                : palette.incomingBubbleFill));
    final fgColor = isOutgoing || palette.isDark || hasWallpaper
        ? Colors.white
        : palette.primaryText;
    final progress = widget.isAudioPlaying ? widget.audioProgress : 0.0;
    final remainingSeconds = (audio.durationSeconds * (1.0 - progress))
        .ceil()
        .clamp(0, audio.durationSeconds);

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: math.min(maxWidth, 268)),
      child: CustomPaint(
        painter: MessageBubblePainter(
          isOutgoing: isOutgoing,
          showTail: widget.showTail,
          fillColor: fillColor,
          gradientTopColor: isBlue ? palette.outgoingIMessageTop : null,
          gradientBottomColor: isBlue ? palette.outgoingIMessageBottom : null,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            isOutgoing ? 12 : 17,
            10,
            isOutgoing ? 17 : 12,
            10,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  GestureDetector(
                    key: Key("audio_play_${msg.id}"),
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onToggleAudioPlay,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isOutgoing
                            ? Colors.white
                            : palette.sendButtonBlue,
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1F000000),
                            blurRadius: 4,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 170),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: ScaleTransition(scale: anim, child: child),
                        ),
                        child: Icon(
                          widget.isAudioPlaying
                              ? CupertinoIcons.pause_fill
                              : CupertinoIcons.play_fill,
                          key: ValueKey(widget.isAudioPlaying),
                          size: 14.5,
                          color: isOutgoing
                              ? (isGreen
                                  ? palette.outgoingGreenBubble
                                  : palette.outgoingIMessageBottom)
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final trackWidth =
                            math.max(1.0, constraints.maxWidth);
                        return GestureDetector(
                          key: Key("audio_waveform_${msg.id}"),
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (details) => widget.onScrubAudio(
                            (details.localPosition.dx / trackWidth)
                                .clamp(0.0, 1.0),
                          ),
                          onHorizontalDragUpdate: (details) =>
                              widget.onScrubAudio(
                            (details.localPosition.dx / trackWidth)
                                .clamp(0.0, 1.0),
                          ),
                          child: SizedBox(
                            height: 28,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: _AudioWaveformPainter(
                                samples: audio.waveformSamples,
                                progress: progress,
                                activeColor: fgColor,
                                inactiveColor: fgColor.withValues(alpha: 0.36),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 9),
                  Text(
                    "0:${remainingSeconds.toString().padLeft(2, "0")}",
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: fgColor.withValues(alpha: 0.90),
                    ),
                  ),
                ],
              ),
              if (audio.transcript != null) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 6),
                  child: Container(
                    height: 0.6,
                    color: fgColor.withValues(alpha: 0.22),
                  ),
                ),
                Text(
                  audio.transcript!,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.28,
                    color: fgColor.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLinkPreviewCard(
    MessagesPalette palette,
    LinkPreviewCard card,
    double maxWidth,
  ) {
    final width = math.min(maxWidth, 250.0);
    return Container(
      width: width,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.isDark ? const Color(0xFF262629) : const Color(0xFFE9E9EA),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  card.accentColor.withValues(alpha: 0.85),
                  card.accentColor,
                ],
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              card.title.isNotEmpty ? card.title.characters.first.toUpperCase() : "W",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  card.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: palette.primaryText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  card.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: palette.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(
    MessagesPalette palette,
    LocationAttachment loc,
    double maxWidth,
  ) {
    final width = math.min(maxWidth, 236.0);
    return Container(
      width: width,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.isDark ? const Color(0xFF262629) : const Color(0xFFF2F2F7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.separatorColor, width: 0.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 92,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFCDE9D5), Color(0xFFB5DAF5), Color(0xFFEDE8D5)],
              ),
            ),
            child: Center(
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFF3B30),
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x38000000),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  CupertinoIcons.location_solid,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.placeName,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: palette.primaryText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  loc.address,
                  style: TextStyle(fontSize: 12, color: palette.secondaryText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStandaloneSticker(StickerAttachment sticker) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: sticker.backgroundColor,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0x28000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(sticker.emoji, style: const TextStyle(fontSize: 52)),
    );
  }

  /// Interactive iOS 26 Poll Stack (`S10`): stacked amber/cream option pills with
  /// vote-proportional widths, overlapping voter avatars, live tap-to-vote, and
  /// smooth inline `Add Choice`.
  Widget _buildPollOptionsStack(MessagesPalette palette, MessagePoll poll) {
    final maxVotes = poll.maxVotes;
    final alignEnd = _isOutgoing;

    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        for (final opt in poll.options)
          _PollOptionEntrance(
            key: ValueKey("poll_entry_${opt.id}"),
            animate: !_initialPollOptionIds.contains(opt.id),
            alignEnd: alignEnd,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _buildPollOptionPill(
                palette: palette,
                option: opt,
                maxVotes: maxVotes,
                isVotedByMe: opt.voterIds.contains(currentUserId),
              ),
            ),
          ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 190),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment:
                  alignEnd ? Alignment.centerRight : Alignment.centerLeft,
              children: [
                ...previousChildren,
                ?currentChild,
              ],
            ),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.94, end: 1.0).animate(animation),
                alignment:
                    alignEnd ? Alignment.centerRight : Alignment.centerLeft,
                child: child,
              ),
            ),
            child: _addingPollChoice
                ? Container(
                    key: const ValueKey("poll_add_choice_input_wrap"),
                    width: 236,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                    decoration: BoxDecoration(
                      color: palette.pollInactiveFill,
                      borderRadius: BorderRadius.circular(21),
                      border:
                          Border.all(color: palette.pollActiveFill, width: 1.4),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: CupertinoTextField(
                            key: Key(
                              "poll_add_choice_input_${widget.message.id}",
                            ),
                            controller: _pollChoiceController,
                            autofocus: true,
                            placeholder: "New choice...",
                            placeholderStyle: TextStyle(
                              fontSize: 15,
                              color:
                                  palette.pollInactiveInk.withValues(alpha: 0.6),
                            ),
                            padding: EdgeInsets.zero,
                            decoration: null,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: palette.primaryText,
                            ),
                            onSubmitted: _submitNewPollChoice,
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          key: Key(
                            "poll_add_choice_submit_${widget.message.id}",
                          ),
                          behavior: HitTestBehavior.opaque,
                          onTap: () =>
                              _submitNewPollChoice(_pollChoiceController.text),
                          child: Icon(
                            CupertinoIcons.checkmark_circle_fill,
                            size: 21,
                            color: palette.pollActiveFill,
                          ),
                        ),
                      ],
                    ),
                  )
                : (poll.options.length < 12
                    ? Padding(
                        key: const ValueKey("poll_add_choice_btn_wrap"),
                        padding:
                            const EdgeInsets.only(right: 6, left: 6, top: 2),
                        child: GestureDetector(
                          key: Key(
                            "poll_add_choice_button_${widget.message.id}",
                          ),
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            _pollChoiceController.clear();
                            setState(() => _addingPollChoice = true);
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (!mounted) {
                                return;
                              }
                              final scrollable = Scrollable.maybeOf(context);
                              final pos = scrollable?.position;
                              if (pos != null && pos.hasPixels) {
                                unawaited(
                                  pos.animateTo(
                                    pos.maxScrollExtent,
                                    duration: const Duration(milliseconds: 240),
                                    curve: Curves.easeOutCubic,
                                  ),
                                );
                              }
                            });
                          },
                          child: Text(
                            "Add Choice",
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: palette.pollInactiveInk,
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(
                        key: ValueKey("poll_add_choice_none"),
                      )),
          ),
        ),
      ],
    );
  }

  void _submitNewPollChoice(String raw) {
    if (raw.trim().isNotEmpty) {
      widget.onAddPollChoice(raw);
    }
    setState(() => _addingPollChoice = false);
  }

  Widget _buildPollOptionPill({
    required MessagesPalette palette,
    required PollOption option,
    required int maxVotes,
    required bool isVotedByMe,
  }) {
    // In iOS 26 Messages (`S10`), options you voted for fill solid amber with
    // white ink and drop the hollow voting ring; unvoted options stay cream
    // with amber ink and widen smoothly as votes accumulate.
    final highlighted = isVotedByMe;
    final voters = option.voterIds
        .map((id) => widget.thread.participantById(id))
        .whereType<ChatParticipant>()
        .toList();
    final visibleVoters = voters.take(3).toList();
    final voteCount = option.voterIds.length;
    final voteRatio =
        maxVotes > 0 ? (voteCount / maxVotes).clamp(0.0, 1.0) : 0.0;

    // Ensure the pill comfortably fits its label + avatars + optional ring,
    // while scaling horizontally with vote share (matching `S10`).
    final trailingWidth =
        (visibleVoters.isNotEmpty ? (visibleVoters.length * 13.0) + 12.0 : 0.0) +
            (!isVotedByMe ? 24.0 : 0.0);
    final labelMinWidth = option.text.length * 8.4 + trailingWidth + 40.0;
    final voteDrivenWidth =
        maxVotes > 0 ? 186.0 + (78.0 * voteRatio) : 196.0;
    final targetWidth =
        math.max(labelMinWidth, voteDrivenWidth).clamp(186.0, 272.0);
    final inheritedTextStyle = DefaultTextStyle.of(context).style;

    return GestureDetector(
      key: Key("poll_option_${option.id}"),
      behavior: HitTestBehavior.opaque,
      onTap: () => widget.onTogglePollVote(option.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        width: targetWidth,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        decoration: BoxDecoration(
          color: highlighted ? palette.pollActiveFill : palette.pollInactiveFill,
          borderRadius: BorderRadius.circular(21),
        ),
        child: Row(
          children: [
            Expanded(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                style: inheritedTextStyle.copyWith(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w500,
                  color: highlighted ? Colors.white : palette.pollInactiveInk,
                ),
                child: Text(
                  option.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              alignment: Alignment.centerRight,
              child: visibleVoters.isNotEmpty
                  ? SizedBox(
                      key: ValueKey(
                        "voters_${option.id}_${visibleVoters.map((v) => v.id).join('_')}",
                      ),
                      width: (visibleVoters.length * 13.0) + 9.0,
                      height: 22,
                      child: Stack(
                        children: [
                          for (int i = 0; i < visibleVoters.length; i++)
                            Positioned(
                              left: i * 13.0,
                              child: ParticipantAvatar(
                                participant: visibleVoters[i],
                                size: 21,
                                borderColor: highlighted
                                    ? palette.pollActiveFill
                                    : palette.pollInactiveFill,
                                borderWidth: 1.5,
                              ),
                            ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.centerRight,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(scale: anim, child: child),
                ),
                child: !isVotedByMe
                    ? Padding(
                        key: const ValueKey("poll_ring_open"),
                        padding: EdgeInsets.only(
                          left: visibleVoters.isNotEmpty ? 4 : 0,
                        ),
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: palette.pollActiveFill,
                              width: 1.7,
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(key: ValueKey("poll_ring_voted")),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Smoothly animates newly appended inline poll options into the stack (`S10`).
class _PollOptionEntrance extends StatefulWidget {
  const _PollOptionEntrance({
    super.key,
    required this.animate,
    required this.alignEnd,
    required this.child,
  });

  final bool animate;
  final bool alignEnd;
  final Widget child;

  @override
  State<_PollOptionEntrance> createState() => _PollOptionEntranceState();
}

class _PollOptionEntranceState extends State<_PollOptionEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: widget.animate ? 0.0 : 1.0,
    );
    if (widget.animate) {
      unawaited(_controller.forward());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.animate && _controller.value == 1.0) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_controller.value);
        return Align(
          alignment:
              widget.alignEnd ? Alignment.centerRight : Alignment.centerLeft,
          widthFactor: 1.0,
          heightFactor: t.clamp(0.0, 1.0),
          child: Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: 0.92 + (0.08 * t),
              alignment: widget.alignEnd
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Authentic iOS 26 thought-bubble Tapback badge (`S07`, `S11`).
class _TapbackThoughtBadge extends StatelessWidget {
  const _TapbackThoughtBadge({
    super.key,
    required this.reactions,
    required this.isOutgoingBubble,
    required this.palette,
  });

  final List<TapbackReaction> reactions;
  final bool isOutgoingBubble;
  final MessagesPalette palette;

  @override
  Widget build(BuildContext context) {
    final latest = reactions.last;
    final hasMine = reactions.any((r) => r.senderId == currentUserId);
    final bgColor = hasMine
        ? palette.sendButtonBlue
        : (palette.isDark ? const Color(0xFF3A3A3C) : const Color(0xFFE9E9EE));

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: palette.isDark ? Colors.black : Colors.white,
              width: 1.8,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x22000000),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _renderTapbackGlyph(latest, isSelectedOnBlue: hasMine),
              if (reactions.length > 1) ...[
                const SizedBox(width: 2),
                Text(
                  "${reactions.length}",
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: hasMine ? Colors.white : palette.primaryText,
                  ),
                ),
              ],
            ],
          ),
        ),
        // Two tiny trailing thought-bubble dots (`S07`, `S11`).
        Positioned(
          bottom: -4,
          left: isOutgoingBubble ? 3 : null,
          right: isOutgoingBubble ? null : 3,
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bgColor,
            ),
          ),
        ),
        Positioned(
          bottom: -8.5,
          left: isOutgoingBubble ? 0 : null,
          right: isOutgoingBubble ? null : 0,
          child: Container(
            width: 3.5,
            height: 3.5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bgColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _renderTapbackGlyph(TapbackReaction reaction, {required bool isSelectedOnBlue}) {
    final color = isSelectedOnBlue ? Colors.white : reaction.kind.tintColor;
    if (reaction.kind == TapbackKind.emoji) {
      return Text(
        reaction.customEmoji ?? "❤️",
        style: const TextStyle(
          fontSize: 14,
          height: 1.0,
          fontFamilyFallback: MessagesTypography.fontFallback,
        ),
      );
    }
    return switch (reaction.kind) {
      TapbackKind.love => Icon(
          CupertinoIcons.heart_fill,
          size: 13.5,
          color: color,
        ),
      TapbackKind.like => Icon(
          CupertinoIcons.hand_thumbsup_fill,
          size: 13.5,
          color: color,
        ),
      TapbackKind.dislike => Icon(
          CupertinoIcons.hand_thumbsdown_fill,
          size: 13.5,
          color: color,
        ),
      TapbackKind.laugh => Text(
          "HA\nHA",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 7.5,
            height: 0.90,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      _ => Text(
          reaction.kind.defaultGlyph,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            height: 1.0,
            color: color,
          ),
        ),
    };
  }
}

/// Wraps an Invisible Ink message bubble with a shimmering particle veil that
/// smoothly scatters and dissolves when scratched or tapped (`S05`).
class _InvisibleInkRevealWrapper extends StatefulWidget {
  const _InvisibleInkRevealWrapper({
    required this.isOutgoing,
    required this.isRevealed,
    required this.onReveal,
    required this.child,
  });

  final bool isOutgoing;
  final bool isRevealed;
  final VoidCallback onReveal;
  final Widget child;

  @override
  State<_InvisibleInkRevealWrapper> createState() =>
      _InvisibleInkRevealWrapperState();
}

class _InvisibleInkRevealWrapperState extends State<_InvisibleInkRevealWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _revealController;
  Offset? _lastScratchLocal;

  @override
  void initState() {
    super.initState();
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
      value: widget.isRevealed ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(covariant _InvisibleInkRevealWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRevealed && !oldWidget.isRevealed) {
      unawaited(_revealController.forward());
    } else if (!widget.isRevealed && oldWidget.isRevealed) {
      _revealController.value = 0.0;
      _lastScratchLocal = null;
    }
  }

  @override
  void dispose() {
    _revealController.dispose();
    super.dispose();
  }

  void _triggerReveal([Offset? localPosition]) {
    if (localPosition != null) {
      _lastScratchLocal = localPosition;
    }
    if (!widget.isRevealed) {
      widget.onReveal();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: widget.isRevealed
          ? null
          : (details) => _triggerReveal(details.localPosition),
      onHorizontalDragUpdate: widget.isRevealed
          ? null
          : (details) => _triggerReveal(details.localPosition),
      child: AnimatedBuilder(
        animation: _revealController,
        builder: (context, child) {
          final revealT = Curves.easeOutCubic.transform(_revealController.value);
          if (revealT >= 0.999) {
            return child!;
          }
          return Stack(
            clipBehavior: Clip.none,
            children: [
              child!,
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(19),
                    child: InvisibleInkShimmerOverlay(
                      isOutgoing: widget.isOutgoing,
                      revealProgress: revealT,
                      burstOrigin: _lastScratchLocal,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Shimmering fine particle cloud for iMessage `Invisible Ink` (`S05`).
class InvisibleInkShimmerOverlay extends StatefulWidget {
  const InvisibleInkShimmerOverlay({
    super.key,
    required this.isOutgoing,
    this.revealProgress = 0.0,
    this.burstOrigin,
  });

  final bool isOutgoing;
  final double revealProgress;
  final Offset? burstOrigin;

  @override
  State<InvisibleInkShimmerOverlay> createState() =>
      _InvisibleInkShimmerOverlayState();
}

class _InvisibleInkShimmerOverlayState extends State<InvisibleInkShimmerOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    unawaited(_controller.repeat());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _InvisibleInkPainter(
            phase: _controller.value,
            revealProgress: widget.revealProgress,
            burstOrigin: widget.burstOrigin,
            baseTop: widget.isOutgoing
                ? const Color(0xFF33A5FF)
                : const Color(0xFFDDDDE2),
            baseBottom: widget.isOutgoing
                ? const Color(0xFF0A84FF)
                : const Color(0xFFCECED4),
            isOutgoing: widget.isOutgoing,
          ),
        );
      },
    );
  }
}

class _InvisibleInkPainter extends CustomPainter {
  const _InvisibleInkPainter({
    required this.phase,
    required this.revealProgress,
    required this.burstOrigin,
    required this.baseTop,
    required this.baseBottom,
    required this.isOutgoing,
  });

  final double phase;
  final double revealProgress;
  final Offset? burstOrigin;
  final Color baseTop;
  final Color baseBottom;
  final bool isOutgoing;

  @override
  void paint(Canvas canvas, Size size) {
    final veilOpacity = (1.0 - revealProgress * 1.18).clamp(0.0, 1.0);
    if (veilOpacity > 0.01) {
      final bgPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            baseTop.withValues(alpha: 0.96 * veilOpacity),
            baseBottom.withValues(alpha: 0.96 * veilOpacity),
          ],
        ).createShader(Offset.zero & size);
      canvas.drawRect(Offset.zero & size, bgPaint);
    }

    final particleOpacityScale = (1.0 - revealProgress).clamp(0.0, 1.0);
    if (particleOpacityScale <= 0.01) {
      return;
    }

    final origin = burstOrigin ?? Offset(size.width * 0.48, size.height * 0.5);
    final dotPaint = Paint();
    final rng = math.Random(1337);
    const count = 280;
    for (var i = 0; i < count; i++) {
      final h1 = rng.nextDouble();
      final h2 = rng.nextDouble();
      final h3 = rng.nextDouble();
      final h4 = rng.nextDouble();

      final driftX = math.sin(phase * math.pi * 2 + h3 * math.pi * 2) * 3.6;
      final driftY = math.cos(phase * math.pi * 2 + h4 * math.pi * 2) * 3.0;

      var x = h1 * size.width + driftX;
      var y = h2 * size.height + driftY;

      if (revealProgress > 0.001) {
        final dx = x - origin.dx;
        final dy = y - origin.dy;
        final dist = math.sqrt(dx * dx + dy * dy).clamp(1.0, 400.0);
        final burstPush = (18.0 + h3 * 28.0) * revealProgress;
        x += (dx / dist) * burstPush;
        y += (dy / dist) * burstPush - 6.0 * revealProgress;
      }

      final twinkle = 0.25 +
          0.75 * (0.5 + 0.5 * math.sin(phase * math.pi * 2 + h4 * math.pi * 2));
      final alpha = (twinkle * particleOpacityScale).clamp(0.0, 1.0);
      final tint = i % 4 == 0
          ? (isOutgoing ? const Color(0xFFB5E0FF) : const Color(0xFF9A9AA2))
          : Colors.white;
      dotPaint.color = tint.withValues(alpha: alpha);
      final radius = (i % 8 == 0) ? 1.45 : ((i % 3 == 0) ? 1.05 : 0.75);
      canvas.drawCircle(Offset(x, y), radius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _InvisibleInkPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.revealProgress != revealProgress ||
      oldDelegate.burstOrigin != burstOrigin;
}

/// CustomPainter drawing the iconic Apple Messages rounded bubble with curved
/// bottom-right (outgoing) or bottom-left (incoming) Bezier tail, plus optional
/// dashed outline for Send Later (`S01`, `S04`, `S09`, `S12`).
class MessageBubblePainter extends CustomPainter {
  const MessageBubblePainter({
    required this.isOutgoing,
    required this.showTail,
    required this.fillColor,
    this.gradientTopColor,
    this.gradientBottomColor,
    this.borderColor,
    this.dashedBorderColor,
  });

  final bool isOutgoing;
  final bool showTail;
  final Color fillColor;
  final Color? gradientTopColor;
  final Color? gradientBottomColor;
  final Color? borderColor;
  final Color? dashedBorderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildBubblePath(size);
    final fillPaint = Paint()..style = PaintingStyle.fill;
    if (gradientTopColor != null && gradientBottomColor != null) {
      fillPaint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [gradientTopColor!, gradientBottomColor!],
      ).createShader(Offset.zero & size);
    } else {
      fillPaint.color = fillColor;
    }

    canvas.drawPath(path, fillPaint);

    if (borderColor != null) {
      final rimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..color = borderColor!
        ..strokeWidth = 0.9;
      canvas.drawPath(path, rimPaint);
    }

    if (dashedBorderColor != null) {
      final strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..color = dashedBorderColor!
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      for (final metric in path.computeMetrics()) {
        double distance = 0;
        while (distance < metric.length) {
          final next = math.min(distance + 6.0, metric.length);
          canvas.drawPath(metric.extractPath(distance, next), strokePaint);
          distance += 10.5;
        }
      }
    }
  }

  Path _buildBubblePath(Size size) {
    const tailInset = 6.0;
    const r = 18.5;
    final w = size.width;
    final h = size.height;

    final left = isOutgoing ? 0.0 : tailInset;
    final right = isOutgoing ? w - tailInset : w;
    final rect = Rect.fromLTRB(left, 0, right, h);

    if (!showTail) {
      return Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(r)));
    }

    final path = Path();
    if (isOutgoing) {
      path
        ..moveTo(left + r, 0)
        ..lineTo(right - r, 0)
        ..quadraticBezierTo(right, 0, right, r)
        ..lineTo(right, h - 10)
        // Curved bottom-right iMessage tail
        ..cubicTo(right, h - 3, right + 4, h, right + tailInset, h)
        ..cubicTo(right + 1, h + 0.5, right - 5, h - 1.5, right - 9, h - 4)
        ..quadraticBezierTo(right - 13, h, right - 18, h)
        ..lineTo(left + r, h)
        ..quadraticBezierTo(left, h, left, h - r)
        ..lineTo(left, r)
        ..quadraticBezierTo(left, 0, left + r, 0)
        ..close();
    } else {
      path
        ..moveTo(left + r, 0)
        ..lineTo(right - r, 0)
        ..quadraticBezierTo(right, 0, right, r)
        ..lineTo(right, h - r)
        ..quadraticBezierTo(right, h, right - r, h)
        ..lineTo(left + 18, h)
        ..quadraticBezierTo(left + 13, h, left + 9, h - 4)
        // Curved bottom-left iMessage tail
        ..cubicTo(left + 5, h - 1.5, left - 1, h + 0.5, left - tailInset, h)
        ..cubicTo(left - 4, h, left, h - 3, left, h - 10)
        ..lineTo(left, r)
        ..quadraticBezierTo(left, 0, left + r, 0)
        ..close();
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant MessageBubblePainter oldDelegate) =>
      oldDelegate.isOutgoing != isOutgoing ||
      oldDelegate.showTail != showTail ||
      oldDelegate.fillColor != fillColor ||
      oldDelegate.gradientTopColor != gradientTopColor ||
      oldDelegate.borderColor != borderColor ||
      oldDelegate.dashedBorderColor != dashedBorderColor;
}

/// Animated 3-dot typing indicator bubble (`iOS 26` 1:1 & group typing indicators).
class TypingIndicatorBubble extends StatefulWidget {
  const TypingIndicatorBubble({
    super.key,
    required this.palette,
    required this.hasWallpaper,
    this.participant,
  });

  final MessagesPalette palette;
  final bool hasWallpaper;
  final ChatParticipant? participant;

  @override
  State<TypingIndicatorBubble> createState() => _TypingIndicatorBubbleState();
}

class _TypingIndicatorBubbleState extends State<TypingIndicatorBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    unawaited(_controller.repeat());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fill = widget.hasWallpaper
        ? widget.palette.incomingBubbleOnWallpaperFill
        : widget.palette.incomingBubbleFill;
    final dotColor = widget.hasWallpaper || widget.palette.isDark
        ? Colors.white70
        : const Color(0xFF8E8E93);

    return Padding(
      padding: const EdgeInsets.only(left: 12, top: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (widget.participant != null) ...[
            ParticipantAvatar(participant: widget.participant!, size: 26),
            const SizedBox(width: 6),
          ],
          CustomPaint(
            painter: MessageBubblePainter(
              isOutgoing: false,
              showTail: true,
              fillColor: fill,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < 3; i++) ...[
                        if (i > 0) const SizedBox(width: 4.5),
                        Transform.translate(
                          offset: Offset(
                            0,
                            -3.2 *
                                math.max(
                                  0.0,
                                  math.sin((_controller.value * 2 * math.pi) - (i * 0.9)),
                                ),
                          ),
                          child: Container(
                            width: 7.5,
                            height: 7.5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: dotColor.withValues(
                                alpha: 0.45 +
                                    0.55 *
                                        math.max(
                                          0.0,
                                          math.sin(
                                            (_controller.value * 2 * math.pi) - (i * 0.9),
                                          ),
                                        ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatClockTime(DateTime dt) {
  final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, "0");
  final ampm = dt.hour >= 12 ? "PM" : "AM";
  return "$hour12:$minute $ampm";
}

String _formatScheduledDateTime(DateTime dt) {
  const weekdays = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
  const months = [
    "Jan", "Feb", "Mar", "Apr", "May", "Jun",
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
  ];
  return "${weekdays[dt.weekday - 1]}, ${months[dt.month - 1]} ${dt.day} at ${_formatClockTime(dt)}";
}

/// Paints an iMessage-style soft particle puff burst over a message bubble as
/// it dissolves during Undo Send (`S08`).
class _UnsendDissolvePainter extends CustomPainter {
  const _UnsendDissolvePainter({
    required this.progress,
    required this.baseColor,
    required this.seed,
  });

  final double progress;
  final Color baseColor;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.001 || progress >= 0.999 || size.isEmpty) {
      return;
    }

    final rng = math.Random(seed);
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final palette = <Color>[
      baseColor,
      Color.lerp(baseColor, Colors.white, 0.28)!,
      Color.lerp(baseColor, Colors.white, 0.52)!,
      Color.lerp(baseColor, const Color(0xFFD6ECFF), 0.65)!,
      Colors.white.withValues(alpha: 0.92),
    ];

    const particleCount = 64;
    for (var i = 0; i < particleCount; i++) {
      // Sample all random properties deterministically before any continue so
      // earlier/later particles never shift RNG alignment across frames.
      final startX = rng.nextDouble() * size.width;
      final startY = rng.nextDouble() * size.height;
      final angleJitter = (rng.nextDouble() - 0.5) * 0.95;
      final delay = rng.nextDouble() * 0.18;
      final distRand = rng.nextDouble();
      final driftRand = rng.nextDouble();
      final radiusRand = rng.nextDouble();
      final color = palette[rng.nextInt(palette.length)];

      final localT = ((progress - delay) / (1.0 - delay)).clamp(0.0, 1.0);
      if (localT <= 0.0 || localT >= 1.0) {
        continue;
      }

      final start = Offset(startX, startY);
      final fromCenter = start - center;
      final angle = math.atan2(fromCenter.dy, fromCenter.dx) + angleJitter;

      final easeOut = Curves.easeOutCubic.transform(localT);
      final isPuff = i < 18;
      final distance = isPuff
          ? 12.0 + distRand * 28.0
          : 18.0 + distRand * 48.0;
      final driftUp = isPuff
          ? -(6.0 + driftRand * 14.0) * easeOut
          : -(4.0 + driftRand * 18.0) * easeOut;

      final pos = Offset(
        start.dx + math.cos(angle) * distance * easeOut,
        start.dy + math.sin(angle) * distance * easeOut + driftUp,
      );

      final fadeIn = (localT / 0.14).clamp(0.0, 1.0);
      final fadeOut = 1.0 - ((localT - 0.22) / 0.78).clamp(0.0, 1.0);
      final alpha = fadeIn * fadeOut * fadeOut * (isPuff ? 0.42 : 0.88);
      if (alpha <= 0.01) {
        continue;
      }

      final baseRadius = isPuff
          ? 5.5 + radiusRand * 7.5
          : 1.4 + radiusRand * 3.1;
      final radius = isPuff
          ? baseRadius * (0.75 + 0.55 * easeOut)
          : baseRadius * (1.0 - 0.45 * easeOut);
      final paint = Paint()..color = color.withValues(alpha: alpha);
      if (isPuff) {
        paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);
      }
      canvas.drawCircle(pos, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _UnsendDissolvePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.baseColor != baseColor ||
        oldDelegate.seed != seed;
  }
}

/// Paints the subtle iMessage curved connector stroke linking a quoted parent
/// mini-bubble down into its inline reply bubble (`S07`).
class _ReplyConnectorPainter extends CustomPainter {
  const _ReplyConnectorPainter({
    required this.color,
    required this.isOutgoing,
  });

  final Color color;
  final bool isOutgoing;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    if (isOutgoing) {
      // Arcs right from the quoted bubble edge and curves down to the outgoing bubble.
      path
        ..moveTo(0, size.height * 0.22)
        ..cubicTo(
          size.width * 0.85,
          size.height * 0.22,
          size.width * 0.72,
          size.height * 0.65,
          size.width * 0.72,
          size.height,
        );
    } else {
      // Smooth vertical/curved connector on the incoming avatar rail.
      path
        ..moveTo(size.width * 0.5, 0)
        ..lineTo(size.width * 0.5, size.height);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ReplyConnectorPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.isOutgoing != isOutgoing;
  }
}

/// Paints evenly-spaced rounded iMessage audio waveform bars (`S07`) with a
/// smooth continuous horizontal fill sweep matching [progress].
class _AudioWaveformPainter extends CustomPainter {
  const _AudioWaveformPainter({
    required this.samples,
    required this.progress,
    required this.activeColor,
    required this.inactiveColor,
  });

  final List<double> samples;
  final double progress;
  final Color activeColor;
  final Color inactiveColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (samples.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }

    const barCount = 26;
    const barWidth = 2.6;
    final step = barCount > 1
        ? (size.width - barWidth) / (barCount - 1)
        : 0.0;
    final centerY = size.height / 2;
    const minH = 4.5;
    final maxH = size.height - 2.0;

    final barsPath = Path();
    for (var i = 0; i < barCount; i++) {
      final srcIdx =
          ((i / (barCount - 1)) * (samples.length - 1)).round().clamp(
                0,
                samples.length - 1,
              );
      final amp = samples[srcIdx].clamp(0.1, 1.0);
      final h = minH + amp * (maxH - minH);
      final x = i * step;
      barsPath.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, centerY - h / 2, barWidth, h),
          const Radius.circular(1.5),
        ),
      );
    }

    canvas.drawPath(barsPath, Paint()..color = inactiveColor);

    final sweepWidth = size.width * progress.clamp(0.0, 1.0);
    if (sweepWidth > 0.5) {
      canvas
        ..save()
        ..clipRect(Rect.fromLTWH(0, 0, sweepWidth, size.height))
        ..drawPath(barsPath, Paint()..color = activeColor)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(covariant _AudioWaveformPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor ||
        !identical(oldDelegate.samples, samples);
  }
}
