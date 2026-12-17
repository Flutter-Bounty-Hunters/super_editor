import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/infrastructure/editor/antigravity_document_components.dart";
import "package:antigravity/infrastructure/editor/antigravity_markdown_serializer.dart";
import "package:antigravity/infrastructure/editor/antigravity_stylesheet.dart";
import "package:antigravity/infrastructure/theme/antigravity_icons.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// `SuperEditor`-powered Artifact Viewer & Editor (`Implementation Plan`, `Walkthrough`)
/// matching `S03`, `S10`, `S11`, `S13`, `S14`.
///
/// Features:
/// - Lossless Markdown <-> `SuperEditor` [MutableDocument] rendering (headings, inline code,
///   diff code blocks with Copy, `NOTE` callouts, GFM tables, embedded screenshot cards)
/// - Live text selection -> floating `Comment c` / `Quote ⌘L` action pill
/// - Google Docs-style inline comment composer (`Cancel` / blue `Add Comment`) and
///   anchored inline comment cards with Edit/Delete that synchronize with the composer's `N Comments` chip
/// - Collapsible right-hand `Artifacts` outline & list rail (`210 px`)
class AntigravityArtifactViewer extends StatefulWidget {
  const AntigravityArtifactViewer({
    super.key,
    required this.controller,
    required this.artifact,
  });

  final AntigravityWorkspaceController controller;
  final AntigravityArtifact artifact;

  @override
  State<AntigravityArtifactViewer> createState() => _AntigravityArtifactViewerState();
}

class _AntigravityArtifactViewerState extends State<AntigravityArtifactViewer> {
  late MutableDocument _document;
  late MutableDocumentComposer _composer;
  late Editor _editor;
  final _editorFocusNode = FocusNode();
  final _scrollController = ScrollController();

  var _isEditMode = false;
  String? _selectedTextPreview;
  String? _selectedNodeId;
  var _selectedStartOffset = 0;
  var _selectedEndOffset = 0;

  var _showCommentComposer = false;
  final _commentDraftController = TextEditingController();
  final _commentFocusNode = FocusNode();
  String? _editingCommentId;

  late String _syncedMarkdown;
  late int _syncedCommentCount;
  late String _syncedFindQuery;
  late bool _syncedFindCase;

  @override
  void initState() {
    super.initState();
    _rebuildDocument();
  }

  @override
  void didUpdateWidget(covariant AntigravityArtifactViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final comments = widget.controller.commentsForTarget(widget.artifact.id);
    final shouldRebuild = oldWidget.artifact.id != widget.artifact.id ||
        (!_isEditMode && widget.artifact.markdownContent != _syncedMarkdown) ||
        comments.length != _syncedCommentCount ||
        widget.controller.findQuery != _syncedFindQuery ||
        widget.controller.findMatchCase != _syncedFindCase;
    if (shouldRebuild) {
      _disposeEditor();
      _rebuildDocument();
    }
  }

  void _rebuildDocument() {
    final comments = widget.controller.commentsForTarget(widget.artifact.id);
    _syncedMarkdown = widget.artifact.markdownContent;
    _syncedCommentCount = comments.length;
    _syncedFindQuery = widget.controller.findQuery;
    _syncedFindCase = widget.controller.findMatchCase;

    _document = AntigravityMarkdownSerializer.deserialize(
      widget.artifact.markdownContent,
      inlineComments: comments,
      findQuery: widget.controller.isFindBarOpen ? widget.controller.findQuery : null,
      findMatchCase: widget.controller.findMatchCase,
    );
    _composer = MutableDocumentComposer();
    _editor = createDefaultDocumentEditor(document: _document, composer: _composer);
    _composer.selectionNotifier.addListener(_onSelectionChanged);
    _document.addListener(_onDocumentChanged);
  }

  void _disposeEditor() {
    _composer.selectionNotifier.removeListener(_onSelectionChanged);
    _document.removeListener(_onDocumentChanged);
    _composer.dispose();
  }

  @override
  void dispose() {
    _disposeEditor();
    _editorFocusNode.dispose();
    _scrollController.dispose();
    _commentDraftController.dispose();
    _commentFocusNode.dispose();
    super.dispose();
  }

  void _onDocumentChanged(DocumentChangeLog changeLog) {
    if (!_isEditMode || !mounted) {
      return;
    }
    final serialized = AntigravityMarkdownSerializer.serialize(_document);
    _syncedMarkdown = serialized;
    widget.controller.updateArtifactMarkdown(widget.artifact.id, serialized);
  }

  void _onSelectionChanged() {
    if (!mounted) {
      return;
    }
    final selection = _composer.selection;
    if (selection == null || selection.isCollapsed) {
      if (_selectedTextPreview != null) {
        setState(() {
          _selectedTextPreview = null;
          _selectedNodeId = null;
        });
      }
      return;
    }

    final basePos = selection.base.nodePosition;
    final extentPos = selection.extent.nodePosition;
    final node = _document.getNodeById(selection.base.nodeId);
    if (node is TextNode && basePos is TextNodePosition && extentPos is TextNodePosition) {
      final plain = node.text.toPlainText();
      final start = (basePos.offset < extentPos.offset ? basePos.offset : extentPos.offset).clamp(0, plain.length);
      final end = (basePos.offset > extentPos.offset ? basePos.offset : extentPos.offset).clamp(0, plain.length);
      if (end > start) {
        setState(() {
          _selectedTextPreview = plain.substring(start, end);
          _selectedNodeId = node.id;
          _selectedStartOffset = start;
          _selectedEndOffset = end;
        });
        return;
      }
    }
    setState(() => _selectedTextPreview = null);
  }

  void _openCommentComposerForSelection() {
    var nodeId = _selectedNodeId;
    var start = _selectedStartOffset;
    var end = _selectedEndOffset;
    var excerpt = _selectedTextPreview ?? "";

    // If user clicks "Add Comment" from toolbar without a selection, anchor to first body paragraph
    if (nodeId == null || excerpt.isEmpty) {
      for (var i = 0; i < _document.nodeCount; i++) {
        final node = _document.getNodeAt(i);
        final blockType = node is ParagraphNode ? node.getMetadataValue(NodeMetadata.blockType) : null;
        if (node is! ParagraphNode ||
            node.text.isEmpty ||
            (blockType != null && blockType != paragraphAttribution)) {
          continue;
        }
        nodeId = node.id;
        final plain = node.text.toPlainText();
        start = 0;
        end = plain.length.clamp(0, 64);
        excerpt = plain.substring(start, end);
        break;
      }
    }

    if (nodeId == null) {
      return;
    }

    setState(() {
      _selectedNodeId = nodeId;
      _selectedStartOffset = start;
      _selectedEndOffset = end;
      _selectedTextPreview = excerpt;
      _editingCommentId = null;
      _commentDraftController.clear();
      _showCommentComposer = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _commentFocusNode.requestFocus();
      }
    });
  }

  void _quoteCurrentSelection() {
    final excerpt = _selectedTextPreview;
    if (excerpt == null || excerpt.trim().isEmpty) {
      return;
    }
    widget.controller.addQuotedContext(
      sourceLabel: widget.artifact.title,
      quotedText: excerpt,
    );
    _composer.clearSelection();
    setState(() => _selectedTextPreview = null);
  }

  void _submitCommentDraft() {
    final body = _commentDraftController.text.trim();
    if (body.isEmpty) {
      return;
    }

    if (_editingCommentId != null) {
      widget.controller.updateInlineComment(_editingCommentId!, body);
    } else {
      final nodeId = _selectedNodeId ?? "p_0";
      final nodeIdx = _document.getNodeIndexById(nodeId);
      widget.controller.addInlineComment(
        targetId: widget.artifact.id,
        targetTitle: widget.artifact.title,
        lineLabel: "Section ${nodeIdx < 0 ? 1 : nodeIdx + 1}",
        anchorNodeId: nodeId,
        startOffset: _selectedStartOffset,
        endOffset: _selectedEndOffset,
        quotedExcerpt: _selectedTextPreview ?? widget.artifact.title,
        body: body,
      );
    }

    _commentDraftController.clear();
    setState(() {
      _showCommentComposer = false;
      _editingCommentId = null;
      _selectedTextPreview = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final comments = c.commentsForTarget(widget.artifact.id);

    return Row(
      children: [
        // Main scrollable SuperEditor artifact column
        Expanded(
          child: Column(
            children: [
              // Clean minimal sub-toolbar (`S03`, `S10`): Title on left, `⋮` + circular rail toggle on right
              Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: const BoxDecoration(
                  color: AntigravityColors.canvasPrimary,
                  border: Border(bottom: BorderSide(color: AntigravityColors.dividerSubtle)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              widget.artifact.title,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AntigravityColors.textBody,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (_isEditMode) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: AntigravityColors.activeTabPill,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                "Editing",
                                style: TextStyle(
                                  color: AntigravityColors.textPrimary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      key: const Key("antigravity_artifact_more_menu"),
                      tooltip: "Artifact actions",
                      color: AntigravityColors.elevatedCard,
                      elevation: 10,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(color: AntigravityColors.hairlineBorder),
                      ),
                      onSelected: (value) {
                        switch (value) {
                          case "comment":
                            _openCommentComposerForSelection();
                          case "edit":
                            setState(() => _isEditMode = !_isEditMode);
                          case "copy":
                            c.showTransientStatus("Copied ${widget.artifact.title} Markdown");
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem<String>(
                          value: "comment",
                          height: 34,
                          child: Row(
                            children: [
                              Icon(Icons.add_comment_outlined, size: 14, color: AntigravityColors.textSecondary),
                              SizedBox(width: 8),
                              Text(
                                "Add Comment",
                                key: Key("antigravity_artifact_comment_btn"),
                                style: TextStyle(color: AntigravityColors.textPrimary, fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuItem<String>(
                          value: "edit",
                          height: 34,
                          child: Row(
                            children: [
                              const Icon(Icons.edit_outlined, size: 14, color: AntigravityColors.textSecondary),
                              const SizedBox(width: 8),
                              Text(
                                _isEditMode ? "Done Editing" : "Edit Markdown",
                                key: const Key("antigravity_artifact_edit_toggle"),
                                style: const TextStyle(color: AntigravityColors.textPrimary, fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: "copy",
                          height: 34,
                          child: Row(
                            children: [
                              Icon(Icons.content_copy_rounded, size: 14, color: AntigravityColors.textSecondary),
                              SizedBox(width: 8),
                              Text(
                                "Copy Markdown",
                                style: TextStyle(color: AntigravityColors.textPrimary, fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                      child: const SizedBox(
                        width: 26,
                        height: 26,
                        child: Center(
                          child: Icon(
                            Icons.more_vert_rounded,
                            size: 15,
                            color: AntigravityColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Tooltip(
                      message: "Toggle Artifacts Rail",
                      child: InkWell(
                        borderRadius: BorderRadius.circular(13),
                        onTap: c.toggleArtifactOutlineRail,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: c.showArtifactOutlineRail
                                ? const Color(0xFF1E1E24)
                                : Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Icon(
                              Icons.format_list_bulleted_rounded,
                              size: 14,
                              color: c.showArtifactOutlineRail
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
              // Document canvas + selection action bar + inline comment cards
              Expanded(
                child: Stack(
                  children: [
                    CustomScrollView(
                      controller: _scrollController,
                      slivers: [
                        if (comments.isNotEmpty)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(32, 14, 32, 4),
                            sliver: SliverToBoxAdapter(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: AntigravityLayout.artifactColumnMaxWidth,
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      for (final comment in comments)
                                        Padding(
                                          padding: const EdgeInsets.only(bottom: 8),
                                          child: _AnchoredCommentCard(
                                            comment: comment,
                                            onEdit: () {
                                              setState(() {
                                                _editingCommentId = comment.id;
                                                _selectedTextPreview = comment.quotedExcerpt;
                                                _commentDraftController.text = comment.body;
                                                _showCommentComposer = true;
                                              });
                                              _commentFocusNode.requestFocus();
                                            },
                                            onDelete: () => c.deleteInlineComment(comment.id),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(32, 22, 32, 96),
                          sliver: SuperEditor(
                            key: Key("antigravity_artifact_editor_${widget.artifact.id}"),
                            editor: _editor,
                            focusNode: _editorFocusNode,
                            inputRole: "antigravity_artifact_${widget.artifact.id}_${identityHashCode(this)}",
                            gestureMode: DocumentGestureMode.mouse,
                            stylesheet: buildAntigravityEditorStylesheet(isComposer: false),
                            selectionStyle: const SelectionStyles(
                              selectionColor: AntigravityColors.selectionHighlightBg,
                            ),
                            componentBuilders: [
                              AntigravityDocumentComponentBuilder(
                                onCopyCode: (_) => c.showTransientStatus("Copied code snippet"),
                                onTapFileReference: (target, {required isArtifact}) {
                                  if (isArtifact) {
                                    c.openArtifactTab(target);
                                  } else {
                                    c.openFileTab(target);
                                  }
                                },
                              ),
                              ...defaultComponentBuilders,
                            ],
                          ),
                        ),
                      ],
                    ),
                    // Inline comment composer (`S10`) floating visibly over the artifact viewport
                    if (_showCommentComposer)
                      Positioned(
                        left: 24,
                        right: 24,
                        bottom: 18,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 460),
                            child: _InlineCommentComposerCard(
                              controller: _commentDraftController,
                              focusNode: _commentFocusNode,
                              isEditing: _editingCommentId != null,
                              onCancel: () {
                                setState(() {
                                  _showCommentComposer = false;
                                  _editingCommentId = null;
                                });
                              },
                              onSubmit: _submitCommentDraft,
                            ),
                          ),
                        ),
                      ),
                    // Floating selection action popup (`Comment c` | `Quote ⌘L`, `S10`)
                    if (_selectedTextPreview != null && !_showCommentComposer)
                      Positioned(
                        top: 12,
                        right: 24,
                        child: Container(
                          key: const Key("antigravity_selection_action_popup"),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          decoration: BoxDecoration(
                            color: AntigravityColors.elevatedCard,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: AntigravityColors.hairlineBorder),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0xAA000000),
                                blurRadius: 18,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                key: const Key("antigravity_popup_comment_btn"),
                                borderRadius: BorderRadius.circular(6),
                                onTap: _openCommentComposerForSelection,
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        size: 13.5,
                                        color: AntigravityColors.textPrimary,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        "Comment",
                                        style: TextStyle(
                                          color: AntigravityColors.textPrimary,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        "c",
                                        style: TextStyle(
                                          color: AntigravityColors.textMuted,
                                          fontSize: 11,
                                          fontFamily: AntigravityTypography.monoFamily,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Container(width: 1, height: 16, color: AntigravityColors.dividerSubtle),
                              InkWell(
                                key: const Key("antigravity_popup_quote_btn"),
                                borderRadius: BorderRadius.circular(6),
                                onTap: _quoteCurrentSelection,
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.format_quote_rounded,
                                        size: 14,
                                        color: AntigravityColors.textPrimary,
                                      ),
                                      SizedBox(width: 5),
                                      Text(
                                        "Quote",
                                        style: TextStyle(
                                          color: AntigravityColors.textPrimary,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      SizedBox(width: 5),
                                      ShortcutKeyHint("⌘L"),
                                    ],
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
            ],
          ),
        ),
        // Right-side collapsible `Artifacts` rail (`216 px`, `S03`, `S10`, `S11`)
        if (c.showArtifactOutlineRail)
          Container(
            width: AntigravityLayout.artifactOutlineRailWidth,
            decoration: const BoxDecoration(
              color: AntigravityColors.canvasPrimary,
              border: Border(left: BorderSide(color: AntigravityColors.dividerSubtle)),
            ),
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    "Artifacts",
                    style: TextStyle(
                      color: AntigravityColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                for (final art in c.activeConversation.artifacts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => c.openArtifactTab(art.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                        decoration: BoxDecoration(
                          color: art.id == widget.artifact.id
                              ? const Color(0xFF16161B)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: art.id == widget.artifact.id
                                ? const Color(0xFF24242C)
                                : Colors.transparent,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              art.kind == ArtifactKind.walkthrough
                                  ? Icons.menu_book_outlined
                                  : Icons.description_outlined,
                              size: 13.5,
                              color: AntigravityColors.textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                art.title,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: art.id == widget.artifact.id
                                      ? AntigravityColors.textPrimary
                                      : AntigravityColors.textSecondary,
                                  fontSize: 12.5,
                                  fontWeight:
                                      art.id == widget.artifact.id ? FontWeight.w500 : FontWeight.w400,
                                ),
                              ),
                            ),
                            if (c.pendingCommentCountForTarget(art.id) > 0) ...[
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 11.5,
                                color: AntigravityColors.textMuted,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                "${c.pendingCommentCountForTarget(art.id)}",
                                style: const TextStyle(
                                  color: AntigravityColors.textMuted,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ],
                        ),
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

class _InlineCommentComposerCard extends StatelessWidget {
  const _InlineCommentComposerCard({
    required this.controller,
    required this.focusNode,
    required this.isEditing,
    required this.onCancel,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isEditing;
  final VoidCallback onCancel;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key("antigravity_inline_comment_composer"),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A20),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2E2E36)),
        boxShadow: const [
          BoxShadow(
            color: Color(0xBB000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFF23232A),
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextField(
              key: const Key("antigravity_inline_comment_input"),
              controller: controller,
              focusNode: focusNode,
              minLines: 1,
              maxLines: 4,
              onSubmitted: (_) => onSubmit(),
              style: const TextStyle(color: AntigravityColors.textPrimary, fontSize: 13),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: "Add feedback for the agent…",
                hintStyle: TextStyle(color: AntigravityColors.textMuted, fontSize: 13),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: onCancel,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  child: Text(
                    "Cancel",
                    style: TextStyle(color: AntigravityColors.textSecondary, fontSize: 12.5),
                  ),
                ),
              ),
              const Spacer(),
              InkWell(
                key: const Key("antigravity_inline_comment_submit"),
                borderRadius: BorderRadius.circular(999),
                onTap: onSubmit,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
    );
  }
}

class _AnchoredCommentCard extends StatelessWidget {
  const _AnchoredCommentCard({
    required this.comment,
    required this.onEdit,
    required this.onDelete,
  });

  final InlineReviewComment comment;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AntigravityColors.elevatedCard,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AntigravityColors.hairlineBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AntigravityColors.inlineCommentHighlightBg,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  comment.lineLabel,
                  style: const TextStyle(
                    color: AntigravityColors.linkBlue,
                    fontSize: 11,
                    fontFamily: AntigravityTypography.monoFamily,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (comment.isSubmitted)
                const Text(
                  "Submitted",
                  style: TextStyle(color: AntigravityColors.diffStatAdd, fontSize: 11.5),
                )
              else
                const Text(
                  "Pending",
                  style: TextStyle(color: AntigravityColors.textMuted, fontSize: 11.5),
                ),
              const Spacer(),
              InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: onEdit,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.edit_outlined, size: 14, color: AntigravityColors.textMuted),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: onDelete,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.delete_outline_rounded, size: 14, color: AntigravityColors.textMuted),
                ),
              ),
            ],
          ),
          if (comment.quotedExcerpt.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '"${comment.quotedExcerpt}"',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AntigravityColors.textMuted,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            comment.body,
            style: const TextStyle(
              color: AntigravityColors.textPrimary,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
