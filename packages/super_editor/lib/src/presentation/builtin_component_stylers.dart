import "package:attributed_text/attributed_text.dart";
import "package:flutter/foundation.dart";
import "package:flutter/painting.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/core/document_selection.dart";
import "package:super_editor/src/core/styles.dart";
import "package:super_editor/src/default_editor/attributions.dart";
import "package:super_editor/src/default_editor/layout_single_column/_presenter.dart";
import "package:super_editor/src/default_editor/layout_single_column/_styler_per_component.dart";
import "package:super_editor/src/default_editor/layout_single_column/_styler_user_selection.dart";
import "package:super_editor/src/default_editor/layout_single_column/selection_aware_viewmodel.dart";
import "package:super_editor/src/default_editor/text.dart";
import "package:super_editor/src/default_editor/text/custom_underlines.dart";
import "package:super_editor/src/infrastructure/_logging.dart";
import "package:super_editor/src/presentation/component_styler.dart";
import "package:super_editor/src/presentation/invalidation.dart";

/// A [ComponentStyler] that applies per-node width and padding overrides stored
/// in `node.metadata` via [SingleColumnLayoutComponentStyles].
class CustomComponentStylesStyler extends ComponentStyler {
  CustomComponentStylesStyler();

  @override
  SingleColumnLayoutComponentViewModel styleComponent(
    Document document,
    DocumentNode node,
    SingleColumnLayoutComponentViewModel viewModel,
  ) {
    final componentStyles = SingleColumnLayoutComponentStyles.fromMetadata(node);
    if (componentStyles.width == null && componentStyles.padding == null) {
      return viewModel;
    }

    return viewModel.copy()
      ..maxWidth = componentStyles.width ?? viewModel.maxWidth
      ..padding = componentStyles.padding ?? viewModel.padding;
  }
}

/// A [ComponentStyler] that converts [CustomUnderlineAttribution] spans on
/// [TextComponentViewModel]s into [CustomUnderline] decorations.
class CustomUnderlineComponentStyler extends ComponentStyler {
  CustomUnderlineComponentStyler();

  @override
  SingleColumnLayoutComponentViewModel styleComponent(
    Document document,
    DocumentNode node,
    SingleColumnLayoutComponentViewModel viewModel,
  ) {
    if (viewModel is! TextComponentViewModel) {
      return viewModel;
    }

    final underlineSpans = viewModel.text.getAttributionSpansByFilter((a) => a is CustomUnderlineAttribution);
    if (underlineSpans.isEmpty) {
      return viewModel;
    }

    final copy = viewModel.copy() as TextComponentViewModel;
    copy.customUnderlines.clear();
    for (final span in underlineSpans) {
      final underlineAttribution = span.attribution as CustomUnderlineAttribution;
      copy.customUnderlines.add(
        CustomUnderline(
          underlineAttribution.type,
          // +1 because SpanRange is inclusive and TextRange is exclusive.
          TextRange(start: span.start, end: span.end + 1),
        ),
      );
    }

    return copy;
  }
}

/// A [ComponentStyler] that applies an IME composing underline to the single
/// text node containing the active composing region.
///
/// When the composing region changes, only the previously composing node and
/// newly composing node are marked dirty.
class ComposingRegionComponentStyler extends ComponentStyler {
  ComposingRegionComponentStyler({
    required this._composingRegion,
    required bool showComposingUnderline,
  }) : _showComposingRegionUnderline = showComposingUnderline {
    _previousComposingNodeId = _extractComposingNodeId(_composingRegion.value);
    _composingRegion.addListener(_onComposingRegionChange);
  }

  final ValueListenable<DocumentRange?> _composingRegion;
  final bool _showComposingRegionUnderline;
  String? _previousComposingNodeId;

  @override
  void dispose() {
    _composingRegion.removeListener(_onComposingRegionChange);
    super.dispose();
  }

  void _onComposingRegionChange() {
    final newNodeId = _extractComposingNodeId(_composingRegion.value);
    final dirty = <String>{
      ?_previousComposingNodeId,
      ?newNodeId,
    };
    _previousComposingNodeId = newNodeId;

    if (!_showComposingRegionUnderline || dirty.isEmpty) {
      return;
    }

    markNodesDirty(dirty);
  }

  String? _extractComposingNodeId(DocumentRange? range) {
    if (range == null) {
      return null;
    }
    if (range.start.nodeId != range.end.nodeId) {
      return null;
    }
    return range.start.nodeId;
  }

  @override
  SingleColumnLayoutComponentViewModel styleComponent(
    Document document,
    DocumentNode node,
    SingleColumnLayoutComponentViewModel viewModel,
  ) {
    if (!_showComposingRegionUnderline) {
      return viewModel;
    }

    final documentComposingRegion = _composingRegion.value;
    if (documentComposingRegion == null) {
      return viewModel;
    }

    if (node is! TextNode || viewModel is! TextComponentViewModel) {
      return viewModel;
    }

    if (documentComposingRegion.start.nodeId != documentComposingRegion.end.nodeId ||
        documentComposingRegion.start.nodeId != node.id) {
      return viewModel;
    }

    final startPosition = documentComposingRegion.start.nodePosition as TextNodePosition;
    final endPosition = documentComposingRegion.end.nodePosition as TextNodePosition;
    final textComposingRegion = TextRange(start: startPosition.offset, end: endPosition.offset);

    editorStyleLog.fine("Applying composing region styles to node: ${node.id}");

    return (viewModel.copy() as TextComponentViewModel)
      ..composingRegion = textComposingRegion
      ..showComposingRegionUnderline = true;
  }
}

/// A [ComponentStyler] that applies visual selection highlights and caret state
/// incrementally only to nodes entering, leaving, or containing the selection.
class SelectionComponentStyler extends ComponentStyler {
  SelectionComponentStyler({
    required this._document,
    required this._selection,
    required this._selectionStyles,
    this._selectedTextColorStrategy,
  }) {
    _previouslySelectedNodeIds = _computeSelectedNodeIds(_selection.value);
    _selection.addListener(_onSelectionChange);
  }

  final Document _document;
  final ValueListenable<DocumentSelection?> _selection;

  Set<String> _previouslySelectedNodeIds = {};
  List<DocumentNode> _passSelectedNodes = const [];
  Map<String, int> _passSelectedIndexById = const {};

  SelectionStyles _selectionStyles;
  set selectionStyles(SelectionStyles selectionStyles) {
    if (selectionStyles == _selectionStyles) {
      return;
    }

    _selectionStyles = selectionStyles;
    // Unselected components also carry `selectionColor`, so refresh all nodes.
    markAllDirty();
  }

  SelectedTextColorStrategy? _selectedTextColorStrategy;
  set selectedTextColorStrategy(SelectedTextColorStrategy? strategy) {
    if (strategy == _selectedTextColorStrategy) {
      return;
    }

    _selectedTextColorStrategy = strategy;
    final selectedIds = _computeSelectedNodeIds(_selection.value);
    if (selectedIds.isNotEmpty) {
      markNodesDirty(selectedIds);
    }
  }

  var _shouldDocumentShowCaret = false;
  set shouldDocumentShowCaret(bool newValue) {
    if (newValue == _shouldDocumentShowCaret) {
      return;
    }

    _shouldDocumentShowCaret = newValue;
    editorStyleLog.fine("Change to 'document should show caret': $_shouldDocumentShowCaret");
    final extentNodeId = _selection.value?.extent.nodeId;
    if (extentNodeId != null) {
      markNodesDirty([extentNodeId]);
    }
  }

  @override
  void dispose() {
    _selection.removeListener(_onSelectionChange);
    super.dispose();
  }

  void _onSelectionChange() {
    final currentSelectedIds = _computeSelectedNodeIds(_selection.value);
    final dirty = <String>{
      ..._previouslySelectedNodeIds,
      ...currentSelectedIds,
    };
    _previouslySelectedNodeIds = currentSelectedIds;

    if (dirty.isNotEmpty) {
      markNodesDirty(dirty);
    }
  }

  @override
  InvalidationScope computeInvalidation(
    Document document,
    DocumentChangeContext changeContext,
  ) {
    final selection = _selection.value;
    if (selection == null && _previouslySelectedNodeIds.isEmpty) {
      return const InvalidationScope.none();
    }

    final currentSelectedIds = _computeSelectedNodeIds(selection);
    final dirty = <String>{};

    // Nodes that were previously selected and are no longer selected.
    for (final prevId in _previouslySelectedNodeIds) {
      if (!currentSelectedIds.contains(prevId)) {
        dirty.add(prevId);
      }
    }

    // Nodes that are now selected and were not previously selected (for example,
    // a node inserted or moved into an active multi-node selection).
    for (final currId in currentSelectedIds) {
      if (!_previouslySelectedNodeIds.contains(currId)) {
        dirty.add(currId);
      }
    }

    _previouslySelectedNodeIds = currentSelectedIds;

    if (dirty.isEmpty) {
      return const InvalidationScope.none();
    }
    return InvalidationScope.nodes(dirty);
  }

  @override
  void onBeforeStylePass(Document document) {
    final selection = _selection.value;
    if (selection == null) {
      _passSelectedNodes = const [];
      _passSelectedIndexById = const {};
      return;
    }

    if (selection.base.nodeId == selection.extent.nodeId) {
      final node = document.getNodeById(selection.base.nodeId);
      if (node != null) {
        _passSelectedNodes = [node];
        _passSelectedIndexById = {node.id: 0};
      } else {
        _passSelectedNodes = const [];
        _passSelectedIndexById = const {};
      }
      return;
    }

    try {
      final nodes = document.getNodesInside(selection.base, selection.extent);
      _passSelectedNodes = nodes;
      _passSelectedIndexById = {
        for (var i = 0; i < nodes.length; i += 1) nodes[i].id: i,
      };
    } catch (_) {
      // Between a document change and a corresponding selection update, the
      // selection can temporarily reference a removed or replaced node.
      _passSelectedNodes = const [];
      _passSelectedIndexById = const {};
    }
  }

  @override
  void onAfterStylePass(Document document) {
    _passSelectedNodes = const [];
    _passSelectedIndexById = const {};
  }

  @override
  SingleColumnLayoutComponentViewModel styleComponent(
    Document document,
    DocumentNode node,
    SingleColumnLayoutComponentViewModel viewModel,
  ) {
    final documentSelection = _selection.value;
    final nodeSelection = documentSelection != null
        ? _computeNodeSelection(
            documentSelection: documentSelection,
            selectedNodes: _passSelectedNodes,
            selectedIndexById: _passSelectedIndexById,
            node: node,
          )
        : null;

    final needsTextStyle = node is TextNode && viewModel is TextComponentViewModel;
    final needsSelectionAware = viewModel is SelectionAwareViewModelMixin;
    if (!needsTextStyle && !needsSelectionAware) {
      return viewModel;
    }

    final copy = viewModel.copy();

    if (node is TextNode && copy is TextComponentViewModel) {
      final textSelection = nodeSelection == null || nodeSelection.nodeSelection is! TextSelection
          ? null
          : nodeSelection.nodeSelection! as TextSelection;
      if (nodeSelection != null && nodeSelection.nodeSelection is! TextSelection) {
        editorStyleLog.shout(
            "ERROR: Building a paragraph component but the selection is not a TextSelection. Node: ${node.id}, Selection: ${nodeSelection.nodeSelection}");
      }

      final highlightWhenEmpty =
          nodeSelection != null && nodeSelection.highlightWhenEmpty && _selectionStyles.highlightEmptyTextBlocks;

      final selectedTextColorStrategy = _selectedTextColorStrategy;
      final textWithSelectionAttributions =
          textSelection != null && !textSelection.isCollapsed && selectedTextColorStrategy != null
              ? _colorSelectedText(copy, textSelection, selectedTextColorStrategy)
              : copy.text;

      copy
        ..text = textWithSelectionAttributions
        ..selection = textSelection
        ..selectionColor = _selectionStyles.selectionColor
        ..highlightWhenEmpty = highlightWhenEmpty;
    }

    if (copy is SelectionAwareViewModelMixin) {
      copy
        ..selection = nodeSelection
        ..selectionColor = _selectionStyles.selectionColor;
    }

    return copy;
  }

  Set<String> _computeSelectedNodeIds(DocumentSelection? selection) {
    if (selection == null) {
      return const {};
    }
    if (selection.base.nodeId == selection.extent.nodeId) {
      return {selection.base.nodeId};
    }

    try {
      return _document.getNodesInside(selection.base, selection.extent).map((node) => node.id).toSet();
    } catch (_) {
      return {selection.base.nodeId, selection.extent.nodeId};
    }
  }

  DocumentNodeSelection? _computeNodeSelection({
    required DocumentSelection documentSelection,
    required List<DocumentNode> selectedNodes,
    required Map<String, int> selectedIndexById,
    required DocumentNode node,
  }) {
    if (documentSelection.base.nodeId == documentSelection.extent.nodeId) {
      if (documentSelection.base.nodeId != node.id) {
        return null;
      }

      late NodeSelection? nodeSelection;
      try {
        nodeSelection = node.computeSelection(
          base: documentSelection.base.nodePosition,
          extent: documentSelection.extent.nodePosition,
        );
      } catch (_) {
        return null;
      }

      return DocumentNodeSelection(
        nodeId: node.id,
        nodeSelection: nodeSelection,
        isBase: true,
        isExtent: true,
      );
    }

    final indexInSelection = selectedIndexById[node.id];
    if (indexInSelection == null) {
      return null;
    }

    if (indexInSelection == 0) {
      final isBase = node.id == documentSelection.base.nodeId;
      return DocumentNodeSelection(
        nodeId: node.id,
        nodeSelection: node.computeSelection(
          base: isBase ? documentSelection.base.nodePosition : node.endPosition,
          extent: isBase ? node.endPosition : documentSelection.extent.nodePosition,
        ),
        isBase: isBase,
        isExtent: !isBase,
        highlightWhenEmpty: isBase,
      );
    }

    if (indexInSelection == selectedNodes.length - 1) {
      final isBase = node.id == documentSelection.base.nodeId;
      return DocumentNodeSelection(
        nodeId: node.id,
        nodeSelection: node.computeSelection(
          base: node.beginningPosition,
          extent: isBase ? documentSelection.base.nodePosition : documentSelection.extent.nodePosition,
        ),
        isBase: isBase,
        isExtent: !isBase,
        highlightWhenEmpty: isBase,
      );
    }

    return DocumentNodeSelection(
      nodeId: node.id,
      nodeSelection: node.computeSelection(
        base: node.beginningPosition,
        extent: node.endPosition,
      ),
      highlightWhenEmpty: true,
    );
  }

  AttributedText _colorSelectedText(
    TextComponentViewModel viewModel,
    TextSelection textSelection,
    SelectedTextColorStrategy selectedTextColorStrategy,
  ) {
    final selectedRange = SpanRange(textSelection.start, textSelection.end - 1);
    var text = viewModel.text;

    final componentTextColor = viewModel.textStyleBuilder({}).color;
    if (componentTextColor != null) {
      text = text.addAttribution(
        ColorAttribution(selectedTextColorStrategy(
          originalTextColor: componentTextColor,
          selectionHighlightColor: _selectionStyles.selectionColor,
        )),
        selectedRange,
        overwriteConflictingSpans: true,
      );
    }

    final coloredSpans = viewModel.text.getAttributionSpansInRange(
      attributionFilter: (attribution) => attribution is ColorAttribution,
      range: selectedRange,
      resizeSpansToFitInRange: true,
    );
    for (final span in coloredSpans) {
      text = text.addAttribution(
        ColorAttribution(selectedTextColorStrategy(
          originalTextColor: (span.attribution as ColorAttribution).color,
          selectionHighlightColor: _selectionStyles.selectionColor,
        )),
        SpanRange(span.start, span.end),
        overwriteConflictingSpans: true,
      );
    }

    return text;
  }
}
