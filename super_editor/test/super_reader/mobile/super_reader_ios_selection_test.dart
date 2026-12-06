import "package:flutter/gestures.dart";
import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:super_editor/src/infrastructure/platforms/ios/selection_handles.dart";
import "package:super_editor/src/test/super_editor_test/supereditor_robot.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_reader_test.dart";

import "../../test_tools.dart";

void main() {
  group("SuperReader mobile selection >", () {
    group("iOS >", () {
      group("long press >", () {
        testWidgetsOnIos("selects word under finger", (tester) async {
          await tester
              .createDocument()
              // "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod...",
              .withSingleParagraph()
              .withiOSToolbarBuilder((context, mobileToolbarKey, focalPoint) =>
                  IOSTextEditingFloatingToolbar(key: mobileToolbarKey, focalPoint: focalPoint))
              .pump();

          // Ensure that no overlay controls are visible.
          expect(find.byType(IOSSelectionHandle), findsNothing);
          expect(find.byType(IOSTextEditingFloatingToolbar), findsNothing);
          expect(find.byType(IOSRoundedRectangleMagnifyingGlass), findsNothing);

          // Long press on the middle of "conse|ctetur"
          await tester.longPressInParagraph("1", 33);
          await tester.pumpAndSettle();

          // Ensure the word was selected.
          expect(SuperReaderInspector.findDocumentSelection(), isNotNull);
          expect(
            SuperReaderInspector.findDocumentSelection(),
            const DocumentSelection(
              base: DocumentPosition(
                nodeId: "1",
                nodePosition: TextNodePosition(offset: 28),
              ),
              extent: DocumentPosition(
                nodeId: "1",
                nodePosition: TextNodePosition(offset: 39),
              ),
            ),
          );

          // Ensure the drag handles and toolbar are visible, but the magnifier isn't.
          expect(find.byType(IOSSelectionHandle), findsNWidgets(2));
          expect(find.byType(IOSTextEditingFloatingToolbar), findsOneWidget);
          expect(find.byType(IOSRoundedRectangleMagnifyingGlass), findsNothing);
        });

        testWidgetsOnIos("over handle does nothing", (tester) async {
          await tester
              .createDocument()
              // "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod...",
              .withSingleParagraph()
              .withiOSToolbarBuilder((context, mobileToolbarKey, focalPoint) =>
                  IOSTextEditingFloatingToolbar(key: mobileToolbarKey, focalPoint: focalPoint))
              .pump();

          // Long press on the middle of "do|lor".
          await tester.longPressInParagraph("1", 14);
          await tester.pumpAndSettle();

          // Ensure the word was selected.
          const wordSelection = DocumentSelection(
            base: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 12),
            ),
            extent: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 17),
            ),
          );

          expect(SuperReaderInspector.findDocumentSelection(), isNotNull);
          expect(SuperReaderInspector.findDocumentSelection(), wordSelection);

          // Long-press near the upstream handle, but just before the selected word.
          await tester.longPressInParagraph("1", 11);
          await tester.pumpAndSettle();

          // Ensure that the selection didn't change.
          expect(SuperReaderInspector.findDocumentSelection(), wordSelection);

          // Long-press near the downstream handle, but just after the selected word.
          await tester.longPressInParagraph("1", 18);
          await tester.pumpAndSettle();

          // Ensure that the selection didn't change.
          expect(SuperReaderInspector.findDocumentSelection(), wordSelection);
        });

        testWidgetsOnIos("selects by word when dragging upstream and then back downstream", (tester) async {
          await tester
              .createDocument()
              // "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod...",
              .withSingleParagraph()
              .withiOSToolbarBuilder((context, mobileToolbarKey, focalPoint) =>
                  IOSTextEditingFloatingToolbar(key: mobileToolbarKey, focalPoint: focalPoint))
              .pump();

          // Long press on the middle of "do|lor".
          final gesture = await tester.longPressDownInParagraph("1", 14);
          await tester.pumpAndSettle();

          // Ensure the word was selected.
          const wordSelection = DocumentSelection(
            base: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 12),
            ),
            extent: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 17),
            ),
          );
          expect(SuperReaderInspector.findDocumentSelection(), wordSelection);

          // Ensure the drag handles and magnifier are visible, but the toolbar isn't.
          expect(find.byType(IOSSelectionHandle), findsNWidgets(2));
          expect(find.byType(IOSRoundedRectangleMagnifyingGlass), findsOneWidget);
          expect(find.byType(IOSTextEditingFloatingToolbar), findsNothing);

          // Drag upstream to the end of the previous word.
          // "Lorem ipsu|m dolor sit amet"
          //            ^ position 10
          //
          // We do this with manual distances because the attempt to look up character
          // offsets was producing unpredictable results.
          const dragIncrementCount = 10;
          const upstreamDragDistance = -130 / dragIncrementCount;
          for (var i = 0; i < dragIncrementCount; i += 1) {
            await gesture.moveBy(const Offset(upstreamDragDistance, 0));
            await tester.pump();
          }

          // Ensure the original word and upstream word are both selected.
          expect(
            SuperReaderInspector.findDocumentSelection(),
            const DocumentSelection(
              base: DocumentPosition(
                nodeId: "1",
                nodePosition: TextNodePosition(offset: 6),
              ),
              extent: DocumentPosition(
                nodeId: "1",
                nodePosition: TextNodePosition(offset: 17),
              ),
            ),
          );

          // Drag back towards the original long-press offset.
          //
          // We do this with manual distances because the attempt to look up character
          // offsets was producing unpredictable results.
          const downstreamDragDistance = 100 / dragIncrementCount;
          for (var i = 0; i < dragIncrementCount; i += 1) {
            await gesture.moveBy(const Offset(downstreamDragDistance, 0));
            await tester.pump();
          }

          // Ensure that only the original word is selected.
          expect(SuperReaderInspector.findDocumentSelection(), wordSelection);

          // Release the gesture so the test system doesn't complain.
          await gesture.up();
        });

        testWidgetsOnIos("selects by word when dragging downstream and then back upstream", (tester) async {
          await tester
              .createDocument()
              // "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod...",
              .withSingleParagraph()
              .withiOSToolbarBuilder((context, mobileToolbarKey, focalPoint) =>
                  IOSTextEditingFloatingToolbar(key: mobileToolbarKey, focalPoint: focalPoint))
              .pump();

          // Long press on the middle of "do|lor".
          final gesture = await tester.longPressDownInParagraph("1", 14);
          await tester.pumpAndSettle();

          // Ensure the word was selected.
          const wordSelection = DocumentSelection(
            base: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 12),
            ),
            extent: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 17),
            ),
          );
          expect(SuperReaderInspector.findDocumentSelection(), wordSelection);

          // Ensure the drag handles and magnifier are visible, but the toolbar isn't.
          expect(find.byType(IOSSelectionHandle), findsNWidgets(2));
          expect(find.byType(IOSRoundedRectangleMagnifyingGlass), findsOneWidget);
          expect(find.byType(IOSTextEditingFloatingToolbar), findsNothing);

          // Drag downstream to the beginning of the next word.
          // "Lorem ipsum dolor s|it amet"
          //                     ^ position 19
          //
          // We do this with manual distances because the attempt to look up character
          // offsets was producing unpredictable results.
          const dragIncrementCount = 10;
          const downstreamDragDistance = 80 / dragIncrementCount;
          for (var i = 0; i < dragIncrementCount; i += 1) {
            await gesture.moveBy(const Offset(downstreamDragDistance, 0));
            await tester.pump();
          }

          // Ensure the original word and downstream word are both selected.
          expect(
            SuperReaderInspector.findDocumentSelection(),
            const DocumentSelection(
              base: DocumentPosition(
                nodeId: "1",
                nodePosition: TextNodePosition(offset: 12),
              ),
              extent: DocumentPosition(
                nodeId: "1",
                nodePosition: TextNodePosition(offset: 21),
              ),
            ),
          );

          // Drag back towards the original long-press offset.
          //
          // We do this with manual distances because the attempt to look up character
          // offsets was producing unpredictable results.
          const upstreamDragDistance = -40 / dragIncrementCount;
          for (var i = 0; i < dragIncrementCount; i += 1) {
            await gesture.moveBy(const Offset(upstreamDragDistance, 0));
            await tester.pump();
          }

          // Ensure that only the original word is selected.
          expect(SuperReaderInspector.findDocumentSelection(), wordSelection);

          // Release the gesture so the test system doesn't complain.
          await gesture.up();
        });

        testWidgetsOnIos("shows the toolbar and hides the magnifier when a drag ends", (tester) async {
          await tester
              .createDocument()
              // "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod...",
              .withSingleParagraph()
              .withiOSToolbarBuilder((context, mobileToolbarKey, focalPoint) =>
                  IOSTextEditingFloatingToolbar(key: mobileToolbarKey, focalPoint: focalPoint))
              .pump();

          // Long press on the middle of "do|lor".
          final gesture = await tester.longPressDownInParagraph("1", 14);
          await tester.pumpAndSettle();

          // Drag downstream to select more words.
          for (var i = 0; i < 10; i += 1) {
            await gesture.moveBy(const Offset(8, 0));
            await tester.pump();
          }

          // Ensure the magnifier is visible, but the toolbar isn't.
          expect(find.byType(IOSRoundedRectangleMagnifyingGlass), findsOne);
          expect(find.byType(IOSTextEditingFloatingToolbar), findsNothing);

          // Release the long-press drag.
          await gesture.up();
          await tester.pumpAndSettle();

          // Ensure the magnifier is gone, and the toolbar is visible.
          expect(find.byType(IOSRoundedRectangleMagnifyingGlass), findsNothing);
          expect(find.byType(IOSTextEditingFloatingToolbar), findsOne);
        });

        testWidgetsOnIos("lets the user scroll after a drag ends", (tester) async {
          final scrollController = ScrollController();

          await tester //
              .createDocument()
              .withLongTextContent()
              .withScrollController(scrollController)
              .pump();

          // Long press on the middle of "do|lor".
          final longPressGesture = await tester.longPressDownInParagraph("1", 14);
          await tester.pumpAndSettle();

          // Drag downstream to select more words, and then release.
          for (var i = 0; i < 10; i += 1) {
            await longPressGesture.moveBy(const Offset(8, 0));
            await tester.pump();
          }
          await longPressGesture.up();
          await tester.pumpAndSettle();

          // Drag up, away from the selection.
          final scrollGesture = await tester.startGesture(tester.getCenter(find.byType(SuperReader)));
          for (var i = 0; i < 10; i += 1) {
            await scrollGesture.moveBy(const Offset(0, -10));
            await tester.pump();
          }
          await scrollGesture.up();
          await tester.pumpAndSettle();

          // Ensure the drag scrolled the reader, rather than being treated as
          // a continuation of the finished long-press drag.
          expect(scrollController.offset, greaterThan(0.0));
        });

        testWidgetsOnIos("shows the toolbar and lets the user scroll when released without dragging", (tester) async {
          final scrollController = ScrollController();

          await tester //
              .createDocument()
              .withLongTextContent()
              .withScrollController(scrollController)
              .withiOSToolbarBuilder((context, mobileToolbarKey, focalPoint) =>
                  IOSTextEditingFloatingToolbar(key: mobileToolbarKey, focalPoint: focalPoint))
              .pump();

          // Long press on the middle of "do|lor", and release without dragging.
          final longPressGesture = await tester.longPressDownInParagraph("1", 14);
          await tester.pumpAndSettle();
          await longPressGesture.up();
          await tester.pumpAndSettle();

          // Ensure the word is still selected, the magnifier is gone, and the toolbar is visible.
          expect(
            SuperReaderInspector.findDocumentSelection(),
            const DocumentSelection(
              base: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 12)),
              extent: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 17)),
            ),
          );
          expect(find.byType(IOSRoundedRectangleMagnifyingGlass), findsNothing);
          expect(find.byType(IOSTextEditingFloatingToolbar), findsOne);

          // Drag up, away from the selection.
          await _dragUpFromCenter(tester);

          // Ensure the drag scrolled the reader, rather than being treated as
          // a continuation of the finished long-press.
          expect(scrollController.offset, greaterThan(0.0));
        });

        testWidgetsOnIos("ends when the press is cancelled", (tester) async {
          final scrollController = ScrollController();

          await tester //
              .createDocument()
              .withLongTextContent()
              .withScrollController(scrollController)
              .pump();

          // Long press on the middle of "do|lor".
          final longPressGesture = await tester.longPressDownInParagraph("1", 14);
          await tester.pumpAndSettle();
          expect(find.byType(IOSRoundedRectangleMagnifyingGlass), findsOne);

          // Cancel the press, instead of releasing it, which is what happens when
          // another gesture takes the pointer away from the reader.
          await longPressGesture.cancel();
          await tester.pumpAndSettle();

          // Ensure the magnifier went away.
          expect(find.byType(IOSRoundedRectangleMagnifyingGlass), findsNothing);

          // Drag up, away from the selection.
          await _dragUpFromCenter(tester);

          // Ensure the drag scrolled the reader, rather than being treated as
          // a continuation of the cancelled long-press.
          expect(scrollController.offset, greaterThan(0.0));
        });
      });

      group("horizontal drag", () {
        testWidgetsOnIos("does not cause reader to scroll", (tester) async {
          final scrollController = ScrollController();

          await tester //
              .createDocument()
              .withLongTextContent()
              .withScrollController(scrollController)
              .pump();

          // Start dragging horizontally.
          final gesture = await tester.startGesture(
            tester.getCenter(find.byType(SuperReader)),
          );

          // Drag horizontally.
          for (var i = 1; i < 10; i += 1) {
            await gesture.moveBy(const Offset(20, 0));
            await tester.pump();
          }

          // Ensure that dragging doesn't cause the reader to scroll.
          expect(scrollController.offset, 0);

          // Release the gesture so the test system doesn't complain.
          await gesture.up();
          await tester.pumpAndSettle();
        });
      });

      group("vertical drag", () {
        testWidgetsOnIos("scrolls the reader after a horizontal drag", (tester) async {
          final scrollController = ScrollController();

          await tester //
              .createDocument()
              .withLongTextContent()
              .withScrollController(scrollController)
              .pump();

          // Start dragging horizontally.
          final gesture = await tester.startGesture(
            tester.getCenter(find.byType(SuperReader)),
          );

          // Drag horizontally.
          for (var i = 1; i < 10; i += 1) {
            await gesture.moveBy(const Offset(20, 0));
            await tester.pump();
          }

          // Drag vertically.
          for (var i = 1; i < 10; i += 1) {
            await gesture.moveBy(const Offset(0, -10));
            await tester.pump();
          }

          // Ensure that the reader scrolled up.
          expect(scrollController.offset, greaterThan(0.0));

          // Release the gesture so the test system doesn't complain.
          await gesture.up();
          await tester.pumpAndSettle();
        });
      });
    });

    group("within ancestor scrollable", () {
      testWidgetsOnIos("expands selection when dragging horizontally", (tester) async {
        final testContext = await tester
            .createDocument()
            .fromMarkdown(
              """
SuperEditor containing a
paragraph that spans 
multiple lines.""",
            )
            .insideCustomScrollView()
            .pump();

        final paragraphNode = testContext.document.first as ParagraphNode;

        // Double tap to select "SuperEditor".
        await SuperReaderRobot(tester).doubleTapInParagraph(paragraphNode.id, 0);

        // Drag from "SuperEdito|r" a distance long enough to go through the entire first line.
        await SuperReaderRobot(tester).dragSelectDocumentFromPositionByOffset(
          from: DocumentPosition(
            nodeId: paragraphNode.id,
            nodePosition: const TextNodePosition(offset: 10),
          ),
          delta: const Offset(300, 0),
        );

        // Ensure the first line is selected.
        expect(
          SuperReaderInspector.findDocumentSelection(),
          selectionEquivalentTo(
            DocumentSelection(
              base: DocumentPosition(
                nodeId: paragraphNode.id,
                nodePosition: const TextNodePosition(offset: 0),
              ),
              extent: DocumentPosition(
                nodeId: paragraphNode.id,
                nodePosition: const TextNodePosition(offset: 24),
              ),
            ),
          ),
        );
      });

      testWidgetsOnIos("expands selection when dragging vertically", (tester) async {
        final testContext = await tester
            .createDocument()
            .fromMarkdown(
              """
SuperEditor containing a
paragraph that spans 
multiple lines.""",
            )
            .insideCustomScrollView()
            .pump();

        final paragraphNode = testContext.document.first as ParagraphNode;

        // Double tap to select "SuperEditor".
        await SuperReaderRobot(tester).doubleTapInParagraph(paragraphNode.id, 0);

        // Drag from "SuperEdito|r" a distance long enough to go to the last line.
        await SuperReaderRobot(tester).dragSelectDocumentFromPositionByOffset(
          from: DocumentPosition(
            nodeId: paragraphNode.id,
            nodePosition: const TextNodePosition(offset: 10),
          ),
          delta: const Offset(0, 40),
        );

        // Ensure the selection starts at the beginning and end at "multiple l|ines".
        expect(
          SuperReaderInspector.findDocumentSelection(),
          selectionEquivalentTo(
            DocumentSelection(
              base: DocumentPosition(
                nodeId: paragraphNode.id,
                nodePosition: const TextNodePosition(offset: 0),
              ),
              extent: DocumentPosition(
                nodeId: paragraphNode.id,
                nodePosition: const TextNodePosition(offset: 57),
              ),
            ),
          ),
        );
      });
    });
  });
}

/// Drags up from the center of the reader, and releases.
Future<void> _dragUpFromCenter(WidgetTester tester) async {
  // Wait out any earlier tap sequence, so that this drag doesn't start as the
  // next tap in a double or triple tap.
  await tester.pump(kDoubleTapTimeout);

  final gesture = await tester.startGesture(tester.getCenter(find.byType(SuperReader)));
  for (var i = 0; i < 10; i += 1) {
    await gesture.moveBy(const Offset(0, -10));
    await tester.pump();
  }
  await gesture.up();
  await tester.pumpAndSettle();
}
