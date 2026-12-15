import "package:feather/features/editor/quill_bubble_toolbar.dart";
import "package:feather/features/editor/quill_default_documents.dart";
import "package:feather/features/editor/quill_snow_toolbar.dart";
import "package:feather/infrastructure/editor/components/quill_code_block_component.dart";
import "package:feather/infrastructure/editor/components/quill_media_components.dart";
import "package:feather/infrastructure/editor/components/quill_table_component.dart";
import "package:feather/infrastructure/editor/components/quill_text_components.dart";
import "package:feather/infrastructure/editor/document/quill_attributions.dart";
import "package:feather/infrastructure/editor/quill_editor_commands.dart";
import "package:feather/infrastructure/editor/quill_keyboard_actions.dart";
import "package:feather/infrastructure/editor/quill_reactions.dart";
import "package:feather/infrastructure/editor/quill_selection_state.dart";
import "package:feather/infrastructure/editor/quill_stylesheet.dart";
import "package:feather/infrastructure/overlays/quill_snow_tooltip.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Programmatic controller exposing headless Quill v2.0.3 APIs (document,
/// composer, editor, undo history, tooltip triggers) without adding any
/// invented chrome to the UI.
class QuillCloneController {
  QuillCloneController({
    required this.document,
    required this.composer,
    required this.editor,
    required this.undoHistory,
    required this.focusNode,
    required this.scrollController,
    required this.documentLayoutKey,
  });

  final MutableDocument document;
  final MutableDocumentComposer composer;
  final Editor editor;
  final QuillUndoHistory undoHistory;
  final FocusNode focusNode;
  final ScrollController scrollController;
  final GlobalKey documentLayoutKey;

  DocumentLayout? get documentLayout {
    final state = documentLayoutKey.currentState;
    return state is DocumentLayout ? state! as DocumentLayout : null;
  }

  void focusEditor() {
    focusNode.requestFocus();
  }
}

/// Pure, zero-invented-chrome Quill v2.0.3 editor surface (`S01`, `S02`, `S03`,
/// `S14`, `S15`).
///
/// Renders ONLY:
/// - Snow modes (`snowFull` / `snowCompact`): `.ql-toolbar.ql-snow` directly
///   stacked on `.ql-container.ql-snow` (`#FFFFFF`, `1px solid #CCCCCC` border),
///   plus contextual Snow Tooltip (`S07`).
/// - Bubble mode (`bubble`): frameless `#FFFFFF` `.ql-container.ql-bubble` with
///   selection-triggered `#444444` floating pill toolbar (`S14`).
class QuillEditorView extends StatefulWidget {
  const QuillEditorView({
    super.key,
    this.themeMode = QuillThemeMode.snowFull,
    this.initialDocument,
    this.placeholder = "Compose an epic...",
    this.onControllerReady,
    this.onVisitLink,
    this.showBubbleBorder = false,
  });

  final QuillThemeMode themeMode;
  final MutableDocument? initialDocument;
  final String placeholder;
  final ValueChanged<QuillCloneController>? onControllerReady;
  final ValueChanged<String>? onVisitLink;

  /// Optional subtle `1px solid #CCCCCC` frame around Bubble container (matches `S14` demo card).
  final bool showBubbleBorder;

  @override
  State<QuillEditorView> createState() => _QuillEditorViewState();
}

class _QuillEditorViewState extends State<QuillEditorView> {
  late final MutableDocument _document;
  late final MutableDocumentComposer _composer;
  late final Editor _editor;
  late final QuillUndoHistory _undoHistory;
  late final FocusNode _editorFocusNode;
  late final ScrollController _scrollController;
  final GlobalKey _documentLayoutKey = GlobalKey();
  final GlobalKey _containerKey = GlobalKey();

  var _formats = const QuillActiveFormats();
  QuillSnowTooltipMode? _snowTooltipMode;
  var _snowTooltipInitialValue = "";
  var _snowLinkPreviewDismissed = false;
  var _bubbleEditingLink = false;
  Offset? _overlayAnchor;
  Rect? _overlaySelectionRect;

  @override
  void initState() {
    super.initState();
    _document = widget.initialDocument ?? createQuillStandaloneDocument();
    _composer = MutableDocumentComposer();
    _undoHistory = QuillUndoHistory();
    _editorFocusNode = FocusNode();
    _scrollController = ScrollController();

    _editor = createDefaultDocumentEditor(
      document: _document,
      composer: _composer,
    );
    _editor.requestHandlers.add(quillEditRequestHandler);
    _editor.reactionPipeline.add(const QuillListAutofillReaction());

    _undoHistory.reset(_document, _composer.selection);

    _document.addListener(_onDocumentChanged);
    _composer.selectionNotifier.addListener(_onSelectionChanged);
    _composer.preferences.addListener(_onPreferencesChanged);

    widget.onControllerReady?.call(
      QuillCloneController(
        document: _document,
        composer: _composer,
        editor: _editor,
        undoHistory: _undoHistory,
        focusNode: _editorFocusNode,
        scrollController: _scrollController,
        documentLayoutKey: _documentLayoutKey,
      ),
    );
  }

  @override
  void dispose() {
    _document.removeListener(_onDocumentChanged);
    _composer.selectionNotifier.removeListener(_onSelectionChanged);
    _composer.preferences.removeListener(_onPreferencesChanged);
    _editorFocusNode.dispose();
    _scrollController.dispose();
    _composer.dispose();
    _document.dispose();
    super.dispose();
  }

  void _onDocumentChanged(DocumentChangeLog changeLog) {
    _undoHistory.record(_document, _composer.selection);
    _syncFormatsAndOverlays();
  }

  void _onSelectionChanged() {
    _snowLinkPreviewDismissed = false;
    final selection = _composer.selection;
    if (selection == null || selection.isCollapsed) {
      _bubbleEditingLink = false;
    }
    if (selection != null && selection.isCollapsed) {
      final node = _document.getNodeById(selection.extent.nodeId);
      final pos = selection.extent.nodePosition;
      if (node is TextNode && pos is TextNodePosition && node.text.isNotEmpty) {
        final probe = (pos.offset > 0 ? pos.offset - 1 : 0).clamp(0, node.text.length - 1);
        final attrsAtCaret = node.text
            .getAllAttributionsAt(probe)
            .where((a) => a is! LinkAttribution)
            .toSet();
        _composer.preferences
          ..clearStyles()
          ..addStyles(attrsAtCaret);
      }
    }
    _syncFormatsAndOverlays();
  }

  void _onPreferencesChanged() {
    _syncFormatsAndOverlays();
  }

  void _syncFormatsAndOverlays() {
    final nextFormats = QuillActiveFormats.compute(
      document: _document,
      composer: _composer,
    );
    final selection = _composer.selection;

    QuillSnowTooltipMode? nextTooltipMode = _snowTooltipMode;
    String nextTooltipVal = _snowTooltipInitialValue;

    if (widget.themeMode != QuillThemeMode.bubble) {
      if (_snowTooltipMode == null || _snowTooltipMode == QuillSnowTooltipMode.linkPreview) {
        if (selection != null &&
            selection.isCollapsed &&
            nextFormats.linkUrl != null &&
            !_snowLinkPreviewDismissed) {
          nextTooltipMode = QuillSnowTooltipMode.linkPreview;
          nextTooltipVal = nextFormats.linkUrl!;
        } else if (_snowTooltipMode == QuillSnowTooltipMode.linkPreview) {
          nextTooltipMode = null;
          nextTooltipVal = "";
        }
      }
    } else {
      nextTooltipMode = null;
    }

    if (mounted) {
      setState(() {
        _formats = nextFormats;
        _snowTooltipMode = nextTooltipMode;
        _snowTooltipInitialValue = nextTooltipVal;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateOverlayAnchor());
    }
  }

  void _updateOverlayAnchor() {
    if (!mounted) {
      return;
    }
    final selection = _composer.selection;
    if (selection == null) {
      if (_overlayAnchor != null || _overlaySelectionRect != null) {
        setState(() {
          _overlayAnchor = null;
          _overlaySelectionRect = null;
        });
      }
      return;
    }
    final layoutState = _documentLayoutKey.currentState;
    final containerBox = _containerKey.currentContext?.findRenderObject() as RenderBox?;
    if (layoutState is! DocumentLayout || containerBox == null || !containerBox.hasSize) {
      return;
    }

    final layout = layoutState! as DocumentLayout;
    final rect = layout.getRectForSelection(selection.base, selection.extent);
    if (rect == null) {
      return;
    }
    final globalTopLeft = layout.getGlobalOffsetFromDocumentOffset(rect.topLeft);
    final globalBottomRight = layout.getGlobalOffsetFromDocumentOffset(rect.bottomRight);
    final localRect = Rect.fromPoints(
      containerBox.globalToLocal(globalTopLeft),
      containerBox.globalToLocal(globalBottomRight),
    );
    final localBottomCenter = Offset(localRect.center.dx, localRect.bottom);
    if (_overlayAnchor != localBottomCenter || _overlaySelectionRect != localRect) {
      setState(() {
        _overlayAnchor = localBottomCenter;
        _overlaySelectionRect = localRect;
      });
    }
  }

  void _ensureSelection() {
    if (_composer.selection == null && _document.nodeCount > 0) {
      final first = _document.getNodeAt(0)!;
      _composer.setSelectionWithReason(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: first.id, nodePosition: first.beginningPosition),
        ),
        SelectionReason.userInteraction,
      );
    }
  }

  void _execute(EditRequest request) {
    _ensureSelection();
    _editor.execute([request]);
    _editorFocusNode.requestFocus();
  }

  void _openSnowTooltip(QuillSnowTooltipMode mode, {String initialValue = ""}) {
    _ensureSelection();
    setState(() {
      _snowTooltipMode = mode;
      _snowTooltipInitialValue = initialValue;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateOverlayAnchor());
  }

  void _handleSnowTooltipSave(String value) {
    final mode = _snowTooltipMode;
    setState(() => _snowTooltipMode = null);
    if (mode == null) {
      return;
    }
    switch (mode) {
      case QuillSnowTooltipMode.linkEdit:
        _execute(QuillApplyLinkCommand(value));
      case QuillSnowTooltipMode.videoEdit:
        _execute(QuillInsertVideoCommand(value));
      case QuillSnowTooltipMode.formulaEdit:
        _execute(QuillInsertFormulaCommand(value));
      case QuillSnowTooltipMode.imageEdit:
        _execute(QuillInsertImageCommand(value));
      case QuillSnowTooltipMode.linkPreview:
        break;
    }
  }

  void _handleRequestLink() {
    if (widget.themeMode == QuillThemeMode.bubble) {
      if (_composer.selection != null && !_composer.selection!.isCollapsed) {
        setState(() => _bubbleEditingLink = true);
      }
      return;
    }
    _openSnowTooltip(
      QuillSnowTooltipMode.linkEdit,
      initialValue: _formats.linkUrl ?? "",
    );
  }

  QuillToolbarActions _buildToolbarActions() {
    return QuillToolbarActions(
      onFontChanged: (font) => _execute(
        QuillSetExclusiveInlineFormatCommand(
          predicate: (a) => a is QuillFontAttribution,
          replacement: font != null ? QuillFontAttribution(font) : null,
        ),
      ),
      onSizeChanged: (size) => _execute(
        QuillSetExclusiveInlineFormatCommand(
          predicate: (a) => a is QuillSizeAttribution,
          replacement: size != null ? QuillSizeAttribution(size) : null,
        ),
      ),
      onHeaderChanged: (level) => _execute(QuillSetHeaderCommand(level)),
      onToggleBold: () => _execute(const QuillToggleInlineFormatCommand(boldAttribution)),
      onToggleItalic: () => _execute(const QuillToggleInlineFormatCommand(italicsAttribution)),
      onToggleUnderline: () => _execute(const QuillToggleInlineFormatCommand(underlineAttribution)),
      onToggleStrike: () => _execute(const QuillToggleInlineFormatCommand(strikethroughAttribution)),
      onTextColorChanged: (color) => _execute(
        QuillSetExclusiveInlineFormatCommand(
          predicate: (a) => a is ColorAttribution,
          replacement: color != null ? ColorAttribution(color) : null,
        ),
      ),
      onBackgroundColorChanged: (color) => _execute(
        QuillSetExclusiveInlineFormatCommand(
          predicate: (a) => a is BackgroundColorAttribution,
          replacement: color != null ? BackgroundColorAttribution(color) : null,
        ),
      ),
      onToggleSubscript: () => _execute(const QuillToggleInlineFormatCommand(subscriptAttribution)),
      onToggleSuperscript: () => _execute(const QuillToggleInlineFormatCommand(superscriptAttribution)),
      onToggleBlockquote: () => _execute(const QuillToggleBlockquoteCommand()),
      onToggleCodeBlock: () => _execute(const QuillToggleCodeBlockCommand()),
      onToggleList: (type) => _execute(QuillToggleListCommand(type)),
      onChangeIndent: (delta) => _execute(QuillChangeIndentCommand(delta)),
      onToggleDirection: () => _execute(const QuillToggleDirectionCommand()),
      onAlignChanged: (align) => _execute(QuillSetAlignmentCommand(align)),
      onRequestLink: _handleRequestLink,
      onRequestImage: () => _openSnowTooltip(QuillSnowTooltipMode.imageEdit),
      onRequestVideo: () => _openSnowTooltip(QuillSnowTooltipMode.videoEdit),
      onRequestFormula: () => _openSnowTooltip(QuillSnowTooltipMode.formulaEdit),
      onClean: () => _execute(const QuillCleanFormattingCommand()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBubble = widget.themeMode == QuillThemeMode.bubble;
    final selection = _composer.selection;
    final showBubblePill = isBubble && selection != null && !selection.isCollapsed;

    final editorContainer = Container(
      key: _containerKey,
      width: double.infinity,
      decoration: BoxDecoration(
        color: QuillColors.editorBackground,
        border: isBubble
            ? (widget.showBubbleBorder ? Border.all(color: QuillColors.border) : null)
            : const Border(
                left: BorderSide(color: QuillColors.border),
                right: BorderSide(color: QuillColors.border),
                bottom: BorderSide(color: QuillColors.border),
              ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: SuperEditor(
                  editor: _editor,
                  scrollController: _scrollController,
                  documentLayoutKey: _documentLayoutKey,
                  focusNode: _editorFocusNode,
                  selectionPolicies: const SuperEditorSelectionPolicies(
                    clearSelectionWhenEditorLosesFocus: false,
                    clearSelectionWhenImeConnectionCloses: false,
                  ),
                  stylesheet: buildQuillStylesheet(),
                    keyboardActions: buildQuillKeyboardActions(
                      undoHistory: _undoHistory,
                      onRequestLinkTooltip: _handleRequestLink,
                    ),
                    selectionStyle: const SelectionStyles(
                      selectionColor: Color(0xFFACCEF7),
                    ),
                    documentOverlayBuilders: [
                      ...defaultSuperEditorDocumentOverlayBuilders.where((b) => b is! DefaultCaretOverlayBuilder),
                      DefaultCaretOverlayBuilder(
                        caretStyle: CaretStyle(
                          width: 2,
                          color: _formats.isCodeBlock ? QuillColors.codeBlockText : Colors.black,
                        ),
                      ),
                    ],
                    componentBuilders: [
                      QuillCodeBlockComponentBuilder(
                        onLanguageChanged: (anchorId, lang) => _execute(
                          QuillSetCodeBlockLanguageCommand(
                            anchorNodeId: anchorId,
                            language: lang,
                          ),
                        ),
                      ),
                      QuillTableComponentBuilder(
                        onCellChanged: (tableId, row, col, plain) => _editor.execute([
                          QuillUpdateTableCellCommand(
                            tableNodeId: tableId,
                            rowIndex: row,
                            columnIndex: col,
                            text: AttributedText(plain),
                          ),
                        ]),
                        onCellFocused: () {
                          if (_composer.selection != null) {
                            _composer.clearSelection();
                          }
                        },
                      ),
                      const QuillMediaComponentBuilder(),
                      QuillTextComponentBuilder(
                        placeholderText: widget.placeholder,
                        onToggleChecklistItem: (nodeId) => _editor.execute([
                          QuillToggleChecklistItemCommand(nodeId),
                        ]),
                      ),
                      ...defaultComponentBuilders,
                    ],
                  ),
                ),
              if (!isBubble && _snowTooltipMode != null) _buildPositionedSnowTooltip(constraints),
              if (showBubblePill) _buildPositionedBubblePill(constraints),
            ],
          );
        },
      ),
    );

    if (isBubble) {
      return editorContainer;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuillSnowToolbar(
          compact: widget.themeMode == QuillThemeMode.snowCompact,
          formats: _formats,
          actions: _buildToolbarActions(),
        ),
        Expanded(child: editorContainer),
      ],
    );
  }

  Widget _buildPositionedSnowTooltip(BoxConstraints constraints) {
    final anchor = _overlayAnchor ?? const Offset(16, 40);
    final left = (anchor.dx - 160).clamp(10.0, (constraints.maxWidth - 360).clamp(10.0, double.infinity));
    final top = (anchor.dy + 8).clamp(8.0, (constraints.maxHeight - 52).clamp(8.0, double.infinity));

    return Positioned(
      left: left,
      top: top,
      child: QuillSnowTooltip(
        mode: _snowTooltipMode!,
        initialValue: _snowTooltipInitialValue,
        onSave: _handleSnowTooltipSave,
        onEditLink: () => _openSnowTooltip(
          QuillSnowTooltipMode.linkEdit,
          initialValue: _formats.linkUrl ?? _snowTooltipInitialValue,
        ),
        onRemoveLink: () {
          setState(() => _snowTooltipMode = null);
          _execute(const QuillRemoveLinkCommand());
        },
        onVisitLink: widget.onVisitLink,
        onDismiss: () {
          setState(() {
            if (_snowTooltipMode == QuillSnowTooltipMode.linkPreview) {
              _snowLinkPreviewDismissed = true;
            }
            _snowTooltipMode = null;
          });
        },
      ),
    );
  }

  Widget _buildPositionedBubblePill(BoxConstraints constraints) {
    final anchor = _overlayAnchor ?? const Offset(160, 56);
    final selectionRect = _overlaySelectionRect ?? Rect.fromLTWH(anchor.dx - 40, anchor.dy - 18, 80, 18);
    final pillWidth = _bubbleEditingLink ? 200.0 : 210.0;
    const pillTotalHeight = QuillMetrics.bubblePillHeight + QuillMetrics.bubbleArrowSize;
    final left = (anchor.dx - pillWidth / 2).clamp(
      10.0,
      (constraints.maxWidth - pillWidth - 10).clamp(10.0, double.infinity),
    );
    final fitsBelow = selectionRect.bottom + 4 + pillTotalHeight <= constraints.maxHeight - 8;
    final fitsAbove = selectionRect.top - 4 - pillTotalHeight >= 8;
    final placeBelow = fitsBelow || !fitsAbove;
    final top = placeBelow
        ? (selectionRect.bottom + 4).clamp(8.0, (constraints.maxHeight - pillTotalHeight - 8).clamp(8.0, double.infinity))
        : (selectionRect.top - pillTotalHeight - 4).clamp(8.0, (constraints.maxHeight - pillTotalHeight - 8).clamp(8.0, double.infinity));

    return Positioned(
      left: left,
      top: top,
      child: QuillBubbleToolbar(
        formats: _formats,
        isEditingLink: _bubbleEditingLink,
        arrowPointsUp: placeBelow,
        onToggleBold: () => _execute(const QuillToggleInlineFormatCommand(boldAttribution)),
        onToggleItalic: () => _execute(const QuillToggleInlineFormatCommand(italicsAttribution)),
        onOpenLinkEditor: () => setState(() => _bubbleEditingLink = true),
        onSaveLink: (url) {
          setState(() => _bubbleEditingLink = false);
          _execute(QuillApplyLinkCommand(url));
        },
        onCancelLinkEditor: () => setState(() => _bubbleEditingLink = false),
        onToggleHeader: (level) => _execute(QuillSetHeaderCommand(level)),
        onToggleBlockquote: () => _execute(const QuillToggleBlockquoteCommand()),
      ),
    );
  }
}
