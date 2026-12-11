import "package:bear/infrastructure/theme/bear_theme.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// A single in-note search match range within a [TextNode].
@immutable
class BearFindMatch {
  const BearFindMatch({
    required this.nodeId,
    required this.start,
    required this.end,
  });

  final String nodeId;
  final int start;
  final int end;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BearFindMatch && nodeId == other.nodeId && start == other.start && end == other.end;

  @override
  int get hashCode => Object.hash(nodeId, start, end);
}

/// Finds all occurrences of [query] across all [TextNode]s in [document].
List<BearFindMatch> findBearDocumentMatches(
  Document document,
  String query, {
  bool caseSensitive = false,
}) {
  if (query.isEmpty) {
    return const [];
  }

  final needle = caseSensitive ? query : query.toLowerCase();
  final matches = <BearFindMatch>[];

  for (final node in document) {
    if (node is! TextNode || node.text.isEmpty) {
      continue;
    }
    final raw = node.text.toPlainText();
    final haystack = caseSensitive ? raw : raw.toLowerCase();
    var searchFrom = 0;
    while (searchFrom <= haystack.length - needle.length) {
      final idx = haystack.indexOf(needle, searchFrom);
      if (idx < 0) {
        break;
      }
      matches.add(BearFindMatch(nodeId: node.id, start: idx, end: idx + needle.length));
      searchFrom = idx + needle.length;
    }
  }

  return matches;
}

/// Bear 3.0.7 In-Note Find & Replace top bar (`⌘F` / `⌥⌘F`), matching `13_find_and_replace_bar.jpg`.
class BearFindReplaceBar extends StatelessWidget {
  const BearFindReplaceBar({
    super.key,
    required this.theme,
    required this.findController,
    required this.replaceController,
    required this.findFocusNode,
    required this.showReplace,
    required this.caseSensitive,
    required this.matchCount,
    required this.activeMatchIndex,
    required this.onQueryChanged,
    required this.onToggleShowReplace,
    required this.onToggleCaseSensitive,
    required this.onPreviousMatch,
    required this.onNextMatch,
    required this.onReplaceCurrent,
    required this.onReplaceAll,
    required this.onClose,
    this.topPadding = 52,
  });

  final BearThemeData theme;
  final TextEditingController findController;
  final TextEditingController replaceController;
  final FocusNode findFocusNode;
  final bool showReplace;
  final bool caseSensitive;
  final int matchCount;
  final int activeMatchIndex;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onToggleShowReplace;
  final VoidCallback onToggleCaseSensitive;
  final VoidCallback onPreviousMatch;
  final VoidCallback onNextMatch;
  final VoidCallback onReplaceCurrent;
  final VoidCallback onReplaceAll;
  final VoidCallback onClose;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final counterLabel = findController.text.isEmpty
        ? ""
        : matchCount == 0
            ? "0/0"
            : "${activeMatchIndex + 1}/$matchCount";

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): onClose,
        const SingleActivator(LogicalKeyboardKey.keyG, meta: true): onNextMatch,
        const SingleActivator(LogicalKeyboardKey.keyG, meta: true, shift: true): onPreviousMatch,
      },
      child: Container(
        key: const Key("bear_find_replace_bar"),
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(24, topPadding, 20, 12),
        decoration: BoxDecoration(
          color: theme.editorBackground,
          border: Border(bottom: BorderSide(color: theme.paneDivider)),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Row 1: Find input + counter + < > segmented nav + close ×
                  Row(
                    children: [
                      Expanded(
                        child: _FindFieldBox(
                          fieldKey: const Key("bear_find_input"),
                          controller: findController,
                          focusNode: findFocusNode,
                          hintText: "Find in note…",
                          theme: theme,
                          leading: GestureDetector(
                            key: const Key("bear_find_toggle_replace"),
                            onTap: onToggleShowReplace,
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: Tooltip(
                                message: showReplace ? "Hide Replace" : "Show Replace (⌥⌘F)",
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.search, size: 15, color: theme.secondaryText),
                                    Icon(
                                      showReplace ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                                      size: 13,
                                      color: theme.secondaryText,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (counterLabel.isNotEmpty) ...[
                                Text(
                                  counterLabel,
                                  key: const Key("bear_find_counter"),
                                  style: TextStyle(fontSize: 11.5, color: theme.mutedSyntaxText),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Tooltip(
                                message: "Match Case",
                                child: GestureDetector(
                                  key: const Key("bear_find_case_button"),
                                  onTap: onToggleCaseSensitive,
                                  child: MouseRegion(
                                    cursor: SystemMouseCursors.click,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: caseSensitive
                                            ? theme.accent.withValues(alpha: 0.16)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        "Aa",
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: caseSensitive ? theme.accent : theme.mutedSyntaxText,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (findController.text.isNotEmpty) ...[
                                const SizedBox(width: 4),
                                GestureDetector(
                                  key: const Key("bear_find_clear"),
                                  onTap: () {
                                    findController.clear();
                                    onQueryChanged("");
                                  },
                                  child: MouseRegion(
                                    cursor: SystemMouseCursors.click,
                                    child: Icon(Icons.cancel, size: 14, color: theme.mutedSyntaxText),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          onChanged: onQueryChanged,
                          onSubmitted: (_) => onNextMatch(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Segmented < | > pill buttons (matching 13_find_and_replace_bar.jpg)
                      Container(
                        height: 28,
                        decoration: BoxDecoration(
                          color: theme.formattingBarBackground,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _NavIconButton(
                              buttonKey: const Key("bear_find_prev"),
                              icon: Icons.chevron_left,
                              tooltip: "Previous Match (⇧⌘G)",
                              enabled: matchCount > 0,
                              theme: theme,
                              onTap: onPreviousMatch,
                            ),
                            Container(width: 1, height: 14, color: theme.paneDivider),
                            _NavIconButton(
                              buttonKey: const Key("bear_find_next"),
                              icon: Icons.chevron_right,
                              tooltip: "Next Match (⌘G)",
                              enabled: matchCount > 0,
                              theme: theme,
                              onTap: onNextMatch,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Tooltip(
                        message: "Close Find (Esc)",
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            key: const Key("bear_find_close"),
                            behavior: HitTestBehavior.opaque,
                            onTap: onClose,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(Icons.close, size: 17, color: theme.secondaryText),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Row 2: Replace input + Replace / All buttons (matching 13_find_and_replace_bar.jpg)
                  if (showReplace) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _FindFieldBox(
                            fieldKey: const Key("bear_replace_input"),
                            controller: replaceController,
                            hintText: "Replace with…",
                            theme: theme,
                            highlightBorder: true,
                            trailing: ValueListenableBuilder<TextEditingValue>(
                              valueListenable: replaceController,
                              builder: (context, value, _) {
                                if (value.text.isEmpty) {
                                  return const SizedBox.shrink();
                                }
                                return GestureDetector(
                                  key: const Key("bear_replace_clear"),
                                  onTap: replaceController.clear,
                                  child: MouseRegion(
                                    cursor: SystemMouseCursors.click,
                                    child: Icon(Icons.cancel, size: 14, color: theme.mutedSyntaxText),
                                  ),
                                );
                              },
                            ),
                            onSubmitted: (_) => onReplaceCurrent(),
                          ),
                        ),
                      const SizedBox(width: 8),
                      _SmallActionButton(
                        buttonKey: const Key("bear_replace_one"),
                        label: "Replace",
                        enabled: matchCount > 0,
                        theme: theme,
                        onTap: onReplaceCurrent,
                      ),
                      const SizedBox(width: 4),
                      _SmallActionButton(
                        buttonKey: const Key("bear_replace_all"),
                        label: "All",
                        enabled: matchCount > 0,
                        theme: theme,
                        onTap: onReplaceAll,
                      ),
                        const SizedBox(width: 34),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FindFieldBox extends StatelessWidget {
  const _FindFieldBox({
    required this.fieldKey,
    required this.controller,
    required this.hintText,
    required this.theme,
    this.focusNode,
    this.leading,
    this.trailing,
    this.highlightBorder = false,
    this.onChanged,
    this.onSubmitted,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hintText;
  final BearThemeData theme;
  final Widget? leading;
  final Widget? trailing;
  final bool highlightBorder;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 29,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: theme.codeBlockBackground.withValues(alpha: theme.isDark ? 0.9 : 0.65),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: highlightBorder ? theme.accent.withValues(alpha: 0.55) : theme.cardBorder,
          width: highlightBorder ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 6),
          ],
          Expanded(
            child: TextField(
              key: fieldKey,
              controller: controller,
              focusNode: focusNode,
              cursorColor: theme.accent,
              style: TextStyle(fontSize: 13, color: theme.bodyText),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: hintText,
                hintStyle: TextStyle(fontSize: 12.5, color: theme.mutedSyntaxText),
              ),
              onChanged: onChanged,
              onSubmitted: onSubmitted,
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 6),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class _NavIconButton extends StatelessWidget {
  const _NavIconButton({
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.theme,
    required this.onTap,
  });

  final Key buttonKey;
  final IconData icon;
  final String tooltip;
  final bool enabled;
  final BearThemeData theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          key: buttonKey,
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onTap : null,
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(
              icon,
              size: 16,
              color: enabled ? theme.bodyText : theme.mutedSyntaxText,
            ),
          ),
        ),
      ),
    );
  }
}

class _SmallActionButton extends StatelessWidget {
  const _SmallActionButton({
    required this.buttonKey,
    required this.label,
    required this.enabled,
    required this.theme,
    required this.onTap,
  });

  final Key buttonKey;
  final String label;
  final bool enabled;
  final BearThemeData theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        key: buttonKey,
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: theme.formattingBarBackground,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: enabled ? theme.bodyText : theme.mutedSyntaxText,
            ),
          ),
        ),
      ),
    );
  }
}
