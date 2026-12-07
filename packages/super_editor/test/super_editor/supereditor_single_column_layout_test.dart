import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_editor_test.dart";

void main() {
  group("SuperEditor > single column layout >", () {
    testWidgetsOnAllPlatforms("updates component width when component styles are changed by the editor",
        (tester) async {
      // Pump an editor with an arbitrary size, so we know
      // the maximum width a component can be.
      final context = await tester
          .createDocument() //
          .withCustomContent(
            MutableDocument(nodes: [
              ParagraphNode(
                id: "1",
                text: AttributedText(),
                metadata: const SingleColumnLayoutComponentStyles(
                  width: 600.0,
                ).toMetadata(),
              ),
            ]),
          )
          .withEditorSize(const Size(1000.0, 5000.0))
          .useStylesheet(
            defaultStylesheet.copyWith(addRulesAfter: [
              StyleRule(
                BlockSelector.all,
                (doc, docNode) => {
                  // Zeroes the padding so the component is exactly
                  // the requested size.
                  Styles.padding: const CascadingPadding.all(0.0),
                },
              )
            ]),
          )
          .pump();

      // Ensure the component initially has the requested size.
      expect(SuperEditorInspector.findComponentSize("1").width, 600.0);

      // Change the width the of the first component in the document layout.
      context.editor.execute(
        const [
          ChangeSingleColumnLayoutComponentStylesRequest(
            nodeId: "1",
            styles: SingleColumnLayoutComponentStyles(
              width: 400.0,
            ),
          ),
        ],
      );
      await tester.pump();

      // Ensure the component width changed to the requested value.
      expect(SuperEditorInspector.findComponentSize("1").width, 400.0);
    });

    group("components >", () {
      testWidgetsOnAllPlatforms("keep their state when a node is inserted above them", (tester) async {
        final context = await _pumpParagraphsWithStatefulComponents(tester);
        final statesBefore = _findNodeStatesByNodeId(tester);

        // Insert a node at the top of the document.
        context.editor.execute([
          InsertNodeAtIndexRequest(
            nodeIndex: 0,
            newNode: ParagraphNode(id: "inserted", text: AttributedText("An inserted paragraph")),
          ),
        ]);
        await tester.pump();

        // Ensure that every existing node kept its state, and the new node got new state.
        final statesAfter = _findNodeStatesByNodeId(tester);
        _expectNodesKeptTheirState(statesBefore, statesAfter, ["1", "2", "3", "4"]);
        expect(statesAfter["inserted"]!.nodeIdAtCreation, "inserted");
      });

      testWidgetsOnAllPlatforms("keep their state when a node above them is deleted", (tester) async {
        final context = await _pumpParagraphsWithStatefulComponents(tester);
        final statesBefore = _findNodeStatesByNodeId(tester);

        // Delete the first node of the document.
        context.editor.execute([
          DeleteNodeRequest(nodeId: "1"),
        ]);
        await tester.pump();

        // Ensure that every remaining node kept its state.
        final statesAfter = _findNodeStatesByNodeId(tester);
        expect(statesAfter.keys, ["2", "3", "4"]);
        _expectNodesKeptTheirState(statesBefore, statesAfter, ["2", "3", "4"]);
      });

      testWidgetsOnAllPlatforms("keep their state when a node moves down past them", (tester) async {
        final context = await _pumpParagraphsWithStatefulComponents(tester);
        final statesBefore = _findNodeStatesByNodeId(tester);

        // Move the first node of the document to the end.
        context.editor.execute([
          const MoveNodeRequest(nodeId: "1", newIndex: 3),
        ]);
        await tester.pump();

        // Ensure that every node, including the moved node, kept its state.
        _expectNodesKeptTheirState(statesBefore, _findNodeStatesByNodeId(tester), ["1", "2", "3", "4"]);
      });

      testWidgetsOnAllPlatforms("keep their state when a node moves up past them", (tester) async {
        final context = await _pumpParagraphsWithStatefulComponents(tester);
        final statesBefore = _findNodeStatesByNodeId(tester);

        // Move the last node of the document to the top.
        context.editor.execute([
          const MoveNodeRequest(nodeId: "4", newIndex: 0),
        ]);
        await tester.pump();

        // Ensure that every node, including the moved node, kept its state.
        _expectNodesKeptTheirState(statesBefore, _findNodeStatesByNodeId(tester), ["1", "2", "3", "4"]);
      });

      testWidgetsOnAllPlatforms("keep their state when their content changes", (tester) async {
        final context = await _pumpParagraphsWithStatefulComponents(tester);
        final statesBefore = _findNodeStatesByNodeId(tester);

        // Type into the second paragraph.
        context.editor.execute([
          InsertTextRequest(
            documentPosition: const DocumentPosition(nodeId: "2", nodePosition: TextNodePosition(offset: 0)),
            textToInsert: "Edited: ",
            attributions: {},
          ),
        ]);
        await tester.pump();

        // Ensure that the edit is displayed, and every node kept its state.
        expect(SuperEditorInspector.findTextInComponent("2").toPlainText(), "Edited: The second paragraph");
        _expectNodesKeptTheirState(statesBefore, _findNodeStatesByNodeId(tester), ["1", "2", "3", "4"]);
      });

      testWidgetsOnAllPlatforms("don't give a node's state to a new node that replaces it", (tester) async {
        final context = await _pumpParagraphsWithStatefulComponents(tester);
        final statesBefore = _findNodeStatesByNodeId(tester);

        // Replace the second node with a new node, at the same position.
        context.editor.execute([
          ReplaceNodeRequest(
            existingNodeId: "2",
            newNode: ParagraphNode(id: "replacement", text: AttributedText("A replacement paragraph")),
          ),
        ]);
        await tester.pump();

        // Ensure that the new node got new state, and the other nodes kept their state.
        final statesAfter = _findNodeStatesByNodeId(tester);
        expect(statesAfter.keys, ["1", "replacement", "3", "4"]);
        expect(statesAfter["replacement"]!.nodeIdAtCreation, "replacement");
        _expectNodesKeptTheirState(statesBefore, statesAfter, ["1", "3", "4"]);
      });

      testWidgetsOnAllPlatforms("are laid out in document order after a node moves", (tester) async {
        final context = await _pumpParagraphsWithStatefulComponents(tester);

        // Move the first node of the document to the end.
        context.editor.execute([
          const MoveNodeRequest(nodeId: "1", newIndex: 3),
        ]);
        await tester.pump();

        // Ensure that each node displays its own text.
        expect(SuperEditorInspector.findTextInComponent("1").toPlainText(), "The first paragraph");
        expect(SuperEditorInspector.findTextInComponent("2").toPlainText(), "The second paragraph");

        // Ensure that the components are laid out top to bottom in the new document order.
        final componentTops = ["2", "3", "4", "1"]
            .map((nodeId) => SuperEditorInspector.findComponentOffset(nodeId, Alignment.topLeft).dy)
            .toList();
        for (var i = 1; i < componentTops.length; i += 1) {
          expect(componentTops[i], greaterThan(componentTops[i - 1]));
        }

        // Ensure that the layout finds the moved node where it's displayed.
        final documentLayout = SuperEditorInspector.findDocumentLayout();
        final positionAtMovedNode = documentLayout.getDocumentPositionNearestToOffset(
          documentLayout.getRectForPosition(
            const DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
          )!.center,
        );
        expect(positionAtMovedNode!.nodeId, "1");
      });

      testWidgetsOnAllPlatforms("keep list items' state when a node is inserted above them", (tester) async {
        final context = await tester
            .createDocument() //
            .withCustomContent(
              MutableDocument(
                nodes: [
                  ParagraphNode(id: "1", text: AttributedText("A paragraph")),
                  ListItemNode.unordered(id: "2", text: AttributedText("The first unordered item")),
                  ListItemNode.unordered(id: "3", text: AttributedText("The second unordered item")),
                  ListItemNode.ordered(id: "4", text: AttributedText("The first ordered item")),
                  ListItemNode.ordered(id: "5", text: AttributedText("The second ordered item")),
                ],
              ),
            )
            .pump();

        // Remember the state of the list items' components, which sit above each
        // component's key.
        final unorderedStateBefore = _findListItemState<UnorderedListItemComponent>("3");
        final orderedStateBefore = _findListItemState<OrderedListItemComponent>("5");

        // Insert a node at the top of the document.
        context.editor.execute([
          InsertNodeAtIndexRequest(
            nodeIndex: 0,
            newNode: ParagraphNode(id: "inserted", text: AttributedText("An inserted paragraph")),
          ),
        ]);
        await tester.pump();

        // Ensure that the list items kept their components' state.
        expect(identical(_findListItemState<UnorderedListItemComponent>("3"), unorderedStateBefore), isTrue);
        expect(identical(_findListItemState<OrderedListItemComponent>("5"), orderedStateBefore), isTrue);
      });
    });
  });

  testWidgetsOnAllPlatforms(
      "updates padding around each component in a document layout, when the overall document layout padding is changed by the editor",
      (tester) async {
    final context = await tester
        .createDocument() //
        .withSingleEmptyParagraph()
        .pump();

    // Ensure the component started with some padding.
    final paddingBefore = tester.widget<Padding>(find
        .ancestor(
          of: find.byWidget(SuperEditorInspector.findWidgetForComponent("1")),
          matching: find.byType(Padding),
        )
        .first);
    expect(paddingBefore.padding.horizontal, greaterThan(0.0));

    // Changes the padding.
    context.editor.execute(
      const [
        ChangeSingleColumnLayoutComponentStylesRequest(
          nodeId: "1",
          styles: SingleColumnLayoutComponentStyles(
            padding: EdgeInsets.zero,
          ),
        ),
      ],
    );
    await tester.pump();

    // Ensure the padding was removed.
    final paddingAfter = tester.widget<Padding>(find
        .ancestor(
          of: find.byWidget(SuperEditorInspector.findWidgetForComponent("1")),
          matching: find.byType(Padding),
        )
        .first);
    expect(paddingAfter.padding.horizontal, 0.0);
  });
}

/// Pumps a [SuperEditor] with four paragraphs, whose IDs are "1" through "4", and whose
/// components each keep state of their own, above the component, as an app's component
/// might keep, e.g., whether it's collapsed.
Future<TestDocumentContext> _pumpParagraphsWithStatefulComponents(WidgetTester tester) async {
  return await tester
      .createDocument() //
      .withCustomContent(
        MutableDocument(
          nodes: [
            ParagraphNode(id: "1", text: AttributedText("The first paragraph")),
            ParagraphNode(id: "2", text: AttributedText("The second paragraph")),
            ParagraphNode(id: "3", text: AttributedText("The third paragraph")),
            ParagraphNode(id: "4", text: AttributedText("The fourth paragraph")),
          ],
        ),
      )
      .withAddedComponents([const _StatefulParagraphComponentBuilder()]).pump();
}

/// Returns the state above each paragraph's component, by the ID of the node that the
/// component displays, in layout order.
Map<String, _NodeStateState> _findNodeStatesByNodeId(WidgetTester tester) {
  return {
    for (final state in tester.stateList<_NodeStateState>(find.byType(_NodeState, skipOffstage: false)))
      state.widget.nodeId: state,
  };
}

/// Expects that each of the given [nodeIds] has the same state instance in [statesAfter]
/// as it had in [statesBefore], i.e., its state was neither recreated nor given to
/// another node.
void _expectNodesKeptTheirState(
  Map<String, _NodeStateState> statesBefore,
  Map<String, _NodeStateState> statesAfter,
  List<String> nodeIds,
) {
  for (final nodeId in nodeIds) {
    expect(
      identical(statesAfter[nodeId], statesBefore[nodeId]),
      isTrue,
      reason: "Node $nodeId has the state of node ${statesAfter[nodeId]?.nodeIdAtCreation}, or new state",
    );
  }
}

/// Returns the state of the list item component of type [ComponentType] that displays the
/// node with the given [nodeId].
State<ComponentType> _findListItemState<ComponentType extends StatefulWidget>(String nodeId) {
  final component = SuperEditorInspector.findDocumentLayout().getComponentByNodeId(nodeId)!;
  return component.context.findAncestorStateOfType<State<ComponentType>>()!;
}

/// A [ComponentBuilder] that builds each paragraph's component within a [_NodeState], which
/// keeps state of its own, above the component.
class _StatefulParagraphComponentBuilder implements ComponentBuilder {
  const _StatefulParagraphComponentBuilder();

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) => null;

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! ParagraphComponentViewModel) {
      return null;
    }

    return _NodeState(
      nodeId: componentViewModel.nodeId,
      child: const ParagraphComponentBuilder().createComponent(componentContext, componentViewModel)!,
    );
  }
}

/// A widget whose state remembers the node that it was created for, so that a test can tell
/// when the state ends up with another node.
class _NodeState extends StatefulWidget {
  const _NodeState({
    required this.nodeId,
    required this.child,
  });

  /// The ID of the node that [child] displays.
  final String nodeId;

  final Widget child;

  @override
  State<_NodeState> createState() => _NodeStateState();
}

class _NodeStateState extends State<_NodeState> {
  /// The ID of the node that this state was created for.
  late final String nodeIdAtCreation;

  @override
  void initState() {
    super.initState();
    nodeIdAtCreation = widget.nodeId;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
