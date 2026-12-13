import "package:material_ui/material_ui.dart";
import "package:super_editor_obsidian/features/workspace/obsidian_workspace_screen.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

/// Root Flutter application widget for the **Obsidian 1.15.1 (macOS Desktop)** clone.
///
/// Exposes clean configuration knobs for tests, visual verification captures, and demo recordings.
class ObsidianApp extends StatelessWidget {
  const ObsidianApp({
    super.key,
    this.initialDarkTheme = true,
    this.initialNotes,
    this.initialSelectedNoteId,
    this.initialOpenNoteIds,
    this.initialViewMode = ObsidianViewMode.livePreview,
    this.initialShowLeftSidebar = true,
    this.initialShowRightSidebar = false,
    this.initialRightSidebarTab = ObsidianRightSidebarTab.outline,
    this.initialShowRibbon = false,
    this.initialStackedTabs = false,
    this.initialSplitNoteId,
    this.initialSplitViewMode = ObsidianViewMode.reading,
    this.initialCommandPaletteOpen = false,
    this.initialQuickSwitcherOpen = false,
    this.initialFindBarVisible = false,
    this.showWindowTrafficLights = true,
    this.vaultName = "Obsidian Vault",
  });

  final bool initialDarkTheme;
  final List<ObsidianNote>? initialNotes;
  final String? initialSelectedNoteId;
  final List<String>? initialOpenNoteIds;
  final ObsidianViewMode initialViewMode;
  final bool initialShowLeftSidebar;
  final bool initialShowRightSidebar;
  final ObsidianRightSidebarTab initialRightSidebarTab;
  final bool initialShowRibbon;
  final bool initialStackedTabs;
  final String? initialSplitNoteId;
  final ObsidianViewMode initialSplitViewMode;
  final bool initialCommandPaletteOpen;
  final bool initialQuickSwitcherOpen;
  final bool initialFindBarVisible;
  final bool showWindowTrafficLights;
  final String vaultName;

  @override
  Widget build(BuildContext context) {
    final seedTheme = initialDarkTheme ? ObsidianThemeData.dark : ObsidianThemeData.light;

    return MaterialApp(
      title: "Obsidian",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: seedTheme.brightness,
        scaffoldBackgroundColor: seedTheme.editorCanvas,
        colorScheme: ColorScheme.fromSeed(
          brightness: seedTheme.brightness,
          seedColor: seedTheme.accent,
        ),
        fontFamily: ObsidianThemeData.bodyFontFamily,
        fontFamilyFallback: ObsidianThemeData.bodyFontFallback,
        useMaterial3: true,
      ),
      home: ObsidianWorkspaceScreen(
        initialDarkTheme: initialDarkTheme,
        initialNotes: initialNotes,
        initialSelectedNoteId: initialSelectedNoteId,
        initialOpenNoteIds: initialOpenNoteIds,
        initialViewMode: initialViewMode,
        initialShowLeftSidebar: initialShowLeftSidebar,
        initialShowRightSidebar: initialShowRightSidebar,
        initialRightSidebarTab: initialRightSidebarTab,
        initialShowRibbon: initialShowRibbon,
        initialStackedTabs: initialStackedTabs,
        initialSplitNoteId: initialSplitNoteId,
        initialSplitViewMode: initialSplitViewMode,
        initialCommandPaletteOpen: initialCommandPaletteOpen,
        initialQuickSwitcherOpen: initialQuickSwitcherOpen,
        initialFindBarVisible: initialFindBarVisible,
        showWindowTrafficLights: showWindowTrafficLights,
        vaultName: vaultName,
      ),
    );
  }
}
