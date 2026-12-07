import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_goldens/flutter_test_goldens.dart";
import "package:flutter_test_goldens/golden_bricks.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_text_field_test.dart";
import "package:super_text_layout/super_text_layout.dart";

void main() {
  group("SuperTextField > iOS > caret dragging >", () {
    testGoldenSceneOnIOS("glides over characters, shows ghost caret beyond line, and snaps back on release",
        (tester) async {
      late TestGesture activeGesture;
      late double startCaretX;
      late double endOfLineX;
      late double currentX;

      await Timeline(
        "SuperTextField - iOS Caret Drag",
        fileName: "super-textfield_ios_caret-drag",
        windowSize: const Size(360, 180),
        layout: const ColumnSceneLayout(),
        itemScaffold: _textFieldItemScaffold,
      )
          .setup((tester) async {
            final controller = AttributedTextEditingController(
              text: AttributedText("Drag me"),
            );

            await tester.pumpWidget(
              GoldenImageBounds(
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  home: Scaffold(
                    backgroundColor: Colors.white,
                    body: Padding(
                      padding: const EdgeInsets.only(top: 100, left: 24, right: 24),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F7),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: SuperTextField(
                          textController: controller,
                          textStyleBuilder: (_) => const TextStyle(
                            color: Colors.black,
                            fontFamily: goldenBricks,
                            fontSize: 24,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );

            await tester.placeCaretInSuperTextField(0);
          })
          .takePhoto("1. At rest (snapped)")
          .modifyScene((tester, testContext) async {
            final textLayout = SuperTextFieldInspector.findProseTextLayout();
            final startCaretOffset = textLayout.getOffsetForCaret(const TextPosition(offset: 0));
            final startCaretHeight = textLayout.getHeightForCaret(const TextPosition(offset: 0)) ??
                textLayout.getLineHeightAtPosition(const TextPosition(offset: 0));
            final char3Offset = textLayout.getOffsetForCaret(const TextPosition(offset: 3));
            final char4Offset = textLayout.getOffsetForCaret(const TextPosition(offset: 4));
            final endOfLineOffset = textLayout.getOffsetForCaret(const TextPosition(offset: 7));

            startCaretX = startCaretOffset.dx;
            endOfLineX = endOfLineOffset.dx;

            // Drag right into the middle of the 'g' character (between offset 3 and 4).
            final midCharX = (char3Offset.dx + char4Offset.dx) / 2;
            final dragDeltaX = midCharX - startCaretX;

            final textOrigin = tester.getTopLeft(find.byType(SuperText));
            final globalCaretCenter = textOrigin + startCaretOffset + Offset(0, startCaretHeight / 2);

            activeGesture = await tester.startGesture(globalCaretCenter);
            await tester.pump();

            // Move in two steps so PanGestureRecognizer crosses touch slop and updates cleanly.
            await activeGesture.moveBy(Offset(dragDeltaX / 2, 0));
            await tester.pump();
            await activeGesture.moveBy(Offset(dragDeltaX / 2, 0));
            currentX = midCharX;
            await tester.pump();
            // Finish the 180ms magnifier entrance animation so the magnifier is fully visible.
            await tester.pump(const Duration(milliseconds: 200));
            await tester.pump();
          })
          .takePhoto("2. Dragging over character")
          .modifyScene((tester, testContext) async {
            // Drag far beyond the end of "Drag me" (past the 30px near-text threshold).
            final targetBeyondLineX = endOfLineX + 90;

            await activeGesture.moveBy(Offset(targetBeyondLineX - currentX, 0));
            currentX = targetBeyondLineX;
            await tester.pump();
            // Pump past the 150ms ghost caret fade-in animation so it is fully visible.
            await tester.pump(const Duration(milliseconds: 200));
            await tester.pump();
          })
          .takePhoto("3. Dragged beyond line (ghost caret faded in)")
          .modifyScene((tester, testContext) async {
            // Pull back within the 30px near-text threshold (20px past end of line)
            // and capture halfway through the 150ms ghost caret fade-out.
            final targetNearLineX = endOfLineX + 20;

            await activeGesture.moveBy(Offset(targetNearLineX - currentX, 0));
            currentX = targetNearLineX;
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 75));
            await tester.pump();
          })
          .takePhoto("4. Returning near line (ghost fading out)")
          .modifyScene((tester, testContext) async {
            // Finish the ghost caret fade-out while still holding the caret 20px past the line.
            await tester.pump(const Duration(milliseconds: 100));
            await tester.pump();
          })
          .takePhoto("5. Returned near line (ghost hidden)")
          .modifyScene((tester, testContext) async {
            // Release the finger and capture halfway through the 100ms snap-back animation.
            await activeGesture.up();
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));
            await tester.pump();
          })
          .takePhoto("6. Released (animating snap-back)")
          .modifyScene((tester, testContext) async {
            await tester.pumpAndSettle();
          })
          .takePhoto("7. Settled (snapped)")
          .run(tester);
    });
  });
}

Widget _textFieldItemScaffold(WidgetTester tester, Widget content) {
  return GoldenSceneBounds(
    child: content,
  );
}
