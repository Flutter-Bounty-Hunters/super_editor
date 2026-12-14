import "dart:ui";

import "package:example_docs/app.dart";
import "package:example_docs/features/workspace/docs_models.dart";
import "package:example_docs/features/workspace/docs_workspace_screen.dart";
import "package:example_docs/infrastructure/editor/docs_editor_commands.dart";
import "package:example_docs/infrastructure/editor/document/docs_attributions.dart";
import "package:example_docs/infrastructure/editor/document/docs_nodes.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

void main() {
  Future<void> pumpDesktopApp(
    WidgetTester tester, {
    Size size = const Size(1440, 900),
    DocsApp app = const DocsApp(),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
  }

  group("Google Docs Clone — Core Chrome & Layout", () {
    testWidgets("renders M3 header bar, pill toolbar, ruler, left tabs, paged sheet, and sample content without overflow", (tester) async {
      await pumpDesktopApp(tester);

      expect(find.text("Enterprise Content Management System"), findsAtLeastNWidgets(1));
      expect(find.byKey(const Key("docs_share_button")), findsOneWidget);
      expect(find.byKey(const Key("docs_horizontal_ruler")), findsOneWidget);
      expect(find.byKey(const Key("docs_left_sidebar")), findsOneWidget);
      expect(find.byKey(const Key("docs_paged_sheet")), findsOneWidget);
      expect(find.byType(SuperEditor), findsOneWidget);

      // Verify Decision Log Building Block table and inline Smart Chips rendered
      expect(find.textContaining("Detailed Decision Log"), findsAtLeastNWidgets(1));
      expect(find.text("Amanda Hayes"), findsAtLeastNWidgets(1));
      expect(find.text("Approved"), findsAtLeastNWidgets(1));
      expect(find.text("In progress"), findsAtLeastNWidgets(1));
      expect(find.text("Java"), findsAtLeastNWidgets(1));
    });

    testWidgets("adapts cleanly to narrower 1024x768 desktop viewport without overflow", (tester) async {
      await pumpDesktopApp(tester, size: const Size(1024, 768));
      expect(find.byKey(const Key("docs_paged_sheet")), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets("inline editable document title and .MD badge toggle work", (tester) async {
      await pumpDesktopApp(tester);

      await tester.tap(find.byKey(const Key("docs_title_button")));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key("docs_title_field")), "Q4 Architecture Brief");
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text("Q4 Architecture Brief"), findsOneWidget);

      await tester.tap(find.byKey(const Key("docs_md_badge_toggle")));
      await tester.pumpAndSettle();
      expect(find.text(".MD"), findsOneWidget);
    });
  });

  group("Google Docs Clone — Document Tabs & Outline", () {
    testWidgets("switches between tabs, adds a new tab, and collapses/expands left sidebar", (tester) async {
      await pumpDesktopApp(tester);

      // Switch to Timeline subtab
      await tester.tap(find.byKey(const Key("docs_tab_tab_timeline")));
      await tester.pumpAndSettle();
      expect(find.textContaining("Delivery Timeline"), findsAtLeastNWidgets(1));

      // Add a new tab via `+` button
      await tester.tap(find.byKey(const Key("docs_add_tab_button")));
      await tester.pumpAndSettle();
      expect(find.text("Tab 6"), findsAtLeastNWidgets(1));

      // Collapse & re-expand left sidebar
      await tester.tap(find.byKey(const Key("docs_collapse_left_sidebar")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("docs_left_sidebar")), findsNothing);
      expect(find.byKey(const Key("docs_expand_left_sidebar")), findsOneWidget);

      await tester.tap(find.byKey(const Key("docs_expand_left_sidebar")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("docs_left_sidebar")), findsOneWidget);
    });
  });

  group("Google Docs Clone — Pages vs Pageless & Blank Quick-Insert", () {
    testWidgets("renders Pageless format with cover image", (tester) async {
      await pumpDesktopApp(
        tester,
        app: const DocsApp(initialPageless: true),
      );

      expect(find.byKey(const Key("docs_pageless_sheet")), findsOneWidget);
      expect(find.byKey(const Key("docs_pageless_cover_image")), findsOneWidget);
    });

    testWidgets("blank document displays Quick-Insert pill chips and inserts Decision log", (tester) async {
      await pumpDesktopApp(
        tester,
        app: const DocsApp(initialBlankDocument: true),
      );

      expect(find.byKey(const Key("docs_blank_quick_insert_chips")), findsOneWidget);
      expect(find.text("Meeting notes"), findsOneWidget);
      expect(find.text("Decision log"), findsOneWidget);

      await tester.tap(find.text("Decision log"));
      await tester.pumpAndSettle();

      expect(find.text("Detailed decision log"), findsAtLeastNWidgets(1));
    });
  });

  group("Google Docs Clone — @ Menu, Smart Chips, Comments & Suggesting", () {
    testWidgets("@ Search Menu displays categorized items and inserts a Voting chip", (tester) async {
      await pumpDesktopApp(
        tester,
        app: const DocsApp(initialOpenAtMenu: true),
      );

      expect(find.byKey(const Key("docs_at_search_menu")), findsOneWidget);
      expect(find.text("PEOPLE"), findsOneWidget);
      expect(find.text("SMART CHIPS"), findsOneWidget);

      await tester.tap(find.text("Voting chip"));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("docs_at_search_menu")), findsNothing);
    });

    testWidgets("Comments sidebar opens, posts a new comment, and resolves an existing suggestion", (tester) async {
      await pumpDesktopApp(tester);

      // Open docked Comments sidebar
      await tester.tap(find.byKey(const Key("docs_comments_sidebar_toggle")));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("docs_comments_sidebar")), findsOneWidget);
      expect(find.text("All comments"), findsOneWidget);
      expect(find.text("For you"), findsOneWidget);

      // Post a new comment
      await tester.enterText(
        find.byKey(const Key("docs_sidebar_new_comment_input")),
        "Looks ready for launch sign-off!",
      );
      await tester.tap(find.byKey(const Key("docs_sidebar_post_comment")));
      await tester.pumpAndSettle();

      expect(find.text("Looks ready for launch sign-off!"), findsOneWidget);

      // Accept seeded suggestion card
      final acceptBtn = find.byKey(const Key("docs_accept_suggestion_suggestion_1"));
      expect(acceptBtn, findsOneWidget);
      await tester.tap(acceptBtn);
      await tester.pumpAndSettle();

      expect(acceptBtn, findsNothing);
    });

    testWidgets("Menu bar opens Tools > Word count dialog cleanly", (tester) async {
      await pumpDesktopApp(tester);

      await tester.tap(find.text("Tools"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Word count"));
      await tester.pumpAndSettle();

      expect(find.text("Characters excluding spaces"), findsOneWidget);
      await tester.tap(find.text("OK"));
      await tester.pumpAndSettle();
    });

    testWidgets("Menu bar switches Editing mode to Suggesting via toolbar pill", (tester) async {
      await pumpDesktopApp(tester);

      await tester.tap(find.byKey(const Key("docs_tb_mode_switcher")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Suggesting"));
      await tester.pumpAndSettle();

      expect(find.text("Suggesting"), findsOneWidget);
    });

    testWidgets("Pageless collapsible heading hides and restores subordinate paragraphs", (tester) async {
      await pumpDesktopApp(
        tester,
        app: const DocsApp(initialPageless: true),
      );

      final collapseBtn = find.byKey(const Key("docs_heading_collapse_node_h1_overview"));
      expect(collapseBtn, findsOneWidget);
      final beforeCount = tester.widgetList(find.byType(TextComponent)).length;

      // Collapse "1. Overview"
      await tester.tap(collapseBtn);
      await tester.pumpAndSettle();
      final collapsedCount = tester.widgetList(find.byType(TextComponent)).length;
      expect(collapsedCount, lessThan(beforeCount));

      // Expand "1. Overview" again
      await tester.tap(collapseBtn);
      await tester.pumpAndSettle();
      expect(tester.widgetList(find.byType(TextComponent)).length, beforeCount);
    });

    testWidgets("Edit > Find and replace opens floating Find bar and counts live matches", (tester) async {
      await pumpDesktopApp(tester);

      await tester.tap(find.text("Edit"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Find and replace"));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("docs_find_replace_card")), findsOneWidget);
      await tester.enterText(find.byKey(const Key("docs_find_input")), "Project");
      await tester.pumpAndSettle();

      expect(find.textContaining("1 of"), findsOneWidget);
    });

    testWidgets("Dropdown Smart Chip picker opens and updates chip status", (tester) async {
      await pumpDesktopApp(tester);

      final inProgressChip = find.text("In progress");
      expect(inProgressChip, findsAtLeastNWidgets(1));
      await tester.ensureVisible(inProgressChip.first);
      await tester.pumpAndSettle();
      await tester.tap(inProgressChip.first);
      await tester.pumpAndSettle();

      expect(find.text("Select status"), findsOneWidget);
      await tester.tap(find.text("Blocked").last);
      await tester.pumpAndSettle();

      expect(find.text("Blocked"), findsAtLeastNWidgets(1));
    });

    testWidgets("inline Markdown auto-detects bold, italic, strike, code, and links without leaking style to trailing text", (tester) async {
      await pumpDesktopApp(
        tester,
        app: const DocsApp(initialBlankDocument: true),
      );

      final editor = tester.widget<SuperEditor>(find.byType(SuperEditor)).editor;
      final firstId = editor.document.first.id;
      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: firstId, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pump();

      Future<void> typeChars(String s) async {
        for (var i = 0; i < s.length; i++) {
          editor.execute([InsertPlainTextAtCaretRequest(s[i])]);
          await tester.pump();
        }
      }

      await typeChars("**bold** and *italic* and ~~strike~~ and `code` and [Docs](https://docs.google.com) done");

      final node = editor.document.first as ParagraphNode;
      final plain = node.text.toPlainText();
      expect(plain, "bold and italic and strike and code and Docs done");

      // Verify exact attributions on formatted spans
      expect(node.text.getAllAttributionsAt(0), contains(boldAttribution));
      expect(node.text.getAllAttributionsAt(5), isEmpty); // "and" must be plain!

      final italicIdx = plain.indexOf("italic");
      expect(node.text.getAllAttributionsAt(italicIdx), contains(italicsAttribution));
      expect(node.text.getAllAttributionsAt(italicIdx + "italic".length + 1), isEmpty);

      final strikeIdx = plain.indexOf("strike");
      expect(node.text.getAllAttributionsAt(strikeIdx), contains(strikethroughAttribution));
      expect(node.text.getAllAttributionsAt(strikeIdx + "strike".length + 1), isEmpty);

      final codeIdx = plain.indexOf("code");
      expect(node.text.getAllAttributionsAt(codeIdx).any((a) => a.id == "docs_inline_code"), isTrue);
      expect(node.text.getAllAttributionsAt(codeIdx + "code".length + 1), isEmpty);

      final linkIdx = plain.indexOf("Docs");
      expect(node.text.getAllAttributionsAt(linkIdx).any((a) => a is LinkAttribution), isTrue);
      expect(node.text.getAllAttributionsAt(plain.indexOf("done")), isEmpty);
    });

    testWidgets("toolbar Styles dropdown changes active paragraph from Heading 1 to Title", (tester) async {
      await pumpDesktopApp(
        tester,
        app: const DocsApp(initialBlankDocument: true),
      );

      final superEditor = tester.widget<SuperEditor>(find.byType(SuperEditor));
      superEditor.focusNode!.requestFocus();
      await tester.pump();

      final editor = superEditor.editor;
      final firstId = editor.document.first.id;
      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: firstId, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
        ChangeParagraphBlockTypeRequest(nodeId: firstId, blockType: header1Attribution),
        const InsertPlainTextAtCaretRequest("Design Architecture"),
      ]);
      await tester.pumpAndSettle();

      expect(find.text("Heading 1"), findsOneWidget);

      await tester.tap(find.byKey(const Key("docs_tb_styles")));
      await tester.pumpAndSettle();
      // Toolbar must retain "Heading 1" while popup menu has focus
      expect(find.text("Heading 1"), findsNWidgets(2));
      await tester.tap(find.text("Title").last);
      await tester.pumpAndSettle();

      expect(editor.document.first.getMetadataValue("blockType"), docsTitleBlockAttribution);
      expect(find.text("Title"), findsOneWidget);
    });

    testWidgets("multi-level ordered lists cycle Google Docs numerals (1., a., i., 2.)", (tester) async {
      await pumpDesktopApp(
        tester,
        app: const DocsApp(initialBlankDocument: true),
      );

      final editor = tester.widget<SuperEditor>(find.byType(SuperEditor)).editor;
      final firstId = editor.document.first.id;
      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: firstId, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
        ConvertParagraphToListItemRequest(nodeId: firstId, type: ListItemType.ordered),
        const InsertPlainTextAtCaretRequest("Top item"),
        InsertNewlineAtCaretRequest(),
      ]);
      await tester.pump();
      final level1Id = editor.composer.selection!.extent.nodeId;
      editor.execute([
        IndentListItemRequest(nodeId: level1Id),
        const InsertPlainTextAtCaretRequest("Sub item"),
        InsertNewlineAtCaretRequest(),
      ]);
      await tester.pump();
      final level2Id = editor.composer.selection!.extent.nodeId;
      editor.execute([
        IndentListItemRequest(nodeId: level2Id),
        const InsertPlainTextAtCaretRequest("Sub-sub item"),
        InsertNewlineAtCaretRequest(),
      ]);
      await tester.pump();
      final backToTopId = editor.composer.selection!.extent.nodeId;
      editor.execute([
        UnIndentListItemRequest(nodeId: backToTopId),
        UnIndentListItemRequest(nodeId: backToTopId),
        const InsertPlainTextAtCaretRequest("Second top item"),
      ]);
      await tester.pumpAndSettle();

      final orderedWidgets = tester.widgetList<OrderedListItemComponent>(find.byType(OrderedListItemComponent)).toList();
      expect(orderedWidgets.length, 4);
      expect(orderedWidgets[0].numeralStyle, OrderedListNumeralStyle.arabic);
      expect(orderedWidgets[0].listIndex, 1);
      expect(orderedWidgets[1].numeralStyle, OrderedListNumeralStyle.lowerAlpha);
      expect(orderedWidgets[1].listIndex, 1);
      expect(orderedWidgets[2].numeralStyle, OrderedListNumeralStyle.lowerRoman);
      expect(orderedWidgets[2].listIndex, 1);
      expect(orderedWidgets[3].numeralStyle, OrderedListNumeralStyle.arabic);
      expect(orderedWidgets[3].listIndex, 2);
    });

    testWidgets("checklist [] trigger, sub-task Enter indent preservation, and checkbox toggle work", (tester) async {
      await pumpDesktopApp(
        tester,
        app: const DocsApp(initialBlankDocument: true),
      );

      final editor = tester.widget<SuperEditor>(find.byType(SuperEditor)).editor;
      final firstId = editor.document.first.id;
      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: firstId, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pump();

      for (final ch in "[] Top task".split("")) {
        editor.execute([InsertPlainTextAtCaretRequest(ch)]);
        await tester.pump();
      }
      expect(editor.document.first, isA<TaskNode>());

      editor.execute([InsertNewlineAtCaretRequest()]);
      await tester.pump();
      final subTask1Id = editor.composer.selection!.extent.nodeId;
      editor.execute([
        UpdateParagraphMetadataRequest(
          nodeId: subTask1Id,
          updates: const {DocsNodeMetadata.leftIndentPx: 36.0},
        ),
        const InsertPlainTextAtCaretRequest("Sub task 1"),
        InsertNewlineAtCaretRequest(),
      ]);
      await tester.pump();

      final subTask2 = editor.document.getNodeById(editor.composer.selection!.extent.nodeId)! as TaskNode;
      expect(subTask2.metadata[DocsNodeMetadata.leftIndentPx], 36.0);

      await tester.tap(find.byKey(Key("docs_checkbox_$subTask1Id")));
      await tester.pumpAndSettle();
      expect((editor.document.getNodeById(subTask1Id)! as TaskNode).isComplete, isTrue);
    });

    testWidgets("Clear formatting removes partial inline colors and highlights across multiple paragraphs", (tester) async {
      await pumpDesktopApp(
        tester,
        app: const DocsApp(initialBlankDocument: true),
      );

      final editor = tester.widget<SuperEditor>(find.byType(SuperEditor)).editor;
      final p1Id = editor.document.first.id;
      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
        const InsertPlainTextAtCaretRequest("Styled headline"),
        InsertNewlineAtCaretRequest(),
        const InsertPlainTextAtCaretRequest("Body with colored and highlighted words."),
      ]);
      await tester.pump();

      final p2Id = editor.document.last.id;
      editor.execute([
        AddTextAttributionsRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: 15)),
          ),
          attributions: {boldAttribution, const FontFamilyAttribution("Georgia")},
        ),
        AddTextAttributionsRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: p2Id, nodePosition: const TextNodePosition(offset: 10)),
            extent: DocumentPosition(nodeId: p2Id, nodePosition: const TextNodePosition(offset: 17)),
          ),
          attributions: {const ColorAttribution(Color(0xFF990000))},
        ),
        AddTextAttributionsRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: p2Id, nodePosition: const TextNodePosition(offset: 22)),
            extent: DocumentPosition(nodeId: p2Id, nodePosition: const TextNodePosition(offset: 33)),
          ),
          attributions: {const BackgroundColorAttribution(Color(0xFFFFE599))},
        ),
      ]);
      await tester.pump();

      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection(
            base: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: p2Id, nodePosition: editor.document.last.endPosition),
          ),
          SelectionChangeType.expandSelection,
          SelectionReason.userInteraction,
        ),
        const ClearDocsFormattingRequest(),
      ]);
      await tester.pump();

      expect((editor.document.getNodeById(p1Id)! as ParagraphNode).text.getAllAttributionsAt(0), isEmpty);
      expect((editor.document.getNodeById(p2Id)! as ParagraphNode).text.getAllAttributionsAt(12), isEmpty);
      expect((editor.document.getNodeById(p2Id)! as ParagraphNode).text.getAllAttributionsAt(25), isEmpty);
    });

    testWidgets("caret aligns tightly to inline larger font size and hides on expanded selection", (tester) async {
      await pumpDesktopApp(
        tester,
        app: const DocsApp(initialBlankDocument: true),
      );

      final superEditor = tester.widget<SuperEditor>(find.byType(SuperEditor));
      final editor = superEditor.editor;
      final p1Id = editor.document.first.id;
      const headline = "Quarterly Release Brief";

      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
        const InsertPlainTextAtCaretRequest(headline),
        AddTextAttributionsRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: headline.length)),
          ),
          attributions: {const FontFamilyAttribution("Georgia")},
        ),
        AddTextAttributionsRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: headline.length)),
          ),
          attributions: {const FontSizeAttribution(24.0)},
        ),
        AddTextAttributionsRequest(
          documentRange: DocumentSelection(
            base: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: headline.length)),
          ),
          attributions: {boldAttribution},
        ),
      ]);
      await tester.pumpAndSettle();

      // 1. Expanded selection must hide the blinking caret (Google Docs Web policy).
      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection(
            base: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: 0)),
            extent: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: headline.length)),
          ),
          SelectionChangeType.expandSelection,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pump();
      expect(find.byKey(DocumentKeys.caret), findsNothing);

      // 2. Collapsed caret at the end of the inline-enlarged headline must match
      //    the last glyph's tight vertical bounds (not hang below the line).
      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: headline.length)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pump();

      final caretFinder = find.byKey(DocumentKeys.caret);
      expect(caretFinder, findsOneWidget);

      final p1Text = (editor.document.getNodeById(p1Id)! as ParagraphNode).text;
      expect(p1Text.toPlainText(), headline);
      expect(p1Text.getAllAttributionsAt(headline.length - 1), contains(const FontSizeAttribution(24.0)));

      final caretRect = tester.getRect(caretFinder);
      final textRect = tester.getRect(find.byType(TextComponent).first);

      // Caret top and bottom must stay tightly within the rendered text component
      // (previously caret.bottom extended ~9px past textRect.bottom!).
      expect(textRect.height, greaterThan(22.0), reason: "textRect=$textRect caretRect=$caretRect");
      expect(caretRect.top, greaterThanOrEqualTo(textRect.top - 1.0), reason: "textRect=$textRect caretRect=$caretRect");
      expect(caretRect.bottom, lessThanOrEqualTo(textRect.bottom + 1.0), reason: "textRect=$textRect caretRect=$caretRect");
      // Height should reflect the 24px inline font, not the 14.67px base paragraph style.
      expect(caretRect.height, greaterThan(22.0), reason: "textRect=$textRect caretRect=$caretRect");
      expect(caretRect.height, lessThan(34.0), reason: "textRect=$textRect caretRect=$caretRect");
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets("horizontal ruler drags show live vertical guide and apply true first-line-only, left, and right indents", (tester) async {
      await pumpDesktopApp(
        tester,
        app: const DocsApp(initialBlankDocument: true),
      );

      final superEditor = tester.widget<SuperEditor>(find.byType(SuperEditor));
      final editor = superEditor.editor;
      final p1Id = editor.document.first.id;
      const longParagraph =
          "First-line indentation offsets only the opening line of a paragraph while subsequent wrapped lines return cleanly to the left margin.";

      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
        const InsertPlainTextAtCaretRequest(longParagraph),
      ]);
      await tester.pumpAndSettle();

      // Drag the First-Line Indent handle right by 48px (0.5").
      final firstLineHandle = find.byKey(const Key("docs_ruler_first_line_handle"));
      expect(firstLineHandle, findsOneWidget);
      expect(find.byKey(const Key("docs_ruler_drag_guide")), findsNothing);

      final gesture = await tester.startGesture(
        tester.getCenter(firstLineHandle),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      expect(find.byKey(const Key("docs_ruler_drag_guide")), findsOneWidget);
      for (var step = 0; step < 4; step++) {
        await gesture.moveBy(const Offset(12, 0));
        await tester.pump();
      }
      expect(find.byKey(const Key("docs_ruler_drag_guide")), findsOneWidget);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("docs_ruler_drag_guide")), findsNothing);

      final p1AfterFirstLine = editor.document.getNodeById(p1Id)! as ParagraphNode;
      expect(p1AfterFirstLine.metadata[DocsNodeMetadata.firstLineIndentPx], 48.0);

      // Verify TRUE first-line-only indent: offset 0 starts ~48px further right than line 2 start.
      final docLayout = tester.state(find.byType(SingleColumnDocumentLayout)) as DocumentLayout;
      final line1Start = docLayout.getEdgeForPosition(
        DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: 0)),
      )!;
      // Find first char on line 2 by stepping down from offset 0.
      final textComp = docLayout.getComponentByNodeId(p1Id)! as TextComposable;
      final downPos = textComp.getPositionOneLineDown(const TextNodePosition(offset: 0));
      expect(downPos, isNotNull);
      final line2StartPos = textComp.getPositionAtStartOfLine(downPos!);
      final line2Edge = docLayout.getEdgeForPosition(
        DocumentPosition(nodeId: p1Id, nodePosition: line2StartPos),
      )!;
      expect(line1Start.left - line2Edge.left, closeTo(48.0, 2.0), reason: "line1=$line1Start line2=$line2Edge");

      // Drag Left Indent handle right by 48px (0.5") and Right Indent handle left by 72px (0.75").
      await tester.drag(find.byKey(const Key("docs_ruler_left_handle")), const Offset(48, 0));
      await tester.pumpAndSettle();
      await tester.drag(find.byKey(const Key("docs_ruler_right_handle")), const Offset(-72, 0));
      await tester.pumpAndSettle();

      final p1Final = editor.document.getNodeById(p1Id)! as ParagraphNode;
      expect(p1Final.metadata[DocsNodeMetadata.leftIndentPx], 48.0);
      expect(p1Final.metadata[DocsNodeMetadata.rightIndentPx], 72.0);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets("@ menu anchors beneath caret, inserts smart chips via Enter, opens anchored dropdown popover, and toggles voting chip 0 -> 1", (tester) async {
      await pumpDesktopApp(
        tester,
        app: const DocsApp(initialBlankDocument: true),
      );

      final superEditor = tester.widget<SuperEditor>(find.byType(SuperEditor));
      final editor = superEditor.editor;
      final p1Id = editor.document.first.id;
      superEditor.focusNode?.requestFocus();
      await tester.pump();

      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: p1Id, nodePosition: const TextNodePosition(offset: 0)),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
        const InsertPlainTextAtCaretRequest("Status: "),
      ]);
      await tester.pumpAndSettle();

      final caretBeforeAt = tester.getRect(find.byKey(DocumentKeys.caret));

      // Type `@` -> S08 `@` Search Menu opens anchored directly beneath `@`.
      editor.execute([const InsertPlainTextAtCaretRequest("@")]);
      await tester.pumpAndSettle();

      final menuFinder = find.byKey(const Key("docs_at_search_menu"));
      expect(menuFinder, findsOneWidget);
      final menuRect = tester.getRect(menuFinder);
      expect(menuRect.top, greaterThan(caretBeforeAt.bottom), reason: "caret=$caretBeforeAt menu=$menuRect");
      expect((menuRect.left - caretBeforeAt.left).abs(), lessThan(24.0), reason: "caret=$caretBeforeAt menu=$menuRect");

      // Filter live by typing `drop` and confirm with Enter -> inserts DropdownChipPlaceholder.
      editor.execute([const InsertPlainTextAtCaretRequest("drop")]);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(menuFinder, findsNothing);
      final p1AfterDrop = editor.document.getNodeById(p1Id)! as ParagraphNode;
      final dropdownChips = p1AfterDrop.text.placeholders.values.whereType<DropdownChipPlaceholder>().toList();
      expect(dropdownChips, hasLength(1));
      expect(dropdownChips.first.selectedOption.label, "In progress");

      // Tap the Dropdown chip -> opens anchored DocsDropdownChipPopover (no modal dialog scrim).
      final chipFinder = find.text("In progress");
      expect(chipFinder, findsOneWidget);
      final chipRect = tester.getRect(chipFinder);
      await tester.tapAt(chipRect.center);
      await tester.pumpAndSettle();

      final popoverFinder = find.byKey(const Key("docs_dropdown_chip_popover"));
      expect(popoverFinder, findsOneWidget);
      final popoverRect = tester.getRect(popoverFinder);
      expect(popoverRect.top, greaterThanOrEqualTo(chipRect.bottom - 2.0), reason: "chip=$chipRect popover=$popoverRect");

      // Select `Approved` (index 3) -> closes popover and updates chip in place.
      await tester.tap(find.byKey(const Key("docs_dropdown_option_3")));
      await tester.pumpAndSettle();
      expect(popoverFinder, findsNothing);
      final updatedDropdown =
          (editor.document.getNodeById(p1Id)! as ParagraphNode).text.placeholders.values.whereType<DropdownChipPlaceholder>().single;
      expect(updatedDropdown.selectedOption.label, "Approved");

      // Type `@vote` + Enter -> inserts VotingChipPlaceholder starting at 0 unvoted; tapping casts +1.
      superEditor.focusNode?.requestFocus();
      await tester.pump();
      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: p1Id,
              nodePosition: TextNodePosition(
                offset: (editor.document.getNodeById(p1Id)! as ParagraphNode).text.length,
              ),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
        const InsertPlainTextAtCaretRequest("@vote"),
      ]);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      final votingChipBefore =
          (editor.document.getNodeById(p1Id)! as ParagraphNode).text.placeholders.values.whereType<VotingChipPlaceholder>().single;
      expect(votingChipBefore.count, 0);
      expect(votingChipBefore.votedByMe, isFalse);

      await tester.tapAt(tester.getCenter(find.text("0")));
      await tester.pumpAndSettle();

      final votingChipAfter =
          (editor.document.getNodeById(p1Id)! as ParagraphNode).text.placeholders.values.whereType<VotingChipPlaceholder>().single;
      expect(votingChipAfter.count, 1);
      expect(votingChipAfter.votedByMe, isTrue);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets(
      "table cell editing clears paragraph caret, Tab auto-appends row, and S10 Table properties updates layout and border",
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1000, 620));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final doc = MutableDocument(
          nodes: [
            ParagraphNode(id: "intro", text: AttributedText("Cake Basics")),
            DocsTableNode(
              id: "tbl_test",
              hasStyledHeaderRow: false,
              rows: [
                [
                  DocsTableCell(text: AttributedText("Ingredient")),
                  DocsTableCell(text: AttributedText("Amount")),
                ],
                [
                  DocsTableCell(text: AttributedText("Flour")),
                  DocsTableCell(text: AttributedText("3 cups")),
                ],
              ],
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: DocsWorkspaceScreen(
              initialShowLeftSidebar: false,
              showHeaderBar: false,
              showToolbar: false,
              showRuler: false,
              showQuickInsertChips: false,
              initialDocument: doc,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final superEditor = tester.widget<SuperEditor>(find.byType(SuperEditor));
        final editor = superEditor.editor
          ..execute([
            const ChangeSelectionRequest(
              DocumentSelection.collapsed(
                position: DocumentPosition(nodeId: "intro", nodePosition: TextNodePosition(offset: 4)),
              ),
              SelectionChangeType.placeCaret,
              SelectionReason.userInteraction,
            ),
          ]);
        await tester.pump();
        expect(editor.composer.selection, isNotNull);

        // Tap final cell -> clears SuperEditor paragraph caret and starts inline editing.
        await tester.tap(find.byKey(const Key("docs_table_tbl_test_r1_c1")));
        await tester.pumpAndSettle();
        expect(editor.composer.selection, isNull);

        // Press Tab on final cell -> appends row 2 and types into both cells.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key("docs_table_tbl_test_r2_c0")), findsOneWidget);

        await tester.showKeyboard(find.byType(EditableText).last);
        tester.testTextInput.enterText("Sugar");
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();

        await tester.showKeyboard(find.byType(EditableText).last);
        tester.testTextInput.enterText("1 cup");
        await tester.pump();

        // Click Properties on floating mini-bar -> commits edit and opens S10 Table properties sidebar.
        await tester.tap(find.byKey(const Key("docs_table_mini_properties")));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key("docs_table_properties_sidebar")), findsOneWidget);

        final tableAfterEdit = editor.document.getNodeById("tbl_test")! as DocsTableNode;
        expect(tableAfterEdit.rowCount, 3);
        expect(tableAfterEdit.rows[2][0].text.toPlainText(), "Sugar");
        expect(tableAfterEdit.rows[2][1].text.toPlainText(), "1 cup");

        // Expand Quick layouts -> apply Black header preset.
        await tester.tap(find.byKey(const Key("docs_tp_section_quick_layouts")));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key("docs_tp_layout_black_header")));
        await tester.pumpAndSettle();

        // Collapse Quick layouts, expand Color -> set 1.5 pt border width.
        await tester.tap(find.byKey(const Key("docs_tp_section_quick_layouts")));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key("docs_tp_section_color")));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key("docs_tp_border_width_1_5")));
        await tester.pumpAndSettle();

        final styledTable = editor.document.getNodeById("tbl_test")! as DocsTableNode;
        expect(styledTable.hasStyledHeaderRow, isTrue);
        expect(styledTable.headerBackgroundColor, const Color(0xFF000000));
        expect(styledTable.headerTextColor, Colors.white);
        expect(styledTable.borderWidth, 1.5);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );

    testWidgets(
      "triple-backtick + Enter creates code block, Enter/Tab edit code, language dropdown switches highlighting, and Copy toggles feedback",
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(920, 560));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final doc = MutableDocument(
          nodes: [
            ParagraphNode(id: "p_code", text: AttributedText("```")),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: DocsWorkspaceScreen(
              initialShowLeftSidebar: false,
              showHeaderBar: false,
              showToolbar: false,
              showRuler: false,
              showQuickInsertChips: false,
              initialDocument: doc,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final superEditor = tester.widget<SuperEditor>(find.byType(SuperEditor));
        final editor = superEditor.editor;
        superEditor.focusNode?.requestFocus();
        editor.execute([
          const ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: "p_code", nodePosition: TextNodePosition(offset: 3)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
        await tester.pumpAndSettle();

        // Press Enter on ``` -> converts to DocsCodeBlockNode (Unset language).
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        final codeNode = editor.document.whereType<DocsCodeBlockNode>().first;
        expect(codeNode.language, "Unset");

        // Insert line 1, press Enter, press Tab, insert line 2.
        editor.execute([const InsertPlainTextAtCaretRequest("class App {")]);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        editor.execute([const InsertPlainTextAtCaretRequest("int n = 42;")]);
        await tester.pumpAndSettle();

        final editedCode = editor.document.getNodeById(codeNode.id)! as DocsCodeBlockNode;
        expect(editedCode.text.toPlainText(), "class App {\n  int n = 42;");

        // Open language dropdown and select Java.
        await tester.tap(find.byKey(Key("docs_code_lang_${codeNode.id}")));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key("docs_code_lang_item_java")));
        await tester.pumpAndSettle();

        final javaCode = editor.document.getNodeById(codeNode.id)! as DocsCodeBlockNode;
        expect(javaCode.language, "Java");

        // Click Copy button -> shows Copied feedback.
        await tester.tap(find.byKey(Key("docs_code_copy_${codeNode.id}")));
        await tester.pump();
        expect(find.text("Copied"), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );

    testWidgets(
      "Cmd+K opens anchored link popover, applies link from suggestions, clicking link opens preview card, and converts to File Smart Chip",
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(920, 560));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const sentence = "Check out our findings for a complete summary of Q2 user interviews.";
        final doc = MutableDocument(
          nodes: [
            ParagraphNode(
              id: "h1",
              text: AttributedText("Research Summary"),
              metadata: const {NodeMetadata.blockType: header1Attribution},
            ),
            ParagraphNode(id: "p1", text: AttributedText(sentence)),
            ParagraphNode(
              id: "h2",
              text: AttributedText("Findings"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: DocsWorkspaceScreen(
              initialShowLeftSidebar: false,
              showHeaderBar: false,
              showToolbar: false,
              showRuler: false,
              showQuickInsertChips: false,
              initialDocument: doc,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final superEditor = tester.widget<SuperEditor>(find.byType(SuperEditor));
        final editor = superEditor.editor;
        superEditor.focusNode?.requestFocus();
        final start = sentence.indexOf("our findings");
        final end = start + "our findings".length;
        editor.execute([
          ChangeSelectionRequest(
            DocumentSelection(
              base: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: start)),
              extent: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: end)),
            ),
            SelectionChangeType.expandSelection,
            SelectionReason.userInteraction,
          ),
        ]);
        await tester.pumpAndSettle();

        // Press Cmd+K -> opens anchored DocsLinkPopoverCard without dark modal scrim.
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key("docs_link_popover_card")), findsOneWidget);
        final urlField = tester.widget<TextField>(find.byKey(const Key("docs_link_url_field")));
        expect(urlField.focusNode?.hasFocus, isTrue);
        expect(find.text("2021 Research Findings"), findsOneWidget);

        // Tap suggestion "2021 Research Findings" -> applies LinkAttribution to "our findings".
        await tester.tap(find.text("2021 Research Findings"));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key("docs_link_popover_card")), findsNothing);
        final linkedPara = editor.document.getNodeById("p1")! as ParagraphNode;
        final linkAttr = linkedPara.text.getAllAttributionsAt(start + 2).whereType<LinkAttribution>().firstOrNull;
        expect(linkAttr, isNotNull);
        expect(linkAttr!.plainTextUri, "https://docs.google.com/document/d/2021-research-findings");

        // Tap directly on the linked span -> opens anchored DocsLinkPreviewCard.
        final layoutFinder = find.byType(SingleColumnDocumentLayout);
        final layout = tester.state(layoutFinder) as DocumentLayout;
        final rect = layout.getRectForPosition(
          DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: start + 4)),
        )!;
        final renderObj = tester.renderObject(layoutFinder);
        final globalCenter = renderObj is RenderBox
            ? renderObj.localToGlobal(rect.center)
            : (renderObj as RenderSliverSingleBoxAdapter).child!.localToGlobal(rect.center);
        await tester.tapAt(globalCenter);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key("docs_link_preview_card")), findsOneWidget);
        expect(find.byKey(const Key("docs_link_preview_chip_btn")), findsOneWidget);

        // Tap Copy -> shows check icon; then tap Replace URL with Smart Chip.
        await tester.tap(find.byKey(const Key("docs_link_preview_copy")));
        await tester.pump();
        await tester.tap(find.byKey(const Key("docs_link_preview_chip_btn")));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key("docs_link_preview_card")), findsNothing);
        final chipPara = editor.document.getNodeById("p1")! as ParagraphNode;
        final fileChips = chipPara.text.placeholders.values.whereType<FileChipPlaceholder>().toList();
        expect(fileChips, hasLength(1));
        expect(fileChips.first.title, "2021 Research Findings");
        expect(fileChips.first.kind, FileChipKind.doc);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );

    testWidgets(
      "floating selection action pill opens inline draft comment card, posts @mention comment, adds standalone S02 emoji reaction, and resolves thread",
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(920, 560));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const p1Text = "Review Q3 rollout milestones with engineering and legal before launch.";
        const p2Text = "Eliminate document silos across every department with real-time co-authoring.";
        final p1AttrText = AttributedText(p1Text);
        final seedStart = p1Text.indexOf("Q3 rollout milestones");
        p1AttrText.addAttribution(
          const DocsCommentAttribution("c_seed"),
          SpanRange(seedStart, seedStart + "Q3 rollout milestones".length - 1),
        );

        final doc = MutableDocument(
          nodes: [
            ParagraphNode(
              id: "h1",
              text: AttributedText("Enterprise Content Management"),
              metadata: const {NodeMetadata.blockType: header1Attribution},
            ),
            ParagraphNode(id: "p1", text: p1AttrText),
            ParagraphNode(id: "p2", text: AttributedText(p2Text)),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: DocsWorkspaceScreen(
              initialShowLeftSidebar: false,
              showHeaderBar: false,
              showToolbar: false,
              showRuler: false,
              showQuickInsertChips: false,
              showCollaboratorBadge: false,
              showCollapsedSidebarButton: false,
              sheetWidthOverride: 572,
              sheetPaddingOverride: const EdgeInsets.fromLTRB(40, 24, 40, 24),
              initialDocument: doc,
              initialComments: [
                DocsCommentThread(
                  id: "c_seed",
                  tabId: "tab_1",
                  anchorNodeId: "p1",
                  quotedText: "Q3 rollout milestones",
                  authorName: "Adam Lee",
                  authorInitials: "AL",
                  avatarColor: const Color(0xFF00796B),
                  timestamp: "Yesterday",
                  body: "@Susan Johnson Can you confirm launch dates?",
                  emojiReactions: {"👍": 1},
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        final superEditor = tester.widget<SuperEditor>(find.byType(SuperEditor));
        final editor = superEditor.editor;
        superEditor.focusNode?.requestFocus();

        // 1. Select "Eliminate document silos" -> floating selection action pill appears.
        final s1 = p2Text.indexOf("Eliminate document silos");
        final e1 = s1 + "Eliminate document silos".length;
        editor.execute([
          ChangeSelectionRequest(
            DocumentSelection(
              base: DocumentPosition(nodeId: "p2", nodePosition: TextNodePosition(offset: s1)),
              extent: DocumentPosition(nodeId: "p2", nodePosition: TextNodePosition(offset: e1)),
            ),
            SelectionChangeType.expandSelection,
            SelectionReason.userInteraction,
          ),
        ]);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key("docs_selection_action_pill")), findsOneWidget);

        // 2. Tap Add comment -> yellow highlight applied + inline DocsDraftCommentCard opens.
        await tester.tap(find.byKey(const Key("docs_selection_add_comment")));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key("docs_draft_comment_card")), findsOneWidget);
        final p2Node = editor.document.getNodeById("p2")! as ParagraphNode;
        expect(p2Node.text.getAllAttributionsAt(s1 + 2).whereType<DocsCommentAttribution>(), isNotEmpty);

        // 3. Enter comment with @mention and submit.
        await tester.enterText(
          find.byKey(const Key("docs_draft_comment_input")),
          "@Susan Johnson Love this framing!",
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key("docs_draft_comment_submit")));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key("docs_draft_comment_card")), findsNothing);
        expect(find.text("Amanda Hayes"), findsOneWidget);

        // 4. Increment 👍 reaction on seeded card and add 🔥 via inline emoji picker.
        await tester.tap(find.byKey(const Key("docs_comment_reaction_c_seed_thumbs_up")));
        await tester.pumpAndSettle();
        expect(find.text("2"), findsOneWidget);

        await tester.tap(find.byKey(const Key("docs_comment_add_reaction_c_seed")));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key("docs_comment_pick_c_seed_fire")));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key("docs_comment_reaction_c_seed_fire")), findsOneWidget);

        // 5. Select "real-time co-authoring" -> open pill emoji bar -> add standalone ❤️ reaction pill.
        final s2 = p2Text.indexOf("real-time co-authoring");
        final e2 = s2 + "real-time co-authoring".length;
        editor.execute([
          ChangeSelectionRequest(
            DocumentSelection(
              base: DocumentPosition(nodeId: "p2", nodePosition: TextNodePosition(offset: s2)),
              extent: DocumentPosition(nodeId: "p2", nodePosition: TextNodePosition(offset: e2)),
            ),
            SelectionChangeType.expandSelection,
            SelectionReason.userInteraction,
          ),
        ]);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key("docs_selection_add_reaction")));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key("docs_selection_emoji_bar")), findsOneWidget);

        await tester.tap(find.byKey(const Key("docs_pill_emoji_heart")));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key("docs_selection_emoji_bar")), findsNothing);
        final p2AfterReaction = editor.document.getNodeById("p2")! as ParagraphNode;
        expect(p2AfterReaction.text.getAllAttributionsAt(s2 + 3).whereType<DocsCommentAttribution>(), isNotEmpty);

        // 6. Resolve seeded comment -> removes card and strips its amber highlight.
        await tester.tap(find.byKey(const Key("docs_resolve_comment_c_seed")));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key("docs_comment_card_c_seed")), findsNothing);
        final p1AfterResolve = editor.document.getNodeById("p1")! as ParagraphNode;
        expect(p1AfterResolve.text.getAllAttributionsAt(seedStart + 2).whereType<DocsCommentAttribution>(), isEmpty);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );

    testWidgets(
      "Suggesting mode switches pill to blue, coalesces delete+insert into one Replace card, and cleanly accepts/rejects",
      (tester) async {
        const b1Text = "improved collaboration: Facilitate seamless document sharing.";
        const b2Text = "Strengthen security across desktop and mobile teams.";
        final seedAddStart = b2Text.indexOf("and mobile ");
        final seedAddEnd = seedAddStart + "and mobile ".length;

        final b2Spans = AttributedSpans()
          ..addAttribution(
            newAttribution: const DocsSuggestedInsertionAttribution("sug_seed"),
            start: seedAddStart,
            end: seedAddEnd - 1,
          );

        final doc = MutableDocument(
          nodes: [
            ParagraphNode(
              id: "h2",
              text: AttributedText("2. Business Objectives"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
            ListItemNode.unordered(id: "b1", text: AttributedText(b1Text)),
            ListItemNode.unordered(id: "b2", text: AttributedText(b2Text, b2Spans)),
          ],
        );

        tester.view.physicalSize = const Size(1280, 760);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: DocsWorkspaceScreen(
              initialDocument: doc,
              initialShowLeftSidebar: false,
              showHeaderBar: false,
              showToolbar: true,
              showRuler: false,
              initialSuggestions: [
                DocsSuggestionItem(
                  id: "sug_seed",
                  tabId: "tab_1",
                  nodeId: "b2",
                  authorName: "Adam Lee",
                  authorInitials: "AL",
                  avatarColor: const Color(0xFF00796B),
                  timestamp: "2:30 PM",
                  actionLabel: "Add",
                  summaryText: '"and mobile"',
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Seeded suggestion card is visible from Frame 0.
        expect(find.byKey(const Key("docs_suggestion_card_sug_seed")), findsOneWidget);

        // 2. Switch Editing -> Suggesting via right-pinned toolbar mode pill.
        await tester.tap(find.byKey(const Key("docs_tb_mode_switcher")));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key("docs_mode_item_suggesting")));
        await tester.pumpAndSettle();
        expect(find.text("Suggesting"), findsOneWidget);

        // 3. Select "improved " in b1, press Backspace -> green strikethrough Delete card.
        final editor = tester.widget<SuperEditor>(find.byType(SuperEditor)).editor
          ..execute([
            const ChangeSelectionRequest(
              DocumentSelection(
                base: DocumentPosition(nodeId: "b1", nodePosition: TextNodePosition(offset: 0)),
                extent: DocumentPosition(nodeId: "b1", nodePosition: TextNodePosition(offset: 9)),
              ),
              SelectionChangeType.expandSelection,
              SelectionReason.userInteraction,
            ),
          ]);
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pumpAndSettle();

        // Find the newly created suggestion id from b1's deletion attribution.
        final b1AfterDel = editor.document.getNodeById("b1")! as ListItemNode;
        final delAttrs = b1AfterDel.text.getAllAttributionsAt(0).whereType<DocsSuggestedDeletionAttribution>().toList();
        expect(delAttrs, hasLength(1));
        final replaceId = delAttrs.first.suggestionId;
        expect(find.byKey(Key("docs_suggestion_card_$replaceId")), findsOneWidget);
        expect(find.text("Delete"), findsOneWidget);

        // 4. Type "Enhanced " at offset 0 -> coalesces into the SAME suggestion card as Replace!
        for (final ch in "Enhanced ".split("")) {
          editor.execute([
            InsertPlainTextAtCaretRequest(ch),
          ]);
          await tester.pump();
        }
        await tester.pumpAndSettle();

        final b1AfterType = editor.document.getNodeById("b1")! as ListItemNode;
        expect(b1AfterType.text.toPlainText(), startsWith("Enhanced improved collaboration:"));
        expect(
          b1AfterType.text.getAllAttributionsAt(0).whereType<DocsSuggestedInsertionAttribution>().map((a) => a.suggestionId),
          contains(replaceId),
        );
        expect(
          b1AfterType.text.getAllAttributionsAt("Enhanced ".length).whereType<DocsSuggestedDeletionAttribution>().map((a) => a.suggestionId),
          contains(replaceId),
        );
        // Still only ONE new suggestion card (coalesced, no per-character spam!)
        expect(find.text("Replace"), findsOneWidget);
        expect(find.text('"improved" with "Enhanced"'), findsOneWidget);

        // 5. Accept the Replace suggestion -> commits "Enhanced " and removes "improved ".
        await tester.tap(find.byKey(Key("docs_accept_suggestion_$replaceId")));
        await tester.pumpAndSettle();

        expect(find.byKey(Key("docs_suggestion_card_$replaceId")), findsNothing);
        final b1AfterAccept = editor.document.getNodeById("b1")! as ListItemNode;
        expect(b1AfterAccept.text.toPlainText(), "Enhanced collaboration: Facilitate seamless document sharing.");
        expect(b1AfterAccept.text.getAllAttributionsAt(0).whereType<DocsSuggestedInsertionAttribution>(), isEmpty);

        // 6. Reject Adam Lee's seeded Add suggestion -> removes "and mobile " cleanly.
        await tester.tap(find.byKey(const Key("docs_reject_suggestion_sug_seed")));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key("docs_suggestion_card_sug_seed")), findsNothing);
        final b2AfterReject = editor.document.getNodeById("b2")! as ListItemNode;
        expect(b2AfterReject.text.toPlainText(), "Strengthen security across desktop teams.");
      },
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );

    testWidgets(
      "Document tabs tree, outline scroll-jump, nested subtab creation, and collapse/expand work cleanly",
      (tester) async {
        tester.view.physicalSize = const Size(1024, 520);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final overviewDoc = MutableDocument(
          nodes: [
            ParagraphNode(
              id: "t1",
              text: AttributedText("Cymbal on-the-go"),
              metadata: const {NodeMetadata.blockType: docsTitleBlockAttribution},
            ),
            ParagraphNode(
              id: "h1",
              text: AttributedText("Project Description"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
            for (var i = 0; i < 6; i++)
              ParagraphNode(
                id: "body_$i",
                text: AttributedText(
                  "Paragraph $i: The goal of this project is to create a mobile application that healthcare providers can use to manage patient care and prescriptions.",
                ),
              ),
            ParagraphNode(
              id: "h2",
              text: AttributedText("Project Goals"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
            ParagraphNode(
              id: "goals_body",
              text: AttributedText("Deliver unified cross-platform sync across clinic tablets and mobile phones."),
            ),
          ],
        );

        final timelineDoc = MutableDocument(
          nodes: [
            ParagraphNode(
              id: "tl_title",
              text: AttributedText("Launch Timeline"),
              metadata: const {NodeMetadata.blockType: docsTitleBlockAttribution},
            ),
            ParagraphNode(
              id: "tl_h1",
              text: AttributedText("Q3 Milestones"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
            ParagraphNode(
              id: "tl_p1",
              text: AttributedText("Complete clinical pilot rollout and security sign-off."),
            ),
          ],
        );

        final researchDoc = MutableDocument(
          nodes: [
            ParagraphNode(
              id: "rs_title",
              text: AttributedText("User Research"),
              metadata: const {NodeMetadata.blockType: docsTitleBlockAttribution},
            ),
            ParagraphNode(
              id: "rs_h1",
              text: AttributedText("Field Interviews"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
            ParagraphNode(
              id: "rs_p1",
              text: AttributedText("Interviewed 24 nurses and primary care clinicians across four hospitals."),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: DocsWorkspaceScreen(
              showHeaderBar: false,
              showToolbar: false,
              showRuler: false,
              initialShowLeftSidebar: true,
              initialTabs: [
                DocsInitialTabSpec(
                  id: "overview",
                  title: "Project overview",
                  emoji: "📌",
                  document: overviewDoc,
                ),
                DocsInitialTabSpec(
                  id: "timeline",
                  title: "Timeline",
                  emoji: "🗓️",
                  parentId: "overview",
                  document: timelineDoc,
                ),
                DocsInitialTabSpec(
                  id: "research",
                  title: "Research",
                  emoji: "🔍",
                  document: researchDoc,
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Outline click jumps caret and scrolls canvas to "Project Goals".
        await tester.tap(find.byKey(const Key("docs_outline_h2")));
        await tester.pumpAndSettle();
        final editor = tester.widget<SuperEditor>(find.byType(SuperEditor)).editor;
        expect(editor.composer.selection?.extent.nodeId, "h2");

        // 2. Switch to Timeline subtab -> updates active document and outline.
        await tester.tap(find.byKey(const Key("docs_tab_timeline")));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key("docs_outline_tl_h1")), findsOneWidget);

        // 3. Switch to Research tab, open tab menu -> Add subtab.
        await tester.tap(find.byKey(const Key("docs_tab_research")));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key("docs_tab_menu_research")));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key("docs_tab_menu_subtab")));
        await tester.pumpAndSettle();
        expect(find.text("Subtab 4"), findsAtLeastNWidgets(1));

        // 4. Collapse and re-expand left sidebar.
        await tester.tap(find.byKey(const Key("docs_collapse_left_sidebar")));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key("docs_left_sidebar")), findsNothing);
        expect(find.byKey(const Key("docs_expand_left_sidebar")), findsOneWidget);

        await tester.tap(find.byKey(const Key("docs_expand_left_sidebar")));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key("docs_left_sidebar")), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );

    testWidgets(
      "Cmd+F opens Find bar, paints live highlights underlay, navigates matches, toggles Match case, replaces one & all, and closes on Escape",
      (tester) async {
        final doc = MutableDocument(
          nodes: [
            ParagraphNode(
              id: "title",
              text: AttributedText("Project Aurora Launch Plan"),
              metadata: const {NodeMetadata.blockType: docsTitleBlockAttribution},
            ),
            ParagraphNode(
              id: "p1",
              text: AttributedText(
                "The aurora rollout starts in Q3 with Aurora beta clinics validating sync reliability.",
              ),
            ),
            ParagraphNode(
              id: "p2",
              text: AttributedText(
                "Every regional team will track Aurora readiness before full aurora general availability.",
              ),
            ),
          ],
        );

        await tester.binding.setSurfaceSize(const Size(1280, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            home: DocsWorkspaceScreen(
              showHeaderBar: false,
              showToolbar: false,
              showRuler: false,
              initialShowLeftSidebar: false,
              showQuickInsertChips: false,
              showCollaboratorBadge: false,
              initialDocument: doc,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Place caret in editor and press Cmd+F.
        final editorWidget = tester.widget<SuperEditor>(find.byType(SuperEditor));
        editorWidget.focusNode?.requestFocus();
        editorWidget.editor.execute([
          const ChangeSelectionRequest(
            DocumentSelection.collapsed(
              position: DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 0)),
            ),
            SelectionChangeType.placeCaret,
            SelectionReason.userInteraction,
          ),
        ]);
        await tester.pump();

        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyF);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyF);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key("docs_find_replace_card")), findsOneWidget);
        expect(find.byKey(const Key("docs_find_counter")), findsNothing);
        expect(find.byKey(const Key("docs_find_highlights_underlay")), findsNothing);

        // Type "Aurora" -> 5 case-insensitive matches + live underlay painted.
        await tester.enterText(find.byKey(const Key("docs_find_input")), "Aurora");
        await tester.pumpAndSettle();

        expect(find.text("1 of 5"), findsOneWidget);
        expect(find.byKey(const Key("docs_find_highlights_underlay")), findsOneWidget);

        // Step Next -> 2 of 5, Previous -> 1 of 5.
        await tester.tap(find.byKey(const Key("docs_find_next")));
        await tester.pumpAndSettle();
        expect(find.text("2 of 5"), findsOneWidget);

        await tester.tap(find.byKey(const Key("docs_find_prev")));
        await tester.pumpAndSettle();
        expect(find.text("1 of 5"), findsOneWidget);

        // Expand Replace row via More options (`⋮`).
        await tester.tap(find.byKey(const Key("docs_find_toggle_replace")));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key("docs_replace_input")), findsOneWidget);

        // Toggle Match case -> filters from 5 down to 3 exact "Aurora" matches.
        await tester.tap(find.byKey(const Key("docs_find_match_case")));
        await tester.pumpAndSettle();
        expect(find.text("1 of 3"), findsOneWidget);

        // Uncheck Match case -> back to 5 matches, enter replacement "Solstice".
        await tester.tap(find.byKey(const Key("docs_find_match_case")));
        await tester.pumpAndSettle();
        expect(find.text("1 of 5"), findsOneWidget);

        await tester.enterText(find.byKey(const Key("docs_replace_input")), "Solstice");
        await tester.pumpAndSettle();

        // Replace one -> replaces first occurrence, 4 matches remain.
        await tester.tap(find.byKey(const Key("docs_find_replace_one")));
        await tester.pumpAndSettle();
        expect((doc.getNodeById("title")! as ParagraphNode).text.toPlainText(), "Project Solstice Launch Plan");
        expect(find.text("1 of 4"), findsOneWidget);

        // Replace all -> replaces remaining 4 occurrences, counter becomes 0 of 0, highlights clear.
        await tester.tap(find.byKey(const Key("docs_find_replace_all")));
        await tester.pumpAndSettle();
        expect(find.text("0 of 0"), findsOneWidget);
        expect(find.byKey(const Key("docs_find_highlights_underlay")), findsNothing);
        expect(editorWidget.editor.composer.selection?.isCollapsed, isTrue);
        expect(
          (doc.getNodeById("p1")! as ParagraphNode).text.toPlainText(),
          "The Solstice rollout starts in Q3 with Solstice beta clinics validating sync reliability.",
        );
        expect(
          (doc.getNodeById("p2")! as ParagraphNode).text.toPlainText(),
          "Every regional team will track Solstice readiness before full Solstice general availability.",
        );

        // Escape closes the Find bar cleanly.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key("docs_find_replace_card")), findsNothing);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );
  });
}
