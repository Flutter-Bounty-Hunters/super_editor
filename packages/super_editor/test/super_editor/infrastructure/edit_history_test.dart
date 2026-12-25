import "package:clock/clock.dart";
import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_editor_test.dart";

void main() {
  group("EditHistory >", () {
    group("lifecycle and API >", () {
      test("history is disabled by default", () {
        final fixture = _createEditorFixture(isHistoryEnabled: false);

        expect(fixture.editor.isHistoryEnabled, isFalse);
        expect(fixture.editor.editHistory, isNull);
        expect(fixture.editor.canUndo, isFalse);
        expect(fixture.editor.canRedo, isFalse);

        fixture.editor.execute([InsertCharacterAtCaretRequest(character: "a")]);
        expect(fixture.editor.canUndo, isFalse);
        expect(fixture.editor.canRedo, isFalse);

        // Calling undo/redo/clearHistory when disabled is a safe no-op.
        fixture.editor
          ..undo()
          ..redo()
          ..clearHistory();
        expect(_paragraphText(fixture.document, "1"), "a");
      });

      test("enabling history creates a SnapshotEditHistory disposed with the Editor", () {
        final fixture = _createEditorFixture(isHistoryEnabled: true);
        final history = fixture.editor.editHistory;

        expect(history, isA<SnapshotEditHistory>());
        expect(fixture.editor.isHistoryEnabled, isTrue);

        fixture.editor.dispose();

        // Adding a listener to a disposed ChangeNotifier throws in debug mode
        // (FlutterError on Flutter <= 3.44, StateError on Flutter >= 3.50 via package:listen).
        expect(
          () => history!.addListener(() {}),
          throwsA(anyOf(isA<FlutterError>(), isA<StateError>())),
        );
      });

      test("injecting a custom EditHistory enables history without taking ownership on dispose", () {
        final customHistory = SnapshotEditHistory(
          maxHistoryLength: 10,
          groupingPolicy: neverMergePolicy,
        );
        final fixture = _createEditorFixture(
          isHistoryEnabled: false,
          history: customHistory,
        );

        expect(fixture.editor.isHistoryEnabled, isTrue);
        expect(fixture.editor.editHistory, same(customHistory));

        fixture.editor.execute([InsertCharacterAtCaretRequest(character: "x")]);
        expect(fixture.editor.canUndo, isTrue);

        fixture.editor.dispose();

        // Caller owns customHistory, so it must still be alive after Editor.dispose().
        void listener() {}
        customHistory
          ..addListener(listener)
          ..removeListener(listener)
          ..dispose();
      });

      test("notifies EditHistory listeners on edit, undo, redo, and clearHistory", () {
        final fixture = _createEditorFixture(
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
        );
        final history = fixture.editor.editHistory!;

        var notifications = 0;
        history.addListener(() {
          notifications += 1;
        });

        fixture.editor.execute([InsertCharacterAtCaretRequest(character: "a")]);
        expect(notifications, 1);
        expect(fixture.editor.canUndo, isTrue);
        expect(fixture.editor.canRedo, isFalse);
        expect(history.undoCount, 1);
        expect(history.redoCount, 0);

        fixture.editor.undo();
        expect(notifications, 2);
        expect(fixture.editor.canUndo, isFalse);
        expect(fixture.editor.canRedo, isTrue);
        expect(history.undoCount, 0);
        expect(history.redoCount, 1);

        fixture.editor.redo();
        expect(notifications, 3);
        expect(fixture.editor.canUndo, isTrue);
        expect(fixture.editor.canRedo, isFalse);
        expect(history.undoCount, 1);
        expect(history.redoCount, 0);

        fixture.editor.clearHistory();
        expect(notifications, 4);
        expect(fixture.editor.canUndo, isFalse);
        expect(fixture.editor.canRedo, isFalse);

        // Clearing an already empty history does not emit redundant notifications.
        fixture.editor.clearHistory();
        expect(notifications, 4);
      });

      test("clears redo stack when a new content edit occurs after undo", () {
        final fixture = _createEditorFixture(
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
        );

        fixture.editor
          ..execute([InsertCharacterAtCaretRequest(character: "a")])
          ..execute([InsertCharacterAtCaretRequest(character: "b")])
          ..undo();

        expect(_paragraphText(fixture.document, "1"), "a");
        expect(fixture.editor.canRedo, isTrue);

        fixture.editor.execute([InsertCharacterAtCaretRequest(character: "c")]);

        expect(_paragraphText(fixture.document, "1"), "ac");
        expect(fixture.editor.canRedo, isFalse);

        // Calling redo is now a no-op.
        fixture.editor.redo();
        expect(_paragraphText(fixture.document, "1"), "ac");
      });

      test("selection-only and composing-only edits do not create undo entries or wipe redo", () {
        final fixture = _createEditorFixture(
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
        );

        fixture.editor
          ..execute([InsertCharacterAtCaretRequest(character: "a")])
          ..execute([InsertCharacterAtCaretRequest(character: "b")])
          ..undo();

        expect(fixture.editor.canUndo, isTrue);
        expect(fixture.editor.canRedo, isTrue);
        expect(fixture.editor.editHistory!.undoCount, 1);
        expect(fixture.editor.editHistory!.redoCount, 1);

        // Move selection and update composing region.
        fixture.editor
          ..execute([
            const ChangeSelectionRequest(
              DocumentSelection.collapsed(
                position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
              ),
              SelectionChangeType.placeCaret,
              SelectionReason.userInteraction,
            ),
          ])
          ..execute([
            const ChangeComposingRegionRequest(
              DocumentRange(
                start: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
                end: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 1)),
              ),
            ),
          ]);

        // Redo stack and undo count are both preserved.
        expect(fixture.editor.editHistory!.undoCount, 1);
        expect(fixture.editor.editHistory!.redoCount, 1);
        expect(fixture.editor.canRedo, isTrue);

        fixture.editor.redo();
        expect(_paragraphText(fixture.document, "1"), "ab");
      });

      test("fizzled commands logging no events do not create history entries or wipe redo", () {
        final fixture = _createEditorFixture(
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
          addedRequestHandlers: [
            (editor, request) => request is _NoOpRequest ? const _NoOpCommand() : null,
          ],
        );

        fixture.editor
          ..execute([InsertCharacterAtCaretRequest(character: "a")])
          ..undo();

        expect(fixture.editor.canUndo, isFalse);
        expect(fixture.editor.canRedo, isTrue);

        fixture.editor.execute([const _NoOpRequest()]);

        expect(fixture.editor.canUndo, isFalse);
        expect(fixture.editor.canRedo, isTrue);
      });

      test("bounds undo stack to maxHistoryLength and evicts oldest entries", () {
        final fixture = _createEditorFixture(
          isHistoryEnabled: true,
          maxHistoryLength: 3,
          historyGroupingPolicy: neverMergePolicy,
        );

        for (final character in ["1", "2", "3", "4", "5"]) {
          fixture.editor.execute([InsertCharacterAtCaretRequest(character: character)]);
        }

        expect(_paragraphText(fixture.document, "1"), "12345");
        expect(fixture.editor.editHistory!.undoCount, 3);

        fixture.editor.undo();
        expect(_paragraphText(fixture.document, "1"), "1234");
        fixture.editor.undo();
        expect(_paragraphText(fixture.document, "1"), "123");
        fixture.editor.undo();
        expect(_paragraphText(fixture.document, "1"), "12");
        expect(fixture.editor.canUndo, isFalse);

        // Further undo is a no-op.
        fixture.editor.undo();
        expect(_paragraphText(fixture.document, "1"), "12");
      });

      test("asserts if undo or redo is called inside an open transaction", () {
        late final Editor undoEditor;
        final undoFixture = _createEditorFixture(
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
          addedRequestHandlers: [
            (e, request) => request is _InvokeUndoInsideCommandRequest //
                ? _InvokeUndoInsideCommand(undoEditor)
                : null,
          ],
        );
        undoEditor = undoFixture.editor..execute([InsertCharacterAtCaretRequest(character: "a")]);
        expect(
          () => undoEditor.execute([const _InvokeUndoInsideCommandRequest()]),
          throwsAssertionError,
        );

        late final Editor redoEditor;
        final redoFixture = _createEditorFixture(
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
          addedRequestHandlers: [
            (e, request) => request is _InvokeRedoInsideCommandRequest //
                ? _InvokeRedoInsideCommand(redoEditor)
                : null,
          ],
        );
        redoEditor = redoFixture.editor
          ..execute([InsertCharacterAtCaretRequest(character: "a")])
          ..undo();
        expect(
          () => redoEditor.execute([const _InvokeRedoInsideCommandRequest()]),
          throwsAssertionError,
        );
      });
    });

    group("snapshot diffing and edit events >", () {
      test("emits accurate document diff events and HistoryEditEvent on undo and redo", () {
        final fixture = _createEditorFixture(
          nodes: [
            ParagraphNode(id: "1", text: AttributedText("First")),
            ParagraphNode(id: "2", text: AttributedText("Second")),
          ],
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 5)),
          ),
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
        );

        final receivedEditorEvents = <List<EditEvent>>[];
        final receivedDocumentChanges = <List<DocumentChange>>[];
        fixture.editor.addListener(FunctionalEditListener(receivedEditorEvents.add));
        fixture.document.addListener((changeLog) {
          receivedDocumentChanges.add(List<DocumentChange>.from(changeLog.changes));
        });

        // Insert a third node and edit node "1" in a single transaction.
        fixture.editor.execute([
          InsertCharacterAtCaretRequest(character: "!"),
          InsertNodeAtIndexRequest(
            nodeIndex: 2,
            newNode: ParagraphNode(id: "3", text: AttributedText("Third")),
          ),
        ]);

        receivedEditorEvents.clear();
        receivedDocumentChanges.clear();

        // Undo should remove node "3" and change node "1", plus emit HistoryEditEvent.undo.
        fixture.editor.undo();

        expect(receivedEditorEvents, hasLength(1));
        final undoEvents = receivedEditorEvents.single;
        expect(
          undoEvents.whereType<HistoryEditEvent>().single.direction,
          HistoryDirection.undo,
        );
        final undoDocChanges = undoEvents.whereType<DocumentEdit>().map((e) => e.change).toList();
        expect(undoDocChanges.whereType<NodeRemovedEvent>().map((e) => e.nodeId), ["3"]);
        expect(undoDocChanges.whereType<NodeChangeEvent>().map((e) => e.nodeId), ["1"]);
        expect(undoDocChanges.whereType<NodeMovedEvent>(), isEmpty);

        expect(receivedDocumentChanges, hasLength(1));
        expect(receivedDocumentChanges.single.whereType<NodeRemovedEvent>().map((e) => e.nodeId), ["3"]);
        expect(receivedDocumentChanges.single.whereType<NodeChangeEvent>().map((e) => e.nodeId), ["1"]);

        receivedEditorEvents.clear();
        receivedDocumentChanges.clear();

        // Redo should insert node "3" and change node "1", plus emit HistoryEditEvent.redo.
        fixture.editor.redo();

        expect(receivedEditorEvents, hasLength(1));
        final redoEvents = receivedEditorEvents.single;
        expect(
          redoEvents.whereType<HistoryEditEvent>().single.direction,
          HistoryDirection.redo,
        );
        final redoDocChanges = redoEvents.whereType<DocumentEdit>().map((e) => e.change).toList();
        expect(redoDocChanges.whereType<NodeInsertedEvent>().map((e) => e.nodeId), ["3"]);
        expect(redoDocChanges.whereType<NodeChangeEvent>().map((e) => e.nodeId), ["1"]);
        expect(redoDocChanges.whereType<NodeMovedEvent>(), isEmpty);
      });

      test("emits NodeMovedEvent only when surviving nodes reorder, not on index shift from removal", () {
        final fixture = _createEditorFixture(
          nodes: [
            ParagraphNode(id: "a", text: AttributedText("A")),
            ParagraphNode(id: "b", text: AttributedText("B")),
            ParagraphNode(id: "c", text: AttributedText("C")),
          ],
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
          addedRequestHandlers: [
            (editor, request) => request is _MoveNodeRequest ? _MoveNodeCommand(request.nodeId, request.toIndex) : null,
          ],
        );

        final receivedEditorEvents = <List<EditEvent>>[];
        fixture.editor.addListener(FunctionalEditListener(receivedEditorEvents.add));

        // 1. Delete first node "a": nodes "b" and "c" shift indices, but did NOT reorder.
        fixture.editor.execute([DeleteNodeRequest(nodeId: "a")]);
        receivedEditorEvents.clear();

        fixture.editor.undo();
        final undoDeleteDocChanges =
            receivedEditorEvents.single.whereType<DocumentEdit>().map((e) => e.change).toList();
        expect(undoDeleteDocChanges.whereType<NodeInsertedEvent>().map((e) => e.nodeId), ["a"]);
        expect(undoDeleteDocChanges.whereType<NodeMovedEvent>(), isEmpty);

        // 2. Reorder node "c" to index 0: relative order actually changes.
        fixture.editor.execute([const _MoveNodeRequest("c", 0)]);
        expect([for (final n in fixture.document) n.id], ["c", "a", "b"]);
        receivedEditorEvents.clear();

        fixture.editor.undo();
        expect([for (final n in fixture.document) n.id], ["a", "b", "c"]);
        final undoMoveDocChanges = receivedEditorEvents.single.whereType<DocumentEdit>().map((e) => e.change).toList();
        expect(undoMoveDocChanges.whereType<NodeMovedEvent>(), isNotEmpty);
      });

      test("restores composer selection, composing region, and styles while preserving interaction mode", () async {
        final fixture = _createEditorFixture(
          nodes: [ParagraphNode(id: "1", text: AttributedText("Hello"))],
          initialSelection: null,
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
          addedRequestHandlers: [
            (editor, request) => request is _AddComposerStyleRequest ? _AddComposerStyleCommand(request.style) : null,
          ],
        );

        final selectionStreamEvents = <DocumentSelectionChange>[];
        final subscription = fixture.composer.selectionChanges.listen(selectionStreamEvents.add);
        addTearDown(subscription.cancel);

        // Perform an edit that sets selection, composing region, and preferences.
        fixture.editor.execute([
          const ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 5)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
          InsertCharacterAtCaretRequest(character: "!"),
          const ChangeComposingRegionRequest(
            DocumentRange(
              start: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 5)),
              end: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 6)),
            ),
          ),
          const _AddComposerStyleRequest(boldAttribution),
        ]);

        // Enter interaction mode AFTER the edit (e.g., user holds Cmd).
        fixture.editor.execute([const ChangeInteractionModeRequest(isInteractionModeDesired: true)]);
        await pumpEventQueue();
        selectionStreamEvents.clear();

        // Undo restores selection back to null, clears composing region and styles,
        // emits exactly one selectionChanges event, and preserves isInInteractionMode.
        fixture.editor.undo();
        await pumpEventQueue();

        expect(_paragraphText(fixture.document, "1"), "Hello");
        expect(fixture.composer.selection, isNull);
        expect(fixture.composer.composingRegion.value, isNull);
        expect(fixture.composer.preferences.currentAttributions, isEmpty);
        expect(fixture.composer.isInInteractionMode.value, isTrue);
        expect(selectionStreamEvents, hasLength(1));
        expect(selectionStreamEvents.single.selection, isNull);

        selectionStreamEvents.clear();

        // Redo restores selection, composing region, and bold preference,
        // and still preserves isInInteractionMode.
        fixture.editor.redo();
        await pumpEventQueue();

        expect(_paragraphText(fixture.document, "1"), "Hello!");
        expect(
          fixture.composer.selection,
          const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 6)),
          ),
        );
        expect(
          fixture.composer.composingRegion.value,
          const DocumentRange(
            start: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 5)),
            end: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 6)),
          ),
        );
        expect(fixture.composer.preferences.currentAttributions, {boldAttribution});
        expect(fixture.composer.isInInteractionMode.value, isTrue);
        expect(selectionStreamEvents, hasLength(1));
      });

      test("AttachmentListNode isolates its attachments list from external mutation in snapshots", () {
        final backingList = <Object>["a", "b"];
        final attachmentNode = AttachmentListNode(id: "attachments", attachments: backingList);

        // Mutating the caller's list must not mutate the node's stored list.
        backingList.add("c");
        expect(attachmentNode.attachments, ["a", "b"]);
        expect(() => attachmentNode.attachments.add("d"), throwsUnsupportedError);
      });
    });

    group("reactions >", () {
      test("modifyContent is undone together with primary edit while react is undone independently and redone cleanly",
          () {
        final fixture = _createEditorFixture(
          nodes: [ParagraphNode(id: "1", text: AttributedText(""))],
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
          ),
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
          addedReactions: [
            _TestModifyContentAndReactReaction(),
          ],
        );

        // Typing "x" triggers modifyContent (appends "M") and react (appends "R").
        fixture.editor.execute([InsertCharacterAtCaretRequest(character: "x")]);
        expect(_paragraphText(fixture.document, "1"), "xMR");
        expect(fixture.editor.editHistory!.undoCount, 2);

        // First undo reverts only the react() step.
        fixture.editor.undo();
        expect(_paragraphText(fixture.document, "1"), "xM");

        // Second undo reverts the primary edit + modifyContent() together.
        fixture.editor.undo();
        expect(_paragraphText(fixture.document, "1"), "");

        // Redo restores primary + modifyContent, then react cleanly.
        fixture.editor.redo();
        expect(_paragraphText(fixture.document, "1"), "xM");
        fixture.editor.redo();
        expect(_paragraphText(fixture.document, "1"), "xMR");
      });

      test("LinkifyReaction undoes linkification first and redoes back to linkified URL cleanly", () {
        final fixture = _createEditorFixture(
          nodes: [ParagraphNode(id: "1", text: AttributedText("https://example.com"))],
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 19)),
          ),
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
        );

        // Typing a space after a URL triggers LinkifyReaction.react().
        fixture.editor.execute([InsertCharacterAtCaretRequest(character: " ")]);

        final linkedNode = fixture.document.getNodeById("1")! as ParagraphNode;
        expect(linkedNode.text.toPlainText(), "https://example.com ");
        expect(
          linkedNode.text.getAllAttributionsAt(0).whereType<LinkAttribution>(),
          isNotEmpty,
        );

        // First undo removes the link attribution while keeping the typed space.
        fixture.editor.undo();
        final unlinkedNode = fixture.document.getNodeById("1")! as ParagraphNode;
        expect(unlinkedNode.text.toPlainText(), "https://example.com ");
        expect(
          unlinkedNode.text.getAllAttributionsAt(0).whereType<LinkAttribution>(),
          isEmpty,
        );

        // Second undo removes the space.
        fixture.editor.undo();
        expect(_paragraphText(fixture.document, "1"), "https://example.com");

        // Redo restores the space (unlinked), then restores the link attribution.
        fixture.editor.redo();
        final redoneSpaceNode = fixture.document.getNodeById("1")! as ParagraphNode;
        expect(redoneSpaceNode.text.toPlainText(), "https://example.com ");
        expect(
          redoneSpaceNode.text.getAllAttributionsAt(0).whereType<LinkAttribution>(),
          isEmpty,
        );

        fixture.editor.redo();
        final redoneLinkedNode = fixture.document.getNodeById("1")! as ParagraphNode;
        expect(redoneLinkedNode.text.toPlainText(), "https://example.com ");
        expect(
          redoneLinkedNode.text.getAllAttributionsAt(0).whereType<LinkAttribution>(),
          isNotEmpty,
        );
      });
    });

    group("MergeRapidTextInputPolicy >", () {
      test("merges rapid contiguous insertions in the same node and separates edits after the threshold", () {
        final fixture = _createEditorFixture(
          isHistoryEnabled: true,
          historyGroupingPolicy: const MergeRapidTextInputPolicy(Duration(milliseconds: 500)),
        );

        withClock(Clock(() => DateTime(2025, 1, 1, 12, 0, 0, 0)), () {
          fixture.editor.execute([InsertCharacterAtCaretRequest(character: "H")]);
        });
        withClock(Clock(() => DateTime(2025, 1, 1, 12, 0, 0, 200)), () {
          fixture.editor.execute([InsertCharacterAtCaretRequest(character: "i")]);
        });
        // Beyond 500ms threshold.
        withClock(Clock(() => DateTime(2025, 1, 1, 12, 0, 1, 0)), () {
          fixture.editor.execute([InsertCharacterAtCaretRequest(character: "!")]);
        });

        expect(_paragraphText(fixture.document, "1"), "Hi!");
        expect(fixture.editor.editHistory!.undoCount, 2);

        fixture.editor.undo();
        expect(_paragraphText(fixture.document, "1"), "Hi");

        fixture.editor.undo();
        expect(_paragraphText(fixture.document, "1"), "");
      });

      test("does not merge rapid insertions at non-contiguous offsets or in different nodes", () {
        final fixture = _createEditorFixture(
          nodes: [
            ParagraphNode(id: "1", text: AttributedText("abcd")),
            ParagraphNode(id: "2", text: AttributedText("efgh")),
          ],
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
          ),
          isHistoryEnabled: true,
          historyGroupingPolicy: const MergeRapidTextInputPolicy(Duration(milliseconds: 500)),
        );

        withClock(Clock(() => DateTime(2025, 1, 1, 12, 0, 0, 0)), () {
          fixture.editor.execute([
            const InsertPlainTextAtCaretRequest("X"),
          ]);
        });
        // Non-contiguous insertion in same node (offset 4 instead of 1).
        withClock(Clock(() => DateTime(2025, 1, 1, 12, 0, 0, 100)), () {
          fixture.editor.execute([
            InsertTextRequest(
              documentPosition: const DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 4)),
              textToInsert: "Y",
              attributions: const {},
            ),
          ]);
        });
        // Insertion in a different node.
        withClock(Clock(() => DateTime(2025, 1, 1, 12, 0, 0, 200)), () {
          fixture.editor.execute([
            InsertTextRequest(
              documentPosition: const DocumentPosition(nodeId: "2", nodePosition: TextNodePosition(offset: 0)),
              textToInsert: "Z",
              attributions: const {},
            ),
          ]);
        });

        expect(fixture.editor.editHistory!.undoCount, 3);
      });

      test("merges rapid contiguous backspace deletions and forward deletions", () {
        final fixture = _createEditorFixture(
          nodes: [ParagraphNode(id: "1", text: AttributedText("abcdef"))],
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 3)),
          ),
          isHistoryEnabled: true,
          historyGroupingPolicy: const MergeRapidTextInputPolicy(Duration(milliseconds: 500)),
        );

        // Two rapid backspaces: deletes "c" then "b".
        withClock(Clock(() => DateTime(2025, 1, 1, 12, 0, 0, 0)), () {
          fixture.editor.execute([const DeleteUpstreamCharacterRequest()]);
        });
        withClock(Clock(() => DateTime(2025, 1, 1, 12, 0, 0, 100)), () {
          fixture.editor.execute([const DeleteUpstreamCharacterRequest()]);
        });
        expect(_paragraphText(fixture.document, "1"), "adef");
        expect(fixture.editor.editHistory!.undoCount, 1);

        // Wait past threshold, then do two rapid forward deletes: deletes "d" then "e".
        withClock(Clock(() => DateTime(2025, 1, 1, 12, 0, 2, 0)), () {
          fixture.editor.execute([const DeleteDownstreamCharacterRequest()]);
        });
        withClock(Clock(() => DateTime(2025, 1, 1, 12, 0, 2, 100)), () {
          fixture.editor.execute([const DeleteDownstreamCharacterRequest()]);
        });
        expect(_paragraphText(fixture.document, "1"), "af");
        expect(fixture.editor.editHistory!.undoCount, 2);

        // Undo reverts both forward deletes together.
        fixture.editor.undo();
        expect(_paragraphText(fixture.document, "1"), "adef");

        // Second undo reverts both backspaces together.
        fixture.editor.undo();
        expect(_paragraphText(fixture.document, "1"), "abcdef");
      });

      test("does not merge an insertion with a deletion outside active IME composing", () {
        final fixture = _createEditorFixture(
          nodes: [ParagraphNode(id: "1", text: AttributedText("ab"))],
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 2)),
          ),
          isHistoryEnabled: true,
          historyGroupingPolicy: const MergeRapidTextInputPolicy(Duration(milliseconds: 500)),
        );

        withClock(Clock(() => DateTime(2025, 1, 1, 12, 0, 0, 0)), () {
          fixture.editor.execute([InsertCharacterAtCaretRequest(character: "c")]);
        });
        withClock(Clock(() => DateTime(2025, 1, 1, 12, 0, 0, 100)), () {
          fixture.editor.execute([const DeleteUpstreamCharacterRequest()]);
        });

        expect(fixture.editor.editHistory!.undoCount, 2);
      });

      test("merges IME composing replacement updates into a single undo entry", () {
        final fixture = _createEditorFixture(
          nodes: [ParagraphNode(id: "1", text: AttributedText(""))],
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
          ),
          isHistoryEnabled: true,
          historyGroupingPolicy: const MergeRapidTextInputPolicy(Duration(milliseconds: 500)),
        );

        // Step 1: start composing "n" with active composing region [0, 1].
        withClock(Clock(() => DateTime(2025, 1, 1, 12, 0, 0, 0)), () {
          fixture.editor.execute([
            InsertTextRequest(
              documentPosition: const DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
              textToInsert: "n",
              attributions: const {},
            ),
            const ChangeComposingRegionRequest(
              DocumentRange(
                start: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
                end: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 1)),
              ),
            ),
          ]);
        });

        // Step 2: IME replaces composing region "n" -> "に" and clears composing region.
        withClock(Clock(() => DateTime(2025, 1, 1, 12, 0, 0, 150)), () {
          fixture.editor.execute([
            DeleteContentRequest(
              documentRange: const DocumentRange(
                start: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
                end: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 1)),
              ),
            ),
            InsertTextRequest(
              documentPosition: const DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
              textToInsert: "に",
              attributions: const {},
            ),
            const ClearComposingRegionRequest(),
          ]);
        });

        expect(_paragraphText(fixture.document, "1"), "に");
        expect(fixture.editor.editHistory!.undoCount, 1);

        fixture.editor.undo();
        expect(_paragraphText(fixture.document, "1"), "");
      });
    });

    group("derived caches on undo and redo >", () {
      test("PatternTagPlugin updates tagIndex on undo and redo", () {
        final fixture = _createEditorFixture(
          nodes: [ParagraphNode(id: "1", text: AttributedText(""))],
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
          ),
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
        );
        final plugin = PatternTagPlugin()..attach(fixture.editor);
        addTearDown(() {
          plugin
            ..detach(fixture.editor)
            ..dispose();
        });

        var tagIndexNotifications = 0;
        plugin.tagIndex.addListener(() {
          tagIndexNotifications += 1;
        });

        fixture.editor.execute([const InsertPlainTextAtCaretRequest("Hello #flutter")]);
        expect(plugin.tagIndex.getAllTags().map((t) => t.tag.raw), contains("#flutter"));

        tagIndexNotifications = 0;
        fixture.editor.undo();
        expect(plugin.tagIndex.getAllTags(), isEmpty);
        expect(tagIndexNotifications, 1);

        tagIndexNotifications = 0;
        fixture.editor.redo();
        expect(plugin.tagIndex.getAllTags().map((t) => t.tag.raw), contains("#flutter"));
        expect(tagIndexNotifications, 1);
      });

      test("StableTagPlugin updates committed tags and composing tag on undo and redo", () {
        final fixture = _createEditorFixture(
          nodes: [ParagraphNode(id: "1", text: AttributedText(""))],
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
          ),
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
        );
        final plugin = StableTagPlugin()..attach(fixture.editor);
        addTearDown(() {
          plugin
            ..detach(fixture.editor)
            ..dispose();
        });

        // Type "@alice" to start composing a stable tag.
        fixture.editor.execute([const InsertPlainTextAtCaretRequest("@alice")]);
        expect(plugin.tagIndex.composingStableTag.value?.token, "alice");

        // Commit the stable tag.
        fixture.editor.execute([
          FillInComposingStableTagRequest("alice", userTagRule),
        ]);
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(plugin.tagIndex.getAllCommittedTags().map((t) => t.tag.raw), contains("@alice"));

        // Undo reverts back to composing "@alice".
        fixture.editor.undo();
        expect(plugin.tagIndex.getAllCommittedTags(), isEmpty);
        expect(plugin.tagIndex.composingStableTag.value?.token, "alice");

        // Undo again removes "@alice" completely.
        fixture.editor.undo();
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(plugin.tagIndex.getAllCommittedTags(), isEmpty);

        // Redo twice restores the committed tag.
        fixture.editor
          ..redo()
          ..redo();
        expect(plugin.tagIndex.composingStableTag.value, isNull);
        expect(plugin.tagIndex.getAllCommittedTags().map((t) => t.tag.raw), contains("@alice"));
      });

      test("ActionTagsPlugin recomputes composingActionTag on undo and redo", () {
        final fixture = _createEditorFixture(
          nodes: [ParagraphNode(id: "1", text: AttributedText(""))],
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
          ),
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
        );
        final plugin = ActionTagsPlugin()..attach(fixture.editor);
        addTearDown(() {
          plugin
            ..detach(fixture.editor)
            ..dispose();
        });

        fixture.editor.execute([const InsertPlainTextAtCaretRequest("/bold")]);
        expect(plugin.composingActionTag.value?.tag.token, "bold");

        fixture.editor.undo();
        expect(plugin.composingActionTag.value, isNull);

        fixture.editor.redo();
        expect(plugin.composingActionTag.value?.tag.token, "bold");
      });

      test("DocumentImeInputClient resyncs IME even when undo changes text without changing selection", () {
        final fixture = _createEditorFixture(
          nodes: [ParagraphNode(id: "1", text: AttributedText("cat"))],
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 3)),
          ),
          isHistoryEnabled: true,
          historyGroupingPolicy: neverMergePolicy,
        );
        final commonOps = CommonEditorOperations(
          editor: fixture.editor,
          document: fixture.document,
          composer: fixture.composer,
          documentLayoutResolver: FakeDocumentLayout.new,
        );
        final deltaEditor = TextDeltasDocumentEditor(
          editor: fixture.editor,
          document: fixture.document,
          documentLayoutResolver: FakeDocumentLayout.new,
          selection: fixture.composer.selectionNotifier,
          composerPreferences: fixture.composer.preferences,
          composingRegion: fixture.composer.composingRegion,
          commonOps: commonOps,
          onPerformAction: (_) {},
        );

        final fakeConnection = _FakeTextInputConnection();
        final imeClient = DocumentImeInputClient(
          selection: fixture.composer.selectionNotifier,
          composingRegion: fixture.composer.composingRegion,
          textDeltasDocumentEditor: deltaEditor,
          imeConnection: ValueNotifier<TextInputConnection?>(fakeConnection),
          onPerformSelector: (_) {},
          onImeConnectionClosed: () {},
        );
        addTearDown(imeClient.dispose);

        final initialImeValue = fakeConnection.editingStates.last;
        expect(initialImeValue.text, contains("cat"));

        // Replace "cat" with equal-length "dog" via an IME replacement delta so both the
        // document and the platform IME state hold "dog" while keeping the caret at offset 3.
        imeClient.updateEditingValueWithDeltas([
          TextEditingDeltaReplacement(
            oldText: initialImeValue.text,
            replacementText: "dog",
            replacedRange: TextRange(
              start: initialImeValue.text.length - 3,
              end: initialImeValue.text.length,
            ),
            selection: initialImeValue.selection,
            composing: TextRange.empty,
          ),
        ]);
        expect(_paragraphText(fixture.document, "1"), "dog");
        expect(
          fixture.composer.selection,
          const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 3)),
          ),
        );

        fakeConnection.editingStates.clear();

        // Undo restores "cat" while keeping selection at offset 3 (unchanged selection).
        fixture.editor.undo();

        expect(_paragraphText(fixture.document, "1"), "cat");
        expect(
          fixture.composer.selection,
          const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 3)),
          ),
        );
        expect(fakeConnection.editingStates, isNotEmpty);
        expect(fakeConnection.editingStates.last.text, contains("cat"));
      });
    });
  });
}

({MutableDocument document, MutableDocumentComposer composer, Editor editor}) _createEditorFixture({
  List<DocumentNode>? nodes,
  DocumentSelection? initialSelection = const DocumentSelection.collapsed(
    position: DocumentPosition(nodeId: "1", nodePosition: TextNodePosition(offset: 0)),
  ),
  bool isHistoryEnabled = false,
  int maxHistoryLength = Editor.defaultMaxHistoryLength,
  HistoryGroupingPolicy historyGroupingPolicy = defaultMergePolicy,
  EditHistory? history,
  List<EditRequestHandler> addedRequestHandlers = const [],
  List<EditReaction> addedReactions = const [],
}) {
  final document = MutableDocument(
    nodes: nodes ?? [ParagraphNode(id: "1", text: AttributedText(""))],
  );
  final composer = MutableDocumentComposer(initialSelection: initialSelection);
  final editor = createDefaultDocumentEditor(
    document: document,
    composer: composer,
    isHistoryEnabled: isHistoryEnabled,
    maxHistoryLength: maxHistoryLength,
    historyGroupingPolicy: historyGroupingPolicy,
    history: history,
  )
    ..requestHandlers.insertAll(0, addedRequestHandlers)
    ..reactionPipeline.insertAll(0, addedReactions);

  return (document: document, composer: composer, editor: editor);
}

String _paragraphText(Document document, String nodeId) {
  return (document.getNodeById(nodeId)! as ParagraphNode).text.toPlainText();
}

class _NoOpRequest implements EditRequest {
  const _NoOpRequest();
}

class _NoOpCommand extends EditCommand {
  const _NoOpCommand();

  @override
  void execute(EditContext context, CommandExecutor executor) {
    // Intentionally logs no changes.
  }
}

class _AddComposerStyleRequest implements EditRequest {
  const _AddComposerStyleRequest(this.style);

  final Attribution style;
}

class _AddComposerStyleCommand extends EditCommand {
  const _AddComposerStyleCommand(this.style);

  final Attribution style;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    context.find<MutableDocumentComposer>(Editor.composerKey).preferences.addStyle(style);
  }
}

class _InvokeUndoInsideCommandRequest implements EditRequest {
  const _InvokeUndoInsideCommandRequest();
}

class _InvokeUndoInsideCommand extends EditCommand {
  const _InvokeUndoInsideCommand(this._editor);

  final Editor _editor;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    _editor.undo();
  }
}

class _InvokeRedoInsideCommandRequest implements EditRequest {
  const _InvokeRedoInsideCommandRequest();
}

class _InvokeRedoInsideCommand extends EditCommand {
  const _InvokeRedoInsideCommand(this._editor);

  final Editor _editor;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    _editor.redo();
  }
}

class _MoveNodeRequest implements EditRequest {
  const _MoveNodeRequest(this.nodeId, this.toIndex);

  final String nodeId;
  final int toIndex;
}

class _MoveNodeCommand extends EditCommand {
  const _MoveNodeCommand(this.nodeId, this.toIndex);

  final String nodeId;
  final int toIndex;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final document = context.document;
    final fromIndex = document.getNodeIndexById(nodeId);
    document.moveNode(nodeId: nodeId, targetIndex: toIndex);
    executor.logChanges([
      DocumentEdit(NodeMovedEvent(nodeId: nodeId, from: fromIndex, to: toIndex)),
    ]);
  }
}

class _TestModifyContentAndReactReaction extends EditReaction {
  @override
  void modifyContent(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final insertedX = changeList.whereType<DocumentEdit>().any(
          (edit) => edit.change is TextInsertionEvent && (edit.change as TextInsertionEvent).text.toPlainText() == "x",
        );
    if (!insertedX) {
      return;
    }

    requestDispatcher.execute([
      InsertCharacterAtCaretRequest(character: "M"),
    ]);
  }

  @override
  void react(EditContext editorContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final insertedM = changeList.whereType<DocumentEdit>().any(
          (edit) => edit.change is TextInsertionEvent && (edit.change as TextInsertionEvent).text.toPlainText() == "M",
        );
    if (!insertedM) {
      return;
    }

    requestDispatcher.execute([
      InsertCharacterAtCaretRequest(character: "R"),
    ]);
  }
}

class _FakeTextInputConnection extends Fake implements TextInputConnection {
  final editingStates = <TextEditingValue>[];

  @override
  bool get attached => true;

  @override
  void setEditingState(TextEditingValue value) {
    editingStates.add(value);
  }
}
