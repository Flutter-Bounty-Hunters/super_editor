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
      key: const Key("antigravity_model_popover"),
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
      child: SingleChildScrollView(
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
                key: Key("antigravity_model_item_${model.name}"),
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
                        key: Key("antigravity_effort_${effort.name}"),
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
        PermissionPreset.defaultMode => Icons.lock_outline_rounded,
        PermissionPreset.auto => Icons.shield_outlined,
        PermissionPreset.turbo => Icons.gpp_maybe_outlined,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key("antigravity_permissions_popover"),
      width: 304,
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
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final preset in PermissionPreset.values)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                child: InkWell(
                  key: Key("antigravity_permission_item_${preset.name}"),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onSelectPreset(preset),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: preset == selectedPreset ? AntigravityColors.popoverHoverRow : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          _iconFor(preset),
                          size: 16,
                          color: preset == selectedPreset
                              ? AntigravityColors.textPrimary
                              : AntigravityColors.textSecondary,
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
                        if (preset == selectedPreset) ...[
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.check_rounded,
                            size: 15,
                            color: AntigravityColors.textPrimary,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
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
    final grouped = <String, List<InlineReviewComment>>{};
    for (final comment in comments) {
      grouped.putIfAbsent(comment.targetTitle, () => <InlineReviewComment>[]).add(comment);
    }

    return Container(
      key: const Key("antigravity_pending_comments_popover"),
      width: 320,
      constraints: const BoxConstraints(maxHeight: 260),
      decoration: BoxDecoration(
        color: AntigravityColors.elevatedCard,
        borderRadius: BorderRadius.circular(AntigravityLayout.popoverRadius),
        border: Border.all(color: AntigravityColors.hairlineBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0xAA000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final entry in grouped.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    size: 13.5,
                    color: AntigravityColors.textSecondary,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      entry.key,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AntigravityColors.textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF23232A),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      "${entry.value.length}",
                      style: const TextStyle(
                        color: AntigravityColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            for (final comment in entry.value)
              InkWell(
                onTap: () => onOpenTarget(comment),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              comment.lineLabel,
                              style: const TextStyle(
                                color: AntigravityColors.textMuted,
                                fontSize: 11,
                                fontFamily: AntigravityTypography.monoFamily,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              comment.body,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AntigravityColors.textBody,
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        borderRadius: BorderRadius.circular(4),
                        onTap: () => onDeleteComment(comment.id),
                        child: const Padding(
                          padding: EdgeInsets.all(2),
                          child: Icon(Icons.close_rounded, size: 13.5, color: AntigravityColors.textMuted),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
