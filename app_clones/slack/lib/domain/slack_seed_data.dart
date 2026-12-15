import "package:material_ui/material_ui.dart";
import "package:slack/domain/slack_models.dart";
import "package:slack/infrastructure/editor/document/slack_mrkdwn_serializer.dart";
import "package:super_editor/super_editor.dart";

/// Canonical Slack slash commands offered in the `/` popover (`ux_behaviors.md`).
const slackSlashCommands = <SlackSlashCommand>[
  SlackSlashCommand(
    name: "/shrug",
    hint: "[message]",
    description: r"Appends ¯\_(ツ)_/¯ to your message",
  ),
  SlackSlashCommand(
    name: "/topic",
    hint: "[text]",
    description: "Set the topic for the current channel",
  ),
  SlackSlashCommand(
    name: "/status",
    hint: "[text]",
    description: "Update your workspace status",
  ),
  SlackSlashCommand(
    name: "/dnd",
    hint: "[duration]",
    description: "Pause notifications (Do Not Disturb)",
  ),
  SlackSlashCommand(
    name: "/table",
    hint: "",
    description: "Insert a native message table",
  ),
  SlackSlashCommand(
    name: "/darkmode",
    hint: "",
    description: "Toggle Light Aubergine and Dark color mode",
  ),
  SlackSlashCommand(
    name: "/markup",
    hint: "",
    description: "Toggle Format messages with markup preference",
  ),
  SlackSlashCommand(
    name: "/collapse",
    hint: "",
    description: "Collapse all link previews in this channel",
  ),
  SlackSlashCommand(
    name: "/expand",
    hint: "",
    description: "Expand all link previews in this channel",
  ),
  SlackSlashCommand(
    name: "/remind",
    hint: "[me] [what] [when]",
    description: "Set a quick reminder",
  ),
];

/// Builds the realistic default `A1 Company` Slack Desktop workspace (`S01`–`S16`).
class SlackSeedWorkspace {
  factory SlackSeedWorkspace.create() {
    const matt = SlackUser(
      id: "u_matt",
      handle: "matt",
      displayName: "Matt Brewer",
      title: "Staff Product Engineer",
      avatarColor: Color(0xFF1D6FA5),
      initials: "MB",
      presence: SlackPresence.active,
      statusEmoji: "🚀",
      statusText: "Shipping v4.53",
    );
    const lisa = SlackUser(
      id: "u_lisa",
      handle: "lisa",
      displayName: "Lisa Amos",
      title: "VP of Product",
      avatarColor: Color(0xFFD97706),
      initials: "LA",
      presence: SlackPresence.active,
    );
    const elena = SlackUser(
      id: "u_elena",
      handle: "elena",
      displayName: "Elena Nowak",
      title: "Principal Designer",
      avatarColor: Color(0xFF9333EA),
      initials: "EN",
      presence: SlackPresence.active,
    );
    const paul = SlackUser(
      id: "u_paul",
      handle: "paul",
      displayName: "Paul Leung",
      title: "Engineering Manager",
      avatarColor: Color(0xFF059669),
      initials: "PL",
      presence: SlackPresence.active,
    );
    const olivia = SlackUser(
      id: "u_olivia",
      handle: "olivia",
      displayName: "Olivia Watkins",
      title: "Product Marketing",
      avatarColor: Color(0xFFE11D48),
      initials: "OW",
      presence: SlackPresence.away,
    );
    const sara = SlackUser(
      id: "u_sara",
      handle: "sara",
      displayName: "Sara Parras",
      title: "Staff Backend Engineer",
      avatarColor: Color(0xFF0284C7),
      initials: "SP",
      presence: SlackPresence.active,
    );
    const releaseBot = SlackUser(
      id: "u_releasebot",
      handle: "releasebot",
      displayName: "ReleaseBot",
      title: "Automated CI/CD Deployment Assistant",
      avatarColor: Color(0xFF6B21A8),
      initials: "RB",
      presence: SlackPresence.active,
      isApp: true,
    );

    final users = <SlackUser>[matt, lisa, elena, paul, olivia, sara, releaseBot];
    final usersByHandle = {for (final u in users) u.handle: u};

    const channels = <SlackChannel>[
      SlackChannel(
        id: "ch_project_a1",
        name: "project-a1company",
        kind: SlackChannelKind.publicChannel,
        section: "Active projects",
        topic: "Q4 launch coordination, release notes, and cross-functional trackers",
        memberIds: ["u_matt", "u_lisa", "u_elena", "u_paul", "u_olivia", "u_sara"],
        hasActiveHuddle: true,
        huddleParticipantIds: ["u_elena", "u_paul", "u_sara"],
      ),
      SlackChannel(
        id: "ch_engineering",
        name: "engineering",
        kind: SlackChannelKind.publicChannel,
        section: "Active projects",
        topic: "Architecture, PR reviews, and release cutovers",
        memberIds: ["u_matt", "u_paul", "u_sara", "u_releasebot"],
        unreadCount: 2,
      ),
      SlackChannel(
        id: "ch_design_systems",
        name: "design-systems",
        kind: SlackChannelKind.publicChannel,
        section: "Active projects",
        topic: "Tokens, typography, light/dark surfaces, and accessibility",
        memberIds: ["u_matt", "u_elena", "u_lisa"],
      ),
      SlackChannel(
        id: "ch_marketing",
        name: "marketing-campaign",
        kind: SlackChannelKind.publicChannel,
        section: "Active projects",
        topic: "Launch blog post, press kit, and customer showcase assets",
        memberIds: ["u_lisa", "u_olivia", "u_matt"],
        unreadCount: 1,
      ),
      SlackChannel(
        id: "ch_weekly",
        name: "weekly-status-updates",
        kind: SlackChannelKind.publicChannel,
        section: "Active projects",
        topic: "Friday async updates across product & engineering",
        memberIds: ["u_matt", "u_lisa", "u_elena", "u_paul", "u_olivia", "u_sara"],
      ),
      SlackChannel(
        id: "dm_lisa",
        name: "Lisa Amos",
        kind: SlackChannelKind.directMessage,
        section: "Direct messages",
        dmUserId: "u_lisa",
        memberIds: ["u_matt", "u_lisa"],
      ),
      SlackChannel(
        id: "dm_elena",
        name: "Elena Nowak",
        kind: SlackChannelKind.directMessage,
        section: "Direct messages",
        dmUserId: "u_elena",
        memberIds: ["u_matt", "u_elena"],
        unreadCount: 1,
      ),
      SlackChannel(
        id: "dm_paul",
        name: "Paul Leung",
        kind: SlackChannelKind.directMessage,
        section: "Direct messages",
        dmUserId: "u_paul",
        memberIds: ["u_matt", "u_paul"],
      ),
    ];

    final channelsByName = {
      for (final c in channels)
        if (c.kind != SlackChannelKind.directMessage) c.name: c,
    };

    MutableDocument doc(String mrkdwn) => parseSlackMrkdwn(
          mrkdwn,
          usersByHandle: usersByHandle,
          channelsByName: channelsByName,
          currentUserId: matt.id,
        );

    final now = DateTime.now();
    final todayBase = DateTime(now.year, now.month, now.day, 9, 45);
    final yesterday = todayBase.subtract(const Duration(days: 1));

    // Seed #project-a1company messages matching S01, S05, S06, S12, S13, S14
    final projectMessages = <SlackMessage>[
      SlackMessage(
        id: "m_p1",
        channelId: "ch_project_a1",
        authorId: lisa.id,
        sentAt: yesterday.add(const Duration(hours: 2)),
        document: doc(
          "Shout-out to @matt for taking the lead on this workstream! Check #engineering for the build status.",
        ),
        reactions: const [
          SlackReaction(emoji: "😎", shortcode: "sunglasses", userIds: ["u_lisa", "u_elena", "u_paul", "u_sara"]),
          SlackReaction(emoji: "💜", shortcode: "purple_heart", userIds: ["u_matt", "u_olivia"]),
        ],
      ),
      SlackMessage(
        id: "m_p2",
        channelId: "ch_project_a1",
        authorId: matt.id,
        sentAt: yesterday.add(const Duration(hours: 2, minutes: 14)),
        document: doc(
          "Excited to talk through this project soon! Feel free to add any questions in thread.",
        ),
        files: const [
          SlackFileAttachment(
            id: "f_canvas_1",
            title: "Launch tracker",
            subtitle: "Canvas • Updated 2 hours ago",
            kind: SlackFileKind.canvas,
            badgeColor: Color(0xFF1D9BD1),
          ),
        ],
        replies: [
          SlackMessage(
            id: "r_p2_1",
            channelId: "ch_project_a1",
            authorId: releaseBot.id,
            sentAt: yesterday.add(const Duration(hours: 2, minutes: 20)),
            document: doc("I can take the *changelog* and the `v4.53.0` tag."),
          ),
          SlackMessage(
            id: "r_p2_2",
            channelId: "ch_project_a1",
            authorId: lisa.id,
            sentAt: yesterday.add(const Duration(hours: 2, minutes: 31)),
            document: doc("Thanks. QA sign-off is due Friday, see [the QA board](https://slack.com/features)."),
          ),
          SlackMessage(
            id: "r_p2_3",
            channelId: "ch_project_a1",
            authorId: paul.id,
            sentAt: yesterday.add(const Duration(hours: 3, minutes: 4)),
            document: doc("Smoke tests:\n- login\n- billing\n- export"),
          ),
          SlackMessage(
            id: "r_p2_4",
            channelId: "ch_project_a1",
            authorId: sara.id,
            sentAt: yesterday.add(const Duration(hours: 3, minutes: 18)),
            document: doc("✅ billing passed on staging\n```bash\nnpm run release -- --tag v4.53.0\n```"),
          ),
          SlackMessage(
            id: "r_p2_5",
            channelId: "ch_project_a1",
            authorId: elena.id,
            sentAt: yesterday.add(const Duration(hours: 3, minutes: 42)),
            document: doc("Shipping at 3 pm. ~Thursday~ Friday it is! 🚀"),
          ),
        ],
      ),
      SlackMessage(
        id: "m_p3",
        channelId: "ch_project_a1",
        authorId: elena.id,
        sentAt: todayBase,
        document: doc(
          "## Launch Readiness Overview\n"
          "*Release 2.4* is _ready_ for ~Friday~ Thursday.\n"
          "- Read the [release notes](https://slack.com/features)\n"
          "- Run `make deploy` before tagging\n"
          "> Ship it only after QA signs off.\n"
          "Brand tokens verified: #4A154B #007A5A #1264A3",
        ),
        tables: const [
          SlackTableData(
            headers: ["Task", "Owner", "Hours"],
            rows: [
              ["Launch post", "Olivia", "6"],
              ["QA pass", "Sara", "12"],
              ["Design sign-off", "Elena", "4"],
            ],
          ),
        ],
        reactions: const [
          SlackReaction(emoji: "🚀", shortcode: "rocket", userIds: ["u_matt", "u_paul", "u_lisa"]),
          SlackReaction(emoji: "✅", shortcode: "white_check_mark", userIds: ["u_sara"]),
        ],
      ),
      SlackMessage(
        id: "m_p4",
        channelId: "ch_project_a1",
        authorId: sara.id,
        sentAt: todayBase.add(const Duration(minutes: 22)),
        document: doc("Does this release script look right before we push tags?"),
        snippets: const [
          SlackCodeSnippet(
            title: "verify_release.py",
            language: "Python",
            code: "# Verify release artifacts before tagging\n"
                "def verify_build(tag: str) -> bool:\n"
                "    print(f'Verified {tag} checksums!')\n"
                "    return True",
          ),
        ],
      ),
    ];

    // Seed #engineering messages
    final engineeringMessages = <SlackMessage>[
      SlackMessage(
        id: "m_e1",
        channelId: "ch_engineering",
        authorId: olivia.id,
        sentAt: todayBase.subtract(const Duration(hours: 1)),
        document: doc("Updated platform reference doc: https://slack.com/features"),
        unfurls: const [
          SlackLinkUnfurl(
            url: "https://slack.com/features",
            siteName: "Slack",
            title: "Features",
            description:
                "Slack is where work flows. It's where the people you need, the information you share, and the tools you use come together to get things done.",
            accentColor: Color(0xFF4A154B),
            sizeLabel: "98 kB",
          ),
        ],
      ),
      SlackMessage(
        id: "m_e2",
        channelId: "ch_engineering",
        authorId: releaseBot.id,
        sentAt: todayBase.add(const Duration(minutes: 10)),
        document: doc(
          "### Release 4.53 Checklist 📋\n"
          "- [x] Run unit & widget test suite\n"
          "- [x] Verify macOS universal binary notarization\n"
          "- [ ] Publish changelog to #project-a1company\n"
          "---\n"
          "```bash\ngit tag v4.53.304\ngit push --tags\n```",
        ),
        accentBarColor: const Color(0xFF2EB886),
        reactions: const [
          SlackReaction(emoji: "👍", shortcode: "thumbsup", userIds: ["u_matt", "u_paul"]),
        ],
      ),
    ];

    // Seed #design-systems messages
    final designMessages = <SlackMessage>[
      SlackMessage(
        id: "m_d1",
        channelId: "ch_design_systems",
        authorId: elena.id,
        sentAt: todayBase.subtract(const Duration(minutes: 30)),
        document: doc(
          "# Aubergine & Surface Tokens\n"
          "Updated our core palette swatches for Light & Dark modes:\n"
          "- Primary Frame: #4A154B\n"
          "- Channel Sidebar: #522854\n"
          "- Action Green: #007A5A\n"
          "- Link Blue: #1264A3\n"
          "- Inline Code Crimson: #C01343",
        ),
        audioClip: const SlackAudioClip(
          durationLabel: "1:21",
          transcript:
              "Hey team — quick walkthrough of the Aubergine light and dark contrast ratios. Inline code pills now use a crisp 1px border so they stay readable in both themes.",
          waveformBars: [0.3, 0.7, 0.5, 0.9, 0.6, 0.4, 0.8, 1.0, 0.5, 0.3, 0.7, 0.85, 0.45, 0.6, 0.9, 0.5, 0.35, 0.75, 0.6, 0.4, 0.55, 0.3],
        ),
      ),
    ];

    // Seed #marketing-campaign
    final marketingMessages = <SlackMessage>[
      SlackMessage(
        id: "m_m1",
        channelId: "ch_marketing",
        authorId: olivia.id,
        sentAt: todayBase.subtract(const Duration(minutes: 15)),
        document: doc(
          "Hi @channel — attached is the final *Q4 Launch Press Kit* for review before 4 PM.",
        ),
        files: const [
          SlackFileAttachment(
            id: "f_pdf_1",
            title: "Q4_Launch_Press_Kit.pdf",
            subtitle: "PDF • 2.4 MB",
            kind: SlackFileKind.pdf,
            badgeColor: Color(0xFFE01E5A),
          ),
        ],
      ),
    ];

    // Seed #weekly-status-updates
    final weeklyMessages = <SlackMessage>[
      SlackMessage(
        id: "m_w1",
        channelId: "ch_weekly",
        authorId: paul.id,
        sentAt: yesterday.add(const Duration(hours: 6)),
        document: doc(
          "1. Completed rich-text composer migration\n"
          "2. Verified keyboard shortcut parity across macOS\n"
          "3. Zero regressions in message feed scrolling",
        ),
      ),
    ];

    // Seed DMs
    final dmLisaMessages = <SlackMessage>[
      SlackMessage(
        id: "m_dl1",
        channelId: "dm_lisa",
        authorId: lisa.id,
        sentAt: todayBase.subtract(const Duration(minutes: 40)),
        document: doc("Hey Matt! Great progress on the desktop shell. Ready for the 2pm demo?"),
      ),
    ];
    final dmElenaMessages = <SlackMessage>[
      SlackMessage(
        id: "m_de1",
        channelId: "dm_elena",
        authorId: elena.id,
        sentAt: todayBase.subtract(const Duration(minutes: 12)),
        document: doc("Sent over the final hover bar spacing tokens in #design-systems! 🎨"),
      ),
    ];
    final dmPaulMessages = <SlackMessage>[
      SlackMessage(
        id: "m_dp1",
        channelId: "dm_paul",
        authorId: paul.id,
        sentAt: yesterday.add(const Duration(hours: 4)),
        document: doc("Let me know when you cut the `v4.53.304` branch."),
      ),
    ];

    final messagesByChannel = <String, List<SlackMessage>>{
      "ch_project_a1": projectMessages,
      "ch_engineering": engineeringMessages,
      "ch_design_systems": designMessages,
      "ch_marketing": marketingMessages,
      "ch_weekly": weeklyMessages,
      "dm_lisa": dmLisaMessages,
      "dm_elena": dmElenaMessages,
      "dm_paul": dmPaulMessages,
    };

    final scheduled = <SlackScheduledMessage>[
      SlackScheduledMessage(
        id: "sched_1",
        channelId: "ch_weekly",
        scheduledFor: todayBase.add(const Duration(days: 1)),
        scheduledLabel: "Tomorrow at 9:00 AM",
        document: doc("Friday update: *Slack Desktop 4.53* composer & thread workflows shipped! 🎉"),
        plainPreview: "Friday update: Slack Desktop 4.53 composer & thread workflows shipped! 🎉",
      ),
    ];

    return SlackSeedWorkspace._(
      workspaceName: "A1 Company",
      currentUser: matt,
      users: users,
      channels: channels,
      messagesByChannel: messagesByChannel,
      scheduledMessages: scheduled,
    );
  }

  const SlackSeedWorkspace._({
    required this.workspaceName,
    required this.currentUser,
    required this.users,
    required this.channels,
    required this.messagesByChannel,
    required this.scheduledMessages,
  });

  final String workspaceName;
  final SlackUser currentUser;
  final List<SlackUser> users;
  final List<SlackChannel> channels;
  final Map<String, List<SlackMessage>> messagesByChannel;
  final List<SlackScheduledMessage> scheduledMessages;
}
