import "package:flutter/foundation.dart";

/// Describes which nodes must be invalidated in response to a document change.
@immutable
class InvalidationScope {
  /// No additional nodes need invalidation beyond those directly changed in
  /// the [DocumentChangeLog].
  const InvalidationScope.none()
      : invalidateAll = false,
        nodeIds = const {};

  /// Only the specified [nodeIds] need invalidation.
  const InvalidationScope.nodes(this.nodeIds) : invalidateAll = false;

  /// Every node in the document must be invalidated.
  const InvalidationScope.all()
      : invalidateAll = true,
        nodeIds = const {};

  /// Whether every node in the document should be invalidated.
  final bool invalidateAll;

  /// Specific node IDs to invalidate when [invalidateAll] is `false`.
  final Set<String> nodeIds;

  /// Whether this scope invalidates no nodes.
  bool get isEmpty => !invalidateAll && nodeIds.isEmpty;
}
