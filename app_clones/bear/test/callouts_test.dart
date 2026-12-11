import "package:bear/infrastructure/editor/components/bear_callout_component.dart";
import "package:flutter_test/flutter_test.dart";
import "package:super_editor/super_editor.dart";

void main() {
  group("Callouts — Conversion & Multi-Line Newline Handling", () {
    test("BearCalloutConversionReaction converts > [!TYPE] syntax into BearCalloutNode", () {
      for (final type in BearCalloutType.values) {
        final doc = MutableDocument(
          nodes: [
            ParagraphNode(id: "p1", text: AttributedText("> [!${type.markdownTag}]")),
          ],
        );
        final composer = MutableDocumentComposer(
          initialSelection: DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "p1",
              nodePosition: TextNodePosition(offset: "> [!${type.markdownTag}]".length),
            ),
          ),
        );
        createDefaultDocumentEditor(document: doc, composer: composer)
          ..reactionPipeline.add(const BearCalloutConversionReaction())
          ..execute([
            InsertTextRequest(
              documentPosition: DocumentPosition(
                nodeId: "p1",
                nodePosition: TextNodePosition(offset: "> [!${type.markdownTag}]".length),
              ),
              textToInsert: " ",
              attributions: const {},
            ),
          ]);

        final callout = doc.whereType<BearCalloutNode>().single;
        expect(callout.calloutType, type);
      }
    });

    test("bearCalloutNewlineRequestHandler supports multi-line callouts and exits on double Return or empty callout", () {
      // 1. Trailing callout with text: single Return inserts `\n`, second Return exits to a new empty paragraph.
      final doc = MutableDocument(
        nodes: [
          BearCalloutNode(
            id: "c1",
            calloutType: BearCalloutType.note,
            text: AttributedText("First line"),
          ),
        ],
      );
      final composer = MutableDocumentComposer(
        initialSelection: const DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "c1",
            nodePosition: TextNodePosition(offset: 10),
          ),
        ),
      );
      final editor = Editor(
        editables: {
          Editor.documentKey: doc,
          Editor.composerKey: composer,
        },
        requestHandlers: [
          bearCalloutNewlineRequestHandler,
          ...defaultRequestHandlers,
        ],
      )
        // Single Return at end inserts a newline inside the callout.
        ..execute([InsertNewlineAtCaretRequest()]);
      expect(doc.nodeCount, 1);
      final afterFirstReturn = doc.getNodeById("c1")! as BearCalloutNode;
      expect(afterFirstReturn.text.toPlainText(), "First line\n");
      expect(
        composer.selection,
        const DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "c1",
            nodePosition: TextNodePosition(offset: 11),
          ),
        ),
      );

      // Second Return on the empty trailing line strips `\n` and exits into a new empty ParagraphNode beneath.
      editor.execute([InsertNewlineAtCaretRequest("p_after")]);
      expect(doc.nodeCount, 2);
      expect((doc.getNodeAt(0)! as BearCalloutNode).text.toPlainText(), "First line");
      final newParagraph = doc.getNodeAt(1)! as ParagraphNode;
      expect(newParagraph.id, "p_after");
      expect(newParagraph.text.toPlainText(), isEmpty);
      expect(
        composer.selection,
        const DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "p_after",
            nodePosition: TextNodePosition(offset: 0),
          ),
        ),
      );

      // 2. Return in the middle of a callout splits the line at the caret offset.
      editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "c1",
              nodePosition: TextNodePosition(offset: 5),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
        InsertNewlineAtCaretRequest(),
      ]);
      expect((doc.getNodeById("c1")! as BearCalloutNode).text.toPlainText(), "First\n line");
      expect(
        composer.selection,
        const DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "c1",
            nodePosition: TextNodePosition(offset: 6),
          ),
        ),
      );

      // 3. Return inside an empty (title-only) callout immediately exits into a new empty paragraph below.
      final emptyDoc = MutableDocument(
        nodes: [
          BearCalloutNode(
            id: "c_empty",
            calloutType: BearCalloutType.tip,
            text: AttributedText(),
          ),
        ],
      );
      final emptyComposer = MutableDocumentComposer(
        initialSelection: const DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "c_empty",
            nodePosition: TextNodePosition(offset: 0),
          ),
        ),
      );
      Editor(
        editables: {
          Editor.documentKey: emptyDoc,
          Editor.composerKey: emptyComposer,
        },
        requestHandlers: [
          bearCalloutNewlineRequestHandler,
          ...defaultRequestHandlers,
        ],
      ).execute([InsertNewlineAtCaretRequest("p_from_empty")]);
      expect(emptyDoc.nodeCount, 2);
      expect(emptyDoc.getNodeAt(1), isA<ParagraphNode>());
      expect(emptyDoc.getNodeAt(1)!.id, "p_from_empty");
      expect(
        emptyComposer.selection,
        const DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "p_from_empty",
            nodePosition: TextNodePosition(offset: 0),
          ),
        ),
      );
    });
  });
}
