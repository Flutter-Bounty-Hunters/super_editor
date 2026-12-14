import "package:example_docs/infrastructure/theme/docs_theme.dart";
import "package:material_ui/material_ui.dart";
import "package:super_editor/super_editor.dart";

enum DocsEditingMode { editing, suggesting, viewing }

enum DocsPagelessTextWidth { narrow, medium, wide }

enum DocsRightSidebarKind { none, comments, tableProperties, imageOptions }

/// A single Document Tab (supports up to 3 levels of nested subtabs — `S03`, `C01`).
class DocsTab {
  DocsTab({
    required this.id,
    required this.title,
    required this.document,
    required this.composer,
    required this.editor,
    this.emoji = "📄",
    this.parentId,
    this.isExpanded = true,
    this.coverImageVariant,
    this.coverImageTitle = "",
    this.headerText = "",
    this.footerText = "",
    this.showPageNumbers = false,
  });

  final String id;
  String title;
  String emoji;
  String? parentId;
  bool isExpanded;
  String? coverImageVariant;
  String coverImageTitle;
  String headerText;
  String footerText;
  bool showPageNumbers;

  final MutableDocument document;
  final MutableDocumentComposer composer;
  final Editor editor;

  void dispose() {
    editor.dispose();
    composer.dispose();
    document.dispose();
  }
}

/// Declarative seed for initializing a multi-tab workspace in [DocsWorkspaceScreen].
class DocsInitialTabSpec {
  const DocsInitialTabSpec({
    required this.id,
    required this.title,
    required this.document,
    this.emoji = "📄",
    this.parentId,
    this.isExpanded = true,
    this.coverImageVariant,
  });

  final String id;
  final String title;
  final MutableDocument document;
  final String emoji;
  final String? parentId;
  final bool isExpanded;
  final String? coverImageVariant;
}

/// Reply inside a [DocsCommentThread].
@immutable
class DocsCommentReply {
  const DocsCommentReply({
    required this.id,
    required this.authorName,
    required this.authorInitials,
    required this.avatarColor,
    required this.timestamp,
    required this.body,
  });

  final String id;
  final String authorName;
  final String authorInitials;
  final Color avatarColor;
  final String timestamp;
  final String body;
}

/// Comment thread anchored to a span inside a tab (`S01`, `S02`, `S05`, `C04`).
class DocsCommentThread {
  DocsCommentThread({
    required this.id,
    required this.tabId,
    required this.anchorNodeId,
    required this.quotedText,
    required this.authorName,
    required this.authorInitials,
    required this.avatarColor,
    required this.timestamp,
    required this.body,
    this.assignedTo,
    this.isResolved = false,
    this.isEmojiOnly = false,
    List<DocsCommentReply>? replies,
    Map<String, int>? emojiReactions,
  })  : replies = replies ?? <DocsCommentReply>[],
        emojiReactions = emojiReactions ?? <String, int>{};

  final String id;
  final String tabId;
  final String anchorNodeId;
  final String quotedText;
  final String authorName;
  final String authorInitials;
  final Color avatarColor;
  final String timestamp;
  final String body;
  final String? assignedTo;
  bool isResolved;
  final bool isEmojiOnly;
  final List<DocsCommentReply> replies;
  final Map<String, int> emojiReactions;
}

/// Tracked Suggesting mode edit card (`S05`).
class DocsSuggestionItem {
  DocsSuggestionItem({
    required this.id,
    required this.tabId,
    required this.nodeId,
    required this.authorName,
    required this.authorInitials,
    required this.avatarColor,
    required this.timestamp,
    required this.actionLabel, // "Add" | "Delete" | "Replace"
    required this.summaryText,
    this.isResolved = false,
  });

  final String id;
  final String tabId;
  final String nodeId;
  final String authorName;
  final String authorInitials;
  final Color avatarColor;
  final String timestamp;
  String actionLabel;
  String summaryText;
  bool isResolved;
}

/// Page setup settings (`File > Page setup` — Pages vs. Pageless, margins, watermark).
@immutable
class DocsPageSetup {
  const DocsPageSetup({
    this.isPageless = false,
    this.pagelessTextWidth = DocsPagelessTextWidth.medium,
    this.marginHorizontalPx = DocsThemeData.defaultPageMargin,
    this.marginVerticalPx = DocsThemeData.defaultPageMargin,
    this.watermarkText = "",
    this.columnCount = 1,
  });

  final bool isPageless;
  final DocsPagelessTextWidth pagelessTextWidth;
  final double marginHorizontalPx;
  final double marginVerticalPx;
  final String watermarkText;
  final int columnCount;

  double get activePagelessWidth => switch (pagelessTextWidth) {
        DocsPagelessTextWidth.narrow => DocsThemeData.pagelessNarrowWidth,
        DocsPagelessTextWidth.medium => DocsThemeData.pagelessMediumWidth,
        DocsPagelessTextWidth.wide => DocsThemeData.pagelessWideWidth,
      };

  DocsPageSetup copyWith({
    bool? isPageless,
    DocsPagelessTextWidth? pagelessTextWidth,
    double? marginHorizontalPx,
    double? marginVerticalPx,
    String? watermarkText,
    int? columnCount,
  }) {
    return DocsPageSetup(
      isPageless: isPageless ?? this.isPageless,
      pagelessTextWidth: pagelessTextWidth ?? this.pagelessTextWidth,
      marginHorizontalPx: marginHorizontalPx ?? this.marginHorizontalPx,
      marginVerticalPx: marginVerticalPx ?? this.marginVerticalPx,
      watermarkText: watermarkText ?? this.watermarkText,
      columnCount: columnCount ?? this.columnCount,
    );
  }
}

/// Match location for Find & Replace.
@immutable
class DocsFindMatch {
  const DocsFindMatch({
    required this.nodeId,
    required this.start,
    required this.end,
  });

  final String nodeId;
  final int start;
  final int end;
}

/// Team directory entry for `@` People smart chips & collaborator presence (`S08`, `S09`).
@immutable
class DocsPersonDirectoryEntry {
  const DocsPersonDirectoryEntry({
    required this.name,
    required this.email,
    required this.role,
    required this.avatarColor,
  });

  final String name;
  final String email;
  final String role;
  final Color avatarColor;

  String get initials {
    final parts = name.trim().split(RegExp(r"\s+"));
    if (parts.length >= 2) {
      return "${parts.first[0]}${parts.last[0]}".toUpperCase();
    }
    return name[0].toUpperCase();
  }
}

const kDocsTeamDirectory = <DocsPersonDirectoryEntry>[
  DocsPersonDirectoryEntry(
    name: "Amanda Hayes",
    email: "ahayes@cymbal.com",
    role: "Product Lead",
    avatarColor: Color(0xFF1A73E8),
  ),
  DocsPersonDirectoryEntry(
    name: "Alan Cook",
    email: "acook@cymbal.com",
    role: "Staff Engineer",
    avatarColor: Color(0xFF0F9D58),
  ),
  DocsPersonDirectoryEntry(
    name: "Susan Johnson",
    email: "sjohnson@cymbal.com",
    role: "Design Director",
    avatarColor: Color(0xFFA142F4),
  ),
  DocsPersonDirectoryEntry(
    name: "Jason Coleman",
    email: "jcoleman@cymbal.com",
    role: "Engineering Manager",
    avatarColor: Color(0xFFE37400),
  ),
  DocsPersonDirectoryEntry(
    name: "Lauren Roberts",
    email: "lroberts@cymbal.com",
    role: "Technical Writer",
    avatarColor: Color(0xFFC5221F),
  ),
];
