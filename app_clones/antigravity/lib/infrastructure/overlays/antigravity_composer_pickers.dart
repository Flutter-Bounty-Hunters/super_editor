import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/infrastructure/theme/antigravity_icons.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:material_ui/material_ui.dart";

/// Model + Reasoning Effort selector popover anchored above the composer (`S01`, `S05`, `S09`).
class AntigravityModelPickerPopover extends StatelessWidget {
  const AntigravityModelPickerPopover({
    super.key,
    required this.selectedModel,
    required this.reasoningEffort,
    required this.onSelectModel,
    required this.onSelectEffort,
  });

  final AntigravityModel selectedModel;
  final ReasoningEffort reasoningEffort;
  final ValueChanged<AntigravityModel> onSelectModel;
  final ValueChanged<ReasoningEffort> onSelectEffort;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 310,
      decoration: BoxDecoration(
        color: AntigravityColors.elevatedCard,
        borderRadius: BorderRadius.circular(AntigravityLayout.popoverRadius),
        border: Border.all(color: AntigravityColors.hairlineBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 2, 12, 6),
            child: Text(
              "Model",
              style: TextStyle(
                color: AntigravityColors.textMuted,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          for (final model in AntigravityModel.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              child: InkWell(
                borderRadius: BorderRadius.circular(7),
                onTap: () => onSelectModel(model),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: model == selectedModel ? AntigravityColors.popoverHoverRow : Colors.transparent,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              model.displayName,
                              style: const TextStyle(
                                color: AntigravityColors.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              model.description,
                              style: const TextStyle(
                                color: AntigravityColors.textMuted,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (model == selectedModel)
                        const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: AntigravityColors.textPrimary,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Divider(height: 1, color: AntigravityColors.dividerSubtle),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 2, 12, 6),
            child: Text(
              "Reasoning Effort",
              style: TextStyle(
                color: AntigravityColors.textMuted,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            child: Row(
              children: [
                for (final effort in ReasoningEffort.values)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(7),
                        onTap: () => onSelectEffort(effort),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: effort == reasoningEffort
                                ? AntigravityColors.popoverHoverRow
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: effort == reasoningEffort
                                  ? AntigravityColors.hairlineBorder
                                  : Colors.transparent,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              effort.label,
                              style: TextStyle(
                                color: effort == reasoningEffort
                                    ? AntigravityColors.textPrimary
                                    : AntigravityColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Permission preset picker popover (`S08`): Request Review / Default / Auto / Turbo.
class AntigravityPermissionsPopover extends StatelessWidget {
  const AntigravityPermissionsPopover({
    super.key,
    required this.selectedPreset,
    required this.onSelectPreset,
  });

  final PermissionPreset selectedPreset;
  final ValueChanged<PermissionPreset> onSelectPreset;

  IconData _iconFor(PermissionPreset preset) => switch (preset) {
        PermissionPreset.requestReview => Icons.visibility_outlined,
        PermissionPreset.defaultMode => Icons.shield_outlined,
        PermissionPreset.auto => Icons.auto_awesome_outlined,
        PermissionPreset.turbo => Icons.bolt_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: AntigravityColors.elevatedCard,
        borderRadius: BorderRadius.circular(AntigravityLayout.popoverRadius),
        border: Border.all(color: AntigravityColors.hairlineBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final preset in PermissionPreset.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => onSelectPreset(preset),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: preset == selectedPreset ? AntigravityColors.popoverHoverRow : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(
                          _iconFor(preset),
                          size: 16,
                          color: preset == selectedPreset
                              ? AntigravityColors.textPrimary
                              : AntigravityColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              preset.label,
                              style: const TextStyle(
                                color: AntigravityColors.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              preset.description,
                              style: const TextStyle(
                                color: AntigravityColors.textMuted,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (preset == selectedPreset)
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: AntigravityColors.textPrimary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// `+` Add Context popover above the composer toolbar (`S05`).
class AntigravityAddContextPopover extends StatelessWidget {
  const AntigravityAddContextPopover({
    super.key,
    required this.onInsertMention,
    required this.onInsertSlash,
    required this.onAttachFile,
  });

  final VoidCallback onInsertMention;
  final VoidCallback onInsertSlash;
  final ValueChanged<String> onAttachFile;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      decoration: BoxDecoration(
        color: AntigravityColors.elevatedCard,
        borderRadius: BorderRadius.circular(AntigravityLayout.popoverRadius),
        border: Border.all(color: AntigravityColors.hairlineBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ContextActionRow(
            icon: Icons.alternate_email_rounded,
            label: "Mention File or Rule",
            shortcut: "@",
            onTap: onInsertMention,
          ),
          _ContextActionRow(
            icon: Icons.bolt_outlined,
            label: "Run Slash Command",
            shortcut: "/",
            onTap: onInsertSlash,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Divider(height: 1, color: AntigravityColors.dividerSubtle),
          ),
          _ContextActionRow(
            icon: Icons.image_outlined,
            label: "Attach Screenshot",
            shortcut: "⌘V",
            onTap: () => onAttachFile("screenshot_api_trace.png"),
          ),
        ],
      ),
    );
  }
}

class _ContextActionRow extends StatelessWidget {
  const _ContextActionRow({
    required this.icon,
    required this.label,
    required this.shortcut,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String shortcut;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      child: InkWell(
        borderRadius: BorderRadius.circular(7),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            children: [
              Icon(icon, size: 15, color: AntigravityColors.textSecondary),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AntigravityColors.textBody,
                    fontSize: 12.5,
                  ),
                ),
              ),
              ShortcutKeyHint(
                shortcut,
                fontSize: 11.5,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hover/tap summary card for docked `N Comments` chip (`S11`).
class AntigravityPendingCommentsPopover extends StatelessWidget {
  const AntigravityPendingCommentsPopover({
    super.key,
    required this.comments,
    required this.onOpenTarget,
    required this.onDeleteComment,
  });

  final List<InlineReviewComment> comments;
  final ValueChanged<InlineReviewComment> onOpenTarget;
  final ValueChanged<String> onDeleteComment;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 340,
      constraints: const BoxConstraints(maxHeight: 260),
      decoration: BoxDecoration(
        color: AntigravityColors.elevatedCard,
        borderRadius: BorderRadius.circular(AntigravityLayout.popoverRadius),
        border: Border.all(color: AntigravityColors.hairlineBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: comments.length,
        separatorBuilder: (_, _) => const Divider(height: 1, color: AntigravityColors.dividerSubtle),
        itemBuilder: (context, index) {
          final comment = comments[index];
          return InkWell(
            onTap: () => onOpenTarget(comment),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 13,
                      color: AntigravityColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              comment.targetTitle,
                              style: const TextStyle(
                                color: AntigravityColors.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              comment.lineLabel,
                              style: const TextStyle(
                                color: AntigravityColors.textMuted,
                                fontSize: 11,
                                fontFamily: AntigravityTypography.monoFamily,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          comment.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AntigravityColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(4),
                    onTap: () => onDeleteComment(comment.id),
                    child: const Padding(
                      padding: EdgeInsets.all(2),
                      child: Icon(Icons.close_rounded, size: 14, color: AntigravityColors.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
