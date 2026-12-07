import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_goldens/flutter_test_goldens.dart";
import "package:flutter_test_goldens/golden_bricks.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_editor_test.dart";

void main() {
  group("SuperEditor > iOS > caret dragging >", () {
    testGoldenSceneOnIOS("glides over characters, shows ghost caret beyond line, and snaps back on release",
        (tester) async {
      late TestGesture activeGesture;
      late double startCaretX;
      late double endOfLineX;
      late double currentX;

      await Timeline(
        "SuperEditor - iOS Caret Drag",
        fileName: "supereditor_ios_caret-drag",
        windowSize: const Size(360, 220),
        layout: const ColumnSceneLayout(),
        itemScaffold: _editorItemScaffold,
      )
          .setup((tester) async {
            await tester //
                .createDocument()
                .withCustomContent(
                  MutableDocument(
                    nodes: [
                      ParagraphNode(
                        id: "1",
                        text: AttributedText("Drag me"),
                      ),
                    ],
                  ),
                )
                .useStylesheet(
                  defaultStylesheet.copyWith(
                    documentPadding: const EdgeInsets.only(top: 108, left: 24, right: 24),
                    addRulesAfter: [
                      StyleRule(
                        BlockSelector.all,
                        (doc, docNode) => {
                          Styles.textStyle: const TextStyle(
                            color: Colors.black,
                            fontFamily: goldenBricks,
                            fontSize: 24,
                            height: 1.2,
                          ),
                        },
                      ),
                    ],
                  ),
                )
                .withCustomWidgetTreeBuilder((superEditor) {
                  return GoldenImageBounds(
                    child: MaterialApp(
                      debugShowCheckedModeBanner: false,
                      home: Scaffold(
                        backgroundColor: Colors.white,
                        body: superEditor,
                      ),
                    ),
                  );
                })
                .pump();

            await tester.placeCaretInParagraph("1", 0);
          })
          .takePhoto("1. At rest (snapped)")
          .modifyScene((tester, testContext) async {
            final documentLayout = SuperEditorInspector.findDocumentLayout();
            final startCaretRect = documentLayout.getEdgeForPosition(
              const DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
            )!;
            final char3Rect = documentLayout.getEdgeForPosition(
              const DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 3)),
            )!;
            final char4Rect = documentLayout.getEdgeForPosition(
              const DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 4)),
            )!;
            final endOfLineRect = documentLayout.getEdgeForPosition(
              const DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 7)),
            )!;

            startCaretX = startCaretRect.left;
            endOfLineX = endOfLineRect.left;

            // Drag right into the middle of the 'g' character (between offset 3 and 4).
            final midCharX = (char3Rect.left + char4Rect.left) / 2;
            final globalCaretStart = documentLayout.getAncestorOffsetFromDocumentOffset(startCaretRect.center);

            activeGesture = await tester.startGesture(globalCaretStart);
            await tester.pump();

            await activeGesture.moveBy(Offset(midCharX - startCaretX, 0));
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

Widget _editorItemScaffold(WidgetTester tester, Widget content) {
  return GoldenSceneBounds(
    child: content,
  );
}
