import "package:bear/infrastructure/notes/bear_note.dart";
import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:cupertino_ui/cupertino_ui.dart" show CupertinoIcons;
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";

/// Bear 3.0.7 floating top-right Liquid Glass capsule (`BIU | ⓘ | ⋮`) (`S01`, `S02`, `S14`).
class BearTopToolbar extends StatelessWidget {
  const BearTopToolbar({
    super.key,
    required this.isVisible,
    required this.isFormattingBarVisible,
    required this.isPinned,
    required this.paneMode,
    required this.isDarkTheme,
    this.isTypewriterMode = false,
    required this.onToggleFormattingBar,
    required this.onToggleInfoPanel,
    required this.onTogglePin,
    required this.onChangePaneMode,
    required this.onToggleTheme,
    required this.onTrashNote,
    this.onOpenFind,
    this.onOpenFindReplace,
    this.onToggleTypewriterMode,
  });

  final bool isVisible;
  final bool isFormattingBarVisible;
  final bool isPinned;
  final BearPaneMode paneMode;
  final bool isDarkTheme;
  final bool isTypewriterMode;
  final VoidCallback onToggleFormattingBar;
  final VoidCallback onToggleInfoPanel;
  final VoidCallback onTogglePin;
  final ValueChanged<BearPaneMode> onChangePaneMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onTrashNote;
  final VoidCallback? onOpenFind;
  final VoidCallback? onOpenFindReplace;
  final VoidCallback? onToggleTypewriterMode;

  @override
  Widget build(BuildContext context) {
    final theme = BearTheme.of(context);

    return IgnorePointer(
      ignoring: !isVisible,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: isVisible ? 1.0 : 0.0),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        builder: (context, visibility, child) {
          return Visibility(
            visible: visibility > 0.01,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                child!,
                if (visibility < 0.999)
                  Positioned(
                    left: -10,
                    right: -10,
                    top: -10,
                    bottom: -12,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.editorBackground.withValues(alpha: 1.0 - visibility),
                          borderRadius: BorderRadius.circular(BearThemeData.topPillRadius + 10),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
        child: GlassContainer(
          useOwnLayer: true,
          height: BearThemeData.topPillHeight,
          padding: const EdgeInsets.only(left: 10, right: 6),
          shape: const LiquidRoundedSuperellipse(borderRadius: BearThemeData.topPillRadius),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BiuButton(
                isActive: isFormattingBarVisible,
                theme: theme,
                onPressed: onToggleFormattingBar,
              ),
              const SizedBox(width: 8),
              _GlassToolbarItem(
                key: const Key("bear_info_button"),
                tooltip: "Note Info",
                onPressed: onToggleInfoPanel,
                child: Icon(
                  CupertinoIcons.info,
                  size: 18,
                  color: theme.secondaryText,
                ),
              ),
              const SizedBox(width: 6),
              _MoreActionsMenu(
                theme: theme,
                isPinned: isPinned,
                isFormattingBarVisible: isFormattingBarVisible,
                paneMode: paneMode,
                isDarkTheme: isDarkTheme,
                isTypewriterMode: isTypewriterMode,
                onTogglePin: onTogglePin,
                onToggleFormattingBar: onToggleFormattingBar,
                onChangePaneMode: onChangePaneMode,
                onToggleTheme: onToggleTheme,
                onTrashNote: onTrashNote,
                onOpenFind: onOpenFind,
                onOpenFindReplace: onOpenFindReplace,
                onToggleTypewriterMode: onToggleTypewriterMode,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BiuButton extends StatefulWidget {
  const _BiuButton({
    required this.isActive,
    required this.theme,
    required this.onPressed,
  });

  final bool isActive;
  final BearThemeData theme;
  final VoidCallback onPressed;

  @override
  State<_BiuButton> createState() => _BiuButtonState();
}

class _BiuButtonState extends State<_BiuButton> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.isActive ? widget.theme.accent : widget.theme.secondaryText;
    return Tooltip(
      message: "Toggle Style Bar",
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          key: const Key("bear_biu_button"),
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _hovered ? widget.theme.bodyText.withValues(alpha: 0.06) : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text.rich(
              TextSpan(
                style: TextStyle(
                  fontFamily: BearThemeData.bodyFontFamily,
                  fontFamilyFallback: BearThemeData.bodyFontFallback,
                  fontSize: 13.5,
                  color: color,
                  height: 1.0,
                ),
                children: [
                  const TextSpan(
                    text: "B",
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const TextSpan(
                    text: "I",
                    style: TextStyle(
                      fontFamily: "Georgia",
                      fontFamilyFallback: BearThemeData.bodyFontFallback,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  TextSpan(
                    text: "U",
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.underline,
                      decorationColor: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassToolbarItem extends StatefulWidget {
  const _GlassToolbarItem({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final Widget child;

  @override
  State<_GlassToolbarItem> createState() => _GlassToolbarItemState();
}

class _GlassToolbarItemState extends State<_GlassToolbarItem> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = BearTheme.of(context);
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _hovered ? theme.bodyText.withValues(alpha: 0.06) : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _MoreActionsMenu extends StatelessWidget {
  const _MoreActionsMenu({
    required this.theme,
    required this.isPinned,
    required this.isFormattingBarVisible,
    required this.paneMode,
    required this.isDarkTheme,
    required this.isTypewriterMode,
    required this.onTogglePin,
    required this.onToggleFormattingBar,
    required this.onChangePaneMode,
    required this.onToggleTheme,
    required this.onTrashNote,
    this.onOpenFind,
    this.onOpenFindReplace,
    this.onToggleTypewriterMode,
  });

  final BearThemeData theme;
  final bool isPinned;
  final bool isFormattingBarVisible;
  final BearPaneMode paneMode;
  final bool isDarkTheme;
  final bool isTypewriterMode;
  final VoidCallback onTogglePin;
  final VoidCallback onToggleFormattingBar;
  final ValueChanged<BearPaneMode> onChangePaneMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onTrashNote;
  final VoidCallback? onOpenFind;
  final VoidCallback? onOpenFindReplace;
  final VoidCallback? onToggleTypewriterMode;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      key: const Key("bear_more_button"),
      tooltip: "More Actions",
      padding: EdgeInsets.zero,
      color: theme.popoverBackground,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: theme.cardBorder),
      ),
      onSelected: (value) {
        switch (value) {
          case "pin":
            onTogglePin();
          case "style_bar":
            onToggleFormattingBar();
          case "find":
            onOpenFind?.call();
          case "find_replace":
            onOpenFindReplace?.call();
          case "typewriter":
            onToggleTypewriterMode?.call();
          case "pane_1":
            onChangePaneMode(BearPaneMode.editorOnly);
          case "pane_2":
            onChangePaneMode(BearPaneMode.listAndEditor);
          case "pane_3":
            onChangePaneMode(BearPaneMode.allThree);
          case "theme":
            onToggleTheme();
          case "trash":
            onTrashNote();
        }
      },
      itemBuilder: (context) => [
        _item("pin", isPinned ? "Unpin Note" : "Pin to Top", Icons.push_pin_outlined),
        _item(
          "style_bar",
          isFormattingBarVisible ? "Hide Style Bar" : "Show Style Bar",
          Icons.text_format,
        ),
        if (onOpenFind != null) _shortcutItem("find", "Find in Note", "⌘F", Icons.search),
        if (onOpenFindReplace != null)
          _shortcutItem("find_replace", "Find & Replace", "⌥⌘F", Icons.find_replace),
        if (onToggleTypewriterMode != null)
          _paneItem("typewriter", "Typewriter Mode", "⌃⌘T", isTypewriterMode),
        const PopupMenuDivider(height: 8),
        _paneItem("pane_1", "Editor Only", "^1", paneMode == BearPaneMode.editorOnly),
        _paneItem("pane_2", "Note List & Editor", "^2", paneMode == BearPaneMode.listAndEditor),
        _paneItem("pane_3", "All Three Panes", "^3", paneMode == BearPaneMode.allThree),
        const PopupMenuDivider(height: 8),
        _item(
          "theme",
          isDarkTheme ? "Switch to Red Graphite" : "Switch to Dark Theme",
          isDarkTheme ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        ),
        _item("trash", "Move to Trash", Icons.delete_outline, isDestructive: true),
      ],
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: SizedBox(
          width: 28,
          height: 28,
          child: Icon(
            CupertinoIcons.ellipsis_vertical,
            size: 17,
            color: theme.secondaryText,
          ),
        ),
      ),
    );
  }

  PopupMenuItem<String> _shortcutItem(String value, String label, String shortcut, IconData icon) {
    return PopupMenuItem<String>(
      value: value,
      height: 32,
      child: Row(
        children: [
          Icon(icon, size: 15, color: theme.secondaryText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: theme.bodyText),
            ),
          ),
          const SizedBox(width: 10),
          Text(shortcut, style: TextStyle(fontSize: 12, color: theme.mutedSyntaxText)),
        ],
      ),
    );
  }

  PopupMenuItem<String> _item(
    String value,
    String label,
    IconData icon, {
    bool isDestructive = false,
  }) {
    final color = isDestructive ? theme.accent : theme.bodyText;
    return PopupMenuItem<String>(
      value: value,
      height: 32,
      child: Row(
        children: [
          Icon(icon, size: 15, color: isDestructive ? theme.accent : theme.secondaryText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: color),
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _paneItem(String value, String label, String shortcut, bool active) {
    return PopupMenuItem<String>(
      value: value,
      height: 30,
      child: Row(
        children: [
          SizedBox(
            width: 18,
            child: active ? Icon(Icons.check, size: 14, color: theme.accent) : null,
          ),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: theme.bodyText),
            ),
          ),
          const SizedBox(width: 10),
          Text(shortcut, style: TextStyle(fontSize: 12, color: theme.mutedSyntaxText)),
        ],
      ),
    );
  }
}
