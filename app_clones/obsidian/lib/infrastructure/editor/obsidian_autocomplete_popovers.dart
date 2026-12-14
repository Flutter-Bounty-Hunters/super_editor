import "package:material_ui/material_ui.dart";
import "package:super_editor_obsidian/infrastructure/editor/components/obsidian_rich_components.dart";
import "package:super_editor_obsidian/infrastructure/editor/document/obsidian_attributions.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

// ---------------------------------------------------------------------------
// 1. Wikilink / Heading / Block Autocomplete (`[[`, `[[#`, `[[^`, `S09`)
// ---------------------------------------------------------------------------

enum ObsidianLinkAutocompleteMode { note, heading, block }

@immutable
class ObsidianLinkSuggestion {
  const ObsidianLinkSuggestion({
    required this.title,
    required this.subtitle,
    required this.insertText,
    this.badge,
  });

  final String title;
  final String subtitle;
  final String insertText;
  final String? badge;
}

class ObsidianLinkAutocompletePopover extends StatelessWidget {
  static const width = 380.0;
  static const maxHeight = 250.0;

  static double estimateHeight(int suggestionCount) {
    final rows = suggestionCount.clamp(1, 6);
    return (12.0 + 28.0 + rows * 46.0).clamp(84.0, maxHeight);
  }

  const ObsidianLinkAutocompletePopover({
    super.key,
    required this.theme,
    required this.suggestions,
    required this.selectedIndex,
    required this.onSelect,
  });

  final ObsidianThemeData theme;
  final List<ObsidianLinkSuggestion> suggestions;
  final int selectedIndex;
  final ValueChanged<ObsidianLinkSuggestion> onSelect;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: width, maxWidth: width, maxHeight: maxHeight),
        child: DecoratedBox(
          key: const Key("obsidian_wikilink_popover"),
          decoration: BoxDecoration(
            color: theme.modalSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.divider),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: theme.isDark ? 0.45 : 0.14),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(6),
                  itemCount: suggestions.length,
                  itemBuilder: (context, index) {
                    final item = suggestions[index];
                    final isSelected = index == selectedIndex;
                    return MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        key: Key("obsidian_wikilink_item_$index"),
                        onTap: () => onSelect(item),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: isSelected ? theme.modalSelectedRow : Colors.transparent,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w500,
                                          color: theme.headingInk,
                                        ),
                                      ),
                                      if (item.subtitle.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 1),
                                          child: Text(
                                            item.subtitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 11.5, color: theme.mutedText),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (item.badge != null) ...[
                                  const SizedBox(width: 10),
                                  Text(
                                    item.badge!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: theme.mutedText,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: theme.divider)),
                  color: theme.modalSurface,
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildFooterHint("Type #", " to link heading"),
                        const SizedBox(width: 12),
                        _buildFooterHint("Type ^", " to link blocks"),
                        const SizedBox(width: 12),
                        _buildFooterHint("Type |", " to change display text"),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooterHint(String prefix, String rest) {
    return Text.rich(
      TextSpan(
        style: TextStyle(fontSize: 10, color: theme.mutedText),
        children: [
          TextSpan(
            text: prefix,
            style: TextStyle(fontWeight: FontWeight.w600, color: theme.bodyInk.withValues(alpha: 0.78)),
          ),
          TextSpan(text: rest),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

// ---------------------------------------------------------------------------
// 2. v1.14 Six-Color Highlight Picker Popover (`==`) & Inline Swatch (`S12`)
// ---------------------------------------------------------------------------

class ObsidianHighlightPickerPopover extends StatelessWidget {
  const ObsidianHighlightPickerPopover({
    super.key,
    required this.theme,
    required this.selectedIndex,
    required this.onSelectColor,
  });

  final ObsidianThemeData theme;
  final int selectedIndex;
  final ValueChanged<ObsidianHighlightColor> onSelectColor;

  @override
  Widget build(BuildContext context) {
    const colors = ObsidianHighlightColor.values;
    return Material(
      color: Colors.transparent,
      child: SizedBox(
        width: 210,
        child: DecoratedBox(
          key: const Key("obsidian_highlight_picker_popover"),
          decoration: BoxDecoration(
            color: theme.modalSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.divider),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: theme.isDark ? 0.45 : 0.14),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < colors.length; i++)
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      key: Key("obsidian_highlight_color_${colors[i].id}"),
                      onTap: () => onSelectColor(colors[i]),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: i == selectedIndex ? theme.modalSelectedRow : Colors.transparent,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 14,
                                height: 14,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: colors[i].swatchColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  colors[i].label,
                                  style: TextStyle(fontSize: 13, color: theme.bodyInk),
                                ),
                              ),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: theme.highlightFill(colors[i]),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  child: Text(
                                    "Aa",
                                    style: TextStyle(fontSize: 11.5, color: theme.bodyInk),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact floating color-swatch bar shown when the caret sits inside an existing v1.14 highlight (`S12`).
class ObsidianInlineHighlightSwatchBar extends StatelessWidget {
  const ObsidianInlineHighlightSwatchBar({
    super.key,
    required this.theme,
    required this.activeColor,
    required this.onSelectColor,
  });

  final ObsidianThemeData theme;
  final ObsidianHighlightColor activeColor;
  final ValueChanged<ObsidianHighlightColor?> onSelectColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: DecoratedBox(
        key: const Key("obsidian_inline_highlight_swatch"),
        decoration: BoxDecoration(
          color: theme.modalSurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: theme.divider),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: theme.isDark ? 0.42 : 0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final c in ObsidianHighlightColor.values)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Tooltip(
                    message: c.label,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        key: Key("obsidian_swatch_${c.id}"),
                        onTap: () => onSelectColor(c),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: c.swatchColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: c == activeColor ? theme.headingInk : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              Tooltip(
                message: "Remove highlight",
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    key: const Key("obsidian_swatch_clear"),
                    onTap: () => onSelectColor(null),
                    child: Icon(Icons.format_clear_rounded, size: 15, color: theme.mutedText),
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

// ---------------------------------------------------------------------------
// 3. Slash Commands Popover (`/`)
// ---------------------------------------------------------------------------

@immutable
class ObsidianSlashCommand {
  const ObsidianSlashCommand({
    required this.id,
    required this.title,
    required this.icon,
    required this.onExecute,
  });

  final String id;
  final String title;
  final IconData icon;
  final VoidCallback onExecute;
}

class ObsidianSlashCommandPopover extends StatelessWidget {
  static const width = 264.0;
  static const maxHeight = 248.0;

  static double estimateHeight(int itemCount) {
    final rows = itemCount.clamp(1, 8);
    return (14.0 + rows * 28.5).clamp(44.0, maxHeight);
  }

  const ObsidianSlashCommandPopover({
    super.key,
    required this.theme,
    required this.commands,
    required this.selectedIndex,
    required this.onSelect,
    this.maxHeightOverride,
  });

  final ObsidianThemeData theme;
  final List<ObsidianSlashCommand> commands;
  final int selectedIndex;
  final ValueChanged<ObsidianSlashCommand> onSelect;
  final double? maxHeightOverride;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: SizedBox(
        width: width,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeightOverride ?? maxHeight),
          child: DecoratedBox(
            key: const Key("obsidian_slash_popover"),
            decoration: BoxDecoration(
              color: theme.modalSurface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.divider),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: theme.isDark ? 0.45 : 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.all(6),
              itemCount: commands.length,
              itemBuilder: (context, index) {
                final cmd = commands[index];
                final isSelected = index == selectedIndex;
                return MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    key: Key("obsidian_slash_item_${cmd.id}"),
                    onTap: () => onSelect(cmd),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: isSelected ? theme.modalSelectedRow : Colors.transparent,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
                      child: Row(
                        children: [
                          Icon(cmd.icon, size: 15, color: theme.mutedText),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              cmd.title,
                              style: TextStyle(fontSize: 13.5, color: theme.bodyInk),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Page Preview Hover Card (`⌘+Hover` in Editing / Hover in Reading)
// ---------------------------------------------------------------------------

class ObsidianPagePreviewCard extends StatelessWidget {
  static const double defaultWidth = 340;
  static const double defaultMaxHeight = 252;

  const ObsidianPagePreviewCard({
    super.key,
    required this.theme,
    required this.note,
    required this.onOpenNote,
    required this.onClose,
    this.headingFragment,
    this.blockId,
    this.width = defaultWidth,
    this.maxHeight = defaultMaxHeight,
    this.onHoverChanged,
  });

  final ObsidianThemeData theme;
  final ObsidianNote note;
  final VoidCallback onOpenNote;
  final VoidCallback onClose;
  final String? headingFragment;
  final String? blockId;
  final double width;
  final double maxHeight;
  final ValueChanged<bool>? onHoverChanged;

  @override
  Widget build(BuildContext context) {
    final previewNodes = extractObsidianPreviewNodes(
      note,
      headingFragment: headingFragment,
      blockId: blockId,
      maxBlocks: 6,
    );
    final tags = note.extractAllTags().take(3).toList();
    final hasFragment = (headingFragment != null && headingFragment!.isNotEmpty) ||
        (blockId != null && blockId!.isNotEmpty);
    final fragmentLabel = headingFragment != null && headingFragment!.isNotEmpty
        ? headingFragment!
        : (blockId != null && blockId!.isNotEmpty ? "^$blockId" : null);

    return MouseRegion(
      onEnter: (_) => onHoverChanged?.call(true),
      onExit: (_) => onHoverChanged?.call(false),
      child: Material(
        color: Colors.transparent,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width, minWidth: width, maxHeight: maxHeight),
          child: DecoratedBox(
            key: const Key("obsidian_page_preview_card"),
            decoration: BoxDecoration(
              color: theme.modalSurface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.divider),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: theme.isDark ? 0.55 : 0.16),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(15, 13, 13, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              key: const Key("obsidian_page_preview_title"),
                              onTap: onOpenNote,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    note.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: theme.headingInk,
                                    ),
                                  ),
                                  if (note.folder.isNotEmpty || hasFragment)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Text(
                                        hasFragment
                                            ? (note.folder.isNotEmpty
                                                ? "${note.folder}  ›  $fragmentLabel"
                                                : fragmentLabel!)
                                            : note.folder,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 11.5, color: theme.mutedText),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Tooltip(
                          message: "Open ${note.title}",
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              key: const Key("obsidian_page_preview_open"),
                              onTap: onOpenNote,
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: Icon(Icons.open_in_new_rounded, size: 14, color: theme.mutedText),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            key: const Key("obsidian_page_preview_close"),
                            onTap: onClose,
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: Icon(Icons.close_rounded, size: 15, color: theme.mutedText),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (tags.isNotEmpty && !hasFragment) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        children: [
                          for (final tag in tags)
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: theme.tagPillBackground,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                child: Text(
                                  "#$tag",
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: theme.tagPillText,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 9),
                    Divider(height: 1, color: theme.divider.withValues(alpha: 0.7)),
                    const SizedBox(height: 9),
                    if (previewNodes.isEmpty)
                      Text(
                        "Empty note.",
                        style: TextStyle(fontSize: 13, color: theme.mutedText, fontStyle: FontStyle.italic),
                      )
                    else
                      ObsidianNoteExcerptView(
                        nodes: previewNodes,
                        theme: theme,
                        fontSize: 13.0,
                        compact: true,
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
