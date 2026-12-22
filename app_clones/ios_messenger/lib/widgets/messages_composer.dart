import "dart:async";
import "dart:math" as math;

import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:ios_messenger/domain/messages_controller.dart";
import "package:ios_messenger/domain/messages_models.dart";
import "package:ios_messenger/editor/messages_attributions.dart";
import "package:ios_messenger/editor/messages_editor_engine.dart";
import "package:ios_messenger/theme/messages_theme.dart";
import "package:ios_messenger/widgets/animated_rich_message_text.dart";
import "package:ios_messenger/widgets/message_avatar.dart";
import "package:ios_messenger/widgets/photo_artwork.dart";
import "package:super_editor/super_editor.dart";

/// Floating iOS 26 Liquid Glass message composer powered by `SuperEditor` (`S01`–`S04`, `S08`, `S09`).
class MessagesComposerBar extends StatefulWidget {
  const MessagesComposerBar({
    super.key,
    required this.controller,
    required this.editor,
    required this.document,
    required this.composer,
    required this.focusNode,
    required this.onSend,
    required this.onLongPressSend,
    this.textEffectsSheetProgress,
    this.sendLaterSheetProgress,
  });

  final MessagesController controller;
  final Editor editor;
  final MutableDocument document;
  final MutableDocumentComposer composer;
  final FocusNode focusNode;
  final VoidCallback onSend;
  final VoidCallback onLongPressSend;
  final double? textEffectsSheetProgress;
  final double? sendLaterSheetProgress;

  @override
  State<MessagesComposerBar> createState() => _MessagesComposerBarState();
}

class _MessagesComposerBarState extends State<MessagesComposerBar> {
  // Audio recording timer state
  Timer? _recordTimer;
  var _recordTick = 0;
  var _recordSeconds = 0;
  final List<double> _recordedSamples = [];
  var _isRecordingAudio = false;
  List<PhotoAttachment> _cachedStagedPhotos = const [];
  late final SuperEditorIosControlsController _iosControlsController;
  late final SuperEditorAndroidControlsController _androidControlsController;

  @override
  void initState() {
    super.initState();
    _iosControlsController = SuperEditorIosControlsController(
      toolbarBuilder: (_, _, _) => const SizedBox.shrink(),
      magnifierBuilder: (_, _, _, _) => const SizedBox.shrink(),
    );
    _androidControlsController = SuperEditorAndroidControlsController(
      toolbarBuilder: (_, _, _) => const SizedBox.shrink(),
      magnifierBuilder: (_, _, _, _) => const SizedBox.shrink(),
    );
    widget.document.addListener(_onDocumentChanged);
    widget.composer.addListener(_onEditorChanged);
    widget.composer.selectionNotifier.addListener(_onEditorChanged);
    widget.composer.preferences.addListener(_onEditorChanged);
    widget.focusNode.addListener(_onEditorChanged);
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant MessagesComposerBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.document != widget.document) {
      oldWidget.document.removeListener(_onDocumentChanged);
      widget.document.addListener(_onDocumentChanged);
    }
    if (oldWidget.composer != widget.composer) {
      oldWidget.composer.removeListener(_onEditorChanged);
      oldWidget.composer.selectionNotifier.removeListener(_onEditorChanged);
      oldWidget.composer.preferences.removeListener(_onEditorChanged);
      widget.composer.addListener(_onEditorChanged);
      widget.composer.selectionNotifier.addListener(_onEditorChanged);
      widget.composer.preferences.addListener(_onEditorChanged);
    }
  }

  @override
  void dispose() {
    _stopAudioTimer();
    _iosControlsController.dispose();
    _androidControlsController.dispose();
    widget.document.removeListener(_onDocumentChanged);
    widget.composer.removeListener(_onEditorChanged);
    widget.composer.selectionNotifier.removeListener(_onEditorChanged);
    widget.composer.preferences.removeListener(_onEditorChanged);
    widget.focusNode.removeListener(_onEditorChanged);
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onDocumentChanged(DocumentChangeLog changeLog) {
    _onEditorChanged();
  }

  void _onEditorChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onControllerChanged() {
    if (widget.controller.activePanel == ActiveComposerPanel.audioRecorder &&
        !_isRecordingAudio) {
      _startAudioRecording();
    } else if (widget.controller.activePanel != ActiveComposerPanel.audioRecorder &&
        _isRecordingAudio) {
      _stopAudioTimer();
      _isRecordingAudio = false;
    }
    if (mounted) {
      setState(() {});
    }
  }

  void _startAudioRecording() {
    _stopAudioTimer();
    _isRecordingAudio = true;
    _recordTick = 0;
    _recordSeconds = 0;
    _recordedSamples
      ..clear()
      ..addAll(const [0.22, 0.36, 0.52, 0.38]);
    _recordTimer = Timer.periodic(const Duration(milliseconds: 66), (_) {
      _recordTick++;
      if (!mounted) {
        return;
      }
      setState(() {
        _recordSeconds = (_recordTick * 66) ~/ 1000;
        final t = _recordTick * 0.42;
        final speechEnvelope = 0.55 + 0.45 * math.sin(t * 0.65);
        final syllable = 0.5 + 0.5 * math.sin(t * 2.1 + math.cos(t * 0.9));
        final wave = (0.16 + 0.78 * speechEnvelope * (0.35 + 0.65 * syllable))
            .clamp(0.14, 0.96);
        _recordedSamples.add(wave);
        if (_recordedSamples.length > 26) {
          _recordedSamples.removeAt(0);
        }
      });
    });
  }

  void _stopAudioTimer() {
    _recordTimer?.cancel();
    _recordTimer = null;
  }

  void _sendRecordedAudio() {
    final samples = _recordedSamples.length < 16
        ? const [
            0.24, 0.42, 0.68, 0.85, 0.54, 0.32, 0.74, 0.92,
            0.66, 0.48, 0.30, 0.72, 0.88, 0.60, 0.38, 0.76,
            0.90, 0.58, 0.40, 0.64, 0.46, 0.28,
          ]
        : List<double>.from(_recordedSamples);
    final duration = math.max(3, _recordSeconds);
    final transcript = widget.controller.nextRecordedAudioTranscript ??
        "Voice memo (${duration}s)";
    _stopAudioTimer();
    _isRecordingAudio = false;
    widget.controller.sendMessage(
      text: AttributedText(),
      audio: AudioAttachment(
        id: "aud_${DateTime.now().millisecondsSinceEpoch}",
        durationSeconds: duration,
        waveformSamples: samples,
        transcript: transcript,
      ),
    );
  }

  bool get _hasText {
    for (var i = 0; i < widget.document.nodeCount; i++) {
      final node = widget.document.getNodeAt(i);
      if (node is TextNode && node.text.toPlainText().trim().isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  bool get _canSend => _hasText || widget.controller.stagedPhotos.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final palette = MessagesPalette.of(context);
    final thread = widget.controller.activeThread;
    final hasWallpaper = thread.backgroundStyle.hasArtwork;
    final isIMessage = thread.transport == MessageTransport.iMessage;
    final isInFocusedThread = widget.controller.focusedThreadRootMessageId != null;
    final replyingTo = isInFocusedThread
        ? null
        : widget.controller.messageById(widget.controller.replyingToMessageId);

    // Detect active @mention autocomplete in group chats (`S07`).
    final mentionQuery = thread.isGroup
        ? detectActiveMentionQuery(
            document: widget.document,
            composer: widget.composer,
          )
        : null;
    final mentionMatches = mentionQuery == null
        ? const <ChatParticipant>[]
        : thread.participants
            .where(
              (p) =>
                  !p.isMe &&
                  (p.shortName.toLowerCase().startsWith(mentionQuery.query.toLowerCase()) ||
                      p.fullName.toLowerCase().contains(mentionQuery.query.toLowerCase())),
            )
            .toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (mentionQuery != null && mentionMatches.isNotEmpty)
          _buildMentionSuggestionBar(palette, hasWallpaper, mentionQuery, mentionMatches),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.2),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: replyingTo == null
                ? const SizedBox.shrink(key: ValueKey("no_reply_banner"))
                : _buildReplyBanner(palette, hasWallpaper, replyingTo),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: (hasWallpaper || isInFocusedThread)
                ? null
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      palette.canvasBackground.withValues(alpha: 0.0),
                      palette.canvasBackground.withValues(alpha: 0.92),
                      palette.canvasBackground,
                    ],
                    stops: const [0.0, 0.38, 1.0],
                  ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Circular Liquid Glass `+` button (`S01`, `S04`)
                GestureDetector(
                  key: const Key("composer_plus_button"),
                  onTap: () => widget.controller.setActivePanel(ActiveComposerPanel.plusDrawer),
                  onLongPress: () => widget.controller.setActivePanel(ActiveComposerPanel.photoPicker),
                  child: LiquidGlassSurface(
                    width: 38,
                    height: 38,
                    borderRadius: BorderRadius.circular(19),
                    hasWallpaper: hasWallpaper,
                    tintColor: palette.composerGlassFill,
                    child: Center(
                      child: AnimatedRotation(
                        duration: const Duration(milliseconds: 180),
                        turns: widget.controller.activePanel == ActiveComposerPanel.plusDrawer
                            ? 0.125
                            : 0,
                        child: Icon(
                          CupertinoIcons.plus,
                          size: 21,
                          color: palette.primaryText,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Expanding Liquid Glass Composer Pill (`S01`–`S04`, `S07`, `S09`)
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (currentChild, previousChildren) {
                      return Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          ...previousChildren,
                          ?currentChild,
                        ],
                      );
                    },
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim),
                        child: child,
                      ),
                    ),
                    child: widget.controller.activePanel ==
                            ActiveComposerPanel.audioRecorder
                        ? KeyedSubtree(
                            key: const ValueKey("composer_audio_pill"),
                            child: _buildAudioRecorderPill(palette, hasWallpaper),
                          )
                        : KeyedSubtree(
                            key: const ValueKey("composer_text_pill"),
                            child: _buildTextComposerPill(
                              palette: palette,
                              hasWallpaper: hasWallpaper,
                              thread: thread,
                              isIMessage: isIMessage,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (widget.controller.activePanel == ActiveComposerPanel.textEffects ||
            (widget.textEffectsSheetProgress ?? 0.0) > 0.001)
          ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: (widget.textEffectsSheetProgress ?? 1.0).clamp(0.0, 1.0),
              child: TextFormattingAndEffectsSheet(
                palette: palette,
                editor: widget.editor,
                document: widget.document,
                composer: widget.composer,
                onClose: () =>
                    widget.controller.setActivePanel(ActiveComposerPanel.none),
              ),
            ),
          ),
        if (widget.controller.activePanel == ActiveComposerPanel.sendLaterPicker ||
            (widget.sendLaterSheetProgress ?? 0.0) > 0.001)
          ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: (widget.sendLaterSheetProgress ?? 1.0).clamp(0.0, 1.0),
              child: SendLaterPickerSheet(
                palette: palette,
                controller: widget.controller,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMentionSuggestionBar(
    MessagesPalette palette,
    bool hasWallpaper,
    ActiveMentionQuery query,
    List<ChatParticipant> matches,
  ) {
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.fromLTRB(58, 4, 12, 4),
        child: Row(
            children: [
              for (final p in matches) ...[
                GestureDetector(
                  key: Key("mention_suggestion_${p.id}"),
                  onTap: () {
                    insertMessagesMention(
                      editor: widget.editor,
                      composer: widget.composer,
                      query: query,
                      participantId: p.id,
                      displayName: p.shortName,
                    );
                  },
                  child: LiquidGlassSurface(
                    borderRadius: BorderRadius.circular(18),
                    hasWallpaper: hasWallpaper,
                    tintColor: palette.composerGlassFill,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ParticipantAvatar(participant: p, size: 22),
                        const SizedBox(width: 6),
                        Text(
                          p.fullName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: palette.primaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
      );
  }

  Widget _buildReplyBanner(
    MessagesPalette palette,
    bool hasWallpaper,
    ChatMessage target,
  ) {
    final sender = widget.controller.activeThread.participantById(target.senderId);
    final preview = target.text.toPlainText().trim().isNotEmpty
        ? target.text.toPlainText().trim()
        : (target.photos.isNotEmpty ? "Photo" : "Message");

    return Padding(
      key: ValueKey("composer_reply_banner_${target.id}"),
      padding: const EdgeInsets.fromLTRB(56, 0, 14, 6),
      child: LiquidGlassSurface(
        borderRadius: BorderRadius.circular(16),
        hasWallpaper: hasWallpaper,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          children: [
            Icon(CupertinoIcons.reply, size: 14, color: palette.actionLinkBlue),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                "Replying to ${sender?.shortName ?? "Message"}: $preview",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: palette.primaryText,
                ),
              ),
            ),
            GestureDetector(
              key: const Key("composer_reply_cancel"),
              onTap: widget.controller.cancelReply,
              child: Icon(
                CupertinoIcons.xmark_circle_fill,
                size: 18,
                color: palette.secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudioRecorderPill(MessagesPalette palette, bool hasWallpaper) {
    final pulse = 0.55 + 0.45 * math.sin(_recordTick * 0.48);
    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF453A), Color(0xFFE52D24)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF3B30).withValues(alpha: 0.30),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            key: const Key("audio_record_cancel"),
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.controller.setActivePanel(ActiveComposerPanel.none),
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.22),
              ),
              alignment: Alignment.center,
              child: const Icon(
                CupertinoIcons.xmark,
                size: 13.5,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: pulse),
              boxShadow: [
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.45 * pulse),
                  blurRadius: 5,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            "0:${_recordSeconds.toString().padLeft(2, "0")}",
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 24,
              width: double.infinity,
              child: CustomPaint(
                painter: _LiveRecorderWaveformPainter(
                  samples: List<double>.of(_recordedSamples),
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            key: const Key("audio_record_send"),
            behavior: HitTestBehavior.opaque,
            onTap: _sendRecordedAudio,
            child: Container(
              width: 34,
              height: 28,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Icon(
                CupertinoIcons.arrow_up,
                size: 16.5,
                color: palette.sendButtonBlue,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextComposerPill({
    required MessagesPalette palette,
    required bool hasWallpaper,
    required ConversationThread thread,
    required bool isIMessage,
  }) {
    final scheduledTime = widget.controller.scheduledSendTime;
    final stagedPhotos = widget.controller.stagedPhotos;
    final showTextEffectsButton = isIMessage &&
        (widget.focusNode.hasFocus ||
            _hasText ||
            widget.controller.activePanel == ActiveComposerPanel.textEffects);

    return LiquidGlassSurface(
      minHeight: 40,
      borderRadius: BorderRadius.circular(20),
      hasWallpaper: hasWallpaper,
      tintColor: palette.composerGlassFill,
      padding: const EdgeInsets.fromLTRB(14, 5, 6, 5),
      allowOverflow: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Send Later dashed blue strip inside composer (`S09`)
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: scheduledTime == null
                  ? const SizedBox.shrink(key: ValueKey("send_later_strip_none"))
                  : Padding(
                      key: const ValueKey("send_later_strip_active"),
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _buildSendLaterComposerStrip(palette, scheduledTime),
                    ),
            ),
          ),
          // Staged photo thumbnails with synchronized expand/collapse & remove buttons (`S08`)
          Builder(
            builder: (context) {
              if (stagedPhotos.isNotEmpty) {
                _cachedStagedPhotos = List<PhotoAttachment>.of(stagedPhotos);
              }
              final displayPhotos =
                  stagedPhotos.isNotEmpty ? stagedPhotos : _cachedStagedPhotos;
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(end: stagedPhotos.isNotEmpty ? 1.0 : 0.0),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                builder: (context, progress, child) {
                  if (progress <= 0.005 || displayPhotos.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return ClipRect(
                    child: Align(
                      alignment: Alignment.topLeft,
                      heightFactor: progress.clamp(0.0, 1.0),
                      child: Opacity(
                        opacity: progress.clamp(0.0, 1.0),
                        child: child,
                      ),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: SizedBox(
                    height: 68,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(top: 4, right: 8),
                      itemCount: displayPhotos.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final photo = displayPhotos[index];
                        return Stack(
                          key: ValueKey("staged_thumb_${photo.id}"),
                          clipBehavior: Clip.none,
                          children: [
                            PhotoArtworkCard(
                              photo: photo,
                              width: 60,
                              height: 60,
                              borderRadius: 12,
                              showCaption: false,
                              showShadow: false,
                            ),
                            Positioned(
                              top: -5,
                              right: -5,
                              child: GestureDetector(
                                key: Key("remove_staged_photo_${photo.id}"),
                                behavior: HitTestBehavior.opaque,
                                onTap: () => widget.controller
                                    .removeStagedPhoto(photo.id),
                                child: Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xD91C1C1E),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Icon(
                                    CupertinoIcons.xmark,
                                    size: 10.5,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: ConstrainedBox(
                  key: const Key("composer_input_box"),
                  constraints: const BoxConstraints(minHeight: 28, maxHeight: 120),
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    clipBehavior: Clip.none,
                    children: [
                      if (!_hasText)
                        IgnorePointer(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Text(
                              widget.controller.replyingToMessageId != null
                                  ? "Reply"
                                  : thread.transport.label,
                              style: TextStyle(
                                fontSize: MessagesTypography.bodySize,
                                height: MessagesTypography.bodyLineHeight,
                                color: palette.placeholderText,
                              ),
                            ),
                          ),
                        ),
                      SuperEditorAndroidControlsScope(
                        controller: _androidControlsController,
                        child: SuperEditorIosControlsScope(
                          controller: _iosControlsController,
                          child: CustomScrollView(
                            shrinkWrap: true,
                            clipBehavior: Clip.none,
                            slivers: [
                              SliverPadding(
                                padding: const EdgeInsets.symmetric(vertical: 3),
                                sliver: SuperEditor(
                                  key: const Key("messages_super_editor"),
                                  inputRole: "messages_composer",
                                  editor: widget.editor,
                                  focusNode: widget.focusNode,
                                  selectionPolicies: const SuperEditorSelectionPolicies(
                                    clearSelectionWhenEditorLosesFocus: false,
                                    clearSelectionWhenImeConnectionCloses: false,
                                  ),
                                  stylesheet: buildMessagesEditorStylesheet(
                                    palette,
                                    fontFamily:
                                        DefaultTextStyle.of(context).style.fontFamily,
                                    hideAnimatedEffectGlyphs:
                                        !MediaQuery.disableAnimationsOf(context),
                                  ),
                                  selectionStyle: SelectionStyles(
                                    selectionColor:
                                        palette.sendButtonBlue.withValues(alpha: 0.24),
                                  ),
                                  documentOverlayBuilders: [
                                    if (!MediaQuery.disableAnimationsOf(context))
                                      MessagesComposerTextEffectsLayerBuilder(
                                        palette: palette,
                                        baseStyle: TextStyle(
                                          fontFamily: DefaultTextStyle.of(context)
                                              .style
                                              .fontFamily,
                                          fontSize: MessagesTypography.bodySize,
                                          height: MessagesTypography.bodyLineHeight,
                                          color: palette.primaryText,
                                          fontFamilyFallback:
                                              MessagesTypography.fontFallback,
                                        ),
                                      ),
                                    SuperEditorIosHandlesDocumentLayerBuilder(
                                      handleColor: palette.caretBlue,
                                      caretWidth: 2.0,
                                      handleBallDiameter: 12.0,
                                    ),
                                    DefaultCaretOverlayBuilder(
                                      caretStyle: CaretStyle(
                                        color: palette.caretBlue,
                                        width: 2.0,
                                        borderRadius: BorderRadius.circular(1),
                                      ),
                                    ),
                                  ],
                                  keyboardActions: buildMessagesKeyboardActions(
                                    onSubmit: widget.onSend,
                                    onEscape: widget.controller.closePanels,
                                    allowRichFormatting: isIMessage,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (showTextEffectsButton) ...[
                const SizedBox(width: 4),
                GestureDetector(
                  key: const Key("composer_text_effects_button"),
                  onTap: () =>
                      widget.controller.setActivePanel(ActiveComposerPanel.textEffects),
                  child: Container(
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    decoration: BoxDecoration(
                      color: widget.controller.activePanel ==
                              ActiveComposerPanel.textEffects
                          ? palette.sendButtonBlue.withValues(alpha: 0.16)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: _TextEffectsButtonGlyph(
                      color: widget.controller.activePanel ==
                              ActiveComposerPanel.textEffects
                          ? palette.sendButtonBlue
                          : palette.secondaryText,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              // Trailing Send capsule (`S04`, `S09`) OR Audio/Mic icon (`S01`, `S07`)
              if (_canSend)
                GestureDetector(
                  key: const Key("composer_send_button"),
                  onTap: widget.onSend,
                  onLongPress: isIMessage ? widget.onLongPressSend : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    width: 40,
                    height: 28,
                    decoration: BoxDecoration(
                      color: scheduledTime != null
                          ? palette.sendLaterPillFill
                          : (isIMessage
                              ? palette.sendButtonBlue
                              : palette.sendButtonGreen),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      CupertinoIcons.arrow_up,
                      size: 17,
                      color: scheduledTime != null
                          ? palette.sendButtonBlue
                          : Colors.white,
                    ),
                  ),
                )
              else
                GestureDetector(
                  key: const Key("composer_audio_button"),
                  onTap: () =>
                      widget.controller.setActivePanel(ActiveComposerPanel.audioRecorder),
                  child: SizedBox(
                    width: 30,
                    height: 28,
                    child: Icon(
                      CupertinoIcons.mic,
                      size: 19,
                      color: palette.placeholderText,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSendLaterComposerStrip(MessagesPalette palette, DateTime time) {
    const weekdays = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
    const months = [
      "Jan", "Feb", "Mar", "Apr", "May", "Jun",
      "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
    ];
    final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final min = time.minute.toString().padLeft(2, "0");
    final ampm = time.hour >= 12 ? "PM" : "AM";
    final formatted =
        "${weekdays[time.weekday - 1]}, ${months[time.month - 1]} ${time.day} at $hour12:$min $ampm";

    return GestureDetector(
      key: const Key("composer_send_later_pill"),
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (widget.controller.activePanel == ActiveComposerPanel.sendLaterPicker) {
          widget.controller.closePanels();
        } else {
          widget.controller.setActivePanel(ActiveComposerPanel.sendLaterPicker);
        }
      },
      child: CustomPaint(
        painter: _DashedRRectPainter(
          color: palette.sendLaterDashedBorder,
          radius: 14,
          strokeWidth: 1.35,
          dashLength: 5.5,
          gapLength: 4.0,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: palette.isDark
                ? palette.sendLaterPillFill.withValues(alpha: 0.45)
                : palette.sendLaterPillFill.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(
                CupertinoIcons.clock_fill,
                size: 15,
                color: palette.sendButtonBlue,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        formatted,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: palette.sendButtonBlue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      CupertinoIcons.chevron_right,
                      size: 12,
                      color: palette.sendButtonBlue,
                    ),
                  ],
                ),
              ),
              GestureDetector(
                key: const Key("composer_clear_schedule"),
                behavior: HitTestBehavior.opaque,
                onTap: () => widget.controller.setScheduledSendTime(null),
                child: Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Icon(
                    CupertinoIcons.xmark,
                    size: 14.5,
                    color: palette.sendButtonBlue,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Official Apple iOS 26 Text Formatting & Text Effects sheet (`S04`):
/// Top row `B`, `I`, `U`, `S` formatting toggles + 2×4 live-animated pill grid
/// (`Big`, `Small`, `Shake`, `Nod`, `Explode`, `Ripple`, `Bloom`, `Jitter`).
class TextFormattingAndEffectsSheet extends StatelessWidget {
  const TextFormattingAndEffectsSheet({
    super.key,
    required this.palette,
    required this.editor,
    required this.document,
    required this.composer,
    required this.onClose,
  });

  final MessagesPalette palette;
  final Editor editor;
  final Document document;
  final MutableDocumentComposer composer;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final active = inspectActiveComposerAttributions(
      document: document,
      composer: composer,
    );
    final activeEffect = extractTextEffect(active);

    return Container(
      key: const Key("text_formatting_sheet"),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      decoration: BoxDecoration(
        color: palette.formattingSheetBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        border: Border(
          top: BorderSide(
            color: palette.isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.white.withValues(alpha: 0.55),
            width: 0.75,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top formatting toggle row: B, I, U, S (`S04`)
          Row(
            children: [
              _FormatToggleButton(
                key: const Key("format_bold_button"),
                label: "B",
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                isActive: active.contains(boldAttribution),
                palette: palette,
                onTap: () => toggleMessagesInlineStyle(
                  editor: editor,
                  composer: composer,
                  attribution: boldAttribution,
                ),
              ),
              _FormatToggleButton(
                key: const Key("format_italic_button"),
                label: "I",
                style: const TextStyle(
                  fontSize: 19,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w400,
                ),
                isActive: active.contains(italicsAttribution),
                palette: palette,
                onTap: () => toggleMessagesInlineStyle(
                  editor: editor,
                  composer: composer,
                  attribution: italicsAttribution,
                ),
              ),
              _FormatToggleButton(
                key: const Key("format_underline_button"),
                label: "U",
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w400,
                  decoration: TextDecoration.underline,
                  decorationThickness: 1.2,
                ),
                isActive: active.contains(underlineAttribution),
                palette: palette,
                onTap: () => toggleMessagesInlineStyle(
                  editor: editor,
                  composer: composer,
                  attribution: underlineAttribution,
                ),
              ),
              _FormatToggleButton(
                key: const Key("format_strike_button"),
                label: "S",
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w400,
                  decoration: TextDecoration.lineThrough,
                  decorationThickness: 1.2,
                ),
                isActive: active.contains(strikethroughAttribution),
                palette: palette,
                onTap: () => toggleMessagesInlineStyle(
                  editor: editor,
                  composer: composer,
                  attribution: strikethroughAttribution,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 2-column × 4-row grid of live-animated Text Effect pills (`S04`)
          for (int row = 0; row < 4; row++) ...[
            if (row > 0) const SizedBox(height: 10),
            Row(
              children: [
                for (int col = 0; col < 2; col++) ...[
                  if (col > 0) const SizedBox(width: 10),
                  Expanded(
                    child: _TextEffectCard(
                      effect: MessagesTextEffect.values[row * 2 + col],
                      isSelected:
                          activeEffect == MessagesTextEffect.values[row * 2 + col],
                      palette: palette,
                      onTap: () => applyMessagesTextEffect(
                        editor: editor,
                        composer: composer,
                        effect: MessagesTextEffect.values[row * 2 + col],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FormatToggleButton extends StatelessWidget {
  const _FormatToggleButton({
    super.key,
    required this.label,
    required this.style,
    required this.isActive,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final TextStyle style;
  final bool isActive;
  final MessagesPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 40,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: isActive ? palette.formattingActiveChip : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: style.copyWith(color: palette.primaryText),
          ),
        ),
      ),
    );
  }
}

class _TextEffectCard extends StatelessWidget {
  const _TextEffectCard({
    required this.effect,
    required this.isSelected,
    required this.palette,
    required this.onTap,
  });

  final MessagesTextEffect effect;
  final bool isSelected;
  final MessagesPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fontSize = switch (effect) {
      MessagesTextEffect.big => 31.0,
      MessagesTextEffect.small => 13.5,
      _ => 18.0,
    };
    final fontWeight = switch (effect) {
      MessagesTextEffect.big => FontWeight.w300,
      MessagesTextEffect.nod => FontWeight.w600,
      _ => FontWeight.w400,
    };

    return GestureDetector(
      key: Key("text_effect_${effect.name}"),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 48,
        decoration: BoxDecoration(
          color: isSelected
              ? palette.sendButtonBlue.withValues(alpha: 0.14)
              : palette.formattingCardFill,
          borderRadius: BorderRadius.circular(24),
          border: isSelected
              ? Border.all(color: palette.sendButtonBlue, width: 1.5)
              : null,
          boxShadow: isSelected
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: palette.isDark ? 0.18 : 0.045),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        alignment: Alignment.center,
        child: AnimatedEffectPreviewLabel(
          effect: effect,
          style: TextStyle(
            fontSize: fontSize,
            height: 1.0,
            color: isSelected ? palette.sendButtonBlue : palette.primaryText,
            fontWeight: fontWeight,
          ),
        ),
      ),
    );
  }
}

/// Crisp vector rendering of Apple's iOS 18/26 Text Effects icon (three motion lines + `A`).
class _TextEffectsButtonGlyph extends StatelessWidget {
  const _TextEffectsButtonGlyph({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              width: 7,
              height: 1.5,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 5.5,
              height: 1.5,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 7,
              height: 1.5,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ],
        ),
        const SizedBox(width: 2.5),
        Text(
          "A",
          style: TextStyle(
            fontSize: 15,
            height: 1.0,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// Official Apple iOS 26 docked **Send Later** Cupertino wheel date/time picker (`S09`),
/// sitting cleanly beneath the floating Liquid Glass composer bar so the dashed blue
/// schedule strip updates live as the user scrolls the date/time wheels.
class SendLaterPickerSheet extends StatefulWidget {
  const SendLaterPickerSheet({
    super.key,
    required this.palette,
    required this.controller,
  });

  final MessagesPalette palette;
  final MessagesController controller;

  @override
  State<SendLaterPickerSheet> createState() => _SendLaterPickerSheetState();
}

class _SendLaterPickerSheetState extends State<SendLaterPickerSheet> {
  late DateTime _initialDateTime;
  late DateTime _minimumDate;
  late DateTime _maximumDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _minimumDate = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    _maximumDate = _minimumDate.add(const Duration(days: 14));
    final staged = widget.controller.scheduledSendTime;
    final defaultTime = DateTime(now.year, now.month, now.day + 1, 9, 0);
    _initialDateTime = (staged != null && !staged.isBefore(_minimumDate))
        ? staged
        : defaultTime;
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    return Container(
      key: const Key("send_later_picker_sheet"),
      color: palette.canvasBackground,
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
      child: Container(
        height: 196,
        decoration: BoxDecoration(
          color: palette.isDark
              ? const Color(0xFF1C1C1E)
              : const Color(0xFFF6F6F8),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: palette.isDark
                ? Colors.white.withValues(alpha: 0.08)
                : const Color(0x0D000000),
            width: 0.8,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: CupertinoTheme(
          data: CupertinoThemeData(
            brightness: palette.isDark ? Brightness.dark : Brightness.light,
            textTheme: CupertinoTextThemeData(
              dateTimePickerTextStyle: TextStyle(
                fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                fontSize: 19,
                color: palette.primaryText,
              ),
            ),
          ),
          child: CupertinoDatePicker(
            key: const Key("send_later_date_picker"),
            mode: CupertinoDatePickerMode.dateAndTime,
            initialDateTime: _initialDateTime,
            minimumDate: _minimumDate,
            maximumDate: _maximumDate,
            onDateTimeChanged: widget.controller.setScheduledSendTime,
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({
    required this.color,
    required this.radius,
    this.strokeWidth = 1.35,
    this.dashLength = 5.5,
    this.gapLength = 4.0,
  });

  final Color color;
  final double radius;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth * 0.5),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.radius != radius ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.dashLength != dashLength ||
      oldDelegate.gapLength != gapLength;
}

/// Paints right-aligned scrolling white waveform bars inside the live iOS 26
/// audio recording capsule (`S07`) with a soft fade on the left edge.
class _LiveRecorderWaveformPainter extends CustomPainter {
  const _LiveRecorderWaveformPainter({
    required this.samples,
    required this.color,
  });

  final List<double> samples;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (samples.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }

    const barWidth = 2.6;
    const gap = 3.0;
    const stride = barWidth + gap;
    final maxBars = (size.width / stride).floor().clamp(1, 48);
    final visible = samples.length > maxBars
        ? samples.sublist(samples.length - maxBars)
        : samples;

    final centerY = size.height / 2;
    const minH = 4.5;
    final maxH = size.height - 2.0;

    for (var i = 0; i < visible.length; i++) {
      final amp = visible[i].clamp(0.12, 1.0);
      final h = minH + amp * (maxH - minH);
      final distFromRight = visible.length - 1 - i;
      final x = size.width - barWidth - distFromRight * stride;
      if (x < 0) {
        continue;
      }
      final leftFade = (x / 20.0).clamp(0.28, 1.0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, centerY - h / 2, barWidth, h),
          const Radius.circular(1.5),
        ),
        Paint()..color = color.withValues(alpha: 0.94 * leftFade),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LiveRecorderWaveformPainter oldDelegate) => true;
}
