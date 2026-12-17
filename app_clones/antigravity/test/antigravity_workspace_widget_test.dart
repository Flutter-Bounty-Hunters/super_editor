import "package:antigravity/app.dart";
import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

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

      // Comment card appears in artifact AND integrated '1 Comment' band appears inside composer
      expect(find.text("Also test non-numeric IDs like /v1/bookmarks/abc"), findsOneWidget);
      expect(find.byKey(const Key("antigravity_composer_comments_chip")), findsOneWidget);
      expect(find.text("1 Comment"), findsOneWidget);

      // Click Proceed button on the Implementation Plan artifact card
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

      // Switch model to Gemini 4 Carbon
      await tester.tap(find.byKey(const Key("antigravity_composer_model_picker")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Gemini 4 Carbon"));
      await tester.pumpAndSettle();
      expect(controller.selectedModel, AntigravityModel.gemini4Carbon);

      // Switch permission preset to Auto
      await tester.tap(find.byKey(const Key("antigravity_composer_permissions_picker")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Auto"));
      await tester.pumpAndSettle();
      expect(controller.permissionPreset, PermissionPreset.auto);

      // Toggle Overview panel
      controller.toggleOverviewPanel();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("antigravity_overview_panel")), findsOneWidget);
      expect(find.text("Overview"), findsOneWidget);
      expect(find.text("Review"), findsOneWidget);
      expect(find.text("Files"), findsOneWidget);
      expect(find.text("Terminal"), findsOneWidget);
      expect(find.text("Plugins"), findsOneWidget);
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

      // Add an inline diff comment on line 10 of bookmarks.js
      await tester.tap(find.byKey(const Key("antigravity_diff_add_comment_diff_bookmarks_js_10")));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key("antigravity_diff_comment_input")),
        "Verify req.params.id sanitization",
      );
      await tester.tap(find.byKey(const Key("antigravity_diff_comment_submit")));
      await tester.pumpAndSettle();

      expect(find.text("Verify req.params.id sanitization"), findsOneWidget);
      expect(controller.pendingComments.length, 1);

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

    testWidgets("supports composer Add Context (@ mention & / command) and submitting a prompt", (tester) async {
      final controller = AntigravityWorkspaceController();
      addTearDown(controller.dispose);
      await pumpAntigravity(tester, controller: controller);

      final initialTurns = controller.activeConversation.turns.length;

      // Open '+' Add Context menu and trigger '@' file mention picker
      await tester.tap(find.byKey(const Key("antigravity_composer_add_context")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Mention File or Rule"));
      await tester.pumpAndSettle();

      // Select first mention autocomplete item
      expect(find.byKey(const Key("antigravity_mention_popover")), findsOneWidget);
      await tester.tap(find.byKey(const Key("antigravity_mention_item_0")));
      await tester.pumpAndSettle();

      // Open '+' Add Context menu and trigger '/' slash command picker
      await tester.tap(find.byKey(const Key("antigravity_composer_add_context")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Run Slash Command"));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("antigravity_slash_popover")), findsOneWidget);
      await tester.tap(find.byKey(const Key("antigravity_slash_item_0")));
      await tester.pumpAndSettle();

      // Send button should now be active because chips are present
      await tester.tap(find.byKey(const Key("antigravity_composer_send_button")));
      await tester.pumpAndSettle();

      // User turn + simulated agent turn appended
      expect(controller.activeConversation.turns.length, initialTurns + 2);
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
  });
}
