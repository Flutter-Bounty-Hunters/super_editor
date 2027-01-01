import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

void main() {
  group("DocumentPresenter >", () {
    group("incremental O(dirty) updates >", () {
      test("editing 1 node in a 500-node document only rebuilds and styles that 1 node", () {
        final document = _createLargeParagraphDocument(500);
        final composer = MutableDocumentComposer();
        final editor = createDefaultDocumentEditor(document: document, composer: composer);

        final countingBuilder = _CountingComponentBuilder(const ParagraphComponentBuilder());
        final stylesheetStyler = _CountingStylesheetStyler(stylesheet: defaultStylesheet);
        final selectionStyler = _CountingSelectionStyler(
          document: document,
          selection: composer.selectionNotifier,
          selectionStyles: defaultSelectionStyle,
        );

        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: [countingBuilder, const UnknownComponentBuilder()],
          stylers: [stylesheetStyler, selectionStyler],
        );

        expect(countingBuilder.createdNodeIds.length, 500);
        expect(stylesheetStyler.styledNodeIds.length, 500);
        expect(selectionStyler.styledNodeIds.length, 500);

        countingBuilder.reset();
        stylesheetStyler.reset();
        selectionStyler.reset();

        // Register per-node listeners on all 500 nodes.
        final notifiedNodeIds = <String>[];
        for (var i = 0; i < 500; i += 1) {
          final id = "node_$i";
          presenter.addNodeChangeListener(id, () => notifiedNodeIds.add(id));
        }

        final layoutChanges = <_LayoutChangeRecord>[];
        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(
            onPresenterMarkedDirty: presenter.updateViewModel,
            onViewModelChange: ({
              required addedComponents,
              required movedComponents,
              required changedComponents,
              required removedComponents,
            }) {
              layoutChanges.add(
                _LayoutChangeRecord(
                  added: addedComponents,
                  moved: movedComponents,
                  changed: changedComponents,
                  removed: removedComponents,
                ),
              );
            },
          ),
        );

        // Edit only node_250.
        editor.execute([
          InsertTextRequest(
            documentPosition: const DocumentPosition(
              nodeId: "node_250",
              nodePosition: TextNodePosition(offset: 0),
            ),
            textToInsert: "Edited: ",
            attributions: const {},
          ),
        ]);

        // Only node_250 was rebuilt, styled, and notified.
        expect(countingBuilder.createdNodeIds, ["node_250"]);
        expect(stylesheetStyler.styledNodeIds, ["node_250"]);
        // SelectionComponentStyler runs for node_250 (once for the text edit and
        // once when InsertTextRequest updates the composer caret on node_250).
        expect(selectionStyler.styledNodeIds.toSet(), {"node_250"});
        expect(notifiedNodeIds.toSet(), {"node_250"});

        expect(layoutChanges, isNotEmpty);
        for (final change in layoutChanges) {
          expect(change.added, isEmpty);
          expect(change.moved, isEmpty);
          expect(change.removed, isEmpty);
          expect(change.changed, ["node_250"]);
        }

        final updatedVm = presenter.viewModel.getComponentViewModelByNodeId("node_250")! as ParagraphComponentViewModel;
        expect(updatedVm.text.toPlainText(), startsWith("Edited: Paragraph 250"));

        presenter.dispose();
      });

      test("moving collapsed selection only runs SelectionComponentStyler on old and new nodes", () {
        final document = _createLargeParagraphDocument(500);
        final composer = MutableDocumentComposer(
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "node_10", nodePosition: TextNodePosition(offset: 0)),
          ),
        );
        final editor = createDefaultDocumentEditor(document: document, composer: composer);

        final countingBuilder = _CountingComponentBuilder(const ParagraphComponentBuilder());
        final stylesheetStyler = _CountingStylesheetStyler(stylesheet: defaultStylesheet);
        final selectionStyler = _CountingSelectionStyler(
          document: document,
          selection: composer.selectionNotifier,
          selectionStyles: defaultSelectionStyle,
        );

        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: [countingBuilder, const UnknownComponentBuilder()],
          stylers: [stylesheetStyler, selectionStyler],
        );

        countingBuilder.reset();
        stylesheetStyler.reset();
        selectionStyler.reset();

        final notifiedNodeIds = <String>[];
        for (var i = 0; i < 500; i += 1) {
          final id = "node_$i";
          presenter.addNodeChangeListener(id, () => notifiedNodeIds.add(id));
        }

        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(
            onPresenterMarkedDirty: presenter.updateViewModel,
          ),
        );

        // Move caret from node_10 to node_420.
        editor.execute([
          const ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: "node_420", nodePosition: TextNodePosition(offset: 3)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);

        // Stage 0 and StylesheetComponentStyler did ZERO work.
        expect(countingBuilder.createdNodeIds, isEmpty);
        expect(stylesheetStyler.styledNodeIds, isEmpty);

        // Only node_10 (deselected) and node_420 (selected) ran SelectionComponentStyler.
        expect(selectionStyler.styledNodeIds.toSet(), {"node_10", "node_420"});
        expect(notifiedNodeIds.toSet(), {"node_10", "node_420"});

        final oldNodeVm = presenter.viewModel.getComponentViewModelByNodeId("node_10")! as ParagraphComponentViewModel;
        final newNodeVm = presenter.viewModel.getComponentViewModelByNodeId("node_420")! as ParagraphComponentViewModel;
        expect(oldNodeVm.selection, isNull);
        expect(newNodeVm.selection, const TextSelection.collapsed(offset: 3));

        presenter.dispose();
      });

      test("moving composing region only runs ComposingRegionComponentStyler on old and new nodes", () {
        final document = _createLargeParagraphDocument(100);
        final composingRegion = ValueNotifier<DocumentRange?>(
          const DocumentRange(
            start: DocumentPosition(nodeId: "node_5", nodePosition: TextNodePosition(offset: 0)),
            end: DocumentPosition(nodeId: "node_5", nodePosition: TextNodePosition(offset: 4)),
          ),
        );

        final countingBuilder = _CountingComponentBuilder(const ParagraphComponentBuilder());
        final stylesheetStyler = _CountingStylesheetStyler(stylesheet: defaultStylesheet);
        final composingStyler = _CountingComposingStyler(
          composingRegion: composingRegion,
          showComposingUnderline: true,
        );

        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: [countingBuilder, const UnknownComponentBuilder()],
          stylers: [stylesheetStyler, composingStyler],
        );

        expect(
          (presenter.viewModel.getComponentViewModelByNodeId("node_5")! as ParagraphComponentViewModel).composingRegion,
          const TextRange(start: 0, end: 4),
        );

        countingBuilder.reset();
        stylesheetStyler.reset();
        composingStyler.reset();

        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(
            onPresenterMarkedDirty: presenter.updateViewModel,
          ),
        );

        // Move composing region to node_80.
        composingRegion.value = const DocumentRange(
          start: DocumentPosition(nodeId: "node_80", nodePosition: TextNodePosition(offset: 1)),
          end: DocumentPosition(nodeId: "node_80", nodePosition: TextNodePosition(offset: 5)),
        );

        expect(countingBuilder.createdNodeIds, isEmpty);
        expect(stylesheetStyler.styledNodeIds, isEmpty);
        expect(composingStyler.styledNodeIds.toSet(), {"node_5", "node_80"});

        expect(
          (presenter.viewModel.getComponentViewModelByNodeId("node_5")! as ParagraphComponentViewModel).composingRegion,
          isNull,
        );
        expect(
          (presenter.viewModel.getComponentViewModelByNodeId("node_80")! as ParagraphComponentViewModel).composingRegion,
          const TextRange(start: 1, end: 5),
        );

        presenter.dispose();
        composingRegion.dispose();
      });

      test("early cutoff stops downstream stylers when a stage produces an equal view model", () {
        final document = _createLargeParagraphDocument(20);
        final upstreamStyler = _TriggerableNoOpStyler();
        final downstreamStyler = _CountingRecordingStyler();

        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: const [ParagraphComponentBuilder(), UnknownComponentBuilder()],
          stylers: [upstreamStyler, downstreamStyler],
        );

        upstreamStyler.styledNodeIds.clear();
        downstreamStyler.reset();

        var notifiedCount = 0;
        presenter.addNodeChangeListener("node_3", () => notifiedCount += 1);
        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(
            onPresenterMarkedDirty: presenter.updateViewModel,
          ),
        );

        // Trigger upstream styler on node_3 without changing its output.
        upstreamStyler.invalidateNodes(["node_3"]);

        expect(upstreamStyler.styledNodeIds, ["node_3"]);
        expect(downstreamStyler.styledNodeIds, isEmpty);
        expect(notifiedCount, 0);

        presenter.dispose();
      });
    });

    group("StylesheetComponentStyler static invalidation >", () {
      test("StyleRule.resolveStylesIfMatched only returns styles when selector matches the node", () {
        final headerNode = ParagraphNode(
          id: "title",
          text: AttributedText("Title"),
          metadata: const {NodeMetadata.blockType: header1Attribution},
        );
        final bodyNode = ParagraphNode(
          id: "body",
          text: AttributedText("Body"),
        );
        final document = MutableDocument(nodes: [headerNode, bodyNode]);

        const headerRule = StyleRule.styles(
          BlockSelector("header1"),
          {Styles.padding: CascadingPadding.only(top: 40)},
        );

        expect(headerRule.resolveStylesIfMatched(document, headerNode), isNotNull);
        expect(headerRule.resolveStylesIfMatched(document, bodyNode), isNull);
      });

      test("invalidates following node for .after() on blockType change, insert, delete, and move", () {
        final document = MutableDocument(nodes: [
          ParagraphNode(id: "title", text: AttributedText("Title")),
          ParagraphNode(id: "first_body", text: AttributedText("Body 1")),
          ParagraphNode(id: "second_body", text: AttributedText("Body 2")),
          ParagraphNode(id: "third_body", text: AttributedText("Body 3")),
        ]);
        final composer = MutableDocumentComposer();
        final editor = createDefaultDocumentEditor(document: document, composer: composer);

        final stylesheetStyler = _CountingStylesheetStyler(stylesheet: defaultStylesheet);
        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: const [ParagraphComponentBuilder(), UnknownComponentBuilder()],
          stylers: [stylesheetStyler],
        );
        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(onPresenterMarkedDirty: presenter.updateViewModel),
        );

        // Initially all paragraphs have top padding 24.
        expect(presenter.topPaddingOf("first_body"), 24);
        expect(presenter.topPaddingOf("second_body"), 24);

        // 1. Plain text edit in title must NOT invalidate first_body.
        stylesheetStyler.reset();
        editor.execute([
          InsertTextRequest(
            documentPosition: const DocumentPosition(nodeId: "title", nodePosition: TextNodePosition(offset: 5)),
            textToInsert: "!",
            attributions: const {},
          ),
        ]);
        expect(stylesheetStyler.styledNodeIds, ["title"]);

        // 2. Converting title to header1 must invalidate title AND first_body (top padding becomes 0).
        stylesheetStyler.reset();
        editor.execute([
          const ChangeParagraphBlockTypeRequest(nodeId: "title", blockType: header1Attribution),
        ]);
        expect(stylesheetStyler.styledNodeIds.toSet(), {"title", "first_body"});
        expect(presenter.topPaddingOf("first_body"), 0);
        expect(presenter.topPaddingOf("second_body"), 24);

        // 3. Converting title back to paragraph must invalidate title AND first_body (top padding restores to 24).
        stylesheetStyler.reset();
        editor.execute([
          const ChangeParagraphBlockTypeRequest(nodeId: "title", blockType: paragraphAttribution),
        ]);
        expect(stylesheetStyler.styledNodeIds.toSet(), {"title", "first_body"});
        expect(presenter.topPaddingOf("first_body"), 24);

        // 4. Inserting a header1 before second_body must invalidate second_body (top padding becomes 0).
        stylesheetStyler.reset();
        editor.execute([
          InsertNodeBeforeNodeRequest(
            existingNodeId: "second_body",
            newNode: ParagraphNode(
              id: "inserted_header",
              text: AttributedText("Section"),
              metadata: const {NodeMetadata.blockType: header1Attribution},
            ),
          ),
        ]);
        expect(stylesheetStyler.styledNodeIds.toSet(), {"inserted_header", "second_body"});
        expect(presenter.topPaddingOf("second_body"), 0);

        // 5. Deleting that header1 must invalidate second_body (top padding restores to 24).
        stylesheetStyler.reset();
        editor.execute([
          DeleteNodeRequest(nodeId: "inserted_header"),
        ]);
        expect(stylesheetStyler.styledNodeIds, ["second_body"]);
        expect(presenter.topPaddingOf("second_body"), 24);

        // 6. Moving a header1 from index 0 to index 2 invalidates old and new following nodes.
        editor.execute([
          const ChangeParagraphBlockTypeRequest(nodeId: "title", blockType: header1Attribution),
        ]);
        expect(presenter.topPaddingOf("first_body"), 0);
        expect(presenter.topPaddingOf("third_body"), 24);

        stylesheetStyler.reset();
        editor.execute([
          const MoveNodeRequest(nodeId: "title", newIndex: 2),
        ]);
        // Document order is now: [first_body, second_body, title(header1), third_body].
        expect(presenter.topPaddingOf("first_body"), 24);
        expect(presenter.topPaddingOf("third_body"), 0);

        presenter.dispose();
      });

      test("invalidates preceding node for .before() on insert, delete, and blockType change", () {
        final stylesheet = Stylesheet(
          rules: [
            const StyleRule.styles(
              BlockSelector.all,
              {Styles.padding: CascadingPadding.only(bottom: 8)},
            ),
            StyleRule.styles(
              const BlockSelector("paragraph").before("header1"),
              const {Styles.padding: CascadingPadding.only(bottom: 32)},
            ),
          ],
          inlineTextStyler: defaultInlineTextStyler,
        );

        final document = MutableDocument(nodes: [
          ParagraphNode(id: "first_paragraph", text: AttributedText("First")),
          ParagraphNode(id: "second_paragraph", text: AttributedText("Second")),
          ParagraphNode(id: "third_paragraph", text: AttributedText("Third")),
        ]);
        final editor = createDefaultDocumentEditor(document: document, composer: MutableDocumentComposer());

        final stylesheetStyler = _CountingStylesheetStyler(stylesheet: stylesheet);
        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: const [ParagraphComponentBuilder(), UnknownComponentBuilder()],
          stylers: [stylesheetStyler],
        );
        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(onPresenterMarkedDirty: presenter.updateViewModel),
        );

        expect(presenter.bottomPaddingOf("first_paragraph"), 8);
        expect(presenter.bottomPaddingOf("second_paragraph"), 8);

        // Convert second_paragraph to header1 -> first_paragraph is now before header1.
        stylesheetStyler.reset();
        editor.execute([
          const ChangeParagraphBlockTypeRequest(nodeId: "second_paragraph", blockType: header1Attribution),
        ]);
        expect(stylesheetStyler.styledNodeIds.toSet(), {"first_paragraph", "second_paragraph"});
        expect(presenter.bottomPaddingOf("first_paragraph"), 32);

        // Delete second_paragraph -> first_paragraph is no longer before header1.
        stylesheetStyler.reset();
        editor.execute([
          DeleteNodeRequest(nodeId: "second_paragraph"),
        ]);
        expect(stylesheetStyler.styledNodeIds, ["first_paragraph"]);
        expect(presenter.bottomPaddingOf("first_paragraph"), 8);

        presenter.dispose();
      });

      test("invalidates old and new .first(), .last(), and .atIndex() nodes without restyling untouched nodes", () {
        final stylesheet = Stylesheet(
          rules: [
            const StyleRule.styles(
              BlockSelector.all,
              {Styles.padding: CascadingPadding.all(0)},
            ),
            StyleRule.styles(
              BlockSelector.all.first(),
              const {Styles.padding: CascadingPadding.only(top: 50)},
            ),
            StyleRule.styles(
              BlockSelector.all.last(),
              const {Styles.padding: CascadingPadding.only(bottom: 96)},
            ),
            StyleRule.styles(
              BlockSelector.all.atIndex(2),
              const {Styles.padding: CascadingPadding.only(left: 40)},
            ),
          ],
          inlineTextStyler: defaultInlineTextStyler,
        );

        final document = _createLargeParagraphDocument(10);
        final editor = createDefaultDocumentEditor(document: document, composer: MutableDocumentComposer());

        final stylesheetStyler = _CountingStylesheetStyler(stylesheet: stylesheet);
        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: const [ParagraphComponentBuilder(), UnknownComponentBuilder()],
          stylers: [stylesheetStyler],
        );
        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(onPresenterMarkedDirty: presenter.updateViewModel),
        );

        expect(presenter.paddingOf("node_0").top, 50);
        expect(presenter.paddingOf("node_2").left, 40);
        expect(presenter.paddingOf("node_9").bottom, 96);

        // Append node_10 -> only node_9 (old last) and node_10 (new last) are styled!
        stylesheetStyler.reset();
        editor.execute([
          InsertNodeAtIndexRequest(
            nodeIndex: 10,
            newNode: ParagraphNode(id: "node_10", text: AttributedText("Last")),
          ),
        ]);
        expect(stylesheetStyler.styledNodeIds.toSet(), {"node_9", "node_10"});
        expect(presenter.paddingOf("node_9").bottom, 0);
        expect(presenter.paddingOf("node_10").bottom, 96);

        // Prepend node_first -> node_first, node_0 (old first), node_1 (new atIndex(2)), node_2 (old atIndex(2)).
        stylesheetStyler.reset();
        editor.execute([
          InsertNodeAtIndexRequest(
            nodeIndex: 0,
            newNode: ParagraphNode(id: "node_first", text: AttributedText("First")),
          ),
        ]);
        expect(stylesheetStyler.styledNodeIds.toSet(), {"node_first", "node_0", "node_1", "node_2"});
        expect(presenter.paddingOf("node_first").top, 50);
        expect(presenter.paddingOf("node_0").top, 0);
        expect(presenter.paddingOf("node_1").left, 40);
        expect(presenter.paddingOf("node_2").left, 0);

        presenter.dispose();
      });

      test("supports StyleRule.forNode without document-wide fallback", () {
        final stylesheet = Stylesheet(
          rules: [
            StyleRule.forNode(
              const BlockSelector("paragraph"),
              (node) => {
                Styles.padding: CascadingPadding.only(
                  left: ((node as ParagraphNode).indent * 24).toDouble(),
                ),
              },
            ),
          ],
          inlineTextStyler: defaultInlineTextStyler,
        );

        final document = _createLargeParagraphDocument(25);
        final editor = createDefaultDocumentEditor(document: document, composer: MutableDocumentComposer());

        final stylesheetStyler = _CountingStylesheetStyler(stylesheet: stylesheet);
        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: const [ParagraphComponentBuilder(), UnknownComponentBuilder()],
          stylers: [stylesheetStyler],
        );
        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(onPresenterMarkedDirty: presenter.updateViewModel),
        );

        stylesheetStyler.reset();
        editor.execute([
          const IndentParagraphRequest("node_5"),
        ]);

        // Only node_5 was restyled.
        expect(stylesheetStyler.styledNodeIds, ["node_5"]);
        expect(
          presenter.viewModel.getComponentViewModelByNodeId("node_5")!.padding.resolve(TextDirection.ltr).left,
          24,
        );

        presenter.dispose();
      });

      test("falls back safely to document-wide restyling when a legacy document-dependent StyleRule is present", () {
        final stylesheet = Stylesheet(
          rules: [
            StyleRule(
              BlockSelector.all,
              (doc, node) => {
                // Deliberately reads arbitrary document-wide state.
                Styles.padding: CascadingPadding.only(top: doc.nodeCount * 2.0),
              },
            ),
          ],
          inlineTextStyler: defaultInlineTextStyler,
        );

        final document = _createLargeParagraphDocument(5);
        final editor = createDefaultDocumentEditor(document: document, composer: MutableDocumentComposer());

        final stylesheetStyler = _CountingStylesheetStyler(stylesheet: stylesheet);
        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: const [ParagraphComponentBuilder(), UnknownComponentBuilder()],
          stylers: [stylesheetStyler],
        );
        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(onPresenterMarkedDirty: presenter.updateViewModel),
        );

        expect(
          presenter.viewModel.getComponentViewModelByNodeId("node_0")!.padding.resolve(TextDirection.ltr).top,
          10,
        );

        stylesheetStyler.reset();
        editor.execute([
          InsertNodeAtIndexRequest(
            nodeIndex: 5,
            newNode: ParagraphNode(id: "node_5", text: AttributedText("Sixth")),
          ),
        ]);

        // All 6 nodes were restyled because of the legacy document-dependent StyleRule.
        expect(stylesheetStyler.styledNodeIds.length, 6);
        expect(
          presenter.viewModel.getComponentViewModelByNodeId("node_0")!.padding.resolve(TextDirection.ltr).top,
          12,
        );

        presenter.dispose();
      });

      test("swapping stylesheet preserves Stage 0 base cache and updates documentPadding", () {
        final document = _createLargeParagraphDocument(15);
        final countingBuilder = _CountingComponentBuilder(const ParagraphComponentBuilder());
        final stylesheetStyler = StylesheetComponentStyler(
          stylesheet: defaultStylesheet.copyWith(
            documentPadding: const EdgeInsets.all(12),
          ),
        );

        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: [countingBuilder, const UnknownComponentBuilder()],
          stylers: [stylesheetStyler],
        );
        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(onPresenterMarkedDirty: presenter.updateViewModel),
        );

        expect(presenter.viewModel.padding, const EdgeInsets.all(12));
        countingBuilder.reset();

        // Replace stylesheet with new documentPadding and font size.
        stylesheetStyler.stylesheet = const Stylesheet(
          documentPadding: EdgeInsets.all(32),
          rules: [
            StyleRule.styles(
              BlockSelector.all,
              {Styles.textStyle: TextStyle(fontSize: 24)},
            ),
          ],
          inlineTextStyler: defaultInlineTextStyler,
        );

        // Stage 0 base view models were NOT rebuilt.
        expect(countingBuilder.createdNodeIds, isEmpty);
        expect(presenter.viewModel.padding, const EdgeInsets.all(32));
        final vm = presenter.viewModel.getComponentViewModelByNodeId("node_0")! as ParagraphComponentViewModel;
        expect(vm.textStyleBuilder({}).fontSize, 24);

        presenter.dispose();
      });
    });

    group("cross-node builders and plugins >", () {
      test("ListItemComponentBuilder renumbers only affected ordered list items and skips siblings on plain typing", () {
        final document = MutableDocument(nodes: [
          ParagraphNode(id: "p_before", text: AttributedText("Intro")),
          ListItemNode.ordered(id: "li_1", text: AttributedText("Item 1")),
          ListItemNode.ordered(id: "li_2", text: AttributedText("Item 2")),
          ListItemNode.ordered(id: "li_3", text: AttributedText("Item 3")),
          ParagraphNode(id: "p_middle", text: AttributedText("Separator")),
          ListItemNode.ordered(id: "li_other_1", text: AttributedText("Other 1")),
          ListItemNode.ordered(id: "li_other_2", text: AttributedText("Other 2")),
        ]);
        final editor = createDefaultDocumentEditor(document: document, composer: MutableDocumentComposer());

        final listBuilder = _CountingNodeComponentBuilder(const ListItemComponentBuilder());
        final paragraphBuilder = _CountingNodeComponentBuilder(const ParagraphComponentBuilder());

        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: [paragraphBuilder, listBuilder, const UnknownComponentBuilder()],
          stylers: [StylesheetComponentStyler(stylesheet: defaultStylesheet)],
        );
        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(onPresenterMarkedDirty: presenter.updateViewModel),
        );

        expect(presenter.ordinalOf("li_1"), 1);
        expect(presenter.ordinalOf("li_2"), 2);
        expect(presenter.ordinalOf("li_3"), 3);
        expect(presenter.ordinalOf("li_other_1"), 1);
        expect(presenter.ordinalOf("li_other_2"), 2);

        // 1. Typing plain text inside li_1 rebuilds ONLY li_1.
        listBuilder.reset();
        paragraphBuilder.reset();
        editor.execute([
          InsertTextRequest(
            documentPosition: const DocumentPosition(nodeId: "li_1", nodePosition: TextNodePosition(offset: 6)),
            textToInsert: "!",
            attributions: const {},
          ),
        ]);
        expect(listBuilder.createdNodeIds, ["li_1"]);
        expect(paragraphBuilder.createdNodeIds, isEmpty);

        // 2. Inserting li_inserted after li_1 rebuilds li_inserted, li_2, li_3 — NOT p_before, p_middle, or li_other_*.
        listBuilder.reset();
        paragraphBuilder.reset();
        editor.execute([
          InsertNodeAfterNodeRequest(
            existingNodeId: "li_1",
            newNode: ListItemNode.ordered(id: "li_inserted", text: AttributedText("Inserted")),
          ),
        ]);
        expect(listBuilder.createdNodeIds.toSet(), {"li_inserted", "li_2", "li_3"});
        expect(paragraphBuilder.createdNodeIds, isEmpty);
        expect(presenter.ordinalOf("li_1"), 1);
        expect(presenter.ordinalOf("li_inserted"), 2);
        expect(presenter.ordinalOf("li_2"), 3);
        expect(presenter.ordinalOf("li_3"), 4);
        expect(presenter.ordinalOf("li_other_1"), 1);

        // 3. Deleting li_inserted renumbers li_2 and li_3 back to 2 and 3.
        listBuilder.reset();
        editor.execute([
          DeleteNodeRequest(nodeId: "li_inserted"),
        ]);
        expect(listBuilder.createdNodeIds.toSet(), {"li_2", "li_3"});
        expect(presenter.ordinalOf("li_2"), 2);
        expect(presenter.ordinalOf("li_3"), 3);

        // 4. Indenting li_2 renumbers li_3 to 2 without touching li_other_*.
        listBuilder.reset();
        editor.execute([
          IndentListItemRequest(nodeId: "li_2"),
        ]);
        expect(listBuilder.createdNodeIds.toSet(), {"li_2", "li_3"});
        expect(presenter.ordinalOf("li_2"), 1);
        expect(presenter.ordinalOf("li_3"), 2);

        presenter.dispose();
      });

      test("HintComponentBuilder invalidates first node only when crossing single-node boundary", () {
        final document = MutableDocument(nodes: [
          ParagraphNode(id: "first_paragraph", text: AttributedText()),
        ]);
        final editor = createDefaultDocumentEditor(document: document, composer: MutableDocumentComposer());

        final hintBuilder = _CountingNodeComponentBuilder(
          const HintComponentBuilder.plainText(
            "Type here...",
            hintTextStyle: TextStyle(color: Colors.grey),
          ),
        );
        final paragraphBuilder = _CountingNodeComponentBuilder(const ParagraphComponentBuilder());

        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: [hintBuilder, paragraphBuilder, const UnknownComponentBuilder()],
          stylers: [StylesheetComponentStyler(stylesheet: defaultStylesheet)],
        );
        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(onPresenterMarkedDirty: presenter.updateViewModel),
        );

        // Initially single node -> HintComponentViewModel.
        expect(presenter.viewModel.getComponentViewModelByNodeId("first_paragraph"), isA<HintComponentViewModel>());

        // Insert 2nd node -> crosses 1 -> 2 boundary -> first_paragraph becomes normal ParagraphComponentViewModel.
        hintBuilder.reset();
        paragraphBuilder.reset();
        editor.execute([
          InsertNodeAtIndexRequest(
            nodeIndex: 1,
            newNode: ParagraphNode(id: "second_paragraph", text: AttributedText("Second")),
          ),
        ]);
        expect(
          presenter.viewModel.getComponentViewModelByNodeId("first_paragraph"),
          isA<ParagraphComponentViewModel>(),
        );
        expect(
          presenter.viewModel.getComponentViewModelByNodeId("first_paragraph"),
          isNot(isA<HintComponentViewModel>()),
        );

        // Insert 3rd node -> does NOT cross 1-node boundary -> only third_paragraph is built; first_paragraph is NOT rebuilt.
        hintBuilder.reset();
        paragraphBuilder.reset();
        editor.execute([
          InsertNodeAtIndexRequest(
            nodeIndex: 2,
            newNode: ParagraphNode(id: "third_paragraph", text: AttributedText("Third")),
          ),
        ]);
        expect(hintBuilder.createdNodeIds, isEmpty);
        expect(paragraphBuilder.createdNodeIds, ["third_paragraph"]);

        // Delete third_paragraph and second_paragraph -> crosses 2 -> 1 boundary -> first_paragraph becomes HintComponentViewModel again.
        editor.execute([
          DeleteNodeRequest(nodeId: "third_paragraph"),
          DeleteNodeRequest(nodeId: "second_paragraph"),
        ]);
        expect(presenter.viewModel.getComponentViewModelByNodeId("first_paragraph"), isA<HintComponentViewModel>());

        presenter.dispose();
      });

      test("SpellingAndGrammarComponentStyler only restyles the single affected node", () {
        final document = _createLargeParagraphDocument(100);
        final spellingStyler = _CountingSpellingStyler();

        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: const [ParagraphComponentBuilder(), UnknownComponentBuilder()],
          stylers: [
            StylesheetComponentStyler(stylesheet: defaultStylesheet),
            spellingStyler,
          ],
        );
        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(onPresenterMarkedDirty: presenter.updateViewModel),
        );

        spellingStyler
          ..reset()
          ..addErrors("node_42", {
            const TextError.spelling(
              nodeId: "node_42",
              range: TextRange(start: 0, end: 5),
              value: "Parag",
            ),
          });

        expect(spellingStyler.styledNodeIds, ["node_42"]);
        final vmWithError =
            presenter.viewModel.getComponentViewModelByNodeId("node_42")! as ParagraphComponentViewModel;
        expect(vmWithError.spellingErrors, [const TextRange(start: 0, end: 5)]);

        spellingStyler
          ..reset()
          ..clearErrorsForNode("node_42");
        expect(spellingStyler.styledNodeIds, ["node_42"]);
        final vmCleared = presenter.viewModel.getComponentViewModelByNodeId("node_42")! as ParagraphComponentViewModel;
        expect(vmCleared.spellingErrors, isEmpty);

        presenter.dispose();
      });

      test("ChatPreviewComponentStyler hides and restores nodes by returning null", () {
        final document = _createLargeParagraphDocument(4);
        final editor = createDefaultDocumentEditor(document: document, composer: MutableDocumentComposer());
        final previewStyler = ChatPreviewComponentStyler(
          previewAdjusters: ChatPreviewModePlugin.defaultPreviewAdjusters,
        );

        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: const [ParagraphComponentBuilder(), UnknownComponentBuilder()],
          stylers: [
            StylesheetComponentStyler(stylesheet: defaultStylesheet),
            previewStyler,
          ],
        );

        final changes = <_LayoutChangeRecord>[];
        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(
            onPresenterMarkedDirty: presenter.updateViewModel,
            onViewModelChange: ({
              required addedComponents,
              required movedComponents,
              required changedComponents,
              required removedComponents,
            }) {
              changes.add(
                _LayoutChangeRecord(
                  added: addedComponents,
                  moved: movedComponents,
                  changed: changedComponents,
                  removed: removedComponents,
                ),
              );
            },
          ),
        );

        expect(presenter.viewModel.componentViewModels.length, 4);

        // Enable preview mode -> only node_0 remains visible.
        previewStyler.isInPreviewMode = true;
        expect(presenter.viewModel.componentViewModels.map((vm) => vm.nodeId), ["node_0"]);
        expect(
          (presenter.viewModel.getComponentViewModelByNodeId("node_0")! as ParagraphComponentViewModel).maxLines,
          1,
        );
        expect(changes.last.removed.toSet(), {"node_1", "node_2", "node_3"});

        // Prepend a new first node while in preview mode -> new node becomes sole visible node.
        editor.execute([
          InsertNodeAtIndexRequest(
            nodeIndex: 0,
            newNode: ParagraphNode(id: "new_first", text: AttributedText("New first")),
          ),
        ]);
        expect(presenter.viewModel.componentViewModels.map((vm) => vm.nodeId), ["new_first"]);

        // Disable preview mode -> all 5 nodes become visible again.
        previewStyler.isInPreviewMode = false;
        expect(
          presenter.viewModel.componentViewModels.map((vm) => vm.nodeId),
          ["new_first", "node_0", "node_1", "node_2", "node_3"],
        );

        presenter.dispose();
      });
    });

    group("undo and redo integration >", () {
      test("restores document and styles accurately across undo and redo", () {
        final document = MutableDocument(nodes: [
          ParagraphNode(id: "title", text: AttributedText("Hello")),
          ParagraphNode(id: "body", text: AttributedText("World")),
        ]);
        final composer = MutableDocumentComposer();
        final editor = createDefaultDocumentEditor(
          document: document,
          composer: composer,
          isHistoryEnabled: true,
        );

        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: const [ParagraphComponentBuilder(), UnknownComponentBuilder()],
          stylers: [
            StylesheetComponentStyler(stylesheet: defaultStylesheet),
            SelectionComponentStyler(
              document: document,
              selection: composer.selectionNotifier,
              selectionStyles: defaultSelectionStyle,
            ),
          ],
        );
        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(onPresenterMarkedDirty: presenter.updateViewModel),
        );

        editor.execute([
          const ChangeParagraphBlockTypeRequest(nodeId: "title", blockType: header1Attribution),
        ]);
        expect(
          presenter.viewModel.getComponentViewModelByNodeId("body")!.padding.resolve(TextDirection.ltr).top,
          0,
        );

        editor.undo();
        expect(
          presenter.viewModel.getComponentViewModelByNodeId("body")!.padding.resolve(TextDirection.ltr).top,
          24,
        );

        editor.redo();
        expect(
          presenter.viewModel.getComponentViewModelByNodeId("body")!.padding.resolve(TextDirection.ltr).top,
          0,
        );

        presenter.dispose();
      });
    });

    group("DocumentChangeLog.previousDocument >", () {
      test("MutableDocument attaches an immutable pre-transaction DocumentSnapshot", () {
        final originalTitle = ParagraphNode(id: "title", text: AttributedText("Title"));
        final originalBody = ParagraphNode(id: "body", text: AttributedText("Body"));
        final originalFooter = ParagraphNode(id: "footer", text: AttributedText("Footer"));
        final document = MutableDocument(nodes: [originalTitle, originalBody, originalFooter]);
        final editor = createDefaultDocumentEditor(document: document, composer: MutableDocumentComposer());

        final observedLogs = <DocumentChangeLog>[];
        document.addListener(observedLogs.add);

        // 1. Change blockType of title -> previousDocument retains originalTitle.
        editor.execute([
          const ChangeParagraphBlockTypeRequest(nodeId: "title", blockType: header1Attribution),
        ]);
        expect(observedLogs.length, 1);
        final firstSnapshot = observedLogs.single.previousDocument;
        expect(firstSnapshot.nodeCount, 3);
        expect(firstSnapshot.getNodeById("title"), same(originalTitle));
        expect(firstSnapshot.getNodeById("title")!.getMetadataValue(NodeMetadata.blockType), paragraphAttribution);
        expect(firstSnapshot.getNodeIndexById("body"), 1);
        expect(firstSnapshot.getNodeBeforeById("body"), same(originalTitle));
        expect(firstSnapshot.getNodeAfterById("body"), same(originalFooter));

        // 2. Delete body at index 1 -> second snapshot sees 3 nodes before deletion,
        // and firstSnapshot remains completely unaffected by the structural mutation.
        editor.execute([
          DeleteNodeRequest(nodeId: "body"),
        ]);
        expect(observedLogs.length, 2);
        final secondSnapshot = observedLogs.last.previousDocument;
        expect(secondSnapshot.nodeCount, 3);
        expect(secondSnapshot.getNodeById("body"), same(originalBody));
        expect(secondSnapshot.getNodeIndexById("body"), 1);
        expect(secondSnapshot.getNodeAfterById("body"), same(originalFooter));
        expect(secondSnapshot.getNodeById("title")!.getMetadataValue(NodeMetadata.blockType), header1Attribution);

        // Verify firstSnapshot's shared index map was not mutated when body was deleted.
        expect(firstSnapshot.nodeCount, 3);
        expect(firstSnapshot.getNodeIndexById("footer"), 2);
        expect(firstSnapshot.getNodeById("footer"), same(originalFooter));
        expect(firstSnapshot.getNodeById("title"), same(originalTitle));
      });

      test("deleting multiple non-adjacent nodes in one transaction still invalidates surviving .after() neighbors", () {
        final document = MutableDocument(nodes: [
          ParagraphNode(id: "first_paragraph", text: AttributedText("First")),
          ParagraphNode(
            id: "section_header",
            text: AttributedText("Section"),
            metadata: const {NodeMetadata.blockType: header1Attribution},
          ),
          ParagraphNode(id: "section_body", text: AttributedText("Body under header")),
          ParagraphNode(id: "trailing_paragraph", text: AttributedText("Trailing")),
        ]);
        final editor = createDefaultDocumentEditor(document: document, composer: MutableDocumentComposer());

        final presenter = DocumentPresenter(
          document: document,
          componentBuilders: const [ParagraphComponentBuilder(), UnknownComponentBuilder()],
          stylers: [StylesheetComponentStyler(stylesheet: defaultStylesheet)],
        );
        presenter.addChangeListener(
          SingleColumnLayoutPresenterChangeListener(onPresenterMarkedDirty: presenter.updateViewModel),
        );

        // Initially section_body is directly after section_header -> top padding 0.
        expect(
          presenter.viewModel.getComponentViewModelByNodeId("section_body")!.padding.resolve(TextDirection.ltr).top,
          0,
        );

        // Delete section_header (index 1) AND first_paragraph (index 0) in a single transaction.
        editor.execute([
          DeleteNodeRequest(nodeId: "section_header"),
          DeleteNodeRequest(nodeId: "first_paragraph"),
        ]);

        // section_body is no longer after a header1 -> top padding restores to 24.
        expect(
          presenter.viewModel.getComponentViewModelByNodeId("section_body")!.padding.resolve(TextDirection.ltr).top,
          24,
        );

        presenter.dispose();
      });
    });
  });
}

MutableDocument _createLargeParagraphDocument(int nodeCount) {
  return MutableDocument(
    nodes: [
      for (var i = 0; i < nodeCount; i += 1)
        ParagraphNode(
          id: "node_$i",
          text: AttributedText("Paragraph $i content"),
        ),
    ],
  );
}

class _LayoutChangeRecord {
  const _LayoutChangeRecord({
    required this.added,
    required this.moved,
    required this.changed,
    required this.removed,
  });

  final List<String> added;
  final List<String> moved;
  final List<String> changed;
  final List<String> removed;
}

class _CountingComponentBuilder extends ComponentBuilder {
  _CountingComponentBuilder(this._delegate);

  final ComponentBuilder _delegate;
  final List<String> createdNodeIds = [];

  void reset() => createdNodeIds.clear();

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    final vm = _delegate.createViewModel(document, node);
    if (vm != null) {
      createdNodeIds.add(node.id);
    }
    return vm;
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    return _delegate.createComponent(componentContext, componentViewModel);
  }
}

class _CountingNodeComponentBuilder extends NodeComponentBuilder {
  _CountingNodeComponentBuilder(this._delegate);

  final NodeComponentBuilder _delegate;
  final List<String> createdNodeIds = [];

  void reset() => createdNodeIds.clear();

  @override
  InvalidationScope computeInvalidation(Document document, DocumentChangeLog changeLog) {
    return _delegate.computeInvalidation(document, changeLog);
  }

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    final vm = _delegate.createViewModel(document, node);
    if (vm != null) {
      createdNodeIds.add(node.id);
    }
    return vm;
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    return _delegate.createComponent(componentContext, componentViewModel);
  }
}

class _CountingStylesheetStyler extends StylesheetComponentStyler {
  _CountingStylesheetStyler({required super.stylesheet});

  final List<String> styledNodeIds = [];

  void reset() => styledNodeIds.clear();

  @override
  SingleColumnLayoutComponentViewModel styleComponent(
    Document document,
    DocumentNode node,
    SingleColumnLayoutComponentViewModel viewModel,
  ) {
    styledNodeIds.add(node.id);
    return super.styleComponent(document, node, viewModel);
  }
}

class _CountingSelectionStyler extends SelectionComponentStyler {
  _CountingSelectionStyler({
    required super.document,
    required super.selection,
    required super.selectionStyles,
  });

  final List<String> styledNodeIds = [];

  void reset() => styledNodeIds.clear();

  @override
  SingleColumnLayoutComponentViewModel styleComponent(
    Document document,
    DocumentNode node,
    SingleColumnLayoutComponentViewModel viewModel,
  ) {
    styledNodeIds.add(node.id);
    return super.styleComponent(document, node, viewModel);
  }
}

class _CountingComposingStyler extends ComposingRegionComponentStyler {
  _CountingComposingStyler({
    required super.composingRegion,
    required super.showComposingUnderline,
  });

  final List<String> styledNodeIds = [];

  void reset() => styledNodeIds.clear();

  @override
  SingleColumnLayoutComponentViewModel styleComponent(
    Document document,
    DocumentNode node,
    SingleColumnLayoutComponentViewModel viewModel,
  ) {
    styledNodeIds.add(node.id);
    return super.styleComponent(document, node, viewModel);
  }
}

class _CountingSpellingStyler extends SpellingAndGrammarComponentStyler {
  final List<String> styledNodeIds = [];

  void reset() => styledNodeIds.clear();

  @override
  SingleColumnLayoutComponentViewModel styleComponent(
    Document document,
    DocumentNode node,
    SingleColumnLayoutComponentViewModel viewModel,
  ) {
    styledNodeIds.add(node.id);
    return super.styleComponent(document, node, viewModel);
  }
}

class _TriggerableNoOpStyler extends ComponentStyler {
  final List<String> styledNodeIds = [];

  void invalidateNodes(Iterable<String> nodeIds) => markNodesDirty(nodeIds);

  @override
  SingleColumnLayoutComponentViewModel styleComponent(
    Document document,
    DocumentNode node,
    SingleColumnLayoutComponentViewModel viewModel,
  ) {
    styledNodeIds.add(node.id);
    return viewModel;
  }
}

class _CountingRecordingStyler extends ComponentStyler {
  final List<String> styledNodeIds = [];

  void reset() => styledNodeIds.clear();

  @override
  SingleColumnLayoutComponentViewModel styleComponent(
    Document document,
    DocumentNode node,
    SingleColumnLayoutComponentViewModel viewModel,
  ) {
    styledNodeIds.add(node.id);
    return viewModel;
  }
}

extension on DocumentPresenter {
  EdgeInsets paddingOf(String nodeId) =>
      viewModel.getComponentViewModelByNodeId(nodeId)!.padding.resolve(TextDirection.ltr);

  double topPaddingOf(String nodeId) => paddingOf(nodeId).top;

  double bottomPaddingOf(String nodeId) => paddingOf(nodeId).bottom;

  int ordinalOf(String nodeId) =>
      (viewModel.getComponentViewModelByNodeId(nodeId)! as OrderedListItemComponentViewModel).ordinalValue!;
}
