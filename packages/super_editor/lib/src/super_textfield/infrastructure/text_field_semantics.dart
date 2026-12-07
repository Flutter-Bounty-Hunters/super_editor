import "dart:async";
import "dart:ui" as ui;

import "package:attributed_text/attributed_text.dart";
import "package:flutter/rendering.dart";
import "package:flutter/widgets.dart";
import "package:super_editor/src/core/document_layout.dart";
import "package:super_editor/src/default_editor/text_tools.dart";
import "package:super_editor/src/super_textfield/infrastructure/attributed_text_editing_controller.dart";
import "package:super_text_layout/super_text_layout.dart";

/// Describes a text field to assistive technologies, such as screen readers, in the
/// same way that Flutter describes its own text fields.
///
/// Reports that the [child] is a text field, whether it has focus, its text, its
/// selection, and whether it's multiline, and provides actions to focus the field,
/// set its text and selection, move its caret, and copy, cut, and paste.
///
/// While the text field has text, the semantics of the [child] are excluded, because
/// the text is reported as this text field's value, and would otherwise be reported
/// twice. While the text field is empty, the semantics of the [child] are kept, so that
/// a hint, if one is displayed, describes the text field.
class SuperTextFieldSemantics extends StatefulWidget {
  const SuperTextFieldSemantics({
    super.key,
    required this.textController,
    required this.focusNode,
    required this.isMultiline,
    required this.textLayout,
    this.keyboardType,
    required this.child,
  });

  /// The controller that holds the text field's text and selection.
  final AttributedTextEditingController textController;

  /// The text field's focus node.
  final FocusNode focusNode;

  /// Whether the text field accepts multiple lines of text.
  final bool isMultiline;

  /// Returns the text field's text layout, which is used to move the caret by word.
  final ProseTextLayout Function() textLayout;

  /// The type of keyboard that the text field requests from the IME, which is reported
  /// as the text field's input type, e.g., an email address field.
  final TextInputType? keyboardType;

  final Widget child;

  @override
  State<SuperTextFieldSemantics> createState() => _SuperTextFieldSemanticsState();
}

class _SuperTextFieldSemanticsState extends State<SuperTextFieldSemantics> {
  @override
  void initState() {
    super.initState();
    widget.textController.addListener(_onTextFieldChange);
    widget.focusNode.addListener(_onTextFieldChange);
  }

  @override
  void didUpdateWidget(SuperTextFieldSemantics oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.textController != oldWidget.textController) {
      oldWidget.textController.removeListener(_onTextFieldChange);
      widget.textController.addListener(_onTextFieldChange);
    }
    if (widget.focusNode != oldWidget.focusNode) {
      oldWidget.focusNode.removeListener(_onTextFieldChange);
      widget.focusNode.addListener(_onTextFieldChange);
    }
  }

  @override
  void dispose() {
    widget.textController.removeListener(_onTextFieldChange);
    widget.focusNode.removeListener(_onTextFieldChange);
    super.dispose();
  }

  void _onTextFieldChange() {
    setState(() {
      // Rebuild with the latest text, selection, and focus.
    });
  }

  void _onTap() {
    if (!widget.textController.selection.isValid) {
      // Place the caret at the end of the text, like a Flutter TextField does.
      widget.textController.selection = TextSelection.collapsed(offset: widget.textController.text.length);
    }
    widget.focusNode.requestFocus();
  }

  void _onSetSelection(TextSelection selection) {
    widget.textController.selection = selection;
  }

  void _onSetText(String text) {
    widget.textController.updateTextAndSelection(
      text: AttributedText(text),
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _moveCaret({required bool upstream, required bool byWord, required bool extendSelection}) {
    widget.textController.moveCaretHorizontally(
      textLayout: widget.textLayout(),
      expandSelection: extendSelection,
      moveLeft: upstream,
      movementModifier: byWord ? MovementModifier.word : null,
    );
  }

  void _onCopy() {
    widget.textController.copySelectedTextToClipboard();
  }

  void _onCut() {
    widget.textController
      ..copySelectedTextToClipboard()
      ..deleteSelection();
  }

  void _onPaste() {
    unawaited(widget.textController.pasteClipboard());
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.textController.text;

    return _TextFieldSemantics(
      value: text.toPlainText(),
      selection: widget.textController.selection,
      hasFocus: widget.focusNode.hasFocus,
      isMultiline: widget.isMultiline,
      inputType: _inputType,
      onTap: _onTap,
      onSetSelection: _onSetSelection,
      onSetText: _onSetText,
      onMoveCaret: _moveCaret,
      onCopy: _onCopy,
      onCut: _onCut,
      onPaste: _onPaste,
      child: ExcludeSemantics(excluding: text.isNotEmpty, child: widget.child),
    );
  }

  ui.SemanticsInputType get _inputType {
    final keyboardType = widget.keyboardType;
    if (keyboardType == TextInputType.phone) {
      return ui.SemanticsInputType.phone;
    } else if (keyboardType == TextInputType.url) {
      return ui.SemanticsInputType.url;
    } else if (keyboardType == TextInputType.emailAddress) {
      return ui.SemanticsInputType.email;
    }
    return ui.SemanticsInputType.text;
  }
}

/// Reports the semantics of a text field, including its selection, which the
/// [Semantics] widget can't report.
class _TextFieldSemantics extends SingleChildRenderObjectWidget {
  const _TextFieldSemantics({
    required this.value,
    required this.selection,
    required this.hasFocus,
    required this.isMultiline,
    required this.inputType,
    required this.onTap,
    required this.onSetSelection,
    required this.onSetText,
    required this.onMoveCaret,
    required this.onCopy,
    required this.onCut,
    required this.onPaste,
    required super.child,
  });

  final String value;
  final TextSelection selection;
  final bool hasFocus;
  final bool isMultiline;
  final ui.SemanticsInputType inputType;
  final VoidCallback onTap;
  final SetSelectionHandler onSetSelection;
  final SetTextHandler onSetText;
  final _MoveCaretHandler onMoveCaret;
  final VoidCallback onCopy;
  final VoidCallback onCut;
  final VoidCallback onPaste;

  @override
  _RenderTextFieldSemantics createRenderObject(BuildContext context) {
    return _RenderTextFieldSemantics(
      value: value,
      selection: selection,
      hasFocus: hasFocus,
      isMultiline: isMultiline,
      inputType: inputType,
      textDirection: _textDirection(context),
      onTap: onTap,
      onSetSelection: onSetSelection,
      onSetText: onSetText,
      onMoveCaret: onMoveCaret,
      onCopy: onCopy,
      onCut: onCut,
      onPaste: onPaste,
    );
  }

  @override
  void updateRenderObject(BuildContext context, _RenderTextFieldSemantics renderObject) {
    renderObject
      ..value = value
      ..selection = selection
      ..hasFocus = hasFocus
      ..isMultiline = isMultiline
      ..inputType = inputType
      ..textDirection = _textDirection(context)
      ..onTap = onTap
      ..onSetSelection = onSetSelection
      ..onSetText = onSetText
      ..onMoveCaret = onMoveCaret
      ..onCopy = onCopy
      ..onCut = onCut
      ..onPaste = onPaste;
  }

  /// The direction of the text field's content, or the ambient direction when the
  /// text field is empty.
  TextDirection _textDirection(BuildContext context) {
    return value.isEmpty ? Directionality.of(context) : getParagraphDirection(value);
  }
}

typedef _MoveCaretHandler =
    void Function({required bool upstream, required bool byWord, required bool extendSelection});

class _RenderTextFieldSemantics extends RenderProxyBox {
  _RenderTextFieldSemantics({
    required this._value,
    required this._selection,
    required this._hasFocus,
    required this._isMultiline,
    required this._inputType,
    required this._textDirection,
    required this.onTap,
    required this.onSetSelection,
    required this.onSetText,
    required this.onMoveCaret,
    required this.onCopy,
    required this.onCut,
    required this.onPaste,
  });

  String get value => _value;
  String _value;
  set value(String newValue) {
    if (newValue == _value) {
      return;
    }
    _value = newValue;
    markNeedsSemanticsUpdate();
  }

  TextSelection get selection => _selection;
  TextSelection _selection;
  set selection(TextSelection newValue) {
    if (newValue == _selection) {
      return;
    }
    _selection = newValue;
    markNeedsSemanticsUpdate();
  }

  bool get hasFocus => _hasFocus;
  bool _hasFocus;
  set hasFocus(bool newValue) {
    if (newValue == _hasFocus) {
      return;
    }
    _hasFocus = newValue;
    markNeedsSemanticsUpdate();
  }

  bool get isMultiline => _isMultiline;
  bool _isMultiline;
  set isMultiline(bool newValue) {
    if (newValue == _isMultiline) {
      return;
    }
    _isMultiline = newValue;
    markNeedsSemanticsUpdate();
  }

  ui.SemanticsInputType get inputType => _inputType;
  ui.SemanticsInputType _inputType;
  set inputType(ui.SemanticsInputType newValue) {
    if (newValue == _inputType) {
      return;
    }
    _inputType = newValue;
    markNeedsSemanticsUpdate();
  }

  TextDirection get textDirection => _textDirection;
  TextDirection _textDirection;
  set textDirection(TextDirection newValue) {
    if (newValue == _textDirection) {
      return;
    }
    _textDirection = newValue;
    markNeedsSemanticsUpdate();
  }

  // The callbacks belong to a single State object, so they don't change in a way
  // that affects which actions are available. Changes in availability come from the
  // properties above, which mark semantics as needing an update.
  VoidCallback onTap;
  SetSelectionHandler onSetSelection;
  SetTextHandler onSetText;
  _MoveCaretHandler onMoveCaret;
  VoidCallback onCopy;
  VoidCallback onCut;
  VoidCallback onPaste;

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);

    config
      ..isSemanticBoundary = true
      // Merge the semantics of the text field's content into this node, so that a hint,
      // which is only displayed while the text field is empty, describes this node.
      ..isMergingSemanticsOfDescendants = true
      ..isTextField = true
      ..isFocused = _hasFocus
      ..isEnabled = true
      ..isMultiline = _isMultiline
      ..inputType = _inputType
      ..value = _value
      ..textDirection = _textDirection
      ..onTap = onTap;

    if (_hasFocus) {
      config
        ..onSetSelection = onSetSelection
        ..onSetText = onSetText
        ..onPaste = onPaste;

      if (!_selection.isCollapsed) {
        config
          ..onCopy = onCopy
          ..onCut = onCut;
      }
    }

    if (_selection.isValid) {
      config.textSelection = _selection;

      if (_selection.extentOffset > 0) {
        config
          ..onMoveCursorBackwardByCharacter = (bool extendSelection) {
            onMoveCaret(upstream: true, byWord: false, extendSelection: extendSelection);
          }
          ..onMoveCursorBackwardByWord = (bool extendSelection) {
            onMoveCaret(upstream: true, byWord: true, extendSelection: extendSelection);
          };
      }
      if (_selection.extentOffset < _value.length) {
        config
          ..onMoveCursorForwardByCharacter = (bool extendSelection) {
            onMoveCaret(upstream: false, byWord: false, extendSelection: extendSelection);
          }
          ..onMoveCursorForwardByWord = (bool extendSelection) {
            onMoveCaret(upstream: false, byWord: true, extendSelection: extendSelection);
          };
      }
    }
  }
}
