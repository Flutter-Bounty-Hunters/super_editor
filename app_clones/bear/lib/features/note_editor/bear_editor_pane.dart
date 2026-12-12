import "dart:async";

import "package:bear/infrastructure/editor/bear_autocomplete_popovers.dart";
import "package:bear/infrastructure/editor/bear_editor_commands.dart";
import "package:bear/infrastructure/editor/bear_emoji_autocomplete.dart";
import "package:bear/infrastructure/editor/bear_find_bar.dart";
import "package:bear/infrastructure/editor/bear_folding.dart";
import "package:bear/infrastructure/editor/bear_formatting_bar.dart";
import "package:bear/infrastructure/editor/bear_info_panel.dart";
import "package:bear/infrastructure/editor/bear_keyboard_actions.dart";
import "package:bear/infrastructure/editor/bear_overlays.dart";
import "package:bear/infrastructure/editor/bear_reactions.dart";
import "package:bear/infrastructure/editor/bear_stylesheet.dart";
import "package:bear/infrastructure/editor/bear_top_toolbar.dart";
import "package:bear/infrastructure/editor/components/bear_callout_component.dart";
import "package:bear/infrastructure/editor/components/bear_components.dart";
import "package:bear/infrastructure/editor/components/bear_table_component.dart";
import "package:bear/infrastructure/editor/document/bear_attributions.dart";
import "package:bear/infrastructure/editor/document/bear_rich_nodes.dart";
import "package:bear/infrastructure/notes/bear_note.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:super_editor/super_editor.dart";

/// Bear 3.0.7 Editor Pane combining [SuperEditor], the auto-hiding top-right Liquid Glass
/// capsule, the 3-tab Info Panel, Section & List Folding, In-Note Find & Replace,
/// Typewriter Mode, live Markdown Hide/Reveal, and `:emoji` / `#tag` / `[[wikilink]]` autocomplete.
class BearEditorPane extends StatefulWidget {
  const BearEditorPane({
    super.key,
    required this.note,
    this.allNotes = const [],
    this.allTags = const [],
    required this.paneMode,
    required this.isDarkTheme,
    required this.onNoteContentChanged,
    required this.onNewNote,
    required this.onTogglePin,
    required this.onChangePaneMode,
    required this.onToggleTheme,
    required this.onTrashNote,
    this.onOpenNoteById,
    this.onOpenNoteByTitle,
    this.initialTopToolbarVisible = true,
    this.showTopToolbar = true,
    this.initialFindBarVisible = false,
  });

  final BearNote note;
  final List<BearNote> allNotes;
  final List<String> allTags;
  final BearPaneMode paneMode;
  final bool isDarkTheme;
  final VoidCallback onNoteContentChanged;
  final VoidCallback onNewNote;
  final VoidCallback onTogglePin;
  final ValueChanged<BearPaneMode> onChangePaneMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onTrashNote;
  final ValueChanged<String>? onOpenNoteById;
  final String? Function(String title)? onOpenNoteByTitle;
  final bool initialTopToolbarVisible;
  final bool showTopToolbar;
  final bool initialFindBarVisible;

  @override
  State<BearEditorPane> createState() => _BearEditorPaneState();
}

class _BearEditorPaneState extends State<BearEditorPane> {
  late MutableDocumentComposer _composer;
  late Editor _editor;
  late FunctionalEditListener _editorEditListener;
  late BearMarkdownRevealController _revealController;
  final _editorFocusNode = FocusNode();
  final _scrollController = ScrollController();
  final GlobalKey _documentLayoutKey = GlobalKey();

  late bool _isTopToolbarVisible = widget.showTopToolbar && widget.initialTopToolbarVisible;
  var _isFormattingBarVisible = false;
  var _isInfoPopoverVisible = false;
  var _isTypewriterMode = false;

  // Section & List Folding state (`S10`, `⌘'`)
  final _foldedNodeIds = <String>{};

  // In-Note Find & Replace state (`13_find_and_replace_bar.jpg`, `⌘F` / `⌥⌘F`)
  late bool _isFindBarVisible = widget.initialFindBarVisible;
  var _isReplaceVisible = false;
  var _caseSensitive = false;
  final _findController = TextEditingController();
  final _replaceController = TextEditingController();
  final _findFocusNode = FocusNode();
  List<BearFindMatch> _findMatches = const [];
  var _activeMatchIndex = 0;

  // Autocomplete popover state (`:emoji`, `#tag`, `[[wikilink]]`)
  BearEmojiTrigger? _emojiTrigger;
  List<BearEmojiEntry> _emojiMatches = const [];
  BearTagTrigger? _tagTrigger;
  List<String> _tagMatches = const [];
  BearWikiLinkTrigger? _wikiLinkTrigger;
  List<BearWikiLinkCandidate> _wikiLinkMatches = const [];
  var _autocompleteSelectedIndex = 0;

  // Pending heading jump after cross-note `[[Note/Heading]]` navigation
  String? _pendingHeadingTitleJump;

  @override
  void initState() {
    super.initState();
    _initEditorForNote(widget.note);
  }

  @override
  void didUpdateWidget(BearEditorPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.note.id == widget.note.id) {
      return;
    }
    _editor.removeListener(_editorEditListener);
    _revealController
      ..collapseAll()
      ..dispose();
    _composer.dispose();
    _initEditorForNote(widget.note);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    _isInfoPopoverVisible = false;
    _foldedNodeIds.clear();
    _clearAutocomplete();
    if (_isFindBarVisible && _findController.text.isNotEmpty) {
      _recomputeFindMatches(jumpToActive: false);
    } else {
      _findMatches = const [];
      _activeMatchIndex = 0;
    }

    final pendingHeading = _pendingHeadingTitleJump;
    if (pendingHeading != null) {
      _pendingHeadingTitleJump = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _jumpToHeadingByTitle(pendingHeading);
        }
      });
    }
  }

  void _initEditorForNote(BearNote note) {
    _composer = MutableDocumentComposer();
    _editorEditListener = FunctionalEditListener(_onEditorChange);
    _editor = Editor(
      editables: {
        Editor.documentKey: note.document,
        Editor.composerKey: _composer,
      },
      requestHandlers: [
        bearTableRequestHandler,
        bearCalloutNewlineRequestHandler,
        ...defaultRequestHandlers,
      ],
      reactionPipeline: [
        const BearIgnoreInCodeBlockReaction(BearCalloutConversionReaction()),
        const BearIgnoreInCodeBlockReaction(BearPipeTableConversionReaction()),
        const BearIgnoreInCodeBlockReaction(BearTodoConversionReaction()),
        const BearIgnoreInCodeBlockReaction(BearCodeBlockConversionReaction()),
        const BearIgnoreInCodeBlockReaction(BearInlineMarkdownReaction()),
        const BearIgnoreInCodeBlockReaction(BearTagReaction()),
        const BearIgnoreInCodeBlockReaction(BearWikiLinkReaction()),
        for (final reaction in defaultEditorReactions.whereType<EditReaction>())
          if (reaction is UpdateComposerTextStylesReaction ||
              reaction is UpdateSubTaskIndentAfterTaskDeletionReaction)
            reaction
          else
            BearIgnoreInCodeBlockReaction(reaction),
      ],
      isHistoryEnabled: true,
    )..addListener(_editorEditListener);

    _revealController = BearMarkdownRevealController(editor: _editor);
  }

  @override
  void dispose() {
    _editor.removeListener(_editorEditListener);
    _revealController
      ..collapseAll()
      ..dispose();
    _composer.dispose();
    _editorFocusNode.dispose();
    _scrollController.dispose();
    _findController.dispose();
    _replaceController.dispose();
    _findFocusNode.dispose();
    super.dispose();
  }

  void _clearAutocomplete() {
    _emojiTrigger = null;
    _emojiMatches = const [];
    _tagTrigger = null;
    _tagMatches = const [];
    _wikiLinkTrigger = null;
    _wikiLinkMatches = const [];
    _autocompleteSelectedIndex = 0;
  }

  void _onEditorChange(List<EditEvent> changeList) {
    if (_revealController.isUpdating) {
      return;
    }

    var hasContentChange = false;
    var hasSelectionChange = false;
    for (final change in changeList) {
      if (change is SelectionChangeEvent) {
        hasSelectionChange = true;
        continue;
      }
      if (change is ComposingRegionChangeEvent) {
        continue;
      }
      hasContentChange = true;
    }

    _updateAutocompleteTriggers();

    if (hasContentChange) {
      widget.onNoteContentChanged();
      if (_isFindBarVisible && _findController.text.isNotEmpty) {
        _recomputeFindMatches(jumpToActive: false);
      }
      if (_isTopToolbarVisible && mounted) {
        setState(() {
          _isTopToolbarVisible = false;
        });
      }
    }

    if (_isTypewriterMode && (hasContentChange || hasSelectionChange)) {
      _scheduleTypewriterCenter();
    }
  }

  // ---------------------------------------------------------------------------
  // Autocomplete (`[[wikilink]]`, `#tag`, `:emoji`)
  // ---------------------------------------------------------------------------

  void _updateAutocompleteTriggers() {
    final selection = _composer.selection;
    BearWikiLinkTrigger? nextWiki;
    List<BearWikiLinkCandidate> nextWikiMatches = const [];
    BearTagTrigger? nextTag;
    List<String> nextTagMatches = const [];
    BearEmojiTrigger? nextEmoji;
    List<BearEmojiEntry> nextEmojiMatches = const [];

    if (selection != null && selection.isCollapsed && selection.extent.nodePosition is TextNodePosition) {
      final node = widget.note.document.getNodeById(selection.extent.nodeId);
      if (node is TextNode &&
          !(node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution)) {
        final offset = (selection.extent.nodePosition as TextNodePosition).offset;
        final text = node.text.toPlainText();
        if (offset >= 1 && offset <= text.length) {
          final prefix = text.substring(0, offset);

          // 1. Check `[[wikilink` trigger (works right after typing `[[`)
          final wikiMatch = RegExp(r"\[\[([^\]\n]*)$").firstMatch(prefix);
          if (wikiMatch != null) {
            final query = wikiMatch.group(1)!;
            final matches = searchBearWikiLinks(widget.allNotes, query);
            if (matches.isNotEmpty) {
              nextWiki = BearWikiLinkTrigger(
                nodeId: node.id,
                openOffset: wikiMatch.start,
                endOffset: offset,
                query: query,
              );
              nextWikiMatches = matches;
            }
          }

          // 2. Check `#tag` trigger (requires 1+ char after `#` so `# ` headings never clash)
          if (nextWiki == null) {
            final tagMatch = RegExp(r"(?:^|\s)#([a-zA-Z0-9/_-][^\n#]{0,30})$").firstMatch(prefix);
            if (tagMatch != null) {
              final query = tagMatch.group(1)!;
              final hashOffset = offset - query.length - 1;
              final matches = searchBearTags(widget.allTags, query);
              if (matches.isNotEmpty) {
                nextTag = BearTagTrigger(
                  nodeId: node.id,
                  hashOffset: hashOffset,
                  endOffset: offset,
                  query: query,
                );
                nextTagMatches = matches;
              }
            }
          }

          // 3. Check `:emoji` trigger (2+ chars after `:`)
          if (nextWiki == null && nextTag == null && offset >= 2) {
            final emojiMatch = RegExp(r"(?:^|\s):([a-zA-Z0-9_]{2,})$").firstMatch(prefix);
            if (emojiMatch != null) {
              final query = emojiMatch.group(1)!;
              final colonOffset = offset - query.length - 1;
              final matches = searchBearEmojis(query);
              if (matches.isNotEmpty) {
                nextEmoji = BearEmojiTrigger(
                  nodeId: node.id,
                  colonOffset: colonOffset,
                  endOffset: offset,
                  query: query,
                );
                nextEmojiMatches = matches;
              }
            }
          }
        }
      }
    }

    final changed = nextWiki?.query != _wikiLinkTrigger?.query ||
        nextWiki?.nodeId != _wikiLinkTrigger?.nodeId ||
        nextWikiMatches.length != _wikiLinkMatches.length ||
        nextTag?.query != _tagTrigger?.query ||
        nextTag?.nodeId != _tagTrigger?.nodeId ||
        nextTagMatches.length != _tagMatches.length ||
        nextEmoji?.query != _emojiTrigger?.query ||
        nextEmoji?.nodeId != _emojiTrigger?.nodeId ||
        nextEmojiMatches.length != _emojiMatches.length;

    if (changed && mounted) {
      setState(() {
        _wikiLinkTrigger = nextWiki;
        _wikiLinkMatches = nextWikiMatches;
        _tagTrigger = nextTag;
        _tagMatches = nextTagMatches;
        _emojiTrigger = nextEmoji;
        _emojiMatches = nextEmojiMatches;
        _autocompleteSelectedIndex = 0;
      });
    }
  }

  void _selectEmoji(BearEmojiEntry entry) {
    final trigger = _emojiTrigger;
    if (trigger == null) {
      return;
    }
    setState(_clearAutocomplete);
    BearEditorCommands.replaceEmojiTrigger(_editor, trigger, entry);
  }

  void _selectTag(String tag) {
    final trigger = _tagTrigger;
    if (trigger == null) {
      return;
    }
    setState(_clearAutocomplete);
    BearEditorCommands.replaceTagTrigger(_editor, trigger, tag);
  }

  void _selectWikiLink(BearWikiLinkCandidate candidate) {
    final trigger = _wikiLinkTrigger;
    if (trigger == null) {
      return;
    }
    setState(_clearAutocomplete);
    BearEditorCommands.replaceWikiLinkTrigger(_editor, trigger, candidate);
  }

  bool _handleAutocompletePopoverKey(KeyDownEvent event) {
    final itemCount = _wikiLinkTrigger != null
        ? _wikiLinkMatches.length
        : _tagTrigger != null
            ? _tagMatches.length
            : _emojiTrigger != null
                ? _emojiMatches.length
                : 0;
    if (itemCount == 0) {
      return false;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _autocompleteSelectedIndex = (_autocompleteSelectedIndex + 1) % itemCount;
      });
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _autocompleteSelectedIndex = (_autocompleteSelectedIndex - 1 + itemCount) % itemCount;
      });
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.tab) {
      final index = _autocompleteSelectedIndex.clamp(0, itemCount - 1);
      if (_wikiLinkTrigger != null) {
        _selectWikiLink(_wikiLinkMatches[index]);
      } else if (_tagTrigger != null) {
        _selectTag(_tagMatches[index]);
      } else if (_emojiTrigger != null) {
        _selectEmoji(_emojiMatches[index]);
      }
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      setState(_clearAutocomplete);
      return true;
    }
    return false;
  }

  // ---------------------------------------------------------------------------
  // Folding (`S10`, `⌘'`)
  // ---------------------------------------------------------------------------

  void _toggleFoldNode(String nodeId) {
    setState(() {
      if (_foldedNodeIds.contains(nodeId)) {
        _foldedNodeIds.remove(nodeId);
      } else {
        _foldedNodeIds.add(nodeId);
        // If caret is inside a node that just collapsed, lift caret to the folded anchor.
        final hidden = computeBearFoldedHiddenNodeIds(widget.note.document, _foldedNodeIds);
        final currentNodeId = _composer.selection?.extent.nodeId;
        if (currentNodeId != null && hidden.contains(currentNodeId)) {
          final anchor = widget.note.document.getNodeById(nodeId);
          final anchorLen = anchor is TextNode ? anchor.text.length : 0;
          _editor.execute([
            ChangeSelectionRequest(
              DocumentSelection.collapsed(
                position: DocumentPosition(
                  nodeId: nodeId,
                  nodePosition: TextNodePosition(offset: anchorLen),
                ),
              ),
              SelectionChangeType.placeCaret,
              SelectionReason.userInteraction,
            ),
          ]);
        }
      }
    });
  }

  void _toggleFoldAtCaret() {
    final targetId = findBearFoldTargetNodeId(
      widget.note.document,
      _composer.selection?.extent.nodeId,
    );
    if (targetId != null) {
      _toggleFoldNode(targetId);
    }
  }

  // ---------------------------------------------------------------------------
  // In-Note Find & Replace (`13_find_and_replace_bar.jpg`, `⌘F` / `⌥⌘F`)
  // ---------------------------------------------------------------------------

  void _openFindBar({required bool showReplace}) {
    setState(() {
      _isFindBarVisible = true;
      _isReplaceVisible = showReplace;
      _isTopToolbarVisible = widget.showTopToolbar;
    });
    _recomputeFindMatches(jumpToActive: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _findFocusNode.requestFocus();
      }
    });
  }

  void _closeFindBar() {
    setState(() {
      _isFindBarVisible = false;
      _isReplaceVisible = false;
      _findMatches = const [];
      _activeMatchIndex = 0;
    });
    _editorFocusNode.requestFocus();
  }

  void _recomputeFindMatches({bool jumpToActive = true}) {
    final query = _findController.text;
    final matches = findBearDocumentMatches(
      widget.note.document,
      query,
      caseSensitive: _caseSensitive,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _findMatches = matches;
      if (matches.isEmpty) {
        _activeMatchIndex = 0;
      } else {
        _activeMatchIndex = _activeMatchIndex.clamp(0, matches.length - 1);
      }
    });
    if (jumpToActive && matches.isNotEmpty) {
      _scrollToDocumentPosition(
        DocumentPosition(
          nodeId: matches[_activeMatchIndex].nodeId,
          nodePosition: TextNodePosition(offset: matches[_activeMatchIndex].start),
        ),
        viewportBias: 0.35,
        onlyIfOffscreen: true,
      );
    }
  }

  void _stepFindMatch(int delta) {
    if (_findMatches.isEmpty) {
      return;
    }
    final nextIndex = (_activeMatchIndex + delta + _findMatches.length) % _findMatches.length;
    setState(() {
      _activeMatchIndex = nextIndex;
    });
    final match = _findMatches[nextIndex];
    _ensureNodeVisible(match.nodeId);
    _scrollToDocumentPosition(
      DocumentPosition(
        nodeId: match.nodeId,
        nodePosition: TextNodePosition(offset: match.start),
      ),
      viewportBias: 0.35,
      onlyIfOffscreen: true,
    );
  }

  void _replaceCurrentFindMatch() {
    if (_findMatches.isEmpty) {
      return;
    }
    final match = _findMatches[_activeMatchIndex.clamp(0, _findMatches.length - 1)];
    BearEditorCommands.replaceFindMatch(_editor, match, _replaceController.text);
    _recomputeFindMatches(jumpToActive: true);
  }

  void _replaceAllFindMatches() {
    if (_findMatches.isEmpty) {
      return;
    }
    BearEditorCommands.replaceAllFindMatches(_editor, _findMatches, _replaceController.text);
    _recomputeFindMatches(jumpToActive: false);
  }

  // ---------------------------------------------------------------------------
  // TOC Jump, WikiLink Navigation & Typewriter Mode (`14_typewriter_mode_v3.jpg`)
  // ---------------------------------------------------------------------------

  void _ensureNodeVisible(String nodeId) {
    if (_foldedNodeIds.isEmpty) {
      return;
    }
    final hidden = computeBearFoldedHiddenNodeIds(widget.note.document, _foldedNodeIds);
    if (hidden.contains(nodeId)) {
      setState(_foldedNodeIds.clear);
    }
  }

  void _jumpToHeadingNode(String nodeId) {
    _ensureNodeVisible(nodeId);
    final node = widget.note.document.getNodeById(nodeId);
    if (node is! TextNode) {
      return;
    }
    final targetPos = DocumentPosition(
      nodeId: nodeId,
      nodePosition: const TextNodePosition(offset: 0),
    );
    _editor.execute([
      ChangeSelectionRequest(
        DocumentSelection.collapsed(position: targetPos),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (widget.note.document.firstOrNull?.id == nodeId && _scrollController.hasClients) {
        unawaited(_scrollController.animateTo(
          _scrollController.position.minScrollExtent,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
        ));
        return;
      }
      _scrollToDocumentPosition(targetPos, viewportBias: 0.14, animate: true);
    });
  }

  void _jumpToHeadingByTitle(String headingTitle) {
    final target = headingTitle.trim().toLowerCase();
    for (final node in widget.note.document) {
      if (BearEditorCommands.headingLevelForNode(node) == null || node is! ParagraphNode) {
        continue;
      }
      if (node.text.toPlainText().trim().toLowerCase() == target) {
        _jumpToHeadingNode(node.id);
        return;
      }
    }
  }

  void _handleOpenWikiLink(String targetNoteTitle, String? targetHeading) {
    if (targetNoteTitle.isEmpty && targetHeading != null) {
      _jumpToHeadingByTitle(targetHeading);
      return;
    }
    if (targetNoteTitle.trim().toLowerCase() == widget.note.title.trim().toLowerCase()) {
      if (targetHeading != null) {
        _jumpToHeadingByTitle(targetHeading);
      }
      return;
    }
    _pendingHeadingTitleJump = targetHeading;
    final openedId = widget.onOpenNoteByTitle?.call(targetNoteTitle);
    if (openedId == null) {
      _pendingHeadingTitleJump = null;
    }
  }

  void _toggleTypewriterMode() {
    final topPaddingDelta = 240.0 - (_isFindBarVisible ? 20.0 : 56.0);
    setState(() {
      _isTypewriterMode = !_isTypewriterMode;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        return;
      }
      final pos = _scrollController.position;
      if (_isTypewriterMode) {
        final compensated = (_scrollController.offset + topPaddingDelta).clamp(
          pos.minScrollExtent,
          pos.maxScrollExtent,
        );
        _scrollController.jumpTo(compensated);
        final selection = _composer.selection;
        if (selection != null) {
          _scrollToDocumentPosition(selection.extent, viewportBias: 0.46, animate: true);
        }
      } else {
        final compensated = (_scrollController.offset - topPaddingDelta).clamp(
          pos.minScrollExtent,
          pos.maxScrollExtent,
        );
        _scrollController.jumpTo(compensated);
      }
    });
  }

  void _scheduleTypewriterCenter() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isTypewriterMode) {
        return;
      }
      final selection = _composer.selection;
      if (selection == null) {
        return;
      }
      _scrollToDocumentPosition(selection.extent, viewportBias: 0.46, animate: true);
    });
  }

  void _scrollToDocumentPosition(
    DocumentPosition position, {
    required double viewportBias,
    bool animate = false,
    bool onlyIfOffscreen = false,
  }) {
    if (!_scrollController.hasClients) {
      return;
    }
    final layout = _documentLayoutKey.currentState as DocumentLayout?;
    if (layout == null) {
      return;
    }
    final rect = layout.getRectForPosition(position);
    if (rect == null) {
      return;
    }
    final pos = _scrollController.position;
    if (onlyIfOffscreen) {
      final visibleTop = _scrollController.offset + 20.0;
      final visibleBottom = _scrollController.offset + pos.viewportDimension - 20.0;
      if (rect.top >= visibleTop && rect.bottom <= visibleBottom) {
        return;
      }
    }
    final targetOffset = (rect.center.dy - pos.viewportDimension * viewportBias)
        .clamp(pos.minScrollExtent, pos.maxScrollExtent);
    if ((targetOffset - _scrollController.offset).abs() < 2.0) {
      return;
    }
    if (animate) {
      unawaited(_scrollController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
      ));
    } else {
      _scrollController.jumpTo(targetOffset);
    }
  }

  void _showTopToolbar() {
    if (!widget.showTopToolbar || _isTopToolbarVisible) {
      return;
    }
    setState(() {
      _isTopToolbarVisible = true;
    });
  }

  void _toggleFormattingBar() {
    setState(() {
      _isFormattingBarVisible = !_isFormattingBarVisible;
    });
  }

  void _toggleInfoPopover() {
    setState(() {
      _isInfoPopoverVisible = !_isInfoPopoverVisible;
    });
  }

  Future<void> _openEditLinkDialog({BearLinkPreviewNode? existingPreview}) async {
    final selection = _composer.selection;
    var initialTitle = existingPreview?.title ?? "";
    var initialUrl = existingPreview?.url ?? "";
    final showPreview = existingPreview != null;
    String? replacingStandaloneLinkNodeId;

    if (existingPreview == null && selection != null) {
      final normalized = selection.normalize(widget.note.document);
      final node = widget.note.document.getNodeById(normalized.start.nodeId);
      if (node is TextNode && normalized.start.nodeId == normalized.end.nodeId && node.text.isNotEmpty) {
        final plain = node.text.toPlainText();
        if (!selection.isCollapsed) {
          final start = (normalized.start.nodePosition as TextNodePosition).offset;
          final end = (normalized.end.nodePosition as TextNodePosition).offset;
          initialTitle = plain.substring(start, end);
          final existingLink = node.text
              .getAttributionSpansInRange(
                attributionFilter: (a) => a is LinkAttribution,
                range: SpanRange(start, (end - 1).clamp(start, node.text.length - 1)),
              )
              .firstOrNull;
          if (existingLink != null && existingLink.attribution is LinkAttribution) {
            initialUrl = (existingLink.attribution as LinkAttribution).plainTextUri;
            if (existingLink.start == 0 && existingLink.end == node.text.length - 1) {
              replacingStandaloneLinkNodeId = node.id;
            }
          }
        } else {
          final caret = (normalized.start.nodePosition as TextNodePosition).offset;
          final probeOffset = caret >= node.text.length ? node.text.length - 1 : caret;
          final candidates = [probeOffset, if (caret > 0) caret - 1];
          for (final probe in candidates) {
            final linkSpan = node.text
                .getAttributionSpansInRange(
                  attributionFilter: (a) => a is LinkAttribution,
                  range: SpanRange(0, node.text.length - 1),
                )
                .where((s) => probe >= s.start && probe <= s.end)
                .firstOrNull;
            if (linkSpan == null || linkSpan.attribution is! LinkAttribution) {
              continue;
            }
            initialTitle = plain.substring(linkSpan.start, linkSpan.end + 1);
            initialUrl = (linkSpan.attribution as LinkAttribution).plainTextUri;
            if (linkSpan.start == 0 && linkSpan.end == node.text.length - 1) {
              replacingStandaloneLinkNodeId = node.id;
            }
            break;
          }
        }
      }
    }

    // Smart clipboard URL detection (Bear UX spec).
    if (initialUrl.isEmpty) {
      try {
        final clip = await Clipboard.getData(Clipboard.kTextPlain);
        final clipText = clip?.text?.trim() ?? "";
        if (clipText.startsWith("http://") || clipText.startsWith("https://")) {
          initialUrl = clipText;
        }
      } catch (_) {
        // Ignore clipboard errors in headless/test environments.
      }
    }

    if (!mounted) {
      return;
    }
    final theme = BearTheme.of(context);
    final result = await showDialog<({String title, String url, bool showPreview})>(
      context: context,
      builder: (_) => _BearEditLinkDialog(
        theme: theme,
        initialTitle: initialTitle,
        initialUrl: initialUrl,
        initialShowPreview: showPreview,
      ),
    );

    if (result == null) {
      if (mounted) {
        _editorFocusNode.requestFocus();
      }
      return;
    }
    if (existingPreview != null) {
      if (result.showPreview && result.url.trim().isNotEmpty) {
        BearEditorCommands.updateLinkPreview(
          _editor,
          nodeId: existingPreview.id,
          title: result.title,
          url: result.url,
        );
      } else {
        BearEditorCommands.convertLinkPreviewToInlineLink(
          _editor,
          nodeId: existingPreview.id,
          title: result.title,
          url: result.url,
        );
      }
    } else if (result.showPreview && result.url.trim().isNotEmpty) {
      if (replacingStandaloneLinkNodeId != null) {
        BearEditorCommands.replaceNodeWithLinkPreview(
          _editor,
          nodeId: replacingStandaloneLinkNodeId,
          title: result.title,
          url: result.url,
        );
      } else {
        BearEditorCommands.insertLinkPreview(
          _editor,
          title: result.title,
          url: result.url,
        );
      }
    } else {
      BearEditorCommands.applyLink(
        _editor,
        title: result.title,
        url: result.url,
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _editorFocusNode.requestFocus();
      }
    });
  }

  List<Widget> _buildCaretAnchoredAutocompletePopover(BuildContext context, BearThemeData theme) {
    Widget? popover;
    DocumentPosition? anchorPos;
    var popoverWidth = 260.0;

    if (_wikiLinkTrigger != null && _wikiLinkMatches.isNotEmpty) {
      popoverWidth = 300;
      anchorPos = DocumentPosition(
        nodeId: _wikiLinkTrigger!.nodeId,
        nodePosition: TextNodePosition(offset: _wikiLinkTrigger!.openOffset),
      );
      popover = BearWikiLinkAutocompletePopover(
        query: _wikiLinkTrigger!.query,
        candidates: _wikiLinkMatches,
        selectedIndex: _autocompleteSelectedIndex,
        theme: theme,
        onSelect: _selectWikiLink,
      );
    } else if (_tagTrigger != null && _tagMatches.isNotEmpty) {
      popoverWidth = 260;
      anchorPos = DocumentPosition(
        nodeId: _tagTrigger!.nodeId,
        nodePosition: TextNodePosition(offset: _tagTrigger!.hashOffset),
      );
      popover = BearTagAutocompletePopover(
        query: _tagTrigger!.query,
        tags: _tagMatches,
        selectedIndex: _autocompleteSelectedIndex,
        theme: theme,
        onSelect: _selectTag,
      );
    } else if (_emojiTrigger != null && _emojiMatches.isNotEmpty) {
      popoverWidth = 280;
      anchorPos = DocumentPosition(
        nodeId: _emojiTrigger!.nodeId,
        nodePosition: TextNodePosition(offset: _emojiTrigger!.colonOffset),
      );
      popover = BearEmojiAutocompletePopover(
        query: _emojiTrigger!.query,
        matches: _emojiMatches,
        selectedIndex: _autocompleteSelectedIndex,
        theme: theme,
        onSelect: _selectEmoji,
      );
    }

    if (popover == null || anchorPos == null) {
      return const [];
    }

    final anchor = _computePopoverPositionForDocumentPosition(
      context,
      anchorPos,
      popoverWidth: popoverWidth,
    );
    if (anchor != null) {
      return [
        Positioned(
          left: anchor.dx,
          top: anchor.dy,
          child: popover,
        ),
      ];
    }

    return [
      Positioned(
        left: 64,
        bottom: _isFormattingBarVisible ? 68 : 24,
        child: popover,
      ),
    ];
  }

  Offset? _computePopoverPositionForDocumentPosition(
    BuildContext context,
    DocumentPosition position, {
    required double popoverWidth,
  }) {
    final layout = _documentLayoutKey.currentState as DocumentLayout?;
    final paneBox = context.findRenderObject() as RenderBox?;
    if (layout == null || paneBox == null || !paneBox.hasSize) {
      return null;
    }

    final rect = layout.getRectForPosition(position);
    if (rect == null) {
      return null;
    }

    final scrollOffset = _scrollController.hasClients ? _scrollController.offset : 0.0;
    final findBarOffset = _isFindBarVisible ? (_isReplaceVisible ? 104.0 : 68.0) : 0.0;
    final rawX = rect.left;
    final rawY = rect.bottom - scrollOffset + findBarOffset + 6.0;

    final maxLeft = (paneBox.size.width - popoverWidth - 16).clamp(16.0, double.infinity);
    final clampedLeft = rawX.clamp(16.0, maxLeft);

    const estimatedPopoverHeight = 220.0;
    final bottomLimit = paneBox.size.height - (_isFormattingBarVisible ? 74 : 20);
    final top = rawY + estimatedPopoverHeight > bottomLimit
        ? (rawY - rect.height - estimatedPopoverHeight - 12).clamp(16.0, bottomLimit - 60)
        : rawY.clamp(16.0, bottomLimit - 60);

    return Offset(clampedLeft, top);
  }

  @override
  Widget build(BuildContext context) {
    final theme = BearTheme.of(context);
    final hiddenNodeIds = computeBearFoldedHiddenNodeIds(widget.note.document, _foldedNodeIds);

    return Listener(
      onPointerHover: (_) => _showTopToolbar(),
      onPointerMove: (_) => _showTopToolbar(),
      behavior: HitTestBehavior.translucent,
      child: ColoredBox(
        color: theme.editorBackground,
        child: Stack(
          children: [
            Positioned.fill(
              child: Column(
                children: [
                  if (_isFindBarVisible)
                    BearFindReplaceBar(
                      theme: theme,
                      findController: _findController,
                      replaceController: _replaceController,
                      findFocusNode: _findFocusNode,
                      showReplace: _isReplaceVisible,
                      caseSensitive: _caseSensitive,
                      matchCount: _findMatches.length,
                      activeMatchIndex: _activeMatchIndex,
                      topPadding: widget.showTopToolbar ? 52 : 16,
                      onQueryChanged: (_) => _recomputeFindMatches(),
                      onToggleShowReplace: () => setState(() => _isReplaceVisible = !_isReplaceVisible),
                      onToggleCaseSensitive: () {
                        setState(() => _caseSensitive = !_caseSensitive);
                        _recomputeFindMatches();
                      },
                      onPreviousMatch: () => _stepFindMatch(-1),
                      onNextMatch: () => _stepFindMatch(1),
                      onReplaceCurrent: _replaceCurrentFindMatch,
                      onReplaceAll: _replaceAllFindMatches,
                      onClose: _closeFindBar,
                    ),
                  Expanded(
                    child: SuperEditor(
                      key: ValueKey("bear_editor_${widget.note.id}"),
                      editor: _editor,
                      focusNode: _editorFocusNode,
                      scrollController: _scrollController,
                      documentLayoutKey: _documentLayoutKey,
                      stylesheet: buildBearStylesheet(
                        theme,
                        isTypewriterMode: _isTypewriterMode,
                        isFindBarVisible: _isFindBarVisible,
                      ),
                      customStylePhases: [
                        CustomUnderlineStyler(),
                      ],
                      selectionStyle: SelectionStyles(
                        selectionColor: theme.selectionColor,
                      ),
                      contentTapDelegateFactories: [
                        (editContext) => _BearInteractiveTapDelegate(
                              editor: _editor,
                              onOpenWikiLink: _handleOpenWikiLink,
                            ),
                      ],
                      componentBuilders: buildBearComponentBuilders(
                        editor: _editor,
                        theme: theme,
                        onEditLinkPreview: (node) => _openEditLinkDialog(existingPreview: node),
                        foldedNodeIds: _foldedNodeIds,
                        hiddenNodeIds: hiddenNodeIds,
                        onToggleFold: _toggleFoldNode,
                      ),
                      documentUnderlayBuilders: [
                        BearInlinePillUnderlayBuilder(
                          theme: theme,
                          hiddenNodeIds: hiddenNodeIds,
                        ),
                        if (_isFindBarVisible && _findMatches.isNotEmpty)
                          BearFindHighlightUnderlayBuilder(
                            theme: theme,
                            matches: _findMatches,
                            activeMatchIndex: _activeMatchIndex,
                            hiddenNodeIds: hiddenNodeIds,
                          ),
                      ],
                      documentOverlayBuilders: [
                        const SuperEditorIosHandlesDocumentLayerBuilder(),
                        const SuperEditorAndroidHandlesDocumentLayerBuilder(),
                        DefaultCaretOverlayBuilder(
                          caretStyle: CaretStyle(
                            width: BearThemeData.caretWidth,
                            color: theme.accent,
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                        BearLinkPencilOverlayBuilder(
                          theme: theme,
                          hiddenNodeIds: hiddenNodeIds,
                          onTapLinkPencil: (nodeId, start, end) {
                            _editor.execute([
                              ChangeSelectionRequest(
                                DocumentSelection(
                                  base: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: start)),
                                  extent: DocumentPosition(
                                    nodeId: nodeId,
                                    nodePosition: TextNodePosition(offset: end + 1),
                                  ),
                                ),
                                SelectionChangeType.expandSelection,
                                SelectionReason.userInteraction,
                              ),
                            ]);
                            unawaited(_openEditLinkDialog());
                          },
                        ),
                      ],
                      keyboardActions: buildBearKeyboardActions(
                        onNewNote: widget.onNewNote,
                        onOpenLinkDialog: _openEditLinkDialog,
                        onChangePaneMode: widget.onChangePaneMode,
                        onAutocompletePopoverKeyEvent: _handleAutocompletePopoverKey,
                        onToggleFold: _toggleFoldAtCaret,
                        onOpenFind: () => _openFindBar(showReplace: false),
                        onOpenFindReplace: () => _openFindBar(showReplace: true),
                        onToggleTypewriterMode: _toggleTypewriterMode,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Top-right Liquid Glass capsule (`BIU | ⓘ | ⋮`)
            if (widget.showTopToolbar)
              Positioned(
                top: BearThemeData.topPillTopInset,
                right: BearThemeData.topPillRightInset,
                child: BearTopToolbar(
                  isVisible: _isTopToolbarVisible,
                  isFormattingBarVisible: _isFormattingBarVisible,
                  isPinned: widget.note.isPinned,
                  paneMode: widget.paneMode,
                  isDarkTheme: widget.isDarkTheme,
                  isTypewriterMode: _isTypewriterMode,
                  onToggleFormattingBar: _toggleFormattingBar,
                  onToggleInfoPanel: _toggleInfoPopover,
                  onTogglePin: widget.onTogglePin,
                  onChangePaneMode: widget.onChangePaneMode,
                  onToggleTheme: widget.onToggleTheme,
                  onTrashNote: widget.onTrashNote,
                  onOpenFind: () => _openFindBar(showReplace: false),
                  onOpenFindReplace: () => _openFindBar(showReplace: true),
                  onToggleTypewriterMode: _toggleTypewriterMode,
                ),
              ),

            // Full 3-Tab Bear 3.0.7 Info Panel (`Statistics` | `Table Of Contents` | `Backlinks`)
            if (_isInfoPopoverVisible)
              Positioned(
                top: BearThemeData.topPillTopInset + BearThemeData.topPillHeight + 8,
                right: BearThemeData.topPillRightInset,
                child: BearInfoPanel(
                  note: widget.note,
                  allNotes: widget.allNotes,
                  foldedNodeIds: _foldedNodeIds,
                  theme: theme,
                  onJumpToHeading: _jumpToHeadingNode,
                  onOpenNote: (noteId) => widget.onOpenNoteById?.call(noteId),
                  onClose: () => setState(() => _isInfoPopoverVisible = false),
                ),
              ),

            // Autocomplete Popovers (`[[wikilink]]`, `#tag`, `:emoji`) anchored directly below the trigger token
            ..._buildCaretAnchoredAutocompletePopover(context, theme),

            // Hidden semantics/test hook for active Typewriter Mode (keeps Bear's canvas pure like S14)
            if (_isTypewriterMode)
              const Positioned(
                left: 0,
                bottom: 0,
                child: SizedBox.shrink(key: Key("bear_typewriter_mode_active")),
              ),

            // Bottom Formatting Bar (`S05`)
            AnimatedPositioned(
              left: 0,
              right: 0,
              bottom: _isFormattingBarVisible ? 16 : -64,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: IgnorePointer(
                ignoring: !_isFormattingBarVisible,
                child: BearFormattingBar(
                  editor: _editor,
                  onOpenLinkDialog: _openEditLinkDialog,
                  onToggleFold: _toggleFoldAtCaret,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Handles tapping inline Bear Footnote superscripts (`¹`) and `[[wikilinks]]` (`S12`, `S19`).
class _BearInteractiveTapDelegate extends ContentTapDelegate {
  _BearInteractiveTapDelegate({
    required this.editor,
    required this.onOpenWikiLink,
  });

  final Editor editor;
  final void Function(String targetNoteTitle, String? targetHeading) onOpenWikiLink;

  @override
  TapHandlingInstruction onTap(DocumentTapDetails details) {
    final pos = details.documentLayout.getDocumentPositionNearestToOffset(details.layoutOffset);
    if (pos == null || pos.nodePosition is! TextNodePosition) {
      return TapHandlingInstruction.continueHandling;
    }
    final node = editor.document.getNodeById(pos.nodeId);
    if (node is! TextNode || node is BearFootnoteDefinitionNode || node.text.isEmpty) {
      return TapHandlingInstruction.continueHandling;
    }
    final rawOffset = (pos.nodePosition as TextNodePosition).offset;
    final offset = rawOffset.clamp(0, node.text.length - 1);
    final candidateOffsets = <int>{
      offset,
      if (rawOffset > 0) (rawOffset - 1).clamp(0, node.text.length - 1),
    };

    for (final candidate in candidateOffsets) {
      if (candidate < 0 || candidate >= node.text.length) {
        continue;
      }
      final attrs = node.text.getAllAttributionsAt(candidate);
      for (final attr in attrs) {
        if (attr is BearFootnoteRefAttribution) {
          final glyphRect = details.documentLayout.getRectForSelection(
            DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: candidate)),
            DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: candidate + 1)),
          );
          if (glyphRect == null || glyphRect.inflate(6).contains(details.layoutOffset)) {
            BearEditorCommands.jumpToFootnoteDefinition(editor, attr.number);
            return TapHandlingInstruction.halt;
          }
        }
        if (candidate == offset && attr is BearWikiLinkAttribution) {
          onOpenWikiLink(attr.targetNoteTitle, attr.heading);
          return TapHandlingInstruction.halt;
        }
      }
    }
    return TapHandlingInstruction.continueHandling;
  }
}

class _BearEditLinkDialog extends StatefulWidget {
  const _BearEditLinkDialog({
    required this.theme,
    required this.initialTitle,
    required this.initialUrl,
    required this.initialShowPreview,
  });

  final BearThemeData theme;
  final String initialTitle;
  final String initialUrl;
  final bool initialShowPreview;

  @override
  State<_BearEditLinkDialog> createState() => _BearEditLinkDialogState();
}

class _BearEditLinkDialogState extends State<_BearEditLinkDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _urlController;
  late bool _showPreview;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _urlController = TextEditingController(text: widget.initialUrl);
    _showPreview = widget.initialShowPreview;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop((
      title: _titleController.text,
      url: _urlController.text,
      showPreview: _showPreview,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return AlertDialog(
      key: const Key("bear_edit_link_dialog"),
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      backgroundColor: theme.popoverBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.cardBorder),
      ),
      title: Center(
        child: Text(
          "Edit Link",
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: theme.headingText),
        ),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key("bear_link_title_field"),
                controller: _titleController,
                cursorColor: theme.accent,
                style: TextStyle(fontSize: 13.5, color: theme.bodyText),
                decoration: InputDecoration(
                  hintText: "Title",
                  hintStyle: TextStyle(fontSize: 13, color: theme.mutedSyntaxText),
                  filled: true,
                  fillColor: theme.codeBlockBackground,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.cardBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.accent.withValues(alpha: 0.7), width: 1.8),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key("bear_link_url_field"),
                controller: _urlController,
                autofocus: widget.initialUrl.isEmpty,
                cursorColor: theme.accent,
                style: TextStyle(fontSize: 13.5, color: theme.bodyText),
                decoration: InputDecoration(
                  hintText: "https://bear.app",
                  hintStyle: TextStyle(fontSize: 13, color: theme.mutedSyntaxText),
                  filled: true,
                  fillColor: theme.codeBlockBackground,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.cardBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.accent.withValues(alpha: 0.7), width: 1.8),
                  ),
                ),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      key: const Key("bear_link_show_preview_checkbox"),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _showPreview = !_showPreview),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            key: const Key("bear_link_show_preview_box"),
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: _showPreview ? theme.accent : theme.codeBlockBackground,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: _showPreview ? theme.accent : theme.cardBorder,
                              ),
                            ),
                            child: _showPreview
                                ? const Icon(Icons.check, size: 12, color: Colors.white)
                                : null,
                          ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            "Show Preview",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: theme.bodyText),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: theme.codeBlockBackground,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text("Cancel", style: TextStyle(fontSize: 13, color: theme.bodyText)),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key("bear_link_done_button"),
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.accent,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
                  ),
                  onPressed: _submit,
                  child: const Text("Done", style: TextStyle(fontSize: 13, color: Colors.white)),
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }
}
