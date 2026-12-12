import "package:bear/features/note_editor/bear_editor_pane.dart";
import "package:bear/infrastructure/editor/bear_reactions.dart";
import "package:bear/infrastructure/editor/document/bear_rich_nodes.dart";
import "package:bear/infrastructure/notes/bear_note.dart";
import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

BearNote _makeTableNote(List<DocumentNode> nodes) {
  final now = DateTime(2026, 4, 1);
  return BearNote(
    id: "table-test-note",
    document: MutableDocument(nodes: nodes),
    updatedAt: now,
    createdAt: now,
  );
}

Widget _wrapBearEditorPane(BearNote note) {
  return MaterialApp(
    home: Scaffold(
      body: BearEditorPane(
        note: note,
        paneMode: BearPaneMode.editorOnly,
        isDarkTheme: false,
        initialTopToolbarVisible: false,
        onNoteContentChanged: () {},
        onNewNote: () {},
        onTogglePin: () {},
        onChangePaneMode: (_) {},
        onToggleTheme: () {},
        onTrashNote: () {},
      ),
    ),
  );
}

SuperEditor _superEditor(WidgetTester tester) => tester.widget<SuperEditor>(find.byType(SuperEditor));

class _ImeTestHarness {
  _ImeTestHarness(this.tester);

  final WidgetTester tester;
  var _lastProcessedLogIndex = 0;
  int? _clientId;
  var _text = "";
  var _selectionBase = 0;
  var _selectionExtent = 0;

  void _syncFromFlutterLog() {
    final log = tester.testTextInput.log;
    for (var i = _lastProcessedLogIndex; i < log.length; i++) {
      final call = log[i];
      if (call.method == "TextInput.setClient") {
        _clientId = (call.arguments as List<dynamic>).first as int;
      } else if (call.method == "TextInput.setEditingState") {
        final state = call.arguments as Map<dynamic, dynamic>;
        _text = state["text"] as String? ?? "";
        _selectionBase = state["selectionBase"] as int? ?? 0;
        _selectionExtent = state["selectionExtent"] as int? ?? _selectionBase;
      }
    }
    _lastProcessedLogIndex = log.length;
  }

  Future<void> _sendDelta(Map<String, dynamic> delta) async {
    _syncFromFlutterLog();
    expect(_clientId, isNotNull, reason: "Expected an active SuperEditor IME client");
    final message = const JSONMethodCodec().encodeMethodCall(
      MethodCall(
        "TextInputClient.updateEditingStateWithDeltas",
        <dynamic>[
          _clientId,
          <String, dynamic>{
            "deltas": <Map<String, dynamic>>[delta],
          },
        ],
      ),
    );
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.textInput.name,
      message,
      (_) {},
    );
    await tester.pump();
    _syncFromFlutterLog();
  }

  Future<void> typeText(String text) async {
    for (final codeUnit in text.runes) {
      _syncFromFlutterLog();
      final ch = String.fromCharCode(codeUnit);
      final start = _selectionBase < _selectionExtent ? _selectionBase : _selectionExtent;
      final end = _selectionBase < _selectionExtent ? _selectionExtent : _selectionBase;
      final oldText = _text;
      final nextOffset = start + ch.length;

      // Advance OS-side buffer just like a real platform IME does before sending the delta.
      _text = oldText.replaceRange(start, end, ch);
      _selectionBase = nextOffset;
      _selectionExtent = nextOffset;

      await _sendDelta({
        "oldText": oldText,
        "deltaText": ch,
        "deltaStart": start,
        "deltaEnd": end,
        "selectionBase": nextOffset,
        "selectionExtent": nextOffset,
        "selectionAffinity": "TextAffinity.downstream",
        "selectionIsDirectional": false,
        "composingBase": -1,
        "composingExtent": -1,
      });
    }
  }

  Future<void> backspace() async {
    _syncFromFlutterLog();
    final start = _selectionBase < _selectionExtent ? _selectionBase : _selectionExtent;
    final end = _selectionBase < _selectionExtent ? _selectionExtent : _selectionBase;
    final oldText = _text;

    final int deleteStart;
    final int deleteEnd;
    if (start != end) {
      deleteStart = start;
      deleteEnd = end;
    } else if (start > 0) {
      deleteStart = start - 1;
      deleteEnd = start;
    } else {
      return;
    }

    _text = oldText.replaceRange(deleteStart, deleteEnd, "");
    _selectionBase = deleteStart;
    _selectionExtent = deleteStart;

    await _sendDelta({
      "oldText": oldText,
      "deltaText": "",
      "deltaStart": deleteStart,
      "deltaEnd": deleteEnd,
      "selectionBase": deleteStart,
      "selectionExtent": deleteStart,
      "selectionAffinity": "TextAffinity.downstream",
      "selectionIsDirectional": false,
      "composingBase": -1,
      "composingExtent": -1,
    });
  }
}

Future<void> _tapCell(WidgetTester tester, String tableId, int row, int col) async {
  final center = tester.getCenter(find.byKey(Key("bear_table_cell_${tableId}_${row}_$col")));
  await tester.tapAt(center);
  await tester.pumpAndSettle();
}

void main() {
  group("BearTableNode — model operations & pipe-table conversion", () {
    test("BearTableNode supports cell edits, row/column ops, alignment, and Markdown/CSV export", () {
      var table = BearTableNode(
        id: "t1",
        rows: [
          [AttributedText("Material"), AttributedText("Temp")],
          [AttributedText("PLA"), AttributedText("205°C")],
        ],
      );

      table = table.withAddedRow(afterRow: 1);
      expect(table.rowCount, 3);

      table = table.withCellText(2, 0, AttributedText("PETG")).withCellText(2, 1, AttributedText("240°C"));
      expect(table.rows[2][0].toPlainText(), "PETG");
      expect(table.rows[2][1].toPlainText(), "240°C");

      table = table.withAddedColumn(afterCol: 1);
      expect(table.columnCount, 3);

      table = table.withColumnAlignment(1, TextAlign.center).withColumnAlignment(2, TextAlign.right);
      expect(table.alignmentForColumn(1), TextAlign.center);
      expect(table.alignmentForColumn(2), TextAlign.right);

      final md = table.toMarkdown();
      expect(md, contains("| Material | Temp | Column |"));
      expect(md, contains("| --- | :---: | ---: |"));
      expect(md, contains("| PETG | 240°C |  |"));

      final csv = table.toCsv();
      expect(csv, contains("Material,Temp,Column"));
      expect(csv, contains("PLA,205°C,"));

      table = table.withDeletedColumn(2);
      expect(table.columnCount, 2);
      table = table.withDeletedRow(2);
      expect(table.rowCount, 2);
      // Preserves minimum header + 1 body row.
      expect(table.withDeletedRow(1).rowCount, 2);
    });

    test("BearPipeTableConversionReaction converts Markdown pipe syntax into BearTableNode", () {
      final doc = MutableDocument(
        nodes: [
          ParagraphNode(id: "p1", text: AttributedText("| Name | Score |")),
        ],
      );
      final composer = MutableDocumentComposer(
        initialSelection: const DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 16)),
        ),
      );
      createDefaultDocumentEditor(
        document: doc,
        composer: composer,
      )
        ..reactionPipeline.add(const BearPipeTableConversionReaction())
        ..execute([
          InsertTextRequest(
            documentPosition: const DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 16)),
            textToInsert: " ",
            attributions: const {},
          ),
        ]);

      final table = doc.whereType<BearTableNode>().single;
      expect(table.rowCount, 3);
      expect(table.columnCount, 2);
      expect(table.rows[0][0].toPlainText(), "Name");
      expect(table.rows[0][1].toPlainText(), "Score");
    });
  });

  group("BearTableComponent — native Super Editor DocumentComponent + TextComponent editing", () {
    testWidgets("renders zero TextFields even when cells are focused and edited via IME", (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final note = _makeTableNote([
        BearTableNode(
          id: "t1",
          rows: [
            [AttributedText("Material"), AttributedText("Nozzle")],
            [AttributedText(), AttributedText()],
          ],
        ),
        ParagraphNode(id: "after", text: AttributedText()),
      ]);

      await tester.pumpWidget(_wrapBearEditorPane(note));
      await tester.pumpAndSettle();

      final ime = _ImeTestHarness(tester);

      // Zero TextFields before focusing.
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(EditableText), findsNothing);

      // Tap cell (1, 0) to place Super Editor caret inside the table cell.
      await _tapCell(tester, "t1", 1, 0);

      // Still zero TextFields while editing!
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(EditableText), findsNothing);

      final editor = _superEditor(tester).editor;
      expect(
        editor.composer.selection,
        const DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "t1",
            nodePosition: BearTableCellPosition(row: 1, col: 0, textPosition: TextNodePosition(offset: 0)),
          ),
        ),
      );

      // Type via native Super Editor IME.
      await ime.typeText("PLA Matte");
      await tester.pump();

      final tableAfterType = editor.document.getNodeById("t1")! as BearTableNode;
      expect(tableAfterType.rows[1][0].toPlainText(), "PLA Matte");
      expect(find.byType(TextField), findsNothing);

      // Backspace deletes characters inside cell (1, 0).
      await ime.backspace();
      await ime.backspace();
      await tester.pump();

      final tableAfterBs = editor.document.getNodeById("t1")! as BearTableNode;
      expect(tableAfterBs.rows[1][0].toPlainText(), "PLA Mat");

      // Undo restores the last backspace edit cleanly.
      editor.undo();
      await tester.pump();
      expect((editor.document.getNodeById("t1")! as BearTableNode).rows[1][0].toPlainText(), "PLA Matt");
    });

    testWidgets("Tab advances across cells, Shift+Tab moves back, and Tab on last cell auto-adds a row", (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await tester.binding.setSurfaceSize(const Size(600, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final note = _makeTableNote([
        BearTableNode(
          id: "t1",
          rows: [
            [AttributedText("Material"), AttributedText("Nozzle")],
            [AttributedText(), AttributedText()],
          ],
        ),
      ]);

      await tester.pumpWidget(_wrapBearEditorPane(note));
      await tester.pumpAndSettle();

      final ime = _ImeTestHarness(tester);
      await _tapCell(tester, "t1", 1, 0);
      await ime.typeText("PETG");

      // Tab -> (1, 1)
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await ime.typeText("240°C");

      // Shift+Tab -> back to (1, 0)
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();

      final editor = _superEditor(tester).editor;
      expect(
        editor.composer.selection?.extent.nodePosition,
        const BearTableCellPosition(row: 1, col: 0, textPosition: TextNodePosition(offset: 4)),
      );

      // Tab -> (1, 1), then Tab past last cell -> auto-adds row 2 and focuses (2, 0)
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();

      final expanded = editor.document.getNodeById("t1")! as BearTableNode;
      expect(expanded.rowCount, 3);
      expect(
        editor.composer.selection?.extent.nodePosition,
        const BearTableCellPosition(row: 2, col: 0, textPosition: TextNodePosition(offset: 0)),
      );

      await ime.typeText("TPU");
      expect((editor.document.getNodeById("t1")! as BearTableNode).rows[2][0].toPlainText(), "TPU");
    });

    testWidgets("Enter moves down a row and exits to a new paragraph when table is the last node", (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await tester.binding.setSurfaceSize(const Size(600, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final note = _makeTableNote([
        BearTableNode(
          id: "t1",
          rows: [
            [AttributedText("A"), AttributedText("B")],
            [AttributedText("1"), AttributedText("2")],
          ],
        ),
      ]);

      await tester.pumpWidget(_wrapBearEditorPane(note));
      await tester.pumpAndSettle();

      // Tap (0, 0)
      await _tapCell(tester, "t1", 0, 0);

      // Enter -> moves down to (1, 0)
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      final editor = _superEditor(tester).editor;
      expect(editor.composer.selection?.extent.nodeId, "t1");
      expect((editor.composer.selection!.extent.nodePosition as BearTableCellPosition).row, 1);

      // Enter on last row -> inserts trailing ParagraphNode and places caret there!
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(editor.document.nodeCount, 2);
      final trailing = editor.document.last;
      expect(trailing, isA<ParagraphNode>());
      expect(
        editor.composer.selection,
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: trailing.id, nodePosition: const TextNodePosition(offset: 0)),
        ),
      );
    });

    testWidgets("pipe markdown conversion focuses cell (1, 0) and cell menu adds column & aligns center", (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await tester.binding.setSurfaceSize(const Size(600, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final note = _makeTableNote([
        ParagraphNode(id: "p1", text: AttributedText()),
      ]);

      await tester.pumpWidget(_wrapBearEditorPane(note));
      await tester.pumpAndSettle();

      final ime = _ImeTestHarness(tester);
      final superEditor = _superEditor(tester);
      final editor = superEditor.editor;
      superEditor.focusNode!.requestFocus();
      editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pumpAndSettle();

      await ime.typeText("| Material | Nozzle | ");
      await tester.pumpAndSettle();

      final table = editor.document.whereType<BearTableNode>().single;
      expect(table.rows[0][0].toPlainText(), "Material");
      expect(table.rows[0][1].toPlainText(), "Nozzle");
      expect(
        editor.composer.selection,
        DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: table.id,
            nodePosition: const BearTableCellPosition(row: 1, col: 0, textPosition: TextNodePosition(offset: 0)),
          ),
        ),
      );

      // Immediately type into cell (1, 0) without needing to click!
      await ime.typeText("ABS");
      await tester.pump();
      expect((editor.document.getNodeById(table.id)! as BearTableNode).rows[1][0].toPlainText(), "ABS");

      // Tap header cell (0, 1) -> open cell `⋮` menu -> Add Column -> Align Center
      await _tapCell(tester, table.id, 0, 1);
      await tester.tap(find.byKey(const Key("bear_table_cell_menu_0_1")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Add Column"));
      await tester.pumpAndSettle();

      final withCol = editor.document.getNodeById(table.id)! as BearTableNode;
      expect(withCol.columnCount, 3);

      // Open menu on (0, 1) and center-align
      await _tapCell(tester, table.id, 0, 1);
      await tester.tap(find.byKey(const Key("bear_table_cell_menu_0_1")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Align Center"));
      await tester.pumpAndSettle();

      final aligned = editor.document.getNodeById(table.id)! as BearTableNode;
      expect(aligned.alignmentForColumn(1), TextAlign.center);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets("backspace at offset 0 of an interior cell does not swallow previous cell", (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final note = _makeTableNote([
        BearTableNode(
          id: "t1",
          rows: [
            [AttributedText("Material"), AttributedText("Nozzle")],
            [AttributedText("PLA"), AttributedText()],
          ],
        ),
      ]);

      await tester.pumpWidget(_wrapBearEditorPane(note));
      await tester.pumpAndSettle();

      final ime = _ImeTestHarness(tester);
      // Place caret at offset 0 of empty cell (1, 1).
      await _tapCell(tester, "t1", 1, 1);

      // Send backspace via IME.
      await ime.backspace();
      await tester.pumpAndSettle();

      final editor = _superEditor(tester).editor;
      final table = editor.document.getNodeById("t1")! as BearTableNode;
      expect(table.rows[1][0].toPlainText(), "PLA");
      expect(table.rows[1][1].toPlainText(), "");
    });
  });
}
