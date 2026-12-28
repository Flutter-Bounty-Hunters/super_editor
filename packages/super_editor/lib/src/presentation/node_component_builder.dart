import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/default_editor/layout_single_column/_presenter.dart";
import "package:super_editor/src/presentation/invalidation.dart";

/// A [ComponentBuilder] that explicitly declares any cross-node view model
/// invalidations for incremental presentation via [DocumentPresenter].
///
/// Most component builders only inspect the single [DocumentNode] passed to
/// [createViewModel] and can inherit the default [computeInvalidation]
/// returning [InvalidationScope.none].
///
/// Builders whose output depends on neighboring or document-wide state (for
/// example, ordered list item numbering or single-node hint visibility)
/// override [computeInvalidation] to report the additional node IDs whose base
/// view models must be rebuilt when the document changes.
abstract class NodeComponentBuilder extends ComponentBuilder {
  const NodeComponentBuilder();

  /// Returns any additional nodes whose base view models produced by this
  /// builder may have been invalidated by [changeContext].
  ///
  /// Nodes that were directly inserted or modified in
  /// `changeContext.changeLog` are already invalidated automatically by
  /// [DocumentPresenter] and do not need to be re-reported here.
  InvalidationScope computeInvalidation(
    Document document,
    DocumentChangeContext changeContext,
  ) {
    return const InvalidationScope.none();
  }
}
