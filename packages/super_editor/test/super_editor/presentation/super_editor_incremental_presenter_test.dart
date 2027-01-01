import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_editor_test.dart";

void main() {
  group("SuperEditor incremental presenter >", () {
    testWidgetsOnAllPlatforms("uses SingleColumnLayoutPresenter by default and DocumentPresenter when opted in",
        (tester) async {
      final document = MutableDocument(nodes: [
        ParagraphNode(id: "1", text: AttributedText("Hello")),
      ]);
      final editor = createDefaultDocumentEditor(document: document, composer: MutableDocumentComposer());

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuperEditor(editor: editor),
          ),
        ),
      );
      expect(
        tester.state<SuperEditorState>(find.byType(SuperEditor)).presenter,
        isA<SingleColumnLayoutPresenter>(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuperEditor(
              editor: editor,
              useIncrementalPresenter: true,
            ),
          ),
        ),
      );
      expect(
        tester.state<SuperEditorState>(find.byType(SuperEditor)).presenter,
        isA<DocumentPresenter>(),
      );
    });

    testWidgetsOnAllPlatforms("editing one paragraph only rebuilds that paragraph's widget", (tester) async {
      final document = MutableDocument(nodes: [
        for (var i = 0; i < 6; i += 1)
          ParagraphNode(
            id: "p$i",
            text: AttributedText("Paragraph $i"),
          ),
      ]);
      final composer = MutableDocumentComposer();
      final editor = createDefaultDocumentEditor(document: document, composer: composer);

      final buildCounts = <String, int>{};
      final trackingBuilder = _BuildCountingParagraphBuilder(buildCounts);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuperEditor(
              editor: editor,
              nodeComponentBuilders: [trackingBuilder],
            ),
          ),
        ),
      );

      // All 6 paragraphs built once initially.
      expect(buildCounts.length, 6);
      buildCounts.clear();

      // Edit only p2.
      editor.execute([
        InsertTextRequest(
          documentPosition: const DocumentPosition(nodeId: "p2", nodePosition: TextNodePosition(offset: 0)),
          textToInsert: "Updated ",
          attributions: const {},
        ),
      ]);
      await tester.pump();

      expect(buildCounts, {"p2": 1});
      expect(SuperEditorInspector.findTextInComponent("p2").toPlainText(), "Updated Paragraph 2");
    });

    testWidgetsOnAllPlatforms("moving selection only rebuilds old and new paragraph widgets", (tester) async {
      final document = MutableDocument(nodes: [
        for (var i = 0; i < 6; i += 1)
          ParagraphNode(
            id: "p$i",
            text: AttributedText("Paragraph $i"),
          ),
      ]);
      final composer = MutableDocumentComposer(
        initialSelection: const DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "p0", nodePosition: TextNodePosition(offset: 0)),
        ),
      );
      final editor = createDefaultDocumentEditor(document: document, composer: composer);

      final buildCounts = <String, int>{};
      final trackingBuilder = _BuildCountingParagraphBuilder(buildCounts);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuperEditor(
              editor: editor,
              nodeComponentBuilders: [trackingBuilder],
            ),
          ),
        ),
      );

      buildCounts.clear();

      editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "p4", nodePosition: TextNodePosition(offset: 2)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pump();

      expect(buildCounts, {"p0": 1, "p4": 1});
    });

    testWidgetsOnAllPlatforms("updates .after() and .last() styles and ordered list ordinals live", (tester) async {
      final document = MutableDocument(nodes: [
        ParagraphNode(id: "p0", text: AttributedText("Title")),
        ParagraphNode(id: "p1", text: AttributedText("Body")),
        ListItemNode.ordered(id: "li1", text: AttributedText("First item")),
        ListItemNode.ordered(id: "li2", text: AttributedText("Second item")),
      ]);
      final editor = createDefaultDocumentEditor(document: document, composer: MutableDocumentComposer());

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuperEditor(
              editor: editor,
              useIncrementalPresenter: true,
            ),
          ),
        ),
      );

      final presenter = tester.state<SuperEditorState>(find.byType(SuperEditor)).presenter;

      // Convert p0 to header1 -> p1 gets top padding 0 via .after("header1").
      editor.execute([
        const ChangeParagraphBlockTypeRequest(nodeId: "p0", blockType: header1Attribution),
      ]);
      await tester.pump();

      expect(
        presenter.viewModel.getComponentViewModelByNodeId("p1")!.padding.resolve(TextDirection.ltr).top,
        0,
      );

      // Insert ordered list item between li1 and li2 -> li2 becomes ordinal 3.
      editor.execute([
        InsertNodeAfterNodeRequest(
          existingNodeId: "li1",
          newNode: ListItemNode.ordered(id: "li_mid", text: AttributedText("Middle item")),
        ),
      ]);
      await tester.pump();

      expect(
        (presenter.viewModel.getComponentViewModelByNodeId("li2")! as OrderedListItemComponentViewModel).ordinalValue,
        3,
      );
      expect(find.textContaining("3."), findsOneWidget);

      // Append a paragraph at the end -> li2 loses .last() bottom padding and p_end gets it.
      editor.execute([
        InsertNodeAtIndexRequest(
          nodeIndex: document.nodeCount,
          newNode: ParagraphNode(id: "p_end", text: AttributedText("Footer")),
        ),
      ]);
      await tester.pump();

      expect(
        presenter.viewModel.getComponentViewModelByNodeId("li2")!.padding.resolve(TextDirection.ltr).bottom,
        0,
      );
      expect(
        presenter.viewModel.getComponentViewModelByNodeId("p_end")!.padding.resolve(TextDirection.ltr).bottom,
        96,
      );
    });

    testWidgetsOnAllPlatforms("updates stylesheet, documentPadding, and selectionStyles live on rebuild",
        (tester) async {
      final document = MutableDocument(nodes: [
        ParagraphNode(id: "p0", text: AttributedText("Hello world")),
      ]);
      final editor = createDefaultDocumentEditor(document: document, composer: MutableDocumentComposer());

      var activeStylesheet = defaultStylesheet.copyWith(
        documentPadding: const EdgeInsets.all(10),
      );
      var activeSelectionStyles = const SelectionStyles(selectionColor: Color(0xFF112233));

      late StateSetter setHostState;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                setHostState = setState;
                return SuperEditor(
                  editor: editor,
                  useIncrementalPresenter: true,
                  stylesheet: activeStylesheet,
                  selectionStyle: activeSelectionStyles,
                );
              },
            ),
          ),
        ),
      );

      final initialPresenter = tester.state<SuperEditorState>(find.byType(SuperEditor)).presenter;
      expect(initialPresenter.viewModel.padding, const EdgeInsets.all(10));
      expect(
        tester.widget<TextComponent>(find.byType(TextComponent)).selectionColor,
        const Color(0xFF112233),
      );

      setHostState(() {
        activeStylesheet = defaultStylesheet.copyWith(
          documentPadding: const EdgeInsets.all(28),
        );
        activeSelectionStyles = const SelectionStyles(selectionColor: Color(0xFF445566));
      });
      await tester.pump();

      // Presenter instance was preserved (no full teardown) and both updates applied.
      final updatedPresenter = tester.state<SuperEditorState>(find.byType(SuperEditor)).presenter;
      expect(identical(updatedPresenter, initialPresenter), isTrue);
      expect(updatedPresenter.viewModel.padding, const EdgeInsets.all(28));
      expect(
        tester.widget<TextComponent>(find.byType(TextComponent)).selectionColor,
        const Color(0xFF445566),
      );
    });

    testWidgetsOnAllPlatforms("supports ChatPreviewModePlugin with incremental presenter", (tester) async {
      final document = MutableDocument(nodes: [
        ParagraphNode(id: "p0", text: AttributedText("First message line")),
        ParagraphNode(id: "p1", text: AttributedText("Second message line")),
      ]);
      final editor = createDefaultDocumentEditor(document: document, composer: MutableDocumentComposer());
      final previewPlugin = ChatPreviewModePlugin()..lockInPreviewMode();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuperEditor(
              editor: editor,
              useIncrementalPresenter: true,
              plugins: {previewPlugin},
            ),
          ),
        ),
      );

      expect(find.text("First message line", findRichText: true), findsOneWidget);
      expect(find.text("Second message line", findRichText: true), findsNothing);

      previewPlugin.lockInNormalMode();
      await tester.pump();

      expect(find.text("First message line", findRichText: true), findsOneWidget);
      expect(find.text("Second message line", findRichText: true), findsOneWidget);
    });

    testWidgetsOnAllPlatforms("supports SuperReader and SuperMessage with incremental presenter", (tester) async {
      final readerDocument = MutableDocument(nodes: [
        ParagraphNode(id: "r0", text: AttributedText("Reader content")),
      ]);
      final readerEditor = createDefaultDocumentEditor(
        document: readerDocument,
        composer: MutableDocumentComposer(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuperReader(
              editor: readerEditor,
              useIncrementalPresenter: true,
            ),
          ),
        ),
      );
      expect(find.text("Reader content", findRichText: true), findsOneWidget);

      final messageDocument = MutableDocument(nodes: [
        ParagraphNode(id: "m0", text: AttributedText("Message content")),
      ]);
      final messageEditor = createDefaultDocumentEditor(
        document: messageDocument,
        composer: MutableDocumentComposer(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SuperMessage(
              editor: messageEditor,
              useIncrementalPresenter: true,
            ),
          ),
        ),
      );
      expect(find.text("Message content", findRichText: true), findsOneWidget);
    });
  });
}

class _BuildCountingParagraphBuilder extends NodeComponentBuilder {
  static const _delegate = ParagraphComponentBuilder();

  const _BuildCountingParagraphBuilder(this.buildCounts);

  final Map<String, int> buildCounts;

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    return _delegate.createViewModel(document, node);
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! ParagraphComponentViewModel) {
      return null;
    }

    buildCounts[componentViewModel.nodeId] = (buildCounts[componentViewModel.nodeId] ?? 0) + 1;
    return _delegate.createComponent(componentContext, componentViewModel);
  }
}
