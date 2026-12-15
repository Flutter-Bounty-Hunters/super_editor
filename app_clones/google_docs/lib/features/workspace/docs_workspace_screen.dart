import "dart:async";
import "dart:math" as math;

import "package:example_docs/features/workspace/docs_header_bar.dart";
import "package:example_docs/features/workspace/docs_left_sidebar.dart";
import "package:example_docs/features/workspace/docs_models.dart";
import "package:example_docs/features/workspace/docs_right_sidebars.dart";
import "package:example_docs/features/workspace/docs_ruler.dart";
import "package:example_docs/features/workspace/docs_sample_documents.dart";
import "package:example_docs/features/workspace/docs_toolbar.dart";
import "package:example_docs/infrastructure/editor/components/docs_caret_overlay.dart";
import "package:example_docs/infrastructure/editor/components/docs_find_highlights_underlay.dart";
import "package:example_docs/infrastructure/editor/components/docs_rich_components.dart";
import "package:example_docs/infrastructure/editor/components/docs_table_component.dart";
import "package:example_docs/infrastructure/editor/components/docs_text_components.dart";
import "package:example_docs/infrastructure/editor/docs_editor_commands.dart";
import "package:example_docs/infrastructure/editor/docs_keyboard_actions.dart";
import "package:example_docs/infrastructure/editor/docs_reactions.dart";
import "package:example_docs/infrastructure/editor/docs_stylesheet.dart";
import "package:example_docs/infrastructure/editor/document/docs_attributions.dart";
import "package:example_docs/infrastructure/editor/document/docs_nodes.dart";
import "package:example_docs/infrastructure/editor/overlays/docs_popovers_and_dialogs.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:flutter/material.dart";
import "package:flutter/rendering.dart";
import "package:super_editor/super_editor.dart";

/// Complete Google Docs (Web Desktop — Material Design 3 Refresh + 2024–2026)
/// workspace screen powered by `super_editor`.
class DocsWorkspaceScreen extends StatefulWidget {
  const DocsWorkspaceScreen({
    super.key,
    this.initialPageless = false,
    this.initialShowLeftSidebar = true,
    this.initialRightSidebar = DocsRightSidebarKind.none,
    this.initialEditingMode = DocsEditingMode.editing,
    this.initialBlankDocument = false,
    this.initialShowNonPrintingChars = false,
    this.initialShowLineNumbers = false,
    this.initialOpenAtMenu = false,
    this.initialMarkdownBadge = false,
    this.initialTabId,
    this.initialDocumentTitle,
    this.initialDocument,
    this.initialTabs,
    this.initialComments,
    this.initialSuggestions,
    this.showHeaderBar = true,
    this.showToolbar = true,
    this.showRuler = true,
    this.showQuickInsertChips = true,
    this.showCollaboratorBadge,
    this.showCollapsedSidebarButton = true,
    this.sheetPaddingOverride,
    this.sheetMinHeightOverride,
    this.sheetWidthOverride,
    this.leadingLogoOverride,
  });

  final bool initialPageless;
  final bool initialShowLeftSidebar;
  final DocsRightSidebarKind initialRightSidebar;
  final DocsEditingMode initialEditingMode;
  final bool initialBlankDocument;
  final bool initialShowNonPrintingChars;
  final bool initialShowLineNumbers;
  final bool initialOpenAtMenu;
  final bool initialMarkdownBadge;
  final String? initialTabId;
  final String? initialDocumentTitle;
  final MutableDocument? initialDocument;
  final List<DocsInitialTabSpec>? initialTabs;
  final List<DocsCommentThread>? initialComments;
  final List<DocsSuggestionItem>? initialSuggestions;
  final bool showHeaderBar;
  final bool showToolbar;
  final bool showRuler;
  final bool showQuickInsertChips;
  final bool? showCollaboratorBadge;
  final bool showCollapsedSidebarButton;
  final EdgeInsets? sheetPaddingOverride;
  final double? sheetMinHeightOverride;
  final double? sheetWidthOverride;
  final Widget? leadingLogoOverride;

  @override
  State<DocsWorkspaceScreen> createState() => _DocsWorkspaceScreenState();
}

class _DocsWorkspaceScreenState extends State<DocsWorkspaceScreen> {
  static const _coverVariants = <String>["editorial_mesh", "ocean", "forest", "diagram"];

  final _editorFocusNode = FocusNode();
  final _canvasScrollController = ScrollController();

  late String _documentTitle;
  late List<DocsTab> _tabs;
  late String _activeTabId;
  late List<DocsCommentThread> _comments;
  late List<DocsSuggestionItem> _suggestions;

  var _isStarred = false;
  late bool _isMarkdownMode;
  var _markdownAutoDetectEnabled = true;
  late DocsPageSetup _pageSetup;
  late DocsEditingMode _editingMode;
  late bool _showLeftSidebar;
  late DocsRightSidebarKind _rightSidebar;
  late bool _showRuler;
  late bool _showNonPrintingChars;
  late bool _showLineNumbers;
  var _menusHidden = false;
  var _minimizeComments = false;
  var _showLiveWordCount = false;
  var _zoomPercent = 100;

  // Contextual selection & overlays
  final GlobalKey _documentLayoutKey = GlobalKey();
  final GlobalKey _canvasStackKey = GlobalKey();
  final GlobalKey _sheetKey = GlobalKey();
  String? _activeCommentId;
  ({
    String pendingId,
    String anchorNodeId,
    String quotedText,
    DocumentRange? highlightRange,
  })? _draftCommentState;
  String? _selectedTableNodeId;
  String? _selectedImageNodeId;
  var _atMenuOpen = false;
  var _atMenuQuery = "";
  var _atMenuSelectedIndex = 0;
  String? _atTriggerNodeId;
  int? _atTriggerOffset;
  DropdownChipPlaceholder? _activeDropdownChip;
  Offset? _activeDropdownGlobalPos;
  ({
    String initialText,
    String initialUrl,
    bool showTextField,
    Offset anchorGlobal,
    DocumentSelection? targetSelection,
  })? _linkPopoverState;
  ({
    String nodeId,
    int spanStart,
    int spanEnd,
    String linkText,
    String url,
    Offset anchorGlobal,
  })? _activeLinkPreview;

  // Find & Replace
  var _findOpen = false;
  var _findShowReplace = false;
  var _findMatchCase = false;
  var _findQuery = "";
  var _findMatches = const <DocsFindMatch>[];
  var _activeFindIndex = 0;

  // Paint format one-shot buffer
  var _paintFormatActive = false;
  var _copiedPaintAttributions = const <Attribution>{};

  // Hover state for Pageless cover image
  var _coverImageHovered = false;

  // Active vertical alignment guide X (relative to scaled sheet left edge) while dragging ruler handles
  double? _activeRulerGuideX;

  late final List<SuperEditorContentTapDelegateFactory> _contentTapDelegateFactories;

  DocsTab get _activeTab => _tabs.firstWhere((t) => t.id == _activeTabId, orElse: () => _tabs.first);
  MutableDocument get _doc => _activeTab.document;
  MutableDocumentComposer get _composer => _activeTab.composer;
  Editor get _editor => _activeTab.editor;

  @override
  void initState() {
    super.initState();
    _contentTapDelegateFactories = [
      (editContext) => _DocsSmartChipTapDelegate(
            getDocument: () => editContext.document,
            onSmartChipTap: _handleSmartChipTap,
            onLinkTap: _handleLinkTap,
          ),
    ];
    _isMarkdownMode = widget.initialMarkdownBadge;
    _pageSetup = DocsPageSetup(isPageless: widget.initialPageless);
    _editingMode = widget.initialEditingMode;
    _showLeftSidebar = widget.initialShowLeftSidebar;
    _rightSidebar = widget.initialRightSidebar;
    _showRuler = widget.showRuler;
    _showNonPrintingChars = widget.initialShowNonPrintingChars;
    _showLineNumbers = widget.initialShowLineNumbers;
    _atMenuOpen = widget.initialOpenAtMenu;

    if (widget.initialTabs != null && widget.initialTabs!.isNotEmpty) {
      _documentTitle = widget.initialDocumentTitle ?? "Cymbal on-the-go";
      _comments = List<DocsCommentThread>.from(widget.initialComments ?? const <DocsCommentThread>[]);
      _suggestions = List<DocsSuggestionItem>.from(widget.initialSuggestions ?? const <DocsSuggestionItem>[]);
      _tabs = [
        for (final spec in widget.initialTabs!)
          _createTab(
            id: spec.id,
            title: spec.title,
            emoji: spec.emoji,
            parentId: spec.parentId,
            coverVariant: spec.coverImageVariant,
            document: spec.document,
          )..isExpanded = spec.isExpanded,
      ];
      _activeTabId = widget.initialTabId != null && _tabs.any((t) => t.id == widget.initialTabId)
          ? widget.initialTabId!
          : _tabs.first.id;
    } else if (widget.initialDocument != null) {
      _documentTitle = widget.initialDocumentTitle ?? "Untitled document";
      _comments = List<DocsCommentThread>.from(widget.initialComments ?? const <DocsCommentThread>[]);
      _suggestions = List<DocsSuggestionItem>.from(widget.initialSuggestions ?? const <DocsSuggestionItem>[]);
      _tabs = [
        _createTab(
          id: "tab_1",
          title: "Tab 1",
          emoji: "📄",
          document: widget.initialDocument!,
        ),
      ];
      _activeTabId = "tab_1";
    } else if (widget.initialBlankDocument) {
      _documentTitle = widget.initialDocumentTitle ?? "Untitled document";
      _comments = <DocsCommentThread>[];
      _suggestions = <DocsSuggestionItem>[];
      final blankDoc = MutableDocument.empty();
      _tabs = [
        _createTab(
          id: "tab_1",
          title: "Tab 1",
          emoji: "📄",
          document: blankDoc,
        ),
      ];
      _activeTabId = "tab_1";
    } else {
      final sample = createSampleGoogleDocsWorkspace();
      _documentTitle = widget.initialDocumentTitle ?? sample.documentTitle;
      _comments = sample.comments;
      _suggestions = sample.suggestions;
      _tabs = [
        for (final t in sample.tabs)
          _createTab(
            id: t.id,
            title: t.title,
            emoji: t.emoji,
            parentId: t.parentId,
            coverVariant: t.coverVariant,
            coverTitle: t.coverTitle,
            document: t.document,
          ),
      ];
      _activeTabId = widget.initialTabId ?? _tabs.first.id;
    }

    _attachActiveTabListeners();
  }

  DocsTab _createTab({
    required String id,
    required String title,
    required String emoji,
    required MutableDocument document,
    String? parentId,
    String? coverVariant,
    String coverTitle = "",
  }) {
    final composer = MutableDocumentComposer();
    final editor = createDefaultDocumentEditor(
      document: document,
      composer: composer,
      isHistoryEnabled: true,
    );
    editor.requestHandlers.insert(0, docsEditorRequestHandler);
    editor.reactionPipeline.addAll([
      DocsMarkdownAutoDetectReaction(
        isEnabled: () => _markdownAutoDetectEnabled && _editingMode != DocsEditingMode.viewing,
        isMarkdownMode: () => _isMarkdownMode,
      ),
      DocsSuggestingModeReaction(
        isSuggestingMode: () => _editingMode == DocsEditingMode.suggesting,
        onRecordSuggestionInsertion: (nodeId, insertedText, {existingSuggestionId}) {
          if (existingSuggestionId != null) {
            final existing = _suggestions.where((s) => s.id == existingSuggestionId && !s.isResolved).firstOrNull;
            if (existing != null) {
              return existing.id;
            }
          }
          final sugId = "sug_${DateTime.now().microsecondsSinceEpoch}";
          final trimmed = insertedText.trim();
          _suggestions.insert(
            0,
            DocsSuggestionItem(
              id: sugId,
              tabId: _activeTabId,
              nodeId: nodeId,
              authorName: "Amanda Hayes",
              authorInitials: "AH",
              avatarColor: DocsThemeData.primaryBlue,
              timestamp: "Just now",
              actionLabel: "Add",
              summaryText: '"${trimmed.isEmpty ? insertedText : trimmed}"',
            ),
          );
          return sugId;
        },
        onSyncSuggestionSummary: _syncSuggestionFromNode,
      ),
    ]);

    return DocsTab(
      id: id,
      title: title,
      emoji: emoji,
      parentId: parentId,
      coverImageVariant: coverVariant,
      coverImageTitle: coverTitle,
      document: document,
      composer: composer,
      editor: editor,
    );
  }

  void _attachActiveTabListeners() {
    _doc.addListener(_onDocumentChanged);
    _composer.selectionNotifier.addListener(_onSelectionChanged);
  }

  void _detachActiveTabListeners() {
    _doc.removeListener(_onDocumentChanged);
    _composer.selectionNotifier.removeListener(_onSelectionChanged);
  }

  @override
  void dispose() {
    _detachActiveTabListeners();
    for (final tab in _tabs) {
      tab.dispose();
    }
    _editorFocusNode.dispose();
    _canvasScrollController.dispose();
    super.dispose();
  }

  void _onDocumentChanged(DocumentChangeLog _) {
    if (!mounted) {
      return;
    }
    _detectAtMenuTrigger();
    if (_findOpen && _findQuery.isNotEmpty) {
      _recomputeFindMatches();
    }
    setState(() {});
  }

  void _onSelectionChanged() {
    if (!mounted) {
      return;
    }
    final sel = _composer.selection;

    // One-shot Paint Format application when user makes a non-collapsed selection
    if (_paintFormatActive && sel != null && !sel.isCollapsed) {
      _applyCopiedPaintFormat(sel);
      return;
    }

    // Check if selection moved inside a commented span
    if (sel != null) {
      final node = _doc.getNodeById(sel.extent.nodeId);
      if (node is TextNode && sel.extent.nodePosition is TextNodePosition) {
        final offset = (sel.extent.nodePosition as TextNodePosition).offset;
        final safeOffset = offset.clamp(0, math.max(0, node.text.length - 1)).toInt();
        if (node.text.isNotEmpty) {
          final attrs = node.text.getAllAttributionsAt(safeOffset);
          final commentAttr = attrs.whereType<DocsCommentAttribution>().firstOrNull;
          if (commentAttr != null && _activeCommentId != commentAttr.threadId) {
            _activeCommentId = commentAttr.threadId;
          }
        }
      }
      if (node is! DocsTableNode && _selectedTableNodeId != null) {
        _selectedTableNodeId = null;
      }
      if (node is! DocsImageNode && _selectedImageNodeId != null) {
        _selectedImageNodeId = null;
      }
      final preview = _activeLinkPreview;
      if (preview != null) {
        final pos = sel.extent.nodePosition;
        final insideLink = sel.extent.nodeId == preview.nodeId &&
            pos is TextNodePosition &&
            pos.offset >= preview.spanStart &&
            pos.offset <= preview.spanEnd;
        if (!insideLink) {
          _activeLinkPreview = null;
        }
      }
    }

    _detectAtMenuTrigger();
    setState(() {});
  }

  void _detectAtMenuTrigger() {
    if (_editingMode == DocsEditingMode.viewing) {
      _atMenuOpen = false;
      _atMenuSelectedIndex = 0;
      return;
    }
    final sel = _composer.selection;
    if (sel == null || !sel.isCollapsed || sel.extent.nodePosition is! TextNodePosition) {
      if (_atTriggerNodeId != null) {
        _atMenuOpen = false;
        _atMenuSelectedIndex = 0;
        _atTriggerNodeId = null;
        _atTriggerOffset = null;
      }
      return;
    }

    final node = _doc.getNodeById(sel.extent.nodeId);
    if (node is! ParagraphNode) {
      if (_atTriggerNodeId != null) {
        _atMenuOpen = false;
        _atMenuSelectedIndex = 0;
        _atTriggerNodeId = null;
        _atTriggerOffset = null;
      }
      return;
    }

    final offset = (sel.extent.nodePosition as TextNodePosition).offset;
    final plain = node.text.toPlainText();
    final safeOffset = offset.clamp(0, plain.length);
    final before = plain.substring(0, safeOffset);

    // Match `@` at start of line or preceded by whitespace, followed by 0..24 query chars
    final match = RegExp(r"(?:^|\s)@([^\s@]{0,24})$").firstMatch(before);
    if (match != null) {
      final atIndex = match.end - match.group(1)!.length - 1;
      final nextQuery = match.group(1)!;
      if (!_atMenuOpen || nextQuery != _atMenuQuery) {
        _atMenuSelectedIndex = 0;
      }
      _atMenuOpen = true;
      _atMenuQuery = nextQuery;
      _atTriggerNodeId = node.id;
      _atTriggerOffset = atIndex;
    } else if (_atTriggerNodeId != null) {
      _atMenuOpen = false;
      _atMenuSelectedIndex = 0;
      _atTriggerNodeId = null;
      _atTriggerOffset = null;
      _atMenuQuery = "";
    }
  }

  // ===========================================================================
  // Active Formatting State Inspection
  // ===========================================================================

  DocsFormattingState _computeFormattingState() {
    final sel = _composer.selection;
    var styleLabel = "Normal text";
    String fontFamily = DocsThemeData.defaultDocumentFontFamily;
    var fontSizePt = 11;
    var isBold = false;
    var isItalic = false;
    var isUnderline = false;
    var isStrike = false;
    Color textColor = DocsThemeData.bodyTextPrimary;
    Color? highlightColor;
    TextAlign align = TextAlign.left;
    double lineSpacing = DocsThemeData.defaultLineHeight;
    var isChecklist = false;
    var isUnordered = false;
    var isOrdered = false;

    if (sel != null) {
      final node = _doc.getNodeById(sel.extent.nodeId);
      if (node != null) {
        lineSpacing = (node.metadata[DocsNodeMetadata.lineSpacing] as num?)?.toDouble() ??
            DocsThemeData.defaultLineHeight;
        final alignName = node.getMetadataValue("textAlign");
        align = switch (alignName) {
          "center" => TextAlign.center,
          "right" => TextAlign.right,
          "justify" => TextAlign.justify,
          _ => TextAlign.left,
        };

        if (node is TaskNode) {
          isChecklist = true;
        } else if (node is ListItemNode) {
          isUnordered = node.type == ListItemType.unordered;
          isOrdered = node.type == ListItemType.ordered;
        } else if (node is ParagraphNode) {
          final bt = node.getMetadataValue("blockType");
          if (bt == docsTitleBlockAttribution) {
            styleLabel = "Title";
            fontSizePt = 26;
          } else if (bt == docsSubtitleBlockAttribution) {
            styleLabel = "Subtitle";
            fontSizePt = 15;
          } else if (bt == header1Attribution) {
            styleLabel = "Heading 1";
            fontSizePt = 20;
          } else if (bt == header2Attribution) {
            styleLabel = "Heading 2";
            fontSizePt = 16;
          } else if (bt == header3Attribution) {
            styleLabel = "Heading 3";
            fontSizePt = 14;
          } else if (bt == header4Attribution) {
            styleLabel = "Heading 4";
            fontSizePt = 12;
          }
        }

        final attrs = <Attribution>{
          if (sel.isCollapsed) ..._composer.preferences.currentAttributions,
        };
        if (node is TextNode && sel.extent.nodePosition is TextNodePosition && node.text.isNotEmpty) {
          final offset = (sel.extent.nodePosition as TextNodePosition).offset;
          final probe = (offset > 0 ? offset - 1 : 0).clamp(0, node.text.length - 1);
          attrs.addAll(node.text.getAllAttributionsAt(probe));
        }

        isBold = attrs.contains(boldAttribution);
        isItalic = attrs.contains(italicsAttribution);
        isUnderline = attrs.contains(underlineAttribution);
        isStrike = attrs.contains(strikethroughAttribution);

        for (final a in attrs) {
          if (a is FontFamilyAttribution) {
            fontFamily = a.fontFamily;
          } else if (a is FontSizeAttribution) {
            fontSizePt = DocsThemeData.pxToPt(a.fontSize);
          } else if (a is ColorAttribution) {
            textColor = a.color;
          } else if (a is BackgroundColorAttribution) {
            highlightColor = a.color;
          }
        }
      }
    }

    return DocsFormattingState(
      styleLabel: styleLabel,
      fontFamily: fontFamily,
      fontSizePt: fontSizePt,
      isBold: isBold,
      isItalic: isItalic,
      isUnderline: isUnderline,
      isStrikethrough: isStrike,
      textColor: textColor,
      highlightColor: highlightColor,
      textAlign: align,
      lineSpacing: lineSpacing,
      isChecklist: isChecklist,
      isUnorderedList: isUnordered,
      isOrderedList: isOrdered,
    );
  }

  ({double firstLine, double left, double right}) _currentParagraphIndents() {
    final sel = _composer.selection;
    if (sel == null) {
      return (firstLine: 0, left: 0, right: 0);
    }
    final node = _doc.getNodeById(sel.extent.nodeId);
    if (node == null) {
      return (firstLine: 0, left: 0, right: 0);
    }
    return (
      firstLine: (node.metadata[DocsNodeMetadata.firstLineIndentPx] as num?)?.toDouble() ?? 0,
      left: (node.metadata[DocsNodeMetadata.leftIndentPx] as num?)?.toDouble() ?? 0,
      right: (node.metadata[DocsNodeMetadata.rightIndentPx] as num?)?.toDouble() ?? 0,
    );
  }

  // ===========================================================================
  // Formatting & Editing Operations
  // ===========================================================================

  void _toggleInlineAttribution(Attribution attribution) {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    final sel = _composer.selection;
    if (sel == null || sel.isCollapsed) {
      _composer.preferences.toggleStyle(attribution);
    } else {
      _editor.execute([
        ToggleTextAttributionsRequest(documentRange: sel, attributions: {attribution}),
      ]);
    }
    _editorFocusNode.requestFocus();
    setState(() {});
  }

  void _applyReplacingAttribution<T extends Attribution>(T? newAttribution) {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    final sel = _composer.selection;
    if (sel == null || sel.isCollapsed) {
      final toRemove = _composer.preferences.currentAttributions.whereType<T>().toSet();
      if (toRemove.isNotEmpty) {
        _composer.preferences.removeStyles(toRemove);
      }
      if (newAttribution != null) {
        _composer.preferences.addStyle(newAttribution);
      }
      _editorFocusNode.requestFocus();
      setState(() {});
      return;
    }

    final nodes = _doc.getNodesInside(sel.base, sel.extent);
    final existing = <Attribution>{};
    for (final node in nodes) {
      if (node is TextNode) {
        for (final marker in node.text.spans.markers) {
          if (marker.attribution is T) {
            existing.add(marker.attribution);
          }
        }
      }
    }

    _editor.execute([
      if (existing.isNotEmpty)
        RemoveTextAttributionsRequest(documentRange: sel, attributions: existing),
      if (newAttribution != null)
        AddTextAttributionsRequest(documentRange: sel, attributions: {newAttribution}),
    ]);
    _editorFocusNode.requestFocus();
    setState(() {});
  }

  void _applyBlockStyleLabel(String styleLabel) {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    final attr = switch (styleLabel) {
      "Title" => docsTitleBlockAttribution,
      "Subtitle" => docsSubtitleBlockAttribution,
      "Heading 1" => header1Attribution,
      "Heading 2" => header2Attribution,
      "Heading 3" => header3Attribution,
      "Heading 4" => header4Attribution,
      "Heading 5" => header5Attribution,
      "Heading 6" => header6Attribution,
      _ => paragraphAttribution,
    };
    _applyBlockAttribution(attr);
  }

  void _applyHeadingLevel(int level) {
    final attr = switch (level) {
      1 => header1Attribution,
      2 => header2Attribution,
      3 => header3Attribution,
      4 => header4Attribution,
      5 => header5Attribution,
      6 => header6Attribution,
      _ => paragraphAttribution,
    };
    _applyBlockAttribution(attr);
  }

  void _applyBlockAttribution(Attribution blockType) {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    final sel = _composer.selection;
    if (sel == null) {
      return;
    }
    final node = _doc.getNodeById(sel.extent.nodeId);
    if (node is ParagraphNode) {
      _editor.execute([
        ChangeParagraphBlockTypeRequest(nodeId: node.id, blockType: blockType),
      ]);
    } else if (node is ListItemNode) {
      _editor.execute([
        ConvertListItemToParagraphRequest(nodeId: node.id, paragraphMetadata: {"blockType": blockType}),
      ]);
    } else if (node is TaskNode) {
      _editor.execute([
        ConvertTaskToParagraphRequest(nodeId: node.id, paragraphMetadata: {"blockType": blockType}),
      ]);
    }
    _editorFocusNode.requestFocus();
  }

  void _toggleList(ListItemType type) {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    final sel = _composer.selection;
    if (sel == null) {
      return;
    }
    final node = _doc.getNodeById(sel.extent.nodeId);
    if (node is ListItemNode) {
      if (node.type == type) {
        _editor.execute([ConvertListItemToParagraphRequest(nodeId: node.id)]);
      } else {
        _editor.execute([ChangeListItemTypeRequest(nodeId: node.id, newType: type)]);
      }
    } else if (node is ParagraphNode) {
      _editor.execute([ConvertParagraphToListItemRequest(nodeId: node.id, type: type)]);
    } else if (node is TaskNode) {
      _editor.execute([
        ConvertTaskToParagraphRequest(nodeId: node.id),
        ConvertParagraphToListItemRequest(nodeId: node.id, type: type),
      ]);
    }
    _editorFocusNode.requestFocus();
  }

  void _toggleChecklist() {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    final sel = _composer.selection;
    if (sel == null) {
      return;
    }
    final node = _doc.getNodeById(sel.extent.nodeId);
    if (node is TaskNode) {
      _editor.execute([ConvertTaskToParagraphRequest(nodeId: node.id)]);
    } else if (node is ParagraphNode) {
      _editor.execute([ConvertParagraphToTaskRequest(nodeId: node.id, isComplete: false)]);
    } else if (node is ListItemNode) {
      _editor.execute([
        ConvertListItemToParagraphRequest(nodeId: node.id),
        ConvertParagraphToTaskRequest(nodeId: node.id, isComplete: false),
      ]);
    }
    _editorFocusNode.requestFocus();
  }

  void _applyAlign(TextAlign align) {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    final alignName = switch (align) {
      TextAlign.center => "center",
      TextAlign.right => "right",
      TextAlign.justify => "justify",
      _ => "left",
    };
    _editor.execute([
      UpdateParagraphMetadataRequest(updates: {"textAlign": alignName}),
    ]);
    _editorFocusNode.requestFocus();
  }

  void _applyLineSpacing(double spacing) {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    _editor.execute([
      UpdateParagraphMetadataRequest(updates: {DocsNodeMetadata.lineSpacing: spacing}),
    ]);
    _editorFocusNode.requestFocus();
  }

  void _adjustIndent(bool increase) {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    final sel = _composer.selection;
    if (sel == null) {
      return;
    }
    final node = _doc.getNodeById(sel.extent.nodeId);
    if (node == null) {
      return;
    }
    if (node is ListItemNode) {
      _editor.execute([
        if (increase) IndentListItemRequest(nodeId: node.id) else UnIndentListItemRequest(nodeId: node.id),
      ]);
      _editorFocusNode.requestFocus();
      return;
    }
    final current = (node.metadata[DocsNodeMetadata.leftIndentPx] as num?)?.toDouble() ?? 0.0;
    final next = increase ? (current + 36.0).clamp(0.0, 288.0) : (current - 36.0).clamp(0.0, 288.0);
    _editor.execute([
      UpdateParagraphMetadataRequest(updates: {DocsNodeMetadata.leftIndentPx: next}),
    ]);
    _editorFocusNode.requestFocus();
  }

  void _togglePaintFormat() {
    if (_paintFormatActive) {
      setState(() {
        _paintFormatActive = false;
        _copiedPaintAttributions = const <Attribution>{};
      });
      return;
    }
    final sel = _composer.selection;
    final sampled = <Attribution>{..._composer.preferences.currentAttributions};
    if (sel != null) {
      final node = _doc.getNodeById(sel.extent.nodeId);
      if (node is TextNode && sel.extent.nodePosition is TextNodePosition && node.text.isNotEmpty) {
        final offset = (sel.extent.nodePosition as TextNodePosition).offset;
        final probe = (offset > 0 ? offset - 1 : 0).clamp(0, node.text.length - 1);
        sampled.addAll(
          node.text.getAllAttributionsAt(probe).where(
                (a) =>
                    a == boldAttribution ||
                    a == italicsAttribution ||
                    a == underlineAttribution ||
                    a == strikethroughAttribution ||
                    a is FontFamilyAttribution ||
                    a is FontSizeAttribution ||
                    a is ColorAttribution ||
                    a is BackgroundColorAttribution,
              ),
        );
      }
    }
    setState(() {
      _paintFormatActive = true;
      _copiedPaintAttributions = sampled;
    });
  }

  void _applyCopiedPaintFormat(DocumentSelection range) {
    final toApply = _copiedPaintAttributions;
    setState(() {
      _paintFormatActive = false;
      _copiedPaintAttributions = const <Attribution>{};
    });
    if (toApply.isNotEmpty) {
      _editor.execute([
        AddTextAttributionsRequest(documentRange: range, attributions: toApply),
      ]);
    }
  }

  void _syncSuggestionFromNode(String nodeId, String suggestionId) {
    final idx = _suggestions.indexWhere((s) => s.id == suggestionId && !s.isResolved);
    if (idx < 0) {
      return;
    }
    final node = _doc.getNodeById(nodeId);
    if (node is! TextNode) {
      return;
    }

    final plain = node.text.toPlainText();
    final insSpans = node.text
        .getAttributionSpansInRange(
          attributionFilter: (a) => a == DocsSuggestedInsertionAttribution(suggestionId),
          range: SpanRange(0, plain.length),
        )
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final delSpans = node.text
        .getAttributionSpansInRange(
          attributionFilter: (a) => a == DocsSuggestedDeletionAttribution(suggestionId),
          range: SpanRange(0, plain.length),
        )
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));

    final added = insSpans
        .map((s) => plain.substring(s.start.clamp(0, plain.length), (s.end + 1).clamp(0, plain.length)))
        .join()
        .trim();
    final deleted = delSpans
        .map((s) => plain.substring(s.start.clamp(0, plain.length), (s.end + 1).clamp(0, plain.length)))
        .join()
        .trim();

    final item = _suggestions[idx];
    if (added.isNotEmpty && deleted.isNotEmpty) {
      item
        ..actionLabel = "Replace"
        ..summaryText = '"$deleted" with "$added"';
    } else if (added.isNotEmpty) {
      item
        ..actionLabel = "Add"
        ..summaryText = '"$added"';
    } else if (deleted.isNotEmpty) {
      item
        ..actionLabel = "Delete"
        ..summaryText = '"$deleted"';
    }
  }

  bool _handleSuggestModeDelete() {
    final sel = _composer.selection;
    if (sel == null) {
      return false;
    }
    final node = _doc.getNodeById(sel.extent.nodeId);
    if (node is! TextNode || node is DocsCodeBlockNode) {
      return false;
    }

    int start;
    int end;
    if (sel.isCollapsed) {
      if (sel.extent.nodePosition is! TextNodePosition) {
        return false;
      }
      final offset = (sel.extent.nodePosition as TextNodePosition).offset;
      if (offset <= 0) {
        return false;
      }
      start = offset - 1;
      end = offset;
    } else if (sel.base.nodeId == sel.extent.nodeId &&
        sel.base.nodePosition is TextNodePosition &&
        sel.extent.nodePosition is TextNodePosition) {
      final a = (sel.base.nodePosition as TextNodePosition).offset;
      final b = (sel.extent.nodePosition as TextNodePosition).offset;
      start = math.min(a, b);
      end = math.max(a, b);
    } else {
      return false;
    }

    final plain = node.text.toPlainText();
    final safeStart = start.clamp(0, plain.length);
    final safeEnd = end.clamp(safeStart, plain.length);
    if (safeEnd <= safeStart) {
      return false;
    }

    // Coalesce with an adjacent open suggested deletion or insertion if present.
    String? existingId;
    if (safeEnd < plain.length) {
      for (final a in node.text.getAllAttributionsAt(safeEnd)) {
        if (a is! DocsSuggestedDeletionAttribution) {
          continue;
        }
        existingId = a.suggestionId;
        break;
      }
    }
    if (existingId == null && safeStart > 0) {
      for (final a in node.text.getAllAttributionsAt(safeStart - 1)) {
        if (a is DocsSuggestedDeletionAttribution) {
          existingId = a.suggestionId;
          break;
        }
        if (a is! DocsSuggestedInsertionAttribution) {
          continue;
        }
        existingId = a.suggestionId;
        break;
      }
    }

    final existingItem = existingId == null
        ? null
        : _suggestions.where((s) => s.id == existingId && !s.isResolved).firstOrNull;
    final deletedText = plain.substring(safeStart, safeEnd).trim();
    final suggestionId = existingItem?.id ?? "sug_del_${DateTime.now().microsecondsSinceEpoch}";
    if (existingItem == null) {
      _suggestions.insert(
        0,
        DocsSuggestionItem(
          id: suggestionId,
          tabId: _activeTabId,
          nodeId: node.id,
          authorName: "Amanda Hayes",
          authorInitials: "AH",
          avatarColor: DocsThemeData.primaryBlue,
          timestamp: "Just now",
          actionLabel: "Delete",
          summaryText: '"${deletedText.isEmpty ? plain.substring(safeStart, safeEnd) : deletedText}"',
        ),
      );
    }

    _editor.execute([
      AddTextAttributionsRequest(
        documentRange: DocumentRange(
          start: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: safeStart)),
          end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: safeEnd)),
        ),
        attributions: {DocsSuggestedDeletionAttribution(suggestionId)},
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: safeStart)),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
    _syncSuggestionFromNode(node.id, suggestionId);
    setState(() {});
    return true;
  }

  // ===========================================================================
  // Smart Chips, `@` Menu, Building Blocks & Page Elements
  // ===========================================================================

  void _ensureSelectionAtDocumentEndIfNull() {
    if (_composer.selection != null) {
      return;
    }
    final last = _doc.lastOrNull;
    if (last is TextNode) {
      _editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: last.id, nodePosition: TextNodePosition(offset: last.text.length)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
    }
  }

  void _consumeAtTriggerIfPresent() {
    if (_atTriggerNodeId != null && _atTriggerOffset != null) {
      final sel = _composer.selection;
      if (sel != null &&
          sel.extent.nodeId == _atTriggerNodeId &&
          sel.extent.nodePosition is TextNodePosition) {
        final endOffset = (sel.extent.nodePosition as TextNodePosition).offset;
        if (endOffset > _atTriggerOffset!) {
          final triggerNodeId = _atTriggerNodeId!;
          final triggerOffset = _atTriggerOffset!;
          _editor.execute([
            DeleteContentRequest(
              documentRange: DocumentRange(
                start: DocumentPosition(
                  nodeId: triggerNodeId,
                  nodePosition: TextNodePosition(offset: triggerOffset),
                ),
                end: DocumentPosition(
                  nodeId: triggerNodeId,
                  nodePosition: TextNodePosition(offset: endOffset),
                ),
              ),
            ),
            ChangeSelectionRequest(
              DocumentSelection.collapsed(
                position: DocumentPosition(
                  nodeId: triggerNodeId,
                  nodePosition: TextNodePosition(offset: triggerOffset),
                ),
              ),
              SelectionChangeType.deleteContent,
              SelectionReason.userInteraction,
            ),
          ]);
        }
      }
    }
    _atMenuOpen = false;
    _atMenuQuery = "";
    _atMenuSelectedIndex = 0;
    _atTriggerNodeId = null;
    _atTriggerOffset = null;
  }

  void _insertInlineChip(DocsSmartChipPlaceholder chip) {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    _ensureSelectionAtDocumentEndIfNull();
    _editor.execute([
      InsertInlinePlaceholderAtCaretRequest(chip),
      const InsertPlainTextAtCaretRequest(" "),
    ]);
    setState(() {});
  }

  void _handleAtMenuSelection(DocsAtMenuItem item) {
    _consumeAtTriggerIfPresent();
    switch (item.kind) {
      case DocsAtMenuItemKind.person:
        final p = item.person ?? kDocsTeamDirectory.first;
        _insertInlineChip(
          PeopleChipPlaceholder(
            id: "chip_p_${DateTime.now().microsecondsSinceEpoch}",
            name: p.name,
            email: p.email,
            role: p.role,
            avatarColor: p.avatarColor,
          ),
        );
      case DocsAtMenuItemKind.dateChip:
        _insertInlineChip(
          DateChipPlaceholder(
            id: "chip_d_${DateTime.now().microsecondsSinceEpoch}",
            date: DateTime(2026, 11, 18),
          ),
        );
      case DocsAtMenuItemKind.dropdownChip:
        _insertInlineChip(
          DropdownChipPlaceholder.projectStatus(
            id: "chip_dd_${DateTime.now().microsecondsSinceEpoch}",
            selectedIndex: 1,
          ),
        );
      case DocsAtMenuItemKind.fileChip:
        _insertInlineChip(
          FileChipPlaceholder(
            id: "chip_f_${DateTime.now().microsecondsSinceEpoch}",
            title: "Project Beta Launch Plan",
            kind: FileChipKind.doc,
          ),
        );
      case DocsAtMenuItemKind.votingChip:
        _insertInlineChip(
          VotingChipPlaceholder(
            id: "chip_v_${DateTime.now().microsecondsSinceEpoch}",
            emoji: "👍",
            count: 0,
            votedByMe: false,
          ),
        );
      case DocsAtMenuItemKind.placeholderChip:
        _insertInlineChip(
          SlotPlaceholderChip(
            id: "chip_slot_${DateTime.now().microsecondsSinceEpoch}",
            label: "Project Owner",
            slotKind: "person",
          ),
        );
      case DocsAtMenuItemKind.meetingNotes:
        _insertBuildingBlockNodes(createMeetingNotesBuildingBlock());
      case DocsAtMenuItemKind.emailDraft:
        _insertBuildingBlockNodes([createEmailDraftBuildingBlock()]);
      case DocsAtMenuItemKind.productRoadmap:
        _insertBuildingBlockNodes([createProductRoadmapBuildingBlock()]);
      case DocsAtMenuItemKind.decisionLog:
        _insertBuildingBlockNodes([createDecisionLogBuildingBlock()]);
      case DocsAtMenuItemKind.codeBlock:
        _editor.execute([
          InsertDocsBlockNodeRequest(
            node: DocsCodeBlockNode(
              id: Editor.createNodeId(),
              language: "Dart",
              text: AttributedText("void main() {\n  print('Hello Google Docs');\n}"),
            ),
            focusInsertedNode: true,
          ),
        ]);
      case DocsAtMenuItemKind.table:
        _editor.execute([
          InsertDocsBlockNodeRequest(node: DocsTableNode.empty(id: Editor.createNodeId())),
        ]);
      case DocsAtMenuItemKind.image:
        _insertSampleImage();
      case DocsAtMenuItemKind.horizontalLine:
        _editor.execute([
          InsertDocsBlockNodeRequest(node: HorizontalRuleNode(id: Editor.createNodeId())),
        ]);
      case DocsAtMenuItemKind.pageBreak:
        _editor.execute([
          InsertDocsBlockNodeRequest(
            node: DocsBreakNode(id: Editor.createNodeId(), kind: DocsBreakKind.page),
          ),
        ]);
      case DocsAtMenuItemKind.tableOfContents:
        _editor.execute([
          InsertDocsBlockNodeRequest(node: DocsTocNode(id: Editor.createNodeId())),
        ]);
      case DocsAtMenuItemKind.footnote:
        _insertFootnote();
    }
    setState(() {});
  }

  void _insertBuildingBlockNodes(List<DocumentNode> nodes) {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    _ensureSelectionAtDocumentEndIfNull();
    for (final node in nodes) {
      _editor.execute([InsertDocsBlockNodeRequest(node: node)]);
    }
    setState(() {});
  }

  void _insertSampleImage() {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    final img = DocsImageNode(
      id: Editor.createNodeId(),
      title: "Product Architecture Overview",
      artworkVariant: "editorial_mesh",
      width: 480,
      height: 200,
      caption: "Click image to resize or adjust text wrapping.",
    );
    _editor.execute([InsertDocsBlockNodeRequest(node: img)]);
    setState(() => _selectedImageNodeId = img.id);
  }

  void _insertFootnote() {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    var existingCount = 0;
    for (var i = 0; i < _doc.nodeCount; i++) {
      final n = _doc.getNodeAt(i);
      if (n is TextNode) {
        existingCount += n.text.placeholders.values.whereType<FootnoteRefPlaceholder>().length;
      }
    }
    final num = existingCount + 1;
    _insertInlineChip(
      FootnoteRefPlaceholder(
        id: "fn_${DateTime.now().microsecondsSinceEpoch}",
        number: num,
        footnoteText: "Footnote $num citation reference.",
      ),
    );
  }

  void _moveAtMenuSelection(int delta) {
    final items = filterDocsAtMenuItems(_atMenuQuery);
    if (items.isEmpty) {
      return;
    }
    setState(() {
      _atMenuSelectedIndex = (_atMenuSelectedIndex + delta) % items.length;
      if (_atMenuSelectedIndex < 0) {
        _atMenuSelectedIndex += items.length;
      }
    });
  }

  void _confirmAtMenuSelection() {
    final items = filterDocsAtMenuItems(_atMenuQuery);
    if (items.isEmpty) {
      _dismissAtMenu();
      return;
    }
    final safeIdx = _atMenuSelectedIndex.clamp(0, items.length - 1);
    _handleAtMenuSelection(items[safeIdx]);
  }

  void _dismissAtMenu() {
    setState(() {
      _atMenuOpen = false;
      _atMenuQuery = "";
      _atMenuSelectedIndex = 0;
      _atTriggerNodeId = null;
      _atTriggerOffset = null;
    });
  }

  ({double left, double top, double maxHeight}) _computeAtMenuPlacement(
    double stackWidth,
    double stackHeight,
  ) {
    const menuWidth = 286.0;
    const preferredMaxHeight = 328.0;
    const margin = 12.0;

    final stackBox = _canvasStackKey.currentContext?.findRenderObject() as RenderBox?;
    final docLayout = _documentLayoutKey.currentState as DocumentLayout?;
    final docRenderObj = _documentLayoutKey.currentContext?.findRenderObject();
    final RenderBox? docBox = switch (docRenderObj) {
      final RenderBox box => box,
      final RenderSliverSingleBoxAdapter sliver => sliver.child,
      _ => null,
    };

    DocumentPosition? anchorPos;
    if (_atTriggerNodeId != null && _atTriggerOffset != null) {
      anchorPos = DocumentPosition(
        nodeId: _atTriggerNodeId!,
        nodePosition: TextNodePosition(offset: _atTriggerOffset!),
      );
    } else if (_composer.selection != null) {
      anchorPos = _composer.selection!.extent;
    }

    if (stackBox != null && docLayout != null && docBox != null && anchorPos != null) {
      final docRect = docLayout.getRectForPosition(anchorPos);
      if (docRect != null) {
        final globalTopLeft = docBox.localToGlobal(docRect.topLeft);
        final localTopLeft = stackBox.globalToLocal(globalTopLeft);
        final localBottom = localTopLeft.dy + docRect.height;

        final clampedLeft =
            localTopLeft.dx.clamp(margin, math.max(margin, stackWidth - menuWidth - margin)).toDouble();
        final spaceBelow = stackHeight - (localBottom + 6) - margin;
        final spaceAbove = localTopLeft.dy - 6 - margin;

        if (spaceBelow >= 170 || spaceBelow >= spaceAbove) {
          final top = (localBottom + 6).clamp(margin, math.max(margin, stackHeight - 140)).toDouble();
          final maxH = math.min(preferredMaxHeight, math.max(120.0, stackHeight - top - margin));
          return (left: clampedLeft, top: top, maxHeight: maxH);
        } else {
          final maxH = math.min(preferredMaxHeight, math.max(120.0, spaceAbove));
          final top = math.max(margin, localTopLeft.dy - 6 - maxH);
          return (left: clampedLeft, top: top, maxHeight: maxH);
        }
      }
    }

    final fallbackLeft = math.max(24.0, (stackWidth - menuWidth) / 2 - 80);
    final fallbackMaxH = math.min(preferredMaxHeight, math.max(120.0, stackHeight - 84));
    return (left: fallbackLeft, top: 72.0, maxHeight: fallbackMaxH);
  }

  Offset _computeDropdownPopoverOffset(double stackWidth, double stackHeight) {
    const popoverWidth = 204.0;
    const estHeight = 176.0;
    const margin = 12.0;
    final stackBox = _canvasStackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || _activeDropdownGlobalPos == null) {
      return Offset(math.max(margin, (stackWidth - popoverWidth) / 2), 96);
    }
    final local = stackBox.globalToLocal(_activeDropdownGlobalPos!);
    final left = (local.dx - 28).clamp(margin, math.max(margin, stackWidth - popoverWidth - margin)).toDouble();
    final belowTop = local.dy + 14;
    final top = (belowTop + estHeight <= stackHeight - margin)
        ? belowTop
        : math.max(margin, local.dy - estHeight - 10);
    return Offset(left, top);
  }

  void _handleSmartChipTap(DocsSmartChipPlaceholder chip, Offset globalPos) {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    if (chip is DropdownChipPlaceholder) {
      setState(() {
        _activeDropdownChip = chip;
        _activeDropdownGlobalPos = globalPos;
      });
    } else if (chip is VotingChipPlaceholder) {
      final nextVoted = !chip.votedByMe;
      final nextCount = nextVoted ? chip.count + 1 : math.max(0, chip.count - 1);
      _editor.execute([
        UpdateSmartChipRequest(
          chipId: chip.id,
          updatedChip: chip.copyWith(votedByMe: nextVoted, count: nextCount),
        ),
      ]);
    } else if (chip is DateChipPlaceholder) {
      unawaited(
        showDatePicker(
          context: context,
          initialDate: chip.date,
          firstDate: DateTime(2020),
          lastDate: DateTime(2035),
        ).then((picked) {
          if (picked != null && mounted) {
            _editor.execute([
              UpdateSmartChipRequest(
                chipId: chip.id,
                updatedChip: chip.copyWith(date: picked),
              ),
            ]);
          }
        }),
      );
    } else if (chip is PeopleChipPlaceholder) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("${chip.name} (${chip.email}) — ${chip.role}"),
          duration: const Duration(seconds: 2),
        ),
      );
    } else if (chip is FileChipPlaceholder) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Linked file chip: ${chip.title}"),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  // ===========================================================================
  // Tabs, Comments, Suggestions, Link, Find, Word Count, Page Setup
  // ===========================================================================

  void _selectTab(String tabId) {
    if (tabId == _activeTabId) {
      return;
    }
    _detachActiveTabListeners();
    setState(() {
      _activeTabId = tabId;
      _selectedTableNodeId = null;
      _selectedImageNodeId = null;
      _atMenuOpen = false;
      _atMenuSelectedIndex = 0;
      _activeDropdownChip = null;
      _activeDropdownGlobalPos = null;
      _activeCommentId = null;
      if (_rightSidebar == DocsRightSidebarKind.tableProperties ||
          _rightSidebar == DocsRightSidebarKind.imageOptions) {
        _rightSidebar = DocsRightSidebarKind.none;
      }
    });
    _attachActiveTabListeners();
    if (_canvasScrollController.hasClients) {
      _canvasScrollController.jumpTo(0);
    }
  }

  void _addTab({String? parentId}) {
    final nextNum = _tabs.length + 1;
    final newId = "tab_${DateTime.now().microsecondsSinceEpoch}";
    final newTab = _createTab(
      id: newId,
      title: parentId != null ? "Subtab $nextNum" : "Tab $nextNum",
      emoji: "📄",
      parentId: parentId,
      document: MutableDocument(
        nodes: [
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText(parentId != null ? "Subtab $nextNum" : "Tab $nextNum"),
            metadata: const {"blockType": docsTitleBlockAttribution},
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText(""),
          ),
        ],
      ),
    );
    setState(() {
      if (parentId != null) {
        _tabs.firstWhere((t) => t.id == parentId).isExpanded = true;
      }
      _tabs.add(newTab);
    });
    _selectTab(newId);
  }

  void _duplicateTab(String tabId) {
    final source = _tabs.firstWhere((t) => t.id == tabId);
    final clonedNodes = <DocumentNode>[];
    for (var i = 0; i < source.document.nodeCount; i++) {
      final n = source.document.getNodeAt(i)!;
      if (n is ParagraphNode) {
        clonedNodes.add(ParagraphNode(id: Editor.createNodeId(), text: n.text.copy(), metadata: Map.of(n.metadata)));
      } else if (n is ListItemNode) {
        clonedNodes.add(ListItemNode(id: Editor.createNodeId(), itemType: n.type, text: n.text.copy(), indent: n.indent));
      } else if (n is TaskNode) {
        clonedNodes.add(TaskNode(id: Editor.createNodeId(), text: n.text.copy(), isComplete: n.isComplete));
      }
    }
    if (clonedNodes.isEmpty) {
      clonedNodes.add(ParagraphNode(id: Editor.createNodeId(), text: AttributedText("")));
    }
    final newId = "tab_dup_${DateTime.now().microsecondsSinceEpoch}";
    final dup = _createTab(
      id: newId,
      title: "Copy of ${source.title}",
      emoji: source.emoji,
      parentId: source.parentId,
      document: MutableDocument(nodes: clonedNodes),
    );
    setState(() => _tabs.add(dup));
    _selectTab(newId);
  }

  void _deleteTab(String tabId) {
    if (_tabs.length <= 1) {
      return;
    }
    final toRemoveIds = <String>{tabId};
    // Also remove descendant subtabs
    var added = true;
    while (added) {
      added = false;
      for (final t in _tabs) {
        if (t.parentId != null && toRemoveIds.contains(t.parentId) && !toRemoveIds.contains(t.id)) {
          toRemoveIds.add(t.id);
          added = true;
        }
      }
    }
    final remaining = _tabs.where((t) => !toRemoveIds.contains(t.id)).toList();
    if (remaining.isEmpty) {
      return;
    }

    if (toRemoveIds.contains(_activeTabId)) {
      _selectTab(remaining.first.id);
    }
    final disposed = _tabs.where((t) => toRemoveIds.contains(t.id)).toList();
    setState(() {
      _tabs.removeWhere((t) => toRemoveIds.contains(t.id));
    });
    for (final t in disposed) {
      t.dispose();
    }
  }

  String? _activeOutlineNodeId() {
    final selNodeId = _composer.selection?.extent.nodeId;
    if (selNodeId == null) {
      return null;
    }
    final selIdx = _doc.getNodeIndexById(selNodeId);
    if (selIdx < 0) {
      return null;
    }
    for (var i = selIdx; i >= 0; i--) {
      final node = _doc.getNodeAt(i);
      if (node is! ParagraphNode) {
        continue;
      }
      if (node.text.toPlainText().trim().isEmpty) {
        continue;
      }
      final bt = node.getMetadataValue("blockType");
      if (bt == docsTitleBlockAttribution || docsHeadingRank(node) != null) {
        return node.id;
      }
    }
    return null;
  }

  void _jumpToNode(String nodeId) {
    final node = _doc.getNodeById(nodeId);
    if (node == null) {
      return;
    }
    final pos = node is TextNode ? const TextNodePosition(offset: 0) : const UpstreamDownstreamNodePosition.upstream();
    final targetPos = DocumentPosition(nodeId: nodeId, nodePosition: pos);
    _editor.execute([
      ChangeSelectionRequest(
        DocumentSelection.collapsed(position: targetPos),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
    _editorFocusNode.requestFocus();

    if (_canvasScrollController.hasClients) {
      final docLayout = _documentLayoutKey.currentState as DocumentLayout?;
      final docRenderObj = _documentLayoutKey.currentContext?.findRenderObject();
      final RenderBox? docBox = switch (docRenderObj) {
        final RenderBox box => box,
        final RenderSliverSingleBoxAdapter sliver => sliver.child,
        _ => null,
      };
      final stackBox = _canvasStackKey.currentContext?.findRenderObject() as RenderBox?;
      if (docLayout != null && docBox != null && stackBox != null) {
        final rect = docLayout.getRectForPosition(targetPos);
        if (rect != null) {
          final headingGlobalY = docBox.localToGlobal(Offset(0, rect.top)).dy;
          final viewportTopY = stackBox.localToGlobal(Offset.zero).dy;
          final targetOffset = (_canvasScrollController.offset + (headingGlobalY - viewportTopY) - 28.0)
              .clamp(0.0, _canvasScrollController.position.maxScrollExtent)
              ;
          unawaited(
            _canvasScrollController.animateTo(
              targetOffset,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
            ),
          );
        }
      }
    }
  }

  int _nodeOrderIndex(String nodeId) {
    final idx = _doc.getNodeIndexById(nodeId);
    return idx >= 0 ? idx : 1 << 20;
  }

  ({String anchorNodeId, String quotedText, DocumentRange? highlightRange}) _extractCommentAnchorFromSelection() {
    final sel = _composer.selection;
    var anchorNodeId = _doc.firstOrNull?.id ?? "";
    var quoted = "";
    DocumentRange? highlightRange;

    if (sel != null) {
      anchorNodeId = sel.extent.nodeId;
      final node = _doc.getNodeById(anchorNodeId);
      if (node is TextNode) {
        final plain = node.text.toPlainText();
        if (!sel.isCollapsed &&
            sel.base.nodeId == sel.extent.nodeId &&
            sel.base.nodePosition is TextNodePosition &&
            sel.extent.nodePosition is TextNodePosition) {
          final a = (sel.base.nodePosition as TextNodePosition).offset;
          final b = (sel.extent.nodePosition as TextNodePosition).offset;
          final s = math.min(a, b).clamp(0, plain.length);
          final e = math.max(a, b).clamp(s, plain.length);
          quoted = plain.substring(s, e);
          highlightRange = sel;
        } else {
          quoted = plain.length > 48 ? "${plain.substring(0, 48)}…" : plain;
          if (plain.isNotEmpty) {
            highlightRange = DocumentRange(
              start: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
              end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: math.min(plain.length, 32))),
            );
          }
        }
      }
    }
    return (anchorNodeId: anchorNodeId, quotedText: quoted, highlightRange: highlightRange);
  }

  void _removeCommentAttributionFromDoc(String commentId) {
    for (var i = 0; i < _doc.nodeCount; i++) {
      final node = _doc.getNodeAt(i);
      if (node is TextNode && node.text.isNotEmpty) {
        _editor.execute([
          RemoveTextAttributionsRequest(
            documentRange: DocumentRange(
              start: DocumentPosition(nodeId: node.id, nodePosition: const TextNodePosition(offset: 0)),
              end: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: node.text.length)),
            ),
            attributions: {DocsCommentAttribution(commentId)},
          ),
        ]);
      }
    }
  }

  void _openAddCommentFlow({String? prefilledBody}) {
    final anchor = _extractCommentAnchorFromSelection();

    if (prefilledBody != null) {
      _createCommentThread(
        body: prefilledBody,
        anchorNodeId: anchor.anchorNodeId,
        quotedText: anchor.quotedText,
        highlightRange: anchor.highlightRange,
      );
      return;
    }

    if (_rightSidebar == DocsRightSidebarKind.none) {
      if (_draftCommentState != null) {
        _removeCommentAttributionFromDoc(_draftCommentState!.pendingId);
      }
      final pendingId = "comment_${DateTime.now().microsecondsSinceEpoch}";
      if (anchor.highlightRange != null) {
        _editor.execute([
          AddTextAttributionsRequest(
            documentRange: anchor.highlightRange!,
            attributions: {DocsCommentAttribution(pendingId)},
          ),
          const ClearSelectionRequest(),
        ]);
      }
      setState(() {
        _draftCommentState = (
          pendingId: pendingId,
          anchorNodeId: anchor.anchorNodeId,
          quotedText: anchor.quotedText,
          highlightRange: anchor.highlightRange,
        );
        _activeCommentId = pendingId;
      });
      return;
    }

    // Docked Comments sidebar is open; keep focus in sidebar
    setState(() => _rightSidebar = DocsRightSidebarKind.comments);
  }

  void _commitDraftComment(String body) {
    final draft = _draftCommentState;
    if (draft == null) {
      return;
    }
    setState(() {
      _comments.add(
        DocsCommentThread(
          id: draft.pendingId,
          tabId: _activeTabId,
          anchorNodeId: draft.anchorNodeId,
          quotedText: draft.quotedText,
          authorName: "Amanda Hayes",
          authorInitials: "AH",
          avatarColor: DocsThemeData.primaryBlue,
          timestamp: "Just now",
          body: body,
        ),
      );
      _activeCommentId = draft.pendingId;
      _draftCommentState = null;
    });
    _editorFocusNode.requestFocus();
  }

  void _cancelDraftComment() {
    final draft = _draftCommentState;
    if (draft == null) {
      return;
    }
    _removeCommentAttributionFromDoc(draft.pendingId);
    if (draft.highlightRange != null) {
      _editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(position: draft.highlightRange!.end),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
    }
    setState(() {
      _draftCommentState = null;
      if (_activeCommentId == draft.pendingId) {
        _activeCommentId = null;
      }
    });
    _editorFocusNode.requestFocus();
  }

  void _addStandaloneEmojiReaction(String emoji) {
    final anchor = _extractCommentAnchorFromSelection();
    final id = "reaction_${DateTime.now().microsecondsSinceEpoch}";
    if (anchor.highlightRange != null) {
      _editor.execute([
        AddTextAttributionsRequest(
          documentRange: anchor.highlightRange!,
          attributions: {DocsCommentAttribution(id)},
        ),
        const ClearSelectionRequest(),
      ]);
    }
    setState(() {
      _comments.add(
        DocsCommentThread(
          id: id,
          tabId: _activeTabId,
          anchorNodeId: anchor.anchorNodeId,
          quotedText: anchor.quotedText,
          authorName: "Amanda Hayes",
          authorInitials: "AH",
          avatarColor: DocsThemeData.primaryBlue,
          timestamp: "Just now",
          body: "",
          isEmojiOnly: true,
          emojiReactions: {emoji: 1},
        ),
      );
      _activeCommentId = id;
    });
    _editorFocusNode.requestFocus();
  }

  void _createCommentThread({
    required String body,
    required String anchorNodeId,
    required String quotedText,
    DocumentRange? highlightRange,
  }) {
    final id = "comment_${DateTime.now().microsecondsSinceEpoch}";
    if (highlightRange != null) {
      _editor.execute([
        AddTextAttributionsRequest(
          documentRange: highlightRange,
          attributions: {DocsCommentAttribution(id)},
        ),
      ]);
    }
    setState(() {
      _comments.insert(
        0,
        DocsCommentThread(
          id: id,
          tabId: _activeTabId,
          anchorNodeId: anchorNodeId,
          quotedText: quotedText,
          authorName: "Amanda Hayes",
          authorInitials: "AH",
          avatarColor: DocsThemeData.primaryBlue,
          timestamp: "Just now",
          body: body,
        ),
      );
      _activeCommentId = id;
    });
  }

  void _toggleResolveComment(String commentId) {
    final idx = _comments.indexWhere((c) => c.id == commentId);
    if (idx < 0) {
      return;
    }
    final comment = _comments[idx];
    final nextResolved = !comment.isResolved;
    setState(() {
      comment.isResolved = nextResolved;
      if (nextResolved && _activeCommentId == commentId) {
        _activeCommentId = null;
      }
    });
    if (nextResolved) {
      // Remove amber highlight span from document
      _removeCommentAttributionFromDoc(commentId);
    }
  }

  void _resolveSuggestion(String suggestionId, bool accept) {
    _editor.execute([
      ResolveSuggestionEditRequest(suggestionId: suggestionId, accept: accept),
    ]);
    setState(() {
      for (final s in _suggestions) {
        if (s.id == suggestionId) {
          s.isResolved = true;
        }
      }
    });
    _editorFocusNode.requestFocus();
  }

  Offset _globalAnchorForSelection(DocumentSelection? selection) {
    final docLayout = _documentLayoutKey.currentState as DocumentLayout?;
    final docRenderObj = _documentLayoutKey.currentContext?.findRenderObject();
    final RenderBox? docBox = switch (docRenderObj) {
      final RenderBox box => box,
      final RenderSliverSingleBoxAdapter sliver => sliver.child,
      _ => null,
    };
    if (docLayout != null && docBox != null && selection != null) {
      final rect = selection.isCollapsed
          ? docLayout.getRectForPosition(selection.extent)
          : docLayout.getRectForSelection(selection.base, selection.extent);
      if (rect != null) {
        return docBox.localToGlobal(Offset(rect.left, rect.bottom + 6));
      }
    }
    final stackBox = _canvasStackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox != null) {
      return stackBox.localToGlobal(const Offset(120, 120));
    }
    return const Offset(120, 120);
  }

  List<DocsLinkSuggestion> _buildLinkSuggestions() {
    final suggestions = <DocsLinkSuggestion>[];
    for (var i = 0; i < _doc.nodeCount; i++) {
      final n = _doc.getNodeAt(i);
      if (n is ParagraphNode && docsHeadingRank(n) != null && n.text.isNotEmpty) {
        suggestions.add(
          DocsLinkSuggestion(
            label: n.text.toPlainText(),
            url: "#heading_${n.id}",
            icon: Icons.text_fields,
            iconColor: DocsThemeData.chromeMutedInk,
          ),
        );
      }
    }
    suggestions.addAll(const <DocsLinkSuggestion>[
      DocsLinkSuggestion(
        label: "2021 Research Findings",
        url: "https://docs.google.com/document/d/2021-research-findings",
        icon: Icons.article,
        iconColor: Color(0xFF4285F4),
      ),
      DocsLinkSuggestion(
        label: "Q2 Research Findings [Data]",
        url: "https://docs.google.com/spreadsheets/d/q2-research-findings",
        icon: Icons.grid_on,
        iconColor: Color(0xFF0F9D58),
      ),
      DocsLinkSuggestion(
        label: "Cymbal Mobile Design Update",
        url: "https://www.figma.com/file/cymbal-mobile-design-update",
        icon: Icons.design_services,
        iconColor: Color(0xFFA259FF),
      ),
      DocsLinkSuggestion(
        label: "User research template",
        url: "https://docs.google.com/spreadsheets/d/user-research-template",
        icon: Icons.grid_on,
        iconColor: Color(0xFF0F9D58),
      ),
      DocsLinkSuggestion(
        label: "Our latest finds",
        url: "https://oakandpalmgardens.com/findings",
        icon: Icons.public,
        iconColor: DocsThemeData.chromeMutedInk,
        subtitle: "oakandpalmgardens.com",
      ),
    ]);
    return suggestions;
  }

  ({String title, FileChipKind kind})? _inferChipMetaForUrl(String url, String fallbackText) {
    final lower = url.toLowerCase();
    if (lower.startsWith("#")) {
      return null;
    }
    for (final s in _buildLinkSuggestions()) {
      if (s.url.toLowerCase() != lower) {
        continue;
      }
      if (lower.contains("spreadsheets")) {
        return (title: s.label, kind: FileChipKind.sheet);
      }
      if (lower.contains("figma.com")) {
        return (title: s.label, kind: FileChipKind.figma);
      }
      if (lower.contains("presentation")) {
        return (title: s.label, kind: FileChipKind.slide);
      }
      return (title: s.label, kind: FileChipKind.doc);
    }
    if (lower.contains("docs.google.com/spreadsheets")) {
      return (title: fallbackText.isNotEmpty ? fallbackText : "Spreadsheet", kind: FileChipKind.sheet);
    }
    if (lower.contains("docs.google.com/presentation")) {
      return (title: fallbackText.isNotEmpty ? fallbackText : "Presentation", kind: FileChipKind.slide);
    }
    if (lower.contains("docs.google.com")) {
      return (title: fallbackText.isNotEmpty ? fallbackText : "Google Doc", kind: FileChipKind.doc);
    }
    if (lower.contains("figma.com")) {
      return (title: fallbackText.isNotEmpty ? fallbackText : "Figma Design", kind: FileChipKind.figma);
    }
    if (lower.contains("atlassian.net/browse") || lower.contains("jira")) {
      return (title: fallbackText.isNotEmpty ? fallbackText : "Jira Issue", kind: FileChipKind.jira);
    }
    if (lower.contains("confluence")) {
      return (title: fallbackText.isNotEmpty ? fallbackText : "Confluence Page", kind: FileChipKind.confluence);
    }
    return null;
  }

  void _openLinkDialog({
    DocumentSelection? explicitSelection,
    String? explicitInitialText,
    String? explicitInitialUrl,
    bool? explicitShowTextField,
    Offset? explicitAnchorGlobal,
  }) {
    if (_editingMode == DocsEditingMode.viewing) {
      return;
    }
    var initialText = explicitInitialText ?? "";
    var initialUrl = explicitInitialUrl ?? "";
    final sel = explicitSelection ?? _composer.selection;
    if (explicitInitialText == null &&
        sel != null &&
        !sel.isCollapsed &&
        sel.base.nodeId == sel.extent.nodeId &&
        sel.base.nodePosition is TextNodePosition &&
        sel.extent.nodePosition is TextNodePosition) {
      final node = _doc.getNodeById(sel.extent.nodeId);
      if (node is TextNode) {
        final a = (sel.base.nodePosition as TextNodePosition).offset;
        final b = (sel.extent.nodePosition as TextNodePosition).offset;
        final plain = node.text.toPlainText();
        initialText = plain.substring(math.min(a, b).clamp(0, plain.length), math.max(a, b).clamp(0, plain.length));
        if (explicitInitialUrl == null && node.text.isNotEmpty) {
          final linkAttr = node.text
              .getAllAttributionsAt(math.min(a, b).clamp(0, node.text.length - 1))
              .whereType<LinkAttribution>()
              .firstOrNull;
          initialUrl = linkAttr?.plainTextUri ?? "";
        }
      }
    }

    final showTextField = explicitShowTextField ?? (initialText.isEmpty || initialUrl.isNotEmpty);
    final anchorGlobal = explicitAnchorGlobal ?? _globalAnchorForSelection(sel);

    setState(() {
      _activeLinkPreview = null;
      _activeDropdownChip = null;
      _atMenuOpen = false;
      _linkPopoverState = (
        initialText: initialText,
        initialUrl: initialUrl,
        showTextField: showTextField,
        anchorGlobal: anchorGlobal,
        targetSelection: sel,
      );
    });
  }

  void _applyLinkFromPopover(String label, String url) {
    final state = _linkPopoverState;
    setState(() => _linkPopoverState = null);

    final targetSel = state?.targetSelection ?? _composer.selection;
    final linkAttr = LinkAttribution.fromUri(Uri.tryParse(url) ?? Uri.https("docs.google.com"));

    if (targetSel != null &&
        !targetSel.isCollapsed &&
        targetSel.base.nodeId == targetSel.extent.nodeId &&
        targetSel.base.nodePosition is TextNodePosition &&
        targetSel.extent.nodePosition is TextNodePosition) {
      final node = _doc.getNodeById(targetSel.extent.nodeId);
      if (node is TextNode) {
        final a = (targetSel.base.nodePosition as TextNodePosition).offset;
        final b = (targetSel.extent.nodePosition as TextNodePosition).offset;
        final start = math.min(a, b);
        final end = math.max(a, b);
        final existingLinkAttrs = node.text
            .getAllAttributionsAt(start.clamp(0, math.max(0, node.text.length - 1)))
            .whereType<LinkAttribution>()
            .toSet();
        if (state != null && state.initialText == label) {
          _editor.execute([
            if (existingLinkAttrs.isNotEmpty)
              RemoveTextAttributionsRequest(documentRange: targetSel, attributions: existingLinkAttrs),
            AddTextAttributionsRequest(documentRange: targetSel, attributions: {linkAttr}),
            ChangeSelectionRequest(
              DocumentSelection.collapsed(
                position: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: end)),
              ),
              SelectionChangeType.collapseSelection,
              SelectionReason.userInteraction,
            ),
          ]);
        } else {
          final styledLabel = AttributedText(
            label,
            AttributedSpans(
              attributions: [
                SpanMarker(attribution: linkAttr, offset: 0, markerType: SpanMarkerType.start),
                SpanMarker(attribution: linkAttr, offset: label.length - 1, markerType: SpanMarkerType.end),
              ],
            ),
          );
          _editor.execute([
            ChangeSelectionRequest(targetSel, SelectionChangeType.expandSelection, SelectionReason.userInteraction),
            DeleteContentRequest(documentRange: targetSel),
            InsertStyledTextAtCaretRequest(styledLabel),
          ]);
        }
        _editorFocusNode.requestFocus();
        return;
      }
    }

    _ensureSelectionAtDocumentEndIfNull();
    _editor.execute([
      InsertStyledTextAtCaretRequest(
        AttributedText(
          label,
          AttributedSpans(
            attributions: [
              SpanMarker(attribution: linkAttr, offset: 0, markerType: SpanMarkerType.start),
              SpanMarker(attribution: linkAttr, offset: label.length - 1, markerType: SpanMarkerType.end),
            ],
          ),
        ),
      ),
      const InsertPlainTextAtCaretRequest(" "),
    ]);
    _editorFocusNode.requestFocus();
  }

  void _handleLinkTap(
    String nodeId,
    int spanStart,
    int spanEnd,
    String linkText,
    String url,
    Offset anchorGlobal,
  ) {
    setState(() {
      _linkPopoverState = null;
      _activeDropdownChip = null;
      _atMenuOpen = false;
      _activeLinkPreview = (
        nodeId: nodeId,
        spanStart: spanStart,
        spanEnd: spanEnd,
        linkText: linkText,
        url: url,
        anchorGlobal: anchorGlobal,
      );
    });
  }

  void _removeActiveLink() {
    final preview = _activeLinkPreview;
    if (preview == null) {
      return;
    }
    final node = _doc.getNodeById(preview.nodeId);
    setState(() => _activeLinkPreview = null);
    if (node is! TextNode) {
      return;
    }
    final linkAttrs = node.text
        .getAllAttributionsAt(preview.spanStart.clamp(0, math.max(0, node.text.length - 1)))
        .whereType<LinkAttribution>()
        .toSet();
    if (linkAttrs.isEmpty) {
      return;
    }
    _editor.execute([
      RemoveTextAttributionsRequest(
        documentRange: DocumentSelection(
          base: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: preview.spanStart)),
          extent: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: preview.spanEnd)),
        ),
        attributions: linkAttrs,
      ),
    ]);
    _editorFocusNode.requestFocus();
  }

  void _replaceActiveLinkWithChip() {
    final preview = _activeLinkPreview;
    if (preview == null) {
      return;
    }
    final meta = _inferChipMetaForUrl(preview.url, preview.linkText);
    if (meta == null) {
      return;
    }
    final node = _doc.getNodeById(preview.nodeId);
    setState(() => _activeLinkPreview = null);
    if (node is! TextNode) {
      return;
    }
    final chip = FileChipPlaceholder(
      id: "file_chip_${DateTime.now().microsecondsSinceEpoch}",
      title: meta.title,
      url: preview.url,
      kind: meta.kind,
    );
    final range = DocumentSelection(
      base: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: preview.spanStart)),
      extent: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: preview.spanEnd)),
    );
    _editor.execute([
      DeleteContentRequest(documentRange: range),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: preview.spanStart)),
        ),
        SelectionChangeType.deleteContent,
        SelectionReason.userInteraction,
      ),
      InsertInlinePlaceholderAtCaretRequest(chip),
    ]);
    _editorFocusNode.requestFocus();
  }

  void _openFindBar({required bool showReplace}) {
    final selection = _composer.selection;
    String initialQuery = _findQuery;
    if (selection != null && !selection.isCollapsed && selection.base.nodeId == selection.extent.nodeId) {
      final node = _doc.getNodeById(selection.base.nodeId);
      if (node is TextNode &&
          selection.base.nodePosition is TextNodePosition &&
          selection.extent.nodePosition is TextNodePosition) {
        final a = (selection.base.nodePosition as TextNodePosition).offset;
        final b = (selection.extent.nodePosition as TextNodePosition).offset;
        final start = math.min(a, b).clamp(0, node.text.length);
        final end = math.max(a, b).clamp(0, node.text.length);
        if (end > start) {
          final selected = node.text.toPlainText().substring(start, end);
          if (!selected.contains("\n") && selected.length <= 80) {
            initialQuery = selected;
          }
        }
      }
    }
    setState(() {
      _findOpen = true;
      _findShowReplace = showReplace;
      _findQuery = initialQuery;
      _activeFindIndex = 0;
      _recomputeFindMatches();
    });
  }

  void _closeFindBar() {
    final activeMatch = (_findMatches.isNotEmpty && _activeFindIndex >= 0 && _activeFindIndex < _findMatches.length)
        ? _findMatches[_activeFindIndex]
        : null;
    setState(() {
      _findOpen = false;
      _findShowReplace = false;
      _findQuery = "";
      _findMatches = const <DocsFindMatch>[];
      _activeFindIndex = 0;
    });
    if (activeMatch != null) {
      final node = _doc.getNodeById(activeMatch.nodeId);
      if (node is TextNode) {
        final offset = activeMatch.end.clamp(0, node.text.length);
        _editor.execute([
          ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(
                nodeId: activeMatch.nodeId,
                nodePosition: TextNodePosition(offset: offset),
              ),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
      }
    } else {
      final current = _composer.selection;
      if (current != null && !current.isCollapsed) {
        _editor.execute([
          ChangeSelectionRequest(
            DocumentSelection.collapsed(position: current.extent),
            SelectionChangeType.collapseSelection,
            SelectionReason.userInteraction,
          ),
        ]);
      }
    }
    _editorFocusNode.requestFocus();
  }

  void _recomputeFindMatches() {
    final q = _findQuery;
    if (q.isEmpty) {
      _findMatches = const <DocsFindMatch>[];
      _activeFindIndex = 0;
      return;
    }
    final needle = _findMatchCase ? q : q.toLowerCase();
    final matches = <DocsFindMatch>[];
    for (var i = 0; i < _doc.nodeCount; i++) {
      final node = _doc.getNodeAt(i);
      if (node is! TextNode) {
        continue;
      }
      final plain = node.text.toPlainText();
      final haystack = _findMatchCase ? plain : plain.toLowerCase();
      var from = 0;
      while (true) {
        final idx = haystack.indexOf(needle, from);
        if (idx < 0) {
          break;
        }
        matches.add(DocsFindMatch(nodeId: node.id, start: idx, end: idx + needle.length));
        from = idx + math.max(1, needle.length);
      }
    }
    _findMatches = matches;
    if (_findMatches.isEmpty) {
      _activeFindIndex = 0;
      final current = _composer.selection;
      if (current != null && !current.isCollapsed) {
        _editor.execute([
          ChangeSelectionRequest(
            DocumentSelection.collapsed(position: current.extent),
            SelectionChangeType.collapseSelection,
            SelectionReason.contentChange,
          ),
        ]);
      }
    } else {
      _activeFindIndex = _activeFindIndex.clamp(0, _findMatches.length - 1);
      _selectFindMatch(_findMatches[_activeFindIndex]);
    }
  }

  void _selectFindMatch(DocsFindMatch match) {
    _editor.execute([
      ChangeSelectionRequest(
        DocumentSelection(
          base: DocumentPosition(nodeId: match.nodeId, nodePosition: TextNodePosition(offset: match.start)),
          extent: DocumentPosition(nodeId: match.nodeId, nodePosition: TextNodePosition(offset: match.end)),
        ),
        SelectionChangeType.expandSelection,
        SelectionReason.userInteraction,
      ),
    ]);
    _scrollToFindMatchIfNeeded(match);
  }

  void _scrollToFindMatchIfNeeded(DocsFindMatch match) {
    if (!_canvasScrollController.hasClients) {
      return;
    }
    final layout = _documentLayoutKey.currentState as DocumentLayout?;
    final stackBox = _canvasStackKey.currentContext?.findRenderObject() as RenderBox?;
    final docRenderObj = _documentLayoutKey.currentContext?.findRenderObject();
    if (layout == null || stackBox == null || docRenderObj is! RenderBox) {
      return;
    }
    final matchRect = layout.getRectForSelection(
      DocumentPosition(nodeId: match.nodeId, nodePosition: TextNodePosition(offset: match.start)),
      DocumentPosition(nodeId: match.nodeId, nodePosition: TextNodePosition(offset: match.end)),
    );
    if (matchRect == null) {
      return;
    }
    final globalTop = docRenderObj.localToGlobal(matchRect.topLeft);
    final stackTop = stackBox.globalToLocal(globalTop).dy;
    final stackHeight = stackBox.size.height;
    final currentOffset = _canvasScrollController.offset;
    final maxScroll = _canvasScrollController.position.maxScrollExtent;

    // Keep match comfortably visible below any floating Find bar and above bottom edge.
    const topSafeMargin = 88.0;
    const bottomSafeMargin = 48.0;
    if (stackTop < topSafeMargin || stackTop + matchRect.height > stackHeight - bottomSafeMargin) {
      final targetOffset = (currentOffset + stackTop - (stackHeight * 0.42)).clamp(0.0, maxScroll);
      if ((targetOffset - currentOffset).abs() > 2.0) {
        unawaited(
          _canvasScrollController.animateTo(
            targetOffset,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
          ),
        );
      }
    }
  }

  ({int pages, int words, int chars, int charsNoSpaces}) _computeWordStats() {
    final buffer = StringBuffer();
    var pageBreaks = 0;
    for (var i = 0; i < _doc.nodeCount; i++) {
      final n = _doc.getNodeAt(i);
      if (n is TextNode) {
        if (buffer.isNotEmpty) {
          buffer.write("\n");
        }
        buffer.write(n.text.toPlainText());
      } else if (n is DocsTableNode) {
        for (final row in n.rows) {
          for (final cell in row) {
            final t = cell.text.toPlainText();
            if (t.isNotEmpty) {
              buffer.write(" $t");
            }
          }
        }
      } else if (n is DocsBreakNode && n.kind == DocsBreakKind.page) {
        pageBreaks++;
      }
    }
    final all = buffer.toString();
    final trimmed = all.trim();
    final words = trimmed.isEmpty ? 0 : trimmed.split(RegExp(r"\s+")).length;
    final chars = all.length;
    final charsNoSpaces = all.replaceAll(RegExp(r"\s"), "").length;
    final pages = math.max(1, pageBreaks + 1 + (words ~/ 450));
    return (pages: pages, words: words, chars: chars, charsNoSpaces: charsNoSpaces);
  }

  void _openWordCountDialog() {
    final stats = _computeWordStats();
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => DocsWordCountDialog(
          pages: stats.pages,
          words: stats.words,
          characters: stats.chars,
          charactersWithoutSpaces: stats.charsNoSpaces,
          showLiveBadge: _showLiveWordCount,
          onToggleLiveBadge: (show) => setState(() => _showLiveWordCount = show),
        ),
      ),
    );
  }

  void _openPageSetupDialog() {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => DocsPageSetupDialog(
          initialSetup: _pageSetup,
          onSave: (setup) => setState(() => _pageSetup = setup),
        ),
      ),
    );
  }

  void _openToolFinderDialog() {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => DocsToolFinderDialog(
          commands: [
            DocsToolCommand(
              title: _pageSetup.isPageless ? "Switch to Pages format" : "Switch to Pageless format",
              category: "File > Page setup",
              shortcut: "",
              icon: Icons.view_stream_outlined,
              action: () => setState(() => _pageSetup = _pageSetup.copyWith(isPageless: !_pageSetup.isPageless)),
            ),
            DocsToolCommand(
              title: "Page setup",
              category: "File",
              shortcut: "",
              icon: Icons.article_outlined,
              action: _openPageSetupDialog,
            ),
            DocsToolCommand(
              title: "Word count",
              category: "Tools",
              shortcut: "⌘⇧C",
              icon: Icons.pin_outlined,
              action: _openWordCountDialog,
            ),
            DocsToolCommand(
              title: "Find and replace",
              category: "Edit",
              shortcut: "⌘⇧H",
              icon: Icons.find_replace,
              action: () => _openFindBar(showReplace: true),
            ),
            DocsToolCommand(
              title: "Show non-printing characters",
              category: "View",
              shortcut: "⌘⇧P",
              icon: Icons.format_textdirection_l_to_r,
              action: () => setState(() => _showNonPrintingChars = !_showNonPrintingChars),
            ),
            DocsToolCommand(
              title: "Show line numbers",
              category: "Tools / View",
              shortcut: "",
              icon: Icons.format_list_numbered,
              action: () => setState(() => _showLineNumbers = !_showLineNumbers),
            ),
            DocsToolCommand(
              title: "Insert Code block",
              category: "Insert > Building blocks",
              shortcut: "",
              icon: Icons.code,
              action: () => _handleMenuAction(DocsMenuAction.insertCodeBlock),
            ),
            DocsToolCommand(
              title: "Insert Table (3 × 3)",
              category: "Insert",
              shortcut: "",
              icon: Icons.table_chart_outlined,
              action: () => _handleMenuAction(DocsMenuAction.insertTable),
            ),
            DocsToolCommand(
              title: "Insert Table of contents",
              category: "Insert > Page elements",
              shortcut: "",
              icon: Icons.format_list_bulleted,
              action: () => _handleMenuAction(DocsMenuAction.insertToc),
            ),
            DocsToolCommand(
              title: "Open @ Smart Chips menu",
              category: "Insert",
              shortcut: "@",
              icon: Icons.alternate_email,
              action: () => setState(() => _atMenuOpen = true),
            ),
            DocsToolCommand(
              title: "Switch to Suggesting mode",
              category: "View > Mode",
              shortcut: "",
              icon: Icons.rate_review_outlined,
              action: () => setState(() => _editingMode = DocsEditingMode.suggesting),
            ),
            DocsToolCommand(
              title: "Add comment",
              category: "Insert",
              shortcut: "⌘⌥M",
              icon: Icons.add_comment_outlined,
              action: _openAddCommentFlow,
            ),
          ],
        ),
      ),
    );
  }

  void _handleMenuAction(DocsMenuAction action) {
    switch (action) {
      case DocsMenuAction.newBlankDocument:
        _addTab();
      case DocsMenuAction.newTab:
        _addTab();
      case DocsMenuAction.pageSetup:
        _openPageSetupDialog();
      case DocsMenuAction.togglePageless:
        setState(() => _pageSetup = _pageSetup.copyWith(isPageless: !_pageSetup.isPageless));
      case DocsMenuAction.printPreview:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Print preview ready (US Letter 8.5" × 11")'), duration: Duration(seconds: 2)),
        );
      case DocsMenuAction.undo:
        _editor.undo();
      case DocsMenuAction.redo:
        _editor.redo();
      case DocsMenuAction.selectAll:
        if (_doc.isNotEmpty) {
          final first = _doc.first;
          final last = _doc.last;
          _editor.execute([
            ChangeSelectionRequest(
              DocumentSelection(
                base: DocumentPosition(nodeId: first.id, nodePosition: first.beginningPosition),
                extent: DocumentPosition(nodeId: last.id, nodePosition: last.endPosition),
              ),
              SelectionChangeType.expandSelection,
              SelectionReason.userInteraction,
            ),
          ]);
        }
      case DocsMenuAction.findAndReplace:
        _openFindBar(showReplace: true);
      case DocsMenuAction.toggleLeftSidebar:
        setState(() => _showLeftSidebar = !_showLeftSidebar);
      case DocsMenuAction.toggleRuler:
        setState(() => _showRuler = !_showRuler);
      case DocsMenuAction.toggleNonPrintingChars:
        setState(() => _showNonPrintingChars = !_showNonPrintingChars);
      case DocsMenuAction.toggleLineNumbers:
        setState(() => _showLineNumbers = !_showLineNumbers);
      case DocsMenuAction.toggleHideMenus:
        setState(() => _menusHidden = !_menusHidden);
      case DocsMenuAction.toggleMinimizeComments:
        setState(() => _minimizeComments = !_minimizeComments);
      case DocsMenuAction.modeEditing:
        setState(() => _editingMode = DocsEditingMode.editing);
      case DocsMenuAction.modeSuggesting:
        setState(() => _editingMode = DocsEditingMode.suggesting);
      case DocsMenuAction.modeViewing:
        setState(() => _editingMode = DocsEditingMode.viewing);
      case DocsMenuAction.insertImage:
        _insertSampleImage();
      case DocsMenuAction.insertTable:
        _editor.execute([InsertDocsBlockNodeRequest(node: DocsTableNode.empty(id: Editor.createNodeId()))]);
      case DocsMenuAction.insertCodeBlock:
        _editor.execute([
          InsertDocsBlockNodeRequest(
            node: DocsCodeBlockNode(
              id: Editor.createNodeId(),
              language: "Java",
              text: AttributedText('public class Main {\n  public static void main(String[] args) {\n    System.out.println("Hello Docs");\n  }\n}'),
            ),
            focusInsertedNode: true,
          ),
        ]);
      case DocsMenuAction.insertHorizontalLine:
        _editor.execute([InsertDocsBlockNodeRequest(node: HorizontalRuleNode(id: Editor.createNodeId()))]);
      case DocsMenuAction.insertPageBreak:
        _editor.execute([InsertDocsBlockNodeRequest(node: DocsBreakNode(id: Editor.createNodeId(), kind: DocsBreakKind.page))]);
      case DocsMenuAction.insertSectionBreak:
        _editor.execute([InsertDocsBlockNodeRequest(node: DocsBreakNode(id: Editor.createNodeId(), kind: DocsBreakKind.sectionContinuous))]);
      case DocsMenuAction.insertToc:
        _editor.execute([InsertDocsBlockNodeRequest(node: DocsTocNode(id: Editor.createNodeId()))]);
      case DocsMenuAction.insertFootnote:
        _insertFootnote();
      case DocsMenuAction.insertHeaderFooter:
        setState(() {
          _activeTab.headerText = _activeTab.headerText.isEmpty ? _documentTitle : "";
          _activeTab.showPageNumbers = !_activeTab.showPageNumbers;
        });
      case DocsMenuAction.insertCoverImage:
        setState(() {
          _pageSetup = _pageSetup.copyWith(isPageless: true);
          _activeTab.coverImageVariant = _activeTab.coverImageVariant ?? "editorial_mesh";
          _activeTab.coverImageTitle = _activeTab.coverImageTitle.isEmpty ? _activeTab.title : _activeTab.coverImageTitle;
        });
      case DocsMenuAction.insertChipPeople:
        _insertInlineChip(
          PeopleChipPlaceholder(
            id: "chip_p_${DateTime.now().microsecondsSinceEpoch}",
            name: kDocsTeamDirectory.first.name,
            email: kDocsTeamDirectory.first.email,
            role: kDocsTeamDirectory.first.role,
            avatarColor: kDocsTeamDirectory.first.avatarColor,
          ),
        );
      case DocsMenuAction.insertChipDate:
        _insertInlineChip(DateChipPlaceholder(id: "chip_d_${DateTime.now().microsecondsSinceEpoch}", date: DateTime(2026, 11, 18)));
      case DocsMenuAction.insertChipDropdown:
        _insertInlineChip(DropdownChipPlaceholder.projectStatus(id: "chip_dd_${DateTime.now().microsecondsSinceEpoch}"));
      case DocsMenuAction.insertChipFile:
        _insertInlineChip(FileChipPlaceholder(id: "chip_f_${DateTime.now().microsecondsSinceEpoch}", title: "Project Beta Launch Plan"));
      case DocsMenuAction.insertChipVoting:
        _insertInlineChip(VotingChipPlaceholder(id: "chip_v_${DateTime.now().microsecondsSinceEpoch}"));
      case DocsMenuAction.insertBlockMeetingNotes:
        _insertBuildingBlockNodes(createMeetingNotesBuildingBlock());
      case DocsMenuAction.insertBlockEmailDraft:
        _insertBuildingBlockNodes([createEmailDraftBuildingBlock()]);
      case DocsMenuAction.insertBlockProductRoadmap:
        _insertBuildingBlockNodes([createProductRoadmapBuildingBlock()]);
      case DocsMenuAction.insertBlockDecisionLog:
        _insertBuildingBlockNodes([createDecisionLogBuildingBlock()]);
      case DocsMenuAction.insertLink:
        _openLinkDialog();
      case DocsMenuAction.insertComment:
        _openAddCommentFlow();
      case DocsMenuAction.formatBold:
        _toggleInlineAttribution(boldAttribution);
      case DocsMenuAction.formatItalic:
        _toggleInlineAttribution(italicsAttribution);
      case DocsMenuAction.formatUnderline:
        _toggleInlineAttribution(underlineAttribution);
      case DocsMenuAction.formatStrikethrough:
        _toggleInlineAttribution(strikethroughAttribution);
      case DocsMenuAction.formatSuperscript:
        _toggleInlineAttribution(superscriptAttribution);
      case DocsMenuAction.formatSubscript:
        _toggleInlineAttribution(subscriptAttribution);
      case DocsMenuAction.formatClearFormatting:
        _editor.execute([const ClearDocsFormattingRequest()]);
      case DocsMenuAction.formatHeading1:
        _applyHeadingLevel(1);
      case DocsMenuAction.formatHeading2:
        _applyHeadingLevel(2);
      case DocsMenuAction.formatHeading3:
        _applyHeadingLevel(3);
      case DocsMenuAction.formatNormalText:
        _applyHeadingLevel(0);
      case DocsMenuAction.formatToggleMarkdownMode:
        setState(() => _isMarkdownMode = !_isMarkdownMode);
      case DocsMenuAction.toolsWordCount:
        _openWordCountDialog();
      case DocsMenuAction.toolsToggleMarkdownAutoDetect:
        setState(() => _markdownAutoDetectEnabled = !_markdownAutoDetectEnabled);
      case DocsMenuAction.toolsToolFinder:
        _openToolFinderDialog();
      case DocsMenuAction.helpShortcuts:
        _openToolFinderDialog();
    }
  }

  // ===========================================================================
  // Build
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    final isPageless = _pageSetup.isPageless;
    final zoomFactor = _zoomPercent / 100.0;
    final formatting = _computeFormattingState();
    final indents = _currentParagraphIndents();
    final collapsedHiddenIds = computeCollapsedHiddenNodeIds(_doc, isPageless: isPageless);

    final tabComments = _comments.where((c) => c.tabId == _activeTabId).toList();
    final tabSuggestions = _suggestions.where((s) => s.tabId == _activeTabId).toList();
    final totalOpenComments = _comments.where((c) => !c.isResolved).length;

    final commentCountByTab = <String, int>{};
    for (final c in _comments) {
      if (!c.isResolved) {
        commentCountByTab[c.tabId] = (commentCountByTab[c.tabId] ?? 0) + 1;
      }
    }

    final isDocBlank = _doc.nodeCount == 1 &&
        _doc.first is ParagraphNode &&
        (_doc.first as ParagraphNode).text.isEmpty;

    final hasNonCollapsedSelection = _composer.selection != null && !_composer.selection!.isCollapsed;

    final pageWidthPx = isPageless ? _pageSetup.activePagelessWidth : DocsThemeData.usLetterWidth;
    final marginPx = isPageless ? 32.0 : _pageSetup.marginHorizontalPx;

    final keyboardActions = <SuperEditorKeyboardAction>[
      ...createDocsKeyboardActions(
        DocsShortcutCallbacks(
          onOpenLinkPopover: _openLinkDialog,
          onAddComment: _openAddCommentFlow,
          onOpenFind: () => _openFindBar(showReplace: false),
          onOpenFindAndReplace: () => _openFindBar(showReplace: true),
          onOpenWordCount: _openWordCountDialog,
          onOpenToolFinder: _openToolFinderDialog,
          onToggleNonPrintingChars: () => setState(() => _showNonPrintingChars = !_showNonPrintingChars),
          onInsertFootnote: _insertFootnote,
          onAdjustIndent: _adjustIndent,
          onToggleList: _toggleList,
          onToggleChecklist: _toggleChecklist,
          onApplyHeadingLevel: _applyHeadingLevel,
          onAlign: _applyAlign,
          onAdjustFontSize: (delta) {
            final next = (formatting.fontSizePt + delta).clamp(6, 96);
            _applyReplacingAttribution<FontSizeAttribution>(FontSizeAttribution(DocsThemeData.ptToPx(next.toDouble())));
          },
          onUndo: () => _editor.undo(),
          onRedo: () => _editor.redo(),
          isSuggestingMode: () => _editingMode == DocsEditingMode.suggesting,
          onSuggestDelete: _handleSuggestModeDelete,
          isAtMenuOpen: () => _atMenuOpen,
          onAtMenuMoveSelection: _moveAtMenuSelection,
          onAtMenuConfirm: _confirmAtMenuSelection,
          onAtMenuDismiss: _dismissAtMenu,
        ),
      ),
      ...defaultKeyboardActions,
    ];

    final componentBuilders = <ComponentBuilder>[
      DocsParagraphComponentBuilder(
        isPageless: isPageless,
        showLineNumbers: _showLineNumbers,
        showNonPrintingChars: _showNonPrintingChars,
        collapsedHiddenNodeIds: collapsedHiddenIds,
        activeCaretNodeId: _composer.selection?.extent.nodeId,
        onToggleHeadingCollapse: (nodeId) {
          final node = _doc.getNodeById(nodeId);
          if (node == null) {
            return;
          }
          final cur = node.metadata[DocsNodeMetadata.collapsedHeading] == true;
          final nextCollapsed = !cur;
          _editor.execute([
            UpdateParagraphMetadataRequest(
              nodeId: nodeId,
              updates: {DocsNodeMetadata.collapsedHeading: nextCollapsed},
            ),
          ]);
          if (nextCollapsed && _composer.selection != null) {
            final newlyHidden = computeCollapsedHiddenNodeIds(_doc, isPageless: isPageless);
            final sel = _composer.selection!;
            if (newlyHidden.contains(sel.base.nodeId) || newlyHidden.contains(sel.extent.nodeId)) {
              _editor.execute([
                ChangeSelectionRequest(
                  DocumentSelection.collapsed(
                    position: DocumentPosition(nodeId: nodeId, nodePosition: node.endPosition),
                  ),
                  SelectionChangeType.placeCaret,
                  SelectionReason.userInteraction,
                ),
              ]);
            }
          }
        },
        onTapEmptyLineAtTrigger: (_) => setState(() => _atMenuOpen = true),
      ),
      DocsListItemComponentBuilder(
        collapsedHiddenNodeIds: collapsedHiddenIds,
      ),
      DocsTaskComponentBuilder(
        editor: _editor,
        collapsedHiddenNodeIds: collapsedHiddenIds,
      ),
      DocsCodeBlockComponentBuilder(
        editor: _editor,
        collapsedHiddenNodeIds: collapsedHiddenIds,
      ),
      DocsImageComponentBuilder(
        editor: _editor,
        selectedImageNodeId: _selectedImageNodeId,
        collapsedHiddenNodeIds: collapsedHiddenIds,
        onSelectImage: (nodeId) => setState(() {
          _selectedImageNodeId = nodeId;
          _selectedTableNodeId = null;
        }),
        onOpenImageOptions: (nodeId) => setState(() {
          _selectedImageNodeId = nodeId;
          _rightSidebar = DocsRightSidebarKind.imageOptions;
        }),
      ),
      DocsTableComponentBuilder(
        editor: _editor,
        selectedTableNodeId: _selectedTableNodeId,
        isTablePropertiesOpen: _rightSidebar == DocsRightSidebarKind.tableProperties,
        collapsedHiddenNodeIds: collapsedHiddenIds,
        onSelectTable: (nodeId) {
          _editor.execute([const ClearSelectionRequest()]);
          setState(() {
            _selectedTableNodeId = nodeId;
            _selectedImageNodeId = null;
          });
        },
        onOpenTableProperties: (nodeId) {
          _editor.execute([const ClearSelectionRequest()]);
          setState(() {
            _selectedTableNodeId = nodeId;
            _selectedImageNodeId = null;
            _rightSidebar = DocsRightSidebarKind.tableProperties;
          });
        },
        onSmartChipTap: _handleSmartChipTap,
      ),
      DocsBreakComponentBuilder(
        isPageless: isPageless,
        showNonPrintingChars: _showNonPrintingChars,
      ),
      DocsTocComponentBuilder(
        onJumpToHeading: _jumpToNode,
        onRefreshToc: () => setState(() {}),
      ),
      ...defaultComponentBuilders,
    ];

    final stylesheet = createDocsStylesheet(
      activeCommentThreadId: _activeCommentId,
      hiddenNodeIds: collapsedHiddenIds,
      onSmartChipTap: _handleSmartChipTap,
      showNonPrintingCharacters: _showNonPrintingChars,
      isPageless: isPageless,
    );

    final selectedTableNode = _selectedTableNodeId != null && _doc.getNodeById(_selectedTableNodeId!) is DocsTableNode
        ? _doc.getNodeById(_selectedTableNodeId!)! as DocsTableNode
        : null;
    final selectedImageNode = _selectedImageNodeId != null && _doc.getNodeById(_selectedImageNodeId!) is DocsImageNode
        ? _doc.getNodeById(_selectedImageNodeId!)! as DocsImageNode
        : null;

    return Scaffold(
      backgroundColor: isPageless
          ? DocsThemeData.canvasPagelessBackground
          : DocsThemeData.canvasPagedBackground,
      body: Column(
        children: [
          // 1. 64px M3 Header Bar (collapsible via Hide Menus `^`)
          if (widget.showHeaderBar && !_menusHidden)
            DocsHeaderBar(
              title: _documentTitle,
              isPageless: isPageless,
              isStarred: _isStarred,
              isMarkdownMode: _isMarkdownMode,
              markdownAutoDetectEnabled: _markdownAutoDetectEnabled,
              showRuler: _showRuler,
              showNonPrintingChars: _showNonPrintingChars,
              showLineNumbers: _showLineNumbers,
              minimizeComments: _minimizeComments,
              editingMode: _editingMode,
              commentsSidebarOpen: _rightSidebar == DocsRightSidebarKind.comments,
              unresolvedCommentCount: totalOpenComments,
              onTitleChanged: (t) => setState(() => _documentTitle = t),
              onToggleStar: () => setState(() => _isStarred = !_isStarred),
              onToggleMarkdownMode: () => setState(() => _isMarkdownMode = !_isMarkdownMode),
              onToggleCommentsSidebar: () => setState(() {
                _rightSidebar = _rightSidebar == DocsRightSidebarKind.comments
                    ? DocsRightSidebarKind.none
                    : DocsRightSidebarKind.comments;
              }),
              onOpenShareDialog: () {
                unawaited(
                  showDialog<void>(
                    context: context,
                    builder: (_) => DocsShareDialog(documentTitle: _documentTitle),
                  ),
                );
              },
              onMenuAction: _handleMenuAction,
              leadingLogoOverride: widget.leadingLogoOverride,
            ),

          // 2. Canonical `#F3F6FC` M3 Pill Formatting Toolbar
          if (widget.showToolbar)
            DocsFormattingToolbar(
              formatting: formatting,
              isPageless: isPageless,
              editingMode: _editingMode,
              zoomPercent: _zoomPercent,
              menusHidden: _menusHidden,
              paintFormatActive: _paintFormatActive,
              onOpenToolFinder: _openToolFinderDialog,
              onUndo: () => _editor.undo(),
              onRedo: () => _editor.redo(),
              onPrint: () => _handleMenuAction(DocsMenuAction.printPreview),
              onTogglePaintFormat: _togglePaintFormat,
              onZoomChanged: (z) => setState(() => _zoomPercent = z),
              onApplyBlockStyle: _applyBlockStyleLabel,
              onFontFamilyChanged: (family) =>
                  _applyReplacingAttribution<FontFamilyAttribution>(FontFamilyAttribution(family)),
              onFontSizeChanged: (pt) => _applyReplacingAttribution<FontSizeAttribution>(
                FontSizeAttribution(DocsThemeData.ptToPx(pt.toDouble())),
              ),
              onToggleBold: () => _toggleInlineAttribution(boldAttribution),
              onToggleItalic: () => _toggleInlineAttribution(italicsAttribution),
              onToggleUnderline: () => _toggleInlineAttribution(underlineAttribution),
              onTextColorChanged: (color) => _applyReplacingAttribution<ColorAttribution>(
                color == null ? null : ColorAttribution(color),
              ),
              onHighlightColorChanged: (color) => _applyReplacingAttribution<BackgroundColorAttribution>(
                color == null ? null : BackgroundColorAttribution(color),
              ),
              onInsertLink: _openLinkDialog,
              onAddComment: _openAddCommentFlow,
              onInsertImage: _insertSampleImage,
              onAlignChanged: _applyAlign,
              onLineSpacingChanged: _applyLineSpacing,
              onToggleChecklist: _toggleChecklist,
              onToggleList: _toggleList,
              onAdjustIndent: _adjustIndent,
              onClearFormatting: () {
                _editor.execute([const ClearDocsFormattingRequest()]);
                _editorFocusNode.requestFocus();
                setState(() {});
              },
              onEditingModeChanged: (m) {
                setState(() => _editingMode = m);
                if (m != DocsEditingMode.viewing) {
                  _editorFocusNode.requestFocus();
                }
              },
              onToggleHideMenus: () => setState(() => _menusHidden = !_menusHidden),
            ),

          // 3. Interactive 22px Horizontal Ruler
          // 4. Main Workspace Body
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Left Document Tabs & Outline Sidebar (`248px`)
                if (_showLeftSidebar)
                  DocsLeftSidebar(
                    tabs: _tabs,
                    activeTabId: _activeTabId,
                    activeOutlineNodeId: _activeOutlineNodeId(),
                    commentCountByTab: commentCountByTab,
                    onCollapse: () => setState(() => _showLeftSidebar = false),
                    onSelectTab: _selectTab,
                    onToggleTabExpanded: (id) => setState(() {
                      final tab = _tabs.firstWhere((t) => t.id == id);
                      tab.isExpanded = !tab.isExpanded;
                    }),
                    onAddTab: _addTab,
                    onRenameTab: (id, title) => setState(() {
                      _tabs.firstWhere((t) => t.id == id).title = title;
                    }),
                    onChangeTabEmoji: (id, emoji) => setState(() {
                      _tabs.firstWhere((t) => t.id == id).emoji = emoji;
                    }),
                    onDuplicateTab: _duplicateTab,
                    onDeleteTab: _deleteTab,
                    onSelectOutlineNode: _jumpToNode,
                  ),

                // Optional 22px Vertical Ruler in Paged mode (`S10`)
                if (_showRuler && !isPageless)
                  DocsVerticalRuler(
                    marginTopPx: widget.sheetPaddingOverride != null
                        ? DocsThemeData.rulerThickness + widget.sheetPaddingOverride!.top
                        : DocsThemeData.rulerThickness + 18 + _pageSetup.marginVerticalPx,
                  ),

                // Central Document Canvas + Aligned Horizontal Ruler + Floating Overlays
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final desiredSheetWidth = widget.sheetWidthOverride ?? (pageWidthPx * zoomFactor);
                      final canShowMarginComments = _rightSidebar == DocsRightSidebarKind.none &&
                          constraints.maxWidth >= (desiredSheetWidth + 290);
                      final openTabComments = tabComments.where((c) => !c.isResolved).toList()
                        ..sort((a, b) => _nodeOrderIndex(a.anchorNodeId).compareTo(_nodeOrderIndex(b.anchorNodeId)));
                      final openTabSuggestions = tabSuggestions.where((s) => !s.isResolved).toList()
                        ..sort((a, b) => _nodeOrderIndex(a.nodeId).compareTo(_nodeOrderIndex(b.nodeId)));
                      final hasMarginSlot = openTabComments.isNotEmpty ||
                          openTabSuggestions.isNotEmpty ||
                          _draftCommentState != null ||
                          tabComments.isNotEmpty ||
                          tabSuggestions.isNotEmpty;
                      final showMarginComments = canShowMarginComments && hasMarginSlot;
                      final effectiveSheetWidth = widget.sheetWidthOverride ??
                          (pageWidthPx * zoomFactor)
                              .clamp(320.0, math.max(320.0, constraints.maxWidth - (showMarginComments ? 310 : 32)))
                              .toDouble();
                      var draftInsertIndex = openTabComments.length;
                      if (_draftCommentState != null) {
                        final draftOrder = _nodeOrderIndex(_draftCommentState!.anchorNodeId);
                        draftInsertIndex = openTabComments.indexWhere(
                          (c) => _nodeOrderIndex(c.anchorNodeId) > draftOrder,
                        );
                        if (draftInsertIndex < 0) {
                          draftInsertIndex = openTabComments.length;
                        }
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 3. Interactive 22px Horizontal Ruler (`S02`, `S10`) aligned directly above page sheet
                          if (_showRuler)
                            DocsHorizontalRuler(
                              pageWidthPx: effectiveSheetWidth / zoomFactor,
                              marginHorizontalPx: (widget.sheetPaddingOverride?.left ?? marginPx) / zoomFactor,
                              marginRightPx: (widget.sheetPaddingOverride?.right ?? marginPx) / zoomFactor,
                              firstLineIndentPx: indents.firstLine,
                              leftIndentPx: indents.left,
                              rightIndentPx: indents.right,
                              zoomFactor: zoomFactor,
                              rightInsetPx: showMarginComments ? (_minimizeComments ? 66 : 290) : 0,
                              onFirstLineIndentChanged: (px) => _editor.execute([
                                UpdateParagraphMetadataRequest(updates: {DocsNodeMetadata.firstLineIndentPx: px}),
                              ]),
                              onLeftIndentChanged: (px) => _editor.execute([
                                UpdateParagraphMetadataRequest(updates: {DocsNodeMetadata.leftIndentPx: px}),
                              ]),
                              onRightIndentChanged: (px) => _editor.execute([
                                UpdateParagraphMetadataRequest(updates: {DocsNodeMetadata.rightIndentPx: px}),
                              ]),
                              onActiveGuideXChanged: (x) {
                                if (_activeRulerGuideX != x) {
                                  setState(() => _activeRulerGuideX = x);
                                }
                              },
                              onDragEnded: _editorFocusNode.requestFocus,
                            ),

                          Expanded(
                            child: Stack(
                              key: _canvasStackKey,
                              children: [
                                // Scrollable Canvas
                                Positioned.fill(
                                  child: SingleChildScrollView(
                                    controller: _canvasScrollController,
                                    padding: EdgeInsets.only(
                                      top: isPageless ? 0 : (widget.sheetPaddingOverride != null ? 0 : 18),
                                      bottom: widget.sheetPaddingOverride != null ? 0 : 64,
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        // Optional Pageless Cover Image (`S03`, `S14`)
                                        if (isPageless && _activeTab.coverImageVariant != null)
                                          _buildPagelessCoverBanner(),

                                        Center(
                                          child: Padding(
                                            padding: widget.sheetPaddingOverride != null
                                                ? EdgeInsets.zero
                                                : EdgeInsets.symmetric(
                                                    horizontal: isPageless ? 24 : 16,
                                                    vertical: isPageless ? 20 : 0,
                                                  ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                // Document Sheet (Paged US Letter OR Pageless fluid column)
                                                KeyedSubtree(
                                                  key: _sheetKey,
                                                  child: _buildDocumentSheet(
                                                    isPageless: isPageless,
                                                    sheetWidth: effectiveSheetWidth,
                                                    marginPx: marginPx,
                                                    isDocBlank: isDocBlank,
                                                    stylesheet: stylesheet,
                                                    componentBuilders: componentBuilders,
                                                    keyboardActions: keyboardActions,
                                                  ),
                                                ),

                                                // Inline Margin Comments & Draft Composer (`S01`, `S02`, `C04`)
                                                if (showMarginComments) ...[
                                                  const SizedBox(width: 14),
                                                  DocsMarginCommentsColumn(
                                                    comments: openTabComments,
                                                    suggestions: openTabSuggestions,
                                                    activeCommentId: _activeCommentId,
                                                    minimized: _minimizeComments,
                                                    draftInsertIndex: draftInsertIndex,
                                                    reserveEmptyWidth: hasMarginSlot,
                                                    draftComposer: _draftCommentState == null
                                                        ? null
                                                        : DocsDraftCommentCard(
                                                            quotedText: _draftCommentState!.quotedText,
                                                            onSubmit: _commitDraftComment,
                                                            onCancel: _cancelDraftComment,
                                                          ),
                                                    onSelectComment: (id) => setState(() => _activeCommentId = id),
                                                    onResolveComment: _toggleResolveComment,
                                                    onReplyComment: (id, body) {
                                                      setState(() {
                                                        _comments.firstWhere((c) => c.id == id).replies.add(
                                                              DocsCommentReply(
                                                                id: "rep_${DateTime.now().microsecondsSinceEpoch}",
                                                                authorName: "Amanda Hayes",
                                                                authorInitials: "AH",
                                                                avatarColor: DocsThemeData.primaryBlue,
                                                                timestamp: "Just now",
                                                                body: body,
                                                              ),
                                                            );
                                                      });
                                                    },
                                                    onToggleReaction: (id, emoji) {
                                                      setState(() {
                                                        final map =
                                                            _comments.firstWhere((c) => c.id == id).emojiReactions;
                                                        map[emoji] = (map[emoji] ?? 0) + 1;
                                                      });
                                                    },
                                                    onResolveSuggestion: _resolveSuggestion,
                                                    onExpandMinimized: () => setState(() => _minimizeComments = false),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                // Floating Right-Edge Selection Action Pill (`S05`)
                                if (hasNonCollapsedSelection &&
                                    canShowMarginComments &&
                                    _draftCommentState == null &&
                                    _linkPopoverState == null &&
                                    _activeLinkPreview == null &&
                                    !_atMenuOpen)
                                  _buildFloatingSelectionPillPositioned(
                                    stackWidth: constraints.maxWidth,
                                    stackHeight: math.max(
                                      160.0,
                                      constraints.maxHeight - (_showRuler ? DocsThemeData.rulerThickness : 0.0),
                                    ),
                                  ),

                                // Floating collapsed left sidebar button (`S02`)
                                if (!_showLeftSidebar && widget.showCollapsedSidebarButton)
                                  Positioned(
                                    top: 14,
                                    left: 14,
                                    child: DocsCollapsedSidebarButton(
                                      onExpand: () => setState(() => _showLeftSidebar = true),
                                    ),
                                  ),

                          // Floating `@` Search Menu Popover anchored directly beneath the `@` caret (`S08`, `C02`)
                          if (_atMenuOpen)
                            _buildAnchoredAtMenuPositioned(
                              stackWidth: constraints.maxWidth,
                              stackHeight: math.max(
                                160.0,
                                constraints.maxHeight - (_showRuler ? DocsThemeData.rulerThickness : 0.0),
                              ),
                            ),

                          // Anchored Dropdown Smart Chip Popover (`S09`) — no dark modal scrim
                          if (_activeDropdownChip != null) ...[
                            Positioned.fill(
                              child: GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onTap: () => setState(() {
                                  _activeDropdownChip = null;
                                  _activeDropdownGlobalPos = null;
                                }),
                              ),
                            ),
                            _buildAnchoredDropdownPopoverPositioned(
                              chip: _activeDropdownChip!,
                              stackWidth: constraints.maxWidth,
                              stackHeight: math.max(
                                160.0,
                                constraints.maxHeight - (_showRuler ? DocsThemeData.rulerThickness : 0.0),
                              ),
                            ),
                          ],

                          // Anchored Insert / Edit Link Popover (`⌘K`, `S12`) — no dark modal scrim
                          if (_linkPopoverState != null) ...[
                            Positioned.fill(
                              child: GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onTap: () {
                                  setState(() => _linkPopoverState = null);
                                  _editorFocusNode.requestFocus();
                                },
                              ),
                            ),
                            _buildAnchoredLinkPopoverPositioned(
                              state: _linkPopoverState!,
                              stackWidth: constraints.maxWidth,
                              stackHeight: math.max(
                                160.0,
                                constraints.maxHeight - (_showRuler ? DocsThemeData.rulerThickness : 0.0),
                              ),
                            ),
                          ],

                          // Anchored Link Preview Card (`S12`) — opens on clicking any hyperlink
                          if (_activeLinkPreview != null) ...[
                            Positioned.fill(
                              child: GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onTap: () {
                                  setState(() => _activeLinkPreview = null);
                                  _editorFocusNode.requestFocus();
                                },
                              ),
                            ),
                            _buildAnchoredLinkPreviewPositioned(
                              preview: _activeLinkPreview!,
                              stackWidth: constraints.maxWidth,
                              stackHeight: math.max(
                                160.0,
                                constraints.maxHeight - (_showRuler ? DocsThemeData.rulerThickness : 0.0),
                              ),
                            ),
                          ],

                          // Floating Find & Replace Bar (`⌘F` / `⌘⇧H`)
                          if (_findOpen)
                            Positioned(
                              top: 12,
                              right: 16,
                              child: DocsFindReplaceCard(
                                key: const Key("docs_find_replace_card"),
                                query: _findQuery,
                                showReplace: _findShowReplace,
                                matchCase: _findMatchCase,
                                matchCount: _findMatches.length,
                                activeMatchIndex: _activeFindIndex,
                                onQueryChanged: (q) => setState(() {
                                  _findQuery = q;
                                  _activeFindIndex = 0;
                                  _recomputeFindMatches();
                                }),
                                onToggleReplace: () => setState(() => _findShowReplace = !_findShowReplace),
                                onToggleMatchCase: () => setState(() {
                                  _findMatchCase = !_findMatchCase;
                                  _recomputeFindMatches();
                                }),
                                onPrevious: () {
                                  if (_findMatches.isEmpty) {
                                    return;
                                  }
                                  setState(() {
                                    _activeFindIndex =
                                        (_activeFindIndex - 1 + _findMatches.length) % _findMatches.length;
                                  });
                                  _selectFindMatch(_findMatches[_activeFindIndex]);
                                },
                                onNext: () {
                                  if (_findMatches.isEmpty) {
                                    return;
                                  }
                                  setState(() {
                                    _activeFindIndex = (_activeFindIndex + 1) % _findMatches.length;
                                  });
                                  _selectFindMatch(_findMatches[_activeFindIndex]);
                                },
                                onReplaceOne: (replacement) {
                                  if (_findMatches.isEmpty) {
                                    return;
                                  }
                                  final m = _findMatches[_activeFindIndex];
                                  _editor.execute([
                                    ReplaceTextOccurrencesRequest(
                                      query: _findQuery,
                                      replacement: replacement,
                                      matchCase: _findMatchCase,
                                      replaceAll: false,
                                      targetNodeId: m.nodeId,
                                      targetOffset: m.start,
                                    ),
                                  ]);
                                  setState(_recomputeFindMatches);
                                },
                                onReplaceAll: (replacement) {
                                  _editor.execute([
                                    ReplaceTextOccurrencesRequest(
                                      query: _findQuery,
                                      replacement: replacement,
                                      matchCase: _findMatchCase,
                                      replaceAll: true,
                                    ),
                                  ]);
                                  setState(_recomputeFindMatches);
                                },
                                onClose: _closeFindBar,
                              ),
                            ),

                          // Optional Live Word Count Floating Pill (bottom-left)
                          if (_showLiveWordCount)
                            Positioned(
                              left: 16,
                              bottom: 16,
                              child: Material(
                                color: Colors.white,
                                elevation: 3,
                                borderRadius: BorderRadius.circular(18),
                                child: InkWell(
                                  onTap: _openWordCountDialog,
                                  borderRadius: BorderRadius.circular(18),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: DocsThemeData.pageSheetBorder),
                                    ),
                                    child: Text(
                                      "${_computeWordStats().words} words",
                                      style: const TextStyle(
                                        fontFamily: DocsThemeData.uiFontFamily,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                        color: DocsThemeData.chromeTitleInk,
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
                );
                    },
                  ),
                ),

                // 5. Docked Right Sidebars (`Comments`, `Table properties`, `Image options`)
                if (_rightSidebar == DocsRightSidebarKind.comments)
                  DocsCommentsSidebar(
                    comments: _comments,
                    suggestions: _suggestions,
                    activeTabId: _activeTabId,
                    activeCommentId: _activeCommentId,
                    onClose: () => setState(() => _rightSidebar = DocsRightSidebarKind.none),
                    onSelectComment: (id) => setState(() => _activeCommentId = id),
                    onCreateComment: (body) => _openAddCommentFlow(prefilledBody: body),
                    onToggleResolveComment: _toggleResolveComment,
                    onReplyComment: (id, body) {
                      setState(() {
                        _comments.firstWhere((c) => c.id == id).replies.add(
                              DocsCommentReply(
                                id: "rep_${DateTime.now().microsecondsSinceEpoch}",
                                authorName: "Amanda Hayes",
                                authorInitials: "AH",
                                avatarColor: DocsThemeData.primaryBlue,
                                timestamp: "Just now",
                                body: body,
                              ),
                            );
                      });
                    },
                    onToggleReaction: (id, emoji) {
                      setState(() {
                        final map = _comments.firstWhere((c) => c.id == id).emojiReactions;
                        map[emoji] = (map[emoji] ?? 0) + 1;
                      });
                    },
                    onResolveSuggestion: _resolveSuggestion,
                  )
                else if (_rightSidebar == DocsRightSidebarKind.tableProperties && selectedTableNode != null)
                  DocsTablePropertiesSidebar(
                    tableNode: selectedTableNode,
                    onUpdateTable: (updated) => _editor.execute([ReplaceDocsTableRequest(updatedTable: updated)]),
                    onClose: () => setState(() => _rightSidebar = DocsRightSidebarKind.none),
                  )
                else if (_rightSidebar == DocsRightSidebarKind.imageOptions && selectedImageNode != null)
                  DocsImageOptionsSidebar(
                    imageNode: selectedImageNode,
                    onUpdateImage: (updated) => _editor.execute([UpdateDocsImageRequest(updatedImage: updated)]),
                    onClose: () => setState(() => _rightSidebar = DocsRightSidebarKind.none),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPagelessCoverBanner() {
    final variant = _activeTab.coverImageVariant!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
      child: MouseRegion(
        onEnter: (_) => setState(() => _coverImageHovered = true),
        onExit: (_) => setState(() => _coverImageHovered = false),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            key: const Key("docs_pageless_cover_image"),
            height: 186,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DocsEditorialArtwork(
                  variant: variant,
                  title: _activeTab.coverImageTitle,
                ),
                if (_coverImageHovered)
                  Positioned(
                    right: 20,
                    bottom: 14,
                    child: Row(
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () {
                            final curIdx = _coverVariants.indexOf(variant);
                            setState(() {
                              _activeTab.coverImageVariant =
                                  _coverVariants[(curIdx + 1) % _coverVariants.length];
                            });
                          },
                          icon: const Icon(Icons.photo_library_outlined, size: 15),
                          label: const Text("Change image", style: TextStyle(fontSize: 12)),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white.withValues(alpha: 0.92),
                            foregroundColor: DocsThemeData.chromeTitleInk,
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonalIcon(
                          onPressed: () => setState(() => _activeTab.coverImageVariant = null),
                          icon: const Icon(Icons.delete_outline, size: 15),
                          label: const Text("Delete", style: TextStyle(fontSize: 12)),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white.withValues(alpha: 0.92),
                            foregroundColor: const Color(0xFFC5221F),
                          ),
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
  }

  Positioned _buildAnchoredAtMenuPositioned({
    required double stackWidth,
    required double stackHeight,
  }) {
    final placement = _computeAtMenuPlacement(stackWidth, stackHeight);
    return Positioned(
      top: placement.top,
      left: placement.left,
      child: DocsAtSearchMenuCard(
        key: const Key("docs_at_search_menu"),
        query: _atMenuQuery,
        highlightedIndex: _atMenuSelectedIndex,
        onHighlightedIndexChanged: (i) => setState(() => _atMenuSelectedIndex = i),
        maxHeight: placement.maxHeight,
        onSelectItem: _handleAtMenuSelection,
        onDismiss: _dismissAtMenu,
      ),
    );
  }

  Positioned _buildAnchoredDropdownPopoverPositioned({
    required DropdownChipPlaceholder chip,
    required double stackWidth,
    required double stackHeight,
  }) {
    final pos = _computeDropdownPopoverOffset(stackWidth, stackHeight);
    return Positioned(
      top: pos.dy,
      left: pos.dx,
      child: DocsDropdownChipPopover(
        chip: chip,
        onSelectIndex: (idx) {
          _editor.execute([
            UpdateSmartChipRequest(
              chipId: chip.id,
              updatedChip: chip.copyWith(selectedIndex: idx),
            ),
          ]);
          setState(() {
            _activeDropdownChip = null;
            _activeDropdownGlobalPos = null;
          });
          _editorFocusNode.requestFocus();
        },
      ),
    );
  }

  Positioned _buildAnchoredLinkPopoverPositioned({
    required ({
      String initialText,
      String initialUrl,
      bool showTextField,
      Offset anchorGlobal,
      DocumentSelection? targetSelection,
    }) state,
    required double stackWidth,
    required double stackHeight,
  }) {
    const popoverWidth = 336.0;
    const margin = 12.0;
    final chromeHeight = state.showTextField ? 138.0 : 94.0;
    final stackBox = _canvasStackKey.currentContext?.findRenderObject() as RenderBox?;
    var left = math.max(margin, (stackWidth - popoverWidth) / 2);
    var top = 72.0;
    var maxSuggestionsHeight = 204.0;

    if (stackBox != null) {
      final local = stackBox.globalToLocal(state.anchorGlobal);
      left = local.dx.clamp(margin, math.max(margin, stackWidth - popoverWidth - margin)).toDouble();
      final availableBelow = stackHeight - local.dy - margin;
      if (availableBelow >= chromeHeight + 76.0) {
        top = local.dy.clamp(margin, math.max(margin, stackHeight - chromeHeight - margin)).toDouble();
        maxSuggestionsHeight = math.min(204.0, math.max(76.0, availableBelow - chromeHeight));
      } else {
        final estTotal = chromeHeight + 136.0;
        top = math.max(margin, local.dy - estTotal - 26.0);
        maxSuggestionsHeight = math.min(180.0, math.max(76.0, stackHeight - top - margin - chromeHeight));
      }
    }

    return Positioned(
      top: top,
      left: left,
      child: DocsLinkPopoverCard(
        key: const Key("docs_link_popover_card"),
        initialText: state.initialText,
        initialUrl: state.initialUrl,
        showTextField: state.showTextField,
        maxSuggestionsHeight: maxSuggestionsHeight,
        suggestions: _buildLinkSuggestions(),
        onApply: _applyLinkFromPopover,
        onDismiss: () {
          setState(() => _linkPopoverState = null);
          _editorFocusNode.requestFocus();
        },
      ),
    );
  }

  Positioned _buildAnchoredLinkPreviewPositioned({
    required ({
      String nodeId,
      int spanStart,
      int spanEnd,
      String linkText,
      String url,
      Offset anchorGlobal,
    }) preview,
    required double stackWidth,
    required double stackHeight,
  }) {
    final meta = _inferChipMetaForUrl(preview.url, preview.linkText);
    const estWidth = 368.0;
    final estHeight = meta != null ? 92.0 : 48.0;
    const margin = 12.0;
    final stackBox = _canvasStackKey.currentContext?.findRenderObject() as RenderBox?;
    var left = math.max(margin, (stackWidth - estWidth) / 2);
    var top = 84.0;

    if (stackBox != null) {
      final local = stackBox.globalToLocal(preview.anchorGlobal);
      left = local.dx.clamp(margin, math.max(margin, stackWidth - estWidth - margin)).toDouble();
      top = (local.dy + estHeight <= stackHeight - margin)
          ? local.dy.clamp(margin, math.max(margin, stackHeight - estHeight - margin)).toDouble()
          : math.max(margin, local.dy - estHeight - 28.0);
    }

    return Positioned(
      top: top,
      left: left,
      child: DocsLinkPreviewCard(
        key: const Key("docs_link_preview_card"),
        url: preview.url,
        chipTitle: meta?.title,
        chipKind: meta?.kind ?? FileChipKind.doc,
        onEdit: () {
          final sel = DocumentSelection(
            base: DocumentPosition(nodeId: preview.nodeId, nodePosition: TextNodePosition(offset: preview.spanStart)),
            extent: DocumentPosition(nodeId: preview.nodeId, nodePosition: TextNodePosition(offset: preview.spanEnd)),
          );
          _openLinkDialog(
            explicitSelection: sel,
            explicitInitialText: preview.linkText,
            explicitInitialUrl: preview.url,
            explicitShowTextField: true,
            explicitAnchorGlobal: preview.anchorGlobal,
          );
        },
        onRemove: _removeActiveLink,
        onReplaceWithChip: meta != null ? _replaceActiveLinkWithChip : null,
        onDismiss: () {
          setState(() => _activeLinkPreview = null);
          _editorFocusNode.requestFocus();
        },
      ),
    );
  }

  Positioned _buildFloatingSelectionPillPositioned({
    required double stackWidth,
    required double stackHeight,
  }) {
    const pillHeight = 112.0;
    const margin = 10.0;
    final stackBox = _canvasStackKey.currentContext?.findRenderObject() as RenderBox?;
    final sheetBox = _sheetKey.currentContext?.findRenderObject() as RenderBox?;

    var right = 16.0;
    var top = 72.0;

    if (stackBox != null) {
      if (sheetBox != null) {
        final sheetRightInStack = stackBox
            .globalToLocal(sheetBox.localToGlobal(Offset(sheetBox.size.width, 0)))
            .dx;
        // Straddle the right border of the white page sheet just like Google Docs (`S05`),
        // leaving generous clearance before the right-margin comment column.
        right = (stackWidth - (sheetRightInStack + 6.0))
            .clamp(8.0, math.max(8.0, stackWidth - 48.0))
            .toDouble();
      }

      final sel = _composer.selection;
      final docLayout = _documentLayoutKey.currentState as DocumentLayout?;
      final docRenderObj = _documentLayoutKey.currentContext?.findRenderObject();
      final RenderBox? docBox = switch (docRenderObj) {
        final RenderBox box => box,
        final RenderSliverSingleBoxAdapter sliver => sliver.child,
        _ => null,
      };
      if (sel != null && docLayout != null && docBox != null) {
        final rect = docLayout.getRectForSelection(sel.base, sel.extent);
        if (rect != null) {
          final centerGlobal = docBox.localToGlobal(Offset(rect.right, rect.center.dy));
          final centerLocal = stackBox.globalToLocal(centerGlobal);
          top = (centerLocal.dy - (pillHeight / 2))
              .clamp(margin, math.max(margin, stackHeight - pillHeight - margin))
              .toDouble();
        }
      }
    }

    return Positioned(
      top: top,
      right: right,
      child: DocsSelectionActionPill(
        onAddComment: _openAddCommentFlow,
        onAddEmojiReaction: _addStandaloneEmojiReaction,
        onSuggestEdits: () => setState(() => _editingMode = DocsEditingMode.suggesting),
      ),
    );
  }

  Widget _buildDocumentSheet({
    required bool isPageless,
    required double sheetWidth,
    required double marginPx,
    required bool isDocBlank,
    required Stylesheet stylesheet,
    required List<ComponentBuilder> componentBuilders,
    required List<SuperEditorKeyboardAction> keyboardActions,
  }) {
    final isReadOnly = _editingMode == DocsEditingMode.viewing;
    final hideDocumentCaret = isReadOnly || _draftCommentState != null || _linkPopoverState != null || _findOpen;
    final showFindHighlights = _findOpen && _findMatches.isNotEmpty;

    final editorWidget = SuperEditor(
      key: ValueKey("super_editor_${_activeTab.id}"),
      documentLayoutKey: _documentLayoutKey,
      editor: _editor,
      focusNode: _editorFocusNode,
      gestureMode: DocumentGestureMode.mouse,
      selectionPolicies: const SuperEditorSelectionPolicies(
        clearSelectionWhenEditorLosesFocus: false,
        clearSelectionWhenImeConnectionCloses: false,
        restorePreviousSelectionOnGainFocus: false,
        placeCaretAtEndOfDocumentOnGainFocus: false,
      ),
      stylesheet: stylesheet,
      componentBuilders: componentBuilders,
      keyboardActions: keyboardActions,
      contentTapDelegateFactories: _contentTapDelegateFactories,
      selectionStyle: SelectionStyles(
        selectionColor: showFindHighlights ? Colors.transparent : DocsThemeData.selectionFill,
      ),
      documentUnderlayBuilders: [
        if (showFindHighlights)
          DocsFindHighlightsUnderlayBuilder(
            matches: _findMatches,
            activeIndex: _activeFindIndex,
          ),
      ],
      documentOverlayBuilders: [
        DocsCaretOverlayBuilder(
          caretStyle: CaretStyle(
            color: hideDocumentCaret
                ? Colors.transparent
                : (_editingMode == DocsEditingMode.suggesting
                    ? DocsThemeData.suggestingGreen
                    : DocsThemeData.bodyTextPrimary),
            width: 1.5,
          ),
          displayCaretWithExpandedSelection: false,
        ),
      ],
    );

    final showCollaboratorBadge =
        widget.showCollaboratorBadge ?? (!widget.initialBlankDocument && widget.initialDocument == null);
    final effectivePadding = widget.sheetPaddingOverride ??
        EdgeInsets.fromLTRB(
          marginPx,
          isPageless ? 20 : (_activeTab.headerText.isNotEmpty ? 32 : _pageSetup.marginVerticalPx),
          marginPx,
          isPageless ? 48 : _pageSetup.marginVerticalPx,
        );

    return Container(
      key: Key(isPageless ? "docs_pageless_sheet" : "docs_paged_sheet"),
      width: sheetWidth,
      constraints: BoxConstraints(
        minHeight: widget.sheetMinHeightOverride ?? (isPageless ? 680 : DocsThemeData.usLetterHeight),
      ),
      decoration: isPageless
          ? const BoxDecoration(color: DocsThemeData.canvasPagelessBackground)
          : BoxDecoration(
              color: DocsThemeData.pageSheet,
              border: Border.all(color: DocsThemeData.pageSheetBorder, width: 1),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0D000000),
                  blurRadius: 6,
                  offset: Offset(0, 1),
                ),
              ],
            ),
      child: Stack(
        children: [
          // Optional Paged Watermark (`File > Page setup`)
          if (!isPageless && _pageSetup.watermarkText.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Transform.rotate(
                    angle: -0.45,
                    child: Text(
                      _pageSetup.watermarkText.toUpperCase(),
                      style: TextStyle(
                        fontFamily: DocsThemeData.defaultDocumentFontFamily,
                        fontSize: 64,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 6,
                        color: DocsThemeData.chromeMutedInk.withValues(alpha: 0.11),
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Simulated live collaborator caret badge (`#C5221F` — `S06`) positioned so it never shifts editor layout
          if (showCollaboratorBadge && !isDocBlank)
            Positioned(
              top: effectivePadding.top + 2,
              right: effectivePadding.right,
              child: IgnorePointer(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 2,
                      height: 14,
                      color: DocsThemeData.collaboratorCaretRed,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                      decoration: const BoxDecoration(
                        color: DocsThemeData.collaboratorCaretRed,
                        borderRadius: BorderRadius.only(
                          topRight: Radius.circular(3),
                          bottomRight: Radius.circular(3),
                        ),
                      ),
                      child: const Text(
                        "Lauren Roberts",
                        style: TextStyle(
                          fontFamily: DocsThemeData.uiFontFamily,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          Padding(
            padding: effectivePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Optional Paged Header
                if (!isPageless && _activeTab.headerText.isNotEmpty) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _activeTab.headerText,
                          style: const TextStyle(
                            fontFamily: DocsThemeData.defaultDocumentFontFamily,
                            fontSize: 11,
                            color: DocsThemeData.mutedDateInk,
                          ),
                        ),
                      ),
                      if (_activeTab.showPageNumbers)
                        const Text(
                          "1",
                          style: TextStyle(
                            fontFamily: DocsThemeData.defaultDocumentFontFamily,
                            fontSize: 11,
                            color: DocsThemeData.mutedDateInk,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                ],

                // Main SuperEditor surface (sliver hosted inside shrink-wrapped CustomScrollView)
                IgnorePointer(
                  ignoring: isReadOnly,
                  child: CustomScrollView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    slivers: [editorWidget],
                  ),
                ),

                // Blank Document Quick-Insert Chips (`S04`)
                if (widget.showQuickInsertChips && isDocBlank && !isReadOnly) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    key: const Key("docs_blank_quick_insert_chips"),
                    spacing: 6,
                    runSpacing: 8,
                    children: [
                      _QuickInsertChip(
                        icon: Icons.article_outlined,
                        label: "Meeting notes",
                        onTap: () => _handleMenuAction(DocsMenuAction.insertBlockMeetingNotes),
                      ),
                      _QuickInsertChip(
                        icon: Icons.forward_to_inbox_outlined,
                        label: "Email draft",
                        onTap: () => _handleMenuAction(DocsMenuAction.insertBlockEmailDraft),
                      ),
                      _QuickInsertChip(
                        icon: Icons.view_timeline_outlined,
                        label: "Product roadmap",
                        onTap: () => _handleMenuAction(DocsMenuAction.insertBlockProductRoadmap),
                      ),
                      _QuickInsertChip(
                        icon: Icons.fact_check_outlined,
                        label: "Decision log",
                        onTap: () => _handleMenuAction(DocsMenuAction.insertBlockDecisionLog),
                      ),
                      _QuickInsertChip(
                        icon: Icons.code,
                        label: "Code block",
                        onTap: () => _handleMenuAction(DocsMenuAction.insertCodeBlock),
                      ),
                      _QuickInsertChip(
                        icon: Icons.alternate_email,
                        label: "More",
                        onTap: () => setState(() => _atMenuOpen = true),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Live vertical #3D7DEE alignment guide while dragging ruler indent handles
          if (_activeRulerGuideX != null)
            Positioned(
              key: const Key("docs_ruler_drag_guide"),
              left: (_activeRulerGuideX! - (isPageless ? 0.0 : 1.0)).clamp(0.0, sheetWidth - 2.0),
              top: 0,
              bottom: 0,
              child: IgnorePointer(
                child: Container(
                  width: 1,
                  color: DocsThemeData.rulerIndentBlue.withValues(alpha: 0.78),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickInsertChip extends StatelessWidget {
  const _QuickInsertChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DocsThemeData.quickInsertChipBg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        hoverColor: const Color(0xFFE3EBF6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7.5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14.5, color: DocsThemeData.chromeTitleInk),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: DocsThemeData.uiFontFamily,
                  fontFamilyFallback: DocsThemeData.uiFontFallback,
                  fontSize: 12.5,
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

class _DocsSmartChipTapDelegate extends ContentTapDelegate {
  _DocsSmartChipTapDelegate({
    required this.getDocument,
    required this.onSmartChipTap,
    required this.onLinkTap,
  });

  final Document Function() getDocument;
  final void Function(DocsSmartChipPlaceholder chip, Offset globalPos) onSmartChipTap;
  final void Function(
    String nodeId,
    int spanStart,
    int spanEnd,
    String linkText,
    String url,
    Offset anchorGlobal,
  ) onLinkTap;

  @override
  MouseCursor? mouseCursorForContentHover(DocumentPosition hoverPosition) {
    final node = getDocument().getNodeById(hoverPosition.nodeId);
    if (node is! TextNode || hoverPosition.nodePosition is! TextNodePosition) {
      return null;
    }
    final offset = (hoverPosition.nodePosition as TextNodePosition).offset;
    final placeholder =
        node.text.placeholders[offset] ?? (offset > 0 ? node.text.placeholders[offset - 1] : null);
    if (placeholder is DocsSmartChipPlaceholder) {
      return SystemMouseCursors.click;
    }
    if (offset >= 0 &&
        offset < node.text.length &&
        node.text.getAllAttributionsAt(offset).whereType<LinkAttribution>().isNotEmpty) {
      return SystemMouseCursors.click;
    }
    return null;
  }

  @override
  TapHandlingInstruction onTap(DocumentTapDetails details) {
    final pos = details.documentLayout.getDocumentPositionNearestToOffset(details.layoutOffset);
    if (pos == null) {
      return TapHandlingInstruction.continueHandling;
    }
    final node = getDocument().getNodeById(pos.nodeId);
    if (node is! TextNode || pos.nodePosition is! TextNodePosition) {
      return TapHandlingInstruction.continueHandling;
    }
    final offset = (pos.nodePosition as TextNodePosition).offset;
    for (final candidateOffset in [offset, offset - 1]) {
      if (candidateOffset < 0 || candidateOffset >= node.text.length) {
        continue;
      }
      final placeholder = node.text.placeholders[candidateOffset];
      if (placeholder is! DocsSmartChipPlaceholder) {
        continue;
      }
      final chipRect = details.documentLayout.getRectForSelection(
        DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: candidateOffset)),
        DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: candidateOffset + 1)),
      );
      if (chipRect == null || !chipRect.inflate(3.0).contains(details.layoutOffset)) {
        continue;
      }
      final anchorGlobal = details.globalOffset +
          Offset(
            chipRect.left - details.layoutOffset.dx + 28.0,
            chipRect.bottom - details.layoutOffset.dy - 10.0,
          );
      onSmartChipTap(placeholder, anchorGlobal);
      return TapHandlingInstruction.halt;
    }

    for (final candidateOffset in [offset, offset - 1]) {
      if (candidateOffset < 0 || candidateOffset >= node.text.length) {
        continue;
      }
      final linkAttr = node.text.getAllAttributionsAt(candidateOffset).whereType<LinkAttribution>().firstOrNull;
      if (linkAttr == null) {
        continue;
      }
      var spanStart = candidateOffset;
      while (spanStart > 0 && node.text.getAllAttributionsAt(spanStart - 1).contains(linkAttr)) {
        spanStart--;
      }
      var spanEnd = candidateOffset + 1;
      while (spanEnd < node.text.length && node.text.getAllAttributionsAt(spanEnd).contains(linkAttr)) {
        spanEnd++;
      }
      final linkRect = details.documentLayout.getRectForSelection(
        DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: spanStart)),
        DocumentPosition(nodeId: node.id, nodePosition: TextNodePosition(offset: spanEnd)),
      );
      if (linkRect == null || !linkRect.inflate(3.0).contains(details.layoutOffset)) {
        continue;
      }
      final anchorGlobal = details.globalOffset +
          Offset(
            linkRect.left - details.layoutOffset.dx,
            linkRect.bottom - details.layoutOffset.dy + 6.0,
          );
      final linkText = node.text.toPlainText().substring(spanStart, spanEnd);
      onLinkTap(node.id, spanStart, spanEnd, linkText, linkAttr.plainTextUri, anchorGlobal);
      return TapHandlingInstruction.halt;
    }

    return TapHandlingInstruction.continueHandling;
  }
}
