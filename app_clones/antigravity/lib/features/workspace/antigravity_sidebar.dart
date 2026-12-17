import "package:antigravity/domain/antigravity_models.dart";
import "package:antigravity/domain/antigravity_workspace_controller.dart";
import "package:antigravity/infrastructure/theme/antigravity_theme.dart";
import "package:material_ui/material_ui.dart";

/// Borderless collapsible `257 px` Left Project Sidebar (`#111114`) matching `S01` and Step 2 wireframe:
/// - Uniform `240 px` rows (`left: 8, right: 9`) with consistent `x = 38 px` label column
/// - Flush top `+ New Conversation` (`32 px`) & bottom `⚙ Settings` (`32 px`) pills aligned with workspace card
/// - `Automations` & `Customizations` (`32 px` hit targets)
/// - `Projects` section header with `22×22` filter & new-folder icon buttons
/// - Folder rows (`30 px`) and 2-line conversation cards (`47 px`) with uniform title, trailing metadata/status, and repo slots.
class AntigravitySidebar extends StatelessWidget {
  const AntigravitySidebar({
    super.key,
    required this.controller,
  });

  final AntigravityWorkspaceController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AntigravityLayout.leftSidebarWidth,
      color: AntigravityColors.sidebarAndTitlebar,
      padding: const EdgeInsets.only(left: 8, right: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // `+ New Conversation` outlined button (`y=40..72`, `240x32`, `r=8`)
          InkWell(
            key: const Key("antigravity_sidebar_new_chat"),
            borderRadius: BorderRadius.circular(8),
            onTap: controller.createNewConversation,
            child: Container(
              height: 32,
              padding: const EdgeInsets.only(left: 8, right: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1C1F),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF27272B)),
              ),
              child: const Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: Center(
                      child: Icon(Icons.add_rounded, size: 15, color: Color(0xFFD6D7DF)),
                    ),
                  ),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      "New Conversation",
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFFF2F2F7),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          // `Automations` (`y=78..110`, `240x32`)
          _SidebarNavRow(
            icon: Icons.schedule_outlined,
            label: "Automations",
            onTap: () => controller.showTransientStatus("Automations — No scheduled runs yet"),
          ),
          const SizedBox(height: 5),
          // `Customizations` (`y=115..147`, `240x32`)
          _SidebarNavRow(
            icon: Icons.inventory_2_outlined,
            label: "Customizations",
            onTap: () => controller.openCommandPalette(CommandPaletteCategory.commands),
          ),
          const SizedBox(height: 27),
          // `Projects` section header (`y=174..196`, `h=22`) with two `22x22` icon buttons
          SizedBox(
            height: 22,
            child: Padding(
              padding: const EdgeInsets.only(left: 8, right: 5),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      "Projects",
                      style: TextStyle(
                        color: Color(0xFF8F8F95),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Tooltip(
                    message: "Filter conversations",
                    child: InkWell(
                      borderRadius: BorderRadius.circular(5),
                      onTap: () => controller.openCommandPalette(CommandPaletteCategory.conversations),
                      child: const SizedBox(
                        width: 22,
                        height: 22,
                        child: Center(
                          child: Icon(Icons.filter_list_rounded, size: 14, color: Color(0xFF8F8F95)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Tooltip(
                    message: "Open project (⌘⇧K)",
                    child: InkWell(
                      borderRadius: BorderRadius.circular(5),
                      onTap: () => controller.openCommandPalette(CommandPaletteCategory.projects),
                      child: const SizedBox(
                        width: 22,
                        height: 22,
                        child: Center(
                          child: Icon(
                            Icons.create_new_folder_outlined,
                            size: 14,
                            color: Color(0xFF8F8F95),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          // Scrollable Projects & Conversations tree (`y=202..`)
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (final project in controller.projects)
                  _ProjectSection(
                    project: project,
                    conversations: controller.conversationsForProject(project.id),
                    activeConversationId: controller.activeConversationId,
                    onToggleExpand: () => controller.toggleProjectExpanded(project.id),
                    onNewConversation: () => controller.createNewConversation(projectId: project.id),
                    onSelectConversation: controller.selectConversation,
                    onTogglePin: controller.togglePinConversation,
                    onArchive: controller.archiveConversation,
                    onOpenSplit: (convId) =>
                        controller.openSplitView(horizontal: true, conversationId: convId),
                  ),
              ],
            ),
          ),
          // Bottom pinned `⚙ Settings` pill (`y=1040..1072`, `240x32`, `bottom: 8`, flush with workspace card)
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: InkWell(
              key: const Key("antigravity_sidebar_settings"),
              borderRadius: BorderRadius.circular(8),
              onTap: () => controller.openCommandPalette(CommandPaletteCategory.commands),
              child: Container(
                height: 32,
                padding: const EdgeInsets.only(left: 8, right: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1C1F),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF232328)),
                ),
                child: const Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: Center(
                        child: Icon(Icons.settings_outlined, size: 15, color: Color(0xFFC8C9D2)),
                      ),
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        "Settings",
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFFE5E6EE),
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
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

class _SidebarNavRow extends StatefulWidget {
  const _SidebarNavRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  State<_SidebarNavRow> createState() => _SidebarNavRowState();
}

class _SidebarNavRowState extends State<_SidebarNavRow> {
  var _isHovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: widget.onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.only(left: 8, right: 8),
          decoration: BoxDecoration(
            color: _isHovering ? AntigravityColors.sidebarHoverRow : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: Center(
                  child: Icon(widget.icon, size: 15, color: const Color(0xFF9A9BA4)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  widget.label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFC8C9D2),
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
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

class _ProjectSection extends StatefulWidget {
  const _ProjectSection({
    required this.project,
    required this.conversations,
    required this.activeConversationId,
    required this.onToggleExpand,
    required this.onNewConversation,
    required this.onSelectConversation,
    required this.onTogglePin,
    required this.onArchive,
    required this.onOpenSplit,
  });

  final AntigravityProject project;
  final List<AntigravityConversation> conversations;
  final String activeConversationId;
  final VoidCallback onToggleExpand;
  final VoidCallback onNewConversation;
  final ValueChanged<String> onSelectConversation;
  final ValueChanged<String> onTogglePin;
  final ValueChanged<String> onArchive;
  final ValueChanged<String> onOpenSplit;

  @override
  State<_ProjectSection> createState() => _ProjectSectionState();
}

class _ProjectSectionState extends State<_ProjectSection> {
  var _isHoveringHeader = false;

  @override
  Widget build(BuildContext context) {
    final sortedConversations = List<AntigravityConversation>.from(widget.conversations)
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) {
          return a.isPinned ? -1 : 1;
        }
        return 0;
      });

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MouseRegion(
            onEnter: (_) => setState(() => _isHoveringHeader = true),
            onExit: (_) => setState(() => _isHoveringHeader = false),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: widget.onToggleExpand,
              child: Container(
                height: 30,
                padding: const EdgeInsets.only(left: 8, right: 8),
                decoration: BoxDecoration(
                  color: _isHoveringHeader ? AntigravityColors.sidebarHoverRow : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: Center(
                        child: Icon(
                          Icons.folder_outlined,
                          size: 14.5,
                          color: Color(0xFF8E8F98),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        widget.project.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFC8C9D2),
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                    if (_isHoveringHeader)
                      Tooltip(
                        message: "New conversation in ${widget.project.name}",
                        child: InkWell(
                          borderRadius: BorderRadius.circular(4),
                          onTap: widget.onNewConversation,
                          child: const SizedBox(
                            width: 20,
                            height: 20,
                            child: Center(
                              child: Icon(
                                Icons.add_rounded,
                                size: 14,
                                color: AntigravityColors.textSecondary,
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
          if (widget.project.isExpanded) ...[
            const SizedBox(height: 3),
            for (final conv in sortedConversations)
              _ConversationRow(
                conversation: conv,
                projectName: widget.project.name,
                isActive: conv.id == widget.activeConversationId,
                onTap: () => widget.onSelectConversation(conv.id),
                onTogglePin: () => widget.onTogglePin(conv.id),
                onArchive: () => widget.onArchive(conv.id),
                onOpenSplit: () => widget.onOpenSplit(conv.id),
              ),
          ],
        ],
      ),
    );
  }
}

class _ConversationRow extends StatefulWidget {
  const _ConversationRow({
    required this.conversation,
    required this.projectName,
    required this.isActive,
    required this.onTap,
    required this.onTogglePin,
    required this.onArchive,
    required this.onOpenSplit,
  });

  final AntigravityConversation conversation;
  final String projectName;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;
  final VoidCallback onArchive;
  final VoidCallback onOpenSplit;

  @override
  State<_ConversationRow> createState() => _ConversationRowState();
}

class _ConversationRowState extends State<_ConversationRow> {
  var _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isActive
        ? AntigravityColors.sidebarActiveRow
        : _isHovering
            ? AntigravityColors.sidebarHoverRow
            : Colors.transparent;
    final subtitleLabel = widget.conversation.branchName == "main"
        ? widget.projectName
        : widget.conversation.branchName;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovering = true),
        onExit: (_) => setState(() => _isHovering = false),
        child: InkWell(
          key: Key("antigravity_sidebar_conv_${widget.conversation.id}"),
          borderRadius: BorderRadius.circular(8),
          onTap: widget.onTap,
          child: Container(
            height: 47,
            padding: const EdgeInsets.fromLTRB(30, 5, 4, 5),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: 20,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.conversation.title,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: widget.isActive
                                ? AntigravityColors.textPrimary
                                : const Color(0xFFD6D7DF),
                            fontSize: 13,
                            fontWeight: widget.isActive ? FontWeight.w500 : FontWeight.w400,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      if (_isHovering)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Tooltip(
                              message: "Split Right",
                              child: InkWell(
                                borderRadius: BorderRadius.circular(4),
                                onTap: widget.onOpenSplit,
                                child: const Padding(
                                  padding: EdgeInsets.all(2),
                                  child: Icon(
                                    Icons.splitscreen_outlined,
                                    size: 13,
                                    color: AntigravityColors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Tooltip(
                              message: widget.conversation.isPinned ? "Unpin" : "Pin",
                              child: InkWell(
                                borderRadius: BorderRadius.circular(4),
                                onTap: widget.onTogglePin,
                                child: const Padding(
                                  padding: EdgeInsets.all(2),
                                  child: Icon(
                                    Icons.push_pin_outlined,
                                    size: 13,
                                    color: AntigravityColors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 24, minHeight: 20, maxHeight: 20),
                          child: Center(
                            widthFactor: 1.0,
                            child: widget.conversation.hasUnread
                                ? Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF2F70E0).withValues(alpha: 0.22),
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF2F70E0),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  )
                                : Text(
                                    widget.conversation.updatedAgo,
                                    style: const TextStyle(
                                      color: Color(0xFF8A8B92),
                                      fontSize: 11.5,
                                    ),
                                  ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 1),
                SizedBox(
                  height: 16,
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: Center(
                          child: Icon(
                            Icons.alt_route_rounded,
                            size: 11.5,
                            color: Color(0xFF7B7C86),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          subtitleLabel,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF8A8B92),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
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
