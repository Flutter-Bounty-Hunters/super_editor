import "dart:async";

import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/domain/slack_workspace_controller.dart";
import "package:slack/infrastructure/overlays/slack_modals.dart";
import "package:slack/infrastructure/theme/slack_avatar.dart";
import "package:slack/infrastructure/theme/slack_icons.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";

/// Left `70 px` Primary Navigation Rail (`#4A154B` light / `#19121B` dark — `S01`, `S02`).
class SlackPrimaryNavRail extends StatelessWidget {
  const SlackPrimaryNavRail({
    super.key,
    required this.controller,
    required this.onOpenQuickSwitcher,
    required this.onOpenPreferences,
    required this.onOpenShortcuts,
  });

  final SlackWorkspaceController controller;
  final VoidCallback onOpenQuickSwitcher;
  final VoidCallback onOpenPreferences;
  final VoidCallback onOpenShortcuts;

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final unreadCount = controller.totalUnreadCount;
    final currentUser = controller.currentUser;

    return ColoredBox(
      color: palette.primaryNavRailBg,
      child: SizedBox(
        width: SlackLayout.primaryNavRailWidth,
        child: Column(
          children: [
            const SizedBox(height: 6),
            // Workspace Switcher emblem (`S01`)
            Tooltip(
              message: controller.workspaceName,
              child: InkWell(
                onTap: () => controller.selectHomeSubView(SlackHomeSubView.channel),
                borderRadius: BorderRadius.circular(8),
                child: SlackIcons.workspaceEmblem(
                  label: _workspaceInitials(controller.workspaceName),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Home
            _NavRailButton(
              icon: Icons.home_rounded,
              label: "Home",
              isActive: controller.navSection == SlackNavSection.home,
              palette: palette,
              onTap: () => controller.selectNavSection(SlackNavSection.home),
            ),
            const SizedBox(height: 12),

            // DMs
            _NavRailButton(
              icon: Icons.forum_outlined,
              label: "DMs",
              isActive: controller.navSection == SlackNavSection.dms,
              palette: palette,
              onTap: () => controller.selectNavSection(SlackNavSection.dms),
            ),
            const SizedBox(height: 12),

            // Activity
            _NavRailButton(
              icon: Icons.notifications_none_rounded,
              label: "Activity",
              isActive: controller.navSection == SlackNavSection.activity,
              badgeCount: unreadCount,
              palette: palette,
              onTap: () => controller.selectNavSection(SlackNavSection.activity),
            ),
            const SizedBox(height: 12),

            // Later / Saved (More)
            _NavRailButton(
              icon: Icons.bookmark_border_rounded,
              label: "Later",
              isActive: controller.navSection == SlackNavSection.later,
              palette: palette,
              onTap: () => controller.selectNavSection(SlackNavSection.later),
            ),

            const Spacer(),

            // Circular Create (`+`) button (`S01`, `S02`)
            PopupMenuButton<String>(
              tooltip: "Create new",
              color: palette.popoverBg,
              offset: const Offset(56, -110),
              onSelected: (choice) {
                if (choice == "message") {
                  onOpenQuickSwitcher();
                } else if (choice == "channel") {
                  unawaited(showSlackCreateChannelDialog(context, controller));
                } else if (choice == "preferences") {
                  onOpenPreferences();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: "message",
                  child: Row(
                    children: [
                      Icon(Icons.edit_note_rounded, size: 18, color: palette.secondaryMutedInk),
                      const SizedBox(width: 10),
                      Text("Message (⌘K)", style: TextStyle(color: palette.primaryInk)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: "channel",
                  child: Row(
                    children: [
                      Icon(Icons.tag_rounded, size: 18, color: palette.secondaryMutedInk),
                      const SizedBox(width: 10),
                      Text("Channel", style: TextStyle(color: palette.primaryInk)),
                    ],
                  ),
                ),
                const PopupMenuDivider(height: 8),
                PopupMenuItem(
                  value: "preferences",
                  child: Row(
                    children: [
                      Icon(Icons.tune_rounded, size: 18, color: palette.secondaryMutedInk),
                      const SizedBox(width: 10),
                      Text("Preferences", style: TextStyle(color: palette.primaryInk)),
                    ],
                  ),
                ),
              ],
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.add_rounded, size: 22, color: Colors.white),
              ),
            ),

            const SizedBox(height: 14),

            // Current User Profile Avatar with green active dot -> Authentic Slack Profile Menu (`S01`)
            PopupMenuButton<String>(
              tooltip: "${currentUser.displayName} — Profile & Preferences",
              color: palette.popoverBg,
              offset: const Offset(56, -180),
              onSelected: (choice) {
                switch (choice) {
                  case "preferences":
                    onOpenPreferences();
                  case "toggle_theme":
                    controller.toggleColorMode();
                  case "toggle_presence":
                    final next = currentUser.presence == SlackPresence.active
                        ? SlackPresence.away
                        : SlackPresence.active;
                    controller.updateCurrentUserStatus(presence: next);
                  case "shortcuts":
                    onOpenShortcuts();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem<String>(
                  enabled: false,
                  child: Row(
                    children: [
                      SlackAvatar(user: currentUser, size: 32, borderRadius: 6),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              currentUser.displayName,
                              style: TextStyle(
                                fontFamily: SlackTypography.primaryFontFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: palette.headerTitleInk,
                              ),
                            ),
                            Text(
                              currentUser.presence == SlackPresence.active ? "Active" : "Away",
                              style: TextStyle(fontSize: 12, color: palette.secondaryMutedInk),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(height: 8),
                PopupMenuItem(
                  value: "toggle_presence",
                  child: Text(
                    currentUser.presence == SlackPresence.active
                        ? "Set yourself as away"
                        : "Set yourself as active",
                    style: TextStyle(color: palette.primaryInk),
                  ),
                ),
                PopupMenuItem(
                  value: "preferences",
                  child: Text("Preferences", style: TextStyle(color: palette.primaryInk)),
                ),
                PopupMenuItem(
                  value: "toggle_theme",
                  child: Text(
                    controller.colorMode == SlackColorMode.light
                        ? "Switch to Dark Mode"
                        : "Switch to Light Mode",
                    style: TextStyle(color: palette.primaryInk),
                  ),
                ),
                PopupMenuItem(
                  value: "shortcuts",
                  child: Text("Keyboard shortcuts (⌘/)", style: TextStyle(color: palette.primaryInk)),
                ),
              ],
              child: SlackAvatar(
                user: currentUser,
                size: 36,
                borderRadius: 8,
                showPresence: true,
                presenceRingColor: palette.primaryNavRailBg,
              ),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _NavRailButton extends StatelessWidget {
  const _NavRailButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.palette,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final SlackPalette palette;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 56,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isActive ? palette.primaryNavActiveTile : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    icon,
                    size: 21,
                    color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.78),
                  ),
                ),
                if (badgeCount > 0)
                  Positioned(
                    right: -4,
                    top: -3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0A4F5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        "$badgeCount",
                        style: const TextStyle(
                          fontFamily: SlackTypography.primaryFontFamily,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF4A154B),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// `240 px` Channel & Direct Messages Sidebar (`#522854`, top-left `8 px` rounded corner — `S01`).
class SlackChannelSidebar extends StatefulWidget {
  const SlackChannelSidebar({
    super.key,
    required this.controller,
    required this.onOpenQuickSwitcher,
    required this.onOpenPreferences,
  });

  final SlackWorkspaceController controller;
  final VoidCallback onOpenQuickSwitcher;
  final VoidCallback onOpenPreferences;

  @override
  State<SlackChannelSidebar> createState() => _SlackChannelSidebarState();
}

class _SlackChannelSidebarState extends State<SlackChannelSidebar> {
  var _channelsExpanded = true;
  var _dmsExpanded = true;

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final ctrl = widget.controller;
    final channels = ctrl.publicAndPrivateChannels;
    final dms = ctrl.directMessageChannels;
    final draftCount = ctrl.draftsByChannel.length + ctrl.scheduledMessages.length;

    return Container(
      width: SlackLayout.channelSidebarWidth,
      decoration: BoxDecoration(
        color: palette.channelSidebarBg,
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Workspace Header (`49 px` — `A1 Company ⌄`, Filter, New Message `✎`, `S01`)
          Container(
            height: SlackLayout.channelHeaderHeight,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: palette.sidebarDivider)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: widget.onOpenPreferences,
                    borderRadius: BorderRadius.circular(6),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            ctrl.workspaceName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: SlackTypography.primaryFontFamily,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: palette.sidebarDefaultInk,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: palette.sidebarDefaultInk,
                        ),
                      ],
                    ),
                  ),
                ),
                Tooltip(
                  message: "Quick Switcher (⌘K)",
                  child: IconButton(
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                    onPressed: widget.onOpenQuickSwitcher,
                    icon: Icon(
                      Icons.edit_square,
                      size: 17,
                      color: palette.sidebarDefaultInk,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Scrollable sidebar rows
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              children: [
                // Quick-Access Rows (`Threads`, `Huddles`, `Drafts & sent` — `S01`)
                _SidebarItemRow(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: "Threads",
                  isSelected: ctrl.navSection == SlackNavSection.home &&
                      ctrl.homeSubView == SlackHomeSubView.threads,
                  palette: palette,
                  onTap: () => ctrl.selectHomeSubView(SlackHomeSubView.threads),
                ),
                _SidebarItemRow(
                  icon: Icons.headphones_outlined,
                  label: "Huddles",
                  isSelected: ctrl.navSection == SlackNavSection.home &&
                      ctrl.homeSubView == SlackHomeSubView.huddles,
                  isBold: true,
                  palette: palette,
                  onTap: () => ctrl.selectHomeSubView(SlackHomeSubView.huddles),
                ),
                _SidebarItemRow(
                  icon: Icons.send_outlined,
                  label: "Drafts & sent",
                  isSelected: ctrl.navSection == SlackNavSection.home &&
                      ctrl.homeSubView == SlackHomeSubView.draftsAndSent,
                  trailingCount: draftCount,
                  palette: palette,
                  onTap: () => ctrl.selectHomeSubView(SlackHomeSubView.draftsAndSent),
                ),

                const SizedBox(height: 14),

                // Collapsible Channels (`🚀 Active projects` — `S01`)
                _SidebarSectionHeader(
                  title: "🚀  Active projects",
                  isExpanded: _channelsExpanded,
                  palette: palette,
                  onToggle: () => setState(() => _channelsExpanded = !_channelsExpanded),
                  onAdd: () => showSlackCreateChannelDialog(context, ctrl),
                ),
                if (_channelsExpanded)
                  for (final ch in channels)
                    _SidebarChannelRow(
                      channel: ch,
                      isSelected: ctrl.homeSubView == SlackHomeSubView.channel &&
                          ctrl.navSection == SlackNavSection.home &&
                          ctrl.activeChannelId == ch.id,
                      palette: palette,
                      onTap: () => ctrl.selectChannel(ch.id),
                    ),

                const SizedBox(height: 14),

                // Collapsible Direct Messages (`S01`)
                _SidebarSectionHeader(
                  title: "Direct messages",
                  isExpanded: _dmsExpanded,
                  palette: palette,
                  onToggle: () => setState(() => _dmsExpanded = !_dmsExpanded),
                ),
                if (_dmsExpanded)
                  for (final dm in dms)
                    _SidebarDmRow(
                      channel: dm,
                      user: dm.dmUserId != null ? ctrl.userById(dm.dmUserId!) : null,
                      isSelected: ctrl.homeSubView == SlackHomeSubView.channel &&
                          ctrl.activeChannelId == dm.id,
                      palette: palette,
                      onTap: () => ctrl.selectChannel(dm.id),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarSectionHeader extends StatelessWidget {
  const _SidebarSectionHeader({
    required this.title,
    required this.isExpanded,
    required this.palette,
    required this.onToggle,
    this.onAdd,
  });

  final String title;
  final bool isExpanded;
  final SlackPalette palette;
  final VoidCallback onToggle;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 2, 4, 4),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onToggle,
              borderRadius: BorderRadius.circular(4),
              child: Row(
                children: [
                  Icon(
                    isExpanded ? Icons.arrow_drop_down_rounded : Icons.arrow_right_rounded,
                    size: 18,
                    color: palette.sidebarMutedInk,
                  ),
                  const SizedBox(width: 2),
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: SlackTypography.primaryFontFamily,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: palette.sidebarDefaultInk,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (onAdd != null)
            Tooltip(
              message: "Create channel",
              child: InkWell(
                onTap: onAdd,
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(Icons.add_rounded, size: 16, color: palette.sidebarMutedInk),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SidebarItemRow extends StatelessWidget {
  const _SidebarItemRow({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.palette,
    required this.onTap,
    this.isBold = false,
    this.trailingCount = 0,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final SlackPalette palette;
  final VoidCallback onTap;
  final bool isBold;
  final int trailingCount;

  @override
  Widget build(BuildContext context) {
    final fg = isSelected
        ? palette.sidebarSelectedChannelInk
        : (isBold ? palette.sidebarDefaultInk : palette.sidebarMutedInk);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected ? palette.sidebarSelectedChannelPill : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: SlackTypography.sidebarItemSize,
                  fontWeight: (isSelected || isBold) ? FontWeight.w700 : FontWeight.w400,
                  color: fg,
                ),
              ),
            ),
            if (trailingCount > 0)
              Text(
                "$trailingCount",
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SidebarChannelRow extends StatelessWidget {
  const _SidebarChannelRow({
    required this.channel,
    required this.isSelected,
    required this.palette,
    required this.onTap,
  });

  final SlackChannel channel;
  final bool isSelected;
  final SlackPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isUnread = channel.unreadCount > 0;
    final fg = isSelected
        ? palette.sidebarSelectedChannelInk
        : (isUnread ? palette.sidebarDefaultInk : palette.sidebarMutedInk);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected ? palette.sidebarSelectedChannelPill : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            Text(
              "#",
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 16,
                fontWeight: (isSelected || isUnread) ? FontWeight.w900 : FontWeight.w400,
                color: fg,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                channel.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: SlackTypography.sidebarItemSize,
                  fontWeight: (isSelected || isUnread) ? FontWeight.w700 : FontWeight.w400,
                  color: fg,
                ),
              ),
            ),
            if (channel.hasActiveHuddle)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF6B1FA2) : Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.headphones_rounded, size: 11, color: Colors.white),
                    const SizedBox(width: 2),
                    Text(
                      "${channel.huddleParticipantIds.length}",
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              )
            else if (isUnread)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFFCD2553),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "${channel.unreadCount}",
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SidebarDmRow extends StatelessWidget {
  const _SidebarDmRow({
    required this.channel,
    required this.user,
    required this.isSelected,
    required this.palette,
    required this.onTap,
  });

  final SlackChannel channel;
  final SlackUser? user;
  final bool isSelected;
  final SlackPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isUnread = channel.unreadCount > 0;
    final fg = isSelected
        ? palette.sidebarSelectedChannelInk
        : (isUnread ? palette.sidebarDefaultInk : palette.sidebarMutedInk);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected ? palette.sidebarSelectedChannelPill : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            if (user != null)
              SlackAvatar(
                user: user!,
                size: 20,
                borderRadius: 4,
                showPresence: true,
                presenceRingColor:
                    isSelected ? palette.sidebarSelectedChannelPill : palette.channelSidebarBg,
              ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                channel.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: SlackTypography.primaryFontFamily,
                  fontSize: SlackTypography.sidebarItemSize,
                  fontWeight: (isSelected || isUnread) ? FontWeight.w700 : FontWeight.w400,
                  color: fg,
                ),
              ),
            ),
            if (isUnread)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFFCD2553),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "${channel.unreadCount}",
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _workspaceInitials(String workspaceName) {
  final parts = workspaceName.trim().split(RegExp(r"\s+")).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) {
    return "WS";
  }
  if (parts.first.length == 2 && RegExp(r"^[A-Za-z0-9]{2}$").hasMatch(parts.first)) {
    return parts.first.toUpperCase();
  }
  if (parts.length >= 2) {
    return "${parts[0][0]}${parts[1][0]}".toUpperCase();
  }
  return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
}
