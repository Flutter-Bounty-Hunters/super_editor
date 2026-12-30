import "package:flutter/services.dart";
import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_robots/flutter_test_robots.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_editor_test.dart";

import "../../../test_runners.dart";

void main() {
  group("IME input > typing >", () {
    group("types characters >", () {
      testWidgetsOnAllPlatforms("at the beginning of existing text", (tester) async {
        final document = MutableDocument(
          nodes: [
            ParagraphNode(id: "1", text: AttributedText("<- text here")),
          ],
        );

        await tester //
            .createDocument()
            .withCustomContent(document)
            .withInputSource(TextInputSource.ime)
            .pump();

        // Place caret at the beginning of the paragraph content.
        await tester.placeCaretInParagraph("1", 0);

        // Type some text.
        await tester.typeImeText("Hello");

        // Ensure the text was typed.
        expect((document.first as ParagraphNode).text.toPlainText(), "Hello<- text here");
      });

      testWidgetsOnAllPlatforms("in the middle of existing text", (tester) async {
        final document = MutableDocument(
          nodes: [
            ParagraphNode(id: "1", text: AttributedText("text here -><---")),
          ],
        );

        await tester //
            .createDocument()
            .withCustomContent(document)
            .withInputSource(TextInputSource.ime)
            .pump();

        // Place caret at the beginning of the paragraph content.
        await tester.placeCaretInParagraph("1", 12);

        // Type some text.
        await tester.typeImeText("Hello");

        // Ensure the text was typed.
        expect((document.first as ParagraphNode).text.toPlainText(), "text here ->Hello<---");
      });

      testWidgetsOnAllPlatforms("at the end of existing text", (tester) async {
        final document = MutableDocument(
          nodes: [
            ParagraphNode(id: "1", text: AttributedText("text here ->")),
          ],
        );

        await tester //
            .createDocument()
            .withCustomContent(document)
            .withInputSource(TextInputSource.ime)
            .pump();

        // Place caret at the beginning of the paragraph content.
        await tester.placeCaretInParagraph("1", 12);

        // Type some text.
        await tester.typeImeText("Hello");

        // Ensure the text was typed.
        expect((document.first as ParagraphNode).text.toPlainText(), "text here ->Hello");
      });

      test("can handle an auto-inserted period", () {
        // On iOS, adding 2 spaces causes the two spaces to be replaced by a
        // period and a space. This test applies the same type and order of deltas
        // that were observed on iOS.
        //
        // Previously, we had a bug where the period was appearing after the
        // 2nd space, instead of between the two spaces. This test prevents
        // that regression.
        final document = MutableDocument(nodes: [
          ParagraphNode(
            id: "1",
            text: AttributedText("This is a sentence"),
          ),
        ]);
        final composer = MutableDocumentComposer(
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 18),
            ),
          ),
        );
        final editor = createDefaultDocumentEditor(document: document, composer: composer);
        final commonOps = CommonEditorOperations(
          editor: editor,
          document: document,
          composer: composer,
          documentLayoutResolver: FakeDocumentLayout.new,
        );
        (TextDeltasDocumentEditor(
          editor: editor,
          document: document,
          documentLayoutResolver: FakeDocumentLayout.new,
          selection: composer.selectionNotifier,
          composerPreferences: composer.preferences,
          composingRegion: composer.composingRegion,
          commonOps: commonOps,
          onPerformAction: (_) {},
        )
          ..applyDeltas([
            const TextEditingDeltaInsertion(
              textInserted: " ",
              insertionOffset: 20,
              selection: TextSelection.collapsed(offset: 21),
              composing: TextRange.empty,
              oldText: ". This is a sentence",
            ),
          ])
          ..applyDeltas([
            const TextEditingDeltaReplacement(
              oldText: ". This is a sentence ",
              replacementText: ".",
              replacedRange: TextRange(start: 20, end: 21),
              selection: TextSelection.collapsed(offset: 21),
              composing: TextRange.empty,
            ),
          ])).applyDeltas([
          const TextEditingDeltaInsertion(
            textInserted: " ",
            insertionOffset: 21,
            selection: TextSelection.collapsed(offset: 22),
            composing: TextRange.empty,
            oldText: ". This is a sentence.",
          ),
        ]);

        expect((document.first as ParagraphNode).text.toPlainText(), "This is a sentence. ");
      });

      testWidgets("can type compound character in an empty paragraph", (tester) async {
        final editContext = await tester //
            .createDocument()
            .withTwoEmptyParagraphs()
            .withInputSource(TextInputSource.ime)
            .withGestureMode(DocumentGestureMode.mouse)
            .autoFocus(true)
            .pump();

        // Start the caret in the 2nd paragraph so that we send a
        // hidden placeholder to the IME to report backspaces.
        await tester.placeCaretInParagraph("2", 0);

        // Send the deltas that should produce a ü.
        //
        // We have to use implementation details to send the simulated IME deltas
        // because Flutter doesn't have any testing tools for IME deltas.
        final imeInteractor = find.byType(SuperEditorImeInteractor).evaluate().first;
        final deltaClient = ((imeInteractor as StatefulElement).state as ImeInputOwner).imeClient;

        // Ensure that the delta client starts with the expected invisible placeholder
        // characters.
        expect(deltaClient.currentTextEditingValue!.text, ". ");
        expect(deltaClient.currentTextEditingValue!.selection, const TextSelection.collapsed(offset: 2));
        expect(deltaClient.currentTextEditingValue!.composing, TextRange.empty);

        // Insert the "opt+u" character.
        deltaClient.updateEditingValueWithDeltas([
          const TextEditingDeltaInsertion(
            oldText: ". ",
            textInserted: "¨",
            insertionOffset: 2,
            selection: TextSelection.collapsed(offset: 3),
            composing: TextRange(start: 2, end: 3),
          ),
        ]);
        await tester.pumpAndSettle();

        // Ensure that the empty paragraph now reads "¨".
        expect((editContext.document.getNodeAt(1)! as ParagraphNode).text.toPlainText(), "¨");

        // Ensure that the IME still has the invisible characters.
        expect(deltaClient.currentTextEditingValue!.text, ". ¨");
        expect(deltaClient.currentTextEditingValue!.composing, const TextRange(start: 2, end: 3));

        // Insert the "u" character to create the compound character.
        deltaClient.updateEditingValueWithDeltas([
          const TextEditingDeltaReplacement(
            oldText: ". ¨",
            replacementText: "ü",
            replacedRange: TextRange(start: 2, end: 3),
            selection: TextSelection.collapsed(offset: 3),
            composing: TextRange.empty,
          ),
        ]);

        // We need a final pump and settle to propagate selection changes while we still
        // have access to the document layout. Otherwise, the selection change callback
        // will execute after the end of this test, and the layout isn't available any
        // more.
        // TODO: trace the selection change call stack and adjust it so that we don't need this pump
        await tester.pumpAndSettle();

        // Ensure that the empty paragraph now reads "ü".
        expect((editContext.document.getNodeAt(1)! as ParagraphNode).text.toPlainText(), "ü");
      });
    });

    group("typing over a selection that ends at the start of the next paragraph >", () {
      testWidgetsOnAllPlatforms("replaces the selection when the IME deletes and then inserts", (tester) async {
        await tester //
            .createDocument()
            .withCustomContent(_createDocumentWithEmptyMiddleParagraph())
            .withInputSource(TextInputSource.ime)
            .pump();

        // Select the empty paragraph and its line break.
        await tester.tripleTapInParagraph("2", 0);

        // Type a character, which the IME reports as a deletion of the selection
        // followed by an insertion.
        await tester.typeImeText("x");

        final document = SuperEditorInspector.findDocument()!;
        expect(document.length, 2);
        expect((document.getNodeAt(0)! as ParagraphNode).text.toPlainText(), "First paragraph");
        expect((document.getNodeAt(1)! as ParagraphNode).text.toPlainText(), "xThird paragraph");
        expect(
          SuperEditorInspector.findDocumentSelection(),
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: document.getNodeAt(1)!.id, nodePosition: const TextNodePosition(offset: 1)),
          ),
        );
      });

      testWidgetsOnAllPlatforms("replaces the selection when the IME sends a replacement", (tester) async {
        await tester //
            .createDocument()
            .withCustomContent(_createDocumentWithEmptyMiddleParagraph())
            .withInputSource(TextInputSource.ime)
            .pump();

        // Select the empty paragraph and its line break.
        await tester.tripleTapInParagraph("2", 0);

        // Type a character, which the IME reports as a single replacement of the
        // selection.
        //
        // We have to use implementation details to send the simulated IME deltas
        // because Flutter doesn't have any testing tools for IME deltas.
        final imeInteractor = find.byType(SuperEditorImeInteractor).evaluate().first;
        final deltaClient = ((imeInteractor as StatefulElement).state as ImeInputOwner).imeClient;
        final imeValue = deltaClient.currentTextEditingValue!;
        await tester.ime.sendDeltas([
          TextEditingDeltaReplacement(
            oldText: imeValue.text,
            replacementText: "x",
            replacedRange: imeValue.selection,
            selection: TextSelection.collapsed(offset: imeValue.selection.start + 1),
            composing: TextRange.empty,
          ),
        ]);

        final document = SuperEditorInspector.findDocument()!;
        expect(document.length, 2);
        expect((document.getNodeAt(0)! as ParagraphNode).text.toPlainText(), "First paragraph");
        expect((document.getNodeAt(1)! as ParagraphNode).text.toPlainText(), "xThird paragraph");
      });
    });

    group("typing with the caret on a block node >", () {
      testWidgetsOnAllPlatforms("types one character into a new paragraph after the block", (tester) async {
        await _pumpParagraphThenHorizontalRule(tester, caret: const UpstreamDownstreamNodePosition.downstream());

        await tester.typeImeText("h");

        final document = SuperEditorInspector.findDocument()!;
        expect(document.length, 3);
        expect(document.getNodeAt(1), isA<HorizontalRuleNode>());
        expect((document.getNodeAt(2)! as ParagraphNode).text.toPlainText(), "h");
      });

      testWidgetsOnAllPlatforms("types every character of one batch into a new paragraph after the block",
          (tester) async {
        await _pumpParagraphThenHorizontalRule(tester, caret: const UpstreamDownstreamNodePosition.downstream());

        // When characters arrive faster than the app answers, iOS reports them
        // in one batch. Each delta is computed against the IME's own text, which
        // still holds the block's placeholder.
        await tester.ime.sendDeltas(_contiguousInsertionDeltas(_currentImeValue(), "hey"));

        final document = SuperEditorInspector.findDocument()!;
        expect(document.length, 3);
        expect(document.getNodeAt(1), isA<HorizontalRuleNode>());
        final paragraph = document.getNodeAt(2)! as ParagraphNode;
        expect(paragraph.text.toPlainText(), "hey");
        expect(
          SuperEditorInspector.findDocumentSelection(),
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: paragraph.id, nodePosition: const TextNodePosition(offset: 3)),
          ),
        );
      });

      testWidgetsOnAllPlatforms("types every character of one batch into a new paragraph before the block",
          (tester) async {
        await _pumpParagraphThenHorizontalRule(tester, caret: const UpstreamDownstreamNodePosition.upstream());

        await tester.ime.sendDeltas(_contiguousInsertionDeltas(_currentImeValue(), "hey"));

        final document = SuperEditorInspector.findDocument()!;
        expect(document.length, 3);
        expect((document.getNodeAt(0)! as ParagraphNode).text.toPlainText(), "First paragraph");
        expect((document.getNodeAt(1)! as ParagraphNode).text.toPlainText(), "hey");
        expect(document.getNodeAt(2), isA<HorizontalRuleNode>());
      });
    });

    group("deletion >", () {
      testWidgetsOnWebDesktop("merges paragraphs backspace at the beginning of a paragraph", (tester) async {
        await tester //
            .createDocument()
            .fromMarkdown("""
Paragraph one

Paragraph two
""")
            .withInputSource(TextInputSource.ime)
            .pump();

        final doc = SuperEditorInspector.findDocument()!;

        // Place caret at the start of the second paragraph.
        await tester.placeCaretInParagraph(doc.getNodeAt(1)!.id, 0);

        // Simulates the user pressing BACKSPACE, which generates a deletion delta.
        // This deletion will cause the two paragraphs to be merged.
        await tester.ime.sendDeltas(
          const [
            TextEditingDeltaNonTextUpdate(
              oldText: ". Paragraph two",
              selection: TextSelection.collapsed(offset: 2),
              composing: TextRange.empty,
            ),
            TextEditingDeltaDeletion(
              oldText: ". Paragraph two",
              deletedRange: TextRange(start: 1, end: 2),
              selection: TextSelection.collapsed(offset: 1),
              composing: TextRange.empty,
            ),
          ],
        );

        // Ensure the paragraph was merged.
        expect(
          (doc.getNodeAt(0)! as ParagraphNode).text.toPlainText(),
          "Paragraph oneParagraph two",
        );
      });
    });
  });
}

MutableDocument _createDocumentWithEmptyMiddleParagraph() {
  return MutableDocument(
    nodes: [
      ParagraphNode(id: "1", text: AttributedText("First paragraph")),
      ParagraphNode(id: "2", text: AttributedText()),
      ParagraphNode(id: "3", text: AttributedText("Third paragraph")),
    ],
  );
}

Future<void> _pumpParagraphThenHorizontalRule(
  WidgetTester tester, {
  required UpstreamDownstreamNodePosition caret,
}) async {
  await tester //
      .createDocument()
      .withCustomContent(
        MutableDocument(
          nodes: [
            ParagraphNode(id: "1", text: AttributedText("First paragraph")),
            HorizontalRuleNode(id: "hr"),
          ],
        ),
      )
      .withInputSource(TextInputSource.ime)
      .autoFocus(true)
      .withSelection(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "hr", nodePosition: caret),
        ),
      )
      .pump();
}

/// Returns the value the editor last sent to the IME.
///
/// Flutter has no test tools for IME deltas, so this reaches into the editor's
/// IME client.
TextEditingValue _currentImeValue() {
  final imeInteractor = find.byType(SuperEditorImeInteractor).evaluate().first;
  final deltaClient = ((imeInteractor as StatefulElement).state as ImeInputOwner).imeClient;
  return deltaClient.currentTextEditingValue!;
}

/// Returns one insertion delta per character of [text], each computed against
/// the IME's text after the previous one, as iOS reports characters it batches.
List<TextEditingDelta> _contiguousInsertionDeltas(TextEditingValue imeValue, String text) {
  final deltas = <TextEditingDelta>[];
  var value = imeValue;
  for (final character in text.split("")) {
    final offset = value.selection.extentOffset;
    final delta = TextEditingDeltaInsertion(
      oldText: value.text,
      textInserted: character,
      insertionOffset: offset,
      selection: TextSelection.collapsed(offset: offset + 1),
      composing: TextRange.empty,
    );
    deltas.add(delta);
    value = delta.apply(value);
  }
  return deltas;
}
