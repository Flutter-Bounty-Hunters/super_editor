import "package:example_docs/features/workspace/docs_models.dart";
import "package:example_docs/features/workspace/docs_workspace_screen.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:material_ui/material_ui.dart";

/// Google Docs (Web Desktop — Material Design 3 Refresh + 2024–2026) clone
/// built on `super_editor`.
class DocsApp extends StatelessWidget {
  const DocsApp({
    super.key,
    this.initialPageless = false,
    this.initialShowLeftSidebar = true,
    this.initialRightSidebar = DocsRightSidebarKind.none,
    this.initialEditingMode = DocsEditingMode.editing,
    this.initialBlankDocument = false,
    this.initialShowNonPrintingChars = false,
    this.initialShowLineNumbers = false,
    this.initialOpenAtMenu = false,
    this.initialMarkdownBadge = false,
    this.initialTabId,
  });

  final bool initialPageless;
  final bool initialShowLeftSidebar;
  final DocsRightSidebarKind initialRightSidebar;
  final DocsEditingMode initialEditingMode;
  final bool initialBlankDocument;
  final bool initialShowNonPrintingChars;
  final bool initialShowLineNumbers;
  final bool initialOpenAtMenu;
  final bool initialMarkdownBadge;
  final String? initialTabId;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Google Docs",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        fontFamily: DocsThemeData.uiFontFamily,
        colorScheme: ColorScheme.fromSeed(
          seedColor: DocsThemeData.primaryBlue,
          brightness: Brightness.light,
          surface: DocsThemeData.pageSheet,
        ),
        scaffoldBackgroundColor: DocsThemeData.canvasPagedBackground,
      ),
      home: DocsWorkspaceScreen(
        initialPageless: initialPageless,
        initialShowLeftSidebar: initialShowLeftSidebar,
        initialRightSidebar: initialRightSidebar,
        initialEditingMode: initialEditingMode,
        initialBlankDocument: initialBlankDocument,
        initialShowNonPrintingChars: initialShowNonPrintingChars,
        initialShowLineNumbers: initialShowLineNumbers,
        initialOpenAtMenu: initialOpenAtMenu,
        initialMarkdownBadge: initialMarkdownBadge,
        initialTabId: initialTabId,
      ),
    );
  }
}
