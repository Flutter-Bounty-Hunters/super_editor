import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/app.dart";
import "package:super_editor_obsidian/features/editor/obsidian_editor_pane.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";
import "package:super_editor_obsidian/infrastructure/vault/sample_vault.dart";

void main() {
  group("Properties, Backlinks, and Source Mode serialization", () {
    test("computes live vault backlinks and serializes YAML frontmatter + Markdown cleanly", () {
      final vault = createInitialObsidianVault();
      final writingNote = vault.firstWhere((n) => n.id == "note-writing-is-telepathy");
      final evergreenNote = vault.firstWhere((n) => n.id == "note-evergreen-notes");

      final backlinksToEvergreen = computeBacklinksForNote(evergreenNote, vault);
      expect(backlinksToEvergreen.any((b) => b.sourceNoteId == writingNote.id), isTrue);

      final markdown = writingNote.serializeToMarkdown();
      expect(markdown, startsWith("---\n"));
      expect(markdown, contains("aliases:"));
      expect(markdown, contains("tags:"));
      expect(markdown, contains("[[On Writing]]"));
    });

    test("ObsidianImageNode clamps widths cleanly and formats ![[file|width]] syntax", () {
      final img = ObsidianImageNode(
        id: "img1",
        fileName: "obsidian-landscape.png",
        artworkKey: "landscape",
        width: 480,
      );
      expect(img.markdownSyntax, "![[obsidian-landscape.png|480]]");

      final resizedSmall = img.copyWithImage(width: 20);
      expect(resizedSmall.width, ObsidianImageNode.minWidth);

      final resizedLarge = img.copyWithImage(width: 2000);
      expect(resizedLarge.width, ObsidianImageNode.maxWidth);
    });

    testWidgets("renders Start Here note with YAML Properties editor and Embeds & Media note", (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ObsidianApp(
          initialSelectedNoteId: "note-start-here",
          initialShowRibbon: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text("Properties"), findsOneWidget);
      expect(find.text("Add property"), findsOneWidget);

      await tester.pumpWidget(
        const ObsidianApp(
          initialSelectedNoteId: "note-embeds-and-media",
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text("Embeds & Media"), findsWidgets);
    });

    testWidgets("typing --- on line 1 of a blank note creates YAML Properties with a focused empty row", (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final note = ObsidianNote(
        id: "note-blank-props",
        title: "Architecture Notes",
        document: MutableDocument(
          nodes: [
            ParagraphNode(id: "p0", text: AttributedText()),
          ],
        ),
      );
      final tab = ObsidianEditorTab(id: "tab-blank-props", noteId: note.id);
      final controller = ObsidianEditorPaneController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ObsidianEditorPane(
              paneId: "pane-blank-props",
              tab: tab,
              note: note,
              allNotes: [note],
              theme: ObsidianThemeData.dark,
              controller: controller,
              showViewHeader: false,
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

      expect(find.text("Properties"), findsNothing);

      controller.focusEditor();
      controller.editor!.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "p0", nodePosition: TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pump();

      for (final ch in ["-", "-", "-"]) {
        controller.editor!.execute([
          InsertPlainTextAtCaretRequest(ch),
        ]);
        await tester.pump();
      }
      await tester.pump();

      // Properties editor opens with an empty focused key/value row and removes `---` from line 1.
      expect(find.text("Properties"), findsOneWidget);
      expect(find.byKey(const Key("obsidian_new_prop_key_input")), findsOneWidget);
      expect(find.byKey(const Key("obsidian_new_prop_value_input")), findsOneWidget);
      expect((note.document.getNodeAt(0)! as ParagraphNode).text.toPlainText(), isEmpty);

      // Type `tags` and verify automatic tags type inference + commit.
      await tester.enterText(find.byKey(const Key("obsidian_new_prop_key_input")), "tags");
      await tester.pump();
      await tester.enterText(find.byKey(const Key("obsidian_new_prop_value_input")), "evergreen, architecture");
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(note.properties, hasLength(1));
      expect(note.properties.single.key, "tags");
      expect(note.properties.single.type, ObsidianPropertyType.tags);
      expect(note.properties.single.listValues, ["evergreen", "architecture"]);
      expect(note.serializeToMarkdown(), startsWith("---\ntags: [evergreen, architecture]\n---"));
    });

    testWidgets("Cmd+; / addProperty opens an empty inline row instead of inserting a stub property", (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final note = ObsidianNote(
        id: "note-cmd-semicolon",
        title: "Design Spec",
        document: MutableDocument(
          nodes: [
            ParagraphNode(id: "p0", text: AttributedText("Body copy")),
          ],
        ),
      );
      final tab = ObsidianEditorTab(id: "tab-cmd-semicolon", noteId: note.id);
      final controller = ObsidianEditorPaneController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ObsidianEditorPane(
              paneId: "pane-cmd-semicolon",
              tab: tab,
              note: note,
              allNotes: [note],
              theme: ObsidianThemeData.dark,
              controller: controller,
              showViewHeader: false,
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

      expect(find.text("Properties"), findsNothing);
      expect(note.properties, isEmpty);

      controller.addProperty();
      await tester.pump();
      await tester.pump();

      // Must NOT have inserted a hardcoded `status: draft` stub; must open empty row instead.
      expect(note.properties, isEmpty);
      expect(find.text("Properties"), findsOneWidget);
      expect(find.byKey(const Key("obsidian_new_prop_key_input")), findsOneWidget);

      // Cancelling via Escape on an empty note hides the empty Properties section again.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.text("Properties"), findsNothing);
    });
  });
}
