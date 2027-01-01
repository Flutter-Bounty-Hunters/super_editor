import "dart:math";

import "package:attributed_text/attributed_text.dart";
import "package:clock/clock.dart";
import "package:collection/collection.dart";
import "package:flutter/foundation.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/core/document_composer.dart";
import "package:super_editor/src/core/edit_history.dart";
import "package:super_editor/src/default_editor/paragraph.dart";
import "package:super_editor/src/infrastructure/_logging.dart";
import "package:uuid/uuid.dart";

export "package:super_editor/src/core/edit_history.dart";

/// Editor for a document editing experience.
///
/// An [Editor] is the entry point for all mutations within a document editing experience.
/// Such changes might impact a [Document], [DocumentComposer], and any other relevant objects
/// or data structures associated with a document editing experience.
///
/// The following artifacts are involved with making changes to pieces of a document editing
/// experience:
///
///  - [EditRequest] - a desired change.
///  - [EditCommand] - mutates [Editable]s to achieve a change.
///  - [EditEvent] - describes a change that was made.
///  - [EditReaction] - (optionally) requests more changes after some original change.
///  - [EditListener] - is notified of all changes made by an [Editor].
class Editor implements RequestDispatcher {
  static const _uuid = Uuid();

  /// Default maximum number of undo steps retained when [Editor] creates a
  /// [SnapshotEditHistory].
  static const defaultMaxHistoryLength = 100;

  /// Service locator key to obtain a [Document] from [find], if a [Document]
  /// is available in the [EditContext].
  static const documentKey = "document";

  /// Service locator key to obtain a [DocumentComposer] from [find], if a
  /// [DocumentComposer] is available in the [EditContext].
  static const composerKey = "composer";

  /// Service locator key to obtain a [DocumentLayoutEditable] from [find], if
  /// a [DocumentLayoutEditable] is available in the [EditContext].
  static const layoutKey = "layout";

  /// Generates a new ID for a [DocumentNode].
  ///
  /// Each generated node ID is universally unique.
  static String createNodeId() => _uuid.v4();

  /// Constructs an [Editor] with:
  ///  - [editables], which contains all artifacts that will be mutated by [EditCommand]s, such
  ///    as a [Document] and [DocumentComposer].
  ///  - [requestHandlers], which map each [EditRequest] to an [EditCommand].
  ///  - [reactionPipeline], which contains all possible [EditReaction]s in the order that they will
  ///    react.
  ///  - [listeners], which contains an initial set of [EditListener]s.
  ///  - [isHistoryEnabled], which enables snapshot-based undo/redo using [SnapshotEditHistory]
  ///    bounded to [maxHistoryLength] entries and grouped with [historyGroupingPolicy].
  ///  - [history], an optional custom [EditHistory] implementation. Providing [history] enables
  ///    history tracking regardless of [isHistoryEnabled].
  Editor({
    required Map<String, Editable> editables,
    List<EditRequestHandler>? requestHandlers,
    this.historyGroupingPolicy = neverMergePolicy,
    int maxHistoryLength = defaultMaxHistoryLength,
    EditHistory? history,
    List<EditReaction>? reactionPipeline,
    List<EditListener>? listeners,
    bool isHistoryEnabled = false,
  })  : requestHandlers = requestHandlers ?? [],
        reactionPipeline = reactionPipeline ?? [],
        _changeListeners = listeners ?? [],
        isHistoryEnabled = isHistoryEnabled || history != null,
        _ownsEditHistory = history == null && isHistoryEnabled {
    context = EditContext(editables);
    _commandExecutor = _DocumentEditorCommandExecutor(context);
    if (history != null) {
      _editHistory = history;
    } else if (isHistoryEnabled) {
      _editHistory = SnapshotEditHistory(
        maxHistoryLength: maxHistoryLength,
        groupingPolicy: historyGroupingPolicy,
      );
    }
  }

  void dispose() {
    if (_ownsEditHistory) {
      _editHistory?.dispose();
    }
    reactionPipeline.clear();
    _changeListeners.clear();
  }

  /// Chain of Responsibility that maps a given [EditRequest] to an [EditCommand].
  final List<EditRequestHandler> requestHandlers;

  /// Service Locator that provides all resources that are relevant for document editing.
  late final EditContext context;

  /// Whether history tracking (and undo/redo) are enabled.
  ///
  /// When [isHistoryEnabled] is `false`, undo/redo is disabled, calling [undo] and [redo]
  /// has no effect, [editHistory] is `null`, and [canUndo]/[canRedo] are always `false`.
  final bool isHistoryEnabled;

  /// Policies that determine when a new transaction of changes should be combined with the
  /// previous transaction, impacting what is undone by [undo].
  final HistoryGroupingPolicy historyGroupingPolicy;

  /// The [EditHistory] tracking undo/redo state for this editor, or `null` when
  /// [isHistoryEnabled] is `false`.
  ///
  /// Clients can listen to [editHistory] (as a [Listenable]) to update undo/redo
  /// UI controls whenever history changes.
  EditHistory? get editHistory => _editHistory;
  EditHistory? _editHistory;
  final bool _ownsEditHistory;

  /// Whether there is at least one recorded edit that can be undone.
  bool get canUndo => _editHistory?.canUndo ?? false;

  /// Whether there is at least one undone edit that can be redone.
  bool get canRedo => _editHistory?.canRedo ?? false;

  /// Discards all recorded undo and redo history.
  void clearHistory() {
    _editHistory?.clear();
  }

  /// Executes [EditCommand]s and collects a list of changes.
  late final _DocumentEditorCommandExecutor _commandExecutor;

  /// A pipeline of objects that receive change-lists from command execution
  /// and get the first opportunity to spawn additional commands before the
  /// change list is dispatched to regular listeners.
  final List<EditReaction> reactionPipeline;

  /// Listeners that are notified of changes in the form of a change list
  /// after all pending [EditCommand]s are executed, and all members of
  /// the reaction pipeline are done reacting.
  final List<EditListener> _changeListeners;

  /// Adds a [listener], which is notified of each series of [EditEvent]s
  /// after a batch of [EditCommand]s complete.
  ///
  /// Listeners are held and called as a list because some listeners might need
  /// to be notified ahead of others. Generally, you should avoid that complexity,
  /// if possible, but sometimes its relevant. For example, by default, the
  /// [Document] is the highest priority listener that's registered with this
  /// [Editor]. That's because document structure is central to everything
  /// else, and therefore, we don't want other parts of the system being notified
  /// about changes, before the [Document], itself.
  void addListener(EditListener listener, {int? index}) {
    if (index != null) {
      _changeListeners.insert(index, listener);
    } else {
      _changeListeners.add(listener);
    }
  }

  /// Removes a [listener] from the set of change listeners.
  void removeListener(EditListener listener) {
    _changeListeners.remove(listener);
  }

  /// An accumulation of changes during the current execution stack.
  ///
  /// This list is tracked in local state to facilitate reactions. When Reaction 1 runs,
  /// it might submit another request, which adds more changes. When Reaction 2 runs, that
  /// reaction needs to know about the original change list, plus all changes caused by
  /// Reaction 1. This list lives across multiple request executions to make that possible.
  List<EditEvent>? _activeChangeList;

  /// Tracks the number of request executions that are in the process of running.
  var _activeCommandCount = 0;

  var _isInTransaction = false;
  var _isImplicitTransaction = false;

  /// Whether the editor is currently running reactions for the current transaction.
  var _isReacting = false;

  Map<String, Object>? _beforeTransactionSnapshots;
  List<EditEvent>? _transactionHistoricalChanges;
  DateTime? _transactionFirstChangeTime;
  DateTime? _transactionLastChangeTime;

  /// Starts a transaction that runs across multiple calls to [execute], until [endTransaction]
  /// is called.
  ///
  /// Typically, a transaction only includes the [EditRequest]s that are passed to a single
  /// call to [execute]. That's useful in the nominal case where editing code knows everything
  /// that needs to execute at one time. However, sometimes the later [EditRequest] within a
  /// single transaction can't be configured until the editing code inspects the [Document]
  /// after some earlier [EditRequest]. In this situation, the editing code needs to be able
  /// to run [execute] multiple times while having all [EditRequest]s still considered to be
  /// part of the same transaction.
  ///
  /// Does nothing if a transaction is already in-progress.
  void startTransaction() {
    if (_isInTransaction) {
      return;
    }

    editorEditsLog.info("Starting transaction");
    _isInTransaction = true;
    _activeChangeList = <EditEvent>[];
    if (isHistoryEnabled) {
      _beginHistorySegment();
    }

    _onTransactionStart();
  }

  /// Ends a transaction that was started with a call to [startTransaction].
  ///
  /// Does nothing if a transaction is not in-progress.
  void endTransaction() {
    if (!_isInTransaction) {
      return;
    }

    assert(
      _activeChangeList != null,
      "Tried to end a transaction but the active change list is null. It should never be null during a transaction.",
    );

    // Let reactions modify content (recorded with the primary transaction), commit
    // history, let reactions run standalone follow-up edits, and notify listeners.
    _reactToChanges();

    _isInTransaction = false;
    _isImplicitTransaction = false;
    _beforeTransactionSnapshots = null;
    _transactionHistoricalChanges = null;
    _transactionFirstChangeTime = null;
    _transactionLastChangeTime = null;
    _activeCommandCount = 0;

    // Note: We need to pass the changes to the `Editable`s when we report the end of
    //       a transaction, but we also need to null out the active change list before we
    //       do that, because the transaction is officially over. We hold on to the active
    //       list locally, and then null out the shared active list.
    final changeList = _activeChangeList!;
    _activeChangeList = null;

    for (final editable in context._resources.values) {
      editable.onTransactionEnd(changeList);
    }

    editorEditsLog.info("Finished transaction");
  }

  /// Executes the given [requests].
  ///
  /// Any changes that result from the given [requests] are reported to listeners as a series
  /// of [EditEvent]s.
  @override
  void execute(List<EditRequest> requests) {
    if (requests.isEmpty) {
      // No changes were requested. Don't waste time starting and ending transactions, etc.
      editorEditsLog.warning("Tried to execute requests without providing any requests");
      return;
    }

    editorEditsLog.finer("Executing requests:");
    for (final request in requests) {
      editorEditsLog.finer(" - ${request.runtimeType}");
    }

    if (_activeCommandCount == 0 && !_isInTransaction) {
      // No transaction was explicitly requested, but all changes exist in a transaction.
      // Automatically start one, and then end the transaction after the current changes.
      _isImplicitTransaction = true;
      startTransaction();
    }

    _activeCommandCount += 1;

    for (final request in requests) {
      // Execute the given request.
      final command = _findCommandForRequest(request);
      final commandChanges = _executeCommand(command);
      _activeChangeList!.addAll(commandChanges);

      if (isHistoryEnabled &&
          _transactionHistoricalChanges != null &&
          command.historyBehavior == HistoryBehavior.undoable) {
        _transactionHistoricalChanges!.addAll(commandChanges);
      }
    }

    if (isHistoryEnabled && _transactionHistoricalChanges != null) {
      // Log the time at the end of the actions in this transaction segment.
      _transactionLastChangeTime = clock.now();
    }

    if (_activeCommandCount == 1 && _isImplicitTransaction && !_isReacting) {
      endTransaction();
    } else {
      _activeCommandCount -= 1;
    }
  }

  EditCommand _findCommandForRequest(EditRequest request) {
    EditCommand? command;
    for (final handler in requestHandlers) {
      command = handler(this, request);
      if (command != null) {
        return command;
      }
    }

    throw Exception(
        "Could not handle EditorRequest. DocumentEditor doesn't have a handler that recognizes the request: $request");
  }

  List<EditEvent> _executeCommand(EditCommand command) {
    // Execute the given command, and any other commands that it spawns.
    _commandExecutor.executeCommand(command);

    // Collect all the changes from the executed commands.
    //
    // We make a copy of the change-list so that asynchronous listeners
    // don't lose the contents when we clear it.
    final changeList = _commandExecutor.copyChangeList();

    // Reset the command executor so that it's ready for the next command
    // that comes in.
    _commandExecutor.reset();

    return changeList;
  }

  void _onTransactionStart() {
    for (final editable in context._resources.values) {
      editable.onTransactionStart();
    }
  }

  void _beginHistorySegment() {
    _beforeTransactionSnapshots = _captureSnapshots();
    _transactionHistoricalChanges = <EditEvent>[];
    final now = clock.now();
    _transactionFirstChangeTime = now;
    _transactionLastChangeTime = now;
  }

  Map<String, Object> _captureSnapshots() {
    final snapshots = <String, Object>{};
    for (final entry in context._resources.entries) {
      final editable = entry.value;
      if (editable is SnapshotEditable) {
        snapshots[entry.key] = editable.captureSnapshot();
      }
    }
    return snapshots;
  }

  void _commitHistorySegment({required bool allowMerge}) {
    final editHistory = _editHistory;
    final historicalChanges = _transactionHistoricalChanges;
    final beforeSnapshots = _beforeTransactionSnapshots;
    if (editHistory == null || historicalChanges == null || beforeSnapshots == null || historicalChanges.isEmpty) {
      return;
    }

    final hasContentChange = historicalChanges.any(
      (event) => event is! SelectionChangeEvent && event is! ComposingRegionChangeEvent,
    );
    if (!hasContentChange) {
      // Selection-only and composing-only transactions do not create undo entries.
      // Moving the selection breaks any active typing merge group so subsequent edits
      // start a new undo entry.
      if (historicalChanges.any((event) => event is SelectionChangeEvent)) {
        editHistory.breakCurrentGroup();
      }
      return;
    }

    editHistory.recordTransaction(
      beforeSnapshots: beforeSnapshots,
      afterSnapshots: _captureSnapshots(),
      changes: List<EditEvent>.from(historicalChanges),
      firstChangeTime: _transactionFirstChangeTime!,
      lastChangeTime: _transactionLastChangeTime!,
      allowMerge: allowMerge,
    );
  }

  void _reactToChanges() {
    if (_activeChangeList!.isEmpty) {
      return;
    }

    _isReacting = true;

    // First, let reactions modify the content of the active transaction.
    // These modifications are recorded together with the triggering edit so they
    // undo and redo as a single step.
    for (final reaction in reactionPipeline) {
      reaction.modifyContent(context, this, _activeChangeList!);
    }

    if (isHistoryEnabled) {
      _commitHistorySegment(allowMerge: true);
      // Prepare a separate history segment for standalone reaction edits.
      _beginHistorySegment();
    }

    // Second, let reactions perform standalone follow-up changes (such as Markdown
    // auto-conversions and auto-linkification) that undo independently first.
    for (final reaction in reactionPipeline) {
      reaction.react(context, this, _activeChangeList!);
    }

    if (isHistoryEnabled) {
      _commitHistorySegment(allowMerge: false);
    }

    // Notify all listeners that care about changes, but won't spawn additional requests.
    _notifyListeners(List<EditEvent>.from(_activeChangeList!, growable: false));

    _isReacting = false;
  }

  /// Undoes the most recent recorded content edit, restoring all [SnapshotEditable]s
  /// to their state prior to that edit.
  ///
  /// Does nothing if [isHistoryEnabled] is `false`, [canUndo] is `false`, or an
  /// editor transaction is currently in progress.
  void undo() {
    if (!isHistoryEnabled || _editHistory == null) {
      return;
    }
    if (_isInTransaction) {
      editorEditsLog.warning("Tried to call undo() while a transaction is in progress. Ignoring.");
      assert(!_isInTransaction, "Cannot call undo() while an editor transaction is in progress.");
      return;
    }
    if (!_editHistory!.canUndo) {
      return;
    }

    editorEditsLog.info("Running undo");
    _applyHistoryNavigation(
      direction: HistoryDirection.undo,
      navigate: () => _editHistory!.undo(context),
    );
  }

  /// Redoes the most recently undone content edit, restoring all [SnapshotEditable]s
  /// to their state after that edit.
  ///
  /// Does nothing if [isHistoryEnabled] is `false`, [canRedo] is `false`, or an
  /// editor transaction is currently in progress.
  void redo() {
    if (!isHistoryEnabled || _editHistory == null) {
      return;
    }
    if (_isInTransaction) {
      editorEditsLog.warning("Tried to call redo() while a transaction is in progress. Ignoring.");
      assert(!_isInTransaction, "Cannot call redo() while an editor transaction is in progress.");
      return;
    }
    if (!_editHistory!.canRedo) {
      return;
    }

    editorEditsLog.info("Running redo");
    _applyHistoryNavigation(
      direction: HistoryDirection.redo,
      navigate: () => _editHistory!.redo(context),
    );
  }

  void _applyHistoryNavigation({
    required HistoryDirection direction,
    required List<EditEvent>? Function() navigate,
  }) {
    _isInTransaction = true;
    _isReacting = true;
    _activeChangeList = <EditEvent>[];
    _onTransactionStart();

    final restoredEvents = navigate();
    final changeList = restoredEvents == null
        ? const <EditEvent>[]
        : List<EditEvent>.unmodifiable([
            ...restoredEvents,
            HistoryEditEvent(direction),
          ]);
    _activeChangeList!.addAll(changeList);

    if (changeList.isNotEmpty) {
      // Notify listeners while editables are still in the transaction so derived
      // caches (such as tag indexes) batch their updates and notify once in
      // onTransactionEnd, matching normal transaction ordering.
      _notifyListeners(changeList);
    }

    _isReacting = false;
    _isInTransaction = false;
    _activeChangeList = null;
    _activeCommandCount = 0;

    for (final editable in context._resources.values) {
      editable.onTransactionEnd(changeList);
    }

    editorEditsLog.info("Finished ${direction.name}");
  }

  void _notifyListeners(List<EditEvent> changeList) {
    for (final listener in _changeListeners) {
      // Note: we pass a given copy of the change list, because listeners should
      // never cause additional editor changes.
      listener.onEdit(changeList);
    }
  }
}

/// An implementation of [CommandExecutor], designed for [Editor].
class _DocumentEditorCommandExecutor implements CommandExecutor {
  _DocumentEditorCommandExecutor(this._context);

  final EditContext _context;

  final _commandsBeingProcessed = EditorCommandQueue();

  final _changeList = <EditEvent>[];
  List<EditEvent> copyChangeList() => List.from(_changeList);

  @override
  void executeCommand(EditCommand command) {
    _commandsBeingProcessed.append(command);

    // Run the given command, and any other commands that it spawns.
    while (_commandsBeingProcessed.hasCommands) {
      _commandsBeingProcessed.prepareForExecution();

      (_commandsBeingProcessed.activeCommand!).execute(_context, this);

      _commandsBeingProcessed.onCommandExecutionComplete();
    }
  }

  @override
  void prependCommand(EditCommand command) {
    _commandsBeingProcessed.prepend(command);
  }

  @override
  void appendCommand(EditCommand command) {
    _commandsBeingProcessed.append(command);
  }

  @override
  void logChanges(List<EditEvent> changes) {
    _changeList.addAll(changes);
  }

  void reset() {
    _changeList.clear();
  }
}

/// An artifact that might be mutated during a request to an [Editor].
///
/// Editables that hold authoritative state and should participate in undo/redo
/// should implement [SnapshotEditable].
abstract mixin class Editable {
  /// An [Editor] transaction just started; this [Editable] should avoid notifying
  /// any listeners of changes until the transaction ends.
  void onTransactionStart() {}

  /// A transaction that was previously started with [onTransactionStart] has now ended;
  /// this [Editable] should notify interested parties of changes.
  void onTransactionEnd(List<EditEvent> edits) {}
}

/// An object that processes [EditRequest]s.
abstract class RequestDispatcher {
  /// Pushes the given [requests] through a [Editor] pipeline.
  void execute(List<EditRequest> requests);
}

/// A command that alters something in a [Editor].
abstract class EditCommand {
  const EditCommand();

  /// Executes this command and logs all changes with the [executor].
  void execute(EditContext context, CommandExecutor executor);

  /// The desired "undo" behavior of this command.
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  String describe() => toString();
}

/// The way a command interacts with the history ledger, AKA "undo".
enum HistoryBehavior {
  /// The command can be undone and redone.
  ///
  /// For example: inserting text into a paragraph.
  undoable,

  /// The command has no impact on history.
  ///
  /// For example: entering and exiting interaction mode, (possibly) activating and
  /// deactivating bold/italics in the composer.
  nonHistorical,
}

/// All resources that are available when executing [EditCommand]s, such as a document,
/// composer, etc.
class EditContext {
  EditContext(this._resources);

  final Map<String, Editable> _resources;

  /// Finds an object of type [T] within this [EditContext], which is identified by the given [id].
  T find<T extends Editable>(String id) {
    if (!_resources.containsKey(id)) {
      editorLog.shout("Tried to find an editor resource for the ID '$id', but there's no resource with that ID.");
      throw Exception("Tried to find an editor resource for the ID '$id', but there's no resource with that ID.");
    }
    if (_resources[id] is! T) {
      editorLog.shout(
          "Tried to find an editor resource of type '$T' for ID '$id', but the resource with that ID is of type '${_resources[id].runtimeType}");
      throw Exception(
          "Tried to find an editor resource of type '$T' for ID '$id', but the resource with that ID is of type '${_resources[id].runtimeType}");
    }

    return _resources[id]! as T;
  }

  /// Finds an object of type [T] within this [EditContext], which is identified by the given [id], or
  /// returns `null` if no such object is in this [EditContext].
  T? findMaybe<T extends Editable>(String id) {
    if (_resources[id] == null) {
      return null;
    }

    if (_resources[id] is! T) {
      editorLog.shout(
          "Tried to find an editor resource of type '$T' for ID '$id', but the resource with that ID is of type '${_resources[id].runtimeType}");
      throw Exception(
          "Tried to find an editor resource of type '$T' for ID '$id', but the resource with that ID is of type '${_resources[id].runtimeType}");
    }

    return _resources[id]! as T;
  }

  /// Makes the given [editable] available as a resource under the given [id].
  void put(String id, Editable editable) => _resources[id] = editable;

  /// Removes the given [editable] resource in this context with the given [id].
  ///
  /// The specific [editable] is needed so that plugins which are attached and detached
  /// in quick succession, typically due to widget subtree replacements, don't accidentally
  /// remove an [Editable] that was just added by a newly attached version of the same plugin.
  ///
  /// As of Nov, 2025, the [editable] is optional so as to avoid a wide-spread breaking
  /// change. Eventually this [editable] will be required. This method prints a warning
  /// if the [editable] isn't provided. Eventually we'll switch the warning to an `assert()`,
  /// and then finally we'll make the [editable] a requirement.
  void remove(String id, [Editable? editable]) {
    if (editable == null) {
      if (kDebugMode) {
        print(
            "WARNING: A change was made to EditContext.remove(). You should now pass the Editable you want to remove. This warning is here to help with migration before we make a breaking change. Update this now!");
        print("${StackTrace.current}");

        // Eventually we'll use this assert.
        // assert(editable != null, "WARNING: A change was made to EditContext.remove(). You should now pass the Editable you want to remove. This warning is here to help with migration before we make a breaking change. Update this now!");
      }

      _resources.remove(id);
    }

    if (_resources[id] != editable) {
      // The resource at this `id` isn't the expected `editable`. Fizzle.
      return;
    }

    // The resource at this `id` IS the expected `editable`. Remove it.
    _resources.remove(id);
  }
}

/// Executes [EditCommand]s in the order in which they're queued.
///
/// Each [EditCommand] is given access to this [CommandExecutor] during
/// the command's execution. Each [EditCommand] is expected to [logChanges]
/// with the given [CommandExecutor].
abstract class CommandExecutor {
  /// Immediately executes the given [command].
  ///
  /// Client's can use this method to run an initial command, or to run
  /// a sub-command in the middle of an active command.
  void executeCommand(EditCommand command);

  /// Adds the given [command] to the beginning of the command queue, but
  /// after any set of commands that are currently executing.
  void prependCommand(EditCommand command);

  /// Adds the given [command] to the end of the command queue.
  void appendCommand(EditCommand command);

  /// Log a series of document changes that were just made by the active command.
  void logChanges(List<EditEvent> changes);
}

class EditorCommandQueue {
  /// A command that's in the process of being executed.
  EditCommand? _activeCommand;

  /// The command that's currently being executed, along with any commands
  /// that the active command adds during execution.
  final _activeCommandExpansionQueue = <EditCommand>[];

  /// All commands waiting to be executed after [_activeCommandExpansionQueue].
  final _commandBacklog = <EditCommand>[];

  bool get hasCommands => _commandBacklog.isNotEmpty;

  void prepareForExecution() {
    assert(_activeCommandExpansionQueue.isEmpty,
        "Tried to prepare for command execution but there are already commands in the active queue. Did you forget to call onCommandExecutionComplete?");

    // Set the active command to the next command in the backlog.
    _activeCommand = _commandBacklog.removeAt(0);
  }

  EditCommand? get activeCommand => _activeCommand;

  void expandActiveCommand(List<EditCommand> additionalCommands) {
    _activeCommandExpansionQueue.addAll(additionalCommands);
  }

  void onCommandExecutionComplete() {
    // Now that the active command is done, move any expansion commands
    // to the primary backlog.
    _commandBacklog.insertAll(0, _activeCommandExpansionQueue);
    _activeCommandExpansionQueue.clear();

    // Clear the active command, now that its complete.
    _activeCommand = null;
  }

  /// Prepends the given [command] at the front of the execution queue.
  void prepend(EditCommand command) {
    _commandBacklog.insert(0, command);
  }

  /// Appends the given [command] to the end of the execution queue.
  void append(EditCommand command) {
    _commandBacklog.add(command);
  }
}

/// Factory method that creates and returns an [EditCommand] that can handle
/// the given [EditRequest], or `null` if this handler doesn't apply to the given
/// [EditRequest].
typedef EditRequestHandler = EditCommand? Function(Editor editor, EditRequest request);

/// An action that a [Editor] should execute.
abstract class EditRequest {
  // Marker interface for all editor request types.
}

/// A change that took place within a [Editor].
abstract class EditEvent {
  const EditEvent();

  /// Describes this change in a human-readable way.
  String describe() => toString();
}

/// An [EditEvent] that altered a [Document].
///
/// The specific [Document] change is available in [change].
@immutable
class DocumentEdit extends EditEvent {
  const DocumentEdit(this.change);

  final DocumentChange change;

  @override
  String describe() => change.describe();

  @override
  String toString() => "DocumentEdit -> $change";

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is DocumentEdit && runtimeType == other.runtimeType && change == other.change;

  @override
  int get hashCode => change.hashCode;
}

/// An object that's notified with a change list from one or more commands that were just
/// executed.
abstract class EditReaction {
  const EditReaction();

  /// Executes additional [modifications] within the current editor transaction.
  ///
  /// If undo is run, the recent changes AND the [modifications] will be undone, together.
  /// This is useful, for example, for a reaction such as spell-check, whose reaction is
  /// tied directly to the content and shouldn't stand on its own.
  ///
  /// To execute actions that are undone on their own, use [react].
  void modifyContent(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {}

  /// Executes additional [actions] in a new standalone transaction.
  ///
  /// If undo is run, these changes will be undone, but the changes leading up to this
  /// call to [react] will not be undone by that undo call.
  ///
  /// To execute additional actions that are undone at the same time as the preceding
  /// changes, use [modifyContent].
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {}
}

/// An [EditReaction] that delegates its reaction to a given callback function.
class FunctionalEditReaction extends EditReaction {
  FunctionalEditReaction({
    Reaction? modifyContent,
    Reaction? react,
  })  : _modifyContent = modifyContent,
        _react = react,
        assert(modifyContent != null || react != null, "A FunctionalEditReaction needs at least one of modifyContent or react");

  final Reaction? _modifyContent;
  final Reaction? _react;

  @override
  void modifyContent(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) =>
      _modifyContent?.call(editorContext, requestDispatcher, changeList);

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) =>
      _react?.call(editorContext, requestDispatcher, changeList);
}

typedef Reaction = void Function(
    EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList);

/// An object that's notified with a change list from one or more
/// commands that were just executed within a [Editor].
///
/// An [EditListener] can propagate secondary effects that are based on
/// editor changes. However, an [EditListener] shouldn't spawn additional
/// editor behaviors. This can result in infinite loops, back-and-forth changes,
/// and other undesirable effects. To spawn new [EditCommand]s based on a
/// [changeList], register an [EditReaction].
abstract class EditListener {
  void onEdit(List<EditEvent> changeList);
}

/// An [EditListener] that delegates to a callback function.
class FunctionalEditListener implements EditListener {
  FunctionalEditListener(this._onEdit);

  final void Function(List<EditEvent> changeList) _onEdit;

  @override
  void onEdit(List<EditEvent> changeList) => _onEdit(changeList);
}

/// Extensions that provide direct, type-safe access to [Editable]s that are
/// expected to exist in all [Editor]s.
///
/// This extension is similar to [StandardEditablesInContext], except this extension
/// operates on an [Editor] and the other operates on [EditContext]s. Both exist
/// for convenience.
extension StandardEditables on Editor {
  /// Finds and returns the [MutableDocument] within the [Editor].
  MutableDocument get document => context.find<MutableDocument>(Editor.documentKey);

  /// Finds and returns the [MutableDocument] within the [Editor], or `null` if no [MutableDocument]
  /// is in the [Editor].
  MutableDocument? get maybeDocument => context.findMaybe<MutableDocument>(Editor.documentKey);

  /// Finds and returns the [MutableDocumentComposer] within the [Editor].
  MutableDocumentComposer get composer => context.find<MutableDocumentComposer>(Editor.composerKey);

  /// Finds and returns the [MutableDocumentComposer] within the [Editor], or `null` if no
  /// [MutableDocumentComposer] is in the [Editor].
  MutableDocumentComposer? get maybeComposer => context.findMaybe<MutableDocumentComposer>(Editor.composerKey);
}

/// Extensions that provide direct, type-safe access to [Editable]s that are
/// expected to exist in all [EditContext]s.
///
/// This extension is similar to [StandardEditables], except this extension
/// operates on an [EditContext] and the other operates on [Editor]s. Both exist
/// for convenience.
extension StandardEditablesInContext on EditContext {
  /// Finds and returns the [MutableDocument] within the [EditContext].
  MutableDocument get document => find<MutableDocument>(Editor.documentKey);

  /// Finds and returns the [MutableDocument] within the [EditContext], or `null` if no [MutableDocument]
  /// is in the [EditContext].
  MutableDocument? get maybeDocument => findMaybe<MutableDocument>(Editor.documentKey);

  /// Finds and returns the [MutableDocumentComposer] within the [EditContext].
  MutableDocumentComposer get composer => find<MutableDocumentComposer>(Editor.composerKey);

  /// Finds and returns the [MutableDocumentComposer] within the [EditContext], or `null` if no
  /// [MutableDocumentComposer] is in the [EditContext].
  MutableDocumentComposer? get maybeComposer => findMaybe<MutableDocumentComposer>(Editor.composerKey);
}

/// An in-memory, mutable [Document].
class MutableDocument with Iterable<DocumentNode> implements Document, SnapshotEditable {
  /// Creates an [Document] with a single [ParagraphNode].
  ///
  /// Optionally, takes in a [nodeId] for the [ParagraphNode].
  factory MutableDocument.empty([String? nodeId]) {
    return MutableDocument(
      nodes: [
        ParagraphNode(
          id: nodeId ?? Editor.createNodeId(),
          text: AttributedText(),
        ),
      ],
    );
  }

  /// Creates an in-memory, mutable version of a [Document].
  ///
  /// Initializes the content of this [MutableDocument] with the given [nodes],
  /// if provided, or empty content otherwise.
  MutableDocument({
    List<DocumentNode>? nodes,
  }) : _nodes = nodes ?? [] {
    _refreshNodeIdCaches();
  }

  void dispose() {
    _listeners.clear();
  }

  final List<DocumentNode> _nodes;

  @override
  int get nodeCount => _nodes.length;

  @override
  bool get isEmpty => _nodes.isEmpty;

  /// Maps a node id to its index in the node list.
  ///
  /// Replaced with a fresh map on structural mutations whenever a previously
  /// emitted [ImmutableDocumentSnapshot] is sharing this map instance.
  Map<String, int> _nodeIndicesById = {};

  /// Maps a node id to its node.
  final Map<String, DocumentNode> _nodesById = {};

  /// Copy-on-write snapshot of [_nodes] captured on the first mutation of the
  /// current transaction, used to construct [DocumentChangeLog.previousDocument].
  List<DocumentNode>? _preTransactionNodes;

  /// Copy-on-write snapshot of [_nodeIndicesById] captured alongside
  /// [_preTransactionNodes].
  Map<String, int>? _preTransactionNodeIndicesById;

  /// Whether [_nodeIndicesById] is shared with a captured or emitted
  /// [ImmutableDocumentSnapshot] and therefore must be replaced rather than
  /// mutated in place on structural changes.
  var _isIndexMapShared = false;

  final _listeners = <DocumentChangeListener>[];

  @override
  Iterator<DocumentNode> get iterator => _nodes.iterator;

  @override
  DocumentNode? get firstOrNull => _nodes.firstOrNull;

  @override
  DocumentNode? get lastOrNull => _nodes.lastOrNull;

  @override
  DocumentNode? getNodeById(String nodeId) {
    return _nodesById[nodeId];
  }

  @override
  DocumentNode? getNodeAt(int index) {
    if (index < 0 || index >= _nodes.length) {
      return null;
    }

    return _nodes[index];
  }

  @override
  @Deprecated("Use getNodeIndexById() instead")
  int getNodeIndex(DocumentNode node) {
    final index = _nodeIndicesById[node.id] ?? -1;
    if (index < 0) {
      return -1;
    }

    if (_nodes[index] != node) {
      // We found a node by id, but it wasn't the node we expected. Therefore, we couldn't find the requested node.
      return -1;
    }

    return index;
  }

  @override
  int getNodeIndexById(String nodeId) {
    return _nodeIndicesById[nodeId] ?? -1;
  }

  @override
  DocumentNode? getNodeBefore(DocumentNode node) {
    return getNodeBeforeById(node.id);
  }

  @override
  DocumentNode? getNodeBeforeById(String nodeId) {
    final nodeIndex = getNodeIndexById(nodeId);
    return nodeIndex > 0 ? getNodeAt(nodeIndex - 1) : null;
  }

  @override
  DocumentNode? getNodeAfter(DocumentNode node) {
    return getNodeAfterById(node.id);
  }

  @override
  DocumentNode? getNodeAfterById(String nodeId) {
    final nodeIndex = getNodeIndexById(nodeId);
    return nodeIndex >= 0 && nodeIndex < _nodes.length - 1 ? getNodeAt(nodeIndex + 1) : null;
  }

  @override
  DocumentNode? getNode(DocumentPosition position) => getNodeById(position.nodeId);

  @override
  List<DocumentNode> getNodesInside(DocumentPosition position1, DocumentPosition position2) {
    final node1 = getNode(position1);
    if (node1 == null) {
      throw Exception("No such position in document: $position1");
    }
    final index1 = getNodeIndexById(node1.id);

    final node2 = getNode(position2);
    if (node2 == null) {
      throw Exception("No such position in document: $position2");
    }
    final index2 = getNodeIndexById(node2.id);

    final from = min(index1, index2);
    final to = max(index1, index2);

    return _nodes.sublist(from, to + 1);
  }

  void _capturePreTransactionSnapshotIfNeeded() {
    if (_preTransactionNodes != null || _listeners.isEmpty) {
      return;
    }
    _preTransactionNodes = List<DocumentNode>.unmodifiable(_nodes);
    _preTransactionNodeIndicesById = _nodeIndicesById;
    _isIndexMapShared = true;
  }

  /// Inserts the given [node] into the [Document] at the given [index].
  void insertNodeAt(int index, DocumentNode node) {
    if (index <= _nodes.length) {
      _capturePreTransactionSnapshotIfNeeded();
      _nodes.insert(index, node);
      _refreshNodeIdCaches();
    }
  }

  /// Inserts [newNode] immediately before the given [existingNode].
  void insertNodeBefore({
    required String existingNodeId,
    required DocumentNode newNode,
  }) {
    final nodeIndex = getNodeIndexById(existingNodeId);
    _capturePreTransactionSnapshotIfNeeded();
    _nodes.insert(nodeIndex, newNode);
    _refreshNodeIdCaches();
  }

  /// Inserts [newNode] immediately after the given [existingNode].
  void insertNodeAfter({
    required String existingNodeId,
    required DocumentNode newNode,
  }) {
    final nodeIndex = getNodeIndexById(existingNodeId);
    if (nodeIndex >= 0 && nodeIndex < _nodes.length) {
      _capturePreTransactionSnapshotIfNeeded();
      _nodes.insert(nodeIndex + 1, newNode);
      _refreshNodeIdCaches();
    }
  }

  /// Adds [node] to the end of the document.
  void add(DocumentNode node) {
    _capturePreTransactionSnapshotIfNeeded();
    _nodes.insert(_nodes.length, node);

    // The node list changed, we need to update the map to consider the new indices.
    _refreshNodeIdCaches();
  }

  /// Deletes the node at the given [index].
  void deleteNodeAt(int index) {
    if (index >= 0 && index < _nodes.length) {
      _capturePreTransactionSnapshotIfNeeded();
      _nodes.removeAt(index);
      _refreshNodeIdCaches();
    } else {
      editorDocLog.warning("Could not delete node. Index out of range: $index");
    }
  }

  /// Deletes the node with the given [nodeId] from the [Document].
  ///
  /// Returns `true` if the node was found and deleted, or `false` if the
  /// [Document] doesn't contain a node with that ID.
  bool deleteNode(String nodeId) {
    final index = getNodeIndexById(nodeId);
    if (index < 0) {
      return false;
    }

    _capturePreTransactionSnapshotIfNeeded();
    _nodes.removeAt(index);
    _refreshNodeIdCaches();

    return true;
  }

  /// Deletes all nodes from the [Document].
  void clear() {
    _capturePreTransactionSnapshotIfNeeded();
    _nodes.clear();
    _refreshNodeIdCaches();
  }

  /// Moves a [DocumentNode] matching the given [nodeId] from its current index
  /// in the [Document] to the given [targetIndex].
  ///
  /// If none of the nodes in this document match [nodeId], throws an error.
  void moveNode({required String nodeId, required int targetIndex}) {
    final node = getNodeById(nodeId);
    if (node == null) {
      throw Exception("Could not find node with nodeId: $nodeId");
    }

    _capturePreTransactionSnapshotIfNeeded();
    if (_nodes.remove(node)) {
      _nodes.insert(targetIndex, node);
      _refreshNodeIdCaches();
    }
  }

  /// Replaces the given [oldNode] with the given [newNode]
  @Deprecated("Use replaceNodeById() instead")
  void replaceNode({
    required DocumentNode oldNode,
    required DocumentNode newNode,
  }) {
    final index = _nodes.indexOf(oldNode);
    if (index < 0) {
      throw Exception("Could not find oldNode: ${oldNode.id}");
    }

    _capturePreTransactionSnapshotIfNeeded();
    _nodes[index] = newNode;
    if (oldNode.id == newNode.id) {
      _nodesById[newNode.id] = newNode;
    } else {
      _refreshNodeIdCaches();
    }
  }

  /// Replaces the node with the given [nodeId] with the given [newNode].
  ///
  /// Throws an exception if no node exists with the given [nodeId].
  void replaceNodeById(
    String nodeId,
    DocumentNode newNode,
  ) {
    final index = getNodeIndexById(nodeId);
    if (index < 0) {
      throw Exception("Could not find node with ID: $nodeId");
    }

    final oldNode = _nodes[index];
    _capturePreTransactionSnapshotIfNeeded();
    _nodes[index] = newNode;
    if (oldNode.id == newNode.id) {
      _nodesById[nodeId] = newNode;
    } else {
      _refreshNodeIdCaches();
    }
  }

  /// Returns [true] if the content of the [other] [Document] is equivalent
  /// to the content of this [Document].
  ///
  /// Content equivalency compares types of content nodes, and the content
  /// within them, like the text of a paragraph, but ignores node IDs and
  /// ignores the runtime type of the [Document], itself.
  @override
  bool hasEquivalentContent(Document other) {
    if (_nodes.length != other.nodeCount) {
      return false;
    }
    if (isEmpty) {
      // Both documents are empty, and therefore are equivalent.
      return true;
    }

    DocumentNode? thisDocNode = first;
    DocumentNode? otherDocNode = other.first;

    while (thisDocNode != null && otherDocNode != null) {
      if (!thisDocNode.hasEquivalentContent(otherDocNode)) {
        return false;
      }

      thisDocNode = getNodeAfterById(thisDocNode.id);
      otherDocNode = other.getNodeAfterById(otherDocNode.id);
    }

    return true;
  }

  @override
  void addListener(DocumentChangeListener listener) {
    _listeners.add(listener);
  }

  @override
  void removeListener(DocumentChangeListener listener) {
    _listeners.remove(listener);
  }

  @override
  void onTransactionStart() {
    _preTransactionNodes = null;
    _preTransactionNodeIndicesById = null;
  }

  @override
  void onTransactionEnd(List<EditEvent> edits) {
    final documentChanges = <DocumentChange>[];
    for (final edit in edits) {
      if (edit is DocumentEdit) {
        documentChanges.add(edit.change);
      }
    }

    final previousNodes = _preTransactionNodes;
    final previousNodeIndicesById = _preTransactionNodeIndicesById;
    _preTransactionNodes = null;
    _preTransactionNodeIndicesById = null;

    if (documentChanges.isEmpty || _listeners.isEmpty) {
      return;
    }

    final DocumentSnapshot previousDocument;
    if (previousNodes != null && previousNodeIndicesById != null) {
      previousDocument = ImmutableDocumentSnapshot.fromUnmodifiable(
        previousNodes,
        previousNodeIndicesById,
      );
    } else {
      _isIndexMapShared = true;
      previousDocument = ImmutableDocumentSnapshot.fromUnmodifiable(
        List<DocumentNode>.unmodifiable(_nodes),
        _nodeIndicesById,
      );
    }

    final changeLog = DocumentChangeLog(
      documentChanges,
      previousDocument: previousDocument,
    );
    for (final listener in _listeners) {
      listener(changeLog);
    }
  }

  @override
  Object captureSnapshot() => List<DocumentNode>.unmodifiable(_nodes);

  @override
  List<EditEvent> restoreSnapshot(Object snapshot) {
    if (snapshot is! List<DocumentNode>) {
      throw ArgumentError.value(snapshot, "snapshot", "Expected a MutableDocument snapshot.");
    }

    if (_hasIdenticalNodes(snapshot)) {
      return const [];
    }

    _capturePreTransactionSnapshotIfNeeded();

    final targetNodesById = <String, DocumentNode>{};
    final targetIndicesById = <String, int>{};
    for (var i = 0; i < snapshot.length; i += 1) {
      final node = snapshot[i];
      targetNodesById[node.id] = node;
      targetIndicesById[node.id] = i;
    }

    final events = <EditEvent>[];

    for (var index = _nodes.length - 1; index >= 0; index -= 1) {
      final currentNode = _nodes[index];
      if (!targetNodesById.containsKey(currentNode.id)) {
        events.add(
          DocumentEdit(
            NodeRemovedEvent(currentNode.id, currentNode),
          ),
        );
      }
    }

    // Emit insertions for nodes in the target snapshot that do not exist now.
    for (var i = 0; i < snapshot.length; i += 1) {
      final targetNode = snapshot[i];
      if (!_nodesById.containsKey(targetNode.id)) {
        events.add(DocumentEdit(NodeInsertedEvent(targetNode.id, i)));
      }
    }

    // Detect relative-order moves among nodes that survive in both states.
    final survivingCurrentOrder = <String>[
      for (final node in _nodes)
        if (targetNodesById.containsKey(node.id)) node.id,
    ];
    final survivingTargetOrder = <String>[
      for (final node in snapshot)
        if (_nodesById.containsKey(node.id)) node.id,
    ];
    if (!const ListEquality<String>().equals(survivingCurrentOrder, survivingTargetOrder)) {
      for (final nodeId in survivingTargetOrder) {
        final fromIndex = _nodeIndicesById[nodeId]!;
        final toIndex = targetIndicesById[nodeId]!;
        if (fromIndex != toIndex) {
          events.add(
            DocumentEdit(
              NodeMovedEvent(
                nodeId: nodeId,
                from: fromIndex,
                to: toIndex,
              ),
            ),
          );
        }
      }
    }

    // Emit node changes for surviving nodes whose immutable instance differs.
    for (final targetNode in snapshot) {
      final currentNode = _nodesById[targetNode.id];
      if (currentNode != null && !identical(currentNode, targetNode)) {
        events.add(DocumentEdit(NodeChangeEvent(targetNode.id)));
      }
    }

    _nodes
      ..clear()
      ..addAll(snapshot);
    _refreshNodeIdCaches();

    return events;
  }

  bool _hasIdenticalNodes(List<DocumentNode> targetNodes) {
    if (_nodes.length != targetNodes.length) {
      return false;
    }

    for (var i = 0; i < _nodes.length; i += 1) {
      if (!identical(_nodes[i], targetNodes[i])) {
        return false;
      }
    }

    return true;
  }

  /// Updates all the maps which use the node id as the key.
  ///
  /// All the maps are cleared and re-populated.
  void _refreshNodeIdCaches() {
    if (_isIndexMapShared) {
      _nodeIndicesById = {};
      _isIndexMapShared = false;
    } else {
      _nodeIndicesById.clear();
    }
    _nodesById.clear();
    for (var i = 0; i < _nodes.length; i++) {
      final node = _nodes[i];
      _nodeIndicesById[node.id] = i;
      _nodesById[node.id] = node;
    }
  }

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MutableDocument &&
          runtimeType == other.runtimeType &&
          const DeepCollectionEquality().equals(_nodes, other._nodes);

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => _nodes.hashCode;
}
