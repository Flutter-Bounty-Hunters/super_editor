import "package:material_ui/material_ui.dart";
import "package:medium/features/editor/medium_editor_screen.dart";
import "package:super_editor/super_editor.dart";

/// Root application widget for the Medium Web Story Editor clone.
class MediumCloneApp extends StatelessWidget {
  const MediumCloneApp({
    super.key,
    this.initialDocument,
    this.initialDarkMode = false,
  });

  final MutableDocument? initialDocument;
  final bool initialDarkMode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Medium — New Story",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFFFFFFF),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A8917),
          brightness: Brightness.light,
        ),
      ),
      home: MediumEditorScreen(
        initialDocument: initialDocument,
        initialDarkMode: initialDarkMode,
      ),
    );
  }
}
