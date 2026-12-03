import "package:example_chat/floating_chat_editor_demo/floating_chat_editor_demo_configured.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

void main() {
  initLoggers(Level.ALL, {
    // messagePageLayoutLog,
    // messageEditorHeightLog,
  });

  runApp(
    const MaterialApp(
      home: FloatingChatEditorBuilderDemo(),
    ),
  );
}
