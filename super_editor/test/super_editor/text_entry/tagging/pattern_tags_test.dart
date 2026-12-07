import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_robots/flutter_test_robots.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_editor_test.dart";

import "../../test_documents.dart";

void main() {
  group("SuperEditor pattern tags >", () {
    group("composing >", () {
      testWidgetsOnAllPlatforms("doesn't attribute a single #", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);

        // Insert a single "#".
        await tester.typeImeText("#");

        // Ensure that no hash tag was created.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "#");
        expect(
          text.hasAttributionAt(0, attribution: const PatternTagAttribution()),
          isFalse,
        );
      });

      testWidgetsOnAllPlatforms("can start at the beginning of a paragraph", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);

        // Compose a pattern tag.
        await tester.typeImeText("#flutter");

        // Ensure that the tag has a composing attribution.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "#flutter");
        expect(
          text.getAttributedRange({const PatternTagAttribution()}, 0),
          const SpanRange(0, 7),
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

        // Place the caret at "before |".
        await tester.placeCaretInParagraph("1", 7);

        // Compose a pattern tag.
        await tester.typeImeText("#flutter");

        // Ensure that the tag has a composing attribution.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before #flutter after");
        expect(
          text.getAttributedRange({const PatternTagAttribution()}, 7),
          const SpanRange(7, 14),
        );
      });

      testWidgetsOnAllPlatforms("can start at the beginning of an existing word", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText("before flutter after"),
              ),
            ],
          ),
        );

        // Place the caret at "before |flutter".
        await tester.placeCaretInParagraph("1", 7);

        // Type the trigger to start composing a tag.
        await tester.typeImeText("#");

        // Ensure that the tag has a composing attribution.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before #flutter after");
        expect(
          text.getAttributedRange({const PatternTagAttribution()}, 7),
          const SpanRange(7, 14),
        );
      });

      testWidgetsOnAllPlatforms("removes tag when deleting back to the #", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);

        // Compose a pattern tag.
        await tester.typeImeText("#flutter");

        // Delete all the way back to the "#".
        await tester.pressBackspace();
        await tester.pressBackspace();
        await tester.pressBackspace();
        await tester.pressBackspace();
        await tester.pressBackspace();
        await tester.pressBackspace();
        await tester.pressBackspace();

        // Ensure that the tag doesn't have a composing attribution.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "#");
        expect(
          text.hasAttributionAt(0, attribution: const PatternTagAttribution()),
          isFalse,
        );
      });

      testWidgetsOnAllPlatforms("does not continue after a space", (tester) async {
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

        // Place the caret at "before |".
        await tester.placeCaretInParagraph("1", 7);

        // Compose a hash tag.
        await tester.typeImeText("#flutter after");

        // Ensure that there's no more composing attribution because the tag
        // should have been committed.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before #flutter after");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution is PatternTagAttribution,
            range: const SpanRange(0, 18),
          ),
          {
            const AttributionSpan(
              attribution: PatternTagAttribution(),
              start: 7,
              end: 14,
            ),
          },
        );
      });

      testWidgetsOnAllPlatforms("does not continue after a period", (tester) async {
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

        // Place the caret at "before |".
        await tester.placeCaretInParagraph("1", 7);

        // Compose a hash tag with a period after it.
        await tester.typeImeText("#flutter. after");

        // Ensure that the hash tag doesn't include the period.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before #flutter. after");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution is PatternTagAttribution,
            range: const SpanRange(0, 19),
          ),
          {
            const AttributionSpan(
              attribution: PatternTagAttribution(),
              start: 7,
              end: 14,
            ),
          },
        );
      });

      testWidgetsOnAllPlatforms("shrinks to wherever a period is added", (tester) async {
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

        // Place the caret at "before |".
        await tester.placeCaretInParagraph("1", 7);

        // Compose a hash tag.
        await tester.typeImeText("#flutterdart");

        // Insert a period between "flutter" and "dart".
        await tester.placeCaretInParagraph("1", 15);
        await tester.typeImeText(".");

        // Ensure that the hash tag shrunk to where the period was inserted.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before #flutter.dart");
        expect(
          text.getAttributionSpansInRange(
            attributionFilter: (attribution) => attribution is PatternTagAttribution,
            range: const SpanRange(0, 19),
          ),
          {
            const AttributionSpan(
              attribution: PatternTagAttribution(),
              start: 7,
              end: 14,
            ),
          },
        );
      });

      testWidgetsOnAllPlatforms("can create pattern tags back to back (no space)", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);

        // Compose a hash tag.
        await tester.typeImeText("hello #flutter#d");

        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "hello #flutter#d");
        expect(
          text.getAttributedRange({const PatternTagAttribution()}, 6),
          const SpanRange(6, 13),
        );
        expect(
          text.getAttributedRange({const PatternTagAttribution()}, 14),
          const SpanRange(14, 15),
        );

        // Finish the second hash tag.
        await tester.typeImeText("art");

        // Ensure that the tag has a composing attribution.
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "hello #flutter#dart");
        expect(
          text.getAttributedRange({const PatternTagAttribution()}, 6),
          const SpanRange(6, 13),
        );
        expect(
          text.getAttributedRange({const PatternTagAttribution()}, 14),
          const SpanRange(14, 18),
        );
      });

      testWidgetsOnAllPlatforms("can create pattern tags back to back (with a space)", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);

        // Compose a pattern tag.
        await tester.typeImeText("hello #flutter #dart");

        // Ensure that the tag has a composing attribution.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "hello #flutter #dart");
        expect(
          text.getAttributedRange({const PatternTagAttribution()}, 6),
          const SpanRange(6, 13),
        );
        expect(
          text.getAttributedRange({const PatternTagAttribution()}, 15),
          const SpanRange(15, 19),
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
        testContext.editor.context.patternTagIndex.addListener(() {
          tagNotificationCount += 1;
        });

        // Type some non pattern text.
        await tester.typeImeText("hello ");

        // Ensure that no tag notifications were sent, because the typed text
        // has no tag artifacts.
        expect(tagNotificationCount, 0);

        // Start a tag.
        await tester.typeImeText("#");

        // Ensure that no tag notifications were sent, because we haven't completed
        // a tag.
        expect(tagNotificationCount, 0);

        // Create and update a tag.
        await tester.typeImeText("world");

        // Ensure that we received a notification for every letter in the tag.
        expect(tagNotificationCount, 5);
      });
    });

    group("caret placement >", () {
      testWidgetsOnAllPlatforms("doesn't prevent user from tapping to place caret in tag", (tester) async {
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

        // Place the caret at "before |".
        await tester.placeCaretInParagraph("1", 7);

        // Compose and submit a hash tag.
        await tester.typeImeText("#flutter after");

        // Tap near the end of the tag.
        await tester.placeCaretInParagraph("1", 10);

        // Ensure that the caret was placed where tapped.
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 10),
            ),
          ),
        );

        // Tap near the beginning of the tag.
        await tester.placeCaretInParagraph("1", 8);

        // Ensure that the caret was placed where tapped.
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 8),
            ),
          ),
        );
      });

      testWidgetsOnAllPlatforms("pushes expanding downstream selection into the tag", (tester) async {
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

        // Place the caret at "before |".
        await tester.placeCaretInParagraph("1", 7);

        // Compose and submit a hash tag.
        await tester.typeImeText("#flutter after");

        // Place the caret at "befor|e #flutter after".
        await tester.placeCaretInParagraph("1", 5);

        // Expand downstream until we push one character into the tag.
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();
        await tester.pressShiftRightArrow();

        // Ensure that the extent was pushed into the tag.
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection(
            base: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 5),
            ),
            extent: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 8),
            ),
          ),
        );
      });

      testWidgetsOnAllPlatforms("pushes expanding upstream selection into the tag", (tester) async {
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

        // Place the caret at "before |".
        await tester.placeCaretInParagraph("1", 7);

        // Compose and submit a hash tag.
        await tester.typeImeText("#flutter after");

        // Place the caret at "before #flutter a|fter".
        await tester.placeCaretInParagraph("1", 14);

        // Expand upstream until we push one character into the tag.
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();
        await tester.pressShiftLeftArrow();

        // Ensure that the extent was pushed into the tag.
        expect(
          SuperEditorInspector.findDocumentSelection(),
          const DocumentSelection(
            base: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 14),
            ),
            extent: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 11),
            ),
          ),
        );
      });
    });

    group("editing >", () {
      testWidgetsOnAllPlatforms("user can delete pieces of tags", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);

        // Compose a pattern tag.
        await tester.typeImeText("#abcdefghij ");

        // Delete part of the end.
        await tester.placeCaretInParagraph("1", 11);
        await tester.pressBackspace();

        // Delete part of the middle.
        await tester.placeCaretInParagraph("1", 6);
        await tester.pressBackspace();

        // Delete part of the beginning.
        await tester.placeCaretInParagraph("1", 2);
        await tester.pressBackspace();

        // Ensure that the tag is still marked as a hash tag.
        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "#bcdfghi ");
        expect(
          text.getAttributedRange({const PatternTagAttribution()}, 0),
          const SpanRange(0, 7),
        );
      });

      testWidgetsOnAllPlatforms("supports inserting text before, inside, and at end of a tag", (tester) async {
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
        await tester.typeImeText("#flutter after");

        // Insert right after trigger: "before #|flutter after" -> "before #my|flutter after"
        await tester.placeCaretInParagraph("1", 8);
        await tester.typeImeText("my");
        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before #myflutter after");
        expect(
          text.getAttributedRange({const PatternTagAttribution()}, 7),
          const SpanRange(7, 16),
        );

        // Insert in the middle: "before #myflut|ter after" -> "before #myflutX|ter after"
        await tester.placeCaretInParagraph("1", 14);
        await tester.typeImeText("X");
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before #myflutXter after");
        expect(
          text.getAttributedRange({const PatternTagAttribution()}, 7),
          const SpanRange(7, 17),
        );

        // Insert at end of tag: "before #myflutXter| after" -> "before #myflutXter2| after"
        await tester.placeCaretInParagraph("1", 18);
        await tester.typeImeText("2");
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before #myflutXter2 after");
        expect(
          text.getAttributedRange({const PatternTagAttribution()}, 7),
          const SpanRange(7, 18),
        );

        // Insert space in the middle of tag: "before #my|flutXter2 after" -> shrinks to "#my"
        await tester.placeCaretInParagraph("1", 10);
        await tester.typeImeText(" ");
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "before #my flutXter2 after");
        expect(
          text.getAttributionSpansByFilter((a) => a is PatternTagAttribution),
          {
            const AttributionSpan(
              attribution: PatternTagAttribution(),
              start: 7,
              end: 9,
            ),
          },
        );
      });

      testWidgetsOnAllPlatforms("removes tag when deleting the trigger with backspace or delete", (tester) async {
        final testContext = await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("#flutter #dart");

        // Backspace on the first trigger: "#|flutter #dart"
        await tester.placeCaretInParagraph("1", 1);
        await tester.pressBackspace();

        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "flutter #dart");
        expect(
          text.getAttributionSpansByFilter((a) => a is PatternTagAttribution),
          {
            const AttributionSpan(
              attribution: PatternTagAttribution(),
              start: 8,
              end: 12,
            ),
          },
        );
        expect(testContext.editor.context.patternTagIndex.getAllTags().length, 1);

        // Forward Delete on the second trigger: "flutter |#dart"
        await tester.placeCaretInParagraph("1", 8);
        await tester.pressDelete();

        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "flutter dart");
        expect(
          text.getAttributionSpansByFilter((a) => a is PatternTagAttribution),
          isEmpty,
        );
        expect(testContext.editor.context.patternTagIndex.getAllTags(), isEmpty);
      });

      testWidgetsOnAllPlatforms("merges following word into tag when deleting separating space", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("#flutter dart");

        // Place caret at "#flutter| dart" and press forward Delete.
        await tester.placeCaretInParagraph("1", 8);
        await tester.pressDelete();

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "#flutterdart");
        expect(
          text.getAttributionSpansByFilter((a) => a is PatternTagAttribution),
          {
            const AttributionSpan(
              attribution: PatternTagAttribution(),
              start: 0,
              end: 11,
            ),
          },
        );
      });

      testWidgetsOnAllPlatforms("handles expanded selection deletion across trigger and body", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("hi #flutter bye");

        // Select "tter b" (offsets 7..13) and delete -> "hi #fluye"
        await tester.placeCaretInParagraph("1", 7);
        for (var i = 0; i < 6; i += 1) {
          await tester.pressShiftRightArrow();
        }
        await tester.pressBackspace();

        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "hi #fluye");
        expect(
          text.getAttributionSpansByFilter((a) => a is PatternTagAttribution),
          {
            const AttributionSpan(
              attribution: PatternTagAttribution(),
              start: 3,
              end: 8,
            ),
          },
        );

        // Now select "#fl" (offsets 3..6) and delete -> "hi uye" (no tag)
        await tester.placeCaretInParagraph("1", 3);
        for (var i = 0; i < 3; i += 1) {
          await tester.pressShiftRightArrow();
        }
        await tester.pressBackspace();

        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "hi uye");
        expect(
          text.getAttributionSpansByFilter((a) => a is PatternTagAttribution),
          isEmpty,
        );
      });

      testWidgetsOnAllPlatforms("allows arrow navigation freely through a tag", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
        );
        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("a #go b");

        // Place caret at "a |#go b" (offset 2) and step right through every character.
        await tester.placeCaretInParagraph("1", 2);
        for (final expectedOffset in [3, 4, 5, 6]) {
          await tester.pressRightArrow();
          expect(
            SuperEditorInspector.findDocumentSelection(),
            DocumentSelection.collapsed(
              position: DocumentPosition(
                nodeId: "1",
                nodePosition: TextNodePosition(offset: expectedOffset),
              ),
            ),
          );
        }

        // Step left back through the tag.
        for (final expectedOffset in [5, 4, 3, 2]) {
          await tester.pressLeftArrow();
          expect(
            SuperEditorInspector.findDocumentSelection(),
            DocumentSelection.collapsed(
              position: DocumentPosition(
                nodeId: "1",
                nodePosition: TextNodePosition(offset: expectedOffset),
              ),
            ),
          );
        }
      });

      testWidgetsOnAllPlatforms("indexes pre-existing pattern tags on attach", (tester) async {
        final testContext = await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText(
                  "hello #flutter world",
                  AttributedSpans(
                    attributions: [
                      const SpanMarker(
                        attribution: PatternTagAttribution(),
                        offset: 6,
                        markerType: SpanMarkerType.start,
                      ),
                      const SpanMarker(
                        attribution: PatternTagAttribution(),
                        offset: 13,
                        markerType: SpanMarkerType.end,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );

        expect(
          testContext.editor.context.patternTagIndex.getAllTags(),
          {
            const IndexedTag(Tag("#", "flutter"), "1", 6),
          },
        );
      });
    });

    group("validPrecedingCharacters >", () {
      final whitespaceGuardedRule = TagRule(
        trigger: "#",
        excludedCharacters: {" ", "."},
        validPrecedingCharacters: whitespaceCharacters,
      );

      testWidgetsOnAllPlatforms("ignores trigger in the middle of a word", (tester) async {
        final testContext = await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          tagRule: whitespaceGuardedRule,
        );
        await tester.placeCaretInParagraph("1", 0);

        await tester.typeImeText("contact#flutter");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "contact#flutter");
        expect(text.getAttributionSpansByFilter((a) => a is PatternTagAttribution), isEmpty);
        expect(testContext.editor.context.patternTagIndex.getAllTags(), isEmpty);
      });

      testWidgetsOnAllPlatforms("activates at paragraph start and after whitespace", (tester) async {
        final testContext = await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          tagRule: whitespaceGuardedRule,
        );
        await tester.placeCaretInParagraph("1", 0);

        await tester.typeImeText("#first hello #second");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "#first hello #second");
        expect(
          text.getAttributionSpansByFilter((a) => a is PatternTagAttribution),
          {
            const AttributionSpan(attribution: PatternTagAttribution(), start: 0, end: 5),
            const AttributionSpan(attribution: PatternTagAttribution(), start: 13, end: 19),
          },
        );
        expect(
          testContext.editor.context.patternTagIndex.getAllTags(),
          {
            const IndexedTag(Tag("#", "first"), "1", 0),
            const IndexedTag(Tag("#", "second"), "1", 13),
          },
        );
      });

      testWidgetsOnAllPlatforms("activates when inserting whitespace before a mid-word trigger", (tester) async {
        await _pumpTestEditor(
          tester,
          MutableDocument(
            nodes: [
              ParagraphNode(id: "1", text: AttributedText("hello#flutter")),
            ],
          ),
          tagRule: whitespaceGuardedRule,
        );

        // Place caret at "hello|#flutter" and insert a space.
        await tester.placeCaretInParagraph("1", 5);
        await tester.typeImeText(" ");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "hello #flutter");
        expect(
          text.getAttributionSpansByFilter((a) => a is PatternTagAttribution),
          {
            const AttributionSpan(attribution: PatternTagAttribution(), start: 6, end: 13),
          },
        );
      });

      testWidgetsOnAllPlatforms("invalidates tag when deleting whitespace or inserting letter before trigger",
          (tester) async {
        final testContext = await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          tagRule: whitespaceGuardedRule,
        );
        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("hello #flutter");

        // Delete the space before "#flutter" -> "hello#flutter"
        await tester.placeCaretInParagraph("1", 6);
        await tester.pressBackspace();

        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "hello#flutter");
        expect(text.getAttributionSpansByFilter((a) => a is PatternTagAttribution), isEmpty);
        expect(testContext.editor.context.patternTagIndex.getAllTags(), isEmpty);

        // Re-insert space -> becomes valid again
        await tester.typeImeText(" ");
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "hello #flutter");
        expect(
          text.getAttributionSpansByFilter((a) => a is PatternTagAttribution),
          {
            const AttributionSpan(attribution: PatternTagAttribution(), start: 6, end: 13),
          },
        );

        // Insert a letter immediately before "#" -> "hello x#flutter"
        await tester.typeImeText("x");
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "hello x#flutter");
        expect(text.getAttributionSpansByFilter((a) => a is PatternTagAttribution), isEmpty);
        expect(testContext.editor.context.patternTagIndex.getAllTags(), isEmpty);
      });
    });

    group("multi-character and overlapping triggers >", () {
      final wikiTagRule = TagRule(
        trigger: "[[",
        excludedCharacters: {" ", "]"},
      );

      testWidgetsOnAllPlatforms("supports multi-character triggers and removes attribution when deleting back to trigger",
          (tester) async {
        final testContext = await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          tagRule: wikiTagRule,
        );
        await tester.placeCaretInParagraph("1", 0);

        // Single "[" and bare "[[" should not be attributed.
        await tester.typeImeText("[[");
        var text = SuperEditorInspector.findTextInComponent("1");
        expect(text.getAttributionSpansByFilter((a) => a is PatternTagAttribution), isEmpty);

        // Adding token text creates the tag, stopping before "]".
        await tester.typeImeText("doc]");
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "[[doc]");
        expect(
          text.getAttributionSpansByFilter((a) => a is PatternTagAttribution),
          {
            const AttributionSpan(attribution: PatternTagAttribution(), start: 0, end: 4),
          },
        );
        expect(
          testContext.editor.context.patternTagIndex.getAllTags(),
          {
            const IndexedTag(Tag("[[", "doc"), "1", 0),
          },
        );

        // Deleting back to "[[" removes the attribution.
        await tester.placeCaretInParagraph("1", 5);
        await tester.pressBackspace();
        await tester.pressBackspace();
        await tester.pressBackspace();
        text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "[[]");
        expect(text.getAttributionSpansByFilter((a) => a is PatternTagAttribution), isEmpty);
      });

      testWidgetsOnAllPlatforms("removes attribution when inserting inside a multi-character trigger", (tester) async {
        await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          tagRule: wikiTagRule,
        );
        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("[[doc");

        // Place caret between the two "[" characters and insert "x" -> "[x[doc"
        await tester.placeCaretInParagraph("1", 1);
        await tester.typeImeText("x");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "[x[doc");
        expect(text.getAttributionSpansByFilter((a) => a is PatternTagAttribution), isEmpty);
      });

      testWidgetsOnAllPlatforms("prefers longest match with overlapping triggers", (tester) async {
        final overlappingRule = TagRule.multiple(
          {"#", "##"},
          excludedCharacters: {" "},
        );
        final testContext = await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          tagRule: overlappingRule,
        );
        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("#one ##two");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "#one ##two");
        expect(
          text.getAttributionSpansByFilter((a) => a is PatternTagAttribution),
          {
            const AttributionSpan(attribution: PatternTagAttribution(), start: 0, end: 3),
            const AttributionSpan(attribution: PatternTagAttribution(), start: 5, end: 9),
          },
        );
        expect(
          testContext.editor.context.patternTagIndex.getAllTags(),
          {
            const IndexedTag(Tag("#", "one"), "1", 0),
            const IndexedTag(Tag("##", "two"), "1", 5),
          },
        );
      });

      testWidgetsOnAllPlatforms("splits back-to-back multi-character tags", (tester) async {
        final testContext = await _pumpTestEditor(
          tester,
          singleParagraphEmptyDoc(),
          tagRule: wikiTagRule,
        );
        await tester.placeCaretInParagraph("1", 0);
        await tester.typeImeText("[[one[[two");

        final text = SuperEditorInspector.findTextInComponent("1");
        expect(text.toPlainText(), "[[one[[two");
        expect(
          testContext.editor.context.patternTagIndex.getAllTags(),
          {
            const IndexedTag(Tag("[[", "one"), "1", 0),
            const IndexedTag(Tag("[[", "two"), "1", 5),
          },
        );
      });
    });
  });
}

Future<TestDocumentContext> _pumpTestEditor(
  WidgetTester tester,
  MutableDocument document, {
  TagRule? tagRule,
  PatternTagPlugin? plugin,
}) async {
  assert(
    tagRule == null || plugin == null,
    "You can provide a custom tagRule, or a custom PatternTagPlugin, but not both",
  );

  return await tester //
      .createDocument()
      .withCustomContent(document)
      .withPlugin(
        plugin ??
            PatternTagPlugin(
              tagRule: tagRule ?? hashTagRule,
            ),
      )
      .pump();
}
