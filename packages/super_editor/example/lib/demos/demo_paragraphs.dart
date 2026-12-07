import "package:cupertino_ui/cupertino_ui.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Example of various paragraph configurations in an editor.
class ParagraphsDemo extends StatefulWidget {
  const ParagraphsDemo({super.key});

  @override
  State<ParagraphsDemo> createState() => _ParagraphsDemoState();
}

class _ParagraphsDemoState extends State<ParagraphsDemo> {
  late MutableDocument _doc;
  late MutableDocumentComposer _composer;
  late Editor _docEditor;

  @override
  void initState() {
    super.initState();
    _doc = _createInitialDocument();
    _composer = MutableDocumentComposer();
    _docEditor = createDefaultDocumentEditor(document: _doc, composer: _composer);
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SuperEditor(
      editor: _docEditor,
      stylesheet: defaultStylesheet.copyWith(
        documentPadding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      ),
    );
  }
}

MutableDocument _createInitialDocument() {
  return MutableDocument(
    nodes: [
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText("Various paragraph formations"),
        metadata: const {
          "blockType": header1Attribution,
        },
      ),
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText("This is a short\nparagraph of text\nthat is left aligned"),
      ),
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText("This is a short\nparagraph of text\nthat is center aligned"),
        metadata: const {
          "textAlign": "center",
        },
      ),
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText("This is a short\nparagraph of text\nthat is right aligned"),
        metadata: const {
          "textAlign": "right",
        },
      ),
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText(
          "orem ipsum dolor sit amet, consectetur adipiscing elit. Phasellus sed sagittis urna. Aenean mattis ante justo, quis sollicitudin metus interdum id. Aenean ornare urna ac enim consequat mollis. In aliquet convallis efficitur. Phasellus convallis purus in fringilla scelerisque. Ut ac orci a turpis egestas lobortis. Morbi aliquam dapibus sem, vitae sodales arcu ultrices eu. Duis vulputate mauris quam, eleifend pulvinar quam blandit eget.",
        ),
      ),
    ],
  );
}
