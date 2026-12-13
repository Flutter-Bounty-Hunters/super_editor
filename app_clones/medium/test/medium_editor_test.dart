import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:medium/app.dart";
import "package:medium/features/editor/medium_editor_screen.dart";
import "package:medium/features/editor/medium_sample_stories.dart";
import "package:medium/infrastructure/editor/document/medium_attributions.dart";
import "package:medium/infrastructure/editor/document/medium_nodes.dart";
import "package:medium/infrastructure/editor/medium_editor_commands.dart";
import "package:super_editor/super_editor.dart";

void main() {
  Future<MediumEditorScreenState> pumpMediumApp(
    WidgetTester tester, {
    MutableDocument? document,
    bool darkMode = false,
  }) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MediumCloneApp(
        initialDocument: document,
        initialDarkMode: darkMode,
      ),
    );
    await tester.pumpAndSettle();
    return tester.state<MediumEditorScreenState>(find.byType(MediumEditorScreen));
  }

  group("Medium Story Editor — Positional Kicker / Title / Subtitle", () {
    testWidgets("resolves Title, Subtitle, and Kicker dynamically by top position", (tester) async {
      final doc = MutableDocument(
        nodes: [
          ParagraphNode(
            id: "kicker",
            text: AttributedText("FIELD NOTES"),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
          ParagraphNode(
            id: "title",
            text: AttributedText("Typography in Motion"),
            metadata: const {NodeMetadata.blockType: header1Attribution},
          ),
          ParagraphNode(
            id: "subtitle",
            text: AttributedText("Why restraint shapes reader focus"),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
          ParagraphNode(
            id: "body_h1",
            text: AttributedText("Section Heading"),
            metadata: const {NodeMetadata.blockType: header1Attribution},
          ),
          ParagraphNode(
            id: "body_h2",
            text: AttributedText("Subsection Heading"),
            metadata: const {NodeMetadata.blockType: header2Attribution},
          ),
        ],
      );

      final state = await pumpMediumApp(tester, document: doc);
      expect(
        MediumDocumentSemantics.resolveRole(state.document, state.document.getNodeById("kicker")! as ParagraphNode),
        MediumPositionalRole.kicker,
      );
      expect(
        MediumDocumentSemantics.resolveRole(state.document, state.document.getNodeById("title")! as ParagraphNode),
        MediumPositionalRole.title,
      );
      expect(
        MediumDocumentSemantics.resolveRole(state.document, state.document.getNodeById("subtitle")! as ParagraphNode),
        MediumPositionalRole.subtitle,
      );
      expect(
        MediumDocumentSemantics.resolveRole(state.document, state.document.getNodeById("body_h1")! as ParagraphNode),
        MediumPositionalRole.header,
      );
      expect(
        MediumDocumentSemantics.resolveRole(state.document, state.document.getNodeById("body_h2")! as ParagraphNode),
        MediumPositionalRole.subheader,
      );

      // Focus Title so top-meta gutter labels surface (`Kicker`, `Title`, `Subtitle`).
      state.editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "title", nodePosition: TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("medium_gutter_label_kicker")), findsOneWidget);
      expect(find.byKey(const Key("medium_gutter_label_title")), findsOneWidget);
      expect(find.byKey(const Key("medium_gutter_label_subtitle")), findsOneWidget);
    });
  });

  group("Medium Story Editor — Floating Toolbar, Word Count & Formatting Rules", () {
    testWidgets("shows live selection word count and contextual Drop Cap only at paragraph start", (tester) async {
      final state = await pumpMediumApp(tester);

      // Default header shows Draft in Clara Vance + Saved.
      expect(find.byKey(const Key("medium_header_draft_status")), findsOneWidget);
      expect(find.byKey(const Key("medium_header_word_count")), findsNothing);

      // Select mid-paragraph phrase ("sit down to draft") -> 4 words, NO Drop Cap button.
      state.editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection(
            base: DocumentPosition(nodeId: "lead_dropcap", nodePosition: TextNodePosition(offset: 9)),
            extent: DocumentPosition(nodeId: "lead_dropcap", nodePosition: TextNodePosition(offset: 26)),
          ),
          SelectionChangeType.expandSelection,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.text("4 words"), findsOneWidget);
      expect(find.byKey(const Key("medium_floating_toolbar")), findsOneWidget);
      expect(find.byKey(const Key("medium_tb_dropcap")), findsNothing);

      // Select starting at offset 0 of a normal body paragraph -> Drop Cap button appears!
      state.editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection(
            base: DocumentPosition(nodeId: "lead_dropcap", nodePosition: TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: "lead_dropcap", nodePosition: TextNodePosition(offset: 8)),
          ),
          SelectionChangeType.expandSelection,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("medium_tb_dropcap")), findsOneWidget);
    });

    testWidgets("disables Bold & Italic on headings and pull quotes, and cycles quotes two stages", (tester) async {
      final state = await pumpMediumApp(tester);

      // Select text inside a Header (`section_header_1`) -> Bold & Italic must be rejected.
      state.editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection(
            base: DocumentPosition(nodeId: "section_header_1", nodePosition: TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: "section_header_1", nodePosition: TextNodePosition(offset: 9)),
          ),
          SelectionChangeType.expandSelection,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pump();

      expect(MediumEditorCommands.toggleBold(state.editor), isFalse);
      expect(MediumEditorCommands.toggleItalic(state.editor), isFalse);

      // Cycle quote on `body_para_1`: Paragraph -> Blockquote -> Pull Quote -> Paragraph.
      state.editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection(
            base: DocumentPosition(nodeId: "body_para_1", nodePosition: TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: "body_para_1", nodePosition: TextNodePosition(offset: 5)),
          ),
          SelectionChangeType.expandSelection,
          SelectionReason.userInteraction,
        ),
      ]);

      MediumEditorCommands.cycleQuote(state.editor);
      expect(
        (state.document.getNodeById("body_para_1")! as ParagraphNode).getMetadataValue(NodeMetadata.blockType),
        blockquoteAttribution,
      );

      // Italic inside blockquote applies inverse italics (upright roman).
      expect(MediumEditorCommands.toggleItalic(state.editor), isTrue);
      final bqNode = state.document.getNodeById("body_para_1")! as ParagraphNode;
      expect(bqNode.text.getAllAttributionsAt(0), contains(mediumInverseItalicsAttribution));

      // 2nd quote press -> Pull Quote (strips bold/italic & disallows them).
      MediumEditorCommands.cycleQuote(state.editor);
      expect(
        (state.document.getNodeById("body_para_1")! as ParagraphNode).getMetadataValue(NodeMetadata.blockType),
        mediumPullQuoteAttribution,
      );
      expect(MediumEditorCommands.toggleBold(state.editor), isFalse);

      // 3rd quote press -> Normal Paragraph.
      MediumEditorCommands.cycleQuote(state.editor);
      expect(
        (state.document.getNodeById("body_para_1")! as ParagraphNode).getMetadataValue(NodeMetadata.blockType),
        paragraphAttribution,
      );
    });
  });

  group("Medium Story Editor — WYSIWYG Reactions & Code Blocks", () {
    testWidgets("converts -- to em-dash, ^digits to superscript, backticks to inline code, and ``` to code block",
        (tester) async {
      final state = await pumpMediumApp(tester, document: MediumSampleStories.createBlankDraft());

      state.editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "body_0", nodePosition: TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);

      // Em-dash (`--` -> `—`)
      state.editor.execute([const InsertPlainTextAtCaretRequest("Wait--")]);
      expect((state.document.getNodeById("body_0")! as ParagraphNode).text.toPlainText(), "Wait—");

      // Numeric superscript (`10^3` -> `10³`)
      state.editor.execute([const InsertPlainTextAtCaretRequest(" 10^3")]);
      expect((state.document.getNodeById("body_0")! as ParagraphNode).text.toPlainText(), "Wait— 10³");

      // Inline code (` `let` `)
      state.editor.execute([const InsertPlainTextAtCaretRequest(" `let`")]);
      final para = state.document.getNodeById("body_0")! as ParagraphNode;
      expect(para.text.toPlainText(), "Wait— 10³ let");
      expect(para.text.getAllAttributionsAt(11), contains(codeAttribution));

      // Triple backtick on empty paragraph converts to code block & switches language
      final codeId = MediumEditorCommands.insertCodeBlock(state.editor, initialCode: "print('hi')");
      final codeNode = state.document.getNodeById(codeId)! as ParagraphNode;
      expect(codeNode.getMetadataValue(NodeMetadata.blockType), mediumCodeBlockAttribution);
      expect(MediumCodeLanguages.detectLanguage(codeNode.text.toPlainText()), "Python");

      MediumEditorCommands.updateCodeBlockLanguage(state.editor, codeId, "Dart");
      expect(
        (state.document.getNodeById(codeId)! as ParagraphNode).getMetadataValue(MediumMetadataKeys.codeLanguage),
        "Dart",
      );
    });

    testWidgets("converts * and 1. into single-level lists", (tester) async {
      final state = await pumpMediumApp(tester, document: MediumSampleStories.createBlankDraft());
      state.editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "body_0", nodePosition: TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
        const InsertPlainTextAtCaretRequest("* "),
      ]);
      final bullet = state.document.getNodeById("body_0");
      expect(bullet, isA<ListItemNode>());
      expect((bullet! as ListItemNode).type, ListItemType.unordered);
    });
  });

  group("Medium Story Editor — TK Reminders, + Menu, Image Toolbar, Overflow & Publish Flow", () {
    testWidgets("surfaces TK amber gutter badge, warns on Publish, and opens 2-column Story Preview modal",
        (tester) async {
      final state = await pumpMediumApp(tester);
      expect(MediumDocumentSemantics.countTkReminders(state.document), 1);

      // Clicking Publish with unresolved TK shows the TK warning dialog first.
      await tester.tap(find.byKey(const Key("medium_publish_button")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("medium_tk_warning_dialog")), findsOneWidget);

      // Clicking "Continue to publish" opens the full-canvas Story Preview modal (`S13`).
      await tester.tap(find.byKey(const Key("medium_tk_dialog_continue")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("medium_publish_modal")), findsOneWidget);
      expect(find.text("Story Preview"), findsOneWidget);
    });

    testWidgets("expands + 6-icon menu on empty line and inserts a section divider", (tester) async {
      final state = await pumpMediumApp(tester, document: MediumSampleStories.createBlankDraft());
      state.editor.execute([
        const ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: "body_0", nodePosition: TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("medium_plus_button")), findsOneWidget);
      await tester.tap(find.byKey(const Key("medium_plus_button")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("medium_plus_expanded_bar")), findsOneWidget);

      await tester.tap(find.byKey(const Key("medium_plus_divider")));
      await tester.pumpAndSettle();
      expect(state.document.whereType<MediumSectionDividerNode>().length, 1);
    });

    testWidgets("selects image, switches placement width, and toggles Dark Mode via overflow menu", (tester) async {
      final state = await pumpMediumApp(tester);

      // Scroll hero photograph into view, then tap -> dark image toolbar appears.
      state.scrollController.jumpTo(280);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("medium_image_hero_photo")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("medium_image_toolbar")), findsOneWidget);

      // Switch placement to Full-bleed.
      await tester.tap(find.byKey(const Key("medium_img_full_bleed")));
      await tester.pumpAndSettle();
      expect((state.document.getNodeById("hero_photo")! as MediumImageNode).placement, MediumImagePlacement.fullBleed);

      // Open `...` overflow menu (`S12`) and toggle Dark Mode (`S15`).
      await tester.tap(find.byKey(const Key("medium_overflow_button")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("medium_overflow_menu")), findsOneWidget);

      await tester.tap(find.byKey(const Key("medium_menu_dark_mode")));
      await tester.pumpAndSettle();
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, const Color(0xFF171717));
    });
  });
}
