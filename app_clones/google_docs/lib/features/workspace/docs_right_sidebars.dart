import "package:example_docs/features/workspace/docs_models.dart";
import "package:example_docs/infrastructure/editor/document/docs_nodes.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:material_ui/material_ui.dart";

// =============================================================================
// 1. Floating Right-Edge Selection Action Pill (`S01`, `S05`, `ux_behaviors.md`)
// =============================================================================

const _kQuickReactions = <(String emoji, String code, String label)>[
  ("👍", "thumbs_up", "Thumbs up"),
  ("❤️", "heart", "Heart"),
  ("🔥", "fire", "Fire"),
  ("🎉", "party", "Celebrate"),
  ("✅", "check", "Approved"),
  ("👀", "eyes", "Reviewing"),
];

String _reactionKeyCode(String emoji) {
  for (final item in _kQuickReactions) {
    if (item.$1 == emoji) {
      return item.$2;
    }
  }
  return emoji.runes.first.toRadixString(16);
}

class DocsSelectionActionPill extends StatefulWidget {
  const DocsSelectionActionPill({
    super.key,
    required this.onAddComment,
    required this.onAddEmojiReaction,
    required this.onSuggestEdits,
  });

  final VoidCallback onAddComment;
  final ValueChanged<String> onAddEmojiReaction;
  final VoidCallback onSuggestEdits;

  @override
  State<DocsSelectionActionPill> createState() => _DocsSelectionActionPillState();
}

class _DocsSelectionActionPillState extends State<DocsSelectionActionPill> {
  var _emojiPickerOpen = false;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (_emojiPickerOpen) ...[
          Material(
            key: const Key("docs_selection_emoji_bar"),
            color: DocsThemeData.popoverSurface,
            surfaceTintColor: Colors.transparent,
            elevation: 6,
            shadowColor: const Color(0x33000000),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFDADCE0)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final item in _kQuickReactions)
                    Tooltip(
                      message: item.$3,
                      child: InkWell(
                        key: Key("docs_pill_emoji_${item.$2}"),
                        onTap: () {
                          setState(() => _emojiPickerOpen = false);
                          widget.onAddEmojiReaction(item.$1);
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          width: 30,
                          height: 30,
                          child: Center(child: _buildReactionGlyph(item.$1, size: 16)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
        Material(
          key: const Key("docs_selection_action_pill"),
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 4,
          shadowColor: const Color(0x33000000),
          borderRadius: BorderRadius.circular(24),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: DocsThemeData.pageSheetBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ActionPillIcon(
                  key: const Key("docs_selection_add_comment"),
                  icon: Icons.add_comment_outlined,
                  tooltip: "Add comment (⌘⌥M)",
                  color: DocsThemeData.primaryBlue,
                  onTap: () {
                    if (_emojiPickerOpen) {
                      setState(() => _emojiPickerOpen = false);
                    }
                    widget.onAddComment();
                  },
                ),
                const SizedBox(height: 2),
                _ActionPillIcon(
                  key: const Key("docs_selection_add_reaction"),
                  icon: Icons.add_reaction_outlined,
                  tooltip: "Add emoji reaction",
                  color: DocsThemeData.primaryBlue,
                  highlighted: _emojiPickerOpen,
                  onTap: () => setState(() => _emojiPickerOpen = !_emojiPickerOpen),
                ),
                const SizedBox(height: 2),
                _ActionPillIcon(
                  key: const Key("docs_selection_suggest_edits"),
                  icon: Icons.rate_review_outlined,
                  tooltip: "Suggest edits",
                  color: DocsThemeData.primaryBlue,
                  onTap: () {
                    if (_emojiPickerOpen) {
                      setState(() => _emojiPickerOpen = false);
                    }
                    widget.onSuggestEdits();
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionPillIcon extends StatelessWidget {
  const _ActionPillIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 32,
          height: 32,
          decoration: highlighted
              ? BoxDecoration(
                  color: DocsThemeData.toolbarButtonSelected,
                  borderRadius: BorderRadius.circular(16),
                )
              : null,
          child: Icon(icon, size: 17.5, color: color),
        ),
      ),
    );
  }
}

// =============================================================================
// 1b. Inline Right-Margin Draft Comment Composer (`S01`, `S02`)
// =============================================================================

class DocsDraftCommentCard extends StatefulWidget {
  const DocsDraftCommentCard({
    super.key,
    required this.quotedText,
    required this.onSubmit,
    required this.onCancel,
  });

  final String quotedText;
  final ValueChanged<String> onSubmit;
  final VoidCallback onCancel;

  @override
  State<DocsDraftCommentCard> createState() => _DocsDraftCommentCardState();
}

class _DocsDraftCommentCardState extends State<DocsDraftCommentCard> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      return;
    }
    widget.onSubmit(text);
  }

  @override
  Widget build(BuildContext context) {
    final hasText = _controller.text.trim().isNotEmpty;
    return Container(
      key: const Key("docs_draft_comment_card"),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DocsThemeData.commentCardActive,
        borderRadius: BorderRadius.circular(DocsThemeData.commentCardRadius),
        border: Border.all(color: DocsThemeData.pageSheetBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: DocsThemeData.primaryBlue,
                child: Text(
                  "AH",
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ),
              SizedBox(width: 8),
              Text(
                "Amanda Hayes",
                style: TextStyle(
                  fontFamily: DocsThemeData.uiFontFamily,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: DocsThemeData.chromeTitleInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key("docs_draft_comment_input"),
            controller: _controller,
            focusNode: _focusNode,
            maxLines: 3,
            minLines: 1,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
            cursorColor: DocsThemeData.bodyTextPrimary,
            cursorWidth: 1.5,
            style: const TextStyle(
              fontFamily: DocsThemeData.uiFontFamily,
              fontSize: 12.5,
              color: DocsThemeData.chromeTitleInk,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: "Comment or add others with @",
              hintStyle: const TextStyle(fontSize: 12.5, color: DocsThemeData.chromeMutedInk),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: Color(0xFFDADCE0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: DocsThemeData.inputFocusBorderBlue, width: 1.8),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                key: const Key("docs_draft_comment_cancel"),
                onPressed: widget.onCancel,
                style: TextButton.styleFrom(
                  foregroundColor: DocsThemeData.chromeInk,
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                child: const Text(
                  "Cancel",
                  style: TextStyle(fontFamily: DocsThemeData.uiFontFamily, fontSize: 12.5, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 6),
              FilledButton(
                key: const Key("docs_draft_comment_submit"),
                onPressed: hasText ? _submit : null,
                style: FilledButton.styleFrom(
                  backgroundColor: DocsThemeData.primaryBlue,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFE8EAED),
                  disabledForegroundColor: const Color(0xFF9AA0A6),
                  animationDuration: Duration.zero,
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                child: Text(
                  "Comment",
                  style: TextStyle(
                    fontFamily: DocsThemeData.uiFontFamily,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: hasText ? Colors.white : const Color(0xFF9AA0A6),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 2. Inline Right-Margin Comment & Suggestion Cards (`S01`, `S02`, `C04`)
// =============================================================================

class DocsMarginCommentsColumn extends StatelessWidget {
  const DocsMarginCommentsColumn({
    super.key,
    required this.comments,
    required this.suggestions,
    required this.activeCommentId,
    required this.minimized,
    required this.onSelectComment,
    required this.onResolveComment,
    required this.onReplyComment,
    required this.onToggleReaction,
    required this.onResolveSuggestion,
    required this.onExpandMinimized,
    this.draftComposer,
    this.draftInsertIndex = 0,
    this.reserveEmptyWidth = false,
  });

  final List<DocsCommentThread> comments;
  final List<DocsSuggestionItem> suggestions;
  final String? activeCommentId;
  final bool minimized;
  final ValueChanged<String?> onSelectComment;
  final ValueChanged<String> onResolveComment;
  final void Function(String commentId, String replyBody) onReplyComment;
  final void Function(String commentId, String emoji) onToggleReaction;
  final void Function(String suggestionId, bool accept) onResolveSuggestion;
  final VoidCallback onExpandMinimized;
  final Widget? draftComposer;
  final int draftInsertIndex;
  final bool reserveEmptyWidth;

  @override
  Widget build(BuildContext context) {
    final openComments = comments.where((c) => !c.isResolved).toList();
    final openSuggestions = suggestions.where((s) => !s.isResolved).toList();
    if (openComments.isEmpty && openSuggestions.isEmpty && draftComposer == null) {
      return reserveEmptyWidth ? const SizedBox(width: 276) : const SizedBox.shrink();
    }

    if (minimized) {
      return SizedBox(
        width: 52,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 60),
            for (final c in openComments)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Tooltip(
                  message: "${c.authorName}: ${c.body}",
                  child: GestureDetector(
                    onTap: () {
                      onExpandMinimized();
                      onSelectComment(c.id);
                    },
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: c.avatarColor,
                      child: Text(
                        c.authorInitials,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            for (final s in openSuggestions)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Tooltip(
                  message: "Suggestion (${s.actionLabel}): ${s.summaryText}",
                  child: GestureDetector(
                    onTap: onExpandMinimized,
                    child: const CircleAvatar(
                      radius: 16,
                      backgroundColor: DocsThemeData.suggestingGreen,
                      child: Icon(Icons.rate_review, size: 15, color: Colors.white),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final clampedDraftIndex = draftInsertIndex.clamp(0, openComments.length);
    return SizedBox(
      width: 276,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 18),
          for (var i = 0; i <= openComments.length; i++) ...[
            if (draftComposer != null && i == clampedDraftIndex) ...[
              draftComposer!,
              const SizedBox(height: 12),
            ],
            if (i < openComments.length) ...[
              if (openComments[i].isEmojiOnly)
                _StandaloneReactionPill(
                  comment: openComments[i],
                  isActive: openComments[i].id == activeCommentId,
                  onTap: () => onSelectComment(openComments[i].id),
                  onToggleReaction: (emoji) => onToggleReaction(openComments[i].id, emoji),
                )
              else
                _CommentCard(
                  comment: openComments[i],
                  isActive: openComments[i].id == activeCommentId,
                  onTap: () => onSelectComment(openComments[i].id),
                  onResolve: () => onResolveComment(openComments[i].id),
                  onReply: (body) => onReplyComment(openComments[i].id, body),
                  onToggleReaction: (emoji) => onToggleReaction(openComments[i].id, emoji),
                ),
              const SizedBox(height: 12),
            ],
          ],
          for (final suggestion in openSuggestions) ...[
            _SuggestionCard(
              suggestion: suggestion,
              onAccept: () => onResolveSuggestion(suggestion.id, true),
              onReject: () => onResolveSuggestion(suggestion.id, false),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _StandaloneReactionPill extends StatelessWidget {
  const _StandaloneReactionPill({
    required this.comment,
    required this.isActive,
    required this.onTap,
    required this.onToggleReaction,
  });

  final DocsCommentThread comment;
  final bool isActive;
  final VoidCallback onTap;
  final ValueChanged<String> onToggleReaction;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        key: Key("docs_standalone_reaction_${comment.id}"),
        onTap: onTap,
        child: Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final entry in comment.emojiReactions.entries)
              InkWell(
                key: Key("docs_comment_reaction_${comment.id}_${_reactionKeyCode(entry.key)}"),
                onTap: () => onToggleReaction(entry.key),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
                  decoration: BoxDecoration(
                    color: isActive ? DocsThemeData.toolbarButtonSelected : DocsThemeData.commentCardInactive,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isActive ? DocsThemeData.primaryBlue.withValues(alpha: 0.45) : const Color(0xFFDADCE0),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildReactionGlyph(entry.key, size: 14),
                      const SizedBox(width: 5),
                      Text(
                        "${entry.value}",
                        style: const TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: DocsThemeData.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CommentCard extends StatefulWidget {
  const _CommentCard({
    required this.comment,
    required this.isActive,
    required this.onTap,
    required this.onResolve,
    required this.onReply,
    required this.onToggleReaction,
    this.showReopen = false,
  });

  final DocsCommentThread comment;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onResolve;
  final ValueChanged<String> onReply;
  final ValueChanged<String> onToggleReaction;
  final bool showReopen;

  @override
  State<_CommentCard> createState() => _CommentCardState();
}

class _CommentCardState extends State<_CommentCard> {
  final _replyController = TextEditingController();
  var _composing = false;
  var _showEmojiBar = false;

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  void _sendReply() {
    final text = _replyController.text.trim();
    if (text.isEmpty) {
      return;
    }
    widget.onReply(text);
    _replyController.clear();
    setState(() => _composing = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.comment;
    final fill = widget.isActive
        ? DocsThemeData.commentCardActive
        : DocsThemeData.commentCardInactive;

    return GestureDetector(
      key: Key("docs_comment_card_${c.id}"),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        transform: Matrix4.translationValues(widget.isActive ? -4 : 0, 0, 0),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(DocsThemeData.commentCardRadius),
          border: Border.all(
            color: widget.isActive ? DocsThemeData.pageSheetBorder : Colors.transparent,
          ),
          boxShadow: widget.isActive
              ? const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ]
              : const [],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Optional 'Assigned to you' blue banner (`S05`)
            if (c.assignedTo != null && c.assignedTo!.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                color: DocsThemeData.commentAssignedBanner,
                child: Row(
                  children: [
                    const Icon(Icons.assignment_ind_outlined, size: 14, color: DocsThemeData.activeTabIndicatorBlue),
                    const SizedBox(width: 6),
                    Text(
                      "Assigned to ${c.assignedTo}",
                      style: const TextStyle(
                        fontFamily: DocsThemeData.uiFontFamily,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: DocsThemeData.activeTabIndicatorBlue,
                      ),
                    ),
                  ],
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Author header + Resolve button
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 13,
                        backgroundColor: c.avatarColor,
                        child: Text(
                          c.authorInitials,
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: DocsThemeData.uiFontFamily,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: DocsThemeData.chromeTitleInk,
                              ),
                            ),
                            Text(
                              c.timestamp,
                              style: const TextStyle(
                                fontFamily: DocsThemeData.uiFontFamily,
                                fontSize: 10.5,
                                color: DocsThemeData.chromeMutedInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Tooltip(
                        message: widget.showReopen ? "Reopen comment" : "Mark as resolved",
                        child: InkWell(
                          key: Key("docs_resolve_comment_${c.id}"),
                          onTap: widget.onResolve,
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              widget.showReopen ? Icons.replay : Icons.check,
                              size: 17,
                              color: DocsThemeData.primaryBlue,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Comment body with `#1A73E8` `@Mention` styling (`S01`, `S02`, `S05`)
                  _buildCommentRichText(
                    c.body,
                    const TextStyle(
                      fontFamily: DocsThemeData.uiFontFamily,
                      fontFamilyFallback: DocsThemeData.uiFontFallback,
                      fontSize: 12.5,
                      color: DocsThemeData.chromeTitleInk,
                      height: 1.38,
                    ),
                  ),

                  // Emoji reactions bar (`S02`)
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final entry in c.emojiReactions.entries)
                        InkWell(
                          key: Key("docs_comment_reaction_${c.id}_${_reactionKeyCode(entry.key)}"),
                          onTap: () => widget.onToggleReaction(entry.key),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFB3C7E6)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildReactionGlyph(entry.key),
                                const SizedBox(width: 4),
                                Text(
                                  "${entry.value}",
                                  style: const TextStyle(
                                    fontFamily: DocsThemeData.uiFontFamily,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: DocsThemeData.primaryBlue,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      InkWell(
                        key: Key("docs_comment_add_reaction_${c.id}"),
                        onTap: () => setState(() => _showEmojiBar = !_showEmojiBar),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: _showEmojiBar ? DocsThemeData.toolbarButtonSelected : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: DocsThemeData.pageSheetBorder),
                          ),
                          child: const Icon(Icons.add_reaction_outlined, size: 13.5, color: DocsThemeData.chromeMutedInk),
                        ),
                      ),
                    ],
                  ),
                  if (_showEmojiBar) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFDADCE0)),
                        boxShadow: const [
                          BoxShadow(color: Color(0x18000000), blurRadius: 6, offset: Offset(0, 2)),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final item in _kQuickReactions)
                            InkWell(
                              key: Key("docs_comment_pick_${c.id}_${item.$2}"),
                              onTap: () {
                                setState(() => _showEmojiBar = false);
                                widget.onToggleReaction(item.$1);
                              },
                              borderRadius: BorderRadius.circular(14),
                              child: SizedBox(
                                width: 26,
                                height: 26,
                                child: Center(child: _buildReactionGlyph(item.$1, size: 14)),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],

                  // Replies
                  if (c.replies.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Divider(height: 1, color: DocsThemeData.pageSheetBorder),
                    const SizedBox(height: 8),
                    for (final reply in c.replies)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 10,
                              backgroundColor: reply.avatarColor,
                              child: Text(
                                reply.authorInitials,
                                style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w600, color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "${reply.authorName} • ${reply.timestamp}",
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                                  ),
                                  _buildCommentRichText(
                                    reply.body,
                                    const TextStyle(
                                      fontFamily: DocsThemeData.uiFontFamily,
                                      fontSize: 12,
                                      color: DocsThemeData.chromeInk,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],

                  // Reply composer (shown when active or composing)
                  if (widget.isActive || _composing) ...[
                    const SizedBox(height: 8),
                    TextField(
                      key: Key("docs_comment_reply_input_${c.id}"),
                      controller: _replyController,
                      onTap: () => setState(() => _composing = true),
                      onChanged: (_) {
                        if (!_composing) {
                          setState(() => _composing = true);
                        } else {
                          setState(() {});
                        }
                      },
                      onSubmitted: (_) => _sendReply(),
                      style: const TextStyle(fontFamily: DocsThemeData.uiFontFamily, fontSize: 12),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: "Reply or add others with @",
                        hintStyle: const TextStyle(fontSize: 12, color: DocsThemeData.chromeMutedInk),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: DocsThemeData.pageSheetBorder),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(color: DocsThemeData.primaryBlue, width: 1.5),
                        ),
                      ),
                    ),
                    if (_composing) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () {
                              _replyController.clear();
                              setState(() => _composing = false);
                            },
                            style: TextButton.styleFrom(
                              minimumSize: Size.zero,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            ),
                            child: const Text("Cancel", style: TextStyle(fontSize: 12)),
                          ),
                          const SizedBox(width: 6),
                          FilledButton(
                            key: Key("docs_comment_reply_submit_${c.id}"),
                            onPressed: _replyController.text.trim().isNotEmpty ? _sendReply : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: DocsThemeData.primaryBlue,
                              minimumSize: Size.zero,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            ),
                            child: const Text("Reply", style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.suggestion,
    required this.onAccept,
    required this.onReject,
  });

  final DocsSuggestionItem suggestion;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key("docs_suggestion_card_${suggestion.id}"),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DocsThemeData.commentCardActive,
        borderRadius: BorderRadius.circular(DocsThemeData.commentCardRadius),
        border: Border.all(color: DocsThemeData.suggestingGreen.withValues(alpha: 0.45)),
        boxShadow: const [
          BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: suggestion.avatarColor,
                child: Text(
                  suggestion.authorInitials,
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      suggestion.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      suggestion.timestamp,
                      style: const TextStyle(fontSize: 10.5, color: DocsThemeData.chromeMutedInk),
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: "Accept suggestion",
                child: InkWell(
                  key: Key("docs_accept_suggestion_${suggestion.id}"),
                  onTap: onAccept,
                  borderRadius: BorderRadius.circular(14),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.check, size: 17, color: DocsThemeData.suggestingGreen),
                  ),
                ),
              ),
              Tooltip(
                message: "Reject suggestion",
                child: InkWell(
                  key: Key("docs_reject_suggestion_${suggestion.id}"),
                  onTap: onReject,
                  borderRadius: BorderRadius.circular(14),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.close, size: 17, color: DocsThemeData.chromeInk),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFE6F4EA),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              suggestion.actionLabel,
              style: const TextStyle(
                fontFamily: DocsThemeData.uiFontFamily,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: DocsThemeData.suggestingGreen,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            suggestion.summaryText,
            style: const TextStyle(
              fontFamily: DocsThemeData.uiFontFamily,
              fontSize: 12.5,
              color: DocsThemeData.chromeTitleInk,
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 3. Docked 320px `Comments` Sidebar (`#F0F4F9` — `S05`)
// =============================================================================

class DocsCommentsSidebar extends StatefulWidget {
  const DocsCommentsSidebar({
    super.key,
    required this.comments,
    required this.suggestions,
    required this.activeTabId,
    required this.activeCommentId,
    required this.onClose,
    required this.onSelectComment,
    required this.onCreateComment,
    required this.onToggleResolveComment,
    required this.onReplyComment,
    required this.onToggleReaction,
    required this.onResolveSuggestion,
  });

  final List<DocsCommentThread> comments;
  final List<DocsSuggestionItem> suggestions;
  final String activeTabId;
  final String? activeCommentId;
  final VoidCallback onClose;
  final ValueChanged<String?> onSelectComment;
  final ValueChanged<String> onCreateComment;
  final ValueChanged<String> onToggleResolveComment;
  final void Function(String commentId, String replyBody) onReplyComment;
  final void Function(String commentId, String emoji) onToggleReaction;
  final void Function(String suggestionId, bool accept) onResolveSuggestion;

  @override
  State<DocsCommentsSidebar> createState() => _DocsCommentsSidebarState();
}

class _DocsCommentsSidebarState extends State<DocsCommentsSidebar> {
  var _forYouOnly = false;
  var _showResolved = false;
  var _allTabs = true;
  final _newCommentController = TextEditingController();

  @override
  void dispose() {
    _newCommentController.dispose();
    super.dispose();
  }

  void _submitNewComment() {
    final body = _newCommentController.text.trim();
    if (body.isEmpty) {
      return;
    }
    widget.onCreateComment(body);
    _newCommentController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final filteredComments = widget.comments.where((c) {
      if (!_allTabs && c.tabId != widget.activeTabId) {
        return false;
      }
      if (_showResolved != c.isResolved) {
        return false;
      }
      if (_forYouOnly && (c.assignedTo == null || c.assignedTo!.isEmpty)) {
        return false;
      }
      return true;
    }).toList();

    final filteredSuggestions = _showResolved
        ? const <DocsSuggestionItem>[]
        : widget.suggestions
            .where((s) => !s.isResolved && (_allTabs || s.tabId == widget.activeTabId))
            .toList();

    return Container(
      key: const Key("docs_comments_sidebar"),
      width: DocsThemeData.rightSidebarWidth,
      decoration: const BoxDecoration(
        color: DocsThemeData.commentsSidebarBackground,
        border: Border(left: BorderSide(color: DocsThemeData.sidebarDivider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 6),
            child: Row(
              children: [
                const Text(
                  "Comments",
                  style: TextStyle(
                    fontFamily: DocsThemeData.uiFontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: DocsThemeData.chromeTitleInk,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, size: 19, color: DocsThemeData.chromeInk),
                  tooltip: "Close comments sidebar",
                  onPressed: widget.onClose,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                ),
              ],
            ),
          ),

          // All comments | For you tabs (`#1156CF` indicator — `S05`)
          Row(
            children: [
              Expanded(
                child: _SidebarTabHeader(
                  label: "All comments",
                  selected: !_forYouOnly,
                  onTap: () => setState(() => _forYouOnly = false),
                ),
              ),
              Expanded(
                child: _SidebarTabHeader(
                  label: "For you",
                  selected: _forYouOnly,
                  onTap: () => setState(() => _forYouOnly = true),
                ),
              ),
            ],
          ),
          const Divider(height: 1, color: DocsThemeData.sidebarDivider),

          // Filter pills
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _FilterChipPill(
                  label: _showResolved ? "Resolved" : "Open",
                  selected: _showResolved,
                  onTap: () => setState(() => _showResolved = !_showResolved),
                ),
                _FilterChipPill(
                  label: _allTabs ? "All tabs" : "Current tab",
                  selected: !_allTabs,
                  onTap: () => setState(() => _allTabs = !_allTabs),
                ),
              ],
            ),
          ),

          // Quick new comment box
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key("docs_sidebar_new_comment_input"),
                    controller: _newCommentController,
                    onSubmitted: (_) => _submitNewComment(),
                    style: const TextStyle(fontFamily: DocsThemeData.uiFontFamily, fontSize: 12.5),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: Colors.white,
                      hintText: "Comment on selection...",
                      hintStyle: const TextStyle(fontSize: 12, color: DocsThemeData.chromeMutedInk),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: DocsThemeData.pageSheetBorder),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                FilledButton(
                  key: const Key("docs_sidebar_post_comment"),
                  onPressed: _submitNewComment,
                  style: FilledButton.styleFrom(
                    backgroundColor: DocsThemeData.primaryBlue,
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Text("Post", style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),

          // Cards list
          Expanded(
            child: (filteredComments.isEmpty && filteredSuggestions.isEmpty)
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _showResolved ? "No resolved comments." : "No open comments or suggestions.",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontSize: 13,
                          color: DocsThemeData.chromeMutedInk,
                        ),
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                    children: [
                      for (final suggestion in filteredSuggestions) ...[
                        _SuggestionCard(
                          suggestion: suggestion,
                          onAccept: () => widget.onResolveSuggestion(suggestion.id, true),
                          onReject: () => widget.onResolveSuggestion(suggestion.id, false),
                        ),
                        const SizedBox(height: 10),
                      ],
                      for (final comment in filteredComments) ...[
                        _CommentCard(
                          comment: comment,
                          isActive: comment.id == widget.activeCommentId,
                          showReopen: comment.isResolved,
                          onTap: () => widget.onSelectComment(comment.id),
                          onResolve: () => widget.onToggleResolveComment(comment.id),
                          onReply: (body) => widget.onReplyComment(comment.id, body),
                          onToggleReaction: (emoji) => widget.onToggleReaction(comment.id, emoji),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _SidebarTabHeader extends StatelessWidget {
  const _SidebarTabHeader({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? DocsThemeData.activeTabIndicatorBlue : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: DocsThemeData.uiFontFamily,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? DocsThemeData.activeTabIndicatorBlue : DocsThemeData.chromeMutedInk,
          ),
        ),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? DocsThemeData.toolbarButtonSelected : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? DocsThemeData.primaryBlue : DocsThemeData.pageSheetBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: DocsThemeData.uiFontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: selected ? DocsThemeData.activeTabIndicatorBlue : DocsThemeData.chromeInk,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(Icons.arrow_drop_down, size: 15, color: DocsThemeData.chromeInk),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 4. Docked 300px `Table properties` Sidebar (`S10`)
// =============================================================================

class DocsTablePropertiesSidebar extends StatefulWidget {
  const DocsTablePropertiesSidebar({
    super.key,
    required this.tableNode,
    required this.onUpdateTable,
    required this.onClose,
  });

  final DocsTableNode tableNode;
  final ValueChanged<DocsTableNode> onUpdateTable;
  final VoidCallback onClose;

  @override
  State<DocsTablePropertiesSidebar> createState() => _DocsTablePropertiesSidebarState();
}

class _DocsTablePropertiesSidebarState extends State<DocsTablePropertiesSidebar> {
  final _expandedSections = <String>{};

  void _toggleSection(String key) {
    setState(() {
      if (!_expandedSections.remove(key)) {
        _expandedSections.add(key);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tableNode = widget.tableNode;
    final onUpdateTable = widget.onUpdateTable;

    return Container(
      key: const Key("docs_table_properties_sidebar"),
      width: DocsThemeData.rightSidebarWidth,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: DocsThemeData.sidebarDivider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
            child: Row(
              children: [
                const Icon(Icons.table_chart_outlined, size: 19, color: DocsThemeData.primaryBlue),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    "Table properties",
                    style: TextStyle(
                      fontFamily: DocsThemeData.uiFontFamily,
                      fontFamilyFallback: DocsThemeData.uiFontFallback,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w400,
                      color: DocsThemeData.chromeTitleInk,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key("docs_table_properties_close"),
                  icon: const Icon(Icons.close, size: 18, color: DocsThemeData.chromeInk),
                  onPressed: widget.onClose,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: DocsThemeData.sidebarDivider),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                _TablePropertiesAccordionSection(
                  sectionKey: const Key("docs_tp_section_quick_layouts"),
                  title: "Quick layouts",
                  expanded: _expandedSections.contains("quick_layouts"),
                  onToggle: () => _toggleSection("quick_layouts"),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _QuickLayoutTile(
                        tileKey: const Key("docs_tp_layout_black_header"),
                        label: "Black header",
                        headerColor: const Color(0xFF000000),
                        headerInkColor: Colors.white,
                        borderColor: const Color(0xFF202124),
                        selected: tableNode.hasStyledHeaderRow && tableNode.headerBackgroundColor == const Color(0xFF000000),
                        onTap: () => onUpdateTable(
                          tableNode.copyTableWith(
                            hasHeaderRow: true,
                            borderColor: const Color(0xFF202124),
                            borderWidth: 1.0,
                            headerBackgroundColor: const Color(0xFF000000),
                            headerTextColor: Colors.white,
                          ),
                        ),
                      ),
                      _QuickLayoutTile(
                        tileKey: const Key("docs_tp_layout_blue_accent"),
                        label: "Blue accent",
                        headerColor: const Color(0xFFD2E2FD),
                        headerInkColor: const Color(0xFF0B57D0),
                        borderColor: const Color(0xFF90B8F8),
                        selected: tableNode.hasStyledHeaderRow && tableNode.headerBackgroundColor == const Color(0xFFD2E2FD),
                        onTap: () => onUpdateTable(
                          tableNode.copyTableWith(
                            hasHeaderRow: true,
                            borderColor: const Color(0xFF90B8F8),
                            borderWidth: 1.0,
                            headerBackgroundColor: const Color(0xFFD2E2FD),
                            headerTextColor: const Color(0xFF0B57D0),
                          ),
                        ),
                      ),
                      _QuickLayoutTile(
                        tileKey: const Key("docs_tp_layout_shaded_header"),
                        label: "Shaded header",
                        headerColor: DocsThemeData.tableBuildingBlockHeaderBg,
                        headerInkColor: DocsThemeData.bodyTextPrimary,
                        borderColor: DocsThemeData.tableBorderSubtle,
                        selected: tableNode.hasStyledHeaderRow &&
                            tableNode.headerBackgroundColor == DocsThemeData.tableBuildingBlockHeaderBg,
                        onTap: () => onUpdateTable(
                          tableNode.copyTableWith(
                            hasHeaderRow: true,
                            borderColor: DocsThemeData.tableBorderSubtle,
                            borderWidth: 1.0,
                            headerBackgroundColor: DocsThemeData.tableBuildingBlockHeaderBg,
                            headerTextColor: DocsThemeData.bodyTextPrimary,
                          ),
                        ),
                      ),
                      _QuickLayoutTile(
                        tileKey: const Key("docs_tp_layout_plain"),
                        label: "Standard",
                        headerColor: Colors.white,
                        headerInkColor: DocsThemeData.bodyTextPrimary,
                        borderColor: DocsThemeData.tableBorderDefault,
                        selected: !tableNode.hasStyledHeaderRow && tableNode.borderWidth > 0,
                        onTap: () => onUpdateTable(
                          tableNode.copyTableWith(
                            hasHeaderRow: false,
                            borderColor: DocsThemeData.tableBorderDefault,
                            borderWidth: 1.0,
                            clearHeaderBg: true,
                            clearHeaderText: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _TablePropertiesAccordionSection(
                  sectionKey: const Key("docs_tp_section_table"),
                  title: "Table",
                  expanded: _expandedSections.contains("table"),
                  onToggle: () => _toggleSection("table"),
                  child: Row(
                    children: [
                      Expanded(
                        child: _DocsSidebarActionButton(
                          buttonKey: const Key("docs_tp_add_row"),
                          icon: Icons.add,
                          label: "Add row",
                          onTap: () => onUpdateTable(tableNode.withInsertedRow(tableNode.rowCount)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _DocsSidebarActionButton(
                          buttonKey: const Key("docs_tp_add_col"),
                          icon: Icons.view_column_outlined,
                          label: "Add col",
                          onTap: () => onUpdateTable(tableNode.withInsertedColumn(tableNode.columnCount)),
                        ),
                      ),
                    ],
                  ),
                ),
                _TablePropertiesAccordionSection(
                  sectionKey: const Key("docs_tp_section_column"),
                  title: "Column",
                  expanded: _expandedSections.contains("column"),
                  onToggle: () => _toggleSection("column"),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _DocsCompactOptionPill(
                        label: "Distribute evenly",
                        selected: tableNode.columnWeights == null,
                        onTap: () => onUpdateTable(
                          tableNode.copyTableWith(
                            columnWeights: List<double>.filled(tableNode.columnCount, 1.0),
                          ),
                        ),
                      ),
                      if (tableNode.columnCount == 3)
                        _DocsCompactOptionPill(
                          label: "Wide notes",
                          selected: tableNode.columnWeights != null &&
                              tableNode.columnWeights!.length == 3 &&
                              tableNode.columnWeights![2] > 1.3,
                          onTap: () => onUpdateTable(
                            tableNode.copyTableWith(columnWeights: const [1.05, 0.72, 1.53]),
                          ),
                        ),
                    ],
                  ),
                ),
                _TablePropertiesAccordionSection(
                  sectionKey: const Key("docs_tp_section_row"),
                  title: "Row",
                  expanded: _expandedSections.contains("row"),
                  onToggle: () => _toggleSection("row"),
                  child: Column(
                    children: [
                      _DocsSidebarCheckboxRow(
                        label: "Pin header row",
                        value: tableNode.pinHeaderRow,
                        onChanged: (v) => onUpdateTable(tableNode.copyTableWith(pinHeaderRow: v)),
                      ),
                      const SizedBox(height: 6),
                      _DocsSidebarCheckboxRow(
                        label: "Style header row",
                        value: tableNode.hasHeaderRow,
                        onChanged: (v) => onUpdateTable(tableNode.copyTableWith(hasHeaderRow: v)),
                      ),
                    ],
                  ),
                ),
                _TablePropertiesAccordionSection(
                  sectionKey: const Key("docs_tp_section_cell"),
                  title: "Cell",
                  expanded: _expandedSections.contains("cell"),
                  onToggle: () => _toggleSection("cell"),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Cell padding",
                        style: TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontSize: 12,
                          color: DocsThemeData.chromeMutedInk,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final px in const [4.0, 6.0, 8.0, 10.0, 12.0])
                            _DocsCompactOptionPill(
                              pillKey: Key("docs_tp_padding_${px.round()}"),
                              label: "${px.round()} px",
                              selected: (tableNode.cellPadding - px).abs() < 0.5,
                              onTap: () => onUpdateTable(tableNode.copyTableWith(cellPadding: px)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                _TablePropertiesAccordionSection(
                  sectionKey: const Key("docs_tp_section_color"),
                  title: "Color",
                  expanded: _expandedSections.contains("color"),
                  onToggle: () => _toggleSection("color"),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Table border",
                        style: TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontSize: 12,
                          color: DocsThemeData.chromeMutedInk,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final swatch in const [
                            (key: "black", color: Color(0xFF202124)),
                            (key: "gray", color: Color(0xFFBDBDBD)),
                            (key: "subtle", color: Color(0xFFDADCE0)),
                            (key: "blue", color: Color(0xFF90B8F8)),
                            (key: "green", color: Color(0xFF81C995)),
                          ])
                            _ColorSwatchDot(
                              swatchKey: Key("docs_tp_border_color_${swatch.key}"),
                              color: swatch.color,
                              selected: tableNode.borderColor == swatch.color,
                              onTap: () => onUpdateTable(
                                tableNode.copyTableWith(
                                  borderColor: swatch.color,
                                  borderWidth: tableNode.borderWidth == 0 ? 1.0 : tableNode.borderWidth,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 5,
                        runSpacing: 6,
                        children: [
                          for (final width in const [0.0, 0.75, 1.0, 1.5, 2.25])
                            _DocsCompactOptionPill(
                              pillKey: Key("docs_tp_border_width_${width.toString().replaceAll('.', '_')}"),
                              label: "${width == width.roundToDouble() ? width.round() : width} pt",
                              selected: (tableNode.borderWidth - width).abs() < 0.05,
                              onTap: () => onUpdateTable(tableNode.copyTableWith(borderWidth: width)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        "Header background",
                        style: TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontSize: 12,
                          color: DocsThemeData.chromeMutedInk,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final preset in const [
                            (key: "black", bg: Color(0xFF000000), ink: Colors.white),
                            (key: "gray", bg: Color(0xFFF1F3F4), ink: DocsThemeData.bodyTextPrimary),
                            (key: "blue", bg: Color(0xFFD2E2FD), ink: Color(0xFF0B57D0)),
                            (key: "green", bg: Color(0xFFD4EDBB), ink: Color(0xFF006A43)),
                            (key: "yellow", bg: Color(0xFFFEF7E0), ink: Color(0xFF594300)),
                            (key: "white", bg: Colors.white, ink: DocsThemeData.bodyTextPrimary),
                          ])
                            _ColorSwatchDot(
                              swatchKey: Key("docs_tp_header_bg_${preset.key}"),
                              color: preset.bg,
                              selected: tableNode.hasStyledHeaderRow && tableNode.headerBackgroundColor == preset.bg,
                              onTap: () => onUpdateTable(
                                tableNode.copyTableWith(
                                  hasHeaderRow: preset.bg != Colors.white,
                                  headerBackgroundColor: preset.bg,
                                  headerTextColor: preset.ink,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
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

class _TablePropertiesAccordionSection extends StatelessWidget {
  const _TablePropertiesAccordionSection({
    required this.sectionKey,
    required this.title,
    required this.expanded,
    required this.onToggle,
    required this.child,
  });

  final Key sectionKey;
  final String title;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            key: sectionKey,
            onTap: onToggle,
            hoverColor: const Color(0xFFE8EAED),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Icon(
                    expanded ? Icons.expand_more : Icons.chevron_right,
                    size: 18,
                    color: DocsThemeData.chromeTitleInk,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: DocsThemeData.uiFontFamily,
                      fontFamilyFallback: DocsThemeData.uiFontFallback,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: DocsThemeData.chromeTitleInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (expanded)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
            child: child,
          ),
      ],
    );
  }
}

class _QuickLayoutTile extends StatelessWidget {
  const _QuickLayoutTile({
    this.tileKey,
    required this.label,
    required this.headerColor,
    required this.headerInkColor,
    required this.borderColor,
    this.selected = false,
    required this.onTap,
  });

  final Key? tileKey;
  final String label;
  final Color headerColor;
  final Color headerInkColor;
  final Color borderColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final effectiveBorder = borderColor == Colors.transparent ? const Color(0xFFE0E0E0) : borderColor;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        key: tileKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        hoverColor: const Color(0xFFF1F3F4),
        child: Container(
          width: 124,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? DocsThemeData.primaryBlue : DocsThemeData.pageSheetBorder,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 30,
                decoration: BoxDecoration(
                  border: Border.all(color: effectiveBorder, width: 0.9),
                ),
                child: Column(
                  children: [
                    Container(
                      height: 11,
                      color: headerColor,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          Container(width: 18, height: 2.5, color: headerInkColor.withValues(alpha: 0.7)),
                          const SizedBox(width: 6),
                          Container(width: 14, height: 2.5, color: headerInkColor.withValues(alpha: 0.55)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border(right: BorderSide(color: effectiveBorder, width: 0.7)),
                              ),
                            ),
                          ),
                          Expanded(child: Container(color: Colors.white)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                style: TextStyle(
                  fontFamily: DocsThemeData.uiFontFamily,
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                  color: selected ? DocsThemeData.primaryBlue : DocsThemeData.chromeInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DocsSidebarActionButton extends StatelessWidget {
  const _DocsSidebarActionButton({
    this.buttonKey,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final Key? buttonKey;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        key: buttonKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        hoverColor: const Color(0xFFF1F3F4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: DocsThemeData.pageSheetBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14.5, color: DocsThemeData.chromeInk),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: DocsThemeData.uiFontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: DocsThemeData.chromeTitleInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DocsCompactOptionPill extends StatelessWidget {
  const _DocsCompactOptionPill({
    this.pillKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key? pillKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFE8F0FE) : Colors.white,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        key: pillKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        hoverColor: const Color(0xFFF1F3F4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: selected ? DocsThemeData.primaryBlue : DocsThemeData.pageSheetBorder,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: DocsThemeData.uiFontFamily,
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
              color: selected ? DocsThemeData.primaryBlue : DocsThemeData.chromeInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _DocsSidebarCheckboxRow extends StatelessWidget {
  const _DocsSidebarCheckboxRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: value ? DocsThemeData.primaryBlue : Colors.white,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(
                  color: value ? DocsThemeData.primaryBlue : DocsThemeData.chromeMutedInk,
                  width: 1.4,
                ),
              ),
              child: value ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                fontFamily: DocsThemeData.uiFontFamily,
                fontSize: 13,
                color: DocsThemeData.chromeTitleInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorSwatchDot extends StatelessWidget {
  const _ColorSwatchDot({
    this.swatchKey,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Key? swatchKey;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = color.computeLuminance() < 0.35;
    return InkWell(
      key: swatchKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? DocsThemeData.primaryBlue : const Color(0xFFDADCE0),
            width: selected ? 2.0 : 1.0,
          ),
        ),
        child: selected
            ? Icon(Icons.check, size: 13, color: isDark ? Colors.white : DocsThemeData.primaryBlue)
            : null,
      ),
    );
  }
}

// =============================================================================
// 5. Docked 320px `Image options` Sidebar (`S14`)
// =============================================================================

class DocsImageOptionsSidebar extends StatefulWidget {
  const DocsImageOptionsSidebar({
    super.key,
    required this.imageNode,
    required this.onUpdateImage,
    required this.onClose,
  });

  final DocsImageNode imageNode;
  final ValueChanged<DocsImageNode> onUpdateImage;
  final VoidCallback onClose;

  @override
  State<DocsImageOptionsSidebar> createState() => _DocsImageOptionsSidebarState();
}

class _DocsImageOptionsSidebarState extends State<DocsImageOptionsSidebar> {
  late TextEditingController _captionController;
  late TextEditingController _altController;

  @override
  void initState() {
    super.initState();
    _captionController = TextEditingController(text: widget.imageNode.caption);
    _altController = TextEditingController(text: widget.imageNode.altText);
  }

  @override
  void didUpdateWidget(covariant DocsImageOptionsSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageNode.id != widget.imageNode.id) {
      _captionController.text = widget.imageNode.caption;
      _altController.text = widget.imageNode.altText;
    }
  }

  @override
  void dispose() {
    _captionController.dispose();
    _altController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final img = widget.imageNode;
    return Container(
      key: const Key("docs_image_options_sidebar"),
      width: DocsThemeData.rightSidebarWidth,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: DocsThemeData.sidebarDivider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            child: Row(
              children: [
                const Icon(Icons.image_outlined, size: 18, color: DocsThemeData.primaryBlue),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    "Image options",
                    style: TextStyle(
                      fontFamily: DocsThemeData.uiFontFamily,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w500,
                      color: DocsThemeData.chromeTitleInk,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 19),
                  onPressed: widget.onClose,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: DocsThemeData.sidebarDivider),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  "Size (${img.width.round()} × ${img.height.round()} px)",
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: DocsThemeData.chromeInk),
                ),
                Slider(
                  value: img.width.clamp(160.0, 620.0),
                  min: 160,
                  max: 620,
                  onChanged: (w) {
                    final ratio = img.height / img.width;
                    widget.onUpdateImage(img.copyImageWith(width: w, height: (w * ratio).clamp(90.0, 420.0)));
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  "Text wrapping",
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: DocsThemeData.chromeInk),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final mode in DocsImageWrapMode.values)
                      ChoiceChip(
                        label: Text(switch (mode) {
                          DocsImageWrapMode.inline => "In line",
                          DocsImageWrapMode.wrapText => "Wrap text",
                          DocsImageWrapMode.breakText => "Break text",
                          DocsImageWrapMode.behindText => "Behind text",
                          DocsImageWrapMode.inFrontOfText => "In front",
                        }),
                        selected: img.wrapMode == mode,
                        onSelected: (_) => widget.onUpdateImage(img.copyImageWith(wrapMode: mode)),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  "Alignment",
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: DocsThemeData.chromeInk),
                ),
                const SizedBox(height: 8),
                SegmentedButton<TextAlign>(
                  segments: const [
                    ButtonSegment(value: TextAlign.left, icon: Icon(Icons.format_align_left, size: 16)),
                    ButtonSegment(value: TextAlign.center, icon: Icon(Icons.format_align_center, size: 16)),
                    ButtonSegment(value: TextAlign.right, icon: Icon(Icons.format_align_right, size: 16)),
                  ],
                  selected: {img.alignment},
                  onSelectionChanged: (s) => widget.onUpdateImage(img.copyImageWith(alignment: s.first)),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _captionController,
                  onChanged: (v) => widget.onUpdateImage(img.copyImageWith(caption: v)),
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: "Caption",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _altController,
                  onChanged: (v) => widget.onUpdateImage(img.copyImageWith(altText: v)),
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: "Alt text",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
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

Widget _buildReactionGlyph(String emoji, {double size = 12.5}) {
  final (IconData? icon, Color color) = switch (emoji) {
    "👍" => (Icons.thumb_up_rounded, const Color(0xFFF29900)),
    "🔥" => (Icons.local_fire_department_rounded, const Color(0xFFEA4335)),
    "❤️" => (Icons.favorite_rounded, const Color(0xFFE91E63)),
    "🎉" => (Icons.celebration_rounded, const Color(0xFF9334E6)),
    "✅" => (Icons.check_circle_rounded, const Color(0xFF1E8E3E)),
    "👀" => (Icons.visibility_rounded, const Color(0xFF1A73E8)),
    _ => (null, DocsThemeData.chromeInk),
  };

  if (icon != null) {
    return Icon(icon, size: size, color: color);
  }

  return Text(
    emoji,
    style: TextStyle(
      fontSize: size - 1.0,
      fontFamilyFallback: DocsThemeData.uiFontFallback,
    ),
  );
}

Widget _buildCommentRichText(String text, TextStyle baseStyle) {
  final mentionPattern = RegExp(r"@[A-Z][a-zA-Z]+(?:\s+[A-Z][a-zA-Z]+)?");
  final spans = <TextSpan>[];
  var cursor = 0;
  for (final match in mentionPattern.allMatches(text)) {
    if (match.start > cursor) {
      spans.add(TextSpan(text: text.substring(cursor, match.start)));
    }
    spans.add(
      TextSpan(
        text: match.group(0),
        style: baseStyle.copyWith(
          color: DocsThemeData.primaryBlue,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
    cursor = match.end;
  }
  if (cursor < text.length) {
    spans.add(TextSpan(text: text.substring(cursor)));
  }
  return Text.rich(
    TextSpan(style: baseStyle, children: spans),
  );
}
