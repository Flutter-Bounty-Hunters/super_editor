import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";
import "package:super_editor_obsidian/features/editor/obsidian_editor_pane.dart";
import "package:super_editor_obsidian/features/workspace/obsidian_left_sidebar.dart";
import "package:super_editor_obsidian/features/workspace/obsidian_modals.dart";
import "package:super_editor_obsidian/features/workspace/obsidian_ribbon.dart";
import "package:super_editor_obsidian/features/workspace/obsidian_right_sidebar.dart";
import "package:super_editor_obsidian/features/workspace/obsidian_stacked_tabs.dart";
import "package:super_editor_obsidian/features/workspace/obsidian_status_bar.dart";
import "package:super_editor_obsidian/features/workspace/obsidian_tab_bar.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_callout_node.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";
import "package:super_editor_obsidian/infrastructure/vault/sample_vault.dart";

/// Complete **Obsidian 1.15.1 (macOS Desktop)** workspace screen (`S01`–`S16`).
///
/// Coordinates:
/// - Light & Dark default themes (`ObsidianThemeData`)
/// - Unified `40 px` tab bar, optional `44 px` Left Ribbon, resizable `260 px` Left Sidebar,
///   collapsible `280 px` Right Sidebar, multi-tab & Split-Right panes, and Stacked Tabs mode
/// - Floating bottom-right Status Bar with live stats
/// - Command Palette (`⌘P`), Quick Switcher (`⌘O`), Vault Search (`⌘⇧F`), and full macOS shortcuts
class ObsidianWorkspaceScreen extends StatefulWidget {
  const ObsidianWorkspaceScreen({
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
  State<ObsidianWorkspaceScreen> createState() => _ObsidianWorkspaceScreenState();
}

class _ObsidianWorkspaceScreenState extends State<ObsidianWorkspaceScreen> {
  late bool _isDarkTheme = widget.initialDarkTheme;
  late List<ObsidianNote> _notes;
  final _extraFolders = <String>["Ideas", "Projects", "References", "Daily", "Clippings"];

  late List<ObsidianPaneGroup> _panes;
  late String _activePaneId;
  final _paneControllers = <String, ObsidianEditorPaneController>{};
  final _closedTabs = <ObsidianEditorTab>[];

  late bool _isLeftSidebarOpen = widget.initialShowLeftSidebar;
  double _leftSidebarWidth = ObsidianThemeData.leftSidebarDefaultWidth;
  ObsidianLeftSidebarTab _activeLeftSidebarTab = ObsidianLeftSidebarTab.files;
  ObsidianFileSortOrder _fileSortOrder = ObsidianFileSortOrder.nameAsc;
  var _vaultSearchQuery = "";
  final _vaultSearchFocusNode = FocusNode();

  late bool _isRightSidebarOpen = widget.initialShowRightSidebar;
  double _rightSidebarWidth = ObsidianThemeData.rightSidebarDefaultWidth;
  late ObsidianRightSidebarTab _activeRightSidebarTab = widget.initialRightSidebarTab;

  late bool _isRibbonVisible = widget.initialShowRibbon;
  late bool _isStackedTabs = widget.initialStackedTabs;
  var _readableLineLength = true;

  late bool _isCommandPaletteOpen = widget.initialCommandPaletteOpen;
  late bool _isQuickSwitcherOpen = widget.initialQuickSwitcherOpen;

  var _idCounter = 100;

  @override
  void initState() {
    super.initState();
    _notes = List<ObsidianNote>.from(widget.initialNotes ?? createInitialObsidianVault());

    final initialNote = _findNoteById(widget.initialSelectedNoteId) ?? _notes.first;
    final initialTabIds = widget.initialOpenNoteIds ??
        [
          initialNote.id,
          if (_notes.length > 1 && initialNote.id != _notes[1].id) _notes[1].id,
        ];

    final primaryTabs = <ObsidianEditorTab>[];
    String? activeTabId;
    for (final noteId in initialTabIds) {
      if (_findNoteById(noteId) == null) {
        continue;
      }
      final tabId = _nextId("tab");
      primaryTabs.add(
        ObsidianEditorTab(
          id: tabId,
          noteId: noteId,
          viewMode: widget.initialViewMode,
        ),
      );
      if (noteId == initialNote.id) {
        activeTabId = tabId;
      }
    }
    if (primaryTabs.isEmpty) {
      final tabId = _nextId("tab");
      primaryTabs.add(ObsidianEditorTab(id: tabId, noteId: initialNote.id, viewMode: widget.initialViewMode));
      activeTabId = tabId;
    }

    const primaryPaneId = "pane-primary";
    _panes = [
      ObsidianPaneGroup(
        id: primaryPaneId,
        tabs: primaryTabs,
        activeTabId: activeTabId ?? primaryTabs.first.id,
      ),
    ];
    _paneControllers[primaryPaneId] = ObsidianEditorPaneController();
    _activePaneId = primaryPaneId;

    if (widget.initialSplitNoteId != null) {
      final splitNote = _findNoteById(widget.initialSplitNoteId) ?? initialNote;
      const splitPaneId = "pane-split";
      final splitTabId = _nextId("tab");
      _panes.add(
        ObsidianPaneGroup(
          id: splitPaneId,
          tabs: [
            ObsidianEditorTab(
              id: splitTabId,
              noteId: splitNote.id,
              viewMode: widget.initialSplitViewMode,
            ),
          ],
          activeTabId: splitTabId,
        ),
      );
      _paneControllers[splitPaneId] = ObsidianEditorPaneController();
    }
  }

  @override
  void dispose() {
    _vaultSearchFocusNode.dispose();
    super.dispose();
  }

  String _nextId(String prefix) {
    _idCounter += 1;
    return "$prefix-$_idCounter";
  }

  ObsidianThemeData get _theme => _isDarkTheme ? ObsidianThemeData.dark : ObsidianThemeData.light;

  Map<String, ObsidianNote> get _notesById => {for (final n in _notes) n.id: n};

  ObsidianNote? _findNoteById(String? id) {
    if (id == null) {
      return null;
    }
    return _notes.where((n) => n.id == id).firstOrNull;
  }

  ObsidianNote? _findNoteByTitle(String title) {
    final normalized = title.trim().toLowerCase();
    return _notes.where((n) => n.title.trim().toLowerCase() == normalized).firstOrNull;
  }

  ObsidianPaneGroup get _activePane {
    return _panes.firstWhere((p) => p.id == _activePaneId, orElse: () => _panes.first);
  }

  ObsidianEditorPaneController get _activeController {
    return _paneControllers.putIfAbsent(_activePane.id, ObsidianEditorPaneController.new);
  }

  ObsidianNote get _activeNote {
    return _findNoteById(_activePane.activeTab.noteId) ?? _notes.first;
  }

  void _selectNoteInPane(String paneId, String noteId, {bool openInNewTab = false}) {
    final pane = _panes.firstWhere((p) => p.id == paneId, orElse: () => _activePane);
    setState(() {
      _activePaneId = pane.id;
      if (openInNewTab || pane.activeTab.isPinned) {
        final existing = pane.tabs.where((t) => t.noteId == noteId).firstOrNull;
        if (existing != null) {
          pane.activeTabId = existing.id;
        } else {
          final newTab = ObsidianEditorTab(id: _nextId("tab"), noteId: noteId);
          pane.tabs.add(newTab);
          pane.activeTabId = newTab.id;
        }
      } else {
        pane.activeTab.navigateTo(noteId);
      }
    });
  }

  void _openNoteByTitle(String paneId, String rawTitle, {bool openInNewTab = false}) {
    final cleaned = rawTitle.trim();
    if (cleaned.isEmpty) {
      return;
    }
    final existing = _findNoteByTitle(cleaned);
    if (existing != null) {
      _selectNoteInPane(paneId, existing.id, openInNewTab: openInNewTab);
      return;
    }

    // Create new note on-the-fly for unresolved [[wikilink]] clicks
    final created = ObsidianNote(
      id: _nextId("note"),
      title: cleaned,
      document: MutableDocument(
        nodes: [
          ParagraphNode(id: _nextId("p"), text: AttributedText("")),
        ],
      ),
    );
    setState(() {
      _notes.add(created);
    });
    _selectNoteInPane(paneId, created.id, openInNewTab: openInNewTab);
  }

  void _createNewNote({String folder = "", String? title, bool openInNewTab = false}) {
    var resolvedTitle = title?.trim() ?? "";
    if (resolvedTitle.isEmpty) {
      var suffix = 1;
      resolvedTitle = "Untitled";
      while (_findNoteByTitle(resolvedTitle) != null) {
        resolvedTitle = "Untitled $suffix";
        suffix += 1;
      }
    }

    final note = ObsidianNote(
      id: _nextId("note"),
      title: resolvedTitle,
      folder: folder,
      document: MutableDocument(
        nodes: [
          ParagraphNode(id: _nextId("p"), text: AttributedText("")),
        ],
      ),
    );
    setState(() {
      _notes.add(note);
    });
    _selectNoteInPane(_activePane.id, note.id, openInNewTab: openInNewTab);
  }

  void _openDailyNote() {
    final existing = _notes.where((n) => n.folder == "Daily").firstOrNull;
    if (existing != null) {
      _selectNoteInPane(_activePane.id, existing.id);
      return;
    }
    _createNewNote(folder: "Daily", title: "2026-12-11");
  }

  void _renameNote(String noteId, String nextTitle) {
    final trimmed = nextTitle.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final note = _findNoteById(noteId);
    if (note == null || note.title == trimmed) {
      return;
    }
    setState(() {
      note
        ..title = trimmed
        ..updatedAt = DateTime.now();
    });
  }

  void _deleteNote(String noteId) {
    if (_notes.length <= 1) {
      return;
    }
    setState(() {
      _notes.removeWhere((n) => n.id == noteId);
      final fallbackId = _notes.first.id;
      for (final pane in _panes) {
        for (final tab in pane.tabs) {
          if (tab.noteId == noteId) {
            tab.noteId = fallbackId;
          }
        }
      }
    });
  }

  void _newTabInPane(String paneId) {
    final pane = _panes.firstWhere((p) => p.id == paneId, orElse: () => _activePane);
    final currentNoteId = pane.activeTab.noteId;
    final nextNote = _notes.firstWhere((n) => n.id != currentNoteId, orElse: () => _notes.first);
    setState(() {
      _activePaneId = pane.id;
      final tab = ObsidianEditorTab(id: _nextId("tab"), noteId: nextNote.id);
      pane.tabs.add(tab);
      pane.activeTabId = tab.id;
    });
  }

  void _closeTab(String paneId, String tabId) {
    final paneIndex = _panes.indexWhere((p) => p.id == paneId);
    if (paneIndex < 0) {
      return;
    }
    final pane = _panes[paneIndex];
    final tabIndex = pane.tabs.indexWhere((t) => t.id == tabId);
    if (tabIndex < 0) {
      return;
    }
    if (pane.tabs[tabIndex].isPinned) {
      return;
    }

    setState(() {
      if (pane.tabs.length > 1) {
        final removed = pane.tabs.removeAt(tabIndex);
        _closedTabs.add(removed);
        if (pane.activeTabId == tabId) {
          final nextIndex = tabIndex.clamp(0, pane.tabs.length - 1);
          pane.activeTabId = pane.tabs[nextIndex].id;
        }
      } else if (_panes.length > 1) {
        final removed = pane.tabs.first;
        _closedTabs.add(removed);
        _paneControllers.remove(pane.id);
        _panes.removeAt(paneIndex);
        _activePaneId = _panes.first.id;
      }
    });
  }

  void _closeOtherTabs(String paneId, String keepTabId) {
    final pane = _panes.firstWhere((p) => p.id == paneId, orElse: () => _activePane);
    setState(() {
      final toRemove = pane.tabs.where((t) => t.id != keepTabId && !t.isPinned).toList();
      _closedTabs.addAll(toRemove);
      pane.tabs.removeWhere((t) => t.id != keepTabId && !t.isPinned);
      pane.activeTabId = keepTabId;
    });
  }

  void _duplicateTab(String paneId, String tabId) {
    final pane = _panes.firstWhere((p) => p.id == paneId, orElse: () => _activePane);
    final source = pane.tabs.where((t) => t.id == tabId).firstOrNull;
    if (source == null) {
      return;
    }
    setState(() {
      final copy = ObsidianEditorTab(
        id: _nextId("tab"),
        noteId: source.noteId,
        viewMode: source.viewMode,
      );
      pane.tabs.add(copy);
      pane.activeTabId = copy.id;
    });
  }

  void _reopenClosedTab() {
    if (_closedTabs.isEmpty) {
      return;
    }
    setState(() {
      final restored = _closedTabs.removeLast();
      _activePane.tabs.add(restored);
      _activePane.activeTabId = restored.id;
    });
  }

  void _togglePinTab(String paneId, String tabId) {
    final pane = _panes.firstWhere((p) => p.id == paneId, orElse: () => _activePane);
    final tab = pane.tabs.where((t) => t.id == tabId).firstOrNull;
    if (tab == null) {
      return;
    }
    setState(() {
      tab.isPinned = !tab.isPinned;
    });
  }

  void _splitRightFromPane(String paneId, {String? overrideNoteId}) {
    final sourcePane = _panes.firstWhere((p) => p.id == paneId, orElse: () => _activePane);
    final noteId = overrideNoteId ?? sourcePane.activeTab.noteId;
    final newPaneId = _nextId("pane");
    final newTabId = _nextId("tab");

    setState(() {
      _isStackedTabs = false;
      final newPane = ObsidianPaneGroup(
        id: newPaneId,
        tabs: [
          ObsidianEditorTab(
            id: newTabId,
            noteId: noteId,
            viewMode: ObsidianViewMode.reading,
          ),
        ],
        activeTabId: newTabId,
      );
      _panes.add(newPane);
      _paneControllers[newPaneId] = ObsidianEditorPaneController();
      _activePaneId = newPaneId;
    });
  }

  void _toggleViewMode(ObsidianEditorTab tab) {
    setState(() {
      tab.viewMode = tab.viewMode.isReading
          ? ObsidianViewMode.livePreview
          : ObsidianViewMode.reading;
    });
  }

  void _cycleViewMode(ObsidianEditorTab tab) {
    setState(() {
      tab.viewMode = switch (tab.viewMode) {
        ObsidianViewMode.livePreview => ObsidianViewMode.reading,
        ObsidianViewMode.reading => ObsidianViewMode.source,
        ObsidianViewMode.source => ObsidianViewMode.livePreview,
      };
    });
  }

  List<ObsidianPaletteCommand> _buildPaletteCommands() {
    return [
      ObsidianPaletteCommand(
        id: "new-note",
        title: "Create new note",
        shortcut: "⌘ N",
        onExecute: _createNewNote,
      ),
      ObsidianPaletteCommand(
        id: "quick-switcher",
        title: "Quick switcher: Open quick switcher",
        shortcut: "⌘ O",
        onExecute: () => setState(() => _isQuickSwitcherOpen = true),
      ),
      ObsidianPaletteCommand(
        id: "toggle-reading",
        title: "Toggle Reading view",
        shortcut: "⌘ E",
        onExecute: () => _toggleViewMode(_activePane.activeTab),
      ),
      ObsidianPaletteCommand(
        id: "toggle-source",
        title: "Toggle Live Preview / Source mode",
        onExecute: () {
          setState(() {
            final tab = _activePane.activeTab;
            tab.viewMode = tab.viewMode.isSource
                ? ObsidianViewMode.livePreview
                : ObsidianViewMode.source;
          });
        },
      ),
      ObsidianPaletteCommand(
        id: "toggle-theme",
        title: _isDarkTheme ? "Appearance: Use light theme" : "Appearance: Use dark theme",
        onExecute: () => setState(() => _isDarkTheme = !_isDarkTheme),
      ),
      ObsidianPaletteCommand(
        id: "toggle-stacked-tabs",
        title: _isStackedTabs ? "Unstack tabs" : "Toggle stacked tabs",
        onExecute: () {
          setState(() {
            if (_panes.length > 1) {
              _panes = [_panes.first];
              _activePaneId = _panes.first.id;
            }
            _isStackedTabs = !_isStackedTabs;
          });
        },
      ),
      ObsidianPaletteCommand(
        id: "split-right",
        title: "Split right",
        onExecute: () => _splitRightFromPane(_activePane.id),
      ),
      ObsidianPaletteCommand(
        id: "add-property",
        title: "Add file property",
        shortcut: "⌘ ;",
        onExecute: () => _activeController.addProperty(),
      ),
      ObsidianPaletteCommand(
        id: "find",
        title: "Search current file",
        shortcut: "⌘ F",
        onExecute: () => _activeController.openFindBar(withReplace: false),
      ),
      ObsidianPaletteCommand(
        id: "replace",
        title: "Search & replace in current file",
        shortcut: "⌘ ⌥ F",
        onExecute: () => _activeController.openFindBar(withReplace: true),
      ),
      ObsidianPaletteCommand(
        id: "vault-search",
        title: "Search: Search in all files",
        shortcut: "⌘ ⇧ F",
        onExecute: () {
          setState(() {
            _isLeftSidebarOpen = true;
            _activeLeftSidebarTab = ObsidianLeftSidebarTab.search;
          });
          _vaultSearchFocusNode.requestFocus();
        },
      ),
      ObsidianPaletteCommand(
        id: "insert-callout",
        title: "Insert callout",
        onExecute: () => _activeController.insertCallout(ObsidianCalloutType.note),
      ),
      ObsidianPaletteCommand(
        id: "insert-table",
        title: "Insert table",
        onExecute: () => _activeController.insertTable(),
      ),
      ObsidianPaletteCommand(
        id: "insert-code-block",
        title: "Insert code block",
        onExecute: () => _activeController.insertCodeBlock(),
      ),
      ObsidianPaletteCommand(
        id: "insert-hr",
        title: "Insert horizontal rule",
        onExecute: () => _activeController.insertHorizontalRule(),
      ),
      ObsidianPaletteCommand(
        id: "insert-footnote",
        title: "Insert footnote",
        onExecute: () => _activeController.insertFootnote(),
      ),
      ObsidianPaletteCommand(
        id: "highlight-purple",
        title: "Highlight text (Purple 🟣)",
        onExecute: () => _activeController.toggleHighlight(ObsidianHighlightColor.purple),
      ),
      ObsidianPaletteCommand(
        id: "fold-all",
        title: "Fold all headings and lists",
        onExecute: () => _activeController.foldAll(),
      ),
      ObsidianPaletteCommand(
        id: "unfold-all",
        title: "Unfold all headings and lists",
        onExecute: () => _activeController.unfoldAll(),
      ),
      ObsidianPaletteCommand(
        id: "toggle-left-sidebar",
        title: "Toggle left sidebar",
        onExecute: () => setState(() => _isLeftSidebarOpen = !_isLeftSidebarOpen),
      ),
      ObsidianPaletteCommand(
        id: "toggle-right-sidebar",
        title: "Toggle right sidebar",
        onExecute: () => setState(() => _isRightSidebarOpen = !_isRightSidebarOpen),
      ),
      ObsidianPaletteCommand(
        id: "toggle-ribbon",
        title: "Toggle left ribbon",
        onExecute: () => setState(() => _isRibbonVisible = !_isRibbonVisible),
      ),
      ObsidianPaletteCommand(
        id: "toggle-readable-length",
        title: _readableLineLength ? "Disable readable line length" : "Enable readable line length",
        onExecute: () => setState(() => _readableLineLength = !_readableLineLength),
      ),
      ObsidianPaletteCommand(
        id: "daily-note",
        title: "Daily notes: Open today's daily note",
        onExecute: _openDailyNote,
      ),
    ];
  }

  KeyEventResult _handleGlobalKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final keys = HardwareKeyboard.instance.logicalKeysPressed;
    final isPrimary =
        keys.contains(LogicalKeyboardKey.metaLeft) ||
        keys.contains(LogicalKeyboardKey.metaRight) ||
        keys.contains(LogicalKeyboardKey.controlLeft) ||
        keys.contains(LogicalKeyboardKey.controlRight);
    final isShift =
        keys.contains(LogicalKeyboardKey.shiftLeft) || keys.contains(LogicalKeyboardKey.shiftRight);
    final isAlt =
        keys.contains(LogicalKeyboardKey.altLeft) || keys.contains(LogicalKeyboardKey.altRight);

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (_isCommandPaletteOpen || _isQuickSwitcherOpen) {
        setState(() {
          _isCommandPaletteOpen = false;
          _isQuickSwitcherOpen = false;
        });
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.f2) {
      _activeController.focusInlineTitle();
      return KeyEventResult.handled;
    }

    if (!isPrimary) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    // ⌘P -> Command Palette
    if (key == LogicalKeyboardKey.keyP && !isShift && !isAlt) {
      setState(() {
        _isQuickSwitcherOpen = false;
        _isCommandPaletteOpen = !_isCommandPaletteOpen;
      });
      return KeyEventResult.handled;
    }

    // ⌘O -> Quick Switcher
    if (key == LogicalKeyboardKey.keyO && !isShift && !isAlt) {
      setState(() {
        _isCommandPaletteOpen = false;
        _isQuickSwitcherOpen = !_isQuickSwitcherOpen;
      });
      return KeyEventResult.handled;
    }

    // ⌘E -> Toggle Reading / Live Preview
    if (key == LogicalKeyboardKey.keyE && !isShift && !isAlt) {
      _toggleViewMode(_activePane.activeTab);
      return KeyEventResult.handled;
    }

    // ⌘⇧F -> Vault Search
    if (key == LogicalKeyboardKey.keyF && isShift && !isAlt) {
      setState(() {
        _isLeftSidebarOpen = true;
        _activeLeftSidebarTab = ObsidianLeftSidebarTab.search;
      });
      _vaultSearchFocusNode.requestFocus();
      return KeyEventResult.handled;
    }

    // ⌘⌥F -> Find & Replace
    if (key == LogicalKeyboardKey.keyF && isAlt && !isShift) {
      _activeController.openFindBar(withReplace: true);
      return KeyEventResult.handled;
    }

    // ⌘F -> Find in current file
    if (key == LogicalKeyboardKey.keyF && !isShift && !isAlt) {
      _activeController.openFindBar(withReplace: false);
      return KeyEventResult.handled;
    }

    // ⌘; -> Add file property
    if (key == LogicalKeyboardKey.semicolon && !isShift && !isAlt) {
      _activeController.addProperty();
      return KeyEventResult.handled;
    }

    // ⌘N -> Create new note
    if (key == LogicalKeyboardKey.keyN && !isShift && !isAlt) {
      _createNewNote();
      return KeyEventResult.handled;
    }

    // ⌘⇧T -> Reopen closed tab
    if (key == LogicalKeyboardKey.keyT && isShift && !isAlt) {
      _reopenClosedTab();
      return KeyEventResult.handled;
    }

    // ⌘T -> New tab
    if (key == LogicalKeyboardKey.keyT && !isShift && !isAlt) {
      _newTabInPane(_activePane.id);
      return KeyEventResult.handled;
    }

    // ⌘W -> Close active tab
    if (key == LogicalKeyboardKey.keyW && !isShift && !isAlt) {
      _closeTab(_activePane.id, _activePane.activeTabId);
      return KeyEventResult.handled;
    }

    // ⌘⌥← / ⌘⌥→ -> Navigate history back / forward
    if (key == LogicalKeyboardKey.arrowLeft && isAlt) {
      setState(() => _activePane.activeTab.goBack());
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight && isAlt) {
      setState(() => _activePane.activeTab.goForward());
      return KeyEventResult.handled;
    }

    // ⌘1..⌘9 -> Jump to tab N
    final digitKeys = [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
      LogicalKeyboardKey.digit4,
      LogicalKeyboardKey.digit5,
      LogicalKeyboardKey.digit6,
      LogicalKeyboardKey.digit7,
      LogicalKeyboardKey.digit8,
      LogicalKeyboardKey.digit9,
    ];
    final digitIdx = digitKeys.indexOf(key);
    if (digitIdx < 0 || isShift || isAlt) {
      return KeyEventResult.ignored;
    }
    final tabs = _activePane.tabs;
    if (tabs.isNotEmpty) {
      final target = digitIdx == 8 ? tabs.last : tabs[digitIdx.clamp(0, tabs.length - 1)];
      setState(() => _activePane.activeTabId = target.id);
    }
    return KeyEventResult.handled;
  }

  Widget _buildEditorPaneFor(ObsidianPaneGroup pane, ObsidianEditorTab tab, ObsidianNote note) {
    final controller = _paneControllers.putIfAbsent(pane.id, ObsidianEditorPaneController.new);

    return ObsidianEditorPane(
      key: ValueKey("obsidian-pane-${pane.id}"),
      paneId: pane.id,
      tab: tab,
      note: note,
      allNotes: _notes,
      theme: _theme,
      controller: controller,
      readableLineLength: _readableLineLength,
      initialFindBarVisible: widget.initialFindBarVisible && pane.id == _panes.first.id,
      isActivePane: pane.id == _activePaneId,
      onPaneFocused: () {
        if (_activePaneId != pane.id) {
          setState(() => _activePaneId = pane.id);
        }
      },
      onNoteChanged: () {
        setState(() {
          note.updatedAt = DateTime.now();
        });
      },
      onRenameNote: (nextTitle) => _renameNote(note.id, nextTitle),
      onOpenNoteByTitle: (title, {bool openInNewTab = false}) =>
          _openNoteByTitle(pane.id, title, openInNewTab: openInNewTab),
      onToggleViewMode: () => _toggleViewMode(tab),
      onSetViewMode: (mode) => setState(() => tab.viewMode = mode),
      onNavigateBack: (steps) => setState(() => tab.goBack(steps: steps)),
      onNavigateForward: (steps) => setState(() => tab.goForward(steps: steps)),
      onSplitRight: () => _splitRightFromPane(pane.id),
      onTogglePinTab: () => _togglePinTab(pane.id, tab.id),
      onToggleBookmark: () => setState(() => note.isBookmarked = !note.isBookmarked),
      onDeleteNote: () => _deleteNote(note.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = _theme;
    final notesById = _notesById;
    final activeNote = _activeNote;
    final activeBacklinks = computeBacklinksForNote(activeNote, _notes);
    final activeStats = activeNote.computeStats(backlinksCount: activeBacklinks.length);

    return ObsidianTheme(
      data: theme,
      child: Focus(
        autofocus: true,
        onKeyEvent: _handleGlobalKeyEvent,
        child: Scaffold(
          backgroundColor: theme.editorCanvas,
          body: Stack(
            children: [
              Column(
                children: [
                  // Unified 40 px macOS Tab Bar / Window Header
                  ObsidianTabBar(
                    theme: theme,
                    panes: _panes,
                    activePaneId: _activePaneId,
                    notesById: notesById,
                    isLeftSidebarOpen: _isLeftSidebarOpen,
                    leftSidebarWidth: _leftSidebarWidth,
                    activeLeftSidebarTab: _activeLeftSidebarTab,
                    isRightSidebarOpen: _isRightSidebarOpen,
                    rightSidebarWidth: _rightSidebarWidth,
                    activeRightSidebarTab: _activeRightSidebarTab,
                    isRibbonVisible: _isRibbonVisible,
                    isStackedTabs: _isStackedTabs,
                    canReopenClosedTab: _closedTabs.isNotEmpty,
                    showWindowTrafficLights: widget.showWindowTrafficLights,
                    onToggleLeftSidebar: () => setState(() => _isLeftSidebarOpen = !_isLeftSidebarOpen),
                    onSelectLeftSidebarTab: (tab) => setState(() {
                      _isLeftSidebarOpen = true;
                      _activeLeftSidebarTab = tab;
                    }),
                    onToggleRightSidebar: () => setState(() => _isRightSidebarOpen = !_isRightSidebarOpen),
                    onSelectRightSidebarTab: (tab) => setState(() {
                      _isRightSidebarOpen = true;
                      _activeRightSidebarTab = tab;
                    }),
                    onSelectTab: (paneId, tabId) {
                      final pane = _panes.firstWhere((p) => p.id == paneId);
                      setState(() {
                        _activePaneId = paneId;
                        pane.activeTabId = tabId;
                      });
                    },
                    onCloseTab: _closeTab,
                    onNewTab: _newTabInPane,
                    onTogglePinTab: _togglePinTab,
                    onDuplicateTab: _duplicateTab,
                    onCloseOtherTabs: _closeOtherTabs,
                    onSplitRight: _splitRightFromPane,
                    onToggleStackedTabs: () {
                      setState(() {
                        if (_panes.length > 1) {
                          _panes = [_panes.first];
                          _activePaneId = _panes.first.id;
                        }
                        _isStackedTabs = !_isStackedTabs;
                      });
                    },
                    onReopenClosedTab: _reopenClosedTab,
                  ),

                  // Main Workspace Body
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_isRibbonVisible)
                          ObsidianRibbon(
                            theme: theme,
                            isStackedTabs: _isStackedTabs,
                            onOpenQuickSwitcher: () => setState(() => _isQuickSwitcherOpen = true),
                            onOpenCommandPalette: () => setState(() => _isCommandPaletteOpen = true),
                            onOpenDailyNote: _openDailyNote,
                            onCreateNote: _createNewNote,
                            onToggleStackedTabs: () => setState(() {
                              if (_panes.length > 1) {
                                _panes = [_panes.first];
                                _activePaneId = _panes.first.id;
                              }
                              _isStackedTabs = !_isStackedTabs;
                            }),
                            onSplitRight: () => _splitRightFromPane(_activePane.id),
                            onToggleTheme: () => setState(() => _isDarkTheme = !_isDarkTheme),
                            onOpenHelpNote: () => _openNoteByTitle(_activePane.id, "Start Here"),
                          ),

                        if (_isLeftSidebarOpen) ...[
                          ObsidianLeftSidebar(
                            theme: theme,
                            width: _leftSidebarWidth,
                            activeTab: _activeLeftSidebarTab,
                            notes: _notes,
                            folders: _extraFolders,
                            activeNoteId: activeNote.id,
                            sortOrder: _fileSortOrder,
                            searchQuery: _vaultSearchQuery,
                            searchFocusNode: _vaultSearchFocusNode,
                            isRibbonVisible: _isRibbonVisible,
                            vaultName: widget.vaultName,
                            onSelectNote: (noteId, {bool openInNewTab = false}) =>
                                _selectNoteInPane(_activePane.id, noteId, openInNewTab: openInNewTab),
                            onCreateNote: (folder) => _createNewNote(folder: folder),
                            onCreateFolder: (folderName) {
                              if (!_extraFolders.contains(folderName)) {
                                setState(() => _extraFolders.add(folderName));
                              }
                            },
                            onChangeSortOrder: (order) => setState(() => _fileSortOrder = order),
                            onSearchQueryChanged: (q) => setState(() => _vaultSearchQuery = q),
                            onToggleBookmark: (noteId) {
                              final target = _findNoteById(noteId);
                              if (target != null) {
                                setState(() => target.isBookmarked = !target.isBookmarked);
                              }
                            },
                            onRenameNoteRequested: (noteId) {
                              _selectNoteInPane(_activePane.id, noteId);
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                _activeController.focusInlineTitle();
                              });
                            },
                            onDeleteNote: _deleteNote,
                            onSplitNoteRight: (noteId) =>
                                _splitRightFromPane(_activePane.id, overrideNoteId: noteId),
                            onToggleTheme: () => setState(() => _isDarkTheme = !_isDarkTheme),
                            onToggleRibbon: () => setState(() => _isRibbonVisible = !_isRibbonVisible),
                            onOpenCommandPalette: () => setState(() => _isCommandPaletteOpen = true),
                          ),
                          _SidebarResizeHandle(
                            onDragDelta: (dx) {
                              setState(() {
                                _leftSidebarWidth = (_leftSidebarWidth + dx).clamp(180.0, 420.0);
                              });
                            },
                          ),
                        ],

                        // Central Editor Surface (Single, Split, or Stacked Tabs)
                        Expanded(
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: _isStackedTabs && _panes.length == 1
                                    ? ObsidianStackedTabsView(
                                        theme: theme,
                                        pane: _panes.first,
                                        notesById: notesById,
                                        onSelectTab: (tabId) =>
                                            setState(() => _panes.first.activeTabId = tabId),
                                        onCloseTab: (tabId) => _closeTab(_panes.first.id, tabId),
                                        activePaneBuilder: (tab, note) =>
                                            _buildEditorPaneFor(_panes.first, tab, note),
                                      )
                                    : Row(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          for (var i = 0; i < _panes.length; i++) ...[
                                            if (i > 0)
                                              SizedBox(
                                                width: 1,
                                                child: ColoredBox(color: theme.divider),
                                              ),
                                            Expanded(
                                              child: _buildEditorPaneFor(
                                                _panes[i],
                                                _panes[i].activeTab,
                                                notesById[_panes[i].activeTab.noteId] ?? _notes.first,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                              ),

                              // Floating Bottom-Right Status Bar (`S01`–`S06`)
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: ObsidianStatusBar(
                                  theme: theme,
                                  stats: activeStats,
                                  viewMode: _activePane.activeTab.viewMode,
                                  onOpenBacklinks: () => setState(() {
                                    _isRightSidebarOpen = true;
                                    _activeRightSidebarTab = ObsidianRightSidebarTab.backlinks;
                                  }),
                                  onCycleViewMode: () => _cycleViewMode(_activePane.activeTab),
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (_isRightSidebarOpen) ...[
                          _SidebarResizeHandle(
                            onDragDelta: (dx) {
                              setState(() {
                                _rightSidebarWidth = (_rightSidebarWidth - dx).clamp(200.0, 420.0);
                              });
                            },
                          ),
                          ObsidianRightSidebar(
                            theme: theme,
                            width: _rightSidebarWidth,
                            activeTab: _activeRightSidebarTab,
                            activeNote: activeNote,
                            allNotes: _notes,
                            onJumpToHeading: (nodeId) => _activeController.jumpToHeading(nodeId),
                            onOpenNoteById: (noteId) => _selectNoteInPane(_activePane.id, noteId),
                            onSearchTag: (tag) {
                              setState(() {
                                _isLeftSidebarOpen = true;
                                _activeLeftSidebarTab = ObsidianLeftSidebarTab.search;
                                _vaultSearchQuery = "#$tag";
                              });
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              // Command Palette Modal (`⌘P`)
              if (_isCommandPaletteOpen)
                Positioned.fill(
                  child: ObsidianCommandPaletteModal(
                    theme: theme,
                    commands: _buildPaletteCommands(),
                    onDismiss: () => setState(() => _isCommandPaletteOpen = false),
                  ),
                ),

              // Quick Switcher Modal (`⌘O`)
              if (_isQuickSwitcherOpen)
                Positioned.fill(
                  child: ObsidianQuickSwitcherModal(
                    theme: theme,
                    notes: _notes,
                    onOpenNote: (noteId, {bool openInNewTab = false}) =>
                        _selectNoteInPane(_activePane.id, noteId, openInNewTab: openInNewTab),
                    onCreateNoteByTitle: (title) => _createNewNote(title: title),
                    onDismiss: () => setState(() => _isQuickSwitcherOpen = false),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarResizeHandle extends StatelessWidget {
  const _SidebarResizeHandle({required this.onDragDelta});

  final ValueChanged<double> onDragDelta;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragUpdate: (details) => onDragDelta(details.delta.dx),
        child: const SizedBox(width: 4),
      ),
    );
  }
}
