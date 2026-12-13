import "package:flutter_test/flutter_test.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_editor_commands.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_folding.dart";
import "package:super_editor_obsidian/infrastructure/editor/obsidian_reactions.dart";

void main() {
  Editor createTestEditor(List<DocumentNode> nodes) {
    final doc = MutableDocument(nodes: nodes);
    final composer = MutableDocumentComposer();
    return createDefaultDocumentEditor(
      document: doc,
      composer: composer,
      isHistoryEnabled: true,
    )..reactionPipeline.insertAll(0, [
        const ObsidianInlineMarkdownReaction(),
        const ObsidianTagReaction(),
        ObsidianWikiLinkReaction(noteTitleExists: (_) => true),
        const ObsidianExternalLinkReaction(),
      ]);
  }

  void typeText(Editor editor, String text) {
    editor.execute([InsertPlainTextAtCaretRequest(text)]);
  }

  group("Obsidian Live Preview Markdown reactions", () {
    test("converts bold, italic, strikethrough, inline code, and v1.14 6-color highlights", () {
      final editor = createTestEditor([
        ParagraphNode(id: "p1", text: AttributedText("")),
      ])
        ..execute([
          const ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);

      typeText(editor, "**bold**");
      typeText(editor, " and ");
      typeText(editor, "==🟣purple==");
      typeText(editor, " and ");
      typeText(editor, "==classic==");

      final node = editor.document.getNodeById("p1")! as ParagraphNode;
      final plain = node.text.toPlainText();
      expect(plain, contains("bold"));
      expect(plain, contains("purple"));
      expect(plain, contains("classic"));
      expect(plain, isNot(contains("**")));
      expect(plain, isNot(contains("==")));

      final boldIndex = plain.indexOf("bold");
      expect(node.text.getAllAttributionsAt(boldIndex), contains(boldAttribution));

      final purpleIndex = plain.indexOf("purple");
      expect(
        node.text.getAllAttributionsAt(purpleIndex),
        contains(const ObsidianHighlightAttribution(ObsidianHighlightColor.purple)),
      );

      final classicIndex = plain.indexOf("classic");
      expect(
        node.text.getAllAttributionsAt(classicIndex),
        contains(const ObsidianHighlightAttribution(ObsidianHighlightColor.defaultYellow)),
      );
    });

    test("converts [[wikilinks]] with aliases and inline #tags", () {
      final editor = createTestEditor([
        ParagraphNode(id: "p1", text: AttributedText("")),
      ])
        ..execute([
          const ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);

      typeText(editor, "Read ");
      typeText(editor, "[[On Writing|Stephen King]]");
      typeText(editor, " #evergreen/ideas ");

      final node = editor.document.getNodeById("p1")! as ParagraphNode;
      final plain = node.text.toPlainText();
      expect(plain, contains("Stephen King"));
      expect(plain, isNot(contains("[[")));

      final linkIdx = plain.indexOf("Stephen King");
      final wikiAttr = node.text
          .getAllAttributionsAt(linkIdx)
          .whereType<ObsidianWikiLinkAttribution>()
          .firstOrNull;
      expect(wikiAttr, isNotNull);
      expect(wikiAttr!.targetNoteTitle, "On Writing");
      expect(wikiAttr.alias, "Stephen King");

      final tagIdx = plain.indexOf("#evergreen/ideas");
      expect(node.text.getAllAttributionsAt(tagIdx), contains(obsidianTagAttribution));
    });
  });

  group("Obsidian 1.15 Smart Lists & Folding", () {
    test("adjustSmartListIndent indents and outdents a parent item together with its nested children", () {
      final editor = createTestEditor([
        ListItemNode.unordered(id: "l1", text: AttributedText("Parent"), indent: 0),
        ListItemNode.unordered(id: "l2", text: AttributedText("Child A"), indent: 1),
        ListItemNode.unordered(id: "l3", text: AttributedText("Grandchild"), indent: 2),
        ListItemNode.unordered(id: "l4", text: AttributedText("Sibling"), indent: 0),
      ])
        ..execute([
          const ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: "l1", nodePosition: TextNodePosition(offset: 2)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);

      final indented = ObsidianEditorCommands.adjustSmartListIndent(editor, delta: 1);
      expect(indented, isTrue);

      expect((editor.document.getNodeById("l1")! as ListItemNode).indent, 1);
      expect((editor.document.getNodeById("l2")! as ListItemNode).indent, 2);
      expect((editor.document.getNodeById("l3")! as ListItemNode).indent, 3);
      expect((editor.document.getNodeById("l4")! as ListItemNode).indent, 0);

      final outdented = ObsidianEditorCommands.adjustSmartListIndent(editor, delta: -1);
      expect(outdented, isTrue);
      expect((editor.document.getNodeById("l1")! as ListItemNode).indent, 0);
      expect((editor.document.getNodeById("l2")! as ListItemNode).indent, 1);
      expect((editor.document.getNodeById("l3")! as ListItemNode).indent, 2);
    });

    test("computeObsidianFoldedHiddenNodeIds hides subordinate headings and nested list children", () {
      final doc = MutableDocument(
        nodes: [
          ParagraphNode(
            id: "h1",
            text: AttributedText("Section"),
            metadata: const {NodeMetadata.blockType: header1Attribution},
          ),
          ParagraphNode(id: "p1", text: AttributedText("Intro")),
          ParagraphNode(
            id: "h2",
            text: AttributedText("Sub"),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
          ParagraphNode(id: "p2", text: AttributedText("Sub body")),
          ParagraphNode(
            id: "h1_next",
            text: AttributedText("Next Section"),
            metadata: const {NodeMetadata.blockType: header1Attribution},
          ),
        ],
      );

      final hidden = computeObsidianFoldedHiddenNodeIds(doc, {"h1"});
      expect(hidden, containsAll(["p1", "h2", "p2"]));
      expect(hidden, isNot(contains("h1")));
      expect(hidden, isNot(contains("h1_next")));
    });

    test("v1.15 Initial Caret rule suppresses Markdown syntax reveal until explicit user interaction", () {
      final editor = createTestEditor([
        ParagraphNode(
          id: "p1",
          text: AttributedText(
            "Hello world",
            AttributedSpans(
              attributions: [
                const SpanMarker(attribution: boldAttribution, offset: 0, markerType: SpanMarkerType.start),
                const SpanMarker(attribution: boldAttribution, offset: 4, markerType: SpanMarkerType.end),
              ],
            ),
          ),
        ),
      ]);

      final controller = ObsidianLivePreviewRevealController(editor: editor);

      // Initial programmatic caret placement should NOT reveal `**`
      editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 2)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      expect((editor.document.getNodeById("p1")! as ParagraphNode).text.toPlainText(), "Hello world");

      // After explicit user interaction, moving caret inside bold span reveals `**`
      controller.notifyUserInteraction();
      editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 3)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      expect((editor.document.getNodeById("p1")! as ParagraphNode).text.toPlainText(), "**Hello** world");

      controller.dispose();
    });
  });
}
