import "package:flutter/gestures.dart";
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
    "Three view modes lifecycle: Live Preview -> Reading View (hides %%comment%%, interactive task, hover preview) -> Source Mode (YAML + single %%comment%%) -> Live Preview",
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(640, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final linkedNote = ObsidianNote(
        id: "note-linked",
        title: "Design System",
        folder: "Guides",
        document: MutableDocument(
          nodes: [
            ParagraphNode(
              id: "l1",
              text: AttributedText("Shared typography and spacing rules."),
            ),
          ],
        ),
      );

      final note = ObsidianNote(
        id: "note-modes",
        title: "Release Notes",
        folder: "Guides",
        properties: [
          const ObsidianProperty(
            key: "tags",
            type: ObsidianPropertyType.tags,
            listValues: ["release"],
          ),
        ],
        document: MutableDocument(
          nodes: [
            ParagraphNode(
              id: "h1",
              text: AttributedText("Overview"),
              metadata: const {NodeMetadata.blockType: header2Attribution},
            ),
            ParagraphNode(
              id: "p1",
              text: AttributedText(
                "Review Design System before publishing bold updates.",
                AttributedSpans(
                  attributions: const [
                    SpanMarker(
                      attribution: ObsidianWikiLinkAttribution(targetNoteTitle: "Design System"),
                      offset: 7,
                      markerType: SpanMarkerType.start,
                    ),
                    SpanMarker(
                      attribution: ObsidianWikiLinkAttribution(targetNoteTitle: "Design System"),
                      offset: 19,
                      markerType: SpanMarkerType.end,
                    ),
                    SpanMarker(attribution: boldAttribution, offset: 39, markerType: SpanMarkerType.start),
                    SpanMarker(attribution: boldAttribution, offset: 42, markerType: SpanMarkerType.end),
                  ],
                ),
              ),
            ),
            ParagraphNode(
              id: "c1",
              text: AttributedText(
                "%%Internal review note: double-check contrast%%",
                AttributedSpans(
                  attributions: const [
                    SpanMarker(attribution: obsidianCommentAttribution, offset: 0, markerType: SpanMarkerType.start),
                    SpanMarker(attribution: obsidianCommentAttribution, offset: 46, markerType: SpanMarkerType.end),
                  ],
                ),
              ),
            ),
            TaskNode(
              id: "t1",
              isComplete: false,
              text: AttributedText("Publish changelog"),
            ),
          ],
        ),
      );

      final tab = ObsidianEditorTab(id: "tab-modes", noteId: note.id);
      final controller = ObsidianEditorPaneController();

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: StatefulBuilder(
            builder: (context, setState) {
              return ObsidianTheme(
                data: ObsidianThemeData.dark,
                child: Scaffold(
                  backgroundColor: ObsidianThemeData.dark.editorCanvas,
                  body: ObsidianEditorPane(
                    paneId: "pane-modes",
                    tab: tab,
                    note: note,
                    allNotes: [note, linkedNote],
                    theme: ObsidianThemeData.dark,
                    controller: controller,
                    readableLineLength: false,
                    showViewHeader: true,
                    showInlineTitle: true,
                    showProperties: true,
                    onNoteChanged: () {},
                    onRenameNote: (_) {},
                    onOpenNoteByTitle: (_, {bool openInNewTab = false}) {},
                    onToggleViewMode: () {
                      setState(() {
                        tab.viewMode = tab.viewMode.isReading
                            ? ObsidianViewMode.livePreview
                            : ObsidianViewMode.reading;
                      });
                    },
                    onSetViewMode: (next) => setState(() => tab.viewMode = next),
                    onNavigateBack: (_) {},
                    onNavigateForward: (_) {},
                    onSplitRight: () {},
                    onTogglePinTab: () {},
                    onToggleBookmark: () {},
                    onDeleteNote: () {},
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Live Preview: comment paragraph is visible and header shows book icon (`📖`).
      expect(find.byIcon(Icons.menu_book_outlined), findsOneWidget);
      expect(find.byKey(const Key("obsidian_source_markdown_pane-modes")), findsNothing);
      final liveLayout = tester.state(find.byType(SingleColumnDocumentLayout)) as DocumentLayout;
      final liveCommentBox = liveLayout.getComponentByNodeId("c1")!.context.findRenderObject()! as RenderBox;
      expect(liveCommentBox.size.height, greaterThan(4));

      // 2. Switch to Reading View via View Header toggle (`📖` -> `✎`).
      await tester.tap(find.byKey(const Key("obsidian_mode_toggle_pane-modes")));
      await tester.pumpAndSettle();
      expect(tab.viewMode, ObsidianViewMode.reading);
      expect(find.byIcon(Icons.edit_outlined), findsOneWidget);

      // Pure %%comment%% paragraph collapses completely in Reading View!
      final readingLayout = tester.state(find.byType(SingleColumnDocumentLayout)) as DocumentLayout;
      final readingCommentBox = readingLayout.getComponentByNodeId("c1")!.context.findRenderObject()! as RenderBox;
      expect(readingCommentBox.size.height, 0);

      // Interactive task checkbox still toggles in Reading View!
      final taskNode = note.document.getNodeById("t1")! as TaskNode;
      expect(taskNode.isComplete, isFalse);
      await tester.tap(find.byKey(const Key("obsidian_checkbox_t1")));
      await tester.pumpAndSettle();
      expect((note.document.getNodeById("t1")! as TaskNode).isComplete, isTrue);

      // Plain hover over `[[Design System]]` (no Cmd!) triggers Page Preview in Reading View.
      final linkRect = readingLayout.getRectForPosition(
        const DocumentPosition(nodeId: "p1", nodePosition: TextNodePosition(offset: 11)),
      )!;
      final linkGlobal = readingLayout.getGlobalOffsetFromDocumentOffset(linkRect.center);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: const Offset(4, 4));
      await mouse.moveTo(linkGlobal);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("obsidian_page_preview_card")), findsOneWidget);
      await mouse.moveTo(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("obsidian_page_preview_card")), findsNothing);

      // 3. Open `⋮` More Options -> `Source mode`.
      await tester.tap(find.byKey(const Key("obsidian_more_options_pane-modes")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("obsidian_more_item_toggle_source")));
      await tester.pumpAndSettle();

      expect(tab.viewMode, ObsidianViewMode.source);
      final sourceWidget = tester.widget<SelectableText>(
        find.byKey(const Key("obsidian_source_markdown_pane-modes")),
      );
      final renderedSource = sourceWidget.textSpan!.toPlainText();
      expect(renderedSource, contains("---"));
      expect(renderedSource, contains("tags:"));
      expect(renderedSource, contains("## Overview"));
      expect(renderedSource, contains("[[Design System]]"));
      expect(renderedSource, contains("**bold**"));
      expect(renderedSource, contains("- [x] Publish changelog"));
      expect(renderedSource, contains("%%Internal review note: double-check contrast%%"));
      expect(renderedSource, isNot(contains("%%%%")));

      // 4. Switch back to Live Preview via `⋮` More Options -> `Live Preview`.
      await tester.tap(find.byKey(const Key("obsidian_more_options_pane-modes")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("obsidian_more_item_toggle_source")));
      await tester.pumpAndSettle();
      expect(tab.viewMode, ObsidianViewMode.livePreview);

      // Verify `⌘E` toggles Live Preview -> Reading View at pane level too.
      controller.focusEditor();
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
      expect(tab.viewMode, ObsidianViewMode.reading);
    },
  );
}
