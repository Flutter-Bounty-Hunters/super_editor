import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_robots/flutter_test_robots.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_editor_test.dart";

import "../../test_documents.dart";

void main() {
  group("SuperEditor action tags >", () {
    group("composing >", () {
      testWidgetsOnAllPlatforms("can start at the beginning of a paragraph", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);

        // Compose an action tag.
        await tester.typeImeText("/header");

        // Ensure that the tag has a composing attribution.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "/header");
        expect(
          text.getAttributedRange({actionTagComposingAttribution}, 0),
          const SpanRange(0, 6),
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

        // Compose an action tag.
        await tester.typeImeText("/header");

        // Ensure that the tag has a composing attribution.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before /header after");
        expect(
          text.getAttributedRange({actionTagComposingAttribution}, 7),
          const SpanRange(7, 13),
        );
      });

      testWidgetsOnAllPlatforms("can start at the beginning of a word", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before after"),
              ),
            ],
          ),
        );

        // Place the caret at "before |after"
        await tester.placeCaretInParagraph("1", 7);

        // Compose an action tag, typing at "|after".
        await tester.typeImeText("/header");

        // Ensure that "/header" was attributed but "after" was left unnattributed.
        final spans = SuperEditorInspector.findTextInComponent("1").getAttributionSpansInRange(
          attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
          range: const SpanRange(0, 19),
        );
        expect(spans.length, 1);
        expect(
          spans.first,
          const AttributionSpan(
            attribution: actionTagComposingAttribution,
            start: 7,
            end: 13,
          ),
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

        // Compose an action tag and more content after a space.
        await tester.typeImeText("/header after");

        // Ensure that there's no more composing attribution because the tag
        // should have been submitted.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before /header after");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(0, 18),
          ),
          isEmpty,
        );
        expect(
          text.getAttributedRange({actionTagCancelledAttribution}, 7),
          const SpanRange(7, 7),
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
          tagRule: TagRule(trigger: "/"),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose an action tag.
        await tester.typeImeText("/header");

        // Ensure that we started a composing tag before adding a space.
        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before /header");
        expect(
          text.getAttributedRange({actionTagComposingAttribution}, 7),
          const SpanRange(7, 13),
        );

        await tester.typeImeText(" after");

        // Ensure that the composing attribution continues after the space.
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before /header after");
        expect(
          text.getAttributedRange({actionTagComposingAttribution}, 7),
          const SpanRange(7, 19),
        );
      });

      testWidgetsOnAllPlatforms("can be configured to use a different trigger", (tester) async {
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
          tagRule: TagRule(trigger: "@", excludedCharacters: {" "}),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose an action tag.
        await tester.typeImeText("@john");

        // Ensure that we're composing an action tag.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before @john");
        expect(
          text.getAttributedRange({actionTagComposingAttribution}, 7),
          const SpanRange(7, 11),
        );
      });

      testWidgetsOnAllPlatforms("does not continue when user expands the selection upstream", (tester) async {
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
                text: AttributedText(""),
              ),
            ],
          ),
        );

        // Place the caret at "before |"
        await tester.placeCaretInParagraph("1", 7);

        // Compose an action tag.
        await tester.typeImeText("/header");

        // Ensure we're composing a tag.
        AttributedText text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributedRange({actionTagComposingAttribution}, 7),
          const SpanRange(7, 13),
        );

        // Expand the selection to "before /heade|r|"
        await tester.pressShiftLeftArrow();
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection(
            base: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 14),
            ),
            extent: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 13),
            ),
          ),
        );

        // Ensure we're not composing anymore.
        text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(7, 13),
          ),
          isEmpty,
        );

        // Expand the selection to "before |/header|"
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();

        // Ensure we're still not composing.
        text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(7, 13),
          ),
          isEmpty,
        );

        // Expand the selection to "befor|e /header|"
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();

        // Ensure we're still not composing.
        text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(7, 13),
          ),
          isEmpty,
        );
      });

      testWidgetsOnAllPlatforms("does not continue when user expands the selection downstream", (tester) async {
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

        // Compose an action tag.
        await tester.typeImeText("/header");

        // Ensure we're composing a tag.
        AttributedText text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributedRange({actionTagComposingAttribution}, 7),
          const SpanRange(7, 13),
        );

        // Move the caret to "before /|header".
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();

        // Expand the selection to "before /|header a|fter"
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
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
              nodePosition: TextNodePosition(offset: 16),
            ),
          ),
        );

        // Ensure we're not composing anymore.
        text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(7, 13),
          ),
          isEmpty,
        );
      });

      testWidgetsOnAllPlatforms("cancels when the user moves the caret", (tester) async {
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

        // Compose an action tag.
        await tester.typeImeText("/header");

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
        expect(text.toPlainText(), "before /header");
        expect(
          text.getAttributedRange({actionTagCancelledAttribution}, 7),
          const SpanRange(7, 7),
        );
      });

      testWidgetsOnAllPlatforms("cancels when upstream selection collapses outside of tag", (tester) async {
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

        // Compose an action tag
        await tester.typeImeText("/header");

        // Expand the selection to "befor|e /header|"
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();

        // Collapse the selection to the upstream position.
        await tester.pressLeftArrow();

        // Ensure that the action tag was cancelled.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before /header");
        expect(
          text.getAttributedRange({actionTagCancelledAttribution}, 7),
          const SpanRange(7, 7),
        );
      });

      testWidgetsOnAllPlatforms("cancels when downstream selection collapses outside of tag", (tester) async {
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

        // Compose an action tag.
        await tester.typeImeText("/header");

        // Move caret to "before /|header after"
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();

        // Expand the selection to "before @|header a|fter"
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();

        // Collapse the selection to the downstream position.
        await tester.pressRightArrow();

        // Ensure that the action tag was cancelled.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before /header after");
        expect(
          text.getAttributedRange({actionTagCancelledAttribution}, 7),
          const SpanRange(7, 7),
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

        // Start composing a tag.
        await tester.typeImeText("/stuff");

        // Ensure that we're composing.
        var text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributedRange({actionTagComposingAttribution}, 7),
          const SpanRange(7, 12),
        );

        // Cancel composing.
        await tester.pressEscape();

        // Ensure that the composing was cancelled.
        text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(0, 12),
          ),
          isEmpty,
        );
        expect(
          text.getAttributedRange({actionTagCancelledAttribution}, 7),
          const SpanRange(7, 7),
        );

        // Start typing again.
        await tester.typeImeText(" ");

        // Ensure that we didn't start composing again.
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before /stuff ");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(0, 13),
          ),
          isEmpty,
        );
        expect(
          text.getAttributedRange({actionTagCancelledAttribution}, 7),
          const SpanRange(7, 7),
        );
      });

      testWidgetsOnDesktop("cancels composing when deleting the trigger character", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before after"),
              ),
            ],
          ),
        );

        // Place the caret at "before |after"
        await tester.placeCaretInParagraph("1", 7);

        // Start composing a tag.
        await tester.typeImeText("/");

        // Press backspace to delete the tag.
        await tester.pressBackspace();

        // Ensure nothing is attributed, because we didn't type any characters
        // after the initial "/".
        expect(
          SuperEditorInspector.findTextInComponent("1").getAttributionSpansInRange(
            attributionFilter: (candidate) => candidate == actionTagComposingAttribution,
            range: const SpanRange(0, 13),
          ),
          isEmpty,
        );

        // Start composing the tag again.
        await tester.typeImeText("/header");

        // Ensure that "/header" is attributed.
        final spans = SuperEditorInspector.findTextInComponent("1").getAttributionSpansInRange(
          attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
          range: const SpanRange(0, 19),
        );
        expect(spans.length, 1);
        expect(
          spans.first,
          const AttributionSpan(
            attribution: actionTagComposingAttribution,
            start: 7,
            end: 13,
          ),
        );
      });

      testWidgetsOnMobile("cancels composing when deleting the trigger character with software keyboard",
          (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before after"),
              ),
            ],
          ),
        );

        // Place the caret at "before |after"
        await tester.placeCaretInParagraph("1", 7);

        // Start composing a tag.
        await tester.typeImeText("/");

        // Simulate the user pressing backspace on the software keyboard.
        await tester.ime.sendDeltas([
          const TextEditingDeltaNonTextUpdate(
            oldText: ". before /after",
            selection: TextSelection(baseOffset: 9, extentOffset: 9),
            composing: TextRange.empty,
          ),
          const TextEditingDeltaDeletion(
            oldText: ". before /after",
            deletedRange: TextSelection(baseOffset: 9, extentOffset: 10),
            selection: TextSelection(baseOffset: 9, extentOffset: 9),
            composing: TextRange.empty,
          ),
        ]);

        // Ensure nothing is attributed, because we didn't type any characters
        // after the initial "/".
        expect(
          SuperEditorInspector.findTextInComponent("1").getAttributionSpansInRange(
            attributionFilter: (candidate) => candidate == actionTagComposingAttribution,
            range: const SpanRange(0, 13),
          ),
          isEmpty,
        );

        // Start composing the tag again.
        await tester.typeImeText("/header");

        // Ensure that "/header" is attributed.
        final spans = SuperEditorInspector.findTextInComponent("1").getAttributionSpansInRange(
          attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
          range: const SpanRange(0, 19),
        );
        expect(spans.length, 1);
        expect(
          spans.first,
          const AttributionSpan(
            attribution: actionTagComposingAttribution,
            start: 7,
            end: 13,
          ),
        );
      });

      testWidgetsOnAllPlatforms("does not re-apply a canceled tag", (tester) async {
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

        // Place the caret at "before | after"
        await tester.placeCaretInParagraph("1", 7);

        // Start composing a tag.
        await tester.typeImeText("/");

        // Ensure that we're composing.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributedRange({actionTagComposingAttribution}, 7),
          const SpanRange(7, 7),
        );

        // Move the caret to "before |/ after"
        await tester.pressLeftArrow();

        // Ensure we are not composing anymore.
        expect(
          SuperEditorInspector.findTextInComponent("1").getAttributionSpansInRange(
            attributionFilter: (candidate) => candidate == actionTagComposingAttribution,
            range: const SpanRange(0, 14),
          ),
          isEmpty,
        );

        // Move the caret to "before /| after"
        await tester.pressRightArrow();

        // Ensure we are still not composing.
        expect(
          SuperEditorInspector.findTextInComponent("1").getAttributionSpansInRange(
            attributionFilter: (candidate) => candidate == actionTagComposingAttribution,
            range: const SpanRange(0, 14),
          ),
          isEmpty,
        );
      });

      testWidgetsOnAllPlatforms("only notifies tag index listeners when tags change", (tester) async {
        final actionTagPlugin = ActionTagsPlugin();

        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: actionTagPlugin,
        );
        await tester.placeCaretInParagraph("1", 0);

        // Listen for tag notifications.
        var tagNotificationCount = 0;
        actionTagPlugin.composingActionTag.addListener(() {
          tagNotificationCount += 1;
        });

        // Type some non tag text.
        await tester.typeImeText("hello ");

        // Ensure that no tag notifications were sent, because the typed text
        // has no tag artifacts.
        expect(tagNotificationCount, 0);

        // Start a tag.
        await tester.typeImeText("/");

        // Ensure that we received one notification when the tag started.
        expect(tagNotificationCount, 1);

        // Create and update a tag.
        await tester.typeImeText("world");

        // Ensure that we received a notification for every character we typed.
        expect(tagNotificationCount, 6);

        // Cancel the tag.
        await tester.pressEscape();

        // Ensure that we received a notification when the tag was cancelled.
        expect(tagNotificationCount, 7);
      });

      testWidgetsOnAllPlatforms("does not start composing when placing the caret at an existing tag pattern",
          (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("This is origin/main branch"),
              ),
            ],
          ),
        );

        // Place the caret at "mai|n".
        await tester.placeCaretInParagraph("1", 18);

        // Ensure that we are not composing a tag.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(0, 26),
          ),
          isEmpty,
        );
      });

      testWidgetsOnAllPlatforms("updates composing when moving the caret within an existing composing tag",
          (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);

        // Compose an action tag.
        await tester.typeImeText("/header");

        // Ensure that the tag has a composing attribution.
        final textBefore = SuperEditorInspector.findTextInComponent("1");
        expect(
          textBefore.getAttributedRange({actionTagComposingAttribution}, 0),
          const SpanRange(0, 6),
        );

        // Press the left arrow to move the caret within the tag.
        await tester.pressLeftArrow();

        // Ensure that the tag was updated.
        final textAfter = SuperEditorInspector.findTextInComponent("1");
        expect(
          textAfter.getAttributedRange({actionTagComposingAttribution}, 0),
          const SpanRange(0, 5),
        );
      });
    });

    group("submissions >", () {
      testWidgetsOnAllPlatforms("at the beginning of a paragraph", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );

        // Place the caret in the empty paragraph.
        await tester.placeCaretInParagraph("1", 0);

        // Compose an action tag.
        await tester.typeImeText("/header");

        // Submit the tag.
        await tester.pressEnter();

        // Ensure that the action tag was removed after submission.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "");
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

        // Compose an action tag
        await tester.typeImeText("/header");

        // Submit the tag.
        await tester.pressEnter();

        // Ensure that the action tag was removed.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before ");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(0, 6),
          ),
          isEmpty,
        );
      });

      testWidgetsOnAllPlatforms("in the middle of text", (tester) async {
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

        // Place the caret at "before | after"
        await tester.placeCaretInParagraph("1", 7);

        // Compose an action tag
        await tester.typeImeText("/header");

        // Submit the tag.
        await tester.pressEnter();

        // Ensure that the action tag was removed.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before  after");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(0, 12),
          ),
          isEmpty,
        );
      });

      testWidgetsOnAllPlatforms("at the beginning of a word", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before after"),
              ),
            ],
          ),
        );

        // Place the caret at "before |after".
        await tester.placeCaretInParagraph("1", 7);

        // Compose an action tag.
        await tester.typeImeText("/header");

        // Ensure only "/header" is attributed.
        AttributedText? text = SuperEditorInspector.findTextInComponent("1");
        final spans = text.getAttributionSpansInRange(
          attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
          range: const SpanRange(0, 19),
        );
        expect(spans.length, 1);
        expect(
          spans.first,
          const AttributionSpan(
            attribution: actionTagComposingAttribution,
            start: 7,
            end: 13,
          ),
        );

        // Submit the tag.
        await tester.pressEnter();

        // Ensure that the action tag was removed.
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before after");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(0, 12),
          ),
          isEmpty,
        );
      });

      testWidgetsOnAllPlatforms("deletes custom trigger and token on submit", (tester) async {
        final plugin = ActionTagsPlugin(
          tagRule: TagRule(trigger: "@", excludedCharacters: {" "}),
        );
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
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 7);
        await tester.typeImeText("@assign");
        expect(plugin.composingActionTag.value?.tag, const Tag("@", "assign"));

        await tester.pressEnter();

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before  after");
        expect(plugin.composingActionTag.value, isNull);
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(0, 12),
          ),
          isEmpty,
        );
      });
    });

    group("validPrecedingCharacters >", () {
      testWidgetsOnAllPlatforms("ignores mid-word triggers when whitespace is required", (tester) async {
        final plugin = ActionTagsPlugin(
          tagRule: TagRule(
            trigger: "/",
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
        await tester.typeImeText("origin/main");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "origin/main");
        expect(plugin.composingActionTag.value, isNull);
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(0, 10),
          ),
          isEmpty,
        );

        // Submitting when no tag is composing must not delete "/main".
        await tester.pressEnter();
        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "origin/main");
      });

      testWidgetsOnAllPlatforms("activates at start of paragraph and after whitespace", (tester) async {
        final plugin = ActionTagsPlugin(
          tagRule: TagRule(
            trigger: "/",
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
        await tester.typeImeText("/first");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "first"));
        expect(
          SuperEditorInspector.findTextInComponent("1").getAttributedRange({actionTagComposingAttribution}, 0),
          const SpanRange(0, 5),
        );

        await tester.typeImeText(" /second");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "second"));
        expect(
          SuperEditorInspector.findTextInComponent("1").getAttributedRange({actionTagComposingAttribution}, 7),
          const SpanRange(7, 13),
        );
      });

      testWidgetsOnDesktop("cancels composing when space before trigger is deleted", (tester) async {
        final plugin = ActionTagsPlugin(
          tagRule: TagRule(
            trigger: "/",
            excludedCharacters: {" "},
            validPrecedingCharacters: whitespaceCharacters,
          ),
        );
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("origin "),
              ),
            ],
          ),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 7);
        await tester.typeImeText("/main");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "main"));

        // Move caret immediately before "/" ("origin |/main") and press Backspace.
        // Moving before "/" already cancels composing; re-check there's no active composing tag.
        await tester.placeCaretInParagraph("1", 7);
        await tester.pressBackspace();

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "origin/main");
        expect(plugin.composingActionTag.value, isNull);
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(0, 10),
          ),
          isEmpty,
        );
      });
    });

    group("multi-character and overlapping triggers >", () {
      testWidgetsOnAllPlatforms("requires full multi-character trigger to start composing and submits full trigger",
          (tester) async {
        final plugin = ActionTagsPlugin(
          tagRule: TagRule(
            trigger: "//",
            excludedCharacters: {" "},
            validPrecedingCharacters: whitespaceCharacters,
          ),
        );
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
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 7);

        // Single "/" should not start composing.
        await tester.typeImeText("/");
        expect(plugin.composingActionTag.value, isNull);

        // Second "/" completes "//" trigger.
        await tester.typeImeText("/todo");
        expect(plugin.composingActionTag.value?.tag, const Tag("//", "todo"));
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before //todo");
        expect(
          text.getAttributedRange({actionTagComposingAttribution}, 7),
          const SpanRange(7, 12),
        );

        // Submitting deletes the entire "//todo".
        await tester.pressEnter();
        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "before ");
        expect(plugin.composingActionTag.value, isNull);
      });

      testWidgetsOnAllPlatforms("marks full multi-character trigger cancelled on Escape", (tester) async {
        final plugin = ActionTagsPlugin(
          tagRule: TagRule(trigger: "//", excludedCharacters: {" "}),
        );
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("//todo");
        expect(plugin.composingActionTag.value?.tag, const Tag("//", "todo"));

        await tester.pressEscape();

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(plugin.composingActionTag.value, isNull);
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(0, 5),
          ),
          isEmpty,
        );
        expect(
          text.getAttributedRange({actionTagCancelledAttribution}, 0),
          const SpanRange(0, 1),
        );
      });

      testWidgetsOnAllPlatforms("cancels when caret moves inside a multi-character trigger", (tester) async {
        final plugin = ActionTagsPlugin(
          tagRule: TagRule(trigger: "//", excludedCharacters: {" "}),
        );
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("//todo");
        expect(plugin.composingActionTag.value?.tag, const Tag("//", "todo"));

        // Move caret to "/|/todo" (offset 1, inside the 2-char trigger).
        await tester.placeCaretInParagraph("1", 1);

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(plugin.composingActionTag.value, isNull);
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: const SpanRange(0, 5),
          ),
          isEmpty,
        );
      });

      testWidgetsOnDesktop("cancels cleanly when backspacing second character of multi-character trigger",
          (tester) async {
        final plugin = ActionTagsPlugin(
          tagRule: TagRule(trigger: "//", excludedCharacters: {" "}),
        );
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("//");
        expect(plugin.composingActionTag.value?.tag, const Tag("//", ""));

        // Backspace deletes the second "/".
        await tester.pressBackspace();

        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "/");
        expect(plugin.composingActionTag.value, isNull);
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) =>
                attribution == actionTagComposingAttribution || attribution == actionTagCancelledAttribution,
            range: const SpanRange(0, 0),
          ),
          isEmpty,
        );

        // Re-typing "/" restarts composing without being blocked by a stale cancelled attribution.
        await tester.typeImeText("/note");
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "//note");
        expect(plugin.composingActionTag.value?.tag, const Tag("//", "note"));
        expect(
          text.getAttributedRange({actionTagComposingAttribution}, 0),
          const SpanRange(0, 5),
        );
      });

      testWidgetsOnAllPlatforms("supports overlapping triggers and upgrades to longer trigger", (tester) async {
        final plugin = ActionTagsPlugin(
          tagRule: TagRule.multiple(
            {"/", "//"},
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
        await tester.typeImeText("/");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", ""));

        await tester.typeImeText("/cmd");
        expect(plugin.composingActionTag.value?.tag, const Tag("//", "cmd"));

        await tester.pressEnter();
        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "");
        expect(plugin.composingActionTag.value, isNull);
      });
    });

    group("spaces during composition >", () {
      testWidgetsOnAllPlatforms("composes and submits multi-word tag without swallowing downstream text",
          (tester) async {
        final plugin = ActionTagsPlugin(
          tagRule: TagRule(
            trigger: "/",
            validPrecedingCharacters: whitespaceCharacters,
          ),
        );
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
          plugin: plugin,
        );

        // Place caret at "before | after".
        await tester.placeCaretInParagraph("1", 7);
        await tester.typeImeText("/create new task");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before /create new task after");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "create new task"));
        expect(
          text.getAttributedRange({actionTagComposingAttribution}, 7),
          const SpanRange(7, 22),
        );

        // Submit removes only "/create new task", leaving "before  after".
        await tester.pressEnter();
        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "before  after");
        expect(plugin.composingActionTag.value, isNull);
      });

      testWidgetsOnAllPlatforms("does not retroactively activate an earlier stray trigger when spaces are allowed",
          (tester) async {
        final plugin = ActionTagsPlugin(
          tagRule: TagRule(
            trigger: "/",
            validPrecedingCharacters: whitespaceCharacters,
          ),
        );
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("foo /bar baz"),
              ),
            ],
          ),
          plugin: plugin,
        );

        // Place caret at end ("foo /bar baz|") and type regular text.
        await tester.placeCaretInParagraph("1", 12);
        await tester.typeImeText(" qux");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "foo /bar baz qux");
        expect(plugin.composingActionTag.value, isNull);
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: SpanRange(0, text.length - 1),
          ),
          isEmpty,
        );
      });

      testWidgetsOnDesktop("cancels on leading space when cancelOnLeadingSpace is true", (tester) async {
        final plugin = ActionTagsPlugin(
          tagRule: TagRule(
            trigger: "/",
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
        await tester.typeImeText("/ ");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "/ ");
        expect(plugin.composingActionTag.value, isNull);
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: SpanRange(0, text.length - 1),
          ),
          isEmpty,
        );

        // Typing "/a", backspacing "a", then typing " " also cancels.
        await tester.typeImeText("/a");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "a"));
        await tester.pressBackspace();
        expect(plugin.composingActionTag.value?.tag, const Tag("/", ""));
        await tester.typeImeText(" ");
        expect(plugin.composingActionTag.value, isNull);

        // Spaces AFTER non-empty token are still allowed.
        await tester.typeImeText("/task two");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "task two"));
      });
    });

    group("user interactions >", () {
      testWidgetsOnAllPlatforms("tapping inside, before, and after a composing tag updates or cancels appropriately",
          (tester) async {
        final plugin = ActionTagsPlugin();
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
          plugin: plugin,
        );

        // Compose "/header" at "before | after".
        await tester.placeCaretInParagraph("1", 7);
        await tester.typeImeText("/header");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "header"));

        // Tap inside the tag at "before /hea|der after" (offset 11).
        await tester.placeCaretInParagraph("1", 11);
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "hea"));
        expect(
          SuperEditorInspector.findTextInComponent("1").getAttributedRange({actionTagComposingAttribution}, 7),
          const SpanRange(7, 10),
        );

        // Tap before trigger at "before |/header after" (offset 7) -> cancels.
        await tester.placeCaretInParagraph("1", 7);
        expect(plugin.composingActionTag.value, isNull);
        expect(
          SuperEditorInspector.findTextInComponent("1").getAttributedRange({actionTagCancelledAttribution}, 7),
          const SpanRange(7, 7),
        );

        // Compose a new tag at end of paragraph, then tap outside after it -> cancels.
        await tester.placeCaretInParagraph("1", 20);
        await tester.typeImeText(" /cmd");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "cmd"));

        await tester.placeCaretInParagraph("1", 0);
        expect(plugin.composingActionTag.value, isNull);
      });

      testWidgetsOnDesktop("arrowing left/right inside a composing tag updates token and cancels before trigger",
          (tester) async {
        final plugin = ActionTagsPlugin();
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("/abc");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "abc"));

        // Left arrow -> "/ab|c"
        await tester.pressLeftArrow();
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "ab"));

        // Left arrow -> "/a|bc"
        await tester.pressLeftArrow();
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "a"));

        // Right arrow -> "/ab|c"
        await tester.pressRightArrow();
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "ab"));

        // Left arrow x2 -> "/|abc"
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        expect(plugin.composingActionTag.value?.tag, const Tag("/", ""));

        // Left arrow -> "|/abc" (before trigger) cancels.
        await tester.pressLeftArrow();
        expect(plugin.composingActionTag.value, isNull);
      });

      testWidgetsOnDesktop("inserting, backspacing, and forward-deleting inside a composing tag updates it",
          (tester) async {
        final plugin = ActionTagsPlugin();
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("/hdr");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "hdr"));

        // Move caret to "/h|dr" and insert "ea" -> "/hea|dr" (composing up to caret: "/hea").
        await tester.pressLeftArrow();
        await tester.pressLeftArrow();
        await tester.typeImeText("ea");
        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "/headr");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "hea"));

        // Forward-delete "d" -> "/hea|r".
        await tester.pressDelete();
        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "/hear");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "hea"));

        // Backspace "a" -> "/he|r".
        await tester.pressBackspace();
        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "/her");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "he"));
      });

      testWidgetsOnAllPlatforms("cancels composing when selection is cleared (blur)", (tester) async {
        final plugin = ActionTagsPlugin();
        final context = await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("/task");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "task"));

        // Simulate editor losing focus / clearing selection.
        context.editor.execute([const ClearSelectionRequest()]);
        await tester.pump();

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(plugin.composingActionTag.value, isNull);
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
            range: SpanRange(0, text.length - 1),
          ),
          isEmpty,
        );
        expect(
          text.getAttributedRange({actionTagCancelledAttribution}, 0),
          const SpanRange(0, 0),
        );
      });

      testWidgetsOnDesktop("heals cancelled attribution when trigger is deleted so a new tag can be composed",
          (tester) async {
        final plugin = ActionTagsPlugin();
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
          plugin: plugin,
        );

        await tester.placeCaretInParagraph("1", 7);
        await tester.typeImeText("/old");
        await tester.pressEscape();

        // Confirm cancelled attribution is on "/".
        expect(
          SuperEditorInspector.findTextInComponent("1").getAttributedRange({actionTagCancelledAttribution}, 7),
          const SpanRange(7, 7),
        );

        // Delete "/old" completely.
        await tester.pressBackspace();
        await tester.pressBackspace();
        await tester.pressBackspace();
        await tester.pressBackspace();

        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before ");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution == actionTagCancelledAttribution,
            range: SpanRange(0, text.length - 1),
          ),
          isEmpty,
        );

        // Typing a new action tag at the same offset composes normally.
        await tester.typeImeText("/new");
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before /new");
        expect(plugin.composingActionTag.value?.tag, const Tag("/", "new"));
        expect(
          text.getAttributedRange({actionTagComposingAttribution}, 7),
          const SpanRange(7, 10),
        );
      });
    });
  });

  group("selections >", () {
    testWidgetsOnArbitraryDesktop("does not extract a tag when the selection is expanded", (tester) async {
      await _pumpTestEditor(
        tester,
        MutableDocument(nodes: [
          ParagraphNode(id: "1", text: AttributedText("A paragraph")),
          // It's important that the second paragraph is longer than the first to ensure
          // that we don't try to access a character in the first paragraph using an index
          // from the second paragraph.
          ParagraphNode(id: "2", text: AttributedText("Another paragraph with longer text")),
        ]),
      );

      // Place the caret at the end of the second paragraph.
      await tester.placeCaretInParagraph("2", 34);

      // Press CMD + SHIFT + ARROW UP to expand the selection to the beginning of
      // the document.
      await tester.pressShiftCmdUpArrow();

      // Ensure nothing in the first paragraph is attributed.
      final firstParagraphText = SuperEditorInspector.findTextInComponent("1");
      expect(
        firstParagraphText.getAttributionSpansInRange(
          attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
          range: SpanRange(0, firstParagraphText.length),
        ),
        isEmpty,
      );

      // Ensure nothing in the second paragraph is attributed.
      final secondParagraphText = SuperEditorInspector.findTextInComponent("1");
      expect(
        secondParagraphText.getAttributionSpansInRange(
          attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
          range: SpanRange(0, secondParagraphText.length),
        ),
        isEmpty,
      );
    });

    testWidgetsOnAllPlatforms("does not extract a tag when expanding the selection from a non-text node",
        (tester) async {
      await _pumpTestEditor(
        tester,
        paragraphThenHrDoc(),
      );

      // Create cancelled action tag
      await tester.placeCaretInParagraph("1", 0);
      await tester.typeImeText("/header ");

      // Place cursor at the end of the horizontal rule/block node
      await tester.pressDownArrow();
      await tester.pressRightArrow();

      // Expand the selection to the first paragraph.
      await tester.pressShiftLeftArrow();
      await tester.pressShiftUpArrow();

      // Ensure nothing in the paragraph is attributed.
      final text = SuperEditorInspector.findTextInComponent("1");
      expect(
        text.getAttributionSpansInRange(
          attributionFilter: (attribution) => attribution == actionTagComposingAttribution,
          range: SpanRange(0, text.length),
        ),
        isEmpty,
      );
    });
  });
}

Future<TestDocumentContext> _pumpTestEditor(
  WidgetTester tester,
  MutableDocument document, {
  TagRule? tagRule,
  bool cancelOnLeadingSpace = false,
  ActionTagsPlugin? plugin,
}) async {
  assert(tagRule == null || plugin == null,
      "You can provide a custom tagRule, or a custom ActionsTagPlugin, but not both");

  final actionTagPlugin = plugin ??
      ActionTagsPlugin(
        tagRule: tagRule ?? defaultActionTagRule,
        cancelOnLeadingSpace: cancelOnLeadingSpace,
      );

  return await tester //
      .createDocument()
      .withCustomContent(document)
      .withAddedKeyboardActions(prepend: [
        // In real apps, the app needs to decide when to submit an action tag.
        // For the purpose of tests, we'll arbitrarily choose to submit on enter.
        _submitOnEnter,
      ])
      .withPlugin(actionTagPlugin)
      .pump();
}

ExecutionInstruction _submitOnEnter({
  required SuperEditorContext editContext,
  required KeyEvent keyEvent,
}) {
  if (keyEvent is! KeyDownEvent && keyEvent is! KeyRepeatEvent) {
    return ExecutionInstruction.continueExecution;
  }
  if (keyEvent.logicalKey != LogicalKeyboardKey.enter) {
    return ExecutionInstruction.continueExecution;
  }

  editContext.editor.execute([
    const SubmitComposingActionTagRequest(),
  ]);

  return ExecutionInstruction.haltExecution;
}
