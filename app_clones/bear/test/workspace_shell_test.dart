import "package:bear/app.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

void main() {
  group("Workspace Shell & Chrome", () {
    testWidgets("renders 3 panes, switches notes, filters by tag, and creates new note", (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const BearApp());
      await tester.pumpAndSettle();

      // All 3 panes are visible by default.
      expect(find.byKey(const Key("bear_sidebar")), findsOneWidget);
      expect(find.byKey(const Key("bear_note_list")), findsOneWidget);
      expect(find.byType(SuperEditor), findsOneWidget);

      // Hero note ("My 3D printing journal") is selected initially.
      expect(find.byKey(const ValueKey("bear_editor_note-3d-printing-journal")), findsOneWidget);

      // Clicking another note card switches the active document in SuperEditor.
      await tester.tap(find.byKey(const Key("note_card_note-gamepad-stand")));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey("bear_editor_note-gamepad-stand")), findsOneWidget);

      // Filtering by #bear tag in sidebar narrows the note list.
      await tester.tap(find.byKey(const Key("sidebar_tag_bear")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("note_card_note-get-started")), findsOneWidget);
      expect(find.byKey(const Key("note_card_note-gamepad-stand")), findsNothing);

      // Creating a new note selects it immediately.
      await tester.tap(find.byKey(const Key("bear_new_note_button")));
      await tester.pumpAndSettle();
      expect(find.text("Untitled Note"), findsWidgets);
    });

    testWidgets("top-right BIU and Info buttons are clickable and toggle chrome", (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const BearApp());
      await tester.pumpAndSettle();

      // Formatting bar starts offscreen (IgnorePointer ignoring == true).
      final biuFinder = find.byKey(const Key("bear_biu_button"));
      expect(biuFinder, findsOneWidget);

      // Tap BIU -> Formatting bar becomes interactive with all 3 clusters.
      await tester.tap(biuFinder);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("fmt_headings")), findsOneWidget);
      expect(find.byKey(const Key("fmt_todo")), findsOneWidget);
      expect(find.byKey(const Key("fmt_lists")), findsOneWidget);
      expect(find.byKey(const Key("fmt_bold")), findsOneWidget);
      expect(find.byKey(const Key("fmt_italic")), findsOneWidget);
      expect(find.byKey(const Key("fmt_highlight")), findsOneWidget);
      expect(find.byKey(const Key("fmt_link")), findsOneWidget);
      expect(find.byKey(const Key("fmt_table")), findsOneWidget);
      expect(find.byKey(const Key("fmt_photo")), findsOneWidget);
      expect(find.byKey(const Key("fmt_overflow")), findsOneWidget);

      // Tap Info button -> Statistics popover opens.
      await tester.tap(find.byKey(const Key("bear_info_button")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("bear_quick_info_popover")), findsOneWidget);
    });
  });
}
