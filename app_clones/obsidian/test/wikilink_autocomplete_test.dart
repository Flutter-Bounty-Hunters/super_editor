import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/features/editor/obsidian_editor_pane.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

void main() {
  group("Obsidian Wikilink Autocomplete & Live Preview Reveal", () {
    testWidgets("supports [[ keyboard navigation, [[Note# headings, [[Note|Alias]], and Live Preview reveal", (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(900, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final blankNote = ObsidianNote(
        id: "note-blank",
        title: "Daily Research",
        document: MutableDocument(
          nodes: [
            ParagraphNode(id: "p0", text: AttributedText("")),
          ],
        ),
      );
      final evergreenNote = ObsidianNote(
        id: "note-evergreen",
        title: "Evergreen notes",
        folder: "Concepts",
        document: MutableDocument(
          nodes: [
            ParagraphNode(
              id: "e-h1",
              text: AttributedText("Atomic Ideas"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
            ParagraphNode(id: "e-p1", text: AttributedText("Keep each note focused on a single concept.")),
            ParagraphNode(
              id: "e-h2",
              text: AttributedText("Dense Links"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
          ],
        ),
      );
      final fieldGuideNote = ObsidianNote(
        id: "note-guide",
        title: "Field Guide",
        folder: "Reference",
        document: MutableDocument(
          nodes: [
            ParagraphNode(id: "g-p1", text: AttributedText("Reference workflows and conventions.")),
          ],
        ),
      );

      final tab = ObsidianEditorTab(id: "tab-wiki", noteId: blankNote.id);
      final controller = ObsidianEditorPaneController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ObsidianEditorPane(
              paneId: "pane-wiki",
              tab: tab,
              note: blankNote,
              allNotes: [blankNote, evergreenNote, fieldGuideNote],
              theme: ObsidianThemeData.light,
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
      // Focus editor and place caret at start of blank paragraph.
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

      // 1. Type `Read [[` -> popover opens; ArrowDown selects `Evergreen notes` (index 1); Enter commits.
      insert("Read [[");
      await tester.pump();
      expect(find.byKey(const Key("obsidian_wikilink_popover")), findsOneWidget);
      expect(find.text("Evergreen notes"), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(find.byKey(const Key("obsidian_wikilink_popover")), findsNothing);
      final p0AfterNote = (blankNote.document.getNodeById("p0")! as ParagraphNode).text;
      expect(p0AfterNote.toPlainText(), "Read Evergreen notes");
      expect(
        p0AfterNote.getAllAttributionsAt(6).whereType<ObsidianWikiLinkAttribution>().single.targetNoteTitle,
        "Evergreen notes",
      );

      // 2. Type ` and [[Evergreen notes#` -> heading suggestions with `H2` badge; Enter commits.
      insert(" and [[Evergreen notes#");
      await tester.pump();
      expect(find.byKey(const Key("obsidian_wikilink_popover")), findsOneWidget);
      expect(find.text("Atomic Ideas"), findsOneWidget);
      expect(find.text("H2"), findsWidgets);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(find.byKey(const Key("obsidian_wikilink_popover")), findsNothing);
      final p0AfterHeading = (blankNote.document.getNodeById("p0")! as ParagraphNode).text;
      expect(p0AfterHeading.toPlainText(), "Read Evergreen notes and Evergreen notes > Atomic Ideas");

      // 3. Type `. See [[Field Guide|the guide` -> `|` hides target picker; `]]` converts to alias.
      insert(". See [[Field Guide");
      await tester.pump();
      expect(find.byKey(const Key("obsidian_wikilink_popover")), findsOneWidget);

      insert("|the guide");
      await tester.pump();
      expect(find.byKey(const Key("obsidian_wikilink_popover")), findsNothing);

      insert("]]");
      await tester.pump();
      insert(".");
      await tester.pump();
      final p0AfterAlias = (blankNote.document.getNodeById("p0")! as ParagraphNode).text;
      expect(p0AfterAlias.toPlainText(), "Read Evergreen notes and Evergreen notes > Atomic Ideas. See the guide.");

      // 4. Move caret inside `the guide` -> Live Preview reveals `[[Field Guide|the guide]]` without popover.
      final aliasStart = p0AfterAlias.toPlainText().indexOf("the guide");
      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "p0", nodePosition: TextNodePosition(offset: aliasStart + 2)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pump();

      final p0Revealed = (blankNote.document.getNodeById("p0")! as ParagraphNode).text;
      expect(p0Revealed.toPlainText(), contains("[[Field Guide|the guide]]"));
      expect(find.byKey(const Key("obsidian_wikilink_popover")), findsNothing);

      // 5. Move caret to start of line -> revealed wikilink collapses cleanly back to `the guide`.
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

      final p0Collapsed = (blankNote.document.getNodeById("p0")! as ParagraphNode).text;
      expect(p0Collapsed.toPlainText(), "Read Evergreen notes and Evergreen notes > Atomic Ideas. See the guide.");

      // 6. Escape dismisses an open wikilink popover.
      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "p0", nodePosition: TextNodePosition(offset: p0Collapsed.length)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      insert(" [[");
      await tester.pump();
      expect(find.byKey(const Key("obsidian_wikilink_popover")), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.byKey(const Key("obsidian_wikilink_popover")), findsNothing);
    });
  });
}
