import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_robots/flutter_test_robots.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_editor_test.dart";

import "../../test_documents.dart";

void main() {
  group("SuperEditor stable tags >", () {
    group("composing >", () {
      testWidgetsOnAllPlatforms("starts with a trigger", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);

        // Compose a stable tag.
        await tester.typeImeText("@");

        // Ensure that the tag has a composing attribution.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "@");
        expect(
          text.getAttributedRange({stableTagComposingAttribution}, 0),
          const SpanRange(0, 0),
        );
      });

      testWidgetsOnAllPlatforms("can start at the beginning of a paragraph", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);

        // Compose a stable tag.
        await tester.typeImeText("@john");

        // Ensure that the tag has a composing attribution.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "@john");
        expect(
          text.getAttributedRange({stableTagComposingAttribution}, 0),
          const SpanRange(0, 4),
        );
      });

      testWidgetsOnAllPlatforms("can start between words", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before  after"),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose a stable tag.
        await tester.typeImeText("@john");

        // Ensure that the tag has a composing attribution.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before @john after");
        expect(
          text.getAttributedRange({stableTagComposingAttribution}, 7),
          const SpanRange(7, 11),
        );
      });

      testWidgetsOnAllPlatforms("can start at the beginning of an existing word", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before john after"),
              ),
            ],
          ),
        );

        // Place the caret at "before |john"
        await tester.placeCaretInParagraph("1", 7);

        // Type the trigger to start composing a tag.
        await tester.typeImeText("@");

        // Ensure that "@john" was attributed.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before @john after");
        expect(
          text.getAttributedRange({stableTagComposingAttribution}, 7),
          const SpanRange(7, 11),
        );
      });

      testWidgetsOnAllPlatforms("by default does not continue after a space", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose a stable tag.
        await tester.typeImeText("@john after");

        // Ensure that there's no more composing attribution because the tag
        // should have been committed.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before @john after");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == stableTagComposingAttribution,
            range: const SpanRange(0, 18),
          ),
          isEmpty,
        );
      });

      testWidgetsOnAllPlatforms("can be configured to continue after a space", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
            ],
          ),
          tagRule: TagRule(trigger: "@"),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose a stable tag.
        await tester.typeImeText("@john");

        // Ensure that we started composing a tag before adding a space.
        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before @john");
        expect(
          text.getAttributedRange({stableTagComposingAttribution}, 7),
          const SpanRange(7, 11),
        );

        await tester.typeImeText(" after");

        // Ensure that the composing attribution continues after the space.
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before @john after");
        expect(
          text.getAttributionSpansByFilter((a) => a == stableTagComposingAttribution),
          {
            const AttributionSpan(
              attribution: stableTagComposingAttribution,
              start: 7,
              end: 17,
            ),
          },
        );
      });

      testWidgetsOnAllPlatforms("continues when user expands the selection upstream", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
              ParagraphNode(
                id: "2",
                text: AttributedText(),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose a stable tag.
        await tester.typeImeText("@john");

        // Expand the selection to "before @joh|n|"
        await tester.pressShiftLeftArrow();
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection(
            base: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 12),
            ),
            extent: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 11),
            ),
          ),
        );

        // Ensure we're still composing
        AttributedText text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributedRange({stableTagComposingAttribution}, 7),
          const SpanRange(7, 11),
        );

        // Expand the selection to "before |@john|"
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();

        // Ensure we're still composing
        text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributedRange({stableTagComposingAttribution}, 7),
          const SpanRange(7, 11),
        );

        // Expand the selection to "befor|e @john|"
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();

        // Ensure we're still composing
        text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributedRange({stableTagComposingAttribution}, 7),
          const SpanRange(7, 11),
        );
      });

      testWidgetsOnAllPlatforms("continues when user expands the selection downstream", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before  after"),
              ),
              ParagraphNode(
                id: "2",
                text: AttributedText(),
              ),
            ],
          ),
        );

        // Place the caret at "before | after"
        await tester.placeCaretInParagraph("1", 7);

        // Compose a stable tag.
        await tester.typeImeText("@john");

        // Move the caret to "before @|john".
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();

        // Expand the selection to "before @|john a|fter"
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection(
            base: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 8),
            ),
            extent: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 14),
            ),
          ),
        );

        // Ensure we're still composing
        final AttributedText text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributedRange({stableTagComposingAttribution}, 7),
          const SpanRange(7, 11),
        );
      });

      testWidgetsOnAllPlatforms("cancels composing when the user presses ESC", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Start composing a stable tag.
        await tester.typeImeText("@");

        // Ensure that we're composing.
        var text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributedRange({stableTagComposingAttribution}, 7),
          const SpanRange(7, 7),
        );

        // Cancel composing.
        await tester.pressEscape();

        // Ensure that the composing was cancelled.
        text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == stableTagComposingAttribution,
            range: const SpanRange(0, 7),
          ),
          isEmpty,
        );
        expect(
          text.getAttributedRange({stableTagCancelledAttribution}, 7),
          const SpanRange(7, 7),
        );

        // Start typing again.
        await tester.typeImeText("j");

        // Ensure that we didn't start composing again.
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before @j");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == stableTagComposingAttribution,
            range: const SpanRange(0, 8),
          ),
          isEmpty,
        );
        expect(
          text.getAttributedRange({stableTagCancelledAttribution}, 7),
          const SpanRange(7, 7),
        );

        // Add a space, cause the tag to end.
        await tester.typeImeText(" ");

        // Ensure that the cancelled tag wasn't committed, and didn't start composing again.
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before @j ");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == stableTagComposingAttribution,
            range: const SpanRange(0, 9),
          ),
          isEmpty,
        );
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution is CommittedStableTagAttribution,
            range: const SpanRange(0, 9),
          ),
          isEmpty,
        );
        expect(
          text.getAttributedRange({stableTagCancelledAttribution}, 7),
          const SpanRange(7, 7),
        );
      });

      testWidgetsOnAllPlatforms("only notifies tag index listeners when tags change", (tester) async {
        final testContext = await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);

        // Listen for tag notifications.
        var tagNotificationCount = 0;
        testContext.editor.context.stableTagIndex.addListener(() {
          tagNotificationCount += 1;
        });

        // Type some non tag text.
        await tester.typeImeText("hello ");

        // Ensure that no tag notifications were sent, because the typed text
        // has no tag artifacts.
        expect(tagNotificationCount, 0);

        // Start a tag.
        await tester.typeImeText("@");

        // Ensure that no tag notifications were sent, because we haven't completed
        // a tag.
        expect(tagNotificationCount, 0);

        // Create and update a tag.
        await tester.typeImeText("world ");

        // Ensure that we received a notification when the tag was committed.
        expect(tagNotificationCount, 1);

        // Delete the committed tag.
        await tester.pressBackspace();
        await tester.pressBackspace();

        // Ensure that we received a notification when the tag was deleted.
        expect(tagNotificationCount, 2);

        // Create a tag and then cancel it.
        await tester.typeImeText("@cancelled");
        await tester.pressEscape();

        // Ensure that we received a notification when the tag was cancelled.
        expect(tagNotificationCount, 3);
      });
    });

    group("commits >", () {
      testWidgetsOnAllPlatforms("at the beginning of a paragraph", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );

        // Place the caret in the empty paragraph.
        await tester.placeCaretInParagraph("1", 0);

        // Compose a stable tag.
        await tester.typeImeText("@john after");

        // Ensure that only the stable tag is attributed as a stable tag.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "@john after");
        expect(
          text.getAttributedRange({const CommittedStableTagAttribution("john")}, 0),
          const SpanRange(0, 4),
        );
      });

      testWidgetsOnAllPlatforms("at the beginning of an existing word", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before john after"),
              ),
            ],
          ),
        );

        // Place the caret at "before |john"
        await tester.placeCaretInParagraph("1", 7);

        // Type the trigger to start composing a tag.
        await tester.typeImeText("@");

        // Press left arrow to move away and commit the tag.
        await tester.pressLeftArrow();

        // Ensure that "@john" was attributed.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before @john after");
        expect(
          text.getAttributedRange({const CommittedStableTagAttribution("john")}, 7),
          const SpanRange(7, 11),
        );
      });

      testWidgetsOnAllPlatforms("after existing text", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose a stable tag.
        await tester.typeImeText("@john after");

        // Ensure that only the stable tag is attributed as a stable tag.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before @john after");
        expect(
          text.getAttributedRange({const CommittedStableTagAttribution("john")}, 7),
          const SpanRange(7, 11),
        );
      });

      testWidgetsOnAllPlatforms("at end of text when user moves the caret", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
              ParagraphNode(
                id: "2",
                text: AttributedText(),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose a stable tag.
        await tester.typeImeText("@john");

        // Move the selection somewhere else.
        await tester.placeCaretInParagraph("2", 0);
        expect(
          SuperEditorInspector.findDocumentSelection()!.extent,
          const DocumentPosition(
            nodeId: "2",
            nodePosition: TextNodePosition(offset: 0),
          ),
        );

        // Ensure that the tag was submitted.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before @john");
        expect(
          text.getAttributedRange({const CommittedStableTagAttribution("john")}, 7),
          const SpanRange(7, 11),
        );
      });

      testWidgetsOnAllPlatforms("when upstream selection collapses outside of tag", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
              ParagraphNode(
                id: "2",
                text: AttributedText(),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose a stable tag.
        await tester.typeImeText("@john");

        // Expand the selection to "befor|e @john|"
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();

        // Collapse the selection to the upstream position.
        await tester.pressLeftArrow();

        // Ensure that the stable tag was submitted.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before @john");
        expect(
          text.getAttributedRange({const CommittedStableTagAttribution("john")}, 7),
          const SpanRange(7, 11),
        );
      });

      testWidgetsOnAllPlatforms("when downstream selection collapses outside of tag", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before  after"),
              ),
              ParagraphNode(
                id: "2",
                text: AttributedText(),
              ),
            ],
          ),
        );

        // Place the caret at "before | after"
        await tester.placeCaretInParagraph("1", 7);

        // Compose a stable tag.
        await tester.typeImeText("@john");

        // Move caret to "before @|john after"
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();

        // Expand the selection to "before @|john a|fter"
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();

        // Collapse the selection to the downstream position.
        await tester.pressRightArrow();

        // Ensure that the stable tag was submitted.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before @john after");
        expect(
          text.getAttributedRange({const CommittedStableTagAttribution("john")}, 7),
          const SpanRange(7, 11),
        );
      });
    });

    group("committed >", () {
      testWidgetsOnAllPlatforms("prevents user tapping to place caret in tag", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose and submit a stable tag.
        await tester.typeImeText("@john after");

        // Tap near the end of the tag.
        await tester.placeCaretInParagraph("1", 10);

        // Ensure that the caret was pushed beyond the end of the tag.
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 12),
            ),
          ),
        );

        // Tap near the beginning of the tag.
        await tester.placeCaretInParagraph("1", 8);

        // Ensure that the caret was pushed beyond the beginning of the tag.
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 7),
            ),
          ),
        );
      });

      testWidgetsOnAllPlatforms("selects entire tag when double tapped", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose and submit a stable tag.
        await tester.typeImeText("@john after");

        // Double tap on "john"
        await tester.doubleTapInParagraph("1", 10);

        // Ensure that the selection surrounds the full tag, including the "@"
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection(
            base: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 7),
            ),
            extent: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 12),
            ),
          ),
        );
      });

      testWidgetsOnAllPlatforms("pushes caret downstream around the tag", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose and submit a stable tag.
        await tester.typeImeText("@john after");

        // Place the caret at "befor|e @john after"
        await tester.placeCaretInParagraph("1", 5);

        // Push the caret downstream until we push one character into the tag.
        await tester.pressRightArrow();
        await tester.pressRightArrow();
        await tester.pressRightArrow();

        // Ensure that the caret was pushed beyond the end of the tag.
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 12),
            ),
          ),
        );
      });

      testWidgetsOnAllPlatforms("pushes caret upstream around the tag", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose and submit a stable tag.
        await tester.typeImeText("@john after");

        // Place the caret at "before @john a|fter"
        await tester.placeCaretInParagraph("1", 14);

        // Push the caret upstream until we push one character into the tag.
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();

        // Ensure that the caret pushed beyond the beginning of the tag.
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 7),
            ),
          ),
        );
      });

      testWidgetsOnAllPlatforms("pushes expanding downstream selection around the tag", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose and submit a stable tag.
        await tester.typeImeText("@john after");

        // Place the caret at "befor|e @john after"
        await tester.placeCaretInParagraph("1", 5);

        // Expand downstream until we push one character into the tag.
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();

        // Ensure that the extent was pushed beyond the end of the tag.
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection(
            base: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 5),
            ),
            extent: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 12),
            ),
          ),
        );
      });

      testWidgetsOnAllPlatforms("pushes expanding upstream selection around the tag", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose and submit a stable tag.
        await tester.typeImeText("@john after");

        // Place the caret at "before @john a|fter"
        await tester.placeCaretInParagraph("1", 14);

        // Expand upstream until we push one character into the tag.
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();

        // Ensure that the extent was pushed beyond the beginning of the tag.
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection(
            base: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 14),
            ),
            extent: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 7),
            ),
          ),
        );
      });

      testWidgetsOnAllPlatforms("deletes entire tag when deleting a character upstream", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose and submit a stable tag.
        await tester.typeImeText("@john after");

        // Place the caret at "before @john| after"
        await tester.placeCaretInParagraph("1", 12);

        // Press BACKSPACE to delete a character upstream.
        await tester.pressBackspace();

        // Ensure that the entire user tag was deleted.
        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "before  after");
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 7),
            ),
          ),
        );
      });

      testWidgetsOnAllPlatforms("deletes entire tag when deleting a character downstream", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose and submit a stable tag.
        await tester.typeImeText("@john after");

        // Place the caret at "before |@john after"
        await tester.placeCaretInParagraph("1", 7);

        // Press DELETE to delete a character downstream.
        await tester.pressDelete();

        // Ensure that the entire user tag was deleted.
        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "before  after");
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 7),
            ),
          ),
        );
      });

      testWidgetsOnAllPlatforms("deletes second tag and leaves first tag alone", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument.empty("1"),
        );

        await tester.placeCaretInParagraph("1", 0);

        // Compose two tags within text
        await tester.typeImeText("one @john two @sally three");

        // Place the caret at "one @john two @sally| three"
        await tester.placeCaretInParagraph("1", 20);

        // Delete the 2nd tag.
        await tester.pressBackspace();

        // Ensure the 2nd tag was deleted, and the 1st tag remains.
        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "one @john two  three");
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 14),
            ),
          ),
        );
      });

      testWidgetsOnAllPlatforms("deletes multiple tags when partially selected in the same node", (tester) async {
        final context = await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("one "),
              ),
            ],
          ),
        );

        // Place the caret at "one |"
        await tester.placeCaretInParagraph("1", 4);

        // Compose and submit two stable tags.
        await tester.typeImeText("@john two @sally three");

        // Expand the selection "one @jo|hn two @sa|lly three"
        (context.findEditContext().composer as MutableDocumentComposer).setSelectionWithReason(
          const DocumentSelection(
            base: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 7),
            ),
            extent: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 17),
            ),
          ),
          SelectionReason.userInteraction,
        );

        // Delete the selected content, which will leave two partial user tags.
        await tester.pressBackspace();

        // Ensure that both user tags were completely deleted.
        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "one  three");
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 4),
            ),
          ),
        );
      });

      testWidgetsOnAllPlatforms("deletes multiple tags when partially selected across multiple nodes", (tester) async {
        final context = await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText(),
              ),
              ParagraphNode(
                id: "2",
                text: AttributedText(),
              ),
            ],
          ),
        );

        // Place the caret in the first paragraph and insert a user tag.
        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("one @john two");

        // Move the caret to the second paragraph and insert a second user tag.
        await tester.placeCaretInParagraph("2", 0);
        await tester.typeImeText("three @sally four");

        // Expand the selection to "one @jo|hn two\nthree @sa|lly three"
        (context.findEditContext().composer as MutableDocumentComposer).setSelectionWithReason(
          const DocumentSelection(
            base: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 7),
            ),
            extent: DocumentPosition(
              nodeId: "2",
              nodePosition: TextNodePosition(offset: 9),
            ),
          ),
          SelectionReason.userInteraction,
        );

        // Delete the selected content, which will leave two partial user tags.
        await tester.pressBackspace();

        // Ensure that both user tags were completely deleted.
        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "one  four");
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 4),
            ),
          ),
        );
      });
    });

    group("emoji >", () {
      testWidgetsOnAllPlatforms("can be typed as first character of a paragraph without crashing the editor",
          (tester) async {
        // Ensure we can type an emoji as first character without crashing
        // https://github.com/superlistapp/super_editor/issues/1863
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );

        // Place the caret at the beginning of the paragraph.
        await tester.placeCaretInParagraph("1", 0);

        // Type an emoji as first character 💙
        await tester.typeImeText("💙");

        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 2),
            ),
          ),
        );

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "💙");
      });

      testWidgetsOnAllPlatforms("caret can move around emoji without breaking editor", (tester) async {
        // We are doing this to ensure the plugin doesn't make the editor crash when moving caret around emoji.
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("💙"),
              ),
            ],
          ),
        );

        // Place the caret before the emoji: |💙
        await tester.placeCaretInParagraph("1", 0);

        // Place the caret after the emoji: 💙|
        await tester.pressRightArrow();

        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 2),
            ),
          ),
        );

        // Move the caret back to initial position, before the emoji: |💙.
        await tester.pressLeftArrow();

        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 0),
            ),
          ),
        );

        // Ensure the paragraph string is well formed: 💙
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "💙");
      });

      testWidgetsOnAllPlatforms("can be captured with trigger", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );

        // Place the caret at the beginning of the paragraph.
        await tester.placeCaretInParagraph("1", 0);

        // Type @ to trigger a composing tag, followed by an emoji 💙
        await tester.typeImeText("@💙");

        // Ensure the emoji is in the tag, and nothing went wrong with string formation.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "@💙");

        // Ensure the composing tag includes the emoji.
        expect(
          SuperEditorInspector.findTextInComponent("1")
              .getAttributionSpansByFilter((a) => a == stableTagComposingAttribution),
          {
            const AttributionSpan(
              attribution: stableTagComposingAttribution,
              start: 0,
              end: 2,
            ),
          },
        );

        // Commit the tag.
        await tester.typeImeText(" ");

        // Ensure the committed tag is the emoji and the composing tag is removed
        expect(
          SuperEditorInspector.findTextInComponent("1")
              .getAttributionSpansByFilter((a) => a is CommittedStableTagAttribution),
          {
            const AttributionSpan(
              attribution: CommittedStableTagAttribution("💙"),
              start: 0,
              end: 2,
            ),
          },
        );
      });

      testWidgetsOnAllPlatforms("can be used before a trigger", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("💙"),
              ),
            ],
          ),
        );

        // Place the caret after the emoji: 💙|
        await tester.placeCaretInParagraph("1", 2);

        // Type @ to trigger a composing tag: 💙@
        await tester.typeImeText("@");

        // Ensure nothing went wrong with the string construction.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "💙@");

        // Ensure the tag was committed with the emoji.
        expect(
          SuperEditorInspector.findTextInComponent("1")
              .getAttributionSpansByFilter((a) => a == stableTagComposingAttribution),
          {
            const AttributionSpan(
              attribution: stableTagComposingAttribution,
              start: 2,
              end: 2,
            ),
          },
        );
      });

      testWidgetsOnAllPlatforms("can be used in the middle of a tag", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );

        // Place the caret at the beginning of the paragraph.
        await tester.placeCaretInParagraph("1", 0);

        // Start composing a tag with an emoji in the middle
        await tester.typeImeText("@Flutter💙SuperEditor ");

        // Ensure the tag was committed with the emoji.
        expect(
          SuperEditorInspector.findTextInComponent("1")
              .getAttributionSpansByFilter((a) => a is CommittedStableTagAttribution),
          {
            const AttributionSpan(
              attribution: CommittedStableTagAttribution("Flutter💙SuperEditor"),
              start: 0,
              end: 20,
            ),
          },
        );
      });
    });

    group("validPrecedingCharacters >", () {
      testWidgetsOnAllPlatforms("ignores mid-word triggers when whitespace is required", (tester) async {
        final plugin = StableTagPlugin(
          tagRule: TagRule(
            trigger: "@",
            excludedCharacters: {" ", "."},
            validPrecedingCharacters: whitespaceCharacters,
          ),
        );
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("contact@example.com ");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "contact@example.com ");
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(plugin.tagIndex.getAllCommittedTags(), isEmpty);
        expect(
          text.getAttributionSpansByFilter(
            (a) => a == stableTagComposingAttribution || a is CommittedStableTagAttribution,
          ),
          isEmpty,
        );
      });

      testWidgetsOnAllPlatforms("activates at start of paragraph and after whitespace", (tester) async {
        final plugin = StableTagPlugin(
          tagRule: TagRule(
            trigger: "@",
            excludedCharacters: {" ", "."},
            validPrecedingCharacters: whitespaceCharacters,
          ),
        );
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("@alice and @bob ");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "@alice and @bob ");
        expect(
          text.getAttributionSpansByFilter((a) => a is CommittedStableTagAttribution),
          {
            const AttributionSpan(
              attribution: CommittedStableTagAttribution("alice"),
              start: 0,
              end: 5,
            ),
            const AttributionSpan(
              attribution: CommittedStableTagAttribution("bob"),
              start: 11,
              end: 14,
            ),
          },
        );
      });

      testWidgetsOnDesktop("invalidates unbound tag when space before trigger is deleted", (tester) async {
        final plugin = StableTagPlugin(
          tagRule: TagRule(
            trigger: "@",
            excludedCharacters: {" "},
            validPrecedingCharacters: whitespaceCharacters,
          ),
          exitBehavior: StableTagExitBehavior.markUnbound,
        );
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("hello "),
              ),
            ],
          ),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 6);
        await tester.typeImeText("@bob ");

        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "hello @bob ");
        expect(plugin.tagIndex.getAllUnboundTags().length, 1);

        // Place caret immediately before "@" ("hello |@bob ") and backspace the space.
        await tester.placeCaretInParagraph("1", 6);
        await tester.pressBackspace();

        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "hello@bob ");
        expect(plugin.tagIndex.getAllUnboundTags(), isEmpty);
        expect(
          text.getAttributionSpansByFilter((a) => a == stableTagUnboundAttribution),
          isEmpty,
        );
      });
    });

    group("multi-character and overlapping triggers >", () {
      testWidgetsOnAllPlatforms("requires full multi-character trigger, commits full span, and deletes atomically",
          (tester) async {
        final rule = TagRule(
          trigger: "[[",
          excludedCharacters: {" "},
          validPrecedingCharacters: whitespaceCharacters,
        );
        final plugin = StableTagPlugin(tagRule: rule);
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("see "),
              ),
            ],
          ),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 4);

        // Single "[" does not start composing.
        await tester.typeImeText("[");
        expect(plugin.tagIndex.composingStableTag.value, isNull);

        // Second "[" completes "[[" trigger.
        await tester.typeImeText("[doc");
        final composing = plugin.tagIndex.composingStableTag.value;
        expect(composing, isNotNull);
        expect(composing!.trigger, "[[");
        expect(composing.token, "doc");
        expect(
          composing.tagBounds,
          const DocumentRange(
            start: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 4)),
            end: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 9)),
          ),
        );
        expect(
          composing.contentBounds,
          const DocumentRange(
            start: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 6)),
            end: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 9)),
          ),
        );

        // Space commits the full "[[doc" span.
        await tester.typeImeText(" next");
        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "see [[doc next");
        expect(
          text.getAttributionSpansByFilter((a) => a is CommittedStableTagAttribution),
          {
            const AttributionSpan(
              attribution: CommittedStableTagAttribution("doc"),
              start: 4,
              end: 8,
            ),
          },
        );

        // Backspace immediately after "[[doc" deletes the entire committed tag.
        await tester.placeCaretInParagraph("1", 9);
        await tester.pressBackspace();
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "see  next");
        expect(plugin.tagIndex.getAllCommittedTags(), isEmpty);
      });

      testWidgetsOnAllPlatforms("fills in composing multi-character trigger tag via FillInComposingStableTagRequest",
          (tester) async {
        final rule = TagRule(
          trigger: "[[",
          excludedCharacters: {" "},
          validPrecedingCharacters: whitespaceCharacters,
        );
        final plugin = StableTagPlugin(tagRule: rule);
        final context = await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("ref "),
              ),
            ],
          ),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 4);
        await tester.typeImeText("[[do");
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("[[", "do"));

        context.editor.execute([
          FillInComposingStableTagRequest("document", rule),
        ]);
        await tester.pump();

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "ref [[document ");
        expect(
          text.getAttributionSpansByFilter((a) => a is CommittedStableTagAttribution),
          {
            const AttributionSpan(
              attribution: CommittedStableTagAttribution("document"),
              start: 4,
              end: 13,
            ),
          },
        );
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 15),
            ),
          ),
        );
      });

      testWidgetsOnAllPlatforms("marks full multi-character trigger cancelled on Escape", (tester) async {
        final plugin = StableTagPlugin(
          tagRule: TagRule(trigger: "[[", excludedCharacters: {" "}),
        );
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("[[doc");
        await tester.pressEscape();

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(
          text.getAttributionSpansByFilter((a) => a == stableTagComposingAttribution),
          isEmpty,
        );
        expect(
          text.getAttributedRange({stableTagCancelledAttribution}, 0),
          const SpanRange(0, 1),
        );
      });

      testWidgetsOnDesktop("clears composing cleanly when backspacing second char of multi-character trigger",
          (tester) async {
        final plugin = StableTagPlugin(
          tagRule: TagRule(trigger: "[[", excludedCharacters: {" "}),
        );
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("[[");
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("[[", ""));

        await tester.pressBackspace();

        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "[");
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(
          text.getAttributionSpansByFilter(
            (a) => a == stableTagComposingAttribution || a == stableTagCancelledAttribution,
          ),
          isEmpty,
        );

        // Typing "[" again restarts composing.
        await tester.typeImeText("[page");
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "[[page");
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("[[", "page"));
      });

      testWidgetsOnAllPlatforms("supports overlapping triggers and upgrades to longer trigger", (tester) async {
        final plugin = StableTagPlugin(
          tagRule: TagRule.multiple(
            {"@", "@@"},
            excludedCharacters: {" "},
            validPrecedingCharacters: whitespaceCharacters,
          ),
        );
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("@");
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("@", ""));

        await tester.typeImeText("@team");
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("@@", "team"));

        await tester.typeImeText(" ");
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "@@team ");
        expect(
          text.getAttributionSpansByFilter((a) => a is CommittedStableTagAttribution),
          {
            const AttributionSpan(
              attribution: CommittedStableTagAttribution("team"),
              start: 0,
              end: 5,
            ),
          },
        );
      });
    });

    group("spaces during composition >", () {
      testWidgetsOnAllPlatforms("composes multi-word tag in middle of text without swallowing downstream text",
          (tester) async {
        final rule = TagRule(
          trigger: "@",
          validPrecedingCharacters: whitespaceCharacters,
        );
        final plugin = StableTagPlugin(
          tagRule: rule,
          exitBehavior: StableTagExitBehavior.cancel,
        );
        final context = await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("Hey  please check"),
              ),
            ],
          ),
          plugin: plugin,
        );

        // Place caret at "Hey | please check".
        await tester.placeCaretInParagraph("1", 4);
        await tester.typeImeText("@Matt Ca");

        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "Hey @Matt Ca please check");
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("@", "Matt Ca"));
        expect(
          text.getAttributionSpansByFilter((a) => a == stableTagComposingAttribution),
          {
            const AttributionSpan(
              attribution: stableTagComposingAttribution,
              start: 4,
              end: 11,
            ),
          },
        );

        // Fill in the composing tag -> replaces only "@Matt Ca", leaving " please check" intact.
        context.editor.execute([
          FillInComposingStableTagRequest("Matt Carroll", rule),
        ]);
        await tester.pump();

        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "Hey @Matt Carroll  please check");
        expect(
          text.getAttributionSpansByFilter((a) => a is CommittedStableTagAttribution),
          {
            const AttributionSpan(
              attribution: CommittedStableTagAttribution("Matt Carroll"),
              start: 4,
              end: 16,
            ),
          },
        );
      });

      testWidgetsOnDesktop("editing inside a multi-word composing tag keeps a contiguous composing span",
          (tester) async {
        final rule = TagRule(
          trigger: "@",
          validPrecedingCharacters: whitespaceCharacters,
        );
        final plugin = StableTagPlugin(
          tagRule: rule,
          exitBehavior: StableTagExitBehavior.cancel,
        );
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("Hey  end"),
              ),
            ],
          ),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 4);
        await tester.typeImeText("@Matt Ca");

        // Move caret to "Hey @Matt |Ca end" and insert "D ".
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.typeImeText("D ");

        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "Hey @Matt D Ca end");
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("@", "Matt D Ca"));
        expect(
          text.getAttributionSpansByFilter((a) => a == stableTagComposingAttribution),
          {
            const AttributionSpan(
              attribution: stableTagComposingAttribution,
              start: 4,
              end: 13,
            ),
          },
        );

        // Backspace " " and "D" -> back to "@Matt Ca".
        await tester.pressBackspace();
        await tester.pressBackspace();
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "Hey @Matt Ca end");
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("@", "Matt Ca"));
      });

      testWidgetsOnAllPlatforms("does not retroactively activate an earlier stray trigger when spaces are allowed",
          (tester) async {
        final plugin = StableTagPlugin(
          tagRule: TagRule(
            trigger: "@",
            validPrecedingCharacters: whitespaceCharacters,
          ),
        );
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("foo @bar baz"),
              ),
            ],
          ),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 12);
        await tester.typeImeText(" qux");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "foo @bar baz qux");
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(
          text.getAttributionSpansByFilter((a) => a == stableTagComposingAttribution),
          isEmpty,
        );
      });

      testWidgetsOnAllPlatforms("typing a second valid trigger exits previous composing tag and starts a new one",
          (tester) async {
        final plugin = StableTagPlugin(
          tagRule: TagRule(
            trigger: "@",
            validPrecedingCharacters: whitespaceCharacters,
          ),
          exitBehavior: StableTagExitBehavior.cancel,
        );
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("@first ");
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("@", "first "));

        // Typing a second "@" after whitespace exits "@first " and begins composing "@second".
        await tester.typeImeText("@second");
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "@first @second");
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("@", "second"));
        expect(
          text.getAttributionSpansByFilter((a) => a == stableTagComposingAttribution),
          {
            const AttributionSpan(
              attribution: stableTagComposingAttribution,
              start: 7,
              end: 13,
            ),
          },
        );
        expect(
          text.getAttributedRange({stableTagCancelledAttribution}, 0),
          const SpanRange(0, 0),
        );
      });

      testWidgetsOnDesktop("cancels on leading space when cancelOnLeadingSpace is true", (tester) async {
        final plugin = StableTagPlugin(
          tagRule: TagRule(
            trigger: "@",
            validPrecedingCharacters: whitespaceCharacters,
          ),
          cancelOnLeadingSpace: true,
        );
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("@ ");

        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "@ ");
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(plugin.tagIndex.getAllCommittedTags(), isEmpty);

        // Spaces AFTER non-empty token are still allowed.
        await tester.typeImeText("@Matt Carroll");
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("@", "Matt Carroll"));
      });
    });

    group("exitBehavior >", () {
      testWidgetsOnAllPlatforms("cancel cancels composing tag on space, tap, paragraph switch, and blur",
          (tester) async {
        final plugin = StableTagPlugin(
          exitBehavior: StableTagExitBehavior.cancel,
        );
        final context = await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(id: "1", text: AttributedText()),
              ParagraphNode(id: "2", text: AttributedText()),
            ],
          ),
          plugin: plugin,
        );

        // Space cancels instead of committing.
        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("@alice ");
        expect(plugin.tagIndex.getAllCommittedTags(), isEmpty);
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(
          SuperEditorInspector.findTextInComponent("1").getAttributedRange({stableTagCancelledAttribution}, 0),
          const SpanRange(0, 0),
        );

        // Moving to another paragraph cancels instead of committing.
        await tester.typeImeText("@bob");
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("@", "bob"));
        await tester.placeCaretInParagraph("2", 0);
        expect(plugin.tagIndex.getAllCommittedTags(), isEmpty);
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(
          SuperEditorInspector.findTextInComponent("1").getAttributedRange({stableTagCancelledAttribution}, 7),
          const SpanRange(7, 7),
        );

        // ClearSelectionRequest (blur) cancels instead of committing.
        await tester.typeImeText("@carol");
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("@", "carol"));
        context.editor.execute([const ClearSelectionRequest()]);
        await tester.pump();
        expect(plugin.tagIndex.getAllCommittedTags(), isEmpty);
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(
          SuperEditorInspector.findTextInComponent("2").getAttributedRange({stableTagCancelledAttribution}, 0),
          const SpanRange(0, 0),
        );
      });

      testWidgetsOnDesktop("markUnbound marks non-empty tag unbound, cancels bare trigger, and re-enters on caret",
          (tester) async {
        final rule = TagRule(
          trigger: "@",
          excludedCharacters: {" "},
          validPrecedingCharacters: whitespaceCharacters,
        );
        final plugin = StableTagPlugin(
          tagRule: rule,
          exitBehavior: StableTagExitBehavior.markUnbound,
        );
        final context = await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);

        // Bare trigger exited by space is cancelled, NOT marked unbound.
        await tester.typeImeText("@ ");
        expect(plugin.tagIndex.getAllUnboundTags(), isEmpty);
        expect(plugin.tagIndex.getAllCommittedTags(), isEmpty);
        expect(
          SuperEditorInspector.findTextInComponent("1").getAttributedRange({stableTagCancelledAttribution}, 0),
          const SpanRange(0, 0),
        );

        // Non-empty tag exited by space is marked unbound and indexed.
        await tester.typeImeText("@ali ");
        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "@ @ali ");
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(plugin.tagIndex.getAllCommittedTags(), isEmpty);
        expect(plugin.tagIndex.getAllUnboundTags().length, 1);
        expect(plugin.tagIndex.getUnboundTagsInTextNode("1").first.tag, const Tag("@", "ali"));
        expect(
          text.getAttributedRange({stableTagUnboundAttribution}, 2),
          const SpanRange(2, 5),
        );

        // Placing caret before "@" ("@ |@ali ") does NOT re-enter composing.
        await tester.placeCaretInParagraph("1", 2);
        expect(plugin.tagIndex.composingStableTag.value, isNull);

        // Placing caret inside "@ali" ("@ @al|i ") re-enters composing!
        await tester.placeCaretInParagraph("1", 5);
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("@", "ali"));
        expect(plugin.tagIndex.getAllUnboundTags(), isEmpty);

        // Edit and explicitly commit via FillInComposingStableTagRequest.
        await tester.pressRightArrow(); // "@ @ali| "
        await tester.typeImeText("ce");
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("@", "alice"));

        context.editor.execute([
          FillInComposingStableTagRequest("alice", rule, insertTrailingSpace: false),
        ]);
        await tester.pump();

        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "@ @alice ");
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(plugin.tagIndex.getAllUnboundTags(), isEmpty);
        expect(plugin.tagIndex.getAllCommittedTags().length, 1);
      });

      testWidgetsOnDesktop("markUnbound re-entered tag can be cancelled with Escape or have its trigger deleted",
          (tester) async {
        final plugin = StableTagPlugin(
          exitBehavior: StableTagExitBehavior.markUnbound,
        );
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("@one @two ");
        expect(plugin.tagIndex.getAllUnboundTags().length, 2);

        // Tap inside "@one", then press Escape -> cancels "@one" permanently.
        await tester.placeCaretInParagraph("1", 3);
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("@", "one"));
        await tester.pressEscape();

        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(plugin.tagIndex.getAllUnboundTags().length, 1);
        expect(
          SuperEditorInspector.findTextInComponent("1").getAttributedRange({stableTagCancelledAttribution}, 0),
          const SpanRange(0, 0),
        );

        // Place caret immediately after "@" of "@two" ("@one @|two ") and press Backspace.
        await tester.placeCaretInParagraph("1", 6);
        expect(plugin.tagIndex.composingStableTag.value?.tag, const Tag("@", "two"));
        await tester.pressBackspace();

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "@one two ");
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(plugin.tagIndex.getAllUnboundTags(), isEmpty);
        expect(
          text.getAttributionSpansByFilter(
            (a) => a == stableTagUnboundAttribution || a == stableTagComposingAttribution,
          ),
          isEmpty,
        );
      });
    });

    group("custom committed tag payloads and punctuation >", () {
      testWidgetsOnAllPlatforms(
          "supports custom CommittedStableTagAttribution subclass with spaces and atomic interactions", (tester) async {
        final rule = TagRule(
          trigger: "@",
          validPrecedingCharacters: whitespaceCharacters,
        );
        final plugin = StableTagPlugin(
          tagRule: rule,
          exitBehavior: StableTagExitBehavior.cancel,
        );
        final context = await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("Hi "),
              ),
            ],
          ),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 3);
        await tester.typeImeText("@Matt");

        const mentionAttr = _UserMentionAttribution(userId: "u-42", displayName: "Matt Carroll");
        context.editor.execute([
          FillInComposingStableTagRequest(
            "Matt Carroll",
            rule,
            attribution: mentionAttr,
            insertTrailingSpace: false,
          ),
        ]);
        await tester.pump();

        // Type punctuation right after the committed tag without a space.
        await tester.typeImeText(", welcome!");

        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "Hi @Matt Carroll, welcome!");
        expect(
          text.getAttributionSpansByFilter((a) => a is CommittedStableTagAttribution),
          {
            const AttributionSpan(
              attribution: mentionAttr,
              start: 3,
              end: 15,
            ),
          },
        );
        expect(plugin.tagIndex.getAllCommittedTags().length, 1);

        // Tapping inside "@Matt Carroll" pushes caret out.
        await tester.placeCaretInParagraph("1", 12);
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 16)),
          ),
        );

        // Left arrow from immediately after "@Matt Carroll" jumps over the entire tag (including space in name).
        await tester.pressLeftArrow();
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 3)),
          ),
        );

        // Right arrow from immediately before "@Matt Carroll" jumps over the entire tag.
        await tester.pressRightArrow();
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 16)),
          ),
        );

        // Shift+Left expands selection over the entire "@Matt Carroll".
        await tester.pressShiftLeftArrow();
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection(
            base: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 16)),
            extent: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 3)),
          ),
        );

        // Place caret immediately after "@Matt Carroll" (before ",") and Backspace -> deletes entire tag, keeps ",".
        await tester.placeCaretInParagraph("1", 16);
        await tester.pressBackspace();

        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "Hi , welcome!");
        expect(plugin.tagIndex.getAllCommittedTags(), isEmpty);
      });

      testWidgetsOnAllPlatforms("inserting text immediately before or after a committed tag does not corrupt it",
          (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before "),
              ),
            ],
          ),
        );

        await tester.placeCaretInParagraph("1", 7);
        await tester.typeImeText("@john after");

        // Insert "(" immediately before "@john" ("before |@john after").
        await tester.placeCaretInParagraph("1", 7);
        await tester.typeImeText("(");

        // Insert ")" immediately after "@john" ("before (@john| after").
        await tester.placeCaretInParagraph("1", 13);
        await tester.typeImeText(")");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before (@john) after");
        expect(
          text.getAttributionSpansByFilter((a) => a is CommittedStableTagAttribution),
          {
            const AttributionSpan(
              attribution: CommittedStableTagAttribution("john"),
              start: 8,
              end: 12,
            ),
          },
        );
      });
    });

    group("edge cases and bug regressions >", () {
      testWidgetsOnAllPlatforms("programmatic partial delete of committed tag with null selection does not crash",
          (tester) async {
        final context = await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("Hi "),
              ),
            ],
          ),
        );

        await tester.placeCaretInParagraph("1", 3);
        await tester.typeImeText("@john.");

        // Clear selection so composer.selection is null.
        context.editor.execute([const ClearSelectionRequest()]);
        await tester.pump();
        expect(SuperEditorInspector.findDocumentSelection(), isNull);

        // Programmatically delete one character inside "@john" (e.g., "n" at index 7).
        context.editor.execute([
          DeleteContentRequest(
            documentRange: const DocumentRange(
              start: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 7)),
              end: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 8)),
            ),
          ),
        ]);
        await tester.pump();

        // Entire committed tag is removed cleanly without throwing.
        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "Hi .");
      });

      testWidgetsOnAllPlatforms(
          "handles placeExtent, pushExtent, and null-oldSelection selection changes without crashing", (tester) async {
        final context = await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("Hi "),
              ),
            ],
          ),
        );

        await tester.placeCaretInParagraph("1", 3);
        await tester.typeImeText("@john after");

        // 1. placeExtent with collapsed selection inside "@john" (like Android drag handle) -> pushes caret cleanly.
        context.editor.execute([
          const ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 6)),
            ),
            SelectionChangeType.placeExtent,
            SelectionReason.userInteraction,
          ),
        ]);
        await tester.pump();
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 8)),
          ),
        );

        // 2. placeExtent with expanded selection (base=0, extent=6 inside "@john") -> preserves base=0, pushes extent=8.
        context.editor.execute([
          const ChangeSelectionRequest(
            DocumentSelection(
              base: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
              extent: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 6)),
            ),
            SelectionChangeType.placeExtent,
            SelectionReason.userInteraction,
          ),
        ]);
        await tester.pump();
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection(
            base: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 8)),
          ),
        );

        // 3. Clear selection, then pushCaret directly into "@john" (oldSelection == null) -> no crash.
        context.editor.execute([const ClearSelectionRequest()]);
        await tester.pump();
        context.editor.execute([
          const ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 5)),
            ),
            SelectionChangeType.pushCaret,
            SelectionReason.userInteraction,
          ),
        ]);
        await tester.pump();
        final sel = SuperEditorInspector.findDocumentSelection();
        expect(sel, isNotNull);
        expect(sel!.isCollapsed, isTrue);
        final offset = (sel.extent.nodePosition as TextNodePosition).offset;
        expect(offset == 3 || offset == 8, isTrue);
      });

      testWidgetsOnAllPlatforms("indexes pre-existing tags on attach and removes tags when node is deleted",
          (tester) async {
        final plugin = StableTagPlugin(
          exitBehavior: StableTagExitBehavior.markUnbound,
        );
        final doc = MutableDocument(
          nodes: [
            ParagraphNode(
              id: "1",
              text: AttributedText(
                "@alice @bob ",
                AttributedSpans(
                  attributions: [
                    const SpanMarker(
                      attribution: CommittedStableTagAttribution("alice"),
                      offset: 0,
                      markerType: SpanMarkerType.start,
                    ),
                    const SpanMarker(
                      attribution: CommittedStableTagAttribution("alice"),
                      offset: 5,
                      markerType: SpanMarkerType.end,
                    ),
                    const SpanMarker(
                      attribution: stableTagUnboundAttribution,
                      offset: 7,
                      markerType: SpanMarkerType.start,
                    ),
                    const SpanMarker(
                      attribution: stableTagUnboundAttribution,
                      offset: 10,
                      markerType: SpanMarkerType.end,
                    ),
                  ],
                ),
              ),
            ),
            ParagraphNode(
              id: "2",
              text: AttributedText("second paragraph"),
            ),
          ],
        );

        final context = await _pumpTestEditor(
          tester,
          doc,
          plugin: plugin,
        );

        expect(plugin.tagIndex.getAllCommittedTags().length, 1);
        expect(plugin.tagIndex.getCommittedTagsInTextNode("1").first.tag, const Tag("@", "alice"));
        expect(plugin.tagIndex.getAllUnboundTags().length, 1);
        expect(plugin.tagIndex.getUnboundTagsInTextNode("1").first.tag, const Tag("@", "bob"));

        // Delete node "1" and verify its tags are removed from the index.
        context.editor.execute([
          DeleteNodeRequest(nodeId: "1"),
        ]);
        await tester.pump();

        expect(plugin.tagIndex.getAllCommittedTags(), isEmpty);
        expect(plugin.tagIndex.getAllUnboundTags(), isEmpty);
      });

      testWidgetsOnDesktop("inserting an excluded character in the middle of a composing tag leaves no orphan span",
          (tester) async {
        final plugin = StableTagPlugin(
          exitBehavior: StableTagExitBehavior.cancel,
        );
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("@hello");

        // Move caret to "@he|llo" and insert a space (excluded character).
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.typeImeText(" ");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "@he llo");
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(
          text.getAttributionSpansByFilter((a) => a == stableTagComposingAttribution),
          isEmpty,
        );
      });
    });
  });
}

Future<TestDocumentContext> _pumpTestEditor(
  WidgetTester tester,
  MutableDocument document, {
  TagRule? tagRule,
  StableTagExitBehavior exitBehavior = StableTagExitBehavior.commit,
  bool cancelOnLeadingSpace = false,
  StableTagPlugin? plugin,
}) async {
  assert(tagRule == null || plugin == null,
      "You can provide a custom tagRule, or a custom StableTagPlugin, but not both");

  final stableTagPlugin = plugin ??
      StableTagPlugin(
        tagRule: tagRule ?? userTagRule,
        exitBehavior: exitBehavior,
        cancelOnLeadingSpace: cancelOnLeadingSpace,
      );

  return await tester //
      .createDocument()
      .withCustomContent(document)
      .withPlugin(stableTagPlugin)
      .pump();
}

class _UserMentionAttribution extends CommittedStableTagAttribution {
  const _UserMentionAttribution({
    required this.userId,
    required this.displayName,
  }) : super(displayName);

  final String userId;
  final String displayName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _UserMentionAttribution &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          displayName == other.displayName;

  @override
  int get hashCode => userId.hashCode ^ displayName.hashCode;
}

extension _ComposingStableTagTestExt on ComposingStableTag {
  Tag get tag => Tag(trigger, token);
}
