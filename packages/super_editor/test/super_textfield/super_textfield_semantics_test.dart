import "dart:ui" as ui;

import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

void main() {
  group("SuperTextField > semantics >", () {
    group("describes", () {
      _testWidgetsWithSemanticsOnAllPlatforms("an empty, unfocused text field", (tester) async {
        await _pumpTextField(tester);

        expect(
          _textFieldSemantics(),
          isSemantics(
            isTextField: true,
            isFocusable: true,
            isFocused: false,
            hasEnabledState: true,
            isEnabled: true,
            isMultiline: false,
            value: "",
            inputType: ui.SemanticsInputType.text,
            hasTapAction: true,
            // Editing actions are only available while the text field has focus.
            hasSetTextAction: false,
            hasSetSelectionAction: false,
            hasPasteAction: false,
          ),
        );
      });

      _testWidgetsWithSemanticsOnAllPlatforms("the hint of an empty text field", (tester) async {
        await _pumpTextField(tester, hintBuilder: (context) => const Text("Enter your name"));

        // Ensure the hint describes the text field itself, rather than being reported
        // separately from it.
        expect(_textFieldSemantics(), isSemantics(isTextField: true, label: "Enter your name", value: ""));
      });

      _testWidgetsWithSemanticsOnAllPlatforms("the text as the value, without also reporting it as a label", (tester) async {
        await _pumpTextField(tester, text: "Hello world");

        expect(_textFieldSemantics(), isSemantics(isTextField: true, value: "Hello world", label: ""));
      });

      _testWidgetsWithSemanticsOnAllPlatforms("the latest text, after it changes", (tester) async {
        final (controller, _) = await _pumpTextField(tester, text: "Hello");

        controller.text = AttributedText("Hello world");
        await tester.pump();

        expect(_textFieldSemantics(), isSemantics(value: "Hello world"));
      });

      _testWidgetsWithSemanticsOnAllPlatforms("a multiline text field", (tester) async {
        await _pumpTextField(tester, maxLines: null);

        expect(_textFieldSemantics(), isSemantics(isTextField: true, isMultiline: true));
      });

      _testWidgetsWithSemanticsOnAllPlatforms("the input type of the requested keyboard", (tester) async {
        await _pumpTextField(tester, keyboardType: TextInputType.emailAddress);

        expect(_textFieldSemantics(), isSemantics(inputType: ui.SemanticsInputType.email));
      });

      _testWidgetsWithSemanticsOnAllPlatforms("focus, selection, and the editing actions of a caret in the middle", (tester) async {
        final (controller, focusNode) = await _pumpTextField(tester, text: "Hello world");

        focusNode.requestFocus();
        controller.selection = const TextSelection.collapsed(offset: 5);
        await tester.pump();

        expect(
          _textFieldSemantics(),
          isSemantics(
            isFocused: true,
            hasSetTextAction: true,
            hasSetSelectionAction: true,
            hasPasteAction: true,
            hasMoveCursorBackwardByCharacterAction: true,
            hasMoveCursorBackwardByWordAction: true,
            hasMoveCursorForwardByCharacterAction: true,
            hasMoveCursorForwardByWordAction: true,
            // There's no selected text to copy or cut.
            hasCopyAction: false,
            hasCutAction: false,
          ),
        );
        expect(_textFieldSemanticsData().textSelection, const TextSelection.collapsed(offset: 5));
      });

      _testWidgetsWithSemanticsOnAllPlatforms("only the caret movements that are possible", (tester) async {
        final (controller, focusNode) = await _pumpTextField(tester, text: "Hello");

        focusNode.requestFocus();
        controller.selection = const TextSelection.collapsed(offset: 0);
        await tester.pump();

        // Ensure the caret can only move forward from the start of the text.
        expect(
          _textFieldSemantics(),
          isSemantics(
            hasMoveCursorBackwardByCharacterAction: false,
            hasMoveCursorBackwardByWordAction: false,
            hasMoveCursorForwardByCharacterAction: true,
            hasMoveCursorForwardByWordAction: true,
          ),
        );

        controller.selection = const TextSelection.collapsed(offset: 5);
        await tester.pump();

        // Ensure the caret can only move backward from the end of the text.
        expect(
          _textFieldSemantics(),
          isSemantics(
            hasMoveCursorBackwardByCharacterAction: true,
            hasMoveCursorBackwardByWordAction: true,
            hasMoveCursorForwardByCharacterAction: false,
            hasMoveCursorForwardByWordAction: false,
          ),
        );
      });

      _testWidgetsWithSemanticsOnAllPlatforms("copy and cut actions for selected text", (tester) async {
        final (controller, focusNode) = await _pumpTextField(tester, text: "Hello world");

        focusNode.requestFocus();
        controller.selection = const TextSelection(baseOffset: 0, extentOffset: 5);
        await tester.pump();

        expect(_textFieldSemantics(), isSemantics(hasCopyAction: true, hasCutAction: true));
        expect(_textFieldSemanticsData().textSelection, const TextSelection(baseOffset: 0, extentOffset: 5));
      });
    });

    group("performs", () {
      _testWidgetsWithSemanticsOnAllPlatforms("a tap, which focuses the text field with the caret at the end", (tester) async {
        final (controller, focusNode) = await _pumpTextField(tester, text: "Hello");

        tester.semantics.tap(_textFieldFinder());
        await tester.pump();

        expect(focusNode.hasFocus, isTrue);
        expect(controller.selection, const TextSelection.collapsed(offset: 5));
      });

      _testWidgetsWithSemanticsOnAllPlatforms("set text, which replaces the text and places the caret at the end", (tester) async {
        final (controller, focusNode) = await _pumpTextField(tester, text: "Hello");
        focusNode.requestFocus();
        controller.selection = const TextSelection.collapsed(offset: 0);
        await tester.pump();

        tester.semantics.setText(_textFieldFinder(), "Goodbye");
        await tester.pump();

        expect(controller.text.toPlainText(), "Goodbye");
        expect(controller.selection, const TextSelection.collapsed(offset: 7));
        expect(_textFieldSemantics(), isSemantics(value: "Goodbye"));
      });

      _testWidgetsWithSemanticsOnAllPlatforms("set selection", (tester) async {
        final (controller, focusNode) = await _pumpTextField(tester, text: "Hello world");
        focusNode.requestFocus();
        controller.selection = const TextSelection.collapsed(offset: 0);
        await tester.pump();

        tester.semantics.setSelection(_textFieldFinder(), base: 6, extent: 11);
        await tester.pump();

        expect(controller.selection, const TextSelection(baseOffset: 6, extentOffset: 11));
      });

      _testWidgetsWithSemanticsOnAllPlatforms("caret movement forward, by character and by word", (tester) async {
        final (controller, focusNode) = await _pumpTextField(tester, text: "Hello world");
        focusNode.requestFocus();
        controller.selection = const TextSelection.collapsed(offset: 0);
        await tester.pump();

        tester.semantics.moveCursorForwardByCharacter(_textFieldFinder());
        await tester.pump();
        expect(controller.selection, const TextSelection.collapsed(offset: 1));

        tester.semantics.moveCursorForwardByWord(_textFieldFinder());
        await tester.pump();
        expect(controller.selection, const TextSelection.collapsed(offset: 5));

        // Ensure the selection expands when the movement modifies the selection.
        tester.semantics.moveCursorForwardByCharacter(_textFieldFinder(), shouldModifySelection: true);
        await tester.pump();
        expect(controller.selection, const TextSelection(baseOffset: 5, extentOffset: 6));
      });

      _testWidgetsWithSemanticsOnAllPlatforms("caret movement backward, by character and by word", (tester) async {
        final (controller, focusNode) = await _pumpTextField(tester, text: "Hello world");
        focusNode.requestFocus();
        controller.selection = const TextSelection.collapsed(offset: 11);
        await tester.pump();

        tester.semantics.moveCursorBackwardByCharacter(_textFieldFinder());
        await tester.pump();
        expect(controller.selection, const TextSelection.collapsed(offset: 10));

        tester.semantics.moveCursorBackwardByWord(_textFieldFinder());
        await tester.pump();
        expect(controller.selection, const TextSelection.collapsed(offset: 6));

        // Ensure the selection expands when the movement modifies the selection.
        tester.semantics.moveCursorBackwardByWord(_textFieldFinder(), shouldModifySelection: true);
        await tester.pump();
        expect(controller.selection, const TextSelection(baseOffset: 6, extentOffset: 0));
      });

      _testWidgetsWithSemanticsOnAllPlatforms("copy, cut, and paste", (tester) async {
        final clipboard = _FakeClipboard(tester);
        final (controller, focusNode) = await _pumpTextField(tester, text: "Hello world");
        focusNode.requestFocus();
        controller.selection = const TextSelection(baseOffset: 0, extentOffset: 5);
        await tester.pump();

        tester.semantics.copy(_textFieldFinder());
        await tester.pump();
        expect(clipboard.text, "Hello");
        expect(controller.text.toPlainText(), "Hello world");

        tester.semantics.cut(_textFieldFinder());
        await tester.pump();
        expect(clipboard.text, "Hello");
        expect(controller.text.toPlainText(), " world");

        controller.selection = const TextSelection.collapsed(offset: 6);
        await tester.pump();
        tester.semantics.paste(_textFieldFinder());
        await tester.pumpAndSettle();
        expect(controller.text.toPlainText(), " worldHello");
      });
    });
  });
}

/// Runs [test] on all platforms, with semantics enabled.
void _testWidgetsWithSemanticsOnAllPlatforms(String description, WidgetTesterCallback test) {
  testWidgetsOnAllPlatforms(description, (tester) async {
    final semanticsHandle = tester.ensureSemantics();
    try {
      await test(tester);
    } finally {
      semanticsHandle.dispose();
    }
  });
}

/// Pumps a [SuperTextField] with the given configuration.
///
/// Returns the text field's controller and focus node.
Future<(AttributedTextEditingController, FocusNode)> _pumpTextField(
  WidgetTester tester, {
  String text = "",
  WidgetBuilder? hintBuilder,
  int? maxLines = 1,
  TextInputType? keyboardType,
}) async {
  final controller = AttributedTextEditingController(text: AttributedText(text));
  final focusNode = FocusNode();
  addTearDown(focusNode.dispose);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            child: SuperTextField(
              textController: controller,
              focusNode: focusNode,
              hintBuilder: hintBuilder,
              hintBehavior: HintBehavior.displayHintUntilTextEntered,
              maxLines: maxLines,
              imeConfiguration: keyboardType != null ? TextInputConfiguration(inputType: keyboardType) : null,
            ),
          ),
        ),
      ),
    ),
  );

  return (controller, focusNode);
}

/// Finds the semantics node that describes the text field.
SemanticsFinder _textFieldFinder() => find.semantics.byFlag(SemanticsFlag.isTextField);

SemanticsNode _textFieldSemantics() => _textFieldFinder().evaluate().single;

SemanticsData _textFieldSemanticsData() => _textFieldSemantics().getSemanticsData();

/// Replaces the platform clipboard for the rest of the test.
class _FakeClipboard {
  _FakeClipboard(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      switch (call.method) {
        case "Clipboard.setData":
          text = (call.arguments as Map<Object?, Object?>)["text"] as String?;
          return null;
        case "Clipboard.getData":
          return {"text": text};
        default:
          return null;
      }
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
  }

  String? text;
}
