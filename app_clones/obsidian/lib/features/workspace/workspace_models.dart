import "package:flutter/foundation.dart";

/// Active rendering/editing mode for an Obsidian pane tab (`ux_behaviors.md` §1.1).
enum ObsidianViewMode {
  livePreview("Live Preview"),
  reading("Reading view"),
  source("Source mode");

  const ObsidianViewMode(this.label);

  final String label;

  bool get isReading => this == ObsidianViewMode.reading;
  bool get isSource => this == ObsidianViewMode.source;
  bool get isLivePreview => this == ObsidianViewMode.livePreview;
}

/// Active view in the collapsible Left Sidebar (`S01`–`S03`).
enum ObsidianLeftSidebarTab {
  files("Files"),
  search("Search"),
  bookmarks("Bookmarks");

  const ObsidianLeftSidebarTab(this.label);

  final String label;
}

/// Active contextual document panel in the collapsible Right Sidebar (`visual_spec.md` §1.5).
enum ObsidianRightSidebarTab {
  outline("Outline"),
  backlinks("Backlinks"),
  tags("Tags"),
  footnotes("Footnotes");

  const ObsidianRightSidebarTab(this.label);

  final String label;
}

/// Sort order for the File Explorer tree (`S02`, `S03`).
enum ObsidianFileSortOrder {
  nameAsc("File name (A to Z)"),
  nameDesc("File name (Z to A)"),
  modifiedDesc("Modified time (new to old)");

  const ObsidianFileSortOrder(this.label);

  final String label;
}

/// Represents an open document tab inside a pane group, complete with pin state and per-tab history (`S05`, `S06`).
class ObsidianEditorTab {
  ObsidianEditorTab({
    required this.id,
    required this.noteId,
    this.viewMode = ObsidianViewMode.livePreview,
    this.isPinned = false,
    List<String>? backStack,
    List<String>? forwardStack,
  })  : backStack = List<String>.from(backStack ?? const []),
        forwardStack = List<String>.from(forwardStack ?? const []);

  final String id;
  String noteId;
  ObsidianViewMode viewMode;
  bool isPinned;
  final List<String> backStack;
  final List<String> forwardStack;

  bool get canGoBack => backStack.isNotEmpty;
  bool get canGoForward => forwardStack.isNotEmpty;

  void navigateTo(String nextNoteId) {
    if (nextNoteId == noteId) {
      return;
    }
    backStack.add(noteId);
    noteId = nextNoteId;
    forwardStack.clear();
  }

  void goBack({int steps = 1}) {
    for (var i = 0; i < steps && backStack.isNotEmpty; i++) {
      forwardStack.add(noteId);
      noteId = backStack.removeLast();
    }
  }

  void goForward({int steps = 1}) {
    for (var i = 0; i < steps && forwardStack.isNotEmpty; i++) {
      backStack.add(noteId);
      noteId = forwardStack.removeLast();
    }
  }
}

/// A workspace tab group (either the primary pane or a split pane, `S01`, `S08`).
class ObsidianPaneGroup {
  ObsidianPaneGroup({
    required this.id,
    required List<ObsidianEditorTab> tabs,
    required this.activeTabId,
  }) : tabs = List<ObsidianEditorTab>.from(tabs);

  final String id;
  final List<ObsidianEditorTab> tabs;
  String activeTabId;

  ObsidianEditorTab get activeTab {
    return tabs.firstWhere(
      (t) => t.id == activeTabId,
      orElse: () => tabs.first,
    );
  }
}

/// Command entry shown inside the Obsidian Command Palette (`⌘P`, `S06`).
@immutable
class ObsidianPaletteCommand {
  const ObsidianPaletteCommand({
    required this.id,
    required this.title,
    required this.onExecute,
    this.shortcut,
  });

  final String id;
  final String title;
  final String? shortcut;
  final VoidCallback onExecute;
}
