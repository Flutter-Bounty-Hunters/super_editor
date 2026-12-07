import "package:attributed_text/attributed_text.dart";
import "package:collection/collection.dart";
import "package:flutter/foundation.dart";
import "package:flutter/painting.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/core/document_selection.dart";
import "package:super_editor/src/core/styles.dart";
import "package:super_editor/src/default_editor/attributions.dart";
import "package:super_editor/src/default_editor/layout_single_column/_presenter.dart";
import "package:super_editor/src/default_editor/layout_single_column/selection_aware_viewmodel.dart";
import "package:super_editor/src/default_editor/text.dart";
import "package:super_editor/src/infrastructure/_logging.dart";

/// [SingleColumnLayoutStylePhase] that applies visual selections to each component,
/// e.g., text selections, image selections, caret positioning.
class SingleColumnLayoutSelectionStyler extends SingleColumnLayoutStylePhase {
  SingleColumnLayoutSelectionStyler({
    required this._document,
    required this._selection,
    required this._selectionStyles,
    this._selectedTextColorStrategy,
  }) {
    // Our styles need to be re-applied whenever the document selection changes.
    _selection.addListener(markDirty);
  }

  @override
  void dispose() {
    _selection.removeListener(markDirty);
    super.dispose();
  }

  final Document _document;
  final ValueListenable<DocumentSelection?> _selection;

  SelectionStyles _selectionStyles;
  set selectionStyles(SelectionStyles selectionStyles) {
    if (selectionStyles == _selectionStyles) {
      return;
    }

    _selectionStyles = selectionStyles;
    markDirty();
  }

  SelectedTextColorStrategy? _selectedTextColorStrategy;
  set selectedTextColorStrategy(SelectedTextColorStrategy? strategy) {
    if (strategy == _selectedTextColorStrategy) {
      return;
    }

    _selectedTextColorStrategy = strategy;
    markDirty();
  }

  var _shouldDocumentShowCaret = false;
  set shouldDocumentShowCaret(bool newValue) {
    if (newValue == _shouldDocumentShowCaret) {
      return;
    }

    _shouldDocumentShowCaret = newValue;
    editorStyleLog.fine("Change to 'document should show caret': $_shouldDocumentShowCaret");
    markDirty();
  }

  @override
  SingleColumnLayoutViewModel style(Document document, SingleColumnLayoutViewModel viewModel) {
    editorStyleLog
      ..info("(Re)calculating selection view model for document layout")
      ..fine("Applying selection to components: ${_selection.value}");
    return SingleColumnLayoutViewModel(
      padding: viewModel.padding,
      componentViewModels: [
        for (final previousViewModel in viewModel.componentViewModels) //
          _applySelection(previousViewModel.copy()),
      ],
    );
  }

  SingleColumnLayoutComponentViewModel _applySelection(SingleColumnLayoutComponentViewModel viewModel) {
    final documentSelection = _selection.value;
    final node = _document.getNodeById(viewModel.nodeId)!;

    DocumentNodeSelection? nodeSelection;
    if (documentSelection != null) {
      late List<DocumentNode> selectedNodes;
      try {
        selectedNodes = _document.getNodesInside(
          documentSelection.base,
          documentSelection.extent,
        );
      } catch (exception) {
        // This situation can happen in the moment between a document change and
        // a corresponding selection change. For example: deleting an image and
        // replacing it with an empty paragraph. Between the doc change and the
        // selection change, the old image selection is applied to the new paragraph.
        // This results in an exception.
        //
        // TODO: introduce a unified event ledger that combines related behaviors
        //       into atomic transactions (#423)
        selectedNodes = [];
      }
      nodeSelection =
          _computeNodeSelection(documentSelection: documentSelection, selectedNodes: selectedNodes, node: node);
    }

    editorStyleLog.fine("Node selection (${node.id}): $nodeSelection");
    if (node is TextNode) {
      final textSelection = nodeSelection == null || nodeSelection.nodeSelection is! TextSelection
          ? null
          : nodeSelection.nodeSelection! as TextSelection;
      if (nodeSelection != null && nodeSelection.nodeSelection is! TextSelection) {
        editorStyleLog.shout(
            "ERROR: Building a paragraph component but the selection is not a TextSelection. Node: ${node.id}, Selection: ${nodeSelection.nodeSelection}");
      }
      final showCaret = _shouldDocumentShowCaret && nodeSelection != null && nodeSelection.isExtent;
      editorStyleLog.fine("Showing caret? $showCaret");
      final highlightWhenEmpty =
          nodeSelection != null && nodeSelection.highlightWhenEmpty && _selectionStyles.highlightEmptyTextBlocks;

      editorStyleLog.finer(" - ${node.id}: $nodeSelection");
      if (showCaret) {
        editorStyleLog.finer("   - ^ showing caret");
      }

      editorStyleLog
        ..finer(" - building a paragraph with selection:")
        ..finer("   - base: ${textSelection?.base}")
        ..finer("   - extent: ${textSelection?.extent}");

      if (viewModel is TextComponentViewModel) {
        final selectedTextColorStrategy = _selectedTextColorStrategy;
        final textWithSelectionAttributions =
            textSelection != null && !textSelection.isCollapsed && selectedTextColorStrategy != null
                ? _colorSelectedText(viewModel, textSelection, selectedTextColorStrategy)
                : viewModel.text;

        viewModel
          ..text = textWithSelectionAttributions
          ..selection = textSelection
          ..selectionColor = _selectionStyles.selectionColor
          ..highlightWhenEmpty = highlightWhenEmpty;
      }
    }
    if (viewModel is SelectionAwareViewModelMixin) {
      viewModel
        ..selection = nodeSelection
        ..selectionColor = _selectionStyles.selectionColor;
    }

    return viewModel;
  }

  /// Computes the [DocumentNodeSelection] for the individual `nodeId` based on
  /// the total list of selected nodes.
  DocumentNodeSelection? _computeNodeSelection({
    required DocumentSelection? documentSelection,
    required List<DocumentNode> selectedNodes,
    required DocumentNode node,
  }) {
    if (documentSelection == null) {
      return null;
    }

    editorStyleLog
      ..finer("_computeNodeSelection(): ${node.id}")
      ..finer(" - base: ${documentSelection.base.nodeId}")
      ..finer(" - extent: ${documentSelection.extent.nodeId}");

    if (documentSelection.base.nodeId == documentSelection.extent.nodeId) {
      editorStyleLog.finer(" - selection is within 1 node.");
      if (documentSelection.base.nodeId != node.id) {
        // Only 1 node is selected and its not the node we're interested in. Return.
        editorStyleLog.finer(" - this node is not selected. Returning null.");
        return null;
      }

      editorStyleLog.finer(" - this node has the selection");
      final baseNodePosition = documentSelection.base.nodePosition;
      final extentNodePosition = documentSelection.extent.nodePosition;
      late NodeSelection? nodeSelection;
      try {
        nodeSelection = node.computeSelection(base: baseNodePosition, extent: extentNodePosition);
      } catch (exception) {
        // This situation can happen in the moment between a document change and
        // a corresponding selection change. For example: deleting an image and
        // replacing it with an empty paragraph. Between the doc change and the
        // selection change, the old image selection is applied to the new paragraph.
        // This results in an exception.
        //
        // TODO: introduce a unified event ledger that combines related behaviors
        //       into atomic transactions (#423)
        return null;
      }
      editorStyleLog.finer(" - node selection: $nodeSelection");

      return DocumentNodeSelection(
        nodeId: node.id,
        nodeSelection: nodeSelection,
        isBase: true,
        isExtent: true,
      );
    } else {
      // Log all the selected nodes.
      editorStyleLog.finer(" - selection contains multiple nodes:");
      for (final node in selectedNodes) {
        editorStyleLog.finer("   - ${node.id}");
      }

      if (selectedNodes.firstWhereOrNull((selectedNode) => selectedNode.id == node.id) == null) {
        // The document selection does not contain the node we're interested in. Return.
        editorStyleLog.finer(" - this node is not in the selection");
        return null;
      }

      if (selectedNodes.first.id == node.id) {
        editorStyleLog.finer(" - this is the first node in the selection");
        // Multiple nodes are selected and the node that we're interested in
        // is the top node in that selection. Therefore, this node is
        // selected from a position down to its bottom.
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
      } else if (selectedNodes.last.id == node.id) {
        editorStyleLog.finer(" - this is the last node in the selection");
        // Multiple nodes are selected and the node that we're interested in
        // is the bottom node in that selection. Therefore, this node is
        // selected from the beginning down to some position.
        final isBase = node.id == documentSelection.base.nodeId;
        return DocumentNodeSelection(
          nodeId: node.id,
          nodeSelection: node.computeSelection(
            base: isBase ? node.beginningPosition : node.beginningPosition,
            extent: isBase ? documentSelection.base.nodePosition : documentSelection.extent.nodePosition,
          ),
          isBase: isBase,
          isExtent: !isBase,
          highlightWhenEmpty: isBase,
        );
      } else {
        editorStyleLog.finer(" - this node is fully selected within the selection");
        // Multiple nodes are selected and this node is neither the top
        // or the bottom node, therefore this entire node is selected.
        return DocumentNodeSelection(
          nodeId: node.id,
          nodeSelection: node.computeSelection(
            base: node.beginningPosition,
            extent: node.endPosition,
          ),
          highlightWhenEmpty: true,
        );
      }
    }
  }

  /// Returns a copy of the [viewModel]'s text, in which the text within the
  /// [textSelection] is colored with the [selectedTextColorStrategy].
  ///
  /// Each selected character is colored based on its original color, which is
  /// either the color of a [ColorAttribution] on that character, or the
  /// component's default text color.
  AttributedText _colorSelectedText(
    TextComponentViewModel viewModel,
    TextSelection textSelection,
    SelectedTextColorStrategy selectedTextColorStrategy,
  ) {
    final selectedRange = SpanRange(textSelection.start, textSelection.end - 1);
    final text = viewModel.text.copyText(0);

    final componentTextColor = viewModel.textStyleBuilder({}).color;
    if (componentTextColor != null) {
      // Color all of the selected text based on the component's default text color.
      // This overrides any color attributions, which we re-color below.
      text.addAttribution(
        ColorAttribution(selectedTextColorStrategy(
          originalTextColor: componentTextColor,
          selectionHighlightColor: _selectionStyles.selectionColor,
        )),
        selectedRange,
        overwriteConflictingSpans: true,
      );
    }

    // Color the selected text that has a color attribution based on that color.
    final coloredSpans = viewModel.text.getAttributionSpansInRange(
      attributionFilter: (attribution) => attribution is ColorAttribution,
      range: selectedRange,
      // Only re-color the selected part of each span.
      resizeSpansToFitInRange: true,
    );
    for (final span in coloredSpans) {
      text.addAttribution(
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

/// Description of a selection within a specific node in a document.
///
/// The [nodeSelection] only describes the selection in the particular node
/// that [nodeId] points to. The document might have a selection that spans
/// multiple nodes but this only regards the part of that total selection that
/// affects the single node.
///
/// The [SelectionType] is a generic subtype of [NodeSelection], e.g., a
/// [TextNodeSelection] that describes which characters of text are
/// selected within the text node.
@immutable
class DocumentNodeSelection<SelectionType extends NodeSelection> {
  const DocumentNodeSelection({
    required this.nodeId,
    required this.nodeSelection,
    this.isBase = false,
    this.isExtent = false,
    this.highlightWhenEmpty = false,
  });

  /// The ID of the node that's selected.
  final String nodeId;

  /// The selection within the given node.
  final SelectionType? nodeSelection;

  /// Whether this [DocumentNodeSelection] forms the base position of a larger
  /// document selection, `false` otherwise.
  ///
  /// [isBase] is `true` iff [nodeId] is the same as [DocumentSelection.base.nodeId].
  final bool isBase;

  /// Whether this [DocumentNodeSelection] forms the extent position of a
  /// larger document selection, `false` otherwise.
  ///
  /// [isExtent] is `true` iff [nodeId] is the same as [DocumentSelection.extent.nodeId].
  final bool isExtent;

  /// Whether the component rendering this [DocumentNodeSelection] should
  /// paint a highlight even when the given node has no content, `false`
  /// otherwise.
  ///
  /// For example: the user selects across multiple paragraphs. One of those
  /// inner paragraphs is empty. We want to paint a small highlight where that
  /// empty paragraph sits.
  final bool highlightWhenEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentNodeSelection &&
          runtimeType == other.runtimeType &&
          nodeId == other.nodeId &&
          nodeSelection == other.nodeSelection;

  @override
  int get hashCode => nodeId.hashCode ^ nodeSelection.hashCode;

  @override
  String toString() {
    return '[DocumentNodeSelection] - node: "$nodeId", selection: ($nodeSelection)';
  }
}
