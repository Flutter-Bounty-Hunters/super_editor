import "package:bear/infrastructure/editor/bear_editor_commands.dart";
import "package:bear/infrastructure/editor/bear_reactions.dart";
import "package:bear/infrastructure/editor/document/bear_attributions.dart";
import "package:bear/infrastructure/editor/document/bear_rich_nodes.dart";
import "package:flutter_test/flutter_test.dart";
import "package:super_editor/super_editor.dart";

void main() {
  group("Markdown Editing — Live Conversion, Hide/Reveal, & Commands", () {
    Editor createBearTestEditor(MutableDocument doc) {
      final composer = MutableDocumentComposer();
      return Editor(
        editables: {
          Editor.documentKey: doc,
          Editor.composerKey: composer,
        },
        requestHandlers: List.from(defaultRequestHandlers),
        reactionPipeline: [
          const BearTodoConversionReaction(),
          const BearCodeBlockConversionReaction(),
          const BearInlineMarkdownReaction(),
          const BearTagReaction(),
          ...defaultEditorReactions,
        ],
        isHistoryEnabled: true,
      );
    }

    void typeText(Editor editor, String nodeId, int offset, String text) {
      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: offset)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
        InsertTextRequest(
          documentPosition: DocumentPosition(nodeId: nodeId, nodePosition: TextNodePosition(offset: offset)),
          textToInsert: text,
          attributions: const {},
        ),
      ]);
    }

    test(
      "converts Bear inline Markdown syntax (**bold**, _italic_, ~underline~, ~~strike~~, ==highlight==, `code`, [link](url))",
      () {
        final doc = MutableDocument(
          nodes: [ParagraphNode(id: "p1", text: AttributedText())],
        );
        final editor = createBearTestEditor(doc);

        // Bold
        typeText(editor, "p1", 0, "**bold**");
        var text = (doc.getNodeById("p1")! as TextNode).text;
        expect(text.toPlainText(), "bold");
        expect(text.getAllAttributionsAt(0), contains(boldAttribution));

        // Bear Red Underline (~text~)
        typeText(editor, "p1", text.length, " ~red~");
        text = (doc.getNodeById("p1")! as TextNode).text;
        expect(text.toPlainText(), "bold red");
        expect(text.getAllAttributionsAt(5), contains(bearUnderlineAttribution));

        // Highlight (==text==)
        typeText(editor, "p1", text.length, " ==hi==");
        text = (doc.getNodeById("p1")! as TextNode).text;
        expect(text.toPlainText(), "bold red hi");
        expect(text.getAllAttributionsAt(9), contains(bearHighlightAttribution));

        // Strikethrough (~~text~~)
        typeText(editor, "p1", text.length, " ~~old~~");
        text = (doc.getNodeById("p1")! as TextNode).text;
        expect(text.toPlainText(), "bold red hi old");
        expect(text.getAllAttributionsAt(12), contains(strikethroughAttribution));

        // Inline code (`fn`)
        typeText(editor, "p1", text.length, " `fn`");
        text = (doc.getNodeById("p1")! as TextNode).text;
        expect(text.toPlainText(), "bold red hi old fn");
        expect(text.getAllAttributionsAt(16), contains(codeAttribution));

        // Markdown link
        typeText(editor, "p1", text.length, " [Bear](https://bear.app)");
        text = (doc.getNodeById("p1")! as TextNode).text;
        expect(text.toPlainText(), "bold red hi old fn Bear");
        expect(
          text.getAllAttributionsAt(19).any((a) => a is LinkAttribution && a.plainTextUri == "https://bear.app"),
          isTrue,
        );
      },
    );

    test("reveals muted Markdown delimiters on caret entry and collapses cleanly on caret exit", () {
      final boldPhrase = AttributedText(
        "my new 3D printer",
        AttributedSpans(
          attributions: [
            const SpanMarker(attribution: boldAttribution, offset: 7, markerType: SpanMarkerType.start),
            const SpanMarker(attribution: boldAttribution, offset: 16, markerType: SpanMarkerType.end),
          ],
        ),
      );
      final doc = MutableDocument(
        nodes: [
          ParagraphNode(id: "p1", text: boldPhrase),
          ParagraphNode(id: "p2", text: AttributedText("Next line")),
        ],
      );
      final editor = createBearTestEditor(doc);
      final revealController = BearMarkdownRevealController(editor: editor);
      addTearDown(revealController.dispose);

      // Move caret to end of "3D printer" (offset 17) -> reveals `my new **3D printer**|`
      editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 17)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);

      final revealed = (doc.getNodeById("p1")! as TextNode).text;
      expect(revealed.toPlainText(), "my new **3D printer**");
      expect(revealed.getAllAttributionsAt(7).any((a) => a is BearMarkdownSyntaxAttribution), isTrue);
      expect(revealed.getAllAttributionsAt(9), contains(boldAttribution));
      expect((editor.composer.selection!.extent.nodePosition as TextNodePosition).offset, 21);

      // Move caret to p2 -> delimiters collapse cleanly, bold attribution stays intact.
      editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "p2", nodePosition: TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);

      final collapsed = (doc.getNodeById("p1")! as TextNode).text;
      expect(collapsed.toPlainText(), "my new 3D printer");
      expect(collapsed.getAllAttributionsAt(7), contains(boldAttribution));
      expect(collapsed.getAllAttributionsAt(7).any((a) => a is BearMarkdownSyntaxAttribution), isFalse);
    });

    test("converts `- [ ] ` to TaskNode, ```py  to Code Block, and supports BearEditorCommands", () {
      final doc = MutableDocument(
        nodes: [
          ParagraphNode(id: "p1", text: AttributedText()),
          ParagraphNode(id: "p2", text: AttributedText()),
          ParagraphNode(id: "p3", text: AttributedText("Hello world")),
        ],
      );
      final editor = createBearTestEditor(doc);

      // Todo trigger
      typeText(editor, "p1", 0, "- [ ] ");
      expect(doc.getNodeById("p1"), isA<TaskNode>());
      expect((doc.getNodeById("p1")! as TaskNode).isComplete, isFalse);

      // Toggle todo completion via command
      BearEditorCommands.toggleTaskCompletion(editor);
      expect((doc.getNodeById("p1")! as TaskNode).isComplete, isTrue);

      // Code fence trigger with language
      typeText(editor, "p2", 0, "```py ");
      final codeNode = doc.getNodeById("p2")! as ParagraphNode;
      expect(codeNode.getMetadataValue(NodeMetadata.blockType), codeAttribution);
      expect(codeNode.metadata[bearCodeLanguageMetadataKey], "py");

      // Heading toggle + Blockquote + HR commands
      editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "p3", nodePosition: TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      BearEditorCommands.setHeadingLevel(editor, 2);
      expect(BearEditorCommands.headingLevelForNode(doc.getNodeById("p3")!), 2);

      BearEditorCommands.toggleBlockquote(editor);
      expect((doc.getNodeById("p3")! as ParagraphNode).getMetadataValue(NodeMetadata.blockType), blockquoteAttribution);

      final beforeCount = doc.nodeCount;
      BearEditorCommands.insertHorizontalRule(editor);
      expect(doc.nodeCount, beforeCount + 2);
      expect(doc.getNodeAt(doc.getNodeIndexById("p3") + 1), isA<HorizontalRuleNode>());
    });

    test("BearIgnoreInCodeBlockReaction prevents Markdown/header/dash conversion inside code blocks", () {
      final doc = MutableDocument(
        nodes: [
          ParagraphNode(id: "p1", text: AttributedText()),
        ],
      );
      final composer = MutableDocumentComposer();
      final editor = Editor(
        editables: {
          Editor.documentKey: doc,
          Editor.composerKey: composer,
        },
        requestHandlers: List.from(defaultRequestHandlers),
        reactionPipeline: [
          const BearIgnoreInCodeBlockReaction(BearTodoConversionReaction()),
          const BearIgnoreInCodeBlockReaction(BearCodeBlockConversionReaction()),
          const BearIgnoreInCodeBlockReaction(BearInlineMarkdownReaction()),
          const BearIgnoreInCodeBlockReaction(BearTagReaction()),
          for (final reaction in defaultEditorReactions.whereType<EditReaction>())
            if (reaction is UpdateComposerTextStylesReaction ||
                reaction is UpdateSubTaskIndentAfterTaskDeletionReaction)
              reaction
            else
              BearIgnoreInCodeBlockReaction(reaction),
        ],
        isHistoryEnabled: true,
      );

      // Convert p1 into a Python fenced code block
      typeText(editor, "p1", 0, "```py ");
      expect((doc.getNodeById("p1")! as ParagraphNode).getMetadataValue(NodeMetadata.blockType), codeAttribution);

      // Typing a Python comment `# comment` must NOT convert the code block to H1
      for (final ch in "# comment\n--flag **raw**".split("")) {
        if (ch == "\n") {
          editor.execute([InsertNewlineAtCaretRequest()]);
        } else {
          editor.execute([InsertPlainTextAtCaretRequest(ch)]);
        }
      }

      final codeNode = doc.getNodeById("p1")! as ParagraphNode;
      expect(codeNode.getMetadataValue(NodeMetadata.blockType), codeAttribution);
      expect(codeNode.text.toPlainText(), "# comment\n--flag **raw**");
      expect(codeNode.text.getAllAttributionsAt(19), isNot(contains(boldAttribution)));

      // Double-Enter at end of trailing code block exits into a new empty paragraph below
      editor
        ..execute([InsertNewlineAtCaretRequest()])
        ..execute([InsertNewlineAtCaretRequest()]);
      expect(doc.nodeCount, 2);
      final afterNode = doc.last as ParagraphNode;
      expect(afterNode.getMetadataValue(NodeMetadata.blockType), paragraphAttribution);
      expect(composer.selection?.extent.nodeId, afterNode.id);
    });

    test("BearInlineMarkdownReaction converts [^1] into superscript ref + footnote definition with bidirectional jump", () {
      final doc = MutableDocument(
        nodes: [
          ParagraphNode(id: "p1", text: AttributedText()),
        ],
      );
      final editor = createBearTestEditor(doc);

      typeText(editor, "p1", 0, "Arctic sea ice.[^1]");

      // p1 now ends with superscript `¹` attributed with BearFootnoteRefAttribution(1)
      final p1 = doc.getNodeById("p1")! as ParagraphNode;
      expect(p1.text.toPlainText(), "Arctic sea ice.¹");
      expect(
        p1.text.getAllAttributionsAt(p1.text.length - 1),
        contains(const BearFootnoteRefAttribution(number: 1)),
      );

      // A matching BearFootnoteDefinitionNode(1) was appended & focused
      expect(doc.nodeCount, 2);
      final def = doc.last as BearFootnoteDefinitionNode;
      expect(def.number, 1);
      expect(editor.composer.selection?.extent.nodeId, def.id);

      // Type into the definition, jump back to inline ref, then jump forward to definition
      editor.execute([const InsertPlainTextAtCaretRequest("Up to 25 km offshore.")]);
      expect((doc.last as BearFootnoteDefinitionNode).text.toPlainText(), "Up to 25 km offshore.");

      BearEditorCommands.jumpToFootnoteReference(editor, 1);
      expect(editor.composer.selection?.extent.nodeId, "p1");
      expect((editor.composer.selection!.extent.nodePosition as TextNodePosition).offset, p1.text.length);

      BearEditorCommands.jumpToFootnoteDefinition(editor, 1);
      expect(editor.composer.selection?.extent.nodeId, def.id);
    });
  });
}
