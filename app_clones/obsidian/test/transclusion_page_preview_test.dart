import "package:flutter/gestures.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/features/editor/obsidian_editor_pane.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_rich_nodes.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

ObsidianNote _buildReferenceNote() {
  return ObsidianNote(
    id: "note-design-system",
    title: "Design System",
    folder: "Guides",
    properties: [
      const ObsidianProperty(
        key: "tags",
        type: ObsidianPropertyType.tags,
        listValues: ["design", "tokens"],
      ),
    ],
    document: MutableDocument(
      nodes: [
        ParagraphNode(
          id: "ds-h1",
          text: AttributedText("Typography"),
          metadata: const {NodeMetadata.blockType: header2Attribution},
        ),
        ParagraphNode(
          id: "ds-p1",
          text: AttributedText("Clean sans-serif headings paired with comfortable line height."),
        ),
        TaskNode(
          id: "ds-t1",
          isComplete: true,
          text: AttributedText("Maintain 4.5:1 contrast across dark surfaces"),
        ),
        ParagraphNode(
          id: "ds-h2",
          text: AttributedText("Spacing"),
          metadata: const {NodeMetadata.blockType: header2Attribution},
        ),
        ParagraphNode(
          id: "ds-b94a",
          text: AttributedText("Use an 8px baseline grid for cards, panels, and popovers. ^grid8"),
        ),
      ],
    ),
  );
}

void main() {
  testWidgets(
    "blank-note transclusion & Page Preview lifecycle: ![[Note#Heading]] -> </> block edit -> [[Link]] Cmd+Hover preview -> Backspace",
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(640, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final sourceNote = _buildReferenceNote();
      final note = ObsidianNote(
        id: "note-transclusion-lifecycle",
        title: "Working Brief",
        document: MutableDocument(
          nodes: [
            ParagraphNode(id: "p1", text: AttributedText()),
          ],
        ),
      );
      final controller = ObsidianEditorPaneController();
      String? openedTitle;

      await tester.pumpWidget(
        MaterialApp(
          home: ObsidianTheme(
            data: ObsidianThemeData.dark,
            child: Scaffold(
              body: ObsidianEditorPane(
                paneId: "test-pane",
                tab: ObsidianEditorTab(
                  id: "test-tab",
                  noteId: note.id,
                ),
                note: note,
                allNotes: [note, sourceNote],
                theme: ObsidianThemeData.dark,
                controller: controller,
                readableLineLength: false,
                showViewHeader: false,
                showInlineTitle: false,
                showProperties: false,
                onNoteChanged: () {},
                onRenameNote: (_) {},
                onOpenNoteByTitle: (title, {openInNewTab = false}) => openedTitle = title,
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

      // 1. Type `See [[Design System]] for full specs.` to create a Live Preview wikilink.
      for (final ch in "See [[Design System]] for full specs.".split("")) {
        editor.execute([InsertPlainTextAtCaretRequest(ch)]);
        await tester.pump();
      }
      final p1 = note.document.getNodeById("p1")! as ParagraphNode;
      expect(p1.text.toPlainText(), "See Design System for full specs.");
      expect(
        p1.text.getAllAttributionsAt(5).whereType<ObsidianWikiLinkAttribution>(),
        isNotEmpty,
      );

      // 2. Press Enter and type `![[Design System#Typography]]` to create a live heading transclusion.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      for (final ch in "![[Design System#Typography]]".split("")) {
        editor.execute([InsertPlainTextAtCaretRequest(ch)]);
        await tester.pump();
      }

      expect(note.document.getNodeAt(1), isA<ObsidianTransclusionNode>());
      final transclusion = note.document.getNodeAt(1)! as ObsidianTransclusionNode;
      expect(transclusion.targetNoteTitle, "Design System");
      expect(transclusion.headingFragment, "Typography");
      expect(find.byKey(Key("obsidian_transclusion_${transclusion.id}")), findsOneWidget);
      expect(find.textContaining("Clean sans-serif headings"), findsOneWidget);
      expect(find.textContaining("Maintain 4.5:1 contrast"), findsOneWidget);
      expect(find.textContaining("8px baseline grid"), findsNothing);

      // 3. Click `</>` to reveal editable raw syntax bar, change to block transclusion `^grid8`, and submit.
      await tester.tap(find.byKey(Key("obsidian_transclusion_code_btn_${transclusion.id}")));
      await tester.pump();
      final rawInput = find.byKey(Key("obsidian_transclusion_raw_input_${transclusion.id}"));
      expect(rawInput, findsOneWidget);

      await tester.enterText(rawInput, "![[Design System#^grid8]]");
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      final blockTransclusion = note.document.getNodeAt(1)! as ObsidianTransclusionNode;
      expect(blockTransclusion.blockId, "grid8");
      expect(blockTransclusion.headingFragment, isNull);
      expect(find.textContaining("8px baseline grid"), findsOneWidget);
      expect(find.textContaining("Clean sans-serif headings"), findsNothing);

      // 4. Hover over `[[Design System]]` while holding Cmd -> anchored Page Preview card opens!
      const linkPos = DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 8));
      final layoutFinder = find.byType(SingleColumnDocumentLayout);
      final docLayout = tester.state(layoutFinder) as DocumentLayout;
      final linkRect = docLayout.getRectForPosition(linkPos)!;
      final globalLinkCenter = docLayout.getGlobalOffsetFromDocumentOffset(linkRect.center);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(10, 10));
      addTearDown(mouse.removePointer);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await mouse.moveTo(globalLinkCenter);
      await tester.pump();

      expect(find.byKey(const Key("obsidian_page_preview_card")), findsOneWidget);
      expect(find.text("#design"), findsOneWidget);
      expect(find.textContaining("Clean sans-serif headings"), findsOneWidget);

      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pump();

      // Dismiss preview via Escape.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.byKey(const Key("obsidian_page_preview_card")), findsNothing);

      // 5. Click open-source link button on transclusion -> triggers onOpenNoteByTitle.
      await tester.tap(find.byKey(Key("obsidian_transclusion_open_${transclusion.id}")));
      await tester.pump();
      expect(openedTitle, "Design System");

      // 6. Select transclusion and press Backspace -> deletes cleanly.
      await tester.tap(find.byKey(Key("obsidian_transclusion_${transclusion.id}")));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(note.document.getNodeById(transclusion.id), isNull);
    },
  );
}
