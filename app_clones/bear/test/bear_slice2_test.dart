import "package:bear/app.dart";
import "package:bear/editor/bear_attributions.dart";
import "package:bear/editor/bear_editor_commands.dart";
import "package:bear/editor/bear_emoji_autocomplete.dart";
import "package:bear/editor/bear_reactions.dart";
import "package:bear/editor/bear_rich_nodes.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

void main() {
  group("Bear Slice 2 — Rich Blocks & Content Surfaces", () {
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

      table = table
          .withColumnAlignment(1, TextAlign.center)
          .withColumnAlignment(2, TextAlign.right);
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

    test("BearEditorCommands handles Link Preview, Media resize, PDF toggle, Footnote, and Emoji replace", () {
      final doc = MutableDocument(
        nodes: [
          ParagraphNode(id: "p1", text: AttributedText("Hello :smi")),
        ],
      );
      final composer = MutableDocumentComposer(
        initialSelection: const DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 10)),
        ),
      );
      final editor = createDefaultDocumentEditor(document: doc, composer: composer);

      // 1. Emoji search & replacement
      const trigger = BearEmojiTrigger(
        nodeId: "p1",
        colonOffset: 6,
        endOffset: 10,
        query: "smi",
      );
      final matches = searchBearEmojis(trigger.query);
      expect(matches, isNotEmpty);
      expect(matches.first.emoji, "😃");

      BearEditorCommands.replaceEmojiTrigger(editor, trigger, matches.first);
      expect((doc.getNodeById("p1")! as ParagraphNode).text.toPlainText(), "Hello 😃");

      // 2. Footnote insertion + bidirectional jump
      BearEditorCommands.insertFootnote(editor);
      final p1 = doc.getNodeById("p1")! as ParagraphNode;
      expect(p1.text.toPlainText(), contains("¹"));
      expect(
        p1.text.getAttributionSpansInRange(
          attributionFilter: (a) => a == const BearFootnoteRefAttribution(number: 1),
          range: SpanRange(0, p1.text.length - 1),
        ),
        isNotEmpty,
      );
      final footnoteNode = doc.whereType<BearFootnoteDefinitionNode>().single;
      expect(footnoteNode.number, 1);
      expect(composer.selection?.extent.nodeId, footnoteNode.id);

      BearEditorCommands.jumpToFootnoteReference(editor, 1);
      expect(composer.selection?.extent.nodeId, "p1");
      BearEditorCommands.jumpToFootnoteDefinition(editor, 1);
      expect(composer.selection?.extent.nodeId, footnoteNode.id);

      // 3. Link Preview insert, update, and revert to inline link
      BearEditorCommands.insertLinkPreview(editor, title: "Bear Notes", url: "https://bear.app");
      final preview = doc.whereType<BearLinkPreviewNode>().single;
      expect(preview.displayDomain, "bear.app");

      BearEditorCommands.updateLinkPreview(
        editor,
        nodeId: preview.id,
        title: "Bear 3.0.7",
        url: "https://bear.app/blog",
      );
      expect((doc.getNodeById(preview.id)! as BearLinkPreviewNode).title, "Bear 3.0.7");

      BearEditorCommands.convertLinkPreviewToInlineLink(
        editor,
        nodeId: preview.id,
        title: "Bear Blog",
        url: "https://bear.app/blog",
      );
      expect(doc.whereType<BearLinkPreviewNode>(), isEmpty);
      final reverted = doc.getNodeById(preview.id)! as ParagraphNode;
      expect(reverted.text.toPlainText(), "Bear Blog");
      expect(
        reverted.text.hasAttributionsThroughout(
          attributions: {LinkAttribution.fromUri(Uri.parse("https://bear.app/blog"))},
          range: SpanRange(0, reverted.text.length - 1),
        ),
        isTrue,
      );

      // 4. Media resize
      BearEditorCommands.insertMedia(
        editor,
        caption: "Rocket",
        artworkKey: "spaceship_print",
      );
      final media = doc.whereType<BearMediaNode>().single;
      BearEditorCommands.updateMediaWidth(editor, nodeId: media.id, width: 310);
      expect((doc.getNodeById(media.id)! as BearMediaNode).displayWidth, 310);

      // 5. PDF toggle
      BearEditorCommands.insertPdfAttachment(editor);
      final pdf = doc.whereType<BearPdfAttachmentNode>().single;
      expect(pdf.isExpandedPreview, isFalse);
      BearEditorCommands.togglePdfPreview(editor, pdf.id);
      expect((doc.getNodeById(pdf.id)! as BearPdfAttachmentNode).isExpandedPreview, isTrue);
    });

    testWidgets("renders Bear table, PDF toggle, GIF badge, and Link Preview edit dialog in BearApp", (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const BearApp());
      await tester.pumpAndSettle();

      // Switch to Filament experiments -> verifies BearTableNode renders via Super Editor TextComponents (zero TextFields)
      await tester.tap(find.byKey(const Key("note_card_note-filament-experiments")));
      await tester.pumpAndSettle();
      Finder cellText(String text) => find.byWidgetPredicate(
            (widget) => widget is TextComponent && widget.text.toPlainText() == text,
          );
      expect(cellText("Material"), findsOneWidget);
      expect(cellText("PLA Matte"), findsOneWidget);
      expect(cellText("240°C"), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      // Switch to USA National Parks! -> verifies PDF card, Link Preview card, and GIF badge
      await tester.tap(find.byKey(const Key("note_card_note-national-parks")));
      await tester.pumpAndSettle();
      expect(find.text("Security Information"), findsOneWidget);
      expect(find.text("National Park Service — Official Guide"), findsOneWidget);
      expect(find.text("GIF"), findsOneWidget);

      // Toggle PDF card into Full-Page Preview mode
      await tester.tap(find.text("Security Information"));
      await tester.pumpAndSettle();
      expect(
        find.textContaining("Backcountry permits, bear canister requirements"),
        findsOneWidget,
      );

      // Open Edit Link dialog from Link Preview card's edit pencil
      final editPencilFinder = find.byTooltip("Edit Link Preview");
      expect(editPencilFinder, findsOneWidget);
      await tester.tap(editPencilFinder);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("bear_edit_link_dialog")), findsOneWidget);
      expect(find.byKey(const Key("bear_link_show_preview_checkbox")), findsOneWidget);

      // Uncheck Show Preview & press Done -> reverts card to inline link
      await tester.tap(find.byKey(const Key("bear_link_show_preview_checkbox")));
      await tester.pump();
      await tester.tap(find.byKey(const Key("bear_link_done_button")));
      await tester.pumpAndSettle();
      expect(find.byTooltip("Edit Link Preview"), findsNothing);
    });

    testWidgets("round-trips Link Preview <-> inline link via clickable trailing edit pencil", (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const BearApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key("note_card_note-national-parks")));
      await tester.pumpAndSettle();

      // 1. Open Edit Link from card edit pencil and hide preview -> becomes inline link
      await tester.tap(find.byTooltip("Edit Link Preview"));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("bear_link_show_preview_box")));
      await tester.pump();
      await tester.tap(find.byKey(const Key("bear_link_done_button")));
      await tester.pumpAndSettle();
      expect(find.byTooltip("Edit Link Preview"), findsNothing);

      // 2. Tap the trailing red edit pencil next to the inline link -> reopens Edit Link pre-filled
      final inlinePencil = find.byWidgetPredicate(
        (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith("bear_inline_link_edit_"),
      );
      expect(inlinePencil, findsAtLeastNWidgets(1));
      await tester.tap(inlinePencil.last);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("bear_edit_link_dialog")), findsOneWidget);

      // 3. Re-enable Show Preview & press Done -> restores the Link Preview card in place
      await tester.tap(find.byKey(const Key("bear_link_show_preview_box")));
      await tester.pump();
      await tester.tap(find.byKey(const Key("bear_link_done_button")));
      await tester.pumpAndSettle();
      expect(find.byTooltip("Edit Link Preview"), findsOneWidget);
    });
  });
}
