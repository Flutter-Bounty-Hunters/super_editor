import "package:bear/infrastructure/editor/bear_info_panel.dart";
import "package:bear/infrastructure/notes/bear_note.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:cupertino_ui/cupertino_ui.dart" show CupertinoIcons;
import "package:material_ui/material_ui.dart";

// ---------------------------------------------------------------------------
// 1. `#tag` Autocomplete Trigger & Popover (`12_tag_and_wikilink_autocomplete.jpg` left)
// ---------------------------------------------------------------------------

@immutable
class BearTagTrigger {
  const BearTagTrigger({
    required this.nodeId,
    required this.hashOffset,
    required this.endOffset,
    required this.query,
  });

  final String nodeId;
  final int hashOffset;
  final int endOffset;
  final String query;
}

/// Filters vault tags matching a live `#query` prefix or substring.
List<String> searchBearTags(List<String> allTags, String query, {int limit = 6}) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) {
    return allTags.take(limit).toList();
  }
  final prefix = <String>[];
  final contains = <String>[];
  for (final tag in allTags) {
    final lower = tag.toLowerCase();
    if (lower.startsWith(q)) {
      prefix.add(tag);
    } else if (lower.contains(q)) {
      contains.add(tag);
    }
  }
  return [...prefix, ...contains].take(limit).toList();
}

class BearTagAutocompletePopover extends StatelessWidget {
  const BearTagAutocompletePopover({
    super.key,
    required this.query,
    required this.tags,
    required this.selectedIndex,
    required this.theme,
    required this.onSelect,
  });

  final String query;
  final List<String> tags;
  final int selectedIndex;
  final BearThemeData theme;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    if (tags.isEmpty) {
      return const SizedBox.shrink();
    }
    final q = query.toLowerCase();

    return Material(
      color: Colors.transparent,
      child: Container(
        key: const Key("bear_tag_popover"),
        width: 260,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: theme.popoverBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: theme.cardBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: theme.isDark ? 0.34 : 0.12),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < tags.length; i++)
              _AutocompleteItemRow(
                key: Key("bear_tag_option_$i"),
                icon: _tagIcon(tags[i]),
                label: tags[i],
                query: q,
                isSelected: i == selectedIndex,
                theme: theme,
                onTap: () => onSelect(tags[i]),
              ),
          ],
        ),
      ),
    );
  }

  IconData _tagIcon(String tag) {
    final lower = tag.toLowerCase();
    if (lower.contains("3d") || lower.contains("hobby")) {
      return Icons.extension_outlined;
    }
    if (lower.contains("life")) {
      return Icons.eco_outlined;
    }
    if (lower.contains("bear")) {
      return Icons.pets_outlined;
    }
    if (lower.contains("travel")) {
      return Icons.flight_outlined;
    }
    if (lower.contains("personal")) {
      return Icons.lightbulb_outline;
    }
    return Icons.tag;
  }
}

// ---------------------------------------------------------------------------
// 2. `[[wikilink]]` Autocomplete Trigger & Popover (`12_tag_and_wikilink_autocomplete.jpg` right)
// ---------------------------------------------------------------------------

@immutable
class BearWikiLinkTrigger {
  const BearWikiLinkTrigger({
    required this.nodeId,
    required this.openOffset,
    required this.endOffset,
    required this.query,
  });

  final String nodeId;
  final int openOffset;
  final int endOffset;
  final String query;
}

@immutable
class BearWikiLinkCandidate {
  const BearWikiLinkCandidate({
    required this.noteTitle,
    this.heading,
  });

  final String noteTitle;
  final String? heading;

  String get displayLabel => heading ?? noteTitle;
  String get fullTarget => heading != null ? "$noteTitle/$heading" : noteTitle;
}

/// Searches vault notes (and note headings when `/` is typed inside `[[Note/...`) for `[[` autocomplete.
List<BearWikiLinkCandidate> searchBearWikiLinks(
  List<BearNote> allNotes,
  String query, {
  int limit = 6,
}) {
  final activeNotes = allNotes.where((n) => !n.isTrashed).toList();
  final slashIdx = query.indexOf("/");

  if (slashIdx >= 0) {
    final notePart = query.substring(0, slashIdx).trim().toLowerCase();
    final headingPart = query.substring(slashIdx + 1).trim().toLowerCase();
    for (final note in activeNotes) {
      if (note.title.toLowerCase() != notePart) {
        continue;
      }
      final toc = extractBearToc(note.document);
      final candidates = <BearWikiLinkCandidate>[
        BearWikiLinkCandidate(noteTitle: note.title),
        for (final h in toc)
          if (h.title.toLowerCase() != note.title.toLowerCase() &&
              (headingPart.isEmpty || h.title.toLowerCase().contains(headingPart)))
            BearWikiLinkCandidate(noteTitle: note.title, heading: h.title),
      ];
      return candidates.take(limit).toList();
    }
  }

  final q = query.trim().toLowerCase();
  final prefix = <BearWikiLinkCandidate>[];
  final contains = <BearWikiLinkCandidate>[];

  for (final note in activeNotes) {
    final title = note.title;
    if (q.isEmpty || title.toLowerCase().startsWith(q)) {
      prefix.add(BearWikiLinkCandidate(noteTitle: title));
    } else if (title.toLowerCase().contains(q)) {
      contains.add(BearWikiLinkCandidate(noteTitle: title));
    }
  }

  return [...prefix, ...contains].take(limit).toList();
}

class BearWikiLinkAutocompletePopover extends StatelessWidget {
  const BearWikiLinkAutocompletePopover({
    super.key,
    required this.query,
    required this.candidates,
    required this.selectedIndex,
    required this.theme,
    required this.onSelect,
  });

  final String query;
  final List<BearWikiLinkCandidate> candidates;
  final int selectedIndex;
  final BearThemeData theme;
  final ValueChanged<BearWikiLinkCandidate> onSelect;

  @override
  Widget build(BuildContext context) {
    if (candidates.isEmpty) {
      return const SizedBox.shrink();
    }
    final q = query.contains("/") ? query.split("/").last.toLowerCase() : query.toLowerCase();

    return Material(
      color: Colors.transparent,
      child: Container(
        key: const Key("bear_wikilink_popover"),
        width: 300,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: theme.popoverBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: theme.cardBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: theme.isDark ? 0.34 : 0.12),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < candidates.length; i++)
              _AutocompleteItemRow(
                key: Key("bear_wikilink_option_$i"),
                icon: CupertinoIcons.doc_text,
                label: candidates[i].displayLabel,
                query: q,
                isSelected: i == selectedIndex,
                theme: theme,
                onTap: () => onSelect(candidates[i]),
              ),
          ],
        ),
      ),
    );
  }
}

class _AutocompleteItemRow extends StatefulWidget {
  const _AutocompleteItemRow({
    super.key,
    required this.icon,
    required this.label,
    required this.query,
    required this.isSelected,
    required this.theme,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String query;
  final bool isSelected;
  final BearThemeData theme;
  final VoidCallback onTap;

  @override
  State<_AutocompleteItemRow> createState() => _AutocompleteItemRowState();
}

class _AutocompleteItemRowState extends State<_AutocompleteItemRow> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final highlighted = widget.isSelected || _hovered;
    final label = widget.label;
    final matchStart = widget.query.isNotEmpty ? label.toLowerCase().indexOf(widget.query) : -1;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: 31,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: highlighted
                ? (widget.theme.isDark ? const Color(0xFF474B5E) : const Color(0xFFEBEBEB))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              Icon(
                widget.icon,
                size: 15,
                color: highlighted ? widget.theme.accent : widget.theme.secondaryText,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text.rich(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  TextSpan(
                    style: TextStyle(
                      fontFamily: BearThemeData.bodyFontFamily,
                      fontFamilyFallback: BearThemeData.bodyFontFallback,
                      fontSize: 13.5,
                      color: widget.theme.bodyText,
                    ),
                    children: [
                      if (matchStart >= 0) ...[
                        if (matchStart > 0) TextSpan(text: label.substring(0, matchStart)),
                        TextSpan(
                          text: label.substring(matchStart, matchStart + widget.query.length),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: label.substring(matchStart + widget.query.length)),
                      ] else
                        TextSpan(text: label),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
