import "package:bear/infrastructure/notes/bear_note.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:cupertino_ui/cupertino_ui.dart" show CupertinoIcons;
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";

/// Bear 3.0.7 middle Note List pane (`290 px` wide, `#FFFFFF` canvas, circular Liquid Glass
/// New Note & Search buttons, rounded `#F3F5F7` selected card with 4px `#DA5052` left bar) (`S01`, `S03`).
class BearNoteList extends StatefulWidget {
  const BearNoteList({
    super.key,
    required this.activeFilter,
    required this.notes,
    required this.selectedNoteId,
    required this.searchQuery,
    required this.onSelectNote,
    required this.onNewNote,
    required this.onSearchQueryChanged,
  });

  final BearSidebarFilter activeFilter;
  final List<BearNote> notes;
  final String? selectedNoteId;
  final String searchQuery;
  final ValueChanged<String> onSelectNote;
  final VoidCallback onNewNote;
  final ValueChanged<String> onSearchQueryChanged;

  @override
  State<BearNoteList> createState() => _BearNoteListState();
}

class _BearNoteListState extends State<BearNoteList> {
  var _isSearchVisible = false;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _isSearchVisible = !_isSearchVisible;
      if (!_isSearchVisible) {
        _searchController.clear();
        widget.onSearchQueryChanged("");
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = BearTheme.of(context);
    final now = DateTime.now();

    return Container(
      key: const Key("bear_note_list"),
      width: BearThemeData.noteListWidth,
      color: theme.noteListBackground,
      child: Column(
        children: [
          // Header (`Notes ⌄` / `<TagCon> tag ⌄` + flush-right circular Liquid Glass New Note & Search buttons)
          SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.only(left: 16, right: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        if (widget.activeFilter.isTag) ...[
                          Icon(
                            tagConForTag(widget.activeFilter.tag!),
                            size: 16,
                            color: theme.secondaryText,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            widget.activeFilter.displayTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: BearThemeData.bodyFontFamily,
                              fontFamilyFallback: BearThemeData.bodyFontFallback,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: theme.headingText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          CupertinoIcons.chevron_down,
                          size: 12,
                          color: theme.secondaryText,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _CircularGlassButton(
                    buttonKey: const Key("bear_new_note_button"),
                    tooltip: "New Note (⌘N)",
                    icon: CupertinoIcons.square_pencil,
                    theme: theme,
                    onPressed: widget.onNewNote,
                  ),
                  const SizedBox(width: 10),
                  _CircularGlassButton(
                    buttonKey: const Key("bear_search_notes_button"),
                    tooltip: "Search Notes",
                    icon: CupertinoIcons.search,
                    isActive: _isSearchVisible,
                    theme: theme,
                    onPressed: _toggleSearch,
                  ),
                ],
              ),
            ),
          ),

          // Collapsible inline search field
          if (_isSearchVisible)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: SizedBox(
                height: 32,
                child: TextField(
                  key: const Key("bear_note_search_field"),
                  controller: _searchController,
                  autofocus: true,
                  onChanged: widget.onSearchQueryChanged,
                  style: TextStyle(fontSize: 13, color: theme.bodyText),
                  decoration: InputDecoration(
                    hintText: "Search notes...",
                    hintStyle: TextStyle(fontSize: 13, color: theme.mutedSyntaxText),
                    prefixIcon: Icon(Icons.search, size: 15, color: theme.secondaryText),
                    suffixIcon: widget.searchQuery.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              widget.onSearchQueryChanged("");
                            },
                            child: Icon(Icons.close, size: 14, color: theme.secondaryText),
                          )
                        : null,
                    filled: true,
                    fillColor: theme.noteListSelectedCardBackground,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: theme.cardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: theme.accent, width: 1.2),
                    ),
                  ),
                ),
              ),
            ),

          // Note list cards
          Expanded(
            child: widget.notes.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.note_outlined, size: 32, color: theme.mutedSyntaxText),
                          const SizedBox(height: 8),
                          Text(
                            "No Notes",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: theme.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: widget.notes.length,
                    itemBuilder: (context, index) {
                      final note = widget.notes[index];
                      final isSelected = note.id == widget.selectedNoteId;
                      final nextSelected =
                          index + 1 < widget.notes.length && widget.notes[index + 1].id == widget.selectedNoteId;

                      return _BearNoteCard(
                        key: Key("note_card_${note.id}"),
                        note: note,
                        now: now,
                        isSelected: isSelected,
                        showBottomDivider: !isSelected && !nextSelected && index < widget.notes.length - 1,
                        theme: theme,
                        onTap: () => widget.onSelectNote(note.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _CircularGlassButton extends StatelessWidget {
  const _CircularGlassButton({
    required this.buttonKey,
    required this.tooltip,
    required this.icon,
    required this.theme,
    required this.onPressed,
    this.isActive = false,
  });

  final Key buttonKey;
  final String tooltip;
  final IconData icon;
  final BearThemeData theme;
  final VoidCallback onPressed;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GlassIconButton(
          key: buttonKey,
          useOwnLayer: true,
          size: BearThemeData.topPillHeight,
          shape: GlassIconButtonShape.circle,
          iconSize: 16,
          iconColor: isActive ? theme.accent : theme.secondaryText,
          interactionScale: 0.96,
          semanticLabel: tooltip,
          icon: Icon(icon),
          onPressed: onPressed,
        ),
      ),
    );
  }
}

class _BearNoteCard extends StatefulWidget {
  const _BearNoteCard({
    super.key,
    required this.note,
    required this.now,
    required this.isSelected,
    required this.showBottomDivider,
    required this.theme,
    required this.onTap,
  });

  final BearNote note;
  final DateTime now;
  final bool isSelected;
  final bool showBottomDivider;
  final BearThemeData theme;
  final VoidCallback onTap;

  @override
  State<_BearNoteCard> createState() => _BearNoteCardState();
}

class _BearNoteCardState extends State<_BearNoteCard> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final note = widget.note;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(BearThemeData.selectedNoteCardRadius),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: widget.isSelected
                    ? theme.noteListSelectedCardBackground
                    : _hovered
                        ? theme.noteListSelectedCardBackground.withValues(alpha: 0.45)
                        : Colors.transparent,
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 4px Bear-red vertical accent bar flush along left edge when selected (`S01`, `S03`)
                    Container(
                      width: BearThemeData.selectedNoteAccentWidth,
                      color: widget.isSelected ? theme.accent : Colors.transparent,
                    ),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
                        decoration: widget.showBottomDivider
                            ? BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(color: theme.noteListDivider, width: 1),
                                ),
                              )
                            : null,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              note.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: BearThemeData.bodyFontFamily,
                                fontFamilyFallback: BearThemeData.bodyFontFallback,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: theme.headingText,
                                height: 1.3,
                              ),
                            ),
                            if (note.snippet.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                note.snippet,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: BearThemeData.bodyFontFamily,
                                  fontFamilyFallback: BearThemeData.bodyFontFallback,
                                  fontSize: 12.5,
                                  color: theme.secondaryText,
                                  height: 1.4,
                                ),
                              ),
                            ],
                            if (note.thumbnailAccentColor != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: 68,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: note.thumbnailAccentColor,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Icon(
                                  note.thumbnailIcon ?? Icons.image_outlined,
                                  size: 20,
                                  color: const Color(0xFFE88B4D),
                                ),
                              ),
                            ],
                            if (note.attachmentBadgeLabel != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                decoration: BoxDecoration(
                                  color: theme.isDark ? const Color(0xFF44485A) : const Color(0xFFEBECEE),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      note.attachmentBadgeLabel!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 11.5, color: theme.secondaryText),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: theme.cardBorder,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        "PDF",
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          color: theme.secondaryText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                if (note.isPinned) ...[
                                  Icon(Icons.push_pin_outlined, size: 12, color: theme.accent),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  note.formatRelativeTimestamp(widget.now),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: theme.mutedSyntaxText,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
