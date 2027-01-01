import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// A [SingleColumnLayoutStylePhase] that applies spelling and grammar error
/// underlines to [TextNode]s in the document that have reported errors.
///
/// Provide a [spellingErrorUnderlineStyle] and/or [grammarErrorUnderlineStyle]
/// to override all other style preferences for spelling and grammar error underline
/// styles across all text components.
class SpellingAndGrammarStyler extends SingleColumnLayoutStylePhase {
  SpellingAndGrammarStyler({
    this._spellingErrorUnderlineStyle,
    this._grammarErrorUnderlineStyle,
    this.selectionHighlightColor,
  });

  UnderlineStyle? _spellingErrorUnderlineStyle;
  set spellingErrorUnderlineStyle(UnderlineStyle? style) {
    if (style == _spellingErrorUnderlineStyle) {
      return;
    }

    _spellingErrorUnderlineStyle = style;
    markDirty();
  }

  UnderlineStyle? _grammarErrorUnderlineStyle;
  set grammarErrorUnderlineStyle(UnderlineStyle? style) {
    if (style == _grammarErrorUnderlineStyle) {
      return;
    }

    _grammarErrorUnderlineStyle = style;
    markDirty();
  }

  /// Whether or not we should override the default selection color with [selectionHighlightColor].
  ///
  /// On mobile platforms, when the suggestions popover is opened, the selected text uses a different
  /// highlight color.
  var _overrideSelectionColor = false;

  /// The color to use for the selection highlight [overrideSelectionColor] is called.
  final Color? selectionHighlightColor;

  /// Configure this styler to override the default selection color with [selectionHighlightColor].
  ///
  /// The default editor selection styler phase configures a selection color for all selections.
  /// Call this method to use [selectionHighlightColor] instead. This is useful to highlight a
  /// selected misspelled word with a color that is different from the default selection color.
  ///
  /// Call [useDefaultSelectionColor] to stop overriding the default selection color.
  void overrideSelectionColor() {
    _overrideSelectionColor = true;
    markDirty();
  }

  /// Stop overriding the default selection color.
  ///
  /// After calling this method, all selections will use the default selection color.
  void useDefaultSelectionColor() {
    _overrideSelectionColor = false;
    markDirty();
  }

  Set<TextError> getErrorsForNode(String nodeId) =>
      _errorsByNode[nodeId] != null ? Set.from(_errorsByNode[nodeId]!) : {};
  final _errorsByNode = <String, Set<TextError>>{};
  final _dirtyNodes = <String>{};

  void addErrors(String nodeId, Set<TextError> errors) {
    _errorsByNode[nodeId] ??= <TextError>{};
    _errorsByNode[nodeId]!.addAll(errors);
    _dirtyNodes.add(nodeId);

    markDirty();
  }

  void clearSomeErrorsForNode(String nodeId, Set<TextError> errors) {
    _errorsByNode[nodeId]?.removeAll(errors);

    markDirty();
  }

  void clearErrorsForNode(String nodeId) {
    _errorsByNode.remove(nodeId);
    _dirtyNodes.add(nodeId);

    markDirty();
  }

  void clearAllErrors() {
    _dirtyNodes.addAll(_errorsByNode.keys);
    _errorsByNode.clear();

    markDirty();
  }

  @override
  SingleColumnLayoutViewModel style(Document document, SingleColumnLayoutViewModel viewModel) {
    final updatedViewModel = SingleColumnLayoutViewModel(
      padding: viewModel.padding,
      componentViewModels: [
        for (final previousViewModel in viewModel.componentViewModels) //
          _applyErrors(previousViewModel.copy()),
      ],
    );

    _dirtyNodes.clear();

    return updatedViewModel;
  }

  SingleColumnLayoutComponentViewModel _applyErrors(SingleColumnLayoutComponentViewModel viewModel) {
    if (!_errorsByNode.containsKey(viewModel.nodeId)) {
      return viewModel;
    }
    if (viewModel is! TextComponentViewModel) {
      editorSpellingAndGrammarLog
          .warning("Tried to apply spelling/grammar errors to a non-text view model: ${viewModel.runtimeType}");
      return viewModel;
    }

    final spellingErrors = _errorsByNode[viewModel.nodeId]!.where((error) => error.type == TextErrorType.spelling);
    if (_spellingErrorUnderlineStyle != null) {
      // The user explicitly requested this style be used for spelling errors.
      // Apply it.
      viewModel.spellingErrorUnderlineStyle = _spellingErrorUnderlineStyle!;
    }
    viewModel.spellingErrors = spellingErrors.map((error) => error.range).toList();

    if (_overrideSelectionColor && selectionHighlightColor != null) {
      viewModel.selectionColor = selectionHighlightColor!;
    }

    final grammarErrors = _errorsByNode[viewModel.nodeId]!.where((error) => error.type == TextErrorType.grammar);
    if (_grammarErrorUnderlineStyle != null) {
      // The user explicitly requested this style be used for grammar errors.
      // Apply it.
      viewModel.grammarErrorUnderlineStyle = _grammarErrorUnderlineStyle!;
    }
    viewModel.grammarErrors = grammarErrors.map((error) => error.range).toList();

    return viewModel;
  }
}

/// An incremental [ComponentStyler] counterpart to [SpellingAndGrammarStyler]
/// that applies spelling and grammar error underlines only to affected nodes.
class SpellingAndGrammarComponentStyler extends ComponentStyler {
  SpellingAndGrammarComponentStyler({
    this._spellingErrorUnderlineStyle,
    this._grammarErrorUnderlineStyle,
    this.selectionHighlightColor,
  });

  UnderlineStyle? _spellingErrorUnderlineStyle;
  set spellingErrorUnderlineStyle(UnderlineStyle? style) {
    if (style == _spellingErrorUnderlineStyle) {
      return;
    }

    _spellingErrorUnderlineStyle = style;
    markNodesDirty(_errorsByNode.keys);
  }

  UnderlineStyle? _grammarErrorUnderlineStyle;
  set grammarErrorUnderlineStyle(UnderlineStyle? style) {
    if (style == _grammarErrorUnderlineStyle) {
      return;
    }

    _grammarErrorUnderlineStyle = style;
    markNodesDirty(_errorsByNode.keys);
  }

  var _overrideSelectionColor = false;

  /// The color to use for the selection highlight when [overrideSelectionColor]
  /// is active.
  final Color? selectionHighlightColor;

  void overrideSelectionColor() {
    if (_overrideSelectionColor) {
      return;
    }
    _overrideSelectionColor = true;
    markNodesDirty(_errorsByNode.keys);
  }

  void useDefaultSelectionColor() {
    if (!_overrideSelectionColor) {
      return;
    }
    _overrideSelectionColor = false;
    markNodesDirty(_errorsByNode.keys);
  }

  final _errorsByNode = <String, Set<TextError>>{};

  Set<TextError> getErrorsForNode(String nodeId) =>
      _errorsByNode[nodeId] != null ? Set<TextError>.from(_errorsByNode[nodeId]!) : {};

  void addErrors(String nodeId, Set<TextError> errors) {
    if (errors.isEmpty) {
      return;
    }
    _errorsByNode[nodeId] ??= <TextError>{};
    _errorsByNode[nodeId]!.addAll(errors);
    markNodesDirty([nodeId]);
  }

  void clearSomeErrorsForNode(String nodeId, Set<TextError> errors) {
    final nodeErrors = _errorsByNode[nodeId];
    if (nodeErrors == null) {
      return;
    }
    nodeErrors.removeAll(errors);
    if (nodeErrors.isEmpty) {
      _errorsByNode.remove(nodeId);
    }
    markNodesDirty([nodeId]);
  }

  void clearErrorsForNode(String nodeId) {
    if (_errorsByNode.remove(nodeId) == null) {
      return;
    }
    markNodesDirty([nodeId]);
  }

  void clearAllErrors() {
    if (_errorsByNode.isEmpty) {
      return;
    }
    final affectedNodes = _errorsByNode.keys.toList(growable: false);
    _errorsByNode.clear();
    markNodesDirty(affectedNodes);
  }

  @override
  SingleColumnLayoutComponentViewModel styleComponent(
    Document document,
    DocumentNode node,
    SingleColumnLayoutComponentViewModel viewModel,
  ) {
    final errors = _errorsByNode[node.id];
    if (errors == null || errors.isEmpty) {
      return viewModel;
    }
    if (viewModel is! TextComponentViewModel) {
      editorSpellingAndGrammarLog
          .warning("Tried to apply spelling/grammar errors to a non-text view model: ${viewModel.runtimeType}");
      return viewModel;
    }

    final copy = viewModel.copy() as TextComponentViewModel;

    final spellingErrors = errors.where((error) => error.type == TextErrorType.spelling);
    if (_spellingErrorUnderlineStyle != null) {
      copy.spellingErrorUnderlineStyle = _spellingErrorUnderlineStyle!;
    }
    copy.spellingErrors = spellingErrors.map((error) => error.range).toList();

    if (_overrideSelectionColor && selectionHighlightColor != null) {
      copy.selectionColor = selectionHighlightColor!;
    }

    final grammarErrors = errors.where((error) => error.type == TextErrorType.grammar);
    if (_grammarErrorUnderlineStyle != null) {
      copy.grammarErrorUnderlineStyle = _grammarErrorUnderlineStyle!;
    }
    copy.grammarErrors = grammarErrors.map((error) => error.range).toList();

    return copy;
  }
}

/// A spelling or grammar error within a [TextNode].
///
/// Each error refers to the node with the error, the text range in the node that
/// constitutes the error, the type of error, the text with the error, and (possibly)
/// suggested corrections for that error.
@immutable
class TextError {
  const TextError.spelling({
    required this.nodeId,
    required this.range,
    required this.value,
    this.suggestions = const [],
  }) : type = TextErrorType.spelling;

  const TextError.grammar({
    required this.nodeId,
    required this.range,
    required this.value,
    this.suggestions = const [],
  }) : type = TextErrorType.grammar;

  const TextError({
    required this.nodeId,
    required this.range,
    required this.type,
    required this.value,
    this.suggestions = const [],
  });

  final String nodeId;
  final TextRange range;
  final TextErrorType type;
  final String value;
  final List<String> suggestions;

  @override
  String toString() =>
      "[TextError] - node: $nodeId, type: $type, range: $range, value: $value, suggestion: $suggestions";

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TextError &&
          runtimeType == other.runtimeType &&
          nodeId == other.nodeId &&
          range == other.range &&
          type == other.type &&
          value == other.value;

  @override
  int get hashCode => nodeId.hashCode ^ range.hashCode ^ type.hashCode ^ value.hashCode;
}

enum TextErrorType {
  spelling,
  grammar;
}

const defaultSpellingErrorUnderlineStyle = SquiggleUnderlineStyle(color: Colors.red);
const defaultGrammarErrorUnderlineStyle = SquiggleUnderlineStyle(color: Colors.blue);
