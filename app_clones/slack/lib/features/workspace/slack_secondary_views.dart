import "package:intl/intl.dart";
import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/domain/slack_workspace_controller.dart";
import "package:slack/features/workspace/slack_message_feed.dart";
import "package:slack/infrastructure/editor/document/slack_mrkdwn_serializer.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";

/// Secondary Slack workspace views (`Threads`, `Drafts & sent`, `Activity`, `Later`, `Huddles`).
class SlackSecondaryView extends StatefulWidget {
  const SlackSecondaryView({
    super.key,
    required this.controller,
  });

  final SlackWorkspaceController controller;

  @override
  State<SlackSecondaryView> createState() => _SlackSecondaryViewState();
}

class _SlackSecondaryViewState extends State<SlackSecondaryView> {
  var _draftTabIndex = 0; // 0: Drafts, 1: Scheduled, 2: Sent

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final ctrl = widget.controller;

    if (ctrl.navSection == SlackNavSection.activity) {
      return _buildActivityView(palette, ctrl);
    }
    if (ctrl.navSection == SlackNavSection.later) {
      return _buildSavedLaterView(palette, ctrl);
    }
    if (ctrl.homeSubView == SlackHomeSubView.threads) {
      return _buildThreadsView(palette, ctrl);
    }
    if (ctrl.homeSubView == SlackHomeSubView.draftsAndSent) {
      return _buildDraftsAndSentView(palette, ctrl);
    }
    return _buildHuddlesView(palette, ctrl);
  }

  Widget _buildHeader(SlackPalette palette, String title, {String? subtitle}) {
    return Container(
      height: SlackLayout.channelHeaderHeight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: palette.mainCanvasBg,
        border: Border(bottom: BorderSide(color: palette.panelDivider)),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: SlackTypography.primaryFontFamily,
              fontSize: SlackTypography.channelHeaderTitleSize,
              fontWeight: FontWeight.w900,
              color: palette.headerTitleInk,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(width: 10),
            Text(
              subtitle,
              style: TextStyle(
                fontFamily: SlackTypography.primaryFontFamily,
                fontSize: 13,
                color: palette.secondaryMutedInk,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildThreadsView(SlackPalette palette, SlackWorkspaceController ctrl) {
    final threads = ctrl.allThreadedMessages;
    return ColoredBox(
      color: palette.mainCanvasBg,
      child: Column(
        children: [
          _buildHeader(palette, "Threads", subtitle: "${threads.length} active"),
          Expanded(
            child: threads.isEmpty
                ? Center(
                    child: Text(
                      "No active threads yet.",
                      style: TextStyle(color: palette.secondaryMutedInk, fontSize: 15),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: threads.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final msg = threads[index];
                      final ch = ctrl.channelById(msg.channelId);
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          color: palette.mainCanvasBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: palette.panelDivider),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                              child: Row(
                                children: [
                                  Text(
                                    "#${ch?.name ?? "channel"}",
                                    style: TextStyle(
                                      fontFamily: SlackTypography.primaryFontFamily,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: palette.headerTitleInk,
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton(
                                    onPressed: () {
                                      ctrl
                                        ..selectChannel(msg.channelId)
                                        ..openThread(msg.channelId, msg.id);
                                    },
                                    child: Text(
                                      "Open thread",
                                      style: TextStyle(
                                        color: palette.linkAndMentionBlue,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SlackMessageRow(
                              controller: ctrl,
                              message: msg,
                              showThreadSummary: true,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDraftsAndSentView(SlackPalette palette, SlackWorkspaceController ctrl) {
    final drafts = ctrl.draftsByChannel.values.toList(growable: false);
    final scheduled = ctrl.scheduledMessages;
    final sent = ctrl.recentSentByCurrentUser;

    return ColoredBox(
      color: palette.mainCanvasBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(palette, "Drafts & sent"),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: palette.panelDivider)),
            ),
            child: Row(
              children: [
                _tabButton("Drafts (${drafts.length})", 0, palette),
                const SizedBox(width: 16),
                _tabButton("Scheduled (${scheduled.length})", 1, palette),
                const SizedBox(width: 16),
                _tabButton("Sent (${sent.length})", 2, palette),
              ],
            ),
          ),
          Expanded(
            child: switch (_draftTabIndex) {
              0 => _buildDraftsList(palette, ctrl, drafts),
              1 => _buildScheduledList(palette, ctrl, scheduled),
              _ => _buildSentList(palette, ctrl, sent),
            },
          ),
        ],
      ),
    );
  }

  Widget _tabButton(String label, int index, SlackPalette palette) {
    final active = _draftTabIndex == index;
    return InkWell(
      onTap: () => setState(() => _draftTabIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? palette.sendButtonActiveBg : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: SlackTypography.primaryFontFamily,
            fontSize: 14,
            fontWeight: active ? FontWeight.w900 : FontWeight.w500,
            color: active ? palette.headerTitleInk : palette.secondaryMutedInk,
          ),
        ),
      ),
    );
  }

  Widget _buildDraftsList(
    SlackPalette palette,
    SlackWorkspaceController ctrl,
    List<SlackDraft> drafts,
  ) {
    if (drafts.isEmpty) {
      return Center(
        child: Text(
          "No unsent drafts. Start typing in any channel to save a draft automatically.",
          style: TextStyle(color: palette.secondaryMutedInk, fontSize: 14.5),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: drafts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final d = drafts[index];
        final ch = ctrl.channelById(d.channelId);
        return InkWell(
          onTap: () => ctrl.selectChannel(d.channelId),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: palette.panelDivider),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${ch?.displayPrefix ?? "#"}${ch?.name ?? d.channelId}",
                        style: TextStyle(
                          fontFamily: SlackTypography.primaryFontFamily,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: palette.headerTitleInk,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        d.plainPreview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, color: palette.primaryInk),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: "Delete draft",
                  onPressed: () => ctrl.deleteDraft(d.channelId),
                  icon: Icon(Icons.delete_outline_rounded, color: palette.destructiveRed, size: 19),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildScheduledList(
    SlackPalette palette,
    SlackWorkspaceController ctrl,
    List<SlackScheduledMessage> scheduled,
  ) {
    if (scheduled.isEmpty) {
      return Center(
        child: Text(
          "No scheduled messages.",
          style: TextStyle(color: palette.secondaryMutedInk, fontSize: 14.5),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: scheduled.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final s = scheduled[index];
        final ch = ctrl.channelById(s.channelId);
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: palette.panelDivider),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          "${ch?.displayPrefix ?? "#"}${ch?.name ?? s.channelId}",
                          style: TextStyle(
                            fontFamily: SlackTypography.primaryFontFamily,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            color: palette.headerTitleInk,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "Will send ${s.scheduledLabel}",
                          style: TextStyle(
                            fontSize: 12.5,
                            color: palette.sendButtonActiveBg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.plainPreview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, color: palette.primaryInk),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                onPressed: () => ctrl.sendScheduledNow(s.id),
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.primaryInk,
                  side: BorderSide(color: palette.composerBorder),
                ),
                child: const Text("Send now"),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: "Delete scheduled message",
                onPressed: () => ctrl.deleteScheduledMessage(s.id),
                icon: Icon(Icons.delete_outline_rounded, color: palette.destructiveRed, size: 19),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSentList(
    SlackPalette palette,
    SlackWorkspaceController ctrl,
    List<SlackMessage> sent,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: sent.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final m = sent[index];
        final ch = ctrl.channelById(m.channelId);
        return InkWell(
          onTap: () => ctrl.selectChannel(m.channelId),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: palette.panelDivider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      "${ch?.displayPrefix ?? "#"}${ch?.name ?? m.channelId}",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: palette.headerTitleInk,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      DateFormat("MMM d, h:mm a").format(m.sentAt),
                      style: TextStyle(fontSize: 12, color: palette.tertiaryMutedInk),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  slackDocumentToPlainText(m.document),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: palette.primaryInk),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActivityView(SlackPalette palette, SlackWorkspaceController ctrl) {
    final unreadChannels = ctrl.channels.where((c) => c.unreadCount > 0).toList(growable: false);
    return ColoredBox(
      color: palette.mainCanvasBg,
      child: Column(
        children: [
          _buildHeader(palette, "Activity"),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (unreadChannels.isEmpty)
                  Text(
                    "You’re all caught up! Mentions and thread replies will show up here.",
                    style: TextStyle(color: palette.secondaryMutedInk, fontSize: 14.5),
                  ),
                for (final ch in unreadChannels)
                  ListTile(
                    leading: Icon(Icons.mark_chat_unread_outlined, color: palette.linkAndMentionBlue),
                    title: Text(
                      "${ch.displayPrefix}${ch.name}",
                      style: TextStyle(fontWeight: FontWeight.w700, color: palette.headerTitleInk),
                    ),
                    subtitle: Text(
                      "${ch.unreadCount} unread message(s)",
                      style: TextStyle(color: palette.secondaryMutedInk),
                    ),
                    onTap: () => ctrl.selectChannel(ch.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavedLaterView(SlackPalette palette, SlackWorkspaceController ctrl) {
    final saved = ctrl.allSavedMessages;
    return ColoredBox(
      color: palette.mainCanvasBg,
      child: Column(
        children: [
          _buildHeader(palette, "Later", subtitle: "${saved.length} saved"),
          Expanded(
            child: saved.isEmpty
                ? Center(
                    child: Text(
                      "Save any message from its hover bar (🔖) to track it here.",
                      style: TextStyle(color: palette.secondaryMutedInk, fontSize: 14.5),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    itemCount: saved.length,
                    itemBuilder: (context, index) => SlackMessageRow(
                      controller: ctrl,
                      message: saved[index],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHuddlesView(SlackPalette palette, SlackWorkspaceController ctrl) {
    final activeHuddles = ctrl.channels.where((c) => c.hasActiveHuddle).toList(growable: false);
    return ColoredBox(
      color: palette.mainCanvasBg,
      child: Column(
        children: [
          _buildHeader(palette, "Huddles"),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                for (final ch in activeHuddles)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: palette.huddleBannerBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: palette.huddleLiveBadgeBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.headphones_rounded, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "#${ch.name} — Live Huddle",
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  color: palette.headerTitleInk,
                                ),
                              ),
                              Text(
                                "${ch.huddleParticipantIds.length} teammates in huddle",
                                style: TextStyle(color: palette.secondaryMutedInk, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        FilledButton(
                          onPressed: () => ctrl.selectChannel(ch.id),
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.sendButtonActiveBg,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text("Open channel"),
                        ),
                      ],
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
