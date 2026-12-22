import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:material_ui/material_ui.dart";

/// Floating top-right Overview card (`248 px`, `#131317`) matching `S02`.
class AntigravityOverviewPanel extends StatefulWidget {
  const AntigravityOverviewPanel({
    super.key,
    required this.controller,
  });

  final AntigravityWorkspaceController controller;

  @override
  State<AntigravityOverviewPanel> createState() => _AntigravityOverviewPanelState();
}

class _AntigravityOverviewPanelState extends State<AntigravityOverviewPanel> {
  static const _allSections = [
    "Subagents",
    "Background Tasks",
    "Goals",
    "Documents",
    "Artifacts",
    "Links",
    "Pull Requests",
  ];

  var _showCustomizeMenu = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final conv = c.activeConversation;
    final project = c.activeProject;
    final visible = c.visibleOverviewSections;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          key: const Key("antigravity_overview_panel"),
          width: AntigravityLayout.overviewPanelWidth,
          constraints: const BoxConstraints(maxHeight: 540),
          decoration: BoxDecoration(
            color: AntigravityColors.elevatedCard,
            borderRadius: BorderRadius.circular(AntigravityLayout.cardRadius),
            border: Border.all(color: const Color(0xFF24242C)),
            boxShadow: const [
              BoxShadow(
                color: Color(0xAA000000),
                blurRadius: 28,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header: `Overview` + `⋮` (`S02`)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 11, 8, 6),
                child: Row(
                  children: [
                    const Text(
                      "Overview",
                      style: TextStyle(
                        color: AntigravityColors.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    Tooltip(
                      message: "Customize sections",
                      child: InkWell(
                        key: const Key("antigravity_overview_customize_btn"),
                        borderRadius: BorderRadius.circular(5),
                        onTap: () => setState(() => _showCustomizeMenu = !_showCustomizeMenu),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.more_vert_rounded, size: 15, color: AntigravityColors.textMuted),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(8, 2, 8, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Primary workspace quick actions (`S02`): Review, Files, Terminal, Plugins ›
                      _OverviewActionRow(
                        key: const Key("antigravity_overview_review_btn"),
                        icon: Icons.difference_outlined,
                        label: "Review",
                        onTap: c.openReviewTab,
                      ),
                      _OverviewActionRow(
                        key: const Key("antigravity_overview_files_btn"),
                        icon: Icons.description_outlined,
                        label: "Files",
                        onTap: () {
                          final firstFile = project.files.where((f) => !f.isFolder).firstOrNull;
                          if (firstFile != null) {
                            c.openFileTab(firstFile.path);
                          }
                        },
                      ),
                      _OverviewActionRow(
                        key: const Key("antigravity_overview_terminal_btn"),
                        icon: Icons.terminal_rounded,
                        label: "Terminal",
                        onTap: c.openTerminalTab,
                      ),
                      _OverviewActionRow(
                        key: const Key("antigravity_overview_plugins_btn"),
                        icon: Icons.extension_outlined,
                        label: "Plugins",
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          size: 15,
                          color: AntigravityColors.textMuted,
                        ),
                        onTap: () => c.showTransientStatus("All 4 MCP plugins connected"),
                      ),
                      if (visible.contains("Artifacts") ||
                          visible.contains("Documents") ||
                          visible.contains("Links") ||
                          visible.contains("Pull Requests"))
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                          child: Divider(height: 1, color: AntigravityColors.dividerSubtle),
                        ),
                      // Artifacts section (`S02`): `Artifacts [2]` + Walkthrough / Implementation Plan
                      if (visible.contains("Artifacts")) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                          child: Row(
                            children: [
                              const Text(
                                "Artifacts",
                                style: TextStyle(
                                  color: AntigravityColors.textMuted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E1E24),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  "${conv.artifacts.length}",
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
                        if (conv.artifacts.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            child: Text(
                              "No artifacts yet",
                              style: TextStyle(color: AntigravityColors.textMuted, fontSize: 12),
                            ),
                          )
                        else
                          for (final artifact in conv.artifacts)
                            _OverviewActionRow(
                              key: Key("antigravity_overview_artifact_${artifact.id}"),
                              icon: artifact.kind == ArtifactKind.walkthrough
                                  ? Icons.menu_book_outlined
                                  : Icons.description_outlined,
                              label: artifact.title,
                              onTap: () => c.openArtifactTab(artifact.id),
                            ),
                      ],
                      if (visible.contains("Documents")) ...[
                        if (visible.contains("Artifacts"))
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                            child: Divider(height: 1, color: AntigravityColors.dividerSubtle),
                          ),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(6, 0, 6, 6),
                          child: Text(
                            "Documents",
                            style: TextStyle(
                              color: AntigravityColors.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        for (final docFile in project.files.where((f) => !f.isFolder).take(2))
                          _OverviewActionRow(
                            key: Key("antigravity_overview_doc_${docFile.name}"),
                            icon: Icons.article_outlined,
                            label: docFile.name,
                            onTap: () => c.openFileTab(docFile.path),
                          ),
                      ],
                      if (visible.contains("Links")) ...[
                        if (visible.contains("Artifacts") || visible.contains("Documents"))
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                            child: Divider(height: 1, color: AntigravityColors.dividerSubtle),
                          ),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(6, 0, 6, 6),
                          child: Text(
                            "Links",
                            style: TextStyle(
                              color: AntigravityColors.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        _OverviewActionRow(
                          key: const Key("antigravity_overview_link_browser"),
                          icon: Icons.public_rounded,
                          label: "antigravity.google",
                          onTap: c.openBrowserTab,
                        ),
                      ],
                      if (visible.contains("Pull Requests")) ...[
                        if (visible.contains("Artifacts") ||
                            visible.contains("Documents") ||
                            visible.contains("Links"))
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                            child: Divider(height: 1, color: AntigravityColors.dividerSubtle),
                          ),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(6, 0, 6, 6),
                          child: Text(
                            "Pull Requests",
                            style: TextStyle(
                              color: AntigravityColors.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        _OverviewActionRow(
                          key: const Key("antigravity_overview_pr_btn"),
                          icon: Icons.merge_type_rounded,
                          label: "#42 GET /v1/bookmarks/:id",
                          onTap: c.openReviewTab,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_showCustomizeMenu)
          Positioned(
            top: 38,
            right: 8,
            child: Container(
              key: const Key("antigravity_overview_customize_menu"),
              width: 210,
              decoration: BoxDecoration(
                color: AntigravityColors.elevatedCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AntigravityColors.hairlineBorder),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xAA000000),
                    blurRadius: 20,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 2, 12, 6),
                    child: Text(
                      "Visible Sections",
                      style: TextStyle(
                        color: AntigravityColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  for (final section in _allSections)
                    InkWell(
                      key: Key("antigravity_overview_section_toggle_$section"),
                      onTap: () => c.toggleOverviewSection(section),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                section,
                                style: const TextStyle(color: AntigravityColors.textBody, fontSize: 12.5),
                              ),
                            ),
                            if (visible.contains(section))
                              const Icon(Icons.check_rounded, size: 14, color: AntigravityColors.primaryBlue),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _OverviewActionRow extends StatelessWidget {
  const _OverviewActionRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(7),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Row(
          children: [
            Icon(icon, size: 15, color: AntigravityColors.textSecondary),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AntigravityColors.textBody,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
