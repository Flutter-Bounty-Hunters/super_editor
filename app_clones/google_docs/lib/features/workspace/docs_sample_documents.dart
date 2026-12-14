import "package:example_docs/features/workspace/docs_models.dart";
import "package:example_docs/infrastructure/editor/document/docs_attributions.dart";
import "package:example_docs/infrastructure/editor/document/docs_nodes.dart";
import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

/// Helper to create an [AttributedText] containing a single atomic Smart Chip placeholder.
AttributedText chipText(DocsSmartChipPlaceholder chip) {
  return AttributedText("", null, {0: chip});
}

/// Builds the rich default sample document tab tree matching Google Docs M3 (`S01`, `S03`, `S05`, `S09`, `S11`).
({
  String documentTitle,
  List<({String id, String title, String emoji, String? parentId, String? coverVariant, String coverTitle, MutableDocument document})> tabs,
  List<DocsCommentThread> comments,
  List<DocsSuggestionItem> suggestions,
}) createSampleGoogleDocsWorkspace() {
  const overviewTabId = "tab_overview";
  const timelineTabId = "tab_timeline";
  const requirementsTabId = "tab_requirements";
  const researchTabId = "tab_research";
  const quantTabId = "tab_quant";

  const comment1Id = "comment_1";
  const comment2Id = "comment_2";
  const suggestion1Id = "suggestion_1";

  const overviewTitleNodeId = "node_title";
  const overviewIntroNodeId = "node_intro";
  const overviewBullet2Id = "node_bullet_2";

  // Paragraph with a commented span ("identify key risks or milestones")
  const introPlain =
      "Project Beta aligns our desktop document experience around Material Design 3 surfaces, real-time Smart Chips, and seamless multi-tab workflows. In the following phases we will identify key risks or milestones and share progress directly inline.";
  final introSpans = AttributedSpans();
  final c1Start = introPlain.indexOf("identify key risks or milestones");
  introSpans.addAttribution(
    newAttribution: const DocsCommentAttribution(comment1Id),
    start: c1Start,
    end: c1Start + "identify key risks or milestones".length - 1,
  );

  // Bullet with a live Suggesting mode green insertion + green strikethrough deletion (`S05`)
  const bullet2Plain =
      "Enhanced improved collaboration: Facilitate seamless document sharing, comments, and inline suggestions across teams.";
  final bullet2Spans = AttributedSpans();
  bullet2Spans.addAttribution(newAttribution: boldAttribution, start: 0, end: 32);
  bullet2Spans.addAttribution(
    newAttribution: const DocsSuggestedInsertionAttribution(suggestion1Id),
    start: 0,
    end: "Enhanced ".length - 1,
  );
  bullet2Spans.addAttribution(
    newAttribution: const DocsSuggestedDeletionAttribution(suggestion1Id),
    start: "Enhanced ".length,
    end: "Enhanced improved".length - 1,
  );

  // Paragraph with inline People + Date Smart Chips + second comment anchor
  final ownerLine = AttributedText(
    "Owner: ",
    null,
    {
      7: const PeopleChipPlaceholder(
        id: "chip_owner_amanda",
        name: "Amanda Hayes",
        email: "ahayes@cymbal.com",
        role: "Product Lead",
        avatarColor: Color(0xFF1A73E8),
      ),
    },
  ).copyAndAppend(
    AttributedText(
      "  •  Last updated ",
      null,
      {
        18: DateChipPlaceholder(
          id: "chip_date_updated",
          date: DateTime(2026, 11, 18),
        ),
      },
    ),
  );

  // Title with comment highlight
  const titlePlain = "Enterprise Content Management System";
  final titleSpans = AttributedSpans();
  titleSpans.addAttribution(
    newAttribution: const DocsCommentAttribution(comment2Id),
    start: 0,
    end: titlePlain.length - 1,
  );

  final overviewDoc = MutableDocument(
    nodes: [
      ParagraphNode(
        id: overviewTitleNodeId,
        text: AttributedText(titlePlain, titleSpans),
        metadata: const {"blockType": docsTitleBlockAttribution},
      ),
      ParagraphNode(
        id: "node_subtitle",
        text: AttributedText("Cymbal Labs • Product Requirements & Architecture"),
        metadata: const {"blockType": docsSubtitleBlockAttribution},
      ),
      ParagraphNode(
        id: "node_meta_chips",
        text: ownerLine,
      ),
      ParagraphNode(
        id: "node_h1_overview",
        text: AttributedText("1. Overview"),
        metadata: const {"blockType": header1Attribution},
      ),
      ParagraphNode(
        id: overviewIntroNodeId,
        text: AttributedText(introPlain, introSpans),
      ),
      ParagraphNode(
        id: "node_h1_objectives",
        text: AttributedText("2. Business Objectives"),
        metadata: const {"blockType": header1Attribution},
      ),
      ListItemNode.unordered(
        id: "node_bullet_1",
        text: AttributedText(
          "Improve document organization: Consolidate specs, timelines, and research notes inside nested Document Tabs.",
          AttributedSpans(
            attributions: [
              const SpanMarker(attribution: boldAttribution, offset: 0, markerType: SpanMarkerType.start),
              const SpanMarker(attribution: boldAttribution, offset: 29, markerType: SpanMarkerType.end),
            ],
          ),
        ),
      ),
      ListItemNode.unordered(
        id: overviewBullet2Id,
        text: AttributedText(bullet2Plain, bullet2Spans),
      ),
      ListItemNode.unordered(
        id: "node_bullet_3",
        text: AttributedText(
          "Accelerate review cycles: Pair inline @ Smart Chips with color-coded status dropdowns and decision logs.",
          AttributedSpans(
            attributions: [
              const SpanMarker(attribution: boldAttribution, offset: 0, markerType: SpanMarkerType.start),
              const SpanMarker(attribution: boldAttribution, offset: 24, markerType: SpanMarkerType.end),
            ],
          ),
        ),
      ),
      ParagraphNode(
        id: "node_h2_decisions",
        text: AttributedText("Detailed Decision Log"),
        metadata: const {"blockType": header2Attribution},
      ),
      createDecisionLogBuildingBlock(id: "node_table_decisions"),
      ParagraphNode(
        id: "node_h2_checklist",
        text: AttributedText("Launch Readiness Checklist"),
        metadata: const {"blockType": header2Attribution},
      ),
      TaskNode(
        id: "node_task_1",
        isComplete: true,
        text: AttributedText("Finalize Material Design 3 pill toolbar and color tokens"),
      ),
      TaskNode(
        id: "node_task_2",
        isComplete: false,
        text: AttributedText("Verify collapsible headings and Pageless cover images"),
      ),
      TaskNode(
        id: "node_task_3",
        isComplete: false,
        text: AttributedText("Complete stakeholder sign-off with Engineering and Design"),
      ),
      ParagraphNode(
        id: "node_h2_code",
        text: AttributedText("Integration Snippet"),
        metadata: const {"blockType": header2Attribution},
      ),
      DocsCodeBlockNode(
        id: "node_code_1",
        language: "Java",
        text: AttributedText(
          "/** Collaborate with code on Google Docs. */\n"
          "class Collaboration {\n"
          "  private final Collaborator user;\n\n"
          "  public static void startCollaboration() {\n"
          "    // Set the collaborator ID and document.\n"
          '    user.setId("doc user");\n'
          "    user.setDoc(123);\n"
          "    user.startCollaboration();\n"
          "  }\n"
          "}",
        ),
      ),
      ParagraphNode(
        id: "node_closing",
        text: AttributedText(
          "Tip: Type @ anywhere to insert People, Date, Dropdown, or Building Blocks, or press ⌘K to link a heading.",
        ),
      ),
    ],
  );

  final timelineDoc = MutableDocument(
    nodes: [
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText("Delivery Timeline"),
        metadata: const {"blockType": docsTitleBlockAttribution},
      ),
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText("Q4 2026 Rollout Schedule"),
        metadata: const {"blockType": docsSubtitleBlockAttribution},
      ),
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText("Milestones"),
        metadata: const {"blockType": header1Attribution},
      ),
      ListItemNode.ordered(
        id: Editor.createNodeId(),
        text: AttributedText("Design sign-off & visual token audit — Oct 15, 2026"),
      ),
      ListItemNode.ordered(
        id: Editor.createNodeId(),
        text: AttributedText("Core editor beta & Smart Chips dogfood — Nov 4, 2026"),
      ),
      ListItemNode.ordered(
        id: Editor.createNodeId(),
        text: AttributedText("General availability release — Dec 1, 2026"),
      ),
    ],
  );

  final requirementsDoc = MutableDocument(
    nodes: [
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText("Functional Requirements"),
        metadata: const {"blockType": docsTitleBlockAttribution},
      ),
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText("Architecture Overview"),
        metadata: const {"blockType": header1Attribution},
      ),
      DocsImageNode(
        id: Editor.createNodeId(),
        title: "System Architecture — Multi-Tab Document Graph",
        artworkVariant: "diagram",
        width: 520,
        height: 210,
        caption: "Figure 1: Document node hierarchy and toolbar state sync.",
      ),
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText(
          "All document tabs share unified theme tokens, live outline indexing, and full undo/redo history.",
        ),
      ),
    ],
  );

  final researchDoc = MutableDocument(
    nodes: [
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText("User Research Synthesis"),
        metadata: const {"blockType": docsTitleBlockAttribution},
      ),
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText(
          "Interviews with 24 enterprise writers highlighted fast keyboard shortcuts, nested tabs, and inline status dropdowns as top productivity drivers.",
        ),
      ),
    ],
  );

  final quantDoc = MutableDocument(
    nodes: [
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText("Quantitative Metrics"),
        metadata: const {"blockType": docsTitleBlockAttribution},
      ),
      ParagraphNode(
        id: Editor.createNodeId(),
        text: AttributedText(
          "94% of reviewers completed comment resolution faster using the refreshed 'For you' filter and minimized comment avatars.",
        ),
      ),
    ],
  );

  final comments = <DocsCommentThread>[
    DocsCommentThread(
      id: comment2Id,
      tabId: overviewTabId,
      anchorNodeId: overviewTitleNodeId,
      quotedText: titlePlain,
      authorName: "Alan Cook",
      authorInitials: "AC",
      avatarColor: const Color(0xFF0F9D58),
      timestamp: "2:30 PM Today",
      body: "@Susan Johnson Can you take a look at the title wording before we send this to Legal?",
      assignedTo: "You",
      emojiReactions: {"👍": 1, "🔥": 2},
      replies: const [
        DocsCommentReply(
          id: "reply_1",
          authorName: "Susan Johnson",
          authorInitials: "SJ",
          avatarColor: Color(0xFFA142F4),
          timestamp: "3:04 PM Today",
          body: "Looks great! Let's keep the full name in the title and use ECMS in the subtitle.",
        ),
      ],
    ),
    DocsCommentThread(
      id: comment1Id,
      tabId: overviewTabId,
      anchorNodeId: overviewIntroNodeId,
      quotedText: "identify key risks or milestones",
      authorName: "Amanda Hayes",
      authorInitials: "AH",
      avatarColor: const Color(0xFF1A73E8),
      timestamp: "1:15 PM Today",
      body: "Let's also link the Delivery Timeline subtab directly here so stakeholders can jump to dates.",
      replies: const [
        DocsCommentReply(
          id: "reply_2",
          authorName: "Jason Coleman",
          authorInitials: "JC",
          avatarColor: Color(0xFFE37400),
          timestamp: "1:42 PM Today",
          body: "Added the Q4 milestones in the Timeline subtab.",
        ),
      ],
    ),
  ];

  final suggestions = <DocsSuggestionItem>[
    DocsSuggestionItem(
      id: suggestion1Id,
      tabId: overviewTabId,
      nodeId: overviewBullet2Id,
      authorName: "Lauren Roberts",
      authorInitials: "LR",
      avatarColor: const Color(0xFFC5221F),
      timestamp: "11:20 AM Today",
      actionLabel: "Replace",
      summaryText: '"improved" with "Enhanced"',
    ),
  ];

  return (
    documentTitle: "Enterprise Content Management System",
    tabs: [
      (
        id: overviewTabId,
        title: "Project overview",
        emoji: "📌",
        parentId: null,
        coverVariant: "nebula",
        coverTitle: "",
        document: overviewDoc,
      ),
      (
        id: timelineTabId,
        title: "Timeline",
        emoji: "🗓️",
        parentId: overviewTabId,
        coverVariant: null,
        coverTitle: "",
        document: timelineDoc,
      ),
      (
        id: requirementsTabId,
        title: "Requirements",
        emoji: "📋",
        parentId: overviewTabId,
        coverVariant: null,
        coverTitle: "",
        document: requirementsDoc,
      ),
      (
        id: researchTabId,
        title: "Research",
        emoji: "🔍",
        parentId: null,
        coverVariant: null,
        coverTitle: "",
        document: researchDoc,
      ),
      (
        id: quantTabId,
        title: "Quant",
        emoji: "📈",
        parentId: researchTabId,
        coverVariant: null,
        coverTitle: "",
        document: quantDoc,
      ),
    ],
    comments: comments,
    suggestions: suggestions,
  );
}

/// Building Block: Detailed Decision Log table with People, File, Dropdown & Date chips (`S09`).
DocsTableNode createDecisionLogBuildingBlock({String? id}) {
  return DocsTableNode(
    id: id ?? Editor.createNodeId(),
    title: "Detailed decision log",
    hasStyledHeaderRow: true,
    headerBackgroundColor: DocsThemeData.tableBuildingBlockHeaderBg,
    borderColor: DocsThemeData.tableBorderSubtle,
    borderWidth: 1.0,
    cellPadding: 7.0,
    columnWeights: const [1.3, 1.5, 1.3, 1.15, 1.1],
    rows: [
      [
        DocsTableCell(text: AttributedText("Topic"), headerIcon: Icons.title),
        DocsTableCell(text: AttributedText("Notes"), headerIcon: Icons.description_outlined),
        DocsTableCell(text: AttributedText("Owner"), headerIcon: Icons.person_outline),
        DocsTableCell(text: AttributedText("Status"), headerIcon: Icons.arrow_drop_down_circle_outlined),
        DocsTableCell(text: AttributedText("Updated"), headerIcon: Icons.calendar_today_outlined),
      ],
      [
        DocsTableCell(text: AttributedText("Publishing platform")),
        DocsTableCell(
          text: chipText(
            const FileChipPlaceholder(
              id: "chip_file_pub",
              title: "Publishing Spec",
              url: "https://docs.google.com/document/d/pub",
              kind: FileChipKind.doc,
            ),
          ),
        ),
        DocsTableCell(
          text: chipText(
            const PeopleChipPlaceholder(
              id: "chip_owner_susan",
              name: "Susan Johnson",
              email: "sjohnson@cymbal.com",
              avatarColor: Color(0xFFA142F4),
            ),
          ),
        ),
        DocsTableCell(
          text: chipText(
            DropdownChipPlaceholder(
              id: "chip_dd_1",
              options: DropdownChipPlaceholder.projectStatusOptions,
              selectedIndex: 1, // In progress
            ),
          ),
        ),
        DocsTableCell(
          text: chipText(DateChipPlaceholder(id: "chip_dt_1", date: DateTime(2026, 11, 18))),
        ),
      ],
      [
        DocsTableCell(text: AttributedText("Security audit")),
        DocsTableCell(
          text: chipText(
            const FileChipPlaceholder(
              id: "chip_file_sec",
              title: "Q4 Threat Model",
              url: "https://docs.google.com/document/d/sec",
              kind: FileChipKind.pdf,
            ),
          ),
        ),
        DocsTableCell(
          text: chipText(
            const PeopleChipPlaceholder(
              id: "chip_owner_alan",
              name: "Alan Cook",
              email: "acook@cymbal.com",
              avatarColor: Color(0xFF0F9D58),
            ),
          ),
        ),
        DocsTableCell(
          text: chipText(
            DropdownChipPlaceholder(
              id: "chip_dd_2",
              options: DropdownChipPlaceholder.projectStatusOptions,
              selectedIndex: 2, // Blocked
            ),
          ),
        ),
        DocsTableCell(
          text: chipText(DateChipPlaceholder(id: "chip_dt_2", date: DateTime(2026, 11, 19))),
        ),
      ],
      [
        DocsTableCell(text: AttributedText("Target audience")),
        DocsTableCell(
          text: chipText(
            const FileChipPlaceholder(
              id: "chip_file_aud",
              title: "Enterprise Brief",
              url: "https://figma.com/file/aud",
              kind: FileChipKind.figma,
            ),
          ),
        ),
        DocsTableCell(
          text: chipText(
            const PeopleChipPlaceholder(
              id: "chip_owner_lauren",
              name: "Lauren Roberts",
              email: "lroberts@cymbal.com",
              avatarColor: Color(0xFFC5221F),
            ),
          ),
        ),
        DocsTableCell(
          text: chipText(
            DropdownChipPlaceholder(
              id: "chip_dd_3",
              options: DropdownChipPlaceholder.projectStatusOptions,
              selectedIndex: 3, // Approved
            ),
          ),
        ),
        DocsTableCell(
          text: chipText(DateChipPlaceholder(id: "chip_dt_3", date: DateTime(2026, 11, 20))),
        ),
      ],
    ],
  );
}

/// Building Block: Meeting Notes (`S04`, `S07`, `S08`).
List<DocumentNode> createMeetingNotesBuildingBlock() {
  final now = DateTime.now();
  return [
    ParagraphNode(
      id: Editor.createNodeId(),
      text: AttributedText("", null, {0: DateChipPlaceholder(id: "chip_mn_${now.microsecondsSinceEpoch}", date: now)})
          .copyAndAppend(AttributedText(" | Team Sync")),
      metadata: const {"blockType": header2Attribution},
    ),
    ParagraphNode(
      id: Editor.createNodeId(),
      text: AttributedText("Attendees: ", null, {
        11: PeopleChipPlaceholder(
          id: "chip_mn_p_${now.microsecondsSinceEpoch}",
          name: "Amanda Hayes",
          email: "ahayes@cymbal.com",
        ),
      }),
    ),
    ParagraphNode(
      id: Editor.createNodeId(),
      text: AttributedText("Notes"),
      metadata: const {"blockType": header3Attribution},
    ),
    ListItemNode.unordered(id: Editor.createNodeId(), text: AttributedText("Agenda item 1")),
    ParagraphNode(
      id: Editor.createNodeId(),
      text: AttributedText("Action items"),
      metadata: const {"blockType": header3Attribution},
    ),
    TaskNode(id: Editor.createNodeId(), isComplete: false, text: AttributedText("Follow up on launch checklist")),
  ];
}

/// Building Block: Email Draft (`S04`, `S07`).
DocsTableNode createEmailDraftBuildingBlock() {
  return DocsTableNode(
    id: Editor.createNodeId(),
    title: "Email draft",
    hasStyledHeaderRow: false,
    borderColor: DocsThemeData.tableBorderSubtle,
    columnWeights: const [0.7, 3.3],
    rows: [
      [
        DocsTableCell(text: AttributedText("To"), backgroundColor: const Color(0xFFF8F9FA)),
        DocsTableCell(
          text: chipText(
            SlotPlaceholderChip(
              id: "chip_email_to_${DateTime.now().microsecondsSinceEpoch}",
              label: "Person",
              slotKind: "person",
            ),
          ),
        ),
      ],
      [
        DocsTableCell(text: AttributedText("Subject"), backgroundColor: const Color(0xFFF8F9FA)),
        DocsTableCell(text: AttributedText("Project Beta — Weekly Status Update")),
      ],
      [
        DocsTableCell(text: AttributedText("Body"), backgroundColor: const Color(0xFFF8F9FA)),
        DocsTableCell(text: AttributedText("Hi team, here is our latest update on Q4 milestones...")),
      ],
    ],
  );
}

/// Building Block: Product Roadmap table (`S07`, `S09`).
DocsTableNode createProductRoadmapBuildingBlock() {
  final ts = DateTime.now().microsecondsSinceEpoch;
  return DocsTableNode(
    id: Editor.createNodeId(),
    title: "Product roadmap",
    hasStyledHeaderRow: true,
    headerBackgroundColor: DocsThemeData.tableBuildingBlockHeaderBg,
    borderColor: DocsThemeData.tableBorderSubtle,
    columnWeights: const [1.6, 1.2, 1.4],
    rows: [
      [
        DocsTableCell(text: AttributedText("Project"), headerIcon: Icons.title),
        DocsTableCell(text: AttributedText("Status"), headerIcon: Icons.arrow_drop_down_circle_outlined),
        DocsTableCell(text: AttributedText("Related files"), headerIcon: Icons.description_outlined),
      ],
      [
        DocsTableCell(text: AttributedText("Phase 1 Launch")),
        DocsTableCell(
          text: chipText(
            DropdownChipPlaceholder(
              id: "chip_rm_$ts",
              options: DropdownChipPlaceholder.projectStatusOptions,
              selectedIndex: 1,
            ),
          ),
        ),
        DocsTableCell(
          text: chipText(
            SlotPlaceholderChip(id: "chip_rm_f_$ts", label: "File", slotKind: "file"),
          ),
        ),
      ],
    ],
  );
}
