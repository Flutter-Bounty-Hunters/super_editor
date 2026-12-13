import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/features/editor/obsidian_editor_pane.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_callout_node.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

void main() {
  group("Obsidian Slash Commands (/)", () {
    testWidgets("opens on /, dismisses on Space or Escape, filters, navigates via keyboard, and inserts blocks cleanly", (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(900, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final blankNote = ObsidianNote(
        id: "note-slash",
        title: "Slash Scratch",
        document: MutableDocument(
          nodes: [
            ParagraphNode(id: "p0", text: AttributedText("")),
          ],
        ),
      );
      final tab = ObsidianEditorTab(id: "tab-slash", noteId: blankNote.id);
      final controller = ObsidianEditorPaneController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ObsidianEditorPane(
              paneId: "pane-slash",
              tab: tab,
              note: blankNote,
              allNotes: [blankNote],
              theme: ObsidianThemeData.dark,
              controller: controller,
              showViewHeader: false,
              showInlineTitle: false,
              showProperties: false,
              onNoteChanged: () {},
              onRenameNote: (_) {},
              onOpenNoteByTitle: (_, {openInNewTab = false}) {},
              onToggleViewMode: () {},
              onSetViewMode: (_) {},
              onNavigateBack: (_) {},
              onNavigateForward: (_) {},
              onSplitRight: () {},
              onTogglePinTab: () {},
              onToggleBookmark: () {},
              onDeleteNote: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      final editor = controller.editor!;
      controller.focusEditor();
      await tester.pump();
      editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "p0", nodePosition: TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pump();

      void insert(String text) {
        editor.execute([InsertPlainTextAtCaretRequest(text)]);
      }

      // 1. Typing `/` opens the slash menu with all commands.
      insert("/");
      await tester.pump();
      expect(find.byKey(const Key("obsidian_slash_popover")), findsOneWidget);
      expect(find.byKey(const Key("obsidian_slash_item_callout")), findsOneWidget);
      expect(find.byKey(const Key("obsidian_slash_item_table")), findsOneWidget);
      expect(find.byKey(const Key("obsidian_slash_item_task")), findsOneWidget);
      expect(find.byKey(const Key("obsidian_slash_item_h2")), findsOneWidget);

      // 2. Typing Space right after `/` dismisses the popover cleanly.
      insert(" ");
      await tester.pump();
      expect(find.byKey(const Key("obsidian_slash_popover")), findsNothing);

      // Backspace twice to clear `/ ` and test Escape dismissal.
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(find.byKey(const Key("obsidian_slash_popover")), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.byKey(const Key("obsidian_slash_popover")), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();

      // 3. `/head` filters to Heading 2; Enter executes and reveals `## ` in Live Preview.
      insert("/head");
      await tester.pump();
      expect(find.byKey(const Key("obsidian_slash_popover")), findsOneWidget);
      expect(find.byKey(const Key("obsidian_slash_item_h2")), findsOneWidget);
      expect(find.byKey(const Key("obsidian_slash_item_callout")), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(find.byKey(const Key("obsidian_slash_popover")), findsNothing);
      final h2Node = editor.document.getNodeAt(0)! as ParagraphNode;
      expect(h2Node.getMetadataValue(NodeMetadata.blockType), header2Attribution);
      expect(h2Node.text.toPlainText(), "## ");

      insert("Design Notes");
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect((editor.document.getNodeAt(0)! as ParagraphNode).text.toPlainText(), "Design Notes");

      // 4. `/` + ArrowDown x2 selects `Toggle checkbox` (index 2); Enter converts line to TaskNode.
      insert("/");
      await tester.pump();
      expect(find.byKey(const Key("obsidian_slash_popover")), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(editor.document.getNodeAt(1), isA<TaskNode>());
      insert("Draft architecture outline");
      await tester.pump();
      // Exit task list (Enter -> new task -> Enter -> plain paragraph).
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      // 5. `/callout` replaces the empty paragraph in-place with an empty Note callout ready to type into.
      insert("/callout");
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(editor.document.nodeCount, 3);
      expect(editor.document.getNodeAt(2), isA<ObsidianCalloutNode>());
      expect((editor.document.getNodeAt(2)! as ObsidianCalloutNode).text.toPlainText(), isEmpty);
      insert("Keep each command focused on one action.");
      await tester.pump();
      expect(
        (editor.document.getNodeAt(2)! as ObsidianCalloutNode).text.toPlainText(),
        "Keep each command focused on one action.",
      );

      // Exit callout to fresh paragraph below and click `Insert table` from slash menu.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      insert("/tab");
      await tester.pump();
      expect(find.byKey(const Key("obsidian_slash_item_table")), findsOneWidget);
      await tester.tap(find.byKey(const Key("obsidian_slash_item_table")));
      await tester.pump();
      expect(editor.document.getNodeAt(3), isA<ObsidianTableNode>());
      final table = editor.document.getNodeAt(3)! as ObsidianTableNode;
      expect(table.rowCount, 2);
      expect(table.columnCount, 2);
      expect(table.rows[0][0].toPlainText(), isEmpty);

      // Type directly into cell (0, 0).
      insert("Shortcut");
      await tester.pump();
      expect((editor.document.getNodeAt(3)! as ObsidianTableNode).rows[0][0].toPlainText(), "Shortcut");
    });
  });
}
