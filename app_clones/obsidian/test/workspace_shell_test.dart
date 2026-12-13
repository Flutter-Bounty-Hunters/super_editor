import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor_obsidian/app.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";

void main() {
  Future<void> pumpObsidian(
    WidgetTester tester, {
    ObsidianApp app = const ObsidianApp(),
  }) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(app);
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets("renders default dark workspace with tabs, file explorer, and status bar", (tester) async {
    await pumpObsidian(tester);

    expect(find.text("Writing is telepathy"), findsWidgets);
    expect(find.byKey(const ValueKey("obsidian-status-bar")), findsOneWidget);
    expect(find.textContaining("words"), findsOneWidget);
    expect(find.textContaining("backlinks"), findsOneWidget);
  });

  testWidgets("switches notes from File Explorer and toggles Left/Right sidebars and Ribbon", (tester) async {
    await pumpObsidian(tester);

    // Click "Start Here" in the sidebar
    await tester.tap(find.byKey(const ValueKey("obsidian-sidebar-note-note-start-here")));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text("Start Here"), findsWidgets);

    // Open Right Sidebar -> Outline
    await tester.tap(find.byKey(const ValueKey("obsidian-toggle-right-sidebar")));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text("OUTLINE"), findsOneWidget);

    // Switch Right Sidebar to Backlinks & Tags
    await tester.tap(find.byKey(const ValueKey("obsidian-right-tab-backlinks")));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text("BACKLINKS"), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey("obsidian-right-tab-tags")));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text("TAGS"), findsOneWidget);

    // Toggle Left Ribbon via footer button
    await tester.tap(find.byKey(const ValueKey("obsidian-footer-ribbon-toggle")));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byKey(const ValueKey("obsidian-ribbon-command-palette")), findsOneWidget);
  });

  testWidgets("opens Command Palette with ⌘P and executes theme toggle command", (tester) async {
    await pumpObsidian(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyP);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyP);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(const ValueKey("obsidian-command-palette-modal")), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey("obsidian-command-palette-input")), "light theme");
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey("obsidian-command-item-toggle-theme")));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(const ValueKey("obsidian-command-palette-modal")), findsNothing);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, const Color(0xFFFFFFFF));
  });

  testWidgets("opens Quick Switcher with ⌘O and switches to Mineral Hardness", (tester) async {
    await pumpObsidian(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyO);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyO);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(const ValueKey("obsidian-quick-switcher-modal")), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey("obsidian-quick-switcher-input")), "Mineral");
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(find.byKey(const ValueKey("obsidian-quick-switcher-item-note-mineral-hardness")));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(const ValueKey("obsidian-quick-switcher-modal")), findsNothing);
    expect(find.text("Mineral Hardness"), findsWidgets);
  });

  testWidgets("supports Stacked Tabs mode and Split Right side-by-side panes", (tester) async {
    await pumpObsidian(
      tester,
      app: const ObsidianApp(
        initialStackedTabs: true,
        initialOpenNoteIds: [
          "note-writing-is-telepathy",
          "note-evergreen-notes",
          "note-on-writing",
        ],
      ),
    );

    expect(find.byKey(const ValueKey("obsidian-stacked-tabs-view")), findsOneWidget);

    // Split Right renders two panes simultaneously
    await pumpObsidian(
      tester,
      app: const ObsidianApp(
        key: ValueKey("split-mode-app"),
        initialSelectedNoteId: "note-writing-is-telepathy",
        initialSplitNoteId: "note-writing-is-telepathy",
        initialSplitViewMode: ObsidianViewMode.reading,
      ),
    );

    expect(find.byKey(const ValueKey("obsidian-pane-pane-primary")), findsOneWidget);
    expect(find.byKey(const ValueKey("obsidian-pane-pane-split")), findsOneWidget);
  });

  testWidgets("Command Palette (⌘P) -> Enter -> Stacked Tabs spine switching -> Unstack via tab dropdown", (tester) async {
    await pumpObsidian(
      tester,
      app: const ObsidianApp(
        initialShowLeftSidebar: false,
        initialOpenNoteIds: [
          "note-writing-is-telepathy",
          "note-evergreen-notes",
          "note-on-writing",
        ],
      ),
    );

    expect(find.byKey(const ValueKey("obsidian-stacked-tabs-view")), findsNothing);

    // 1. Open Command Palette with ⌘P, fuzzy-filter "stack", and press Enter.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey("obsidian-command-palette-modal")), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey("obsidian-command-palette-input")), "stack");
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey("obsidian-command-palette-modal")), findsNothing);
    expect(find.byKey(const ValueKey("obsidian-stacked-tabs-view")), findsOneWidget);

    // 2. Click the second stacked spine to slide Evergreen Notes into active focus.
    final secondSpine = find.descendant(
      of: find.byKey(const ValueKey("obsidian-stacked-tabs-view")),
      matching: find.text("Evergreen notes"),
    );
    await tester.tap(secondSpine.first);
    await tester.pumpAndSettle();
    expect(find.text("Evergreen notes"), findsWidgets);

    // 3. Open tab bar dropdown (`⌄`) -> `Unstack tabs` to return to horizontal tabs.
    await tester.tap(find.byKey(const ValueKey("obsidian-tab-menu-pane-primary")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("obsidian-tab-menu-stack")));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("obsidian-stacked-tabs-view")), findsNothing);
  });

  testWidgets("cycles Live Preview -> Reading View -> Source Mode via status bar", (tester) async {
    await pumpObsidian(tester);

    final modeButton = find.byKey(const ValueKey("obsidian-status-mode-toggle"));
    expect(modeButton, findsOneWidget);

    // Live Preview -> Reading View
    await tester.tap(modeButton);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byIcon(Icons.menu_book_outlined), findsWidgets);

    // Reading View -> Source Mode
    await tester.tap(modeButton);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text("Source"), findsOneWidget);
  });
}
