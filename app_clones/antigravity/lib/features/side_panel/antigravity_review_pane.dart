import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/infrastructure/theme/antigravity_icons.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:material_ui/material_ui.dart";

/// Review Changes diff pane matching `S15` and `S16`:
/// - Uncommitted / Branch / Agent Edits scope picker + Unified/Split toggle + blue Commit button
/// - Dual-column line-number diff cards with `#252B18` added rows, `+6 more lines` expanders,
///   and hover `+` inline diff commenting (`S16`)
/// - Collapsible right-side `Staged Changes` / `Changes` file list (`S15`)
class AntigravityReviewPane extends StatefulWidget {
  const AntigravityReviewPane({
    super.key,
    required this.controller,
  });

  final AntigravityWorkspaceController controller;

  @override
  State<AntigravityReviewPane> createState() => _AntigravityReviewPaneState();
}

class _AntigravityReviewPaneState extends State<AntigravityReviewPane> {
  String? _commentingFileId;
  int? _commentingLineNum;
  String? _commentingLineText;
  String? _editingCommentId;
  final _commentController = TextEditingController();
  final _diffScrollController = ScrollController();
  var _showCommitDialog = false;
  final _commitMessageController = TextEditingController(text: "Add GET /v1/bookmarks/:id endpoint");
  var _includeUnstaged = true;

  @override
  void dispose() {
    _commentController.dispose();
    _diffScrollController.dispose();
    _commitMessageController.dispose();
    super.dispose();
  }

  void _submitDiffComment(ReviewDiffFile file) {
    final body = _commentController.text.trim();
    if (body.isEmpty) {
      return;
    }
    if (_editingCommentId != null) {
      widget.controller.updateInlineComment(_editingCommentId!, body);
    } else {
      widget.controller.addInlineComment(
        targetId: file.id,
        targetTitle: file.filename,
        lineLabel: "L${_commentingLineNum ?? 1}",
        anchorNodeId: "${file.id}_L${_commentingLineNum ?? 1}",
        startOffset: 0,
        endOffset: (_commentingLineText ?? "").length,
        quotedExcerpt: _commentingLineText ?? file.filename,
        body: body,
      );
    }
    _commentController.clear();
    setState(() {
      _commentingFileId = null;
      _commentingLineNum = null;
      _commentingLineText = null;
      _editingCommentId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final files = c.activeConversation.diffFiles;
    final staged = files.where((f) => f.isStaged).toList(growable: false);
    final unstaged = files.where((f) => !f.isStaged).toList(growable: false);
    final totalAdded = files.fold<int>(0, (sum, f) => sum + f.linesAdded);
    final totalRemoved = files.fold<int>(0, (sum, f) => sum + f.linesRemoved);

    return Stack(
      children: [
        Column(
          children: [
            // Single `42 px` Review sub-header matching `S15`:
            // Left: `Review` + `Uncommitted ⌄` pill + `+30 -0`
            // Right: Blue pill split `Commit | ⌄` + `⋮` + `🔍` + circular file-rail toggle
            Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: const BoxDecoration(
                color: AntigravityColors.canvasPrimary,
                border: Border(bottom: BorderSide(color: AntigravityColors.dividerSubtle)),
              ),
              child: Row(
                children: [
                  const Text(
                    "Review",
                    style: TextStyle(
                      color: AntigravityColors.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 10),
                  PopupMenuButton<DiffCompareScope>(
                    tooltip: "Change diff scope",
                    color: AntigravityColors.elevatedCard,
                    elevation: 10,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: const BorderSide(color: AntigravityColors.hairlineBorder),
                    ),
                    onSelected: c.setDiffScope,
                    itemBuilder: (context) => [
                      for (final scope in DiffCompareScope.values)
                        PopupMenuItem<DiffCompareScope>(
                          value: scope,
                          height: 34,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  scope.label,
                                  style: const TextStyle(
                                    color: AntigravityColors.textPrimary,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                              if (c.diffScope == scope)
                                const Icon(Icons.check_rounded, size: 14, color: AntigravityColors.primaryBlue),
                            ],
                          ),
                        ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16161B),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: const Color(0xFF24242C)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            c.diffScope.label,
                            style: const TextStyle(
                              color: AntigravityColors.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 14,
                            color: AntigravityColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (files.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Text(
                      "+$totalAdded",
                      style: const TextStyle(
                        color: AntigravityColors.diffStatAdd,
                        fontSize: 12.5,
                        fontFamily: AntigravityTypography.monoFamily,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      "-$totalRemoved",
                      style: const TextStyle(
                        color: AntigravityColors.diffStatRemove,
                        fontSize: 12.5,
                        fontFamily: AntigravityTypography.monoFamily,
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (files.isNotEmpty) ...[
                    // Pill-shaped split `Commit | ⌄` button (`S15`)
                    Container(
                      height: 28,
                      decoration: BoxDecoration(
                        color: AntigravityColors.primaryBlue,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            key: const Key("antigravity_review_commit_btn"),
                            borderRadius: const BorderRadius.horizontal(left: Radius.circular(999)),
                            onTap: () => setState(() => _showCommitDialog = true),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              child: Text(
                                "Commit",
                                style: TextStyle(
                                  color: AntigravityColors.textPrimary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          Container(width: 1, height: 14, color: const Color(0x55FFFFFF)),
                          InkWell(
                            borderRadius: const BorderRadius.horizontal(right: Radius.circular(999)),
                            onTap: () => setState(() => _showCommitDialog = true),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 14,
                                color: AntigravityColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Tooltip(
                    message: c.isSplitDiffMode ? "Switch to Unified Diff" : "Switch to Split Diff",
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: c.toggleSplitDiffMode,
                      child: const SizedBox(
                        width: 26,
                        height: 26,
                        child: Center(
                          child: Icon(
                            Icons.more_vert_rounded,
                            size: 15,
                            color: AntigravityColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Tooltip(
                    message: "Search in diff (⌘F)",
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: c.openFindBar,
                      child: const SizedBox(
                        width: 26,
                        height: 26,
                        child: Center(
                          child: Icon(
                            Icons.search_rounded,
                            size: 15,
                            color: AntigravityColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Tooltip(
                    message: "Toggle Changed Files Rail",
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: c.toggleReviewFileSidebar,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: c.showReviewFileSidebar
                              ? const Color(0xFF1E1E24)
                              : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Icon(
                            Icons.format_list_bulleted_rounded,
                            size: 14.5,
                            color: c.showReviewFileSidebar
                                ? AntigravityColors.textPrimary
                                : AntigravityColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Diff scroll body + right file list sidebar
            Expanded(
              child: files.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_outline_rounded, size: 32, color: AntigravityColors.diffStatAdd),
                          SizedBox(height: 10),
                          Text(
                            "Working tree clean",
                            style: TextStyle(
                              color: AntigravityColors.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "All changes have been committed.",
                            style: TextStyle(color: AntigravityColors.textMuted, fontSize: 12.5),
                          ),
                        ],
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final sidebarWidth = constraints.maxWidth < 820 ? 212.0 : 224.0;
                        return Row(
                          children: [
                            Expanded(
                              child: ListView.builder(
                                key: const Key("antigravity_review_diff_list"),
                                controller: _diffScrollController,
                                padding: EdgeInsets.zero,
                                itemCount: files.length,
                                itemBuilder: (context, index) {
                                  final file = files[index];
                                  final fileComments = c.commentsForTarget(file.id);
                                  return _DiffFileSection(
                                    file: file,
                                    comments: fileComments,
                                    commentingLineNum:
                                        _commentingFileId == file.id ? _commentingLineNum : null,
                                    editingCommentId: _editingCommentId,
                                    commentController: _commentController,
                                    onToggleStage: () => c.toggleStageFile(file.id),
                                    onExpandHidden: (lineIdx) => c.expandHiddenDiffHunk(file.id, lineIdx),
                                    onStartLineComment: (lineNum, lineText) {
                                      setState(() {
                                        _commentingFileId = file.id;
                                        _commentingLineNum = lineNum;
                                        _commentingLineText = lineText;
                                        _editingCommentId = null;
                                        _commentController.clear();
                                      });
                                    },
                                    onStartEditComment: (comment, lineNum) {
                                      setState(() {
                                        _commentingFileId = file.id;
                                        _commentingLineNum = lineNum;
                                        _commentingLineText = comment.quotedExcerpt;
                                        _editingCommentId = comment.id;
                                        _commentController.text = comment.body;
                                        _commentController.selection = TextSelection.collapsed(
                                          offset: comment.body.length,
                                        );
                                      });
                                    },
                                    onCancelLineComment: () {
                                      setState(() {
                                        _commentingFileId = null;
                                        _commentingLineNum = null;
                                        _editingCommentId = null;
                                      });
                                    },
                                    onSubmitLineComment: () => _submitDiffComment(file),
                                    onDeleteComment: c.deleteInlineComment,
                                  );
                                },
                              ),
                            ),
                            if (c.showReviewFileSidebar)
                              Container(
                                width: sidebarWidth,
                                decoration: const BoxDecoration(
                                  color: AntigravityColors.canvasPrimary,
                                  border: Border(left: BorderSide(color: AntigravityColors.dividerSubtle)),
                                ),
                                padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    if (staged.isNotEmpty) ...[
                                      const _SidebarFileGroupTitle(title: "Staged Changes"),
                                      for (final f in staged)
                                        _ChangedFileSidebarRow(
                                          file: f,
                                          onToggleStage: () => c.toggleStageFile(f.id),
                                        ),
                                      const SizedBox(height: 16),
                                    ],
                                    if (unstaged.isNotEmpty || staged.isEmpty) ...[
                                      const _SidebarFileGroupTitle(title: "Changes"),
                                      for (final f in unstaged)
                                        _ChangedFileSidebarRow(
                                          file: f,
                                          onToggleStage: () => c.toggleStageFile(f.id),
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
        if (_showCommitDialog)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _showCommitDialog = false),
            child: ColoredBox(
              color: const Color(0x88000000),
              child: Center(
                child: GestureDetector(
                  onTap: () {},
                  child: Container(
                    width: 420,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AntigravityColors.elevatedCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AntigravityColors.hairlineBorder),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          "Commit Changes",
                          style: TextStyle(
                            color: AntigravityColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: AntigravityColors.canvasPrimary,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AntigravityColors.hairlineBorder),
                          ),
                          child: TextField(
                            key: const Key("antigravity_commit_message_input"),
                            controller: _commitMessageController,
                            maxLines: 3,
                            style: const TextStyle(color: AntigravityColors.textPrimary, fontSize: 13),
                            decoration: const InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              hintText: "Commit message",
                              hintStyle: TextStyle(color: AntigravityColors.textMuted),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () => setState(() => _includeUnstaged = !_includeUnstaged),
                          child: Row(
                            children: [
                              Icon(
                                _includeUnstaged
                                    ? Icons.check_box_rounded
                                    : Icons.check_box_outline_blank_rounded,
                                size: 17,
                                color: AntigravityColors.primaryBlue,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                "Include unstaged changes",
                                style: TextStyle(color: AntigravityColors.textSecondary, fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => setState(() => _showCommitDialog = false),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                child: Text(
                                  "Cancel",
                                  style: TextStyle(color: AntigravityColors.textSecondary, fontSize: 12.5),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              key: const Key("antigravity_commit_confirm_btn"),
                              borderRadius: BorderRadius.circular(999),
                              onTap: () {
                                c.commitChanges(
                                  message: _commitMessageController.text,
                                  includeUnstaged: _includeUnstaged,
                                );
                                setState(() => _showCommitDialog = false);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                decoration: BoxDecoration(
                                  color: AntigravityColors.primaryBlue,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  "Commit",
                                  style: TextStyle(
                                    color: AntigravityColors.textPrimary,
                                    fontSize: 12.5,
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
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DiffFileSection extends StatelessWidget {
  const _DiffFileSection({
    required this.file,
    required this.comments,
    required this.commentingLineNum,
    required this.editingCommentId,
    required this.commentController,
    required this.onToggleStage,
    required this.onExpandHidden,
    required this.onStartLineComment,
    required this.onStartEditComment,
    required this.onCancelLineComment,
    required this.onSubmitLineComment,
    required this.onDeleteComment,
  });

  final ReviewDiffFile file;
  final List<InlineReviewComment> comments;
  final int? commentingLineNum;
  final String? editingCommentId;
  final TextEditingController commentController;
  final VoidCallback onToggleStage;
  final ValueChanged<int> onExpandHidden;
  final void Function(int lineNum, String lineText) onStartLineComment;
  final void Function(InlineReviewComment comment, int lineNum) onStartEditComment;
  final VoidCallback onCancelLineComment;
  final VoidCallback onSubmitLineComment;
  final ValueChanged<String> onDeleteComment;

  @override
  Widget build(BuildContext context) {
    final commentsByAnchor = <String, List<InlineReviewComment>>{};
    for (final comment in comments) {
      commentsByAnchor.putIfAbsent(comment.anchorNodeId, () => []).add(comment);
    }
    final renderedCommentIds = <String>{};

    final lineWidgets = <Widget>[];
    for (var i = 0; i < file.lines.length; i++) {
      final line = file.lines[i];
      if (line.kind == DiffLineKind.hiddenExpander) {
        if (file.expandedHiddenHunks.contains(i)) {
          if (line.expandedLines.isNotEmpty) {
            for (var j = 0; j < line.expandedLines.length; j++) {
              final expandedLine = line.expandedLines[j];
              lineWidgets.addAll(
                _buildCodeLineAndComments(
                  expandedLine,
                  fallbackIndex: i * 100 + j,
                  commentsByAnchor: commentsByAnchor,
                  renderedCommentIds: renderedCommentIds,
                ),
              );
            }
          } else {
            lineWidgets.add(
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 4),
                color: AntigravityColors.canvasPrimary,
                child: const Text(
                  "// Expanded context lines from module header…",
                  style: TextStyle(
                    fontFamily: AntigravityTypography.monoFamily,
                    fontSize: 12,
                    color: AntigravityColors.textMuted,
                  ),
                ),
              ),
            );
          }
        } else {
          // Centered `+6 more lines` pill over hairline divider (`S15`)
          lineWidgets.add(
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Divider(height: 1, color: AntigravityColors.dividerSubtle),
                  InkWell(
                    key: Key("antigravity_diff_expand_${file.id}_$i"),
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => onExpandHidden(i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF18181E),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFF282832)),
                      ),
                      child: Text(
                        line.text,
                        style: const TextStyle(
                          color: AntigravityColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        continue;
      }

      lineWidgets.addAll(
        _buildCodeLineAndComments(
          line,
          fallbackIndex: i,
          commentsByAnchor: commentsByAnchor,
          renderedCommentIds: renderedCommentIds,
        ),
      );
    }

    final unanchoredComments =
        comments.where((comment) => !renderedCommentIds.contains(comment.id)).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Flat full-bleed file header (`S15`): `JS bookmarks.js src/routes  [Staged] +10 -0 ⌄`
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: const BoxDecoration(
            color: AntigravityColors.canvasPrimary,
            border: Border(
              top: BorderSide(color: AntigravityColors.dividerSubtle),
              bottom: BorderSide(color: AntigravityColors.dividerSubtle),
            ),
          ),
          child: Row(
            children: [
              FileTypeBadge(filename: file.filename, size: 13),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        file.filename,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AntigravityColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        file.directory,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AntigravityColors.textMuted,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                key: Key("antigravity_diff_stage_btn_${file.id}"),
                borderRadius: BorderRadius.circular(999),
                onTap: onToggleStage,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: file.isStaged ? const Color(0xFF1C1C22) : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    file.isStaged ? "Staged" : "Stage",
                    style: TextStyle(
                      color: file.isStaged
                          ? AntigravityColors.textSecondary
                          : AntigravityColors.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                "+${file.linesAdded}",
                style: const TextStyle(
                  color: AntigravityColors.diffStatAdd,
                  fontSize: 12,
                  fontFamily: AntigravityTypography.monoFamily,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                "-${file.linesRemoved}",
                style: const TextStyle(
                  color: AntigravityColors.diffStatRemove,
                  fontSize: 12,
                  fontFamily: AntigravityTypography.monoFamily,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 15,
                color: AntigravityColors.textMuted,
              ),
            ],
          ),
        ),
        // Diff lines + inline line-anchored comment cards (`S15`, `S16`)
        ...lineWidgets,
        // Fallback for any comments without a matching line number
        for (final comment in unanchoredComments)
          _buildSavedCommentCard(comment, lineNum: 1),
      ],
    );
  }

  List<Widget> _buildCodeLineAndComments(
    DiffLine line, {
    required int fallbackIndex,
    required Map<String, List<InlineReviewComment>> commentsByAnchor,
    required Set<String> renderedCommentIds,
  }) {
    final lineNum = line.newLineNumber ?? fallbackIndex + 1;
    final anchorId = "${file.id}_L$lineNum";
    final lineComments = commentsByAnchor[anchorId] ?? const <InlineReviewComment>[];
    final isComposingNewOnLine =
        commentingLineNum != null &&
        editingCommentId == null &&
        line.newLineNumber == commentingLineNum;
    final isLineHighlighted = lineComments.isNotEmpty ||
        (commentingLineNum != null && line.newLineNumber == commentingLineNum);

    final widgets = <Widget>[
      _buildCodeLine(
        line,
        fallbackIndex: fallbackIndex,
        isHighlighted: isLineHighlighted,
      ),
    ];

    for (final comment in lineComments) {
      renderedCommentIds.add(comment.id);
      if (editingCommentId == comment.id) {
        widgets.add(_buildCommentComposerCard(lineNum: lineNum, isEditing: true));
      } else {
        widgets.add(_buildSavedCommentCard(comment, lineNum: lineNum));
      }
    }

    if (isComposingNewOnLine) {
      widgets.add(_buildCommentComposerCard(lineNum: lineNum, isEditing: false));
    }

    return widgets;
  }

  Widget _buildCommentComposerCard({required int lineNum, required bool isEditing}) {
    return Container(
      color: AntigravityColors.canvasPrimary,
      padding: const EdgeInsets.fromLTRB(56, 8, 16, 10),
      child: Container(
        key: const Key("antigravity_diff_comment_composer"),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF141419),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF2B2B34)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E25),
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                key: const Key("antigravity_diff_comment_input"),
                controller: commentController,
                autofocus: true,
                minLines: 1,
                maxLines: 3,
                style: const TextStyle(color: AntigravityColors.textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: "Comment on ${file.filename}:$lineNum…",
                  hintStyle: const TextStyle(color: AntigravityColors.textMuted, fontSize: 13),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: onCancelLineComment,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    child: Text("Cancel", style: TextStyle(color: AntigravityColors.textSecondary, fontSize: 12.5)),
                  ),
                ),
                const Spacer(),
                InkWell(
                  key: const Key("antigravity_diff_comment_submit"),
                  borderRadius: BorderRadius.circular(999),
                  onTap: onSubmitLineComment,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
                    decoration: BoxDecoration(
                      color: AntigravityColors.primaryBlue,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isEditing ? "Save Comment" : "Add Comment",
                      style: const TextStyle(
                        color: AntigravityColors.textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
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

  /// Inline saved diff comment card matching `S16`:
  /// Rounded `#101014` card directly below the highlighted diff line with `Delete`
  /// on the left and a rounded dark `Edit Comment` pill on the right.
  Widget _buildSavedCommentCard(InlineReviewComment comment, {required int lineNum}) {
    return Container(
      color: AntigravityColors.canvasPrimary,
      padding: const EdgeInsets.fromLTRB(56, 8, 16, 10),
      child: Container(
        key: Key("antigravity_diff_comment_card_${comment.id}"),
        padding: const EdgeInsets.fromLTRB(16, 13, 14, 11),
        decoration: BoxDecoration(
          color: const Color(0xFF101014),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF26262E)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              comment.body,
              style: const TextStyle(
                color: AntigravityColors.textPrimary,
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                InkWell(
                  key: Key("antigravity_diff_comment_delete_${comment.id}"),
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => onDeleteComment(comment.id),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                    child: Text(
                      "Delete",
                      style: TextStyle(
                        color: AntigravityColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                InkWell(
                  key: Key("antigravity_diff_comment_edit_${comment.id}"),
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => onStartEditComment(comment, lineNum),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF23232A),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      "Edit Comment",
                      style: TextStyle(
                        color: AntigravityColors.textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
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

  Widget _buildCodeLine(
    DiffLine line, {
    required int fallbackIndex,
    required bool isHighlighted,
  }) {
    final codeBg = switch (line.kind) {
      DiffLineKind.added => const Color(0xFF232A16),
      DiffLineKind.removed => AntigravityColors.diffRemovedBg,
      _ => Colors.transparent,
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Dual line numbers on dark gutter; clicking adds an inline diff comment
          InkWell(
            key: Key("antigravity_diff_add_comment_${file.id}_${line.newLineNumber ?? fallbackIndex}"),
            onTap: () => onStartLineComment(line.newLineNumber ?? fallbackIndex + 1, line.text),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 22,
                    child: Text(
                      line.oldLineNumber?.toString() ?? "",
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontFamily: AntigravityTypography.monoFamily,
                        fontSize: 11.5,
                        color: AntigravityColors.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 22,
                    child: Text(
                      line.newLineNumber?.toString() ?? "",
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontFamily: AntigravityTypography.monoFamily,
                        fontSize: 11.5,
                        color: AntigravityColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Syntax-highlighted code column with full-bleed `#232A16` green highlight (`S15`)
          // and `#283E58` blue code tint on commented lines (`S16`)
          Expanded(
            child: Container(
              color: codeBg,
              padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 10),
              alignment: Alignment.centerLeft,
              child: Container(
                padding: isHighlighted ? const EdgeInsets.symmetric(horizontal: 3) : EdgeInsets.zero,
                color: isHighlighted ? const Color(0xFF283E58) : null,
                child: Text.rich(
                  _highlightJsLine(line.text),
                  style: const TextStyle(
                    fontFamily: AntigravityTypography.monoFamily,
                    fontSize: 12.5,
                    height: 1.5,
                    color: AntigravityColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  TextSpan _highlightJsLine(String text) {
    final tokenRegex = RegExp(
      r"('(?:\\.|[^'])*'|`(?:\\.|[^`])*`|\b(?:const|let|var|if|return|async|await|null|true|false|new)\b|\b\d+\b|\b(?:require|prepare|get|all|post|status|json|describe|it|expect|request)\b|\berror\b(?=:))",
    );
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in tokenRegex.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final tok = match.group(0)!;
      Color color;
      if (tok.startsWith("'") || tok.startsWith("`")) {
        color = const Color(0xFF98C379); // string green
      } else if (RegExp(r"^\d+$").hasMatch(tok)) {
        color = const Color(0xFFC678DD); // numeric purple
      } else if (tok == "error") {
        color = const Color(0xFFE06C75); // object key rose
      } else if (const {
        "const",
        "let",
        "var",
        "if",
        "return",
        "async",
        "await",
        "null",
        "true",
        "false",
        "new",
      }.contains(tok)) {
        color = const Color(0xFF56B6C2); // keyword cyan
      } else {
        color = const Color(0xFFE5C07B); // function/method gold
      }
      spans.add(TextSpan(text: tok, style: TextStyle(color: color)));
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return TextSpan(children: spans);
  }
}

class _SidebarFileGroupTitle extends StatelessWidget {
  const _SidebarFileGroupTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        title,
        style: const TextStyle(
          color: AntigravityColors.textMuted,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _ChangedFileSidebarRow extends StatelessWidget {
  const _ChangedFileSidebarRow({
    required this.file,
    required this.onToggleStage,
  });

  final ReviewDiffFile file;
  final VoidCallback onToggleStage;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: Key("antigravity_review_sidebar_file_${file.id}"),
      borderRadius: BorderRadius.circular(6),
      onTap: onToggleStage,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            FileTypeBadge(filename: file.filename, size: 12),
            const SizedBox(width: 7),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: file.filename,
                      style: const TextStyle(color: AntigravityColors.textPrimary, fontSize: 12.5),
                    ),
                    TextSpan(
                      text: " ${file.directory}",
                      style: const TextStyle(color: AntigravityColors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              file.status.letter,
              style: TextStyle(
                color: file.status == GitFileStatus.modified
                    ? AntigravityColors.fileBadgeJs
                    : AntigravityColors.diffStatAdd,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                fontFamily: AntigravityTypography.monoFamily,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
