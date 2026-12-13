import "package:material_ui/material_ui.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";

/// Optional toggleable `44 px` Left Ribbon vertical action strip (`S04`, `S06`).
class ObsidianRibbon extends StatelessWidget {
  const ObsidianRibbon({
    super.key,
    required this.theme,
    required this.isStackedTabs,
    required this.onOpenQuickSwitcher,
    required this.onOpenCommandPalette,
    required this.onOpenDailyNote,
    required this.onCreateNote,
    required this.onToggleStackedTabs,
    required this.onSplitRight,
    required this.onToggleTheme,
    required this.onOpenHelpNote,
  });

  final ObsidianThemeData theme;
  final bool isStackedTabs;
  final VoidCallback onOpenQuickSwitcher;
  final VoidCallback onOpenCommandPalette;
  final VoidCallback onOpenDailyNote;
  final VoidCallback onCreateNote;
  final VoidCallback onToggleStackedTabs;
  final VoidCallback onSplitRight;
  final VoidCallback onToggleTheme;
  final VoidCallback onOpenHelpNote;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ObsidianThemeData.ribbonWidth,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.ribbonSurface,
          border: Border(right: BorderSide(color: theme.divider, width: 1)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            children: [
              _RibbonButton(
                key: const ValueKey("obsidian-ribbon-quick-switcher"),
                icon: Icons.manage_search,
                tooltip: "Open quick switcher (⌘O)",
                theme: theme,
                onTap: onOpenQuickSwitcher,
              ),
              const SizedBox(height: 6),
              _RibbonButton(
                key: const ValueKey("obsidian-ribbon-command-palette"),
                icon: Icons.terminal,
                tooltip: "Open command palette (⌘P)",
                theme: theme,
                onTap: onOpenCommandPalette,
              ),
              const SizedBox(height: 6),
              _RibbonButton(
                key: const ValueKey("obsidian-ribbon-daily-note"),
                icon: Icons.calendar_today_outlined,
                tooltip: "Open today's daily note",
                theme: theme,
                onTap: onOpenDailyNote,
              ),
              const SizedBox(height: 6),
              _RibbonButton(
                key: const ValueKey("obsidian-ribbon-new-note"),
                icon: Icons.note_add_outlined,
                tooltip: "Create new note (⌘N)",
                theme: theme,
                onTap: onCreateNote,
              ),
              const SizedBox(height: 6),
              _RibbonButton(
                key: const ValueKey("obsidian-ribbon-stacked-tabs"),
                icon: Icons.view_carousel_outlined,
                tooltip: "Toggle stacked tabs",
                isActive: isStackedTabs,
                theme: theme,
                onTap: onToggleStackedTabs,
              ),
              const SizedBox(height: 6),
              _RibbonButton(
                key: const ValueKey("obsidian-ribbon-split-right"),
                icon: Icons.vertical_split_outlined,
                tooltip: "Split right",
                theme: theme,
                onTap: onSplitRight,
              ),
              const Spacer(),
              _RibbonButton(
                key: const ValueKey("obsidian-ribbon-theme"),
                icon: theme.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                tooltip: theme.isDark ? "Switch to light mode" : "Switch to dark mode",
                theme: theme,
                onTap: onToggleTheme,
              ),
              const SizedBox(height: 6),
              _RibbonButton(
                key: const ValueKey("obsidian-ribbon-help"),
                icon: Icons.help_outline,
                tooltip: "Start Here guide",
                theme: theme,
                onTap: onOpenHelpNote,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RibbonButton extends StatefulWidget {
  const _RibbonButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.theme,
    required this.onTap,
    this.isActive = false,
  });

  final IconData icon;
  final String tooltip;
  final ObsidianThemeData theme;
  final VoidCallback onTap;
  final bool isActive;

  @override
  State<_RibbonButton> createState() => _RibbonButtonState();
}

class _RibbonButtonState extends State<_RibbonButton> {
  var _hovering = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isActive
        ? widget.theme.sidebarActivePill
        : (_hovering ? widget.theme.sidebarHoverPill : Colors.transparent);

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: SizedBox(
            width: 30,
            height: 30,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Icon(
                  widget.icon,
                  size: 17,
                  color: widget.isActive
                      ? widget.theme.accent
                      : (_hovering ? widget.theme.headingInk : widget.theme.mutedText),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
