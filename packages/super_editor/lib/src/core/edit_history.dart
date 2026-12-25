import "package:flutter/foundation.dart";
import "package:super_editor/src/core/document_composer.dart";
import "package:super_editor/src/core/editor.dart";
import "package:super_editor/src/default_editor/text.dart";

/// An [Editable] whose state can be captured as an opaque, immutable snapshot and
/// later restored for undo and redo.
///
/// Only [Editable]s that hold authoritative editor state (such as a [MutableDocument]
/// or [MutableDocumentComposer]) should implement [SnapshotEditable]. Derived caches
/// and layout accessors (such as tag indexes, spellcheck caches, and layout resolvers)
/// should remain plain [Editable]s and react to [HistoryEditEvent]s instead.
abstract interface class SnapshotEditable implements Editable {
  /// Captures and returns an immutable snapshot of this editable's current state.
  ///
  /// The returned snapshot is opaque to [EditHistory] and is only passed back to
  /// this editable's [restoreSnapshot] method.
  Object captureSnapshot();

  /// Restores this editable's state to match [snapshot], which was previously
  /// returned by [captureSnapshot].
  ///
  /// Returns the [EditEvent]s describing the transition from the editable's state
  /// prior to restoration to the restored state.
  List<EditEvent> restoreSnapshot(Object snapshot);
}

/// The direction of a history navigation operation.
enum HistoryDirection {
  /// Moving backward to an earlier state.
  undo,

  /// Moving forward to a previously undone state.
  redo,
}

/// An [EditEvent] that signals the editor's state was restored from history
/// via [Editor.undo] or [Editor.redo].
///
/// Listeners and derived-state plugins (such as tag indexes, spellcheck caches,
/// and IME bridges) can check for this event in a transaction's change list to
/// synchronize derived state after history navigation.
@immutable
class HistoryEditEvent extends EditEvent {
  const HistoryEditEvent(this.direction);

  /// Whether this event came from an undo or a redo operation.
  final HistoryDirection direction;

  @override
  String describe() => "History ${direction.name}";

  @override
  String toString() => "[HistoryEditEvent] - ${direction.name}";

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HistoryEditEvent && runtimeType == other.runtimeType && direction == other.direction;

  @override
  int get hashCode => direction.hashCode;
}

/// Stores and navigates undo/redo history for an [Editor].
///
/// Implementations are [Listenable] and notify listeners whenever undo/redo
/// availability or stack contents change (such as after recording a transaction,
/// running [undo] or [redo], or calling [clear]).
abstract interface class EditHistory implements Listenable {
  /// Whether there is at least one entry that can be undone.
  bool get canUndo;

  /// Whether there is at least one undone entry that can be redone.
  bool get canRedo;

  /// The number of undoable entries currently stored in history.
  int get undoCount;

  /// The number of redoable entries currently stored in history.
  int get redoCount;

  /// Records a completed content transaction in history.
  ///
  /// - [beforeSnapshots]: snapshots captured from all [SnapshotEditable]s before
  ///   the transaction executed.
  /// - [afterSnapshots]: snapshots captured from all [SnapshotEditable]s after
  ///   the transaction completed.
  /// - [changes]: the [EditEvent]s produced by historical commands in the transaction.
  /// - [firstChangeTime]: timestamp when the transaction began.
  /// - [lastChangeTime]: timestamp when the transaction finished.
  /// - [allowMerge]: whether the grouping policy may merge this transaction into
  ///   the previous history entry. Standalone reaction transactions pass `false` so
  ///   auto-conversions undo independently before the triggering user input.
  void recordTransaction({
    required Map<String, Object> beforeSnapshots,
    required Map<String, Object> afterSnapshots,
    required List<EditEvent> changes,
    required DateTime firstChangeTime,
    required DateTime lastChangeTime,
    bool allowMerge = true,
  });

  /// Prevents the next recorded transaction from merging into the most recent
  /// history entry.
  ///
  /// Called by [Editor] when a non-content event (such as moving the caret or
  /// changing selection) separates two editing bursts.
  void breakCurrentGroup();

  /// Restores the most recent undo entry onto the [SnapshotEditable]s in [context]
  /// and returns the resulting [EditEvent]s, or `null` if [canUndo] is `false`.
  List<EditEvent>? undo(EditContext context);

  /// Restores the most recently undone entry onto the [SnapshotEditable]s in
  /// [context] and returns the resulting [EditEvent]s, or `null` if [canRedo] is `false`.
  List<EditEvent>? redo(EditContext context);

  /// Discards all undo and redo history.
  void clear();

  /// Releases any resources held by this history.
  void dispose();
}

/// A single undoable step stored by [SnapshotEditHistory].
class HistoryEntry {
  HistoryEntry({
    required Map<String, Object> beforeSnapshots,
    required Map<String, Object> afterSnapshots,
    required List<EditEvent> changes,
    required this.firstChangeTime,
    required this.lastChangeTime,
  })  : beforeSnapshots = Map<String, Object>.unmodifiable(beforeSnapshots),
        afterSnapshots = Map<String, Object>.unmodifiable(afterSnapshots),
        changes = List<EditEvent>.unmodifiable(changes);

  /// Snapshots of all [SnapshotEditable]s immediately before this entry's changes.
  final Map<String, Object> beforeSnapshots;

  /// Snapshots of all [SnapshotEditable]s immediately after this entry's changes.
  final Map<String, Object> afterSnapshots;

  /// The [EditEvent]s accumulated in this entry.
  final List<EditEvent> changes;

  /// Timestamp of the earliest transaction in this entry.
  final DateTime firstChangeTime;

  /// Timestamp of the latest transaction in this entry.
  final DateTime lastChangeTime;
}

/// A bounded, snapshot-based [EditHistory] implementation.
///
/// Each entry captures opaque snapshots of every [SnapshotEditable] in the
/// [Editor]'s [EditContext] before and after a content transaction, enabling
/// constant-time undo and redo with bounded memory usage.
class SnapshotEditHistory with ChangeNotifier implements EditHistory {
  /// Creates a [SnapshotEditHistory] bounded to at most [maxHistoryLength] undo
  /// entries, grouping adjacent transactions according to [groupingPolicy].
  SnapshotEditHistory({
    this.maxHistoryLength = Editor.defaultMaxHistoryLength,
    this.groupingPolicy = defaultMergePolicy,
  }) : assert(maxHistoryLength > 0, "maxHistoryLength must be positive.");

  /// Maximum number of entries retained on the undo stack.
  ///
  /// When a new entry exceeds this limit, the oldest entry is evicted.
  final int maxHistoryLength;

  /// Policy that decides when a new transaction should be merged into the
  /// previous entry on the undo stack.
  final HistoryGroupingPolicy groupingPolicy;

  final _undoStack = <HistoryEntry>[];
  final _redoStack = <HistoryEntry>[];
  var _canMergeWithTop = false;

  /// An unmodifiable view of the entries currently on the undo stack,
  /// ordered from oldest to most recent.
  List<HistoryEntry> get undoEntries => List<HistoryEntry>.unmodifiable(_undoStack);

  /// An unmodifiable view of the entries currently on the redo stack,
  /// ordered from oldest undone to most recently undone.
  List<HistoryEntry> get redoEntries => List<HistoryEntry>.unmodifiable(_redoStack);

  @override
  bool get canUndo => _undoStack.isNotEmpty;

  @override
  bool get canRedo => _redoStack.isNotEmpty;

  @override
  int get undoCount => _undoStack.length;

  @override
  int get redoCount => _redoStack.length;

  @override
  void recordTransaction({
    required Map<String, Object> beforeSnapshots,
    required Map<String, Object> afterSnapshots,
    required List<EditEvent> changes,
    required DateTime firstChangeTime,
    required DateTime lastChangeTime,
    bool allowMerge = true,
  }) {
    final newEntry = HistoryEntry(
      beforeSnapshots: beforeSnapshots,
      afterSnapshots: afterSnapshots,
      changes: changes,
      firstChangeTime: firstChangeTime,
      lastChangeTime: lastChangeTime,
    );

    // A new forward edit invalidates any previously undone redo branch.
    _redoStack.clear();

    if (allowMerge && _canMergeWithTop && _undoStack.isNotEmpty) {
      final previousEntry = _undoStack.last;
      final mergeChoice = groupingPolicy.shouldMergeLatestTransaction(newEntry, previousEntry);
      if (mergeChoice == TransactionMerge.mergeOnTop) {
        _undoStack[_undoStack.length - 1] = HistoryEntry(
          beforeSnapshots: previousEntry.beforeSnapshots,
          afterSnapshots: newEntry.afterSnapshots,
          changes: [...previousEntry.changes, ...newEntry.changes],
          firstChangeTime: previousEntry.firstChangeTime,
          lastChangeTime: newEntry.lastChangeTime,
        );
        notifyListeners();
        return;
      }
    }

    _undoStack.add(newEntry);
    if (_undoStack.length > maxHistoryLength) {
      _undoStack.removeAt(0);
    }

    // Standalone non-mergeable transactions (e.g., auto-conversion reactions)
    // should not absorb the next user edit either.
    _canMergeWithTop = allowMerge;

    notifyListeners();
  }

  @override
  void breakCurrentGroup() {
    _canMergeWithTop = false;
  }

  @override
  List<EditEvent>? undo(EditContext context) {
    if (_undoStack.isEmpty) {
      return null;
    }

    final entry = _undoStack.removeLast();
    _redoStack.add(entry);
    _canMergeWithTop = false;

    final restoredEvents = _restoreSnapshots(context, entry.beforeSnapshots);
    notifyListeners();
    return restoredEvents;
  }

  @override
  List<EditEvent>? redo(EditContext context) {
    if (_redoStack.isEmpty) {
      return null;
    }

    final entry = _redoStack.removeLast();
    _undoStack.add(entry);
    if (_undoStack.length > maxHistoryLength) {
      _undoStack.removeAt(0);
    }
    _canMergeWithTop = false;

    final restoredEvents = _restoreSnapshots(context, entry.afterSnapshots);
    notifyListeners();
    return restoredEvents;
  }

  List<EditEvent> _restoreSnapshots(EditContext context, Map<String, Object> snapshots) {
    final events = <EditEvent>[];
    for (final entry in snapshots.entries) {
      final editable = context.findMaybe<Editable>(entry.key);
      if (editable is SnapshotEditable) {
        events.addAll(editable.restoreSnapshot(entry.value));
      }
    }
    return events;
  }

  @override
  void clear() {
    if (_undoStack.isEmpty && _redoStack.isEmpty) {
      return;
    }

    _undoStack.clear();
    _redoStack.clear();
    _canMergeWithTop = false;
    notifyListeners();
  }
}

/// The merge policies used in standard [Editor] construction.
const defaultMergePolicy = HistoryGroupingPolicyList(
  [
    mergeRapidTextInputPolicy,
  ],
);

/// Policy that decides whether a new [HistoryEntry] should be merged into the
/// previous [HistoryEntry] on the undo stack.
abstract interface class HistoryGroupingPolicy {
  TransactionMerge shouldMergeLatestTransaction(
    HistoryEntry newTransaction,
    HistoryEntry previousTransaction,
  );
}

/// Decision returned by a [HistoryGroupingPolicy] when evaluating two adjacent
/// transactions.
enum TransactionMerge {
  /// The policy has no opinion and defers to other policies.
  noOpinion,

  /// The new transaction must stay separate from the previous entry.
  doNotMerge,

  /// The new transaction should be merged onto the previous entry so both undo together.
  mergeOnTop;

  static TransactionMerge chooseMoreConservative(TransactionMerge a, TransactionMerge b) {
    if (a == b) {
      return a;
    }

    switch (a) {
      case TransactionMerge.noOpinion:
        return b;
      case TransactionMerge.doNotMerge:
        return a;
      case TransactionMerge.mergeOnTop:
        if (b == TransactionMerge.doNotMerge) {
          return b;
        }

        return a;
    }
  }
}

/// A [HistoryGroupingPolicy] that combines a list of individual [policies] by
/// choosing the most conservative decision across all of them.
///
/// If any policy returns [TransactionMerge.doNotMerge], this policy immediately
/// returns [TransactionMerge.doNotMerge]. Otherwise, if at least one policy
/// returns [TransactionMerge.mergeOnTop] and none veto it, this policy returns
/// [TransactionMerge.mergeOnTop]. If all policies return [TransactionMerge.noOpinion],
/// this policy returns [TransactionMerge.noOpinion].
class HistoryGroupingPolicyList implements HistoryGroupingPolicy {
  const HistoryGroupingPolicyList(this.policies);

  final List<HistoryGroupingPolicy> policies;

  @override
  TransactionMerge shouldMergeLatestTransaction(
    HistoryEntry newTransaction,
    HistoryEntry previousTransaction,
  ) {
    var mostConservativeChoice = TransactionMerge.noOpinion;

    for (final policy in policies) {
      final newMergeChoice = policy.shouldMergeLatestTransaction(newTransaction, previousTransaction);
      if (newMergeChoice == TransactionMerge.doNotMerge) {
        return TransactionMerge.doNotMerge;
      }

      mostConservativeChoice = TransactionMerge.chooseMoreConservative(mostConservativeChoice, newMergeChoice);
    }

    return mostConservativeChoice;
  }
}

/// A [HistoryGroupingPolicy] that keeps every transaction as its own undo entry.
const neverMergePolicy = _NeverMergePolicy();

class _NeverMergePolicy implements HistoryGroupingPolicy {
  const _NeverMergePolicy();

  @override
  TransactionMerge shouldMergeLatestTransaction(
    HistoryEntry newTransaction,
    HistoryEntry previousTransaction,
  ) =>
      TransactionMerge.doNotMerge;
}

/// Default configuration of [MergeRapidTextInputPolicy] with a 500ms merge window.
///
/// To customize the merge window, construct a [MergeRapidTextInputPolicy] with
/// the desired duration.
const mergeRapidTextInputPolicy = MergeRapidTextInputPolicy();

/// A [HistoryGroupingPolicy] that merges rapid, contiguous text insertions,
/// rapid contiguous text deletions (backspace or forward delete), and active
/// IME composing edits within the same [TextNode].
class MergeRapidTextInputPolicy implements HistoryGroupingPolicy {
  const MergeRapidTextInputPolicy([this._maxMergeTime = const Duration(milliseconds: 500)]);

  final Duration _maxMergeTime;

  @override
  TransactionMerge shouldMergeLatestTransaction(
    HistoryEntry newTransaction,
    HistoryEntry previousTransaction,
  ) {
    if (newTransaction.firstChangeTime.difference(previousTransaction.lastChangeTime) > _maxMergeTime) {
      return TransactionMerge.noOpinion;
    }

    final newContentEvents = _extractContentEvents(newTransaction.changes);
    final previousContentEvents = _extractContentEvents(previousTransaction.changes);
    if (newContentEvents.isEmpty || previousContentEvents.isEmpty) {
      return TransactionMerge.noOpinion;
    }

    final newNodeId = _singleTextEditNodeId(newContentEvents);
    final previousNodeId = _singleTextEditNodeId(previousContentEvents);
    if (newNodeId == null || newNodeId != previousNodeId) {
      return TransactionMerge.noOpinion;
    }

    // Merge contiguous rapid text insertions within the same node.
    if (_areAllTextInsertions(newContentEvents) && _areAllTextInsertions(previousContentEvents)) {
      final lastPreviousInsertion = (previousContentEvents.last as DocumentEdit).change as TextInsertionEvent;
      final firstNewInsertion = (newContentEvents.first as DocumentEdit).change as TextInsertionEvent;
      if (lastPreviousInsertion.offset + lastPreviousInsertion.text.length == firstNewInsertion.offset) {
        return TransactionMerge.mergeOnTop;
      }
      return TransactionMerge.noOpinion;
    }

    // Merge contiguous rapid text deletions (backspace or forward delete) within the same node.
    if (_areAllTextDeletions(newContentEvents) && _areAllTextDeletions(previousContentEvents)) {
      final lastPreviousDeletion = (previousContentEvents.last as DocumentEdit).change as TextDeletedEvent;
      final firstNewDeletion = (newContentEvents.first as DocumentEdit).change as TextDeletedEvent;
      final isContiguousBackspace =
          firstNewDeletion.offset + firstNewDeletion.deletedText.length == lastPreviousDeletion.offset;
      final isContiguousForwardDelete = firstNewDeletion.offset == lastPreviousDeletion.offset;
      if (isContiguousBackspace || isContiguousForwardDelete) {
        return TransactionMerge.mergeOnTop;
      }
      return TransactionMerge.noOpinion;
    }

    // Merge rapid IME composition updates/commits when the previous entry ended with
    // an active composing region on the same node.
    if (_endedWithActiveComposingRegion(previousTransaction.changes, newNodeId) &&
        _areAllTextInsertionsOrDeletions(newContentEvents) &&
        _areAllTextInsertionsOrDeletions(previousContentEvents)) {
      return TransactionMerge.mergeOnTop;
    }

    return TransactionMerge.noOpinion;
  }

  List<EditEvent> _extractContentEvents(List<EditEvent> changes) {
    return changes
        .where(
          (change) =>
              change is! SelectionChangeEvent &&
              change is! ComposingRegionChangeEvent &&
              change is! HistoryEditEvent,
        )
        .toList();
  }

  String? _singleTextEditNodeId(List<EditEvent> contentEvents) {
    String? nodeId;
    for (final event in contentEvents) {
      if (event is! DocumentEdit) {
        return null;
      }
      final change = event.change;
      final String eventNodeId;
      if (change is TextInsertionEvent) {
        eventNodeId = change.nodeId;
      } else if (change is TextDeletedEvent) {
        eventNodeId = change.nodeId;
      } else {
        return null;
      }
      if (nodeId == null) {
        nodeId = eventNodeId;
      } else if (nodeId != eventNodeId) {
        return null;
      }
    }
    return nodeId;
  }

  bool _areAllTextInsertions(List<EditEvent> contentEvents) {
    return contentEvents.every((event) => event is DocumentEdit && event.change is TextInsertionEvent);
  }

  bool _areAllTextDeletions(List<EditEvent> contentEvents) {
    return contentEvents.every((event) => event is DocumentEdit && event.change is TextDeletedEvent);
  }

  bool _areAllTextInsertionsOrDeletions(List<EditEvent> contentEvents) {
    return contentEvents.every(
      (event) => event is DocumentEdit && (event.change is TextInsertionEvent || event.change is TextDeletedEvent),
    );
  }

  bool _endedWithActiveComposingRegion(List<EditEvent> changes, String nodeId) {
    ComposingRegionChangeEvent? latestComposingEvent;
    for (final event in changes) {
      if (event is ComposingRegionChangeEvent) {
        latestComposingEvent = event;
      }
    }

    final region = latestComposingEvent?.newComposingRegion;
    return region != null && region.start.nodeId == nodeId && region.end.nodeId == nodeId;
  }
}
