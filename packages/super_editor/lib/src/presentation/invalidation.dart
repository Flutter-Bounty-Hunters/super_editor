import "package:flutter/foundation.dart";
import "package:super_editor/src/core/document.dart";

/// Describes which document nodes need to be invalidated by a builder or styler
/// in response to a [DocumentChangeContext].
@immutable
class InvalidationScope {
  /// No additional nodes need invalidation beyond those directly changed.
  const InvalidationScope.none()
      : invalidateAll = false,
        nodeIds = const {};

  /// Only the specified [nodeIds] need invalidation.
  const InvalidationScope.nodes(this.nodeIds) : invalidateAll = false;

  /// Every node in the document needs invalidation.
  ///
  /// Use this only as a conservative fallback when a builder or styler can
  /// read arbitrary other nodes in the document.
  const InvalidationScope.all()
      : invalidateAll = true,
        nodeIds = const {};

  /// Whether every node in the document must be invalidated.
  final bool invalidateAll;

  /// The specific node IDs to invalidate when [invalidateAll] is `false`.
  final Set<String> nodeIds;

  /// Returns `true` when this scope invalidates neither all nodes nor any
  /// specific node IDs.
  bool get isEmpty => !invalidateAll && nodeIds.isEmpty;
}

/// Describes a batch of [DocumentChange]s together with pre-edit document
/// topology so builders and stylers can compute exact, O(dirty) invalidations
/// without scanning the entire document.
class DocumentChangeContext {
  const DocumentChangeContext({
    required this.changeLog,
    required this.previousNodeOrder,
    required this.previousNodeIndexById,
    required this.previousBlockTypeByNodeId,
  });

  /// The ordered list of document changes accumulated since the last
  /// presentation pass.
  final DocumentChangeLog changeLog;

  /// The ordered list of node IDs as they existed prior to [changeLog].
  final List<String> previousNodeOrder;

  /// Map from node ID to its 0-based index in [previousNodeOrder].
  final Map<String, int> previousNodeIndexById;

  /// Map from node ID to its `"blockType"` metadata name prior to [changeLog].
  final Map<String, String?> previousBlockTypeByNodeId;

  /// The ID of the first node prior to [changeLog], or `null` if the document
  /// was empty.
  String? get previousFirstNodeId => previousNodeOrder.isEmpty ? null : previousNodeOrder.first;

  /// The ID of the last node prior to [changeLog], or `null` if the document
  /// was empty.
  String? get previousLastNodeId => previousNodeOrder.isEmpty ? null : previousNodeOrder.last;

  /// Returns the node ID that appeared immediately before [nodeId] prior to
  /// [changeLog], or `null` if [nodeId] was first or did not exist.
  String? previousNodeBefore(String nodeId) {
    final index = previousNodeIndexById[nodeId];
    if (index == null || index <= 0) {
      return null;
    }

    return previousNodeOrder[index - 1];
  }

  /// Returns the node ID that appeared immediately after [nodeId] prior to
  /// [changeLog], or `null` if [nodeId] was last or did not exist.
  String? previousNodeAfter(String nodeId) {
    final index = previousNodeIndexById[nodeId];
    if (index == null || index >= previousNodeOrder.length - 1) {
      return null;
    }

    return previousNodeOrder[index + 1];
  }

  /// Returns the node ID that occupied [index] prior to [changeLog], or `null`
  /// if [index] was out of bounds.
  String? previousNodeIdAt(int index) {
    if (index < 0 || index >= previousNodeOrder.length) {
      return null;
    }

    return previousNodeOrder[index];
  }
}
