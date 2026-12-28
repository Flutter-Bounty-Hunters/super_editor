import "package:flutter/foundation.dart";
import "package:flutter/painting.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/default_editor/layout_single_column/_presenter.dart";
import "package:super_editor/src/infrastructure/_logging.dart";
import "package:super_editor/src/presentation/invalidation.dart";

/// Styles individual dirty [SingleColumnLayoutComponentViewModel]s within a
/// [DocumentPresenter] pipeline.
///
/// Unlike [SingleColumnLayoutStylePhase], which maps an entire document view
/// model on every update, a [ComponentStyler] operates on one dirty node at a
/// time and declares cross-node or external invalidations explicitly.
abstract class ComponentStyler {
  void Function(Iterable<String> nodeIds)? _onNodesDirty;
  VoidCallback? _onAllDirty;

  /// Attaches presenter invalidation callbacks. Called by [DocumentPresenter].
  void attachInvalidationCallbacks({
    required void Function(Iterable<String> nodeIds) onNodesDirty,
    required VoidCallback onAllDirty,
  }) {
    _onNodesDirty = onNodesDirty;
    _onAllDirty = onAllDirty;
  }

  /// Releases resources and detaches presenter callbacks.
  void dispose() {
    _onNodesDirty = null;
    _onAllDirty = null;
  }

  /// Marks only the specified [nodeIds] as needing restyling by this styler
  /// and all downstream stylers in the pipeline.
  @protected
  void markNodesDirty(Iterable<String> nodeIds) {
    final ids = nodeIds.toList(growable: false);
    if (ids.isEmpty) {
      return;
    }

    editorStyleLog.info("Marking nodes dirty in $runtimeType: $ids");
    _onNodesDirty?.call(ids);
  }

  /// Marks every node in the document as needing restyling by this styler
  /// and all downstream stylers in the pipeline.
  @protected
  void markAllDirty() {
    editorStyleLog.info("Marking all nodes dirty in $runtimeType");
    _onAllDirty?.call();
  }

  /// Returns any additional nodes whose styling in this styler may have been
  /// invalidated by [changeContext] beyond nodes already marked dirty by
  /// earlier stages.
  ///
  /// Defaults to [InvalidationScope.none]. Override this when a styler has
  /// cross-node dependencies (for example, sibling or positional selectors).
  InvalidationScope computeInvalidation(
    Document document,
    DocumentChangeContext changeContext,
  ) {
    return const InvalidationScope.none();
  }

  /// Optionally adjusts the overall document padding for the layout.
  ///
  /// Return [currentPadding] unchanged if this styler does not control
  /// document padding.
  EdgeInsetsGeometry resolveDocumentPadding(
    Document document,
    EdgeInsetsGeometry currentPadding,
  ) {
    return currentPadding;
  }

  /// Optional hook invoked once right before [styleComponent] is called for
  /// dirty nodes during a presentation pass.
  void onBeforeStylePass(Document document) {}

  /// Optional hook invoked once right after [styleComponent] finishes for all
  /// dirty nodes during a presentation pass.
  void onAfterStylePass(Document document) {}

  /// Applies this styler to a single [node]'s incoming [viewModel] (cached
  /// from the previous stage).
  ///
  /// Implementations MUST NOT mutate [viewModel] in place because it is owned
  /// by the previous stage's cache:
  /// - Return [viewModel] as-is (without calling `copy()`) if this styler has
  ///   nothing to change for [node].
  /// - Call `viewModel.copy()`, modify the copy, and return it if this styler
  ///   changes the component's presentation.
  /// - Return `null` to omit/hide this component from the layout.
  SingleColumnLayoutComponentViewModel? styleComponent(
    Document document,
    DocumentNode node,
    SingleColumnLayoutComponentViewModel viewModel,
  );
}
