import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_text_field_test.dart";

void main() {
  group("SuperTextField > IME input > reports composing rect >", () {
    testWidgetsOnDesktop("at the caret when there's no composing region", (tester) async {
      await _pumpSuperTextField(tester, AttributedTextEditingController(text: AttributedText("Lorem ipsum dolor")));

      await tester.placeCaretInSuperTextField(5);
      await tester.pump();

      final caretRect = _lastReportedRect(tester, "TextInput.setCaretRect");
      final composingRect = _lastReportedRect(tester, "TextInput.setMarkedTextRect");

      // Ensure the caret isn't at the text field's origin, so that this test can't
      // pass by reporting a rect at the origin.
      expect(caretRect.left, greaterThan(0));

      // Ensure the composing rect is the caret rect, so that IME popovers on
      // platforms that use the composing rect, such as Windows, appear at the caret.
      expect(composingRect, caretRect);
    });

    testWidgetsOnDesktop("around the composing region", (tester) async {
      final controller = AttributedTextEditingController(text: AttributedText("Lorem ipsum dolor"));
      await _pumpSuperTextField(tester, controller);

      await tester.placeCaretInSuperTextField(11);

      // Compose the word "ipsum".
      controller.composingRegion = const TextRange(start: 6, end: 11);

      // SuperTextField reports IME rects at the end of every frame. Changing the composing
      // region doesn't necessarily schedule a frame, and the test binding only runs a
      // frame when one is scheduled, so schedule one. In a real app, the IME changes the
      // composing region along with the text, which schedules a frame.
      tester.binding.scheduleFrame();
      await tester.pump();

      final caretRect = _lastReportedRect(tester, "TextInput.setCaretRect");
      final composingRect = _lastReportedRect(tester, "TextInput.setMarkedTextRect");

      // The IME reports rects in the text field's space, while the text layout reports
      // rects in its own space. Both spaces are offset by the same amount, so use the
      // caret to find the offset between them.
      final textLayout = SuperTextFieldInspector.findProseTextLayout();
      final caretOffsetInTextLayoutSpace = textLayout.getOffsetForCaret(const TextPosition(offset: 11));
      final composingBoxes = textLayout.getBoxesForSelection(const TextSelection(baseOffset: 6, extentOffset: 11));
      expect(composingBoxes, hasLength(1));
      final expectedComposingRect = composingBoxes.first.toRect().shift(
            caretRect.topLeft - caretOffsetInTextLayoutSpace,
          );

      // Ensure the composing rect surrounds the composing region, rather than the caret.
      expect(composingRect, isNot(caretRect));
      expect(composingRect, expectedComposingRect);
    });
  });
}

Future<void> _pumpSuperTextField(WidgetTester tester, AttributedTextEditingController controller) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            child: SuperTextField(
              textController: controller,
              inputSource: TextInputSource.ime,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Returns the rect that was most recently sent to the platform for the given
/// IME [method], e.g., "TextInput.setCaretRect".
///
/// Flutter only sends a rect to the platform when it changes, so the most recent
/// call holds the rect the platform currently has, even if it was sent several
/// frames ago.
Rect _lastReportedRect(WidgetTester tester, String method) {
  final call = tester.testTextInput.log.lastWhere((call) => call.method == method);
  final rect = call.arguments as Map;
  return Rect.fromLTWH(
    (rect["x"] as num).toDouble(),
    (rect["y"] as num).toDouble(),
    (rect["width"] as num).toDouble(),
    (rect["height"] as num).toDouble(),
  );
}
