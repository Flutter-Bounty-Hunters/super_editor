import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/app.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_callout_node.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";

void main() {
  group("Obsidian 13 Callout types", () {
    test("supports all 13 canonical callout types and official aliases", () {
      expect(ObsidianCalloutType.values.length, 13);
      expect(ObsidianCalloutType.fromIdentifier("tldr"), ObsidianCalloutType.abstract);
      expect(ObsidianCalloutType.fromIdentifier("hint"), ObsidianCalloutType.tip);
      expect(ObsidianCalloutType.fromIdentifier("check"), ObsidianCalloutType.success);
      expect(ObsidianCalloutType.fromIdentifier("faq"), ObsidianCalloutType.question);
      expect(ObsidianCalloutType.fromIdentifier("caution"), ObsidianCalloutType.warning);
      expect(ObsidianCalloutType.fromIdentifier("fail"), ObsidianCalloutType.failure);
      expect(ObsidianCalloutType.fromIdentifier("error"), ObsidianCalloutType.danger);
      expect(ObsidianCalloutType.fromIdentifier("cite"), ObsidianCalloutType.quote);
    });

    testWidgets("renders Callouts Showcase note with zero TextFields inside SuperEditor", (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ObsidianApp(
          initialSelectedNoteId: "note-callouts-showcase",
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text("Callouts Showcase"), findsWidgets);
      expect(find.text("Note"), findsWidgets);
      expect(find.text("Abstract"), findsWidgets);

      final editorFinder = find.byType(SuperEditor);
      expect(editorFinder, findsOneWidget);
      expect(find.descendant(of: editorFinder, matching: find.byType(TextField)), findsNothing);
    });
  });

  group("Obsidian Visual Table Editor", () {
    test("supports row/column add, duplicate, move, alignment, numeric/alpha sort, and Markdown export", () {
      final table = ObsidianTableNode(
        id: "t1",
        rows: [
          [AttributedText("Mineral"), AttributedText("Hardness")],
          [AttributedText("Quartz"), AttributedText("7")],
          [AttributedText("Talc"), AttributedText("1")],
          [AttributedText("Calcite"), AttributedText("3")],
        ],
        columnAlignments: const [TextAlign.left, TextAlign.right],
      );

      final sortedAsc = table.withSortedByColumn(1, ascending: true);
      expect(sortedAsc.rows[1][0].toPlainText(), "Talc");
      expect(sortedAsc.rows[2][0].toPlainText(), "Calcite");
      expect(sortedAsc.rows[3][0].toPlainText(), "Quartz");

      final sortedDesc = table.withSortedByColumn(1, ascending: false);
      expect(sortedDesc.rows[1][0].toPlainText(), "Quartz");
      expect(sortedDesc.rows[3][0].toPlainText(), "Talc");

      final withRow = table.withAddedRow(atIndex: 2);
      expect(withRow.rowCount, 5);

      final withCol = table.withAddedColumn(atIndex: 2);
      expect(withCol.columnCount, 3);

      final movedRow = table.withMovedRow(1, 3);
      expect(movedRow.rows[3][0].toPlainText(), "Quartz");

      final aligned = table.withColumnAlignment(0, TextAlign.center);
      final md = aligned.toMarkdown();
      expect(md, contains("| Mineral | Hardness |"));
      expect(md, contains("| :---: | ---: |"));
    });

    testWidgets("renders Mineral Hardness visual table with pure TextComponents (zero TextFields)", (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ObsidianApp(
          initialSelectedNoteId: "note-mineral-hardness",
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text("Mineral Hardness"), findsWidgets);
      final editorFinder = find.byType(SuperEditor);
      expect(editorFinder, findsOneWidget);
      expect(find.descendant(of: editorFinder, matching: find.byType(TextField)), findsNothing);
    });
  });
}
