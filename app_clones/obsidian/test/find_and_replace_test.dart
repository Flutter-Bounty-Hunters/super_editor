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
  testWidgets(
    "In-Note Find & Replace lifecycle: Cmd+F -> match count & highlights -> Aa case toggle -> Next/Prev -> Replace (preserves bold) -> Replace all -> Esc",
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 620));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final note = ObsidianNote(
        id: "note-find-test",
        title: "Release Checklist",
        folder: "Guides",
        document: MutableDocument(
          nodes: [
            ParagraphNode(
              id: "p1",
              text: AttributedText("Draft Checklist"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
            ParagraphNode(
              id: "p2",
              text: AttributedText(
                "Publish the draft spec and share the draft notes with reviewers.",
                AttributedSpans(
                  attributions: const [
                    SpanMarker(attribution: boldAttribution, offset: 12, markerType: SpanMarkerType.start),
                    SpanMarker(attribution: boldAttribution, offset: 16, markerType: SpanMarkerType.end),
                  ],
                ),
              ),
            ),
            ParagraphNode(
              id: "p3",
              text: AttributedText("Archive the previous draft once approved."),
            ),
          ],
        ),
      );

      final controller = ObsidianEditorPaneController();

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: ObsidianTheme(
            data: ObsidianThemeData.dark,
            child: Scaffold(
              backgroundColor: ObsidianThemeData.dark.editorCanvas,
              body: ObsidianEditorPane(
                paneId: "pane-find",
                tab: ObsidianEditorTab(
                  id: "tab-find",
                  noteId: note.id,
                ),
                note: note,
                allNotes: [note],
                theme: ObsidianThemeData.dark,
                controller: controller,
                readableLineLength: false,
                showViewHeader: false,
                showInlineTitle: false,
                showProperties: false,
                onNoteChanged: () {},
                onRenameNote: (_) {},
                onOpenNoteByTitle: (_, {bool openInNewTab = false}) {},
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
      await tester.pumpAndSettle();

      // Focus the editor canvas, then press Cmd+F.
      controller.focusEditor();
      await tester.pumpAndSettle();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("obsidian_find_bar")), findsOneWidget);
      expect(find.byKey(const Key("obsidian_find_input")), findsOneWidget);

      // Type "draft" into Find input (matches "Draft", bold "draft", "draft", "draft" -> 4 matches).
      await tester.enterText(find.byKey(const Key("obsidian_find_input")), "draft");
      await tester.pumpAndSettle();

      expect(find.text("1 / 4"), findsOneWidget);

      // Toggle case sensitivity (`Aa`) -> excludes "Draft", leaving 3 matches.
      await tester.tap(find.byKey(const Key("obsidian_find_case_btn")));
      await tester.pumpAndSettle();
      expect(find.text("1 / 3"), findsOneWidget);

      // Toggle case sensitivity back off -> 4 matches again.
      await tester.tap(find.byKey(const Key("obsidian_find_case_btn")));
      await tester.pumpAndSettle();
      expect(find.text("1 / 4"), findsOneWidget);

      // Step Next (`2 / 4`, which is the bold "draft" in p2), then Next (`3 / 4`), then Prev (`2 / 4`).
      await tester.tap(find.byKey(const Key("obsidian_find_next_btn")));
      await tester.pumpAndSettle();
      expect(find.text("2 / 4"), findsOneWidget);

      await tester.tap(find.byKey(const Key("obsidian_find_next_btn")));
      await tester.pumpAndSettle();
      expect(find.text("3 / 4"), findsOneWidget);

      await tester.tap(find.byKey(const Key("obsidian_find_prev_btn")));
      await tester.pumpAndSettle();
      expect(find.text("2 / 4"), findsOneWidget);

      // Toggle Replace row open and enter "release".
      await tester.tap(find.byKey(const Key("obsidian_find_replace_toggle")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("obsidian_replace_input")), findsOneWidget);

      await tester.enterText(find.byKey(const Key("obsidian_replace_input")), "release");
      await tester.pumpAndSettle();

      // Replace active match (#2, bold "draft" -> bold "release").
      await tester.tap(find.byKey(const Key("obsidian_replace_one_btn")));
      await tester.pumpAndSettle();

      final p2 = note.document.getNodeById("p2")! as ParagraphNode;
      expect(p2.text.toPlainText(), "Publish the release spec and share the draft notes with reviewers.");
      // Verify bold formatting was preserved on "release"!
      expect(p2.text.getAllAttributionsAt(12).contains(boldAttribution), isTrue);
      expect(p2.text.getAllAttributionsAt(18).contains(boldAttribution), isTrue);
      expect(find.text("2 / 3"), findsOneWidget);

      // Replace all remaining 3 matches.
      await tester.tap(find.byKey(const Key("obsidian_replace_all_btn")));
      await tester.pumpAndSettle();

      expect(find.text("0 / 0"), findsOneWidget);
      final fullPlain = [
        (note.document.getNodeById("p1")! as ParagraphNode).text.toPlainText(),
        (note.document.getNodeById("p2")! as ParagraphNode).text.toPlainText(),
        (note.document.getNodeById("p3")! as ParagraphNode).text.toPlainText(),
      ].join("\n");
      expect(fullPlain.toLowerCase().contains("draft"), isFalse);
      expect("release".allMatches(fullPlain).length, 4);

      // Press Escape to close Find bar and verify all find highlight attributions are cleared.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("obsidian_find_bar")), findsNothing);
      for (var i = 0; i < note.document.nodeCount; i++) {
        final n = note.document.getNodeAt(i)! as TextNode;
        for (var offset = 0; offset < n.text.length; offset++) {
          final attrs = n.text.getAllAttributionsAt(offset);
          expect(attrs.contains(obsidianFindMatchAttribution), isFalse);
          expect(attrs.contains(obsidianActiveFindMatchAttribution), isFalse);
        }
      }
    },
  );
}
