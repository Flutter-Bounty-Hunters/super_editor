import "package:example_chat/keyboard_panel_scaffold/keyboard_panel_scaffold_demo.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

void main() {
  initLoggers(Level.ALL, {
    // messagePageLayoutLog,
    // messageEditorHeightLog,
  });

  runApp(
    const MaterialApp(
      home: KeyboardPanelScaffoldDemo(),
    ),
  );
}
