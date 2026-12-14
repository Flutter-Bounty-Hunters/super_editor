import "dart:async";

import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:medium/features/editor/medium_sample_stories.dart";
import "package:medium/infrastructure/editor/components/medium_rich_components.dart";
import "package:medium/infrastructure/editor/components/medium_text_components.dart";
import "package:medium/infrastructure/editor/document/medium_attributions.dart";
import "package:medium/infrastructure/editor/document/medium_nodes.dart";
import "package:medium/infrastructure/editor/medium_editor_commands.dart";
import "package:medium/infrastructure/editor/medium_keyboard_actions.dart";
import "package:medium/infrastructure/editor/medium_reactions.dart";
import "package:medium/infrastructure/editor/medium_stylesheet.dart";
import "package:medium/infrastructure/editor/overlays/medium_dialogs.dart";
import "package:medium/infrastructure/editor/overlays/medium_floating_toolbar.dart";
import "package:medium/infrastructure/editor/overlays/medium_plus_menu.dart";
import "package:medium/infrastructure/editor/overlays/medium_typeahead_popovers.dart";
import "package:medium/infrastructure/theme/medium_theme.dart";
import "package:super_editor/super_editor.dart";

/// Complete Medium Web Story Editor (M2, November 2026 refresh) screen built with [SuperEditor].
class MediumEditorScreen extends StatefulWidget {
  const MediumEditorScreen({
    super.key,
    this.initialDocument,
    this.initialDarkMode = false,
    this.brandName = "Medium",
    this.authorName = MediumSampleStories.defaultAuthorName,
    this.showHeader = true,
    this.topCanvasPadding = 36,
    this.columnMaxWidth = MediumThemeData.columnMaxWidth,
  });

  final MutableDocument? initialDocument;
  final bool initialDarkMode;
  final String brandName;
  final String authorName;
  final bool showHeader;
  final double topCanvasPadding;
  final double columnMaxWidth;

  @override
  State<MediumEditorScreen> createState() => MediumEditorScreenState();
}

enum _SaveStatus { saved, saving, published }

class MediumEditorScreenState extends State<MediumEditorScreen> {
  static const _tapRegionGroupId = "medium_story_editor_group";

  late MutableDocument _document;
  late MutableDocumentComposer _composer;
  late Editor _editor;

  final GlobalKey _docLayoutKey = GlobalKey(debugLabel: "medium_doc_layout");
  final GlobalKey _canvasStackKey = GlobalKey(debugLabel: "medium_canvas_stack");
  final _overflowButtonLink = LayerLink();
  final _scrollController = ScrollController();
  final _editorFocusNode = FocusNode(debugLabel: "medium_super_editor_focus");

  late bool _isDarkMode;
  _SaveStatus _saveStatus = _SaveStatus.saved;
  Timer? _saveDebounce;

  // Floating overlay states
  var _linkInputMode = false;
  var _plusMenuExpanded = false;
  var _shortcutsBarVisible = false;
  var _publishModalVisible = false;
  var _isUnlisted = false;
  String? _selectedImageNodeId;
  GlobalKey? _selectedImageKey;
  OverlayEntry? _overflowMenuEntry;
  String? _statusToast;
  Timer? _toastTimer;

  // Story publishing metadata
  final _topics = <String>["Design", "Writing", "Typography"];
  final _revisions = <String>["Current draft · Just now", "Draft snapshot · 12 mins ago", "Initial outline · Yesterday"];

  /// Exposes the underlying [Editor] for integration and visual verification tests.
  Editor get editor => _editor;

  /// Exposes the active [MutableDocument] for tests.
  MutableDocument get document => _document;

  /// Exposes the active [DocumentComposer] for tests.
  DocumentComposer get composer => _composer;

  /// Exposes the [ScrollController] for tests.
  ScrollController get scrollController => _scrollController;

  /// Exposes the [DocumentLayout] for tests and deterministic demo scripts.
  DocumentLayout? get documentLayout => _docLayoutKey.currentState as DocumentLayout?;

  /// Requests keyboard focus for the underlying [SuperEditor].
  void focusEditor() => _editorFocusNode.requestFocus();

  MediumThemeData get _theme => _isDarkMode ? MediumThemeData.dark : MediumThemeData.light;

  @override
  void initState() {
    super.initState();
    _isDarkMode = widget.initialDarkMode;
    _scrollController.addListener(_onScroll);
    _initEditor(widget.initialDocument ?? MediumSampleStories.createEditorialShowcase());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _onScroll() {
    if (mounted) {
      setState(() {});
    }
  }

  void _initEditor(MutableDocument doc) {
    _document = doc;
    _composer = MutableDocumentComposer();
    _editor = createDefaultDocumentEditor(
      document: _document,
      composer: _composer,
      isHistoryEnabled: true,
    );

    // Attach Medium's WYSIWYG typing reactions (all guarded outside code blocks).
    _editor.reactionPipeline.addAll([
      const MediumIgnoreInCodeBlockReaction(MediumListConversionReaction()),
      const MediumIgnoreInCodeBlockReaction(MediumCodeBlockTriggerReaction()),
      const MediumIgnoreInCodeBlockReaction(MediumInlineCodeReaction()),
      const MediumIgnoreInCodeBlockReaction(MediumEmDashReaction()),
      const MediumIgnoreInCodeBlockReaction(MediumNumericSuperscriptReaction()),
    ]);

    _document.addListener(_onDocumentChanged);
    _composer.selectionNotifier.addListener(_onSelectionChanged);
  }

  void _disposeEditor() {
    _document.removeListener(_onDocumentChanged);
    _composer.selectionNotifier.removeListener(_onSelectionChanged);
    _composer.dispose();
  }

  @override
  void dispose() {
    _closeOverflowMenu();
    _saveDebounce?.cancel();
    _toastTimer?.cancel();
    _disposeEditor();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _editorFocusNode.dispose();
    super.dispose();
  }

  void _onDocumentChanged(DocumentChangeLog changeLog) {
    if (!mounted) {
      return;
    }
    _saveDebounce?.cancel();
    setState(() {
      _saveStatus = _SaveStatus.saving;
      if (_plusMenuExpanded) {
        _plusMenuExpanded = false;
      }
    });
    _saveDebounce = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) {
        return;
      }
      setState(() => _saveStatus = _SaveStatus.saved);
    });
    // Schedule a post-frame rebuild so DocumentLayout geometry (e.g. after toggling
    // header/pull-quote font size or wrapping) is fresh for floating overlays.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _onSelectionChanged() {
    if (!mounted) {
      return;
    }
    final sel = _composer.selection;
    setState(() {
      if (sel == null || sel.isCollapsed) {
        _linkInputMode = false;
      }
      if (sel != null) {
        _selectedImageNodeId = null;
        _selectedImageKey = null;
      }
      if (!_shouldShowPlusButton) {
        _plusMenuExpanded = false;
      }
    });
    // Schedule a post-frame rebuild so DocumentLayout geometry for new caret/selection is fresh.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  /// Programmatic helper for tests and UI actions to select a [MediumImageNode].
  void selectImage(String nodeId, [GlobalKey? imageKey]) {
    _editorFocusNode.unfocus();
    _editor.execute([const ClearSelectionRequest()]);
    setState(() {
      _selectedImageNodeId = nodeId;
      _selectedImageKey = imageKey;
      _plusMenuExpanded = false;
      _linkInputMode = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  /// Programmatic helper to toggle dark mode (2026 refresh).
  void setDarkMode({required bool enabled}) {
    setState(() => _isDarkMode = enabled);
  }

  /// Programmatic helper to open the Publish / Story Preview modal (`S13`).
  void openPublishFlow() {
    _closeOverflowMenu();
    final tkCount = MediumDocumentSemantics.countTkReminders(_document);
    if (tkCount > 0) {
      unawaited(_showTkPublishWarningDialog(tkCount));
      return;
    }
    setState(() => _publishModalVisible = true);
  }

  /// Programmatic helper to toggle the `+` insert menu on the current empty line.
  void setPlusMenuExpanded({required bool expanded}) {
    setState(() => _plusMenuExpanded = expanded);
  }

  /// Programmatic helper to toggle the `...` overflow dropdown menu (`S12`).
  void toggleOverflowMenu() {
    if (_overflowMenuEntry != null) {
      _closeOverflowMenu();
      return;
    }
    _openOverflowMenu();
  }

  void _showToast(String message) {
    _toastTimer?.cancel();
    setState(() => _statusToast = message);
    _toastTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _statusToast = null);
      }
    });
  }

  void _replaceStoryDocument(MutableDocument nextDoc, String toastMessage) {
    _closeOverflowMenu();
    _disposeEditor();
    setState(() {
      _selectedImageNodeId = null;
      _selectedImageKey = null;
      _plusMenuExpanded = false;
      _linkInputMode = false;
      _publishModalVisible = false;
      _saveStatus = _SaveStatus.saved;
      _initEditor(nextDoc);
    });
    _showToast(toastMessage);
  }

  bool get _hasAnyStoryContent {
    for (var i = 0; i < _document.nodeCount; i++) {
      final node = _document.getNodeAt(i);
      if (node is TextNode && node.text.toPlainText().trim().isNotEmpty) {
        return true;
      }
      if (node is MediumImageNode || node is MediumPhotoGridNode || node is MediumLinkPreviewNode || node is MediumVideoEmbedNode) {
        return true;
      }
    }
    return false;
  }

  bool get _shouldShowPlusButton {
    final sel = _composer.selection;
    if (sel == null || !sel.isCollapsed) {
      return false;
    }
    final node = _document.getNodeById(sel.extent.nodeId);
    if (node is! ParagraphNode || node.text.isNotEmpty) {
      return false;
    }
    final role = MediumDocumentSemantics.resolveRole(_document, node);
    return role == MediumPositionalRole.paragraph;
  }

  MediumTypeaheadMatch? get _activeTypeahead {
    final sel = _composer.selection;
    if (sel == null || !sel.isCollapsed) {
      return null;
    }
    final pos = sel.extent.nodePosition;
    if (pos is! TextNodePosition) {
      return null;
    }
    final node = _document.getNodeById(sel.extent.nodeId);
    if (node is! ParagraphNode) {
      return null;
    }
    final role = MediumDocumentSemantics.resolveRole(_document, node);
    if (role == MediumPositionalRole.codeBlock) {
      return null;
    }
    return MediumTypeaheadCatalog.detect(node.id, node.text.toPlainText(), pos.offset);
  }

  List<MediumImageNode> get _allStoryImages {
    final images = <MediumImageNode>[];
    for (var i = 0; i < _document.nodeCount; i++) {
      final node = _document.getNodeAt(i);
      if (node is MediumImageNode) {
        images.add(node);
      }
    }
    return images;
  }

  MediumImageNode? get _featuredImage {
    final images = _allStoryImages;
    for (final img in images) {
      if (img.isFeatured) {
        return img;
      }
    }
    return images.isNotEmpty ? images.first : null;
  }

  void _openOverflowMenu() {
    final overlay = Overlay.of(context);
    _overflowMenuEntry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _closeOverflowMenu,
            ),
          ),
          CompositedTransformFollower(
            link: _overflowButtonLink,
            showWhenUnlinked: false,
            targetAnchor: Alignment.bottomCenter,
            followerAnchor: Alignment.topCenter,
            offset: const Offset(0, 4),
            child: MediumOverflowMenu(
              theme: _theme,
              isDarkMode: _isDarkMode,
              isUnlisted: _isUnlisted,
              onShareDraftLink: () {
                _closeOverflowMenu();
                unawaited(Clipboard.setData(const ClipboardData(text: "https://medium.com/p/draft-story-preview")));
                _showToast("Draft link copied to clipboard");
              },
              onChangeFeaturedImage: () {
                _closeOverflowMenu();
                unawaited(_openFeaturedImageDialog());
              },
              onChangeDisplayMeta: () {
                _closeOverflowMenu();
                setState(() => _publishModalVisible = true);
              },
              onToggleUnlisted: () {
                _closeOverflowMenu();
                setState(() => _isUnlisted = !_isUnlisted);
                _showToast(_isUnlisted ? "Story marked as unlisted" : "Story is now public when published");
              },
              onShowRevisionHistory: () {
                _closeOverflowMenu();
                unawaited(_openRevisionHistoryDialog());
              },
              onToggleShortcutsBar: () {
                _closeOverflowMenu();
                setState(() => _shortcutsBarVisible = !_shortcutsBarVisible);
              },
              onToggleDarkMode: () {
                _closeOverflowMenu();
                setState(() => _isDarkMode = !_isDarkMode);
              },
              onNewBlankDraft: () => _replaceStoryDocument(
                MediumSampleStories.createBlankDraft(),
                "Started a new blank draft",
              ),
              onLoadShowcaseStory: () => _replaceStoryDocument(
                MediumSampleStories.createEditorialShowcase(),
                "Loaded editorial showcase story",
              ),
            ),
          ),
        ],
      ),
    );
    overlay.insert(_overflowMenuEntry!);
  }

  void _closeOverflowMenu() {
    _overflowMenuEntry?.remove();
    _overflowMenuEntry = null;
  }

  Future<void> _showTkPublishWarningDialog(int tkCount) async {
    final theme = _theme;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        key: const Key("medium_tk_warning_dialog"),
        backgroundColor: theme.popoverSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      "TK",
                      style: TextStyle(
                        fontFamily: MediumThemeData.sansFontFamily,
                        fontFamilyFallback: MediumThemeData.sansFontFallback,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: theme.tkAmber,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "You still have $tkCount TK ${tkCount == 1 ? "reminder" : "reminders"}",
                        style: TextStyle(
                          fontFamily: MediumThemeData.sansFontFamily,
                          fontFamilyFallback: MediumThemeData.sansFontFallback,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: theme.primaryInk,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  "This story still contains unresolved “TK” placeholders in your draft. Do you want to continue publishing anyway?",
                  style: TextStyle(
                    fontFamily: MediumThemeData.sansFontFamily,
                    fontFamilyFallback: MediumThemeData.sansFontFallback,
                    fontSize: 14,
                    height: 1.45,
                    color: theme.secondaryInk,
                  ),
                ),
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      TextButton(
                        key: const Key("medium_tk_dialog_cancel"),
                        onPressed: () => Navigator.of(context).pop(false),
                        child: Text("Go back & edit", style: TextStyle(color: theme.secondaryInk)),
                      ),
                      FilledButton(
                        key: const Key("medium_tk_dialog_continue"),
                        onPressed: () => Navigator.of(context).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.publishGreen,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                        ),
                        child: const Text("Continue to publish"),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (proceed == true && mounted) {
      setState(() => _publishModalVisible = true);
    }
  }

  Future<void> _openFeaturedImageDialog() async {
    await showDialog<void>(
      context: context,
      builder: (context) => MediumFeaturedImageDialog(
        theme: _theme,
        images: _allStoryImages,
        onSelectFeatured: (nodeId) {
          MediumEditorCommands.setFeaturedImage(_editor, nodeId);
          _showToast("Featured preview image updated");
        },
      ),
    );
  }

  Future<void> _openAltTextDialog(String imageNodeId) async {
    final node = _document.getNodeById(imageNodeId);
    if (node is! MediumImageNode) {
      return;
    }
    final imageKey = _selectedImageKey;
    await showDialog<void>(
      context: context,
      builder: (context) => MediumTextPromptDialog(
        theme: _theme,
        title: "Alternative text",
        subtitle: "Write a brief description of this image for readers with visual impairments.",
        hintText: "Describe what appears in this photograph...",
        initialValue: node.altText,
        confirmLabel: "Save",
        onConfirm: (value) {
          MediumEditorCommands.setImageAltText(_editor, imageNodeId, value);
          _showToast("Image alt text saved");
        },
      ),
    );
    if (!mounted) {
      return;
    }
    _editor.execute([const ClearSelectionRequest()]);
    setState(() {
      _selectedImageNodeId = imageNodeId;
      _selectedImageKey = imageKey;
    });
  }

  Future<void> _openImageLinkDialog(String imageNodeId) async {
    final node = _document.getNodeById(imageNodeId);
    if (node is! MediumImageNode) {
      return;
    }
    final imageKey = _selectedImageKey;
    await showDialog<void>(
      context: context,
      builder: (context) => MediumTextPromptDialog(
        theme: _theme,
        title: "Image link",
        subtitle: "Paste a URL to turn this image into a clickable link.",
        hintText: "https://example.com",
        initialValue: node.linkUrl,
        confirmLabel: "Save link",
        onConfirm: (value) {
          MediumEditorCommands.setImageLink(_editor, imageNodeId, value);
          _showToast(value.trim().isEmpty ? "Image link removed" : "Image link saved");
        },
      ),
    );
    if (!mounted) {
      return;
    }
    _editor.execute([const ClearSelectionRequest()]);
    setState(() {
      _selectedImageNodeId = imageNodeId;
      _selectedImageKey = imageKey;
    });
  }

  Future<void> _openPrivateNoteDialog(String nodeId) async {
    final node = _document.getNodeById(nodeId);
    if (node is! ParagraphNode) {
      return;
    }
    if (_statusToast != null) {
      _toastTimer?.cancel();
      setState(() => _statusToast = null);
    }
    final existing = (node.getMetadataValue(MediumMetadataKeys.privateNote) as String?) ?? "";
    await showDialog<void>(
      context: context,
      builder: (context) => MediumTextPromptDialog(
        theme: _theme,
        title: "Private note",
        subtitle: "Leave an editorial note attached to this paragraph. Only visible to you and draft collaborators.",
        hintText: "Leave a private note...",
        initialValue: existing,
        confirmLabel: "Save note",
        onConfirm: (value) {
          MediumEditorCommands.setPrivateNote(_editor, nodeId, value);
          _showToast(value.trim().isEmpty ? "Private note removed" : "Private note saved");
        },
      ),
    );
  }

  Future<void> _openRevisionHistoryDialog() async {
    final theme = _theme;
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        key: const Key("medium_revisions_dialog"),
        backgroundColor: theme.popoverSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  "Revision history",
                  style: TextStyle(
                    fontFamily: MediumThemeData.sansFontFamily,
                    fontFamilyFallback: MediumThemeData.sansFontFallback,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: theme.primaryInk,
                  ),
                ),
                const SizedBox(height: 14),
                for (final rev in _revisions)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Icon(Icons.history_rounded, size: 16, color: theme.secondaryInk),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(rev, style: theme.uiTextStyle.copyWith(fontSize: 13.5)),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text("Close", style: TextStyle(color: theme.publishGreen)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _deleteSelectedImage() {
    final imageId = _selectedImageNodeId;
    if (imageId == null) {
      return;
    }
    _editor.execute([DeleteNodeRequest(nodeId: imageId)]);
    setState(() {
      _selectedImageNodeId = null;
      _selectedImageKey = null;
    });
  }

  Rect? _selectionRectInStack() {
    final sel = _composer.selection;
    final layout = _docLayoutKey.currentState as DocumentLayout?;
    if (sel == null || layout == null) {
      return null;
    }
    try {
      final raw = sel.isCollapsed
          ? (layout.getEdgeForPosition(sel.extent) ?? layout.getRectForPosition(sel.extent))
          : layout.getRectForSelection(sel.base, sel.extent);
      if (raw == null) {
        return null;
      }
      final stackBox = _canvasStackKey.currentContext?.findRenderObject() as RenderBox?;
      if (stackBox == null || !stackBox.attached) {
        return raw;
      }
      final topLeftGlobal = layout.getGlobalOffsetFromDocumentOffset(raw.topLeft);
      final localTopLeft = stackBox.globalToLocal(topLeftGlobal);
      return localTopLeft & raw.size;
    } catch (_) {
      return null;
    }
  }

  Rect? _nodeFirstLineRectInStack(String nodeId) {
    final layout = _docLayoutKey.currentState as DocumentLayout?;
    final stackBox = _canvasStackKey.currentContext?.findRenderObject() as RenderBox?;
    if (layout == null || stackBox == null || !stackBox.attached) {
      return null;
    }
    try {
      final raw = layout.getRectForPosition(
        DocumentPosition(nodeId: nodeId, nodePosition: const TextNodePosition(offset: 0)),
      );
      if (raw == null) {
        return null;
      }
      final topLeftGlobal = layout.getGlobalOffsetFromDocumentOffset(raw.topLeft);
      final localTopLeft = stackBox.globalToLocal(topLeftGlobal);
      return localTopLeft & raw.size;
    } catch (_) {
      return null;
    }
  }

  Rect? _selectedImageRectInStack() {
    final imageKey = _selectedImageKey;
    final imageBox = imageKey?.currentContext?.findRenderObject() as RenderBox?;
    final stackBox = _canvasStackKey.currentContext?.findRenderObject() as RenderBox?;
    if (imageBox == null || stackBox == null || !imageBox.attached || !stackBox.attached) {
      return null;
    }
    final topLeft = stackBox.globalToLocal(imageBox.localToGlobal(Offset.zero));
    return topLeft & imageBox.size;
  }

  @override
  Widget build(BuildContext context) {
    final theme = _theme;
    final selectedWords = MediumDocumentSemantics.countSelectedWords(_document, _composer.selection);

    return Scaffold(
      backgroundColor: theme.canvasBackground,
      body: Stack(
        children: [
          Column(
            children: [
              if (widget.showHeader) _buildHeader(theme, selectedWords),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, viewportConstraints) {
                    final viewportWidth = viewportConstraints.maxWidth;
                    return GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: () {
                        if (_selectedImageNodeId != null) {
                          setState(() {
                            _selectedImageNodeId = null;
                            _selectedImageKey = null;
                          });
                        }
                      },
                      child: Stack(
                        key: _canvasStackKey,
                        clipBehavior: Clip.none,
                        children: [
                          CustomScrollView(
                            controller: _scrollController,
                            slivers: [
                              SliverToBoxAdapter(child: SizedBox(height: widget.topCanvasPadding)),
                              SuperEditor(
                                key: const Key("medium_super_editor"),
                                editor: _editor,
                                focusNode: _editorFocusNode,
                                documentLayoutKey: _docLayoutKey,
                                tapRegionGroupId: _tapRegionGroupId,
                                gestureMode: DocumentGestureMode.mouse,
                                stylesheet: buildMediumStylesheet(theme, columnMaxWidth: widget.columnMaxWidth),
                                selectionStyle: SelectionStyles(selectionColor: theme.selectionFill),
                                documentOverlayBuilders: [
                                  for (final builder in defaultSuperEditorDocumentOverlayBuilders)
                                    if (builder is DefaultCaretOverlayBuilder)
                                      DefaultCaretOverlayBuilder(caretStyle: CaretStyle(color: theme.primaryInk))
                                    else
                                      builder,
                                ],
                                selectionPolicies: const SuperEditorSelectionPolicies(
                                  clearSelectionWhenEditorLosesFocus: false,
                                  clearSelectionWhenImeConnectionCloses: false,
                                ),
                                componentBuilders: [
                                  MediumParagraphComponentBuilder(
                                    theme: theme,
                                    document: _document,
                                    composer: _composer,
                                    onChangeCodeLanguage: (nodeId, lang) =>
                                        MediumEditorCommands.updateCodeBlockLanguage(_editor, nodeId, lang),
                                    onOpenPrivateNote: _openPrivateNoteDialog,
                                  ),
                                  MediumSectionDividerComponentBuilder(theme: theme),
                                  MediumImageComponentBuilder(
                                    theme: theme,
                                    selectedImageNodeId: _selectedImageNodeId,
                                    onSelectImage: selectImage,
                                    onCaptionChanged: (nodeId, caption) =>
                                        MediumEditorCommands.setImageCaption(_editor, nodeId, caption),
                                    onSetFocalPoint: (nodeId, pt) {
                                      MediumEditorCommands.setImageFocalPoint(_editor, nodeId, pt);
                                      _showToast("Focal point updated");
                                    },
                                  ),
                                  MediumPhotoGridComponentBuilder(theme: theme),
                                  MediumLinkPreviewComponentBuilder(theme: theme),
                                  MediumVideoEmbedComponentBuilder(theme: theme),
                                  const MediumListItemComponentBuilder(),
                                  ...defaultComponentBuilders,
                                ],
                                keyboardActions: [
                                  ...buildMediumKeyboardActions(
                                    onOpenLinkInput: () {
                                      if (_composer.selection != null && !_composer.selection!.isCollapsed) {
                                        setState(() => _linkInputMode = true);
                                      }
                                    },
                                    onToggleShortcutsBar: () =>
                                        setState(() => _shortcutsBarVisible = !_shortcutsBarVisible),
                                    getSelectedImageNodeId: () => _selectedImageNodeId,
                                    onOpenImageLinkInput: () {
                                      if (_selectedImageNodeId != null) {
                                        unawaited(_openImageLinkDialog(_selectedImageNodeId!));
                                      }
                                    },
                                    onDeleteSelectedImage: _deleteSelectedImage,
                                  ),
                                  ...defaultKeyboardActions,
                                ],
                              ),
                              const SliverToBoxAdapter(child: SizedBox(height: 160)),
                            ],
                          ),
                          ..._buildDocumentOverlays(theme, viewportWidth, viewportConstraints.maxHeight),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          // Bottom Keyboard Shortcuts Help Bar (`⌘+?`)
          if (_shortcutsBarVisible)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: MediumShortcutsHelpBar(
                theme: theme,
                onClose: () => setState(() => _shortcutsBarVisible = false),
              ),
            ),
          // Subtle ephemeral confirmation toast
          if (_statusToast != null)
            Positioned(
              bottom: _shortcutsBarVisible ? 64 : 24,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: DecoratedBox(
                    key: const Key("medium_status_toast"),
                    decoration: BoxDecoration(
                      color: theme.floatingToolbarMid,
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: const [
                        BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3)),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                      child: Text(
                        _statusToast!,
                        style: const TextStyle(
                          fontFamily: MediumThemeData.sansFontFamily,
                          fontFamilyFallback: MediumThemeData.sansFontFallback,
                          fontSize: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          // Full-canvas 2-column Story Preview & Publish modal (`S13`)
          if (_publishModalVisible)
            Positioned.fill(
              child: MediumPublishModal(
                theme: theme,
                authorName: widget.authorName,
                initialTitle: MediumDocumentSemantics.extractStoryTitle(_document),
                initialSubtitle: MediumDocumentSemantics.extractStorySubtitle(_document),
                initialTopics: _topics,
                featuredImage: _featuredImage,
                onChooseFeaturedImage: _openFeaturedImageDialog,
                onPublish: ({
                  required String displayTitle,
                  required String displaySubtitle,
                  required List<String> topics,
                  required bool notifySubscribers,
                }) {
                  setState(() {
                    _topics
                      ..clear()
                      ..addAll(topics);
                    _publishModalVisible = false;
                    _saveStatus = _SaveStatus.published;
                  });
                  _showToast(
                    notifySubscribers
                        ? "Published “$displayTitle” & emailed subscribers"
                        : "Published “$displayTitle”",
                  );
                },
                onClose: () => setState(() => _publishModalVisible = false),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(MediumThemeData theme, int selectedWords) {
    final canPublish = _hasAnyStoryContent;
    final statusLabel = switch (_saveStatus) {
      _SaveStatus.saved => "Saved",
      _SaveStatus.saving => "Saving...",
      _SaveStatus.published => "Published",
    };

    return SizedBox(
      key: const Key("medium_top_header"),
      height: MediumThemeData.headerHeight,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: MediumThemeData.headerMaxWidth),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: MediumThemeData.headerHorizontalPadding),
            child: Row(
              children: [
                // Classic editorial serif wordmark (`S01`, `S02`, `S15`)
                Text(
                  widget.brandName,
                  key: const Key("medium_wordmark"),
                  style: TextStyle(
                    fontFamily: MediumThemeData.wordmarkFontFamily,
                    fontFamilyFallback: MediumThemeData.wordmarkFontFallback,
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.1,
                    color: theme.isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(width: 16),
                if (selectedWords > 0)
                  Text(
                    "$selectedWords ${selectedWords == 1 ? "word" : "words"}",
                    key: const Key("medium_header_word_count"),
                    style: TextStyle(
                      fontFamily: MediumThemeData.sansFontFamily,
                      fontFamilyFallback: MediumThemeData.sansFontFallback,
                      fontSize: 13.5,
                      color: theme.primaryInk,
                    ),
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "Draft in ${widget.authorName}",
                        key: const Key("medium_header_draft_status"),
                        style: TextStyle(
                          fontFamily: MediumThemeData.sansFontFamily,
                          fontFamilyFallback: MediumThemeData.sansFontFallback,
                          fontSize: 13.5,
                          color: theme.primaryInk,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        statusLabel,
                        key: const Key("medium_header_save_status"),
                        style: TextStyle(
                          fontFamily: MediumThemeData.sansFontFamily,
                          fontFamilyFallback: MediumThemeData.sansFontFallback,
                          fontSize: 13.5,
                          color: theme.secondaryInk,
                        ),
                      ),
                    ],
                  ),
                const Spacer(),
                // Green pill Publish CTA (`#1A8917`, `25px` tall, S01)
                Opacity(
                  opacity: canPublish ? 1.0 : 0.38,
                  child: InkWell(
                    key: const Key("medium_publish_button"),
                    onTap: canPublish ? openPublishFlow : null,
                    borderRadius: BorderRadius.circular(20),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.publishGreen,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const SizedBox(
                        height: MediumThemeData.publishPillHeight,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Center(
                            child: Text(
                              "Publish",
                              style: TextStyle(
                                fontFamily: MediumThemeData.sansFontFamily,
                                fontFamilyFallback: MediumThemeData.sansFontFallback,
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // `...` Overflow menu trigger (`S12`)
                CompositedTransformTarget(
                  link: _overflowButtonLink,
                  child: InkWell(
                    key: const Key("medium_overflow_button"),
                    onTap: toggleOverflowMenu,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(Icons.more_horiz_rounded, size: 22, color: theme.headerIconGray),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Outline notification bell
                InkWell(
                  key: const Key("medium_bell_button"),
                  onTap: () => _showToast("No unread notifications"),
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(Icons.notifications_none_rounded, size: 22, color: theme.headerIconGray),
                  ),
                ),
                const SizedBox(width: 12),
                // Author avatar (`32px` circle; tapping toggles dark mode quickly)
                Tooltip(
                  message: "${widget.authorName} · Click to toggle ${_isDarkMode ? "Light" : "Dark"} mode",
                  child: InkWell(
                    key: const Key("medium_avatar_button"),
                    onTap: () => setState(() => _isDarkMode = !_isDarkMode),
                    borderRadius: BorderRadius.circular(20),
                    child: CircleAvatar(
                      radius: MediumThemeData.avatarDiameter / 2,
                      backgroundColor: const Color(0xFF2D5F4E),
                      child: Text(
                        widget.authorName.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          fontFamily: MediumThemeData.sansFontFamily,
                          fontFamilyFallback: MediumThemeData.sansFontFallback,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildDocumentOverlays(MediumThemeData theme, double viewportWidth, double viewportHeight) {
    final overlays = <Widget>[];
    final sel = _composer.selection;

    // 1. Dark Floating Text Selection Toolbar (`S01`, `S03`, `S04`, `S05`, `C03`)
    if (sel != null && !sel.isCollapsed) {
      final normalized = sel.normalize(_document);
      final startNode = _document.getNodeById(normalized.start.nodeId);
      final isCodeBlock = startNode is ParagraphNode &&
          MediumDocumentSemantics.resolveRole(_document, startNode) == MediumPositionalRole.codeBlock;

      if (!isCodeBlock && startNode is TextNode) {
        final rect = _selectionRectInStack();
        if (rect != null) {
          final role = startNode is ParagraphNode
              ? MediumDocumentSemantics.resolveRole(_document, startNode)
              : MediumPositionalRole.paragraph;
          final startOffset = normalized.start.nodePosition is TextNodePosition
              ? (normalized.start.nodePosition as TextNodePosition).offset
              : 0;
          final safeOffset = startNode.text.isEmpty ? 0 : startOffset.clamp(0, startNode.text.length - 1);
          final attrsAtBase = startNode.text.isEmpty ? const <Attribution>{} : startNode.text.getAllAttributionsAt(safeOffset);
          final existingLink = MediumEditorCommands.getSelectedLinkUrl(_document, sel);
          final showDropCap = MediumDocumentSemantics.canShowDropCapForSelection(_document, sel);
          final isDropCapActive =
              startNode is ParagraphNode && startNode.getMetadataValue(MediumMetadataKeys.dropCap) == true;
          final hasPrivateNote =
              startNode is ParagraphNode && ((startNode.getMetadataValue(MediumMetadataKeys.privateNote) as String?) ?? "").isNotEmpty;

          final approxToolbarWidth = _linkInputMode
              ? 288.0
              : (showDropCap ? 308.0 : 270.0);
          final left = (rect.center.dx - approxToolbarWidth / 2)
              .clamp(16.0, (viewportWidth - approxToolbarWidth - 16).clamp(16.0, double.infinity));
          final top = (rect.top - MediumThemeData.floatingToolbarHeight - 14).clamp(4.0, double.infinity);

          overlays.add(
            Positioned(
              left: left,
              top: top,
              child: TapRegion(
                groupId: _tapRegionGroupId,
                child: MediumFloatingSelectionToolbar(
                  theme: theme,
                  role: role,
                  isBold: attrsAtBase.contains(boldAttribution),
                  isItalic: role == MediumPositionalRole.blockquote
                      ? attrsAtBase.contains(mediumInverseItalicsAttribution)
                      : attrsAtBase.contains(italicsAttribution),
                  hasLink: existingLink != null,
                  existingLinkUrl: existingLink,
                  isHeader: role == MediumPositionalRole.title || role == MediumPositionalRole.header,
                  isSubheader: role == MediumPositionalRole.kicker ||
                      role == MediumPositionalRole.subtitle ||
                      role == MediumPositionalRole.subheader,
                  isQuote: role == MediumPositionalRole.blockquote || role == MediumPositionalRole.pullQuote,
                  showDropCap: showDropCap,
                  isDropCapActive: isDropCapActive,
                  hasPrivateNote: hasPrivateNote,
                  linkInputMode: _linkInputMode,
                  onToggleBold: () => MediumEditorCommands.toggleBold(_editor),
                  onToggleItalic: () => MediumEditorCommands.toggleItalic(_editor),
                  onEnterLinkMode: () => setState(() => _linkInputMode = true),
                  onSubmitLink: (url) {
                    MediumEditorCommands.applyLinkToSelection(_editor, url);
                    setState(() => _linkInputMode = false);
                    _editorFocusNode.requestFocus();
                  },
                  onRemoveLink: () => MediumEditorCommands.removeLinkFromSelection(_editor),
                  onCancelLinkMode: () {
                    setState(() => _linkInputMode = false);
                    _editorFocusNode.requestFocus();
                  },
                  onToggleHeader: () => MediumEditorCommands.toggleHeader(_editor),
                  onToggleSubheader: () => MediumEditorCommands.toggleSubheader(_editor),
                  onCycleQuote: () => MediumEditorCommands.cycleQuote(_editor),
                  onToggleDropCap: () => MediumEditorCommands.toggleDropCap(_editor),
                  onOpenPrivateNote: () => unawaited(_openPrivateNoteDialog(startNode.id)),
                ),
              ),
            ),
          );
        }
      }
    }

    // 2. Left-Gutter Circular `+` Insert Menu (`S06`) on empty normal paragraph
    if (_shouldShowPlusButton) {
      final caretRect = _selectionRectInStack();
      if (caretRect != null) {
        final effectiveTextWidth = (widget.columnMaxWidth - 40).clamp(200.0, viewportWidth - 80);
        final columnLeftEdge = ((viewportWidth - effectiveTextWidth) / 2).clamp(56.0, double.infinity);
        final plusLeft = (columnLeftEdge - 48).clamp(8.0, double.infinity);
        final plusTop = (caretRect.center.dy - MediumThemeData.plusButtonDiameter / 2).clamp(0.0, double.infinity);

        overlays.add(
          Positioned(
            left: plusLeft,
            top: plusTop,
            child: TapRegion(
              groupId: _tapRegionGroupId,
              child: MediumPlusInsertMenu(
                theme: theme,
                maxContentWidth: effectiveTextWidth,
                isExpanded: _plusMenuExpanded,
                onToggleExpanded: () => setState(() => _plusMenuExpanded = !_plusMenuExpanded),
                onInsertImage: (scene, title, caption) {
                  setState(() => _plusMenuExpanded = false);
                  MediumEditorCommands.insertImage(
                    _editor,
                    scene: scene,
                    title: title,
                    caption: caption,
                  );
                },
                onInsertPhotoGrid: () {
                  setState(() => _plusMenuExpanded = false);
                  MediumEditorCommands.insertPhotoGrid(
                    _editor,
                    items: const [
                      MediumPhotoGridItem(scene: MediumArtworkScene.alpineMorning, label: "Alpine"),
                      MediumPhotoGridItem(scene: MediumArtworkScene.urbanTransit, label: "Transit"),
                      MediumPhotoGridItem(scene: MediumArtworkScene.botanicalStudy, label: "Botanical"),
                    ],
                    caption: "Curated visual triptych from Unsplash.",
                  );
                },
                onInsertVideoUrl: (url) {
                  setState(() => _plusMenuExpanded = false);
                  MediumEditorCommands.insertVideoEmbed(_editor, url);
                },
                onInsertEmbedUrl: (url) {
                  setState(() => _plusMenuExpanded = false);
                  MediumEditorCommands.insertLinkPreview(_editor, url);
                },
                onInsertCodeBlock: () {
                  setState(() => _plusMenuExpanded = false);
                  MediumEditorCommands.insertCodeBlock(_editor);
                },
                onInsertSectionDivider: () {
                  setState(() => _plusMenuExpanded = false);
                  MediumEditorCommands.insertSectionDivider(_editor);
                },
              ),
            ),
          ),
        );
      }
    }

    // 3. Dark Floating Image Toolbar (`S08`) above selected image
    if (_selectedImageNodeId != null) {
      final imgNode = _document.getNodeById(_selectedImageNodeId!);
      final imgRect = _selectedImageRectInStack();
      if (imgNode is MediumImageNode && imgRect != null) {
        const approxImgToolbarWidth = 250.0;
        final left = (imgRect.center.dx - approxImgToolbarWidth / 2)
            .clamp(16.0, (viewportWidth - approxImgToolbarWidth - 16).clamp(16.0, double.infinity));
        final top = (imgRect.top - MediumThemeData.floatingToolbarHeight - 14).clamp(4.0, double.infinity);

        overlays.add(
          Positioned(
            left: left,
            top: top,
            child: TapRegion(
              groupId: _tapRegionGroupId,
              child: MediumFloatingImageToolbar(
                theme: theme,
                placement: imgNode.placement,
                hasAltText: imgNode.altText.isNotEmpty,
                allowFullBleed: imgNode.intrinsicWidth >= 1400,
                onChangePlacement: (placement) {
                  MediumEditorCommands.setImagePlacement(_editor, imgNode.id, placement);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() {});
                    }
                  });
                },
                onOpenAltText: () => _openAltTextDialog(imgNode.id),
              ),
            ),
          ),
        );
      }
    }

    // 4. Caret-Anchored `@mention` / `:emoji:` Typeahead Popover
    final typeahead = _activeTypeahead;
    if (typeahead != null) {
      final caretRect = _selectionRectInStack();
      if (caretRect != null) {
        overlays.add(
          Positioned(
            left: caretRect.left.clamp(16.0, (viewportWidth - 300).clamp(16.0, double.infinity)),
            top: caretRect.bottom + 6,
            child: TapRegion(
              groupId: _tapRegionGroupId,
              child: MediumTypeaheadPopover(
                theme: theme,
                match: typeahead,
                maxHeight: (viewportHeight - (caretRect.bottom + 6) - 16).clamp(110.0, 320.0),
                onSelectAuthor: (author) {
                  MediumEditorCommands.insertMention(
                    _editor,
                    nodeId: typeahead.nodeId,
                    triggerStart: typeahead.startOffset,
                    triggerEnd: typeahead.endOffset,
                    handle: author.handle,
                    displayName: author.displayName,
                  );
                },
                onSelectEmoji: (item) {
                  MediumEditorCommands.insertEmoji(
                    _editor,
                    nodeId: typeahead.nodeId,
                    triggerStart: typeahead.startOffset,
                    triggerEnd: typeahead.endOffset,
                    emoji: item.emoji,
                  );
                },
              ),
            ),
          ),
        );
      }
    }

    // 5. Interactive Right-Gutter Private Note Badges (rendered in full-viewport stack so hit-testing works)
    final effectiveTextWidth = (widget.columnMaxWidth - 40).clamp(200.0, viewportWidth - 80);
    final columnLeftEdge = ((viewportWidth - effectiveTextWidth) / 2).clamp(56.0, double.infinity);
    final badgeLeft = (columnLeftEdge + effectiveTextWidth + 14).clamp(0.0, (viewportWidth - 32).clamp(0.0, double.infinity));

    for (var i = 0; i < _document.nodeCount; i++) {
      final node = _document.getNodeAt(i);
      if (node is! ParagraphNode) {
        continue;
      }
      final note = (node.getMetadataValue(MediumMetadataKeys.privateNote) as String?) ?? "";
      if (note.isEmpty) {
        continue;
      }
      final lineRect = _nodeFirstLineRectInStack(node.id);
      if (lineRect == null) {
        continue;
      }
      final badgeTop = lineRect.top + 4;
      if (badgeTop < -24 || badgeTop > viewportHeight) {
        continue;
      }
      overlays.insert(
        0,
        Positioned(
          left: badgeLeft,
          top: badgeTop,
          child: TapRegion(
            groupId: _tapRegionGroupId,
            child: Material(
              color: Colors.transparent,
              child: Tooltip(
                message: "Private note: $note",
                child: InkWell(
                  key: Key("medium_private_note_badge_${node.id}"),
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => unawaited(_openPrivateNoteDialog(node.id)),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.comment_outlined,
                      size: 16,
                      color: theme.publishGreen,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return overlays;
  }
}
