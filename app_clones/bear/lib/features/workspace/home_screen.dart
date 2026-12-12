import "package:bear/features/note_editor/bear_editor_pane.dart";
import "package:bear/features/workspace/bear_note_list.dart";
import "package:bear/features/workspace/bear_sidebar.dart";
import "package:bear/infrastructure/notes/bear_note.dart";
import "package:bear/infrastructure/notes/sample_notes.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Bear 3.0.7 adaptive 3-pane macOS workspace (`S01`, `S03`, `S04`):
/// Sidebar (`#2E3235` floating inset) | Note List (`290 px`) | Editor Pane (flexible).
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.isDarkTheme,
    required this.onToggleTheme,
    this.initialNotes,
    this.initialSelectedNoteId,
  });

  final bool isDarkTheme;
  final VoidCallback onToggleTheme;
  final List<BearNote>? initialNotes;
  final String? initialSelectedNoteId;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _defaultPinnedTags = <String>{"hobby/3D printing", "life"};

  late final List<BearNote> _notes;
  late String? _selectedNoteId;
  var _activeFilter = const BearSidebarFilter.section(BearSmartSection.notes);
  BearPaneMode _paneMode = BearPaneMode.allThree;
  var _searchQuery = "";

  @override
  void initState() {
    super.initState();
    _notes = widget.initialNotes ?? createInitialBearNotes();
    // Default to "My 3D printing journal" (Bear 3.0.7 hero note from S01) if present.
    _selectedNoteId = widget.initialSelectedNoteId ??
        (_notes.any((n) => n.id == "note-3d-printing-journal")
            ? "note-3d-printing-journal"
            : (_notes.isNotEmpty ? _notes.first.id : null));
  }

  List<BearNote> get _filteredNotes {
    // Keep pinned notes at the top, then most recently updated.
    return _notes
        .where((n) => n.matchesFilter(_activeFilter, searchQuery: _searchQuery))
        .toList()
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) {
          return a.isPinned ? -1 : 1;
        }
        return b.updatedAt.compareTo(a.updatedAt);
      });
  }

  List<String> get _allTags {
    final tags = <String>{};
    for (final note in _notes) {
      if (!note.isTrashed && !note.isArchived) {
        tags.addAll(note.tags);
      }
    }
    final sorted = tags.toList()
      ..sort((a, b) {
        final aPinned = _defaultPinnedTags.contains(a);
        final bPinned = _defaultPinnedTags.contains(b);
        if (aPinned != bPinned) {
          return aPinned ? -1 : 1;
        }
        return a.toLowerCase().compareTo(b.toLowerCase());
      });
    return sorted;
  }

  BearNote? get _selectedNote {
    if (_selectedNoteId == null) {
      return null;
    }
    for (final note in _notes) {
      if (note.id == _selectedNoteId) {
        return note;
      }
    }
    return null;
  }

  void _selectFilter(BearSidebarFilter filter) {
    setState(() {
      _activeFilter = filter;
      final visible = _filteredNotes;
      if (visible.isEmpty) {
        _selectedNoteId = null;
      } else if (!visible.any((n) => n.id == _selectedNoteId)) {
        _selectedNoteId = visible.first.id;
      }
    });
  }

  void _selectNote(String noteId) {
    setState(() {
      _selectedNoteId = noteId;
    });
  }

  /// Opens a note by title (case-insensitive) for `[[wikilink]]` navigation (`S12`).
  /// Returns the opened note ID if found, or `null` otherwise.
  String? _openNoteByTitle(String title) {
    final target = title.trim().toLowerCase();
    for (final note in _notes) {
      if (!note.isTrashed && note.title.trim().toLowerCase() == target) {
        setState(() {
          if (_activeFilter == const BearSidebarFilter.section(BearSmartSection.trash) ||
              _activeFilter == const BearSidebarFilter.section(BearSmartSection.archive)) {
            _activeFilter = const BearSidebarFilter.section(BearSmartSection.notes);
          }
          _selectedNoteId = note.id;
        });
        return note.id;
      }
    }
    return null;
  }

  void _createNewNote() {
    final now = DateTime.now();
    final initialTag = _activeFilter.isTag ? " #${_activeFilter.tag}#" : "";
    final note = BearNote(
      id: "note-${now.microsecondsSinceEpoch}",
      updatedAt: now,
      createdAt: now,
      document: MutableDocument(
        nodes: [
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText("Untitled Note"),
            metadata: const {NodeMetadata.blockType: header1Attribution},
          ),
          ParagraphNode(
            id: Editor.createNodeId(),
            text: AttributedText(initialTag.trimLeft()),
          ),
        ],
      ),
    );

    setState(() {
      _notes.insert(0, note);
      if (_activeFilter == const BearSidebarFilter.section(BearSmartSection.trash) ||
          _activeFilter == const BearSidebarFilter.section(BearSmartSection.archive)) {
        _activeFilter = const BearSidebarFilter.section(BearSmartSection.notes);
      }
      _selectedNoteId = note.id;
    });
  }

  void _onActiveNoteContentChanged() {
    final note = _selectedNote;
    if (note == null) {
      return;
    }
    setState(() {
      note.updatedAt = DateTime.now();
    });
  }

  void _togglePinActiveNote() {
    final note = _selectedNote;
    if (note == null) {
      return;
    }
    setState(() {
      note.isPinned = !note.isPinned;
    });
  }

  void _trashActiveNote() {
    final note = _selectedNote;
    if (note == null) {
      return;
    }
    setState(() {
      note.isTrashed = true;
      final remaining = _filteredNotes;
      _selectedNoteId = remaining.isNotEmpty ? remaining.first.id : null;
    });
  }

  void _changePaneMode(BearPaneMode mode) {
    setState(() {
      _paneMode = mode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = BearTheme.of(context);
    final filteredNotes = _filteredNotes;
    final activeNote = _selectedNote;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.digit1, control: true): () =>
            _changePaneMode(BearPaneMode.editorOnly),
        const SingleActivator(LogicalKeyboardKey.digit2, control: true): () =>
            _changePaneMode(BearPaneMode.listAndEditor),
        const SingleActivator(LogicalKeyboardKey.digit3, control: true): () =>
            _changePaneMode(BearPaneMode.allThree),
        const SingleActivator(LogicalKeyboardKey.keyN, meta: true): _createNewNote,
      },
      child: Scaffold(
        backgroundColor: theme.editorBackground,
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_paneMode == BearPaneMode.allThree)
              BearSidebar(
                activeFilter: _activeFilter,
                tags: _allTags,
                pinnedTags: _defaultPinnedTags,
                onSelectFilter: _selectFilter,
                onToggleTheme: widget.onToggleTheme,
              ),
            if (_paneMode != BearPaneMode.editorOnly) ...[
              BearNoteList(
                activeFilter: _activeFilter,
                notes: filteredNotes,
                selectedNoteId: _selectedNoteId,
                searchQuery: _searchQuery,
                onSelectNote: _selectNote,
                onNewNote: _createNewNote,
                onSearchQueryChanged: (q) => setState(() => _searchQuery = q),
              ),
              Container(
                width: 1,
                color: theme.paneDivider,
              ),
            ],
            Expanded(
              child: activeNote != null
                  ? BearEditorPane(
                      note: activeNote,
                      allNotes: _notes,
                      allTags: _allTags,
                      paneMode: _paneMode,
                      isDarkTheme: widget.isDarkTheme,
                      onNoteContentChanged: _onActiveNoteContentChanged,
                      onNewNote: _createNewNote,
                      onTogglePin: _togglePinActiveNote,
                      onChangePaneMode: _changePaneMode,
                      onToggleTheme: widget.onToggleTheme,
                      onTrashNote: _trashActiveNote,
                      onOpenNoteById: _selectNote,
                      onOpenNoteByTitle: _openNoteByTitle,
                    )
                  : _EmptyEditorPlaceholder(
                      theme: theme,
                      onCreateNote: _createNewNote,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyEditorPlaceholder extends StatelessWidget {
  const _EmptyEditorPlaceholder({
    required this.theme,
    required this.onCreateNote,
  });

  final BearThemeData theme;
  final VoidCallback onCreateNote;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: theme.editorBackground,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.pets_outlined, size: 42, color: theme.mutedSyntaxText.withValues(alpha: 0.6)),
            const SizedBox(height: 12),
            Text(
              "Select a note or create a new one",
              style: TextStyle(fontSize: 14, color: theme.secondaryText),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onCreateNote,
              icon: Icon(Icons.add, size: 16, color: theme.accent),
              label: Text("New Note", style: TextStyle(color: theme.accent)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: theme.cardBorder),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
