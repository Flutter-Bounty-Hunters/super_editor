import "dart:async";
import "dart:ui";

import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:ios_messenger/domain/messages_controller.dart";
import "package:ios_messenger/domain/messages_models.dart";
import "package:ios_messenger/domain/messages_seed_data.dart";
import "package:ios_messenger/editor/messages_attributions.dart";
import "package:ios_messenger/theme/messages_theme.dart";
import "package:ios_messenger/widgets/message_avatar.dart";
import "package:ios_messenger/widgets/message_bubble.dart";
import "package:ios_messenger/widgets/messages_composer.dart";
import "package:ios_messenger/widgets/messages_overlays.dart";
import "package:ios_messenger/widgets/photo_artwork.dart";
import "package:super_editor/super_editor.dart";

/// Full-bleed iOS 26 Apple Messages conversation screen (`S01`–`S12`).
class ConversationScreen extends StatefulWidget {
  const ConversationScreen({
    super.key,
    required this.controller,
    required this.onNavigateToInbox,
    this.showTopHeader = true,
    this.showTransportBanner = true,
  });

  final MessagesController controller;
  final VoidCallback onNavigateToInbox;
  final bool showTopHeader;
  final bool showTransportBanner;

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen>
    with TickerProviderStateMixin {
  static const _formattingSheetHeight = 289.0;
  static const _sendLaterSheetHeight = 208.0;

  late MutableDocument _document;
  late MutableDocumentComposer _composer;
  late Editor _editor;
  late FocusNode _composerFocusNode;
  final _scrollController = _SheetTrackingScrollController();
  late final AnimationController _formattingSheetController;
  late final Animation<double> _formattingSheetCurve;
  late final AnimationController _sendLaterSheetController;
  late final Animation<double> _sendLaterSheetCurve;
  late final AnimationController _pollGrowthScrollLockController;

  var _timestampRevealFraction = 0.0;
  PhotoAttachment? _lightboxPhoto;
  String? _lastThreadId;
  ActiveComposerPanel _lastActivePanel = ActiveComposerPanel.none;
  final Set<String> _knownMessageIds = {};
  final Set<String> _newlySentMessageIds = {};
  var _lastPollOptionCount = 0;

  int _countPollOptions(ConversationThread thread) {
    var count = 0;
    for (final msg in thread.messages) {
      if (msg.poll != null) {
        count += msg.poll!.options.length;
      }
    }
    return count;
  }

  @override
  void initState() {
    super.initState();
    _initComposerEditor();
    _formattingSheetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 260),
      value: widget.controller.activePanel == ActiveComposerPanel.textEffects
          ? 1.0
          : 0.0,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed ||
            status == AnimationStatus.dismissed) {
          _scrollController.lockToBottom = false;
        }
      });
    _formattingSheetCurve = CurvedAnimation(
      parent: _formattingSheetController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInOutCubic,
    );

    _sendLaterSheetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 240),
      value: widget.controller.activePanel == ActiveComposerPanel.sendLaterPicker
          ? 1.0
          : 0.0,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed ||
            status == AnimationStatus.dismissed) {
          _scrollController.lockToBottom = false;
        }
      });
    _sendLaterSheetCurve = CurvedAnimation(
      parent: _sendLaterSheetController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInOutCubic,
    );

    _pollGrowthScrollLockController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed ||
            status == AnimationStatus.dismissed) {
          _scrollController.lockToBottom = false;
        }
      });

    _lastThreadId = widget.controller.activeThread.id;
    _knownMessageIds
      ..clear()
      ..addAll(widget.controller.activeThread.messages.map((m) => m.id));
    _lastPollOptionCount = _countPollOptions(widget.controller.activeThread);
    _lastActivePanel = widget.controller.activePanel;
    widget.controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _jumpToBottom();
    });
  }

  @override
  void didUpdateWidget(covariant ConversationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _lastThreadId = widget.controller.activeThread.id;
      _knownMessageIds
        ..clear()
        ..addAll(widget.controller.activeThread.messages.map((m) => m.id));
      _newlySentMessageIds.clear();
      _lastPollOptionCount = _countPollOptions(widget.controller.activeThread);
      _lastActivePanel = widget.controller.activePanel;
      _scrollController.lockToBottom = false;
      _formattingSheetController.value =
          widget.controller.activePanel == ActiveComposerPanel.textEffects
              ? 1.0
              : 0.0;
      _sendLaterSheetController.value =
          widget.controller.activePanel == ActiveComposerPanel.sendLaterPicker
              ? 1.0
              : 0.0;
      _resetComposerDocument();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _jumpToBottom();
      });
    }
  }

  void _initComposerEditor() {
    _document = MutableDocument(
      nodes: [
        ParagraphNode(
          id: Editor.createNodeId(),
          text: AttributedText(),
        ),
      ],
    );
    _composer = MutableDocumentComposer();
    _editor = createDefaultDocumentEditor(
      document: _document,
      composer: _composer,
    );
    _composerFocusNode = FocusNode();
  }

  void _resetComposerDocument() {
    final oldDoc = _document;
    final oldComposer = _composer;
    _document = MutableDocument(
      nodes: [
        ParagraphNode(
          id: Editor.createNodeId(),
          text: AttributedText(),
        ),
      ],
    );
    _composer = MutableDocumentComposer();
    _editor = createDefaultDocumentEditor(
      document: _document,
      composer: _composer,
    );
    if (mounted) {
      setState(() {});
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldComposer.dispose();
      oldDoc.dispose();
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _formattingSheetController.dispose();
    _sendLaterSheetController.dispose();
    _pollGrowthScrollLockController.dispose();
    _scrollController.dispose();
    _composerFocusNode.dispose();
    _composer.dispose();
    _document.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    final currentThread = widget.controller.activeThread;
    final threadSwitched = currentThread.id != _lastThreadId;
    final showFormattingSheet =
        widget.controller.activePanel == ActiveComposerPanel.textEffects;
    final wasFormattingSheet =
        _lastActivePanel == ActiveComposerPanel.textEffects;
    final showSendLaterSheet =
        widget.controller.activePanel == ActiveComposerPanel.sendLaterPicker;
    final wasSendLaterSheet =
        _lastActivePanel == ActiveComposerPanel.sendLaterPicker;

    var messageAdded = false;
    final currentPollOptionCount = _countPollOptions(currentThread);
    var pollOptionAdded = false;
    if (threadSwitched) {
      _knownMessageIds
        ..clear()
        ..addAll(currentThread.messages.map((m) => m.id));
      _newlySentMessageIds.clear();
    } else {
      final currentIds = currentThread.messages.map((m) => m.id).toSet();
      for (final msg in currentThread.messages) {
        if (!_knownMessageIds.contains(msg.id)) {
          messageAdded = true;
          _newlySentMessageIds.add(msg.id);
        }
      }
      if (!messageAdded && currentPollOptionCount > _lastPollOptionCount) {
        pollOptionAdded = true;
      }
      _knownMessageIds
        ..clear()
        ..addAll(currentIds);
      _newlySentMessageIds.retainAll(currentIds);
    }

    _lastThreadId = currentThread.id;
    _lastPollOptionCount = currentPollOptionCount;
    _lastActivePanel = widget.controller.activePanel;

    if (!mounted) {
      return;
    }

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (showFormattingSheet != wasFormattingSheet) {
      if (showFormattingSheet) {
        final nearBottom = !_scrollController.hasClients ||
            (_scrollController.position.maxScrollExtent -
                    _scrollController.offset) <=
                64.0;
        _scrollController.lockToBottom = nearBottom && !reduceMotion;
        if (reduceMotion) {
          _formattingSheetController.value = 1.0;
        } else {
          unawaited(_formattingSheetController.forward());
        }
      } else {
        _scrollController.lockToBottom = false;
        if (reduceMotion) {
          _formattingSheetController.value = 0.0;
        } else {
          unawaited(_formattingSheetController.reverse());
        }
      }
    }

    if (showSendLaterSheet != wasSendLaterSheet) {
      if (showSendLaterSheet) {
        final nearBottom = !_scrollController.hasClients ||
            (_scrollController.position.maxScrollExtent -
                    _scrollController.offset) <=
                64.0;
        _scrollController.lockToBottom = nearBottom && !reduceMotion;
        if (reduceMotion) {
          _sendLaterSheetController.value = 1.0;
        } else {
          unawaited(_sendLaterSheetController.forward());
        }
      } else {
        _scrollController.lockToBottom = false;
        if (reduceMotion) {
          _sendLaterSheetController.value = 0.0;
        } else {
          unawaited(_sendLaterSheetController.reverse());
        }
      }
    }

    if (pollOptionAdded) {
      final nearBottom = !_scrollController.hasClients ||
          (_scrollController.position.maxScrollExtent -
                  _scrollController.offset) <=
              80.0;
      if (nearBottom) {
        if (reduceMotion) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToBottom());
        } else {
          _scrollController.lockToBottom = true;
          unawaited(_pollGrowthScrollLockController.forward(from: 0.0));
        }
      }
    }

    setState(() {});
    if (threadSwitched) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToBottom());
    } else if (messageAdded) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _animateToBottom());
    } else if ((showFormattingSheet && !wasFormattingSheet ||
            showSendLaterSheet && !wasSendLaterSheet) &&
        reduceMotion) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToBottom());
    }
  }

  void _jumpToBottom() {
    if (!_scrollController.hasClients) {
      return;
    }
    _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
  }

  void _animateToBottom() {
    if (!_scrollController.hasClients) {
      return;
    }
    unawaited(
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  void _handleSend({
    BubbleEffect bubbleEffect = BubbleEffect.none,
    ScreenEffect screenEffect = ScreenEffect.none,
  }) {
    final attributedText = extractComposerAttributedText(_document);
    final sent = widget.controller.sendMessage(
      text: attributedText,
      bubbleEffect: bubbleEffect,
      screenEffect: screenEffect,
    );
    if (sent != null) {
      _resetComposerDocument();
    }
  }

  void _handleLongPressSend() {
    if (widget.controller.activeThread.transport != MessageTransport.iMessage) {
      _handleSend();
      return;
    }
    final plain = extractComposerAttributedText(_document).toPlainText().trim();
    if (plain.isEmpty && widget.controller.stagedPhotos.isEmpty) {
      return;
    }
    widget.controller.openSendWithEffectOverlay();
  }

  void _showFaceTimeSheet(ConversationThread thread) {
    unawaited(
      showCupertinoModalPopup<void>(
        context: context,
        builder: (ctx) => CupertinoActionSheet(
          title: Text("FaceTime ${thread.title}"),
          message: const Text("Choose how you want to connect."),
          actions: [
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text("FaceTime Video"),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text("FaceTime Audio"),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Cancel"),
          ),
        ),
      ),
    );
  }

  void _showScheduledMessageActions(ChatMessage message) {
    unawaited(
      showCupertinoModalPopup<void>(
        context: context,
        builder: (ctx) => CupertinoActionSheet(
          title: const Text("Scheduled Message"),
          message: Text(
            message.scheduledFor != null
                ? "Scheduled for ${_formatFullScheduled(message.scheduledFor!)}"
                : "Send Later",
          ),
          actions: [
            CupertinoActionSheetAction(
              key: const Key("scheduled_action_send_now"),
              onPressed: () {
                Navigator.of(ctx).pop();
                widget.controller.sendScheduledMessageNow(message.id);
              },
              child: const Text("Send Message Now"),
            ),
            CupertinoActionSheetAction(
              onPressed: () {
                Navigator.of(ctx).pop();
                final current = message.scheduledFor ?? DateTime.now();
                widget.controller.rescheduleMessage(
                  message.id,
                  current.add(const Duration(hours: 1)),
                );
              },
              child: const Text("Delay by 1 Hour"),
            ),
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () {
                Navigator.of(ctx).pop();
                widget.controller.deleteMessage(message.id);
              },
              child: const Text("Delete Message"),
            ),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Cancel"),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = MessagesPalette.of(context);
    final thread = widget.controller.activeThread;
    final mediaPadding = MediaQuery.paddingOf(context);
    final topSafe = mediaPadding.top;
    final bottomSafe = mediaPadding.bottom;
    final hasCustomBg = thread.backgroundStyle != ConversationBackgroundStyle.none;

    final showPlusOverlay =
        widget.controller.activePanel == ActiveComposerPanel.plusDrawer ||
            widget.controller.activePanel == ActiveComposerPanel.photoPicker ||
            widget.controller.activePanel == ActiveComposerPanel.stickerPicker ||
            widget.controller.activePanel == ActiveComposerPanel.pollCreator ||
            widget.controller.activePanel == ActiveComposerPanel.locationPicker;

    final contextMenuMsg =
        widget.controller.messageById(widget.controller.contextMenuMessageId);
    final tapbackSummaryMsg =
        widget.controller.messageById(widget.controller.tapbackSummaryMessageId);
    final editingMsg =
        widget.controller.messageById(widget.controller.editingMessageId);
    final selectingTextMsg =
        widget.controller.messageById(widget.controller.selectingTextMessageId);
    final focusedRootMsg = widget.controller
        .messageById(widget.controller.focusedThreadRootMessageId);

    final baseComposerReserve = 82.0 +
        bottomSafe +
        (widget.controller.replyingToMessageId != null ? 44.0 : 0.0) +
        (widget.controller.stagedPhotos.isNotEmpty ? 84.0 : 0.0) +
        (widget.controller.scheduledSendTime != null ? 36.0 : 0.0);

    final sheetAnimations = Listenable.merge([
      _formattingSheetCurve,
      _sendLaterSheetCurve,
    ]);

    return Scaffold(
      backgroundColor: palette.canvasBackground,
      resizeToAvoidBottomInset: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Full-bleed conversation canvas / iOS 26 Background (`S11`).
          ConversationBackgroundLayer(style: thread.backgroundStyle),

          // 2. Full-bleed scrolling message transcript with swipe-left timestamp reveal.
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () {
              _composerFocusNode.unfocus();
              if (widget.controller.activePanel != ActiveComposerPanel.none) {
                widget.controller.closePanels();
              }
            },
            onHorizontalDragUpdate: (details) {
              if (details.delta.dx < 0 || _timestampRevealFraction > 0) {
                setState(() {
                  _timestampRevealFraction =
                      (_timestampRevealFraction - details.delta.dx / 76.0)
                          .clamp(0.0, 1.0);
                });
              }
            },
            onHorizontalDragEnd: (_) {
              if (_timestampRevealFraction != 0.0) {
                setState(() {
                  _timestampRevealFraction = 0.0;
                });
              }
            },
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: baseComposerReserve),
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              builder: (context, animatedBaseReserve, _) {
                return AnimatedBuilder(
                  animation: sheetAnimations,
                  builder: (context, _) {
                    final bottomInset = animatedBaseReserve +
                        _formattingSheetHeight * _formattingSheetCurve.value +
                        _sendLaterSheetHeight * _sendLaterSheetCurve.value;
                    return _buildTranscriptList(
                      context: context,
                      palette: palette,
                      thread: thread,
                      topInset: widget.showTopHeader ? topSafe + 98 : topSafe + 12,
                      bottomInset: bottomInset,
                      hasCustomBg: hasCustomBg,
                    );
                  },
                );
              },
            ),
          ),

          if (widget.showTopHeader) ...[
            // 3. Soft progressive top blur veil behind the floating Liquid Glass header.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topSafe + 84,
              child: IgnorePointer(
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: hasCustomBg
                              ? [
                                  Colors.black.withValues(alpha: 0.32),
                                  Colors.black.withValues(alpha: 0.12),
                                  Colors.transparent,
                                ]
                              : [
                                  palette.canvasBackground.withValues(alpha: 0.88),
                                  palette.canvasBackground.withValues(alpha: 0.56),
                                  palette.canvasBackground.withValues(alpha: 0.0),
                                ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // 4. Floating iOS 26 Liquid Glass Navigation Header (`S01`, `S04`, `S10`, `S11`, `S12`).
            Positioned(
              top: topSafe + 6,
              left: 16,
              right: 16,
              child: _buildFloatingHeader(
                context: context,
                palette: palette,
                thread: thread,
                hasCustomBg: hasCustomBg,
              ),
            ),
          ],

          // 5. Focused Inline-Reply Thread Overlay (when tapping "2 Replies").
          Positioned.fill(
            child: _AnimatedOverlayPresence(
              enterDuration: const Duration(milliseconds: 280),
              exitDuration: const Duration(milliseconds: 210),
              builder: focusedRootMsg == null
                  ? null
                  : (context, anim) => _buildFocusedReplyThreadOverlay(
                        context: context,
                        palette: palette,
                        thread: thread,
                        rootMessage: focusedRootMsg,
                        topSafe: topSafe,
                        bottomReserve: baseComposerReserve +
                            _formattingSheetHeight * _formattingSheetCurve.value +
                            _sendLaterSheetHeight * _sendLaterSheetCurve.value,
                        animation: anim,
                      ),
            ),
          ),

          // 6. Floating Liquid Glass Composer Bar + inline Text Formatting/Effects & Send Later Sheets (`S01`–`S04`, `S09`).
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedBuilder(
              animation: sheetAnimations,
              builder: (context, _) {
                return MessagesComposerBar(
                  controller: widget.controller,
                  editor: _editor,
                  document: _document,
                  composer: _composer,
                  focusNode: _composerFocusNode,
                  onSend: _handleSend,
                  onLongPressSend: _handleLongPressSend,
                  textEffectsSheetProgress: _formattingSheetCurve.value,
                  sendLaterSheetProgress: _sendLaterSheetCurve.value,
                );
              },
            ),
          ),

          // 7. Full-screen iMessage Screen Effect playback layer.
          Positioned.fill(
            child: ScreenEffectAnimationLayer(
              effect: widget.controller.activePlayingScreenEffect,
              playbackToken: widget.controller.screenEffectPlaybackToken,
              onComplete: widget.controller.clearPlayingScreenEffect,
            ),
          ),

          // 8. Plus (`+`) Apps Drawer & Sub-Sheets (Photos, Stickers, Polls, Location).
          Positioned.fill(
            child: _AnimatedOverlayPresence(
              enterDuration: const Duration(milliseconds: 260),
              exitDuration: const Duration(milliseconds: 200),
              builder: !showPlusOverlay
                  ? null
                  : (context, anim) => PlusAppsDrawerOverlay(
                        controller: widget.controller,
                        animation: anim,
                      ),
            ),
          ),

          // 9. Long-Press Tapback Pill & Context Menu (`S06`).
          Positioned.fill(
            child: _AnimatedOverlayPresence(
              enterDuration: const Duration(milliseconds: 280),
              exitDuration: const Duration(milliseconds: 200),
              builder: contextMenuMsg == null
                  ? null
                  : (context, anim) => MessageContextMenuOverlay(
                        message: contextMenuMsg,
                        controller: widget.controller,
                        animation: anim,
                      ),
            ),
          ),

          // 10. Tapback Reactor Summary Card (`S07`).
          Positioned.fill(
            child: _AnimatedOverlayPresence(
              enterDuration: const Duration(milliseconds: 260),
              exitDuration: const Duration(milliseconds: 190),
              builder: tapbackSummaryMsg == null
                  ? null
                  : (context, anim) => TapbackSummaryPopover(
                        message: tapbackSummaryMsg,
                        thread: thread,
                        animation: anim,
                        onClose: widget.controller.closeTapbackSummary,
                      ),
            ),
          ),

          // 11. Inline Message Editor Overlay powered by `SuperEditor` (`S08`).
          Positioned.fill(
            child: _AnimatedOverlayPresence(
              enterDuration: const Duration(milliseconds: 280),
              exitDuration: const Duration(milliseconds: 210),
              builder: editingMsg == null
                  ? null
                  : (context, anim) => InlineMessageEditorOverlay(
                        message: editingMsg,
                        animation: anim,
                        onCancel: widget.controller.cancelInlineEdit,
                        onConfirm: (updated) => widget.controller
                            .commitInlineEdit(editingMsg.id, updated),
                      ),
            ),
          ),

          // 12. Send with Effect (Bubble / Screen) Full-Screen Modal (`S05`).
          Positioned.fill(
            child: _AnimatedOverlayPresence(
              enterDuration: const Duration(milliseconds: 280),
              exitDuration: const Duration(milliseconds: 210),
              builder: !widget.controller.showSendWithEffectOverlay
                  ? null
                  : (context, anim) => SendWithEffectOverlay(
                        animation: anim,
                        previewText: extractComposerAttributedText(_document)
                            .toPlainText()
                            .trim(),
                        onClose: widget.controller.closeSendWithEffectOverlay,
                        onSendWithEffect: (bubbleEffect, screenEffect) {
                          _handleSend(
                            bubbleEffect: bubbleEffect,
                            screenEffect: screenEffect,
                          );
                        },
                      ),
            ),
          ),

          // 13. Contact/Group Details Sheet with iOS 26 Conversation Backgrounds (`S11`).
          Positioned.fill(
            child: _AnimatedOverlayPresence(
              enterDuration: const Duration(milliseconds: 280),
              exitDuration: const Duration(milliseconds: 220),
              builder: !widget.controller.showDetailsSheet
                  ? null
                  : (context, anim) => ConversationDetailsSheet(
                        controller: widget.controller,
                        animation: anim,
                      ),
            ),
          ),

          // 14. Partial Text Selection Modal (`Select` action from Context Menu).
          Positioned.fill(
            child: _AnimatedOverlayPresence(
              enterDuration: const Duration(milliseconds: 240),
              exitDuration: const Duration(milliseconds: 190),
              builder: selectingTextMsg == null
                  ? null
                  : (context, anim) => _fadeScaleOverlay(
                        animation: anim,
                        child: PartialTextSelectionModal(
                          message: selectingTextMsg,
                          onClose: widget.controller.closePartialTextSelection,
                        ),
                      ),
            ),
          ),

          // 15. Photo Lightbox Modal.
          Positioned.fill(
            child: Builder(
              builder: (context) {
                final lightboxPhoto = _lightboxPhoto;
                return _AnimatedOverlayPresence(
                  enterDuration: const Duration(milliseconds: 280),
                  exitDuration: const Duration(milliseconds: 210),
                  builder: lightboxPhoto == null
                      ? null
                      : (context, anim) =>
                          _buildPhotoLightbox(lightboxPhoto, anim),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingHeader({
    required BuildContext context,
    required MessagesPalette palette,
    required ConversationThread thread,
    required bool hasCustomBg,
  }) {
    final unread = widget.controller.otherThreadsUnreadCount;
    final showFaceTime = thread.transport == MessageTransport.iMessage;

    return SizedBox(
      height: 82,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // Top-left `<` Back Liquid Glass Pill (expands with unread count badge).
          Positioned(
            left: 0,
            top: 8,
            child: GestureDetector(
              key: const Key("header_back_button"),
              onTap: widget.onNavigateToInbox,
              child: LiquidGlassSurface(
                height: 44,
                width: unread > 0 ? null : 44,
                borderRadius: BorderRadius.circular(22),
                hasWallpaper: hasCustomBg,
                tintColor: hasCustomBg ? const Color(0x661C1C22) : null,
                borderColor: hasCustomBg
                    ? Colors.white.withValues(alpha: 0.34)
                    : null,
                padding: EdgeInsets.symmetric(horizontal: unread > 0 ? 12 : 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      CupertinoIcons.chevron_left,
                      size: 22,
                      color: hasCustomBg ? Colors.white : palette.primaryText,
                    ),
                    if (unread > 0) ...[
                      const SizedBox(width: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: palette.sendButtonBlue,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          "$unread",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // Top-center Avatar + overlapping Liquid Glass `Name ›` Pill (`S01`, `S04`, `S11`).
          Positioned(
            top: 0,
            child: GestureDetector(
              key: const Key("header_contact_pill"),
              onTap: widget.controller.openDetailsSheet,
              child: SizedBox(
                height: 76,
                child: Stack(
                  alignment: Alignment.topCenter,
                  clipBehavior: Clip.none,
                  children: [
                    // Liquid Glass Name Pill anchored beneath avatar overlap.
                    Positioned(
                      top: 42,
                      child: LiquidGlassSurface(
                        height: 28,
                        borderRadius: BorderRadius.circular(14),
                        hasWallpaper: hasCustomBg,
                        tintColor: hasCustomBg ? const Color(0x661C1C22) : null,
                        borderColor: hasCustomBg
                            ? Colors.white.withValues(alpha: 0.34)
                            : null,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              thread.title,
                              style: TextStyle(
                                fontSize: MessagesTypography.contactPillSize,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                                color: hasCustomBg
                                    ? Colors.white
                                    : palette.primaryText,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              CupertinoIcons.chevron_right,
                              size: 11,
                              color: hasCustomBg
                                  ? Colors.white70
                                  : palette.secondaryText,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Circular Avatar slightly overlapping the top of the name pill.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.16),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ThreadAvatar(thread: thread, size: 48),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Top-right FaceTime Video Liquid Glass Button (hidden on RCS/SMS `S12`).
          if (showFaceTime)
            Positioned(
              right: 0,
              top: 8,
              child: GestureDetector(
                key: const Key("header_facetime_button"),
                onTap: () => _showFaceTimeSheet(thread),
                child: LiquidGlassSurface(
                  width: 44,
                  height: 44,
                  borderRadius: BorderRadius.circular(22),
                  hasWallpaper: hasCustomBg,
                  tintColor: hasCustomBg ? const Color(0x661C1C22) : null,
                  borderColor: hasCustomBg
                      ? Colors.white.withValues(alpha: 0.34)
                      : null,
                  child: Icon(
                    CupertinoIcons.video_camera,
                    size: 24,
                    color: hasCustomBg ? Colors.white : palette.primaryText,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTranscriptList({
    required BuildContext context,
    required MessagesPalette palette,
    required ConversationThread thread,
    required double topInset,
    required double bottomInset,
    required bool hasCustomBg,
  }) {
    final messages = thread.messages;
    final lastOutgoingIndex = messages.lastIndexWhere(
      (m) => m.senderId == currentUserId && !m.isUnsent && !m.isSystemNotice,
    );

    final bannerCount = widget.showTransportBanner ? 1 : 0;

    return ListView.builder(
      key: const Key("conversation_message_list"),
      controller: _scrollController,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(0, topInset, 0, bottomInset),
      itemCount:
          messages.length + bannerCount + (thread.typingParticipantId != null ? 1 : 0),
      itemBuilder: (context, index) {
        // Index 0 (when enabled): Centered transport & encryption header (`iMessage` / `Text Message • RCS`).
        if (widget.showTransportBanner && index == 0) {
          final timestampStyle = TextStyle(
            fontSize: MessagesTypography.timestampSize,
            fontWeight: FontWeight.w500,
            color: hasCustomBg ? Colors.white70 : palette.secondaryText,
          );
          return Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 18),
            child: Column(
              children: [
                Text(
                  thread.transport.label,
                  style: timestampStyle,
                ),
                if (thread.transport == MessageTransport.iMessage) ...[
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.lock_fill,
                        size: 10,
                        color: hasCustomBg
                            ? Colors.white60
                            : palette.secondaryText,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        "End-to-End Encrypted",
                        style: timestampStyle.copyWith(
                          color: hasCustomBg
                              ? Colors.white60
                              : palette.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ],
                if (messages.isEmpty) ...[
                  const SizedBox(height: 32),
                  Text(
                    "Start a conversation with ${thread.title}",
                    style: TextStyle(
                      fontSize: 14,
                      color:
                          hasCustomBg ? Colors.white70 : palette.secondaryText,
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        final msgIndex = index - bannerCount;
        if (msgIndex >= messages.length) {
          // Live typing indicator row.
          final typer = thread.participantById(thread.typingParticipantId!);
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TypingIndicatorBubble(
              palette: palette,
              hasWallpaper: hasCustomBg,
              participant: thread.isGroup ? typer : null,
            ),
          );
        }

        final msg = messages[msgIndex];
        final prev = msgIndex > 0 ? messages[msgIndex - 1] : null;
        final next =
            msgIndex + 1 < messages.length ? messages[msgIndex + 1] : null;

        final showTimeDivider = prev == null ||
            msg.sentAt.difference(prev.sentAt).inMinutes >= 35;

        final sameAsPrev = prev != null &&
            !showTimeDivider &&
            !prev.isUnsent &&
            !prev.isSystemNotice &&
            prev.senderId == msg.senderId &&
            msg.replyToMessageId == null;

        final sameAsNext = next != null &&
            !next.isUnsent &&
            !next.isSystemNotice &&
            next.senderId == msg.senderId &&
            next.sentAt.difference(msg.sentAt).inMinutes < 35 &&
            next.replyToMessageId == null;

        final isOutgoing = msg.senderId == currentUserId;
        final showTail = !sameAsNext;
        final showSenderName = thread.isGroup && !isOutgoing && !sameAsPrev;
        final showSenderAvatar = thread.isGroup && !isOutgoing && !sameAsNext;
        final showReceipt = msgIndex == lastOutgoingIndex;

        final topSpacing = showTimeDivider
            ? 0.0
            : (sameAsPrev ? 2.5 : 10.0) +
                (msg.tapbacks.isNotEmpty ? 12.0 : 0.0);

        final quotedParent = widget.controller.messageById(msg.replyToMessageId);
        final replyCount = widget.controller.repliesFor(msg.id).length;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showTimeDivider)
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 10),
                child: Text(
                  _formatTranscriptDivider(msg.sentAt),
                  style: TextStyle(
                    fontSize: MessagesTypography.timestampSize,
                    fontWeight: FontWeight.w500,
                    color: hasCustomBg
                        ? Colors.white.withValues(alpha: 0.90)
                        : palette.secondaryText,
                    shadows: hasCustomBg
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
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              height: topSpacing,
            ),
            MessageBubbleRow(
              key: Key("message_row_${msg.id}"),
              message: msg,
              thread: thread,
              showTail: showTail,
              showSenderName: showSenderName,
              showSenderAvatar: showSenderAvatar,
              showDeliveryReceipt: showReceipt,
              replyCount: replyCount,
              isEditHistoryExpanded:
                  widget.controller.isEditHistoryExpanded(msg.id),
              isInvisibleInkRevealed:
                  widget.controller.isInvisibleInkRevealed(msg.id),
              isAudioPlaying:
                  widget.controller.playingAudioMessageId == msg.id,
              audioProgress:
                  widget.controller.playingAudioMessageId == msg.id
                      ? widget.controller.playingAudioProgress
                      : 0.0,
              timestampRevealFraction: _timestampRevealFraction,
              quotedParentMessage: quotedParent,
              animateEntrance: _newlySentMessageIds.contains(msg.id),
              onLongPress: () =>
                  widget.controller.openContextMenuForMessage(msg.id),
              onDoubleTap: () =>
                  widget.controller.openContextMenuForMessage(msg.id),
              onSwipeReply: () {
                widget.controller.startReplyTo(msg.id);
                _composerFocusNode.requestFocus();
              },
              onTapTapbackBadge: () =>
                  widget.controller.openTapbackSummary(msg.id),
              onTapReplyCount: () =>
                  widget.controller.openFocusedReplyThread(msg.id),
              onTapQuotedParent: () => widget.controller
                  .openFocusedReplyThread(msg.replyToMessageId ?? msg.id),
              onTapEditedBadge: () =>
                  widget.controller.toggleEditHistoryExpanded(msg.id),
              onRevealInvisibleInk: () =>
                  widget.controller.revealInvisibleInk(msg.id),
              onReplayScreenEffect: () =>
                  widget.controller.replayScreenEffect(msg.screenEffect),
              onTogglePollVote: (optionId) =>
                  widget.controller.togglePollVote(msg.id, optionId),
              onAddPollChoice: (choice) =>
                  widget.controller.addPollChoice(msg.id, choice),
              onToggleAudioPlay: () {
                if (msg.audio != null) {
                  widget.controller.toggleAudioPlayback(
                    msg.id,
                    msg.audio!.durationSeconds,
                  );
                }
              },
              onScrubAudio: (fraction) =>
                  widget.controller.scrubAudioPlayback(msg.id, fraction),
              onTapPhoto: (photo) => setState(() => _lightboxPhoto = photo),
              onEditScheduledMessage: () => _showScheduledMessageActions(msg),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFocusedReplyThreadOverlay({
    required BuildContext context,
    required MessagesPalette palette,
    required ConversationThread thread,
    required ChatMessage rootMessage,
    required double topSafe,
    required double bottomReserve,
    required Animation<double> animation,
  }) {
    final replies = widget.controller.repliesFor(rootMessage.id);
    final items = [rootMessage, ...replies];

    final header = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        height: 36,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              "${replies.length} ${replies.length == 1 ? "Reply" : "Replies"}",
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: palette.primaryText,
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                key: const Key("focused_thread_done"),
                onTap: widget.controller.closeFocusedReplyThread,
                child: LiquidGlassSurface(
                  height: 34,
                  borderRadius: BorderRadius.circular(17),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Center(
                    widthFactor: 1.0,
                    child: Text(
                      "Done",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: palette.sendButtonBlue,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final threadList = ListView.separated(
      padding: EdgeInsets.fromLTRB(0, 18, 0, bottomReserve),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, idx) {
        final msg = items[idx];
        return GestureDetector(
          onTap: () {},
          child: MessageBubbleRow(
            key: Key("focused_message_row_${msg.id}"),
            message: msg,
            thread: thread,
            showTail: true,
            showSenderName: thread.isGroup && msg.senderId != currentUserId,
            showSenderAvatar: thread.isGroup && msg.senderId != currentUserId,
            showDeliveryReceipt: false,
            replyCount: 0,
            isEditHistoryExpanded: false,
            isInvisibleInkRevealed: true,
            isAudioPlaying: false,
            audioProgress: 0,
            timestampRevealFraction: 0,
            animateEntrance: _newlySentMessageIds.contains(msg.id),
            onLongPress: () {},
            onDoubleTap: () {},
            onSwipeReply: () {},
            onTapTapbackBadge: () {},
            onTapReplyCount: () {},
            onTapEditedBadge: () {},
            onRevealInvisibleInk: () {},
            onReplayScreenEffect: () {},
            onTogglePollVote: (_) {},
            onAddPollChoice: (_) {},
            onToggleAudioPlay: () {},
            onScrubAudio: (_) {},
            onTapPhoto: (_) {},
            onEditScheduledMessage: () {},
          ),
        );
      },
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final rawT = animation.value.clamp(0.0, 1.0);
        final isReversing = animation.status == AnimationStatus.reverse;
        final curveT = isReversing
            ? Curves.easeInCubic.transform(rawT)
            : Curves.easeOutCubic.transform(rawT);
        final sigma = (18.0 * curveT).clamp(0.001, 18.0);

        return GestureDetector(
          key: const Key("focused_thread_backdrop"),
          behavior: HitTestBehavior.translucent,
          onTap: widget.controller.closeFocusedReplyThread,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: ColoredBox(
              color: palette.canvasBackground.withValues(
                alpha: (palette.isDark ? 0.72 : 0.78) * curveT,
              ),
              child: Column(
                children: [
                  SizedBox(height: topSafe + 12),
                  Opacity(
                    opacity: curveT,
                    child: Transform.translate(
                      offset: Offset(0, -10 * (1.0 - curveT)),
                      child: header,
                    ),
                  ),
                  Expanded(
                    child: Opacity(
                      opacity: curveT,
                      child: Transform.scale(
                        scale: 0.94 + 0.06 * curveT,
                        alignment: Alignment.topCenter,
                        child: threadList,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPhotoLightbox(
    PhotoAttachment photo,
    Animation<double> animation,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (context, _) {
        final t = curved.value.clamp(0.0, 1.0);
        final sigma = 20.0 * t;
        final cardScale = 0.88 + 0.12 * t;
        final content = Container(
          color: Colors.black.withValues(alpha: 0.78 * t),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: SafeArea(
            child: Column(
              children: [
                Opacity(
                  opacity: t,
                  child: Row(
                    children: [
                      const SizedBox(width: 36),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              photo.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                            Text(
                              photo.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.72),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        key: const Key("photo_lightbox_close"),
                        onTap: () => setState(() => _lightboxPhoto = null),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.22),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.26),
                              width: 0.8,
                            ),
                          ),
                          child: const Icon(
                            CupertinoIcons.xmark,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Opacity(
                  opacity: t,
                  child: Transform.scale(
                    scale: cardScale,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x66000000),
                            blurRadius: 32,
                            offset: Offset(0, 14),
                          ),
                        ],
                      ),
                      child: AspectRatio(
                        aspectRatio: photo.aspectRatio,
                        child: PhotoArtworkCard(
                          photo: photo,
                          borderRadius: 22,
                          showCaption: false,
                          showShadow: false,
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        );

        return GestureDetector(
          onTap: () => setState(() => _lightboxPhoto = null),
          child: sigma > 0.05
              ? BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                  child: content,
                )
              : content,
        );
      },
    );
  }

  String _formatTranscriptDivider(DateTime dt) {
    final now = DateTime.now();
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, "0");
    final period = dt.hour >= 12 ? "PM" : "AM";
    final isToday =
        dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final prefix = isToday ? "Today" : "Yesterday";
    return "$prefix $hour12:$minute $period";
  }

  String _formatFullScheduled(DateTime dt) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, "0");
    final period = dt.hour >= 12 ? "PM" : "AM";
    return "${dt.month}/${dt.day} at $hour12:$minute $period";
  }
}

/// Custom [ScrollController] that synchronously locks the transcript viewport
/// to `maxScrollExtent` during layout whenever the bottom formatting sheet is
/// sliding open, eliminating any 1-frame jump or overlap.
class _SheetTrackingScrollController extends ScrollController {
  var lockToBottom = false;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) {
    return _SheetTrackingScrollPosition(
      controller: this,
      physics: physics,
      context: context,
      initialPixels: initialScrollOffset,
      keepScrollOffset: keepScrollOffset,
      oldPosition: oldPosition,
      debugLabel: debugLabel,
    );
  }
}

class _SheetTrackingScrollPosition extends ScrollPositionWithSingleContext {
  _SheetTrackingScrollPosition({
    required this.controller,
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });

  final _SheetTrackingScrollController controller;

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    final accepted =
        super.applyContentDimensions(minScrollExtent, maxScrollExtent);
    if (controller.lockToBottom && (maxScrollExtent - pixels) > 0.5) {
      correctPixels(maxScrollExtent);
      return false;
    }
    return accepted;
  }
}

Widget _fadeScaleOverlay({
  required Animation<double> animation,
  required Widget child,
}) {
  return AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, builtChild) {
      final rawT = animation.value.clamp(0.0, 1.0);
      final curveT = animation.status == AnimationStatus.reverse
          ? Curves.easeInCubic.transform(rawT)
          : Curves.easeOutCubic.transform(rawT);
      return Opacity(
        opacity: curveT,
        child: Transform.scale(
          scale: 0.94 + 0.06 * curveT,
          child: builtChild,
        ),
      );
    },
  );
}

/// Keeps a modal overlay mounted through both its enter and exit animations so
/// iOS mode transitions never pop or jump abruptly.
class _AnimatedOverlayPresence extends StatefulWidget {
  const _AnimatedOverlayPresence({
    required this.enterDuration,
    required this.exitDuration,
    required this.builder,
  });

  final Duration enterDuration;
  final Duration exitDuration;
  final Widget Function(
    BuildContext context,
    Animation<double> animation,
  )? builder;

  @override
  State<_AnimatedOverlayPresence> createState() =>
      _AnimatedOverlayPresenceState();
}

class _AnimatedOverlayPresenceState extends State<_AnimatedOverlayPresence>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Widget Function(BuildContext context, Animation<double> animation)?
      _cachedBuilder;

  @override
  void initState() {
    super.initState();
    _cachedBuilder = widget.builder;
    _controller = AnimationController(
      vsync: this,
      duration: widget.enterDuration,
      reverseDuration: widget.exitDuration,
      value: widget.builder != null ? 1.0 : 0.0,
    )..addStatusListener((status) {
        if (status == AnimationStatus.dismissed &&
            widget.builder == null &&
            _cachedBuilder != null &&
            mounted) {
          setState(() {
            _cachedBuilder = null;
          });
        }
      });
  }

  @override
  void didUpdateWidget(covariant _AnimatedOverlayPresence oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (widget.builder != null) {
      _cachedBuilder = widget.builder;
      if (reduceMotion) {
        _controller.value = 1.0;
      } else if (oldWidget.builder == null ||
          _controller.status == AnimationStatus.reverse ||
          _controller.status == AnimationStatus.dismissed) {
        unawaited(_controller.forward());
      }
    } else if (_cachedBuilder != null) {
      if (reduceMotion) {
        _controller.value = 0.0;
        _cachedBuilder = null;
      } else {
        unawaited(_controller.reverse());
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeBuilder = widget.builder ?? _cachedBuilder;
    if (activeBuilder == null) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      ignoring: widget.builder == null,
      child: activeBuilder(context, _controller),
    );
  }
}
