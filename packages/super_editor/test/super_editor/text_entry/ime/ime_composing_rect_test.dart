import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_editor_test.dart";

void main() {
  group("IME input > reports composing rect >", () {
    testWidgetsOnAllPlatforms("at the caret when there's no composing region", (tester) async {
      await tester
          .createDocument() //
          .withSingleParagraph()
          .withInputSource(TextInputSource.ime)
          .pump();

      await tester.placeCaretInParagraph("1", 5);
      await tester.pump();

      final caretRect = _lastReportedRect(tester, "TextInput.setCaretRect");
      final composingRect = _lastReportedRect(tester, "TextInput.setMarkedTextRect");

      // Ensure the caret isn't at the editor's origin, so that this test can't
      // pass by reporting a rect at the origin.
      expect(caretRect.left, greaterThan(0));

      // Ensure the composing rect is the caret rect, so that IME popovers on
      // platforms that use the composing rect, such as Windows, appear at the caret.
      expect(composingRect, caretRect);
    });

    testWidgetsOnAllPlatforms("around the composing region", (tester) async {
      final testContext = await tester
          .createDocument() //
          .withSingleParagraph()
          .withInputSource(TextInputSource.ime)
          .pump();

      await tester.placeCaretInParagraph("1", 11);

      // Compose the word "ipsum".
      const composingStart = DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 6));
      const composingEnd = DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 11));
      testContext.editor.execute([
        const ChangeComposingRegionRequest(
          DocumentRange(start: composingStart, end: composingEnd),
        ),
      ]);

      // SuperEditor reports IME rects at the end of every frame. Changing the composing
      // region doesn't necessarily schedule a frame, and the test binding only runs a
      // frame when one is scheduled, so schedule one. In a real app, the IME changes the
      // composing region along with the text, which schedules a frame.
      tester.binding.scheduleFrame();
      await tester.pump();

      final caretRect = _lastReportedRect(tester, "TextInput.setCaretRect");
      final composingRect = _lastReportedRect(tester, "TextInput.setMarkedTextRect");

      // The IME reports rects in the editor's viewport space, while the document layout
      // reports rects in its own space. Both spaces are offset by the same amount, so
      // use the caret to find the offset between them.
      final documentLayout = SuperEditorInspector.findDocumentLayout();
      final caretRectInDocumentSpace = documentLayout.getRectForPosition(composingEnd)!;
      final composingRectInDocumentSpace = documentLayout.getRectForSelection(composingStart, composingEnd)!;
      final expectedComposingRect = composingRectInDocumentSpace.shift(
        caretRect.topLeft - caretRectInDocumentSpace.topLeft,
      );

      // Ensure the composing rect surrounds the composing region, rather than the caret.
      expect(composingRect, isNot(caretRect));
      expect(composingRect, expectedComposingRect);
    });
  });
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
