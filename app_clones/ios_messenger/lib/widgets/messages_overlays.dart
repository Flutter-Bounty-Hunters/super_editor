import "dart:async";
import "dart:math" as math;
import "dart:ui";

import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:ios_messenger/domain/messages_controller.dart";
import "package:ios_messenger/domain/messages_models.dart";
import "package:ios_messenger/domain/messages_seed_data.dart";
import "package:ios_messenger/editor/messages_attributions.dart";
import "package:ios_messenger/editor/messages_editor_engine.dart";
import "package:ios_messenger/theme/messages_theme.dart";
import "package:ios_messenger/widgets/message_avatar.dart";
import "package:ios_messenger/widgets/message_bubble.dart";
import "package:ios_messenger/widgets/photo_artwork.dart";
import "package:super_editor/super_editor.dart";

/// Long-press / double-tap blurred focus overlay showing the scrollable Liquid Glass
/// Tapback pill (6 gradient classic Tapbacks + recent emojis + `☺` picker) and the
/// vertical Liquid Glass context menu (`Reply`, `Attach Sticker`, `Copy`, `Select`,
/// `Edit`, `Undo Send`, `Delete`, `S06`).
class MessageContextMenuOverlay extends StatefulWidget {
  const MessageContextMenuOverlay({
    super.key,
    required this.message,
    required this.controller,
    this.animation = kAlwaysCompleteAnimation,
  });

  final ChatMessage message;
  final MessagesController controller;
  final Animation<double> animation;

  @override
  State<MessageContextMenuOverlay> createState() =>
      _MessageContextMenuOverlayState();
}

class _MessageContextMenuOverlayState extends State<MessageContextMenuOverlay> {
  static const _quickEmojis = ["😂", "❤️", "🔥", "🎉", "🙌", "😮", "🥳", "🤯", "💯", "🙏", "🌻", "✨"];

  var _showFullEmojiGrid = false;
  var _showStickerPickerForAttach = false;

  @override
  Widget build(BuildContext context) {
    final palette = MessagesPalette.of(context);
    final msg = widget.message;
    final thread = widget.controller.activeThread;
    final now = DateTime.now();
    final canEdit = msg.canEdit(now, currentUserId, thread.transport);
    final canUndo = msg.canUndoSend(now, currentUserId, thread.transport);

    final myReaction = msg.tapbacks
        .where((r) => r.senderId == currentUserId)
        .cast<TapbackReaction?>()
        .firstWhere((_) => true, orElse: () => null);

    final popoverTint = palette.isDark
        ? const Color(0xE0262629)
        : const Color(0xF2FFFFFF);
    final popoverRim = palette.isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.white.withValues(alpha: 0.92);

    final tapbackPill = Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: LiquidGlassSurface(
            height: 54,
            borderRadius: BorderRadius.circular(27),
            tintColor: popoverTint,
            borderColor: popoverRim,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final kind in const [
                    TapbackKind.love,
                    TapbackKind.like,
                    TapbackKind.dislike,
                    TapbackKind.laugh,
                    TapbackKind.emphasis,
                    TapbackKind.question,
                  ])
                    _TapbackBarItem(
                      key: Key("tapback_option_${kind.name}"),
                      isSelected: myReaction?.kind == kind,
                      palette: palette,
                      onTap: () => widget.controller.toggleTapback(
                        messageId: msg.id,
                        kind: kind,
                      ),
                      child: _buildClassicTapbackIcon(
                        kind,
                        isSelected: myReaction?.kind == kind,
                      ),
                    ),
                  for (final emoji in const ["😂", "🔥", "🎉"])
                    _TapbackBarItem(
                      key: Key("tapback_recent_emoji_$emoji"),
                      isSelected: myReaction?.kind == TapbackKind.emoji &&
                          myReaction?.customEmoji == emoji,
                      palette: palette,
                      onTap: () => widget.controller.toggleTapback(
                        messageId: msg.id,
                        kind: TapbackKind.emoji,
                        customEmoji: emoji,
                      ),
                      child: Text(
                        emoji,
                        style: const TextStyle(
                          fontSize: 22,
                          fontFamilyFallback: MessagesTypography.fontFallback,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        // Circular thought-bubble smiley picker button (`S06`, `S07`), kept
        // strictly within the Stack's hit-test bounds so taps always register.
        Positioned(
          right: 14,
          bottom: 0,
          child: GestureDetector(
            key: const Key("tapback_more_emoji_button"),
            onTap: () => setState(() {
              _showFullEmojiGrid = !_showFullEmojiGrid;
              _showStickerPickerForAttach = false;
            }),
            child: LiquidGlassSurface(
              width: 34,
              height: 34,
              borderRadius: BorderRadius.circular(17),
              tintColor: _showFullEmojiGrid
                  ? palette.sendButtonBlue
                  : popoverTint,
              borderColor: popoverRim,
              child: Icon(
                CupertinoIcons.smiley,
                size: 19,
                color: _showFullEmojiGrid
                    ? Colors.white
                    : palette.secondaryText,
              ),
            ),
          ),
        ),
      ],
    );

    final previewBubble = Container(
      constraints: const BoxConstraints(maxWidth: 290),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      decoration: BoxDecoration(
        color: msg.senderId == currentUserId
            ? (thread.transport.isBlue
                ? palette.outgoingIMessageBottom
                : palette.outgoingGreenBubble)
            : palette.incomingBubbleFill,
        borderRadius: BorderRadius.circular(19),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Text(
        msg.text.toPlainText().trim().isNotEmpty
            ? msg.text.toPlainText().trim()
            : (msg.photos.isNotEmpty
                ? "Photo Attachment"
                : (msg.audio != null ? "Audio Message" : "Message")),
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 16.5,
          color: msg.senderId == currentUserId
              ? Colors.white
              : palette.primaryText,
          fontFamilyFallback: MessagesTypography.fontFallback,
        ),
      ),
    );

    final actionCardContent = _showFullEmojiGrid
        ? LiquidGlassSurface(
            key: const ValueKey("emoji_grid_card"),
            width: 244,
            borderRadius: BorderRadius.circular(22),
            tintColor: popoverTint,
            borderColor: popoverRim,
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                for (final e in _quickEmojis)
                  GestureDetector(
                    key: Key("tapback_quick_emoji_$e"),
                    onTap: () => widget.controller.toggleTapback(
                      messageId: msg.id,
                      kind: TapbackKind.emoji,
                      customEmoji: e,
                    ),
                    child: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      child: Text(
                        e,
                        style: const TextStyle(
                          fontSize: 27,
                          fontFamilyFallback: MessagesTypography.fontFallback,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          )
        : _showStickerPickerForAttach
            ? LiquidGlassSurface(
                key: const ValueKey("sticker_picker_card"),
                borderRadius: BorderRadius.circular(22),
                tintColor: popoverTint,
                borderColor: popoverRim,
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final sticker in sampleStickerLibrary)
                      GestureDetector(
                        onTap: () => widget.controller
                            .attachStickerToMessage(msg.id, sticker),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: sticker.backgroundColor,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            sticker.emoji,
                            style: const TextStyle(
                              fontSize: 26,
                              fontFamilyFallback:
                                  MessagesTypography.fontFallback,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              )
            : LiquidGlassSurface(
                width: 240,
                borderRadius: BorderRadius.circular(24),
                tintColor: popoverTint,
                borderColor: popoverRim,
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ContextMenuActionRow(
                      key: const Key("context_action_reply"),
                      icon: CupertinoIcons.reply,
                      label: "Reply",
                      palette: palette,
                      onTap: () => widget.controller.startReplyTo(msg.id),
                    ),
                    if (canEdit)
                      _ContextMenuActionRow(
                        key: const Key("context_action_edit"),
                        icon: CupertinoIcons.pencil,
                        label: "Edit",
                        palette: palette,
                        onTap: () => widget.controller.startInlineEdit(msg.id),
                      ),
                    if (canUndo)
                      _ContextMenuActionRow(
                        key: const Key("context_action_undo_send"),
                        icon: CupertinoIcons.arrow_uturn_left,
                        label: "Undo Send",
                        palette: palette,
                        onTap: () => widget.controller.undoSendMessage(msg.id),
                      ),
                    _ContextMenuActionRow(
                      icon: CupertinoIcons.smiley,
                      label: "Attach Sticker",
                      palette: palette,
                      onTap: () =>
                          setState(() => _showStickerPickerForAttach = true),
                    ),
                    Divider(
                      height: 10,
                      thickness: 0.6,
                      indent: 18,
                      endIndent: 18,
                      color: palette.separatorColor,
                    ),
                    if (msg.text.toPlainText().trim().isNotEmpty) ...[
                      _ContextMenuActionRow(
                        key: const Key("context_action_copy"),
                        icon: CupertinoIcons.doc_on_doc,
                        label: "Copy",
                        palette: palette,
                        onTap: () {
                          unawaited(
                            Clipboard.setData(
                              ClipboardData(text: msg.text.toPlainText()),
                            ),
                          );
                          widget.controller.closeContextMenu();
                        },
                      ),
                      _ContextMenuActionRow(
                        key: const Key("context_action_select"),
                        icon: CupertinoIcons.selection_pin_in_out,
                        label: "Select",
                        palette: palette,
                        onTap: () =>
                            widget.controller.openPartialTextSelection(msg.id),
                      ),
                    ],
                    _ContextMenuActionRow(
                      key: const Key("context_action_delete"),
                      icon: CupertinoIcons.trash,
                      label: "Delete",
                      palette: palette,
                      isDestructive: true,
                      onTap: () => widget.controller.deleteMessage(msg.id),
                    ),
                  ],
                ),
              );

    final actionCard = AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(anim),
            alignment: Alignment.topCenter,
            child: child,
          ),
        ),
        child: actionCardContent,
      ),
    );

    return AnimatedBuilder(
      animation: widget.animation,
      builder: (context, _) {
        final rawT = widget.animation.value.clamp(0.0, 1.0);
        final isReversing =
            widget.animation.status == AnimationStatus.reverse;
        final fadeT = isReversing
            ? Curves.easeInCubic.transform(rawT)
            : Curves.easeOutCubic.transform(rawT);
        final springT = isReversing
            ? Curves.easeInCubic.transform(rawT)
            : Curves.easeOutBack.transform(rawT);
        final sigma = (20.0 * fadeT).clamp(0.001, 20.0);
        final bubbleOpacity = (rawT * 2.2).clamp(0.0, 1.0);

        return GestureDetector(
          key: const Key("context_menu_backdrop"),
          onTap: widget.controller.closeContextMenu,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: Container(
              color: palette.isDark
                  ? Colors.black.withValues(alpha: 0.44 * fadeT)
                  : Colors.white.withValues(alpha: 0.34 * fadeT),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GestureDetector(
                onTap: () {},
                child: SingleChildScrollView(
                  clipBehavior: Clip.none,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Floating Liquid Glass Tapback Pill (`S06`, `S07`)
                      Opacity(
                        opacity: fadeT,
                        child: Transform.translate(
                          offset: Offset(0, 18 * (1.0 - fadeT)),
                          child: Transform.scale(
                            scale: 0.86 + 0.14 * springT,
                            alignment: Alignment.bottomCenter,
                            child: tapbackPill,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Lifted preview bubble
                      Opacity(
                        opacity: bubbleOpacity,
                        child: Transform.scale(
                          scale: 0.92 + 0.08 * springT,
                          child: previewBubble,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Vertical Liquid Glass Context Menu (`S06`)
                      Opacity(
                        opacity: fadeT,
                        child: Transform.translate(
                          offset: Offset(0, -18 * (1.0 - fadeT)),
                          child: Transform.scale(
                            scale: 0.88 + 0.12 * springT,
                            alignment: Alignment.topCenter,
                            child: actionCard,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildClassicTapbackIcon(TapbackKind kind, {required bool isSelected}) {
    final color = isSelected ? Colors.white : kind.tintColor;
    return switch (kind) {
      TapbackKind.love => Icon(
          CupertinoIcons.heart_fill,
          size: 21,
          color: color,
        ),
      TapbackKind.like => Icon(
          CupertinoIcons.hand_thumbsup_fill,
          size: 20,
          color: color,
        ),
      TapbackKind.dislike => Icon(
          CupertinoIcons.hand_thumbsdown_fill,
          size: 20,
          color: color,
        ),
      TapbackKind.laugh => Text(
          "HA\nHA",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10.5,
            height: 0.92,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      _ => Text(
          kind.defaultGlyph,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
    };
  }
}

class _TapbackBarItem extends StatelessWidget {
  const _TapbackBarItem({
    super.key,
    required this.isSelected,
    required this.palette,
    required this.onTap,
    required this.child,
  });

  final bool isSelected;
  final MessagesPalette palette;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected ? palette.sendButtonBlue : Colors.transparent,
        ),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

class _ContextMenuActionRow extends StatelessWidget {
  const _ContextMenuActionRow({
    super.key,
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final MessagesPalette palette;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? palette.destructiveRed : palette.primaryText;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        child: Row(
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tapback reactor summary Liquid Glass card (`S07`).
class TapbackSummaryPopover extends StatelessWidget {
  const TapbackSummaryPopover({
    super.key,
    required this.message,
    required this.thread,
    required this.onClose,
    this.animation = kAlwaysCompleteAnimation,
  });

  final ChatMessage message;
  final ConversationThread thread;
  final VoidCallback onClose;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final palette = MessagesPalette.of(context);
    final grouped = <String, List<TapbackReaction>>{};
    for (final r in message.tapbacks) {
      grouped.putIfAbsent(r.displayKey, () => []).add(r);
    }

    final cardTint = palette.isDark
        ? const Color(0xE6262629)
        : const Color(0xF2FFFFFF);
    final cardRim = palette.isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.white.withValues(alpha: 0.95);
    final pillColor = palette.isDark ? const Color(0xFF2C2C2E) : Colors.white;
    final avatarRing = palette.isDark ? const Color(0xFF262629) : Colors.white;

    final card = LiquidGlassSurface(
      borderRadius: BorderRadius.circular(26),
      tintColor: cardTint,
      borderColor: cardRim,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      child: Wrap(
        spacing: 28,
        runSpacing: 16,
        alignment: WrapAlignment.center,
        children: [
          for (final entry in grouped.entries)
            _buildReactionGroup(
              entry.value,
              palette: palette,
              pillColor: pillColor,
              avatarRing: avatarRing,
            ),
        ],
      ),
    );

    return AnimatedBuilder(
      animation: animation,
      child: card,
      builder: (context, builtCard) {
        final rawT = animation.value.clamp(0.0, 1.0);
        final isReversing = animation.status == AnimationStatus.reverse;
        final fadeT = isReversing
            ? Curves.easeInCubic.transform(rawT)
            : Curves.easeOutCubic.transform(rawT);
        final springT = isReversing
            ? Curves.easeInCubic.transform(rawT)
            : Curves.easeOutBack.transform(rawT);
        final sigma = (14.0 * fadeT).clamp(0.001, 14.0);

        return GestureDetector(
          key: const Key("tapback_summary_backdrop"),
          onTap: onClose,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: Container(
              color: palette.isDark
                  ? Colors.black.withValues(alpha: 0.36 * fadeT)
                  : Colors.white.withValues(alpha: 0.28 * fadeT),
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: 52, left: 24, right: 24),
              child: GestureDetector(
                onTap: () {},
                child: Opacity(
                  opacity: fadeT,
                  child: Transform.translate(
                    offset: Offset(0, -14 * (1.0 - fadeT)),
                    child: Transform.scale(
                      scale: 0.88 + 0.12 * springT,
                      alignment: Alignment.topCenter,
                      child: builtCard,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildReactionGroup(
    List<TapbackReaction> reactions, {
    required MessagesPalette palette,
    required Color pillColor,
    required Color avatarRing,
  }) {
    final first = reactions.first;
    final participants = <ChatParticipant>[
      for (final r in reactions)
        if (thread.participantById(r.senderId) != null)
          thread.participantById(r.senderId)!,
    ];

    const avatarSize = 30.0;
    const ringPad = 1.5;
    const totalAvatarSize = avatarSize + ringPad * 2;
    const overlapStride = 22.0;
    final stackWidth = participants.isEmpty
        ? totalAvatarSize
        : totalAvatarSize + (participants.length - 1) * overlapStride;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Thought-bubble reaction circle (`S07`)
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: pillColor,
            boxShadow: const [
              BoxShadow(
                color: Color(0x18000000),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: switch (first.kind) {
            TapbackKind.love => Icon(
                CupertinoIcons.heart_fill,
                size: 22,
                color: first.kind.tintColor,
              ),
            TapbackKind.like => Icon(
                CupertinoIcons.hand_thumbsup_fill,
                size: 21,
                color: first.kind.tintColor,
              ),
            TapbackKind.dislike => Icon(
                CupertinoIcons.hand_thumbsdown_fill,
                size: 21,
                color: first.kind.tintColor,
              ),
            TapbackKind.laugh => Text(
                "HA\nHA",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 0.92,
                  fontWeight: FontWeight.w900,
                  color: first.kind.tintColor,
                ),
              ),
            _ => Text(
                first.kind == TapbackKind.emoji
                    ? (first.customEmoji ?? "❤️")
                    : first.kind.defaultGlyph,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: first.kind == TapbackKind.emoji ? 24 : 21,
                  fontWeight: FontWeight.w900,
                  color: first.kind.tintColor,
                  fontFamilyFallback: MessagesTypography.fontFallback,
                ),
              ),
          },
        ),
        const SizedBox(height: 4),
        // Tiny downward thought-bubble dot (`S07`)
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: pillColor,
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 3,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        // Overlapping circular reactor avatars (`S07`)
        SizedBox(
          width: stackWidth,
          height: totalAvatarSize,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              for (var i = 0; i < participants.length; i++)
                Positioned(
                  left: i * overlapStride,
                  child: Container(
                    padding: const EdgeInsets.all(ringPad),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: avatarRing,
                    ),
                    child: ParticipantAvatar(
                      participant: participants[i],
                      size: avatarSize,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Inline Message Editor overlay powered by a real `SuperEditor` flanked by
/// circular Liquid Glass `×` cancel and blue `✓` confirm buttons (`S08`).
class InlineMessageEditorOverlay extends StatefulWidget {
  const InlineMessageEditorOverlay({
    super.key,
    required this.message,
    required this.onCancel,
    required this.onConfirm,
    this.animation = kAlwaysCompleteAnimation,
  });

  final ChatMessage message;
  final VoidCallback onCancel;
  final void Function(AttributedText updatedText) onConfirm;
  final Animation<double> animation;

  @override
  State<InlineMessageEditorOverlay> createState() =>
      _InlineMessageEditorOverlayState();
}

class _InlineMessageEditorOverlayState extends State<InlineMessageEditorOverlay> {
  late final MutableDocument _doc;
  late final MutableDocumentComposer _composer;
  late final Editor _editor;
  late final FocusNode _focusNode;
  late final SuperEditorIosControlsController _iosControlsController;
  late final SuperEditorAndroidControlsController _androidControlsController;

  @override
  void initState() {
    super.initState();
    final nodes = buildParagraphNodesFromAttributedText(widget.message.text);
    _doc = MutableDocument(nodes: nodes);
    final lastNode = _doc.last as TextNode;
    _composer = MutableDocumentComposer(
      initialSelection: DocumentSelection.collapsed(
        position: DocumentPosition(
          nodeId: lastNode.id,
          nodePosition: TextNodePosition(offset: lastNode.text.length),
        ),
      ),
    );
    _editor = createDefaultDocumentEditor(document: _doc, composer: _composer);
    _focusNode = FocusNode();
    _iosControlsController = SuperEditorIosControlsController(
      toolbarBuilder: (_, _, _) => const SizedBox.shrink(),
      magnifierBuilder: (_, _, _, _) => const SizedBox.shrink(),
    );
    _androidControlsController = SuperEditorAndroidControlsController(
      toolbarBuilder: (_, _, _) => const SizedBox.shrink(),
      magnifierBuilder: (_, _, _, _) => const SizedBox.shrink(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _iosControlsController.dispose();
    _androidControlsController.dispose();
    _focusNode.dispose();
    _composer.dispose();
    _doc.dispose();
    super.dispose();
  }

  void _commit() {
    widget.onConfirm(extractComposerAttributedText(_doc));
  }

  @override
  Widget build(BuildContext context) {
    final palette = MessagesPalette.of(context);

    final cancelButton = GestureDetector(
      key: const Key("inline_edit_cancel"),
      onTap: widget.onCancel,
      child: LiquidGlassSurface(
        width: 40,
        height: 40,
        borderRadius: BorderRadius.circular(20),
        tintColor: palette.isDark
            ? const Color(0xE0262629)
            : const Color(0xF5FFFFFF),
        child: Icon(
          CupertinoIcons.xmark,
          size: 18,
          color: palette.primaryText,
        ),
      ),
    );

    final editorBubble = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: palette.isDark ? const Color(0xFF262629) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: palette.isDark
              ? Colors.white.withValues(alpha: 0.14)
              : Colors.black.withValues(alpha: 0.06),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: palette.isDark ? 0.36 : 0.12,
            ),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: 26,
          maxHeight: 160,
        ),
        child: SuperEditorAndroidControlsScope(
          controller: _androidControlsController,
          child: SuperEditorIosControlsScope(
            controller: _iosControlsController,
            child: CustomScrollView(
              shrinkWrap: true,
              clipBehavior: Clip.none,
              slivers: [
                SuperEditor(
                  key: const Key("inline_edit_super_editor"),
                  inputRole: "messages_inline_edit",
                  editor: _editor,
                  focusNode: _focusNode,
                  selectionPolicies: const SuperEditorSelectionPolicies(
                    clearSelectionWhenEditorLosesFocus: false,
                    clearSelectionWhenImeConnectionCloses: false,
                  ),
                  stylesheet: buildMessagesEditorStylesheet(
                    palette,
                    isInlineEdit: true,
                    fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                  ),
                  selectionStyle: SelectionStyles(
                    selectionColor: palette.sendButtonBlue.withValues(alpha: 0.24),
                  ),
                  documentOverlayBuilders: [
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
                    onSubmit: _commit,
                    onEscape: widget.onCancel,
                    allowRichFormatting: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final confirmButton = GestureDetector(
      key: const Key("inline_edit_confirm"),
      onTap: _commit,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: palette.sendButtonBlue,
          boxShadow: const [
            BoxShadow(
              color: Color(0x330088FF),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: const Icon(
          CupertinoIcons.checkmark,
          size: 20,
          color: Colors.white,
        ),
      ),
    );

    return AnimatedBuilder(
      animation: widget.animation,
      builder: (context, _) {
        final rawT = widget.animation.value.clamp(0.0, 1.0);
        final isReversing =
            widget.animation.status == AnimationStatus.reverse;
        final fadeT = isReversing
            ? Curves.easeInCubic.transform(rawT)
            : Curves.easeOutCubic.transform(rawT);
        final springT = isReversing
            ? Curves.easeInCubic.transform(rawT)
            : Curves.easeOutBack.transform(rawT);
        final sigma = (18.0 * fadeT).clamp(0.001, 18.0);
        final bubbleOpacity = (rawT * 1.8).clamp(0.0, 1.0);

        return GestureDetector(
          onTap: widget.onCancel,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: Container(
              color: palette.isDark
                  ? Colors.black.withValues(alpha: 0.52 * fadeT)
                  : Colors.white.withValues(alpha: 0.68 * fadeT),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: GestureDetector(
                onTap: () {},
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Opacity(
                      opacity: fadeT,
                      child: Transform.translate(
                        offset: Offset(18 * (1.0 - fadeT), 0),
                        child: Transform.scale(
                          scale: 0.72 + 0.28 * springT,
                          child: cancelButton,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Opacity(
                        opacity: bubbleOpacity,
                        child: Transform.translate(
                          offset: Offset(0, 10 * (1.0 - fadeT)),
                          child: Transform.scale(
                            scale: 0.90 + 0.10 * springT,
                            child: editorBubble,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Opacity(
                      opacity: fadeT,
                      child: Transform.translate(
                        offset: Offset(-18 * (1.0 - fadeT), 0),
                        child: Transform.scale(
                          scale: 0.72 + 0.28 * springT,
                          child: confirmButton,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Official iOS 26 `Send with effect` frosted full-screen Liquid Glass overlay (`S05`).
class SendWithEffectOverlay extends StatefulWidget {
  const SendWithEffectOverlay({
    super.key,
    required this.previewText,
    required this.onClose,
    required this.onSendWithEffect,
    this.animation = kAlwaysCompleteAnimation,
  });

  final String previewText;
  final VoidCallback onClose;
  final void Function(BubbleEffect bubbleEffect, ScreenEffect screenEffect)
      onSendWithEffect;
  final Animation<double> animation;

  @override
  State<SendWithEffectOverlay> createState() => _SendWithEffectOverlayState();
}

class _SendWithEffectOverlayState extends State<SendWithEffectOverlay>
    with TickerProviderStateMixin {
  static const List<BubbleEffect> _bubbleOptions = [
    BubbleEffect.slam,
    BubbleEffect.loud,
    BubbleEffect.gentle,
    BubbleEffect.invisibleInk,
  ];

  static const List<ScreenEffect> _screenOptions = [
    ScreenEffect.balloons,
    ScreenEffect.confetti,
    ScreenEffect.fireworks,
    ScreenEffect.lasers,
    ScreenEffect.love,
    ScreenEffect.spotlight,
    ScreenEffect.echo,
    ScreenEffect.celebration,
  ];

  var _isScreenTab = false;
  BubbleEffect _selectedBubble = BubbleEffect.slam;
  ScreenEffect _selectedScreen = ScreenEffect.balloons;
  late final AnimationController _previewController;
  late final AnimationController _screenPreviewController;
  late String _cachedPreviewText;

  @override
  void initState() {
    super.initState();
    _cachedPreviewText = widget.previewText.trim();
    _previewController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    unawaited(_previewController.forward());
    _screenPreviewController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didUpdateWidget(covariant SendWithEffectOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    final trimmed = widget.previewText.trim();
    if (trimmed.isNotEmpty) {
      _cachedPreviewText = trimmed;
    }
  }

  @override
  void dispose() {
    _previewController.dispose();
    _screenPreviewController.dispose();
    super.dispose();
  }

  void _selectBubbleEffect(BubbleEffect effect) {
    setState(() => _selectedBubble = effect);
    _previewController.reset();
    unawaited(_previewController.forward());
  }

  void _selectScreenEffect(ScreenEffect effect) {
    setState(() => _selectedScreen = effect);
    _screenPreviewController.reset();
    unawaited(_screenPreviewController.forward());
  }

  @override
  Widget build(BuildContext context) {
    final palette = MessagesPalette.of(context);

    final content = Stack(
      fit: StackFit.expand,
      children: [
        // Live full-screen Screen Effect preview behind the Screen tab controls
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: _isScreenTab ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: AnimatedBuilder(
              animation: _screenPreviewController,
              builder: (context, _) {
                if (!_isScreenTab && _screenPreviewController.value == 0.0) {
                  return const SizedBox.shrink();
                }
                return CustomPaint(
                  painter: _ScreenEffectPainter(
                    effect: _selectedScreen,
                    t: _screenPreviewController.value,
                  ),
                  child: const SizedBox.expand(),
                );
              },
            ),
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 16),
              Text(
                "Send with effect",
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w500,
                  color: palette.isDark
                      ? Colors.white.withValues(alpha: 0.88)
                      : const Color(0xFF5D768B),
                ),
              ),
              const SizedBox(height: 12),
              // Bubble / Screen segmented pill (`S05`) with smooth sliding indicator
              Container(
                width: 244,
                height: 36,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: palette.isDark
                      ? Colors.white.withValues(alpha: 0.14)
                      : const Color(0x305D768B),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Stack(
                  children: [
                    AnimatedAlign(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      alignment: _isScreenTab
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: 0.5,
                        heightFactor: 1.0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x18000000),
                                blurRadius: 6,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        _SegmentPill(
                          key: const Key("send_effect_tab_bubble"),
                          label: "Bubble",
                          selected: !_isScreenTab,
                          onTap: () {
                            if (_isScreenTab) {
                              setState(() => _isScreenTab = false);
                              _previewController.reset();
                              unawaited(_previewController.forward());
                            }
                          },
                        ),
                        _SegmentPill(
                          key: const Key("send_effect_tab_screen"),
                          label: "Screen",
                          selected: _isScreenTab,
                          onTap: () {
                            if (!_isScreenTab) {
                              setState(() => _isScreenTab = true);
                            }
                            _screenPreviewController.reset();
                            unawaited(_screenPreviewController.forward());
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _isScreenTab
                      ? KeyedSubtree(
                          key: const ValueKey("screen_selector"),
                          child: _buildScreenSelector(palette),
                        )
                      : KeyedSubtree(
                          key: const ValueKey("bubble_selector"),
                          child: _buildBubbleSelector(palette),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return AnimatedBuilder(
      animation: widget.animation,
      child: content,
      builder: (context, builtContent) {
        final rawT = widget.animation.value.clamp(0.0, 1.0);
        final isReversing = widget.animation.status == AnimationStatus.reverse;
        final curveT = isReversing
            ? Curves.easeInCubic.transform(rawT)
            : Curves.easeOutCubic.transform(rawT);
        final sigma = (26.0 * curveT).clamp(0.001, 26.0);

        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: DecoratedBox(
            key: const Key("send_with_effect_overlay"),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: palette.isDark
                    ? [
                        const Color(0xFF142840).withValues(alpha: 0.90 * curveT),
                        const Color(0xFF18181C).withValues(alpha: 0.92 * curveT),
                      ]
                    : [
                        const Color(0xFFCBE6FD).withValues(alpha: 0.88 * curveT),
                        const Color(0xFFEEF3F8).withValues(alpha: 0.92 * curveT),
                      ],
              ),
            ),
            child: Opacity(
              opacity: curveT,
              child: Transform.scale(
                scale: 0.95 + 0.05 * curveT,
                child: builtContent,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBubbleSelector(MessagesPalette palette) {
    final previewBubbleCore = Container(
      constraints: const BoxConstraints(maxWidth: 245),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette.outgoingIMessageTop,
            palette.outgoingIMessageBottom,
          ],
        ),
        borderRadius: BorderRadius.circular(19),
      ),
      child: Text(
        _cachedPreviewText.isEmpty ? "Photo" : _cachedPreviewText,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16.5,
          height: 1.24,
        ),
      ),
    );

    final animatedPreview = AnimatedBuilder(
      animation: _previewController,
      builder: (context, child) {
        final t = _previewController.value;
        var scale = 1.0;
        var dx = 0.0;
        var dy = 0.0;
        var opacity = 1.0;
        if (_selectedBubble == BubbleEffect.slam) {
          if (t < 0.42) {
            final k = Curves.easeInCubic.transform(t / 0.42);
            scale = lerpDouble(1.52, 0.91, k)!;
          } else if (t < 0.72) {
            final k = Curves.easeOutCubic.transform((t - 0.42) / 0.30);
            scale = lerpDouble(0.91, 1.03, k)!;
            final env = 1.0 - ((t - 0.42) / 0.30);
            dx = math.sin((t - 0.42) * 54.0) * 3.5 * env;
            dy = math.cos((t - 0.42) * 42.0) * 2.0 * env;
          } else {
            final k = Curves.easeOutCubic.transform((t - 0.72) / 0.28);
            scale = lerpDouble(1.03, 1.0, k)!;
          }
        } else if (_selectedBubble == BubbleEffect.loud) {
          if (t < 0.45) {
            final k = Curves.easeOutBack.transform(t / 0.45);
            scale = lerpDouble(0.80, 1.22, k)!;
            dx = math.sin(t * 48.0) * 2.8 * (1.0 - t);
          } else {
            final k = Curves.easeOutCubic.transform((t - 0.45) / 0.55);
            scale = lerpDouble(1.22, 1.0, k)!;
          }
        } else if (_selectedBubble == BubbleEffect.gentle) {
          final k = Curves.easeOutCubic.transform(t);
          scale = lerpDouble(0.70, 1.0, k)!;
          opacity = lerpDouble(0.38, 1.0, k)!;
        }

        Widget bubble = child!;
        if (_selectedBubble == BubbleEffect.invisibleInk) {
          bubble = Stack(
            children: [
              bubble,
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(19),
                  child: const InvisibleInkShimmerOverlay(isOutgoing: true),
                ),
              ),
            ],
          );
        }

        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(dx, dy),
            child: Transform.scale(scale: scale, child: bubble),
          ),
        );
      },
      child: previewBubbleCore,
    );

    final baseLabelStyle = DefaultTextStyle.of(context).style;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Labels column (`SLAM`, `LOUD`, `GENTLE`, `INVISIBLE INK`)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final opt in _bubbleOptions)
                    GestureDetector(
                      key: Key("bubble_effect_label_${opt.name}"),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _selectBubbleEffect(opt),
                      child: SizedBox(
                        height: 46,
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 180),
                            style: baseLabelStyle.copyWith(
                              fontSize: 13.5,
                              fontWeight: _selectedBubble == opt
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              letterSpacing: 0.4,
                              color: _selectedBubble == opt
                                  ? palette.sendButtonBlue
                                  : (palette.isDark
                                      ? Colors.white70
                                      : const Color(0xFF5D768B)),
                            ),
                            child: Text(opt.label),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              // Vertical white capsule selector rail (`S05`)
              Container(
                width: 48,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: palette.isDark
                      ? const Color(0xFF2C2C2E)
                      : Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18000000),
                      blurRadius: 16,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final opt in _bubbleOptions)
                      GestureDetector(
                        key: Key("bubble_effect_${opt.name}"),
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (_selectedBubble == opt) {
                            widget.onSendWithEffect(opt, ScreenEffect.none);
                          } else {
                            _selectBubbleEffect(opt);
                          }
                        },
                        child: SizedBox(
                          width: 48,
                          height: 46,
                          child: Center(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              switchInCurve: Curves.easeOutBack,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder: (child, anim) =>
                                  ScaleTransition(
                                scale: anim,
                                child: FadeTransition(
                                  opacity: anim,
                                  child: child,
                                ),
                              ),
                              child: _selectedBubble == opt
                                  ? Container(
                                      key: ValueKey("active_${opt.name}"),
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: palette.sendButtonBlue,
                                      ),
                                      child: const Icon(
                                        CupertinoIcons.arrow_up,
                                        size: 18,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Container(
                                      key: ValueKey("dot_${opt.name}"),
                                      width: 11,
                                      height: 11,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Color(0xFFA0AEB8),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          // Live animated preview bubble alongside the circular gray `×` button (`S05`)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(child: animatedPreview),
              const SizedBox(width: 14),
              SizedBox(
                width: 48,
                child: Center(
                  child: GestureDetector(
                    key: const Key("send_with_effect_close"),
                    onTap: widget.onClose,
                    child: Container(
                      width: 44,
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0xFF7B7B80),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: const Icon(
                        CupertinoIcons.xmark,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScreenSelector(MessagesPalette palette) {
    final baseStyle = DefaultTextStyle.of(context).style;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Column(
        children: [
          const Spacer(flex: 2),
          // Live outgoing message preview bubble floating amidst the active screen effect
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 268),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    palette.outgoingIMessageTop,
                    palette.outgoingIMessageBottom,
                  ],
                ),
                borderRadius: BorderRadius.circular(19),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x220055CC),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Text(
                _cachedPreviewText.isEmpty ? "Photo" : _cachedPreviewText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  height: 1.24,
                ),
              ),
            ),
          ),
          const Spacer(flex: 3),
          // Frosted screen effect selector pills
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final opt in _screenOptions)
                GestureDetector(
                  key: Key("screen_effect_${opt.name}"),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _selectScreenEffect(opt),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _selectedScreen == opt
                          ? palette.sendButtonBlue
                          : (palette.isDark
                              ? const Color(0xD82C2C2E)
                              : Colors.white.withValues(alpha: 0.88)),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: _selectedScreen == opt
                              ? palette.sendButtonBlue.withValues(alpha: 0.28)
                              : const Color(0x14000000),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 180),
                      style: baseStyle.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: _selectedScreen == opt
                            ? Colors.white
                            : palette.primaryText,
                      ),
                      child: Text(opt.label),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                key: const Key("send_screen_effect_confirm"),
                behavior: HitTestBehavior.opaque,
                onTap: () =>
                    widget.onSendWithEffect(BubbleEffect.none, _selectedScreen),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: palette.sendButtonBlue,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: palette.sendButtonBlue.withValues(alpha: 0.34),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.arrow_up,
                        size: 18,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Send with ${_selectedScreen.label}",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                key: const Key("send_with_effect_close"),
                behavior: HitTestBehavior.opaque,
                onTap: widget.onClose,
                child: Container(
                  width: 44,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFF7B7B80),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    CupertinoIcons.xmark,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.black : const Color(0xFF2C3E50),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen celebratory particle animator for iMessage Screen Effects (`S05`).
class ScreenEffectAnimationLayer extends StatefulWidget {
  const ScreenEffectAnimationLayer({
    super.key,
    required this.effect,
    required this.playbackToken,
    required this.onComplete,
  });

  final ScreenEffect effect;
  final int playbackToken;
  final VoidCallback onComplete;

  @override
  State<ScreenEffectAnimationLayer> createState() =>
      _ScreenEffectAnimationLayerState();
}

class _ScreenEffectAnimationLayerState extends State<ScreenEffectAnimationLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onComplete();
        }
      });
    if (widget.effect != ScreenEffect.none) {
      unawaited(_controller.forward(from: 0));
    }
  }

  @override
  void didUpdateWidget(covariant ScreenEffectAnimationLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playbackToken != oldWidget.playbackToken &&
        widget.effect != ScreenEffect.none) {
      unawaited(_controller.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.effect == ScreenEffect.none) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _ScreenEffectPainter(
              effect: widget.effect,
              t: _controller.value,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _BalloonSpec {
  const _BalloonSpec({
    required this.xFrac,
    required this.depth,
    required this.delay,
    required this.speed,
    required this.swayAmp,
    required this.swayFreq,
    required this.phase,
    required this.colorIndex,
  });

  final double xFrac;
  final double depth;
  final double delay;
  final double speed;
  final double swayAmp;
  final double swayFreq;
  final double phase;
  final int colorIndex;
}

class _ConfettiSpec {
  const _ConfettiSpec({
    required this.xFrac,
    required this.startYFrac,
    required this.fallDistFrac,
    required this.driftAmp,
    required this.driftFreq,
    required this.phase,
    required this.spinSpeed,
    required this.flipSpeed,
    required this.width,
    required this.height,
    required this.shapeKind,
    required this.colorIndex,
  });

  final double xFrac;
  final double startYFrac;
  final double fallDistFrac;
  final double driftAmp;
  final double driftFreq;
  final double phase;
  final double spinSpeed;
  final double flipSpeed;
  final double width;
  final double height;
  final int shapeKind; // 0 = rect strip, 1 = long ribbon, 2 = circle dot
  final int colorIndex;
}

class _ScreenEffectPainter extends CustomPainter {
  static const _palette = [
    Color(0xFF0A84FF), // iMessage Blue
    Color(0xFFFF375F), // Coral Pink
    Color(0xFFFFD60A), // Sunny Gold
    Color(0xFF30D158), // Emerald
    Color(0xFFBF5AF2), // Vivid Purple
    Color(0xFFFF9F0A), // Tangerine
    Color(0xFF5AC8FA), // Sky Cyan
  ];

  static final List<_BalloonSpec> _balloons = _buildBalloons();
  static final List<_ConfettiSpec> _confetti = _buildConfetti();

  static List<_BalloonSpec> _buildBalloons() {
    final rng = math.Random(109);
    final list = <_BalloonSpec>[];
    for (var i = 0; i < 18; i++) {
      // Spread horizontally across buckets with organic jitter so coverage is balanced
      final bucket = (i + 0.5) / 18.0;
      final xFrac = (0.06 + bucket * 0.88 + (rng.nextDouble() - 0.5) * 0.08)
          .clamp(0.06, 0.94);
      final depth = rng.nextDouble(); // 0 = far/smaller, 1 = near/larger
      list.add(
        _BalloonSpec(
          xFrac: xFrac,
          depth: depth,
          delay: rng.nextDouble() * 0.14,
          speed: 1.24 + depth * 0.32 + rng.nextDouble() * 0.14,
          swayAmp: 8.0 + rng.nextDouble() * 12.0,
          swayFreq: 3.4 + rng.nextDouble() * 2.4,
          phase: rng.nextDouble() * math.pi * 2,
          colorIndex: i % _palette.length,
        ),
      );
    }
    list.sort((a, b) => a.depth.compareTo(b.depth));
    return list;
  }

  static List<_ConfettiSpec> _buildConfetti() {
    final rng = math.Random(209);
    final list = <_ConfettiSpec>[];
    for (var i = 0; i < 96; i++) {
      final shapeKind = i % 7 == 0
          ? 2
          : (i % 3 == 0 ? 1 : 0);
      final width = shapeKind == 2
          ? 6.0 + rng.nextDouble() * 3.0
          : (shapeKind == 1
              ? 13.0 + rng.nextDouble() * 5.0
              : 9.0 + rng.nextDouble() * 4.5);
      final height = shapeKind == 2
          ? width
          : (shapeKind == 1
              ? 4.2 + rng.nextDouble() * 1.8
              : 5.5 + rng.nextDouble() * 2.5);
      list.add(
        _ConfettiSpec(
          xFrac: 0.03 + rng.nextDouble() * 0.94,
          startYFrac: -0.04 - rng.nextDouble() * 0.62,
          fallDistFrac: 1.25 + rng.nextDouble() * 0.65,
          driftAmp: 10.0 + rng.nextDouble() * 18.0,
          driftFreq: 4.5 + rng.nextDouble() * 3.8,
          phase: rng.nextDouble() * math.pi * 2,
          spinSpeed: (rng.nextBool() ? 1 : -1) * (4.0 + rng.nextDouble() * 7.5),
          flipSpeed: 6.5 + rng.nextDouble() * 9.5,
          width: width,
          height: height,
          shapeKind: shapeKind,
          colorIndex: i % _palette.length,
        ),
      );
    }
    return list;
  }

  const _ScreenEffectPainter({
    required this.effect,
    required this.t,
  });

  final ScreenEffect effect;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0.0 || t >= 1.0) {
      return;
    }

    switch (effect) {
      case ScreenEffect.balloons:
        _paintBalloons(canvas, size);
      case ScreenEffect.confetti:
        _paintConfetti(canvas, size);
      case ScreenEffect.fireworks:
      case ScreenEffect.celebration:
        _paintFireworks(canvas, size);
      case ScreenEffect.love:
        _paintHearts(canvas, size);
      case ScreenEffect.lasers:
      case ScreenEffect.spotlight:
        _paintBeams(canvas, size);
      case ScreenEffect.echo:
      case ScreenEffect.none:
        _paintConfetti(canvas, size);
    }
  }

  void _paintBalloons(Canvas canvas, Size size) {
    final fadeOut = 1.0 - ((t - 0.84) / 0.16).clamp(0.0, 1.0);

    for (final b in _balloons) {
      final localT = ((t - b.delay) / (1.0 - b.delay)).clamp(0.0, 1.0);
      if (localT <= 0.0) {
        continue;
      }

      final rx = lerpDouble(16.0, 27.0, b.depth)!;
      final ry = rx * 1.22;
      final travelStart = size.height + ry + 6.0;
      final travelEnd = -ry - 96.0;
      final progress = (localT * b.speed).clamp(0.0, 1.15);
      final cy = lerpDouble(travelStart, travelEnd, progress)!;
      if (cy > size.height + ry + 60 || cy < -ry - 110) {
        continue;
      }

      final sway = math.sin(localT * b.swayFreq * math.pi + b.phase) * b.swayAmp;
      final cx = size.width * b.xFrac + sway;
      final tilt =
          math.cos(localT * b.swayFreq * math.pi + b.phase) * 0.085;
      final baseColor = _palette[b.colorIndex];
      final alpha = (lerpDouble(0.76, 0.96, b.depth)! * fadeOut).clamp(0.0, 1.0);

      // Swaying curved string beneath the balloon knot
      final stringLen = lerpDouble(54.0, 82.0, b.depth)!;
      final stringSway =
          math.sin(localT * b.swayFreq * math.pi + b.phase - 1.1) * 14.0;
      final stringPath = Path()
        ..moveTo(cx, cy + ry + 3)
        ..quadraticBezierTo(
          cx + stringSway * 0.65,
          cy + ry + stringLen * 0.52,
          cx + stringSway,
          cy + ry + stringLen,
        );
      final stringPaint = Paint()
        ..color = const Color(0xFF6B7B8C).withValues(alpha: 0.42 * alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = lerpDouble(1.1, 1.6, b.depth)!
        ..strokeCap = StrokeCap.round;

      canvas
        ..drawPath(stringPath, stringPaint)
        ..save()
        ..translate(cx, cy)
        ..rotate(tilt);

      // Balloon knot
      final knotColor = Color.lerp(baseColor, Colors.black, 0.22)!
          .withValues(alpha: alpha);
      final knotPath = Path()
        ..moveTo(0, ry - 1.5)
        ..lineTo(-4.2, ry + 4.8)
        ..lineTo(4.2, ry + 4.8)
        ..close();
      canvas.drawPath(knotPath, Paint()..color = knotColor);

      // 3D glossy balloon oval with radial lighting
      final ovalRect = Rect.fromCenter(
        center: Offset.zero,
        width: rx * 2,
        height: ry * 2,
      );
      final highlightColor = Color.lerp(baseColor, Colors.white, 0.55)!
          .withValues(alpha: alpha);
      final midColor = baseColor.withValues(alpha: alpha);
      final rimColor = Color.lerp(baseColor, Colors.black, 0.24)!
          .withValues(alpha: alpha);
      final bodyPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.34, -0.36),
          radius: 0.96,
          colors: [highlightColor, midColor, rimColor],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(ovalRect);

      // Crisp specular highlight crescent
      final specPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.44 * alpha);
      canvas
        ..drawOval(ovalRect, bodyPaint)
        ..save()
        ..translate(-rx * 0.36, -ry * 0.34)
        ..rotate(-0.46)
        ..drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: rx * 0.34,
            height: ry * 0.50,
          ),
          specPaint,
        )
        ..restore()
        ..restore();
    }
  }

  void _paintConfetti(Canvas canvas, Size size) {
    final fadeOut = 1.0 - ((t - 0.84) / 0.16).clamp(0.0, 1.0);

    for (final c in _confetti) {
      final y = size.height * (c.startYFrac + t * c.fallDistFrac);
      if (y < -20 || y > size.height + 20) {
        continue;
      }

      final x = size.width * c.xFrac +
          math.sin(t * c.driftFreq * math.pi + c.phase) * c.driftAmp;
      final rot = c.phase + t * c.spinSpeed * math.pi;
      final flipCos = math.cos(c.phase + t * c.flipSpeed * math.pi);
      final flipScaleY = flipCos.abs().clamp(0.20, 1.0);

      final baseColor = _palette[c.colorIndex];
      final litColor = flipCos >= 0
          ? baseColor
          : Color.lerp(baseColor, Colors.black, 0.18)!;
      final paint = Paint()
        ..color = litColor.withValues(alpha: 0.94 * fadeOut);

      canvas
        ..save()
        ..translate(x, y)
        ..rotate(rot)
        ..scale(1.0, flipScaleY);

      if (c.shapeKind == 2) {
        canvas.drawCircle(Offset.zero, c.width * 0.5, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: c.width,
              height: c.height,
            ),
            Radius.circular(c.shapeKind == 1 ? 2.4 : 1.8),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  void _paintFireworks(Canvas canvas, Size size) {
    const bursts = [
      (Offset(0.28, 0.28), 0.0, 0),
      (Offset(0.72, 0.34), 0.18, 1),
      (Offset(0.48, 0.22), 0.36, 2),
    ];

    for (final (originFrac, delay, colorOffset) in bursts) {
      final localT = ((t - delay) / (1.0 - delay)).clamp(0.0, 1.0);
      if (localT <= 0.0) {
        continue;
      }

      final fade = 1.0 - ((localT - 0.65) / 0.35).clamp(0.0, 1.0);
      final origin = Offset(
        size.width * originFrac.dx,
        size.height * originFrac.dy,
      );
      final spread = Curves.easeOutCubic.transform(localT);

      for (var i = 0; i < 28; i++) {
        final angle = (i / 28.0) * math.pi * 2;
        final ringRadius = (i.isEven ? 118.0 : 76.0) * spread;
        final gx = origin.dx + math.cos(angle) * ringRadius;
        final gy =
            origin.dy + math.sin(angle) * ringRadius + localT * localT * 64.0;
        final tailRadius = ringRadius * 0.78;
        final tx = origin.dx + math.cos(angle) * tailRadius;
        final ty =
            origin.dy + math.sin(angle) * tailRadius + localT * localT * 52.0;

        final color = _palette[(i + colorOffset * 2) % _palette.length];
        final sparkPaint = Paint()
          ..color = color.withValues(alpha: 0.92 * fade)
          ..strokeWidth = i.isEven ? 3.2 : 2.2
          ..strokeCap = StrokeCap.round;
        canvas
          ..drawLine(Offset(tx, ty), Offset(gx, gy), sparkPaint)
          ..drawCircle(
            Offset(gx, gy),
            i.isEven ? 2.6 : 1.8,
            Paint()..color = Colors.white.withValues(alpha: 0.78 * fade),
          );
      }
    }
  }

  void _paintHearts(Canvas canvas, Size size) {
    final fadeOut = 1.0 - ((t - 0.82) / 0.18).clamp(0.0, 1.0);
    for (var i = 0; i < 16; i++) {
      final xFrac = 0.08 + ((i * 23) % 84) / 100.0;
      final delay = (i % 5) * 0.06;
      final localT = ((t - delay) / (1.0 - delay)).clamp(0.0, 1.0);
      if (localT <= 0.0) {
        continue;
      }

      final r = 12.0 + (i % 4) * 5.0;
      final x = size.width * xFrac + math.sin(localT * 6 + i) * 16;
      final y = lerpDouble(size.height + r * 2, -r * 2, localT * 1.15)!;
      final color = i.isEven
          ? const Color(0xFFFF2D55)
          : const Color(0xFFFF6482);

      final heartPath = Path()
        ..moveTo(0, r * 0.85)
        ..cubicTo(-r * 1.2, r * 0.1, -r * 1.1, -r * 0.9, 0, -r * 0.28)
        ..cubicTo(r * 1.1, -r * 0.9, r * 1.2, r * 0.1, 0, r * 0.85)
        ..close();
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(math.sin(localT * 5 + i) * 0.22)
        ..drawPath(
          heartPath,
          Paint()..color = color.withValues(alpha: 0.88 * fadeOut),
        )
        ..restore();
    }
  }

  void _paintBeams(Canvas canvas, Size size) {
    final fade = 1.0 - ((t - 0.78) / 0.22).clamp(0.0, 1.0);
    for (var i = 0; i < 6; i++) {
      final start = Offset(size.width * (0.1 + i * 0.16), 0);
      final end = Offset(
        size.width * (0.5 + math.sin(t * 6 + i) * 0.45),
        size.height,
      );
      final paint = Paint()
        ..color = _palette[i % _palette.length].withValues(alpha: 0.35 * fade)
        ..strokeWidth = effect == ScreenEffect.spotlight ? 36 : 5;
      canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScreenEffectPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.effect != effect;
}

/// Official iOS 26 Plus (`+`) vertical iMessage Apps drawer + interactive sub-sheets
/// (`Camera`, `Photos`, `Stickers`, `Polls`, `Audio`, `Send Later`, `Location`, `Backgrounds`).
class PlusAppsDrawerOverlay extends StatefulWidget {
  const PlusAppsDrawerOverlay({
    super.key,
    required this.controller,
    this.animation = kAlwaysCompleteAnimation,
  });

  final MessagesController controller;
  final Animation<double> animation;

  @override
  State<PlusAppsDrawerOverlay> createState() => _PlusAppsDrawerOverlayState();
}

class _PlusAppsDrawerOverlayState extends State<PlusAppsDrawerOverlay> {
  final _pollQuestionController = TextEditingController();
  final _pollChoiceControllers = <TextEditingController>[];
  late DateTime _pickerDateTime;
  ActiveComposerPanel _cachedPanel = ActiveComposerPanel.plusDrawer;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _pickerDateTime = widget.controller.scheduledSendTime ??
        DateTime(now.year, now.month, now.day + 1, 9, 0);
    for (var i = 0; i < 3; i++) {
      _pollChoiceControllers.add(_createPollChoiceController());
    }
    if (_isOverlayPanel(widget.controller.activePanel)) {
      _cachedPanel = widget.controller.activePanel;
    }
  }

  TextEditingController _createPollChoiceController() {
    return TextEditingController()..addListener(_onPollDraftChanged);
  }

  void _onPollDraftChanged() {
    if (mounted && _cachedPanel == ActiveComposerPanel.pollCreator) {
      setState(() {});
    }
  }

  void _resetPollDraft() {
    _pollQuestionController.clear();
    for (final c in _pollChoiceControllers) {
      c
        ..removeListener(_onPollDraftChanged)
        ..dispose();
    }
    _pollChoiceControllers
      ..clear()
      ..addAll([
        _createPollChoiceController(),
        _createPollChoiceController(),
        _createPollChoiceController(),
      ]);
  }

  int get _filledPollChoiceCount =>
      _pollChoiceControllers.where((c) => c.text.trim().isNotEmpty).length;

  bool _isOverlayPanel(ActiveComposerPanel panel) {
    return panel == ActiveComposerPanel.plusDrawer ||
        panel == ActiveComposerPanel.photoPicker ||
        panel == ActiveComposerPanel.stickerPicker ||
        panel == ActiveComposerPanel.pollCreator ||
        panel == ActiveComposerPanel.locationPicker;
  }

  @override
  void dispose() {
    _pollQuestionController.dispose();
    for (final c in _pollChoiceControllers) {
      c
        ..removeListener(_onPollDraftChanged)
        ..dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activePanel = widget.controller.activePanel;
    if (_isOverlayPanel(activePanel)) {
      _cachedPanel = activePanel;
    }
    final panel = _cachedPanel;
    final palette = MessagesPalette.of(context);
    final isIMessage =
        widget.controller.activeThread.transport == MessageTransport.iMessage;

    return AnimatedBuilder(
      animation: widget.animation,
      builder: (context, _) {
        final rawT = widget.animation.value.clamp(0.0, 1.0);
        final isReversing = widget.animation.status == AnimationStatus.reverse;
        final curveT = isReversing
            ? Curves.easeInCubic.transform(rawT)
            : Curves.easeOutCubic.transform(rawT);

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 170),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.018),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: _buildPanelBody(
            panel: panel,
            palette: palette,
            isIMessage: isIMessage,
            curveT: curveT,
          ),
        );
      },
    );
  }

  Widget _buildPanelBody({
    required ActiveComposerPanel panel,
    required MessagesPalette palette,
    required bool isIMessage,
    required double curveT,
  }) {
    if (panel == ActiveComposerPanel.plusDrawer) {
      final sigma = (18.0 * curveT).clamp(0.001, 18.0);
      return GestureDetector(
        key: const Key("plus_drawer_backdrop"),
        onTap: widget.controller.closePanels,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: Container(
            color: Colors.black.withValues(
              alpha: (palette.isDark ? 0.52 : 0.16) * curveT,
            ),
            alignment: Alignment.bottomLeft,
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 66),
            child: Opacity(
              opacity: curveT,
              child: Transform.translate(
                offset: Offset(0, (1.0 - curveT) * 28.0),
                child: GestureDetector(
                  onTap: () {},
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _PlusDrawerRow(
                          key: const Key("plus_item_camera"),
                          icon: CupertinoIcons.camera_fill,
                          color: const Color(0xFF636366),
                          label: "Camera",
                          palette: palette,
                          onTap: () {
                            widget.controller
                                .toggleStagedPhoto(samplePhotoGallery[1]);
                            widget.controller.closePanels();
                          },
                        ),
                        _PlusDrawerRow(
                          key: const Key("plus_item_photos"),
                          icon: CupertinoIcons.photo_fill_on_rectangle_fill,
                          color: const Color(0xFFFF6B6B),
                          label: "Photos",
                          palette: palette,
                          onTap: () => widget.controller
                              .setActivePanel(ActiveComposerPanel.photoPicker),
                        ),
                        _PlusDrawerRow(
                          key: const Key("plus_item_stickers"),
                          icon: CupertinoIcons.smiley_fill,
                          color: const Color(0xFFFFB800),
                          label: "Stickers",
                          palette: palette,
                          onTap: () => widget.controller.setActivePanel(
                            ActiveComposerPanel.stickerPicker,
                          ),
                        ),
                        if (isIMessage)
                          _PlusDrawerRow(
                            key: const Key("plus_item_polls"),
                            icon: CupertinoIcons.chart_bar_alt_fill,
                            color: const Color(0xFFFF9500),
                            label: "Polls",
                            palette: palette,
                            onTap: () => widget.controller.setActivePanel(
                              ActiveComposerPanel.pollCreator,
                            ),
                          ),
                        _PlusDrawerRow(
                          key: const Key("plus_item_audio"),
                          icon: CupertinoIcons.waveform,
                          color: const Color(0xFFFF3B30),
                          label: "Audio",
                          palette: palette,
                          onTap: () => widget.controller.setActivePanel(
                            ActiveComposerPanel.audioRecorder,
                          ),
                        ),
                        if (isIMessage)
                          _PlusDrawerRow(
                            key: const Key("plus_item_send_later"),
                            icon: CupertinoIcons.clock_fill,
                            color: const Color(0xFF0088FF),
                            label: "Send Later",
                            palette: palette,
                            onTap: () {
                              widget.controller
                                  .setScheduledSendTime(_pickerDateTime);
                              widget.controller.setActivePanel(
                                ActiveComposerPanel.sendLaterPicker,
                              );
                            },
                          ),
                        _PlusDrawerRow(
                          key: const Key("plus_item_location"),
                          icon: CupertinoIcons.location_fill,
                          color: const Color(0xFF34C759),
                          label: "Location",
                          palette: palette,
                          onTap: () => widget.controller.setActivePanel(
                            ActiveComposerPanel.locationPicker,
                          ),
                        ),
                        if (isIMessage)
                          _PlusDrawerRow(
                            key: const Key("plus_item_backgrounds"),
                            icon: CupertinoIcons.sparkles,
                            color: const Color(0xFFAF52DE),
                            label: "Backgrounds",
                            palette: palette,
                            onTap: widget.controller.openDetailsSheet,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget sheet = const SizedBox.shrink();
    if (panel == ActiveComposerPanel.photoPicker) {
      final stagedCount = widget.controller.stagedPhotos.length;
      sheet = _BottomActionSheetShell(
        key: const ValueKey("sheet_photo_picker"),
        title: "Photos",
        palette: palette,
        onClose: widget.controller.closePanels,
        trailingAction: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.90, end: 1.0).animate(anim),
              child: child,
            ),
          ),
          child: stagedCount > 0
              ? GestureDetector(
                  key: const Key("photo_picker_done"),
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.controller.closePanels,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 5.5,
                    ),
                    decoration: BoxDecoration(
                      color: palette.sendButtonBlue,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      "Add ($stagedCount)",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey("photo_picker_done_none")),
        ),
        child: GridView.builder(
          shrinkWrap: true,
          itemCount: samplePhotoGallery.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemBuilder: (context, index) {
            final photo = samplePhotoGallery[index];
            final selectedIdx = widget.controller.stagedPhotos
                .indexWhere((p) => p.id == photo.id);
            final selected = selectedIdx >= 0;
            return GestureDetector(
              key: Key("photo_pick_${photo.id}"),
              onTap: () => widget.controller.toggleStagedPhoto(photo),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: EdgeInsets.all(selected ? 2.5 : 0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: selected
                            ? palette.sendButtonBlue
                            : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: PhotoArtworkCard(
                      photo: photo,
                      borderRadius: selected ? 11.5 : 13.5,
                      compactCaption: true,
                      showShadow: false,
                    ),
                  ),
                  Positioned(
                    right: 7,
                    top: 7,
                    child: AnimatedScale(
                      scale: selected ? 1.0 : 0.72,
                      duration: const Duration(milliseconds: 210),
                      curve: Curves.easeOutBack,
                      child: AnimatedOpacity(
                        opacity: selected ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 170),
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: palette.sendButtonBlue,
                            border: Border.all(color: Colors.white, width: 1.6),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            selected ? "${selectedIdx + 1}" : "",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    } else if (panel == ActiveComposerPanel.stickerPicker) {
      sheet = _BottomActionSheetShell(
        key: const ValueKey("sheet_sticker_picker"),
        title: "Stickers",
        palette: palette,
        onClose: widget.controller.closePanels,
        child: GridView.builder(
          shrinkWrap: true,
          itemCount: sampleStickerLibrary.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          itemBuilder: (context, index) {
            final stk = sampleStickerLibrary[index];
            return GestureDetector(
              key: Key("sticker_pick_${stk.id}"),
              onTap: () {
                widget.controller.sendMessage(
                  text: AttributedText(),
                  standaloneSticker: stk,
                );
              },
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: stk.backgroundColor,
                ),
                alignment: Alignment.center,
                child: Text(stk.emoji, style: const TextStyle(fontSize: 34)),
              ),
            );
          },
        ),
      );
    } else if (panel == ActiveComposerPanel.pollCreator) {
      final canSendPoll = _filledPollChoiceCount >= 2;
      sheet = _BottomActionSheetShell(
        key: const ValueKey("sheet_poll_creator"),
        title: "Create Poll",
        palette: palette,
        onClose: widget.controller.closePanels,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CupertinoTextField(
                key: const Key("poll_question_field"),
                controller: _pollQuestionController,
                placeholder: "Message or question (optional)",
                placeholderStyle: TextStyle(
                  color: palette.placeholderText,
                  fontSize: 15,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                style: TextStyle(color: palette.primaryText, fontSize: 15),
                decoration: BoxDecoration(
                  color: palette.isDark
                      ? const Color(0xFF2C2C2E)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              const SizedBox(height: 9),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < _pollChoiceControllers.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: CupertinoTextField(
                          key: Key("poll_choice_field_$i"),
                          controller: _pollChoiceControllers[i],
                          placeholder: "Choice ${i + 1}",
                          placeholderStyle: TextStyle(
                            color:
                                palette.pollInactiveInk.withValues(alpha: 0.65),
                            fontSize: 15,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9.5,
                          ),
                          style: TextStyle(
                            color: palette.primaryText,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: BoxDecoration(
                            color: palette.pollInactiveFill,
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_pollChoiceControllers.length < 12)
                    Flexible(
                      child: CupertinoButton(
                        key: const Key("poll_creator_add_choice"),
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          setState(() {
                            _pollChoiceControllers.add(
                              _createPollChoiceController(),
                            );
                          });
                        },
                        child: Text(
                          "+ Add Choice",
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.pollInactiveInk,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    key: const Key("poll_send_button"),
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      final options = <PollOption>[];
                      var idx = 0;
                      for (final c in _pollChoiceControllers) {
                        final text = c.text.trim();
                        if (text.isNotEmpty) {
                          options.add(
                            PollOption(
                              id: "poll_opt_${DateTime.now().millisecondsSinceEpoch}_${idx++}",
                              text: text,
                              voterIds: const [],
                            ),
                          );
                        }
                      }
                      if (options.length < 2) {
                        return;
                      }
                      final question = _pollQuestionController.text.trim();
                      _resetPollDraft();
                      widget.controller.sendMessage(
                        text: AttributedText(question),
                        poll: MessagePoll(
                          id: "poll_${DateTime.now().millisecondsSinceEpoch}",
                          options: options,
                        ),
                      );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: canSendPoll
                            ? palette.sendButtonBlue
                            : palette.sendButtonBlue.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        "Send Poll",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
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
    } else if (panel == ActiveComposerPanel.locationPicker) {
      sheet = _BottomActionSheetShell(
        key: const ValueKey("sheet_location_picker"),
        title: "Send Location",
        palette: palette,
        onClose: widget.controller.closePanels,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final loc in sampleLocations)
              GestureDetector(
                onTap: () {
                  widget.controller.sendMessage(
                    text: AttributedText(),
                    location: loc,
                  );
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.isDark
                        ? const Color(0xFF2C2C2E)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        CupertinoIcons.location_solid,
                        color: Color(0xFF34C759),
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loc.placeName,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                color: palette.primaryText,
                              ),
                            ),
                            Text(
                              loc.address,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: palette.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        CupertinoIcons.arrow_up_circle_fill,
                        color: palette.sendButtonBlue,
                        size: 24,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Stack(
      key: ValueKey("sheet_wrap_${panel.name}"),
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.controller.closePanels,
          child: ColoredBox(
            color: Colors.black.withValues(alpha: 0.16 * curveT),
          ),
        ),
        Opacity(
          opacity: curveT,
          child: Transform.translate(
            offset: Offset(0, (1.0 - curveT) * 36.0),
            child: sheet,
          ),
        ),
      ],
    );
  }
}

class _PlusDrawerRow extends StatelessWidget {
  const _PlusDrawerRow({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.palette,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final MessagesPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5.5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(icon, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 13),
            Text(
              label,
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w500,
                color: palette.isDark ? Colors.white : Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomActionSheetShell extends StatelessWidget {
  const _BottomActionSheetShell({
    super.key,
    required this.title,
    required this.palette,
    required this.onClose,
    required this.child,
    this.trailingAction,
  });

  final String title;
  final MessagesPalette palette;
  final VoidCallback onClose;
  final Widget child;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxHeight: 340),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        decoration: BoxDecoration(
          color: palette.modalSheetBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26000000),
              blurRadius: 20,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: palette.primaryText,
                  ),
                ),
                const Spacer(),
                if (trailingAction != null) ...[
                  trailingAction!,
                  const SizedBox(width: 8),
                ],
                GestureDetector(
                  onTap: onClose,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.incomingBubbleFill,
                    ),
                    child: Icon(
                      CupertinoIcons.xmark,
                      size: 14,
                      color: palette.secondaryText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(child: child),
          ],
        ),
      ),
    );
  }
}

/// Contact/Group Details sheet opened by tapping the centered `Name ›` header pill,
/// housing the official iOS 26 **Conversation Backgrounds** switcher (`S11`).
class ConversationDetailsSheet extends StatelessWidget {
  const ConversationDetailsSheet({
    super.key,
    required this.controller,
    this.animation = kAlwaysCompleteAnimation,
  });

  final MessagesController controller;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final palette = MessagesPalette.of(context);
    final thread = controller.activeThread;

    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value.clamp(0.0, 1.0);
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: controller.closeDetailsSheet,
          child: ColoredBox(
            color: Colors.black.withValues(alpha: 0.10 * t),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Transform.translate(
                offset: Offset(0, 32.0 * (1.0 - t)),
                child: Opacity(
                  opacity: t,
                  child: GestureDetector(
                    onTap: () {},
                    child: Container(
                      key: const Key("conversation_details_sheet"),
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                      decoration: BoxDecoration(
                        color: palette.modalSheetBackground,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(26),
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x28000000),
                            blurRadius: 24,
                            offset: Offset(0, -4),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 36,
                            height: 4.5,
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: palette.separatorColor,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          Row(
                            children: [
                              const SizedBox(width: 30),
                              const Spacer(),
                              ThreadAvatar(thread: thread, size: 48),
                              const Spacer(),
                              GestureDetector(
                                key: const Key("details_sheet_close"),
                                onTap: controller.closeDetailsSheet,
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: palette.incomingBubbleFill,
                                  ),
                                  child: Icon(
                                    CupertinoIcons.xmark,
                                    size: 14,
                                    color: palette.primaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            thread.title,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: palette.primaryText,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            thread.isGroup
                                ? "${thread.participants.length} People • ${thread.transport.label}"
                                : thread.transport.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: palette.secondaryText,
                            ),
                          ),
                          if (thread.transport == MessageTransport.iMessage) ...[
                            const SizedBox(height: 14),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                "Backgrounds",
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: palette.primaryText,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 78,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount:
                                    ConversationBackgroundStyle.values.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, index) {
                                  final style =
                                      ConversationBackgroundStyle.values[index];
                                  final selected =
                                      thread.backgroundStyle == style;
                                  return GestureDetector(
                                    key: Key("background_option_${style.name}"),
                                    onTap: () => controller
                                        .setConversationBackground(style),
                                    child: SizedBox(
                                      width: 54,
                                      child: Column(
                                        children: [
                                          AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 220,
                                            ),
                                            curve: Curves.easeOutCubic,
                                            width: 54,
                                            height: 54,
                                            padding: EdgeInsets.all(
                                              selected ? 2.0 : 0.0,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                              border: Border.all(
                                                color: selected
                                                    ? palette.sendButtonBlue
                                                    : palette.separatorColor,
                                                width: selected ? 2.4 : 1,
                                              ),
                                            ),
                                            child: Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    selected ? 11.5 : 13.5,
                                                  ),
                                                  child: style ==
                                                          ConversationBackgroundStyle
                                                              .none
                                                      ? ColoredBox(
                                                          color: palette
                                                              .canvasBackground,
                                                          child: Icon(
                                                            CupertinoIcons
                                                                .nosign,
                                                            size: 19,
                                                            color: palette
                                                                .secondaryText,
                                                          ),
                                                        )
                                                      : ConversationBackgroundLayer(
                                                          style: style,
                                                          animate: false,
                                                        ),
                                                ),
                                                Positioned(
                                                  right: 2.5,
                                                  bottom: 2.5,
                                                  child: AnimatedOpacity(
                                                    duration: const Duration(
                                                      milliseconds: 200,
                                                    ),
                                                    opacity:
                                                        selected ? 1.0 : 0.0,
                                                    child: AnimatedScale(
                                                      duration: const Duration(
                                                        milliseconds: 220,
                                                      ),
                                                      curve: Curves.easeOutBack,
                                                      scale:
                                                          selected ? 1.0 : 0.5,
                                                      child: Container(
                                                        width: 17,
                                                        height: 17,
                                                        decoration:
                                                            BoxDecoration(
                                                          shape:
                                                              BoxShape.circle,
                                                          color: palette
                                                              .sendButtonBlue,
                                                          border: Border.all(
                                                            color: Colors.white,
                                                            width: 1.4,
                                                          ),
                                                        ),
                                                        child: const Icon(
                                                          CupertinoIcons
                                                              .checkmark,
                                                          size: 9.5,
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            style.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.visible,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: selected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: selected
                                                  ? palette.sendButtonBlue
                                                  : palette.secondaryText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// iOS 26 `Select` partial text selection modal (`S06`).
class PartialTextSelectionModal extends StatelessWidget {
  const PartialTextSelectionModal({
    super.key,
    required this.message,
    required this.onClose,
  });

  final ChatMessage message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final palette = MessagesPalette.of(context);
    return GestureDetector(
      onTap: onClose,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          color: Colors.black.withValues(alpha: 0.35),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: GestureDetector(
            onTap: () {},
            child: LiquidGlassSurface(
              borderRadius: BorderRadius.circular(24),
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        "Select Text",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: palette.primaryText,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: onClose,
                        child: Text(
                          "Done",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: palette.actionLinkBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    message.text.toPlainText(),
                    style: TextStyle(
                      fontSize: 18,
                      height: 1.35,
                      color: palette.primaryText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
