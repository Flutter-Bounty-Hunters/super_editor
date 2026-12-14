import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

/// Obsidian **Command Palette (`⌘P`)** modal (`S06`, `ux_behaviors.md` §1.10).
///
/// Features fuzzy filtering, keyboard navigation (`↑`/`↓`/`Enter`/`Esc`),
/// right-aligned monospace shortcut keycaps, and the signature bottom hint bar.
class ObsidianCommandPaletteModal extends StatefulWidget {
  const ObsidianCommandPaletteModal({
    super.key,
    required this.theme,
    required this.commands,
    required this.onDismiss,
  });

  final ObsidianThemeData theme;
  final List<ObsidianPaletteCommand> commands;
  final VoidCallback onDismiss;

  @override
  State<ObsidianCommandPaletteModal> createState() => _ObsidianCommandPaletteModalState();
}

class _ObsidianCommandPaletteModalState extends State<ObsidianCommandPaletteModal> {
  final _queryController = TextEditingController();
  late final _focusNode = FocusNode(onKeyEvent: _handleKeyEvent);
  var _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _queryController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  List<ObsidianPaletteCommand> get _filteredCommands {
    final q = _queryController.text.trim().toLowerCase();
    if (q.isEmpty) {
      return widget.commands;
    }
    return widget.commands
        .where((c) => _fuzzyMatch(c.title.toLowerCase(), q))
        .toList();
  }

  void _executeSelected() {
    final items = _filteredCommands;
    if (items.isEmpty) {
      return;
    }
    final command = items[_selectedIndex.clamp(0, items.length - 1)];
    widget.onDismiss();
    command.onExecute();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final items = _filteredCommands;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onDismiss();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      if (items.isNotEmpty) {
        setState(() => _selectedIndex = (_selectedIndex + 1) % items.length);
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      if (items.isNotEmpty) {
        setState(() => _selectedIndex = (_selectedIndex - 1 + items.length) % items.length);
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      _executeSelected();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final items = _filteredCommands;
    final query = _queryController.text.trim();
    final clampedSelection = items.isEmpty ? 0 : _selectedIndex.clamp(0, items.length - 1);

    return _ObsidianModalShell(
      key: const ValueKey("obsidian-command-palette-modal"),
      theme: theme,
      onDismiss: widget.onDismiss,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: TextField(
              key: const ValueKey("obsidian-command-palette-input"),
              controller: _queryController,
              focusNode: _focusNode,
              onChanged: (_) => setState(() => _selectedIndex = 0),
              onSubmitted: (_) => _executeSelected(),
              style: TextStyle(fontSize: 15, color: theme.headingInk),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: "Select a command...",
                hintStyle: TextStyle(fontSize: 15, color: theme.faintText),
              ),
            ),
          ),
          SizedBox(height: 1, child: ColoredBox(color: theme.divider)),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: items.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          "No matching commands",
                          style: TextStyle(fontSize: 13.5, color: theme.faintText),
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      itemCount: items.length,
                      itemBuilder: (_, index) {
                        final cmd = items[index];
                        final isSelected = index == clampedSelection;
                        return InkWell(
                          key: ValueKey("obsidian-command-item-${cmd.id}"),
                          borderRadius: BorderRadius.circular(6),
                          onHover: (hovering) {
                            if (hovering && _selectedIndex != index) {
                              setState(() => _selectedIndex = index);
                            }
                          },
                          onTap: () {
                            widget.onDismiss();
                            cmd.onExecute();
                          },
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: isSelected ? theme.modalSelectedRow : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text.rich(
                                      _buildFuzzyHighlightedSpan(
                                        text: cmd.title,
                                        query: query,
                                        baseStyle: TextStyle(
                                          fontSize: 13.5,
                                          color: isSelected ? theme.headingInk : theme.bodyInk,
                                          fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                                        ),
                                        highlightStyle: TextStyle(
                                          fontSize: 13.5,
                                          color: theme.accent,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (cmd.shortcut != null) ...[
                                    const SizedBox(width: 12),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: theme.editorCanvas,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(color: theme.divider),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        child: Text(
                                          cmd.shortcut!,
                                          style: TextStyle(
                                            fontFamily: ObsidianThemeData.codeFontFamily,
                                            fontFamilyFallback: ObsidianThemeData.codeFontFallback,
                                            fontSize: 11.5,
                                            color: theme.mutedText,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
          _ModalFooterBar(
            theme: theme,
            hints: const [
              ("↑↓", "to navigate"),
              ("↵", "to use"),
              ("esc", "to dismiss"),
            ],
          ),
        ],
      ),
    );
  }
}

/// Obsidian **Quick Switcher (`⌘O`)** modal for rapid fuzzy note switching or instant note creation.
class ObsidianQuickSwitcherModal extends StatefulWidget {
  const ObsidianQuickSwitcherModal({
    super.key,
    required this.theme,
    required this.notes,
    required this.onOpenNote,
    required this.onCreateNoteByTitle,
    required this.onDismiss,
  });

  final ObsidianThemeData theme;
  final List<ObsidianNote> notes;
  final void Function(String noteId, {bool openInNewTab}) onOpenNote;
  final ValueChanged<String> onCreateNoteByTitle;
  final VoidCallback onDismiss;

  @override
  State<ObsidianQuickSwitcherModal> createState() => _ObsidianQuickSwitcherModalState();
}

class _ObsidianQuickSwitcherModalState extends State<ObsidianQuickSwitcherModal> {
  final _queryController = TextEditingController();
  late final _focusNode = FocusNode(onKeyEvent: _handleKeyEvent);
  var _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _queryController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  List<ObsidianNote> get _filteredNotes {
    final q = _queryController.text.trim().toLowerCase();
    if (q.isEmpty) {
      return widget.notes;
    }
    return widget.notes
        .where(
          (n) =>
              _fuzzyMatch(n.title.toLowerCase(), q) ||
              _fuzzyMatch(n.vaultPath.toLowerCase(), q),
        )
        .toList();
  }

  void _openSelected({bool openInNewTab = false}) {
    final items = _filteredNotes;
    if (items.isNotEmpty) {
      final chosen = items[_selectedIndex.clamp(0, items.length - 1)];
      widget.onDismiss();
      widget.onOpenNote(chosen.id, openInNewTab: openInNewTab);
      return;
    }
    final title = _queryController.text.trim();
    if (title.isNotEmpty) {
      widget.onDismiss();
      widget.onCreateNoteByTitle(title);
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final items = _filteredNotes;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onDismiss();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      if (items.isNotEmpty) {
        setState(() => _selectedIndex = (_selectedIndex + 1) % items.length);
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      if (items.isNotEmpty) {
        setState(() => _selectedIndex = (_selectedIndex - 1 + items.length) % items.length);
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey != LogicalKeyboardKey.enter &&
        event.logicalKey != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    final keys = HardwareKeyboard.instance.logicalKeysPressed;
    final isMeta = keys.contains(LogicalKeyboardKey.metaLeft) || keys.contains(LogicalKeyboardKey.metaRight);
    _openSelected(openInNewTab: isMeta);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final items = _filteredNotes;
    final query = _queryController.text.trim();
    final clampedSelection = items.isEmpty ? 0 : _selectedIndex.clamp(0, items.length - 1);

    return _ObsidianModalShell(
      key: const ValueKey("obsidian-quick-switcher-modal"),
      theme: theme,
      onDismiss: widget.onDismiss,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: TextField(
              key: const ValueKey("obsidian-quick-switcher-input"),
              controller: _queryController,
              focusNode: _focusNode,
              onChanged: (_) => setState(() => _selectedIndex = 0),
              onSubmitted: (_) => _openSelected(),
              style: TextStyle(fontSize: 15, color: theme.headingInk),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: "Find or create a note...",
                hintStyle: TextStyle(fontSize: 15, color: theme.faintText),
              ),
            ),
          ),
          SizedBox(height: 1, child: ColoredBox(color: theme.divider)),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: items.isEmpty
                  ? InkWell(
                      onTap: () {
                        if (query.isNotEmpty) {
                          widget.onDismiss();
                          widget.onCreateNoteByTitle(query);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            Icon(Icons.note_add_outlined, size: 16, color: theme.accent),
                            const SizedBox(width: 8),
                            Text(
                              query.isEmpty ? "Type a note name..." : 'Create note "$query"',
                              style: TextStyle(fontSize: 13.5, color: theme.headingInk),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      itemCount: items.length,
                      itemBuilder: (_, index) {
                        final note = items[index];
                        final isSelected = index == clampedSelection;
                        return InkWell(
                          key: ValueKey("obsidian-quick-switcher-item-${note.id}"),
                          borderRadius: BorderRadius.circular(6),
                          onHover: (hovering) {
                            if (hovering && _selectedIndex != index) {
                              setState(() => _selectedIndex = index);
                            }
                          },
                          onTap: () {
                            widget.onDismiss();
                            widget.onOpenNote(note.id);
                          },
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: isSelected ? theme.modalSelectedRow : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text.rich(
                                    _buildFuzzyHighlightedSpan(
                                      text: note.title,
                                      query: query,
                                      baseStyle: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                                        color: isSelected ? theme.headingInk : theme.bodyInk,
                                      ),
                                      highlightStyle: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: theme.accent,
                                      ),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (note.folder.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      note.folder,
                                      style: TextStyle(fontSize: 11.5, color: theme.faintText),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
          _ModalFooterBar(
            theme: theme,
            hints: const [
              ("↑↓", "to navigate"),
              ("↵", "to open"),
              ("⌘↵", "new tab"),
              ("esc", "to dismiss"),
            ],
          ),
        ],
      ),
    );
  }
}

class _ObsidianModalShell extends StatelessWidget {
  const _ObsidianModalShell({
    super.key,
    required this.theme,
    required this.onDismiss,
    required this.child,
  });

  final ObsidianThemeData theme;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: onDismiss,
            child: ColoredBox(color: theme.scrimColor),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: Material(
                color: Colors.transparent,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.modalSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.divider, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: theme.isDark ? const Color(0x88000000) : const Color(0x28000000),
                        blurRadius: 36,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ModalFooterBar extends StatelessWidget {
  const _ModalFooterBar({
    required this.theme,
    required this.hints,
  });

  final ObsidianThemeData theme;
  final List<(String keycap, String label)> hints;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.tabBarStrip.withValues(alpha: 0.65),
        border: Border(top: BorderSide(color: theme.divider, width: 1)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          runSpacing: 4,
          children: [
            for (final (keycap, label) in hints)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    keycap,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: theme.mutedText,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: TextStyle(fontSize: 11.5, color: theme.faintText),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

TextSpan _buildFuzzyHighlightedSpan({
  required String text,
  required String query,
  required TextStyle baseStyle,
  required TextStyle highlightStyle,
}) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) {
    return TextSpan(text: text, style: baseStyle);
  }

  final lower = text.toLowerCase();
  final matchedIndices = <int>{};
  final directStart = lower.indexOf(needle);
  if (directStart >= 0) {
    for (var i = directStart; i < directStart + needle.length; i++) {
      matchedIndices.add(i);
    }
  } else {
    var hi = 0;
    for (var ni = 0; ni < needle.length; ni++) {
      final found = lower.indexOf(needle[ni], hi);
      if (found < 0) {
        break;
      }
      matchedIndices.add(found);
      hi = found + 1;
    }
  }

  if (matchedIndices.isEmpty) {
    return TextSpan(text: text, style: baseStyle);
  }

  final children = <InlineSpan>[];
  var runStart = 0;
  var runMatched = matchedIndices.contains(0);
  for (var i = 1; i <= text.length; i++) {
    final isMatched = i < text.length && matchedIndices.contains(i);
    if (i == text.length || isMatched != runMatched) {
      children.add(
        TextSpan(
          text: text.substring(runStart, i),
          style: runMatched ? highlightStyle : baseStyle,
        ),
      );
      runStart = i;
      runMatched = isMatched;
    }
  }
  return TextSpan(children: children);
}

bool _fuzzyMatch(String haystack, String needle) {
  if (haystack.contains(needle)) {
    return true;
  }
  var hi = 0;
  for (var ni = 0; ni < needle.length; ni++) {
    final ch = needle[ni];
    final found = haystack.indexOf(ch, hi);
    if (found == -1) {
      return false;
    }
    hi = found + 1;
  }
  return true;
}
