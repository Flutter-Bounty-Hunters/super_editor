import "dart:async";

import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/features/composer/antigravity_composer.dart";
import "package:antigravity/infrastructure/theme/antigravity_icons.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";

/// Center Conversation Stream (`#070709`) + top header + turn navigator + docked Composer
/// matching `S01`, `S02`, `S03`, `S12`, and `C01`.
class AntigravityConversationStream extends StatefulWidget {
  const AntigravityConversationStream({
    super.key,
    required this.controller,
    this.conversationOverride,
    this.isSecondarySplitPane = false,
  });

  final AntigravityWorkspaceController controller;
  final AntigravityConversation? conversationOverride;
  final bool isSecondarySplitPane;

  @override
  State<AntigravityConversationStream> createState() => _AntigravityConversationStreamState();
}

class _AntigravityConversationStreamState extends State<AntigravityConversationStream> {
  final _scrollController = ScrollController();
  final GlobalKey _streamStackKey = GlobalKey();
  final Map<String, GlobalKey> _turnKeys = {};
  final Set<String> _expandedWorkTurns = {};
  final Map<String, bool> _feedbackVotes = {}; // true = up, false = down
  String? _activeForkMenuTurnId;

  String? _selectedReplyText;
  Offset? _quotePillLocalAnchor;
  VoidCallback? _clearActiveReplySelection;
  String? _lastObservedConversationId;
  var _lastObservedTurnCount = 0;
  var _lastObservedPendingCommentCount = 0;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _syncScrollWithConversation(AntigravityConversation conv, int pendingCommentCount) {
    final prevConvId = _lastObservedConversationId;
    final prevTurnCount = _lastObservedTurnCount;
    final prevPendingComments = _lastObservedPendingCommentCount;
    _lastObservedConversationId = conv.id;
    _lastObservedTurnCount = conv.turns.length;
    _lastObservedPendingCommentCount = pendingCommentCount;

    if (prevConvId == null) {
      return;
    }

    if (prevConvId != conv.id || conv.turns.length < prevTurnCount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      });
    } else if (conv.turns.length > prevTurnCount || pendingCommentCount > prevPendingComments) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) {
          final target = _scrollController.position.maxScrollExtent;
          if (target > _scrollController.offset) {
            unawaited(
              _scrollController.animateTo(
                target,
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
              ),
            );
          }
        }
      });
    }
  }

  void _onReplySelectionChanged({
    required String selectedText,
    required Offset globalAnchor,
    required VoidCallback clearSelection,
  }) {
    final stackBox = _streamStackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || !stackBox.hasSize) {
      return;
    }
    final localAnchor = stackBox.globalToLocal(globalAnchor);
    if (_clearActiveReplySelection != null && _clearActiveReplySelection != clearSelection) {
      _clearActiveReplySelection!.call();
    }
    setState(() {
      _selectedReplyText = selectedText;
      _quotePillLocalAnchor = localAnchor;
      _clearActiveReplySelection = clearSelection;
    });
  }

  void _onReplySelectionCleared(VoidCallback clearSelection) {
    if (_clearActiveReplySelection != clearSelection) {
      return;
    }
    if (_selectedReplyText != null || _quotePillLocalAnchor != null) {
      setState(() {
        _selectedReplyText = null;
        _quotePillLocalAnchor = null;
        _clearActiveReplySelection = null;
      });
    }
  }

  void _quoteSelectedReply() {
    final text = _selectedReplyText;
    if (text == null || text.trim().isEmpty) {
      return;
    }
    final clear = _clearActiveReplySelection;
    setState(() {
      _selectedReplyText = null;
      _quotePillLocalAnchor = null;
      _clearActiveReplySelection = null;
    });
    clear?.call();
    widget.controller.addQuotedContext(
      sourceLabel: "",
      quotedText: text,
    );
  }

  void _scrollToTurn(String turnId) {
    final key = _turnKeys[turnId];
    final ctx = key?.currentContext;
    if (ctx != null) {
      unawaited(
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final conv = widget.conversationOverride ?? c.activeConversation;
    final project = c.projectById(conv.projectId) ?? c.activeProject;
    _syncScrollWithConversation(conv, c.pendingComments.length);
    final hasExpandedComposer =
        c.pendingComments.isNotEmpty || c.pendingQuotes.isNotEmpty || c.pendingAttachments.isNotEmpty;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyL, meta: true): _quoteSelectedReply,
        const SingleActivator(LogicalKeyboardKey.keyL, control: true): _quoteSelectedReply,
      },
      child: ColoredBox(
        color: AntigravityColors.canvasPrimary,
        child: Column(
          children: [
            // Secondary split pane compact header bar (primary pane uses the unified 40px window top bar)
            if (widget.isSecondarySplitPane)
              _SecondarySplitHeaderBar(
                controller: c,
                conversation: conv,
                project: project,
              ),
            // Stream + left turn navigator + floating bottom composer (popovers overlay the stream cleanly)
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final composerMaxHeight = (constraints.maxHeight - 16).clamp(120.0, double.infinity);
                  return Stack(
                    key: _streamStackKey,
                    children: [
                      if (conv.turns.isEmpty)
                        Padding(
                          padding: EdgeInsets.only(bottom: widget.isSecondarySplitPane ? 0 : 112),
                          child: _EmptyConversationState(project: project),
                        )
                      else
                        Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: AntigravityLayout.conversationMaxWidth),
                            child: ListView.builder(
                              controller: _scrollController,
                              padding: EdgeInsets.fromLTRB(
                                22,
                                24,
                                15,
                                widget.isSecondarySplitPane
                                    ? 24
                                    : hasExpandedComposer
                                        ? 182
                                        : 132,
                              ),
                              itemCount: conv.turns.length + (conv.forkedFromTitle != null ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (conv.forkedFromTitle != null && index == 0) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: AntigravityColors.elevatedCard,
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(color: AntigravityColors.hairlineBorder),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.call_split_rounded,
                                              size: 13,
                                              color: AntigravityColors.textMuted,
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                "Forked from ${conv.forkedFromTitle}",
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: AntigravityColors.textMuted,
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                final turn = conv.turns[index - (conv.forkedFromTitle != null ? 1 : 0)];
                                final turnKey = _turnKeys.putIfAbsent(turn.id, GlobalKey.new);
                                return KeyedSubtree(
                                  key: turnKey,
                                  child: Padding(
                                    padding: EdgeInsets.only(bottom: turn.isUser ? 38 : 36),
                                    child: turn.isUser
                                        ? _UserTurnBubble(turn: turn)
                                        : _AgentTurnView(
                                            controller: c,
                                            conversation: conv,
                                            turn: turn,
                                            isWorkExpanded: _expandedWorkTurns.contains(turn.id),
                                            onToggleWorkExpanded: () {
                                              setState(() {
                                                if (!_expandedWorkTurns.add(turn.id)) {
                                                  _expandedWorkTurns.remove(turn.id);
                                                }
                                              });
                                            },
                                            vote: _feedbackVotes[turn.id],
                                            onVote: (isUp) => setState(() => _feedbackVotes[turn.id] = isUp),
                                            showForkMenu: _activeForkMenuTurnId == turn.id,
                                            onToggleForkMenu: () {
                                              setState(() {
                                                _activeForkMenuTurnId =
                                                    _activeForkMenuTurnId == turn.id ? null : turn.id;
                                              });
                                            },
                                            onFork: ({required bool newWorktree}) {
                                              setState(() => _activeForkMenuTurnId = null);
                                              c.forkConversation(
                                                sourceConversationId: conv.id,
                                                upToTurnId: turn.id,
                                                newGitWorktree: newWorktree,
                                              );
                                            },
                                            onReplySelectionChanged: _onReplySelectionChanged,
                                            onReplySelectionCleared: _onReplySelectionCleared,
                                          ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                    // Left-edge turn navigator dots (only when scrolled / long multi-turn conversation)
                    if (conv.turns.length > 4)
                      Positioned(
                        left: 8,
                        top: 140,
                        child: Column(
                          children: [
                            for (var i = 0; i < conv.turns.length; i++)
                              if (conv.turns[i].isUser)
                                Tooltip(
                                  message: conv.turns[i].markdownText.length > 48
                                      ? "${conv.turns[i].markdownText.substring(0, 48)}…"
                                      : conv.turns[i].markdownText,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: () => _scrollToTurn(conv.turns[i].id),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                                      child: Container(
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: i == 0
                                              ? AntigravityColors.textPrimary
                                              : const Color(0xFF45464F),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    // Subtle bottom scrim + Docked Composer (`x=268..885, bottom=1060`)
                    if (!widget.isSecondarySplitPane)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: IgnorePointer(
                          child: Container(
                            height: (c.pendingQuotes.isNotEmpty || c.pendingAttachments.isNotEmpty) ? 152 : 112,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  AntigravityColors.canvasPrimary.withValues(alpha: 0.0),
                                  AntigravityColors.canvasPrimary.withValues(alpha: 0.92),
                                  AntigravityColors.canvasPrimary,
                                ],
                                stops: const [0.0, 0.45, 1.0],
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (!widget.isSecondarySplitPane)
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 11,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: AntigravityLayout.conversationMaxWidth,
                              maxHeight: composerMaxHeight,
                            ),
                            child: AntigravityPromptComposer(controller: c),
                          ),
                        ),
                      ),
                    // Floating `Quote ⌘L` selection action pill anchored next to selected agent reply text (`S07`)
                    if (!widget.isSecondarySplitPane &&
                        _selectedReplyText != null &&
                        _quotePillLocalAnchor != null)
                      Positioned(
                        left: (_quotePillLocalAnchor!.dx - 16).clamp(
                          16.0,
                          (constraints.maxWidth - 104.0).clamp(16.0, double.infinity),
                        ),
                        top: (_quotePillLocalAnchor!.dy + 6).clamp(
                          12.0,
                          (constraints.maxHeight - 134.0).clamp(12.0, double.infinity),
                        ),
                        child: TextFieldTapRegion(
                          child: _FloatingQuotePill(
                            key: const Key("antigravity_stream_quote_pill"),
                            onTap: _quoteSelectedReply,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SecondarySplitHeaderBar extends StatelessWidget {
  const _SecondarySplitHeaderBar({
    required this.controller,
    required this.conversation,
    required this.project,
  });

  final AntigravityWorkspaceController controller;
  final AntigravityConversation conversation;
  final AntigravityProject project;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: AntigravityColors.canvasPrimary,
        border: Border(
          bottom: BorderSide(color: AntigravityColors.dividerSubtle),
        ),
      ),
      child: Row(
        children: [
          Text(
            "${project.name} / ",
            style: const TextStyle(color: AntigravityColors.textMuted, fontSize: 12),
          ),
          Expanded(
            child: Text(
              conversation.title,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AntigravityColors.textBody,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Tooltip(
            message: "Close Split View",
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: controller.closeSplitView,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 15, color: AntigravityColors.textMuted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyConversationState extends StatelessWidget {
  const _EmptyConversationState({required this.project});

  final AntigravityProject project;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AntigravityLogoMark(size: 36),
          const SizedBox(height: 14),
          Text(
            project.name,
            style: const TextStyle(
              color: AntigravityColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            project.rootPath,
            style: const TextStyle(
              color: AntigravityColors.textMuted,
              fontSize: 12.5,
              fontFamily: AntigravityTypography.monoFamily,
            ),
          ),
        ],
      ),
    );
  }
}

class _UserTurnBubble extends StatelessWidget {
  const _UserTurnBubble({required this.turn});

  final ConversationTurn turn;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxBubbleWidth = (constraints.maxWidth * 0.86).clamp(240.0, 560.0);
        final spans = <InlineSpan>[];

        const bodyTextStyle = TextStyle(
          color: AntigravityColors.textBody,
          fontSize: 13.0,
          height: 1.48,
        );

        InlineSpan chipToSpan(PromptChip chip, {double leftPadding = 0, double rightPadding = 4}) {
          return WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: EdgeInsets.only(left: leftPadding, right: rightPadding),
              child: AntigravityInlineTokenWidget(
                label: chip.label,
                isCommand: chip.isCommand,
                isFolder: chip.mentionKind == MentionItemKind.folder,
                isRule: chip.mentionKind == MentionItemKind.rule,
                isPlugin: chip.mentionKind == MentionItemKind.plugin,
                isConversation: chip.mentionKind == MentionItemKind.conversation,
                fontSize: 13.0,
                fontWeight: chip.isCommand ? FontWeight.w600 : FontWeight.w500,
                iconSize: chip.isCommand ? 13.5 : 12.5,
              ),
            ),
          );
        }

        if (turn.inlineSegments.isNotEmpty) {
          for (final segment in turn.inlineSegments) {
            switch (segment) {
              case PromptTextSegment(:final text):
                spans.add(TextSpan(text: text, style: bodyTextStyle));
              case PromptChipSegment(:final chip):
                spans.add(
                  chipToSpan(
                    chip,
                    leftPadding: chip.isCommand ? 0 : 2,
                    rightPadding: 2.5,
                  ),
                );
            }
          }
        } else {
          for (final cmd in turn.commandChips) {
            spans.add(chipToSpan(cmd, rightPadding: 6));
          }
          for (final m in turn.mentionChips) {
            spans.add(chipToSpan(m, rightPadding: 6));
          }
          spans.add(TextSpan(text: turn.markdownText, style: bodyTextStyle));
        }

        return Align(
          alignment: Alignment.centerRight,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxBubbleWidth),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF131317),
                borderRadius: BorderRadius.circular(AntigravityLayout.userBubbleRadius),
                border: Border.all(color: const Color(0xFF222227)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (turn.quotedChips.isNotEmpty) ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final q in turn.quotedChips)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1B1C22),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(color: const Color(0xFF2D2E38)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.format_quote_rounded,
                                  size: 13,
                                  color: Color(0xFF91939E),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    q.sourceLabel.trim().isEmpty
                                        ? '"${q.quotedText}"'
                                        : "${q.sourceLabel}: ${q.quotedText}",
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFFC4C6D0),
                                      fontSize: 12,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  SelectableText.rich(TextSpan(children: spans)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

typedef _ReplySelectionCallback = void Function({
  required String selectedText,
  required Offset globalAnchor,
  required VoidCallback clearSelection,
});

class _AgentTurnView extends StatelessWidget {
  const _AgentTurnView({
    required this.controller,
    required this.conversation,
    required this.turn,
    required this.isWorkExpanded,
    required this.onToggleWorkExpanded,
    required this.vote,
    required this.onVote,
    required this.showForkMenu,
    required this.onToggleForkMenu,
    required this.onFork,
    required this.onReplySelectionChanged,
    required this.onReplySelectionCleared,
  });

  final AntigravityWorkspaceController controller;
  final AntigravityConversation conversation;
  final ConversationTurn turn;
  final bool isWorkExpanded;
  final VoidCallback onToggleWorkExpanded;
  final bool? vote;
  final ValueChanged<bool> onVote;
  final bool showForkMenu;
  final VoidCallback onToggleForkMenu;
  final void Function({required bool newWorktree}) onFork;
  final _ReplySelectionCallback onReplySelectionChanged;
  final ValueChanged<VoidCallback> onReplySelectionCleared;

  @override
  Widget build(BuildContext context) {
    final artifact = turn.artifactCardId == null
        ? null
        : controller.artifactById(turn.artifactCardId!, conversation: conversation);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Optional Proceeded banner (`S02`, `S12`)
        if (turn.proceededArtifactId != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF121216),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AntigravityColors.cardBorder),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  size: 15,
                  color: AntigravityColors.textSecondary,
                ),
                const SizedBox(width: 8),
                if (turn.proceededCommentCount > 0) ...[
                  Expanded(
                    child: Text(
                      "Proceeded with ${turn.proceededCommentCount} ${turn.proceededCommentCount == 1 ? 'comment' : 'comments'}",
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AntigravityColors.textBody,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ] else ...[
                  const Text(
                    "Proceeded with",
                    style: TextStyle(
                      color: AntigravityColors.textBody,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(4),
                      onTap: () => controller.openArtifactTab(turn.proceededArtifactId!),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.description_outlined, size: 13.5, color: AntigravityColors.linkBlue),
                          SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              "Implementation Plan",
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AntigravityColors.linkBlue,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        // Expandable `Worked for Ns ›` trace (`S02`, `S03`)
        if (turn.workedForLabel != null) ...[
          InkWell(
            key: Key("antigravity_work_steps_toggle_${turn.id}"),
            borderRadius: BorderRadius.circular(6),
            onTap: turn.workSteps.isNotEmpty ? onToggleWorkExpanded : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    turn.workedForLabel!,
                    style: const TextStyle(
                      color: AntigravityColors.textMuted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (turn.workSteps.isNotEmpty) ...[
                    const SizedBox(width: 3),
                    Icon(
                      isWorkExpanded
                          ? Icons.keyboard_arrow_down_rounded
                          : Icons.chevron_right_rounded,
                      size: 15,
                      color: AntigravityColors.textMuted,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (turn.workSteps.isNotEmpty)
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: isWorkExpanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: AntigravityColors.codeBlockBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AntigravityColors.dividerSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final step in turn.workSteps)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.only(top: 3),
                                      child: Icon(Icons.check_rounded, size: 13, color: AntigravityColors.diffStatAdd),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            step.title,
                                            style: const TextStyle(
                                              color: AntigravityColors.textBody,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          Text(
                                            step.detail,
                                            style: const TextStyle(
                                              color: AntigravityColors.textMuted,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      step.durationLabel,
                                      style: const TextStyle(
                                        color: AntigravityColors.textMuted,
                                        fontSize: 11,
                                        fontFamily: AntigravityTypography.monoFamily,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          const SizedBox(height: 8),
        ],
        // Agent reply body with inline code, bold, clickable file/artifact refs
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: _AgentMarkdownReply(
            turnId: turn.id,
            markdown: turn.markdownText,
            onOpenFile: controller.openFileTab,
            onOpenArtifact: controller.openArtifactTab,
            onReplySelectionChanged: onReplySelectionChanged,
            onReplySelectionCleared: onReplySelectionCleared,
          ),
        ),
        // Inline Artifact Card (`S03`, `S12`)
        if (artifact != null) ...[
          const SizedBox(height: 12),
          _InlineArtifactCard(
            artifact: artifact,
            onOpen: () => controller.openArtifactTab(artifact.id),
            onProceed: () => controller.proceedWithArtifact(artifact.id),
          ),
        ],
        // Modified files summary strip (`S12`)
        if (turn.filesChangedCount > 0) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 9, 10, 9),
            decoration: BoxDecoration(
              color: const Color(0xFF0C0C10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AntigravityColors.cardBorder),
            ),
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    "${turn.filesChangedCount} files changed",
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AntigravityColors.textBody,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  "+${turn.linesAdded}",
                  style: const TextStyle(
                    color: AntigravityColors.diffStatAdd,
                    fontSize: 12,
                    fontFamily: AntigravityTypography.monoFamily,
                  ),
                ),
                const SizedBox(width: 2),
                Text(
                  "-${turn.linesRemoved}",
                  style: const TextStyle(
                    color: AntigravityColors.diffStatRemove,
                    fontSize: 12,
                    fontFamily: AntigravityTypography.monoFamily,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right_rounded, size: 15, color: AntigravityColors.textMuted),
                const Spacer(),
                InkWell(
                  key: const Key("antigravity_stream_review_btn"),
                  borderRadius: BorderRadius.circular(8),
                  onTap: controller.openReviewTab,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF17171D),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF282832)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.difference_outlined, size: 13.5, color: AntigravityColors.textSecondary),
                        SizedBox(width: 5),
                        Text(
                          "Review",
                          style: TextStyle(
                            color: AntigravityColors.textBody,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        // Right-aligned Copy / Fork / Thumbs footer (`S01`, `S03`, `S12`)
        if (showForkMenu) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              width: 245,
              decoration: BoxDecoration(
                color: AntigravityColors.elevatedCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AntigravityColors.hairlineBorder),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x88000000),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                    key: const Key("antigravity_fork_current_folder"),
                    onTap: () => onFork(newWorktree: false),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          Icon(Icons.folder_outlined, size: 15, color: AntigravityColors.textSecondary),
                          SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              "Fork in current folder",
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: AntigravityColors.textBody, fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  InkWell(
                    key: const Key("antigravity_fork_new_worktree"),
                    onTap: () => onFork(newWorktree: true),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          Icon(Icons.account_tree_outlined, size: 15, color: AntigravityColors.textSecondary),
                          SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              "Fork into new Git worktree",
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: AntigravityColors.textBody, fontSize: 12.5),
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
        ],
        SizedBox(height: showForkMenu ? 6 : (turn.workedForLabel != null ? 10 : 30)),
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (turn.workedForLabel != null) ...[
                Text(
                  turn.timestampLabel,
                  style: const TextStyle(
                    color: Color(0xFF6B6C75),
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              _TurnActionIcon(
                icon: Icons.content_copy_rounded,
                tooltip: "Copy reply",
                onTap: () {
                  unawaited(Clipboard.setData(ClipboardData(text: turn.markdownText)));
                  controller.showTransientStatus("Copied message to clipboard");
                },
              ),
              if (turn.workedForLabel != null) ...[
                const SizedBox(width: 2),
                _TurnActionIcon(
                  key: Key("antigravity_fork_btn_${turn.id}"),
                  icon: Icons.call_split_rounded,
                  tooltip: "Fork conversation from here",
                  isActive: showForkMenu,
                  onTap: onToggleForkMenu,
                ),
              ],
              const SizedBox(width: 2),
              _TurnActionIcon(
                icon: Icons.thumb_up_outlined,
                tooltip: "Helpful",
                isActive: vote == true,
                onTap: () => onVote(true),
              ),
              const SizedBox(width: 2),
              _TurnActionIcon(
                icon: Icons.thumb_down_outlined,
                tooltip: "Not helpful",
                isActive: vote == false,
                onTap: () => onVote(false),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InlineArtifactCard extends StatelessWidget {
  const _InlineArtifactCard({
    required this.artifact,
    required this.onOpen,
    required this.onProceed,
  });

  final AntigravityArtifact artifact;
  final VoidCallback onOpen;
  final VoidCallback onProceed;

  @override
  Widget build(BuildContext context) {
    final isWalkthrough = artifact.kind == ArtifactKind.walkthrough;

    return InkWell(
      key: Key("antigravity_artifact_card_${artifact.id}"),
      borderRadius: BorderRadius.circular(AntigravityLayout.cardRadius),
      onTap: onOpen,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        decoration: BoxDecoration(
          color: const Color(0xFF0B0B0E),
          borderRadius: BorderRadius.circular(AntigravityLayout.cardRadius),
          border: Border.all(color: AntigravityColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isWalkthrough ? Icons.menu_book_outlined : Icons.description_outlined,
                  size: 14.5,
                  color: AntigravityColors.textSecondary,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    artifact.title,
                    style: const TextStyle(
                      color: AntigravityColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              artifact.summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AntigravityColors.textMuted,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
            if (artifact.awaitingApproval) ...[
              const SizedBox(height: 12),
              InkWell(
                key: Key("antigravity_proceed_btn_${artifact.id}"),
                borderRadius: BorderRadius.circular(999),
                onTap: onProceed,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6.5),
                  decoration: BoxDecoration(
                    color: AntigravityColors.primaryBlue,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "Proceed",
                        style: TextStyle(
                          color: AntigravityColors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(width: 6),
                      ShortcutKeyHint(
                        "Ctrl+↵",
                        color: Color(0xFFD5E5FF),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AgentMarkdownReply extends StatelessWidget {
  const _AgentMarkdownReply({
    required this.turnId,
    required this.markdown,
    required this.onOpenFile,
    required this.onOpenArtifact,
    required this.onReplySelectionChanged,
    required this.onReplySelectionCleared,
  });

  final String turnId;
  final String markdown;
  final ValueChanged<String> onOpenFile;
  final ValueChanged<String> onOpenArtifact;
  final _ReplySelectionCallback onReplySelectionChanged;
  final ValueChanged<VoidCallback> onReplySelectionCleared;

  @override
  Widget build(BuildContext context) {
    final blocks = markdown.split("\n\n").where((b) => b.trim().isNotEmpty).toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          _buildBlock(blocks[i].trim(), blockIndex: i),
        ],
      ],
    );
  }

  Widget _buildBlock(String block, {required int blockIndex}) {
    final lines = block.split("\n");
    final isList = lines.every((l) => l.trim().startsWith("- ") || l.trim().startsWith("* "));
    if (isList) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < lines.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == lines.length - 1 ? 0 : 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 4.5,
                    height: 4.5,
                    margin: const EdgeInsets.only(top: 8.5, left: 6, right: 11),
                    decoration: const BoxDecoration(
                      color: AntigravityColors.textMuted,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: _buildRichText(
                      lines[i].trim().substring(2),
                      lineKey: Key("antigravity_reply_bullet_${turnId}_$i"),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    }
    return _buildRichText(
      block,
      lineKey: Key("antigravity_reply_block_${turnId}_$blockIndex"),
    );
  }

  Widget _buildRichText(String text, {required Key lineKey}) {
    return _SelectableMarkdownLine(
      key: lineKey,
      rawText: text,
      onOpenFile: onOpenFile,
      onOpenArtifact: onOpenArtifact,
      onSelectionChanged: onReplySelectionChanged,
      onSelectionCleared: onReplySelectionCleared,
    );
  }
}

class _SelectableMarkdownLine extends StatefulWidget {
  const _SelectableMarkdownLine({
    super.key,
    required this.rawText,
    required this.onOpenFile,
    required this.onOpenArtifact,
    required this.onSelectionChanged,
    required this.onSelectionCleared,
  });

  final String rawText;
  final ValueChanged<String> onOpenFile;
  final ValueChanged<String> onOpenArtifact;
  final _ReplySelectionCallback onSelectionChanged;
  final ValueChanged<VoidCallback> onSelectionCleared;

  @override
  State<_SelectableMarkdownLine> createState() => _SelectableMarkdownLineState();
}

class _SelectableMarkdownLineState extends State<_SelectableMarkdownLine> {
  final _focusNode = FocusNode();
  var _selectionResetGen = 0;
  var _isPointerDown = false;
  Offset? _lastPointerGlobal;
  var _selection = const TextSelection.collapsed(offset: -1);

  late TextSpan _cachedTextSpan;
  late Map<int, String> _placeholderTexts;

  @override
  void initState() {
    super.initState();
    _rebuildCachedSpan();
  }

  @override
  void didUpdateWidget(covariant _SelectableMarkdownLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rawText != widget.rawText) {
      _rebuildCachedSpan();
    }
  }

  void _rebuildCachedSpan() {
    final text = widget.rawText;
    final spans = <InlineSpan>[];
    final placeholderTexts = <int, String>{};
    var utf16Offset = 0;
    final tokenRegex = RegExp(
      "`([^`]+)`"
      r"|\[([^\]]+)\]\(([^)]+)\)"
      r"|\*\*([^*]+)\*\*",
    );
    var cursor = 0;

    for (final match in tokenRegex.allMatches(text)) {
      if (match.start > cursor) {
        final chunk = text.substring(cursor, match.start);
        spans.add(
          TextSpan(
            text: chunk,
            style: const TextStyle(
              color: AntigravityColors.textBody,
              fontSize: AntigravityTypography.baseBodySize,
              height: AntigravityTypography.bodyLineHeight,
            ),
          ),
        );
        utf16Offset += chunk.length;
      }
      if (match.group(1) != null) {
        final codeText = match.group(1)!;
        placeholderTexts[utf16Offset] = codeText;
        utf16Offset += 1;
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 0.5),
              decoration: BoxDecoration(
                color: const Color(0xB822242C),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xAA3A3C48)),
              ),
              child: Text(
                codeText,
                style: const TextStyle(
                  fontFamily: AntigravityTypography.monoFamily,
                  fontSize: 12,
                  color: Color(0xFFD4D6E0),
                ),
              ),
            ),
          ),
        );
      } else if (match.group(2) != null && match.group(3) != null) {
        final label = match.group(2)!;
        final href = match.group(3)!;
        placeholderTexts[utf16Offset] = label;
        utf16Offset += 1;
        if (href.startsWith("file://")) {
          final target = href.substring("file://".length);
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: () => widget.onOpenFile(target),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FileTypeBadge(filename: label, size: 11.5),
                      const SizedBox(width: 4),
                      Text(
                        label,
                        style: const TextStyle(
                          color: AntigravityColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        } else if (href.startsWith("artifact://")) {
          final artifactId = href.substring("artifact://".length);
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: () => widget.onOpenArtifact(artifactId),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.description_outlined,
                        size: 13,
                        color: AntigravityColors.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        label,
                        style: const TextStyle(
                          color: AntigravityColors.textPrimary,
                          fontSize: AntigravityTypography.baseBodySize,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        } else {
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: Color(0xFF7BBAEE),
                      fontSize: AntigravityTypography.baseBodySize,
                      height: 1.2,
                    ),
                  ),
                  if (href.startsWith("http")) ...[
                    const SizedBox(width: 2.5),
                    const Icon(
                      Icons.open_in_new_rounded,
                      size: 11.5,
                      color: Color(0xFF7BBAEE),
                    ),
                  ],
                ],
              ),
            ),
          );
        }
      } else if (match.group(4) != null) {
        final boldText = match.group(4)!;
        spans.add(
          TextSpan(
            text: boldText,
            style: const TextStyle(
              color: AntigravityColors.textPrimary,
              fontSize: AntigravityTypography.baseBodySize,
              fontWeight: FontWeight.w600,
              height: AntigravityTypography.bodyLineHeight,
            ),
          ),
        );
        utf16Offset += boldText.length;
      }
      cursor = match.end;
    }

    if (cursor < text.length) {
      final tail = text.substring(cursor);
      spans.add(
        TextSpan(
          text: tail,
          style: const TextStyle(
            color: AntigravityColors.textBody,
            fontSize: AntigravityTypography.baseBodySize,
            height: AntigravityTypography.bodyLineHeight,
          ),
        ),
      );
      utf16Offset += tail.length;
    }

    _cachedTextSpan = TextSpan(children: spans);
    _placeholderTexts = placeholderTexts;
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _clearSelection() {
    if (!mounted) {
      return;
    }
    _selection = const TextSelection.collapsed(offset: -1);
    _focusNode.unfocus();
    setState(() => _selectionResetGen++);
  }

  String _extractSelectedText(TextSelection selection) {
    final full = _cachedTextSpan.toPlainText(includePlaceholders: true);
    if (full.isEmpty || selection.isCollapsed) {
      return "";
    }
    final start = selection.start.clamp(0, full.length);
    final end = selection.end.clamp(0, full.length);
    if (end <= start) {
      return "";
    }
    final out = StringBuffer();
    for (var i = start; i < end; i++) {
      if (full.codeUnitAt(i) == 0xFFFC) {
        out.write(_placeholderTexts[i] ?? "");
      } else {
        out.write(full[i]);
      }
    }
    return out.toString().trim();
  }

  void _publishSelectionIfReady() {
    if (!mounted || _isPointerDown) {
      return;
    }
    if (_selection.isCollapsed) {
      widget.onSelectionCleared(_clearSelection);
      return;
    }
    final extracted = _extractSelectedText(_selection);
    if (extracted.isEmpty) {
      widget.onSelectionCleared(_clearSelection);
      return;
    }
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      return;
    }
    final bottomLeft = box.localToGlobal(Offset(0, box.size.height));
    final bottomRight = box.localToGlobal(Offset(box.size.width, box.size.height));
    final anchorX = _lastPointerGlobal != null
        ? _lastPointerGlobal!.dx.clamp(bottomLeft.dx, bottomRight.dx)
        : bottomRight.dx;
    widget.onSelectionChanged(
      selectedText: extracted,
      globalAnchor: Offset(anchorX, bottomLeft.dy),
      clearSelection: _clearSelection,
    );
  }

  @override
  Widget build(BuildContext context) {
    return TextSelectionTheme(
      data: const TextSelectionThemeData(
        selectionColor: Color(0xFF1D3868),
      ),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (event) {
          _isPointerDown = true;
          _lastPointerGlobal = event.position;
        },
        onPointerMove: (event) {
          _lastPointerGlobal = event.position;
        },
        onPointerUp: (event) {
          _isPointerDown = false;
          _lastPointerGlobal = event.position;
          _publishSelectionIfReady();
        },
        onPointerCancel: (_) {
          _isPointerDown = false;
        },
        child: SelectableText.rich(
          _cachedTextSpan,
          key: ValueKey(_selectionResetGen),
          focusNode: _focusNode,
          contextMenuBuilder: (_, _) => const SizedBox.shrink(),
          onSelectionChanged: (selection, _) {
            _selection = selection;
            if (selection.isCollapsed) {
              widget.onSelectionCleared(_clearSelection);
            } else if (!_isPointerDown) {
              _publishSelectionIfReady();
            }
          },
        ),
      ),
    );
  }
}

/// Floating dark `Quote ⌘L` action pill anchored adjacent to selected reply text (`S07`).
class _FloatingQuotePill extends StatelessWidget {
  const _FloatingQuotePill({
    super.key,
    required this.onTap,
  });

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF141418),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFF2C2D35)),
            boxShadow: const [
              BoxShadow(
                color: Color(0xCC000000),
                blurRadius: 16,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Quote",
                style: TextStyle(
                  color: Color(0xFFF0F1F4),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(width: 6),
              ShortcutKeyHint(
                "⌘L",
                color: Color(0xFF838590),
                fontSize: 11.5,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TurnActionIcon extends StatelessWidget {
  const _TurnActionIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isActive = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(5),
        onTap: onTap,
        child: SizedBox(
          width: 22,
          height: 22,
          child: Center(
            child: Icon(
              icon,
              size: 14,
              color: isActive ? AntigravityColors.primaryBlue : AntigravityColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
