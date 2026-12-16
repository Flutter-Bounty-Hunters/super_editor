import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_workspace_controller.dart";
import "package:slack/features/composer/slack_message_composer.dart";
import "package:slack/features/workspace/slack_message_feed.dart";
import "package:slack/infrastructure/theme/slack_theme.dart";

/// Right-hand Thread Side Panel (`380 px` width) with root message, `N replies` divider,
/// replies list, embedded `SuperEditor` thread composer, and `Also send to #<channel>` checkbox (`S08`, `S09`).
class SlackThreadPanel extends StatefulWidget {
  const SlackThreadPanel({
    super.key,
    required this.controller,
  });

  final SlackWorkspaceController controller;

  @override
  State<SlackThreadPanel> createState() => _SlackThreadPanelState();
}

class _SlackThreadPanelState extends State<SlackThreadPanel> {
  final _scrollController = ScrollController();
  var _alsoSendToChannel = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SlackTheme.of(context);
    final rootMessage = widget.controller.activeThreadMessage;
    final channel = widget.controller.activeThreadChannel;
    if (rootMessage == null || channel == null) {
      return const SizedBox.shrink();
    }

    final replyCount = rootMessage.replies.length;
    final replyHeading = replyCount == 1 ? "1 reply" : "$replyCount replies";

    return Container(
      width: SlackLayout.threadPanelWidth,
      decoration: BoxDecoration(
        color: palette.threadPanelBg,
        border: Border(left: BorderSide(color: palette.panelDivider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Thread Panel Header (`49 px`, `S08`, `S09`)
          Container(
            height: SlackLayout.channelHeaderHeight,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: palette.panelDivider)),
            ),
            child: Row(
              children: [
                Text(
                  "Thread",
                  style: TextStyle(
                    fontFamily: SlackTypography.primaryFontFamily,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: palette.headerTitleInk,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "${channel.displayPrefix}${channel.name}",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: SlackTypography.primaryFontFamily,
                      fontSize: 13,
                      color: palette.secondaryMutedInk,
                    ),
                  ),
                ),
                Tooltip(
                  message: "Close thread",
                  child: IconButton(
                    onPressed: widget.controller.closeThread,
                    icon: Icon(Icons.close_rounded, size: 19, color: palette.secondaryMutedInk),
                  ),
                ),
              ],
            ),
          ),

          // Scrollable Thread Body + Embedded Composer
          Expanded(
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.only(top: 10, bottom: 20),
              children: [
                // Root message
                SlackMessageRow(
                  key: ValueKey("thread_root_${rootMessage.id}"),
                  controller: widget.controller,
                  message: rootMessage,
                  isInThreadPanel: true,
                  showThreadSummary: false,
                ),

                // `N replies` divider (`S08`)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      Text(
                        replyHeading,
                        style: TextStyle(
                          fontFamily: SlackTypography.primaryFontFamily,
                          fontSize: 12.5,
                          color: palette.secondaryMutedInk,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ColoredBox(
                          color: palette.panelDivider,
                          child: const SizedBox(height: 1),
                        ),
                      ),
                    ],
                  ),
                ),

                // Chronological replies
                for (final reply in rootMessage.replies)
                  SlackMessageRow(
                    key: ValueKey("thread_reply_${reply.id}"),
                    controller: widget.controller,
                    message: reply,
                    isInThreadPanel: true,
                    showThreadSummary: false,
                  ),
              ],
            ),
          ),

          // Docked Thread Reply Composer (`Reply...`) + `Also send to #<channel>` checkbox (`S09`)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: SlackMessageComposer(
              key: ValueKey("thread_composer_${rootMessage.id}"),
              controller: widget.controller,
              mode: SlackComposerMode.thread,
              placeholderText: "Reply...",
              initialShowToolbar: false,
              onSubmit: (doc, attachments) {
                widget.controller.sendThreadReply(
                  document: doc,
                  attachments: attachments,
                  alsoSendToChannel: _alsoSendToChannel,
                );
                setState(() => _alsoSendToChannel = false);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && _scrollController.hasClients) {
                    _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
                  }
                });
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: InkWell(
              onTap: () => setState(() => _alsoSendToChannel = !_alsoSendToChannel),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: Checkbox(
                        value: _alsoSendToChannel,
                        activeColor: palette.linkAndMentionBlue,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        onChanged: (v) => setState(() => _alsoSendToChannel = v ?? false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Also send to ${channel.displayPrefix}${channel.name}",
                        style: TextStyle(
                          fontFamily: SlackTypography.primaryFontFamily,
                          fontSize: 13,
                          color: palette.secondaryMutedInk,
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
