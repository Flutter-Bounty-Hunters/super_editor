import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/default_editor/layout_single_column/_presenter.dart";
import "package:super_editor/src/presentation/invalidation.dart";

/// A [ComponentBuilder] that can declare cross-node base view model invalidations
/// for incremental presentation via [DocumentPresenter].
///
/// Builders whose [createViewModel] depends only on the single `DocumentNode`
/// passed to it inherit the default [computeInvalidation] returning
/// [InvalidationScope.none].
///
/// Builders whose [createViewModel] inspects other nodes in the [Document]
/// (for example, `ListItemComponentBuilder` computing ordered list ordinals,
/// or `HintComponentBuilder` checking `document.length == 1`) should override
/// [computeInvalidation] to return any additional nodes whose base view model
/// must be rebuilt after a document change.
abstract class NodeComponentBuilder extends ComponentBuilder {
  const NodeComponentBuilder();

  /// Returns any additional nodes whose base view model must be rebuilt in
  /// response to [changeLog].
  ///
  /// Nodes that were directly inserted or modified in [changeLog] are already
  /// rebuilt by [DocumentPresenter] and do not need to be repeated here.
  InvalidationScope computeInvalidation(
    Document document,
    DocumentChangeLog changeLog,
  ) {
    return const InvalidationScope.none();
  }
}
