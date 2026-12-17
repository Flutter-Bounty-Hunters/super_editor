import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:material_ui/material_ui.dart";

/// Floating in-pane Find bar (`⌘F`) with `Aa` (Match Case), `ab` (Whole Word), `.*` (Regex),
/// match counter (`N of M`), and Prev/Next steppers (`docs: find-in-pane`).
class AntigravityFindBar extends StatefulWidget {
  const AntigravityFindBar({
    super.key,
    required this.controller,
    required this.totalMatches,
  });

  final AntigravityWorkspaceController controller;
  final int totalMatches;

  @override
  State<AntigravityFindBar> createState() => _AntigravityFindBarState();
}

class _AntigravityFindBarState extends State<AntigravityFindBar> {
  late final TextEditingController _textController;
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.controller.findQuery);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final hasQuery = c.findQuery.isNotEmpty;
    final countText = !hasQuery
        ? ""
        : widget.totalMatches == 0
            ? "No results"
            : "${c.activeFindMatchIndex + 1} of ${widget.totalMatches}";

    return Container(
      width: 390,
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AntigravityColors.elevatedCard,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AntigravityColors.hairlineBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x88000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 15, color: AntigravityColors.textMuted),
          const SizedBox(width: 7),
          Expanded(
            child: TextField(
              key: const Key("antigravity_find_bar_input"),
              controller: _textController,
              focusNode: _focusNode,
              onChanged: c.updateFindQuery,
              onSubmitted: (_) => c.stepFindMatch(next: true, totalMatches: widget.totalMatches),
              style: const TextStyle(color: AntigravityColors.textPrimary, fontSize: 13),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: "Find",
                hintStyle: TextStyle(color: AntigravityColors.textMuted, fontSize: 13),
              ),
            ),
          ),
          if (countText.isNotEmpty) ...[
            Text(
              countText,
              style: const TextStyle(
                color: AntigravityColors.textMuted,
                fontSize: 11.5,
              ),
            ),
            const SizedBox(width: 6),
          ],
          _FindToggleChip(
            label: "Aa",
            tooltip: "Match Case",
            isActive: c.findMatchCase,
            onTap: c.toggleFindMatchCase,
          ),
          const SizedBox(width: 2),
          _FindToggleChip(
            label: "ab",
            tooltip: "Whole Word",
            isActive: c.findWholeWord,
            onTap: c.toggleFindWholeWord,
          ),
          const SizedBox(width: 2),
          _FindToggleChip(
            label: ".*",
            tooltip: "Regular Expression",
            isActive: c.findUseRegex,
            onTap: c.toggleFindUseRegex,
          ),
          const SizedBox(width: 4),
          InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: () => c.stepFindMatch(next: false, totalMatches: widget.totalMatches),
            child: const Padding(
              padding: EdgeInsets.all(3),
              child: Icon(Icons.keyboard_arrow_up_rounded, size: 16, color: AntigravityColors.textSecondary),
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: () => c.stepFindMatch(next: true, totalMatches: widget.totalMatches),
            child: const Padding(
              padding: EdgeInsets.all(3),
              child: Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: AntigravityColors.textSecondary),
            ),
          ),
          InkWell(
            key: const Key("antigravity_find_bar_close"),
            borderRadius: BorderRadius.circular(4),
            onTap: c.closeFindBar,
            child: const Padding(
              padding: EdgeInsets.all(3),
              child: Icon(Icons.close_rounded, size: 15, color: AntigravityColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _FindToggleChip extends StatelessWidget {
  const _FindToggleChip({
    required this.label,
    required this.tooltip,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final String tooltip;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(5),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: isActive ? AntigravityColors.selectionHighlightBg : Colors.transparent,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: isActive ? AntigravityColors.primaryBlue : Colors.transparent,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isActive ? AntigravityColors.textPrimary : AntigravityColors.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              fontFamily: AntigravityTypography.monoFamily,
            ),
          ),
        ),
      ),
    );
  }
}
