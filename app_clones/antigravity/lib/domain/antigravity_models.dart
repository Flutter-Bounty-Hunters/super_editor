import "package:flutter/foundation.dart";

/// Available Gemini model choices in Antigravity App v2.41.1 (`S01`, `S05`, `S09`).
enum AntigravityModel {
  gemini4Neon("Gemini 4 Neon", "Default flagship model for software engineering"),
  gemini4Carbon("Gemini 4 Carbon", "Strongest model for long-horizon work"),
  gemini4Hydrogen("Gemini 4 Hydrogen", "Fast, dependable coding & execution"),
  gemini4Argon("Gemini 4 Argon", "Deep research and complex problem solving");

  const AntigravityModel(this.displayName, this.description);
  final String displayName;
  final String description;
}

/// Reasoning effort tiers displayed next to the model name (`S01`, `S05`).
enum ReasoningEffort {
  low("Low"),
  medium("Medium"),
  high("High");

  const ReasoningEffort(this.label);
  final String label;
}

/// Permission presets in the composer picker (`S08`).
enum PermissionPreset {
  requestReview("Request Review", "Every command requires approval."),
  defaultMode("Default", "Ask before sensitive operations."),
  auto("Auto", "Automatically decide if commands run."),
  turbo("Turbo", "Run all commands without restrictions.");

  const PermissionPreset(this.label, this.description);
  final String label;
  final String description;
}

/// Kind of artifact produced by the agent (`S02`, `S03`, `S13`).
enum ArtifactKind {
  implementationPlan("Implementation Plan"),
  walkthrough("Walkthrough"),
  markdownFile("Document");

  const ArtifactKind(this.defaultTitle);
  final String defaultTitle;
}

/// Kind of side-panel tab (`S03`, `S04`, `S15`).
enum SidePanelTabKind {
  artifact,
  review,
  file,
  terminal,
  browser,
  newTab,
}

/// Command Palette category (`S17`, `S18`).
enum CommandPaletteCategory {
  conversations("Conversations"),
  files("Files"),
  commands("Commands"),
  projects("Projects");

  const CommandPaletteCategory(this.label);
  final String label;
}

/// Diff comparison scope in Review tab (`S15`).
enum DiffCompareScope {
  uncommitted("Uncommitted"),
  branch("Branch"),
  agentEdits("Agent Edits");

  const DiffCompareScope(this.label);
  final String label;
}

/// Git file status badge in Review sidebar (`S15`).
enum GitFileStatus {
  modified("M"),
  added("A"),
  untracked("U"),
  deleted("D"),
  renamed("R");

  const GitFileStatus(this.letter);
  final String letter;
}

/// Context mention categories in the `@` popover (`S06`).
enum MentionItemKind {
  rule,
  plugin,
  file,
  folder,
  conversation,
  artifact,
}

/// An autocomplete entry for `@` mentions (`S06`).
@immutable
class MentionItem {
  const MentionItem({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.kind,
    this.path,
  });

  final String id;
  final String label;
  final String subtitle;
  final MentionItemKind kind;
  final String? path;
}

/// A slash command entry for `/` autocomplete (`S03`, docs: `slash-commands`).
@immutable
class SlashCommandItem {
  const SlashCommandItem({
    required this.name,
    required this.group,
    required this.description,
  });

  final String name;
  final String group;
  final String description;
}

/// A quoted selection docked above the composer (`S07`).
@immutable
class QuotedContextChip {
  const QuotedContextChip({
    required this.id,
    required this.sourceLabel,
    required this.quotedText,
  });

  final String id;
  final String sourceLabel;
  final String quotedText;
}

/// An inline file or slash-command token embedded inside a prompt (`S03`, `S07`, `S21`).
@immutable
class PromptChip {
  const PromptChip({
    required this.id,
    required this.label,
    required this.isCommand,
    this.filePath,
    this.mentionKind,
  });

  final String id;
  final String label;
  final bool isCommand;
  final String? filePath;
  final MentionItemKind? mentionKind;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PromptChip &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          label == other.label &&
          isCommand == other.isCommand &&
          filePath == other.filePath &&
          mentionKind == other.mentionKind;

  @override
  int get hashCode => Object.hash(id, label, isCommand, filePath, mentionKind);
}

/// Base class for atomic inline tokens inserted directly into the composer's `SuperEditor`
/// `AttributedText` placeholders (`S03`, `S07`, `S21`).
@immutable
sealed class AntigravityInlineTokenPlaceholder {
  const AntigravityInlineTokenPlaceholder({required this.id});

  final String id;

  PromptChip toPromptChip();
}

/// An inline borderless `@`-mention token inside the composer (`S07`).
@immutable
class MentionTokenPlaceholder extends AntigravityInlineTokenPlaceholder {
  const MentionTokenPlaceholder({
    required super.id,
    required this.label,
    required this.kind,
    this.path,
  });

  final String label;
  final MentionItemKind kind;
  final String? path;

  @override
  PromptChip toPromptChip() => PromptChip(
        id: id,
        label: label,
        isCommand: false,
        filePath: path,
        mentionKind: kind,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MentionTokenPlaceholder &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          label == other.label &&
          kind == other.kind &&
          path == other.path;

  @override
  int get hashCode => Object.hash(id, label, kind, path);
}

/// An inline borderless `/` slash-command token inside the composer (`S03`, `S21`).
@immutable
class SlashCommandTokenPlaceholder extends AntigravityInlineTokenPlaceholder {
  const SlashCommandTokenPlaceholder({
    required super.id,
    required this.name,
  });

  final String name;

  @override
  PromptChip toPromptChip() => PromptChip(
        id: id,
        label: name,
        isCommand: true,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SlashCommandTokenPlaceholder &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// Ordered inline segment inside a sent user prompt bubble so inline tokens stay in-place (`S07`).
@immutable
sealed class PromptInlineSegment {
  const PromptInlineSegment();
}

@immutable
class PromptTextSegment extends PromptInlineSegment {
  const PromptTextSegment(this.text);

  final String text;
}

@immutable
class PromptChipSegment extends PromptInlineSegment {
  const PromptChipSegment(this.chip);

  final PromptChip chip;
}

/// An anchored inline comment on an artifact passage or code diff line (`S10`, `S11`, `S16`).
@immutable
class InlineReviewComment {
  const InlineReviewComment({
    required this.id,
    required this.targetId,
    required this.targetTitle,
    required this.lineLabel,
    required this.anchorNodeId,
    required this.startOffset,
    required this.endOffset,
    required this.quotedExcerpt,
    required this.body,
    required this.createdAt,
    this.isSubmitted = false,
  });

  final String id;
  final String targetId;
  final String targetTitle;
  final String lineLabel;
  final String anchorNodeId;
  final int startOffset;
  final int endOffset;
  final String quotedExcerpt;
  final String body;
  final DateTime createdAt;
  final bool isSubmitted;

  InlineReviewComment copyWith({
    String? body,
    bool? isSubmitted,
  }) {
    return InlineReviewComment(
      id: id,
      targetId: targetId,
      targetTitle: targetTitle,
      lineLabel: lineLabel,
      anchorNodeId: anchorNodeId,
      startOffset: startOffset,
      endOffset: endOffset,
      quotedExcerpt: quotedExcerpt,
      body: body ?? this.body,
      createdAt: createdAt,
      isSubmitted: isSubmitted ?? this.isSubmitted,
    );
  }
}

/// A Markdown artifact (Implementation Plan or Walkthrough) associated with a conversation (`S03`, `S13`).
@immutable
class AntigravityArtifact {
  const AntigravityArtifact({
    required this.id,
    required this.kind,
    required this.title,
    required this.summary,
    required this.markdownContent,
    this.awaitingApproval = false,
    this.isApproved = false,
    this.updatedAtLabel = "just now",
  });

  final String id;
  final ArtifactKind kind;
  final String title;
  final String summary;
  final String markdownContent;
  final bool awaitingApproval;
  final bool isApproved;
  final String updatedAtLabel;

  AntigravityArtifact copyWith({
    String? title,
    String? summary,
    String? markdownContent,
    bool? awaitingApproval,
    bool? isApproved,
    String? updatedAtLabel,
  }) {
    return AntigravityArtifact(
      id: id,
      kind: kind,
      title: title ?? this.title,
      summary: summary ?? this.summary,
      markdownContent: markdownContent ?? this.markdownContent,
      awaitingApproval: awaitingApproval ?? this.awaitingApproval,
      isApproved: isApproved ?? this.isApproved,
      updatedAtLabel: updatedAtLabel ?? this.updatedAtLabel,
    );
  }
}

/// An expandable agent tool step inside "Worked for Ns ›" (`S02`, `S03`).
@immutable
class AgentWorkStep {
  const AgentWorkStep({
    required this.title,
    required this.detail,
    this.durationLabel = "1s",
  });

  final String title;
  final String detail;
  final String durationLabel;
}

/// A single turn in a conversation stream (`S01`, `S02`, `S03`, `S12`).
@immutable
class ConversationTurn {
  const ConversationTurn({
    required this.id,
    required this.isUser,
    required this.markdownText,
    required this.timestampLabel,
    this.commandChips = const [],
    this.mentionChips = const [],
    this.inlineSegments = const [],
    this.quotedChips = const [],
    this.workedForLabel,
    this.workSteps = const [],
    this.artifactCardId,
    this.proceededArtifactId,
    this.proceededCommentCount = 0,
    this.filesChangedCount = 0,
    this.linesAdded = 0,
    this.linesRemoved = 0,
  });

  final String id;
  final bool isUser;
  final String markdownText;
  final String timestampLabel;
  final List<PromptChip> commandChips;
  final List<PromptChip> mentionChips;
  final List<PromptInlineSegment> inlineSegments;
  final List<QuotedContextChip> quotedChips;
  final String? workedForLabel;
  final List<AgentWorkStep> workSteps;
  final String? artifactCardId;
  final String? proceededArtifactId;
  final int proceededCommentCount;
  final int filesChangedCount;
  final int linesAdded;
  final int linesRemoved;
}

/// A single diff line in the Review Changes pane (`S15`, `S16`).
@immutable
class DiffLine {
  const DiffLine({
    this.oldLineNumber,
    this.newLineNumber,
    required this.text,
    this.kind = DiffLineKind.context,
    this.expandedLines = const [],
  });

  final int? oldLineNumber;
  final int? newLineNumber;
  final String text;
  final DiffLineKind kind;
  final List<DiffLine> expandedLines;
}

enum DiffLineKind {
  context,
  added,
  removed,
  hiddenExpander,
}

/// A modified file displayed in the Review Changes pane (`S15`).
@immutable
class ReviewDiffFile {
  const ReviewDiffFile({
    required this.id,
    required this.filename,
    required this.directory,
    required this.status,
    required this.isStaged,
    required this.linesAdded,
    required this.linesRemoved,
    required this.lines,
    this.expandedHiddenHunks = const {},
  });

  final String id;
  final String filename;
  final String directory;
  final GitFileStatus status;
  final bool isStaged;
  final int linesAdded;
  final int linesRemoved;
  final List<DiffLine> lines;
  final Set<int> expandedHiddenHunks;

  ReviewDiffFile copyWith({
    bool? isStaged,
    Set<int>? expandedHiddenHunks,
  }) {
    return ReviewDiffFile(
      id: id,
      filename: filename,
      directory: directory,
      status: status,
      isStaged: isStaged ?? this.isStaged,
      linesAdded: linesAdded,
      linesRemoved: linesRemoved,
      lines: lines,
      expandedHiddenHunks: expandedHiddenHunks ?? this.expandedHiddenHunks,
    );
  }
}

/// A project file shown in the Files tree and `@` mentions (`S06`, `S15`).
@immutable
class ProjectFile {
  const ProjectFile({
    required this.path,
    required this.name,
    required this.directory,
    required this.content,
    this.isFolder = false,
  });

  final String path;
  final String name;
  final String directory;
  final String content;
  final bool isFolder;
}

/// A tab open inside the right-hand Side Panel (`S03`, `S04`, `S15`).
@immutable
class SidePanelTab {
  const SidePanelTab({
    required this.id,
    required this.kind,
    required this.title,
    this.artifactId,
    this.filePath,
    this.browserUrl,
    this.isPreview = false,
  });

  final String id;
  final SidePanelTabKind kind;
  final String title;
  final String? artifactId;
  final String? filePath;
  final String? browserUrl;
  final bool isPreview;

  SidePanelTab copyWith({
    String? title,
    String? browserUrl,
    bool? isPreview,
  }) {
    return SidePanelTab(
      id: id,
      kind: kind,
      title: title ?? this.title,
      artifactId: artifactId,
      filePath: filePath,
      browserUrl: browserUrl ?? this.browserUrl,
      isPreview: isPreview ?? this.isPreview,
    );
  }
}

/// A conversation thread belonging to a project (`S01`, `S02`, `S03`).
@immutable
class AntigravityConversation {
  const AntigravityConversation({
    required this.id,
    required this.projectId,
    required this.title,
    required this.branchName,
    required this.updatedAgo,
    required this.turns,
    required this.artifacts,
    this.hasUnread = false,
    this.isPinned = false,
    this.isArchived = false,
    this.forkedFromTitle,
    this.diffFiles = const [],
  });

  final String id;
  final String projectId;
  final String title;
  final String branchName;
  final String updatedAgo;
  final List<ConversationTurn> turns;
  final List<AntigravityArtifact> artifacts;
  final bool hasUnread;
  final bool isPinned;
  final bool isArchived;
  final String? forkedFromTitle;
  final List<ReviewDiffFile> diffFiles;

  int get totalLinesAdded => diffFiles.fold(0, (sum, f) => sum + f.linesAdded);
  int get totalLinesRemoved => diffFiles.fold(0, (sum, f) => sum + f.linesRemoved);

  AntigravityConversation copyWith({
    String? title,
    String? branchName,
    String? updatedAgo,
    List<ConversationTurn>? turns,
    List<AntigravityArtifact>? artifacts,
    bool? hasUnread,
    bool? isPinned,
    bool? isArchived,
    String? forkedFromTitle,
    List<ReviewDiffFile>? diffFiles,
  }) {
    return AntigravityConversation(
      id: id,
      projectId: projectId,
      title: title ?? this.title,
      branchName: branchName ?? this.branchName,
      updatedAgo: updatedAgo ?? this.updatedAgo,
      turns: turns ?? this.turns,
      artifacts: artifacts ?? this.artifacts,
      hasUnread: hasUnread ?? this.hasUnread,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      forkedFromTitle: forkedFromTitle ?? this.forkedFromTitle,
      diffFiles: diffFiles ?? this.diffFiles,
    );
  }
}

/// A workspace project folder in the left sidebar (`S01`).
@immutable
class AntigravityProject {
  const AntigravityProject({
    required this.id,
    required this.name,
    required this.rootPath,
    required this.defaultBranch,
    required this.files,
    this.isExpanded = true,
  });

  final String id;
  final String name;
  final String rootPath;
  final String defaultBranch;
  final List<ProjectFile> files;
  final bool isExpanded;

  AntigravityProject copyWith({bool? isExpanded}) {
    return AntigravityProject(
      id: id,
      name: name,
      rootPath: rootPath,
      defaultBranch: defaultBranch,
      files: files,
      isExpanded: isExpanded ?? this.isExpanded,
    );
  }
}
