import "dart:math" as math;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/editor/components/obsidian_callout_component.dart";
import "package:super_editor_obsidian/infrastructure/editor/components/obsidian_components.dart";
import "package:super_editor_obsidian/infrastructure/editor/components/obsidian_rich_components.dart";
import "package:super_editor_obsidian/infrastructure/editor/components/obsidian_table_component.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_autocomplete_popovers.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_editor_commands.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_find_bar.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_folding.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_keyboard_actions.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_overlays.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_properties_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_reactions.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_stylesheet.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

/// Controller allowing the workspace shell (Command Palette, Outline sidebar, shortcuts)
/// to drive the active [ObsidianEditorPane] directly.
class ObsidianEditorPaneController {
  _ObsidianEditorPaneState? _state;

  Editor? get editor => _state?._editor;

  ScrollController? get scrollController => _state?._scrollController;

  void notifyUserInteraction() => _state?._revealController.notifyUserInteraction();

  void openFindBar({bool withReplace = false}) => _state?._openFindBar(withReplace: withReplace);

  void togglePropertiesExpanded() => _state?._togglePropertiesExpanded();

  void addProperty() => _state?._addProperty();

  void foldAll() => _state?._foldAll();

  void unfoldAll() => _state?._unfoldAll();

  void jumpToHeading(String nodeId) => _state?._jumpToNode(nodeId);

  void insertCallout([ObsidianCalloutType type = ObsidianCalloutType.note]) =>
      _state?._runOnEditor((e) => ObsidianEditorCommands.insertCallout(e, type: type));

  void insertTable() => _state?._runOnEditor(ObsidianEditorCommands.insertTable);

  void insertCodeBlock() => _state?._runOnEditor(ObsidianEditorCommands.insertCodeBlock);

  void insertHorizontalRule() => _state?._runOnEditor(ObsidianEditorCommands.insertHorizontalRule);

  void insertFootnote() => _state?._runOnEditor(ObsidianEditorCommands.insertFootnote);

  void toggleHighlight(ObsidianHighlightColor color) =>
      _state?._runOnEditor((e) => ObsidianEditorCommands.applyHighlightColor(e, color));

  void focusEditor() => _state?._editorFocusNode.requestFocus();

  void focusInlineTitle() => _state?._titleFocusNode.requestFocus();
}

/// Obsidian 1.15.1 Document Editor Pane (`S01`, `S04`, `S05`, `S08`, `S10`, `S11`, `S12`, `S15`):
/// - `40 px` Pane View Header (`← →` with History popover, breadcrumb, `📖`/`✎` mode toggle, `⋮` menu)
/// - Centered `700 px` readable column with editable Inline Title + collapsible Properties editor
/// - [SuperEditor] Live Preview & Reading View + Source Mode plain Markdown view
/// - Caret-anchored `[[wikilink]]`/`[[#heading]]`/`[[^block]]`, `==` 6-color highlight picker, `/` slash commands
/// - v1.14 inline highlight swatch, Page Preview hover card, In-Note Find & Replace, and Image Lightbox
class ObsidianEditorPane extends StatefulWidget {
  const ObsidianEditorPane({
    super.key,
    required this.paneId,
    required this.tab,
    required this.note,
    required this.allNotes,
    required this.theme,
    required this.onNoteChanged,
    required this.onRenameNote,
    required this.onOpenNoteByTitle,
    required this.onToggleViewMode,
    required this.onSetViewMode,
    required this.onNavigateBack,
    required this.onNavigateForward,
    required this.onSplitRight,
    required this.onTogglePinTab,
    required this.onToggleBookmark,
    required this.onDeleteNote,
    this.controller,
    this.readableLineLength = true,
    this.showViewHeader = true,
    this.showInlineTitle = true,
    this.showProperties = true,
    this.initialFindBarVisible = false,
    this.isActivePane = true,
    this.onPaneFocused,
  });

  final String paneId;
  final ObsidianEditorTab tab;
  final ObsidianNote note;
  final List<ObsidianNote> allNotes;
  final ObsidianThemeData theme;
  final VoidCallback onNoteChanged;
  final ValueChanged<String> onRenameNote;
  final void Function(String title, {bool openInNewTab}) onOpenNoteByTitle;
  final VoidCallback onToggleViewMode;
  final ValueChanged<ObsidianViewMode> onSetViewMode;
  final ValueChanged<int> onNavigateBack;
  final ValueChanged<int> onNavigateForward;
  final VoidCallback onSplitRight;
  final VoidCallback onTogglePinTab;
  final VoidCallback onToggleBookmark;
  final VoidCallback onDeleteNote;
  final ObsidianEditorPaneController? controller;
  final bool readableLineLength;
  final bool showViewHeader;
  final bool showInlineTitle;
  final bool showProperties;
  final bool initialFindBarVisible;
  final bool isActivePane;
  final VoidCallback? onPaneFocused;

  @override
  State<ObsidianEditorPane> createState() => _ObsidianEditorPaneState();
}

class _ObsidianEditorPaneState extends State<ObsidianEditorPane> {
  static const _vaultImageAttachments = <({String fileName, String folder})>[
    (fileName: "knowledge-graph.png", folder: "Attachments"),
    (fileName: "system-architecture.png", folder: "Attachments"),
  ];

  late MutableDocumentComposer _composer;
  late Editor _editor;
  late FunctionalEditListener _editListener;
  late ObsidianLivePreviewRevealController _revealController;

  final _editorFocusNode = FocusNode();
  final _titleFocusNode = FocusNode();
  final _scrollController = ScrollController();
  final GlobalKey<State<StatefulWidget>> _documentLayoutKey = GlobalKey();
  final GlobalKey _paneStackKey = GlobalKey();
  late TextEditingController _titleController;

  // Folding & Properties state
  final _foldedNodeIds = <String>{};
  final _propertiesController = ObsidianPropertiesEditorController();
  var _propertiesExpanded = true;
  var _isCreatingFirstProperty = false;

  // Find & Replace state
  late bool _isFindBarVisible = widget.initialFindBarVisible;
  var _isReplaceVisible = false;
  var _caseSensitive = false;
  final _findController = TextEditingController();
  final _replaceController = TextEditingController();
  final _findFocusNode = FocusNode();
  final _replaceFocusNode = FocusNode();
  List<ObsidianFindMatch> _findMatches = const [];
  var _activeMatchIndex = 0;
  var _isUpdatingFindHighlights = false;

  // Caret-anchored popover states
  _AutocompleteTrigger? _wikiTrigger;
  List<ObsidianLinkSuggestion> _wikiSuggestions = const [];
  _AutocompleteTrigger? _highlightTrigger;
  _AutocompleteTrigger? _slashTrigger;
  List<ObsidianSlashCommand> _slashSuggestions = const [];
  var _popoverSelectedIndex = 0;

  // Page preview & Lightbox overlays
  ObsidianNote? _pagePreviewNote;
  String? _pagePreviewHeading;
  String? _pagePreviewBlockId;
  Rect? _pagePreviewLinkRectLocal;
  Offset? _lastHoverGlobalPosition;
  var _isHoveringPagePreviewCard = false;
  var _isHoveringWikiLink = false;
  ObsidianImageNode? _lightboxImage;
  var _lightboxZoom = 1.0;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note.title);
    widget.controller?._state = this;
    _initEditorForNote(widget.note);
  }

  @override
  void didUpdateWidget(ObsidianEditorPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    widget.controller?._state = this;

    if (oldWidget.note.title != widget.note.title && _titleController.text != widget.note.title) {
      _titleController.text = widget.note.title;
    }

    if (oldWidget.tab.viewMode != widget.tab.viewMode) {
      _revealController.isEnabled = widget.tab.viewMode.isLivePreview;
      if (!widget.tab.viewMode.isLivePreview) {
        _revealController.collapseAll();
      }
      if (widget.tab.viewMode.isReading) {
        _editor.execute([const ClearSelectionRequest()]);
      }
      _clearPagePreview();
    }

    if (oldWidget.note.id == widget.note.id) {
      return;
    }

    _editor.removeListener(_editListener);
    _revealController
      ..collapseAll()
      ..dispose();
    _composer.dispose();
    _titleController.text = widget.note.title;
    _foldedNodeIds.clear();
    _isCreatingFirstProperty = false;
    _clearPopovers();
    _clearPagePreview();
    _lightboxImage = null;
    _initEditorForNote(widget.note);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    if (_isFindBarVisible && _findController.text.isNotEmpty) {
      _recomputeFindMatches(jumpToActive: false);
    } else {
      _findMatches = const [];
      _activeMatchIndex = 0;
    }
  }

  void _initEditorForNote(ObsidianNote note) {
    _composer = MutableDocumentComposer();
    _editListener = FunctionalEditListener(_onEditorChange);
    _editor = Editor(
      editables: {
        Editor.documentKey: note.document,
        Editor.composerKey: _composer,
      },
      requestHandlers: [
        obsidianTableRequestHandler,
        obsidianCalloutNewlineRequestHandler,
        obsidianCodeAndFootnoteNewlineRequestHandler,
        ...defaultRequestHandlers,
      ],
      reactionPipeline: [
        ObsidianIgnoreInCodeBlockReaction(
          ObsidianFrontmatterTriggerReaction(
            canTriggerFrontmatter: () =>
                mounted &&
                widget.showProperties &&
                widget.tab.viewMode.isLivePreview &&
                widget.note.properties.isEmpty &&
                !_isCreatingFirstProperty,
            onTriggerFrontmatter: _addProperty,
          ),
        ),
        const ObsidianIgnoreInCodeBlockReaction(ObsidianPipeTableConversionReaction()),
        const ObsidianIgnoreInCodeBlockReaction(ObsidianTodoConversionReaction()),
        const ObsidianIgnoreInCodeBlockReaction(ObsidianCodeBlockConversionReaction()),
        const ObsidianIgnoreInCodeBlockReaction(ObsidianInlineMarkdownReaction()),
        const ObsidianIgnoreInCodeBlockReaction(ObsidianTagReaction()),
        const ObsidianIgnoreInCodeBlockReaction(ObsidianImageEmbedReaction()),
        const ObsidianIgnoreInCodeBlockReaction(ObsidianTransclusionReaction()),
        ObsidianIgnoreInCodeBlockReaction(
          ObsidianWikiLinkReaction(
            noteTitleExists: (title) =>
                widget.allNotes.any((n) => n.title.toLowerCase() == title.trim().toLowerCase()),
          ),
        ),
        const ObsidianIgnoreInCodeBlockReaction(ObsidianExternalLinkReaction()),
        const ObsidianIgnoreInCodeBlockReaction(ObsidianFootnoteRefReaction()),
        const ObsidianIgnoreInCodeBlockReaction(ObsidianFootnoteDefinitionConversionReaction()),
        for (final reaction in defaultEditorReactions.whereType<EditReaction>())
          if (reaction is UpdateComposerTextStylesReaction)
            reaction
          else if (reaction is! UpdateSubTaskIndentAfterTaskDeletionReaction &&
              reaction is! DashConversionReaction)
            ObsidianIgnoreInCodeBlockReaction(reaction),
      ],
      isHistoryEnabled: true,
    )..addListener(_editListener);

    _revealController = ObsidianLivePreviewRevealController(
      editor: _editor,
      isEnabled: widget.tab.viewMode.isLivePreview,
      noteTitleExists: (title) =>
          widget.allNotes.any((n) => n.title.toLowerCase() == title.trim().toLowerCase()),
    );
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) {
      widget.controller?._state = null;
    }
    _editor.removeListener(_editListener);
    if (_findMatches.isNotEmpty) {
      _clearFindHighlights();
    }
    _revealController
      ..collapseAll()
      ..dispose();
    _composer.dispose();
    _titleController.dispose();
    _editorFocusNode.dispose();
    _titleFocusNode.dispose();
    _scrollController.dispose();
    _findController.dispose();
    _replaceController.dispose();
    _findFocusNode.dispose();
    _replaceFocusNode.dispose();
    super.dispose();
  }

  void _runOnEditor(void Function(Editor editor) action) {
    if (widget.tab.viewMode.isReading) {
      widget.onSetViewMode(ObsidianViewMode.livePreview);
    }
    action(_editor);
    widget.onNoteChanged();
    if (mounted) {
      setState(() {});
    }
  }

  void _onEditorChange(List<EditEvent> changeList) {
    if (_revealController.isUpdating || _isUpdatingFindHighlights) {
      return;
    }

    var hasContentChange = false;
    var hasSelectionChange = false;
    for (final event in changeList) {
      if (event is SelectionChangeEvent) {
        hasSelectionChange = true;
      } else if (event is! ComposingRegionChangeEvent) {
        hasContentChange = true;
      }
    }

    if (hasContentChange) {
      _revealController
        ..notifyUserInteraction()
        ..refreshHeadingPrefix();
      widget.onNoteChanged();
      if (_isFindBarVisible && _findController.text.isNotEmpty) {
        _recomputeFindMatches(jumpToActive: false);
      }
    }

    if (hasContentChange || hasSelectionChange) {
      _updateCaretPopovers();
      if (mounted) {
        setState(() {});
      }
    }
  }

  // -------------------------------------------------------------------------
  // Caret-Anchored Autocomplete (`[[`, `[[#`, `[[^`, `==`, `/`)
  // -------------------------------------------------------------------------

  void _clearPopovers() {
    _wikiTrigger = null;
    _wikiSuggestions = const [];
    _highlightTrigger = null;
    _slashTrigger = null;
    _slashSuggestions = const [];
    _popoverSelectedIndex = 0;
  }

  List<ObsidianImageNode> _documentImages() {
    final images = <ObsidianImageNode>[];
    for (var i = 0; i < _editor.document.nodeCount; i++) {
      final node = _editor.document.getNodeAt(i);
      if (node is ObsidianImageNode) {
        images.add(node);
      }
    }
    return images;
  }

  void _stepLightboxImage(int delta) {
    final current = _lightboxImage;
    if (current == null) {
      return;
    }
    final images = _documentImages();
    if (images.length < 2) {
      return;
    }
    final idx = images.indexWhere((img) => img.id == current.id);
    if (idx < 0) {
      return;
    }
    final nextIdx = (idx + delta + images.length) % images.length;
    setState(() {
      _lightboxImage = images[nextIdx];
      _lightboxZoom = 1.0;
    });
  }

  ExecutionInstruction _handlePopoverKeyEvent(KeyEvent keyEvent) {
    if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
      return ExecutionInstruction.continueExecution;
    }

    final key = keyEvent.logicalKey;

    if (_lightboxImage != null) {
      if (key == LogicalKeyboardKey.escape) {
        setState(() => _lightboxImage = null);
        return ExecutionInstruction.haltExecution;
      }
      if (key == LogicalKeyboardKey.equal || key == LogicalKeyboardKey.add || key == LogicalKeyboardKey.numpadAdd) {
        setState(() => _lightboxZoom = (_lightboxZoom + 0.2).clamp(0.5, 2.0));
        return ExecutionInstruction.haltExecution;
      }
      if (key == LogicalKeyboardKey.minus || key == LogicalKeyboardKey.numpadSubtract) {
        setState(() => _lightboxZoom = (_lightboxZoom - 0.2).clamp(0.5, 2.0));
        return ExecutionInstruction.haltExecution;
      }
      if (key == LogicalKeyboardKey.digit0 || key == LogicalKeyboardKey.numpad0) {
        setState(() => _lightboxZoom = 1.0);
        return ExecutionInstruction.haltExecution;
      }
      if (key == LogicalKeyboardKey.arrowLeft) {
        _stepLightboxImage(-1);
        return ExecutionInstruction.haltExecution;
      }
      if (key == LogicalKeyboardKey.arrowRight) {
        _stepLightboxImage(1);
        return ExecutionInstruction.haltExecution;
      }
      return ExecutionInstruction.haltExecution;
    }

    if (_pagePreviewNote != null && key == LogicalKeyboardKey.escape) {
      setState(_clearPagePreview);
      return ExecutionInstruction.haltExecution;
    }

    if (_isFindBarVisible && key == LogicalKeyboardKey.escape) {
      _closeFindBar();
      return ExecutionInstruction.haltExecution;
    }

    final kb = HardwareKeyboard.instance;
    final isPrimary = kb.isMetaPressed || kb.isControlPressed;
    if (isPrimary && key == LogicalKeyboardKey.keyF && !kb.isShiftPressed) {
      _openFindBar(withReplace: kb.isAltPressed);
      return ExecutionInstruction.haltExecution;
    }
    if (isPrimary && key == LogicalKeyboardKey.keyE && !kb.isShiftPressed && !kb.isAltPressed) {
      widget.onToggleViewMode();
      return ExecutionInstruction.haltExecution;
    }

    if (widget.tab.viewMode.isLivePreview &&
        _lastHoverGlobalPosition != null &&
        (key == LogicalKeyboardKey.metaLeft ||
            key == LogicalKeyboardKey.metaRight ||
            key == LogicalKeyboardKey.controlLeft ||
            key == LogicalKeyboardKey.controlRight)) {
      _updateHoverPagePreview(_lastHoverGlobalPosition!, modifierPressedOverride: true);
    }

    final hasWiki = _wikiTrigger != null && _wikiSuggestions.isNotEmpty;
    final hasHighlight = _highlightTrigger != null;
    final hasSlash = _slashTrigger != null && _slashSuggestions.isNotEmpty;
    if (!hasWiki && !hasHighlight && !hasSlash) {
      return ExecutionInstruction.continueExecution;
    }

    final count = hasWiki
        ? _wikiSuggestions.length
        : (hasHighlight ? ObsidianHighlightColor.values.length : _slashSuggestions.length);

    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _popoverSelectedIndex = (_popoverSelectedIndex + 1) % count;
      });
      return ExecutionInstruction.haltExecution;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _popoverSelectedIndex = (_popoverSelectedIndex - 1 + count) % count;
      });
      return ExecutionInstruction.haltExecution;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.tab) {
      final idx = _popoverSelectedIndex.clamp(0, count - 1);
      if (hasWiki) {
        _applyWikiSuggestion(_wikiSuggestions[idx]);
      } else if (hasHighlight) {
        _applyHighlightColorFromPicker(ObsidianHighlightColor.values[idx]);
      } else {
        _applySlashCommand(_slashSuggestions[idx]);
      }
      return ExecutionInstruction.haltExecution;
    }
    if (key == LogicalKeyboardKey.escape) {
      setState(_clearPopovers);
      return ExecutionInstruction.haltExecution;
    }

    return ExecutionInstruction.continueExecution;
  }

  void _updateCaretPopovers() {
    if (!widget.tab.viewMode.isLivePreview) {
      _clearPopovers();
      return;
    }
    final selection = _composer.selection;
    if (selection == null || !selection.isCollapsed || selection.extent.nodePosition is! TextNodePosition) {
      _clearPopovers();
      return;
    }
    final nodeId = selection.extent.nodeId;
    final node = _editor.document.getNodeById(nodeId);
    if (node is! TextNode) {
      _clearPopovers();
      return;
    }
    if (node is ParagraphNode && node.getMetadataValue(NodeMetadata.blockType) == codeAttribution) {
      _clearPopovers();
      return;
    }

    final plain = node.text.toPlainText();
    final offset = (selection.extent.nodePosition as TextNodePosition).offset.clamp(0, plain.length);
    final prefix = plain.substring(0, offset);

    // 1. Wikilink / Embed / Heading / Block trigger (`[[...`, `![[...`, `[[Note#...`, `[[##...`, `[[^^...`)
    final wikiMatch = RegExp(r"\[\[([^\[\]\n]*)$").firstMatch(prefix);
    if (wikiMatch != null) {
      final isRevealedSyntax = wikiMatch.start < node.text.length &&
          node.text.getAllAttributionsAt(wikiMatch.start).any((a) => a is ObsidianMarkdownSyntaxAttribution);
      if (!isRevealedSyntax) {
        final query = wikiMatch.group(1) ?? "";
        final isEmbed = wikiMatch.start > 0 && prefix[wikiMatch.start - 1] == "!";
        _wikiTrigger = _AutocompleteTrigger(
          nodeId: nodeId,
          startOffset: wikiMatch.start,
          endOffset: offset,
          query: query,
        );
        _wikiSuggestions = _buildWikiSuggestions(query, isEmbed: isEmbed);
        _highlightTrigger = null;
        _slashTrigger = null;
        _slashSuggestions = const [];
        _popoverSelectedIndex = 0;
        return;
      }
    }

    // 2. v1.14 Highlight 6-color picker (`==` typed at caret)
    final highlightMatch = RegExp(r"==$").firstMatch(prefix);
    if (highlightMatch != null) {
      _highlightTrigger = _AutocompleteTrigger(
        nodeId: nodeId,
        startOffset: highlightMatch.start,
        endOffset: offset,
        query: "",
      );
      _wikiTrigger = null;
      _wikiSuggestions = const [];
      _slashTrigger = null;
      _slashSuggestions = const [];
      _popoverSelectedIndex = 0;
      return;
    }

    // 3. Slash Commands (`/command` — `Space` right after `/` or unmatched query dismisses)
    final slashMatch = RegExp(r"(?:^|\s)/([A-Za-z0-9][A-Za-z0-9 ]*)?$").firstMatch(prefix);
    if (slashMatch != null) {
      final slashIndex = prefix.lastIndexOf("/");
      final query = (slashMatch.group(1) ?? "").toLowerCase();
      final allCommands = _buildSlashCommands();
      final filtered = query.isEmpty
          ? allCommands
          : allCommands.where((c) => c.title.toLowerCase().contains(query)).toList();
      if (filtered.isNotEmpty) {
        _slashTrigger = _AutocompleteTrigger(nodeId: nodeId, startOffset: slashIndex, endOffset: offset, query: query);
        _slashSuggestions = filtered;
        _wikiTrigger = null;
        _wikiSuggestions = const [];
        _highlightTrigger = null;
        _popoverSelectedIndex = 0;
        return;
      }
    }

    _clearPopovers();
  }

  List<ObsidianLinkSuggestion> _buildWikiSuggestions(String rawQuery, {bool isEmbed = false}) {
    // Once `|` is typed, the user is entering a custom display alias or width so hide the target picker.
    if (rawQuery.contains("|")) {
      return const [];
    }
    final results = <ObsidianLinkSuggestion>[];

    // Cross-vault heading search (`[[##query`)
    if (rawQuery.startsWith("##")) {
      final q = rawQuery.substring(2).trim().toLowerCase();
      for (final note in widget.allNotes) {
        for (final h in note.extractHeadings()) {
          if (q.isEmpty || h.title.toLowerCase().contains(q)) {
            results.add(
              ObsidianLinkSuggestion(
                title: h.title,
                subtitle: note.vaultPath,
                insertText: "[[${note.title}#${h.title}]]",
                badge: "H${h.level}",
              ),
            );
          }
        }
      }
      return results.take(10).toList();
    }

    // Cross-vault block search (`[[^^query`)
    if (rawQuery.startsWith("^^")) {
      final q = rawQuery.substring(2).trim().toLowerCase();
      for (final note in widget.allNotes) {
        for (final (blockNodeId, preview) in note.extractLinkableBlocks()) {
          if (q.isEmpty || preview.toLowerCase().contains(q)) {
            final shortId = blockNodeId.length > 6 ? blockNodeId.substring(0, 6) : blockNodeId;
            results.add(
              ObsidianLinkSuggestion(
                title: preview.length > 52 ? "${preview.substring(0, 49)}..." : preview,
                subtitle: note.vaultPath,
                insertText: "[[${note.title}#^$shortId]]",
                badge: "^$shortId",
              ),
            );
          }
        }
      }
      return results.take(10).toList();
    }

    // Specific note heading/block search (`[[Note#...` or `[[#...`)
    if (rawQuery.contains("#")) {
      final hashIdx = rawQuery.indexOf("#");
      final notePart = rawQuery.substring(0, hashIdx).trim();
      final fragQuery = rawQuery.substring(hashIdx + 1).trim();
      final targetNote = notePart.isEmpty
          ? widget.note
          : widget.allNotes.where((n) => n.title.toLowerCase() == notePart.toLowerCase()).firstOrNull;
      if (targetNote != null) {
        if (fragQuery.startsWith("^")) {
          final bq = fragQuery.substring(1).toLowerCase();
          for (final (blockNodeId, preview) in targetNote.extractLinkableBlocks()) {
            if (bq.isEmpty || preview.toLowerCase().contains(bq)) {
              final shortId = blockNodeId.length > 6 ? blockNodeId.substring(0, 6) : blockNodeId;
              results.add(
                ObsidianLinkSuggestion(
                  title: preview.length > 52 ? "${preview.substring(0, 49)}..." : preview,
                  subtitle: targetNote.vaultPath,
                  insertText: "[[${targetNote.title}#^$shortId]]",
                  badge: "^$shortId",
                ),
              );
            }
          }
        } else {
          final hq = fragQuery.toLowerCase();
          for (final h in targetNote.extractHeadings()) {
            if (hq.isEmpty || h.title.toLowerCase().contains(hq)) {
              results.add(
                ObsidianLinkSuggestion(
                  title: h.title,
                  subtitle: targetNote.vaultPath,
                  insertText: "[[${targetNote.title}#${h.title}]]",
                  badge: "H${h.level}",
                ),
              );
            }
          }
        }
      }
      return results.take(10).toList();
    }

    // Standard fuzzy search (`[[query` or `![[query`)
    final q = rawQuery.trim().toLowerCase();
    if (isEmbed) {
      for (final asset in _vaultImageAttachments) {
        if (q.isEmpty ||
            asset.fileName.toLowerCase().contains(q) ||
            asset.folder.toLowerCase().contains(q)) {
          results.add(
            ObsidianLinkSuggestion(
              title: asset.fileName,
              subtitle: asset.folder,
              insertText: "[[${asset.fileName}]]",
              badge: "IMG",
            ),
          );
        }
      }
    }
    for (final note in widget.allNotes) {
      if (q.isEmpty ||
          note.title.toLowerCase().contains(q) ||
          note.folder.toLowerCase().contains(q)) {
        results.add(
          ObsidianLinkSuggestion(
            title: note.title,
            subtitle: note.folder.isEmpty ? "Vault root" : note.folder,
            insertText: "[[${note.title}]]",
          ),
        );
      }
    }
    return results.take(10).toList();
  }

  List<ObsidianSlashCommand> _buildSlashCommands() {
    return [
      ObsidianSlashCommand(
        id: "callout",
        title: "Insert callout",
        icon: Icons.info_outline_rounded,
        onExecute: () => ObsidianEditorCommands.insertCallout(_editor),
      ),
      ObsidianSlashCommand(
        id: "table",
        title: "Insert table",
        icon: Icons.table_chart_outlined,
        onExecute: () => ObsidianEditorCommands.insertTable(_editor),
      ),
      ObsidianSlashCommand(
        id: "task",
        title: "Toggle checkbox",
        icon: Icons.check_box_outlined,
        onExecute: () => ObsidianEditorCommands.cycleBulletOrCheckbox(_editor),
      ),
      ObsidianSlashCommand(
        id: "h2",
        title: "Heading 2",
        icon: Icons.title_rounded,
        onExecute: () => ObsidianEditorCommands.setHeadingLevel(_editor, 2),
      ),
      ObsidianSlashCommand(
        id: "code",
        title: "Insert code block",
        icon: Icons.code_rounded,
        onExecute: () => ObsidianEditorCommands.insertCodeBlock(_editor),
      ),
      ObsidianSlashCommand(
        id: "hr",
        title: "Insert horizontal rule",
        icon: Icons.horizontal_rule_rounded,
        onExecute: () => ObsidianEditorCommands.insertHorizontalRule(_editor),
      ),
      ObsidianSlashCommand(
        id: "footnote",
        title: "Insert footnote",
        icon: Icons.format_list_numbered_rounded,
        onExecute: () => ObsidianEditorCommands.insertFootnote(_editor),
      ),
      ObsidianSlashCommand(
        id: "property",
        title: "Add file property",
        icon: Icons.tune_rounded,
        onExecute: _addProperty,
      ),
    ];
  }

  void _applyWikiSuggestion(ObsidianLinkSuggestion suggestion) {
    final trigger = _wikiTrigger;
    if (trigger == null) {
      return;
    }
    _editor.execute([
      DeleteContentRequest(
        documentRange: DocumentSelection(
          base: DocumentPosition(nodeId: trigger.nodeId, nodePosition: TextNodePosition(offset: trigger.startOffset)),
          extent: DocumentPosition(nodeId: trigger.nodeId, nodePosition: TextNodePosition(offset: trigger.endOffset)),
        ),
      ),
      InsertTextRequest(
        documentPosition: DocumentPosition(
          nodeId: trigger.nodeId,
          nodePosition: TextNodePosition(offset: trigger.startOffset),
        ),
        textToInsert: suggestion.insertText,
        attributions: const {},
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: trigger.nodeId,
            nodePosition: TextNodePosition(offset: trigger.startOffset + suggestion.insertText.length),
          ),
        ),
        SelectionChangeType.insertContent,
        SelectionReason.userInteraction,
      ),
    ]);
    _clearPopovers();
    setState(() {});
  }

  void _applyHighlightColorFromPicker(ObsidianHighlightColor color) {
    final trigger = _highlightTrigger;
    if (trigger == null) {
      return;
    }
    final insert = color.emoji.isEmpty ? "" : color.emoji;
    if (insert.isNotEmpty) {
      _editor.execute([
        InsertTextRequest(
          documentPosition: DocumentPosition(
            nodeId: trigger.nodeId,
            nodePosition: TextNodePosition(offset: trigger.endOffset),
          ),
          textToInsert: insert,
          attributions: const {},
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: trigger.nodeId,
              nodePosition: TextNodePosition(offset: trigger.endOffset + insert.length),
            ),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.userInteraction,
        ),
      ]);
    }
    _clearPopovers();
    setState(() {});
  }

  void _applySlashCommand(ObsidianSlashCommand command) {
    final trigger = _slashTrigger;
    if (trigger != null) {
      _editor.execute([
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: trigger.nodeId, nodePosition: TextNodePosition(offset: trigger.startOffset)),
            extent: DocumentPosition(nodeId: trigger.nodeId, nodePosition: TextNodePosition(offset: trigger.endOffset)),
          ),
        ),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: trigger.nodeId,
              nodePosition: TextNodePosition(offset: trigger.startOffset),
            ),
          ),
          SelectionChangeType.deleteContent,
          SelectionReason.userInteraction,
        ),
      ]);
    }
    _clearPopovers();
    command.onExecute();
    setState(() {});
  }

  // -------------------------------------------------------------------------
  // Find & Replace (`⌘F` / `⌘⌥F`)
  // -------------------------------------------------------------------------

  KeyEventResult _handlePaneKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.escape && _isFindBarVisible) {
      _closeFindBar();
      return KeyEventResult.handled;
    }

    final keys = HardwareKeyboard.instance.logicalKeysPressed;
    final isPrimary = keys.contains(LogicalKeyboardKey.metaLeft) ||
        keys.contains(LogicalKeyboardKey.metaRight) ||
        keys.contains(LogicalKeyboardKey.controlLeft) ||
        keys.contains(LogicalKeyboardKey.controlRight);
    final isShift = keys.contains(LogicalKeyboardKey.shiftLeft) || keys.contains(LogicalKeyboardKey.shiftRight);
    final isAlt = keys.contains(LogicalKeyboardKey.altLeft) || keys.contains(LogicalKeyboardKey.altRight);

    if (isPrimary && event.logicalKey == LogicalKeyboardKey.keyF && !isShift) {
      _openFindBar(withReplace: isAlt);
      return KeyEventResult.handled;
    }

    if (isPrimary && event.logicalKey == LogicalKeyboardKey.keyE && !isShift && !isAlt) {
      widget.onToggleViewMode();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  String? _selectedSingleNodeText() {
    final selection = _composer.selection;
    if (selection == null || selection.isCollapsed) {
      return null;
    }
    if (selection.base.nodeId != selection.extent.nodeId) {
      return null;
    }
    final node = _editor.document.getNodeById(selection.base.nodeId);
    if (node is! TextNode) {
      return null;
    }
    final basePos = selection.base.nodePosition;
    final extentPos = selection.extent.nodePosition;
    if (basePos is! TextNodePosition || extentPos is! TextNodePosition) {
      return null;
    }
    final start = basePos.offset < extentPos.offset ? basePos.offset : extentPos.offset;
    final end = basePos.offset > extentPos.offset ? basePos.offset : extentPos.offset;
    final plain = node.text.toPlainText();
    if (start < 0 || end > plain.length || start >= end) {
      return null;
    }
    final text = plain.substring(start, end);
    return text.contains("\n") ? null : text;
  }

  void _openFindBar({bool withReplace = false}) {
    final wasVisible = _isFindBarVisible;
    if (!wasVisible) {
      final selected = _selectedSingleNodeText();
      if (selected != null && selected.isNotEmpty) {
        _findController.text = selected;
        _activeMatchIndex = 0;
      }
    }

    final focusReplace = wasVisible && withReplace && _findController.text.isNotEmpty;

    _revealController.collapseAll();

    setState(() {
      _isFindBarVisible = true;
      if (withReplace) {
        _isReplaceVisible = true;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (focusReplace) {
        _replaceFocusNode.requestFocus();
        _replaceController.selection = TextSelection(baseOffset: 0, extentOffset: _replaceController.text.length);
      } else {
        _findFocusNode.requestFocus();
        _findController.selection = TextSelection(baseOffset: 0, extentOffset: _findController.text.length);
      }
    });
    if (_findController.text.isNotEmpty) {
      _recomputeFindMatches(jumpToActive: true);
    }
  }

  void _closeFindBar() {
    final activeMatch =
        _findMatches.isNotEmpty ? _findMatches[_activeMatchIndex.clamp(0, _findMatches.length - 1)] : null;
    _clearFindHighlights();
    setState(() {
      _isFindBarVisible = false;
      _findMatches = const [];
      _activeMatchIndex = 0;
    });
    if (activeMatch != null) {
      final node = _editor.document.getNodeById(activeMatch.nodeId);
      if (node is TextNode) {
        final targetOffset = activeMatch.end.clamp(0, node.text.length);
        _editor.execute([
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: targetOffset)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _editorFocusNode.requestFocus();
      }
    });
  }

  void _clearFindHighlights() {
    final requests = <EditRequest>[];
    for (var i = 0; i < _editor.document.nodeCount; i++) {
      final node = _editor.document.getNodeAt(i);
      if (node is TextNode && node.text.isNotEmpty) {
        requests.add(
          RemoveTextAttributionsRequest(
            documentRange: DocumentSelection(
              base: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
              extent: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: node.text.length)),
            ),
            attributions: {obsidianFindMatchAttribution, obsidianActiveFindMatchAttribution},
          ),
        );
      }
    }
    if (requests.isNotEmpty) {
      _isUpdatingFindHighlights = true;
      try {
        _editor.execute(requests);
      } finally {
        _isUpdatingFindHighlights = false;
      }
    }
  }

  void _ensureMatchVisible(ObsidianFindMatch match) {
    if (!_scrollController.hasClients) {
      return;
    }
    final layoutState = _documentLayoutKey.currentState;
    final docLayout = layoutState is DocumentLayout ? layoutState as DocumentLayout? : null;
    if (docLayout == null) {
      return;
    }
    final rect = docLayout.getRectForPosition(
      DocumentPosition(nodeId: match.nodeId, nodePosition: TextNodePosition(offset: match.start)),
    );
    if (rect == null) {
      return;
    }
    final viewportTop = _scrollController.offset;
    final viewportHeight = _scrollController.position.viewportDimension;
    final viewportBottom = viewportTop + viewportHeight;
    const margin = 72.0;
    if (rect.top < viewportTop + margin || rect.bottom > viewportBottom - margin) {
      final target = (rect.top - viewportHeight * 0.35).clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      );
      _scrollController.jumpTo(target);
    }
  }

  void _recomputeFindMatches({required bool jumpToActive}) {
    _clearFindHighlights();
    final query = _findController.text;
    if (query.isEmpty) {
      setState(() {
        _findMatches = const [];
        _activeMatchIndex = 0;
      });
      return;
    }

    final matches = <ObsidianFindMatch>[];
    final needle = _caseSensitive ? query : query.toLowerCase();
    for (var i = 0; i < _editor.document.nodeCount; i++) {
      final node = _editor.document.getNodeAt(i);
      if (node is! TextNode) {
        continue;
      }
      final haystack = _caseSensitive ? node.text.toPlainText() : node.text.toPlainText().toLowerCase();
      var start = 0;
      while (true) {
        final idx = haystack.indexOf(needle, start);
        if (idx < 0) {
          break;
        }
        matches.add(ObsidianFindMatch(nodeId: node.id, start: idx, end: idx + needle.length));
        start = idx + needle.length;
      }
    }

    final clampedActive = matches.isEmpty ? 0 : _activeMatchIndex.clamp(0, matches.length - 1);
    final requests = <EditRequest>[];
    for (var i = 0; i < matches.length; i++) {
      final m = matches[i];
      requests.add(
        AddTextAttributionsRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: m.nodeId, nodePosition: TextNodePosition(offset: m.start)),
            extent: DocumentPosition(nodeId: m.nodeId, nodePosition: TextNodePosition(offset: m.end)),
          ),
          attributions: {if (i == clampedActive) obsidianActiveFindMatchAttribution else obsidianFindMatchAttribution},
        ),
      );
    }
    if (requests.isNotEmpty) {
      _isUpdatingFindHighlights = true;
      try {
        _editor.execute(requests);
      } finally {
        _isUpdatingFindHighlights = false;
      }
    }

    setState(() {
      _findMatches = matches;
      _activeMatchIndex = clampedActive;
    });

    if (jumpToActive && matches.isNotEmpty) {
      _ensureMatchVisible(matches[clampedActive]);
    }
  }

  void _stepMatch(int delta) {
    if (_findMatches.isEmpty) {
      return;
    }
    _activeMatchIndex = (_activeMatchIndex + delta) % _findMatches.length;
    _recomputeFindMatches(jumpToActive: true);
  }

  Set<Attribution> _nonFindAttributionsAt(String nodeId, int offset) {
    final node = _editor.document.getNodeById(nodeId);
    if (node is! TextNode || node.text.isEmpty) {
      return const {};
    }
    final clamped = offset.clamp(0, node.text.length - 1);
    return node.text
        .getAllAttributionsAt(clamped)
        .where((a) => a != obsidianFindMatchAttribution && a != obsidianActiveFindMatchAttribution)
        .toSet();
  }

  void _replaceCurrentMatch() {
    if (_findMatches.isEmpty) {
      return;
    }
    final match = _findMatches[_activeMatchIndex.clamp(0, _findMatches.length - 1)];
    final replacement = _replaceController.text;
    final preserved = _nonFindAttributionsAt(match.nodeId, match.start);

    final prevRevealEnabled = _revealController.isEnabled;
    _revealController
      ..collapseAll()
      ..isEnabled = false;
    _isUpdatingFindHighlights = true;
    try {
      _editor.execute([
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: match.nodeId, nodePosition: TextNodePosition(offset: match.start)),
            extent: DocumentPosition(nodeId: match.nodeId, nodePosition: TextNodePosition(offset: match.end)),
          ),
        ),
        if (replacement.isNotEmpty)
          InsertTextRequest(
            documentPosition:
                DocumentPosition(nodeId: match.nodeId, nodePosition: TextNodePosition(offset: match.start)),
            textToInsert: replacement,
            attributions: preserved,
          ),
        const ClearSelectionRequest(),
      ]);
    } finally {
      _isUpdatingFindHighlights = false;
      _revealController.isEnabled = prevRevealEnabled;
    }

    final query = _findController.text;
    final replacementMatchesQuery = query.isNotEmpty &&
        (_caseSensitive ? replacement.contains(query) : replacement.toLowerCase().contains(query.toLowerCase()));
    if (replacementMatchesQuery) {
      _activeMatchIndex += 1;
    }
    widget.onNoteChanged();
    _recomputeFindMatches(jumpToActive: true);
  }

  void _replaceAllMatches() {
    if (_findMatches.isEmpty) {
      return;
    }
    final replacement = _replaceController.text;
    final reversed = _findMatches.reversed.toList();
    final requests = <EditRequest>[];
    for (final match in reversed) {
      final preserved = _nonFindAttributionsAt(match.nodeId, match.start);
      requests.add(
        DeleteContentRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: match.nodeId, nodePosition: TextNodePosition(offset: match.start)),
            extent: DocumentPosition(nodeId: match.nodeId, nodePosition: TextNodePosition(offset: match.end)),
          ),
        ),
      );
      if (replacement.isNotEmpty) {
        requests.add(
          InsertTextRequest(
            documentPosition:
                DocumentPosition(nodeId: match.nodeId, nodePosition: TextNodePosition(offset: match.start)),
            textToInsert: replacement,
            attributions: preserved,
          ),
        );
      }
    }
    requests.add(const ClearSelectionRequest());

    final prevRevealEnabled = _revealController.isEnabled;
    _revealController
      ..collapseAll()
      ..isEnabled = false;
    _isUpdatingFindHighlights = true;
    try {
      _editor.execute(requests);
    } finally {
      _isUpdatingFindHighlights = false;
      _revealController.isEnabled = prevRevealEnabled;
    }
    _activeMatchIndex = 0;
    widget.onNoteChanged();
    _recomputeFindMatches(jumpToActive: false);
  }

  // -------------------------------------------------------------------------
  // Folding, Properties, Links & Navigation Helpers
  // -------------------------------------------------------------------------

  void _relocateSelectionIfHidden({String? preferredAnchorId}) {
    final selection = _editor.composer.selection;
    if (selection == null) {
      return;
    }
    final hidden = computeObsidianFoldedHiddenNodeIds(_editor.document, _foldedNodeIds);
    if (!hidden.contains(selection.base.nodeId) && !hidden.contains(selection.extent.nodeId)) {
      return;
    }

    DocumentNode? anchor;
    if (preferredAnchorId != null && !hidden.contains(preferredAnchorId)) {
      anchor = _editor.document.getNodeById(preferredAnchorId);
    }
    if (anchor == null) {
      final idx = _editor.document.getNodeIndexById(selection.extent.nodeId);
      for (var i = idx - 1; i >= 0; i--) {
        final candidate = _editor.document.getNodeAt(i);
        if (candidate == null || hidden.contains(candidate.id)) {
          continue;
        }
        anchor = candidate;
        break;
      }
    }

    _revealController.collapseAll();
    if (anchor != null) {
      _editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: anchor.id, nodePosition: anchor.endPosition),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
    } else {
      _editor.execute([const ClearSelectionRequest()]);
    }
  }

  void _toggleFold(String nodeId) {
    final willFold = !_foldedNodeIds.contains(nodeId);
    if (willFold) {
      _foldedNodeIds.add(nodeId);
      _relocateSelectionIfHidden(preferredAnchorId: nodeId);
    } else {
      _foldedNodeIds.remove(nodeId);
    }
    setState(() {});
  }

  void _foldAll() {
    _foldedNodeIds
      ..clear()
      ..addAll(allFoldableNodeIds(_editor.document));
    _relocateSelectionIfHidden();
    setState(() {});
  }

  void _unfoldAll() {
    setState(_foldedNodeIds.clear);
  }

  void _togglePropertiesExpanded() {
    setState(() => _propertiesExpanded = !_propertiesExpanded);
  }

  void _addProperty() {
    if (widget.tab.viewMode.isReading) {
      widget.onSetViewMode(ObsidianViewMode.livePreview);
    }
    final alreadyVisible = widget.note.properties.isNotEmpty || _isCreatingFirstProperty;
    setState(() {
      _propertiesExpanded = true;
      _isCreatingFirstProperty = true;
    });
    if (alreadyVisible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _propertiesController.beginAddProperty();
        }
      });
    }
  }

  void _jumpToNode(String nodeId) {
    final node = _editor.document.getNodeById(nodeId);
    if (node == null) {
      return;
    }
    _editor.execute([
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: node.id, nodePosition: node.beginningPosition),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
  }

  TapHandlingInstruction _handleDocumentContentTap(DocumentTapDetails details) {
    widget.onPaneFocused?.call();
    final docPos = details.documentLayout.getDocumentPositionNearestToOffset(details.layoutOffset);
    if (docPos == null || docPos.nodePosition is! TextNodePosition) {
      return TapHandlingInstruction.continueHandling;
    }
    final node = _editor.document.getNodeById(docPos.nodeId);
    if (node is! TextNode || node.text.isEmpty) {
      return TapHandlingInstruction.continueHandling;
    }
    final offset = (docPos.nodePosition as TextNodePosition).offset.clamp(0, node.text.length - 1);
    final attrs = node.text.getAllAttributionsAt(offset);
    final kb = HardwareKeyboard.instance;
    final isFollowClick = widget.tab.viewMode.isReading || kb.isMetaPressed || kb.isControlPressed;

    var footnoteRef = attrs.whereType<ObsidianFootnoteRefAttribution>().firstOrNull;
    if (footnoteRef == null && offset > 0) {
      footnoteRef = node.text.getAllAttributionsAt(offset - 1).whereType<ObsidianFootnoteRefAttribution>().firstOrNull;
    }
    if (footnoteRef == null && offset + 1 < node.text.length) {
      footnoteRef = node.text.getAllAttributionsAt(offset + 1).whereType<ObsidianFootnoteRefAttribution>().firstOrNull;
    }
    if (footnoteRef != null && isFollowClick) {
      ObsidianEditorCommands.jumpToFootnoteDefinition(_editor, footnoteRef.label);
      return TapHandlingInstruction.halt;
    }

    final wiki = attrs.whereType<ObsidianWikiLinkAttribution>().firstOrNull;
    if (wiki == null) {
      return TapHandlingInstruction.continueHandling;
    }

    if (isFollowClick) {
      if (_pagePreviewNote != null) {
        setState(_clearPagePreview);
      }
      widget.onOpenNoteByTitle(
        wiki.targetNoteTitle,
        openInNewTab: widget.tab.isPinned || (widget.tab.viewMode.isReading && (kb.isMetaPressed || kb.isControlPressed)),
      );
      return TapHandlingInstruction.halt;
    } else if (kb.isAltPressed) {
      final preview = widget.allNotes
          .where((n) => n.title.toLowerCase() == wiki.targetNoteTitle.toLowerCase())
          .firstOrNull;
      if (preview != null) {
        final globalTap = details.documentLayout.getGlobalOffsetFromDocumentOffset(details.layoutOffset);
        final hit = _hitTestWikiLinkAtGlobalOffset(globalTap);
        setState(() {
          _pagePreviewNote = preview;
          _pagePreviewHeading = wiki.headingFragment;
          _pagePreviewBlockId = wiki.blockId;
          _pagePreviewLinkRectLocal = hit?.linkRectLocal;
        });
        return TapHandlingInstruction.halt;
      }
    }
    return TapHandlingInstruction.continueHandling;
  }

  void _clearPagePreview() {
    _pagePreviewNote = null;
    _pagePreviewHeading = null;
    _pagePreviewBlockId = null;
    _pagePreviewLinkRectLocal = null;
    _isHoveringPagePreviewCard = false;
    _isHoveringWikiLink = false;
  }

  ({ObsidianNote note, ObsidianWikiLinkAttribution attr, Rect linkRectLocal})? _hitTestWikiLinkAtGlobalOffset(
    Offset globalOffset,
  ) {
    final layoutState = _documentLayoutKey.currentState;
    final docLayout = layoutState is DocumentLayout ? layoutState as DocumentLayout? : null;
    final layoutRender = _documentLayoutKey.currentContext?.findRenderObject();
    final stackRender = _paneStackKey.currentContext?.findRenderObject();
    if (docLayout == null || layoutRender == null || stackRender is! RenderBox || !stackRender.hasSize) {
      return null;
    }

    RenderBox? docBox;
    if (layoutRender is RenderBox) {
      docBox = layoutRender;
    } else if (layoutRender is RenderSliverSingleBoxAdapter && layoutRender.child != null) {
      docBox = layoutRender.child;
    }
    if (docBox == null || !docBox.hasSize) {
      return null;
    }

    final docOffset = docBox.globalToLocal(globalOffset);
    final docPos = docLayout.getDocumentPositionAtOffset(docOffset);
    if (docPos == null || docPos.nodePosition is! TextNodePosition) {
      return null;
    }

    final node = _editor.document.getNodeById(docPos.nodeId);
    if (node is! TextNode || node.text.isEmpty) {
      return null;
    }

    final rawOffset = (docPos.nodePosition as TextNodePosition).offset;
    final clamped = rawOffset.clamp(0, node.text.length - 1);
    var probeOffset = clamped;
    var wiki = node.text.getAllAttributionsAt(probeOffset).whereType<ObsidianWikiLinkAttribution>().firstOrNull;
    if (wiki == null && rawOffset > 0 && rawOffset - 1 < node.text.length) {
      probeOffset = rawOffset - 1;
      wiki = node.text.getAllAttributionsAt(probeOffset).whereType<ObsidianWikiLinkAttribution>().firstOrNull;
    }
    if (wiki == null) {
      return null;
    }

    var spanStart = probeOffset;
    while (spanStart > 0 && node.text.getAllAttributionsAt(spanStart - 1).contains(wiki)) {
      spanStart--;
    }
    var spanEnd = probeOffset + 1;
    while (spanEnd < node.text.length && node.text.getAllAttributionsAt(spanEnd).contains(wiki)) {
      spanEnd++;
    }

    final spanRect = docLayout.getRectForSelection(
      DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: spanStart)),
      DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: spanEnd)),
    );
    if (spanRect == null || !spanRect.inflate(6).contains(docOffset)) {
      return null;
    }

    final targetNote = widget.allNotes
        .where((n) => n.title.toLowerCase() == wiki!.targetNoteTitle.toLowerCase())
        .firstOrNull;
    if (targetNote == null) {
      return null;
    }

    final topLeftLocal = stackRender.globalToLocal(docBox.localToGlobal(spanRect.topLeft));
    final bottomRightLocal = stackRender.globalToLocal(docBox.localToGlobal(spanRect.bottomRight));
    return (
      note: targetNote,
      attr: wiki,
      linkRectLocal: Rect.fromPoints(topLeftLocal, bottomRightLocal),
    );
  }

  void _handleCanvasHover(PointerHoverEvent event) {
    _lastHoverGlobalPosition = event.position;
    _updateHoverPagePreview(event.position);
  }

  void _handleCanvasHoverExit(PointerExitEvent event) {
    _lastHoverGlobalPosition = null;
    _isHoveringWikiLink = false;
    if (_pagePreviewNote != null && !_isHoveringPagePreviewCard) {
      setState(_clearPagePreview);
    }
  }

  void _updateHoverPagePreview(Offset globalPosition, {bool modifierPressedOverride = false}) {
    if (widget.tab.viewMode.isSource || _lightboxImage != null) {
      return;
    }
    final isReading = widget.tab.viewMode.isReading;
    final kb = HardwareKeyboard.instance;
    final allowPreview = isReading || modifierPressedOverride || kb.isMetaPressed || kb.isControlPressed;

    final hit = _hitTestWikiLinkAtGlobalOffset(globalPosition);
    if (hit != null && allowPreview) {
      _isHoveringWikiLink = true;
      final changed = _pagePreviewNote?.id != hit.note.id ||
          _pagePreviewHeading != hit.attr.headingFragment ||
          _pagePreviewBlockId != hit.attr.blockId ||
          _pagePreviewLinkRectLocal != hit.linkRectLocal;
      if (changed) {
        setState(() {
          _pagePreviewNote = hit.note;
          _pagePreviewHeading = hit.attr.headingFragment;
          _pagePreviewBlockId = hit.attr.blockId;
          _pagePreviewLinkRectLocal = hit.linkRectLocal;
        });
      }
      return;
    }

    _isHoveringWikiLink = false;
    if (_pagePreviewNote == null || _isHoveringPagePreviewCard) {
      return;
    }

    // Keep preview open while pointer traverses the short vertical corridor between link and preview card.
    final stackRender = _paneStackKey.currentContext?.findRenderObject();
    if (stackRender is RenderBox && stackRender.hasSize && _pagePreviewLinkRectLocal != null) {
      final localPos = stackRender.globalToLocal(globalPosition);
      final placement = _computePagePreviewPlacement(_pagePreviewLinkRectLocal);
      final cardRect = Rect.fromLTWH(
        placement.offset.dx,
        placement.offset.dy,
        placement.width,
        placement.maxHeight,
      );
      final corridor = _pagePreviewLinkRectLocal!.expandToInclude(cardRect).inflate(4);
      if (corridor.contains(localPos) &&
          (localPos.dy >= _pagePreviewLinkRectLocal!.top - 4 && localPos.dy <= cardRect.bottom + 4)) {
        final betweenLinkAndCard = (localPos.dy >= _pagePreviewLinkRectLocal!.bottom - 4 &&
                localPos.dy <= cardRect.top + 6) ||
            (localPos.dy >= cardRect.bottom - 6 && localPos.dy <= _pagePreviewLinkRectLocal!.top + 4);
        if (betweenLinkAndCard &&
            localPos.dx >= math.min(_pagePreviewLinkRectLocal!.left, cardRect.left) - 4 &&
            localPos.dx <= math.max(_pagePreviewLinkRectLocal!.right, cardRect.right) + 4) {
          return;
        }
      }
    }

    setState(_clearPagePreview);
  }

  ({Offset offset, double width, double maxHeight}) _computePagePreviewPlacement(Rect? linkRectLocal) {
    final stackRender = _paneStackKey.currentContext?.findRenderObject();
    final minTop = widget.showViewHeader ? ObsidianThemeData.viewHeaderHeight + 8.0 : 10.0;
    if (stackRender is! RenderBox || !stackRender.hasSize) {
      return (
        offset: Offset(28, minTop + 20),
        width: ObsidianPagePreviewCard.defaultWidth,
        maxHeight: ObsidianPagePreviewCard.defaultMaxHeight,
      );
    }

    final paneSize = stackRender.size;
    final cardWidth = math.min(ObsidianPagePreviewCard.defaultWidth, math.max(220.0, paneSize.width - 24.0));
    final maxAllowedHeight = math.max(120.0, paneSize.height - minTop - 16.0);
    final cardMaxHeight = math.min(ObsidianPagePreviewCard.defaultMaxHeight, maxAllowedHeight);

    if (linkRectLocal == null) {
      return (
        offset: Offset((paneSize.width - cardWidth - 16.0).clamp(12.0, double.infinity), minTop + 8.0),
        width: cardWidth,
        maxHeight: cardMaxHeight,
      );
    }

    const gap = 6.0;
    final maxLeft = (paneSize.width - cardWidth - 12.0).clamp(12.0, double.infinity);
    final left = linkRectLocal.left.clamp(12.0, maxLeft);

    final belowTop = linkRectLocal.bottom + gap;
    final spaceBelow = paneSize.height - 10.0 - belowTop;
    final spaceAbove = linkRectLocal.top - gap - minTop;
    final maxTop = math.max(minTop, paneSize.height - 110.0);

    if (spaceBelow >= math.min(cardMaxHeight, 150.0) || spaceBelow >= spaceAbove) {
      final top = belowTop.clamp(minTop, maxTop);
      final resolvedMaxH = (paneSize.height - 10.0 - top).clamp(100.0, cardMaxHeight);
      return (offset: Offset(left, top), width: cardWidth, maxHeight: resolvedMaxH);
    } else {
      final resolvedMaxH = spaceAbove.clamp(100.0, cardMaxHeight);
      final top = (linkRectLocal.top - gap - resolvedMaxH).clamp(minTop, maxTop);
      return (offset: Offset(left, top), width: cardWidth, maxHeight: resolvedMaxH);
    }
  }

  // -------------------------------------------------------------------------
  // Navigation History Popover (`S05`) & More Options Menu (`⋮`)
  // -------------------------------------------------------------------------

  Future<void> _showHistoryPopover({required bool isBack, required Offset globalPosition}) async {
    final stack = isBack ? widget.tab.backStack.reversed.toList() : widget.tab.forwardStack.reversed.toList();
    if (stack.isEmpty) {
      return;
    }
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) {
      return;
    }
    final theme = widget.theme;
    final steps = await showMenu<int>(
      context: context,
      position: RelativeRect.fromRect(globalPosition & const Size(1, 1), Offset.zero & overlay.size),
      color: theme.modalSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: theme.divider),
      ),
      items: [
        for (var i = 0; i < stack.length; i++)
          PopupMenuItem<int>(
            value: i + 1,
            height: 32,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.description_outlined, size: 15, color: theme.mutedText),
                const SizedBox(width: 8),
                Text(
                  _noteTitleForId(stack[i]),
                  style: TextStyle(fontSize: 13, color: theme.bodyInk),
                ),
              ],
            ),
          ),
      ],
    );
    if (steps == null) {
      return;
    }
    if (isBack) {
      widget.onNavigateBack(steps);
    } else {
      widget.onNavigateForward(steps);
    }
  }

  String _noteTitleForId(String noteId) {
    return widget.allNotes.where((n) => n.id == noteId).firstOrNull?.title ?? "Untitled";
  }

  Future<void> _showMoreOptionsMenu(Offset globalPosition) async {
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) {
      return;
    }
    final theme = widget.theme;
    final mode = widget.tab.viewMode;
    final choice = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(globalPosition & const Size(1, 1), Offset.zero & overlay.size),
      color: theme.modalSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: theme.divider),
      ),
      items: [
        _moreItem("toggle_reading", mode.isReading ? "Editing view" : "Reading view",
            mode.isReading ? Icons.edit_outlined : Icons.menu_book_outlined),
        _moreItem(
          "toggle_source",
          mode.isSource ? "Live Preview" : "Source mode",
          Icons.code_rounded,
        ),
        const PopupMenuDivider(height: 8),
        _moreItem("split_right", "Split right", Icons.vertical_split_outlined),
        _moreItem("toggle_pin", widget.tab.isPinned ? "Unpin tab" : "Pin tab", Icons.push_pin_outlined),
        _moreItem(
          "bookmark",
          widget.note.isBookmarked ? "Remove bookmark" : "Bookmark...",
          widget.note.isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        ),
        const PopupMenuDivider(height: 8),
        _moreItem("find", "Find...", Icons.search_rounded),
        _moreItem("replace", "Find & Replace...", Icons.find_replace_rounded),
        _moreItem("add_prop", "Add file property", Icons.tune_rounded),
        _moreItem("insert_callout", "Insert callout", Icons.info_outline_rounded),
        _moreItem("insert_table", "Insert table", Icons.table_chart_outlined),
        _moreItem("fold_all", "Fold all headings and lists", Icons.unfold_less_rounded),
        _moreItem("unfold_all", "Unfold all headings and lists", Icons.unfold_more_rounded),
        const PopupMenuDivider(height: 8),
        _moreItem("delete", "Delete file", Icons.delete_outline_rounded, isDestructive: true),
      ],
    );

    if (choice == null) {
      return;
    }
    switch (choice) {
      case "toggle_reading":
        widget.onToggleViewMode();
      case "toggle_source":
        widget.onSetViewMode(mode.isSource ? ObsidianViewMode.livePreview : ObsidianViewMode.source);
      case "split_right":
        widget.onSplitRight();
      case "toggle_pin":
        widget.onTogglePinTab();
      case "bookmark":
        widget.onToggleBookmark();
      case "find":
        _openFindBar(withReplace: false);
      case "replace":
        _openFindBar(withReplace: true);
      case "add_prop":
        _addProperty();
      case "insert_callout":
        _runOnEditor(ObsidianEditorCommands.insertCallout);
      case "insert_table":
        _runOnEditor(ObsidianEditorCommands.insertTable);
      case "fold_all":
        _foldAll();
      case "unfold_all":
        _unfoldAll();
      case "delete":
        widget.onDeleteNote();
    }
  }

  PopupMenuItem<String> _moreItem(String value, String label, IconData icon, {bool isDestructive = false}) {
    final theme = widget.theme;
    final color = isDestructive ? const Color(0xFFE93147) : theme.bodyInk;
    return PopupMenuItem<String>(
      key: Key("obsidian_more_item_$value"),
      value: value,
      height: 32,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: isDestructive ? color : theme.mutedText),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: color),
            ),
          ),
        ],
      ),
    );
  }

  /// Computes the `(offset, maxHeight)` inside [_paneStackKey] to anchor a popover
  /// snugly beneath (or above, if near the bottom edge) the current caret without
  /// ever overlapping the active typing line.
  ({Offset offset, double maxHeight}) _computeCaretPopoverPlacement({
    required double popoverWidth,
    required double popoverHeight,
    double verticalGap = 6,
  }) {
    final fallbackTop = widget.showViewHeader ? 120.0 : 80.0;
    const fallbackLeft = 64.0;
    final fallback = (offset: Offset(fallbackLeft, fallbackTop), maxHeight: popoverHeight);

    final selection = _editor.composer.selection;
    final layoutState = _documentLayoutKey.currentState;
    final stackRender = _paneStackKey.currentContext?.findRenderObject();
    if (selection == null || stackRender is! RenderBox || !stackRender.hasSize) {
      return fallback;
    }
    final docLayout = layoutState is DocumentLayout ? layoutState as DocumentLayout? : null;
    if (docLayout == null) {
      return fallback;
    }

    final caretRect = docLayout.getRectForPosition(selection.extent);
    final layoutRender = _documentLayoutKey.currentContext?.findRenderObject();
    if (caretRect == null || layoutRender == null) {
      return fallback;
    }

    RenderBox? docBox;
    if (layoutRender is RenderBox) {
      docBox = layoutRender;
    } else if (layoutRender is RenderSliverSingleBoxAdapter && layoutRender.child != null) {
      docBox = layoutRender.child;
    }
    if (docBox == null || !docBox.hasSize) {
      return fallback;
    }

    final globalBottomLeft = docBox.localToGlobal(caretRect.bottomLeft);
    final globalTopLeft = docBox.localToGlobal(caretRect.topLeft);
    final localBottomLeft = stackRender.globalToLocal(globalBottomLeft);
    final localTopLeft = stackRender.globalToLocal(globalTopLeft);

    final paneSize = stackRender.size;
    final minTop = widget.showViewHeader ? ObsidianThemeData.viewHeaderHeight + 6.0 : 8.0;
    final maxLeft = (paneSize.width - popoverWidth - 12.0).clamp(12.0, double.infinity);
    final left = localBottomLeft.dx.clamp(12.0, maxLeft);

    final belowTop = localBottomLeft.dy + verticalGap;
    final aboveTop = localTopLeft.dy - popoverHeight - verticalGap;
    final double top;
    final double resolvedMaxHeight;
    if (belowTop + popoverHeight <= paneSize.height - 8.0) {
      top = belowTop.clamp(minTop, paneSize.height - popoverHeight - 8.0);
      resolvedMaxHeight = popoverHeight;
    } else if (aboveTop >= minTop) {
      top = aboveTop;
      resolvedMaxHeight = popoverHeight;
    } else {
      final spaceBelow = paneSize.height - 8.0 - belowTop;
      final spaceAbove = localTopLeft.dy - verticalGap - minTop;
      if (spaceBelow >= spaceAbove) {
        top = belowTop.clamp(minTop, paneSize.height - 40.0);
        resolvedMaxHeight = (paneSize.height - 8.0 - top).clamp(48.0, popoverHeight);
      } else {
        resolvedMaxHeight = spaceAbove.clamp(48.0, popoverHeight);
        top = (localTopLeft.dy - verticalGap - resolvedMaxHeight).clamp(minTop, paneSize.height - 40.0);
      }
    }

    return (offset: Offset(left, top), maxHeight: resolvedMaxHeight);
  }

  Offset _computeCaretPopoverOffset({
    required double popoverWidth,
    required double popoverHeight,
    double verticalGap = 6,
  }) =>
      _computeCaretPopoverPlacement(
        popoverWidth: popoverWidth,
        popoverHeight: popoverHeight,
        verticalGap: verticalGap,
      ).offset;

  Set<String> _readingViewHiddenCommentNodeIds() {
    final ids = <String>{};
    for (var i = 0; i < _editor.document.nodeCount; i++) {
      final node = _editor.document.getNodeAt(i);
      if (node is! ParagraphNode) {
        continue;
      }
      final plain = node.text.toPlainText();
      if (plain.trim().isEmpty) {
        continue;
      }
      var allComment = true;
      for (var offset = 0; offset < plain.length; offset++) {
        if (plain[offset].trim().isEmpty) {
          continue;
        }
        if (node.text.getAllAttributionsAt(offset).contains(obsidianCommentAttribution)) {
          continue;
        }
        allComment = false;
        break;
      }
      if (allComment) {
        ids.add(node.id);
      }
    }
    return ids;
  }

  // -------------------------------------------------------------------------
  // Build
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final mode = widget.tab.viewMode;
    final hiddenNodeIds = {
      ...computeObsidianFoldedHiddenNodeIds(_editor.document, _foldedNodeIds),
      if (mode.isReading) ..._readingViewHiddenCommentNodeIds(),
    };
    final activeHighlight = mode.isLivePreview ? ObsidianEditorCommands.activeHighlightAtCaret(_editor) : null;

    final wikiOffset = (_wikiTrigger != null && _wikiSuggestions.isNotEmpty)
        ? _computeCaretPopoverOffset(
            popoverWidth: ObsidianLinkAutocompletePopover.width,
            popoverHeight: ObsidianLinkAutocompletePopover.estimateHeight(_wikiSuggestions.length),
          )
        : null;
    final highlightPickerOffset = _highlightTrigger != null
        ? _computeCaretPopoverOffset(popoverWidth: 210, popoverHeight: 224)
        : null;
    final slashPlacement = (_slashTrigger != null && _slashSuggestions.isNotEmpty)
        ? _computeCaretPopoverPlacement(
            popoverWidth: ObsidianSlashCommandPopover.width,
            popoverHeight: ObsidianSlashCommandPopover.estimateHeight(_slashSuggestions.length),
          )
        : null;
    final swatchOffset = (activeHighlight != null && _highlightTrigger == null && _wikiTrigger == null)
        ? _computeCaretPopoverOffset(popoverWidth: 214, popoverHeight: 32, verticalGap: 8)
        : null;

    final pagePreviewPlacement =
        _pagePreviewNote != null ? _computePagePreviewPlacement(_pagePreviewLinkRectLocal) : null;

    return Focus(
      skipTraversal: true,
      onKeyEvent: _handlePaneKeyEvent,
      child: Listener(
        onPointerDown: (_) => widget.onPaneFocused?.call(),
        child: ColoredBox(
          key: Key("obsidian_editor_pane_${widget.paneId}"),
          color: theme.editorCanvas,
          child: Stack(
            key: _paneStackKey,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.showViewHeader) _buildViewHeader(),
                  Expanded(
                    child: mode.isSource
                        ? _buildSourceModeCanvas()
                        : MouseRegion(
                            onHover: _handleCanvasHover,
                            onExit: _handleCanvasHoverExit,
                            child: _buildRichDocumentCanvas(
                              hiddenNodeIds: hiddenNodeIds,
                              isReadingView: mode.isReading,
                            ),
                          ),
                  ),
                ],
              ),
              // Docked top-right In-Note Find & Replace bar (`⌘F` / `⌘⌥F`)
              if (_isFindBarVisible)
                Positioned(
                  top: widget.showViewHeader ? 46 : 10,
                  right: 16,
                  child: ObsidianFindBar(
                    theme: theme,
                    findController: _findController,
                    replaceController: _replaceController,
                    findFocusNode: _findFocusNode,
                    replaceFocusNode: _replaceFocusNode,
                    showReplace: _isReplaceVisible,
                    caseSensitive: _caseSensitive,
                    matchCount: _findMatches.length,
                    activeMatchIndex: _activeMatchIndex,
                    onQueryChanged: (_) {
                      _activeMatchIndex = 0;
                      _recomputeFindMatches(jumpToActive: true);
                    },
                    onToggleCaseSensitive: () {
                      setState(() {
                        _caseSensitive = !_caseSensitive;
                        _activeMatchIndex = 0;
                      });
                      _recomputeFindMatches(jumpToActive: true);
                    },
                    onToggleReplace: () {
                      final nextVisible = !_isReplaceVisible;
                      setState(() => _isReplaceVisible = nextVisible);
                      if (nextVisible && _findController.text.isNotEmpty) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) {
                            _replaceFocusNode.requestFocus();
                          }
                        });
                      }
                    },
                    onPreviousMatch: () => _stepMatch(-1),
                    onNextMatch: () => _stepMatch(1),
                    onReplaceCurrent: _replaceCurrentMatch,
                    onReplaceAll: _replaceAllMatches,
                    onClose: _closeFindBar,
                  ),
                ),
            // Caret-anchored Wikilink / Heading / Block Autocomplete (`S09`)
            if (wikiOffset != null)
              Positioned(
                top: wikiOffset.dy,
                left: wikiOffset.dx,
                child: ObsidianLinkAutocompletePopover(
                  theme: theme,
                  suggestions: _wikiSuggestions,
                  selectedIndex: _popoverSelectedIndex,
                  onSelect: _applyWikiSuggestion,
                ),
              ),
            // Caret-anchored v1.14 6-Color Highlight Picker (`==`)
            if (highlightPickerOffset != null)
              Positioned(
                top: highlightPickerOffset.dy,
                left: highlightPickerOffset.dx,
                child: ObsidianHighlightPickerPopover(
                  theme: theme,
                  selectedIndex: _popoverSelectedIndex,
                  onSelectColor: _applyHighlightColorFromPicker,
                ),
              ),
            // Caret-anchored Slash Commands (`/`)
            if (slashPlacement != null)
              Positioned(
                top: slashPlacement.offset.dy,
                left: slashPlacement.offset.dx,
                child: ObsidianSlashCommandPopover(
                  theme: theme,
                  commands: _slashSuggestions,
                  selectedIndex: _popoverSelectedIndex,
                  onSelect: _applySlashCommand,
                  maxHeightOverride: slashPlacement.maxHeight,
                ),
              ),
            // v1.14 Inline Highlight Color Swatch Bar anchored beneath the active highlight
            if (swatchOffset != null && activeHighlight != null)
              Positioned(
                top: swatchOffset.dy,
                left: swatchOffset.dx,
                child: ObsidianInlineHighlightSwatchBar(
                  theme: theme,
                  activeColor: activeHighlight.color,
                  onSelectColor: (nextColor) {
                    _revealController.runWithCleanReveal(() {
                      ObsidianEditorCommands.applyHighlightColor(_editor, nextColor);
                    });
                    widget.onNoteChanged();
                    setState(() {});
                  },
                ),
              ),
            // Page Preview Hover Card (`⌘+Hover` in Editing / Hover in Reading)
            if (_pagePreviewNote != null && pagePreviewPlacement != null)
              Positioned(
                top: pagePreviewPlacement.offset.dy,
                left: pagePreviewPlacement.offset.dx,
                child: ObsidianPagePreviewCard(
                  theme: theme,
                  note: _pagePreviewNote!,
                  headingFragment: _pagePreviewHeading,
                  blockId: _pagePreviewBlockId,
                  width: pagePreviewPlacement.width,
                  maxHeight: pagePreviewPlacement.maxHeight,
                  onHoverChanged: (hovering) {
                    _isHoveringPagePreviewCard = hovering;
                    if (!hovering && !_isHoveringWikiLink && _pagePreviewNote != null) {
                      setState(_clearPagePreview);
                    }
                  },
                  onOpenNote: () {
                    final target = _pagePreviewNote!.title;
                    setState(_clearPagePreview);
                    widget.onOpenNoteByTitle(target, openInNewTab: false);
                  },
                  onClose: () => setState(_clearPagePreview),
                ),
              ),
            // Full-Screen Image Lightbox (v1.13)
            if (_lightboxImage != null) _buildLightboxOverlay(_lightboxImage!),
          ],
        ),
      ),
    ),
    );
  }

  /// `40 px` Pane View Header (`← →`, centered `Folder / Note Title` breadcrumb, `📖`/`✎`, `⋮`) (`S04`–`S08`).
  Widget _buildViewHeader() {
    final theme = widget.theme;
    final tab = widget.tab;
    final note = widget.note;

    return SizedBox(
      height: ObsidianThemeData.viewHeaderHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            // Left cluster: Back & Forward navigation with History Popover (`S05`)
            _ViewHeaderIconButton(
              key: Key("obsidian_nav_back_${widget.paneId}"),
              tooltip: "Navigate back (right-click for history)",
              icon: Icons.arrow_back_rounded,
              enabled: tab.canGoBack,
              theme: theme,
              onTap: tab.canGoBack ? () => widget.onNavigateBack(1) : null,
              onSecondaryTapUp: tab.canGoBack
                  ? (details) => _showHistoryPopover(isBack: true, globalPosition: details.globalPosition)
                  : null,
            ),
            const SizedBox(width: 2),
            _ViewHeaderIconButton(
              key: Key("obsidian_nav_forward_${widget.paneId}"),
              tooltip: "Navigate forward (right-click for history)",
              icon: Icons.arrow_forward_rounded,
              enabled: tab.canGoForward,
              theme: theme,
              onTap: tab.canGoForward ? () => widget.onNavigateForward(1) : null,
              onSecondaryTapUp: tab.canGoForward
                  ? (details) => _showHistoryPopover(isBack: false, globalPosition: details.globalPosition)
                  : null,
            ),
            // Center cluster: `Folder / Note Title` breadcrumb (`S06`, `S15`)
            Expanded(
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (note.folder.isNotEmpty) ...[
                      Text(
                        "${note.folder} / ",
                        style: TextStyle(fontSize: 13, color: theme.mutedText),
                      ),
                    ],
                    Flexible(
                      child: Text(
                        note.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: theme.bodyInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Right cluster: Reading/Editing toggle (`📖` / `✎`) + More Options (`⋮`)
            _ViewHeaderIconButton(
              key: Key("obsidian_mode_toggle_${widget.paneId}"),
              tooltip: tab.viewMode.isReading
                  ? "Current view: reading\nClick to edit (⌘E)"
                  : "Current view: editing\nClick to read (⌘E)",
              icon: tab.viewMode.isReading ? Icons.edit_outlined : Icons.menu_book_outlined,
              enabled: true,
              theme: theme,
              onTap: widget.onToggleViewMode,
            ),
            const SizedBox(width: 2),
            _ViewHeaderIconButton(
              key: Key("obsidian_more_options_${widget.paneId}"),
              tooltip: "More options",
              icon: Icons.more_vert_rounded,
              enabled: true,
              theme: theme,
              onTapUp: (details) => _showMoreOptionsMenu(details.globalPosition),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRichDocumentCanvas({
    required Set<String> hiddenNodeIds,
    required bool isReadingView,
  }) {
    final theme = widget.theme;
    final maxColumnWidth = widget.readableLineLength ? ObsidianThemeData.readableLineWidth : double.infinity;

    final showPropertiesBlock =
        widget.showProperties && (widget.note.properties.isNotEmpty || _isCreatingFirstProperty);
    final showHeaderSliver = widget.showInlineTitle || showPropertiesBlock;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => widget.onPaneFocused?.call(),
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          if (showHeaderSliver)
            SliverPadding(
              padding: const EdgeInsets.only(top: 12),
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxColumnWidth),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Editable Inline Title (`25.9 px` bold `700`, `S01`, `S04`, `S07`)
                          if (widget.showInlineTitle)
                            if (isReadingView)
                              Text(
                                widget.note.title,
                                key: Key("obsidian_inline_title_readonly_${widget.paneId}"),
                                style: TextStyle(
                                  fontFamily: ObsidianThemeData.bodyFontFamily,
                                  fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                                  fontSize: ObsidianThemeData.inlineTitleSize,
                                  fontWeight: FontWeight.w700,
                                  height: 1.2,
                                  letterSpacing: -0.4,
                                  color: theme.headingInk,
                                ),
                              )
                            else
                              TextField(
                                key: Key("obsidian_inline_title_${widget.paneId}"),
                                controller: _titleController,
                                focusNode: _titleFocusNode,
                                maxLines: null,
                                onChanged: widget.onRenameNote,
                                style: TextStyle(
                                  fontFamily: ObsidianThemeData.bodyFontFamily,
                                  fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                                  fontSize: ObsidianThemeData.inlineTitleSize,
                                  fontWeight: FontWeight.w700,
                                  height: 1.2,
                                  letterSpacing: -0.4,
                                  color: theme.headingInk,
                                ),
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                  hintText: "Untitled",
                                  hintStyle: TextStyle(
                                    fontSize: ObsidianThemeData.inlineTitleSize,
                                    fontWeight: FontWeight.w700,
                                    color: theme.faintText,
                                  ),
                                ),
                              ),
                          // Collapsible YAML Properties section (`S04`)
                          if (showPropertiesBlock)
                            ObsidianPropertiesEditor(
                              controller: _propertiesController,
                              note: widget.note,
                              theme: theme,
                              isReadingView: isReadingView,
                              isExpanded: _propertiesExpanded,
                              initialAddingProperty: _isCreatingFirstProperty,
                              onToggleExpanded: _togglePropertiesExpanded,
                              onCancelAddProperty: () {
                                if (_isCreatingFirstProperty) {
                                  setState(() => _isCreatingFirstProperty = false);
                                }
                              },
                              onPropertiesChanged: () {
                                _isCreatingFirstProperty = false;
                                widget.onNoteChanged();
                                setState(() {});
                              },
                              onOpenNoteByTitle: (title) =>
                                  widget.onOpenNoteByTitle(title, openInNewTab: widget.tab.isPinned),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )
          else
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          // Super Editor Canvas (`Live Preview` / `Reading View`) as native Sliver
          SuperEditor(
            key: ValueKey("obsidian_super_editor_${widget.paneId}_${widget.note.id}"),
            editor: _editor,
            focusNode: _editorFocusNode,
            inputRole: widget.paneId,
            documentLayoutKey: _documentLayoutKey,
            contentTapDelegateFactories: [
              (_) => _ObsidianContentTapDelegate(onTapHandler: _handleDocumentContentTap),
            ],
            stylesheet: buildObsidianStylesheet(
              theme,
              readableLineLength: widget.readableLineLength,
              isReadingView: isReadingView,
            ),
            selectionStyle: SelectionStyles(
              selectionColor: theme.selectionFill,
            ),
            componentBuilders: buildObsidianComponentBuilders(
              editor: _editor,
              theme: theme,
              allNotes: widget.allNotes,
              onOpenNoteByTitle: (title) => widget.onOpenNoteByTitle(title, openInNewTab: widget.tab.isPinned),
              onOpenLightbox: (img) => setState(() {
                _lightboxImage = img;
                _lightboxZoom = 1.0;
              }),
              onRequestEditorFocus: _editorFocusNode.requestFocus,
              isReadingView: isReadingView,
              foldedNodeIds: _foldedNodeIds,
              hiddenNodeIds: hiddenNodeIds,
              onToggleFold: _toggleFold,
            ),
            keyboardActions: isReadingView
                ? const []
                : buildObsidianKeyboardActions(
                    tableKeyboardAction: obsidianTableKeyboardAction,
                    getFoldedNodeIds: () => _foldedNodeIds,
                    onUserInteraction: _revealController.notifyUserInteraction,
                    onPopoverKeyEvent: _handlePopoverKeyEvent,
                    onAddProperty: widget.showProperties ? _addProperty : null,
                  ),
            documentUnderlayBuilders: [
              ObsidianInlinePillUnderlayBuilder(
                theme: theme,
                hiddenNodeIds: hiddenNodeIds,
              ),
            ],
            documentOverlayBuilders: [
              DefaultCaretOverlayBuilder(
                caretStyle: CaretStyle(
                  color: isReadingView ? Colors.transparent : theme.accent,
                  width: 1.5,
                ),
                displayCaretWithExpandedSelection: false,
              ),
            ],
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
      ),
    );
  }

  /// Plain-text Markdown **Source Mode** view (`ux_behaviors.md` §1.1) with light syntax coloring,
  /// scaled headings, visible delimiters, and raw `---` YAML frontmatter.
  Widget _buildSourceModeCanvas() {
    final theme = widget.theme;
    final markdown = widget.note.serializeToMarkdown();
    final maxColumnWidth = widget.readableLineLength ? ObsidianThemeData.readableLineWidth : double.infinity;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 12, bottom: 32, left: 28, right: 28),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxColumnWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.showInlineTitle)
                Text(
                  widget.note.title,
                  style: TextStyle(
                    fontFamily: ObsidianThemeData.bodyFontFamily,
                    fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
                    fontSize: ObsidianThemeData.inlineTitleSize,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    letterSpacing: -0.4,
                    color: theme.headingInk,
                  ),
                )
              else
                Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.tagPillBackground,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        child: Text(
                          "Source mode",
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: theme.tagPillText),
                        ),
                      ),
                    ),
                    const Spacer(),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        key: Key("obsidian_exit_source_${widget.paneId}"),
                        onTap: () => widget.onSetViewMode(ObsidianViewMode.livePreview),
                        child: Text(
                          "Switch to Live Preview",
                          style: TextStyle(fontSize: 12.5, color: theme.internalLink),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 12),
              SelectableText.rich(
                _buildSourceModeTextSpan(markdown, theme),
                key: Key("obsidian_source_markdown_${widget.paneId}"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  TextSpan _buildSourceModeTextSpan(String markdown, ObsidianThemeData theme) {
    final baseStyle = TextStyle(
      fontFamily: ObsidianThemeData.bodyFontFamily,
      fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
      fontSize: 14.5,
      height: 1.58,
      color: theme.bodyInk,
    );
    final delimStyle = baseStyle.copyWith(color: theme.faintText, fontWeight: FontWeight.w400);
    final yamlKeyStyle = baseStyle.copyWith(
      fontFamily: ObsidianThemeData.codeFontFamily,
      fontFamilyFallback: ObsidianThemeData.codeFontFallback,
      fontSize: 13.0,
      color: theme.isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0369A1),
    );
    final yamlValStyle = baseStyle.copyWith(
      fontFamily: ObsidianThemeData.codeFontFamily,
      fontFamilyFallback: ObsidianThemeData.codeFontFallback,
      fontSize: 13.0,
      color: theme.bodyInk,
    );
    final yamlFenceStyle = baseStyle.copyWith(
      fontFamily: ObsidianThemeData.codeFontFamily,
      fontFamilyFallback: ObsidianThemeData.codeFontFallback,
      fontSize: 13.0,
      color: theme.faintText,
    );

    final lines = markdown.split("\n");
    final children = <InlineSpan>[];
    var inFrontmatter = lines.isNotEmpty && lines.first.trim() == "---";

    for (var idx = 0; idx < lines.length; idx++) {
      final line = lines[idx];
      final suffix = idx < lines.length - 1 ? "\n" : "";

      if (inFrontmatter) {
        if (idx == 0) {
          children.add(TextSpan(text: "$line$suffix", style: yamlFenceStyle));
          continue;
        }
        if (line.trim() == "---") {
          inFrontmatter = false;
          children.add(TextSpan(text: "$line$suffix", style: yamlFenceStyle));
          continue;
        }
        final colonIdx = line.indexOf(":");
        if (colonIdx > 0 && !line.trimLeft().startsWith("-")) {
          children
            ..add(TextSpan(text: line.substring(0, colonIdx + 1), style: yamlKeyStyle))
            ..add(TextSpan(text: "${line.substring(colonIdx + 1)}$suffix", style: yamlValStyle));
        } else {
          children.add(TextSpan(text: "$line$suffix", style: yamlValStyle));
        }
        continue;
      }

      // Headings (`# ` .. `###### `)
      final headingMatch = RegExp(r"^(#{1,6}\s+)(.*)$").firstMatch(line);
      if (headingMatch != null) {
        final hashes = headingMatch.group(1)!;
        final level = hashes.trim().length;
        final hSize = switch (level) {
          1 => 22.0,
          2 => 19.0,
          3 => 16.5,
          _ => 15.0,
        };
        final hStyle = baseStyle.copyWith(
          fontSize: hSize,
          fontWeight: FontWeight.w700,
          color: theme.headingInk,
          height: 1.4,
        );
        children
          ..add(TextSpan(text: hashes, style: hStyle.copyWith(color: theme.faintText, fontWeight: FontWeight.w400)))
          ..addAll(_highlightSourceInline(headingMatch.group(2)!, hStyle, theme));
        if (suffix.isNotEmpty) {
          children.add(TextSpan(text: suffix, style: baseStyle));
        }
        continue;
      }

      // Tasks (`- [ ] `, `- [x] `)
      final taskMatch = RegExp(r"^(\s*-\s+)(\[[ xX]\])(\s+)(.*)$").firstMatch(line);
      if (taskMatch != null) {
        final box = taskMatch.group(2)!;
        final checked = box == "[x]" || box == "[X]";
        children
          ..add(TextSpan(text: taskMatch.group(1), style: delimStyle))
          ..add(
            TextSpan(
              text: box,
              style: baseStyle.copyWith(
                fontFamily: ObsidianThemeData.codeFontFamily,
                fontFamilyFallback: ObsidianThemeData.codeFontFallback,
                fontSize: 13.0,
                fontWeight: FontWeight.w600,
                color: checked ? theme.accent : theme.mutedText,
              ),
            ),
          )
          ..add(TextSpan(text: taskMatch.group(3), style: baseStyle))
          ..addAll(_highlightSourceInline(taskMatch.group(4)!, baseStyle, theme));
        if (suffix.isNotEmpty) {
          children.add(TextSpan(text: suffix, style: baseStyle));
        }
        continue;
      }

      // Callout / Blockquote (`> `)
      final quoteMatch = RegExp(r"^(>\s+)(.*)$").firstMatch(line);
      if (quoteMatch != null) {
        children
          ..add(TextSpan(text: quoteMatch.group(1), style: delimStyle.copyWith(color: theme.accent)))
          ..addAll(_highlightSourceInline(quoteMatch.group(2)!, baseStyle.copyWith(color: theme.mutedText), theme));
        if (suffix.isNotEmpty) {
          children.add(TextSpan(text: suffix, style: baseStyle));
        }
        continue;
      }

      children.addAll(_highlightSourceInline(line, baseStyle, theme));
      if (suffix.isNotEmpty) {
        children.add(TextSpan(text: suffix, style: baseStyle));
      }
    }

    return TextSpan(style: baseStyle, children: children);
  }

  List<InlineSpan> _highlightSourceInline(String line, TextStyle baseStyle, ObsidianThemeData theme) {
    final delimStyle = baseStyle.copyWith(color: theme.faintText, fontWeight: FontWeight.w400);
    final pattern = RegExp(
      r"(%%[^%\n]+%%)|(\*\*[^*\n]+\*\*)|(\*[^*\n]+\*)|(==[^=\n]+==)|(\[\[[^\]\n]+\]\])|(`[^`\n]+`)|((?:^|\s)#[A-Za-z][A-Za-z0-9_/-]*)",
    );
    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final m in pattern.allMatches(line)) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: line.substring(cursor, m.start), style: baseStyle));
      }
      final raw = m.group(0)!;
      if (m.group(1) != null) {
        // %%comment%%
        spans.add(TextSpan(text: raw, style: baseStyle.copyWith(color: theme.faintText, fontStyle: FontStyle.italic)));
      } else if (m.group(2) != null) {
        // **bold**
        spans
          ..add(TextSpan(text: "**", style: delimStyle))
          ..add(
            TextSpan(text: raw.substring(2, raw.length - 2), style: baseStyle.copyWith(fontWeight: FontWeight.w700)),
          )
          ..add(TextSpan(text: "**", style: delimStyle));
      } else if (m.group(3) != null) {
        // *italic*
        spans
          ..add(TextSpan(text: "*", style: delimStyle))
          ..add(
            TextSpan(text: raw.substring(1, raw.length - 1), style: baseStyle.copyWith(fontStyle: FontStyle.italic)),
          )
          ..add(TextSpan(text: "*", style: delimStyle));
      } else if (m.group(4) != null) {
        // ==highlight==
        final inner = raw.substring(2, raw.length - 2);
        spans
          ..add(TextSpan(text: "==", style: delimStyle))
          ..add(
            TextSpan(
              text: inner,
              style: baseStyle.copyWith(
                backgroundColor: theme.highlightFill(ObsidianHighlightColor.defaultYellow),
              ),
            ),
          )
          ..add(TextSpan(text: "==", style: delimStyle));
      } else if (m.group(5) != null) {
        // [[wikilink]]
        spans
          ..add(TextSpan(text: "[[", style: delimStyle))
          ..add(
            TextSpan(text: raw.substring(2, raw.length - 2), style: baseStyle.copyWith(color: theme.internalLink)),
          )
          ..add(TextSpan(text: "]]", style: delimStyle));
      } else if (m.group(6) != null) {
        // `code`
        spans.add(
          TextSpan(
            text: raw,
            style: baseStyle.copyWith(
              fontFamily: ObsidianThemeData.codeFontFamily,
              fontFamilyFallback: ObsidianThemeData.codeFontFallback,
              fontSize: 13.0,
              backgroundColor: theme.codeSurface,
            ),
          ),
        );
      } else if (m.group(7) != null) {
        // #tag
        final hashIdx = raw.indexOf("#");
        if (hashIdx > 0) {
          spans.add(TextSpan(text: raw.substring(0, hashIdx), style: baseStyle));
        }
        spans.add(TextSpan(text: raw.substring(hashIdx), style: baseStyle.copyWith(color: theme.tagPillText)));
      }
      cursor = m.end;
    }

    if (cursor < line.length) {
      spans.add(TextSpan(text: line.substring(cursor), style: baseStyle));
    }
    return spans;
  }

  /// v1.13 Full-screen Image Lightbox with Zoom (`+`/`-`/`100%`), Prev/Next & Close (`Esc`).
  Widget _buildLightboxOverlay(ObsidianImageNode image) {
    final theme = widget.theme;
    final images = _documentImages();
    final hasMultiple = images.length > 1;
    final zoomPct = "${(_lightboxZoom * 100).round()}%";
    final dimText = "${image.width.round()} × ${(image.width / image.aspectRatio).round()}";

    return Positioned.fill(
      child: ColoredBox(
        key: const Key("obsidian_image_lightbox"),
        color: Colors.black.withValues(alpha: 0.90),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxW = math.max(160.0, constraints.maxWidth - 72.0);
            final maxH = math.max(110.0, constraints.maxHeight - 96.0);
            var fitW = maxW;
            var fitH = fitW / image.aspectRatio;
            if (fitH > maxH) {
              fitH = maxH;
              fitW = fitH * image.aspectRatio;
            }

            return Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    key: const Key("obsidian_lightbox_backdrop"),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _lightboxImage = null),
                    child: const SizedBox.expand(),
                  ),
                ),
                Positioned.fill(
                  child: ClipRect(
                    child: Center(
                      child: GestureDetector(
                        onTap: () {},
                        child: Transform.scale(
                          scale: _lightboxZoom,
                          child: SizedBox(
                            width: fitW,
                            height: fitH,
                            child: DecoratedBox(
                              key: const Key("obsidian_lightbox_artwork"),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  width: 1.2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x66000000),
                                    blurRadius: 24,
                                    offset: Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(7),
                                child: ObsidianArtworkView(
                                  artworkKey: image.artworkKey,
                                  isDark: theme.isDark,
                                  accent: theme.accent,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (hasMultiple) ...[
                  Positioned(
                    left: 14,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _LightboxButton(
                        key: const Key("obsidian_lightbox_prev"),
                        icon: Icons.chevron_left_rounded,
                        onTap: () => _stepLightboxImage(-1),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 14,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _LightboxButton(
                        key: const Key("obsidian_lightbox_next"),
                        icon: Icons.chevron_right_rounded,
                        onTap: () => _stepLightboxImage(1),
                      ),
                    ),
                  ),
                ],
                Positioned(
                  top: 12,
                  right: 14,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _LightboxButton(
                        key: const Key("obsidian_lightbox_zoom_out"),
                        icon: Icons.remove_rounded,
                        onTap: () => setState(() => _lightboxZoom = (_lightboxZoom - 0.2).clamp(0.5, 2.0)),
                      ),
                      const SizedBox(width: 6),
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          key: const Key("obsidian_lightbox_zoom_reset"),
                          onTap: () => setState(() => _lightboxZoom = 1.0),
                          child: SizedBox(
                            height: 32,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.68),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: Center(
                                  child: Text(
                                    zoomPct,
                                    style: const TextStyle(
                                      fontFamily: ObsidianThemeData.codeFontFamily,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _LightboxButton(
                        key: const Key("obsidian_lightbox_zoom_in"),
                        icon: Icons.add_rounded,
                        onTap: () => setState(() => _lightboxZoom = (_lightboxZoom + 0.2).clamp(0.5, 2.0)),
                      ),
                      const SizedBox(width: 6),
                      _LightboxButton(
                        key: const Key("obsidian_lightbox_close"),
                        icon: Icons.close_rounded,
                        onTap: () => setState(() => _lightboxImage = null),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 12,
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.56),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              image.fileName,
                              style: const TextStyle(
                                fontFamily: ObsidianThemeData.codeFontFamily,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              dimText,
                              style: TextStyle(
                                fontFamily: ObsidianThemeData.codeFontFamily,
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.70),
                              ),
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
        ),
      ),
    );
  }
}

class _AutocompleteTrigger {
  const _AutocompleteTrigger({
    required this.nodeId,
    required this.startOffset,
    required this.endOffset,
    required this.query,
  });

  final String nodeId;
  final int startOffset;
  final int endOffset;
  final String query;
}

class _ViewHeaderIconButton extends StatefulWidget {
  const _ViewHeaderIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.enabled,
    required this.theme,
    this.onTap,
    this.onTapUp,
    this.onSecondaryTapUp,
  });

  final String tooltip;
  final IconData icon;
  final bool enabled;
  final ObsidianThemeData theme;
  final VoidCallback? onTap;
  final GestureTapUpCallback? onTapUp;
  final GestureTapUpCallback? onSecondaryTapUp;

  @override
  State<_ViewHeaderIconButton> createState() => _ViewHeaderIconButtonState();
}

class _ViewHeaderIconButtonState extends State<_ViewHeaderIconButton> {
  var _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 700),
      child: MouseRegion(
        cursor: widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? widget.onTap : null,
          onTapUp: widget.enabled ? widget.onTapUp : null,
          onSecondaryTapUp: widget.enabled ? widget.onSecondaryTapUp : null,
          child: SizedBox(
            width: 28,
            height: 26,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _isHovered && widget.enabled ? widget.theme.sidebarHoverPill : Colors.transparent,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Icon(
                widget.icon,
                size: 16,
                color: widget.enabled ? widget.theme.mutedText : widget.theme.faintText.withValues(alpha: 0.45),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LightboxButton extends StatelessWidget {
  const _LightboxButton({
    super.key,
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 32,
          height: 32,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: Icon(icon, size: 18, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _ObsidianContentTapDelegate extends ContentTapDelegate {
  _ObsidianContentTapDelegate({
    required this.onTapHandler,
  });

  final TapHandlingInstruction Function(DocumentTapDetails details) onTapHandler;

  @override
  TapHandlingInstruction onTap(DocumentTapDetails details) => onTapHandler(details);
}
