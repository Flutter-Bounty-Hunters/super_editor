import "package:feather/features/editor/quill_editor_view.dart";
import "package:feather/infrastructure/theme/quill_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Root Flutter application for the Quill Rich Text Editor v2.0.3 clone.
///
/// Mirrors the real standalone Quill demo (`https://quilljs.com/standalone/full`
/// and `https://quilljs.com/playground/snow`, `S01`–`S03`): a flat `#FFFFFF`
/// page directly hosting `.ql-toolbar.ql-snow` + `.ql-container.ql-snow` with
/// zero invented outer chrome.
class QuillApp extends StatelessWidget {
  const QuillApp({
    super.key,
    this.themeMode = QuillThemeMode.snowFull,
    this.initialDocument,
    this.onControllerReady,
    this.showBubbleBorder = false,
  });

  final QuillThemeMode themeMode;
  final MutableDocument? initialDocument;
  final ValueChanged<QuillCloneController>? onControllerReady;
  final bool showBubbleBorder;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Quill Rich Text Editor",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: QuillTypography.sansSerifFamily,
        scaffoldBackgroundColor: QuillColors.pageBackground,
        colorScheme: const ColorScheme.light(
          primary: QuillColors.activeBlue,
          surface: QuillColors.pageBackground,
          onSurface: QuillColors.textPrimary,
        ),
      ),
      home: Scaffold(
        backgroundColor: QuillColors.pageBackground,
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: QuillEditorView(
            themeMode: themeMode,
            initialDocument: initialDocument,
            onControllerReady: onControllerReady,
            showBubbleBorder: showBubbleBorder,
          ),
        ),
      ),
    );
  }
}
