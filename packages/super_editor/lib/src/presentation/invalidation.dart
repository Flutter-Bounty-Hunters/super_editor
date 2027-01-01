import "package:collection/collection.dart";
import "package:flutter/foundation.dart";

/// Describes which document nodes must be invalidated in response to a document change.
@immutable
sealed class InvalidationScope {
  /// No additional nodes need invalidation beyond those directly changed in
  /// the [DocumentChangeLog].
  const factory InvalidationScope.none() = NoInvalidation;

  /// Only the specified [nodeIds] need invalidation.
  const factory InvalidationScope.nodes(Set<String> nodeIds) = PartialDocumentInvalidation;

  /// Every node in the document must be invalidated.
  const factory InvalidationScope.all() = FullDocumentInvalidation;

  const InvalidationScope._();
}

/// An [InvalidationScope] indicating that no additional nodes were invalidated.
final class NoInvalidation extends InvalidationScope {
  const NoInvalidation() : super._();

  @override
  bool operator ==(Object other) => identical(this, other) || other is NoInvalidation;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => "NoInvalidation()";
}

/// An [InvalidationScope] indicating that a specific subset of [nodeIds] were invalidated.
final class PartialDocumentInvalidation extends InvalidationScope {
  const PartialDocumentInvalidation(this.nodeIds) : super._();

  /// The IDs of the specific document nodes that need invalidation.
  final Set<String> nodeIds;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PartialDocumentInvalidation && const SetEquality<String>().equals(nodeIds, other.nodeIds);

  @override
  int get hashCode => const SetEquality<String>().hash(nodeIds);

  @override
  String toString() => "PartialDocumentInvalidation($nodeIds)";
}

/// An [InvalidationScope] indicating that every node in the document must be invalidated.
final class FullDocumentInvalidation extends InvalidationScope {
  const FullDocumentInvalidation() : super._();

  @override
  bool operator ==(Object other) => identical(this, other) || other is FullDocumentInvalidation;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => "FullDocumentInvalidation()";
}
