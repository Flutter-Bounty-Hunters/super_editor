import "package:material_ui/material_ui.dart";
import "package:super_editor_example/demos/super_reader/demo_super_reader.dart";

/// A demo of a [SuperReader] experience.
///
/// This demo only shows a single, typical [SuperReader]. To see a variety of
/// demos, see the main demo experience in this project.
void main() {
  runApp(
    const MaterialApp(
      home: Scaffold(
        body: SuperReaderDemo(),
      ),
    ),
  );
}
