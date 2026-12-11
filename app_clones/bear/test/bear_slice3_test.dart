import "package:bear/app.dart";
import "package:bear/domain/sample_notes.dart";
import "package:bear/editor/bear_attributions.dart";
import "package:bear/editor/bear_autocomplete_popovers.dart";
import "package:bear/editor/bear_callout_component.dart";
import "package:bear/editor/bear_editor_commands.dart";
import "package:bear/editor/bear_find_bar.dart";
import "package:bear/editor/bear_folding.dart";
import "package:bear/editor/bear_info_panel.dart";
import "package:bear/editor/bear_reactions.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

void main() {
  group("Bear Slice 3 — Power Writing Tools & Knowledge Graph", () {
    test("BearCalloutConversionReaction converts > [!TYPE] syntax into BearCalloutNode", () {
      for (final type in BearCalloutType.values) {
        final doc = MutableDocument(
          nodes: [
            ParagraphNode(id: "p1", text: AttributedText("> [!${type.markdownTag}]")),
          ],
        );
        final composer = MutableDocumentComposer(
          initialSelection: DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "p1",
              nodePosition: TextNodePosition(offset: "> [!${type.markdownTag}]".length),
            ),
          ),
        );
        createDefaultDocumentEditor(document: doc, composer: composer)
          ..reactionPipeline.add(const BearCalloutConversionReaction())
          ..execute([
            InsertTextRequest(
              documentPosition: DocumentPosition(
                nodeId: "p1",
                nodePosition: TextNodePosition(offset: "> [!${type.markdownTag}]".length),
              ),
              textToInsert: " ",
              attributions: const {},
            ),
          ]);

        final callout = doc.whereType<BearCalloutNode>().single;
        expect(callout.calloutType, type);
      }
    });

    test("bearCalloutNewlineRequestHandler supports multi-line callouts and exits on double Return or empty callout", () {
      // 1. Trailing callout with text: single Return inserts `\n`, second Return exits to a new empty paragraph.
      final doc = MutableDocument(
        nodes: [
          BearCalloutNode(
            id: "c1",
            calloutType: BearCalloutType.note,
            text: AttributedText("First line"),
          ),
        ],
      );
      final composer = MutableDocumentComposer(
        initialSelection: const DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "c1",
            nodePosition: TextNodePosition(offset: 10),
          ),
        ),
      );
      final editor = Editor(
        editables: {
          Editor.documentKey: doc,
          Editor.composerKey: composer,
        },
        requestHandlers: [
          bearCalloutNewlineRequestHandler,
          ...defaultRequestHandlers,
        ],
      );

      // Single Return at end inserts a newline inside the callout.
      editor.execute([InsertNewlineAtCaretRequest()]);
      expect(doc.nodeCount, 1);
      final afterFirstReturn = doc.getNodeById("c1")! as BearCalloutNode;
      expect(afterFirstReturn.text.toPlainText(), "First line\n");
      expect(
        composer.selection,
        const DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "c1",
            nodePosition: TextNodePosition(offset: 11),
          ),
        ),
      );

      // Second Return on the empty trailing line strips `\n` and exits into a new empty ParagraphNode beneath.
      editor.execute([InsertNewlineAtCaretRequest("p_after")]);
      expect(doc.nodeCount, 2);
      expect((doc.getNodeAt(0)! as BearCalloutNode).text.toPlainText(), "First line");
      final newParagraph = doc.getNodeAt(1)! as ParagraphNode;
      expect(newParagraph.id, "p_after");
      expect(newParagraph.text.toPlainText(), isEmpty);
      expect(
        composer.selection,
        const DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "p_after",
            nodePosition: TextNodePosition(offset: 0),
          ),
        ),
      );

      // 2. Return in the middle of a callout splits the line at the caret offset.
      editor.execute([
        ChangeSelectionRequest(
          const DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: "c1",
              nodePosition: TextNodePosition(offset: 5),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
        InsertNewlineAtCaretRequest(),
      ]);
      expect((doc.getNodeById("c1")! as BearCalloutNode).text.toPlainText(), "First\n line");
      expect(
        composer.selection,
        const DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "c1",
            nodePosition: TextNodePosition(offset: 6),
          ),
        ),
      );

      // 3. Return inside an empty (title-only) callout immediately exits into a new empty paragraph below.
      final emptyDoc = MutableDocument(
        nodes: [
          BearCalloutNode(
            id: "c_empty",
            calloutType: BearCalloutType.tip,
            text: AttributedText(),
          ),
        ],
      );
      final emptyComposer = MutableDocumentComposer(
        initialSelection: const DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "c_empty",
            nodePosition: TextNodePosition(offset: 0),
          ),
        ),
      );
      final emptyEditor = Editor(
        editables: {
          Editor.documentKey: emptyDoc,
          Editor.composerKey: emptyComposer,
        },
        requestHandlers: [
          bearCalloutNewlineRequestHandler,
          ...defaultRequestHandlers,
        ],
      );
      emptyEditor.execute([InsertNewlineAtCaretRequest("p_from_empty")]);
      expect(emptyDoc.nodeCount, 2);
      expect(emptyDoc.getNodeAt(1), isA<ParagraphNode>());
      expect(emptyDoc.getNodeAt(1)!.id, "p_from_empty");
      expect(
        emptyComposer.selection,
        const DocumentSelection.collapsed(
          position: DocumentPosition(
            nodeId: "p_from_empty",
            nodePosition: TextNodePosition(offset: 0),
          ),
        ),
      );
    });

    test("computeBearFoldedHiddenNodeIds folds headings and nested list items accurately", () {
      final doc = MutableDocument(
        nodes: [
          ParagraphNode(
            id: "h1",
            text: AttributedText("Title"),
            metadata: const {NodeMetadata.blockType: header1Attribution},
          ),
          ParagraphNode(
            id: "h2a",
            text: AttributedText("Section A"),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
          ParagraphNode(id: "p1", text: AttributedText("Body A")),
          ParagraphNode(
            id: "h3a",
            text: AttributedText("Sub A"),
            metadata: const {NodeMetadata.blockType: header3Attribution},
          ),
          ParagraphNode(id: "p2", text: AttributedText("Sub Body")),
          ParagraphNode(
            id: "h2b",
            text: AttributedText("Section B"),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
          ListItemNode.unordered(id: "l0", text: AttributedText("Parent"), indent: 0),
          ListItemNode.unordered(id: "l1", text: AttributedText("Child"), indent: 1),
          ListItemNode.unordered(id: "l2", text: AttributedText("Grandchild"), indent: 2),
          ListItemNode.unordered(id: "l3", text: AttributedText("Sibling"), indent: 0),
        ],
      );

      // Folding H2A hides p1, h3a, p2 — stops at sibling H2B.
      final hiddenHeading = computeBearFoldedHiddenNodeIds(doc, const {"h2a"});
      expect(hiddenHeading, {"p1", "h3a", "p2"});
      expect(hiddenHeading.contains("h2b"), isFalse);

      // Folding list parent l0 hides l1 & l2 — stops at sibling l3.
      final hiddenList = computeBearFoldedHiddenNodeIds(doc, const {"l0"});
      expect(hiddenList, {"l1", "l2"});
      expect(hiddenList.contains("l3"), isFalse);

      expect(bearNodeCanFold(doc, doc.getNodeById("h2a")!), isTrue);
      expect(bearNodeCanFold(doc, doc.getNodeById("l0")!), isTrue);
      expect(bearNodeCanFold(doc, doc.getNodeById("l3")!), isFalse);
    });

    test("findBearDocumentMatches + replaceFindMatch + replaceAllFindMatches support case toggle", () {
      final doc = MutableDocument(
        nodes: [
          ParagraphNode(id: "p1", text: AttributedText("Bear writes notes. bear loves markdown.")),
          ParagraphNode(id: "p2", text: AttributedText("Another BEAR line.")),
        ],
      );
      final composer = MutableDocumentComposer();
      final editor = createDefaultDocumentEditor(document: doc, composer: composer);

      final insensitive = findBearDocumentMatches(doc, "bear");
      expect(insensitive.length, 3);

      final sensitive = findBearDocumentMatches(doc, "Bear", caseSensitive: true);
      expect(sensitive.length, 1);
      expect(sensitive.first.nodeId, "p1");
      expect(sensitive.first.start, 0);

      BearEditorCommands.replaceFindMatch(editor, sensitive.first, "SuperBear");
      expect((doc.getNodeById("p1")! as ParagraphNode).text.toPlainText(), "SuperBear writes notes. bear loves markdown.");

      final remaining = findBearDocumentMatches(doc, "bear");
      BearEditorCommands.replaceAllFindMatches(editor, remaining, "Bear3");
      expect((doc.getNodeById("p1")! as ParagraphNode).text.toPlainText(), "SuperBear3 writes notes. Bear3 loves markdown.");
      expect((doc.getNodeById("p2")! as ParagraphNode).text.toPlainText(), "Another Bear3 line.");
    });

    test("searchBearTags, searchBearWikiLinks (with /Heading), and BearWikiLinkReaction work end-to-end", () {
      final notes = createInitialBearNotes();
      final tags = notes.expand((n) => n.tags).toSet().toList()..sort();

      final tagMatches = searchBearTags(tags, "hobby");
      expect(tagMatches, isNotEmpty);
      expect(tagMatches.every((t) => t.toLowerCase().contains("hobby")), isTrue);

      final noteMatches = searchBearWikiLinks(notes, "filament");
      expect(noteMatches, isNotEmpty);
      expect(noteMatches.first.noteTitle, "Filament experiments");

      final headingMatches = searchBearWikiLinks(notes, "My 3D printing journal/");
      expect(headingMatches.length, greaterThan(1));
      expect(headingMatches.any((c) => c.heading != null), isTrue);

      // Verify backlinks scan discovers cross-note links from sample notes
      final heroNote = notes.firstWhere((n) => n.id == "note-3d-printing-journal");
      final backlinks = findBearBacklinks(heroNote, notes);
      expect(backlinks, isNotEmpty);

      // Verify BearWikiLinkReaction styles typed [[Note/Heading]]
      final doc = MutableDocument(
        nodes: [
          ParagraphNode(id: "p1", text: AttributedText("See [[Filament experiments/Notes]")),
        ],
      );
      final composer = MutableDocumentComposer();
      createDefaultDocumentEditor(document: doc, composer: composer)
        ..reactionPipeline.add(const BearWikiLinkReaction())
        ..execute([
          InsertTextRequest(
            documentPosition: const DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 33)),
            textToInsert: "]",
            attributions: const {},
          ),
        ]);

      final p1 = doc.getNodeById("p1")! as ParagraphNode;
      final wikiAttrs = p1.text.getAllAttributionsAt(8).whereType<BearWikiLinkAttribution>().toList();
      expect(wikiAttrs, hasLength(1));
      expect(wikiAttrs.first.targetNoteTitle, "Filament experiments");
      expect(wikiAttrs.first.heading, "Notes");
    });

    testWidgets("renders all 5 Callouts, 3-Tab Info Panel, Folding, Find & Replace, and Typewriter Mode in BearApp", (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const BearApp());
      await tester.pumpAndSettle();

      // 1. Open Callouts showcase note and verify all 5 Callout types render
      await tester.tap(find.byKey(const Key("note_card_note-callouts-showcase")));
      await tester.pumpAndSettle();
      expect(find.text("Note"), findsOneWidget);
      expect(find.text("Tip"), findsOneWidget);
      expect(find.text("Important"), findsOneWidget);
      expect(find.text("Warning"), findsOneWidget);
      expect(find.text("Caution"), findsOneWidget);

      // 2. Switch to hero note and verify 3-Tab Info Panel (Statistics | TOC | Backlinks)
      await tester.tap(find.byKey(const Key("note_card_note-3d-printing-journal")));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key("bear_info_button")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("bear_quick_info_popover")), findsOneWidget);
      expect(find.text("Statistics"), findsOneWidget);

      // Switch to Table Of Contents tab and tap "Print queue" to jump & focus
      await tester.tap(find.byKey(const Key("bear_info_tab_toc")));
      await tester.pumpAndSettle();
      expect(find.text("Table Of Contents"), findsOneWidget);
      final tocItem = find.byKey(const Key("bear_toc_item_h2_print_queue"));
      expect(tocItem, findsOneWidget);
      await tester.tap(tocItem);
      await tester.pumpAndSettle();

      // Switch to Backlinks tab and tap a backlink to jump to the linking note
      await tester.tap(find.byKey(const Key("bear_info_tab_backlinks")));
      await tester.pumpAndSettle();
      expect(find.text("Backlinks"), findsOneWidget);
      final backlinkCard = find.byKey(const Key("bear_backlink_note-filament-experiments"));
      expect(backlinkCard, findsOneWidget);
      await tester.tap(backlinkCard);
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate((widget) => widget is TextComponent && widget.text.toPlainText() == "PLA Matte"),
        findsOneWidget,
      );

      // 3. Switch back to hero note, focus "Print queue" via TOC, and verify Section Folding
      await tester.tap(find.byKey(const Key("note_card_note-3d-printing-journal")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("bear_info_button")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("bear_info_tab_toc")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("bear_toc_item_h2_print_queue")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("bear_info_button")));
      await tester.pumpAndSettle();

      final foldChevron = find.byKey(const Key("bear_fold_chevron_h2_print_queue"));
      expect(foldChevron, findsOneWidget);
      await tester.tap(foldChevron);
      await tester.pumpAndSettle();
      final foldedPill = find.byKey(const Key("bear_folded_pill_h2_print_queue"));
      expect(foldedPill, findsOneWidget);

      // Unfold by clicking the `···` pill
      await tester.tap(foldedPill);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("bear_folded_pill_h2_print_queue")), findsNothing);

      // 4. Open Find & Replace via Editor ⋮ overflow menu and test live search + match counter
      await tester.tap(find.byKey(const Key("bear_more_button")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Find & Replace"));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("bear_find_replace_bar")), findsOneWidget);
      expect(find.byKey(const Key("bear_replace_input")), findsOneWidget);

      await tester.enterText(find.byKey(const Key("bear_find_input")), "print");
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("bear_find_counter")), findsOneWidget);
      final counterText = tester.widget<Text>(find.byKey(const Key("bear_find_counter"))).data!;
      expect(counterText, startsWith("1/"));

      // Close Find bar
      await tester.tap(find.byKey(const Key("bear_find_close")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("bear_find_replace_bar")), findsNothing);

      // 5. Toggle Typewriter Mode from Editor ⋮ overflow menu
      expect(find.byKey(const Key("bear_typewriter_mode_active")), findsNothing);
      await tester.tap(find.byKey(const Key("bear_more_button")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Typewriter Mode"));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("bear_typewriter_mode_active")), findsOneWidget);
    });
  });
}
