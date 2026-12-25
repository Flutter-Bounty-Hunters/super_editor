import "dart:async";
import "dart:ui";

import "package:attributed_text/attributed_text.dart";
import "package:collection/collection.dart";
import "package:flutter/foundation.dart";
import "package:super_editor/src/core/document.dart";
import "package:super_editor/src/core/document_selection.dart";
import "package:super_editor/src/core/editor.dart";
import "package:super_editor/src/default_editor/document_ime/document_input_ime.dart";
import "package:super_editor/src/infrastructure/_logging.dart";
import "package:super_editor/src/infrastructure/pausable_value_notifier.dart";

/// Maintains a [DocumentSelection] within a [Document] and
/// uses that selection to edit the document.
abstract class DocumentComposer with ChangeNotifier {
  /// Constructs a [DocumentComposer] with the given [initialSelection].
  ///
  /// The [initialSelection] may be omitted if no initial selection is
  /// desired.
  DocumentComposer({
    DocumentSelection? initialSelection,
    @Deprecated("The composer doesn't use imeConfiguration. Pass it to SuperEditor instead. This parameter will be removed in a future release.")
    SuperEditorImeConfiguration? imeConfiguration,
  }) : _preferences = ComposerPreferences() {
    _streamController = StreamController<DocumentSelectionChange>.broadcast();
    _selectionNotifier.value = initialSelection;
    _preferences.addListener(() {
      editorLog.fine("Composer preferences changed");
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _preferences.dispose();
    unawaited(_streamController.close());
    super.dispose();
  }

  /// Returns the current [DocumentSelection] for a [Document].
  DocumentSelection? get selection => selectionNotifier.value;

  /// Returns the reason for the most recent selection change in the composer.
  ///
  /// For example, a selection might change as a result of user interaction, or as
  /// a result of another user editing content, or some other reason.
  Object? get latestSelectionChangeReason => _latestSelectionChange?.reason;

  /// Returns the most recent selection change in the composer.
  ///
  /// The [DocumentSelectionChange] includes the most recent document selection,
  /// along with the reason that the selection changed.
  DocumentSelectionChange? get latestSelectionChange => _latestSelectionChange;
  DocumentSelectionChange? _latestSelectionChange;

  /// A stream of document selection changes.
  ///
  /// Each new [DocumentSelectionChange] includes the most recent document selection,
  /// along with the reason that the selection changed.
  ///
  /// Listen to this [Stream] when the selection reason is needed. Otherwise, use [selectionNotifier].
  Stream<DocumentSelectionChange> get selectionChanges => _streamController.stream;
  late StreamController<DocumentSelectionChange> _streamController;

  /// Notifies whenever the current [DocumentSelection] changes.
  ///
  /// If the selection change reason is needed, use [selectionChanges] instead.
  ValueListenable<DocumentSelection?> get selectionNotifier => _selectionNotifier;
  final _selectionNotifier = PausableValueNotifier<DocumentSelection?>(null);

  /// The current composing region, which signifies spans of text
  /// that the IME is thinking about changing.
  ///
  /// Only valid when editing a document with an IME input method
  ValueListenable<DocumentRange?> get composingRegion => _composingRegion;
  final _composingRegion = PausableValueNotifier<DocumentRange?>(null);

  /// Whether the editor should allow special user interactions with the
  /// document content, such as clicking to open a link.
  ///
  /// Typically, this mode should be enabled and disabled with a special
  /// keyboard key such as `cmd` or `ctrl`.
  ///
  /// On desktop, when using interaction mode to launch URLs, window focus
  /// will jump from the Flutter app to the new browser window. This jump
  /// prevents the `cmd` or `ctrl` key release from being processed by Flutter,
  /// thereby locking the Flutter app in interaction mode. If this happens in
  /// your app, consider using the `window_manager` plugin to find out when
  /// your app window loses focus (called "blurring") and then set this value
  /// to `false`.
  ValueListenable<bool> get isInInteractionMode => _isInInteractionMode;
  final PausableValueNotifier<bool> _isInInteractionMode = PausableValueNotifier(false);

  final ComposerPreferences _preferences;

  /// Returns the composition preferences for this composer.
  ComposerPreferences get preferences => _preferences;
}

class MutableDocumentComposer extends DocumentComposer implements SnapshotEditable {
  MutableDocumentComposer({
    super.initialSelection,
    @Deprecated("The composer doesn't use imeConfiguration. Pass it to SuperEditor instead. This parameter will be removed in a future release.")
    super.imeConfiguration,
  });

  var _isInTransaction = false;
  var _didChangeSelectionDuringTransaction = false;

  /// Sets the current [selection] for a [Document].
  ///
  /// [reason] represents what caused the selection change to happen.
  void setSelectionWithReason(DocumentSelection? newSelection, [Object reason = SelectionReason.userInteraction]) {
    if (_isInTransaction && newSelection != _selectionNotifier.value) {
      _didChangeSelectionDuringTransaction = true;
    }

    _latestSelectionChange = DocumentSelectionChange(
      selection: newSelection,
      reason: reason,
    );

    // Updates the selection, so both _latestSelectionChange and selectionNotifier are in sync.
    _selectionNotifier.value = newSelection;
  }

  /// Clears the current [selection].
  void clearSelection() {
    setSelectionWithReason(null, SelectionReason.userInteraction);
  }

  void setComposingRegion(DocumentRange? newComposingRegion) {
    _composingRegion.value = newComposingRegion;
  }

  void setIsInteractionMode(bool newValue) => _isInInteractionMode.value = newValue;

  @override
  void onTransactionStart() {
    _selectionNotifier.pauseNotifications();
    _composingRegion.pauseNotifications();
    _isInInteractionMode.pauseNotifications();

    _isInTransaction = true;
    _didChangeSelectionDuringTransaction = false;
  }

  @override
  void onTransactionEnd(List<EditEvent> edits) {
    _isInTransaction = false;

    _selectionNotifier.resumeNotifications();
    if (_latestSelectionChange != null && _didChangeSelectionDuringTransaction) {
      _streamController.sink.add(_latestSelectionChange!);
    }
    _composingRegion.resumeNotifications();
    _isInInteractionMode.resumeNotifications();
  }

  @override
  Object captureSnapshot() {
    return _ComposerSnapshot(
      selection: selection,
      composingRegion: composingRegion.value,
      preferencesAttributions: Set<Attribution>.unmodifiable(preferences.currentAttributions),
    );
  }

  @override
  List<EditEvent> restoreSnapshot(Object snapshot) {
    if (snapshot is! _ComposerSnapshot) {
      throw ArgumentError.value(snapshot, "snapshot", "Expected a MutableDocumentComposer snapshot.");
    }

    final events = <EditEvent>[];

    final previousSelection = selection;
    if (previousSelection != snapshot.selection) {
      setSelectionWithReason(snapshot.selection, SelectionReason.contentChange);
      events.add(
        SelectionChangeEvent(
          oldSelection: previousSelection,
          newSelection: snapshot.selection,
          changeType: snapshot.selection == null
              ? SelectionChangeType.clearSelection
              : SelectionChangeType.alteredContent,
          reason: SelectionReason.contentChange,
        ),
      );
    }

    final previousComposingRegion = composingRegion.value;
    if (previousComposingRegion != snapshot.composingRegion) {
      setComposingRegion(snapshot.composingRegion);
      events.add(
        ComposingRegionChangeEvent(
          oldComposingRegion: previousComposingRegion,
          newComposingRegion: snapshot.composingRegion,
        ),
      );
    }

    if (!const SetEquality<Attribution>().equals(preferences.currentAttributions, snapshot.preferencesAttributions)) {
      preferences._replaceStyles(snapshot.preferencesAttributions);
    }

    return events;
  }
}

@immutable
class _ComposerSnapshot {
  const _ComposerSnapshot({
    required this.selection,
    required this.composingRegion,
    required this.preferencesAttributions,
  });

  final DocumentSelection? selection;
  final DocumentRange? composingRegion;
  final Set<Attribution> preferencesAttributions;
}

/// Holds preferences about user input, to be used for the
/// next character that is entered. This facilitates things
/// like a "bold mode" or "italics mode" when there is no
/// bold or italics text around the caret.
class ComposerPreferences with ChangeNotifier {
  final Set<Attribution> _currentAttributions = {};

  /// Returns the styles that should be applied to the next
  /// character that is entered in a [Document].
  Set<Attribution> get currentAttributions => _currentAttributions;

  /// Adds [attribution] to [currentAttributions].
  void addStyle(Attribution attribution) {
    _currentAttributions.add(attribution);
    notifyListeners();
  }

  /// Adds all [attributions] to [currentAttributions].
  void addStyles(Set<Attribution> attributions) {
    _currentAttributions.addAll(attributions);
    notifyListeners();
  }

  /// Removes [attributions] from [currentAttributions].
  void removeStyle(Attribution attributions) {
    _currentAttributions.remove(attributions);
    notifyListeners();
  }

  /// Removes all [attributions] from [currentAttributions].
  void removeStyles(Set<Attribution> attributions) {
    _currentAttributions.removeAll(attributions);
    notifyListeners();
  }

  /// Adds or removes [attribution] to/from [currentAttributions] depending
  /// on whether [attribution] is already in [currentAttributions].
  void toggleStyle(Attribution attribution) {
    if (_currentAttributions.contains(attribution)) {
      _currentAttributions.remove(attribution);
    } else {
      _currentAttributions.add(attribution);
    }
    notifyListeners();
  }

  /// Adds or removes all [attributions] to/from [currentAttributions] depending
  /// on whether each attribution is already in [currentAttributions].
  void toggleStyles(Set<Attribution> attributions) {
    for (final attribution in attributions) {
      if (_currentAttributions.contains(attribution)) {
        _currentAttributions.remove(attribution);
      } else {
        _currentAttributions.add(attribution);
      }
    }
    notifyListeners();
  }

  /// Removes all styles from [currentAttributions].
  void clearStyles() {
    _currentAttributions.clear();
    notifyListeners();
  }

  void _replaceStyles(Set<Attribution> attributions) {
    _currentAttributions
      ..clear()
      ..addAll(attributions);
    notifyListeners();
  }
}

/// A [ChangeSelectionRequest] that represents a user's desire to push the caret upstream
/// or downstream, such as when pressing LEFT or RIGHT.
///
/// It's useful to capture the user's desire to push the caret because sometimes the caret
/// needs to jump past a piece of content that doesn't allow partial selection, such as a
/// user tag. In the case of pushing the caret, we know which direction to jump over that
/// content.
@immutable
class PushCaretRequest extends ChangeSelectionRequest {
  PushCaretRequest(
    DocumentPosition newPosition,
    this.direction,
  ) : super(DocumentSelection.collapsed(position: newPosition), SelectionChangeType.pushCaret,
            SelectionReason.userInteraction);

  final TextAffinity direction;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other && other is PushCaretRequest && runtimeType == other.runtimeType && direction == other.direction;

  @override
  int get hashCode => super.hashCode ^ direction.hashCode;
}

/// A [ChangeSelectionRequest] that represents a user's desire to expand an existing selection
/// further upstream or downstream, such as when pressing SHIFT+LEFT or SHIFT+RIGHT.
///
/// It's useful to capture the user's desire to expand the current selection because sometimes
/// the selection needs to jump past a piece of content that doesn't allow partial selection,
/// such as a user tag. In the case of expanding the selection, we know which direction to jump
/// over that content.
class ExpandSelectionRequest extends ChangeSelectionRequest {
  const ExpandSelectionRequest(
    DocumentSelection newSelection,
  ) : super(newSelection, SelectionChangeType.expandSelection, SelectionReason.userInteraction);
}

/// A [ChangeSelectionRequest] that represents a user's desire to collapse an existing selection
/// further upstream or downstream, such as when pressing SHIFT+LEFT or SHIFT+RIGHT.
///
/// It's useful to capture the user's desire to expand the current selection because sometimes
/// the selection needs to jump past a piece of content that doesn't allow partial selection,
/// such as a user tag. In the case of expanding the selection, we know which direction to jump
/// over that content.
class CollapseSelectionRequest extends ChangeSelectionRequest {
  CollapseSelectionRequest(
    DocumentPosition newPosition,
  ) : super(
          DocumentSelection.collapsed(position: newPosition),
          SelectionChangeType.collapseSelection,
          SelectionReason.userInteraction,
        );
}

class ClearSelectionRequest implements EditRequest {
  const ClearSelectionRequest();
}

/// [EditRequest] that changes the [DocumentSelection] to the given [newSelection].
@immutable
class ChangeSelectionRequest implements EditRequest {
  const ChangeSelectionRequest(
    this.newSelection,
    this.changeType,
    this.reason, {
    this.notifyListeners = true,
  });

  final DocumentSelection? newSelection;

  /// Whether to notify [DocumentComposer] listeners when the selection is changed.
  // TODO: configure the composer so it plugs into the editor in way that this is unnecessary.
  final bool notifyListeners;

  final SelectionChangeType changeType;

  /// The reason that the selection changed, such as "user interaction".
  final String reason;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChangeSelectionRequest &&
          runtimeType == other.runtimeType &&
          newSelection == other.newSelection &&
          notifyListeners == other.notifyListeners &&
          changeType == other.changeType &&
          reason == other.reason;

  @override
  int get hashCode => newSelection.hashCode ^ notifyListeners.hashCode ^ changeType.hashCode ^ reason.hashCode;
}

/// An [EditCommand] that changes the [DocumentSelection] in the [DocumentComposer]
/// to the [newSelection].
class ChangeSelectionCommand extends EditCommand {
  const ChangeSelectionCommand(
    this.newSelection,
    this.changeType,
    this.reason, {
    this.notifyListeners = true,
  });

  final DocumentSelection? newSelection;

  /// Whether to notify [DocumentComposer] listeners when the selection is changed.
  // TODO: configure the composer so it plugs into the editor in way that this is unnecessary.
  final bool notifyListeners;

  final SelectionChangeType changeType;

  final String reason;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  String describe() => "Change selection ($changeType): $newSelection";

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final initialSelection = composer.selection;
    if (initialSelection == newSelection) {
      // Selection is already where it should be.
      return;
    }

    composer.setSelectionWithReason(newSelection, reason);

    executor.logChanges([
      SelectionChangeEvent(
        oldSelection: initialSelection,
        newSelection: newSelection,
        changeType: changeType,
        reason: reason,
      )
    ]);
  }
}

/// A [EditEvent] that represents a change to the user's selection within a document.
class SelectionChangeEvent extends EditEvent {
  const SelectionChangeEvent({
    required this.oldSelection,
    required this.newSelection,
    required this.changeType,
    required this.reason,
  });

  final DocumentSelection? oldSelection;
  final DocumentSelection? newSelection;
  final SelectionChangeType changeType;
  // TODO: can we replace the concept of a `reason` with `changeType`
  final String reason;

  @override
  String describe() {
    final buffer = StringBuffer("Selection - ${changeType.name}, $reason");
    if (newSelection == null) {
      buffer.write(" (SELECTION REMOVED)");
      return buffer.toString();
    }

    if (newSelection!.isCollapsed) {
      buffer.write(" (at ${newSelection!.extent.nodeId} - ${newSelection!.extent.nodePosition}");
      return buffer.toString();
    }

    buffer
      ..writeln("")
      ..writeln(" - from: ${newSelection!.base.nodeId} - ${newSelection!.base.nodePosition}")
      ..write(" - to: ${newSelection!.extent.nodeId} - ${newSelection!.extent.nodePosition}");
    return buffer.toString();
  }

  @override
  String toString() => "[SelectionChangeEvent] - New selection: $newSelection, change type: $changeType";
}

/// A [EditEvent] that represents a change to the user's composing region within a document.
class ComposingRegionChangeEvent extends EditEvent {
  const ComposingRegionChangeEvent({
    required this.oldComposingRegion,
    required this.newComposingRegion,
  });

  final DocumentRange? oldComposingRegion;
  final DocumentRange? newComposingRegion;

  @override
  String describe() => "Composing - ${newComposingRegion ?? "empty"}";

  @override
  String toString() => "[ComposingRegionChangeEvent] - New composing region: $newComposingRegion";
}

/// Represents a change of a [DocumentSelection].
///
/// The [reason] represents what cause the selection to change.
/// For example, [SelectionReason.userInteraction] represents
/// a selection change caused by the user interacting with the editor.
@immutable
class DocumentSelectionChange {
  const DocumentSelectionChange({
    this.selection,
    required this.reason,
  });

  final DocumentSelection? selection;
  final Object reason;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentSelectionChange && selection == other.selection && reason == other.reason;

  @override
  int get hashCode => (selection?.hashCode ?? 0) ^ reason.hashCode;
}

/// Holds common reasons for selection changes.
/// Developers aren't limited to these selection change reasons. Any object can be passed as
/// a reason for a selection change. However, some Super Editor behavior is based on [userInteraction].
class SelectionReason {
  /// Represents a change caused by an user interaction.
  static const userInteraction = "userInteraction";

  /// Represents a changed caused by an event which was not initiated by the user.
  static const contentChange = "contentChange";
}

enum SelectionChangeType {
  /// Place the caret, or an expanded selection, somewhere in the document, with no relationship to the previous selection.
  placeCaret,

  /// Expand/contract a selection by placing the extent at a new location, such as by pressing and
  /// dragging with the mouse.
  placeExtent,

  /// Place the caret based on a desire to move the previous caret position upstream, downstream,
  /// up, or down, such as by pressing LEFT ARROW or UP ARROW.
  pushCaret,

  /// Expand/contract a selection by pushing the extent upstream, downstream, up, or down, such as
  /// by pressing SHIFT + LEFT ARROW or SHIFT + UP ARROW.
  pushExtent,

  /// Expand a caret to an expanded selection, or move the base or extent of an already expanded selection.
  expandSelection,

  /// Collapse an expanded selection down to a caret.
  collapseSelection,

  /// Change the selection as the result of inserting content, e.g., typing a character, pasting content.
  insertContent,

  /// Change the selection as the result of a content modification without explicit intervention
  /// by the user, e.g., Markdown "**bold**|" serialized to "bold|"
  alteredContent,

  /// Change the selection by deleting content, e.g., pressing backspace or delete.
  deleteContent,

  /// Clears the document selection, such as when a user taps in a textfield outside the editor.
  clearSelection,
}

@immutable
class ChangeComposingRegionRequest implements EditRequest {
  const ChangeComposingRegionRequest(this.composingRegion);

  final DocumentRange? composingRegion;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChangeComposingRegionRequest &&
          runtimeType == other.runtimeType &&
          composingRegion == other.composingRegion;

  @override
  int get hashCode => composingRegion.hashCode;
}

class ChangeComposingRegionCommand extends EditCommand {
  ChangeComposingRegionCommand(this.composingRegion);

  final DocumentRange? composingRegion;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    final initialComposingRegion = composer.composingRegion.value;

    composer._composingRegion.value = composingRegion;

    executor.logChanges([
      ComposingRegionChangeEvent(
        oldComposingRegion: initialComposingRegion,
        newComposingRegion: composingRegion,
      )
    ]);
  }
}

class ClearComposingRegionRequest implements EditRequest {
  const ClearComposingRegionRequest();
}

@immutable
class ChangeInteractionModeRequest implements EditRequest {
  const ChangeInteractionModeRequest({
    required this.isInteractionModeDesired,
  });

  final bool isInteractionModeDesired;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChangeInteractionModeRequest &&
          runtimeType == other.runtimeType &&
          isInteractionModeDesired == other.isInteractionModeDesired;

  @override
  int get hashCode => isInteractionModeDesired.hashCode;
}

class ChangeInteractionModeCommand extends EditCommand {
  ChangeInteractionModeCommand({
    required this.isInteractionModeDesired,
  });

  final bool isInteractionModeDesired;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.nonHistorical;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    context.find<MutableDocumentComposer>(Editor.composerKey).setIsInteractionMode(isInteractionModeDesired);
  }
}

class RemoveComposerPreferenceStylesRequest implements EditRequest {
  const RemoveComposerPreferenceStylesRequest(this.stylesToRemove);

  final Set<Attribution> stylesToRemove;
}

class RemoveComposerPreferenceStylesCommand extends EditCommand {
  RemoveComposerPreferenceStylesCommand(this._stylesToRemove);

  final Set<Attribution> _stylesToRemove;

  @override
  final historyBehavior = HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final composer = context.find<MutableDocumentComposer>(Editor.composerKey);
    composer.preferences.removeStyles(_stylesToRemove);
  }
}
