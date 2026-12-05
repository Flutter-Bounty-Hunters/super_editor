import "package:flutter_test/flutter_test.dart";
import "package:flutter_test_runners/flutter_test_runners.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

void main() {
  group("SuperEditor", () {
    testWidgetsOnAllPlatforms("can layout with shrinkwrap in a column", (tester) async {
      final composer = MutableDocumentComposer();
      final docEditor = createDefaultDocumentEditor(
        document: MutableDocument.empty(),
        composer: composer,
      );
      // This must not fail with infinite height constraints.
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          // The Column gives SuperEditor unbounded height, which is what this test is about.
          // ignore: leancode_lint/avoid_single_child_in_multi_child_widgets
          body: Column(
            children: [
              SuperEditor(
                editor: docEditor,
                shrinkWrap: true,
              ),
            ],
          ),
        ),
      ));
    });
  });
}
