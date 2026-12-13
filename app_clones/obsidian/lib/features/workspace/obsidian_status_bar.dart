import "package:material_ui/material_ui.dart";
import "package:super_editor_obsidian/features/workspace/workspace_models.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";
import "package:super_editor_obsidian/infrastructure/vault/obsidian_note.dart";

/// Floating bottom-right Obsidian status bar pill (`S01`–`S06`, `visual_spec.md` §1.6).
///
/// Displays clickable backlinks count, properties count, active view mode toggle
/// (`✎` Live Preview / `📖` Reading View / `</>` Source Mode), and live word & character counts.
class ObsidianStatusBar extends StatelessWidget {
  const ObsidianStatusBar({
    super.key,
    required this.theme,
    required this.stats,
    required this.viewMode,
    required this.onOpenBacklinks,
    required this.onCycleViewMode,
  });

  final ObsidianThemeData theme;
  final ObsidianNoteStats stats;
  final ObsidianViewMode viewMode;
  final VoidCallback onOpenBacklinks;
  final VoidCallback onCycleViewMode;

  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyle(
      fontSize: ObsidianThemeData.statusBarFontSize,
      color: theme.mutedText,
      height: 1.0,
    );

    final modeIcon = switch (viewMode) {
      ObsidianViewMode.livePreview => Icons.edit_outlined,
      ObsidianViewMode.reading => Icons.menu_book_outlined,
      ObsidianViewMode.source => Icons.code,
    };

    return DecoratedBox(
      key: const ValueKey("obsidian-status-bar"),
      decoration: BoxDecoration(
        color: theme.statusBarSurface,
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(8)),
        border: Border(
          top: BorderSide(color: theme.divider, width: 1),
          left: BorderSide(color: theme.divider, width: 1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StatusButton(
              tooltip: "Open backlinks",
              onTap: onOpenBacklinks,
              child: Text("${stats.backlinksCount} backlinks", style: textStyle),
            ),
            const SizedBox(width: 12),
            Text("${stats.propertiesCount} properties", style: textStyle),
            const SizedBox(width: 12),
            _StatusButton(
              key: const ValueKey("obsidian-status-mode-toggle"),
              tooltip: "${viewMode.label} (click to switch)",
              onTap: onCycleViewMode,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(modeIcon, size: 13.5, color: theme.mutedText),
                  if (viewMode.isSource) ...[
                    const SizedBox(width: 4),
                    Text("Source", style: textStyle),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text("${stats.words} words", style: textStyle),
            const SizedBox(width: 12),
            Text("${stats.characters} characters", style: textStyle),
          ],
        ),
      ),
    );
  }
}

class _StatusButton extends StatefulWidget {
  const _StatusButton({
    super.key,
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_StatusButton> createState() => _StatusButtonState();
}

class _StatusButtonState extends State<_StatusButton> {
  var _hovering = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Opacity(
            opacity: _hovering ? 1.0 : 0.88,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
