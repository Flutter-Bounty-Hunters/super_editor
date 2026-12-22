import "package:antigravity/app.dart";
import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/infrastructure/theme/antigravity_icons.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

void main() {
  Future<void> pumpAntigravity(
    WidgetTester tester, {
    AntigravityWorkspaceController? controller,
  }) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(AntigravityApp(controller: controller));
    await tester.pumpAndSettle();
  }

  group("Antigravity App Workspace", () {
    testWidgets("renders default 3-pane workspace with sidebar, conversation stream, and Implementation Plan", (
      tester,
    ) async {
      await pumpAntigravity(tester);

      expect(find.byKey(const Key("antigravity_workspace_card")), findsOneWidget);
      expect(find.byKey(const Key("antigravity_sidebar_settings")), findsOneWidget);
      expect(find.text("Settings"), findsOneWidget);
      expect(find.text("New Conversation"), findsOneWidget);
      expect(find.text("bookmarks-api"), findsWidgets);
      expect(find.text("Add Bookmark Get Endpoint"), findsWidgets);
      expect(find.text("Implementation Plan"), findsWidgets);
      expect(find.text("Proceed"), findsOneWidget);
      expect(find.text("Gemini 4 Neon"), findsOneWidget);
      expect(find.text("Default"), findsOneWidget);
    });

    testWidgets("supports inline artifact comment -> docked 1 Comment chip -> Proceed -> Walkthrough", (
      tester,
    ) async {
      final controller = AntigravityWorkspaceController();
      addTearDown(controller.dispose);
      await pumpAntigravity(tester, controller: controller);

      // Open inline comment composer from Artifact overflow (`⋮`) menu
      await tester.tap(find.byKey(const Key("antigravity_artifact_more_menu")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("antigravity_artifact_comment_btn")));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("antigravity_inline_comment_composer")), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key("antigravity_inline_comment_input")),
        "Also test non-numeric IDs like /v1/bookmarks/abc",
      );
      await tester.tap(find.byKey(const Key("antigravity_inline_comment_submit")));
      await tester.pumpAndSettle();

      // Right-margin comment icon appears on artifact AND integrated '1 Comment' band appears inside composer
      expect(controller.pendingComments.length, 1);
      final savedCommentId = controller.pendingComments.first.id;
      expect(find.byKey(Key("antigravity_margin_comment_btn_$savedCommentId")), findsOneWidget);
      expect(find.byKey(const Key("antigravity_composer_comments_chip")), findsOneWidget);
      expect(find.text("1 Comment"), findsOneWidget);

      // Opening the '1 Comment' band previews the comment grouped under Implementation Plan (`S11`)
      await tester.tap(find.byKey(const Key("antigravity_composer_comments_chip")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("antigravity_pending_comments_popover")), findsOneWidget);
      expect(find.text("Also test non-numeric IDs like /v1/bookmarks/abc"), findsOneWidget);

      // Close popover and click Proceed button on the Implementation Plan artifact card
      await tester.tap(find.byKey(const Key("antigravity_composer_comments_chip")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("antigravity_proceed_btn_art_plan_bookmarks")));
      await tester.pumpAndSettle();

      // Walkthrough tab opens and Proceeded with 1 comment badge renders in stream
      expect(find.text("Walkthrough"), findsWidgets);
      expect(find.text("Proceeded with 1 comment"), findsOneWidget);
      expect(controller.pendingComments, isEmpty);
    });

    testWidgets("supports model & permissions pickers and Overview panel customization", (tester) async {
      final controller = AntigravityWorkspaceController();
      addTearDown(controller.dispose);
      await pumpAntigravity(tester, controller: controller);

      // Switch model to Gemini 4 Carbon and effort to High
      await tester.tap(find.byKey(const Key("antigravity_composer_model_picker")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("antigravity_model_item_gemini4Carbon")));
      await tester.pumpAndSettle();
      expect(controller.selectedModel, AntigravityModel.gemini4Carbon);

      await tester.tap(find.byKey(const Key("antigravity_composer_model_picker")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("antigravity_effort_high")));
      await tester.pumpAndSettle();
      expect(controller.reasoningEffort, ReasoningEffort.high);

      // Switch permission preset to Auto
      await tester.tap(find.byKey(const Key("antigravity_composer_permissions_picker")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("antigravity_permission_item_auto")));
      await tester.pumpAndSettle();
      expect(controller.permissionPreset, PermissionPreset.auto);

      // Toggle Overview panel & customize visible sections
      controller.toggleOverviewPanel();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("antigravity_overview_panel")), findsOneWidget);
      expect(find.text("Overview"), findsOneWidget);
      expect(find.text("Review"), findsOneWidget);
      expect(find.text("Files"), findsOneWidget);
      expect(find.text("Terminal"), findsOneWidget);
      expect(find.text("Plugins"), findsOneWidget);

      await tester.tap(find.byKey(const Key("antigravity_overview_customize_btn")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("antigravity_overview_section_toggle_Documents")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("antigravity_overview_section_toggle_Links")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("antigravity_overview_customize_btn")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("antigravity_overview_doc_bookmarks.js")), findsOneWidget);
      expect(find.byKey(const Key("antigravity_overview_link_browser")), findsOneWidget);
    });

    testWidgets("supports Review Changes tab, inline diff comment, and Commit dialog", (tester) async {
      final controller = AntigravityWorkspaceController();
      addTearDown(controller.dispose);
      await pumpAntigravity(tester, controller: controller);

      // Open Overview card and tap Review
      await tester.tap(find.byKey(const Key("antigravity_header_overview_btn")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("antigravity_overview_review_btn")));
      await tester.pumpAndSettle();

      expect(find.text("Uncommitted"), findsOneWidget);
      expect(find.textContaining("bookmarks.js"), findsWidgets);
      expect(find.textContaining("bookmarks.test.js"), findsWidgets);

      // Expand `+6 more lines` hidden context hunk
      await tester.tap(find.byKey(const Key("antigravity_diff_expand_diff_bookmarks_js_3")));
      await tester.pumpAndSettle();
      expect(find.textContaining("const router = Router();"), findsOneWidget);

      // Add an inline diff comment on line 18 of bookmarks.js (`S16`)
      await tester.tap(find.byKey(const Key("antigravity_diff_add_comment_diff_bookmarks_js_18")));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key("antigravity_diff_comment_input")),
        "Verify req.params.id sanitization",
      );
      await tester.tap(find.byKey(const Key("antigravity_diff_comment_submit")));
      await tester.pumpAndSettle();

      expect(find.text("Verify req.params.id sanitization"), findsOneWidget);
      expect(controller.pendingComments.length, 1);

      // Edit the inline diff comment via its `Edit Comment` pill (`S16`)
      final commentId = controller.pendingComments.first.id;
      final editBtn = find.byKey(Key("antigravity_diff_comment_edit_$commentId"));
      await tester.ensureVisible(editBtn);
      await tester.pumpAndSettle();
      await tester.tap(editBtn);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key("antigravity_diff_comment_input")),
        'Return 400 with { error: "invalid_id" } when the id is not a number.',
      );
      final saveBtn = find.byKey(const Key("antigravity_diff_comment_submit"));
      await tester.ensureVisible(saveBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();
      expect(
        find.text('Return 400 with { error: "invalid_id" } when the id is not a number.'),
        findsOneWidget,
      );

      // Commit changes via Commit dialog
      await tester.tap(find.byKey(const Key("antigravity_review_commit_btn")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("antigravity_commit_confirm_btn")));
      await tester.pumpAndSettle();

      expect(find.text("Working tree clean"), findsOneWidget);
    });

    testWidgets("supports Command Palette, Find bar, Maximize floating composer, and Forking", (
      tester,
    ) async {
      final controller = AntigravityWorkspaceController();
      addTearDown(controller.dispose);
      await pumpAntigravity(tester, controller: controller);

      // Command Palette via Sidebar Search button
      await tester.tap(find.byKey(const Key("antigravity_sidebar_search")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("antigravity_command_palette_input")), findsOneWidget);
      await tester.enterText(find.byKey(const Key("antigravity_command_palette_input")), "Verify Antigravity");
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("antigravity_palette_item_0")));
      await tester.pumpAndSettle();

      expect(controller.activeConversation.title, "Verify Antigravity Site");

      // Open Find bar
      controller.openFindBar();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("antigravity_find_bar_input")), findsOneWidget);
      await tester.enterText(find.byKey(const Key("antigravity_find_bar_input")), "Antigravity");
      await tester.pumpAndSettle();
      expect(find.textContaining(" of "), findsOneWidget);
      await tester.tap(find.byKey(const Key("antigravity_find_bar_close")));
      await tester.pumpAndSettle();

      // Maximize side panel -> shows floating composer pill
      await tester.tap(find.byKey(const Key("antigravity_side_panel_maximize")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("antigravity_floating_composer_input")), findsOneWidget);

      // Restore side panel
      await tester.tap(find.byKey(const Key("antigravity_side_panel_maximize")));
      await tester.pumpAndSettle();

      // Fork conversation from turn menu
      final initialCount = controller.conversations.length;
      final forkBtn = find.byKey(const Key("antigravity_fork_btn_turn_site_a1"));
      await tester.ensureVisible(forkBtn);
      await tester.pumpAndSettle();
      await tester.tap(forkBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("antigravity_fork_new_worktree")));
      await tester.pumpAndSettle();

      expect(controller.conversations.length, initialCount + 1);
      expect(controller.activeConversation.forkedFromTitle, "Verify Antigravity Site");
      expect(controller.activeConversation.branchName, contains("worktree"));
    });

    testWidgets("supports composer Add Context (inline @ mention & / command tokens) and submitting a prompt", (
      tester,
    ) async {
      final controller = AntigravityWorkspaceController();
      addTearDown(controller.dispose);
      await pumpAntigravity(tester, controller: controller);

      final initialTurns = controller.activeConversation.turns.length;

      // Open '+' Add Context menu and trigger bare '@' picker (`Rules` & `Conversation` only)
      await tester.tap(find.byKey(const Key("antigravity_composer_add_context")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Mention File or Rule"));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("antigravity_mention_popover")), findsOneWidget);
      expect(find.byKey(const Key("antigravity_mention_item_0")), findsOneWidget);
      expect(find.byKey(const Key("antigravity_mention_item_1")), findsOneWidget);
      expect(find.byKey(const Key("antigravity_mention_item_2")), findsNothing);

      // Drill into `Rules` (`@rules:`), then select the first workspace rule as an inline token
      await tester.tap(find.byKey(const Key("antigravity_mention_item_0")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("antigravity_mention_popover")), findsOneWidget);
      await tester.tap(find.byKey(const Key("antigravity_mention_item_0")));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("antigravity_mention_popover")), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key("antigravity_composer_editor")),
          matching: find.byType(AntigravityInlineTokenWidget),
        ),
        findsOneWidget,
      );

      // Open '+' Add Context menu and trigger flat '/' slash command picker (`S19`)
      await tester.tap(find.byKey(const Key("antigravity_composer_add_context")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Run Slash Command"));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("antigravity_slash_popover")), findsOneWidget);
      expect(find.text("btw"), findsOneWidget);
      await tester.tap(find.byKey(const Key("antigravity_slash_item_0")));
      await tester.pumpAndSettle();

      // Both slash command and mention tokens live inline inside SuperEditor
      expect(
        find.descendant(
          of: find.byKey(const Key("antigravity_composer_editor")),
          matching: find.byType(AntigravityInlineTokenWidget),
        ),
        findsNWidgets(2),
      );

      // Send button should now be active because inline tokens are present
      await tester.tap(find.byKey(const Key("antigravity_composer_send_button")));
      await tester.pumpAndSettle();

      // User turn + simulated agent turn appended, preserving ordered inline segments
      expect(controller.activeConversation.turns.length, initialTurns + 2);
      final userTurn = controller.activeConversation.turns[initialTurns];
      expect(userTurn.commandChips.map((c) => c.label), contains("btw"));
      expect(userTurn.mentionChips, hasLength(1));
      expect(userTurn.inlineSegments.whereType<PromptChipSegment>(), hasLength(2));
    });

    testWidgets("renders Screen 1 browser showcase with interactive navigation, locale toggle, and banner dismissal", (
      tester,
    ) async {
      final controller = AntigravityWorkspaceController.screen1BrowserShowcase();
      addTearDown(controller.dispose);
      await pumpAntigravity(tester, controller: controller);

      expect(find.text("Verify Antigravity Site"), findsWidgets);
      expect(find.text("antigravity.google"), findsWidgets);
      expect(find.text("Experience liftoff with the\nnext-gen agent platform"), findsOneWidget);

      // Navigate to /download via Download CTA and back via browser toolbar
      await tester.tap(find.text("Download"));
      await tester.pumpAndSettle();
      expect(find.text("antigravity.google/download"), findsOneWidget);

      await tester.tap(find.byKey(const Key("antigravity_browser_back")));
      await tester.pumpAndSettle();
      expect(find.text("antigravity.google"), findsWidgets);

      // Switch locale & dismiss release banner
      await tester.tap(find.byKey(const Key("antigravity_browser_locale_btn")));
      await tester.pumpAndSettle();
      expect(find.text("DE"), findsOneWidget);

      await tester.tap(find.byKey(const Key("antigravity_browser_dismiss_banner")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("antigravity_browser_announcement")), findsNothing);
    });

    testWidgets("supports live Artifact Markdown editing with headings, lists, inline formatting, callouts, and code blocks", (
      tester,
    ) async {
      final controller = AntigravityWorkspaceController();
      addTearDown(controller.dispose);
      await pumpAntigravity(tester, controller: controller);

      // Enter Edit Markdown mode via the artifact `⋮` overflow menu
      await tester.tap(find.byKey(const Key("antigravity_artifact_more_menu")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("antigravity_artifact_edit_toggle")));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("antigravity_artifact_editing_badge")), findsOneWidget);
      expect(find.byKey(const Key("antigravity_artifact_done_editing_btn")), findsOneWidget);

      final editorFinder = find.byKey(const Key("antigravity_artifact_editor_art_plan_bookmarks"));
      final se = tester.widget<SuperEditor>(editorFinder);
      final editor = se.editor;
      final doc = editor.document;

      // Place caret at the end of the Goal Description body paragraph (`p_2`) and insert a new section
      final goalPara = doc.getNodeAt(2)! as TextNode;
      editor.execute([
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: goalPara.id,
              nodePosition: TextNodePosition(offset: goalPara.text.length),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      await tester.pump();

      Future<void> typeChars(String text) async {
        for (var i = 0; i < text.length; i++) {
          editor.execute([InsertPlainTextAtCaretRequest(text[i])]);
          await tester.pump();
        }
      }

      // 1. Heading `## Edge Cases`
      editor.execute([InsertNewlineAtCaretRequest()]);
      await tester.pump();
      await typeChars("## Edge Cases");

      // 2. Unordered bullet with live `**bold**` and `` `code` `` inline triggers
      editor.execute([InsertNewlineAtCaretRequest()]);
      await tester.pump();
      await typeChars("- Return `400` for **malformed** IDs");

      // 3. Callout alert `> [!TIP] ` (second Enter on empty bullet exits list to paragraph)
      editor.execute([InsertNewlineAtCaretRequest()]);
      await tester.pump();
      editor.execute([InsertNewlineAtCaretRequest()]);
      await tester.pump();
      await typeChars("> [!TIP] Validate `req.params.id` before querying SQLite.");

      // 4. Fenced code block ```js + Enter
      editor.execute([InsertNewlineAtCaretRequest()]);
      await tester.pump();
      await typeChars("```js");
      editor.execute([InsertNewlineAtCaretRequest()]);
      await tester.pump();
      await typeChars(r"if (!/^\d+$/.test(req.params.id)) return res.status(400);");

      // Exit edit mode via the header `Done` button
      await tester.tap(find.byKey(const Key("antigravity_artifact_done_editing_btn")));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("antigravity_artifact_editing_badge")), findsNothing);

      // Verify lossless Markdown serialization persisted back into the controller
      final updatedMd = controller.artifactById("art_plan_bookmarks")!.markdownContent;
      expect(updatedMd, contains("## Edge Cases"));
      expect(updatedMd, contains("- Return `400` for **malformed** IDs"));
      expect(updatedMd, contains("> [!TIP]\n> Validate `req.params.id` before querying SQLite."));
      expect(updatedMd, contains("```js\n" r"if (!/^\d+$/.test(req.params.id)) return res.status(400);" "\n```"));
    });
  });
}
