import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_reader_test.dart";

void main() {
  group("SuperReader test tools", () {
    testWidgetsOnAllPlatforms("applies the configured initial selection", (tester) async {
      const selection = DocumentSelection(
        base: DocumentPosition(nodeId: "paragraph", nodePosition: TextNodePosition(offset: 1)),
        extent: DocumentPosition(nodeId: "paragraph", nodePosition: TextNodePosition(offset: 4)),
      );

      await tester
          .createDocument()
          .withCustomContent(MutableDocument(nodes: [
            ParagraphNode(id: "paragraph", text: AttributedText("Hello, world!")),
          ]))
          .withSelection(selection)
          .pump();

      expect(SuperReaderInspector.findDocumentSelection(), selection);
    });

    group("configures document from markdown", () {
      testWidgetsOnMac("when the document is empty", (tester) async {
        await tester //
            .createDocument() //
            .fromMarkdown("") //
            .forDesktop() //
            .pump();

        expect(
          SuperReaderInspector.findDocument(),
          equalsMarkdown(""),
        );
      });

      testWidgetsOnMac("when the document has a single paragraph", (tester) async {
        await tester //
            .createDocument() //
            .fromMarkdown("Hello, **world!**") //
            .forDesktop() //
            .pump();

        expect(
          SuperReaderInspector.findDocument(),
          equalsMarkdown("Hello, **world!**"),
        );
      });

      testWidgetsOnMac("when the document has multiple paragraphs", (tester) async {
        await tester //
            .createDocument() //
            .fromMarkdown("""
This is **paragraph 1**.

This is *paragraph 2*.

This is [paragraph 3](https://flutter.dev).""") //
            .forDesktop() //
            .pump();

        expect(
          SuperReaderInspector.findDocument(),
          equalsMarkdown("""
This is **paragraph 1**.

This is *paragraph 2*.

This is [paragraph 3](https://flutter.dev)."""),
        );
      });
    });
  });
}
