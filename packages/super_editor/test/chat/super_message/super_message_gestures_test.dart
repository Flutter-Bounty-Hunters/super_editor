import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/src/infrastructure/links.dart";
import "package:super_editor/src/test/flutter_extensions/test_documents.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_editor_test.dart";

import "../../test_tools.dart";

void main() {
  group("Chat > SuperMessage > gestures >", () {
    testWidgetsOnAllPlatforms("launches URL on tap", (tester) async {
      // Setup test version of UrlLauncher to log URL launches.
      final testUrlLauncher = TestUrlLauncher();
      UrlLauncher.instance = testUrlLauncher;
      addTearDown(() => UrlLauncher.instance = null);

      // Pump the UI.
      await _pumpScaffold(tester, document: singleParagraphWithLinkDoc());

      // Tap on the link.
      await tester.tapInParagraph("1", 27);

      // Ensure that we tried to launch the URL.
      expect(testUrlLauncher.urlLaunchLog.length, 1);
      expect(testUrlLauncher.urlLaunchLog.first.toString(), "https://fake.url");
    });

    testWidgetsOnAllPlatforms("launches different URLs on tap", (tester) async {
      // Setup test version of UrlLauncher to log URL launches.
      final testUrlLauncher = TestUrlLauncher();
      UrlLauncher.instance = testUrlLauncher;
      addTearDown(() => UrlLauncher.instance = null);

      // Pump the UI.
      final document = deserializeMarkdownToDocument("[Google](https://google.com) and [Flutter](https://flutter.dev)");
      final paragraphId = document.first.id;
      await _pumpScaffold(tester, document: document);

      // Tap on the first link.
      await tester.tapInParagraph(paragraphId, 3);

      // Ensure that we tried to launch the first URL.
      expect(testUrlLauncher.urlLaunchLog.length, 1);
      expect(testUrlLauncher.urlLaunchLog.first.toString(), "https://google.com");

      // Tap on the second link.
      await tester.tapInParagraph(paragraphId, 14);

      // Ensure that we tried to launch the second URL.
      expect(testUrlLauncher.urlLaunchLog.length, 2);
      expect(testUrlLauncher.urlLaunchLog.last.toString(), "https://flutter.dev");
    });

    testWidgetsOnDesktop("selects by word when double tap and dragging upstream", (tester) async {
      // "Lorem |ipsum dolor| sit amet"
      //        ^        ^  ^
      //        6       14  17
      final editor = await _pumpScaffold(
        tester,
        document: MutableDocument(
          nodes: [
            ParagraphNode(id: "1", text: AttributedText("Lorem ipsum dolor sit amet")),
          ],
        ),
      );

      // Double tap in the middle of "dolor", and hold.
      final gesture = await tester.doubleTapDownInParagraph("1", 14);

      // Drag upstream into "ipsum".
      for (var i = 0; i < 10; i += 1) {
        await gesture.moveBy(const Offset(-10, 0));
        await tester.pump();
      }

      // Ensure that "ipsum dolor" is selected, with the base at the end of "dolor".
      expect(
        editor.composer.selection,
        const DocumentSelection(
          base: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 17)),
          extent: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 6)),
        ),
      );

      // Release the gesture so the test system doesn't complain.
      await gesture.up();
    });

    group("triple tap", () {
      testWidgetsOnAllPlatforms("on an empty paragraph selects the paragraph and its line break", (tester) async {
        final editor = await _pumpScaffold(tester, document: _createDocumentWithEmptyMiddleParagraph());

        await tester.tripleTapInParagraph("2", 0);

        expect(
          editor.composer.selection,
          const DocumentSelection(
            base: DocumentPosition(nodeId: "2", nodePosition: TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: "3", nodePosition: TextNodePosition(offset: 0)),
          ),
        );
      });

      testWidgetsOnAllPlatforms("on an empty last paragraph places a caret in it", (tester) async {
        final editor = await _pumpScaffold(tester, document: _createDocumentWithEmptyLastParagraph());

        await tester.tripleTapInParagraph("2", 0);

        expect(
          editor.composer.selection,
          const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "2", nodePosition: TextNodePosition(offset: 0)),
          ),
        );
      });

      testWidgetsOnAllPlatforms("on a paragraph with text selects only that paragraph", (tester) async {
        final editor = await _pumpScaffold(tester, document: _createDocumentWithEmptyMiddleParagraph());

        await tester.tripleTapInParagraph("3", 2);

        expect(
          editor.composer.selection,
          const DocumentSelection(
            base: DocumentPosition(nodeId: "3", nodePosition: TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: "3", nodePosition: TextNodePosition(offset: 15)),
          ),
        );
      });
    });
  });
}

Future<Editor> _pumpScaffold(
  WidgetTester tester, {
  MutableDocument? document,
}) async {
  final editor = createDefaultAiMessageEditor(
    document: document ?? MutableDocument.empty("1"),
  );

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Center(
            child: SuperMessage(editor: editor),
          ),
        ),
      ),
    ),
  );

  return editor;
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

MutableDocument _createDocumentWithEmptyLastParagraph() {
  return MutableDocument(
    nodes: [
      ParagraphNode(id: "1", text: AttributedText("First paragraph")),
      ParagraphNode(id: "2", text: AttributedText()),
    ],
  );
}
