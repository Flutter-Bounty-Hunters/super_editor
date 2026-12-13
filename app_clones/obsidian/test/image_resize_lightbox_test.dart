import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/features/editor/obsidian_editor_pane.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/editor/components/obsidian_rich_components.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

void main() {
  testWidgets(
    "blank-note image embed lifecycle: ![[file.png]] -> select -> drag resize -> +/-/0 -> raw Markdown edit -> Lightbox -> Backspace",
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(640, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final note = ObsidianNote(
        id: "note-image-lifecycle",
        title: "Image Demo",
        document: MutableDocument(
          nodes: [
            ParagraphNode(id: "p1", text: AttributedText()),
          ],
        ),
      );
      final controller = ObsidianEditorPaneController();

      await tester.pumpWidget(
        MaterialApp(
          home: ObsidianTheme(
            data: ObsidianThemeData.light,
            child: Scaffold(
              body: ObsidianEditorPane(
                paneId: "test-pane",
                tab: ObsidianEditorTab(
                  id: "test-tab",
                  noteId: "note-image-lifecycle",
                ),
                note: note,
                allNotes: [note],
                theme: ObsidianThemeData.light,
                controller: controller,
                readableLineLength: false,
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
        ),
      );
      await tester.pump();
      controller.focusEditor();

      final editor = controller.editor!
        ..execute([
          const ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
      await tester.pump();

      // 1. Type `![[knowledge-graph.png]]` character-by-character from a blank note.
      for (final ch in "![[knowledge-graph.png]]".split("")) {
        editor.execute([InsertPlainTextAtCaretRequest(ch)]);
        await tester.pump();
      }

      expect(note.document.getNodeAt(0), isA<ObsidianImageNode>());
      expect(note.document.nodeCount, 2);
      final embedded = note.document.getNodeAt(0)! as ObsidianImageNode;
      expect(embedded.fileName, "knowledge-graph.png");
      expect(embedded.width, ObsidianImageNode.defaultEmbedWidth);
      expect(find.byKey(const Key("obsidian_image_p1")), findsOneWidget);

      // 2. Tap image to select -> purple frame, resize handle, dimension badge & action buttons appear.
      await tester.tap(find.byKey(const Key("obsidian_image_p1")));
      await tester.pump();
      expect(find.byKey(const Key("obsidian_image_resize_handle_p1")), findsOneWidget);
      expect(find.byKey(const Key("obsidian_image_code_btn_p1")), findsOneWidget);
      expect(find.byKey(const Key("obsidian_image_lightbox_btn_p1")), findsOneWidget);

      // 3. Drag bottom-right corner handle left by 80px to shrink image proportionally.
      final handleCenter = tester.getCenter(find.byKey(const Key("obsidian_image_resize_handle_p1")));
      final drag = await tester.startGesture(handleCenter);
      await drag.moveBy(const Offset(-80, 0));
      await tester.pump();
      await drag.up();
      await tester.pump();

      final afterDrag = note.document.getNodeAt(0)! as ObsidianImageNode;
      expect(afterDrag.width, lessThan(ObsidianImageNode.defaultEmbedWidth - 40));
      expect(afterDrag.markdownSyntax, contains("|${afterDrag.width.round()}"));

      // 4. Keyboard workflow: `+` scales up, `-` scales down, `0` resets to default width.
      final widthBeforePlus = afterDrag.width;
      await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      await tester.pump();
      final afterPlus = note.document.getNodeAt(0)! as ObsidianImageNode;
      expect(afterPlus.width, closeTo(widthBeforePlus + 40, 1));

      await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
      await tester.pump();
      final afterReset = note.document.getNodeAt(0)! as ObsidianImageNode;
      expect(afterReset.width, ObsidianImageNode.defaultEmbedWidth);

      // 5. Press Enter (or click `</>`) to reveal editable raw Markdown syntax and submit a new `|260` width.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      final rawInput = find.byKey(const Key("obsidian_image_raw_input_p1"));
      expect(rawInput, findsOneWidget);

      await tester.tap(rawInput);
      await tester.pump();
      await tester.enterText(rawInput, "![[knowledge-graph.png|260]]");
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      final afterRawEdit = note.document.getNodeAt(0)! as ObsidianImageNode;
      expect(afterRawEdit.width, 260);
      expect(afterRawEdit.showRawMarkdown, isFalse);

      // 6. Open Lightbox -> verify real ObsidianArtworkView renders, zoom in/reset, close with Escape.
      await tester.tap(find.byKey(const Key("obsidian_image_lightbox_btn_p1")));
      await tester.pump();
      expect(find.byKey(const Key("obsidian_image_lightbox")), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key("obsidian_lightbox_artwork")),
          matching: find.byType(ObsidianArtworkView),
        ),
        findsOneWidget,
      );
      expect(find.text("100%"), findsOneWidget);

      await tester.tap(find.byKey(const Key("obsidian_lightbox_zoom_in")));
      await tester.pump();
      expect(find.text("120%"), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.byKey(const Key("obsidian_image_lightbox")), findsNothing);

      // 7. Press Backspace on selected image to remove it cleanly.
      await tester.tap(find.byKey(const Key("obsidian_image_p1")));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(note.document.getNodeById("p1"), isNull);
    },
  );
}
