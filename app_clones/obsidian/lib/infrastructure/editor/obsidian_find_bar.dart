import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor_obsidian/infrastructure/theme/obsidian_theme.dart";

/// A single in-note Find & Replace match location.
@immutable
class ObsidianFindMatch {
  const ObsidianFindMatch({
    required this.nodeId,
    required this.start,
    required this.end,
  });

  final String nodeId;
  final int start;
  final int end;
}

/// Compact docked top-right In-Note Find & Replace bar (`⌘F` / `⌘⌥F`, `visual_spec.md` §3.7).
class ObsidianFindBar extends StatelessWidget {
  const ObsidianFindBar({
    super.key,
    required this.theme,
    required this.findController,
    required this.replaceController,
    required this.findFocusNode,
    required this.replaceFocusNode,
    required this.showReplace,
    required this.caseSensitive,
    required this.matchCount,
    required this.activeMatchIndex,
    required this.onQueryChanged,
    required this.onToggleCaseSensitive,
    required this.onToggleReplace,
    required this.onPreviousMatch,
    required this.onNextMatch,
    required this.onReplaceCurrent,
    required this.onReplaceAll,
    required this.onClose,
  });

  final ObsidianThemeData theme;
  final TextEditingController findController;
  final TextEditingController replaceController;
  final FocusNode findFocusNode;
  final FocusNode replaceFocusNode;
  final bool showReplace;
  final bool caseSensitive;
  final int matchCount;
  final int activeMatchIndex;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onToggleCaseSensitive;
  final VoidCallback onToggleReplace;
  final VoidCallback onPreviousMatch;
  final VoidCallback onNextMatch;
  final VoidCallback onReplaceCurrent;
  final VoidCallback onReplaceAll;
  final VoidCallback onClose;

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      onClose();
      return KeyEventResult.handled;
    }
    final isEnter =
        event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.numpadEnter;
    if (!isEnter || !findFocusNode.hasFocus) {
      return KeyEventResult.ignored;
    }
    if (HardwareKeyboard.instance.isShiftPressed) {
      onPreviousMatch();
    } else {
      onNextMatch();
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = findController.text.isNotEmpty;
    final hasMatches = matchCount > 0;
    final counterLabel = !hasQuery
        ? ""
        : !hasMatches
            ? "0 / 0"
            : "${activeMatchIndex + 1} / $matchCount";

    final noMatchColor = theme.isDark ? const Color(0xFFE06C75) : const Color(0xFFC62828);

    return Focus(
      skipTraversal: true,
      onKeyEvent: _handleKeyEvent,
      child: DecoratedBox(
        key: const Key("obsidian_find_bar"),
        decoration: BoxDecoration(
          color: theme.sidebarSurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: theme.divider),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: theme.isDark ? 0.42 : 0.12),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _FindInputBox(
                    fieldKey: const Key("obsidian_find_input"),
                    width: 196,
                    controller: findController,
                    focusNode: findFocusNode,
                    hintText: "Find...",
                    theme: theme,
                    onChanged: onQueryChanged,
                    onSubmitted: (_) => onNextMatch(),
                  ),
                  const SizedBox(width: 6),
                  if (counterLabel.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        counterLabel,
                        key: const Key("obsidian_find_counter"),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: hasMatches ? theme.mutedText : noMatchColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  _FindIconButton(
                    key: const Key("obsidian_find_case_btn"),
                    tooltip: "Match case",
                    isActive: caseSensitive,
                    theme: theme,
                    onTap: onToggleCaseSensitive,
                    child: Text(
                      "Aa",
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: caseSensitive ? theme.accent : theme.mutedText,
                      ),
                    ),
                  ),
                  _FindIconButton(
                    key: const Key("obsidian_find_prev_btn"),
                    tooltip: "Previous match (⇧Enter)",
                    enabled: hasMatches,
                    theme: theme,
                    onTap: onPreviousMatch,
                    child: Icon(
                      Icons.keyboard_arrow_up_rounded,
                      size: 16,
                      color: hasMatches ? theme.mutedText : theme.faintText,
                    ),
                  ),
                  _FindIconButton(
                    key: const Key("obsidian_find_next_btn"),
                    tooltip: "Next match (Enter)",
                    enabled: hasMatches,
                    theme: theme,
                    onTap: onNextMatch,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: hasMatches ? theme.mutedText : theme.faintText,
                    ),
                  ),
                  _FindIconButton(
                    key: const Key("obsidian_find_replace_toggle"),
                    tooltip: "Toggle Replace (⌘⌥F)",
                    isActive: showReplace,
                    theme: theme,
                    onTap: onToggleReplace,
                    child: Icon(
                      Icons.find_replace_rounded,
                      size: 15,
                      color: showReplace ? theme.accent : theme.mutedText,
                    ),
                  ),
                  _FindIconButton(
                    key: const Key("obsidian_find_close_btn"),
                    tooltip: "Close (Esc)",
                    theme: theme,
                    onTap: onClose,
                    child: Icon(Icons.close_rounded, size: 15, color: theme.mutedText),
                  ),
                ],
              ),
              if (showReplace) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _FindInputBox(
                      fieldKey: const Key("obsidian_replace_input"),
                      width: 196,
                      controller: replaceController,
                      focusNode: replaceFocusNode,
                      hintText: "Replace...",
                      theme: theme,
                      onSubmitted: (_) => onReplaceCurrent(),
                    ),
                    const SizedBox(width: 6),
                    _FindTextButton(
                      key: const Key("obsidian_replace_one_btn"),
                      label: "Replace",
                      enabled: hasMatches,
                      theme: theme,
                      onTap: onReplaceCurrent,
                    ),
                    const SizedBox(width: 4),
                    _FindTextButton(
                      key: const Key("obsidian_replace_all_btn"),
                      label: "Replace all",
                      enabled: hasMatches,
                      theme: theme,
                      onTap: onReplaceAll,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FindInputBox extends StatefulWidget {
  const _FindInputBox({
    required this.fieldKey,
    required this.width,
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.theme,
    this.onChanged,
    this.onSubmitted,
  });

  final Key fieldKey;
  final double width;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final ObsidianThemeData theme;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<_FindInputBox> createState() => _FindInputBoxState();
}

class _FindInputBoxState extends State<_FindInputBox> {
  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(_FindInputBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_onFocusChange);
      widget.focusNode.addListener(_onFocusChange);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChange);
    super.dispose();
  }

  void _onFocusChange() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFocused = widget.focusNode.hasFocus;
    return Container(
      width: widget.width,
      height: 28,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: widget.theme.editorCanvas,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: isFocused ? widget.theme.accent : widget.theme.divider,
        ),
      ),
      child: TextField(
        key: widget.fieldKey,
        controller: widget.controller,
        focusNode: widget.focusNode,
        maxLines: 1,
        style: TextStyle(fontSize: 12.5, height: 1.2, color: widget.theme.bodyInk),
        cursorColor: widget.theme.accent,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        decoration: InputDecoration.collapsed(
          hintText: widget.hintText,
          hintStyle: TextStyle(fontSize: 12.5, height: 1.2, color: widget.theme.faintText),
        ),
      ),
    );
  }
}

class _FindIconButton extends StatelessWidget {
  const _FindIconButton({
    super.key,
    required this.tooltip,
    required this.theme,
    required this.onTap,
    required this.child,
    this.isActive = false,
    this.enabled = true,
  });

  final String tooltip;
  final ObsidianThemeData theme;
  final VoidCallback onTap;
  final Widget child;
  final bool isActive;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 600),
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          onTap: enabled ? onTap : null,
          child: SizedBox(
            width: 26,
            height: 26,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isActive ? theme.tagPillBackground : Colors.transparent,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _FindTextButton extends StatelessWidget {
  const _FindTextButton({
    super.key,
    required this.label,
    required this.theme,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final ObsidianThemeData theme;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.editorCanvas,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: theme.divider),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: enabled ? theme.bodyInk : theme.faintText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
