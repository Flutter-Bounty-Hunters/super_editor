import "package:flutter/services.dart";
import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_robots/flutter_test_robots.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor/super_editor_test.dart";

void main() {
  group("IME input > EditableDocumentNode >", () {
    group("guard rails for non-text-accepting nodes >", () {
      test("AttachmentListNode rejects IME text insertion without mutating document or selection", () {
        final attachmentNode = AttachmentListNode(
          id: "1",
          attachments: const ["a", "b"],
        );
        final document = MutableDocument(nodes: [attachmentNode]);
        const initialSelection = DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "1",
            nodePosition: AttachmentListNodePosition(1),
          ),
        );
        final composer = MutableDocumentComposer(initialSelection: initialSelection);
        final editor = createDefaultDocumentEditor(
          document: document,
          composer: composer,
          isHistoryEnabled: true,
        );
        final commonOps = CommonEditorOperations(
          editor: editor,
          document: document,
          composer: composer,
          documentLayoutResolver: FakeDocumentLayout.new,
        );
        final deltaEditor = TextDeltasDocumentEditor(
          editor: editor,
          document: document,
          documentLayoutResolver: FakeDocumentLayout.new,
          selection: composer.selectionNotifier,
          composerPreferences: composer.preferences,
          composingRegion: composer.composingRegion,
          commonOps: commonOps,
          onPerformAction: (_) {},
        );

        // DocumentImeSerializer prepends ". " (2 chars) before AttachmentListNode's "~~".
        // Attempt an insertion at node offset 0 (IME offset 2, different from caret at offset 1)
        // to ensure both document immutability AND selection restoration.
        final imeText = DocumentImeSerializer(document, composer.selection!, null).imeText;
        deltaEditor.applyDeltas([
          TextEditingDeltaInsertion(
            oldText: imeText,
            textInserted: "x",
            insertionOffset: 2,
            selection: const TextSelection.collapsed(offset: 3),
            composing: TextRange.empty,
          ),
        ]);

        expect(document.nodeCount, 1);
        expect(document.first, attachmentNode);
        expect(composer.selection, initialSelection);
        expect(editor.history.expand((t) => t.changes).whereType<DocumentEdit>(), isEmpty);
      });

      testWidgetsOnAllPlatforms("AttachmentListNode ignores typed IME text end-to-end without mutating document",
          (tester) async {
        final document = MutableDocument(nodes: [
          AttachmentListNode(id: "1", attachments: const ["a", "b"]),
        ]);

        final context = await tester
            .createDocument()
            .withCustomContent(document)
            .withInputSource(TextInputSource.ime)
            .withAddedComponents([
              AttachmentListComponentBuilder((_, _, _) => const SizedBox(width: 40, height: 40)),
            ])
            .pump();

        await tester.placeCaretInComponent("1", const AttachmentListNodePosition(1));
        final selectionBefore = context.composer.selection;

        await tester.typeImeText("hello");

        expect(document.nodeCount, 1);
        expect((document.first as AttachmentListNode).attachments, const ["a", "b"]);
        expect(context.composer.selection, selectionBefore);
      });

      test("plain non-EditableDocumentNode with custom NodePosition rejects IME text insertion and restores selection",
          () {
        final customNode = _ReadOnlyCustomNode(id: "1");
        final document = MutableDocument(nodes: [customNode]);
        const initialSelection = DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "1",
            nodePosition: _ReadOnlyCustomPosition(1),
          ),
        );
        final composer = MutableDocumentComposer(initialSelection: initialSelection);
        final editor = createDefaultDocumentEditor(document: document, composer: composer);
        final commonOps = CommonEditorOperations(
          editor: editor,
          document: document,
          composer: composer,
          documentLayoutResolver: FakeDocumentLayout.new,
        );
        TextDeltasDocumentEditor(
          editor: editor,
          document: document,
          documentLayoutResolver: FakeDocumentLayout.new,
          selection: composer.selectionNotifier,
          composerPreferences: composer.preferences,
          composingRegion: composer.composingRegion,
          commonOps: commonOps,
          onPerformAction: (_) {},
        ).insert(
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: _ReadOnlyCustomPosition(0),
            ),
          ),
          "x",
        );

        expect(document.nodeCount, 1);
        expect(document.first, customNode);
        expect(composer.selection, initialSelection);
      });

      test("UpstreamDownstreamNodePosition on a BlockNode still inserts a new paragraph before text", () {
        final document = MutableDocument(nodes: [
          HorizontalRuleNode(id: "1"),
        ]);
        final composer = MutableDocumentComposer(
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: UpstreamDownstreamNodePosition.downstream(),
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
        final deltaEditor = TextDeltasDocumentEditor(
          editor: editor,
          document: document,
          documentLayoutResolver: FakeDocumentLayout.new,
          selection: composer.selectionNotifier,
          composerPreferences: composer.preferences,
          composingRegion: composer.composingRegion,
          commonOps: commonOps,
          onPerformAction: (_) {},
        );

        // Serialized as ". ~" (placeholder 2 chars + "~"). Downstream position is offset 3.
        final imeText = DocumentImeSerializer(document, composer.selection!, null).imeText;
        deltaEditor.applyDeltas([
          TextEditingDeltaInsertion(
            oldText: imeText,
            textInserted: "A",
            insertionOffset: 3,
            selection: const TextSelection.collapsed(offset: 4),
            composing: TextRange.empty,
          ),
        ]);

        expect(document.nodeCount, 2);
        expect(document.getNodeAt(0), isA<HorizontalRuleNode>());
        expect((document.getNodeAt(1)! as ParagraphNode).text.toPlainText(), "A");
      });

      test("TextNode still applies composer attributions on IME insertion", () {
        final document = MutableDocument(nodes: [
          ParagraphNode(id: "1", text: AttributedText("Hi")),
        ]);
        final composer = MutableDocumentComposer(
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "1",
              nodePosition: TextNodePosition(offset: 2),
            ),
          ),
        );
        composer.preferences.addStyle(boldAttribution);

        final editor = createDefaultDocumentEditor(document: document, composer: composer);
        final commonOps = CommonEditorOperations(
          editor: editor,
          document: document,
          composer: composer,
          documentLayoutResolver: FakeDocumentLayout.new,
        );
        final deltaEditor = TextDeltasDocumentEditor(
          editor: editor,
          document: document,
          documentLayoutResolver: FakeDocumentLayout.new,
          selection: composer.selectionNotifier,
          composerPreferences: composer.preferences,
          composingRegion: composer.composingRegion,
          commonOps: commonOps,
          onPerformAction: (_) {},
        );

        // Serialized as ". Hi" (length 4). Caret at end is IME offset 4.
        final imeText = DocumentImeSerializer(document, composer.selection!, null).imeText;
        deltaEditor.applyDeltas([
          TextEditingDeltaInsertion(
            oldText: imeText,
            textInserted: "!",
            insertionOffset: 4,
            selection: const TextSelection.collapsed(offset: 5),
            composing: TextRange.empty,
          ),
        ]);

        final paragraph = document.first as ParagraphNode;
        expect(paragraph.text.toPlainText(), "Hi!");
        expect(paragraph.text.hasAttributionAt(2, attribution: boldAttribution), isTrue);
      });

      test("EditableDocumentNode with canInsertTextAt==true but no handler fails safely and restores selection", () {
        final node = _TwoCellNode(id: "grid", left: "One", right: "Two");
        final document = MutableDocument(nodes: [node]);
        const initialSelection = DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "grid",
            nodePosition: _TwoCellPosition(cellIndex: 1, offset: 3),
          ),
        );
        final composer = MutableDocumentComposer(initialSelection: initialSelection);
        // Default editor has no _twoCellInsertRequestHandler registered.
        final editor = createDefaultDocumentEditor(document: document, composer: composer);
        final commonOps = CommonEditorOperations(
          editor: editor,
          document: document,
          composer: composer,
          documentLayoutResolver: FakeDocumentLayout.new,
        );

        // Try inserting in cell 0 (IME offset 3) while caret is in cell 1.
        TextDeltasDocumentEditor(
          editor: editor,
          document: document,
          documentLayoutResolver: FakeDocumentLayout.new,
          selection: composer.selectionNotifier,
          composerPreferences: composer.preferences,
          composingRegion: composer.composingRegion,
          commonOps: commonOps,
          onPerformAction: (_) {},
        ).applyDeltas([
          TextEditingDeltaInsertion(
            oldText: DocumentImeSerializer(document, composer.selection!, null).imeText,
            textInserted: "X",
            insertionOffset: 3,
            selection: const TextSelection.collapsed(offset: 4),
            composing: TextRange.empty,
          ),
        ]);

        expect(document.first, node);
        expect(composer.selection, initialSelection);
      });

      test("EditableDocumentNode can selectively disallow text insertion at specific positions", () {
        final node = _TwoCellNode(
          id: "grid",
          left: "Locked",
          right: "Open",
          editableCellIndices: const {1},
        );
        final document = MutableDocument(nodes: [node]);
        final composer = MutableDocumentComposer(
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "grid",
              nodePosition: _TwoCellPosition(cellIndex: 0, offset: 6),
            ),
          ),
        );
        final editor = Editor(
          editables: {
            Editor.documentKey: document,
            Editor.composerKey: composer,
          },
          requestHandlers: [
            _twoCellInsertRequestHandler,
            ...defaultRequestHandlers,
          ],
          isHistoryEnabled: true,
        );
        final commonOps = CommonEditorOperations(
          editor: editor,
          document: document,
          composer: composer,
          documentLayoutResolver: FakeDocumentLayout.new,
        );
        final deltaEditor = TextDeltasDocumentEditor(
          editor: editor,
          document: document,
          documentLayoutResolver: FakeDocumentLayout.new,
          selection: composer.selectionNotifier,
          composerPreferences: composer.preferences,
          composingRegion: composer.composingRegion,
          commonOps: commonOps,
          onPerformAction: (_) {},
        );

        // Cell 0 is locked: IME offset 8 (". Locked" -> len 8).
        final lockedImeText = DocumentImeSerializer(document, composer.selection!, null).imeText;
        deltaEditor.applyDeltas([
          TextEditingDeltaInsertion(
            oldText: lockedImeText,
            textInserted: "!",
            insertionOffset: 8,
            selection: const TextSelection.collapsed(offset: 9),
            composing: TextRange.empty,
          ),
        ]);
        expect((document.first as _TwoCellNode).left, "Locked");
        expect(editor.history.expand((t) => t.changes).whereType<DocumentEdit>(), isEmpty);

        // Cell 1 is editable: IME offset 13 (". Locked\uFFFCOpen" -> len 13).
        deltaEditor.applyDeltas([
          TextEditingDeltaInsertion(
            oldText: DocumentImeSerializer(document, composer.selection!, null).imeText,
            textInserted: "!",
            insertionOffset: 13,
            selection: const TextSelection.collapsed(offset: 14),
            composing: TextRange.empty,
          ),
        ]);
        expect((document.first as _TwoCellNode).right, "Open!");
      });
    });

    group("custom EditableDocumentNode with text-insertion handler >", () {
      test("inserts, replaces, and deletes text via IME deltas across multiple cells", () {
        final document = MutableDocument(nodes: [
          _TwoCellNode(id: "grid", left: "One", right: "Two"),
        ]);
        final composer = MutableDocumentComposer(
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "grid",
              nodePosition: _TwoCellPosition(cellIndex: 1, offset: 3),
            ),
          ),
        );
        final editor = Editor(
          editables: {
            Editor.documentKey: document,
            Editor.composerKey: composer,
          },
          requestHandlers: [
            _twoCellInsertRequestHandler,
            ...defaultRequestHandlers,
          ],
          isHistoryEnabled: true,
        );
        final commonOps = CommonEditorOperations(
          editor: editor,
          document: document,
          composer: composer,
          documentLayoutResolver: FakeDocumentLayout.new,
        );
        final deltaEditor = TextDeltasDocumentEditor(
          editor: editor,
          document: document,
          documentLayoutResolver: FakeDocumentLayout.new,
          selection: composer.selectionNotifier,
          composerPreferences: composer.preferences,
          composingRegion: composer.composingRegion,
          commonOps: commonOps,
          onPerformAction: (_) {},
        );

        // Serialization with ". " placeholder: ". One\uFFFCTwo" (length 9).
        // Caret at cell 1 offset 3 -> IME offset 9.
        final initialImeText = DocumentImeSerializer(document, composer.selection!, null).imeText;
        deltaEditor.applyDeltas([
          TextEditingDeltaInsertion(
            oldText: initialImeText,
            textInserted: "!",
            insertionOffset: 9,
            selection: const TextSelection.collapsed(offset: 10),
            composing: TextRange.empty,
          ),
        ]);

        var node = document.first as _TwoCellNode;
        expect(node.left, "One");
        expect(node.right, "Two!");
        expect(
          composer.selection,
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "grid",
              nodePosition: _TwoCellPosition(cellIndex: 1, offset: 4),
            ),
          ),
        );

        // Insert at a different offset (inside left cell, offset 1 -> IME offset 3) in a single delta.
        deltaEditor.applyDeltas([
          TextEditingDeltaInsertion(
            oldText: DocumentImeSerializer(document, composer.selection!, null).imeText,
            textInserted: "X",
            insertionOffset: 3,
            selection: const TextSelection.collapsed(offset: 4),
            composing: TextRange.empty,
          ),
        ]);

        node = document.first as _TwoCellNode;
        expect(node.left, "OXne");
        expect(node.right, "Two!");
        expect(
          composer.selection,
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "grid",
              nodePosition: _TwoCellPosition(cellIndex: 0, offset: 2),
            ),
          ),
        );

        // Replace selection inside left cell ("OXne" -> "One", IME offsets 3..5).
        deltaEditor.applyDeltas([
          TextEditingDeltaReplacement(
            oldText: DocumentImeSerializer(document, composer.selection!, null).imeText,
            replacementText: "n",
            replacedRange: const TextRange(start: 3, end: 5),
            selection: const TextSelection.collapsed(offset: 4),
            composing: TextRange.empty,
          ),
        ]);

        node = document.first as _TwoCellNode;
        expect(node.left, "One");
        expect(node.right, "Two!");

        // Delete character inside right cell ("Two!" -> "Two", IME offsets 9..10).
        deltaEditor.applyDeltas([
          TextEditingDeltaDeletion(
            oldText: DocumentImeSerializer(document, composer.selection!, null).imeText,
            deletedRange: const TextRange(start: 9, end: 10),
            selection: const TextSelection.collapsed(offset: 9),
            composing: TextRange.empty,
          ),
        ]);

        node = document.first as _TwoCellNode;
        expect(node.left, "One");
        expect(node.right, "Two");
      });

      testWidgetsOnAllPlatforms("edits a custom DocumentComponent backed by TextComponents via IME without TextField",
          (tester) async {
        final document = MutableDocument(nodes: [
          _TwoCellNode(id: "grid", left: "Alpha", right: "Beta"),
        ]);

        final context = await tester
            .createDocument()
            .withCustomContent(document)
            .withInputSource(TextInputSource.ime)
            .enableHistory(true)
            .withAddedRequestHandlers([_twoCellInsertRequestHandler])
            .withAddedComponents([const _TwoCellComponentBuilder()])
            .pump();

        // Tap at the end of the second cell ("Beta|") so focus + IME connect naturally.
        await tester.placeCaretInComponent("grid", const _TwoCellPosition(cellIndex: 1, offset: 4));

        // Type consecutive characters through the real IME pipeline.
        await tester.typeImeText(" 42");

        var node = document.first as _TwoCellNode;
        expect(node.left, "Alpha");
        expect(node.right, "Beta 42");
        expect(
          context.composer.selection,
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "grid",
              nodePosition: _TwoCellPosition(cellIndex: 1, offset: 7),
            ),
          ),
        );

        // Backspace via IME removes the last character in the right cell.
        await tester.ime.backspace();
        await tester.pump();

        node = document.first as _TwoCellNode;
        expect(node.right, "Beta 4");

        // Undo restores previous state.
        context.editor.undo();
        await tester.pump();
        node = document.first as _TwoCellNode;
        expect(node.right, "Beta 42");
      });

      test("LinkifyReaction ignores nodes converted to EditableDocumentNode with the same nodeId on space", () {
        final document = MutableDocument(nodes: [
          ParagraphNode(id: "n1", text: AttributedText("||grid||")),
        ]);
        final composer = MutableDocumentComposer(
          initialSelection: const DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "n1", nodePosition: TextNodePosition(offset: 8)),
          ),
        );
        // Inserting a trailing space triggers _ConvertToTwoCellOnSpaceReaction (replacing
        // node "n1" in-place with _TwoCellNode and placing selection at _TwoCellPosition),
        // followed by LinkifyReaction in defaultEditorReactions — must not throw a cast error.
        createDefaultDocumentEditor(document: document, composer: composer)
          ..reactionPipeline.insert(0, const _ConvertToTwoCellOnSpaceReaction())
          ..execute([
            const InsertPlainTextAtCaretRequest(" "),
          ]);

        expect(document.first, isA<_TwoCellNode>());
        expect(
          composer.selection,
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "n1",
              nodePosition: _TwoCellPosition(cellIndex: 0, offset: 0),
            ),
          ),
        );
      });
    });
  });
}

class _ConvertToTwoCellOnSpaceReaction extends EditReaction {
  const _ConvertToTwoCellOnSpaceReaction();

  @override
  void react(EditContext editContext, RequestDispatcher requestDispatcher, List<EditEvent> changeList) {
    final selection = editContext.composer.selection;
    if (selection == null || !selection.isCollapsed) {
      return;
    }
    final node = editContext.document.getNodeById(selection.extent.nodeId);
    if (node is! ParagraphNode || node.text.toPlainText() != "||grid|| ") {
      return;
    }

    requestDispatcher.execute([
      ReplaceNodeRequest(
        existingNodeId: node.id,
        newNode: _TwoCellNode(id: node.id, left: "", right: ""),
      ),
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: node.id,
            nodePosition: const _TwoCellPosition(cellIndex: 0, offset: 0),
          ),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.contentChange,
      ),
    ]);
  }
}

/// A minimal read-only custom [DocumentNode] (not an [EditableDocumentNode]) with a custom [NodePosition].
class _ReadOnlyCustomNode extends DocumentNode {
  _ReadOnlyCustomNode({required this.id});

  @override
  final String id;

  @override
  NodePosition get beginningPosition => const _ReadOnlyCustomPosition(0);

  @override
  NodePosition get endPosition => const _ReadOnlyCustomPosition(1);

  @override
  bool containsPosition(Object position) =>
      position is _ReadOnlyCustomPosition && (position.index == 0 || position.index == 1);

  @override
  bool isPositionCloserToStart(NodePosition position) => (position as _ReadOnlyCustomPosition).index == 0;

  @override
  NodePosition selectUpstreamPosition(NodePosition position1, NodePosition position2) {
    final p1 = position1 as _ReadOnlyCustomPosition;
    final p2 = position2 as _ReadOnlyCustomPosition;
    return p1.index <= p2.index ? p1 : p2;
  }

  @override
  NodePosition selectDownstreamPosition(NodePosition position1, NodePosition position2) {
    final p1 = position1 as _ReadOnlyCustomPosition;
    final p2 = position2 as _ReadOnlyCustomPosition;
    return p1.index >= p2.index ? p1 : p2;
  }

  @override
  NodeSelection computeSelection({required NodePosition base, required NodePosition extent}) {
    return _ReadOnlyCustomSelection(
      base: base as _ReadOnlyCustomPosition,
      extent: extent as _ReadOnlyCustomPosition,
    );
  }

  @override
  String? copyContent(NodeSelection selection) => null;

  DocumentNode copy() => _ReadOnlyCustomNode(id: id);

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) => _ReadOnlyCustomNode(id: id);

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) => _ReadOnlyCustomNode(id: id);

  @override
  bool hasEquivalentContent(DocumentNode other) => other is _ReadOnlyCustomNode;
}

@immutable
class _ReadOnlyCustomPosition implements NodePosition {
  const _ReadOnlyCustomPosition(this.index);
  final int index;

  @override
  bool isEquivalentTo(NodePosition other) => other is _ReadOnlyCustomPosition && other.index == index;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is _ReadOnlyCustomPosition && other.index == index);

  @override
  int get hashCode => index.hashCode;
}

class _ReadOnlyCustomSelection implements NodeSelection {
  const _ReadOnlyCustomSelection({required this.base, required this.extent});

  @override
  final _ReadOnlyCustomPosition base;
  @override
  final _ReadOnlyCustomPosition extent;
}

/// Minimal two-cell [EditableDocumentNode] modeling a composite multi-field component.
class _TwoCellNode extends EditableDocumentNode {
  static const _separator = "\uFFFC";

  _TwoCellNode({
    required this.id,
    required this.left,
    required this.right,
    this.editableCellIndices = const {0, 1},
    Map<String, dynamic>? metadata,
  }) : _metadata = metadata ?? const {};

  @override
  final String id;
  final String left;
  final String right;
  final Set<int> editableCellIndices;
  final Map<String, dynamic> _metadata;

  @override
  Map<String, dynamic> get metadata => _metadata;

  @override
  bool canInsertTextAt(NodePosition position) =>
      position is _TwoCellPosition && editableCellIndices.contains(position.cellIndex);

  String cellText(int cellIndex) => cellIndex == 0 ? left : right;

  _TwoCellNode copyWithCell(int cellIndex, String value) {
    return _TwoCellNode(
      id: id,
      left: cellIndex == 0 ? value : left,
      right: cellIndex == 1 ? value : right,
      editableCellIndices: editableCellIndices,
      metadata: _metadata,
    );
  }

  @override
  String serializeForIme() => "$left$_separator$right";

  @override
  int nodePositionToImePosition(NodePosition position) {
    final pos = position as _TwoCellPosition;
    if (pos.cellIndex == 0) {
      return pos.offset.clamp(0, left.length);
    }
    return left.length + 1 + pos.offset.clamp(0, right.length);
  }

  @override
  NodePosition imePositionToNodePosition(int imePosition, [TextAffinity? expandedSelectionEdge]) {
    if (imePosition <= left.length) {
      return _TwoCellPosition(cellIndex: 0, offset: imePosition.clamp(0, left.length));
    }
    final rightOffset = (imePosition - left.length - 1).clamp(0, right.length);
    return _TwoCellPosition(cellIndex: 1, offset: rightOffset);
  }

  @override
  NodePosition get beginningPosition => const _TwoCellPosition(cellIndex: 0, offset: 0);

  @override
  NodePosition get endPosition => _TwoCellPosition(cellIndex: 1, offset: right.length);

  @override
  bool containsPosition(Object position) {
    if (position is! _TwoCellPosition) {
      return false;
    }
    if (position.cellIndex != 0 && position.cellIndex != 1) {
      return false;
    }
    final text = cellText(position.cellIndex);
    return position.offset >= 0 && position.offset <= text.length;
  }

  @override
  bool isPositionCloserToStart(NodePosition position) {
    final pos = position as _TwoCellPosition;
    return pos.cellIndex == 0;
  }

  @override
  NodePosition selectUpstreamPosition(NodePosition position1, NodePosition position2) {
    final p1 = position1 as _TwoCellPosition;
    final p2 = position2 as _TwoCellPosition;
    if (p1.cellIndex != p2.cellIndex) {
      return p1.cellIndex < p2.cellIndex ? p1 : p2;
    }
    return p1.offset <= p2.offset ? p1 : p2;
  }

  @override
  NodePosition selectDownstreamPosition(NodePosition position1, NodePosition position2) {
    final p1 = position1 as _TwoCellPosition;
    final p2 = position2 as _TwoCellPosition;
    if (p1.cellIndex != p2.cellIndex) {
      return p1.cellIndex > p2.cellIndex ? p1 : p2;
    }
    return p1.offset >= p2.offset ? p1 : p2;
  }

  @override
  NodeSelection computeSelection({required NodePosition base, required NodePosition extent}) {
    return _TwoCellSelection(
      base: base as _TwoCellPosition,
      extent: extent as _TwoCellPosition,
    );
  }

  @override
  bool canSplitAt(NodePosition position) => false;

  @override
  (DocumentNode, DocumentNode) splitAt(NodePosition nodePosition, {required String newId}) {
    throw UnsupportedError("Not splittable");
  }

  @override
  bool canMergeWithEndOf(DocumentNode nodeBefore) => false;

  @override
  (DocumentNode, NodePosition) mergeWithEndOf(DocumentNode nodeBefore) {
    throw UnsupportedError("Not mergeable");
  }

  @override
  bool canMergeWithStartOf(DocumentNode nodeAfter) => false;

  @override
  (DocumentNode, NodePosition) mergeWithStartOf(DocumentNode nodeAfter) {
    throw UnsupportedError("Not mergeable");
  }

  @override
  (DocumentNode, NodePosition) deleteSelection(NodePosition base, NodePosition extent) {
    final start = selectUpstreamPosition(base, extent) as _TwoCellPosition;
    final end = selectDownstreamPosition(base, extent) as _TwoCellPosition;
    if (start.cellIndex == end.cellIndex) {
      final text = cellText(start.cellIndex);
      final updated = text.replaceRange(start.offset, end.offset, "");
      return (copyWithCell(start.cellIndex, updated), start);
    }
    final newLeft = left.substring(0, start.offset);
    final newRight = right.substring(end.offset);
    return (
      _TwoCellNode(id: id, left: newLeft, right: newRight, metadata: _metadata),
      _TwoCellPosition(cellIndex: 0, offset: newLeft.length),
    );
  }

  @override
  (DocumentNode, NodePosition) deleteFromStartToPosition(NodePosition position) {
    return deleteSelection(beginningPosition, position);
  }

  @override
  (DocumentNode, NodePosition) deleteFromPositionToEnd(NodePosition position) {
    return deleteSelection(position, endPosition);
  }

  @override
  (DocumentNode, NodePosition)? deleteUpstream(NodePosition position) {
    final pos = position as _TwoCellPosition;
    if (pos.offset <= 0) {
      return null;
    }
    final text = cellText(pos.cellIndex);
    final updated = text.replaceRange(pos.offset - 1, pos.offset, "");
    return (
      copyWithCell(pos.cellIndex, updated),
      _TwoCellPosition(cellIndex: pos.cellIndex, offset: pos.offset - 1),
    );
  }

  @override
  (DocumentNode, NodePosition)? deleteDownstream(NodePosition position) {
    final pos = position as _TwoCellPosition;
    final text = cellText(pos.cellIndex);
    if (pos.offset < text.length) {
      final updated = text.replaceRange(pos.offset, pos.offset + 1, "");
      return (copyWithCell(pos.cellIndex, updated), pos);
    }
    return null;
  }

  @override
  String? copyContent(NodeSelection selection) => "$left\t$right";

  DocumentNode copy() => _TwoCellNode(id: id, left: left, right: right, metadata: Map.from(_metadata));

  @override
  DocumentNode copyAndReplaceMetadata(Map<String, dynamic> newMetadata) =>
      _TwoCellNode(id: id, left: left, right: right, metadata: newMetadata);

  @override
  DocumentNode copyWithAddedMetadata(Map<String, dynamic> newProperties) =>
      _TwoCellNode(id: id, left: left, right: right, metadata: {..._metadata, ...newProperties});

  @override
  bool hasEquivalentContent(DocumentNode other) => other is _TwoCellNode && other.left == left && other.right == right;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other && other is _TwoCellNode && other.id == id && other.left == left && other.right == right;

  @override
  int get hashCode => super.hashCode ^ id.hashCode ^ left.hashCode ^ right.hashCode;
}

@immutable
class _TwoCellPosition implements NodePosition {
  const _TwoCellPosition({required this.cellIndex, required this.offset});

  final int cellIndex;
  final int offset;

  @override
  bool isEquivalentTo(NodePosition other) =>
      other is _TwoCellPosition && other.cellIndex == cellIndex && other.offset == offset;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is _TwoCellPosition && other.cellIndex == cellIndex && other.offset == offset);

  @override
  int get hashCode => cellIndex.hashCode ^ offset.hashCode;

  @override
  String toString() => "_TwoCellPosition(cell: $cellIndex, offset: $offset)";
}

class _TwoCellSelection implements NodeSelection {
  const _TwoCellSelection({required this.base, required this.extent});

  @override
  final _TwoCellPosition base;
  @override
  final _TwoCellPosition extent;
}

EditCommand? _twoCellInsertRequestHandler(Editor editor, EditRequest request) {
  if (request is! InsertPlainTextAtCaretRequest) {
    return null;
  }
  final selection = editor.composer.selection;
  if (selection == null) {
    return null;
  }
  final node = editor.document.getNodeById(selection.extent.nodeId);
  if (node is! _TwoCellNode) {
    return null;
  }
  return _InsertTextInTwoCellCommand(request.plainText);
}

class _InsertTextInTwoCellCommand extends EditCommand {
  const _InsertTextInTwoCellCommand(this.text);

  final String text;

  @override
  HistoryBehavior get historyBehavior => HistoryBehavior.undoable;

  @override
  void execute(EditContext context, CommandExecutor executor) {
    final selection = context.composer.selection;
    if (selection == null) {
      return;
    }

    if (!selection.isCollapsed) {
      executor.executeCommand(DeleteSelectionCommand(affinity: TextAffinity.upstream));
    }

    final caret = context.composer.selection!.extent;
    final node = context.document.getNodeById(caret.nodeId);
    if (node is! _TwoCellNode || caret.nodePosition is! _TwoCellPosition) {
      return;
    }

    final pos = caret.nodePosition as _TwoCellPosition;
    final existing = node.cellText(pos.cellIndex);
    final updated = existing.replaceRange(pos.offset, pos.offset, text);
    final newNode = node.copyWithCell(pos.cellIndex, updated);
    final newPos = _TwoCellPosition(cellIndex: pos.cellIndex, offset: pos.offset + text.length);

    executor
      ..executeCommand(ReplaceNodeCommand(existingNodeId: node.id, newNode: newNode))
      ..executeCommand(
        ChangeSelectionCommand(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: node.id, nodePosition: newPos),
          ),
          SelectionChangeType.insertContent,
          SelectionReason.userInteraction,
        ),
      );
  }
}

class _TwoCellComponentBuilder implements ComponentBuilder {
  const _TwoCellComponentBuilder();

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) {
    if (node is! _TwoCellNode) {
      return null;
    }
    return _TwoCellViewModel(
      nodeId: node.id,
      createdAt: null,
      left: node.left,
      right: node.right,
      selectionColor: const Color(0x660000FF),
    );
  }

  @override
  Widget? createComponent(
    SingleColumnDocumentComponentContext componentContext,
    SingleColumnLayoutComponentViewModel componentViewModel,
  ) {
    if (componentViewModel is! _TwoCellViewModel) {
      return null;
    }
    return _TwoCellComponent(
      key: componentContext.componentKey,
      left: componentViewModel.left,
      right: componentViewModel.right,
      selection: componentViewModel.selection?.nodeSelection as _TwoCellSelection?,
      selectionColor: componentViewModel.selectionColor,
    );
  }
}

class _TwoCellViewModel extends SingleColumnLayoutComponentViewModel with SelectionAwareViewModelMixin {
  _TwoCellViewModel({
    required super.nodeId,
    required super.createdAt,
    required this.left,
    required this.right,
    required Color selectionColor,
    super.maxWidth,
    super.padding = EdgeInsets.zero,
    DocumentNodeSelection<NodeSelection>? selection,
  }) {
    super.selection = selection;
    super.selectionColor = selectionColor;
  }

  final String left;
  final String right;

  @override
  _TwoCellViewModel copy() => _TwoCellViewModel(
        nodeId: nodeId,
        createdAt: createdAt,
        left: left,
        right: right,
        selectionColor: selectionColor,
        maxWidth: maxWidth,
        padding: padding,
        selection: selection,
      );

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      super == other &&
          other is _TwoCellViewModel &&
          other.left == left &&
          other.right == right &&
          other.selection == selection &&
          other.selectionColor == selectionColor;

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => super.hashCode ^ left.hashCode ^ right.hashCode ^ selection.hashCode ^ selectionColor.hashCode;
}

class _TwoCellComponent extends StatefulWidget {
  const _TwoCellComponent({
    super.key,
    required this.left,
    required this.right,
    this.selection,
    required this.selectionColor,
  });

  final String left;
  final String right;
  final _TwoCellSelection? selection;
  final Color selectionColor;

  @override
  State<_TwoCellComponent> createState() => _TwoCellComponentState();
}

class _TwoCellComponentState extends State<_TwoCellComponent> with DocumentComponent {
  final List<GlobalKey> _cellKeys = [GlobalKey(), GlobalKey()];

  DocumentComponent? _cellComponent(int index) => _cellKeys[index].currentState as DocumentComponent?;

  Offset _cellOriginInSelf(int index) {
    final selfBox = context.findRenderObject()! as RenderBox;
    final cellBox = _cellKeys[index].currentContext!.findRenderObject()! as RenderBox;
    return selfBox.globalToLocal(cellBox.localToGlobal(Offset.zero));
  }

  @override
  NodePosition getBeginningPosition() => const _TwoCellPosition(cellIndex: 0, offset: 0);

  @override
  NodePosition getBeginningPositionNearX(double x) => getBeginningPosition();

  @override
  NodePosition getEndPosition() => _TwoCellPosition(cellIndex: 1, offset: widget.right.length);

  @override
  NodePosition getEndPositionNearX(double x) => getEndPosition();

  @override
  NodePosition? getPositionAtOffset(Offset localOffset) {
    final selfBox = context.findRenderObject()! as RenderBox;
    final globalOffset = selfBox.localToGlobal(localOffset);
    for (var i = 0; i < 2; i++) {
      final cellContext = _cellKeys[i].currentContext;
      if (cellContext == null) {
        continue;
      }
      final cellBox = cellContext.findRenderObject()! as RenderBox;
      final cellLocal = cellBox.globalToLocal(globalOffset);
      if (cellLocal.dx < 0 || cellLocal.dx > cellBox.size.width) {
        continue;
      }
      final textPos = _cellComponent(i)!.getPositionAtOffset(cellLocal) as TextNodePosition?;
      if (textPos != null) {
        return _TwoCellPosition(cellIndex: i, offset: textPos.offset);
      }
    }
    return getEndPosition();
  }

  @override
  Offset getOffsetForPosition(NodePosition nodePosition) {
    final pos = nodePosition as _TwoCellPosition;
    final local = _cellComponent(pos.cellIndex)!.getOffsetForPosition(TextNodePosition(offset: pos.offset));
    return _cellOriginInSelf(pos.cellIndex) + local;
  }

  @override
  Rect getRectForPosition(NodePosition nodePosition) {
    final pos = nodePosition as _TwoCellPosition;
    final localRect = _cellComponent(pos.cellIndex)!.getRectForPosition(TextNodePosition(offset: pos.offset));
    return localRect.shift(_cellOriginInSelf(pos.cellIndex));
  }

  @override
  CaretGeometry getCaretForPosition(NodePosition nodePosition) {
    final rect = getRectForPosition(nodePosition);
    return CaretGeometry(x: rect.left, top: rect.top, bottom: rect.bottom);
  }

  @override
  Rect getRectForSelection(NodePosition baseNodePosition, NodePosition extentNodePosition) {
    final r1 = getRectForPosition(baseNodePosition);
    final r2 = getRectForPosition(extentNodePosition);
    return r1.expandToInclude(r2);
  }

  @override
  NodeSelection getCollapsedSelectionAt(NodePosition nodePosition) {
    final pos = nodePosition as _TwoCellPosition;
    return _TwoCellSelection(base: pos, extent: pos);
  }

  @override
  NodeSelection getSelectionBetween({required NodePosition basePosition, required NodePosition extentPosition}) {
    return _TwoCellSelection(
      base: basePosition as _TwoCellPosition,
      extent: extentPosition as _TwoCellPosition,
    );
  }

  @override
  NodeSelection? getSelectionInRange(Offset localBaseOffset, Offset localExtentOffset) {
    final base = getPositionAtOffset(localBaseOffset);
    final extent = getPositionAtOffset(localExtentOffset);
    if (base == null || extent == null) {
      return null;
    }
    return getSelectionBetween(basePosition: base, extentPosition: extent);
  }

  @override
  NodeSelection getSelectionOfEverything() => _TwoCellSelection(
        base: getBeginningPosition() as _TwoCellPosition,
        extent: getEndPosition() as _TwoCellPosition,
      );

  @override
  Rect getEdgeForPosition(NodePosition nodePosition) => getRectForPosition(nodePosition);

  @override
  NodePosition? movePositionLeft(NodePosition currentPosition, [MovementModifier? movementModifier]) {
    final pos = currentPosition as _TwoCellPosition;
    if (pos.offset > 0) {
      return _TwoCellPosition(cellIndex: pos.cellIndex, offset: pos.offset - 1);
    }
    if (pos.cellIndex == 1) {
      return _TwoCellPosition(cellIndex: 0, offset: widget.left.length);
    }
    return null;
  }

  @override
  NodePosition? movePositionRight(NodePosition currentPosition, [MovementModifier? movementModifier]) {
    final pos = currentPosition as _TwoCellPosition;
    final len = pos.cellIndex == 0 ? widget.left.length : widget.right.length;
    if (pos.offset < len) {
      return _TwoCellPosition(cellIndex: pos.cellIndex, offset: pos.offset + 1);
    }
    if (pos.cellIndex == 0) {
      return const _TwoCellPosition(cellIndex: 1, offset: 0);
    }
    return null;
  }

  @override
  NodePosition? movePositionUp(NodePosition currentPosition) => null;

  @override
  NodePosition? movePositionDown(NodePosition currentPosition) => null;

  @override
  MouseCursor? getDesiredCursorAtOffset(Offset localOffset) => SystemMouseCursors.text;

  @override
  Widget build(BuildContext context) {
    TextStyle styleBuilder(Set<Attribution> _) => const TextStyle(color: Color(0xFF000000), fontSize: 16);

    return Row(
      children: [
        Expanded(
          child: TextComponent(
            key: _cellKeys[0],
            text: AttributedText(widget.left),
            textStyleBuilder: styleBuilder,
            selectionColor: widget.selectionColor,
          ),
        ),
        Expanded(
          child: TextComponent(
            key: _cellKeys[1],
            text: AttributedText(widget.right),
            textStyleBuilder: styleBuilder,
            selectionColor: widget.selectionColor,
          ),
        ),
      ],
    );
  }
}
